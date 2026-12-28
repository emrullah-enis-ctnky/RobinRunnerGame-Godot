class_name ChunkBiomeDecorator
extends Node3D
## Builds dense, chunk-specific biome scenery flush against the trail, plus high overhead
## framing arches, overhanging tree canopies, and woodland stream-bridge crossings.
## All GLB props are recycled in RAM via WorldObjectPool and structural meshes are reused in place.

const GameConfig = preload("res://scripts/common/game_config.gd")
const CurvedWorld = preload("res://scripts/world/curved_world_controller.gd")
const WorldPool = preload("res://scripts/world/world_object_pool.gd")

const TREE_SCENE: PackedScene = preload("res://assets/models/tree.glb")
const TREE_HIGH_SCENE: PackedScene = preload("res://assets/models/tree-high.glb")
const PLANT_SCENE: PackedScene = preload("res://assets/models/plant.glb")
const PATCH_GRASS_SCENE: PackedScene = preload("res://assets/models/patch-grass.glb")
const ROCK_HIGH_SCENE: PackedScene = preload("res://assets/models/rocks-high.glb")
const ROCK_LOW_SCENE: PackedScene = preload("res://assets/models/rocks-low.glb")
const ROCK_RAMP_SCENE: PackedScene = preload("res://assets/models/rocks-ramp.glb")
const STONES_SCENE: PackedScene = preload("res://assets/models/stones.glb")
const TENT_SCENE: PackedScene = preload("res://assets/models/tent.glb")
const BUILDING_STRUCT_SCENE: PackedScene = preload("res://assets/models/building-structure.glb")
const BUILDING_ROOF_SCENE: PackedScene = preload("res://assets/models/building-roof.glb")
const FLAG_SCENE: PackedScene = preload("res://assets/models/flag.glb")
const FENCE_SCENE: PackedScene = preload("res://assets/models/fence.glb")

const CHUNK_LEN: float = 30.0

@export_enum("straight", "forest", "rocky") var biome: String = "straight"

# Shared reusable curved ShaderMaterials across chunks to prevent per-activation shader rebuilds
static var _mat_forest_bank: Material
static var _mat_rocky_bank: Material
static var _mat_meadow_bank: Material
static var _mat_water: Material
static var _mat_wood_rustic: Material
static var _mat_wood_bright: Material

var _chunk: TrackChunk
var _decor_root: Node3D
var _pool: WorldPool
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _is_web: bool = false
var _is_native_mobile: bool = false
var _chunk_curved_once: bool = false

# Active pooled GLB props currently positioned on this chunk
var _pooled_props: Array[Node3D] = []

# Reusable structural meshes built once per chunk (toggled/repositioned without freeing)
var _structure_ready: bool = false
var _full_banks: Array[MeshInstance3D] = []
var _bridge_banks: Array[MeshInstance3D] = []
var _water_mesh_node: MeshInstance3D
var _gateway_root: Node3D
var _gateway_parts: Array[MeshInstance3D] = []


## Attaches BiomeDecor as a child of self and hooks chunk activation/deactivation signals.
func _ready() -> void:
	_rng.randomize()
	_is_web = OS.has_feature("web")
	_is_native_mobile = GameConfig.is_native_mobile()
	_ensure_shared_materials()
	_decor_root = Node3D.new()
	_decor_root.name = "BiomeDecor"
	add_child(_decor_root)

	_chunk = _find_chunk()
	if _chunk != null:
		_chunk.activated.connect(_on_chunk_activated)
		_chunk.deactivated.connect(_release_props)


## Returns all pooled GLB props to RAM and repositions fresh biome scenery on activation.
func _on_chunk_activated() -> void:
	if _decor_root == null or _chunk == null:
		return
	_ensure_pool()
	_ensure_structural_nodes()
	_release_props()
	_hide_structural_nodes()

	if not _chunk_curved_once:
		_chunk_curved_once = true
		CurvedWorld.apply_to_tree(_chunk)
		if _is_web or _is_native_mobile:
			var deck: MeshInstance3D = _chunk.get_node_or_null("Visuals/TrackDeck") as MeshInstance3D
			if deck != null and deck.mesh != null and deck.mesh.get_surface_count() > 0:
				var deck_mat: ShaderMaterial = deck.mesh.surface_get_material(0) as ShaderMaterial
				if deck_mat != null:
					deck_mat.set_shader_parameter("low_quality", true)

	var is_stream_bridge: bool = (biome == "straight" and _chunk.global_position.z < -20.0 and _rng.randf() < 0.45)
	if is_stream_bridge:
		_build_stream_bridge_chunk()
	elif biome == "forest":
		_build_forest_biome()
	elif biome == "rocky":
		_build_rocky_biome()
	else:
		_build_meadow_camp_biome()


