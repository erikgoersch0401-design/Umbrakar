class_name SmoothChunkMesher
extends RefCounted

## Smooth Surface Nets Mesher fuer Umbrakar: Hollow (Phase 3.5).
## Erzeugt organische, abbaubare Felsen, Huegel, Klippen und 3D-Hollow-Hoehlen
## aus dem kontinuierlichen Dichtefeld (kein Minecraft-Wuerfel-Look mehr).
## 100 % thread-safe fuer WorkerThreadPool.

const CHUNK_SIZE := 16
const SUB_H := 16
const WATER_DROP := 0.15
const CELL_STEP := 1.0

## 8 Ecken eines Einheitswuerfels [x, y, z]
const CORNER_OFFSETS := [
	Vector3i(0, 0, 0),
	Vector3i(1, 0, 0),
	Vector3i(0, 1, 0),
	Vector3i(1, 1, 0),
	Vector3i(0, 0, 1),
	Vector3i(1, 0, 1),
	Vector3i(0, 1, 1),
	Vector3i(1, 1, 1)
]

## 12 Kanten als Paar von Ecken-Indizes
const CUBE_EDGES := [
	[0, 1], [2, 3], [4, 5], [6, 7],
	[0, 2], [1, 3], [4, 6], [5, 7],
	[0, 4], [1, 5], [2, 6], [3, 7]
]


