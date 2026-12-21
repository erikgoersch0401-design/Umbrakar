class_name SmoothChunkMesher
extends RefCounted

## Smooth Surface Nets Mesher fuer Umbrakar: Hollow (v0.5.0).
## - Organische Berge/Klippen/Hoehlen ohne Block-Look (1-Voxel-Rand fuer nahtlose Chunk-Grenzen)
## - Flaechengewichtete weiche Normalen (keine harten Facetten!)
## - Unterteiltes 8x8-Wasser-Mesh mit echter Wassertiefe in COLOR.r (tuerkis -> tiefblau + Schaumkante)
## - Verteilt 9 Baum-/Buscharten, Bodenbewuchs & 9 Steinarten deterministisch aus dem Seed

const CHUNK_SIZE := 16
const WATER_DROP := 0.15

const CORNER_OFFSETS := [
	Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0),
	Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)
]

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
	var dim := CHUNK_SIZE + 2
	var heights := PackedFloat32Array()
	heights.resize(dim * dim)
	var min_sy := 256.0
	var max_sy := 0.0

	var trees_by_species: Dictionary = {} # String -> Array[Transform3D]
	var ground_by_type: Dictionary = {}   # String -> Array[Transform3D]
	var rocks_by_type: Dictionary = {}    # String -> Array[Transform3D]
	var tree_colliders: Array[Vector3] = []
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

			if lx < 1 or lx > CHUNK_SIZE or lz < 1 or lz > CHUNK_SIZE:
				continue

			var fx := float(lx - 1) + 0.5
			var fz := float(lz - 1) + 0.5
			var fwx := float(wx) + 0.5
			var fwz := float(wz) + 0.5
			var e_dx := fwx - ent_pos.x
			var e_dz := fwz - ent_pos.z
			var near_entrance := (e_dx * e_dx + e_dz * e_dz) < 14.0 * 14.0
			var solid_here := generator.sample_density_with_surface(fwx, sy - 0.6, fwz, sy) >= 0.0
			var h_hash := WorldSeed.hash_2d(wx, wz, generator.world_seed.tree_seed)
			var r_hash := WorldSeed.hash_2d(wx + 31, wz - 17, generator.world_seed.detail_seed)
			var biome := int(info["biome"])

			# Echte 3D-Baeume (9 Arten nach Biom verteilt)
			if solid_here and not near_entrance and bool(info["has_tree"]) and sy >= float(TerrainGenerator.SEA_LEVEL + 2) and sy <= 112.0:
				var species := _pick_tree_species(biome, sy, h_hash)
				var sc_y := 0.78 + float(h_hash % 42) * 0.014
				var sc_xz := 0.80 + float((h_hash >> 4) % 34) * 0.013
				var yaw := float(h_hash % 360) * (PI / 180.0)
				var tr := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc_xz, sc_y, sc_xz)), Vector3(fx, sy - 0.55, fz))
				_append_tr(trees_by_species, species, tr)
				if species != "bush" and species != "sapling":
					tree_colliders.append(Vector3(fx, sy + 1.8, fz))

			# Buesche & Setzlinge in offenen Bereichen
			elif solid_here and not near_entrance and sy >= float(TerrainGenerator.SEA_LEVEL + 3) and sy <= 104.0 and (r_hash % 37) == 0:
				var b_sp := "bush" if (r_hash % 3 != 0) else "sapling"
				var bsc := 0.75 + float(r_hash % 35) * 0.015
				var byaw := float(r_hash % 360) * (PI / 180.0)
				_append_tr(trees_by_species, b_sp, Transform3D(Basis(Vector3.UP, byaw).scaled(Vector3.ONE * bsc), Vector3(fx, sy - 0.35, fz)))

			# Schilf & Treibholz streng am flachen Ufer (kein Schilf in tiefem Wasser!)
			elif solid_here and not near_entrance and sy >= float(TerrainGenerator.SEA_LEVEL) - 0.6 and sy <= float(TerrainGenerator.SEA_LEVEL) + 1.3:
				var nb_min := minf(
					minf(float(generator.get_column_info(wx + 1, wz)["surface_y"]), float(generator.get_column_info(wx - 1, wz)["surface_y"])),
					minf(float(generator.get_column_info(wx, wz + 1)["surface_y"]), float(generator.get_column_info(wx, wz - 1)["surface_y"]))
				)
				var nb_max := maxf(
					maxf(float(generator.get_column_info(wx + 1, wz)["surface_y"]), float(generator.get_column_info(wx - 1, wz)["surface_y"])),
					maxf(float(generator.get_column_info(wx, wz + 1)["surface_y"]), float(generator.get_column_info(wx, wz - 1)["surface_y"]))
				)
				var is_gentle := (nb_max - nb_min) <= 2.2
				if is_gentle and (r_hash % 19) == 0:
					var ryaw := float(r_hash % 360) * (PI / 180.0)
					_append_tr(ground_by_type, "reeds", Transform3D(Basis(Vector3.UP, ryaw), Vector3(fx, sy - 0.25, fz)))
				elif is_gentle and sy >= float(TerrainGenerator.SEA_LEVEL) + 0.4 and (r_hash % 61) == 0:
					var dyaw := float(r_hash % 360) * (PI / 180.0)
					_append_tr(ground_by_type, "driftwood", Transform3D(Basis(Vector3.UP, dyaw), Vector3(fx, sy - 0.14, fz)))
				elif (r_hash % 23) == 0:
					var pyaw := float(r_hash % 360) * (PI / 180.0)
					var psc := 0.65 + float(r_hash % 40) * 0.015
					_append_tr(rocks_by_type, "flusskiesel", Transform3D(Basis(Vector3.UP, pyaw).scaled(Vector3.ONE * psc), Vector3(fx, sy - 0.22, fz)))

			# Grasbueschel, Farn & Wildblumen nur auf flachem trockenem Boden
			if solid_here and not near_entrance and sy >= float(TerrainGenerator.SEA_LEVEL + 3.2) and sy <= 104.0:
				var patch := sin(fwx * 0.11) * cos(fwz * 0.11)
				if patch > -0.15 and (r_hash % 7) == 0:
					var g_sy_x := float(generator.get_column_info(wx + 1, wz)["surface_y"])
					var g_sy_z := float(generator.get_column_info(wx, wz + 1)["surface_y"])
					if absf(sy - g_sy_x) <= 1.4 and absf(sy - g_sy_z) <= 1.4:
						var g_kind := "grass_tuft"
						if biome == TerrainGenerator.BIOME_FOREST and (r_hash % 3 == 0):
							g_kind = "fern"
						elif biome == TerrainGenerator.BIOME_PLAINS and (r_hash % 11 == 0):
							g_kind = "wildflower"
						var gsc := 0.78 + float(r_hash % 45) * 0.012
						var gyaw := float(r_hash % 360) * (PI / 180.0)
						_append_tr(ground_by_type, g_kind, Transform3D(Basis(Vector3.UP, gyaw).scaled(Vector3.ONE * gsc), Vector3(fx, sy - 0.28, fz)))

			# 9 Steinarten (fest im Boden eingebettet -> -0.35m)
			if solid_here and not near_entrance and sy >= float(TerrainGenerator.SEA_LEVEL + 1) and (r_hash % 41) == 0:
				var r_type := _pick_rock_type(biome, sy, r_hash)
				var rsc := 0.62 + float(r_hash % 68) * 0.016
				var ryaw := float(r_hash % 360) * (PI / 180.0)
				_append_tr(rocks_by_type, r_type, Transform3D(Basis(Vector3.UP, ryaw).scaled(Vector3(rsc * 1.12, rsc * 0.85, rsc)), Vector3(fx, sy - 0.35, fz)))

			# Leuchtende blaue Hollow-Kristalle & seltene Nachtglanz/Glutader-Steine unter Tage
			if lx % 5 == 2 and lz % 5 == 2:
				var ch := WorldSeed.hash_2d(wx - 7, wz + 19, generator.world_seed.master_hash)
				if (ch % 3) == 0:
					for cy_test in [26.0, 34.0, 42.0]:
						var d_here := generator.sample_density_with_surface(fwx, cy_test, fwz, sy)
						var d_below := generator.sample_density_with_surface(fwx, cy_test - 2.0, fwz, sy)
						if d_here < -0.5 and d_below >= 0.0:
							prop_crystals.append(Vector3(fx, cy_test - 1.2, fz))
							var sub_rt := "nachtglanz" if cy_test > 30.0 else "glutader"
							_append_tr(rocks_by_type, sub_rt, Transform3D(Basis(Vector3.UP, float(ch % 360) * 0.017), Vector3(fx + 1.1, cy_test - 1.4, fz - 0.8)))
							break

	var min_y := 6
	var max_y := mini(248, int(ceil(max_sy)) + 3)

	var y_len := max_y - min_y + 2
	var density := PackedFloat32Array()
	density.resize(dim * y_len * dim)
	var carved_flags := PackedByteArray()
	carved_flags.resize(dim * y_len * dim)

	# Nachbar-Deltas laden, damit Chunk-Raender beim Graben/Bauen 100% nahtlos bleiben
	var delta_cache: Dictionary = {}
	var any_deltas := false
	if delta_storage != null:
		for ndz in range(-1, 2):
			for ndx in range(-1, 2):
				var ncx := cx + ndx
				var ncz := cz + ndz
				if delta_storage.has_chunk_deltas(ncx, ncz):
					delta_cache[Vector2i(ncx, ncz)] = delta_storage.get_chunk_deltas_copy(ncx, ncz)
					any_deltas = true

	var has_carved := false
	for ly in y_len:
		var wy := float(min_y + ly)
		var iy := int(wy)
		var y_base := ly * dim * dim
		for lz in dim:
			var wz_i := base_wz + lz - 1
			var wz := float(wz_i)
			var z_base := y_base + lz * dim
			var ncz := int(floor(float(wz_i) / float(CHUNK_SIZE)))
			var nlz := posmod(wz_i, CHUNK_SIZE)
			for lx in dim:
				var wx_i := base_wx + lx - 1
				var wx := float(wx_i)
				var sy := heights[lz * dim + lx]
				var d := generator.sample_density_with_surface(wx, wy, wz, sy)
				if any_deltas and iy >= 0 and iy < 256:
					var ncx := int(floor(float(wx_i) / float(CHUNK_SIZE)))
					var nkey := Vector2i(ncx, ncz)
					if delta_cache.has(nkey):
						var nlx := posmod(wx_i, CHUNK_SIZE)
						var l_idx := nlx + (nlz << 4) + (iy << 8)
						var dmap: Dictionary = delta_cache[nkey]
						if dmap.has(l_idx):
							var bid := int(dmap[l_idx])
							d = -2.2 if bid == BlockRegistry.AIR else maxf(d, 2.2)
							carved_flags[z_base + lx] = 1
							has_carved = true
				density[z_base + lx] = d

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var indices := PackedInt32Array()
	var col_faces := PackedVector3Array()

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
					var t := clampf(v0 / denom, 0.0, 1.0) if absf(denom) > 0.0001 else 0.5
					pos_sum += Vector3(CORNER_OFFSETS[i0]).lerp(Vector3(CORNER_OFFSETS[i1]), t)
					cross_count += 1
				if cross_count == 0:
					continue

				var avg_local := pos_sum / float(cross_count)
				var vx := float(cx_i - 1) + avg_local.x
				var vy := wy_base + avg_local.y
				var vz := float(cz_i - 1) + avg_local.z

				var gx := _sample_grid(density, dim, y_len, cx_i + 1, cy_i, cz_i) - _sample_grid(density, dim, y_len, cx_i - 1, cy_i, cz_i)
				var gy := _sample_grid(density, dim, y_len, cx_i, cy_i + 1, cz_i) - _sample_grid(density, dim, y_len, cx_i, cy_i - 1, cz_i)
				var gz := _sample_grid(density, dim, y_len, cx_i, cy_i, cz_i + 1) - _sample_grid(density, dim, y_len, cx_i, cy_i, cz_i - 1)
				var norm := -Vector3(gx, gy, gz)
				norm = norm.normalized() if norm.length_squared() > 0.00001 else Vector3.UP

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

	for cy_i in range(1, grid_h):
		for cz_i in range(1, grid_w):
			for cx_i in range(1, grid_w):
				var v000 := _sample_grid(density, dim, y_len, cx_i, cy_i, cz_i)
				var s0 := v000 >= 0.0

				if s0 != (_sample_grid(density, dim, y_len, cx_i + 1, cy_i, cz_i) >= 0.0):
					var a := cell_to_vert[(cy_i - 1) * grid_w * grid_w + (cz_i - 1) * grid_w + cx_i]
					var b := cell_to_vert[(cy_i - 1) * grid_w * grid_w + cz_i * grid_w + cx_i]
					var c := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i]
					var d := cell_to_vert[cy_i * grid_w * grid_w + (cz_i - 1) * grid_w + cx_i]
					if a >= 0 and b >= 0 and c >= 0 and d >= 0:
						_emit_quad(indices, col_faces, verts, Vector3(1.0, 0.0, 0.0) if s0 else Vector3(-1.0, 0.0, 0.0), a, b, c, d, build_collision)

				if s0 != (_sample_grid(density, dim, y_len, cx_i, cy_i + 1, cz_i) >= 0.0):
					var a := cell_to_vert[cy_i * grid_w * grid_w + (cz_i - 1) * grid_w + (cx_i - 1)]
					var b := cell_to_vert[cy_i * grid_w * grid_w + (cz_i - 1) * grid_w + cx_i]
					var c := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i]
					var d := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + (cx_i - 1)]
					if a >= 0 and b >= 0 and c >= 0 and d >= 0:
						_emit_quad(indices, col_faces, verts, Vector3(0.0, 1.0, 0.0) if s0 else Vector3(0.0, -1.0, 0.0), a, b, c, d, build_collision)

				if s0 != (_sample_grid(density, dim, y_len, cx_i, cy_i, cz_i + 1) >= 0.0):
					var a := cell_to_vert[(cy_i - 1) * grid_w * grid_w + cz_i * grid_w + (cx_i - 1)]
					var b := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + (cx_i - 1)]
					var c := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i]
					var d := cell_to_vert[(cy_i - 1) * grid_w * grid_w + cz_i * grid_w + cx_i]
					if a >= 0 and b >= 0 and c >= 0 and d >= 0:
						_emit_quad(indices, col_faces, verts, Vector3(0.0, 0.0, 1.0) if s0 else Vector3(0.0, 0.0, -1.0), a, b, c, d, build_collision)

	var solid_arrays: Array = []
	if verts.size() > 0 and indices.size() > 0:
		# Weiche flaechengewichtete Normalen berechnen (eliminiert facettierte Optik!)
		var smooth_norms := PackedVector3Array()
		smooth_norms.resize(verts.size())
		for i in range(0, indices.size(), 3):
			var ia := indices[i]
			var ib := indices[i + 1]
			var ic := indices[i + 2]
			var fn := (verts[ic] - verts[ia]).cross(verts[ib] - verts[ia])
			smooth_norms[ia] += fn
			smooth_norms[ib] += fn
			smooth_norms[ic] += fn
		for i in smooth_norms.size():
			var n := smooth_norms[i]
			smooth_norms[i] = n.normalized() if n.length_squared() > 0.00001 else norms[i]

		solid_arrays.resize(Mesh.ARRAY_MAX)
		solid_arrays[Mesh.ARRAY_VERTEX] = verts
		solid_arrays[Mesh.ARRAY_NORMAL] = smooth_norms
		solid_arrays[Mesh.ARRAY_COLOR] = cols
		solid_arrays[Mesh.ARRAY_INDEX] = indices

	var water_arrays := _build_subdivided_water(heights, dim)

	return {
		"coord": Vector2i(cx, cz),
		"solid_arrays": solid_arrays,
		"water_arrays": water_arrays,
		"collision_faces": col_faces,
		"trees_by_species": trees_by_species,
		"ground_by_type": ground_by_type,
		"rocks_by_type": rocks_by_type,
		"tree_colliders": tree_colliders,
		"crystals": prop_crystals
	}


