class_name WorldObjectPool
extends Node3D
## Shared RAM-resident object pool for hazards, coins, and biome props across all platforms.
## Keeps scenes allocated in memory and repositions them across chunks with zero runtime frees.

const CurvedWorld = preload("res://scripts/world/curved_world_controller.gd")

const POOL_NODE_NAME: String = "WorldObjectPool"
const STANDBY_POSITION: Vector3 = Vector3(0.0, -1000.0, 0.0)

var _standby_root: Node3D
# Maps PackedScene -> Array[Node3D] of parked instances ready for immediate reuse
var _available: Dictionary = {}
# Maps Node instance_id -> owning PackedScene for O(1) release lookup
var _instance_scene: Dictionary = {}
# Tracks peak allocated count per PackedScene and lifetime stats
var _allocated_per_scene: Dictionary = {}
var total_allocations: int = 0
var total_recycles: int = 0


## Creates the off-screen disabled standby container that holds parked instances in RAM.
func _ready() -> void:
	_ensure_standby_root()


## Resolves the shared WorldObjectPool owned by an ancestor (TrackSpawner), or creates one for tests.
static func resolve_for(node: Node) -> WorldObjectPool:
	if node == null:
		return null

	var cursor: Node = node.get_parent()
	while cursor != null:
		var existing: Node = cursor.get_node_or_null(POOL_NODE_NAME)
		if existing != null and existing.has_method("acquire_instance"):
			return existing as WorldObjectPool
		cursor = cursor.get_parent()

	# Isolated chunk test fallback: attach to the chunk's parent (never inside the chunk itself)
	var host: Node = node.get_parent()
	while host != null and host is TrackChunk:
		host = host.get_parent()
	if host == null:
		return null

	var existing_host_pool: Node = host.get_node_or_null(POOL_NODE_NAME)
	if existing_host_pool != null and existing_host_pool.has_method("acquire_instance"):
		return existing_host_pool as WorldObjectPool

	var pool: WorldObjectPool = WorldObjectPool.new()
	pool.name = POOL_NODE_NAME
	host.add_child(pool)
	return pool


## Pre-allocates a batch of instances for a scene into the standby pool before gameplay begins.
func prewarm(scene: PackedScene, count: int, disable_shadows: bool = false) -> void:
	if scene == null or count <= 0:
		return
	_ensure_standby_root()

	var current_total: int = int(_allocated_per_scene.get(scene, 0))
	var needed: int = count - current_total
	if needed <= 0:
		return

	var bucket: Array = _get_bucket(scene)
	for _i in range(needed):
		var inst: Node3D = _instantiate_for_pool(scene, disable_shadows)
		if inst == null:
			break
		_standby_root.add_child(inst)
		_prepare_new_instance_materials(inst, disable_shadows)
		_deactivate_node(inst)
		inst.transform = Transform3D.IDENTITY
		bucket.append(inst)


## Acquires a RAM-resident instance of scene, repositions it under target_parent, and activates it.
func acquire_instance(
	scene: PackedScene,
	target_parent: Node3D,
	local_transform: Transform3D,
	disable_shadows: bool = false
) -> Node3D:
	if scene == null or target_parent == null:
		return null
	_ensure_standby_root()

	var bucket: Array = _get_bucket(scene)
	var inst: Node3D = null

	while not bucket.is_empty():
		var candidate = bucket.pop_back()
		if is_instance_valid(candidate) and candidate is Node3D:
			inst = candidate as Node3D
			total_recycles += 1
			break

	var is_new: bool = false
	if inst == null:
		inst = _instantiate_for_pool(scene, disable_shadows)
		if inst == null:
			return null
		is_new = true

	var old_parent: Node = inst.get_parent()
	if old_parent != null and old_parent != target_parent:
		old_parent.remove_child(inst)
	if inst.get_parent() != target_parent:
		target_parent.add_child(inst)

	if is_new:
		_prepare_new_instance_materials(inst, disable_shadows)

	inst.transform = local_transform
	_activate_node(inst, local_transform.origin)
	return inst


