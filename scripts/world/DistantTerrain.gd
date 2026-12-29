class_name DistantTerrain
extends Node3D

## Zwei-Ring-Fern-Terrain (Umbrakar: Hollow, Etappe 1):
## - Ring A (Mid-Horizon, 0..1.152 m, 113x113): 1 Draw-Call mit Chunk-Masken-Aussparung & Waldkronen-Färbung.
## - Ring B (Far-Horizon, 840..2.380 m, 97x97): 1 Draw-Call mit leichtem hollow_horizon.gdshader (Early-Z, 0 discard,
##   2 Texture-Fetches, Aussen-Schuerze & blaue Luftperspektive nach Grafik-Referenz Bild 01 & 12).
## Beide Ringe nutzen den Zero-Allocation-Fast-Path TerrainGenerator.sample_surface_fast_v4() asynchron im WorkerThreadPool.

const GRID_N := 113
const MAX_RADIUS_M := 1152.0
const REBUILD_STEP_M := 64.0

const FAR_GRID_N := 97
const FAR_INNER_CUTOFF_M := 840.0
const FAR_MAX_RADIUS_M := 2380.0
const FAR_REBUILD_STEP_M := 160.0

var _mesh_instance: MeshInstance3D = null
var _far_mesh_instance: MeshInstance3D = null
var _generator: TerrainGenerator = null
var _last_center := Vector2(9999999.0, 9999999.0)
var _last_far_center := Vector2(9999999.0, 9999999.0)
var _building: bool = false
var _far_building: bool = false
var _shutting_down: bool = false
var _task_id: int = -1
var _far_task_id: int = -1
var _pending_result: Dictionary = {}
var _far_pending_result: Dictionary = {}
var _mutex := Mutex.new()
var _ready_flag: bool = false
var _far_ready_flag: bool = false
var _vertex_count: int = 0
var _far_vertex_count: int = 0
var paused: bool = false


func set_paused(p: bool) -> void:
	paused = p


func is_paused() -> bool:
	return paused


func _ensure_mesh_nodes() -> void:
	if _mesh_instance == null:
		_mesh_instance = MeshInstance3D.new()
		_mesh_instance.name = "DistantTerrainMesh"
		_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mesh_instance.material_override = HollowMaterials.get_distant_terrain_material()
		add_child(_mesh_instance)
	if _far_mesh_instance == null:
		_far_mesh_instance = MeshInstance3D.new()
		_far_mesh_instance.name = "FarHorizonMesh"
		_far_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_far_mesh_instance.material_override = HollowMaterials.get_horizon_terrain_material()
		add_child(_far_mesh_instance)


func _ready() -> void:
	_ensure_mesh_nodes()


func _exit_tree() -> void:
	shutdown()


func shutdown() -> void:
	_shutting_down = true
	paused = false
	if _task_id >= 0:
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1
	if _far_task_id >= 0:
		WorkerThreadPool.wait_for_task_completion(_far_task_id)
		_far_task_id = -1
	_building = false
	_far_building = false
	_mutex.lock()
	_pending_result.clear()
	_far_pending_result.clear()
	_mutex.unlock()


func setup(gen: TerrainGenerator, start_pos: Vector3, sync_initial: bool = false) -> void:
	shutdown()
	_shutting_down = false
	paused = false
	_generator = gen
	_ready_flag = false
	_far_ready_flag = false
	_ensure_mesh_nodes()
	var snapped := _snap_center(start_pos, REBUILD_STEP_M)
	var snapped_far := _snap_center(start_pos, FAR_REBUILD_STEP_M)
	_last_center = snapped
	_last_far_center = snapped_far
	if sync_initial:
		var res := _build_grid_data(snapped, _generator)
		_apply_result(res)
		var res_far := _build_far_ring_data(snapped_far, _generator)
		_apply_far_result(res_far)
	else:
		_start_async_build(snapped)
		_start_async_far_build(snapped_far)


func update_player_position(pos: Vector3, lead_dir: Vector3 = Vector3.ZERO) -> void:
	if paused or _shutting_down or _generator == null:
		return
	_poll_async_result()
	var lead_xz := Vector2(lead_dir.x, lead_dir.z)
	if lead_xz.length_squared() > 0.01:
		lead_xz = lead_xz.normalized()
	else:
		lead_xz = Vector2.ZERO
	var cur := Vector2(pos.x, pos.z)
	if not _building and cur.distance_to(_last_center) >= REBUILD_STEP_M:
		var target_a := pos + Vector3(lead_xz.x * 110.0, 0.0, lead_xz.y * 110.0)
		var snapped := _snap_center(target_a, REBUILD_STEP_M)
		if snapped != _last_center:
			_last_center = snapped
			_start_async_build(snapped)
	if not _far_building and cur.distance_to(_last_far_center) >= FAR_REBUILD_STEP_M:
		var target_b := pos + Vector3(lead_xz.x * 220.0, 0.0, lead_xz.y * 220.0)
		var snapped_far := _snap_center(target_b, FAR_REBUILD_STEP_M)
		if snapped_far != _last_far_center:
			_last_far_center = snapped_far
			_start_async_far_build(snapped_far)


