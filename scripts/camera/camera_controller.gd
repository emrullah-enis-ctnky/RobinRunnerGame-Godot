class_name RunnerCamera
extends Camera3D
## Dynamic follow camera for RobinRunner with damping, dynamic FOV, and screen shake.

const GameConfig = preload("res://scripts/common/game_config.gd")

@export var target_path: NodePath
@export var follow_offset: Vector3 = Vector3(0.0, 2.8, 4.5)
@export var follow_speed_x: float = 12.0
@export var follow_speed_y: float = 8.0
@export var base_fov: float = 68.0
@export var max_fov: float = 78.0
@export var fov_smooth_speed: float = 4.0
@export var trauma_decay: float = 1.5
@export var max_shake_offset: Vector3 = Vector3(0.25, 0.25, 0.05)
@export var max_shake_angles: Vector3 = Vector3(0.04, 0.04, 0.06)

# Mobile portrait framing profile (strictly unused on Desktop and Web)
@export var mobile_portrait_offset: Vector3 = Vector3(0.0, 3.15, 4.35)
@export var mobile_portrait_pitch_degrees: float = -11.5
@export var mobile_portrait_base_hfov: float = 60.0
@export var mobile_portrait_max_hfov: float = 65.0
@export var mobile_portrait_max_vfov: float = 93.0
@export var mobile_portrait_lateral_follow: float = 0.50

var target: Node3D = null
var trauma: float = 0.0
var base_rotation: Vector3 = Vector3.ZERO
var noise_seed: float = 0.0

var _desktop_base_rotation: Vector3 = Vector3.ZERO
var _desktop_keep_aspect: Camera3D.KeepAspect = Camera3D.KEEP_HEIGHT
var _mobile_portrait_active: bool = false
var _force_mobile_portrait: bool = false
var _viewport_aspect_override: float = -1.0


## Initializes default camera settings, caches base rotation, and hooks to EventBus.
func _ready() -> void:
	current = true
	_desktop_base_rotation = rotation
	_desktop_keep_aspect = keep_aspect
	base_rotation = _desktop_base_rotation
	fov = base_fov

	if not target_path.is_empty():
		target = get_node_or_null(target_path)

	_apply_platform_profile()

	if _mobile_portrait_active and get_viewport() != null:
		get_viewport().size_changed.connect(_on_viewport_size_changed)

	if has_node("/root/EventBus"):
		var bus: Node = get_node("/root/EventBus")
		bus.player_hit_hazard.connect(_on_player_hit_hazard)
		bus.game_restarted.connect(_reset_camera)


## Snaps the camera back to its clean starting framing on run restart.
func _reset_camera() -> void:
	trauma = 0.0
	fov = _get_effective_base_fov()
	rotation = base_rotation
	h_offset = 0.0
	v_offset = 0.0
	var offset: Vector3 = _get_active_follow_offset()
	if is_instance_valid(target):
		var lateral_factor: float = mobile_portrait_lateral_follow if _mobile_portrait_active else 1.0
		global_position = Vector3(
			target.global_position.x * lateral_factor,
			target.global_position.y,
			target.global_position.z
		) + offset
	else:
		global_position = offset


## Updates camera position, dynamic FOV, and screen shake every frame.
func _process(delta: float) -> void:
	_update_tracking(delta)
	_update_dynamic_fov(delta)
	_update_screen_shake(delta)


## Smoothly tracks target position with decoupled axis damping.
func _update_tracking(delta: float) -> void:
	if not is_instance_valid(target):
		return

	var offset: Vector3 = _get_active_follow_offset()
	var lateral_factor: float = mobile_portrait_lateral_follow if _mobile_portrait_active else 1.0

	# Forward Z-axis tracks directly with offset to maintain framing
	var desired_z: float = target.global_position.z + offset.z
	global_position.z = desired_z

	# Lateral X-axis smoothly damps towards target lane (softened on portrait so all 3 lanes stay framed)
	var desired_x: float = target.global_position.x * lateral_factor + offset.x
	global_position.x = lerpf(global_position.x, desired_x, follow_speed_x * delta)

	# Vertical Y-axis smoothly damps jumps and drops
	var desired_y: float = target.global_position.y + offset.y
	global_position.y = lerpf(global_position.y, desired_y, follow_speed_y * delta)


## Scales field of view dynamically based on forward running speed.
func _update_dynamic_fov(delta: float) -> void:
	var speed_ratio: float = 0.0
	if has_node("/root/GameManager"):
		var gm: Node = get_node("/root/GameManager")
		var speed_range: float = GameConfig.MAX_FORWARD_SPEED - GameConfig.INITIAL_FORWARD_SPEED
		if speed_range > 0.0:
			speed_ratio = clampf((gm.current_speed - GameConfig.INITIAL_FORWARD_SPEED) / speed_range, 0.0, 1.0)

	var target_fov: float = lerpf(_get_effective_base_fov(), _get_effective_max_fov(), speed_ratio)
	fov = lerpf(fov, target_fov, fov_smooth_speed * delta)


