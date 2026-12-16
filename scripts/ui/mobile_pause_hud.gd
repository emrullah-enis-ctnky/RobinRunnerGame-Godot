class_name MobilePauseHUD
extends CanvasLayer
## Renders a mobile-only Pause button at the top-right corner during active gameplay.

const GameConfig = preload("res://scripts/common/game_config.gd")
const ThemeRef = preload("res://scripts/ui/notebook_ui_theme.gd")

const BUTTON_SIZE: float = 56.0
const RIGHT_MARGIN: float = 16.0
const TOP_MARGIN: float = 16.0

@onready var _root: Control = $Root
@onready var _pause_button: Button = $Root/PauseButton

var _force_mobile_enabled: bool = false


## Styles the pause icon button, applies mobile safe-area inset, and binds lifecycle signals.
func _ready() -> void:
	if _pause_button != null:
		_configure_pause_button()

	if has_node("/root/EventBus"):
		var bus: Node = get_node("/root/EventBus")
		bus.game_started.connect(_refresh_visibility)
		bus.game_restarted.connect(_refresh_visibility)
		bus.game_paused.connect(_refresh_visibility)
		bus.game_resumed.connect(_refresh_visibility)
		bus.game_over.connect(func(_s: int, _d: float) -> void: _refresh_visibility())

	if is_mobile_hud_active() and get_viewport() != null:
		get_viewport().size_changed.connect(_apply_top_layout)

	_apply_top_layout()
	_refresh_visibility()


## Enables or disables mobile HUD visibility explicitly (used by automated tests).
func set_mobile_override(enabled: bool) -> void:
	_force_mobile_enabled = enabled
	_apply_top_layout()
	_refresh_visibility()


## Returns true when the mobile pause button should be active on this platform.
func is_mobile_hud_active() -> bool:
	return _force_mobile_enabled or GameConfig.is_mobile_platform()


## Configures the custom-drawn NotebookUITheme pause button so it consumes taps cleanly.
func _configure_pause_button() -> void:
	_pause_button.flat = true
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pause_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_pause_button.draw.connect(_draw_pause_button)
	_pause_button.pressed.connect(_on_pause_pressed)
	_pause_button.button_down.connect(_pause_button.queue_redraw)
	_pause_button.button_up.connect(_pause_button.queue_redraw)
	_pause_button.queue_redraw()


## Positions the top-right pause button cleanly below any mobile status bar or display cutout.
func _apply_top_layout() -> void:
	if _pause_button == null:
		return
	var safe_top: float = GameConfig.get_mobile_safe_top_inset(get_viewport())
	var top_y: float = TOP_MARGIN + safe_top
	_pause_button.offset_left = -(RIGHT_MARGIN + BUTTON_SIZE)
	_pause_button.offset_right = -RIGHT_MARGIN
	_pause_button.offset_top = top_y
	_pause_button.offset_bottom = top_y + BUTTON_SIZE


## Shows the pause button strictly on mobile platforms during active PLAYING state.
func _refresh_visibility() -> void:
	if _root == null:
		return
	if not is_mobile_hud_active():
		_root.visible = false
		return
	if not has_node("/root/GameManager"):
		_root.visible = false
		return
	var gm: Node = get_node("/root/GameManager")
	_root.visible = (gm.current_state == gm.GameState.PLAYING)


## Pauses gameplay through GameManager and plays UI click feedback.
func _on_pause_pressed() -> void:
	if not is_mobile_hud_active() or not has_node("/root/GameManager"):
		return
	var gm: Node = get_node("/root/GameManager")
	if gm.current_state != gm.GameState.PLAYING:
		return
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_ui_click()
	get_tree().paused = true
	gm.pause_game()


## Draws a beveled wooden-and-amber pause icon button matching NotebookUITheme.
func _draw_pause_button() -> void:
	if _pause_button == null:
		return
	var sz: Vector2 = _pause_button.size
	var fill: Color = ThemeRef.ORANGE_PRESSED if _pause_button.button_pressed else ThemeRef.ORANGE_FILL
	var lip_h: int = 3 if _pause_button.button_pressed else 5
	var y_press: float = 2.0 if _pause_button.button_pressed else 0.0

	var frame := StyleBoxFlat.new()
	frame.bg_color = ThemeRef.WOOD_BACKING
	frame.border_color = ThemeRef.WOOD_BORDER
	frame.border_width_bottom = 4
	frame.border_width_left = 1
	frame.border_width_right = 1
	frame.border_width_top = 1
	frame.set_corner_radius_all(16)
	frame.shadow_color = Color(0.08, 0.04, 0.02, 0.34)
	frame.shadow_size = 6
	frame.shadow_offset = Vector2(0, 3)
	frame.draw(_pause_button.get_canvas_item(), Rect2(Vector2.ZERO, sz))

	var inner := StyleBoxFlat.new()
	inner.bg_color = fill
	inner.border_color = ThemeRef.ORANGE_LIP
	inner.border_width_bottom = lip_h
	inner.set_corner_radius_all(12)
	inner.draw(_pause_button.get_canvas_item(), Rect2(Vector2(4.0, 4.0 + y_press * 0.5), sz - Vector2(8.0, 10.0)))

	var center := Vector2(sz.x * 0.5, sz.y * 0.5 - 1.5 + y_press * 0.5)
	var bar_w: float = 7.0
	var bar_h: float = 20.0
	var gap: float = 6.0

	for sign_x in [-1.0, 1.0]:
		var bx: float = center.x + sign_x * (gap * 0.5 + bar_w * 0.5) - bar_w * 0.5
		var by: float = center.y - bar_h * 0.5
		var outline_box := StyleBoxFlat.new()
		outline_box.bg_color = ThemeRef.OUTLINE_COLOR
		outline_box.set_corner_radius_all(3)
		outline_box.draw(_pause_button.get_canvas_item(), Rect2(bx - 1.5, by - 1.5, bar_w + 3.0, bar_h + 3.0))

		var bar_box := StyleBoxFlat.new()
		bar_box.bg_color = ThemeRef.TEXT_WHITE
		bar_box.set_corner_radius_all(2)
		bar_box.draw(_pause_button.get_canvas_item(), Rect2(bx, by, bar_w, bar_h))
