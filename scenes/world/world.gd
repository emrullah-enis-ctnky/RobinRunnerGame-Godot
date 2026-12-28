class_name World
extends Node3D
## Main 3D world scene hosting Player, RunnerCamera, and procedural TrackSpawner.

const GameConfig = preload("res://scripts/common/game_config.gd")

# Editor-only portrait preview toggle (completely ignored in exported Desktop/Web builds)
@export var mobile_preview_in_editor: bool = false
@export var mobile_preview_window_size: Vector2i = Vector2i(405, 720)

@onready var player: Node3D = $Player
@onready var camera: Node3D = $RunnerCamera
@onready var track_spawner: TrackSpawner = $TrackSpawner


## Activates editor-only mobile preview before child nodes initialize in _ready().
func _enter_tree() -> void:
	GameConfig.set_editor_mobile_preview(mobile_preview_in_editor)
	if GameConfig.is_mobile_preview_active():
		_apply_editor_mobile_preview_window()


## Clears the editor-only mobile preview flag when leaving the scene tree.
func _exit_tree() -> void:
	if GameConfig.is_mobile_preview_active():
		GameConfig.set_editor_mobile_preview(false)


## Applies platform-specific runtime optimizations and resets game state on launch.
func _ready() -> void:
	var sun: DirectionalLight3D = get_node_or_null("SunLight") as DirectionalLight3D
	if OS.has_feature("web"):
		if sun != null:
			sun.shadow_enabled = false
		if track_spawner != null:
			track_spawner.initial_chunk_count = 4
		_apply_web_performance_profile()
	elif GameConfig.is_native_mobile():
		# Keep crisp real-time shadows close to the runner while culling distant shadow cost
		if sun != null:
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance = 24.0
			sun.directional_shadow_fade_start = 0.72
	if has_node("/root/GameManager"):
		var gm: Node = get_node("/root/GameManager")
		gm.reset_game()


## Configures WebGL2-friendly 3D resolution scaling, camera clipping, and physics step cap on HTML5.
func _apply_web_performance_profile() -> void:
	Engine.max_physics_steps_per_frame = 4
	if camera is Camera3D:
		(camera as Camera3D).far = 145.0
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.msaa_3d = Viewport.MSAA_DISABLED
		_update_web_3d_scale()
		if not vp.size_changed.is_connected(_update_web_3d_scale):
			vp.size_changed.connect(_update_web_3d_scale)


## Caps internal 3D render height near 680p on high-DPI web viewports while keeping 2D UI razor-sharp.
func _update_web_3d_scale() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var fb_h: float = maxf(float(DisplayServer.window_get_size().y), 1.0)
	var target_scale: float = clampf(680.0 / fb_h, 0.50, 0.85)
	vp.scaling_3d_scale = target_scale


## Resizes the Godot editor playtest window into a portrait mobile aspect ratio.
func _apply_editor_mobile_preview_window() -> void:
	var win: Window = get_window()
	if win == null:
		return
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i(480, 854)
	win.content_scale_factor = 1.0
	if win.is_embedded():
		return
	win.mode = Window.MODE_WINDOWED
	var usable: Rect2i = DisplayServer.screen_get_usable_rect()
	var target: Vector2i = mobile_preview_window_size
	if usable.size.x > 0 and usable.size.y > 0:
		target.x = mini(target.x, usable.size.x)
		target.y = mini(target.y, usable.size.y)
		win.size = target
		win.position = usable.position + (usable.size - target) / 2
	else:
		win.size = target