func _process(_delta: float) -> void:
	if paused:
		return
	_poll_async_result()


func is_ready() -> bool:
	return _ready_flag


func is_far_ring_ready() -> bool:
	return _far_ready_flag


func get_vertex_count() -> int:
	return _vertex_count


func get_far_ring_vertex_count() -> int:
	return _far_vertex_count


func _snap_center(pos: Vector3, step_m: float = REBUILD_STEP_M) -> Vector2:
	return Vector2(
		floorf(pos.x / step_m) * step_m,
		floorf(pos.z / step_m) * step_m
	)


func _start_async_build(center: Vector2) -> void:
	if _building or _shutting_down or _generator == null:
		return
	_building = true
	var gen_ref := _generator
	_task_id = WorkerThreadPool.add_task(_worker_build.bind(center, gen_ref), false, "DistantTerrainRingA")


func _start_async_far_build(center: Vector2) -> void:
	if _far_building or _shutting_down or _generator == null:
		return
	_far_building = true
	var gen_ref := _generator
	_far_task_id = WorkerThreadPool.add_task(_worker_build_far.bind(center, gen_ref), false, "DistantTerrainRingB")


func _worker_build(center: Vector2, gen_ref: TerrainGenerator) -> void:
	if _shutting_down or gen_ref == null:
		return
	var res := _build_grid_data(center, gen_ref)
	_mutex.lock()
	if not _shutting_down:
		_pending_result = res
	_mutex.unlock()


func _worker_build_far(center: Vector2, gen_ref: TerrainGenerator) -> void:
	if _shutting_down or gen_ref == null:
		return
	var res := _build_far_ring_data(center, gen_ref)
	_mutex.lock()
	if not _shutting_down:
		_far_pending_result = res
	_mutex.unlock()


func _poll_async_result() -> void:
	if _task_id >= 0 and WorkerThreadPool.is_task_completed(_task_id):
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1
		_building = false
	if _far_task_id >= 0 and WorkerThreadPool.is_task_completed(_far_task_id):
		WorkerThreadPool.wait_for_task_completion(_far_task_id)
		_far_task_id = -1
		_far_building = false
	var res: Dictionary = {}
	var res_far: Dictionary = {}
	_mutex.lock()
	if not _pending_result.is_empty():
		res = _pending_result
		_pending_result = {}
	if not _far_pending_result.is_empty():
		res_far = _far_pending_result
		_far_pending_result = {}
	_mutex.unlock()
	if not res.is_empty():
		_apply_result(res)
	if not res_far.is_empty():
		_apply_far_result(res_far)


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


func _apply_far_result(res: Dictionary) -> void:
	var arrays: Array = res.get("arrays", [])
	if arrays.is_empty():
		return
	var center: Vector2 = res.get("center", Vector2.ZERO)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _far_mesh_instance != null:
		_far_mesh_instance.mesh = mesh
		_far_mesh_instance.position = Vector3(center.x, 0.0, center.y)
	_far_vertex_count = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	_far_ready_flag = true


static func _warp_coord(u: float) -> float:
	return signf(u) * (0.28 * absf(u) + 0.72 * u * u) * MAX_RADIUS_M


