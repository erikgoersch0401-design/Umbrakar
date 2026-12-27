class_name DistantTerrain
extends Node3D

## Nahtloses Fern-Terrain (Horizon Ring) bis 1.152 m (72 Chunks Radius = 2,3 km Durchmesser).
## Rendert in einem einzelnen Draw-Call (81x81 radial gewichtetes Raster = 6.561 Vertices),
## blendet ueber die geladene Chunk-Maske (u_loaded_chunk_mask) sauber um echte Chunks herum aus
## und verhindert so scharfe Land-Abbrueche / sichtbares Aufpoppen am Horizont beim Laufen & Fliegen.

const GRID_N := 113
const MAX_RADIUS_M := 1152.0
const REBUILD_STEP_M := 80.0

var _mesh_instance: MeshInstance3D = null
var _generator: TerrainGenerator = null
var _last_center := Vector2(9999999.0, 9999999.0)
var _building: bool = false
var _shutting_down: bool = false
var _task_id: int = -1
var _pending_result: Dictionary = {}
var _mutex := Mutex.new()
var _ready_flag: bool = false
var _vertex_count: int = 0
var paused: bool = false


func set_paused(p: bool) -> void:
	paused = p


func is_paused() -> bool:
	return paused


func _ready() -> void:
	if _mesh_instance == null:
		_mesh_instance = MeshInstance3D.new()
		_mesh_instance.name = "DistantTerrainMesh"
		_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mesh_instance.material_override = HollowMaterials.get_distant_terrain_material()
		add_child(_mesh_instance)


func _exit_tree() -> void:
	shutdown()


func shutdown() -> void:
	_shutting_down = true
	paused = false
	if _task_id >= 0:
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1
	_building = false
	_mutex.lock()
	_pending_result.clear()
	_mutex.unlock()


func setup(gen: TerrainGenerator, start_pos: Vector3, sync_initial: bool = false) -> void:
	shutdown()
	_shutting_down = false
	paused = false
	_generator = gen
	_ready_flag = false
	if _mesh_instance == null:
		_mesh_instance = MeshInstance3D.new()
		_mesh_instance.name = "DistantTerrainMesh"
		_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mesh_instance.material_override = HollowMaterials.get_distant_terrain_material()
		add_child(_mesh_instance)
	var snapped := _snap_center(start_pos)
	_last_center = snapped
	if sync_initial:
		var res := _build_grid_data(snapped, _generator)
		_apply_result(res)
	else:
		_start_async_build(snapped)


func update_player_position(pos: Vector3) -> void:
	if paused or _shutting_down or _generator == null:
		return
	_poll_async_result()
	if _building:
		return
	var cur := Vector2(pos.x, pos.z)
	if cur.distance_to(_last_center) >= REBUILD_STEP_M:
		var snapped := _snap_center(pos)
		if snapped != _last_center:
			_last_center = snapped
			_start_async_build(snapped)


func _process(_delta: float) -> void:
	if paused:
		return
	_poll_async_result()


func is_ready() -> bool:
	return _ready_flag


func get_vertex_count() -> int:
	return _vertex_count


func _snap_center(pos: Vector3) -> Vector2:
	return Vector2(
		floorf(pos.x / REBUILD_STEP_M) * REBUILD_STEP_M,
		floorf(pos.z / REBUILD_STEP_M) * REBUILD_STEP_M
	)


func _start_async_build(center: Vector2) -> void:
	if _building or _shutting_down or _generator == null:
		return
	_building = true
	var gen_ref := _generator
	_task_id = WorkerThreadPool.add_task(_worker_build.bind(center, gen_ref))


func _worker_build(center: Vector2, gen_ref: TerrainGenerator) -> void:
	if _shutting_down or gen_ref == null:
		return
	var res := _build_grid_data(center, gen_ref)
	_mutex.lock()
	if not _shutting_down:
		_pending_result = res
	_mutex.unlock()


func _poll_async_result() -> void:
	if _task_id >= 0 and WorkerThreadPool.is_task_completed(_task_id):
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1
		_building = false
	var res: Dictionary = {}
	_mutex.lock()
	if not _pending_result.is_empty():
		res = _pending_result
		_pending_result = {}
	_mutex.unlock()
	if not res.is_empty():
		_apply_result(res)


