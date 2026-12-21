class_name ChunkMesher
extends RefCounted

## Thread-sicherer Sub-Chunk-Mesher (16x16x16 Sub-Chunks) mit Face-Culling,
## korrekter Godot-4 CW-Winding-Order, Directional Shading und einfachem Ecken-AO.

const CHUNK_SIZE := 16
const CHUNK_HEIGHT := 256
const SUBCHUNK_SIZE := 16
const SUBCHUNK_COUNT := 16
const GRID_TILES := 4
const UV_EPS := 0.002
const WATER_DROP := 0.12

## Normalen-Reihenfolge passend zu BlockRegistry: 0=+Y, 1=-Y, 2=+X, 3=-X, 4=+Z, 5=-Z
const FACE_NORMALS := [
	Vector3(0, 1, 0),
	Vector3(0, -1, 0),
	Vector3(1, 0, 0),
	Vector3(-1, 0, 0),
	Vector3(0, 0, 1),
	Vector3(0, 0, -1)
]

const FACE_DIRS := [
	Vector3i(0, 1, 0),
	Vector3i(0, -1, 0),
	Vector3i(1, 0, 0),
	Vector3i(-1, 0, 0),
	Vector3i(0, 0, 1),
	Vector3i(0, 0, -1)
]

const FACE_SHADE := [1.0, 0.62, 0.78, 0.78, 0.87, 0.87]

## CW front-facing vertices (Godot 4 CULL_BACK) with UV (0,1)->(0,0)->(1,0)->(1,1) for vertical sides
const FACE_VERTS := [
	[Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)], # +Y
	[Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, 0)], # -Y
	[Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(1, 1, 0), Vector3(1, 0, 0)], # +X
	[Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(0, 0, 1)], # -X
	[Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 0, 1)], # +Z
	[Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, 0)]  # -Z
]

const FACE_UVS := [
	Vector2(0.0, 1.0),
	Vector2(0.0, 0.0),
	Vector2(1.0, 0.0),
	Vector2(1.0, 1.0)
]