## Forest biome: lush mossy banks, dense multi-layer woods, trail-edge bushes, and leaning canopies.
func _build_forest_biome() -> void:
	_show_full_banks(_mat_forest_bank)
	var bush_count: int = 2 if _is_web else (5 if _is_native_mobile else 10)
	var fg_count: int = 3 if _is_web else (5 if _is_native_mobile else 8)
	var bg_count: int = 2 if _is_web else (5 if _is_native_mobile else 10)
	var web_scale_boost: float = 1.14 if _is_web else 1.0

	for side in [-1.0, 1.0]:
		# Trail-edge undergrowth & grass tufts hugging the path
		for b in range(bush_count):
			var p_scene: PackedScene = PLANT_SCENE if b % 3 != 0 else PATCH_GRASS_SCENE
			var pos := Vector3(side * _rng.randf_range(3.35, 5.2), 0.0, -float(b) * (CHUNK_LEN / float(bush_count)) - _rng.randf_range(0.4, 2.0))
			var scl: Vector3 = Vector3.ONE * _rng.randf_range(1.2, 2.2)
			var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
			_place_prop(p_scene, pos, rot, scl)

		# Foreground trees right along the forest trail corridor (some leaning overhead)
		for f in range(fg_count):
			var scene: PackedScene = TREE_HIGH_SCENE if f % 2 == 0 else TREE_SCENE
			var dist_x: float = _rng.randf_range(4.4, 8.8)
			var pos := Vector3(side * dist_x, -0.08, -float(f) * (CHUNK_LEN / float(fg_count)) - _rng.randf_range(0.5, 2.4))
			var scl: Vector3 = Vector3.ONE * _rng.randf_range(2.6, 4.2) * web_scale_boost
			var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
			if dist_x < 6.4 and f % 3 == 0:
				scl = Vector3.ONE * _rng.randf_range(4.0, 4.8)
				rot.z = side * deg_to_rad(_rng.randf_range(11.0, 17.0))
			_place_prop(scene, pos, rot, scl)

		# Deep background forest wall filling out to 28m
		for bg in range(bg_count):
			var bg_scene: PackedScene = TREE_HIGH_SCENE if _rng.randf() < 0.65 else TREE_SCENE
			var pos := Vector3(side * _rng.randf_range(9.5, 27.5), -0.1, -_rng.randf_range(1.0, CHUNK_LEN - 1.0))
			var scl: Vector3 = Vector3.ONE * _rng.randf_range(3.2, 5.2)
			var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
			_place_prop(bg_scene, pos, rot, scl)

	if _rng.randf() < 0.6:
		_show_gateway(-_rng.randf_range(10.0, 20.0), true)


## Rocky biome: canyon earth banks, dense stacked rock cliffs, trailside stones, and canyon gate.
func _build_rocky_biome() -> void:
	_show_full_banks(_mat_rocky_bank)
	var cliff_count: int = 2 if _is_web else (5 if _is_native_mobile else 8)
	var ridge_count: int = 2 if _is_web else (3 if _is_native_mobile else 5)
	var stone_count: int = 2 if _is_web else (4 if _is_native_mobile else 6)
	var pine_count: int = 1 if _is_web else (3 if _is_native_mobile else 5)

	for side in [-1.0, 1.0]:
		# Continuous canyon cliff walls close to the trail
		for r in range(cliff_count):
			var r_scene: PackedScene = ROCK_HIGH_SCENE if r % 2 == 0 else ROCK_RAMP_SCENE
			var pos := Vector3(side * _rng.randf_range(5.0, 11.0), -0.15, -float(r) * (CHUNK_LEN / float(cliff_count)) - _rng.randf_range(0.4, 2.0))
			var scl := Vector3(_rng.randf_range(2.8, 4.4), _rng.randf_range(3.4, 5.8), _rng.randf_range(2.8, 4.4))
			var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
			_place_prop(r_scene, pos, rot, scl)

		# Outer towering rocky ridges
		for rr in range(ridge_count):
			var pos := Vector3(side * _rng.randf_range(12.5, 25.0), -0.2, -_rng.randf_range(1.5, CHUNK_LEN - 1.5))
			var scl := Vector3(_rng.randf_range(3.8, 5.6), _rng.randf_range(4.5, 7.2), _rng.randf_range(3.8, 5.6))
			var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
			_place_prop(ROCK_HIGH_SCENE, pos, rot, scl)

		# Trail-edge boulders, stones & hardy scrub
		for s in range(stone_count):
			var st_scene: PackedScene = STONES_SCENE if s % 2 == 0 else ROCK_LOW_SCENE
			var pos := Vector3(side * _rng.randf_range(3.5, 5.6), 0.0, -float(s) * (CHUNK_LEN / float(stone_count)) - _rng.randf_range(0.5, 2.0))
			var scl: Vector3 = Vector3.ONE * _rng.randf_range(1.3, 2.4)
			var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
			_place_prop(st_scene, pos, rot, scl)

		# Sparse alpine pines perched between canyon cliffs
		for t in range(pine_count):
			var pos := Vector3(side * _rng.randf_range(10.0, 26.0), -0.1, -_rng.randf_range(1.5, CHUNK_LEN - 1.5))
			var scl: Vector3 = Vector3.ONE * _rng.randf_range(2.8, 4.5)
			var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
			_place_prop(TREE_HIGH_SCENE, pos, rot, scl)

	_show_gateway(-15.0, false)


