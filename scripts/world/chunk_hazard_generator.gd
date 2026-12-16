class_name ChunkHazardGenerator
extends Node3D
## Rebuilds a chunk's hazards with a fresh, always-passable layout on every reuse
## using the shared RAM-resident WorldObjectPool (zero runtime frees/allocations).

const WorldPool = preload("res://scripts/world/world_object_pool.gd")
const _NO_LANE: int = 99

@export var hazard_scenes: Array[PackedScene] = []
@export var row_offsets: Array[float] = [-8.0, -14.0, -20.0, -26.0]
@export var min_rows: int = 2
@export var max_rows: int = 4
@export_range(0.0, 1.0) var double_row_chance: float = 0.35

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _chunk: TrackChunk
var _lane_objects: Node3D
var _pool: WorldPool
var _generated: Array[Node3D] = []
var _lane_usage: Array[int] = [0, 0, 0]


## Finds the owning chunk and binds activation/deactivation to pool-backed hazard placement.
func _ready() -> void:
	_rng.randomize()
	_chunk = _find_chunk()
	if _chunk == null:
		return

	_lane_objects = _chunk.get_node_or_null("LaneObjects")
	_chunk.activated.connect(_generate)
	_chunk.deactivated.connect(_release_active)


## Returns the pooled track chunk this generator belongs to.
func _find_chunk() -> TrackChunk:
	var node: Node = get_parent()
	while node != null:
		if node is TrackChunk:
			return node as TrackChunk
		node = node.get_parent()
	return null


## Returns previous hazards to RAM and repositions a fresh fair set of hazard rows.
func _generate() -> void:
	_release_active()
	if _lane_objects == null or hazard_scenes.is_empty():
		return
	_ensure_pool()

	_lane_usage = [0, 0, 0]
	var rows: Array[float] = _pick_rows()
	var previous_free_lane: int = _NO_LANE

	for row_z in rows:
		if _chunk.global_position.z + row_z > -10.0:
			continue
		var blocked: Array[int] = []
		if _rng.randf() < double_row_chance:
			var free_lane: int = _pick_free_lane(previous_free_lane)
			for lane in range(3):
				if lane != free_lane:
					blocked.append(lane)
			previous_free_lane = free_lane
		else:
			blocked.append(_pick_least_used_lane())
			previous_free_lane = _NO_LANE

		for lane in blocked:
			_lane_usage[lane] += 1
		_spawn_row(blocked, row_z)


## Picks the row count and returns the chosen row depths in travel order.
func _pick_rows() -> Array[float]:
	var candidates: Array[float] = []
	for offset in row_offsets:
		candidates.append(offset)
	_shuffle(candidates)

	var count: int = mini(_rng.randi_range(min_rows, max_rows), candidates.size())
	var chosen: Array[float] = []
	for offset in candidates:
		if chosen.size() >= count:
			break
		chosen.append(offset)

	chosen.sort()
	chosen.reverse()
	return chosen


## Returns the free lane that blocks the two least-used lanes, at most one lane
## away from the previous dense row's free lane.
func _pick_free_lane(previous_free_lane: int) -> int:
	var candidates: Array[int] = []
	if previous_free_lane == _NO_LANE:
		candidates = [0, 1, 2]
	else:
		for lane in range(previous_free_lane - 1, previous_free_lane + 2):
			if lane >= 0 and lane <= 2:
				candidates.append(lane)

	var highest_usage: int = -1
	for lane in candidates:
		highest_usage = maxi(highest_usage, _lane_usage[lane])

	var ties: Array[int] = []
	for lane in candidates:
		if _lane_usage[lane] == highest_usage:
			ties.append(lane)
	return ties[_rng.randi_range(0, ties.size() - 1)]


## Picks the least-used lane so hazards spread evenly across the track.
func _pick_least_used_lane() -> int:
	var lowest_usage: int = _lane_usage.min()
	var ties: Array[int] = []
	for lane in range(3):
		if _lane_usage[lane] == lowest_usage:
			ties.append(lane)
	return ties[_rng.randi_range(0, ties.size() - 1)]


## Acquires and repositions one distinct pooled hazard per blocked lane in the row.
func _spawn_row(blocked_lanes: Array[int], row_z: float) -> void:
	var palette: Array = hazard_scenes.duplicate()
	_shuffle(palette)

	for i in range(blocked_lanes.size()):
		var scene: PackedScene = palette[i % palette.size()]
		var spawn_pos := Vector3(GameConfig.get_lane_x(blocked_lanes[i] - 1), 0.0, row_z)
		var local_xform := Transform3D(Basis.IDENTITY, spawn_pos)
		var hazard: Node3D = null
		if _pool != null:
			hazard = _pool.acquire_instance(scene, _lane_objects, local_xform, false)
		if hazard == null:
			continue
		_generated.append(hazard)


## Returns all active hazards on this chunk to the shared standby pool without freeing them.
func _release_active() -> void:
	if _generated.is_empty():
		return
	_ensure_pool()
	if _pool != null:
		_pool.release_all(_generated)
	else:
		for hazard in _generated:
			if is_instance_valid(hazard):
				hazard.queue_free()
		_generated.clear()


## Resolves the shared WorldObjectPool lazily once the chunk is inside the scene tree.
func _ensure_pool() -> void:
	if _pool != null and is_instance_valid(_pool):
		return
	_pool = WorldPool.resolve_for(_chunk if _chunk != null else self)


## Shuffles an array in place with the chunk-local RNG.
func _shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var swap: Variant = items[i]
		items[i] = items[j]
		items[j] = swap