static func build_smooth_chunk(
	cx: int,
	cz: int,
	generator: TerrainGenerator,
	delta_storage: DeltaStorage,
	build_collision: bool
) -> Dictionary:
	var base_wx := cx * CHUNK_SIZE
	var base_wz := cz * CHUNK_SIZE

	# 1) Oberflaechenhoehen fuer 18x18-Bereich (1 Voxel Rand fuer nahtlose Chunk-Uebergaenge!)
	var dim := CHUNK_SIZE + 2
	var heights := PackedFloat32Array()
	heights.resize(dim * dim)
	var min_sy := 256.0
	var max_sy := 0.0
	var prop_trees: Array[Transform3D] = []
	var prop_rocks: Array[Transform3D] = []
	var prop_crystals: Array[Vector3] = []

	var has_deltas := delta_storage != null and delta_storage.has_chunk_deltas(cx, cz)
	var chunk_deltas: Dictionary = delta_storage.get_chunk_deltas_copy(cx, cz) if has_deltas else {}
	var ent_pos := generator.get_hollow_entrance_pos()

	for lz in dim:
		for lx in dim:
			var wx := base_wx + lx - 1
			var wz := base_wz + lz - 1
			var info := generator.get_column_info(wx, wz)
			var sy := float(info["surface_y"])
			heights[lz * dim + lx] = sy
			if sy < min_sy:
				min_sy = sy
			if sy > max_sy:
				max_sy = sy

			# Echte 3D-Props nur innerhalb [0..15]
			if lx >= 1 and lx <= CHUNK_SIZE and lz >= 1 and lz <= CHUNK_SIZE:
				var fwx := float(wx) + 0.5
				var fwz := float(wz) + 0.5
				var e_dx := fwx - ent_pos.x
				var e_dz := fwz - ent_pos.z
				var near_entrance := (e_dx * e_dx + e_dz * e_dz) < 7.5 * 7.5

				if not near_entrance and bool(info["has_tree"]) and sy >= float(TerrainGenerator.SEA_LEVEL + 3):
					var h_hash := WorldSeed.hash_2d(wx, wz, generator.world_seed.tree_seed)
					var scale_y := 0.85 + float(h_hash % 45) * 0.014
					var scale_xz := 0.82 + float((h_hash >> 4) % 36) * 0.012
					var yaw := float(h_hash % 360) * (PI / 180.0)
					var basis := Basis(Vector3.UP, yaw).scaled(Vector3(scale_xz, scale_y, scale_xz))
					prop_trees.append(Transform3D(basis, Vector3(float(lx - 1) + 0.5, sy - 0.35, float(lz - 1) + 0.5)))

				# Verstreute dunkle Schiefer-Felsen (nicht auf Baum-Positionen)
				elif not near_entrance and sy >= float(TerrainGenerator.SEA_LEVEL + 1) and sy <= 118.0:
					var rh := WorldSeed.hash_2d(wx + 31, wz - 17, generator.world_seed.detail_seed)
					if (rh % 43) == 0:
						var rs := 0.55 + float(rh % 65) * 0.015
						var ryaw := float(rh % 360) * (PI / 180.0)
						var rbasis := Basis(Vector3.UP, ryaw).scaled(Vector3(rs * 1.15, rs * 0.72, rs * 0.95))
						prop_rocks.append(Transform3D(rbasis, Vector3(float(lx - 1) + 0.5, sy - 0.25, float(lz - 1) + 0.5)))

				# Leuchtende blaue Hollow-Kristalle in der Eingangskammer und in Hoehlen
				if (lx % 5 == 2 and lz % 5 == 2):
					var ch := WorldSeed.hash_2d(wx - 7, wz + 19, generator.world_seed.master_hash)
					if (ch % 3) == 0:
						for cy_test in [26.0, 34.0, 42.0]:
							var d_here := generator.sample_density_with_surface(fwx, cy_test, fwz, sy)
							var d_below := generator.sample_density_with_surface(fwx, cy_test - 2.0, fwz, sy)
							if d_here < -0.5 and d_below >= 0.0:
								prop_crystals.append(Vector3(float(lx - 1) + 0.5, cy_test - 1.2, float(lz - 1) + 0.5))
								break

	# Vertikaler Scan-Bereich (Hoehlen ab Y=10 bis Gipfel + 3)
	var min_y := 10
	var max_y := mini(248, int(ceil(max_sy)) + 3)
	if has_deltas:
		min_y = maxi(4, min_y)

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var indices := PackedInt32Array()
	var col_faces := PackedVector3Array()

	# Dichtefeld nur fuer benoetigten vertikalen Bereich aufbauen (18 x y_len x 18)
	var y_len := max_y - min_y + 2
	var density := PackedFloat32Array()
	density.resize(dim * y_len * dim)
	var carved_flags := PackedByteArray()
	carved_flags.resize(dim * y_len * dim)

	var has_carved := false
	for ly in y_len:
		var wy := float(min_y + ly)
		var y_base := ly * dim * dim
		for lz in dim:
			var wz := float(base_wz + lz - 1)
			var z_base := y_base + lz * dim
			for lx in dim:
				var wx := float(base_wx + lx - 1)
				var sy := heights[lz * dim + lx]
				var d := generator.sample_density_with_surface(wx, wy, wz, sy)
				if has_deltas and lx >= 1 and lx <= CHUNK_SIZE and lz >= 1 and lz <= CHUNK_SIZE:
					var iy := int(wy)
					if iy >= 0 and iy < 256:
						var l_idx := (lx - 1) + ((lz - 1) << 4) + (iy << 8)
						if chunk_deltas.has(l_idx):
							var bid := int(chunk_deltas[l_idx])
							# Kompatibilitaet: AIR = ausgegraben, sonst Fels hinzugefuegt
							if bid == BlockRegistry.AIR:
								d = -2.2
							else:
								d = maxf(d, 2.2)
							carved_flags[z_base + lx] = 1
							has_carved = true
				density[z_base + lx] = d

	# Surface Nets: Fuer jede Zelle mit Vorzeichenwechsel 1 geglaetteten Vertex erzeugen
	var grid_w := CHUNK_SIZE + 1
	var grid_h := y_len - 1
	var cell_to_vert := PackedInt32Array()
	cell_to_vert.resize(grid_w * grid_h * grid_w)
	cell_to_vert.fill(-1)

	var c_vals := PackedFloat32Array()
	c_vals.resize(8)

	for cy_i in grid_h:
		var wy_base := float(min_y + cy_i)
		var y0 := cy_i * dim * dim
		for cz_i in grid_w:
			var z0 := cz_i * dim
			for cx_i in grid_w:
				# 8 Eckenwerte holen
				var mask := 0
				for ci in 8:
					var off: Vector3i = CORNER_OFFSETS[ci]
					var idx := (cy_i + off.y) * dim * dim + (cz_i + off.z) * dim + (cx_i + off.x)
					var v := density[idx]
					c_vals[ci] = v
					if v >= 0.0:
						mask |= (1 << ci)
				if mask == 0 or mask == 255:
					continue

				# Schnittpunkte auf allen 12 Kanten mitteln
				var pos_sum := Vector3.ZERO
				var cross_count := 0
				for e in CUBE_EDGES:
					var i0: int = e[0]
					var i1: int = e[1]
					var v0 := c_vals[i0]
					var v1 := c_vals[i1]
					if (v0 >= 0.0) == (v1 >= 0.0):
						continue
					var denom := v0 - v1
					var t := 0.5
					if absf(denom) > 0.0001:
						t = clampf(v0 / denom, 0.0, 1.0)
					var p0 := Vector3(CORNER_OFFSETS[i0])
					var p1 := Vector3(CORNER_OFFSETS[i1])
					pos_sum += p0.lerp(p1, t)
					cross_count += 1

				if cross_count == 0:
					continue

				var avg_local := pos_sum / float(cross_count)
				var vx := float(cx_i - 1) + avg_local.x
				var vy := wy_base + avg_local.y
				var vz := float(cz_i - 1) + avg_local.z

				# Normale aus Zentraldifferenz des Dichtefelds (saubere glatte Schattierung)
				var gx := _sample_grid(density, dim, y_len, cx_i + 1, cy_i, cz_i) - _sample_grid(density, dim, y_len, cx_i - 1, cy_i, cz_i)
				var gy := _sample_grid(density, dim, y_len, cx_i, cy_i + 1, cz_i) - _sample_grid(density, dim, y_len, cx_i, cy_i - 1, cz_i)
				var gz := _sample_grid(density, dim, y_len, cx_i, cy_i, cz_i + 1) - _sample_grid(density, dim, y_len, cx_i, cy_i, cz_i - 1)
				var norm := -Vector3(gx, gy, gz)
				if norm.length_squared() < 0.00001:
					norm = Vector3.UP
				else:
					norm = norm.normalized()

				# Hoehlen- & Ausgrabungs-Masken in Vertex Color (R=cave, G=0, B=carved)
				var col_sy := heights[clampi(cz_i, 0, dim - 1) * dim + clampi(cx_i, 0, dim - 1)]
				var cave_mask := clampf((col_sy - vy - 2.5) / 7.5, 0.0, 1.0)
				if vy < 58.0 and col_sy > 60.0:
					cave_mask = maxf(cave_mask, clampf((58.0 - vy) / 10.0, 0.0, 1.0))
				var carved_val := 0.0
				if has_carved:
					var cf_idx := y0 + z0 + cx_i
					if cf_idx >= 0 and cf_idx < carved_flags.size() and carved_flags[cf_idx] != 0:
						carved_val = 1.0

				var v_idx := verts.size()
				verts.append(Vector3(vx, vy, vz))
				norms.append(norm)
				cols.append(Color(cave_mask, 0.0, carved_val, 1.0))
				cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i] = v_idx

	# Quads zwischen benachbarten Zellen mit Vorzeichenwechsel verbinden
	for cy_i in range(1, grid_h):
		for cz_i in range(1, grid_w):
			for cx_i in range(1, grid_w):
				var v000 := _sample_grid(density, dim, y_len, cx_i, cy_i, cz_i)
				var s0 := v000 >= 0.0

				# Kante entlang X
				var vx_next := _sample_grid(density, dim, y_len, cx_i + 1, cy_i, cz_i)
				if s0 != (vx_next >= 0.0) and cy_i < grid_h and cz_i < grid_w:
					var a := cell_to_vert[(cy_i - 1) * grid_w * grid_w + (cz_i - 1) * grid_w + cx_i]
					var b := cell_to_vert[(cy_i - 1) * grid_w * grid_w + cz_i * grid_w + cx_i]
					var c := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i]
					var d := cell_to_vert[cy_i * grid_w * grid_w + (cz_i - 1) * grid_w + cx_i]
					if a >= 0 and b >= 0 and c >= 0 and d >= 0:
						_emit_quad(indices, col_faces, verts, norms, a, b, c, d, build_collision)

				# Kante entlang Y
				var vy_next := _sample_grid(density, dim, y_len, cx_i, cy_i + 1, cz_i)
				if s0 != (vy_next >= 0.0):
					var a := cell_to_vert[cy_i * grid_w * grid_w + (cz_i - 1) * grid_w + (cx_i - 1)]
					var b := cell_to_vert[cy_i * grid_w * grid_w + (cz_i - 1) * grid_w + cx_i]
					var c := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i]
					var d := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + (cx_i - 1)]
					if a >= 0 and b >= 0 and c >= 0 and d >= 0:
						_emit_quad(indices, col_faces, verts, norms, a, b, c, d, build_collision)

				# Kante entlang Z
				var vz_next := _sample_grid(density, dim, y_len, cx_i, cy_i, cz_i + 1)
				if s0 != (vz_next >= 0.0):
					var a := cell_to_vert[(cy_i - 1) * grid_w * grid_w + cz_i * grid_w + (cx_i - 1)]
					var b := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + (cx_i - 1)]
					var c := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i]
					var d := cell_to_vert[(cy_i - 1) * grid_w * grid_w + cz_i * grid_w + cx_i]
					if a >= 0 and b >= 0 and c >= 0 and d >= 0:
						_emit_quad(indices, col_faces, verts, norms, a, b, c, d, build_collision)

	var solid_arrays: Array = []
	if verts.size() > 0 and indices.size() > 0:
		solid_arrays.resize(Mesh.ARRAY_MAX)
		solid_arrays[Mesh.ARRAY_VERTEX] = verts
		solid_arrays[Mesh.ARRAY_NORMAL] = norms
		solid_arrays[Mesh.ARRAY_COLOR] = cols
		solid_arrays[Mesh.ARRAY_INDEX] = indices

	# Dynamische Kuesten-Wasserflaeche (Alpha = Schaumfaktor nahe Land)
	var water_arrays := _build_water_sheet(heights, dim)

	return {
		"coord": Vector2i(cx, cz),
		"solid_arrays": solid_arrays,
		"water_arrays": water_arrays,
		"collision_faces": col_faces,
		"trees": prop_trees,
		"rocks": prop_rocks,
		"crystals": prop_crystals
	}


