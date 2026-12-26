class_name WorldStructures
extends Node3D

## Platziert deterministisch:
## 1) Optisch passende Doerfer in JEDEM Oberflaechen-Biom (mit festen Fundamenten & Aussparungszonen)
## 2) Fischerhuetten bei nahem Bach, See oder Meer
## 3) Holzsteg + benutzbares Fischerboot am Meer-Hafen (E-Taste zum Einsteigen/Fahren)
## 4) Minenschacht NUR in Fels-Eingaengen (inkl. sauber ausgerichteter 90°-Schienenkurve)
## 5) Unterirdischer Bunker NUR in den Hoehlen-Ebenen (Fels/Tiefenfels) mit E-Tresortuer & Innenraum

var landmarks: Dictionary = {} # "dorf" / "dorf_<biom>" / "dorf_<biom>_N" / "hafen" / "boot" / "mine" / "iglu" / "tresor" -> Vector3
var village_centers: Array[Vector2] = []
var village_count: int = 0
var villages_by_cell: Dictionary = {} # "cx,cz" -> int
var village_tier_counts: Dictionary = {0: 0, 1: 0, 2: 0}
var village_metadata: Dictionary = {} # landmark_key -> {biome, size_tier, size_name, max_villages, cell_key}
var fisher_hut_count: int = 0
var boats: Array[FishingBoat] = []

var _vault_door_node: Node3D = null
var _vault_door_world_pos: Vector3 = Vector3.ZERO
var _vault_is_open: bool = false
var _vault_angle_deg: float = 0.0
var _vault_target_angle_deg: float = 0.0
var _bunker_layer_id: String = "tiefenfels"
var _abandoned_bunker_rooms: Array[String] = []
var _active_bunker_purpose: String = "Forschung"
var _active_bunker_locked: bool = true
var _active_bunker_alarm: bool = false
var _active_bunker_switch_pos: Vector3 = Vector3.ZERO
var _active_bunker_beacon_light: OmniLight3D = null
var _active_bunker_beacon_mat: StandardMaterial3D = null
var _alarm_blink_accum: float = 0.0
var _mine_is_rock_face: bool = false
var _cullable_groups: Array[Dictionary] = []

var _bunker_mat: StandardMaterial3D = null
var _bunker_floor_mat: StandardMaterial3D = null
var _bunker_metal_mat: StandardMaterial3D = null


