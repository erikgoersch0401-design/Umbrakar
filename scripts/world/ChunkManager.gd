class_name ChunkManager
extends Node3D

## Verwaltet prozedurale Chunks (16x256x16), WorkerThreadPool-Streaming,
## Kollisions-Blase um den Spieler, Delta-Anwendung und exaktes DDA-Voxel-Raycast.

signal chunk_loaded(coord: Vector2i)

const CHUNK_SIZE := 16
const CHUNK_HEIGHT := 256
const COLLISION_RADIUS := 2
const MAX_CONCURRENT_JOBS := 6
const MAX_COMMITS_PER_FRAME := 4

var generator: TerrainGenerator = null
var delta_storage: DeltaStorage = null
var target_render_distance: int = 16
var override_render_distance: int = -1
var water_level_offset: float = 0.0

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


func initialize_world(seed_str: String, p_delta_storage: DeltaStorage, spawn_pos: Vector3, custom_radius: int = -1) -> void:
	shutdown()
	_shutting_down = false
	generator = TerrainGenerator.new(seed_str)
	delta_storage = p_delta_storage
	override_render_distance = custom_radius
	var ss := get_node_or_null("/root/SettingsStore")
	var default_dist := int(ss.render_distance_chunks) if ss != null else 16
	target_render_distance = custom_radius if custom_radius > 0 else default_dist

	var start_chunk := world_to_chunk(spawn_pos)
	_last_player_chunk = start_chunk

	# Sofortige 3x3-Startzone garantieren, damit der Spieler auf festem Boden steht
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := Vector2i(start_chunk.x + dx, start_chunk.y + dz)
			var res := _generate_and_mesh_chunk(c, absi(dx) <= COLLISION_RADIUS and absi(dz) <= COLLISION_RADIUS)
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

	# Fertige Meshes dosiert in den SceneTree committen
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

	# Neue Jobs starten
	while _inflight_tasks.size() < MAX_CONCURRENT_JOBS and not _pending_queue.is_empty():
		var next_coord: Vector2i = _pending_queue.pop_front()
		_queued_set.erase(next_coord)
		if _chunks.has(next_coord):
			continue
		if not _coord_in_range(next_coord, _last_player_chunk, target_render_distance):
			continue
		var need_col := _coord_in_range(next_coord, _last_player_chunk, COLLISION_RADIUS)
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
	var gen_res := generator.generate_chunk_voxels(coord.x, coord.y)
	var voxels: PackedByteArray = gen_res["voxels"]
	var min_sy := int(gen_res["min_surface_y"])
	var max_ny := int(gen_res["max_non_air_y"])

	if delta_storage != null:
		var delta_max_y := delta_storage.apply_deltas_to_voxels(coord.x, coord.y, voxels)
		if delta_max_y > max_ny:
			max_ny = delta_max_y

	var mesh_data := ChunkMesher.build_chunk_mesh_data(
		coord.x, coord.y, voxels, generator, delta_storage, min_sy, max_ny, need_col
	)
	return {
		"coord": coord,
		"voxels": voxels,
		"min_surface_y": min_sy,
		"max_non_air_y": max_ny,
		"mesh_data": mesh_data,
		"has_collision": need_col
	}