static func _pick_tree_species(biome: int, sy: float, h: int) -> String:
	if sy <= float(TerrainGenerator.SEA_LEVEL + 4) and (h % 3 == 0):
		return "willow"
	if biome == TerrainGenerator.BIOME_PLAINS:
		var m := h % 5
		return "oak" if m <= 1 else ("birch" if m <= 3 else "dead_tree")
	if sy > 88.0:
		return "spruce" if (h % 2 == 0) else "fir"
	var fm := h % 10
	if fm <= 2: return "spruce"
	if fm <= 4: return "fir"
	if fm <= 6: return "pine"
	if fm == 7: return "birch"
	if fm == 8: return "oak"
	return "dead_tree"


static func _pick_rock_type(biome: int, sy: float, h: int) -> String:
	if sy <= float(TerrainGenerator.SEA_LEVEL + 2):
		return "flusskiesel" if (h % 2 == 0) else "schiefer"
	if biome == TerrainGenerator.BIOME_GIGANT or sy > 96.0:
		var m := h % 4
		return "granit" if m == 0 else ("basalt" if m == 1 else "felsen")
	var rm := h % 12
	if rm <= 4: return "felsen"      # klassisches Hauptgestein
	if rm == 5: return "granit"
	if rm == 6: return "basalt"
	if rm == 7: return "sandstein"
	if rm == 8: return "kalkstein"
	if rm == 9: return "schiefer"
	if rm == 10: return "felsen"
	return "granit"