static func build_chunk_mesh_data(
	cx: int,
	cz: int,
	voxels: PackedByteArray,
	generator: TerrainGenerator,
	delta_storage: DeltaStorage,
	min_surface_y: int,
	max_non_air_y: int,
	build_collision: bool
) -> Dictionary:
	var s_verts := PackedVector3Array()
	var s_norms := PackedVector3Array()
	var s_uvs := PackedVector2Array()
	var s_cols := PackedColorArray()
	var s_idx := PackedInt32Array()

	var w_verts := PackedVector3Array()
	var w_norms := PackedVector3Array()
	var w_uvs := PackedVector2Array()
	var w_cols := PackedColorArray()
	var w_idx := PackedInt32Array()

	var col_faces := PackedVector3Array()

	var base_wx := cx * CHUNK_SIZE
	var base_wz := cz * CHUNK_SIZE
	var has_deltas := delta_storage != null and delta_storage.has_chunk_deltas(cx, cz)
	var neighbor_deltas := {
		Vector2i(-1, 0): delta_storage.get_chunk_deltas_copy(cx - 1, cz) if delta_storage != null else {},
		Vector2i(1, 0): delta_storage.get_chunk_deltas_copy(cx + 1, cz) if delta_storage != null else {},
		Vector2i(0, -1): delta_storage.get_chunk_deltas_copy(cx, cz - 1) if delta_storage != null else {},
		Vector2i(0, 1): delta_storage.get_chunk_deltas_copy(cx, cz + 1) if delta_storage != null else {}
	}

	var min_sub := 0 if has_deltas else maxi(0, (min_surface_y - 2) / SUBCHUNK_SIZE)
	var max_sub := mini(SUBCHUNK_COUNT - 1, (max_non_air_y + 2) / SUBCHUNK_SIZE)

	for sc in range(min_sub, max_sub + 1):
		var y_start := sc * SUBCHUNK_SIZE
		var y_end := mini(CHUNK_HEIGHT, y_start + SUBCHUNK_SIZE)
		for y in range(y_start, y_end):
			var y_off := y << 8
			for lz in CHUNK_SIZE:
				var z_off := y_off + (lz << 4)
				for lx in CHUNK_SIZE:
					var bid: int = voxels[z_off + lx]
					if bid == BlockRegistry.AIR:
						continue
					var wx := base_wx + lx
					var wz := base_wz + lz

					if bid == BlockRegistry.WATER:
						continue

					for f in 6:
						var d: Vector3i = FACE_DIRS[f]
						var n_lx := lx + d.x
						var n_y := y + d.y
						var n_lz := lz + d.z
						var n_bid := _sample_block(n_lx, n_y, n_lz, wx + d.x, n_y, wz + d.z, voxels, generator, neighbor_deltas)
						if BlockRegistry.is_opaque(n_bid):
							continue

						var v_base := s_verts.size()
						var tile_idx := BlockRegistry.get_face_tile(bid, f)
						var uv_rect := _tile_uv_rect(tile_idx)
						var shade: float = FACE_SHADE[f]
						var norm: Vector3 = FACE_NORMALS[f]

						# Natuerliches Warnzeichen: feuchte, leicht abgedunkelte Uferbloecke
						var damp := 1.0
						if bid == BlockRegistry.SAND or bid == BlockRegistry.GRAVEL or bid == BlockRegistry.DIRT:
							if y <= TerrainGenerator.SEA_LEVEL + 1:
								damp = 0.80
							elif y == TerrainGenerator.SEA_LEVEL + 2:
								damp = 0.89

						var p0: Vector3
						var p1: Vector3
						var p2: Vector3
						var p3: Vector3
						for k in 4:
							var fv: Vector3 = FACE_VERTS[f][k]
							var vp := Vector3(float(lx) + fv.x, float(y) + fv.y, float(lz) + fv.z)
							s_verts.append(vp)
							s_norms.append(norm)
							var fu: Vector2 = FACE_UVS[k]
							s_uvs.append(Vector2(lerpf(uv_rect.position.x, uv_rect.end.x, fu.x), lerpf(uv_rect.position.y, uv_rect.end.y, fu.y)))
							var ao := _vertex_ao(f, k, lx, y, lz, wx, wz, voxels, generator, neighbor_deltas)
							var lit := shade * ao * damp
							s_cols.append(Color(lit, lit, lit, 1.0))
							if k == 0:
								p0 = vp
							elif k == 1:
								p1 = vp
							elif k == 2:
								p2 = vp
							else:
								p3 = vp

						s_idx.append(v_base)
						s_idx.append(v_base + 1)
						s_idx.append(v_base + 2)
						s_idx.append(v_base)
						s_idx.append(v_base + 2)
						s_idx.append(v_base + 3)

						if build_collision:
							col_faces.append(p0)
							col_faces.append(p1)
							col_faces.append(p2)
							col_faces.append(p0)
							col_faces.append(p2)
							col_faces.append(p3)

	# Dynamischer Gezeiten-Wasserlayer (einmal pro Chunk bei Y=64.88, wird per Node-Y um +-2 Bloecke verschoben)
	if min_surface_y <= TerrainGenerator.SEA_LEVEL + 2:
		var water_y := float(TerrainGenerator.SEA_LEVEL) + 1.0 - WATER_DROP
		var uv_w := _tile_uv_rect(BlockRegistry.get_face_tile(BlockRegistry.WATER, 0))
		for lz in CHUNK_SIZE:
			for lx in CHUNK_SIZE:
				var wx := base_wx + lx
				var wz := base_wz + lz
				# Nur dort erzeugen, wo der Pegel bei Flut (Y=66) hinreichen kann
				var sy := int(generator.get_column_info(wx, wz)["surface_y"])
				if sy > TerrainGenerator.SEA_LEVEL + 2:
					continue
				var near_land := false
				if sy >= TerrainGenerator.SEA_LEVEL - 1:
					near_land = true
				else:
					for dd in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
						var nsy := int(generator.get_column_info(wx + dd.x, wz + dd.y)["surface_y"])
						if nsy >= TerrainGenerator.SEA_LEVEL:
							near_land = true
							break
				var w_col := Color(0.95, 1.0, 1.0, 1.0) if near_land else Color(0.76, 0.90, 0.98, 1.0)
				var w_base := w_verts.size()
				for k in 4:
					var fv: Vector3 = FACE_VERTS[0][k]
					w_verts.append(Vector3(float(lx) + fv.x, water_y, float(lz) + fv.z))
					w_norms.append(FACE_NORMALS[0])
					var fu: Vector2 = FACE_UVS[k]
					w_uvs.append(Vector2(lerpf(uv_w.position.x, uv_w.end.x, fu.x), lerpf(uv_w.position.y, uv_w.end.y, fu.y)))
					w_cols.append(w_col)
				w_idx.append(w_base)
				w_idx.append(w_base + 1)
				w_idx.append(w_base + 2)
				w_idx.append(w_base)
				w_idx.append(w_base + 2)
				w_idx.append(w_base + 3)

	var solid_arrays: Array = []
	if not s_verts.is_empty():
		solid_arrays.resize(Mesh.ARRAY_MAX)
		solid_arrays[Mesh.ARRAY_VERTEX] = s_verts
		solid_arrays[Mesh.ARRAY_NORMAL] = s_norms
		solid_arrays[Mesh.ARRAY_TEX_UV] = s_uvs
		solid_arrays[Mesh.ARRAY_COLOR] = s_cols
		solid_arrays[Mesh.ARRAY_INDEX] = s_idx

	var water_arrays: Array = []
	if not w_verts.is_empty():
		water_arrays.resize(Mesh.ARRAY_MAX)
		water_arrays[Mesh.ARRAY_VERTEX] = w_verts
		water_arrays[Mesh.ARRAY_NORMAL] = w_norms
		water_arrays[Mesh.ARRAY_TEX_UV] = w_uvs
		water_arrays[Mesh.ARRAY_COLOR] = w_cols
		water_arrays[Mesh.ARRAY_INDEX] = w_idx

	return {
		"solid_arrays": solid_arrays,
		"water_arrays": water_arrays,
		"collision_faces": col_faces
	}


