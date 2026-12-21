class_name ChunkManager
extends Node3D

## Verwaltet prozedurale Smooth-Surface-Nets-Chunks (Umbrakar: Hollow, Phase 3.5).
## WorkerThreadPool-Streaming mit Ruckel-Fix (MAX_COMMITS_PER_FRAME = 1, vorkalkulierte Kollision),
## Triplanar-PBR-Shader, echte 3D-Props (MultiMesh) & glattes Graben/Aufbauen (sculpt_sphere).

signal chunk_loaded(coord: Vector2i)

const CHUNK_SIZE := 16
const CHUNK_HEIGHT := 256
const COLLISION_RADIUS := 2
const PRECOMPUTE_COL_RADIUS := 4
const MAX_CONCURRENT_JOBS := 4
const MAX_COMMITS_PER_FRAME := 1

var generator: TerrainGenerator = null
var delta_storage: DeltaStorage = null
var target_render_distance: int = 10
var override_render_distance: int = -1
var water_level_offset: float = 0.0

var _terrain_mat: ShaderMaterial = null
var _water_mat: ShaderMaterial = null

var _chunks: Dictionary = {} # Vector2i -> Dictionary
var _queued_set: Dictionary = {}
var _pending_queue: Array[Vector2i] = []
var _inflight_tasks: Array[int] = []
var _completed_results: Array[Dictionary] = []
var _results_mutex := Mutex.new()
var _last_player_chunk := Vector2i(999999, 999999)
var _shutting_down: bool = false
var _initialized: bool = false


func _ready() -> void:
	var ss := get_node_or_null("/root/SettingsStore")
	if ss != null:
		ss.settings_changed.connect(_on_settings_changed)


func _exit_tree() -> void:
	shutdown()


func _ensure_materials() -> void:
	if _terrain_mat == null:
		var t_shader := load("res://shaders/hollow_terrain.gdshader") as Shader
		_terrain_mat = ShaderMaterial.new()
		_terrain_mat.shader = t_shader
		_terrain_mat.set_shader_parameter("u_water_level", float(TerrainGenerator.SEA_LEVEL) + water_level_offset)
		_terrain_mat.set_shader_parameter("u_snow_line", 112.0)
	if _water_mat == null:
		var w_shader := load("res://shaders/hollow_water.gdshader") as Shader
		_water_mat = ShaderMaterial.new()
		_water_mat.shader = w_shader


func initialize_world(seed_str: String, p_delta_storage: DeltaStorage, spawn_pos: Vector3, custom_radius: int = -1) -> void:
	shutdown()
	_shutting_down = false
	_ensure_materials()
	generator = TerrainGenerator.new(seed_str)
	delta_storage = p_delta_storage
	override_render_distance = custom_radius
	var ss := get_node_or_null("/root/SettingsStore")
	var default_dist := int(ss.render_distance_chunks) if ss != null else 10
	target_render_distance = custom_radius if custom_radius > 0 else default_dist

	var start_chunk := world_to_chunk(spawn_pos)
	_last_player_chunk = start_chunk

	# Sofortige 3x3-Startzone garantieren, damit der Spieler auf festem glattem Boden steht
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := Vector2i(start_chunk.x + dx, start_chunk.y + dz)
			var res := _generate_and_mesh_chunk(c, true)
			_commit_chunk_result(res)

	_initialized = true
	_refresh_chunk_targets(start_chunk)


func shutdown() -> void:
	_shutting_down = true
	for task_id in _inflight_tasks:
		WorkerThreadPool.wait_for_task_completion(task_id)
	_inflight_tasks.clear()
	_results_mutex.lock()
	_completed_results.clear()
	_results_mutex.unlock()
	_pending_queue.clear()
	_queued_set.clear()
	for rec in _chunks.values():
		var root_node: Node3D = rec.get("node", null)
		if root_node != null and is_instance_valid(root_node):
			root_node.queue_free()
	_chunks.clear()
	_initialized = false


func update_player_position(player_pos: Vector3) -> void:
	if not _initialized or _shutting_down:
		return
	var pc := world_to_chunk(player_pos)
	if pc != _last_player_chunk:
		_last_player_chunk = pc
		_update_collision_bubble(pc)
		_refresh_chunk_targets(pc)