## Decays trauma and applies screen shake offsets and rotations.
func _update_screen_shake(delta: float) -> void:
	if trauma <= 0.0:
		h_offset = 0.0
		v_offset = 0.0
		rotation = base_rotation
		return

	# Quadratic shake curve (trauma squared for punchy falloff)
	var shake_amount: float = trauma * trauma
	noise_seed += delta * 40.0

	# Pseudo-random oscillation based on sin/cos waves with distinct frequencies
	var shake_x: float = sin(noise_seed * 1.7) * max_shake_offset.x * shake_amount
	var shake_y: float = cos(noise_seed * 2.3) * max_shake_offset.y * shake_amount
	h_offset = shake_x
	v_offset = shake_y

	# Rotational shake
	var rot_pitch: float = sin(noise_seed * 1.3) * max_shake_angles.x * shake_amount
	var rot_yaw: float = cos(noise_seed * 1.9) * max_shake_angles.y * shake_amount
	var rot_roll: float = sin(noise_seed * 2.7) * max_shake_angles.z * shake_amount
	rotation = base_rotation + Vector3(rot_pitch, rot_yaw, rot_roll)

	# Decay trauma over time
	trauma = maxf(trauma - trauma_decay * delta, 0.0)


## Adds shake trauma up to the maximum cap of 1.0.
func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


## Manually assigns target node to track.
func set_target(new_target: Node3D) -> void:
	target = new_target


## Enables or disables mobile portrait framing explicitly (used by automated tests).
func set_mobile_portrait_override(enabled: bool, aspect_override: float = -1.0) -> void:
	_force_mobile_portrait = enabled
	_viewport_aspect_override = aspect_override
	_apply_platform_profile()


## Returns true when the mobile portrait camera profile is active.
func is_mobile_portrait_active() -> bool:
	return _mobile_portrait_active


## Applies mobile portrait framing on mobile platforms while keeping Desktop/Web untouched.
func _apply_platform_profile() -> void:
	_mobile_portrait_active = _force_mobile_portrait or GameConfig.is_mobile_platform()
	if _mobile_portrait_active:
		keep_aspect = Camera3D.KEEP_WIDTH
		base_rotation = Vector3(
			deg_to_rad(mobile_portrait_pitch_degrees),
			_desktop_base_rotation.y,
			_desktop_base_rotation.z
		)
		rotation = base_rotation
		fov = _get_effective_base_fov()
		_reset_camera()
	else:
		keep_aspect = _desktop_keep_aspect
		base_rotation = _desktop_base_rotation
		rotation = base_rotation
		fov = base_fov


## Refreshes portrait FOV cleanly whenever the mobile viewport dimensions settle or change.
func _on_viewport_size_changed() -> void:
	if not _mobile_portrait_active:
		return
	fov = _get_effective_base_fov()


## Returns the active follow offset for the current platform profile.
func _get_active_follow_offset() -> Vector3:
	return mobile_portrait_offset if _mobile_portrait_active else follow_offset


## Computes the base FOV (vertical on Desktop/Web; aspect-safe horizontal on Mobile portrait).
func _get_effective_base_fov() -> float:
	if not _mobile_portrait_active:
		return base_fov
	var aspect: float = _get_portrait_aspect()
	var max_half_tan_v: float = tan(deg_to_rad(mobile_portrait_max_vfov * 0.5))
	var capped_hfov: float = rad_to_deg(2.0 * atan(max_half_tan_v * aspect))
	return minf(mobile_portrait_base_hfov, capped_hfov)


## Computes the top-speed FOV (vertical on Desktop/Web; proportional boost on Mobile portrait).
func _get_effective_max_fov() -> float:
	if not _mobile_portrait_active:
		return max_fov
	var base_h: float = _get_effective_base_fov()
	var boost: float = maxf(0.0, mobile_portrait_max_hfov - mobile_portrait_base_hfov)
	return minf(mobile_portrait_max_hfov, base_h + boost)


## Returns the active portrait viewport width/height aspect ratio.
func _get_portrait_aspect() -> float:
	if _viewport_aspect_override > 0.0:
		return clampf(_viewport_aspect_override, 0.35, 1.0)
	var vp: Viewport = get_viewport()
	if vp != null:
		var rect_size: Vector2 = vp.get_visible_rect().size
		if rect_size.x > 0.0 and rect_size.y > 0.0:
			return clampf(rect_size.x / rect_size.y, 0.35, 1.0)
	return 9.0 / 16.0


## Triggers impactful screen shake when player hits an obstacle.
func _on_player_hit_hazard(_hazard_name: String) -> void:
	add_trauma(0.65)