static func _sample_block(
	lx: int,
	y: int,
	lz: int,
	wx: int,
	wy: int,
	wz: int,
	voxels: PackedByteArray,
	generator: TerrainGenerator,
	neighbor_deltas: Dictionary
) -> int:
	if y < 0:
		return BlockRegistry.BEDROCK
	if y >= CHUNK_HEIGHT:
		return BlockRegistry.AIR
	if lx >= 0 and lx < CHUNK_SIZE and lz >= 0 and lz < CHUNK_SIZE:
		return int(voxels[TerrainGenerator.local_index(lx, y, lz)])

	var n_dir := Vector2i(0, 0)
	if lx < 0:
		n_dir.x = -1
	elif lx >= CHUNK_SIZE:
		n_dir.x = 1
	if lz < 0:
		n_dir.y = -1
	elif lz >= CHUNK_SIZE:
		n_dir.y = 1

	if n_dir.x == 0 or n_dir.y == 0:
		var nd: Dictionary = neighbor_deltas.get(n_dir, {})
		if not nd.is_empty():
			var nlx := posmod(lx, CHUNK_SIZE)
			var nlz := posmod(lz, CHUNK_SIZE)
			var l_idx := TerrainGenerator.local_index(nlx, y, nlz)
			if nd.has(l_idx):
				return int(nd[l_idx])
	return generator.get_base_block(wx, wy, wz)


static func _vertex_ao(
	face_idx: int,
	vert_idx: int,
	lx: int,
	y: int,
	lz: int,
	wx: int,
	wz: int,
	voxels: PackedByteArray,
	generator: TerrainGenerator,
	neighbor_deltas: Dictionary
) -> float:
	if face_idx != 0:
		return 1.0
	var fv: Vector3 = FACE_VERTS[face_idx][vert_idx]
	var sx := -1 if fv.x < 0.5 else 1
	var sz := -1 if fv.z < 0.5 else 1
	var side1 := 1 if BlockRegistry.is_opaque(_sample_block(lx + sx, y + 1, lz, wx + sx, y + 1, wz, voxels, generator, neighbor_deltas)) else 0
	var side2 := 1 if BlockRegistry.is_opaque(_sample_block(lx, y + 1, lz + sz, wx, y + 1, wz + sz, voxels, generator, neighbor_deltas)) else 0
	var corner := 1 if BlockRegistry.is_opaque(_sample_block(lx + sx, y + 1, lz + sz, wx + sx, y + 1, wz + sz, voxels, generator, neighbor_deltas)) else 0
	var occ := 3 if (side1 == 1 and side2 == 1) else (side1 + side2 + corner)
	match occ:
		0: return 1.0
		1: return 0.89
		2: return 0.79
		_: return 0.68


static func _tile_uv_rect(tile_idx: int) -> Rect2:
	var step := 1.0 / float(GRID_TILES)
	var col := float(tile_idx % GRID_TILES)
	var row := float(tile_idx / GRID_TILES)
	return Rect2(
		Vector2(col * step + UV_EPS, row * step + UV_EPS),
		Vector2(step - UV_EPS * 2.0, step - UV_EPS * 2.0)
	)