static func _sample_grid(density: PackedFloat32Array, dim: int, y_len: int, x: int, y: int, z: int) -> float:
	var cx := clampi(x, 0, dim - 1)
	var cy := clampi(y, 0, y_len - 1)
	var cz := clampi(z, 0, dim - 1)
	return density[cy * dim * dim + cz * dim + cx]


## Richtet das Quad automatisch entlang der durchschnittlichen Outward-Normale aus (Godot 4 CW Front-Face).
static func _emit_quad(
	indices: PackedInt32Array,
	col_faces: PackedVector3Array,
	verts: PackedVector3Array,
	norms: PackedVector3Array,
	a: int, b: int, c: int, d: int,
	build_col: bool
) -> void:
	var pa := verts[a]
	var pb := verts[b]
	var pc := verts[c]
	var pd := verts[d]
	var avg_n := norms[a] + norms[b] + norms[c] + norms[d]
	# Verifiziert fuer Godot 4 CW Front-Face: (pc - pa).cross(pb - pa) zeigt nach aussen
	var tri_n := (pc - pa).cross(pb - pa)
	if tri_n.dot(avg_n) >= 0.0:
		indices.append(a); indices.append(b); indices.append(c)
		indices.append(a); indices.append(c); indices.append(d)
		if build_col:
			col_faces.append(pa); col_faces.append(pb); col_faces.append(pc)
			col_faces.append(pa); col_faces.append(pc); col_faces.append(pd)
	else:
		indices.append(a); indices.append(c); indices.append(b)
		indices.append(a); indices.append(d); indices.append(c)
		if build_col:
			col_faces.append(pa); col_faces.append(pc); col_faces.append(pb)
			col_faces.append(pa); col_faces.append(pd); col_faces.append(pc)


