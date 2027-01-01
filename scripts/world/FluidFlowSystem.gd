class_name FluidFlowSystem
extends RefCounted

## Dynamisches Nachfluss-System fuer Wasser & Lava beim Abbauen (v0.44.1).
## - Oberflaechenwasser (>= SURFACE_WATER_MIN_Y) wird logisch je Zelle getrackt und
##   nahtlos vom SmoothChunkMesher._build_subdivided_water() als glatte Ebene auf
##   exakter Wasserhoehe (inkl. Ebbe/Flut) gerendert -> KEINE kantigen Wasserbloecke!
## - Unterirdisches Hoehlenwasser & Lava werden ausschliesslich als flache Deckflaechen
##   (ohne senkrechte Seitenwaende, mit +0.35 m Einbettung im Fels) gerendert.

const CHUNK_SIZE := 16
const MAX_FLOW_CELLS_PER_EDIT := 180
const MAX_MAGMA_FLOW_PER_EDIT := 64
const MAX_LATERAL_STEPS := 8
const MAX_MAGMA_LATERAL_STEPS := 5
const MAX_FLUID_CELLS_PER_CHUNK := 256
const FIRE_CAVE_LAVA_Y := 14
const SURFACE_WATER_MIN_Y := TerrainGenerator.SEA_LEVEL - 8
const UNDERGROUND_EDGE_OVERLAP := 0.35

static var _shared_magma_mat: StandardMaterial3D = null

var _mutex := Mutex.new()
var _cells: Dictionary = {}        # Vector3i -> BlockRegistry.WATER | BlockRegistry.LAVA
var _chunk_cells: Dictionary = {}  # Vector2i -> Dictionary (Vector3i -> true)
var _chunk_meshes: Dictionary = {} # Vector2i -> Node3D
var _lava_mat: StandardMaterial3D = null


static func get_shared_magma_material() -> StandardMaterial3D:
	if _shared_magma_mat == null:
		var m := StandardMaterial3D.new()
		m.resource_name = "UmbrakarSharedMagmaLayerMat"
		m.albedo_color = Color(0.98, 0.26, 0.03, 0.98)
		if ResourceLoader.exists("res://assets/textures/pbr/basalt_diff.jpg"):
			m.albedo_texture = ResourceLoader.load("res://assets/textures/pbr/basalt_diff.jpg") as Texture2D
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.22
		m.emission_enabled = true
		m.emission = Color(1.0, 0.34, 0.04)
		m.emission_energy_multiplier = 1.95
		m.roughness = 0.24
		m.metallic = 0.04
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shared_magma_mat = m
	return _shared_magma_mat


