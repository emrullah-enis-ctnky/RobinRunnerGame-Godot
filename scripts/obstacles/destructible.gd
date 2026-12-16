class_name Destructible
extends Obstacle
## Shootable hazard that blocks a lane until a projectile destroys it.

const VFXSpawner = preload("res://scripts/vfx/vfx_spawner.gd")

@export var score_reward: int = 50
@export var destroyed_by: PackedStringArray = ["normal"]

var is_destroyed: bool = false


## Restores the target whenever a new run starts.
func _ready() -> void:
	super()
	if has_node("/root/EventBus"):
		var bus: Node = get_node("/root/EventBus")
		bus.game_restarted.connect(restore)


## Clears the lane and broadcasts the score reward for the destroyed target.
func destroy() -> void:
	if is_destroyed:
		return

	is_destroyed = true
	_apply_destroyed_state()
	VFXSpawner.spawn_wood_splinters(get_parent(), global_position + Vector3(0.0, 0.7, 0.0))
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx_at_world_pos("arrow_hit", global_position)

	if has_node("/root/EventBus"):
		var bus: Node = get_node("/root/EventBus")
		bus.target_destroyed.emit(name, score_reward)


## Presents the destroyed state; subclasses override to animate instead of hiding.
func _apply_destroyed_state() -> void:
	set_deferred("collision_layer", 0)
	hide()


## Re-enables the target so recycled chunks can present it again.
func restore() -> void:
	if _in_pool:
		return
	is_destroyed = false
	call_deferred("_apply_restored_layer")
	show()
	_reset_visual_state()


## Applies the target collision layer only if the destructible is still active outside the pool.
func _apply_restored_layer() -> void:
	if _in_pool:
		return
	collision_layer = GameConfig.LAYER_TARGET


## Parks the destructible cleanly in standby RAM without freeing it.
func deactivate_to_pool() -> void:
	is_destroyed = false
	_reset_visual_state()
	super()


## Immediately restores collision, visual pose, and hit state when acquired from pool.
func activate_from_pool() -> void:
	_in_pool = false
	is_destroyed = false
	_clear_stuck_arrows()
	_reset_visual_state()
	collision_layer = GameConfig.LAYER_TARGET
	show()


## Restores any custom destruction presentation; subclasses override as needed.
func _reset_visual_state() -> void:
	pass


## Returns the arrow types that can destroy this target.
func required_arrow_types() -> PackedStringArray:
	return destroyed_by


## Applies an incoming arrow; returns true when it destroyed the target.
func receive_arrow(arrow_type: String) -> bool:
	if arrow_type in destroyed_by:
		destroy()
		return true
	return false