static func _build_water_sheet(heights: PackedFloat32Array, dim: int) -> Array:
	var has_shore := false
	for lz in CHUNK_SIZE:
		for lx in CHUNK_SIZE:
			if heights[(lz + 1) * dim + (lx + 1)] <= float(TerrainGenerator.SEA_LEVEL + 3):
				has_shore = true
				break
		if has_shore:
			break
	if not has_shore:
		return []

	var sea_y := float(TerrainGenerator.SEA_LEVEL) + 0.35 - WATER_DROP
	var s := float(CHUNK_SIZE)
	var w_verts := PackedVector3Array([
		Vector3(0.0, sea_y, 0.0),
		Vector3(s, sea_y, 0.0),
		Vector3(s, sea_y, s),
		Vector3(0.0, sea_y, s)
	])
	var w_norms := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	var w_cols := PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.25),
		Color(1.0, 1.0, 1.0, 0.25),
		Color(1.0, 1.0, 1.0, 0.25),
		Color(1.0, 1.0, 1.0, 0.25)
	])
	var w_idx := PackedInt32Array([0, 1, 2, 0, 2, 3])

	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = w_verts
	arr[Mesh.ARRAY_NORMAL] = w_norms
	arr[Mesh.ARRAY_COLOR] = w_cols
	arr[Mesh.ARRAY_INDEX] = w_idx
	return arr