func _commit_chunk_result(res: Dictionary) -> void:
	var coord: Vector2i = res["coord"]
	var mesh_data: Dictionary = res["mesh_data"]

	var node: Node3D
	var solid_mi: MeshInstance3D
	var water_mi: MeshInstance3D
	var col_body: StaticBody3D
	var col_shape: CollisionShape3D

	if _chunks.has(coord):
		var old_rec: Dictionary = _chunks[coord]
		node = old_rec["node"]
		solid_mi = old_rec["solid_mi"]
		water_mi = old_rec["water_mi"]
		col_body = old_rec["col_body"]
		col_shape = old_rec["col_shape"]
	else:
		node = Node3D.new()
		node.name = "Chunk_%d_%d" % [coord.x, coord.y]
		node.position = Vector3(float(coord.x * CHUNK_SIZE), 0.0, float(coord.y * CHUNK_SIZE))
		add_child(node)

		solid_mi = MeshInstance3D.new()
		solid_mi.material_override = BlockAtlas.get_solid_material()
		node.add_child(solid_mi)

		water_mi = MeshInstance3D.new()
		water_mi.material_override = BlockAtlas.get_water_material()
		water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(water_mi)

		col_body = StaticBody3D.new()
		col_shape = CollisionShape3D.new()
		col_body.add_child(col_shape)
		node.add_child(col_body)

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

	var want_col := _coord_in_range(coord, _last_player_chunk, COLLISION_RADIUS)
	var col_faces: PackedVector3Array = mesh_data["collision_faces"]
	if want_col and not col_faces.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(col_faces)
		col_shape.shape = shape
	else:
		col_shape.shape = null

	_chunks[coord] = {
		"node": node,
		"solid_mi": solid_mi,
		"water_mi": water_mi,
		"col_body": col_body,
		"col_shape": col_shape,
		"voxels": res["voxels"],
		"min_surface_y": res["min_surface_y"],
		"max_non_air_y": res["max_non_air_y"],
		"has_collision": want_col and not col_faces.is_empty()
	}
	chunk_loaded.emit(coord)


func _refresh_chunk_targets(center: Vector2i) -> void:
	# Entfernte Chunks sauber freigeben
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

	# Neue Chunks nach Entfernung sortiert in Queue legen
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


func _update_collision_bubble(center: Vector2i) -> void:
	for coord in _chunks.keys():
		var rec: Dictionary = _chunks[coord]
		var want_col := _coord_in_range(coord, center, COLLISION_RADIUS)
		var has_col := bool(rec.get("has_collision", false))
		if want_col and not has_col:
			_remesh_loaded_chunk(coord, true)
		elif not want_col and has_col:
			var col_shape: CollisionShape3D = rec["col_shape"]
			col_shape.shape = null
			rec["has_collision"] = false


func _remesh_loaded_chunk(coord: Vector2i, need_col: bool) -> void:
	if not _chunks.has(coord):
		return
	var rec: Dictionary = _chunks[coord]
	var mesh_data := ChunkMesher.build_chunk_mesh_data(
		coord.x, coord.y, rec["voxels"], generator, delta_storage,
		int(rec["min_surface_y"]), int(rec["max_non_air_y"]), need_col
	)
	_commit_chunk_result({
		"coord": coord,
		"voxels": rec["voxels"],
		"min_surface_y": rec["min_surface_y"],
		"max_non_air_y": rec["max_non_air_y"],
		"mesh_data": mesh_data,
		"has_collision": need_col
	})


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


func get_block_world(wx: int, wy: int, wz: int) -> int:
	if wy < 0:
		return BlockRegistry.BEDROCK
	if wy >= CHUNK_HEIGHT:
		return BlockRegistry.AIR
	var cx := int(floor(float(wx) / float(CHUNK_SIZE)))
	var cz := int(floor(float(wz) / float(CHUNK_SIZE)))
	var key := Vector2i(cx, cz)
	var lx := posmod(wx, CHUNK_SIZE)
	var lz := posmod(wz, CHUNK_SIZE)
	var l_idx := TerrainGenerator.local_index(lx, wy, lz)
	if _chunks.has(key):
		return int(_chunks[key]["voxels"][l_idx])
	if delta_storage != null:
		var d := delta_storage.get_block_delta(cx, cz, l_idx)
		if d >= 0:
			return d
	if generator != null:
		return generator.get_base_block(wx, wy, wz)
	return BlockRegistry.AIR


