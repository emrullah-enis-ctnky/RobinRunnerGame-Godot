extends Node
## Automated unit tests for Phase 5: Obstacles & Environmental Hazards.
## Verifies hazard collision layers, destructible targets, duck barriers, and route passability.

const GameConfig = preload("res://scripts/common/game_config.gd")

const OBSTACLE_SCENES = [
	"res://scenes/obstacles/obstacle_stones.tscn",
	"res://scenes/obstacles/obstacle_rocks.tscn",
	"res://scenes/obstacles/obstacle_fence.tscn",
	"res://scenes/obstacles/obstacle_log.tscn",
	"res://scenes/obstacles/obstacle_tree.tscn",
	"res://scenes/obstacles/obstacle_tree_tall.tscn"
]

const DESTRUCTIBLE_SCENES = [
	"res://scenes/obstacles/target_archery.tscn",
	"res://scenes/obstacles/barrier_fragile.tscn"
]

const CHUNK_SCENES = [
	"res://scenes/world/chunks/track_chunk_straight.tscn",
	"res://scenes/world/chunks/track_chunk_forest.tscn",
	"res://scenes/world/chunks/track_chunk_rocky.tscn"
]

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

var _tests_passed: int = 0
var _tests_total: int = 0
var _current_failed: bool = false


func _ready() -> void:
	print("==========================================")
	print("--- Running Obstacle & Hazard Tests ---")
	print("==========================================")

	await _run_all_tests()

	print("==========================================")
	if _tests_passed == _tests_total:
		print("--- ALL OBSTACLE TESTS PASSED (%d/%d) ---" % [_tests_passed, _tests_total])
	else:
		push_error("--- SOME OBSTACLE TESTS FAILED (%d/%d) ---" % [_tests_passed, _tests_total])
	print("==========================================")

	# Quit cleanly on completion
	get_tree().quit(0 if _tests_passed == _tests_total else 1)


func _run_all_tests() -> void:
	_test_static_obstacle_layers()
	await _test_destructible_targets()
	_test_overhead_duck_barrier()
	_test_player_hazard_detector()
	_test_hazard_lethality_profiles()
	_test_hazard_visual_collider_alignment()
	_test_lethal_hit_resolution()
	_test_arch_head_bump_feedback()
	await _test_play_again_no_phantom_death()
	await _test_chunk_route_passability()


## Verifies every static hazard sits on the obstacle layer with a real collider.
func _test_static_obstacle_layers() -> void:
	_start_test("Static Obstacle Collision Layers")

	for path in OBSTACLE_SCENES:
		var scene: PackedScene = load(path)
		_assert(scene != null, "%s must load." % path)
		if scene == null:
			continue

		var obstacle: StaticBody3D = scene.instantiate() as StaticBody3D
		_assert(obstacle != null, "%s must instantiate a StaticBody3D." % path)
		if obstacle == null:
			continue

		add_child(obstacle)
		_assert(obstacle.collision_layer == GameConfig.LAYER_OBSTACLE,
			"%s must sit on LAYER_OBSTACLE." % path)
		_assert(obstacle.collision_mask == 0,
			"%s must not scan any collision mask." % path)
		_assert(obstacle.is_in_group("obstacle"),
			"%s must join the obstacle group." % path)
		_assert(obstacle.has_method("get_hazard_type"),
			"%s must expose get_hazard_type()." % path)
		_assert(_first_collision_shape(obstacle) != null,
			"%s must define a collision shape." % path)
		obstacle.queue_free()

	_end_test("Static Obstacle Collision Layers")


