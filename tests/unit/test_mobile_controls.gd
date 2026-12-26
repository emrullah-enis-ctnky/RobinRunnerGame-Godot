extends Node
## Automated unit tests for Phase 11 mobile-only touch gestures and top Pause HUD.

const GameConfig = preload("res://scripts/common/game_config.gd")
const MobileTouchInputScript = preload("res://scripts/input/mobile_touch_input.gd")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const MOBILE_PAUSE_SCENE: PackedScene = preload("res://scenes/ui/mobile_pause_hud.tscn")

var _passed: int = 0
var _failed: int = 0
var _current_failed: bool = false


func _ready() -> void:
	await _run_all_tests()
	print("MOBILE_CONTROLS_TEST_SUMMARY: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run_all_tests() -> void:
	await _test_desktop_isolation()
	await _test_swipe_gestures()
	await _test_double_tap_shooting()
	await _test_editor_preview_mouse_emulation()
	await _test_mobile_pause_hud()


## Verifies mobile touch input and pause HUD stay completely inactive on Desktop/Web.
func _test_desktop_isolation() -> void:
	_start_test("Desktop & Web Isolation")
	var gm: Node = get_node("/root/GameManager")
	gm.start_game()

	var touch_input = MobileTouchInputScript.new()
	add_child(touch_input)
	var pause_hud: CanvasLayer = MOBILE_PAUSE_SCENE.instantiate() as CanvasLayer
	add_child(pause_hud)
	await get_tree().process_frame

	_assert(not GameConfig.is_mobile_platform(), "Desktop/headless runtime must not report mobile platform")
	_assert(not GameConfig.is_native_mobile(), "Desktop/headless runtime must not report native mobile")
	_assert(not touch_input.is_mobile_input_active(), "MobileTouchInput must stay inactive on Desktop/Web")
	_assert(not pause_hud.is_mobile_hud_active(), "MobilePauseHUD must stay inactive on Desktop/Web")
	_assert(not pause_hud._root.visible, "MobilePauseHUD must remain hidden on Desktop/Web during PLAYING")

	var tap := _make_touch(0, Vector2(360.0, 640.0), true)
	_assert(not touch_input.process_touch_event(tap, 1000), "Inactive MobileTouchInput must ignore touch events")

	touch_input.queue_free()
	pause_hud.queue_free()
	gm.reset_game()
	await get_tree().process_frame
	_end_test("Desktop & Web Isolation")


## Verifies left, right, up, and down swipe recognition and player movement dispatch.
func _test_swipe_gestures() -> void:
	_start_test("Mobile Swipe Gestures")
	var gm: Node = get_node("/root/GameManager")
	gm.start_game()

	var ground := _build_test_floor()
	add_child(ground)

	var player: PlayerController = PLAYER_SCENE.instantiate() as PlayerController
	add_child(player)
	await get_tree().physics_frame
	await get_tree().physics_frame

	var touch_input = MobileTouchInputScript.new()
	add_child(touch_input)
	touch_input.set_player(player)
	touch_input.set_mobile_override(true)

	var counts: Dictionary = {"left": 0, "right": 0, "up": 0, "down": 0}
	touch_input.swipe_left.connect(func() -> void: counts["left"] += 1)
	touch_input.swipe_right.connect(func() -> void: counts["right"] += 1)
	touch_input.swipe_up.connect(func() -> void: counts["up"] += 1)
	touch_input.swipe_down.connect(func() -> void: counts["down"] += 1)

	# Swipe left -> lane -1 (and further drag must not double-trigger)
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 640.0), true), 1000)
	touch_input.process_touch_event(_make_drag(0, Vector2(280.0, 640.0)), 1030)
	touch_input.process_touch_event(_make_drag(0, Vector2(180.0, 640.0)), 1060)
	touch_input.process_touch_event(_make_touch(0, Vector2(180.0, 640.0), false), 1080)
	_assert(counts["left"] == 1 and player.current_lane == GameConfig.LANE_LEFT,
		"Single swipe left should emit once and move player to left lane")

	# Swipe right -> lane 0
	touch_input.process_touch_event(_make_touch(0, Vector2(200.0, 640.0), true), 1200)
	touch_input.process_touch_event(_make_drag(0, Vector2(290.0, 642.0)), 1230)
	touch_input.process_touch_event(_make_touch(0, Vector2(290.0, 642.0), false), 1250)
	_assert(counts["right"] == 1 and player.current_lane == GameConfig.LANE_CENTER,
		"Swipe right should return player to center lane")

	# Swipe down while grounded -> duck
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 500.0), true), 1400)
	touch_input.process_touch_event(_make_drag(0, Vector2(360.0, 590.0)), 1430)
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 590.0), false), 1450)
	_assert(counts["down"] == 1 and player.is_ducking,
		"Swipe down on floor should trigger player ducking")

	# Swipe up -> jump
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 640.0), true), 1600)
	touch_input.process_touch_event(_make_drag(0, Vector2(360.0, 550.0)), 1630)
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 550.0), false), 1650)
	_assert(counts["up"] == 1 and player.is_jumping and player.velocity.y > 0.0,
		"Swipe up on floor should trigger player jump")

	# Advance into air and swipe down -> fast-fall
	await get_tree().physics_frame
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 500.0), true), 1800)
	touch_input.process_touch_event(_make_drag(0, Vector2(360.0, 590.0)), 1820)
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 590.0), false), 1840)
	_assert(counts["down"] == 2 and player.velocity.y <= -player.gravity * 0.85,
		"Swipe down in mid-air should trigger fast-fall downward velocity")

	touch_input.queue_free()
	player.queue_free()
	ground.queue_free()
	gm.reset_game()
	await get_tree().process_frame
	_end_test("Mobile Swipe Gestures")


