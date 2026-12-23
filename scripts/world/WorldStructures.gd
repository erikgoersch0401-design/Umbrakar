class_name WorldStructures
extends Node3D

## Platziert deterministisch das Start-Dorf (5 Gebaeude), den Minenschacht mit Schienenstrecke,
## den Eisen-Tresor (exakte Scharnierachse) und das begehbare Iglu (Frosttundra / kalte Zone).

var landmarks: Dictionary = {} # "dorf" / "mine" / "iglu" / "tresor" -> Vector3


func populate(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	for ch in get_children():
		ch.queue_free()
	landmarks.clear()
	if generator == null:
		return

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


func _find_flat_spot(generator: TerrainGenerator, origin: Vector3, min_r: float, max_r: float, step_m: float, fp_x: float, fp_z: float) -> Dictionary:
	var best_site := {"pos": origin + Vector3(min_r, 0.0, 0.0), "base_y": origin.y, "slope_diff": 999.0, "valid": false}
	var r := min_r
	while r <= max_r:
		for i in 12:
			var ang := float(i) * (TAU / 12.0)
			var wx := origin.x + cos(ang) * r
			var wz := origin.z + sin(ang) * r
			var site := StructureCatalog.evaluate_site_placement(wx, wz, fp_x, fp_z, generator, 3.2)
			if float(site["slope_diff"]) < float(best_site["slope_diff"]) and float(site["min_y"]) >= float(TerrainGenerator.SEA_LEVEL) + 1.5:
				best_site = {
					"pos": Vector3(wx, float(site["base_y"]), wz),
					"base_y": float(site["base_y"]),
					"slope_diff": float(site["slope_diff"]),
					"valid": bool(site["valid"]),
				}
				if bool(site["valid"]) and float(site["slope_diff"]) <= 1.5:
					return best_site
		r += step_m
	return best_site


func _surface_y(generator: TerrainGenerator, wx: float, wz: float) -> float:
	return float(generator.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y"]) - 0.14


func _place_piece(parent: Node3D, id: String, pos: Vector3, yaw_deg: float = 0.0) -> Node3D:
	var node := StructureCatalog.instantiate_structure(id, true)
	if node == null:
		return null
	node.position = pos
	node.rotation_degrees.y = yaw_deg
	parent.add_child(node)
	return node


func _place_starter_village(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	var center_site := _find_flat_spot(generator, spawn_pos, 48.0, 120.0, 16.0, 26.0, 26.0)
	var vc: Vector3 = center_site["pos"]
	var v_root := Node3D.new()
	v_root.name = "Village_Starter"
	add_child(v_root)

	# 1) Heiligtum Bund der Zwei Boegen als Dorf-Zentrum
	_place_piece(v_root, "haus_kirche_zwei_boegen", Vector3(vc.x, _surface_y(generator, vc.x, vc.z), vc.z), 0.0)
	# 2) Marktstand auf dem Platz davor
	_place_piece(v_root, "haus_marktstand", Vector3(vc.x + 8.5, _surface_y(generator, vc.x + 8.5, vc.z + 8.0), vc.z + 8.0), -20.0)
	# 3) Schmiede gegenueber
	_place_piece(v_root, "haus_schmied", Vector3(vc.x - 11.5, _surface_y(generator, vc.x - 11.5, vc.z + 7.5), vc.z + 7.5), 35.0)
	# 4) Fachwerk-Bauernhaus
	_place_piece(v_root, "haus_bauer", Vector3(vc.x + 14.0, _surface_y(generator, vc.x + 14.0, vc.z - 5.5), vc.z - 5.5), -110.0)
	# 5) Magierturm als Wahrzeichen am Dorfrand
	_place_piece(v_root, "haus_zauberer", Vector3(vc.x - 14.5, _surface_y(generator, vc.x - 14.5, vc.z - 9.0), vc.z - 9.0), 145.0)

	landmarks["dorf"] = Vector3(vc.x + 2.0, _surface_y(generator, vc.x + 2.0, vc.z + 11.0) + 1.8, vc.z + 11.0)


func _place_mine_with_rails(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	var mine_site := _find_flat_spot(generator, spawn_pos, 96.0, 180.0, 18.0, 10.0, 14.0)
	var mc: Vector3 = mine_site["pos"]
	var m_root := Node3D.new()
	m_root.name = "Mine_Entrance"
	add_child(m_root)

	var base_y := _surface_y(generator, mc.x, mc.z)
	_place_piece(m_root, "schacht_eingang", Vector3(mc.x, base_y, mc.z), 0.0)
	# Modulare 1,00 m-Schienenstrecke im 2,00 m-Raster direkt vor dem Stollen
	for i in 3:
		var rz := mc.z + 3.2 + float(i) * 2.0
		_place_piece(m_root, "schiene_gerade", Vector3(mc.x, _surface_y(generator, mc.x, rz), rz), 0.0)
	var kz := mc.z + 9.2
	_place_piece(m_root, "schiene_kurve_90", Vector3(mc.x + 1.1, _surface_y(generator, mc.x + 1.1, kz), kz), 0.0)
	var px := mc.x + 3.2
	var pz := kz + 1.1
	_place_piece(m_root, "schiene_prellbock", Vector3(px, _surface_y(generator, px, pz), pz), 90.0)

	landmarks["mine"] = Vector3(mc.x, base_y + 1.8, mc.z + 7.5)


func _place_vault_showcase(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	var v_site := _find_flat_spot(generator, spawn_pos, 64.0, 130.0, 16.0, 5.0, 5.0)
	var pos: Vector3 = v_site["pos"]
	var base_y := _surface_y(generator, pos.x, pos.z)
	var vault_root := Node3D.new()
	vault_root.name = "Vault_Gate"
	add_child(vault_root)

	var frame := _place_piece(vault_root, "tresor_tuer_rahmen", Vector3(pos.x, base_y + 1.29, pos.z), 0.0)
	var door := StructureCatalog.instantiate_structure("tresor_tuer_blatt", true)
	if door != null:
		# Exakter Scharnier-Pivot (-0.82, -0.19, 0) mit 4 mm Spaltmass (38° geoeffnet)
		door.position = StructureCatalog.VAULT_HINGE_OFFSET
		door.rotation_degrees.y = -38.0
		if frame != null:
			frame.add_child(door)
		else:
			vault_root.add_child(door)

	landmarks["tresor"] = Vector3(pos.x, base_y + 1.8, pos.z + 4.5)


func _place_cold_igloo(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	var res := generator.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_FROST_TUNDRA, 12000)
	if not bool(res.get("found", false)):
		res = generator.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_MOUNTAIN, 12000)
	if not bool(res.get("found", false)):
		return
	var ip: Vector3 = res["pos"]
	var base_y := _surface_y(generator, ip.x, ip.z)
	var ig_root := Node3D.new()
	ig_root.name = "Cold_Igloo"
	add_child(ig_root)
	_place_piece(ig_root, "iglu_begehbar", Vector3(ip.x, base_y, ip.z), 0.0)
	landmarks["iglu"] = Vector3(ip.x, base_y + 1.8, ip.z + 6.5)