## Verifies destructible targets report their reward and can be revived.
func _test_destructible_targets() -> void:
	_start_test("Destructible Targets & Fragile Barriers")

	for path in DESTRUCTIBLE_SCENES:
		var scene: PackedScene = load(path)
		_assert(scene != null, "%s must load." % path)
		if scene == null:
			continue

		var target: StaticBody3D = scene.instantiate() as StaticBody3D
		_assert(target != null, "%s must instantiate a StaticBody3D." % path)
		if target == null:
			continue

		add_child(target)
		_assert(target.collision_layer == GameConfig.LAYER_TARGET,
			"%s must sit on LAYER_TARGET." % path)
		_assert(target.is_in_group("obstacle") and target.is_in_group("destructible"),
			"%s must join the obstacle and destructible groups." % path)
		_assert(_first_collision_shape(target) != null,
			"%s must define a collision shape." % path)
		target.queue_free()

	var reward: Dictionary = {"target_name": "", "score": 0}
	if has_node("/root/EventBus"):
		var bus: Node = get_node("/root/EventBus")
		bus.target_destroyed.connect(func(target_name: String, score: int) -> void:
			reward["target_name"] = target_name
			reward["score"] = score
		)

	var archery: StaticBody3D = load(DESTRUCTIBLE_SCENES[0]).instantiate() as StaticBody3D
	add_child(archery)
	var expected_reward: int = archery.score_reward

	archery.destroy()
	_assert(archery.is_destroyed, "destroy() must flag the target as destroyed.")
	_assert(not archery.visible, "destroy() must hide the target.")
	_assert(reward["score"] == expected_reward,
		"destroy() must report the configured score reward.")
	_assert(reward["target_name"] == str(archery.name),
		"destroy() must report the target name.")

	# The collision layer is cleared deferred, so give the physics server a frame
	await get_tree().process_frame
	_assert(archery.collision_layer == 0,
		"destroy() must stop the target from detecting the player.")

	archery.restore()
	await get_tree().process_frame
	_assert(not archery.is_destroyed and archery.visible, "restore() must revive the target.")
	_assert(archery.collision_layer == GameConfig.LAYER_TARGET,
		"restore() must return the target to LAYER_TARGET.")

	archery.queue_free()
	_end_test("Destructible Targets & Fragile Barriers")


## Verifies the overhead arch exposes a beam the player must duck under.
func _test_overhead_duck_barrier() -> void:
	_start_test("Overhead Duck Barrier")

	var arch: Node3D = load("res://scenes/world/props/overhead_arch.tscn").instantiate() as Node3D
	add_child(arch)

	var body: StaticBody3D = arch.get_node_or_null("HazardBody") as StaticBody3D
	_assert(body != null, "The overhead arch must expose a HazardBody.")
	if body != null:
		_assert(body.collision_layer == GameConfig.LAYER_OBSTACLE,
			"The arch beam must sit on LAYER_OBSTACLE.")
		_assert(body.is_in_group("overhead_barrier"),
			"The arch beam must join the overhead_barrier group.")

		var shape: CollisionShape3D = _first_collision_shape(body)
		_assert(shape != null, "The arch beam must define a collision shape.")
		if shape != null:
			var beam_bottom: float = shape.position.y - _shape_height(shape) * 0.5
			_assert(beam_bottom > 1.0,
				"The beam must hang above ducking height (bottom %.2f)." % beam_bottom)

	arch.queue_free()
	_end_test("Overhead Duck Barrier")


## Verifies the player detector covers hazards and shrinks while ducking.
func _test_player_hazard_detector() -> void:
	_start_test("Player Hazard Detector & Duck Profile")

	var player: CharacterBody3D = PLAYER_SCENE.instantiate() as CharacterBody3D
	add_child(player)

	var detector: Area3D = player.get_node_or_null("HazardDetector") as Area3D
	_assert(detector != null, "The player must carry a HazardDetector area.")
	if detector != null:
		_assert(detector.collision_mask == GameConfig.LAYER_OBSTACLE | GameConfig.LAYER_TARGET,
			"The detector mask must cover obstacles and targets.")

	_assert(player.collision_mask == GameConfig.LAYER_ENVIRONMENT,
		"The player body must only collide with the environment.")

	var hazard_shape: CollisionShape3D = player.get_node_or_null("HazardDetector/CollisionShape3D")
	_assert(hazard_shape != null, "The detector must define a collision shape.")
	if hazard_shape != null:
		var standing_top: float = hazard_shape.position.y + _shape_height(hazard_shape) * 0.5
		player.duck()
		var ducking_top: float = hazard_shape.position.y + _shape_height(hazard_shape) * 0.5
		_assert(standing_top > 1.2 and ducking_top < 1.0,
			"Ducking must shrink the hazard silhouette (standing %.2f, ducking %.2f)." % [standing_top, ducking_top])

	player.queue_free()
	_end_test("Player Hazard Detector & Duck Profile")


