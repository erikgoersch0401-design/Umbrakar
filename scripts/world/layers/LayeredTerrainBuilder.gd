class_name LayeredTerrainBuilder
extends RefCounted

## Baut ein geschlossenes, hohlraumfreies 3-Schichten-Mesh samt Kollision
## aus exakt denselben Daten (TerrainLayerData).
## Randregel: Eingebetteter Saum (Skirt) zieht Aussenraender nach unten, sodass
## man von keiner Kameraposition unter eine Schicht blicken kann.

const SKIRT_DEPTH_M := 6.0


static func build_mesh_and_collision(data: TerrainLayerData, include_skirts: bool = true) -> Dictionary:
	var w := data.width
	var d := data.depth
	var cs := data.cell_size
	var vert_count := w * d

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	verts.resize(vert_count)
	norms.resize(vert_count)
	uvs.resize(vert_count)
	uv2s.resize(vert_count)
	cols.resize(vert_count)

	# 1. Vertices, Normalen, Gewichte (Summe == 1.0) & Pruef-Metadaten
	for iz in d:
		for ix in w:
			var i := iz * w + ix
			var wx := data.origin_xz.x + float(ix) * cs
			var wz := data.origin_xz.y + float(iz) * cs
			var h := data.total_height[i]
			verts[i] = Vector3(wx, h, wz)
			uvs[i] = Vector2(wx, wz)

			var h_l := data.total_height[data.idx(ix - 1, iz)]
			var h_r := data.total_height[data.idx(ix + 1, iz)]
			var h_d := data.total_height[data.idx(ix, iz - 1)]
			var h_u := data.total_height[data.idx(ix, iz + 1)]
			var n := Vector3(h_l - h_r, 2.0 * cs, h_d - h_u).normalized()
			norms[i] = n

			var wr := data.w_rock[i]
			var wm := data.w_meadow[i]
			var we := data.w_earth[i]
			var ws := maxf(0.0001, wr + wm + we)
			wr /= ws; wm /= ws; we /= ws
			var gap_a := 1.0 if data.gap_flag[i] != 0 else 0.0
			cols[i] = Color(wr, wm, we, gap_a)
			# UV2.x = Kollisions-Abweichung (0.0 weil identische Dreiecke), UV2.y = Hangneigung in Grad
			uv2s[i] = Vector2(0.0, data.slope_deg[i])

	var indices := PackedInt32Array()
	var quad_count := (w - 1) * (d - 1)
	indices.resize(quad_count * 6)
	var k := 0
	for iz in (d - 1):
		for ix in (w - 1):
			var a := iz * w + ix
			var b := a + 1
			var c := a + w
			var e := c + 1
			# CCW von oben (sichtbare Normale zeigt nach +Y)
			indices[k] = a; indices[k + 1] = b; indices[k + 2] = c; k += 3
			indices[k] = b; indices[k + 1] = e; indices[k + 2] = c; k += 3

	# Kollisions-Dreiecke exakt aus derselben Oberflaeche (kein Auseinanderlaufen moeglich!)
	var col_faces := PackedVector3Array()
	col_faces.resize(indices.size())
	for ti in indices.size():
		col_faces[ti] = verts[indices[ti]]

	# 2. Eingebettete Saum-Raender (Skirts) — nur visuell, damit keine Luecke unter Schichten entsteht
	if include_skirts:
		_append_skirt_edge(verts, norms, uvs, uv2s, cols, indices, _edge_indices_row(w, 0), true, SKIRT_DEPTH_M)
		_append_skirt_edge(verts, norms, uvs, uv2s, cols, indices, _edge_indices_row(w, d - 1), false, SKIRT_DEPTH_M)
		_append_skirt_edge(verts, norms, uvs, uv2s, cols, indices, _edge_indices_col(w, d, 0), false, SKIRT_DEPTH_M)
		_append_skirt_edge(verts, norms, uvs, uv2s, cols, indices, _edge_indices_col(w, d, w - 1), true, SKIRT_DEPTH_M)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(col_faces)

	var max_col_err := measure_collision_deviation(data, col_faces)
	return {
		"mesh": mesh,
		"collision_shape": shape,
		"vertex_count": verts.size(),
		"triangle_count": indices.size() / 3,
		"collision_triangles": col_faces.size() / 3,
		"max_collision_deviation_m": max_col_err,
	}


static func measure_collision_deviation(data: TerrainLayerData, col_faces: PackedVector3Array) -> float:
	var max_err := 0.0
	for i in range(0, col_faces.size(), 9):
		var v: Vector3 = col_faces[i]
		var h_data := data.sample_height_world(v.x, v.z)
		max_err = maxf(max_err, absf(v.y - h_data))
	return max_err


