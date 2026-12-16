class_name BurnableTree
extends Obstacle
## Lethal tree that can only be cleared from a lane by a flame arrow.

const VFXSpawner = preload("res://scripts/vfx/vfx_spawner.gd")

@export var score_reward: int = 75
@export var destroyed_by: PackedStringArray = ["flame"]

var is_destroyed: bool = false

var _original_layer: int = 0


## Captures the hazard layer and restores the tree whenever a new run starts.
func _ready() -> void:
	super()
	_original_layer = collision_layer
	if has_node("/root/EventBus"):
		var bus: Node = get_node("/root/EventBus")
		bus.game_restarted.connect(restore)


## Returns the arrow types that can burn this tree.
func required_arrow_types() -> PackedStringArray:
	return destroyed_by


## Applies an incoming arrow; returns true when it burned the tree down.
func receive_arrow(arrow_type: String) -> bool:
	if is_destroyed or not (arrow_type in destroyed_by):
		return false
	destroy()
	return true


## A burned tree no longer catches arrows; a standing one sticks them like a dart.
func can_stick_arrow() -> bool:
	return not is_destroyed and super()


## Clears the lane and broadcasts the score reward for the burned tree.
func destroy() -> void:
	if is_destroyed:
		return

	is_destroyed = true
	_clear_stuck_arrows()
	set_deferred("collision_layer", 0)
	hide()
	VFXSpawner.spawn_tree_burn(get_parent(), global_position)
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx_at_world_pos("tree_burn", global_position, 55.0, 2.0)

	if has_node("/root/EventBus"):
		var bus: Node = get_node("/root/EventBus")
		bus.target_destroyed.emit(name, score_reward)


## Re-enables the tree so recycled chunks can present it again.
func restore() -> void:
	if _in_pool:
		return
	is_destroyed = false
	_clear_stuck_arrows()
	call_deferred("_apply_restored_layer")
	show()


## Applies the standing collision layer only if the tree was not parked back into the pool.
func _apply_restored_layer() -> void:
	if _in_pool:
		return
	collision_layer = _original_layer if _original_layer > 0 else GameConfig.LAYER_OBSTACLE


## Parks the tree cleanly in standby RAM without freeing it.
func deactivate_to_pool() -> void:
	is_destroyed = false
	super()


## Immediately restores a pooled tree to full standing collision and visibility.
func activate_from_pool() -> void:
	_in_pool = false
	is_destroyed = false
	_clear_stuck_arrows()
	collision_layer = _original_layer if _original_layer > 0 else GameConfig.LAYER_OBSTACLE
	show()