## Verifies trees and the ladder barrier declare a lethal profile while logs and low hazards stay forgiving.
func _test_hazard_lethality_profiles() -> void:
	_start_test("Hazard Lethality Profiles")

	var lethal_paths: Array = [
		"res://scenes/obstacles/obstacle_tree.tscn",
		"res://scenes/obstacles/obstacle_tree_tall.tscn",
		"res://scenes/obstacles/barrier_fragile.tscn"
	]
	var forgiving_paths: Array = [
		"res://scenes/obstacles/obstacle_stones.tscn",
		"res://scenes/obstacles/obstacle_rocks.tscn",
		"res://scenes/obstacles/obstacle_fence.tscn",
		"res://scenes/obstacles/obstacle_log.tscn"
	]

	for path in lethal_paths:
		var obstacle: StaticBody3D = load(path).instantiate() as StaticBody3D
		add_child(obstacle)
		_assert(obstacle.is_lethal_hazard(),
			"%s must end the run on a single contact." % path)
		obstacle.queue_free()

	for path in forgiving_paths:
		var obstacle: StaticBody3D = load(path).instantiate() as StaticBody3D
		add_child(obstacle)
		_assert(not obstacle.is_lethal_hazard(),
			"%s must stay forgiving and stagger on the first contact." % path)
		obstacle.queue_free()

	# Archery target is lethal head-on, but forgiving (stumble) when feet graze the top during a jump
	var target: StaticBody3D = load("res://scenes/obstacles/target_archery.tscn").instantiate() as StaticBody3D
	add_child(target)
	target.global_position = Vector3.ZERO
	_assert(target.is_lethal_for_player(Vector3(0.0, 0.0, 0.0)),
		"ArcheryTarget must be lethal on head-on ground contact.")
	_assert(not target.is_lethal_for_player(Vector3(0.0, 0.9, 0.0)),
		"ArcheryTarget must only stumble when player feet graze the top during a jump.")
	target.queue_free()

	# Ladder barrier is lethal head-on, but grazing the top stumbles the runner and rapidly topples it
	var ladder: StaticBody3D = load("res://scenes/obstacles/barrier_fragile.tscn").instantiate() as StaticBody3D
	add_child(ladder)
	ladder.global_position = Vector3.ZERO
	_assert(ladder.is_lethal_for_player(Vector3(0.0, 0.0, 0.0)),
		"TopplingBarrier must be lethal on head-on ground contact.")
	_assert(not ladder.is_lethal_for_player(Vector3(0.0, 0.95, 0.0)),
		"TopplingBarrier must only stumble when player feet graze the top during a jump.")
	ladder.on_player_graze()
	_assert(ladder._falling and ladder._angular_speed >= 5.0 and ladder._collision_cleared,
		"TopplingBarrier.on_player_graze() must rapidly topple the ladder and clear collision.")
	ladder.queue_free()

	_end_test("Hazard Lethality Profiles")


## Verifies each hazard's visible mesh is centred on its collider, so a player can never
## run through the visible geometry (a misaligned log once left its collider in another lane).
func _test_hazard_visual_collider_alignment() -> void:
	_start_test("Hazard Visual & Collider Alignment")

	var all_paths: Array = OBSTACLE_SCENES + DESTRUCTIBLE_SCENES
	for path in all_paths:
		var obstacle: StaticBody3D = load(path).instantiate() as StaticBody3D
		add_child(obstacle)

		var shape_node: CollisionShape3D = _first_collision_shape(obstacle)
		var mesh_instance: MeshInstance3D = _first_mesh_instance(obstacle)
		if shape_node != null and mesh_instance != null:
			var mesh_center: Vector3 = (mesh_instance.global_transform * mesh_instance.get_aabb()).get_center()
			var shape_center: Vector3 = shape_node.global_position
			_assert(absf(mesh_center.x - shape_center.x) <= 0.3,
				"%s visual must align with its collider on X (mesh %.2f, collider %.2f)." % [path, mesh_center.x, shape_center.x])
			_assert(absf(mesh_center.z - shape_center.z) <= 0.3,
				"%s visual must align with its collider on Z (mesh %.2f, collider %.2f)." % [path, mesh_center.z, shape_center.z])

		obstacle.queue_free()

	_end_test("Hazard Visual & Collider Alignment")


