class_name UndergroundPoiBuilder
extends RefCounted

## Baut 3D-Strukturen und Umgebungs-POIs fuer alle 6 Unterwelt-Ebenen (v0.43.0):
##   - Fels/Tiefenfels: Schaechte (Leitern, Stuetzbalken, Schienen, Geroell)
##   - Kristalltiefe: Kristall-Cluster, Eisflaeche, sichtbarer Kristalltropfen-Regen & Pfuetzen
##   - Hollow: Lava-Graben mit Basalt-Steg, von der Decke haengender Feuer-Wald,
##             begehbare riesige Feuerpilz-Plattformen (mit sanftem Feder-Sprung) & Vorgorth-Spuren.

static var _mats: Dictionary = {}


static func _get_mat(key: String, col: Color, rough: float = 0.85, metal: float = 0.0, em: Color = Color.BLACK, em_e: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if em_e > 0.01:
		m.emission_enabled = true
		m.emission = em
		m.emission_energy_multiplier = em_e
	_mats[key] = m
	return m


static func _add_fade_light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float, fade_begin: float = 54.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = fade_begin
	l.distance_fade_length = 16.0
	parent.add_child(l)
	return l


static func _add_box_col(parent: Node3D, pos: Vector3, sz: Vector3, meta_key: String = "", meta_val = null) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = 1
	if not meta_key.is_empty():
		sb.set_meta(meta_key, meta_val)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	sb.add_child(cs)
	parent.add_child(sb)
	return sb


static func _add_cyl_col(parent: Node3D, pos: Vector3, radius: float, height: float, meta_key: String = "", meta_val = null) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = 1
	if not meta_key.is_empty():
		sb.set_meta(meta_key, meta_val)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = radius
	cy.height = height
	cs.shape = cy
	sb.add_child(cs)
	parent.add_child(sb)
	return sb


static func _add_poi_record(
	poi_records: Array[Dictionary],
	world_pos: Vector3,
	radius: float,
	height: float,
	kind: String,
	harvest_type: String,
	label: String,
	drops: Array,
	mesh_nodes: Array,
	col_node: Node = null
) -> void:
	poi_records.append({
		"obj_key": DeltaStorage.object_key(world_pos),
		"world_pos": world_pos,
		"radius": radius,
		"height": height,
		"kind": kind,
		"harvest_type": harvest_type,
		"label": label,
		"drops": drops,
		"mesh_nodes": mesh_nodes,
		"col_node": col_node,
		"broken": false,
	})


static func _is_poi_broken(delta_storage: DeltaStorage, world_pos: Vector3) -> bool:
	return delta_storage != null and delta_storage.is_rock_broken(DeltaStorage.object_key(world_pos))


static func populate_chunk_underground_pois(props_root: Node3D, cx: int, cz: int, chunk_regions: Array[Dictionary], delta_storage: DeltaStorage = null) -> Array[Dictionary]:
	var poi_records: Array[Dictionary] = []
	if props_root == null or chunk_regions.is_empty():
		return poi_records
	var base_x := float(cx * TerrainGenerator.CHUNK_SIZE)
	var base_z := float(cz * TerrainGenerator.CHUNK_SIZE)
	for reg in chunk_regions:
		var kind := str(reg.get("kind", ""))
		if kind == "tunnel" or kind == "bunker_box" or kind == "entrance_gallery":
			continue
		var c: Vector3 = reg["center"]
		# Jedes POI wird exakt EINMAL im Chunk seines Mittelpunktes aufgebaut
		var reg_cx := int(floor(c.x / float(TerrainGenerator.CHUNK_SIZE)))
		var reg_cz := int(floor(c.z / float(TerrainGenerator.CHUNK_SIZE)))
		if reg_cx != cx or reg_cz != cz:
			continue
		var local_c := Vector3(c.x - base_x, c.y, c.z - base_z)
		match kind:
			"shaft":
				_build_shaft_poi(props_root, local_c, base_x, base_z, reg, delta_storage, poi_records)
			"cave_water_pool":
				_build_pool_accent_lights(props_root, local_c, base_x, base_z, reg, delta_storage, poi_records)
			"kristall_chamber":
				_build_kristall_chamber_poi(props_root, local_c, base_x, base_z, reg, delta_storage, poi_records)
			"hollow_poi":
				var pk := str(reg.get("poi_kind", ""))
				if pk == "lava_graben":
					_build_lava_graben_poi(props_root, local_c, base_x, base_z, reg, delta_storage, poi_records)
				elif pk == "hollow_feuer_wald":
					_build_hollow_feuer_wald_poi(props_root, local_c, base_x, base_z, reg, delta_storage, poi_records)
				elif pk == "feuerpilze_plattform":
					_build_feuerpilze_poi(props_root, local_c, base_x, base_z, reg, delta_storage, poi_records)
	return poi_records


static func _build_pool_accent_lights(parent: Node3D, local_c: Vector3, base_x: float, base_z: float, reg: Dictionary, delta_storage: DeltaStorage, poi_records: Array[Dictionary]) -> void:
	var py := float(reg.get("pool_y", local_c.y))
	var root := Node3D.new()
	root.name = "CavePoolAccents"
	root.position = Vector3(local_c.x, py, local_c.z)
	parent.add_child(root)
	# Sanftes tuerkises Unterwasser-Schimmerlicht damit der Hoehlenteich sofort erkennbar ist
	_add_fade_light(root, Vector3(0.0, 2.2, 0.0), Color(0.24, 0.84, 0.96), 2.8, 20.0)
	_add_fade_light(root, Vector3(4.5, 1.4, -2.5), Color(0.32, 0.72, 0.88), 1.6, 14.0)
	_add_fade_light(root, Vector3(-2.5, 4.2, 2.5), Color(0.52, 0.78, 0.88), 2.2, 24.0)
	var rock_m := _get_mat("pool_rim_crystal", Color(0.22, 0.78, 0.92), 0.25, 0.1, Color(0.18, 0.82, 0.96), 1.5)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 0.34
	cone.height = 1.6
	for ang_i in 4:
		var ang := float(ang_i) * (TAU / 4.0) + 0.45
		var r_off := float(reg.get("rx", 10.0)) * 0.78
		var lp := Vector3(cos(ang) * r_off, 0.75, sin(ang) * r_off)
		var wp := Vector3(base_x + local_c.x + lp.x, py + lp.y - 0.75, base_z + local_c.z + lp.z)
		if _is_poi_broken(delta_storage, wp):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		mi.material_override = rock_m
		mi.position = lp
		mi.rotation_degrees = Vector3(8.0 * sin(ang), float(ang_i) * 42.0, 12.0 * cos(ang))
		root.add_child(mi)
		_add_poi_record(poi_records, wp, 0.72, 1.65, "kristall", "crystal", "Teich-Kristall", [{"id": "kristall", "count": 2}], [mi])


static func _build_shaft_poi(parent: Node3D, local_c: Vector3, base_x: float, base_z: float, reg: Dictionary, delta_storage: DeltaStorage, poi_records: Array[Dictionary]) -> void:
	var sk := str(reg.get("shaft_kind", "schacht_mine"))
	var min_y := float(reg.get("min_y", 18.0))
	var max_y := float(reg.get("max_y", 46.5))
	var sr := float(reg.get("radius", 3.6))
	var root := Node3D.new()
	root.name = "Shaft_%s" % sk
	root.position = Vector3(local_c.x, 0.0, local_c.z)
	parent.add_child(root)

	var wood_m := _get_mat("shaft_wood", Color(0.36, 0.24, 0.14), 0.92)
	var metal_m := _get_mat("shaft_iron", Color(0.32, 0.34, 0.38), 0.42, 0.78)
	var beam_h := BoxMesh.new()
	beam_h.size = Vector3(sr * 1.9, 0.32, 0.32)
	var post_m := BoxMesh.new()
	post_m.size = Vector3(0.34, max_y - min_y, 0.34)

	for sx in [-sr * 0.65, sr * 0.65]:
		var p_mi := MeshInstance3D.new()
		p_mi.mesh = post_m
		p_mi.material_override = wood_m
		p_mi.position = Vector3(sx, (min_y + max_y) * 0.5, -sr * 0.55)
		root.add_child(p_mi)

	var y_step := 4.0
	var cur_y := min_y + 2.0
	while cur_y < max_y - 0.5:
		var hb := MeshInstance3D.new()
		hb.mesh = beam_h
		hb.material_override = wood_m
		hb.position = Vector3(0.0, cur_y, -sr * 0.55)
		root.add_child(hb)
		cur_y += y_step

	# Vertikale Leiter an Schachtwand
	var rail_m := BoxMesh.new()
	rail_m.size = Vector3(0.12, max_y - min_y, 0.12)
	for lx in [-0.42, 0.42]:
		var rl := MeshInstance3D.new()
		rl.mesh = rail_m
		rl.material_override = wood_m
		rl.position = Vector3(lx, (min_y + max_y) * 0.5, -sr * 0.72)
		root.add_child(rl)
	var rung_m := BoxMesh.new()
	rung_m.size = Vector3(0.92, 0.08, 0.10)
	var ry := min_y + 0.6
	while ry < max_y - 0.4:
		var rg := MeshInstance3D.new()
		rg.mesh = rung_m
		rg.material_override = wood_m
		rg.position = Vector3(0.0, ry, -sr * 0.72)
		root.add_child(rg)
		_add_box_col(root, rg.position + Vector3(0.0, 0.0, 0.18), Vector3(1.1, 0.18, 0.45))
		ry += 1.05

	if sk == "schacht_mine":
		var track_m := BoxMesh.new()
		track_m.size = Vector3(0.12, 0.12, sr * 1.8)
		for tx in [-0.55, 0.55]:
			var tr := MeshInstance3D.new()
			tr.mesh = track_m
			tr.material_override = metal_m
			tr.position = Vector3(tx, min_y + 0.55, 0.0)
			root.add_child(tr)
	elif sk == "schacht_eingestuerzt":
		var deb_m := _get_mat("shaft_rubble", Color(0.32, 0.34, 0.36), 0.96)
		var b_mesh := BoxMesh.new()
		b_mesh.size = Vector3(1.8, 1.1, 1.5)
		for bi in 3:
			var d_pos := Vector3(-1.4 + float(bi) * 1.3, min_y + 0.6 + float(bi % 2) * 0.4, 0.8 - float(bi) * 0.6)
			var d_wp := Vector3(base_x + local_c.x + d_pos.x, d_pos.y - 0.55, base_z + local_c.z + d_pos.z)
			if _is_poi_broken(delta_storage, d_wp):
				continue
			var dm := MeshInstance3D.new()
			dm.mesh = b_mesh
			dm.material_override = deb_m
			dm.position = d_pos
			dm.rotation_degrees = Vector3(12.0 * float(bi), 28.0 * float(bi), -9.0 * float(bi))
			root.add_child(dm)
			var d_col := _add_box_col(root, dm.position, b_mesh.size)
			_add_poi_record(poi_records, d_wp, 1.05, 1.25, "rock", "rock", "Schacht-Geröll", [{"id": "stein", "count": 2}, {"id": "feuerstein", "count": 1}], [dm], d_col)

	_add_fade_light(root, Vector3(0.0, max_y - 2.5, 0.0), Color(1.0, 0.74, 0.42), 2.4, 16.0)
	_add_fade_light(root, Vector3(0.0, min_y + 2.8, 0.0), Color(1.0, 0.68, 0.36), 2.2, 16.0)


static func _build_kristall_chamber_poi(parent: Node3D, local_c: Vector3, base_x: float, base_z: float, reg: Dictionary, delta_storage: DeltaStorage, poi_records: Array[Dictionary]) -> void:
	var floor_y := float(reg.get("floor_y", local_c.y - 4.4))
	var ceil_y := float(reg.get("ceil_y", local_c.y + 6.8))
	var rx := float(reg.get("rx", 22.0))
	var rz := float(reg.get("rz", 20.0))
	var ic_w: Vector3 = reg["ice_center"]
	var ir := float(reg.get("ice_radius", 6.2))
	var dc_w: Vector3 = reg["drip_center"]
	var dr := float(reg.get("drip_radius", 4.6))

	var root := Node3D.new()
	root.name = "KristalltiefeChamber"
	root.position = Vector3(local_c.x, 0.0, local_c.z)
	parent.add_child(root)

	var cyan_mat := _get_mat("kr_cyan", Color(0.28, 0.84, 0.98), 0.16, 0.15, Color(0.18, 0.82, 1.0), 1.15)
	var viol_mat := _get_mat("kr_viol", Color(0.56, 0.34, 0.96), 0.18, 0.15, Color(0.58, 0.28, 1.0), 1.05)
	var ice_mat := _get_mat("kr_ice", Color(0.68, 0.90, 0.98), 0.12, 0.05, Color(0.24, 0.64, 0.82), 0.45, 0.86)
	var puddle_mat := _get_mat("kr_puddle", Color(0.22, 0.90, 1.0), 0.08, 0.05, Color(0.22, 0.88, 1.0), 0.95, 0.88)

	# 1) Kristall-Saeulen & Decken-Stalaktiten (abbaubar!)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.08
	spire.bottom_radius = 0.68
	spire.height = 4.2
	for i in 10:
		var ang := float(i) * (TAU / 10.0)
		var px := cos(ang) * rx * 0.64
		var pz := sin(ang) * rz * 0.62
		var m_use := cyan_mat if (i % 2 == 0) else viol_mat
		var g_wp := Vector3(base_x + local_c.x + px, floor_y, base_z + local_c.z + pz)
		if not _is_poi_broken(delta_storage, g_wp):
			var mi := MeshInstance3D.new()
			mi.mesh = spire
			mi.material_override = m_use
			mi.position = Vector3(px, floor_y + 1.8, pz)
			mi.rotation_degrees = Vector3(sin(ang) * 14.0, float(i) * 35.0, cos(ang) * 16.0)
			root.add_child(mi)
			_add_poi_record(poi_records, g_wp, 0.90, 3.8, "kristall", "crystal", "Kristall-Säule", [{"id": "kristall", "count": 2}], [mi])
		# Gegenstueck an der Decke
		var c_wp := Vector3(base_x + local_c.x + px * 0.78, ceil_y - 3.2, base_z + local_c.z + pz * 0.78)
		if not _is_poi_broken(delta_storage, c_wp):
			var hang := MeshInstance3D.new()
			hang.mesh = spire
			hang.material_override = m_use
			hang.scale = Vector3(0.75, 0.72, 0.75)
			hang.position = Vector3(px * 0.78, ceil_y - 1.6, pz * 0.78)
			hang.rotation_degrees = Vector3(180.0 + cos(ang) * 10.0, float(i) * 51.0, sin(ang) * 10.0)
			root.add_child(hang)
			_add_poi_record(poi_records, c_wp, 0.75, 3.0, "kristall", "crystal", "Kristall-Stalaktit", [{"id": "kristall", "count": 2}], [hang])

	# 2) Begehbare gefrorene Eisflaeche in der Kammer
	var ice_local := Vector3(ic_w.x - base_x - local_c.x, floor_y + 0.06, ic_w.z - base_z - local_c.z)
	var ice_mesh := CylinderMesh.new()
	ice_mesh.top_radius = ir
	ice_mesh.bottom_radius = ir
	ice_mesh.height = 0.14
	var ice_mi := MeshInstance3D.new()
	ice_mi.mesh = ice_mesh
	ice_mi.material_override = ice_mat
	ice_mi.position = ice_local
	root.add_child(ice_mi)
	_add_cyl_col(root, ice_local, ir, 0.16)

	# 3) Kristalltropfen-Regen-Zone (sichtbare Tropfen, Deckenglitzern & leuchtende Bodenpfuetzen!)
	var drip_local := Vector3(dc_w.x - base_x - local_c.x, ceil_y - 0.8, dc_w.z - base_z - local_c.z)
	var rain := CPUParticles3D.new()
	rain.name = "CrystalRainParticles"
	rain.position = drip_local
	rain.amount = 64
	rain.lifetime = 1.15
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	rain.emission_sphere_radius = dr * 0.75
	rain.direction = Vector3(0.0, -1.0, 0.0)
	rain.spread = 4.0
	rain.initial_velocity_min = 6.5
	rain.initial_velocity_max = 9.5
	rain.gravity = Vector3(0.0, -14.0, 0.0)
	var shard_m := BoxMesh.new()
	shard_m.size = Vector3(0.08, 0.55, 0.08)
	shard_m.material = cyan_mat
	rain.mesh = shard_m
	rain.emitting = true
	root.add_child(rain)

	# Leuchtende Kristall-Pfuetzen am Boden unter der Regen-Zone
	var pud_mesh := CylinderMesh.new()
	pud_mesh.top_radius = 1.5
	pud_mesh.bottom_radius = 1.6
	pud_mesh.height = 0.06
	for pi in 3:
		var pang := float(pi) * (TAU / 3.0) + 0.3
		var pm := MeshInstance3D.new()
		pm.mesh = pud_mesh
		pm.material_override = puddle_mat
		pm.scale = Vector3(1.0 + float(pi % 2) * 0.35, 1.0, 0.85 + float(pi % 3) * 0.25)
		pm.position = Vector3(drip_local.x + cos(pang) * 1.9, floor_y + 0.06, drip_local.z + sin(pang) * 1.9)
		root.add_child(pm)

	# Lichtakzente (hell genug um Frost, Kristalle & Regen klar abzulesen!)
	_add_fade_light(root, Vector3(0.0, floor_y + 4.8, 0.0), Color(0.32, 0.84, 1.0), 3.4, 34.0)
	_add_fade_light(root, Vector3(drip_local.x, floor_y + 2.8, drip_local.z), Color(0.58, 0.42, 1.0), 2.8, 20.0)
	_add_fade_light(root, Vector3(ice_local.x, floor_y + 2.4, ice_local.z), Color(0.62, 0.92, 1.0), 2.2, 18.0)


static func _build_lava_graben_poi(parent: Node3D, local_c: Vector3, base_x: float, base_z: float, reg: Dictionary, delta_storage: DeltaStorage, poi_records: Array[Dictionary]) -> void:
	var floor_y := float(reg.get("floor_y", -38.0))
	var rx := float(reg.get("rx", 24.0))
	var tr_hw := float(reg.get("trench_half_w", 3.2))
	var br_hw := float(reg.get("bridge_half_w", 2.4))
	var lava_y := float(reg.get("lava_y", floor_y - 0.75))

	var root := Node3D.new()
	root.name = "HollowLavaGraben"
	root.position = Vector3(local_c.x, 0.0, local_c.z)
	parent.add_child(root)

	var lava_mat := _get_mat("hollow_lava_mat", Color(0.96, 0.24, 0.03), 0.22, 0.0, Color(1.0, 0.30, 0.04), 1.45)
	var basalt_mat := _get_mat("hollow_basalt_mat", Color(0.24, 0.21, 0.21), 0.92)
	var bone_mat := _get_mat("vorgorth_bone_mat", Color(0.76, 0.72, 0.66), 0.84)

	# Gluehende Lava-Oberflaeche im eingekerbten Graben
	var l_mesh := BoxMesh.new()
	l_mesh.size = Vector3(rx * 1.62, 0.22, tr_hw * 2.1)
	var l_mi := MeshInstance3D.new()
	l_mi.mesh = l_mesh
	l_mi.material_override = lava_mat
	l_mi.position = Vector3(0.0, lava_y, 0.0)
	root.add_child(l_mi)

	# Begehbarer Basalt-Uebergang / Trittstein-Steg ueber dem Graben
	var br_mesh := BoxMesh.new()
	br_mesh.size = Vector3(br_hw * 1.95, 0.55, tr_hw * 2.45)
	var br_mi := MeshInstance3D.new()
	br_mi.mesh = br_mesh
	br_mi.material_override = basalt_mat
	br_mi.position = Vector3(0.0, floor_y - 0.08, 0.0)
	root.add_child(br_mi)
	_add_box_col(root, br_mi.position, br_mesh.size)

	# Aufsteigende Glutpartikel
	var embers := CPUParticles3D.new()
	embers.position = Vector3(0.0, lava_y + 0.5, 0.0)
	embers.amount = 48
	embers.lifetime = 2.4
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(rx * 0.65, 0.3, tr_hw * 0.75)
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 22.0
	embers.initial_velocity_min = 0.8
	embers.initial_velocity_max = 2.4
	embers.gravity = Vector3(0.0, 0.25, 0.0)
	var emb_m := BoxMesh.new()
	emb_m.size = Vector3(0.14, 0.14, 0.14)
	emb_m.material = lava_mat
	embers.mesh = emb_m
	embers.emitting = true
	root.add_child(embers)

	# Vorgorth-Spur: riesige verbrannte Rippenboegen am Rand des Lava-Grabens (abbaubar!)
	_build_vorgorth_ribs(root, Vector3(-11.0, floor_y, -7.2), bone_mat, base_x + local_c.x, base_z + local_c.z, delta_storage, poi_records)
	_build_vorgorth_ribs(root, Vector3(10.5, floor_y, 7.2), bone_mat, base_x + local_c.x, base_z + local_c.z, delta_storage, poi_records)
	_build_vorgorth_claws(root, Vector3(-5.2, floor_y + 0.04, 8.2), 18.0)

	_add_fade_light(root, Vector3(-8.0, floor_y + 3.2, 0.0), Color(1.0, 0.44, 0.12), 4.2, 26.0)
	_add_fade_light(root, Vector3(8.0, floor_y + 3.2, 0.0), Color(1.0, 0.38, 0.10), 4.2, 26.0)
	_add_fade_light(root, Vector3(0.0, floor_y + 4.8, 6.5), Color(1.0, 0.58, 0.26), 2.4, 20.0)


static func _build_hollow_feuer_wald_poi(parent: Node3D, local_c: Vector3, base_x: float, base_z: float, reg: Dictionary, delta_storage: DeltaStorage, poi_records: Array[Dictionary]) -> void:
	var floor_y := float(reg.get("floor_y", -39.0))
	var ceil_y := float(reg.get("ceil_y", -23.0))
	var root := Node3D.new()
	root.name = "HollowFeuerWald"
	root.position = Vector3(local_c.x, 0.0, local_c.z)
	parent.add_child(root)

	var bark_m := _get_mat("hfw_bark", Color(0.18, 0.10, 0.08), 0.90, 0.0, Color(0.86, 0.24, 0.04), 0.55)
	var core_m := _get_mat("hfw_core", Color(0.24, 0.08, 0.05), 0.88, 0.0, Color(0.75, 0.18, 0.03), 0.42)
	var canopy_m := _get_mat("hfw_canopy", Color(0.92, 0.28, 0.05), 0.72, 0.0, Color(1.0, 0.34, 0.05), 0.92)
	var tendril_m := _get_mat("hfw_tendril", Color(0.96, 0.42, 0.08), 0.65, 0.0, Color(1.0, 0.38, 0.06), 1.15)
	var ash_m := _get_mat("hfw_ash", Color(0.42, 0.40, 0.39), 0.98)
	var bone_mat := _get_mat("vorgorth_bone_mat", Color(0.76, 0.72, 0.66), 0.84)

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.62    # breite Wurzel oben an der Decke!
	trunk_mesh.bottom_radius = 0.24 # Spitze zeigt nach unten!
	trunk_mesh.height = 7.4

	var root_flare := CylinderMesh.new()
	root_flare.top_radius = 1.65
	root_flare.bottom_radius = 0.62
	root_flare.height = 1.6

	var core_mesh := CylinderMesh.new()
	core_mesh.top_radius = 1.85
	core_mesh.bottom_radius = 0.42
	core_mesh.height = 2.4

	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 1.42
	cone_mesh.bottom_radius = 0.14
	cone_mesh.height = 2.7

	var tendril_mesh := CylinderMesh.new()
	tendril_mesh.top_radius = 0.09
	tendril_mesh.bottom_radius = 0.04
	tendril_mesh.height = 2.8

	# 7 Baeume haengen KOPFUEBER von der Decke herab (abbaubar!)
	var offsets := [
		Vector2(0.0, 0.0), Vector2(-7.5, -5.0), Vector2(7.8, -4.5),
		Vector2(-8.2, 5.2), Vector2(8.0, 4.8), Vector2(-2.2, -9.5), Vector2(2.8, 9.2)
	]
	for i in offsets.size():
		var off: Vector2 = offsets[i]
		var tree_len := 6.2 + float(i % 3) * 0.95
		var top_y := ceil_y - 0.8
		var crown_y := top_y - tree_len - 0.25
		var ft_wp := Vector3(base_x + local_c.x + off.x, crown_y - 1.5, base_z + local_c.z + off.y)
		if _is_poi_broken(delta_storage, ft_wp):
			continue
		var t_meshes: Array = []

		var fl := MeshInstance3D.new()
		fl.mesh = root_flare
		fl.material_override = bark_m
		fl.position = Vector3(off.x, top_y - 0.6, off.y)
		root.add_child(fl)
		t_meshes.append(fl)

		var tr := MeshInstance3D.new()
		tr.mesh = trunk_mesh
		tr.material_override = bark_m
		tr.scale = Vector3(1.0, tree_len / 7.4, 1.0)
		tr.position = Vector3(off.x, top_y - tree_len * 0.5, off.y)
		tr.rotation_degrees = Vector3(float((i % 3) - 1) * 4.0, float(i) * 47.0, float((i % 2) * 2 - 1) * 3.5)
		root.add_child(tr)
		t_meshes.append(tr)

		var core := MeshInstance3D.new()
		core.mesh = core_mesh
		core.material_override = core_m
		core.scale = Vector3(1.0 + float(i % 2) * 0.16, 1.0, 1.0 + float((i + 1) % 2) * 0.14)
		core.position = Vector3(off.x, crown_y, off.y)
		root.add_child(core)
		t_meshes.append(core)

		for ci in 4:
			var c_ang := float(ci) * (TAU / 4.0) + float(i) * 0.52
			var cn := MeshInstance3D.new()
			cn.mesh = cone_mesh
			cn.material_override = canopy_m
			cn.scale = Vector3(0.92 + float((ci + i) % 2) * 0.22, 0.88 + float(ci % 3) * 0.14, 0.92)
			cn.position = Vector3(off.x + cos(c_ang) * 1.15, crown_y - 0.55 - float(ci % 2) * 0.3, off.y + sin(c_ang) * 1.15)
			cn.rotation_degrees = Vector3(sin(c_ang) * 18.0, float(ci * 37 + i * 23), -cos(c_ang) * 18.0)
			root.add_child(cn)
			t_meshes.append(cn)

		for ti in 3:
			var t_ang := float(ti) * (TAU / 3.0) + float(i) * 0.78
			var t_len := 2.2 + float((i + ti) % 3) * 0.6
			var td := MeshInstance3D.new()
			td.mesh = tendril_mesh
			td.material_override = tendril_m
			td.scale = Vector3(0.75 + float(ti % 2) * 0.28, t_len / 2.8, 0.75 + float(ti % 2) * 0.28)
			td.position = Vector3(off.x + cos(t_ang) * 0.82, crown_y - 1.5 - t_len * 0.5, off.y + sin(t_ang) * 0.82)
			root.add_child(td)
			t_meshes.append(td)

		_add_poi_record(
			poi_records, ft_wp, 1.85, tree_len + 2.8, "fire_tree", "tree", "Hollow-Feuerbaum",
			[{"id": "holz", "count": 2}, {"id": "kohle", "count": 1}, {"id": "asche", "count": 2}],
			t_meshes
		)

	# Verbrannte graue Aschehuegel am Boden (abbaubar!)
	var ash_mesh := CylinderMesh.new()
	ash_mesh.top_radius = 1.6
	ash_mesh.bottom_radius = 2.8
	ash_mesh.height = 0.55
	for ai in 5:
		var ang := float(ai) * (TAU / 5.0)
		var ap := Vector3(cos(ang) * 9.0, floor_y + 0.25, sin(ang) * 8.2)
		var a_wp := Vector3(base_x + local_c.x + ap.x, floor_y, base_z + local_c.z + ap.z)
		if _is_poi_broken(delta_storage, a_wp):
			continue
		var am := MeshInstance3D.new()
		am.mesh = ash_mesh
		am.material_override = ash_m
		am.position = ap
		root.add_child(am)
		_add_poi_record(poi_records, a_wp, 2.2, 0.85, "ash_mound", "rock", "Aschehügel", [{"id": "asche", "count": 2}], [am])

	_build_vorgorth_ribs(root, Vector3(12.5, floor_y, 0.0), bone_mat, base_x + local_c.x, base_z + local_c.z, delta_storage, poi_records)
	_build_vorgorth_claws(root, Vector3(-3.0, floor_y + 0.04, 3.5), -26.0)
	_add_fade_light(root, Vector3(0.0, ceil_y - 7.8, 0.0), Color(1.0, 0.42, 0.14), 3.8, 30.0)
	_add_fade_light(root, Vector3(-7.0, floor_y + 4.5, 4.0), Color(1.0, 0.34, 0.10), 2.5, 22.0)
	_add_fade_light(root, Vector3(7.0, floor_y + 4.5, -4.0), Color(1.0, 0.34, 0.10), 2.5, 22.0)


static func _build_feuerpilze_poi(parent: Node3D, local_c: Vector3, base_x: float, base_z: float, reg: Dictionary, delta_storage: DeltaStorage, poi_records: Array[Dictionary]) -> void:
	var floor_y := float(reg.get("floor_y", -42.0))
	var root := Node3D.new()
	root.name = "HollowFeuerpilze"
	root.position = Vector3(local_c.x, 0.0, local_c.z)
	parent.add_child(root)

	var stem_m := _get_mat("fp_stem", Color(0.56, 0.38, 0.28), 0.82, 0.0, Color(0.75, 0.28, 0.08), 0.32)
	var cap_m := _get_mat("fp_cap", Color(0.96, 0.38, 0.10), 0.48, 0.0, Color(1.0, 0.42, 0.08), 2.05)

	# 5 seltene begehbare Riesen-Feuerpilz-Plattformen (abbaubar inkl. Bounce-Collider!)
	var specs := [
		{"pos": Vector3(-5.0, 0.0, 1.5), "h": 2.8, "r": 2.7},
		{"pos": Vector3(0.2, 0.0, -1.8), "h": 4.4, "r": 3.1},
		{"pos": Vector3(5.6, 0.0, 0.6), "h": 6.0, "r": 2.8},
		{"pos": Vector3(2.8, 0.0, 6.2), "h": 3.6, "r": 2.4},
		{"pos": Vector3(-3.2, 0.0, -6.4), "h": 5.2, "r": 2.5},
	]
	for sp in specs:
		var p: Vector3 = sp["pos"]
		var h: float = float(sp["h"])
		var r: float = float(sp["r"])
		var fp_wp := Vector3(base_x + local_c.x + p.x, floor_y, base_z + local_c.z + p.z)
		if _is_poi_broken(delta_storage, fp_wp):
			continue
		var sm := CylinderMesh.new()
		sm.top_radius = r * 0.24
		sm.bottom_radius = r * 0.34
		sm.height = h
		var s_mi := MeshInstance3D.new()
		s_mi.mesh = sm
		s_mi.material_override = stem_m
		s_mi.position = Vector3(p.x, floor_y + h * 0.5, p.z)
		root.add_child(s_mi)

		var cm := CylinderMesh.new()
		cm.top_radius = r * 0.92
		cm.bottom_radius = r
		cm.height = 0.65
		var c_mi := MeshInstance3D.new()
		c_mi.mesh = cm
		c_mi.material_override = cap_m
		c_mi.position = Vector3(p.x, floor_y + h + 0.15, p.z)
		root.add_child(c_mi)
		var b_col := _add_cyl_col(root, c_mi.position, r * 0.96, 0.72, "fire_mushroom_bounce", true)
		_add_poi_record(
			poi_records, fp_wp, r * 0.65, h + 0.55, "fire_mushroom", "tree", "Riesen-Feuerpilz",
			[{"id": "pilz", "count": 3}, {"id": "asche", "count": 1}],
			[s_mi, c_mi], b_col
		)

	_add_fade_light(root, Vector3(0.0, floor_y + 7.5, 0.0), Color(1.0, 0.50, 0.16), 3.8, 28.0)
	_add_fade_light(root, Vector3(-5.0, floor_y + 4.8, 3.0), Color(1.0, 0.42, 0.12), 2.2, 18.0)


static func _build_vorgorth_claws(parent: Node3D, base_pos: Vector3, yaw_deg: float) -> void:
	var scratch_mat := _get_mat("vorgorth_claw_glow", Color(0.18, 0.06, 0.04), 0.72, 0.0, Color(1.0, 0.28, 0.05), 1.35)
	var holder := Node3D.new()
	holder.name = "VorgorthClawMarks"
	holder.position = base_pos
	holder.rotation_degrees.y = yaw_deg
	parent.add_child(holder)
	var groove := BoxMesh.new()
	groove.size = Vector3(0.18, 0.06, 4.4)
	for gi in 3:
		var m := MeshInstance3D.new()
		m.mesh = groove
		m.material_override = scratch_mat
		m.position = Vector3((float(gi) - 1.0) * 0.72, 0.0, float(gi - 1) * 0.18)
		holder.add_child(m)


static func _build_vorgorth_ribs(parent: Node3D, base_pos: Vector3, mat: Material, origin_wx: float, origin_wz: float, delta_storage: DeltaStorage, poi_records: Array[Dictionary]) -> void:
	var rib_m := BoxMesh.new()
	rib_m.size = Vector3(0.45, 3.4, 0.42)
	for ri in 4:
		var z_off := float(ri) * 1.45 - 2.1
		var lp_l := base_pos + Vector3(-1.3, 1.4, z_off)
		var wp_l := Vector3(origin_wx + base_pos.x - 1.3, base_pos.y, origin_wz + base_pos.z + z_off)
		if not _is_poi_broken(delta_storage, wp_l):
			var rib_l := MeshInstance3D.new()
			rib_l.mesh = rib_m
			rib_l.material_override = mat
			rib_l.position = lp_l
			rib_l.rotation_degrees = Vector3(0.0, 0.0, -24.0)
			parent.add_child(rib_l)
			_add_poi_record(poi_records, wp_l, 0.72, 3.1, "vorgorth_bone", "rock", "Vorgorth-Rippe", [{"id": "knochen", "count": 2}], [rib_l])

		var lp_r := base_pos + Vector3(1.3, 1.4, z_off)
		var wp_r := Vector3(origin_wx + base_pos.x + 1.3, base_pos.y, origin_wz + base_pos.z + z_off)
		if not _is_poi_broken(delta_storage, wp_r):
			var rib_r := MeshInstance3D.new()
			rib_r.mesh = rib_m
			rib_r.material_override = mat
			rib_r.position = lp_r
			rib_r.rotation_degrees = Vector3(0.0, 0.0, 24.0)
			parent.add_child(rib_r)
			_add_poi_record(poi_records, wp_r, 0.72, 3.1, "vorgorth_bone", "rock", "Vorgorth-Rippe", [{"id": "knochen", "count": 2}], [rib_r])