static func _append_tr(dict: Dictionary, key: String, tr: Transform3D) -> void:
	if not dict.has(key):
		var arr: Array[Transform3D] = []
		dict[key] = arr
	dict[key].append(tr)


static func _sample_grid(density: PackedFloat32Array, dim: int, y_len: int, x: int, y: int, z: int) -> float:
	return density[clampi(y, 0, y_len - 1) * dim * dim + clampi(z, 0, dim - 1) * dim + clampi(x, 0, dim - 1)]


static func _emit_quad(
	indices: PackedInt32Array,
	col_faces: PackedVector3Array,
	verts: PackedVector3Array,
	desired_normal: Vector3,
	a: int, b: int, c: int, d: int,
	build_col: bool
) -> void:
	var pa := verts[a]
	var pb := verts[b]
	var pc := verts[c]
	var pd := verts[d]
	var tri_n := (pc - pa).cross(pb - pa) + (pd - pa).cross(pc - pa)
	if tri_n.dot(desired_normal) >= 0.0:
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


static func _build_subdivided_water(heights: PackedFloat32Array, dim: int) -> Array:
	var water_cap := float(TerrainGenerator.SEA_LEVEL) + 2.2
	var has_water := false
	for lz in CHUNK_SIZE:
		for lx in CHUNK_SIZE:
			if heights[(lz + 1) * dim + (lx + 1)] <= water_cap:
				has_water = true
				break
		if has_water:
			break
	if not has_water:
		return []

	var sub := 8
	var step := float(CHUNK_SIZE) / float(sub)
	var sea_y := float(TerrainGenerator.SEA_LEVEL) + 0.35 - WATER_DROP

	var w_verts := PackedVector3Array()
	var w_norms := PackedVector3Array()
	var w_tans := PackedFloat32Array()
	var w_uvs := PackedVector2Array()
	var w_cols := PackedColorArray()
	var w_idx := PackedInt32Array()
	var corner_h := PackedFloat32Array()
	corner_h.resize((sub + 1) * (sub + 1))

	for gz in range(sub + 1):
		for gx in range(sub + 1):
			var lx := float(gx) * step
			var lz := float(gz) * step
			var hx := clampi(int(round(lx)) + 1, 0, dim - 1)
			var hz := clampi(int(round(lz)) + 1, 0, dim - 1)
			var sy := heights[hz * dim + hx]
			corner_h[gz * (sub + 1) + gx] = sy
			var depth := clampf((sea_y - sy) / 16.0, 0.0, 1.0)
			w_verts.append(Vector3(lx, sea_y, lz))
			w_norms.append(Vector3.UP)
			w_tans.append(1.0); w_tans.append(0.0); w_tans.append(0.0); w_tans.append(1.0)
			w_uvs.append(Vector2(lx / float(CHUNK_SIZE), lz / float(CHUNK_SIZE)))
			w_cols.append(Color(depth, 0.0, 0.0, 1.0))

	var stride := sub + 1
	for gz in sub:
		for gx in sub:
			var i0 := gz * stride + gx
			var i1 := i0 + 1
			var i2 := i0 + stride + 1
			var i3 := i0 + stride
			# Nur Wasser-Zellen erzeugen, die wirklich an Wasser/Flut-Bereich grenzen (nie unter trockenen Haengen!)
			if corner_h[i0] > water_cap and corner_h[i1] > water_cap and corner_h[i2] > water_cap and corner_h[i3] > water_cap:
				continue
			w_idx.append(i0); w_idx.append(i1); w_idx.append(i2)
			w_idx.append(i0); w_idx.append(i2); w_idx.append(i3)

	if w_idx.is_empty():
		return []

	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = w_verts
	arr[Mesh.ARRAY_NORMAL] = w_norms
	arr[Mesh.ARRAY_TANGENT] = w_tans
	arr[Mesh.ARRAY_TEX_UV] = w_uvs
	arr[Mesh.ARRAY_COLOR] = w_cols
	arr[Mesh.ARRAY_INDEX] = w_idx
	return arr