## Verifies lethal hazards end the run instantly and that a second forgiving contact
## inside the damage window is fatal.
func _test_lethal_hit_resolution() -> void:
	_start_test("Lethal Hit Resolution & Damage Window")

	var player: CharacterBody3D = PLAYER_SCENE.instantiate() as CharacterBody3D
	add_child(player)

	player.take_hit("tree", true)
	_assert(not player.can_control, "A lethal hit must end the run immediately.")
	_assert(not player.is_stumbling, "A lethal hit must not leave the player staggering.")

	# A lethal hit inside the damage window must still be fatal
	player.reset_player()
	player.take_hit("rocks", false)
	_assert(player.is_stumbling, "A forgiving hazard must stagger the player first.")
	player.take_hit("tree", true)
	_assert(not player.can_control, "A lethal hit must remain fatal inside the damage window.")

	# A forgiving hazard must not kill on its first contact
	player.reset_player()
	player.take_hit("rocks", false)
	_assert(player.can_control and player.is_stumbling and player.is_vulnerable,
		"A forgiving hazard must stagger and open the damage window without ending the run.")

	# A second forgiving contact inside the window must end the run
	player.take_hit("rocks", false)
	_assert(not player.can_control, "A second forgiving contact inside the damage window must be fatal.")

	player.queue_free()
	_end_test("Lethal Hit Resolution & Damage Window")


## Verifies a ground stagger reads as a forward tip (or the baked hit clip) while an
## arch hit always recoils the runner backward as a head bump.
func _test_arch_head_bump_feedback() -> void:
	_start_test("Overhead Arch Head-Bump Feedback")

	var player: CharacterBody3D = PLAYER_SCENE.instantiate() as CharacterBody3D
	add_child(player)

	player.take_hit("rocks", false)
	if player.stumble_animates:
		_assert(is_zero_approx(player.visual_model.rotation.x),
			"The hit clip must drive a ground stagger instead of a manual tilt (got %.2f)." % player.visual_model.rotation.x)
	else:
		_assert(player.visual_model.rotation.x < 0.0,
			"A ground hazard must tip the runner forward when no hit clip exists (got %.2f)." % player.visual_model.rotation.x)

	player.reset_player()
	player.take_hit("overhead_barrier", false)
	var arch_tilt: float = player.visual_model.rotation.x
	_assert(arch_tilt > 0.0,
		"An arch hit must recoil the runner backward as a head bump (got %.2f)." % arch_tilt)

	player.queue_free()
	_end_test("Overhead Arch Head-Bump Feedback")


## Verifies dying on a lethal hazard and pressing Play Again cannot trigger a phantom death during countdown.
func _test_play_again_no_phantom_death() -> void:
	_start_test("Play Again No Phantom Death")

	var gm: Node = get_node("/root/GameManager")
	var bus: Node = get_node("/root/EventBus")
	var player: CharacterBody3D = PLAYER_SCENE.instantiate() as CharacterBody3D
	add_child(player)
	var tree_scene: PackedScene = load("res://scenes/obstacles/obstacle_tree.tscn")
	var tree: StaticBody3D = tree_scene.instantiate() as StaticBody3D
	add_child(tree)

	gm.start_game()
	await get_tree().process_frame
	player._on_hazard_body_entered(tree)
	_assert(not player.can_control and gm.current_state == gm.GameState.GAME_OVER,
		"Lethal hazard contact during PLAYING must kill the runner.")

	# Simulate Play Again: reset to READY and emit game_restarted while countdown runs
	gm.reset_game()
	bus.game_restarted.emit()
	player._on_hazard_body_entered(tree)
	_assert(player.can_control and gm.current_state == gm.GameState.READY,
		"Hazard overlaps during READY/countdown after Play Again must never kill the runner.")

	await get_tree().process_frame
	gm.start_game()
	_assert(player.hazard_detector.monitoring,
		"HazardDetector monitoring must re-arm cleanly once PLAYING resumes.")

	tree.queue_free()
	player.queue_free()
	gm.reset_game()
	_end_test("Play Again No Phantom Death")


