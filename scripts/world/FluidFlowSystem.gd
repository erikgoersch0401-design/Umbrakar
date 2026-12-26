class_name FluidFlowSystem
extends RefCounted

## Dynamisches Nachfluss-System fuer Wasser & Lava beim Abbauen (v0.25.0).
## Sobald der Spieler am Strand (<= SEA_LEVEL) oder in einer Feuerhoehle (Lava-Zone)
## Boden abgraebt, fliessen Wasser bzw. Lava automatisch nach unten und seitlich nach
## und werden sofort als sichtbare Chunk-Overlay-Meshes gerendert.

const CHUNK_SIZE := 16
const MAX_FLOW_CELLS_PER_EDIT := 180
const MAX_LATERAL_STEPS := 8
const FIRE_CAVE_LAVA_Y := 14

var _cells: Dictionary = {}        # Vector3i -> BlockRegistry.WATER | BlockRegistry.LAVA
var _chunk_cells: Dictionary = {}  # Vector2i -> Dictionary (Vector3i -> true)
var _chunk_meshes: Dictionary = {} # Vector2i -> Node3D
var _lava_mat: StandardMaterial3D = null


func clear(host: Node3D = null) -> void:
	_cells.clear()
	_chunk_cells.clear()
	if host != null:
		for node in _chunk_meshes.values():
			if is_instance_valid(node):
				node.queue_free()
	_chunk_meshes.clear()


func get_fluid_at(pos: Vector3i) -> int:
	return int(_cells.get(pos, BlockRegistry.AIR))


func get_total_cells() -> int:
	return _cells.size()


func get_chunk_fluid_count(coord: Vector2i) -> int:
	var d: Dictionary = _chunk_cells.get(coord, {})
	return d.size()


## Wird nach jedem Abbau-Vorgang (sculpt_sphere carve=true) aufgerufen.
## Gibt die Liste aller betroffenen Chunk-Koordinaten (Vector2i) zurueck.
func on_terrain_carved(carved_positions: Array[Vector3i], generator: TerrainGenerator, is_solid_fn: Callable) -> Array[Vector2i]:
	if carved_positions.is_empty() or generator == null:
		return []

	var water_queue: Array[Dictionary] = []
	var lava_queue: Array[Dictionary] = []
	var seen_water: Dictionary = {}
	var seen_lava: Dictionary = {}
	var sea_y := TerrainGenerator.SEA_LEVEL

	for p in carved_positions:
		var has_w_source := _has_adjacent_water_source(p, generator, sea_y)
		var has_l_source := _has_adjacent_lava_source(p, generator)
		if has_w_source and not seen_water.has(p) and not is_solid_fn.call(p):
			seen_water[p] = true
			water_queue.append({"pos": p, "dist": 0})
		if has_l_source and not seen_lava.has(p) and not is_solid_fn.call(p):
			seen_lava[p] = true
			lava_queue.append({"pos": p, "dist": 0})

	var touched_chunks: Dictionary = {}
	var changed_count := 0
	var max_w := int(MAX_FLOW_CELLS_PER_EDIT * 0.65)
	changed_count += _propagate_fluid(water_queue, BlockRegistry.WATER, sea_y, is_solid_fn, touched_chunks, max_w)
	_propagate_fluid(lava_queue, BlockRegistry.LAVA, 255, is_solid_fn, touched_chunks, MAX_FLOW_CELLS_PER_EDIT - changed_count)

	var out: Array[Vector2i] = []
	for k in touched_chunks.keys():
		out.append(k)
	return out


func _has_adjacent_water_source(p: Vector3i, generator: TerrainGenerator, sea_y: int) -> bool:
	# Lokalisierter Hoehlenteich-Nachfluss (unterhalb Meereshoehe!)
	var wp := Vector3(float(p.x) + 0.5, float(p.y) + 0.5, float(p.z) + 0.5)
	if generator.is_point_in_cave_water(wp):
		return true
	var dirs := [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	]
	for d in dirs:
		var np: Vector3i = p + d
		if int(_cells.get(np, BlockRegistry.AIR)) == BlockRegistry.WATER:
			return true
		if generator.is_point_in_cave_water(Vector3(float(np.x) + 0.5, float(np.y) + 0.5, float(np.z) + 0.5)):
			return true
		if np.y <= sea_y:
			var col: Dictionary = generator.get_column_info(np.x, np.z)
			if int(col.get("surface_y", 999)) <= sea_y and p.y >= int(col.get("surface_y", 999)) - 4:
				return true
	# Direktes Graben in/unterhalb der Meereshoehe am Ufer: Wasser in Ufernaehe (Radius 2) speist Grube sofort
	if p.y <= sea_y and p.y >= sea_y - 6:
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if dx == 0 and dz == 0:
					continue
				var col2: Dictionary = generator.get_column_info(p.x + dx, p.z + dz)
				if int(col2.get("surface_y", 999)) <= sea_y:
					return true
	return false


func _has_adjacent_lava_source(p: Vector3i, generator: TerrainGenerator) -> bool:
	var dirs := [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	]
	for d in dirs:
		var np: Vector3i = p + d
		if int(_cells.get(np, BlockRegistry.AIR)) == BlockRegistry.LAVA:
			return true
		if bool(generator.get_hollow_lava_info_at(Vector3(float(np.x) + 0.5, float(np.y) + 0.5, float(np.z) + 0.5)).get("in_lava", false)):
			return true
	if p.y <= FIRE_CAVE_LAVA_Y:
		var col: Dictionary = generator.get_column_info(p.x, p.z)
		if int(col.get("biome", -1)) == TerrainGenerator.BIOME_FIRE_CAVE or (p.y >= 1 and p.y <= 11):
			return true
	return false