func set_block_world(wx: int, wy: int, wz: int, block_id: int, player_placed: bool = true) -> bool:
	if wy <= 0 or wy >= CHUNK_HEIGHT:
		return false
	if generator == null:
		return false
	var cx := int(floor(float(wx) / float(CHUNK_SIZE)))
	var cz := int(floor(float(wz) / float(CHUNK_SIZE)))
	var key := Vector2i(cx, cz)
	if not _chunks.has(key):
		return false

	var lx := posmod(wx, CHUNK_SIZE)
	var lz := posmod(wz, CHUNK_SIZE)
	var l_idx := TerrainGenerator.local_index(lx, wy, lz)
	var rec: Dictionary = _chunks[key]
	var voxels: PackedByteArray = rec["voxels"]
	var old_id := int(voxels[l_idx])
	if old_id == block_id:
		return false

	voxels[l_idx] = block_id
	if wy > int(rec["max_non_air_y"]) and block_id != BlockRegistry.AIR:
		rec["max_non_air_y"] = wy
	if wy < int(rec["min_surface_y"]) and block_id == BlockRegistry.AIR:
		rec["min_surface_y"] = wy

	if delta_storage != null:
		var base_id := generator.get_base_block(wx, wy, wz)
		delta_storage.set_block_delta(cx, cz, l_idx, block_id, base_id, player_placed)

	var need_col := _coord_in_range(key, _last_player_chunk, COLLISION_RADIUS)
	_remesh_loaded_chunk(key, need_col)

	# Nachbar-Chunks an der Kante sofort mitaktualisieren
	if lx == 0:
		var nk := Vector2i(cx - 1, cz)
		_remesh_loaded_chunk(nk, _coord_in_range(nk, _last_player_chunk, COLLISION_RADIUS))
	elif lx == CHUNK_SIZE - 1:
		var nk := Vector2i(cx + 1, cz)
		_remesh_loaded_chunk(nk, _coord_in_range(nk, _last_player_chunk, COLLISION_RADIUS))
	if lz == 0:
		var nk := Vector2i(cx, cz - 1)
		_remesh_loaded_chunk(nk, _coord_in_range(nk, _last_player_chunk, COLLISION_RADIUS))
	elif lz == CHUNK_SIZE - 1:
		var nk := Vector2i(cx, cz + 1)
		_remesh_loaded_chunk(nk, _coord_in_range(nk, _last_player_chunk, COLLISION_RADIUS))

	return true


## Exakter 3D-Amanatides-Woo-DDA-Voxel-Raycast.
func raycast_voxel(origin: Vector3, direction: Vector3, max_dist: float = 6.0) -> Dictionary:
	var dir := direction.normalized()
	if dir.length_squared() < 0.0001:
		return {"hit": false}

	var x := int(floor(origin.x))
	var y := int(floor(origin.y))
	var z := int(floor(origin.z))

	var step_x := 1 if dir.x >= 0.0 else -1
	var step_y := 1 if dir.y >= 0.0 else -1
	var step_z := 1 if dir.z >= 0.0 else -1

	var t_delta_x := absf(1.0 / dir.x) if absf(dir.x) > 1e-6 else 1e30
	var t_delta_y := absf(1.0 / dir.y) if absf(dir.y) > 1e-6 else 1e30
	var t_delta_z := absf(1.0 / dir.z) if absf(dir.z) > 1e-6 else 1e30

	var t_max_x := ((float(x + 1) - origin.x) if dir.x >= 0.0 else (origin.x - float(x))) * t_delta_x
	var t_max_y := ((float(y + 1) - origin.y) if dir.y >= 0.0 else (origin.y - float(y))) * t_delta_y
	var t_max_z := ((float(z + 1) - origin.z) if dir.z >= 0.0 else (origin.z - float(z))) * t_delta_z

	var normal := Vector3i.ZERO
	var dist := 0.0

	for _step in 64:
		if dist > max_dist:
			break
		var bid := get_block_world(x, y, z)
		if BlockRegistry.is_solid(bid) and _step > 0:
			return {
				"hit": true,
				"block_pos": Vector3i(x, y, z),
				"normal": normal,
				"block_id": bid
			}
		if t_max_x < t_max_y:
			if t_max_x < t_max_z:
				x += step_x
				dist = t_max_x
				t_max_x += t_delta_x
				normal = Vector3i(-step_x, 0, 0)
			else:
				z += step_z
				dist = t_max_z
				t_max_z += t_delta_z
				normal = Vector3i(0, 0, -step_z)
		else:
			if t_max_y < t_max_z:
				y += step_y
				dist = t_max_y
				t_max_y += t_delta_y
				normal = Vector3i(0, -step_y, 0)
			else:
				z += step_z
				dist = t_max_z
				t_max_z += t_delta_z
				normal = Vector3i(0, 0, -step_z)

	return {"hit": false}


func _coord_in_range(c: Vector2i, center: Vector2i, radius: int) -> bool:
	return absi(c.x - center.x) <= radius and absi(c.y - center.y) <= radius