func _apply_result(res: Dictionary) -> void:
	var arrays: Array = res.get("arrays", [])
	if arrays.is_empty():
		return
	var center: Vector2 = res.get("center", Vector2.ZERO)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _mesh_instance != null:
		_mesh_instance.mesh = mesh
		_mesh_instance.position = Vector3(center.x, 0.0, center.y)
	_vertex_count = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	_ready_flag = true


static func _warp_coord(u: float) -> float:
	return signf(u) * (0.28 * absf(u) + 0.72 * u * u) * MAX_RADIUS_M


static func _build_grid_data(center: Vector2, gen: TerrainGenerator) -> Dictionary:
	var n := GRID_N
	var count := n * n
	var coords_x := PackedFloat32Array()
	var coords_z := PackedFloat32Array()
	coords_x.resize(n)
	coords_z.resize(n)
	for i in n:
		var u := (float(i) / float(n - 1)) * 2.0 - 1.0
		var w := _warp_coord(u)
		coords_x[i] = w
		coords_z[i] = w

	var verts := PackedVector3Array()
	verts.resize(count)
	var raw_h := PackedFloat32Array()
	raw_h.resize(count)
	var uvs := PackedVector2Array()
	uvs.resize(count)
	var uv2s := PackedVector2Array()
	uv2s.resize(count)
	var cols := PackedColorArray()
	cols.resize(count)

	for gz in n:
		var lz := coords_z[gz]
		var wz := center.y + lz
		var iw_z := int(round(wz))
		var row := gz * n
		for gx in n:
			var lx := coords_x[gx]
			var wx := center.x + lx
			var iw_x := int(round(wx))
			var info := gen.get_column_info(iw_x, iw_z)
			var sy := float(info.get("surface_y_f", float(info["surface_y"])))
			var dist_xz := sqrt(lx * lx + lz * lz)
			var skirt := lerpf(0.18, 0.42, clampf((dist_xz - 180.0) / 360.0, 0.0, 1.0))
			var final_y := sy - skirt
			var sea_f := float(TerrainGenerator.SEA_LEVEL)
			if sy > sea_f + 0.15:
				final_y = maxf(final_y, sea_f + 0.24)
			var idx := row + gx
			raw_h[idx] = final_y
			verts[idx] = Vector3(lx, final_y, lz)

			var bw := gen.get_biome_weights(wx, wz)
			var w_ash := float(bw.get("ash_forest", 0.0))
			var w_df := float(bw.get("dwarf_forest", 0.0))
			var w_sm := float(bw.get("sand_mountain", 0.0))
			uvs[idx] = Vector2(float(bw.get("glimmer", 0.0)), float(bw.get("futuro", 0.0)))
			uv2s[idx] = Vector2(float(bw.get("crystal_shore", 0.0)), -w_df if w_df > w_ash else w_ash)
			cols[idx] = Color(0.0, 0.0, 0.0, w_sm)

	var norms := PackedVector3Array()
	norms.resize(count)
	for gz in n:
		var zm := maxi(0, gz - 1)
		var zp := mini(n - 1, gz + 1)
		var dz_span := maxf(0.5, coords_z[zp] - coords_z[zm])
		for gx in n:
			var xm := maxi(0, gx - 1)
			var xp := mini(n - 1, gx + 1)
			var dx_span := maxf(0.5, coords_x[xp] - coords_x[xm])
			var dhdx := (raw_h[gz * n + xp] - raw_h[gz * n + xm]) / dx_span
			var dhdz := (raw_h[zp * n + gx] - raw_h[zm * n + gx]) / dz_span
			norms[gz * n + gx] = Vector3(-dhdx, 1.0, -dhdz).normalized()

	var indices := PackedInt32Array()
	indices.resize((n - 1) * (n - 1) * 6)
	var k := 0
	for gz in n - 1:
		for gx in n - 1:
			var i0 := gz * n + gx
			var i1 := i0 + 1
			var i2 := i0 + n + 1
			var i3 := i0 + n
			# Exakte Godot-4 CW-Winding-Order analog SmoothChunkMesher
			indices[k] = i0; indices[k + 1] = i1; indices[k + 2] = i2
			indices[k + 3] = i0; indices[k + 4] = i2; indices[k + 5] = i3
			k += 6

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = indices
	return {"center": center, "arrays": arrays}