static func _canopy_weight_for_biome(bid: int, sy: float, norm_y: float) -> float:
	var sea_f := float(TerrainGenerator.SEA_LEVEL)
	if sy < sea_f + 2.0 or sy > 106.0 or norm_y < 0.54:
		return 0.0
	var base := 0.0
	match bid:
		TerrainGenerator.BIOME_FOREST, TerrainGenerator.BIOME_DWARF_FOREST:
			base = 0.88
		TerrainGenerator.BIOME_BEECH_FOREST:
			base = 0.78
		TerrainGenerator.BIOME_GLIMMER, TerrainGenerator.BIOME_ASH_FOREST:
			base = 0.65
		TerrainGenerator.BIOME_ALPINE_MEADOW:
			base = 0.28
		_:
			return 0.0
	var alt_fade := clampf((106.0 - sy) / 14.0, 0.0, 1.0) * clampf((sy - (sea_f + 2.0)) / 4.0, 0.0, 1.0)
	var slope_fade := clampf((norm_y - 0.54) / 0.24, 0.0, 1.0)
	return base * alt_fade * slope_fade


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
	var biomes := PackedInt32Array()
	biomes.resize(count)
	var uvs := PackedVector2Array()
	uvs.resize(count)
	var uv2s := PackedVector2Array()
	uv2s.resize(count)
	var cols := PackedColorArray()
	cols.resize(count)
	var bw_scratch: Array = [Vector2.ZERO, Vector2.ZERO, 0.0]
	var sea_f := float(TerrainGenerator.SEA_LEVEL)

	for gz in n:
		var lz := coords_z[gz]
		var wz := center.y + lz
		var row := gz * n
		for gx in n:
			var lx := coords_x[gx]
			var wx := center.x + lx
			var sv := gen.sample_surface_fast_v4(roundf(wx), roundf(wz))
			var sy := sv.x
			var dist_xz := sqrt(lx * lx + lz * lz)
			var skirt := lerpf(0.18, 0.42, clampf((dist_xz - 180.0) / 360.0, 0.0, 1.0))
			var final_y := sy - skirt
			if sy > sea_f + 0.15:
				final_y = maxf(final_y, sea_f + 0.24)
			var idx := row + gx
			raw_h[idx] = final_y
			biomes[idx] = int(sv.y)
			verts[idx] = Vector3(lx, final_y, lz)

			SmoothChunkMesher._pack_biome_from_v4(Vector4(sv.y, sv.z, sv.w, 0.0), bw_scratch)
			uvs[idx] = bw_scratch[0]
			uv2s[idx] = bw_scratch[1]
			cols[idx] = Color(0.0, 0.0, 0.0, float(bw_scratch[2]))

	var norms := PackedVector3Array()
	norms.resize(count)
	for gz in n:
		var zm := maxi(0, gz - 1)
		var zp := mini(n - 1, gz + 1)
		var dz_span := maxf(0.5, coords_z[zp] - coords_z[zm])
		var row := gz * n
		for gx in n:
			var xm := maxi(0, gx - 1)
			var xp := mini(n - 1, gx + 1)
			var dx_span := maxf(0.5, coords_x[xp] - coords_x[xm])
			var h_xp := raw_h[row + xp]
			var h_xm := raw_h[row + xm]
			var h_zp := raw_h[zp * n + gx]
			var h_zm := raw_h[zm * n + gx]
			var dhdx := (h_xp - h_xm) / dx_span
			var dhdz := (h_zp - h_zm) / dz_span
			var nn := Vector3(-dhdx, 1.0, -dhdz).normalized()
			var idx := row + gx
			norms[idx] = nn
			var can_w := _canopy_weight_for_biome(biomes[idx], raw_h[idx], nn.y)
			# Lokale Konkavitaet / Grat-Signatur in COLOR.g (0 = Erosionsrinne, 0.5 = flach, 1 = Grat-Kamm)
			var h_avg := 0.25 * (h_xp + h_xm + h_zp + h_zm)
			var cell_span := 0.5 * (dx_span + dz_span)
			var curv := clampf((raw_h[idx] - h_avg) / maxf(cell_span * 0.16, 1.1), -1.0, 1.0)
			var relief_g := clampf(0.5 + curv * 0.5, 0.0, 1.0)
			var c0 := cols[idx]
			cols[idx] = Color(c0.r, relief_g, can_w, c0.a)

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