func _process(_delta: float) -> void:
	if not _initialized or _shutting_down:
		return

	# Abgeschlossene Worker-Tasks aufraeumen
	var remaining_tasks: Array[int] = []
	for tid in _inflight_tasks:
		if WorkerThreadPool.is_task_completed(tid):
			WorkerThreadPool.wait_for_task_completion(tid)
		else:
			remaining_tasks.append(tid)
	_inflight_tasks = remaining_tasks

	# Ruckel-Fix: maximal 1 Chunk-Commit pro Frame
	var committed := 0
	while committed < MAX_COMMITS_PER_FRAME:
		var item: Dictionary = {}
		_results_mutex.lock()
		if not _completed_results.is_empty():
			item = _completed_results.pop_front()
		_results_mutex.unlock()
		if item.is_empty():
			break
		var coord: Vector2i = item["coord"]
		if _coord_in_range(coord, _last_player_chunk, target_render_distance + 1):
			_commit_chunk_result(item)
			committed += 1

	# Neue Jobs dosiert starten
	while _inflight_tasks.size() < MAX_CONCURRENT_JOBS and not _pending_queue.is_empty():
		var next_coord: Vector2i = _pending_queue.pop_front()
		_queued_set.erase(next_coord)
		if _chunks.has(next_coord):
			continue
		if not _coord_in_range(next_coord, _last_player_chunk, target_render_distance):
			continue
		var need_col := _coord_in_range(next_coord, _last_player_chunk, PRECOMPUTE_COL_RADIUS)
		var tid := WorkerThreadPool.add_task(_worker_build_chunk.bind(next_coord, need_col))
		_inflight_tasks.append(tid)


func _worker_build_chunk(coord: Vector2i, need_col: bool) -> void:
	if _shutting_down:
		return
	var res := _generate_and_mesh_chunk(coord, need_col)
	_results_mutex.lock()
	if not _shutting_down:
		_completed_results.append(res)
	_results_mutex.unlock()


func _generate_and_mesh_chunk(coord: Vector2i, need_col: bool) -> Dictionary:
	var mesh_data := SmoothChunkMesher.build_smooth_chunk(
		coord.x, coord.y, generator, delta_storage, need_col
	)
	return {
		"coord": coord,
		"mesh_data": mesh_data,
		"has_col_data": need_col
	}


func _commit_chunk_result(res: Dictionary) -> void:
	_ensure_materials()
	var coord: Vector2i = res["coord"]
	var mesh_data: Dictionary = res["mesh_data"]

	var node: Node3D
	var solid_mi: MeshInstance3D
	var water_mi: MeshInstance3D
	var col_body: StaticBody3D
	var col_shape: CollisionShape3D
	var props_root: Node3D

	if _chunks.has(coord):
		var old_rec: Dictionary = _chunks[coord]
		node = old_rec["node"]
		solid_mi = old_rec["solid_mi"]
		water_mi = old_rec["water_mi"]
		col_body = old_rec["col_body"]
		col_shape = old_rec["col_shape"]
		props_root = old_rec["props_root"]
		for ch in props_root.get_children():
			ch.queue_free()
	else:
		node = Node3D.new()
		node.name = "Chunk_%d_%d" % [coord.x, coord.y]
		node.position = Vector3(float(coord.x * CHUNK_SIZE), 0.0, float(coord.y * CHUNK_SIZE))
		add_child(node)

		solid_mi = MeshInstance3D.new()
		solid_mi.material_override = _terrain_mat
		node.add_child(solid_mi)

		water_mi = MeshInstance3D.new()
		water_mi.material_override = _water_mat
		water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(water_mi)

		col_body = StaticBody3D.new()
		col_shape = CollisionShape3D.new()
		col_body.add_child(col_shape)
		node.add_child(col_body)

		props_root = Node3D.new()
		props_root.name = "Props"
		node.add_child(props_root)

	var solid_arrays: Array = mesh_data["solid_arrays"]
	if not solid_arrays.is_empty():
		var s_mesh := ArrayMesh.new()
		s_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, solid_arrays)
		solid_mi.mesh = s_mesh
	else:
		solid_mi.mesh = null

	var water_arrays: Array = mesh_data["water_arrays"]
	if not water_arrays.is_empty():
		var w_mesh := ArrayMesh.new()
		w_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, water_arrays)
		water_mi.mesh = w_mesh
	else:
		water_mi.mesh = null
	water_mi.position.y = water_level_offset

	var col_faces: PackedVector3Array = mesh_data["collision_faces"]
	var want_col := _coord_in_range(coord, _last_player_chunk, COLLISION_RADIUS)
	if want_col and not col_faces.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(col_faces)
		col_shape.shape = shape
	else:
		col_shape.shape = null

	# Echte 3D-Props per MultiMeshInstance3D (schnelles GPU-Instancing)
	var trees: Array[Transform3D] = mesh_data["trees"]
	if not trees.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = HollowProps.get_pine_mesh()
		mm.instance_count = trees.size()
		for i in trees.size():
			mm.set_instance_transform(i, trees[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		props_root.add_child(mmi)

	var rocks: Array[Transform3D] = mesh_data["rocks"]
	if not rocks.is_empty():
		var mm_r := MultiMesh.new()
		mm_r.transform_format = MultiMesh.TRANSFORM_3D
		mm_r.mesh = HollowProps.get_rock_mesh()
		mm_r.instance_count = rocks.size()
		for i in rocks.size():
			mm_r.set_instance_transform(i, rocks[i])
		var mmi_r := MultiMeshInstance3D.new()
		mmi_r.multimesh = mm_r
		props_root.add_child(mmi_r)

	var crystals: Array[Vector3] = mesh_data["crystals"]
	if not crystals.is_empty():
		var mm_c := MultiMesh.new()
		mm_c.transform_format = MultiMesh.TRANSFORM_3D
		mm_c.mesh = HollowProps.get_crystal_mesh()
		mm_c.instance_count = crystals.size()
		for i in crystals.size():
			var p: Vector3 = crystals[i]
			var yaw := fposmod(p.x * 3.1 + p.z * 7.3, TAU)
			mm_c.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), p))
			# Maximal 1 kleines blaues Licht pro Chunk fuer echte Hoehlen-Atmosphaere
			if i == 0:
				var light := OmniLight3D.new()
				light.position = p + Vector3(0.0, 1.1, 0.0)
				light.light_color = Color("#46BFFF")
				light.light_energy = 2.6
				light.omni_range = 13.5
				light.shadow_enabled = false
				props_root.add_child(light)
		var mmi_c := MultiMeshInstance3D.new()
		mmi_c.multimesh = mm_c
		mmi_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		props_root.add_child(mmi_c)

	_chunks[coord] = {
		"node": node,
		"solid_mi": solid_mi,
		"water_mi": water_mi,
		"col_body": col_body,
		"col_shape": col_shape,
		"props_root": props_root,
		"col_faces": col_faces,
		"has_collision": want_col and not col_faces.is_empty()
	}
	chunk_loaded.emit(coord)