## Straight clearing biome: lush meadow banks, archer camp tents, wooden outpost, fences & treeline.
func _build_meadow_camp_biome() -> void:
	_show_full_banks(_mat_meadow_bank)
	var bush_count: int = 2 if _is_web else (5 if _is_native_mobile else 8)
	var tree_count: int = 3 if _is_web else (6 if _is_native_mobile else 11)

	var camp_side: float = -1.0 if _rng.randf() < 0.5 else 1.0
	# Archer camp tents on one side
	for k in range(2):
		var pos := Vector3(camp_side * _rng.randf_range(6.8, 10.5), -0.05, -6.5 - float(k) * 11.0 - _rng.randf_range(0.0, 3.0))
		var scl: Vector3 = Vector3.ONE * _rng.randf_range(2.2, 2.7)
		var rot := Vector3(0.0, -camp_side * deg_to_rad(_rng.randf_range(35.0, 85.0)), 0.0)
		_place_prop(TENT_SCENE, pos, rot, scl)

	# Wooden watchtower / outpost on opposite side (base + roof pooled directly)
	var outpost_pos := Vector3(-camp_side * _rng.randf_range(7.8, 11.5), -0.05, -_rng.randf_range(11.0, 21.0))
	var outpost_rot := Vector3(0.0, camp_side * deg_to_rad(25.0), 0.0)
	_place_prop(BUILDING_STRUCT_SCENE, outpost_pos, outpost_rot, Vector3.ONE * 2.4)
	_place_prop(BUILDING_ROOF_SCENE, outpost_pos + Vector3(0.0, 2.15, 0.0), outpost_rot, Vector3.ONE * 2.4)

	for side in [-1.0, 1.0]:
		# Trailside flags, rustic wooden fences & plants
		for fl in range(2):
			_place_prop(FLAG_SCENE, Vector3(side * 4.0, 0.0, -7.0 - float(fl) * 14.0), Vector3.ZERO, Vector3.ONE * 1.9)

		for p in range(bush_count):
			var p_scene: PackedScene = PLANT_SCENE if p % 2 == 0 else PATCH_GRASS_SCENE
			var pos := Vector3(side * _rng.randf_range(3.4, 7.5), -0.02, -float(p) * (CHUNK_LEN / float(bush_count)) - _rng.randf_range(0.3, 2.0))
			var scl: Vector3 = Vector3.ONE * _rng.randf_range(1.1, 1.9)
			var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
			_place_prop(p_scene, pos, rot, scl)

		# Dense treeline wrapping behind the camp meadow
		for t in range(tree_count):
			var t_scene: PackedScene = TREE_SCENE if t % 2 == 0 else TREE_HIGH_SCENE
			var pos := Vector3(side * _rng.randf_range(11.0, 27.5), -0.08, -_rng.randf_range(1.0, CHUNK_LEN - 1.0))
			var scl: Vector3 = Vector3.ONE * _rng.randf_range(2.6, 4.6)
			var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
			_place_prop(t_scene, pos, rot, scl)


