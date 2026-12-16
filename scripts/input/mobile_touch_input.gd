class_name MobileTouchInput
extends Node
## Handles mobile-only swipe gestures (lanes, jump, duck/fast-fall) and double-tap arrow shooting.

const GameConfig = preload("res://scripts/common/game_config.gd")

signal swipe_left
signal swipe_right
signal swipe_up
signal swipe_down
signal double_tap_shoot

@export var player_path: NodePath = NodePath("../Player")
@export var swipe_min_distance: float = GameConfig.TOUCH_SWIPE_MIN_DISTANCE
@export var double_tap_max_delay: float = GameConfig.TOUCH_DOUBLE_TAP_MAX_DELAY
@export var double_tap_max_distance: float = GameConfig.TOUCH_DOUBLE_TAP_MAX_DISTANCE
@export var tap_max_duration: float = GameConfig.TOUCH_TAP_MAX_DURATION

var player: PlayerController = null

var _force_mobile_enabled: bool = false
var _force_mouse_emulation: bool = false
var _mouse_touch_down: bool = false
var _active_touch_id: int = -1
var _touch_start_pos: Vector2 = Vector2.ZERO
var _touch_start_time_ms: int = 0
var _swipe_triggered: bool = false
var _has_pending_tap: bool = false
var _last_tap_pos: Vector2 = Vector2.ZERO
var _last_tap_time_ms: int = 0


## Resolves the player reference, hooks lifecycle resets, and stays dormant on Desktop/Web.
func _ready() -> void:
	if not player_path.is_empty():
		player = get_node_or_null(player_path) as PlayerController

	_refresh_active_state()

	if has_node("/root/EventBus"):
		var bus: Node = get_node("/root/EventBus")
		bus.game_started.connect(_reset_touch_state)
		bus.game_restarted.connect(_reset_touch_state)
		bus.game_paused.connect(_reset_touch_state)
		bus.game_resumed.connect(_reset_touch_state)
		bus.game_over.connect(func(_s: int, _d: float) -> void: _reset_touch_state())


## Assigns the controlled player node explicitly.
func set_player(target_player: PlayerController) -> void:
	player = target_player


## Enables or disables mobile gesture handling explicitly (used by automated tests).
func set_mobile_override(enabled: bool, emulate_mouse: bool = false) -> void:
	_force_mobile_enabled = enabled
	_force_mouse_emulation = enabled and emulate_mouse
	_reset_touch_state()
	_refresh_active_state()


## Returns true when mobile touch gesture handling is active.
func is_mobile_input_active() -> bool:
	return _force_mobile_enabled or GameConfig.is_mobile_platform()


## Returns true only during editor mobile preview or test mouse emulation (never on real mobile/Desktop/Web).
func is_mouse_emulation_active() -> bool:
	return _force_mouse_emulation or GameConfig.is_mobile_preview_active()


## Processes unhandled touch events (and mouse drag/clicks strictly during editor mobile preview).
func _unhandled_input(event: InputEvent) -> void:
	if not is_mobile_input_active():
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if process_touch_event(event):
			get_viewport().set_input_as_handled()
		return
	if is_mouse_emulation_active() and (event is InputEventMouseButton or event is InputEventMouseMotion):
		if process_preview_mouse_event(event):
			get_viewport().set_input_as_handled()


## Translates left-mouse drag and double-click into touch gestures strictly for editor preview.
func process_preview_mouse_event(event: InputEvent, timestamp_ms: int = -1) -> bool:
	if not is_mobile_input_active() or not is_mouse_emulation_active():
		return false

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return false
		if mb.pressed:
			if not _can_accept_gameplay_touch():
				return false
			_mouse_touch_down = true
			var press_ev := InputEventScreenTouch.new()
			press_ev.index = 0
			press_ev.position = mb.position
			press_ev.pressed = true
			return process_touch_event(press_ev, timestamp_ms)
		if not _mouse_touch_down:
			return false
		_mouse_touch_down = false
		var release_ev := InputEventScreenTouch.new()
		release_ev.index = 0
		release_ev.position = mb.position
		release_ev.pressed = false
		return process_touch_event(release_ev, timestamp_ms)

	if event is InputEventMouseMotion:
		if not _mouse_touch_down:
			return false
		var drag_ev := InputEventScreenDrag.new()
		drag_ev.index = 0
		drag_ev.position = (event as InputEventMouseMotion).position
		return process_touch_event(drag_ev, timestamp_ms)

	return false