func _refresh_chunk_targets(center: Vector2i) -> void:
	var unload_list: Array[Vector2i] = []
	for coord in _chunks.keys():
		if not _coord_in_range(coord, center, target_render_distance + 1):
			unload_list.append(coord)
	for coord in unload_list:
		var rec: Dictionary = _chunks[coord]
		var n: Node3D = rec.get("node", null)
		if n != null and is_instance_valid(n):
			n.queue_free()
		_chunks.erase(coord)

	var needed: Array[Vector2i] = []
	for dz in range(-target_render_distance, target_render_distance + 1):
		for dx in range(-target_render_distance, target_render_distance + 1):
			if dx * dx + dz * dz > target_render_distance * target_render_distance + 2:
				continue
			var c := Vector2i(center.x + dx, center.y + dz)
			if _chunks.has(c) or _queued_set.has(c):
				continue
			needed.append(c)

	needed.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := (a.x - center.x) * (a.x - center.x) + (a.y - center.y) * (a.y - center.y)
		var db := (b.x - center.x) * (b.x - center.x) + (b.y - center.y) * (b.y - center.y)
		return da < db
	)

	for c in needed:
		_queued_set[c] = true
		_pending_queue.append(c)


## Ruckel-Fix: nutzt vorkalkulierte col_faces statt synchronem Remesh beim Grenzuebertritt!
func _update_collision_bubble(center: Vector2i) -> void:
	for coord in _chunks.keys():
		var rec: Dictionary = _chunks[coord]
		var want_col := _coord_in_range(coord, center, COLLISION_RADIUS)
		var has_col := bool(rec.get("has_collision", false))
		var col_shape: CollisionShape3D = rec["col_shape"]
		if want_col and not has_col:
			var faces: PackedVector3Array = rec.get("col_faces", PackedVector3Array())
			if not faces.is_empty():
				var shape := ConcavePolygonShape3D.new()
				shape.set_faces(faces)
				col_shape.shape = shape
				rec["has_collision"] = true
			else:
				_remesh_loaded_chunk(coord, true)
		elif not want_col and has_col:
			col_shape.shape = null
			rec["has_collision"] = false


func _remesh_loaded_chunk(coord: Vector2i, need_col: bool) -> void:
	if not _chunks.has(coord):
		return
	var res := _generate_and_mesh_chunk(coord, need_col)
	_commit_chunk_result(res)


func _on_settings_changed() -> void:
	if override_render_distance > 0:
		return
	var ss := get_node_or_null("/root/SettingsStore")
	if ss == null:
		return
	var next_r := int(ss.render_distance_chunks)
	if next_r != target_render_distance:
		target_render_distance = next_r
		if _initialized:
			_refresh_chunk_targets(_last_player_chunk)