static func build_magma_layer_mesh(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


func clear(host: Node3D = null) -> void:
	_mutex.lock()
	_cells.clear()
	_chunk_cells.clear()
	_mutex.unlock()
	if host != null:
		for node in _chunk_meshes.values():
			if is_instance_valid(node):
				node.queue_free()
	_chunk_meshes.clear()


func get_fluid_at(pos: Vector3i) -> int:
	_mutex.lock()
	var res := int(_cells.get(pos, BlockRegistry.AIR))
	_mutex.unlock()
	return res


func get_total_cells() -> int:
	_mutex.lock()
	var n := _cells.size()
	_mutex.unlock()
	return n


func get_chunk_fluid_count(coord: Vector2i) -> int:
	_mutex.lock()
	var d: Dictionary = _chunk_cells.get(coord, {})
	var n := d.size()
	_mutex.unlock()
	return n


## Thread-sichere Kopie aller Oberflaechen-Wasser-Spalten im Chunk + Rand (+1 m) fuer nahtlose Uebergaenge.
## Rueckgabe: Dictionary[Vector2i(wx, wz) -> float(min_flooded_y)]
func get_surface_water_columns_copy(coord: Vector2i) -> Dictionary:
	var out: Dictionary = {}
	var x0 := coord.x * CHUNK_SIZE
	var x1 := x0 + CHUNK_SIZE
	var z0 := coord.y * CHUNK_SIZE
	var z1 := z0 + CHUNK_SIZE
	_mutex.lock()
	for oz in range(0, 2):
		for ox in range(0, 2):
			var nc := Vector2i(coord.x + ox, coord.y + oz)
			var dict: Dictionary = _chunk_cells.get(nc, {})
			if dict.is_empty():
				continue
			for p_var in dict.keys():
				var p: Vector3i = p_var
				if p.y < SURFACE_WATER_MIN_Y:
					continue
				if p.x < x0 or p.x > x1 or p.z < z0 or p.z > z1:
					continue
				if int(_cells.get(p, BlockRegistry.AIR)) != BlockRegistry.WATER:
					continue
				var col_k := Vector2i(p.x, p.z)
				var fy := float(p.y)
				if not out.has(col_k) or fy < float(out[col_k]):
					out[col_k] = fy
	_mutex.unlock()
	return out


## Entfernt Fluid-Zellen beim Wiederauffuellen (sculpt_sphere carve=false).
func remove_cells(positions: Array[Vector3i]) -> Array[Vector2i]:
	if positions.is_empty():
		return []
	var touched: Dictionary = {}
	_mutex.lock()
	for p in positions:
		if _cells.erase(p):
			var cc := Vector2i(int(floor(float(p.x) / float(CHUNK_SIZE))), int(floor(float(p.z) / float(CHUNK_SIZE))))
			touched[cc] = true
			if _chunk_cells.has(cc):
				var d: Dictionary = _chunk_cells[cc]
				d.erase(p)
				if d.is_empty():
					_chunk_cells.erase(cc)
			var lx := posmod(p.x, CHUNK_SIZE)
			var lz := posmod(p.z, CHUNK_SIZE)
			if lx == 0:
				touched[Vector2i(cc.x - 1, cc.y)] = true
			if lz == 0:
				touched[Vector2i(cc.x, cc.y - 1)] = true
			if lx == 0 and lz == 0:
				touched[Vector2i(cc.x - 1, cc.y - 1)] = true
	_mutex.unlock()
	var out: Array[Vector2i] = []
	for k in touched.keys():
		out.append(k)
	return out


## Wird vor dem Remesh nach jedem Abbau-Vorgang (sculpt_sphere carve=true) aufgerufen.
## Gibt die Liste aller betroffenen Chunk-Koordinaten (Vector2i) zurueck.
func on_terrain_carved(
	carved_positions: Array[Vector3i],
	generator: TerrainGenerator,
	is_solid_fn: Callable,
	surface_water_y: float = float(TerrainGenerator.SEA_LEVEL) + 0.20
) -> Array[Vector2i]:
	if carved_positions.is_empty() or generator == null:
		return []

	var carved_set: Dictionary = {}
	for cp in carved_positions:
		carved_set[cp] = true

	var max_surface_w_y := int(floor(surface_water_y))
	var surf_water_queue: Array[Dictionary] = []
	var cave_water_queue: Array[Dictionary] = []
	var cave_water_max_y := -999
	var lava_queue: Array[Dictionary] = []
	var seen_water: Dictionary = {}
	var seen_lava: Dictionary = {}

	_mutex.lock()
	for p in carved_positions:
		if is_solid_fn.call(p):
			continue
		var w_info := _check_water_source_locked(p, generator, max_surface_w_y)
		if bool(w_info["found"]) and not seen_water.has(p):
			seen_water[p] = true
			if bool(w_info["is_cave"]):
				cave_water_max_y = maxi(cave_water_max_y, int(w_info["max_y"]))
				cave_water_queue.append({"pos": p, "dist": 0})
			else:
				surf_water_queue.append({"pos": p, "dist": 0})
		var has_l_source := _has_adjacent_lava_source_locked(p, generator)
		if has_l_source and not seen_lava.has(p):
			seen_lava[p] = true
			lava_queue.append({"pos": p, "dist": 0})

	var touched_chunks: Dictionary = {}
	var changed_count := 0
	var max_w := int(MAX_FLOW_CELLS_PER_EDIT * 0.65)
	if not surf_water_queue.is_empty():
		changed_count += _propagate_fluid_locked(
			surf_water_queue, BlockRegistry.WATER, SURFACE_WATER_MIN_Y, max_surface_w_y,
			is_solid_fn, touched_chunks, max_w, generator, carved_set, MAX_LATERAL_STEPS
		)
	if not cave_water_queue.is_empty() and changed_count < max_w:
		var cw_min_y := int(TerrainGenerator.WORLD_BEDROCK_Y) + 1
		var cw_max_y := mini(SURFACE_WATER_MIN_Y - 1, maxi(cw_min_y, cave_water_max_y))
		changed_count += _propagate_fluid_locked(
			cave_water_queue, BlockRegistry.WATER, cw_min_y, cw_max_y,
			is_solid_fn, touched_chunks, max_w - changed_count, generator, carved_set, MAX_LATERAL_STEPS
		)
	# Sicherheits-/Performance-Deckel fuer Magma-Auslauf (verhindert FPS-Spikes an der Hohlstein-Grenzschicht!)
	var lava_budget := mini(MAX_MAGMA_FLOW_PER_EDIT, maxi(0, MAX_FLOW_CELLS_PER_EDIT - changed_count))
	_propagate_fluid_locked(
		lava_queue, BlockRegistry.LAVA, int(TerrainGenerator.WORLD_BEDROCK_Y) + 1, 255,
		is_solid_fn, touched_chunks, lava_budget, generator, carved_set, MAX_MAGMA_LATERAL_STEPS
	)
	_mutex.unlock()

	var out: Array[Vector2i] = []
	for k in touched_chunks.keys():
		out.append(k)
	return out


func _check_water_source_locked(p: Vector3i, generator: TerrainGenerator, max_surface_w_y: int) -> Dictionary:
	var wp := Vector3(float(p.x) + 0.5, float(p.y) + 0.5, float(p.z) + 0.5)
	if p.y < SURFACE_WATER_MIN_Y:
		var ci := generator.get_cave_water_info_at(wp)
		if bool(ci.get("in_pool", false)) or generator.is_point_in_cave_water(wp):
			return {"found": true, "is_cave": true, "max_y": int(floor(float(ci.get("pool_y", float(p.y)))))}
	var dirs := [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	]
	for d in dirs:
		var np: Vector3i = p + d
		if int(_cells.get(np, BlockRegistry.AIR)) == BlockRegistry.WATER:
			var is_c := np.y < SURFACE_WATER_MIN_Y
			return {"found": true, "is_cave": is_c, "max_y": np.y if is_c else max_surface_w_y}
		var nwp := Vector3(float(np.x) + 0.5, float(np.y) + 0.5, float(np.z) + 0.5)
		if np.y < SURFACE_WATER_MIN_Y:
			var nci := generator.get_cave_water_info_at(nwp)
			if bool(nci.get("in_pool", false)) or generator.is_point_in_cave_water(nwp):
				return {"found": true, "is_cave": true, "max_y": int(floor(float(nci.get("pool_y", float(np.y)))))}
		elif p.y <= max_surface_w_y and np.y <= max_surface_w_y:
			var col: Dictionary = generator.get_column_info(np.x, np.z)
			if int(col.get("surface_y", 999)) <= max_surface_w_y and p.y >= int(col.get("surface_y", 999)) - 4:
				return {"found": true, "is_cave": false, "max_y": max_surface_w_y}
	# Direktes Graben in/unterhalb der aktuellen Wasserhoehe am Ufer: Wasser im Radius 2 speist Grube sofort
	if p.y >= SURFACE_WATER_MIN_Y and p.y <= max_surface_w_y and p.y >= max_surface_w_y - 6:
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if dx == 0 and dz == 0:
					continue
				var col2: Dictionary = generator.get_column_info(p.x + dx, p.z + dz)
				if int(col2.get("surface_y", 999)) <= max_surface_w_y:
					return {"found": true, "is_cave": false, "max_y": max_surface_w_y}
	return {"found": false, "is_cave": false, "max_y": -999}


func _has_adjacent_lava_source_locked(p: Vector3i, generator: TerrainGenerator) -> bool:
	var wp := Vector3(float(p.x) + 0.5, float(p.y) + 0.5, float(p.z) + 0.5)
	if generator.has_method("get_hohlstein_magma_boundary_info_at"):
		var hm_self := generator.get_hohlstein_magma_boundary_info_at(wp)
		if bool(hm_self.get("in_boundary", false)):
			return true
	var dirs := [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	]
	for d in dirs:
		var np: Vector3i = p + d
		if int(_cells.get(np, BlockRegistry.AIR)) == BlockRegistry.LAVA:
			return true
		var nwp := Vector3(float(np.x) + 0.5, float(np.y) + 0.5, float(np.z) + 0.5)
		if bool(generator.get_hollow_lava_info_at(nwp).get("in_lava", false)):
			return true
		if generator.has_method("get_hohlstein_magma_boundary_info_at"):
			var hm_n := generator.get_hohlstein_magma_boundary_info_at(nwp)
			if bool(hm_n.get("in_boundary", false)):
				return true
	if p.y <= FIRE_CAVE_LAVA_Y:
		var col: Dictionary = generator.get_column_info(p.x, p.z)
		if int(col.get("biome", -1)) == TerrainGenerator.BIOME_FIRE_CAVE or (p.y >= 1 and p.y <= 11):
			return true
	return false


func _is_allowed_fluid_cell_locked(np: Vector3i, generator: TerrainGenerator, carved_set: Dictionary) -> bool:
	# Verhindert Auslaufen in offene Luft ueber Seen oder trockenen Strandhaengen!
	return carved_set.has(np) or _cells.has(np) or generator.sample_density(float(np.x), float(np.y), float(np.z)) >= -0.35


func _propagate_fluid_locked(
	queue: Array[Dictionary],
	fluid_id: int,
	min_y: int,
	max_y: int,
	is_solid_fn: Callable,
	touched_chunks: Dictionary,
	budget: int,
	generator: TerrainGenerator,
	carved_set: Dictionary,
	max_lateral: int = MAX_LATERAL_STEPS
) -> int:
	if queue.is_empty() or budget <= 0 or min_y > max_y:
		return 0
	var added := 0
	var visited: Dictionary = {}
	var head := 0
	while head < queue.size() and added < budget:
		var item: Dictionary = queue[head]
		head += 1
		var p: Vector3i = item["pos"]
		var dist: int = int(item["dist"])
		if visited.has(p) or p.y < min_y or p.y > max_y:
			continue
		visited[p] = true
		if is_solid_fn.call(p):
			continue
		if not _is_allowed_fluid_cell_locked(p, generator, carved_set):
			continue
		var cc := Vector2i(int(floor(float(p.x) / float(CHUNK_SIZE))), int(floor(float(p.z) / float(CHUNK_SIZE))))
		var cur_chunk_dict: Dictionary = _chunk_cells.get(cc, {})
		if int(_cells.get(p, BlockRegistry.AIR)) != fluid_id:
			if cur_chunk_dict.size() >= MAX_FLUID_CELLS_PER_CHUNK:
				continue
			_set_cell_locked(p, fluid_id)
			touched_chunks[cc] = true
			added += 1

		# Schwerkraft zuerst: immer nach unten fliessen
		var down := p + Vector3i(0, -1, 0)
		if down.y >= min_y and not visited.has(down) and not is_solid_fn.call(down) and _is_allowed_fluid_cell_locked(down, generator, carved_set):
			queue.append({"pos": down, "dist": dist})
		# Seitliches Nachfliessen (begrenzt durch max_lateral, nur innerhalb gegrabener/solider Zellen)
		if dist < max_lateral:
			for hd in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				var np: Vector3i = p + hd
				if np.y >= min_y and np.y <= max_y and not visited.has(np) and not is_solid_fn.call(np) and _is_allowed_fluid_cell_locked(np, generator, carved_set):
					queue.append({"pos": np, "dist": dist + 1})
	return added


func _set_cell_locked(p: Vector3i, fluid_id: int) -> void:
	_cells[p] = fluid_id
	var cc := Vector2i(int(floor(float(p.x) / float(CHUNK_SIZE))), int(floor(float(p.z) / float(CHUNK_SIZE))))
	if not _chunk_cells.has(cc):
		_chunk_cells[cc] = {}
	(_chunk_cells[cc] as Dictionary)[p] = true


func rebuild_chunk_mesh(coord: Vector2i, host: Node3D) -> void:
	if host == null:
		return
	var existing: Node3D = _chunk_meshes.get(coord, null)
	if existing != null and is_instance_valid(existing):
		existing.queue_free()
	_chunk_meshes.erase(coord)

	var ug_water_cells: Array[Vector3i] = []
	var lava_cells: Array[Vector3i] = []
	var cells_snapshot: Dictionary = {}

	_mutex.lock()
	var dict: Dictionary = _chunk_cells.get(coord, {})
	if not dict.is_empty():
		for p_var in dict.keys():
			var p: Vector3i = p_var
			var fid := int(_cells.get(p, BlockRegistry.AIR))
			# Oberflaechenwasser (>= SURFACE_WATER_MIN_Y) wird NIEMALS als Block-Mesh gezeichnet!
			if fid == BlockRegistry.WATER and p.y < SURFACE_WATER_MIN_Y:
				ug_water_cells.append(p)
				cells_snapshot[p] = fid
			elif fid == BlockRegistry.LAVA:
				lava_cells.append(p)
				cells_snapshot[p] = fid
		# Nachbarn fuer has_above / Kanten-Ueberlappung in Snapshot uebernehmen
		for p in ug_water_cells:
			for d in [Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				var np: Vector3i = p + d
				if not cells_snapshot.has(np) and _cells.has(np):
					cells_snapshot[np] = int(_cells[np])
		for p in lava_cells:
			for d in [Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				var np: Vector3i = p + d
				if not cells_snapshot.has(np) and _cells.has(np):
					cells_snapshot[np] = int(_cells[np])
	_mutex.unlock()

	if ug_water_cells.is_empty() and lava_cells.is_empty():
		return

	var water_st := SurfaceTool.new()
	water_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_water := false
	for p in ug_water_cells:
		if _append_flat_fluid_surface(water_st, p, BlockRegistry.WATER, 0.14, cells_snapshot, Color(0.32, 1.0, 0.0, 1.0)):
			has_water = true

	var lava_st := SurfaceTool.new()
	lava_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_lava := false
	for p in lava_cells:
		if _append_flat_fluid_surface(lava_st, p, BlockRegistry.LAVA, 0.10, cells_snapshot, Color(0.85, 0.0, 0.0, 1.0)):
			has_lava = true

	if not has_water and not has_lava:
		return

	var root := Node3D.new()
	root.name = "FluidChunk_%d_%d" % [coord.x, coord.y]
	if has_water:
		var w_mi := MeshInstance3D.new()
		w_mi.name = "DynamicCaveWater"
		w_mi.mesh = water_st.commit()
		w_mi.material_override = HollowMaterials.get_cave_water_material()
		w_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(w_mi)
	if has_lava:
		var l_mi := MeshInstance3D.new()
		l_mi.name = "DynamicLava"
		l_mi.mesh = lava_st.commit()
		l_mi.material_override = _get_lava_material()
		l_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(l_mi)
	host.add_child(root)
	_chunk_meshes[coord] = root


## Erzeugt ausschliesslich die waagerechte Deckflaeche (ohne senkrechte Wuerfel-Seitenwaende!).
## Exponierte Aussenkanten ragen +0.35 m in den Fels, damit weiches Hoehlengestein das Ufer zuschneidet.
func _append_flat_fluid_surface(
	st: SurfaceTool,
	p: Vector3i,
	fluid_id: int,
	top_drop: float,
	snapshot: Dictionary,
	col: Color
) -> bool:
	var has_above := int(snapshot.get(p + Vector3i(0, 1, 0), BlockRegistry.AIR)) == fluid_id
	if has_above:
		return false
	var pad_px := UNDERGROUND_EDGE_OVERLAP if int(snapshot.get(p + Vector3i(1, 0, 0), BlockRegistry.AIR)) != fluid_id else 0.0
	var pad_mx := UNDERGROUND_EDGE_OVERLAP if int(snapshot.get(p + Vector3i(-1, 0, 0), BlockRegistry.AIR)) != fluid_id else 0.0
	var pad_pz := UNDERGROUND_EDGE_OVERLAP if int(snapshot.get(p + Vector3i(0, 0, 1), BlockRegistry.AIR)) != fluid_id else 0.0
	var pad_mz := UNDERGROUND_EDGE_OVERLAP if int(snapshot.get(p + Vector3i(0, 0, -1), BlockRegistry.AIR)) != fluid_id else 0.0

	var x0 := float(p.x) - pad_mx
	var x1 := float(p.x) + 1.0 + pad_px
	var y1 := float(p.y) + (1.0 - top_drop)
	var z0 := float(p.z) - pad_mz
	var z1 := float(p.z) + 1.0 + pad_pz

	_emit_quad(
		st,
		Vector3(x0, y1, z0),
		Vector3(x1, y1, z0),
		Vector3(x1, y1, z1),
		Vector3(x0, y1, z1),
		Vector3.UP,
		Vector2(x0, z0),
		Vector2(x1 - x0, z1 - z0),
		col
	)
	return true


func _emit_quad(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	norm: Vector3,
	uv_off: Vector2,
	uv_span: Vector2,
	col: Color
) -> void:
	st.set_color(col)
	st.set_normal(norm)
	st.set_tangent(Plane(1.0, 0.0, 0.0, 1.0))
	st.set_uv(uv_off * 0.125)
	st.add_vertex(a)
	st.set_uv((uv_off + Vector2(uv_span.x, 0.0)) * 0.125)
	st.add_vertex(b)
	st.set_uv((uv_off + uv_span) * 0.125)
	st.add_vertex(c)

	st.set_uv(uv_off * 0.125)
	st.add_vertex(a)
	st.set_uv((uv_off + uv_span) * 0.125)
	st.add_vertex(c)
	st.set_uv((uv_off + Vector2(0.0, uv_span.y)) * 0.125)
	st.add_vertex(d)


func _get_lava_material() -> StandardMaterial3D:
	_lava_mat = get_shared_magma_material()
	return _lava_mat
