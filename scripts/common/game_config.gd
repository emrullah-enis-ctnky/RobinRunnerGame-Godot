class_name GameConfig
extends RefCounted
## Global configuration and gameplay constants for RobinRunner.

# Lane Definitions
const LANE_LEFT: int = -1
const LANE_CENTER: int = 0
const LANE_RIGHT: int = 1

const LANE_WIDTH: float = 2.0
const LANE_POSITIONS: Dictionary = {
	LANE_LEFT: -2.0,
	LANE_CENTER: 0.0,
	LANE_RIGHT: 2.0
}
const LANE_SWITCH_SPEED: float = 14.0

# Player Movement & Physics
const INITIAL_FORWARD_SPEED: float = 12.0
const MAX_FORWARD_SPEED: float = 28.0
const SPEED_ACCELERATION_PER_SECOND: float = 0.08
const JUMP_VELOCITY: float = 7.5
const GRAVITY: float = 22.0

# Ability & Combat Constants
const ARROW_TYPE_NORMAL: String = "normal"
const ARROW_TYPE_FLAME: String = "flame"
const START_AMMO_NORMAL: int = 3
const START_AMMO_FLAME: int = 1
const ARROW_SPEED: float = 40.0
const ARROW_LIFETIME: float = 3.0
const ARROW_SCAN_RANGE: float = 45.0
const ARROW_MUZZLE_HEIGHT: float = 1.0
const SHOOT_DRAW_TIME: float = 0.12
const SHOOT_RELEASE_TIME: float = 0.28
const ARROW_MODEL_LENGTH: float = 0.9
const ARROW_CROSS_SECTION_SCALE: float = 0.4
const BOW_MODEL_LENGTH: float = 0.55
const PICKUP_COLLECT_TIME: float = 0.35

# Grounded Pickup Pose
const PICKUP_TILT_DEGREES: float = 50.0
const PICKUP_TILT_RANGE_DEGREES: float = 15.0
const PICKUP_YAW_RANGE_DEGREES: float = 25.0
const PICKUP_BURY_DEPTH: float = 0.06
const PICKUP_SPAWN_CHANCE: float = 0.35

# Track & World Generation
const CHUNK_LENGTH: float = 30.0
const TRACK_START_OFFSET_Z: float = 12.0
const INITIAL_CHUNKS_COUNT: int = 6
const CHUNK_DESPAWN_DISTANCE_BEHIND: float = 40.0

# Collision Layer Bitmasks (layer 1 -> 1 << 0)
const LAYER_PLAYER: int = 1 << 0
const LAYER_ENVIRONMENT: int = 1 << 1
const LAYER_OBSTACLE: int = 1 << 2
const LAYER_TARGET: int = 1 << 3
const LAYER_PROJECTILE: int = 1 << 4
const LAYER_PICKUP: int = 1 << 5

# Hazard Resolution
const STUMBLE_DURATION: float = 0.6
const STUMBLE_SPEED_FACTOR: float = 0.45
const DAMAGE_WINDOW_DURATION: float = 5.0

# Collectibles & Scoring Constants
const COLLECTIBLE_TYPE_COIN: String = "coin"
const COIN_MODEL_DIAMETER: float = 0.42
const COIN_HOVER_HEIGHT: float = 0.75
const COIN_SPIN_SPEED_DEG: float = 200.0
const COIN_BOB_AMPLITUDE: float = 0.08
const COIN_BOB_SPEED: float = 3.2
const COIN_COLLECT_TIME: float = 0.16
const COIN_SCORE_VALUE: int = 10
const SCORE_PER_METER: float = 1.0
const COMBO_WINDOW_SECONDS: float = 2.5
const COMBO_STEP_COINS: int = 10
const COMBO_MULTIPLIER_STEP: float = 0.10
const COMBO_MAX_MULTIPLIER: float = 2.0
const STUMBLE_SCORE_PENALTY_FACTOR: float = 0.80

# Mobile Touch & Gesture Constants (calibrated to 480x854 mobile portrait baseline)
const TOUCH_SWIPE_MIN_DISTANCE: float = 36.0
const TOUCH_DOUBLE_TAP_MAX_DELAY: float = 0.32
const TOUCH_DOUBLE_TAP_MAX_DISTANCE: float = 72.0
const TOUCH_TAP_MAX_DURATION: float = 0.24

# Editor-only preview toggle (always false in exported Desktop/Web builds and headless runs)
static var _editor_mobile_preview: bool = false


## Returns the 3D X coordinate for a specific lane index.
static func get_lane_x(lane_index: int) -> float:
	return LANE_POSITIONS.get(lane_index, 0.0)


## Clamps lane index to stay within valid lane bounds (-1 to 1).
static func clamp_lane(lane_index: int) -> int:
	return clampi(lane_index, LANE_LEFT, LANE_RIGHT)


## Enables or disables editor-only mobile preview (ignored outside the Godot editor or headless runs).
static func set_editor_mobile_preview(enabled: bool) -> void:
	if not enabled:
		_editor_mobile_preview = false
		return
	if OS.has_feature("editor") and not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		_editor_mobile_preview = true


## Returns true only while previewing mobile mode inside the Godot editor.
static func is_mobile_preview_active() -> bool:
	return _editor_mobile_preview and OS.has_feature("editor") and not OS.has_feature("web")


## Returns true strictly on native Android/iOS hardware (never Desktop, Web, or Editor Preview).
static func is_native_mobile() -> bool:
	if OS.has_feature("web"):
		return false
	return OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")


## Returns true on native mobile platforms (Android/iOS) or during editor-only mobile preview.
static func is_mobile_platform() -> bool:
	if is_mobile_preview_active():
		return true
	return is_native_mobile()


## Returns the top display cutout/status-bar safe inset in canvas units on mobile (0 on Desktop/Web).
static func get_mobile_safe_top_inset(viewport: Viewport) -> float:
	if not is_mobile_platform() or viewport == null:
		return 0.0
	var window_size: Vector2i = DisplayServer.window_get_size()
	if window_size.y <= 0:
		return 0.0
	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	if safe_area.position.y <= 0:
		return 0.0
	var vp_height: float = viewport.get_visible_rect().size.y
	if vp_height <= 0.0:
		return 0.0
	return float(safe_area.position.y) * (vp_height / float(window_size.y))