## Verifies double-tap shoots an arrow while single taps, swipes, and slow/far taps do not.
func _test_double_tap_shooting() -> void:
	_start_test("Mobile Double-Tap Arrow Shooting")
	var gm: Node = get_node("/root/GameManager")
	var ability: Node = get_node("/root/AbilityManager")
	ability.reset_ammo()
	gm.start_game()

	var player: PlayerController = PLAYER_SCENE.instantiate() as PlayerController
	add_child(player)
	await get_tree().process_frame

	var touch_input = MobileTouchInputScript.new()
	add_child(touch_input)
	touch_input.set_player(player)
	touch_input.set_mobile_override(true)

	var shoot_state: Dictionary = {"count": 0}
	touch_input.double_tap_shoot.connect(func() -> void: shoot_state["count"] += 1)

	# Single tap must never fire an arrow
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 640.0), true), 1000)
	touch_input.process_touch_event(_make_touch(0, Vector2(362.0, 641.0), false), 1050)
	_assert(shoot_state["count"] == 0 and not player.is_shooting,
		"Single tap must not fire an arrow")

	# Tap followed by a swipe must cancel the pending tap and not fire
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 640.0), true), 1150)
	touch_input.process_touch_event(_make_drag(0, Vector2(450.0, 640.0)), 1180)
	touch_input.process_touch_event(_make_touch(0, Vector2(450.0, 640.0), false), 1200)
	_assert(shoot_state["count"] == 0 and not player.is_shooting,
		"Swipe after a tap must not trigger double-tap shoot")

	# Second tap arriving too late must not fire
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 640.0), true), 2000)
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 640.0), false), 2050)
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 640.0), true), 2600)
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 640.0), false), 2650)
	_assert(shoot_state["count"] == 0 and not player.is_shooting,
		"Two taps spaced farther apart than double_tap_max_delay must not fire")

	# Valid quick double-tap within distance threshold -> fires arrow
	touch_input.process_touch_event(_make_touch(0, Vector2(360.0, 640.0), true), 3000)
	touch_input.process_touch_event(_make_touch(0, Vector2(364.0, 642.0), false), 3050)
	touch_input.process_touch_event(_make_touch(0, Vector2(370.0, 648.0), true), 3180)
	touch_input.process_touch_event(_make_touch(0, Vector2(372.0, 650.0), false), 3230)
	_assert(shoot_state["count"] == 1 and player.is_shooting,
		"Quick double-tap should emit double_tap_shoot and start player shot")

	# Immediate third tap must not trigger a second shot without a new pair
	player.is_shooting = false
	touch_input.process_touch_event(_make_touch(0, Vector2(372.0, 650.0), true), 3320)
	touch_input.process_touch_event(_make_touch(0, Vector2(372.0, 650.0), false), 3360)
	_assert(shoot_state["count"] == 1 and not player.is_shooting,
		"Third tap immediately after a double-tap should start a new pair rather than firing again")

	touch_input.queue_free()
	player.queue_free()
	gm.reset_game()
	await get_tree().process_frame
	_end_test("Mobile Double-Tap Arrow Shooting")