## Decodes a single screen touch or drag event into swipe or double-tap gameplay actions.
func process_touch_event(event: InputEvent, timestamp_ms: int = -1) -> bool:
	if not is_mobile_input_active() or not _can_accept_gameplay_touch():
		return false

	var now_ms: int = timestamp_ms if timestamp_ms >= 0 else Time.get_ticks_msec()

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			return _on_touch_pressed(touch.index, touch.position, now_ms)
		return _on_touch_released(touch.index, touch.position, now_ms)

	if event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		return _on_touch_dragged(drag.index, drag.position)

	return false


## Enables _unhandled_input strictly on mobile platforms (zero overhead on Desktop/Web).
func _refresh_active_state() -> void:
	set_process_unhandled_input(is_mobile_input_active())


## Returns true only while a run is actively playing and not paused.
func _can_accept_gameplay_touch() -> bool:
	if get_tree() != null and get_tree().paused:
		return false
	if has_node("/root/GameManager"):
		var gm: Node = get_node("/root/GameManager")
		if gm.current_state != gm.GameState.PLAYING:
			return false
	return true


## Begins tracking the primary touch finger.
func _on_touch_pressed(touch_id: int, pos: Vector2, now_ms: int) -> bool:
	if _active_touch_id != -1:
		return false
	_active_touch_id = touch_id
	_touch_start_pos = pos
	_touch_start_time_ms = now_ms
	_swipe_triggered = false
	return true


## Triggers a directional swipe immediately once drag travel exceeds the swipe threshold.
func _on_touch_dragged(touch_id: int, pos: Vector2) -> bool:
	if touch_id != _active_touch_id or _swipe_triggered:
		return false

	var delta: Vector2 = pos - _touch_start_pos
	if delta.length() >= swipe_min_distance:
		_swipe_triggered = true
		_has_pending_tap = false
		_dispatch_swipe(delta)
		return true
	return false


## Resolves fast flicks or detects tap / double-tap on finger release.
func _on_touch_released(touch_id: int, pos: Vector2, now_ms: int) -> bool:
	if touch_id != _active_touch_id:
		return false

	var delta: Vector2 = pos - _touch_start_pos
	var elapsed_sec: float = float(maxi(0, now_ms - _touch_start_time_ms)) / 1000.0
	var was_swipe: bool = _swipe_triggered
	_active_touch_id = -1
	_swipe_triggered = false

	if was_swipe:
		return true

	# Support fast flicks where release arrives without an intermediate drag event
	if delta.length() >= swipe_min_distance:
		_has_pending_tap = false
		_dispatch_swipe(delta)
		return true

	# Ignore long holds that are neither swipes nor crisp taps
	if elapsed_sec > tap_max_duration:
		_has_pending_tap = false
		return true

	if _has_pending_tap:
		var tap_gap_sec: float = float(maxi(0, _touch_start_time_ms - _last_tap_time_ms)) / 1000.0
		var tap_dist: float = pos.distance_to(_last_tap_pos)
		if tap_gap_sec <= double_tap_max_delay and tap_dist <= double_tap_max_distance:
			_has_pending_tap = false
			_dispatch_double_tap_shoot()
			return true

	_has_pending_tap = true
	_last_tap_pos = pos
	_last_tap_time_ms = now_ms
	return true


## Dispatches the dominant swipe direction to signals and the player controller.
func _dispatch_swipe(delta: Vector2) -> void:
	var can_act: bool = _is_player_controllable()
	if absf(delta.x) >= absf(delta.y):
		if delta.x < 0.0:
			swipe_left.emit()
			if can_act:
				player.change_lane(-1)
		else:
			swipe_right.emit()
			if can_act:
				player.change_lane(1)
	else:
		if delta.y < 0.0:
			swipe_up.emit()
			if can_act and player.is_on_floor():
				player.jump()
		else:
			swipe_down.emit()
			if can_act:
				player.trigger_move_down()


## Fires an arrow on a recognized double-tap if the archer can act and is not already shooting.
func _dispatch_double_tap_shoot() -> void:
	double_tap_shoot.emit()
	if _is_player_controllable() and not player.is_shooting:
		player.try_shoot()


## Returns true when the bound player is alive and not locked by a stumble.
func _is_player_controllable() -> bool:
	return is_instance_valid(player) and player.can_control and not player.is_stumbling


## Clears in-progress touch and pending-tap state across game state transitions.
func _reset_touch_state() -> void:
	_mouse_touch_down = false
	_active_touch_id = -1
	_touch_start_pos = Vector2.ZERO
	_touch_start_time_ms = 0
	_swipe_triggered = false
	_has_pending_tap = false
	_last_tap_pos = Vector2.ZERO
	_last_tap_time_ms = 0