func _propagate_fluid(
	queue: Array[Dictionary],
	fluid_id: int,
	max_y: int,
	is_solid_fn: Callable,
	touched_chunks: Dictionary,
	budget: int
) -> int:
	if queue.is_empty() or budget <= 0:
		return 0
	var added := 0
	var visited: Dictionary = {}
	var head := 0
	var min_fluid_y := int(TerrainGenerator.WORLD_BEDROCK_Y) + 1
	while head < queue.size() and added < budget:
		var item: Dictionary = queue[head]
		head += 1
		var p: Vector3i = item["pos"]
		var dist: int = int(item["dist"])
		if visited.has(p) or p.y < min_fluid_y or p.y > max_y:
			continue
		visited[p] = true
		if is_solid_fn.call(p):
			continue
		if int(_cells.get(p, BlockRegistry.AIR)) != fluid_id:
			_set_cell(p, fluid_id)
			var cc := Vector2i(int(floor(float(p.x) / float(CHUNK_SIZE))), int(floor(float(p.z) / float(CHUNK_SIZE))))
			touched_chunks[cc] = true
			added += 1

		# Schwerkraft zuerst: immer nach unten fliessen
		var down := p + Vector3i(0, -1, 0)
		if down.y >= min_fluid_y and not visited.has(down) and not is_solid_fn.call(down):
			queue.append({"pos": down, "dist": dist})
		# Seitliches Nachfliessen (begrenzt durch MAX_LATERAL_STEPS)
		if dist < MAX_LATERAL_STEPS:
			for hd in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				var np: Vector3i = p + hd
				if np.y <= max_y and not visited.has(np) and not is_solid_fn.call(np):
					queue.append({"pos": np, "dist": dist + 1})
	return added


func _set_cell(p: Vector3i, fluid_id: int) -> void:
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

	var dict: Dictionary = _chunk_cells.get(coord, {})
	if dict.is_empty():
		return

	var water_st := SurfaceTool.new()
	water_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_water := false

	var lava_st := SurfaceTool.new()
	lava_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_lava := false

	for p_var in dict.keys():
		var p: Vector3i = p_var
		var fid := int(_cells.get(p, BlockRegistry.AIR))
		if fid == BlockRegistry.WATER:
			has_water = true
			_append_fluid_box(water_st, p, fid, 0.14)
		elif fid == BlockRegistry.LAVA:
			has_lava = true
			_append_fluid_box(lava_st, p, fid, 0.10)

	var root := Node3D.new()
	root.name = "FluidChunk_%d_%d" % [coord.x, coord.y]
	if has_water:
		water_st.generate_normals()
		var w_mi := MeshInstance3D.new()
		w_mi.name = "DynamicWater"
		w_mi.mesh = water_st.commit()
		w_mi.material_override = HollowMaterials.get_water_material()
		w_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(w_mi)
	if has_lava:
		lava_st.generate_normals()
		var l_mi := MeshInstance3D.new()
		l_mi.name = "DynamicLava"
		l_mi.mesh = lava_st.commit()
		l_mi.material_override = _get_lava_material()
		l_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(l_mi)
	host.add_child(root)
	_chunk_meshes[coord] = root


func _append_fluid_box(st: SurfaceTool, p: Vector3i, fluid_id: int, top_drop: float) -> void:
	var has_above := int(_cells.get(p + Vector3i(0, 1, 0), BlockRegistry.AIR)) == fluid_id
	var x0 := float(p.x)
	var x1 := x0 + 1.0
	var y0 := float(p.y)
	var y1 := y0 + (1.0 if has_above else (1.0 - top_drop))
	var z0 := float(p.z)
	var z1 := z0 + 1.0

	if not has_above:
		_emit_quad(st, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.UP, Vector2(x0, z0))
	if int(_cells.get(p + Vector3i(1, 0, 0), BlockRegistry.AIR)) != fluid_id:
		_emit_quad(st, Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3.RIGHT, Vector2(z0, y0))
	if int(_cells.get(p + Vector3i(-1, 0, 0), BlockRegistry.AIR)) != fluid_id:
		_emit_quad(st, Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3.LEFT, Vector2(z0, y0))
	if int(_cells.get(p + Vector3i(0, 0, 1), BlockRegistry.AIR)) != fluid_id:
		_emit_quad(st, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.BACK, Vector2(x0, y0))
	if int(_cells.get(p + Vector3i(0, 0, -1), BlockRegistry.AIR)) != fluid_id:
		_emit_quad(st, Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3.FORWARD, Vector2(x0, y0))


func _emit_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, norm: Vector3, uv_off: Vector2) -> void:
	st.set_color(Color(0.32, 0.0, 0.0, 1.0))
	st.set_normal(norm)
	st.set_uv(uv_off * 0.125)
	st.add_vertex(a)
	st.set_uv((uv_off + Vector2(1.0, 0.0)) * 0.125)
	st.add_vertex(b)
	st.set_uv((uv_off + Vector2(1.0, 1.0)) * 0.125)
	st.add_vertex(c)

	st.set_uv(uv_off * 0.125)
	st.add_vertex(a)
	st.set_uv((uv_off + Vector2(1.0, 1.0)) * 0.125)
	st.add_vertex(c)
	st.set_uv((uv_off + Vector2(0.0, 1.0)) * 0.125)
	st.add_vertex(d)


func _get_lava_material() -> StandardMaterial3D:
	if _lava_mat == null:
		_lava_mat = StandardMaterial3D.new()
		_lava_mat.albedo_color = Color(0.95, 0.28, 0.04, 0.96)
		_lava_mat.emission_enabled = true
		_lava_mat.emission = Color(1.0, 0.36, 0.05)
		_lava_mat.emission_energy_multiplier = 2.6
		_lava_mat.roughness = 0.25
		_lava_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _lava_mat