static func measure_chunk_seam_error(left: TerrainLayerData, right: TerrainLayerData) -> Dictionary:
	var max_h_err := 0.0
	var max_w_err := 0.0
	var rows := mini(left.depth, right.depth)
	for iz in rows:
		var li := iz * left.width + (left.width - 1)
		var ri := iz * right.width + 0
		max_h_err = maxf(max_h_err, absf(left.total_height[li] - right.total_height[ri]))
		var w_diff := absf(left.w_rock[li] - right.w_rock[ri]) + absf(left.w_earth[li] - right.w_earth[ri]) + absf(left.w_meadow[li] - right.w_meadow[ri])
		max_w_err = maxf(max_w_err, w_diff)
	return {
		"max_height_err_m": max_h_err,
		"max_weight_err": max_w_err,
		"samples": rows,
	}


static func populate_from_profile(data: TerrainLayerData, profile: Dictionary, seed_val: int) -> void:
	var layers: Dictionary = profile.get("layers", {})
	var shape: Dictionary = profile.get("shape", {})
	var water: Dictionary = profile.get("water", {})

	data.water_level = float(water.get("level_m", TerrainLayerData.DEFAULT_WATER_LEVEL))
	data.rock_slope_start_deg = float(layers.get("rock_slope_start_deg", 24.0))
	data.rock_slope_full_deg = float(layers.get("rock_slope_full_deg", 42.0))
	data.earth_slope_full_deg = float(layers.get("earth_slope_full_deg", 30.0))
	data.meadow_min_moisture = float(layers.get("meadow_min_moisture", 0.22))
	data.meadow_max_height = float(layers.get("meadow_max_height_m", 112.0))
	data.walk_max_slope_deg = float(layers.get("walk_max_slope_deg", 30.0))
	data.slide_max_slope_deg = float(layers.get("slide_max_slope_deg", 46.0))
	data.micro_meadow_amp_m = float(layers.get("micro_meadow_amp_m", 0.08))
	data.micro_earth_amp_m = float(layers.get("micro_earth_amp_m", 0.35))
	data.micro_rock_step_m = float(layers.get("micro_rock_step_m", 0.90))

	var base_y := float(shape.get("base_height_m", 66.5))
	var hill_amp := float(shape.get("hill_amplitude_m", 11.5))
	var hill_freq := float(shape.get("hill_frequency", 0.018))
	var highland_amp := float(shape.get("highland_amplitude_m", 18.0))
	var earth_base := float(layers.get("earth_base_thickness_m", 0.55))
	var meadow_base := float(layers.get("meadow_base_thickness_m", 0.14))

	var n_macro := FastNoiseLite.new()
	n_macro.seed = seed_val
	n_macro.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_macro.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_macro.fractal_octaves = 4
	n_macro.frequency = hill_freq

	var n_ridge := FastNoiseLite.new()
	n_ridge.seed = seed_val + 101
	n_ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_ridge.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_ridge.fractal_octaves = 3
	n_ridge.frequency = hill_freq * 0.62

	var n_micro := FastNoiseLite.new()
	n_micro.seed = seed_val + 307
	n_micro.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_micro.frequency = 0.085

	var n_moist := FastNoiseLite.new()
	n_moist.seed = seed_val + 613
	n_moist.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_moist.frequency = 0.024

	for iz in data.depth:
		for ix in data.width:
			var i := iz * data.width + ix
			var wp := data.grid_to_world_xz(ix, iz)
			var h_m := n_macro.get_noise_2d(wp.x, wp.y) * hill_amp
			# Hochland-Ruecken im hinteren Bereich (+Z / -Z Sanfter Anstieg)
			var ridge_mask := smoothstep(10.0, 56.0, wp.y + 8.0)
			var h_high := (n_ridge.get_noise_2d(wp.x, wp.y) * 0.5 + 0.5) * highland_amp * ridge_mask
			# Kleine, lesbare Felsstufen nur bei steileren Flanken
			var raw_rock := base_y + h_m + h_high
			var step_t := clampf((raw_rock - (base_y + 10.0)) / 12.0, 0.0, 1.0)
			var rock_step: float = floor(raw_rock / maxf(0.4, data.micro_rock_step_m)) * data.micro_rock_step_m
			var r_h := lerpf(raw_rock, rock_step, step_t * 0.14)

			# Erde-Schicht (Stufen/Boeschungen im Bereich ~0.25..0.95 m)
			var e_var := n_micro.get_noise_2d(wp.x + 19.0, wp.y - 11.0) * data.micro_earth_amp_m
			var e_t := maxf(0.08, earth_base + e_var - step_t * 0.34)

			# Wiese-Schicht (weiche Mikro-Wellen von wenigen cm bis Handbreit)
			var m_var := n_micro.get_noise_2d(wp.x * 2.1 - 7.0, wp.y * 2.1 + 13.0) * data.micro_meadow_amp_m
			var m_t := maxf(0.0, meadow_base + m_var - step_t * 0.10)

			var moist := clampf(0.56 + n_moist.get_noise_2d(wp.x, wp.y) * 0.34, 0.0, 1.0)

			data.base_rock_height[i] = r_h
			data.base_earth_thickness[i] = e_t
			data.base_meadow_thickness[i] = m_t
			data.base_moisture[i] = moist

	# Optionaler Sanfter Teich/Bachlauf falls im Profil aktiv
	if bool(water.get("has_stream", false)):
		data.river_points.clear()
		var pts: Array = water.get("stream_points", [])
		for p in pts:
			if p is Array and p.size() >= 2:
				data.river_points.append(Vector2(float(p[0]), float(p[1])))
		data.river_width = float(water.get("stream_width_m", 6.0))
		data.river_depth = float(water.get("stream_depth_m", 2.1))
	# 1-Zellen-Randhoehen (Halo) exakt aus derselben Hoehenformel fuer nahtlose Chunk-Materialgewichte
	data.border_h_left.resize(data.depth)
	data.border_h_right.resize(data.depth)
	data.border_h_down.resize(data.width)
	data.border_h_up.resize(data.width)
	var _sample_total := func(wp: Vector2) -> float:
		var h_m2 := n_macro.get_noise_2d(wp.x, wp.y) * hill_amp
		var rm2 := smoothstep(10.0, 56.0, wp.y + 8.0)
		var hh2 := (n_ridge.get_noise_2d(wp.x, wp.y) * 0.5 + 0.5) * highland_amp * rm2
		var rr2 := base_y + h_m2 + hh2
		var st2 := clampf((rr2 - (base_y + 10.0)) / 12.0, 0.0, 1.0)
		var rs2: float = floor(rr2 / maxf(0.4, data.micro_rock_step_m)) * data.micro_rock_step_m
		var rh2 := lerpf(rr2, rs2, st2 * 0.14)
		var et2 := maxf(0.08, earth_base + n_micro.get_noise_2d(wp.x + 19.0, wp.y - 11.0) * data.micro_earth_amp_m - st2 * 0.34)
		var mt2 := maxf(0.0, meadow_base + n_micro.get_noise_2d(wp.x * 2.1 - 7.0, wp.y * 2.1 + 13.0) * data.micro_meadow_amp_m - st2 * 0.10)
		var h2 := rh2 + et2 + mt2
		if data.river_points.size() >= 2:
			var rd := TerrainLayerData._dist_to_polyline(wp, data.river_points)
			if rd < data.river_width:
				var rt := clampf(1.0 - rd / data.river_width, 0.0, 1.0)
				h2 -= rt * rt * (3.0 - 2.0 * rt) * data.river_depth
		return h2

	for iz in data.depth:
		data.border_h_left[iz] = _sample_total.call(data.grid_to_world_xz(-1, iz))
		data.border_h_right[iz] = _sample_total.call(data.grid_to_world_xz(data.width, iz))
	for ix in data.width:
		data.border_h_down[ix] = _sample_total.call(data.grid_to_world_xz(ix, -1))
		data.border_h_up[ix] = _sample_total.call(data.grid_to_world_xz(ix, data.depth))

	data.recompute()