## Verifies every generated chunk layout keeps a passable route with a sensible hazard count.
func _test_chunk_route_passability() -> void:
	_start_test("Chunk Hazard Rows & Route Passability")

	for path in CHUNK_SCENES:
		var scene: PackedScene = load(path)
		_assert(scene != null, "%s must load." % path)
		if scene == null:
			continue

		var chunk: Node3D = scene.instantiate() as Node3D
		_assert(chunk != null, "%s must instantiate a Node3D." % path)
		if chunk == null:
			continue

		add_child(chunk)

		# Re-activate repeatedly downrange (past the Z>-10m spawn safe zone) so all rows are inspected.
		for _iteration in range(30):
			chunk.activate(Vector3(0.0, 0.0, -30.0))
			await get_tree().process_frame
			_assert_chunk_layout(chunk, path)

		chunk.queue_free()

	_end_test("Chunk Hazard Rows & Route Passability")


## Groups one generated layout into hazard rows and asserts the route stays reachable.
func _assert_chunk_layout(chunk: Node3D, path: String) -> void:
	var rows: Dictionary = {}
	for node in chunk.find_children("*", "Node3D", true, false):
		# The arch body lives in its own group but still occupies a lane.
		if not (node.is_in_group("obstacle") or node.is_in_group("overhead_barrier")):
			continue
		var local: Vector3 = chunk.to_local(node.global_position)
		var row_index: int = int(round(local.z / GameConfig.LANE_WIDTH))
		var lane_index: int = int(round(local.x / GameConfig.LANE_WIDTH))
		if not rows.has(row_index):
			rows[row_index] = []
		rows[row_index].append(lane_index)

	_assert(rows.size() >= 2 and rows.size() <= 4,
		"%s must place 2-4 hazard rows per chunk (got %d)." % [path, rows.size()])

	var row_order: Array = rows.keys()
	row_order.sort()
	row_order.reverse()

	var lanes: Array = [GameConfig.LANE_LEFT, GameConfig.LANE_CENTER, GameConfig.LANE_RIGHT]
	var lane_usage: Dictionary = {}
	var blocked_total: int = 0
	var previous_dense_free: int = 99
	for row_index in row_order:
		var blocked_lanes: Array = rows[row_index]
		_assert(blocked_lanes.size() < 3,
			"%s must never block all three lanes in one row." % path)

		for lane in blocked_lanes:
			lane_usage[lane] = lane_usage.get(lane, 0) + 1
		blocked_total += blocked_lanes.size()

		var free_lanes: Array = []
		for lane in lanes:
			if not blocked_lanes.has(lane):
				free_lanes.append(lane)
		_assert(free_lanes.size() >= 1,
			"%s row at z=%.0f must leave a clear lane (free: %d)." % [path, float(row_index) * GameConfig.LANE_WIDTH, free_lanes.size()])

		if blocked_lanes.size() >= 2:
			if previous_dense_free != 99 and free_lanes.size() == 1:
				_assert(absi(free_lanes[0] - previous_dense_free) <= 1,
					"%s dense rows must not force a two-lane jump." % path)
			previous_dense_free = free_lanes[0] if free_lanes.size() == 1 else 99
		else:
			previous_dense_free = 99

	# Once there are enough hazards, none of the three lanes may stay empty.
	if blocked_total >= 3:
		for lane in lanes:
			_assert(lane_usage.get(lane, 0) > 0,
				"%s must spread hazards across all three lanes (lane %d unused)." % [path, lane])


## Returns the first collision shape directly owned by a physics body.
func _first_collision_shape(body: Node) -> CollisionShape3D:
	for child in body.get_children():
		if child is CollisionShape3D:
			return child
	return null


## Returns the first mesh instance found beneath a hazard's visual tree.
func _first_mesh_instance(body: Node) -> MeshInstance3D:
	for node in body.find_children("*", "MeshInstance3D", true, false):
		return node as MeshInstance3D
	return null


## Returns the effective world height of a collision shape after node scaling.
func _shape_height(collision_shape: CollisionShape3D) -> float:
	var shape: Shape3D = collision_shape.shape
	if shape is BoxShape3D:
		return (shape as BoxShape3D).size.y * collision_shape.scale.y
	if shape is CapsuleShape3D:
		return (shape as CapsuleShape3D).height * collision_shape.scale.y
	return 0.0


func _start_test(test_name: String) -> void:
	_tests_total += 1
	_current_failed = false
	print("[TEST] %s..." % test_name)


func _end_test(test_name: String) -> void:
	if _current_failed:
		print("  -> %s FAILED." % test_name)
	else:
		_tests_passed += 1
		print("  -> %s passed." % test_name)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_current_failed = true
		push_error("ASSERTION FAILED: " + message)