## Returns an active instance to the off-screen standby pool without freeing it from RAM.
func release_instance(inst: Node3D) -> void:
	if not is_instance_valid(inst):
		return
	_ensure_standby_root()

	var key: int = inst.get_instance_id()
	if not _instance_scene.has(key):
		return
	var scene: PackedScene = _instance_scene[key] as PackedScene
	if scene == null:
		return

	_deactivate_node(inst)

	var old_parent: Node = inst.get_parent()
	if old_parent != null and old_parent != _standby_root:
		old_parent.remove_child(inst)
	if inst.get_parent() != _standby_root:
		_standby_root.add_child(inst)

	inst.transform = Transform3D.IDENTITY
	var bucket: Array = _get_bucket(scene)
	if not bucket.has(inst):
		bucket.append(inst)


## Releases an array of instances back into RAM and clears the caller's list.
func release_all(nodes: Array[Node3D]) -> void:
	for inst in nodes:
		release_instance(inst)
	nodes.clear()


## Returns how many standby instances are currently parked for a given scene.
func get_available_count(scene: PackedScene) -> int:
	if not _available.has(scene):
		return 0
	return (_available[scene] as Array).size()


## Returns the total allocated high-water mark for a given scene.
func get_allocated_count(scene: PackedScene) -> int:
	return int(_allocated_per_scene.get(scene, 0))


func _ensure_standby_root() -> void:
	if _standby_root != null and is_instance_valid(_standby_root):
		return
	_standby_root = Node3D.new()
	_standby_root.name = "StandbyRoot"
	_standby_root.position = STANDBY_POSITION
	_standby_root.visible = false
	_standby_root.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_standby_root)


func _get_bucket(scene: PackedScene) -> Array:
	if not _available.has(scene):
		_available[scene] = []
	return _available[scene] as Array


func _instantiate_for_pool(scene: PackedScene, _disable_shadows: bool) -> Node3D:
	var inst: Node3D = scene.instantiate() as Node3D
	if inst == null:
		return null
	_instance_scene[inst.get_instance_id()] = scene
	_allocated_per_scene[scene] = int(_allocated_per_scene.get(scene, 0)) + 1
	total_allocations += 1
	return inst


## Applies curved shader conversion and optional shadow disabling once on first allocation.
func _prepare_new_instance_materials(inst: Node3D, disable_shadows: bool) -> void:
	CurvedWorld.apply_to_tree(inst)
	if disable_shadows:
		_disable_shadows_recursive(inst)


## Activates a node and any nested Obstacle/CoinPickup components after repositioning.
func _activate_node(node: Node3D, spawn_pos: Vector3) -> void:
	node.process_mode = Node.PROCESS_MODE_INHERIT
	node.visible = true
	if node.has_method("activate_at"):
		node.activate_at(spawn_pos)
	elif node.has_method("activate_from_pool"):
		node.activate_from_pool()
	_activate_descendants(node, spawn_pos)


func _activate_descendants(node: Node, spawn_pos: Vector3) -> void:
	for child in node.get_children():
		if child.has_method("activate_at"):
			child.activate_at(spawn_pos)
		elif child.has_method("activate_from_pool"):
			child.activate_from_pool()
		_activate_descendants(child, spawn_pos)


## Parks a node and any nested Obstacle/CoinPickup components cleanly in standby RAM.
func _deactivate_node(node: Node3D) -> void:
	if node.has_method("deactivate_for_pool"):
		node.deactivate_for_pool()
	elif node.has_method("deactivate_to_pool"):
		node.deactivate_to_pool()
	_deactivate_descendants(node)
	node.visible = false
	node.process_mode = Node.PROCESS_MODE_DISABLED


func _deactivate_descendants(node: Node) -> void:
	for child in node.get_children():
		if child.has_method("deactivate_for_pool"):
			child.deactivate_for_pool()
		elif child.has_method("deactivate_to_pool"):
			child.deactivate_to_pool()
		_deactivate_descendants(child)


func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_shadows_recursive(child)