## Stream-bridge crossing: splits the banks around a shimmering woodland creek beneath the track.
func _build_stream_bridge_chunk() -> void:
	_show_bridge_banks_and_water()
	var boulder_count: int = 1 if _is_web else (2 if _is_native_mobile else 3)
	var tree_count: int = 2 if _is_web else (3 if _is_native_mobile else 4)
	var fence_positions: Array[float] = [-11.5, -18.5] if _is_web else [-10.5, -13.5, -16.5, -19.5]

	for side in [-1.0, 1.0]:
		for z_pos in fence_positions:
			_place_prop(FENCE_SCENE, Vector3(side * 3.45, 0.12, z_pos), Vector3(0.0, PI * 0.5, 0.0), Vector3(1.5, 1.4, 1.2))

		for bank_z in [-7.8, -22.2]:
			for _b in range(boulder_count):
				var pos := Vector3(side * _rng.randf_range(4.5, 18.0), -0.5, bank_z + _rng.randf_range(-1.2, 1.2))
				var scl: Vector3 = Vector3.ONE * _rng.randf_range(1.8, 3.2)
				var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
				_place_prop(ROCK_LOW_SCENE, pos, rot, scl)

			for _tr in range(tree_count):
				var pos := Vector3(side * _rng.randf_range(5.0, 24.0), -0.08, bank_z + (-3.2 if bank_z < -15.0 else 3.2) + _rng.randf_range(-1.8, 1.8))
				var scl: Vector3 = Vector3.ONE * _rng.randf_range(2.8, 4.6)
				var rot := Vector3(0.0, _rng.randf_range(0.0, TAU), 0.0)
				_place_prop(TREE_HIGH_SCENE, pos, rot, scl)

	_show_gateway(-10.0, false)


## Acquires a pooled biome GLB prop and repositions it into _decor_root with zero runtime frees.
func _place_prop(scene: PackedScene, pos: Vector3, rot: Vector3, scl: Vector3) -> void:
	if _pool == null or _decor_root == null:
		return
	var basis := Basis.from_euler(rot).scaled_local(scl)
	var disable_shadows: bool = _is_web or _is_native_mobile
	var prop: Node3D = _pool.acquire_instance(scene, _decor_root, Transform3D(basis, pos), disable_shadows)
	if prop != null:
		_pooled_props.append(prop)


## Builds reusable bank, water, and timber gateway meshes once per chunk (never freed on recycle).
func _ensure_structural_nodes() -> void:
	if _structure_ready:
		return
	_structure_ready = true
	var no_shadow: bool = _is_web or _is_native_mobile

	# Full-length flank banks (forest, rocky, meadow)
	var full_bank_mesh := BoxMesh.new()
	full_bank_mesh.size = Vector3(30.0, 2.8, CHUNK_LEN)
	full_bank_mesh.subdivide_depth = 12
	full_bank_mesh.subdivide_width = 4
	for side in [-1.0, 1.0]:
		var bank := MeshInstance3D.new()
		bank.mesh = full_bank_mesh
		bank.position = Vector3(side * 18.2, -0.05 - 1.4, -CHUNK_LEN * 0.5)
		bank.extra_cull_margin = CurvedWorld.get_cull_margin()
		if no_shadow:
			bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bank.visible = false
		_decor_root.add_child(bank)
		_full_banks.append(bank)

	# Split banks and shimmering creek water (only used by straight chunks)
	if biome == "straight":
		var split_bank_mesh := BoxMesh.new()
		split_bank_mesh.size = Vector3(30.0, 2.8, 9.0)
		split_bank_mesh.subdivide_depth = 4
		split_bank_mesh.subdivide_width = 4
		for start_off in [0.0, 21.0]:
			var cz: float = -(start_off + 4.5)
			for side in [-1.0, 1.0]:
				var bank := MeshInstance3D.new()
				bank.mesh = split_bank_mesh
				bank.material_override = _mat_meadow_bank
				bank.position = Vector3(side * 18.2, -0.05 - 1.4, cz)
				bank.extra_cull_margin = CurvedWorld.get_cull_margin()
				if no_shadow:
					bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bank.visible = false
				_decor_root.add_child(bank)
				_bridge_banks.append(bank)

		var water_mesh := BoxMesh.new()
		water_mesh.size = Vector3(76.0, 0.3, 12.6)
		water_mesh.subdivide_width = 12
		water_mesh.subdivide_depth = 6
		_water_mesh_node = MeshInstance3D.new()
		_water_mesh_node.mesh = water_mesh
		_water_mesh_node.material_override = _mat_water
		_water_mesh_node.position = Vector3(0.0, -1.65, -15.0)
		_water_mesh_node.extra_cull_margin = CurvedWorld.get_cull_margin()
		if no_shadow:
			_water_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_water_mesh_node.visible = false
		_decor_root.add_child(_water_mesh_node)

	# Reusable high-clearance timber framing gateway
	_gateway_root = Node3D.new()
	_gateway_root.name = "FramingGateway"
	_gateway_root.visible = false
	_decor_root.add_child(_gateway_root)

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.45, 4.9, 0.45)
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.position = Vector3(side * 3.75, 2.35, 0.0)
		post.extra_cull_margin = CurvedWorld.get_cull_margin()
		if _is_web:
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gateway_root.add_child(post)
		_gateway_parts.append(post)

	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(8.4, 0.48, 0.55)
	var beam := MeshInstance3D.new()
	beam.mesh = beam_mesh
	beam.position = Vector3(0.0, 4.7, 0.0)
	beam.extra_cull_margin = CurvedWorld.get_cull_margin()
	if _is_web:
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gateway_root.add_child(beam)
	_gateway_parts.append(beam)