## Verifies editor mobile preview mouse drag/double-click emulation and headless safety.
func _test_editor_preview_mouse_emulation() -> void:
	_start_test("Editor Mobile Preview Mouse Emulation")
	GameConfig.set_editor_mobile_preview(true)
	_assert(not GameConfig.is_mobile_preview_active(),
		"Headless runtime must ignore editor mobile preview activation")
	GameConfig.set_editor_mobile_preview(false)

	var gm: Node = get_node("/root/GameManager")
	var ability: Node = get_node("/root/AbilityManager")
	ability.reset_ammo()
	gm.start_game()

	var player: PlayerController = PLAYER_SCENE.instantiate() as PlayerController
	add_child(player)
	await get_tree().process_frame

	var touch_input = MobileTouchInputScript.new()
	add_child(touch_input)
	touch_input.set_player(player)
	touch_input.set_mobile_override(true, true)

	# Hover motion without left button down must be ignored
	_assert(not touch_input.process_preview_mouse_event(_make_mouse_motion(Vector2(200.0, 600.0)), 1000),
		"Mouse hover without button press must not trigger swipe")

	# Left drag right -> switches player to right lane
	touch_input.process_preview_mouse_event(_make_mouse_btn(Vector2(300.0, 600.0), true), 1100)
	touch_input.process_preview_mouse_event(_make_mouse_motion(Vector2(400.0, 600.0)), 1140)
	touch_input.process_preview_mouse_event(_make_mouse_btn(Vector2(400.0, 600.0), false), 1180)
	_assert(player.current_lane == GameConfig.LANE_RIGHT,
		"Mouse left-drag right in editor preview should move player right")

	# Single left click must not shoot; double left click must shoot
	touch_input.process_preview_mouse_event(_make_mouse_btn(Vector2(360.0, 600.0), true), 2000)
	touch_input.process_preview_mouse_event(_make_mouse_btn(Vector2(360.0, 600.0), false), 2040)
	_assert(not player.is_shooting, "Single mouse click in editor preview must not shoot")
	touch_input.process_preview_mouse_event(_make_mouse_btn(Vector2(362.0, 602.0), true), 2150)
	touch_input.process_preview_mouse_event(_make_mouse_btn(Vector2(362.0, 602.0), false), 2190)
	_assert(player.is_shooting, "Double mouse click in editor preview should shoot arrow")

	touch_input.queue_free()
	player.queue_free()
	gm.reset_game()
	await get_tree().process_frame
	_end_test("Editor Mobile Preview Mouse Emulation")


## Verifies MobilePauseHUD visibility lifecycle and pause button interaction.
func _test_mobile_pause_hud() -> void:
	_start_test("Mobile Top Pause Button HUD")
	var gm: Node = get_node("/root/GameManager")
	gm.reset_game()

	var pause_hud: CanvasLayer = MOBILE_PAUSE_SCENE.instantiate() as CanvasLayer
	add_child(pause_hud)
	pause_hud.set_mobile_override(true)
	await get_tree().process_frame

	_assert(not pause_hud._root.visible, "MobilePauseHUD must stay hidden in READY state")

	gm.start_game()
	await get_tree().process_frame
	_assert(pause_hud._root.visible, "MobilePauseHUD must be visible during PLAYING on mobile")

	pause_hud._on_pause_pressed()
	_assert(gm.current_state == gm.GameState.PAUSED and get_tree().paused,
		"Pressing top Pause button should pause GameManager and SceneTree")
	_assert(not pause_hud._root.visible, "MobilePauseHUD should hide while Pause Menu is active")

	get_tree().paused = false
	gm.resume_game()
	await get_tree().process_frame
	_assert(pause_hud._root.visible, "MobilePauseHUD should reappear when resuming gameplay")

	gm.trigger_game_over()
	await get_tree().process_frame
	_assert(not pause_hud._root.visible, "MobilePauseHUD must hide on GAME_OVER")

	pause_hud.queue_free()
	gm.reset_game()
	await get_tree().process_frame
	_end_test("Mobile Top Pause Button HUD")


## Builds a simple static ground plane so CharacterBody3D detects floor contact.
func _build_test_floor() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = GameConfig.LAYER_ENVIRONMENT
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20.0, 1.0, 200.0)
	shape.shape = box
	shape.position = Vector3(0.0, -0.5, -50.0)
	body.add_child(shape)
	return body


func _make_touch(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	return ev


func _make_drag(index: int, pos: Vector2) -> InputEventScreenDrag:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	return ev


func _make_mouse_btn(pos: Vector2, pressed: bool) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = pos
	ev.pressed = pressed
	return ev


func _make_mouse_motion(pos: Vector2) -> InputEventMouseMotion:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	return ev


func _start_test(test_name: String) -> void:
	_current_failed = false
	print("RUN: ", test_name)


func _end_test(test_name: String) -> void:
	if _current_failed:
		_failed += 1
		print("FAIL: ", test_name)
	else:
		_passed += 1
		print("PASS: ", test_name)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_current_failed = true
		printerr("  ASSERT FAILED: ", message)
