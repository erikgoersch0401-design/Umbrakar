class_name WorldStructures
extends Node3D

## Platziert deterministisch das Start-Dorf (5 Gebaeude mit festem Steinfundament),
## den Minenschacht mit Schienenstrecke, den Eisen-Tresor im Bunker-Block und das Iglu.
## v0.27.1: Kein Schweben (Steinfundament + min_y-Pruefung), flachstes Plateau nahe Spawn,
## klare Aussparungszonen gegen Blumen/Gras in Innenraeumen, logische Ausrichtung zum Dorfplatz.

var landmarks: Dictionary = {} # "dorf" / "mine" / "iglu" / "tresor" -> Vector3
var _foundation_mat: StandardMaterial3D = null
var _plaza_mat: StandardMaterial3D = null
var _bunker_mat: StandardMaterial3D = null


func populate(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	for ch in get_children():
		ch.queue_free()
	landmarks.clear()
	StructureCatalog.clear_all_zones()
	if generator == null:
		return

	_ensure_mats()
	_place_starter_village(generator, spawn_pos)
	_place_mine_with_rails(generator, spawn_pos)
	_place_vault_showcase(generator, spawn_pos)
	_place_cold_igloo(generator, spawn_pos)


func get_landmark(key: String) -> Vector3:
	return landmarks.get(key.to_lower(), Vector3.ZERO)


func has_landmark(key: String) -> bool:
	return landmarks.has(key.to_lower())


func get_placed_count() -> int:
	var n := 0
	for ch in get_children():
		n += ch.get_child_count()
	return n


func _ensure_mats() -> void:
	if _foundation_mat == null:
		_foundation_mat = StandardMaterial3D.new()
		_foundation_mat.albedo_color = Color(0.29, 0.28, 0.26)
		_foundation_mat.roughness = 0.96
	if _plaza_mat == null:
		_plaza_mat = StandardMaterial3D.new()
		_plaza_mat.albedo_color = Color(0.35, 0.32, 0.27)
		_plaza_mat.roughness = 0.95
	if _bunker_mat == null:
		_bunker_mat = StandardMaterial3D.new()
		_bunker_mat.albedo_color = Color(0.24, 0.26, 0.28)
		_bunker_mat.roughness = 0.90


func _is_far_from(wx: float, wz: float, exclude_pts: Array, min_sep: float) -> bool:
	for ep in exclude_pts:
		var v: Vector2 = ep
		if Vector2(wx, wz).distance_to(v) < min_sep:
			return false
	return true


func _find_flat_spot(generator: TerrainGenerator, origin: Vector3, min_r: float, max_r: float, step_m: float, fp_x: float, fp_z: float, exclude_pts: Array = [], min_sep: float = 0.0) -> Dictionary:
	var best_site := {"pos": origin + Vector3(min_r, 0.0, 0.0), "base_y": origin.y, "slope_diff": 999.0, "valid": false}
	var r := min_r
	while r <= max_r:
		for i in 24:
			var ang := float(i) * (TAU / 24.0)
			var wx := origin.x + cos(ang) * r
			var wz := origin.z + sin(ang) * r
			if min_sep > 0.0 and not _is_far_from(wx, wz, exclude_pts, min_sep):
				continue
			var site := StructureCatalog.evaluate_site_placement(wx, wz, fp_x, fp_z, generator, 2.2)
			if float(site["min_y"]) >= float(TerrainGenerator.SEA_LEVEL) + 1.5 and float(site["slope_diff"]) < float(best_site["slope_diff"]):
				best_site = {
					"pos": Vector3(wx, float(site["base_y"]), wz),
					"base_y": float(site["base_y"]),
					"slope_diff": float(site["slope_diff"]),
					"valid": bool(site["valid"]),
				}
				if bool(site["valid"]) and float(site["slope_diff"]) <= 1.2:
					return best_site
		r += step_m
	return best_site


func _footprint_heights(generator: TerrainGenerator, wx: float, wz: float, rx: float, rz: float) -> Dictionary:
	var min_y := 9999.0
	var max_y := -9999.0
	for dz in [-rz, 0.0, rz]:
		for dx in [-rx, 0.0, rx]:
			var sy := float(generator.get_column_info(int(floor(wx + dx)), int(floor(wz + dz)))["surface_y"])
			min_y = minf(min_y, sy)
			max_y = maxf(max_y, sy)
	return {"min_y": min_y, "max_y": max_y, "center_y": float(generator.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y"])}


func _add_foundation_plinth(parent: Node3D, wx: float, base_y: float, wz: float, size_x: float, size_z: float, depth: float, yaw_deg: float, mat: Material, node_name: String = "Foundation") -> void:
	var plinth := MeshInstance3D.new()
	plinth.name = node_name
	var bm := BoxMesh.new()
	bm.size = Vector3(size_x, depth, size_z)
	plinth.mesh = bm
	plinth.material_override = mat
	plinth.position = Vector3(wx, base_y - depth * 0.5 + 0.06, wz)
	plinth.rotation_degrees.y = yaw_deg
	plinth.create_trimesh_collision()
	parent.add_child(plinth)


func _place_grounded_building(parent: Node3D, generator: TerrainGenerator, id: String, wx: float, wz: float, yaw_deg: float, target_y_override: float = -9999.0, plinth_depth: float = 6.0) -> Node3D:
	var info := StructureCatalog.get_info(id)
	var sz: Vector3 = info.get("size", Vector3(6.0, 4.0, 6.0))
	var fh := _footprint_heights(generator, wx, wz, sz.x * 0.45, sz.z * 0.45)
	var base_y := target_y_override if target_y_override > -9000.0 else (float(fh["max_y"]) - 0.15)
	var node := StructureCatalog.instantiate_structure(id, true)
	if node == null:
		return null
	node.position = Vector3(wx, base_y, wz)
	node.rotation_degrees.y = yaw_deg
	parent.add_child(node)
	# Solides Steinfundament unter jedem Gebaeude -> niemals schwebende Ecken am Hang!
	if plinth_depth > 0.0:
		_add_foundation_plinth(parent, wx, base_y, wz, sz.x * 0.94, sz.z * 0.94, plinth_depth, yaw_deg, _foundation_mat, "Fundament_" + id)
	StructureCatalog.register_clear_zone(wx, wz, maxf(sz.x, sz.z) * 0.65 + 1.2)
	return node


func _place_starter_village(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	# Suche das flachste verfuegbare Wiesen-Plateau im Umkreis von 50..360 m
	var center_site := _find_flat_spot(generator, spawn_pos, 50.0, 360.0, 18.0, 30.0, 28.0)
	var vc: Vector3 = center_site["pos"]
	var v_root := Node3D.new()
	v_root.name = "Village_Starter"
	add_child(v_root)

	# Dorfplatz-Niveau dicht (alle 2m) ueber die komplette Bauflaeche pruefen ->
	# garantiert, dass kein Grashuegel durch Kirchentuer oder Dorfplatz sticht und kein Haus versinkt!
	var max_v_y := -9999.0
	var gx := -15.0
	while gx <= 15.0:
		var gz := -14.0
		while gz <= 14.0:
			var sy := float(generator.get_column_info(int(floor(vc.x + gx)), int(floor(vc.z + gz)))["surface_y"])
			max_v_y = maxf(max_v_y, sy)
			gz += 2.0
		gx += 2.0
	var plaza_y := max_v_y + 0.08
	StructureCatalog.register_clear_zone(vc.x, vc.z, 21.0)
	_add_foundation_plinth(v_root, vc.x, plaza_y - 0.04, vc.z + 0.5, 26.0, 23.0, 11.0, 0.0, _plaza_mat, "Dorfplatz_Terrasse")

	# Logische Dorf-Anordnung rund um den zentralen Platz (Tueren zeigen zueinander!)
	# 1) Heiligtum Bund der Zwei Boegen an der Stirnseite (Norden)
	_place_grounded_building(v_root, generator, "haus_kirche_zwei_boegen", vc.x, vc.z - 6.0, 0.0, plaza_y, 9.0)
	# 2) Marktstand zentral auf dem Platz vor dem Heiligtum
	_place_grounded_building(v_root, generator, "haus_marktstand", vc.x + 4.5, vc.z + 5.0, -25.0, plaza_y, 3.0)
	# 3) Schmiede links (Westen), zum Platz offen
	_place_grounded_building(v_root, generator, "haus_schmied", vc.x - 9.0, vc.z + 3.5, 90.0, plaza_y, 9.0)
	# 4) Fachwerk-Bauernhaus rechts (Osten), zum Platz gewandt
	_place_grounded_building(v_root, generator, "haus_bauer", vc.x + 9.5, vc.z + 1.5, -90.0, plaza_y, 9.0)
	# 5) Magierturm als Wahrzeichen leicht erhoeht nordwestlich
	_place_grounded_building(v_root, generator, "haus_zauberer", vc.x - 9.5, vc.z - 7.0, 135.0, plaza_y + 0.35, 10.0)

	landmarks["dorf"] = Vector3(vc.x, plaza_y + 1.8, vc.z + 11.5)


func _place_mine_with_rails(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	var excl: Array = []
	if landmarks.has("dorf"):
		var dp: Vector3 = landmarks["dorf"]
		excl.append(Vector2(dp.x, dp.z - 11.5))
	var mine_site := _find_flat_spot(generator, spawn_pos, 96.0, 320.0, 20.0, 12.0, 16.0, excl, 60.0)
	var mc: Vector3 = mine_site["pos"]
	var m_root := Node3D.new()
	m_root.name = "Mine_Entrance"
	add_child(m_root)

	var base_y := float(generator.get_column_info(int(floor(mc.x)), int(floor(mc.z)))["surface_y"]) - 0.08
	StructureCatalog.register_clear_zone(mc.x, mc.z + 4.0, 11.0)
	# Ebenes Schotter-/Fels-Gleisbett unter Stollen & Schienen
	_add_foundation_plinth(m_root, mc.x + 1.0, base_y - 0.06, mc.z + 5.5, 9.0, 15.0, 5.0, 0.0, _foundation_mat, "Gleisbett_Mine")
	_place_grounded_building(m_root, generator, "schacht_eingang", mc.x, mc.z, 0.0, base_y, 0.0)
	for i in 3:
		_place_grounded_building(m_root, generator, "schiene_gerade", mc.x, mc.z + 3.2 + float(i) * 2.0, 0.0, base_y, 0.0)
	_place_grounded_building(m_root, generator, "schiene_kurve_90", mc.x + 1.1, mc.z + 9.2, 0.0, base_y, 0.0)
	_place_grounded_building(m_root, generator, "schiene_prellbock", mc.x + 3.2, mc.z + 10.3, 90.0, base_y, 0.0)

	landmarks["mine"] = Vector3(mc.x, base_y + 1.8, mc.z + 8.5)


func _place_vault_showcase(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	var excl: Array = []
	if landmarks.has("dorf"):
		var dp: Vector3 = landmarks["dorf"]
		excl.append(Vector2(dp.x, dp.z - 11.5))
	if landmarks.has("mine"):
		var mp: Vector3 = landmarks["mine"]
		excl.append(Vector2(mp.x, mp.z - 8.5))
	var v_site := _find_flat_spot(generator, spawn_pos, 64.0, 260.0, 16.0, 6.0, 6.0, excl, 45.0)
	var pos: Vector3 = v_site["pos"]
	var base_y := float(generator.get_column_info(int(floor(pos.x)), int(floor(pos.z)))["surface_y"]) - 0.08
	var vault_root := Node3D.new()
	vault_root.name = "Vault_Gate"
	add_child(vault_root)
	StructureCatalog.register_clear_zone(pos.x, pos.z, 6.0)

	# Beton-Bunkereinfassung + Bodenplatte (kein loses Tuerblatt auf der Wiese!)
	_add_foundation_plinth(vault_root, pos.x, base_y, pos.z - 1.4, 5.2, 3.2, 5.0, 0.0, _bunker_mat)
	var wall_l := MeshInstance3D.new()
	var wlm := BoxMesh.new()
	wlm.size = Vector3(1.5, 3.0, 2.8)
	wall_l.mesh = wlm
	wall_l.material_override = _bunker_mat
	wall_l.position = Vector3(pos.x - 1.85, base_y + 1.45, pos.z - 1.4)
	wall_l.create_trimesh_collision()
	vault_root.add_child(wall_l)
	var wall_r := wall_l.duplicate() as MeshInstance3D
	wall_r.position.x = pos.x + 1.85
	vault_root.add_child(wall_r)
	var roof := MeshInstance3D.new()
	roof.name = "Bunker_Dach"
	var rm := BoxMesh.new()
	rm.size = Vector3(5.2, 0.55, 2.9)
	roof.mesh = rm
	roof.material_override = _bunker_mat
	roof.position = Vector3(pos.x, base_y + 2.85, pos.z - 1.4)
	roof.create_trimesh_collision()
	vault_root.add_child(roof)
	var back_wall := MeshInstance3D.new()
	back_wall.name = "Bunker_Rueckwand"
	var bwm := BoxMesh.new()
	bwm.size = Vector3(5.2, 3.0, 0.6)
	back_wall.mesh = bwm
	back_wall.material_override = _bunker_mat
	back_wall.position = Vector3(pos.x, base_y + 1.45, pos.z - 2.65)
	back_wall.create_trimesh_collision()
	vault_root.add_child(back_wall)

	# Tresorrahmen buendig auf der Bunker-Bodenplatte (kein +1.29 Schweben mehr!)
	var frame := _place_grounded_building(vault_root, generator, "tresor_tuer_rahmen", pos.x, pos.z, 0.0, base_y, 0.0)
	var door := StructureCatalog.instantiate_structure("tresor_tuer_blatt", true)
	if door != null:
		# Exakter Scharnier-Pivot (-0.82, -0.19, 0) mit 4 mm Spaltmass (38° geoeffnet)
		door.position = StructureCatalog.VAULT_HINGE_OFFSET
		door.rotation_degrees.y = -38.0
		if frame != null:
			frame.add_child(door)
		else:
			vault_root.add_child(door)

	landmarks["tresor"] = Vector3(pos.x, base_y + 1.8, pos.z + 5.0)


func _place_cold_igloo(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	var res := generator.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_FROST_TUNDRA, 12000)
	if not bool(res.get("found", false)):
		res = generator.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_MOUNTAIN, 12000)
	if not bool(res.get("found", false)):
		return
	var ip: Vector3 = res["pos"]
	var base_y := float(generator.get_column_info(int(floor(ip.x)), int(floor(ip.z)))["surface_y"]) - 0.12
	var ig_root := Node3D.new()
	ig_root.name = "Cold_Igloo"
	add_child(ig_root)
	_place_grounded_building(ig_root, generator, "iglu_begehbar", ip.x, ip.z, 0.0, base_y, 3.0)
	landmarks["iglu"] = Vector3(ip.x, base_y + 1.8, ip.z + 6.5)
