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