func populate(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	for ch in get_children():
		ch.queue_free()
	landmarks.clear()
	village_centers.clear()
	villages_by_cell.clear()
	village_tier_counts = {0: 0, 1: 0, 2: 0}
	village_metadata.clear()
	boats.clear()
	_cullable_groups.clear()
	village_count = 0
	fisher_hut_count = 0
	_vault_door_node = null
	_vault_is_open = false
	_vault_angle_deg = 0.0
	_vault_target_angle_deg = 0.0
	_active_bunker_locked = true
	_active_bunker_alarm = false
	_active_bunker_beacon_light = null
	_active_bunker_beacon_mat = null
	_abandoned_bunker_rooms.clear()
	_mine_is_rock_face = false
	StructureCatalog.clear_all_zones()
	if generator == null:
		return

	_ensure_shared_mats()
	_place_all_biome_villages(generator, spawn_pos)
	_place_ocean_harbor(generator, spawn_pos)
	_place_mine_in_rock(generator, spawn_pos)
	_place_abandoned_fels_bunker(generator)
	_place_underground_bunker(generator, spawn_pos)
	_place_cold_igloo(generator, spawn_pos)
	update_visibility(spawn_pos)


func _register_cullable(group_node: Node3D, wx: float, wz: float, radius_m: float = 440.0) -> void:
	_cullable_groups.append({
		"node": group_node,
		"pos2": Vector2(wx, wz),
		"r_sq": radius_m * radius_m
	})


func update_visibility(player_pos: Vector3) -> void:
	var p2 := Vector2(player_pos.x, player_pos.z)
	for g in _cullable_groups:
		var gn: Node3D = g["node"]
		if gn != null and is_instance_valid(gn):
			var pos2: Vector2 = g["pos2"]
			var vis := (p2.distance_squared_to(pos2) <= float(g["r_sq"]))
			if gn.visible != vis:
				gn.visible = vis


static func _add_box_collider(mi: MeshInstance3D, sz: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	cs.shape = shape
	sb.add_child(cs)
	mi.add_child(sb)


func get_landmark(key: String) -> Vector3:
	return landmarks.get(key.strip_edges().to_lower(), Vector3.ZERO)


func has_landmark(key: String) -> bool:
	return landmarks.has(key.strip_edges().to_lower())


func get_village_keys() -> Array[String]:
	var out: Array[String] = []
	for k in landmarks.keys():
		var ks := str(k)
		if ks == "dorf" or ks.begins_with("dorf_"):
			out.append(ks)
	out.sort()
	return out


func get_placed_count() -> int:
	var n := 0
	for ch in get_children():
		n += ch.get_child_count()
	return n


func get_vault_door_pos() -> Vector3:
	return _vault_door_world_pos


func is_vault_open() -> bool:
	return _vault_is_open


func get_bunker_layer_id() -> String:
	return _bunker_layer_id


func get_active_bunker_purpose() -> String:
	return _active_bunker_purpose


func is_active_bunker_locked() -> bool:
	return _active_bunker_locked


func is_active_bunker_alarm_active() -> bool:
	return _active_bunker_alarm


func get_active_bunker_switch_pos() -> Vector3:
	return _active_bunker_switch_pos


func get_abandoned_bunker_rooms() -> Array[String]:
	return _abandoned_bunker_rooms.duplicate()


func is_mine_in_rock_face() -> bool:
	return _mine_is_rock_face


func toggle_vault_door() -> bool:
	_vault_is_open = not _vault_is_open
	_vault_target_angle_deg = -95.0 if _vault_is_open else 0.0
	return _vault_is_open


func _set_beacon_state(unlocked: bool, alarm: bool) -> void:
	var col := Color(0.18, 0.92, 0.42) if unlocked else (Color(1.0, 0.14, 0.10) if alarm else Color(0.98, 0.56, 0.12))
	if _active_bunker_beacon_light != null and is_instance_valid(_active_bunker_beacon_light):
		_active_bunker_beacon_light.light_color = col
		_active_bunker_beacon_light.light_energy = 3.2 if alarm else 2.2
	if _active_bunker_beacon_mat != null:
		_active_bunker_beacon_mat.albedo_color = col
		_active_bunker_beacon_mat.emission = col
		_active_bunker_beacon_mat.emission_energy_multiplier = 3.0 if alarm else 1.8


func unlock_active_bunker() -> void:
	_active_bunker_locked = false
	_active_bunker_alarm = false
	_set_beacon_state(true, false)


func try_interact_underground_bunker(player_pos: Vector3) -> Dictionary:
	if _active_bunker_switch_pos != Vector3.ZERO and player_pos.distance_to(_active_bunker_switch_pos) <= 3.6:
		if _active_bunker_locked:
			unlock_active_bunker()
			return {"handled": true, "message": "Sicherheitsschalter deaktiviert! Alarm aus — Tresortür des %s-Bunkers entriegelt." % _active_bunker_purpose}
		return {"handled": true, "message": "Sicherheitssystem ist bereits abgeschaltet (Bunker entriegelt)."}
	if _vault_door_world_pos != Vector3.ZERO and player_pos.distance_to(_vault_door_world_pos) <= 4.5:
		if _active_bunker_locked:
			_active_bunker_alarm = true
			_set_beacon_state(false, true)
			return {"handled": true, "alarm": true, "message": "ALARM! Tresortür verschlossen — deaktiviere zuerst den Stromschalter im Nebenraum rechts!"}
		var opened := toggle_vault_door()
		return {"handled": true, "opened": opened, "message": "Tresortür wird %s." % ("geöffnet" if opened else "geschlossen")}
	return {"handled": false}


func step_animations(delta: float) -> void:
	if _vault_door_node != null:
		_vault_angle_deg = move_toward(_vault_angle_deg, _vault_target_angle_deg, 78.0 * delta)
		_vault_door_node.rotation_degrees.y = _vault_angle_deg
	if _active_bunker_alarm and _active_bunker_beacon_light != null and is_instance_valid(_active_bunker_beacon_light):
		_alarm_blink_accum += delta * 6.0
		_active_bunker_beacon_light.light_energy = 1.2 + 2.8 * (0.5 + 0.5 * sin(_alarm_blink_accum))


func find_nearest_boat(world_pos: Vector3, max_dist: float = 5.2) -> FishingBoat:
	var best: FishingBoat = null
	var best_d := max_dist
	for b in boats:
		if is_instance_valid(b):
			var d := b.global_position.distance_to(world_pos)
			if d <= best_d:
				best_d = d
				best = b
	return best


func _ensure_shared_mats() -> void:
	if _bunker_mat == null:
		_bunker_mat = StandardMaterial3D.new()
		_bunker_mat.albedo_color = Color(0.22, 0.24, 0.27)
		_bunker_mat.roughness = 0.90
	if _bunker_floor_mat == null:
		_bunker_floor_mat = StandardMaterial3D.new()
		_bunker_floor_mat.albedo_color = Color(0.16, 0.18, 0.21)
		_bunker_floor_mat.roughness = 0.78
	if _bunker_metal_mat == null:
		_bunker_metal_mat = StandardMaterial3D.new()
		_bunker_metal_mat.albedo_color = Color(0.32, 0.36, 0.42)
		_bunker_metal_mat.metallic = 0.65
		_bunker_metal_mat.roughness = 0.42


func _is_far_from_villages(wx: float, wz: float, min_sep: float) -> bool:
	var p := Vector2(wx, wz)
	for vp in village_centers:
		if p.distance_to(vp) < min_sep:
			return false
	return true


func _find_flat_spot(generator: TerrainGenerator, origin: Vector3, min_r: float, max_r: float, step_m: float, fp_x: float, fp_z: float, min_village_sep: float = 0.0, require_biome: int = -1) -> Dictionary:
	var best_site := {"pos": origin + Vector3(min_r, 0.0, 0.0), "base_y": origin.y, "slope_diff": 999.0, "valid": false}
	var r := min_r
	while r <= max_r:
		for i in 24:
			var ang := float(i) * (TAU / 24.0)
			var wx := origin.x + cos(ang) * r
			var wz := origin.z + sin(ang) * r
			if min_village_sep > 0.0 and not _is_far_from_villages(wx, wz, min_village_sep):
				continue
			if require_biome >= 0:
				var col := generator.get_column_info(int(floor(wx)), int(floor(wz)))
				if int(col["biome"]) != require_biome:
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


func _sample_dense_max_y(generator: TerrainGenerator, cx: float, cz: float, rx: float, rz: float, step: float = 2.0) -> float:
	var max_v_y := -9999.0
	var gx := -rx
	while gx <= rx:
		var gz := -rz
		while gz <= rz:
			var sy := float(generator.get_column_info(int(floor(cx + gx)), int(floor(cz + gz)))["surface_y"])
			max_v_y = maxf(max_v_y, sy)
			gz += step
		gx += step
	return max_v_y


func _add_foundation_plinth(parent: Node3D, wx: float, base_y: float, wz: float, size_x: float, size_z: float, depth: float, yaw_deg: float, mat: Material, node_name: String = "Foundation") -> void:
	var plinth := MeshInstance3D.new()
	plinth.name = node_name
	var bm := BoxMesh.new()
	bm.size = Vector3(size_x, depth, size_z)
	plinth.mesh = bm
	plinth.material_override = mat
	plinth.position = Vector3(wx, base_y - depth * 0.5 + 0.06, wz)
	plinth.rotation_degrees.y = yaw_deg
	_add_box_collider(plinth, bm.size)
	parent.add_child(plinth)


func _place_grounded_building(parent: Node3D, id: String, wx: float, wz: float, yaw_deg: float, base_y: float, plinth_depth: float, plinth_mat: Material, style: Dictionary = {}) -> Node3D:
	var info := StructureCatalog.get_info(id)
	var sz: Vector3 = info.get("size", Vector3(6.0, 4.0, 6.0))
	var node := StructureCatalog.instantiate_structure(id, true)
	if node == null:
		return null
	node.position = Vector3(wx, base_y, wz)
	node.rotation_degrees.y = yaw_deg
	if not style.is_empty():
		VillageBiomeStyles.apply_tint_recursive(node, style)
	parent.add_child(node)
	if plinth_depth > 0.0 and plinth_mat != null:
		_add_foundation_plinth(parent, wx, base_y, wz, sz.x * 0.94, sz.z * 0.94, plinth_depth, yaw_deg, plinth_mat, "Fundament_" + id)
	StructureCatalog.register_clear_zone(wx, wz, maxf(sz.x, sz.z) * 0.65 + 1.2)
	return node


func _build_village_at(generator: TerrainGenerator, biome_id: int, vc: Vector3, is_starter: bool, village_idx_in_biome: int = 1, cell_info: Dictionary = {}) -> String:
	var style := VillageBiomeStyles.get_style(biome_id)
	var key := str(style.get("key", "wiesen"))
	var v_root := Node3D.new()
	v_root.name = "Village_Starter" if is_starter else ("Village_%s_%d" % [key.capitalize(), village_idx_in_biome])
	add_child(v_root)
	_register_cullable(v_root, vc.x, vc.z, 440.0)

	var plaza_mat := StandardMaterial3D.new()
	plaza_mat.albedo_color = style.get("plaza_color", Color(0.35, 0.32, 0.27))
	plaza_mat.roughness = 0.95
	var found_mat := StandardMaterial3D.new()
	found_mat.albedo_color = style.get("foundation_color", Color(0.29, 0.28, 0.26))
	found_mat.roughness = 0.96

	var plaza_y := _sample_dense_max_y(generator, vc.x, vc.z, 15.0, 14.0, 4.0) + 0.08
	StructureCatalog.register_clear_zone(vc.x, vc.z, 21.0)
	_add_foundation_plinth(v_root, vc.x, plaza_y - 0.04, vc.z + 0.5, 26.0, 23.0, 11.0, 0.0, plaza_mat, "Dorfplatz_Terrasse")

	if biome_id == TerrainGenerator.BIOME_FROST_TUNDRA and not is_starter:
		# Kaelte-Dorf: Iglu-Ensemble + Marktstand + Turm-Wacht
		_place_grounded_building(v_root, "iglu_begehbar", vc.x, vc.z - 5.5, 0.0, plaza_y, 6.0, found_mat, style)
		_place_grounded_building(v_root, "iglu_begehbar", vc.x - 8.5, vc.z + 2.5, 75.0, plaza_y, 6.0, found_mat, style)
		_place_grounded_building(v_root, "haus_marktstand", vc.x + 5.0, vc.z + 4.5, -35.0, plaza_y, 3.0, found_mat, style)
		_place_grounded_building(v_root, "haus_zauberer", vc.x + 9.0, vc.z - 5.5, -135.0, plaza_y + 0.25, 9.0, found_mat, style)
	else:
		_place_grounded_building(v_root, "haus_kirche_zwei_boegen", vc.x, vc.z - 6.0, 0.0, plaza_y, 9.0, found_mat, style)
		_place_grounded_building(v_root, "haus_marktstand", vc.x + 4.5, vc.z + 5.0, -25.0, plaza_y, 3.0, found_mat, style)
		_place_grounded_building(v_root, "haus_schmied", vc.x - 9.0, vc.z + 3.5, 90.0, plaza_y, 9.0, found_mat, style)
		_place_grounded_building(v_root, "haus_bauer", vc.x + 9.5, vc.z + 1.5, -90.0, plaza_y, 9.0, found_mat, style)
		_place_grounded_building(v_root, "haus_zauberer", vc.x - 9.5, vc.z - 7.0, 135.0, plaza_y + 0.35, 10.0, found_mat, style)

	village_centers.append(Vector2(vc.x, vc.z))
	village_count += 1
	var lm := Vector3(vc.x, plaza_y + 1.8, vc.z + 11.5)
	var lm_key := ("dorf_" + key) if village_idx_in_biome <= 1 else ("dorf_%s_%d" % [key, village_idx_in_biome])
	if is_starter:
		landmarks["dorf"] = lm
	landmarks[lm_key] = lm

	var c_info := cell_info if not cell_info.is_empty() else generator.get_macro_cell_info(vc.x, vc.z)
	var cell_key := "%d,%d" % [int(c_info.get("cell_x", 0)), int(c_info.get("cell_z", 0))]
	var s_tier := int(c_info.get("size_tier", 0))
	villages_by_cell[cell_key] = int(villages_by_cell.get(cell_key, 0)) + 1
	village_tier_counts[s_tier] = int(village_tier_counts.get(s_tier, 0)) + 1
	village_metadata[lm_key] = {
		"biome": biome_id,
		"size_tier": s_tier,
		"size_name": str(c_info.get("size_name", "Klein")),
		"max_villages": int(c_info.get("max_villages", 1)),
		"cell_key": cell_key,
	}

	# Automatische Fischerhuette, wenn ein Bach, See oder Meer in der Naehe ist!
	var water_spot := _find_nearby_water_bank(generator, vc.x, vc.z, 76.0)
	if bool(water_spot.get("found", false)):
		_build_fisherman_hut(v_root, generator, water_spot["land_pos"], water_spot["yaw_deg"], style)
	return lm_key


func _place_extra_villages_in_cell(generator: TerrainGenerator, cell: Dictionary, already_placed: int, max_v: int) -> int:
	var bid := int(cell["biome"])
	var cell_x := int(cell["cell_x"])
	var cell_z := int(cell["cell_z"])
	var center_wx := float(cell["center_wx"])
	var center_wz := float(cell["center_wz"])
	var min_sep := maxf(400.0, float(cell["min_village_sep_m"]))
	var placed := already_placed
	if placed >= max_v:
		return placed

	var base_h := WorldSeed.hash_2d(cell_x, cell_z, generator.world_seed.master_hash ^ 0x56494C4C)
	var base_ang := float(posmod(base_h, 360)) * (PI / 180.0)
	if already_placed > 0 and village_centers.size() > 0:
		var last_v := village_centers[village_centers.size() - 1]
		base_ang = atan2(last_v.y - center_wz, last_v.x - center_wx)

	var radii: Array = [0.0, 120.0] if max_v == 1 else ([380.0, 560.0, 740.0] if max_v == 2 else [520.0, 680.0, 840.0])
	var sector_count := maxi(1, max_v)
	var candidates: Array[Vector2] = []
	for s_idx in sector_count:
		var s_ang := base_ang + (TAU / float(sector_count)) * float(s_idx + (1 if already_placed > 0 else 0))
		for r_item in radii:
			var r_val: float = float(r_item)
			candidates.append(Vector2(center_wx + cos(s_ang) * r_val, center_wz + sin(s_ang) * r_val))
	# Extra Zwischenwinkel als Fallback bei Kuesten-/Wasserzellen
	for k in 16:
		var f_ang := base_ang + (TAU / 16.0) * float(k)
		for r_item in [240.0, 460.0, 680.0, 900.0]:
			var r_val: float = float(r_item)
			candidates.append(Vector2(center_wx + cos(f_ang) * r_val, center_wz + sin(f_ang) * r_val))

	for pt in candidates:
		if placed >= max_v:
			break
		if not _is_far_from_villages(pt.x, pt.y, min_sep):
			continue
		var mc := generator.get_macro_cell_info(pt.x, pt.y)
		if int(mc["cell_x"]) != cell_x or int(mc["cell_z"]) != cell_z:
			continue
		var col := generator.get_column_info(int(floor(pt.x)), int(floor(pt.y)))
		if int(col["biome"]) != bid:
			continue
		var sy := float(col["surface_y"])
		if sy < float(TerrainGenerator.SEA_LEVEL) + 1.5:
			continue
		_build_village_at(generator, bid, Vector3(pt.x, sy, pt.y), false, placed + 1, cell)
		placed += 1
	return placed


func _place_all_biome_villages(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	# 1) Startdorf in der zufaelligen Startzelle (0, 0) — kein Hardcode BIOME_PLAINS mehr!
	var start_cell := generator.get_macro_cell_by_grid(0, 0)
	var start_bid := int(start_cell["biome"])
	var start_max_v := int(start_cell["max_villages"])
	var starter_site := _find_flat_spot(generator, spawn_pos, 50.0, 340.0, 18.0, 30.0, 28.0, 0.0, start_bid)
	var starter_pos: Vector3 = starter_site["pos"]
	if not bool(starter_site.get("valid", false)):
		starter_site = _find_flat_spot(generator, spawn_pos, 50.0, 340.0, 18.0, 30.0, 28.0)
		starter_pos = starter_site["pos"]
	_build_village_at(generator, start_bid, starter_pos, true, 1, start_cell)
	if start_max_v > 1:
		_place_extra_villages_in_cell(generator, start_cell, 1, start_max_v)

	# 2) Makro-Gitter [-5..5] x [-5..5] nach naechster Zelle je weiterem Oberflaechen-Biom durchsuchen
	var allowed_biomes := VillageBiomeStyles.get_all_village_biomes()
	var best_cell_for_biome: Dictionary = {}
	var best_dist_for_biome: Dictionary = {}
	for cz in range(-5, 6):
		for cx in range(-5, 6):
			if cx == 0 and cz == 0:
				continue
			var cell := generator.get_macro_cell_by_grid(cx, cz)
			var bid := int(cell["biome"])
			if bid == start_bid or bid == TerrainGenerator.BIOME_OCEAN or not (bid in allowed_biomes):
				continue
			var dist := Vector2(float(cell["center_wx"]) - spawn_pos.x, float(cell["center_wz"]) - spawn_pos.z).length()
			if not best_dist_for_biome.has(bid) or dist < float(best_dist_for_biome[bid]):
				best_dist_for_biome[bid] = dist
				best_cell_for_biome[bid] = cell

	for bid in allowed_biomes:
		if not best_cell_for_biome.has(bid):
			continue
		var cell: Dictionary = best_cell_for_biome[bid]
		var max_v := int(cell["max_villages"])
		_place_extra_villages_in_cell(generator, cell, 0, max_v)


func _find_nearby_water_bank(generator: TerrainGenerator, cx: float, cz: float, max_r: float) -> Dictionary:
	var r := 22.0
	while r <= max_r:
		for i in 16:
			var ang := float(i) * (TAU / 16.0)
			var wx := cx + cos(ang) * r
			var wz := cz + sin(ang) * r
			var sy := float(generator.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y"])
			if sy < float(TerrainGenerator.SEA_LEVEL) - 0.5:
				# Gehe einen Schritt Richtung Land, um trockenes Ufer fuer die Fischerhuette zu finden
				var lx := cx + cos(ang) * (r - 6.0)
				var lz := cz + sin(ang) * (r - 6.0)
				var lsy := float(generator.get_column_info(int(floor(lx)), int(floor(lz)))["surface_y"])
				if lsy >= float(TerrainGenerator.SEA_LEVEL) + 0.5:
					var yaw := rad_to_deg(atan2(wx - lx, wz - lz))
					return {"found": true, "water_pos": Vector3(wx, float(TerrainGenerator.SEA_LEVEL), wz), "land_pos": Vector3(lx, lsy, lz), "yaw_deg": yaw}
		r += 8.0
	return {"found": false}


func _build_fisherman_hut(parent: Node3D, generator: TerrainGenerator, land_pos: Vector3, yaw_deg: float, style: Dictionary) -> Node3D:
	var hut := Node3D.new()
	hut.name = "Fischerhuette"
	var base_y := float(generator.get_column_info(int(floor(land_pos.x)), int(floor(land_pos.z)))["surface_y"]) - 0.08
	hut.position = Vector3(land_pos.x, base_y, land_pos.z)
	hut.rotation_degrees.y = yaw_deg

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = style.get("hut_wood", Color(0.38, 0.27, 0.17))
	wood_mat.roughness = 0.92
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = style.get("hut_roof", Color(0.18, 0.30, 0.40))
	roof_mat.roughness = 0.85
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = style.get("foundation_color", Color(0.30, 0.29, 0.27))
	stone_mat.roughness = 0.96

	# Sockel / Stegfundament
	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(4.8, 3.2, 5.6)
	plinth.mesh = pm
	plinth.material_override = stone_mat
	plinth.position = Vector3(0.0, -1.5, 0.0)
	_add_box_collider(plinth, pm.size)
	hut.add_child(plinth)

	# Holzhuette
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.2, 2.7, 3.8)
	body.mesh = bm
	body.material_override = wood_mat
	body.position = Vector3(0.0, 1.35, -0.5)
	_add_box_collider(body, bm.size)
	hut.add_child(body)

	# Satteldach
	var roof := MeshInstance3D.new()
	var rm := PrismMesh.new()
	rm.size = Vector3(4.8, 1.65, 4.4)
	roof.mesh = rm
	roof.material_override = roof_mat
	roof.position = Vector3(0.0, 3.45, -0.5)
	hut.add_child(roof)

	# Tuerrahmen & Laterne Richtung Wasser (+Z)
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(1.05, 1.95, 0.14)
	door.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.20, 0.14, 0.09)
	door.material_override = dmat
	door.position = Vector3(0.0, 0.98, 1.42)
	hut.add_child(door)

	var lantern := OmniLight3D.new()
	lantern.position = Vector3(0.95, 2.05, 1.75)
	lantern.light_color = style.get("light_color", Color(1.0, 0.78, 0.42))
	lantern.light_energy = 2.0
	lantern.omni_range = 8.5
	lantern.shadow_enabled = false
	lantern.distance_fade_enabled = true
	lantern.distance_fade_begin = 38.0
	lantern.distance_fade_length = 12.0
	hut.add_child(lantern)

	# Kisten auf der Veranda
	for cx_o in [-1.35, 1.35]:
		var crate := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.65, 0.55, 0.65)
		crate.mesh = cm
		crate.material_override = wood_mat
		crate.position = Vector3(cx_o, 0.35, 2.05)
		hut.add_child(crate)

	parent.add_child(hut)
	StructureCatalog.register_clear_zone(land_pos.x, land_pos.z, 5.5)
	fisher_hut_count += 1
	return hut


func _place_ocean_harbor(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	# Suche echten Kuestenpunkt am Meer-Biom (oder Naturstrand direkt am Wasser)
	var ocean_res := generator.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_OCEAN, 12000)
	var target_origin := spawn_pos
	if bool(ocean_res.get("found", false)):
		target_origin = ocean_res["pos"]

	# Finde trockene Uferkante mit offenem Wasser direkt davor
	var coast := _find_coastal_pier_site(generator, target_origin)
	if not bool(coast.get("found", false)):
		# Fallback: suche naechstes Wasser vom Spawn
		coast = _find_nearby_water_bank(generator, spawn_pos.x, spawn_pos.z, 320.0)
	if not bool(coast.get("found", false)):
		return

	var land_p: Vector3 = coast["land_pos"]
	var water_dir: Vector3 = coast.get("water_dir", Vector3(0, 0, 1))
	water_dir.y = 0.0
	if water_dir.length() < 0.01:
		water_dir = Vector3(0, 0, 1)
	water_dir = water_dir.normalized()
	var yaw_deg := rad_to_deg(atan2(water_dir.x, water_dir.z))

	var harbor_root := Node3D.new()
	harbor_root.name = "Ocean_Harbor"
	add_child(harbor_root)
	_register_cullable(harbor_root, land_p.x, land_p.z, 440.0)

	var style := VillageBiomeStyles.get_style(TerrainGenerator.BIOME_OCEAN)
	_build_fisherman_hut(harbor_root, generator, land_p, yaw_deg, style)

	# Holzsteg hinaus aufs offene Meer (16 m lang, Pfaehle bis Meeresgrund!)
	var pier_y := float(TerrainGenerator.SEA_LEVEL) + 0.72
	var pier_start := land_p + water_dir * 2.8
	pier_start.y = pier_y
	var pier_len := 16.0
	var pier_mid := pier_start + water_dir * (pier_len * 0.5)

	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color(0.38, 0.28, 0.19)
	deck_mat.roughness = 0.92
	var pile_mat := StandardMaterial3D.new()
	pile_mat.albedo_color = Color(0.24, 0.18, 0.12)
	pile_mat.roughness = 0.96

	var pier_node := Node3D.new()
	pier_node.name = "Holzsteg"
	pier_node.position = Vector3(pier_mid.x, pier_y, pier_mid.z)
	pier_node.rotation_degrees.y = yaw_deg
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(2.8, 0.22, pier_len)
	deck.mesh = dm
	deck.material_override = deck_mat
	_add_box_collider(deck, dm.size)
	pier_node.add_child(deck)

	for pz in [-6.5, -2.5, 1.5, 5.5, 7.6]:
		for px in [-1.15, 1.15]:
			var pile := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.14
			pm.bottom_radius = 0.17
			pm.height = 10.5
			pile.mesh = pm
			pile.material_override = pile_mat
			pile.position = Vector3(px, -4.6, pz)
			pier_node.add_child(pile)

	var pier_light := OmniLight3D.new()
	pier_light.position = Vector3(0.0, 2.3, pier_len * 0.5 - 0.8)
	pier_light.light_color = Color(1.0, 0.78, 0.42)
	pier_light.light_energy = 2.2
	pier_light.omni_range = 10.0
	pier_light.shadow_enabled = false
	pier_light.distance_fade_enabled = true
	pier_light.distance_fade_begin = 38.0
	pier_light.distance_fade_length = 12.0
	pier_node.add_child(pier_light)

	harbor_root.add_child(pier_node)

	# Benutzbares Fischerboot direkt neben dem Stegende
	var side_vec := Vector3(-water_dir.z, 0.0, water_dir.x)
	var boat_pos := pier_start + water_dir * (pier_len - 1.5) + side_vec * 2.55
	boat_pos.y = float(TerrainGenerator.SEA_LEVEL) + 0.14
	var boat := FishingBoat.new()
	boat.name = "Fischerboot_1"
	boat.position = boat_pos
	boat.rotation_degrees.y = yaw_deg
	var exit_p := pier_start + water_dir * (pier_len - 2.0)
	exit_p.y = pier_y + 1.2
	boat.set_pier_exit_pos(exit_p)
	harbor_root.add_child(boat)
	boats.append(boat)

	var lm := pier_start + water_dir * (pier_len - 3.0)
	lm.y = pier_y + 1.6
	landmarks["hafen"] = lm
	landmarks["steg"] = lm
	landmarks["boot"] = lm


func _find_coastal_pier_site(generator: TerrainGenerator, origin: Vector3) -> Dictionary:
	for step_r_v in [0.0, 48.0, 96.0, 160.0, 240.0, 340.0, 460.0, 620.0]:
		var step_r: float = float(step_r_v)
		var count: int = 1 if step_r == 0.0 else 24
		for i in count:
			var ang: float = float(i) * (TAU / float(count))
			var wx: float = origin.x + cos(ang) * step_r
			var wz: float = origin.z + sin(ang) * step_r
			var sy: float = float(generator.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y"])
			if sy < float(TerrainGenerator.SEA_LEVEL) + 0.4 or sy > float(TerrainGenerator.SEA_LEVEL) + 6.5:
				continue
			# Pruefe 4 Richtungen auf tiefes offenes Wasser (mind. 12 m hinaus)
			for d_v in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
				var d: Vector3 = d_v
				var p1: Vector3 = Vector3(wx, 0.0, wz) + d * 6.0
				var p2: Vector3 = Vector3(wx, 0.0, wz) + d * 18.0
				var y1: float = float(generator.get_column_info(int(floor(p1.x)), int(floor(p1.z)))["surface_y"])
				var y2: float = float(generator.get_column_info(int(floor(p2.x)), int(floor(p2.z)))["surface_y"])
				if y1 < float(TerrainGenerator.SEA_LEVEL) - 1.0 and y2 < float(TerrainGenerator.SEA_LEVEL) - 2.0:
					return {"found": true, "land_pos": Vector3(wx, sy, wz), "water_dir": d}
	return {"found": false}


func _place_mine_in_rock(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	# Minen NUR in Fels-Eingaengen / Steilhaengen!
	var best_pos := Vector3.ZERO
	var best_score := -9999.0
	var best_yaw := 0.0
	var found_rock := false

	var r := 96.0
	while r <= 680.0:
		for i in 24:
			var ang := float(i) * (TAU / 24.0)
			var wx := spawn_pos.x + cos(ang) * r
			var wz := spawn_pos.z + sin(ang) * r
			if not _is_far_from_villages(wx, wz, 65.0):
				continue
			var col := generator.get_column_info(int(floor(wx)), int(floor(wz)))
			var sy := float(col["surface_y"])
			var bid := int(col["biome"])
			var is_rocky := (
				bool(col.get("is_mountain", false))
				or bid == TerrainGenerator.BIOME_MOUNTAIN
				or bid == TerrainGenerator.BIOME_SAND_MOUNTAIN
				or bid == TerrainGenerator.BIOME_GIGANT
				or sy >= float(TerrainGenerator.SEA_LEVEL) + 18.0
			)
			if not is_rocky or sy < float(TerrainGenerator.SEA_LEVEL) + 8.0:
				continue
			# Suche abfallende Flanke -> Portal schaut aus dem Fels hinaus ins Tal
			var h_n := float(generator.get_column_info(int(floor(wx)), int(floor(wz - 6.0)))["surface_y"])
			var h_s := float(generator.get_column_info(int(floor(wx)), int(floor(wz + 6.0)))["surface_y"])
			var h_e := float(generator.get_column_info(int(floor(wx + 6.0)), int(floor(wz)))["surface_y"])
			var h_w := float(generator.get_column_info(int(floor(wx - 6.0)), int(floor(wz)))["surface_y"])
			var max_h := maxf(maxf(h_n, h_s), maxf(h_e, h_w))
			var min_h := minf(minf(h_n, h_s), minf(h_e, h_w))
			var diff := max_h - min_h
			if diff >= 2.0:
				var score := sy + diff * 2.0
				if score > best_score:
					best_score = score
					best_pos = Vector3(wx, sy, wz)
					# Portal oeffnet zur niedrigsten Seite (weg von der Felswand)
					if min_h == h_s: best_yaw = 0.0
					elif min_h == h_n: best_yaw = 180.0
					elif min_h == h_e: best_yaw = 90.0
					else: best_yaw = -90.0
					found_rock = true
		r += 32.0

	if not found_rock:
		var fb := _find_flat_spot(generator, spawn_pos, 120.0, 420.0, 24.0, 12.0, 16.0, 65.0)
		best_pos = fb["pos"]
		best_yaw = 0.0
	_mine_is_rock_face = found_rock

	var m_root := Node3D.new()
	m_root.name = "Mine_Entrance"
	m_root.position = Vector3(best_pos.x, best_pos.y - 0.15, best_pos.z)
	m_root.rotation_degrees.y = best_yaw
	add_child(m_root)
	_register_cullable(m_root, best_pos.x, best_pos.z, 440.0)

	var found_mat := StandardMaterial3D.new()
	found_mat.albedo_color = Color(0.28, 0.27, 0.26)
	found_mat.roughness = 0.96
	StructureCatalog.register_clear_zone(best_pos.x, best_pos.z, 12.0)

	# Ebenes Fels-/Schotter-Gleisbett + Felsen-Einbettung direkt hinter dem Portal
	_add_foundation_plinth(m_root, 1.0, -0.06, 5.2, 9.2, 15.0, 6.0, 0.0, found_mat, "Gleisbett_Mine")
	_place_grounded_building(m_root, "schacht_eingang", 0.0, 0.0, 0.0, 0.0, 0.0, null)
	# 3 gerade Schienen (je 2.0 m) entlang +Z
	for i in 3:
		_place_grounded_building(m_root, "schiene_gerade", 0.0, 3.2 + float(i) * 2.0, 0.0, 0.0, 0.0, null)
	# 90°-Kurve sauber tangential ausgerichtet (-90° Drehung -> biegt von +Z nach +X)
	_place_grounded_building(m_root, "schiene_kurve_90", 1.15, 9.15, 90.0, 0.0, 0.0, null)
	# Prellbock exakt am Ende des Bogens
	_place_grounded_building(m_root, "schiene_prellbock", 3.15, 10.30, 90.0, 0.0, 0.0, null)

	var lm_local := Vector3(0.0, 1.8, 8.5)
	landmarks["mine"] = m_root.to_global(lm_local)


func _place_abandoned_fels_bunker(generator: TerrainGenerator) -> void:
	var slot := generator.get_abandoned_bunker_slot()
	if slot == Vector3.ZERO:
		return
	var bx := slot.x
	var by := slot.y
	var bz := slot.z
	_abandoned_bunker_rooms = ["Eingang", "Lager", "Schlafbereich", "Technik"]

	var ab_root := Node3D.new()
	ab_root.name = "Abandoned_Fels_Bunker"
	ab_root.position = Vector3(bx, by, bz)
	add_child(ab_root)
	_register_cullable(ab_root, bx, bz, 360.0)

	var rusty_m := StandardMaterial3D.new()
	rusty_m.albedo_color = Color(0.28, 0.25, 0.23)
	rusty_m.roughness = 0.96
	var cot_m := StandardMaterial3D.new()
	cot_m.albedo_color = Color(0.36, 0.30, 0.24)
	cot_m.roughness = 0.92

	# Boden & Decke ueber alle 4 verbundenen Raeume (Eingang, Lager, Schlafbereich, Technik)
	_add_bunker_box(ab_root, "AB_Boden", Vector3(15.6, 0.4, 16.8), Vector3(0.0, -0.2, -3.5), _bunker_floor_mat)
	_add_bunker_box(ab_root, "AB_Decke", Vector3(15.6, 0.4, 16.8), Vector3(0.0, 3.8, -3.5), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_L", Vector3(0.4, 4.0, 16.8), Vector3(-7.6, 1.8, -3.5), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_R", Vector3(0.4, 4.0, 16.8), Vector3(7.6, 1.8, -3.5), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_V", Vector3(15.6, 4.0, 0.4), Vector3(0.0, 1.8, 4.8), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_H", Vector3(15.6, 4.0, 0.4), Vector3(0.0, 1.8, -11.8), rusty_m)
	# Offene Trennwaende mit breitem Durchgang zwischen den 4 Bereichen
	_add_bunker_box(ab_root, "AB_Div_Mid_L", Vector3(5.6, 4.0, 0.35), Vector3(-4.8, 1.8, -3.5), rusty_m)
	_add_bunker_box(ab_root, "AB_Div_Mid_R", Vector3(5.6, 4.0, 0.35), Vector3(4.8, 1.8, -3.5), rusty_m)
	# Einrichtung: Lager (links vorne), Schlafbereich (links hinten), Technik (rechts hinten)
	_add_bunker_box(ab_root, "Lager_Regal", Vector3(1.0, 2.2, 3.8), Vector3(-6.2, 1.1, 0.6), _bunker_metal_mat)
	_add_bunker_box(ab_root, "Lager_Kiste", Vector3(1.0, 0.9, 1.0), Vector3(-4.5, 0.45, 2.2), cot_m)
	_add_bunker_box(ab_root, "Schlaf_Bett_1", Vector3(2.2, 0.6, 1.0), Vector3(-5.6, 0.3, -7.2), cot_m)
	_add_bunker_box(ab_root, "Schlaf_Bett_2", Vector3(2.2, 0.6, 1.0), Vector3(-5.6, 0.3, -9.4), cot_m)
	_add_bunker_box(ab_root, "Technik_Konsole", Vector3(3.2, 1.1, 1.2), Vector3(4.8, 0.55, -9.5), _bunker_metal_mat)
	# Schwache alte Notlampen
	_add_bunker_light(ab_root, Vector3(0.0, 3.1, 1.5), Color(0.95, 0.80, 0.54), 2.2, 11.0)
	_add_bunker_light(ab_root, Vector3(-4.6, 3.0, -8.2), Color(0.92, 0.72, 0.48), 1.8, 10.0)
	_add_bunker_light(ab_root, Vector3(4.6, 3.0, -8.2), Color(0.76, 0.86, 0.92), 1.8, 10.0)
	landmarks["bunker_verlassen"] = Vector3(bx, by + 1.2, bz + 2.6)


func _place_underground_bunker(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	# Aktiver geschuetzter Tiefenfels-Bunker (exakt in vorgekerbter Kammer von TerrainGenerator!)
	var slot := generator.get_active_bunker_slot()
	var bx := slot.x if slot != Vector3.ZERO else spawn_pos.x - 120.0
	var bz := slot.z if slot != Vector3.ZERO else spawn_pos.z - 110.0
	var surf_y := float(generator.get_column_info(int(floor(bx)), int(floor(bz)))["surface_y"])
	var by := slot.y if slot != Vector3.ZERO else clampf(surf_y - 46.0, 17.0, 20.5)
	_bunker_layer_id = UndergroundLayerSystem.get_layer_id_at(by, surf_y)
	var purposes := ["Forschung", "Lager", "Kommando", "Zuflucht"]
	_active_bunker_purpose = str(purposes[posmod(generator.world_seed.master_hash, purposes.size())])

	var vault_root := Node3D.new()
	vault_root.name = "Underground_Bunker"
	vault_root.position = Vector3(bx, by, bz)
	add_child(vault_root)
	_register_cullable(vault_root, bx, bz, 380.0)

	# 1) Vorraum (Z = +0.2 .. +4.6) mit Durchgang rechts in die Sicherheits-Nische (Stromschalter!)
	_add_bunker_box(vault_root, "Vorraum_Boden", Vector3(6.2, 0.4, 4.8), Vector3(0.0, -0.2, 2.5), _bunker_floor_mat)
	_add_bunker_box(vault_root, "Vorraum_Decke", Vector3(6.2, 0.4, 4.8), Vector3(0.0, 3.6, 2.5), _bunker_mat)
	_add_bunker_box(vault_root, "Vorraum_Wand_L", Vector3(0.4, 3.8, 4.8), Vector3(-2.9, 1.7, 2.5), _bunker_mat)
	_add_bunker_box(vault_root, "Vorraum_Rueck", Vector3(6.2, 3.8, 0.4), Vector3(0.0, 1.7, 4.9), _bunker_mat)

	# Sicherheits-Nebenraum rechts vom Vorraum (X = +3.0 .. +8.8, Z = +0.2 .. +4.8)
	_add_bunker_box(vault_root, "Sec_Boden", Vector3(6.0, 0.4, 4.8), Vector3(5.9, -0.2, 2.5), _bunker_floor_mat)
	_add_bunker_box(vault_root, "Sec_Decke", Vector3(6.0, 0.4, 4.8), Vector3(5.9, 3.6, 2.5), _bunker_mat)
	_add_bunker_box(vault_root, "Sec_Wand_R", Vector3(0.4, 3.8, 4.8), Vector3(8.7, 1.7, 2.5), _bunker_mat)
	_add_bunker_box(vault_root, "Sec_Wand_V", Vector3(6.0, 3.8, 0.4), Vector3(5.9, 1.7, 0.2), _bunker_mat)
	_add_bunker_box(vault_root, "Sec_Wand_H", Vector3(6.0, 3.8, 0.4), Vector3(5.9, 1.7, 4.9), _bunker_mat)
	# Interaktiver Strom-/Sicherheitsschalter (E entriegelt Bunker & loescht Alarm!)
	_add_bunker_box(vault_root, "Security_Panel", Vector3(0.8, 1.6, 0.6), Vector3(7.4, 0.8, 2.5), _bunker_metal_mat)
	var sw_mat := StandardMaterial3D.new()
	sw_mat.albedo_color = Color(0.98, 0.56, 0.14)
	sw_mat.emission_enabled = true
	sw_mat.emission = Color(1.0, 0.48, 0.10)
	sw_mat.emission_energy_multiplier = 2.6
	_add_bunker_box(vault_root, "Security_Lever", Vector3(0.45, 0.45, 0.22), Vector3(7.0, 1.15, 2.5), sw_mat, false)
	_active_bunker_switch_pos = Vector3(bx + 6.4, by + 1.1, bz + 2.5)

	# Stirnwand mit Durchgang (Z = 0.0) rund um den Tresorrahmen
	_add_bunker_box(vault_root, "Stirn_L", Vector3(2.0, 3.8, 0.5), Vector3(-2.05, 1.7, 0.0), _bunker_mat)
	_add_bunker_box(vault_root, "Stirn_R", Vector3(2.0, 3.8, 0.5), Vector3(2.05, 1.7, 0.0), _bunker_mat)
	_add_bunker_box(vault_root, "Stirn_Oben", Vector3(2.3, 1.25, 0.5), Vector3(0.0, 3.05, 0.0), _bunker_mat)

	# 2) Begehbarer Bunker-Innenraum hinter der Tresortuer (Z = -0.2 .. -10.8)
	_add_bunker_box(vault_root, "Innen_Boden", Vector3(9.4, 0.4, 11.0), Vector3(0.0, -0.2, -5.6), _bunker_floor_mat)
	_add_bunker_box(vault_root, "Innen_Decke", Vector3(9.4, 0.4, 11.0), Vector3(0.0, 3.8, -5.6), _bunker_mat)
	_add_bunker_box(vault_root, "Innen_Wand_L", Vector3(0.4, 4.0, 11.0), Vector3(-4.5, 1.8, -5.6), _bunker_mat)
	_add_bunker_box(vault_root, "Innen_Wand_R", Vector3(0.4, 4.0, 11.0), Vector3(4.5, 1.8, -5.6), _bunker_mat)
	_add_bunker_box(vault_root, "Innen_Rueckwand", Vector3(9.4, 4.0, 0.5), Vector3(0.0, 1.8, -11.0), _bunker_mat)

	# Einrichtung im Bunker-Innenraum: Schaltpult, Bildschirm, Regale, Kisten
	_add_bunker_box(vault_root, "Schaltpult", Vector3(3.2, 0.95, 1.1), Vector3(0.0, 0.48, -8.2), _bunker_metal_mat)
	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.18, 0.78, 1.0)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.12, 0.68, 1.0)
	screen_mat.emission_energy_multiplier = 2.4
	_add_bunker_box(vault_root, "Terminal_Screen", Vector3(2.1, 0.75, 0.08), Vector3(0.0, 1.45, -8.65), screen_mat, false)

	var crate_mat := StandardMaterial3D.new()
	crate_mat.albedo_color = Color(0.38, 0.34, 0.24)
	crate_mat.roughness = 0.88
	_add_bunker_box(vault_root, "Regal_Links", Vector3(0.8, 2.2, 3.6), Vector3(-3.8, 1.1, -5.0), _bunker_metal_mat)
	_add_bunker_box(vault_root, "Vorratskiste_1", Vector3(0.9, 0.8, 0.9), Vector3(3.5, 0.4, -3.5), crate_mat)
	_add_bunker_box(vault_root, "Vorratskiste_2", Vector3(0.9, 0.8, 0.9), Vector3(3.5, 0.4, -4.6), crate_mat)
	_add_bunker_box(vault_root, "Vorratskiste_3", Vector3(0.9, 0.8, 0.9), Vector3(3.5, 1.2, -4.05), crate_mat)
	_add_bunker_box(vault_root, "Werkbank_Rechts", Vector3(1.1, 0.9, 3.0), Vector3(3.6, 0.45, -7.8), _bunker_metal_mat)

	# Alarm-Warnleuchte ueber der verriegelten Stahl-Tresortuer
	_active_bunker_beacon_mat = StandardMaterial3D.new()
	_active_bunker_beacon_mat.albedo_color = Color(0.98, 0.56, 0.12)
	_active_bunker_beacon_mat.emission_enabled = true
	_active_bunker_beacon_mat.emission = Color(0.98, 0.56, 0.12)
	_active_bunker_beacon_mat.emission_energy_multiplier = 2.0
	_add_bunker_box(vault_root, "Alarm_Beacon", Vector3(0.55, 0.28, 0.26), Vector3(0.0, 3.05, 0.42), _active_bunker_beacon_mat, false)
	var b_pl := OmniLight3D.new()
	b_pl.position = Vector3(0.0, 2.9, 0.9)
	b_pl.light_color = Color(0.98, 0.56, 0.12)
	b_pl.light_energy = 2.6
	b_pl.omni_range = 10.0
	b_pl.shadow_enabled = false
	vault_root.add_child(b_pl)
	_active_bunker_beacon_light = b_pl

	# Beleuchtung (Vorraum + Sicherheitsnische + Innenraum)
	_add_bunker_light(vault_root, Vector3(0.0, 3.1, 2.5), Color(0.88, 0.94, 1.0), 2.4, 10.0)
	_add_bunker_light(vault_root, Vector3(5.9, 3.1, 2.5), Color(1.0, 0.72, 0.36), 2.0, 9.0)
	_add_bunker_light(vault_root, Vector3(0.0, 3.3, -4.0), Color(0.76, 0.90, 1.0), 2.8, 12.0)
	_add_bunker_light(vault_root, Vector3(0.0, 3.3, -8.5), Color(0.28, 0.82, 1.0), 2.4, 10.0)
	_add_bunker_light(vault_root, Vector3(-3.8, 2.6, -9.8), Color(1.0, 0.30, 0.16), 1.4, 6.0)

	# 3) Interaktive Eisen-Tresortuer (mit E-Taste oeffnen/schliessen!)
	var frame := StructureCatalog.instantiate_structure("tresor_tuer_rahmen", true)
	if frame != null:
		frame.position = Vector3(0.0, 0.0, 0.18)
		vault_root.add_child(frame)
		var door := StructureCatalog.instantiate_structure("tresor_tuer_blatt", true)
		if door != null:
			door.position = StructureCatalog.VAULT_HINGE_OFFSET
			door.rotation_degrees.y = 0.0 # Start geschlossen -> erst nach Entriegelung oeffenbar!
			frame.add_child(door)
			_vault_door_node = door
	_vault_door_world_pos = Vector3(bx, by + 1.2, bz + 0.18)

	landmarks["tresor"] = Vector3(bx, by + 1.2, bz + 3.4)
	landmarks["bunker_aktiv"] = Vector3(bx, by + 1.2, bz + 3.4)


func _add_bunker_box(parent: Node3D, node_name: String, sz: Vector3, pos: Vector3, mat: Material, with_col: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if with_col:
		_add_box_collider(mi, sz)
	parent.add_child(mi)
	return mi


func _add_bunker_light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var pl := OmniLight3D.new()
	pl.position = pos
	pl.light_color = col
	pl.light_energy = energy
	pl.omni_range = rng
	pl.shadow_enabled = false
	pl.distance_fade_enabled = true
	pl.distance_fade_begin = 38.0
	pl.distance_fade_length = 12.0
	parent.add_child(pl)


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
	_register_cullable(ig_root, ip.x, ip.z, 440.0)
	var style := VillageBiomeStyles.get_style(TerrainGenerator.BIOME_FROST_TUNDRA)
	var found_mat := StandardMaterial3D.new()
	found_mat.albedo_color = style.get("foundation_color", Color(0.42, 0.48, 0.55))
	found_mat.roughness = 0.96
	_place_grounded_building(ig_root, "iglu_begehbar", ip.x, ip.z, 0.0, base_y, 3.0, found_mat, style)
	landmarks["iglu"] = Vector3(ip.x, base_y + 1.8, ip.z + 6.5)