## Fernring B (840..2.380 m): 1 leichter Draw-Call ohne inneres Overdraw, mit Aussen-Schuerze gegen Horizont-Spalte.
static func _build_far_ring_data(center: Vector2, gen: TerrainGenerator) -> Dictionary:
	var n := FAR_GRID_N
	var count := n * n
	var coords := PackedFloat32Array()
	coords.resize(n)
	for i in n:
		var u := (float(i) / float(n - 1)) * 2.0 - 1.0
		coords[i] = signf(u) * (0.45 * absf(u) + 0.55 * u * u) * FAR_MAX_RADIUS_M

	var verts := PackedVector3Array()
	verts.resize(count)
	var raw_h := PackedFloat32Array()
	raw_h.resize(count)
	var biomes := PackedInt32Array()
	biomes.resize(count)
	var cols := PackedColorArray()
	cols.resize(count)
	var rads := PackedFloat32Array()
	rads.resize(count)

	var sea_f := float(TerrainGenerator.SEA_LEVEL)
	var inner_sample_skip := FAR_INNER_CUTOFF_M - 120.0
	for gz in n:
		var lz := coords[gz]
		var wz := center.y + lz
		var row := gz * n
		for gx in n:
			var lx := coords[gx]
			var idx := row + gx
			var dist_xz := sqrt(lx * lx + lz * lz)
			rads[idx] = dist_xz
			if dist_xz < inner_sample_skip:
				raw_h[idx] = sea_f - 10.0
				biomes[idx] = TerrainGenerator.BIOME_PLAINS
				verts[idx] = Vector3(lx, sea_f - 10.0, lz)
				cols[idx] = Color(0.0, 0.5, 0.0, 1.0)
				continue
			var wx := center.x + lx
			var sv := gen.sample_surface_fast_v4(wx, wz)
			var sy := sv.x
			# Sanfte Absenkung am Innenrand (840..980 m), damit Ring A nahtlos ueber Ring B liegt (kein Z-Fighting!)
			var inner_drop := lerpf(2.2, 0.55, clampf((dist_xz - FAR_INNER_CUTOFF_M) / 180.0, 0.0, 1.0))
			var final_y := sy - inner_drop
			if sy > sea_f + 0.15:
				final_y = maxf(final_y, sea_f + 0.10)
			raw_h[idx] = final_y
			biomes[idx] = int(sv.y)
			verts[idx] = Vector3(lx, final_y, lz)
			cols[idx] = Color(0.0, 0.5, 0.0, 1.0)

	var norms := PackedVector3Array()
	norms.resize(count)
	for gz in n:
		var zm := maxi(0, gz - 1)
		var zp := mini(n - 1, gz + 1)
		var dz_span := maxf(1.0, coords[zp] - coords[zm])
		var row := gz * n
		for gx in n:
			var idx := row + gx
			if rads[idx] < inner_sample_skip:
				norms[idx] = Vector3.UP
				continue
			var xm := maxi(0, gx - 1)
			var xp := mini(n - 1, gx + 1)
			var dx_span := maxf(1.0, coords[xp] - coords[xm])
			var h_xp := raw_h[row + xp]
			var h_xm := raw_h[row + xm]
			var h_zp := raw_h[zp * n + gx]
			var h_zm := raw_h[zm * n + gx]
			var dhdx := (h_xp - h_xm) / dx_span
			var dhdz := (h_zp - h_zm) / dz_span
			var nn := Vector3(-dhdx, 1.0, -dhdz).normalized()
			norms[idx] = nn
			var can_w := _canopy_weight_for_biome(biomes[idx], raw_h[idx], nn.y)
			var h_avg := 0.25 * (h_xp + h_xm + h_zp + h_zm)
			var cell_span := 0.5 * (dx_span + dz_span)
			var curv := clampf((raw_h[idx] - h_avg) / maxf(cell_span * 0.15, 1.4), -1.0, 1.0)
			var relief_g := clampf(0.5 + curv * 0.5, 0.0, 1.0)
			cols[idx] = Color(0.0, relief_g, can_w, 1.0)

	var indices := PackedInt32Array()
	for gz in n - 1:
		var r0 := gz * n
		var r1 := (gz + 1) * n
		for gx in n - 1:
			var i0 := r0 + gx
			var i1 := i0 + 1
			var i2 := r1 + gx + 1
			var i3 := r1 + gx
			# Inneren Bereich (< 840 m) komplett weglassen -> 0 Overdraw unter Ring A & nahen Chunks!
			if rads[i0] < FAR_INNER_CUTOFF_M and rads[i1] < FAR_INNER_CUTOFF_M and rads[i2] < FAR_INNER_CUTOFF_M and rads[i3] < FAR_INNER_CUTOFF_M:
				continue
			indices.append(i0); indices.append(i1); indices.append(i2)
			indices.append(i0); indices.append(i2); indices.append(i3)

	# Aussen-Schuerze (-45 m) an allen 4 Aussenkanten gegen offene Horizont-Luecken bei hohen Flug-Kameras
	var edge_rings: Array = [[], [], [], []]
	for i in n:
		edge_rings[0].append(i)
		edge_rings[1].append((n - 1) * n + (n - 1 - i))
		edge_rings[2].append(i * n + (n - 1))
		edge_rings[3].append((n - 1 - i) * n)
	for ring_v in edge_rings:
		var ring: Array = ring_v
		var skirt_start := verts.size()
		for k in ring.size():
			var src_i: int = int(ring[k])
			var sv := verts[src_i]
			verts.append(Vector3(sv.x, sv.y - 45.0, sv.z))
			norms.append(norms[src_i])
			cols.append(cols[src_i])
		for k in ring.size() - 1:
			var t0: int = int(ring[k])
			var t1: int = int(ring[k + 1])
			var b0 := skirt_start + k
			var b1 := skirt_start + k + 1
			indices.append(t0); indices.append(b0); indices.append(b1)
			indices.append(t0); indices.append(b1); indices.append(t1)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = indices
	return {"center": center, "arrays": arrays}