static func _edge_indices_row(w: int, row: int) -> PackedInt32Array:
	var arr := PackedInt32Array()
	arr.resize(w)
	for ix in w:
		arr[ix] = row * w + ix
	return arr


static func _edge_indices_col(w: int, d: int, col: int) -> PackedInt32Array:
	var arr := PackedInt32Array()
	arr.resize(d)
	for iz in d:
		arr[iz] = iz * w + col
	return arr


static func _append_skirt_edge(
	verts: PackedVector3Array,
	norms: PackedVector3Array,
	uvs: PackedVector2Array,
	uv2s: PackedVector2Array,
	cols: PackedColorArray,
	indices: PackedInt32Array,
	edge: PackedInt32Array,
	flip: bool,
	depth_m: float
) -> void:
	var base_idx := verts.size()
	for i in edge.size():
		var src := edge[i]
		var v := verts[src]
		verts.append(Vector3(v.x, v.y - depth_m, v.z))
		norms.append(norms[src])
		uvs.append(uvs[src])
		uv2s.append(uv2s[src])
		cols.append(Color(1.0, 0.0, 0.0, cols[src].a)) # Saum als Felsen eingebettet
	for i in range(edge.size() - 1):
		var t0 := edge[i]
		var t1 := edge[i + 1]
		var b0 := base_idx + i
		var b1 := base_idx + i + 1
		if flip:
			indices.append(t0); indices.append(b0); indices.append(t1)
			indices.append(t1); indices.append(b0); indices.append(b1)
		else:
			indices.append(t0); indices.append(t1); indices.append(b0)
			indices.append(t1); indices.append(b1); indices.append(b0)