func set_water_level_offset(offset: float) -> void:
	water_level_offset = offset
	if _terrain_mat != null:
		_terrain_mat.set_shader_parameter("u_water_level", float(TerrainGenerator.SEA_LEVEL) + offset)
	for rec in _chunks.values():
		var wmi: MeshInstance3D = rec.get("water_mi", null)
		if wmi != null and is_instance_valid(wmi):
			wmi.position.y = offset


static func world_to_chunk(pos: Vector3) -> Vector2i:
	return Vector2i(int(floor(pos.x / float(CHUNK_SIZE))), int(floor(pos.z / float(CHUNK_SIZE))))


func is_chunk_ready(cx: int, cz: int) -> bool:
	return _chunks.has(Vector2i(cx, cz))


func get_loaded_chunk_count() -> int:
	return _chunks.size()


func get_pending_count() -> int:
	return _pending_queue.size() + _inflight_tasks.size()


## Kompatibilitaets-Helfer fuer Tests: prueft Dichte / Delta an Weltkoordinate.
func get_block_world(wx: int, wy: int, wz: int) -> int:
	if wy < 0:
		return BlockRegistry.BEDROCK
	if wy >= CHUNK_HEIGHT:
		return BlockRegistry.AIR
	var cx := int(floor(float(wx) / float(CHUNK_SIZE)))
	var cz := int(floor(float(wz) / float(CHUNK_SIZE)))
	var lx := posmod(wx, CHUNK_SIZE)
	var lz := posmod(wz, CHUNK_SIZE)
	var l_idx := TerrainGenerator.local_index(lx, wy, lz)
	if delta_storage != null:
		var d := delta_storage.get_block_delta(cx, cz, l_idx)
		if d >= 0:
			return d
	if generator != null:
		var dens := generator.sample_density(float(wx), float(wy), float(wz))
		return BlockRegistry.STONE if dens >= 0.0 else BlockRegistry.AIR
	return BlockRegistry.AIR


## Glattes organisches Graben (carve=true) oder Fels-Aufbauen (carve=false) ueberall in der Welt.
func sculpt_sphere(world_pos: Vector3, radius: float = 1.8, carve: bool = true) -> bool:
	if generator == null:
		return false
	var min_x := int(floor(world_pos.x - radius))
	var max_x := int(ceil(world_pos.x + radius))
	var min_y := maxi(6, int(floor(world_pos.y - radius)))
	var max_y := mini(CHUNK_HEIGHT - 4, int(ceil(world_pos.y + radius)))
	var min_z := int(floor(world_pos.z - radius))
	var max_z := int(ceil(world_pos.z + radius))

	var touched_chunks: Dictionary = {}
	var r_sq := radius * radius
	var target_id := BlockRegistry.AIR if carve else BlockRegistry.STONE

	for y in range(min_y, max_y + 1):
		for z in range(min_z, max_z + 1):
			for x in range(min_x, max_x + 1):
				var dx := float(x) - world_pos.x
				var dy := float(y) - world_pos.y
				var dz := float(z) - world_pos.z
				if dx * dx + dy * dy + dz * dz > r_sq:
					continue
				var cx := int(floor(float(x) / float(CHUNK_SIZE)))
				var cz := int(floor(float(z) / float(CHUNK_SIZE)))
				var key := Vector2i(cx, cz)
				if not _chunks.has(key):
					continue
				var lx := posmod(x, CHUNK_SIZE)
				var lz := posmod(z, CHUNK_SIZE)
				var l_idx := TerrainGenerator.local_index(lx, y, lz)
				if delta_storage != null:
					var base_id := BlockRegistry.STONE if generator.sample_density(float(x), float(y), float(z)) >= 0.0 else BlockRegistry.AIR
					delta_storage.set_block_delta(cx, cz, l_idx, target_id, base_id, not carve)
				touched_chunks[key] = true
				if lx == 0:
					touched_chunks[Vector2i(cx - 1, cz)] = true
				elif lx == CHUNK_SIZE - 1:
					touched_chunks[Vector2i(cx + 1, cz)] = true
				if lz == 0:
					touched_chunks[Vector2i(cx, cz - 1)] = true
				elif lz == CHUNK_SIZE - 1:
					touched_chunks[Vector2i(cx, cz + 1)] = true

	if touched_chunks.is_empty():
		return false

	for key in touched_chunks.keys():
		if _chunks.has(key):
			_remesh_loaded_chunk(key, _coord_in_range(key, _last_player_chunk, PRECOMPUTE_COL_RADIUS))
	return true


func _coord_in_range(c: Vector2i, center: Vector2i, radius: int) -> bool:
	return absi(c.x - center.x) <= radius and absi(c.y - center.y) <= radius