func _hide_structural_nodes() -> void:
	for b in _full_banks:
		b.visible = false
	for b in _bridge_banks:
		b.visible = false
	if _water_mesh_node != null:
		_water_mesh_node.visible = false
	if _gateway_root != null:
		_gateway_root.visible = false


func _show_full_banks(bank_mat: Material) -> void:
	for b in _full_banks:
		b.material_override = bank_mat
		b.visible = true


func _show_bridge_banks_and_water() -> void:
	for b in _bridge_banks:
		b.visible = true
	if _water_mesh_node != null:
		_water_mesh_node.visible = true


## Repositions the cached timber gateway along Z and mounts pooled banners atop its posts.
func _show_gateway(z_pos: float, rustic: bool) -> void:
	if _gateway_root == null:
		return
	var wood_mat: Material = _mat_wood_rustic if rustic else _mat_wood_bright
	for part in _gateway_parts:
		part.material_override = wood_mat
	_gateway_root.position = Vector3(0.0, 0.0, z_pos)
	_gateway_root.visible = true
	for side in [-1.0, 1.0]:
		_place_prop(FLAG_SCENE, Vector3(side * 3.75, 4.5, z_pos), Vector3.ZERO, Vector3.ONE * 1.5)


## Returns all active biome GLB props back into the shared standby RAM pool.
func _release_props() -> void:
	if _pooled_props.is_empty():
		return
	_ensure_pool()
	if _pool != null:
		_pool.release_all(_pooled_props)
	else:
		for prop in _pooled_props:
			if is_instance_valid(prop):
				prop.queue_free()
		_pooled_props.clear()


func _ensure_pool() -> void:
	if _pool != null and is_instance_valid(_pool):
		return
	_pool = WorldPool.resolve_for(_chunk if _chunk != null else self)


func _find_chunk() -> TrackChunk:
	var node: Node = get_parent()
	while node != null:
		if node is TrackChunk:
			return node as TrackChunk
		node = node.get_parent()
	return null


static func _ensure_shared_materials() -> void:
	if _mat_forest_bank != null:
		return
	_mat_forest_bank = _make_curved_mat(Color(0.18, 0.39, 0.16), 0.94, 0.0)
	_mat_rocky_bank = _make_curved_mat(Color(0.36, 0.32, 0.26), 0.94, 0.0)
	_mat_meadow_bank = _make_curved_mat(Color(0.24, 0.46, 0.19), 0.94, 0.0)
	_mat_water = _make_curved_mat(Color(0.16, 0.56, 0.78), 0.16, 0.18)
	_mat_wood_rustic = _make_curved_mat(Color(0.32, 0.21, 0.13), 0.88, 0.0)
	_mat_wood_bright = _make_curved_mat(Color(0.42, 0.28, 0.16), 0.86, 0.0)


static func _make_curved_mat(col: Color, rough: float, metal: float) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = CurvedWorld.CURVED_SHADER
	sm.set_shader_parameter("albedo_color", col)
	sm.set_shader_parameter("use_albedo_texture", false)
	sm.set_shader_parameter("roughness", rough)
	sm.set_shader_parameter("metallic", metal)
	sm.set_shader_parameter("emission_color", Color.BLACK)
	sm.set_shader_parameter("emission_energy", 0.0)
	return sm
