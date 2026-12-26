class_name WorldStructures
extends Node3D

## Platziert deterministisch:
## 1) Optisch passende Doerfer in JEDEM Oberflaechen-Biom (mit festen Fundamenten & Aussparungszonen)
## 2) Fischerhuetten bei nahem Bach, See oder Meer
## 3) Holzsteg + benutzbares Fischerboot am Meer-Hafen (E-Taste zum Einsteigen/Fahren)
## 4) Minenschacht NUR in Fels-Eingaengen (inkl. sauber ausgerichteter 90°-Schienenkurve)
## 5) Unterirdischer Bunker NUR in den Hoehlen-Ebenen (Fels/Tiefenfels) mit E-Tresortuer & Innenraum

signal bunker_alarm_triggered(vault_pos: Vector3)

const PIER_MIN_DECK_Y := float(TerrainGenerator.SEA_LEVEL) + TideCycle.AMPLITUDE + 0.85

var landmarks: Dictionary = {} # "dorf" / "dorf_<biom>" / "dorf_<biom>_N" / "hafen" / "boot" / "mine" / "iglu" / "tresor" / "schachtkopf" / "bunkertuer_oben" -> Vector3
var village_centers: Array[Vector2] = []
var village_count: int = 0
var villages_by_cell: Dictionary = {} # "cx,cz" -> int
var village_tier_counts: Dictionary = {0: 0, 1: 0, 2: 0}
var village_metadata: Dictionary = {} # landmark_key -> {biome, size_tier, size_name, max_villages, cell_key}
var village_buildings_meta: Array[Dictionary] = []
var fisher_piers_meta: Array[Dictionary] = []
var building_doors: Array[BuildingDoor] = []
var fisher_hut_count: int = 0
var boats: Array[FishingBoat] = []
var _avoid_spawn_pos: Vector3 = Vector3.INF

var _vault_door_node: Node3D = null
var _vault_door_world_pos: Vector3 = Vector3.ZERO
var _vault_lock_collider: StaticBody3D = null
var _vault_lock_col_shape: CollisionShape3D = null
var _vault_is_open: bool = false
var _vault_angle_deg: float = 0.0
var _vault_target_angle_deg: float = 0.0
var _bunker_layer_id: String = "tiefenfels"
var _abandoned_bunker_rooms: Array[String] = []
var _abandoned_bunker_console_pos: Vector3 = Vector3.ZERO
var _abandoned_bunker_keycard_taken: bool = false
var _active_bunker_purpose: String = "Forschung"
var _active_bunker_locked: bool = true
var _active_bunker_alarm: bool = false
var _active_bunker_switch_pos: Vector3 = Vector3.ZERO
var _active_bunker_beacon_light: OmniLight3D = null
var _active_bunker_beacon_mat: StandardMaterial3D = null
var _security_camera_head: Node3D = null
var _security_camera_led_mat: StandardMaterial3D = null
var _cam_scan_accum: float = 0.0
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
	village_buildings_meta.clear()
	fisher_piers_meta.clear()
	building_doors.clear()
	boats.clear()
	_cullable_groups.clear()
	village_count = 0
	fisher_hut_count = 0
	_avoid_spawn_pos = spawn_pos
	_vault_door_node = null
	_vault_lock_collider = null
	_vault_lock_col_shape = null
	_vault_is_open = false
	_vault_angle_deg = 0.0
	_vault_target_angle_deg = 0.0
	_active_bunker_locked = true
	_active_bunker_alarm = false
	_active_bunker_beacon_light = null
	_active_bunker_beacon_mat = null
	_security_camera_head = null
	_security_camera_led_mat = null
	_cam_scan_accum = 0.0
	_abandoned_bunker_rooms.clear()
	_abandoned_bunker_console_pos = Vector3.ZERO
	_abandoned_bunker_keycard_taken = false
	_mine_is_rock_face = false
	StructureCatalog.clear_all_zones()
	if generator == null:
		return
	generator.clear_terrain_pads()

	_ensure_shared_mats()
	_place_all_biome_villages(generator, spawn_pos)
	_place_ocean_harbor(generator, spawn_pos)
	_place_mine_in_rock(generator, spawn_pos)
	_place_surface_cave_entries(generator)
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


static func _add_box_collider(mi: MeshInstance3D, sz: Vector3, is_struct: bool = true, label: String = "Dorfstruktur") -> void:
	var sb := StaticBody3D.new()
	if is_struct:
		sb.set_meta("village_structure", true)
		sb.set_meta("structure_label", label)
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


func get_abandoned_bunker_console_pos() -> Vector3:
	return _abandoned_bunker_console_pos


func try_loot_abandoned_bunker_keycard(inventory: PlayerInventory) -> Dictionary:
	if _abandoned_bunker_console_pos == Vector3.ZERO:
		return {"handled": false}
	if not _abandoned_bunker_keycard_taken:
		_abandoned_bunker_keycard_taken = true
		if inventory != null:
			inventory.add_item("bunker_keycard", 1)
		return {
			"handled": true,
			"looted": true,
			"message": "Log-Notiz & Bunker-Schlüsselkarte gefunden! Damit lässt sich der aktive Tiefenfels-Bunker ohne Alarm öffnen.",
		}
	return {
		"handled": true,
		"looted": false,
		"message": "Log-Notiz: „Tief unter dem Schachtkopf liegt der aktive %s-Bunker. Nebenraum-Schalter oder Schlüsselkarte nutzen!“" % _active_bunker_purpose,
	}


func toggle_vault_door() -> bool:
	_vault_is_open = not _vault_is_open
	_vault_target_angle_deg = -95.0 if _vault_is_open else 0.0
	if _vault_lock_col_shape != null and is_instance_valid(_vault_lock_col_shape):
		_vault_lock_col_shape.disabled = _vault_is_open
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
	if _security_camera_led_mat != null:
		_security_camera_led_mat.albedo_color = col
		_security_camera_led_mat.emission = col
		_security_camera_led_mat.emission_energy_multiplier = 3.2 if alarm else 1.8


func unlock_active_bunker() -> void:
	_active_bunker_locked = false
	_active_bunker_alarm = false
	_set_beacon_state(true, false)


func try_interact_underground_bunker(player_pos: Vector3, has_keycard: bool = false) -> Dictionary:
	if _active_bunker_switch_pos != Vector3.ZERO and player_pos.distance_to(_active_bunker_switch_pos) <= 3.6:
		if _active_bunker_locked:
			unlock_active_bunker()
			return {"handled": true, "message": "Sicherheitsschalter deaktiviert! Alarm aus — Tresortür des %s-Bunkers entriegelt." % _active_bunker_purpose}
		return {"handled": true, "message": "Sicherheitssystem ist bereits abgeschaltet (Bunker entriegelt)."}
	if _vault_door_world_pos != Vector3.ZERO and player_pos.distance_to(_vault_door_world_pos) <= 4.5:
		if _active_bunker_locked:
			if has_keycard:
				unlock_active_bunker()
				var opened_kc := toggle_vault_door()
				return {"handled": true, "opened": opened_kc, "used_keycard": true, "message": "Bunker-Schlüsselkarte akzeptiert — Sicherheitssystem abgeschaltet & Tresortür geöffnet!"}
			_active_bunker_alarm = true
			_set_beacon_state(false, true)
			bunker_alarm_triggered.emit(_vault_door_world_pos)
			return {"handled": true, "alarm": true, "message": "ALARM! Tresortür verschlossen — deaktiviere zuerst den Stromschalter im Nebenraum rechts oder nutze eine Schlüsselkarte!"}
		var opened := toggle_vault_door()
		return {"handled": true, "opened": opened, "message": "Tresortür wird %s." % ("geöffnet" if opened else "geschlossen")}
	return {"handled": false}


func find_nearest_building_door(world_pos: Vector3, max_dist: float = 3.6) -> BuildingDoor:
	var best: BuildingDoor = null
	var best_d := max_dist
	for d in building_doors:
		if d != null and is_instance_valid(d):
			var dist := d.get_interact_world_pos().distance_to(world_pos)
			if dist <= best_d:
				best_d = dist
				best = d
	return best


func try_interact_building_door(world_pos: Vector3, max_dist: float = 3.6) -> Dictionary:
	var door := find_nearest_building_door(world_pos, max_dist)
	if door == null:
		return {"handled": false}
	var opened := door.toggle()
	return {
		"handled": true,
		"opened": opened,
		"label": door.door_label,
		"message": "%s %s." % [door.door_label, "geöffnet" if opened else "geschlossen"],
	}


func step_animations(delta: float) -> void:
	if _vault_door_node != null:
		_vault_angle_deg = move_toward(_vault_angle_deg, _vault_target_angle_deg, 78.0 * delta)
		_vault_door_node.rotation_degrees.y = _vault_angle_deg
	if _security_camera_head != null and is_instance_valid(_security_camera_head):
		var speed_m := 3.2 if _active_bunker_alarm else 0.75
		_cam_scan_accum += delta * speed_m
		_security_camera_head.rotation_degrees.y = sin(_cam_scan_accum) * 34.0
	if _active_bunker_alarm and _active_bunker_beacon_light != null and is_instance_valid(_active_bunker_beacon_light):
		_alarm_blink_accum += delta * 6.0
		_active_bunker_beacon_light.light_energy = 1.2 + 2.8 * (0.5 + 0.5 * sin(_alarm_blink_accum))
		if _security_camera_led_mat != null:
			_security_camera_led_mat.emission_energy_multiplier = 1.4 + 3.2 * (0.5 + 0.5 * sin(_alarm_blink_accum * 1.6))
	for d in building_doors:
		if d != null and is_instance_valid(d):
			d.step_animation(delta)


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
	var sc := float(info.get("scale", 1.0))
	var sz: Vector3 = info.get("size", Vector3(6.0, 4.0, 6.0)) * sc
	var node := StructureCatalog.instantiate_structure(id, true, style)
	if node == null:
		return null
	node.position = Vector3(wx, base_y, wz)
	node.rotation_degrees.y = yaw_deg
	if not style.is_empty():
		VillageBiomeStyles.apply_tint_recursive(node, style)
	parent.add_child(node)
	var door_v: Variant = node.get_meta("building_door") if node.has_meta("building_door") else null
	if door_v is BuildingDoor:
		building_doors.append(door_v as BuildingDoor)
	if plinth_depth > 0.0 and plinth_mat != null:
		_add_foundation_plinth(parent, wx, base_y, wz, sz.x * 0.94, sz.z * 0.94, plinth_depth, yaw_deg, plinth_mat, "Fundament_" + id)
	StructureCatalog.register_clear_zone(wx, wz, maxf(sz.x, sz.z) * 0.65 + 1.8)
	return node


func _eval_oriented_footprint(generator: TerrainGenerator, wx: float, wz: float, half_x: float, half_z: float, yaw_deg: float, center_y: float = NAN) -> Dictionary:
	var yr := deg_to_rad(yaw_deg)
	var cy := cos(yr)
	var sy := sin(yr)
	var c_y := float(generator.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y_f"]) if is_nan(center_y) else center_y
	var min_y := c_y
	var max_y := c_y
	var sum_y := c_y
	for lz_s in [-1.0, 1.0]:
		var lz: float = lz_s * half_z
		for lx_s in [-1.0, 1.0]:
			var lx: float = lx_s * half_x
			var px := wx + lx * cy + lz * sy
			var pz := wz - lx * sy + lz * cy
			var h := float(generator.get_column_info(int(floor(px)), int(floor(pz)))["surface_y_f"])
			min_y = minf(min_y, h)
			max_y = maxf(max_y, h)
			sum_y += h
	return {
		"min_y": min_y,
		"max_y": max_y,
		"avg_y": sum_y * 0.2,
		"slope_diff": max_y - min_y,
	}


func _pick_best_apron_yaw(generator: TerrainGenerator, wx: float, wz: float, base_y: float, yaw_to_vc: float, sz_z: float) -> float:
	var chosen_yaw := yaw_to_vc
	var best_apron_diff := 999.0
	for y_off in [0.0, 90.0, -90.0, 180.0]:
		var try_yaw: float = yaw_to_vc + float(y_off)
		var tr := deg_to_rad(try_yaw)
		var ax := wx + sin(tr) * (sz_z * 0.5 + 3.2)
		var az := wz + cos(tr) * (sz_z * 0.5 + 3.2)
		var ah := float(generator.get_column_info(int(floor(ax)), int(floor(az)))["surface_y_f"])
		if ah < float(TerrainGenerator.SEA_LEVEL) + 1.0:
			continue
		var ad := absf(ah - base_y)
		if y_off == 0.0 and ad <= 1.1:
			return try_yaw
		if ad < best_apron_diff:
			best_apron_diff = ad
			chosen_yaw = try_yaw
	return chosen_yaw


func _find_flat_building_site(
	generator: TerrainGenerator,
	vc: Vector3,
	b_id: String,
	placed_sites: Array[Dictionary],
	biome_id: int,
	seed_salt: int
) -> Dictionary:
	var info := StructureCatalog.get_info(b_id)
	var sc := float(info.get("scale", 1.0))
	var sz: Vector3 = info.get("size", Vector3(6.0, 4.0, 6.0)) * sc
	var r_this := maxf(sz.x, sz.z) * 0.5
	var fp_hx := sz.x * 0.5 + 1.2
	var fp_hz := sz.z * 0.5 + 1.2
	var base_ang := float(posmod(WorldSeed.hash_2d(int(floor(vc.x)), int(floor(vc.z)), generator.world_seed.master_hash ^ seed_salt), 360)) * (PI / 180.0)
	var sea_min := float(TerrainGenerator.SEA_LEVEL) + 2.2

	var best := {
		"found": false,
		"wx": vc.x + cos(base_ang) * 20.0,
		"wz": vc.z + sin(base_ang) * 20.0,
		"base_y": vc.y,
		"yaw_deg": rad_to_deg(atan2(-cos(base_ang), -sin(base_ang))),
		"slope_diff": 999.0,
		"score": 999999.0,
		"r": r_this,
		"sz": sz,
	}

	for pass_idx in 3:
		var max_r := 56.0 if pass_idx == 0 else (88.0 if pass_idx == 1 else 156.0)
		var step_r := 8.0
		var max_slope := 1.10 if pass_idx == 0 else (1.90 if pass_idx == 1 else 4.20)
		var require_same_biome := (pass_idx == 0)
		var min_y_req := sea_min if pass_idx < 2 else (float(TerrainGenerator.SEA_LEVEL) + 1.1)
		var r := 12.0
		while r <= max_r:
			for i in 12:
				var ang := base_ang + float(i) * (TAU / 12.0)
				var wx := vc.x + cos(ang) * r
				var wz := vc.z + sin(ang) * r
				if _avoid_spawn_pos != Vector3.INF:
					var sp_d := Vector2(wx - _avoid_spawn_pos.x, wz - _avoid_spawn_pos.z).length()
					if sp_d < r_this + 8.0:
						continue
				var sep_ok := true
				for ps in placed_sites:
					var d_p := Vector2(wx - float(ps["wx"]), wz - float(ps["wz"])).length()
					if d_p < r_this + float(ps["r"]) + 11.0:
						sep_ok = false
						break
				if not sep_ok:
					continue
				var col := generator.get_column_info(int(floor(wx)), int(floor(wz)))
				var c_bid := int(col["biome"])
				var c_y := float(col["surface_y_f"])
				if c_bid == TerrainGenerator.BIOME_OCEAN or c_y < min_y_req:
					continue
				var same_biome := (c_bid == biome_id)
				if require_same_biome and not same_biome:
					continue
				var yaw_to_vc := rad_to_deg(atan2(vc.x - wx, vc.z - wz))
				var ev := _eval_oriented_footprint(generator, wx, wz, fp_hx, fp_hz, yaw_to_vc, c_y)
				var slope := float(ev["slope_diff"])
				if float(ev["min_y"]) < min_y_req or slope > max_slope:
					continue
				var ev_outer := _eval_oriented_footprint(generator, wx, wz, fp_hx + 2.5, fp_hz + 2.5, yaw_to_vc, c_y)
				var min_y := minf(float(ev["min_y"]), float(ev_outer["min_y"]))
				var outer_slope := float(ev_outer["slope_diff"])
				if min_y < min_y_req or outer_slope > max_slope + 1.4:
					continue
				var score := slope * 14.0 + outer_slope * 6.0 + absf(r - 24.0) * 0.25 + (0.0 if same_biome else 6.0)
				if score < float(best["score"]):
					var base_y := float(ev["avg_y"]) - 0.04
					best = {
						"found": true,
						"wx": wx,
						"wz": wz,
						"base_y": base_y,
						"yaw_deg": yaw_to_vc,
						"slope_diff": slope,
						"score": score,
						"r": r_this,
						"sz": sz,
					}
					if pass_idx == 0 and same_biome and slope <= 0.78 and r <= 42.0:
						best["yaw_deg"] = _pick_best_apron_yaw(generator, wx, wz, base_y, yaw_to_vc, sz.z)
						return best
					if pass_idx == 1 and slope <= 1.40:
						best["yaw_deg"] = _pick_best_apron_yaw(generator, wx, wz, base_y, yaw_to_vc, sz.z)
						return best
					if pass_idx == 2 and slope <= 2.4:
						best["yaw_deg"] = _pick_best_apron_yaw(generator, wx, wz, base_y, yaw_to_vc, sz.z)
						return best
			r += step_r
		if bool(best["found"]):
			best["yaw_deg"] = _pick_best_apron_yaw(generator, float(best["wx"]), float(best["wz"]), float(best["base_y"]), float(best["yaw_deg"]), sz.z)
			return best
	best["base_y"] = float(generator.get_column_info(int(floor(float(best["wx"]))), int(floor(float(best["wz"]))))["surface_y_f"]) - 0.04
	return best


func _build_village_well(parent: Node3D, generator: TerrainGenerator, wx: float, wz: float, style: Dictionary) -> float:
	var wy := float(generator.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y_f"]) - 0.04
	generator.register_terrain_pad(wx, wz, 2.2, 2.2, 0.0, wy, 4.0, 0.0, false)
	StructureCatalog.register_clear_zone(wx, wz, 5.5)

	var well := Node3D.new()
	well.name = "Dorfbrunnen"
	well.position = Vector3(wx, wy, wz)

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = style.get("foundation_color", Color(0.32, 0.31, 0.29))
	stone_mat.roughness = 0.96
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = style.get("hut_wood", Color(0.36, 0.25, 0.16))
	wood_mat.roughness = 0.92
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = style.get("hut_roof", Color(0.24, 0.29, 0.36))
	roof_mat.roughness = 0.86
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.14, 0.36, 0.48)
	water_mat.roughness = 0.18

	var rim := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.15
	cm.bottom_radius = 1.24
	cm.height = 0.95
	cm.radial_segments = 12
	rim.mesh = cm
	rim.material_override = stone_mat
	rim.position = Vector3(0.0, 0.42, 0.0)
	_add_box_collider(rim, Vector3(2.2, 0.95, 2.2), true, "Dorfbrunnen")
	well.add_child(rim)

	var water := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.86
	wm.bottom_radius = 0.86
	wm.height = 0.08
	wm.radial_segments = 12
	water.mesh = wm
	water.material_override = water_mat
	water.position = Vector3(0.0, 0.88, 0.0)
	well.add_child(water)

	for px in [-0.95, 0.95]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.16, 1.95, 0.16)
		post.mesh = pm
		post.material_override = wood_mat
		post.position = Vector3(px, 1.50, 0.0)
		well.add_child(post)

	var roof := MeshInstance3D.new()
	var rm := PrismMesh.new()
	rm.size = Vector3(2.65, 0.92, 2.05)
	roof.mesh = rm
	roof.material_override = roof_mat
	roof.position = Vector3(0.0, 2.86, 0.0)
	well.add_child(roof)

	var lantern := OmniLight3D.new()
	lantern.position = Vector3(0.0, 2.15, 0.0)
	lantern.light_color = style.get("light_color", Color(1.0, 0.78, 0.42))
	lantern.light_energy = 2.0
	lantern.omni_range = 11.0
	lantern.shadow_enabled = false
	lantern.distance_fade_enabled = true
	lantern.distance_fade_begin = 42.0
	lantern.distance_fade_length = 14.0
	well.add_child(lantern)

	parent.add_child(well)
	return wy


func _build_village_at(generator: TerrainGenerator, biome_id: int, vc: Vector3, is_starter: bool, village_idx_in_biome: int = 1, cell_info: Dictionary = {}) -> String:
	var style := VillageBiomeStyles.get_style(biome_id)
	var key := str(style.get("key", "wiesen"))
	var v_root := Node3D.new()
	v_root.name = "Village_Starter" if is_starter else ("Village_%s_%d" % [key.capitalize(), village_idx_in_biome])
	add_child(v_root)
	_register_cullable(v_root, vc.x, vc.z, 460.0)

	# Natuerlicher Dorfbrunnen auf gewachsenem Boden statt Kasten-Podest!
	var well_y := _build_village_well(v_root, generator, vc.x, vc.z, style)

	var lm_key := ("dorf_" + key) if village_idx_in_biome <= 1 else ("dorf_%s_%d" % [key, village_idx_in_biome])
	var building_ids: Array[String] = []
	if biome_id == TerrainGenerator.BIOME_FROST_TUNDRA and not is_starter:
		building_ids = ["iglu_begehbar", "iglu_begehbar", "haus_marktstand", "haus_zauberer"]
	else:
		building_ids = ["haus_kirche_zwei_boegen", "haus_marktstand", "haus_schmied", "haus_bauer", "haus_zauberer"]

	var placed_sites: Array[Dictionary] = [{"wx": vc.x, "wz": vc.z, "r": 2.4}]
	var salt := 0x101
	for b_id in building_ids:
		var site := _find_flat_building_site(generator, vc, b_id, placed_sites, biome_id, salt)
		salt += 0x137
		var wx := float(site["wx"])
		var wz := float(site["wz"])
		var base_y := float(site["base_y"])
		var yaw_deg := float(site["yaw_deg"])
		var sz: Vector3 = site.get("sz", Vector3(6.0, 4.0, 6.0))
		var r_this := float(site.get("r", maxf(sz.x, sz.z) * 0.5))

		# Sanfte Gelaende-Anpassung (Pad) ohne Podest oder Kasten!
		generator.register_terrain_pad(wx, wz, sz.x * 0.5 + 1.5, sz.z * 0.5 + 1.5, yaw_deg, base_y, 8.0, 2.8, false)
		var b_node := _place_grounded_building(v_root, b_id, wx, wz, yaw_deg, base_y, 0.0, null, style)
		placed_sites.append({"wx": wx, "wz": wz, "r": r_this})
		var has_door := (b_node != null and b_node.has_meta("building_door") and b_node.get_meta("building_door") is BuildingDoor)
		village_buildings_meta.append({
			"village_key": lm_key,
			"id": b_id,
			"pos": Vector3(wx, base_y, wz),
			"yaw_deg": yaw_deg,
			"slope_diff": float(site.get("slope_diff", 0.0)),
			"has_door": has_door,
		})

	village_centers.append(Vector2(vc.x, vc.z))
	village_count += 1
	var lm := Vector3(vc.x, well_y + 1.8, vc.z + 5.0)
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

	# Automatische Fischerhuette + Steg, wenn ein echtes Gewaesser in der Naehe ist!
	var water_spot := _find_waterfront_pier_site(generator, vc.x, vc.z, 24.0, 104.0, 12.0, 14.0)
	if bool(water_spot.get("found", false)):
		_build_fisherman_hut_and_pier(v_root, generator, water_spot["land_pos"], water_spot["water_dir"], style, 12.0, false)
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

	var scored_cands: Array[Dictionary] = []
	for pt in candidates:
		if not _is_far_from_villages(pt.x, pt.y, min_sep):
			continue
		var mc := generator.get_macro_cell_info(pt.x, pt.y)
		if int(mc["cell_x"]) != cell_x or int(mc["cell_z"]) != cell_z:
			continue
		var col := generator.get_column_info(int(floor(pt.x)), int(floor(pt.y)))
		if int(col["biome"]) != bid:
			continue
		var sy := float(col["surface_y"])
		if sy < float(TerrainGenerator.SEA_LEVEL) + 2.2:
			continue
		var min_y24 := sy
		var max_y24 := sy
		var card_offs: Array[Vector2] = [
			Vector2(-12.0, 0.0),
			Vector2(12.0, 0.0),
			Vector2(0.0, -12.0),
			Vector2(0.0, 12.0),
		]
		for off_v in card_offs:
			var hs := float(generator.get_column_info(int(floor(pt.x + off_v.x)), int(floor(pt.y + off_v.y)))["surface_y_f"])
			min_y24 = minf(min_y24, hs)
			max_y24 = maxf(max_y24, hs)
		var flat_span := max_y24 - min_y24
		if min_y24 < float(TerrainGenerator.SEA_LEVEL) + 1.2:
			flat_span += 12.0
		scored_cands.append({"pt": pt, "sy": sy, "span": flat_span})
	scored_cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["span"]) < float(b["span"])
	)
	for cand in scored_cands:
		if placed >= max_v:
			break
		var pt: Vector2 = cand["pt"]
		if not _is_far_from_villages(pt.x, pt.y, min_sep):
			continue
		_build_village_at(generator, bid, Vector3(pt.x, float(cand["sy"]), pt.y), false, placed + 1, cell)
		placed += 1
	return placed


func _place_all_biome_villages(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	# 1) Startdorf in der zufaelligen Startzelle (0, 0) — kein Hardcode BIOME_PLAINS mehr!
	var start_cell := generator.get_macro_cell_by_grid(0, 0)
	var start_bid := int(start_cell["biome"])
	var start_max_v := int(start_cell["max_villages"])
	var starter_site := _find_flat_spot(generator, spawn_pos, 56.0, 340.0, 18.0, 14.0, 14.0, 0.0, start_bid)
	var starter_pos: Vector3 = starter_site["pos"]
	if not bool(starter_site.get("valid", false)):
		starter_site = _find_flat_spot(generator, spawn_pos, 56.0, 340.0, 18.0, 14.0, 14.0)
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


func _find_waterfront_pier_site(
	generator: TerrainGenerator,
	origin_x: float,
	origin_z: float,
	min_r: float,
	max_r: float,
	pier_len: float = 14.0,
	step_r: float = 10.0
) -> Dictionary:
	var best := {"found": false, "score": 999999.0}
	var sea := float(TerrainGenerator.SEA_LEVEL)
	var max_d := 3.4 + pier_len
	var r := min_r
	while r <= max_r:
		var ang_cnt := 1 if r <= 0.01 else 12
		for i in ang_cnt:
			var ang := float(i) * (TAU / float(ang_cnt))
			var wx := origin_x + cos(ang) * r
			var wz := origin_z + sin(ang) * r
			var lsy := float(generator.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y_f"])
			if lsy < PIER_MIN_DECK_Y - 0.65 or lsy > sea + 4.8:
				continue
			for h_idx in 8:
				var h_ang := float(h_idx) * (TAU / 8.0)
				var wd := Vector3(cos(h_ang), 0.0, sin(h_ang))
				# Schneller Vorab-Check: Spitze muss tief unter Wasser sein (verwirft ~98 % Binnenland sofort!)
				var tip_p := Vector3(wx, 0.0, wz) + wd * max_d
				var tip_y := float(generator.get_column_info(int(floor(tip_p.x)), int(floor(tip_p.z)))["surface_y_f"])
				if tip_y > sea - 1.4:
					continue
				var side := Vector3(-wd.z, 0.0, wd.x)
				var pier_y := maxf(PIER_MIN_DECK_Y, lsy + 0.08)

				# 1) Huetten-Grundflaeche: Mitte/Rueckseite trocken ueber Wasser, vordere Uferkante auf trockenem Strand
				var hut_ok := true
				var h_min := 9999.0
				var h_max := -9999.0
				for fwd_off in [-2.6, 0.0, 2.0]:
					var min_req_y := (sea + 0.35) if float(fwd_off) > 0.5 else (sea + 1.0)
					for lat_off in [-2.3, 0.0, 2.3]:
						var hp := Vector3(wx, 0.0, wz) + wd * float(fwd_off) + side * float(lat_off)
						var h_y := float(generator.get_column_info(int(floor(hp.x)), int(floor(hp.z)))["surface_y_f"])
						if h_y < min_req_y:
							hut_ok = false
							break
						h_min = minf(h_min, h_y)
						h_max = maxf(h_max, h_y)
					if not hut_ok:
						break
				if not hut_ok or (h_max - h_min) > 2.4:
					continue

				# 2) Gesamter Steg-Korridor (Breite ±1.2 m) darf nicht vom Boden geschnitten werden
				#    und muss ab ~7.5 m bis zur Spitze komplett im offenen Wasser liegen!
				var pier_ok := true
				var d := 3.4
				while d <= max_d + 0.01:
					for lat_off in [-1.2, 0.0, 1.2]:
						var pp := Vector3(wx, 0.0, wz) + wd * d + side * float(lat_off)
						var py := float(generator.get_column_info(int(floor(pp.x)), int(floor(pp.z)))["surface_y_f"])
						if py > pier_y - 0.35:
							pier_ok = false
							break
						if d >= 7.5 and py > sea - 0.45:
							pier_ok = false
							break
						if d >= max_d - 1.5 and lat_off == 0.0:
							tip_y = minf(tip_y, py)
					if not pier_ok:
						break
					d += 2.0
				if not pier_ok or tip_y > sea - 1.4:
					continue

				var score := (h_max - h_min) * 5.0 + maxf(0.0, pier_y - PIER_MIN_DECK_Y) * 2.5 + r * 0.015 + (tip_y - (sea - 4.0)) * 0.4
				if score < float(best["score"]):
					best = {
						"found": true,
						"land_pos": Vector3(wx, lsy, wz),
						"water_dir": wd,
						"yaw_deg": rad_to_deg(atan2(wd.x, wd.z)),
						"pier_y": pier_y,
						"tip_seabed_y": tip_y,
						"score": score,
					}
					if (h_max - h_min) <= 1.4 and tip_y <= sea - 1.6 and pier_y <= PIER_MIN_DECK_Y + 0.90:
						return best
		r += step_r
	return best


func _add_local_box(parent: Node3D, node_name: String, sz: Vector3, pos: Vector3, mat: Material, with_col: bool = true, label: String = "Fischerhütte") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if with_col:
		_add_box_collider(mi, sz, true, label)
	parent.add_child(mi)
	return mi


func _build_fisherman_hut_and_pier(
	parent: Node3D,
	generator: TerrainGenerator,
	land_pos: Vector3,
	water_dir: Vector3,
	style: Dictionary,
	pier_len: float = 14.0,
	with_boat: bool = false
) -> Node3D:
	var wd := Vector3(water_dir.x, 0.0, water_dir.z)
	if wd.length() < 0.01:
		wd = Vector3(0.0, 0.0, 1.0)
	wd = wd.normalized()
	var yaw_deg := rad_to_deg(atan2(wd.x, wd.z))
	var side_vec := Vector3(-wd.z, 0.0, wd.x)

	var land_y := float(generator.get_column_info(int(floor(land_pos.x)), int(floor(land_pos.z)))["surface_y_f"])
	# Sanftes Pad nur unter der Landseite, Meeresboden bleibt unangetastet!
	var pad_target := minf(land_y, PIER_MIN_DECK_Y + 1.2)
	generator.register_terrain_pad(land_pos.x, land_pos.z, 3.0, 2.8, yaw_deg, pad_target, 3.8, 0.0, true)

	# Boden/Steg liegen IMMER oberhalb der maximalen Flut (66.0 + 0.20 Wellenmesh -> >= 66.85 m)
	var pier_y := maxf(PIER_MIN_DECK_Y, land_y + 0.08)

	var hut := Node3D.new()
	hut.name = "Fischerhuette"
	hut.position = Vector3(land_pos.x, pier_y, land_pos.z)
	hut.rotation_degrees.y = yaw_deg

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = style.get("hut_wood", Color(0.38, 0.27, 0.17))
	wood_mat.roughness = 0.92
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = style.get("hut_wood", Color(0.38, 0.27, 0.17)).lightened(0.08)
	wall_mat.roughness = 0.90
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = style.get("hut_roof", Color(0.18, 0.30, 0.40))
	roof_mat.roughness = 0.85
	var pile_mat := StandardMaterial3D.new()
	pile_mat.albedo_color = Color(0.24, 0.18, 0.12)
	pile_mat.roughness = 0.96

	# Begehbarer Boden & Veranda (+Z = Wasserseite), oben exakt auf y = 0.0
	_add_local_box(hut, "HutFloor", Vector3(4.6, 0.22, 4.2), Vector3(0.0, -0.11, -0.4), wood_mat, true, "Fischerhütte")
	_add_local_box(hut, "VerandaDeck", Vector3(4.6, 0.22, 1.8), Vector3(0.0, -0.11, 2.5), wood_mat, true, "Fischerhütte")

	# Schlanke Eckpfosten statt massivem Steinkasten
	for sx in [-2.05, 2.05]:
		for sz in [-2.25, 1.50, 3.15]:
			var stilt := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.14
			sm.bottom_radius = 0.17
			sm.height = 6.5
			stilt.mesh = sm
			stilt.material_override = pile_mat
			stilt.position = Vector3(sx, -3.35, sz)
			hut.add_child(stilt)

	# Hohler begehbarer Innenraum (4 duenne Waende, Fronttuer 1.40 x 2.25 m offen!)
	_add_local_box(hut, "WallBack", Vector3(4.6, 2.65, 0.22), Vector3(0.0, 1.325, -2.39), wall_mat, true, "Fischerhütte")
	_add_local_box(hut, "WallLeft", Vector3(0.22, 2.65, 4.2), Vector3(-2.19, 1.325, -0.4), wall_mat, true, "Fischerhütte")
	_add_local_box(hut, "WallRight", Vector3(0.22, 2.65, 4.2), Vector3(2.19, 1.325, -0.4), wall_mat, true, "Fischerhütte")
	_add_local_box(hut, "WallFrontL", Vector3(1.60, 2.65, 0.22), Vector3(-1.50, 1.325, 1.59), wall_mat, true, "Fischerhütte")
	_add_local_box(hut, "WallFrontR", Vector3(1.60, 2.65, 0.22), Vector3(1.50, 1.325, 1.59), wall_mat, true, "Fischerhütte")
	_add_local_box(hut, "WallFrontLintel", Vector3(1.44, 0.40, 0.22), Vector3(0.0, 2.45, 1.59), wall_mat, true, "Fischerhütte")

	# Satteldach (frei ueber dem Innenraum)
	var roof := MeshInstance3D.new()
	roof.name = "HutRoof"
	var rm := PrismMesh.new()
	rm.size = Vector3(5.2, 1.65, 4.8)
	roof.mesh = rm
	roof.material_override = roof_mat
	roof.position = Vector3(0.0, 3.475, -0.4)
	hut.add_child(roof)

	# Innenraum-Einrichtung seitlich (Durchgang & Mitte komplett frei!)
	_add_local_box(hut, "HutTable", Vector3(1.25, 0.78, 0.72), Vector3(-1.35, 0.39, -1.78), wood_mat, true, "Fischerhütte")
	_add_local_box(hut, "HutCrateIn", Vector3(0.70, 0.60, 0.70), Vector3(1.55, 0.30, -1.78), wood_mat, true, "Fischerhütte")
	_add_local_box(hut, "VerandaCrate", Vector3(0.65, 0.55, 0.65), Vector3(1.75, 0.275, 2.75), wood_mat, true, "Fischerhütte")

	# Interaktive E-Tuer Richtung Steg (+Z)
	var door := BuildingDoor.new()
	door.name = "BuildingDoor"
	door.position = Vector3(0.0, 0.0, 1.59)
	door.setup("Fischerhütten-Tür", 1.38, 2.22, false, 98.0, style)
	hut.add_child(door)
	hut.set_meta("building_door", door)
	building_doors.append(door)

	# Seitliche Holzrampe auf der trockeneren/hoeheren Landseite (exakte Godot-Achse local +X = (wd.z, 0, -wd.x)!)
	var right_vec := Vector3(wd.z, 0.0, -wd.x)
	var probe_z := 2.4
	var p_left_w := land_pos - right_vec * 4.6 + wd * probe_z
	var p_right_w := land_pos + right_vec * 4.6 + wd * probe_z
	var g_left := float(generator.get_column_info(int(floor(p_left_w.x)), int(floor(p_left_w.z)))["surface_y_f"])
	var g_right := float(generator.get_column_info(int(floor(p_right_w.x)), int(floor(p_right_w.z)))["surface_y_f"])
	var sx_sign := -1.0 if g_left >= g_right else 1.0
	var side_g_y := maxf(g_left, g_right)
	var sea_f := float(TerrainGenerator.SEA_LEVEL)
	var rear_w := land_pos - wd * 4.6
	var rear_g_y := float(generator.get_column_info(int(floor(rear_w.x)), int(floor(rear_w.z)))["surface_y_f"])
	if side_g_y < sea_f + 1.2 and rear_g_y >= sea_f + 1.0:
		var r_drop := pier_y - rear_g_y
		if r_drop > 0.14:
			var r_run := clampf(r_drop * 2.2, 1.8, 3.8)
			var r_end_drop := r_drop + 0.28
			var r_slope_l := sqrt(r_run * r_run + r_end_drop * r_end_drop)
			var tilt_x := -atan2(r_end_drop, r_run)
			var r_thick := 0.16
			var r_top_mid := Vector3(0.0, -r_end_drop * 0.5, -2.50 - r_run * 0.5)
			var r_c_pos := r_top_mid - Vector3(0.0, cos(tilt_x), -sin(tilt_x)) * (r_thick * 0.5)
			var rr_mi := MeshInstance3D.new()
			rr_mi.name = "LandAccessRampRear"
			var rrbm := BoxMesh.new()
			rrbm.size = Vector3(1.50, r_thick, r_slope_l)
			rr_mi.mesh = rrbm
			rr_mi.material_override = wood_mat
			rr_mi.position = r_c_pos
			rr_mi.rotation.x = tilt_x
			_add_box_collider(rr_mi, rrbm.size, true, "Fischerhütte")
			hut.add_child(rr_mi)
	else:
		var drop := pier_y - side_g_y
		if drop > 0.14:
			var run := clampf(drop * 2.2, 1.8, 3.6)
			var end_drop := drop + 0.28
			var slope_l := sqrt(run * run + end_drop * end_drop)
			var tilt_z := -sx_sign * atan2(end_drop, run) # -X: +tilt (+X hoeher), +X: -tilt (-X hoeher)
			var thick := 0.16
			var top_mid := Vector3(sx_sign * (2.30 + run * 0.5), -end_drop * 0.5, probe_z)
			var c_pos := top_mid - Vector3(-sin(tilt_z), cos(tilt_z), 0.0) * (thick * 0.5)
			var ramp_mi := MeshInstance3D.new()
			ramp_mi.name = "LandAccessRamp"
			var rbm := BoxMesh.new()
			rbm.size = Vector3(slope_l, thick, 1.45)
			ramp_mi.mesh = rbm
			ramp_mi.material_override = wood_mat
			ramp_mi.position = c_pos
			ramp_mi.rotation.z = tilt_z
			_add_box_collider(ramp_mi, rbm.size, true, "Fischerhütte")
			hut.add_child(ramp_mi)

	var in_lantern := OmniLight3D.new()
	in_lantern.position = Vector3(0.0, 2.25, -0.4)
	in_lantern.light_color = style.get("light_color", Color(1.0, 0.78, 0.42))
	in_lantern.light_energy = 2.0
	in_lantern.omni_range = 8.0
	in_lantern.shadow_enabled = false
	in_lantern.distance_fade_enabled = true
	in_lantern.distance_fade_begin = 38.0
	in_lantern.distance_fade_length = 12.0
	hut.add_child(in_lantern)

	var porch_lantern := OmniLight3D.new()
	porch_lantern.position = Vector3(1.15, 2.05, 1.95)
	porch_lantern.light_color = style.get("light_color", Color(1.0, 0.78, 0.42))
	porch_lantern.light_energy = 2.0
	porch_lantern.omni_range = 9.0
	porch_lantern.shadow_enabled = false
	porch_lantern.distance_fade_enabled = true
	porch_lantern.distance_fade_begin = 38.0
	porch_lantern.distance_fade_length = 12.0
	hut.add_child(porch_lantern)

	parent.add_child(hut)
	StructureCatalog.register_clear_zone(land_pos.x, land_pos.z, 6.0)
	fisher_hut_count += 1

	# Holzsteg buendig ab Verandakante (+Z = water_dir), Pfaehle tief im Wasser!
	var pier_start := Vector3(land_pos.x, pier_y, land_pos.z) + wd * 3.4
	var pier_end := pier_start + wd * pier_len
	var pier_mid := pier_start + wd * (pier_len * 0.5)
	var tip_seabed_y := float(generator.get_column_info(int(floor(pier_end.x)), int(floor(pier_end.z)))["surface_y_f"])

	var pier_node := Node3D.new()
	pier_node.name = "Holzsteg"
	pier_node.position = Vector3(pier_mid.x, pier_y, pier_mid.z)
	pier_node.rotation_degrees.y = yaw_deg

	var deck := _add_local_box(pier_node, "StegDeck", Vector3(2.8, 0.22, pier_len), Vector3(0.0, -0.11, 0.0), wood_mat, true, "Holzsteg")
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	var pile_z_start := -pier_len * 0.5 + 0.9
	var pile_z_end := pier_len * 0.5 - 0.55
	var pile_pairs := maxi(3, int(round((pile_z_end - pile_z_start) / 3.6)) + 1)
	for pi_idx in pile_pairs:
		var t_p := float(pi_idx) / float(maxi(1, pile_pairs - 1))
		var z_off := lerpf(pile_z_start, pile_z_end, t_p)
		for px in [-1.15, 1.15]:
			var pile := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.14
			pm.bottom_radius = 0.17
			pm.height = 14.0
			pile.mesh = pm
			pile.material_override = pile_mat
			pile.position = Vector3(px, -7.0, z_off)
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

	parent.add_child(pier_node)
	StructureCatalog.register_clear_zone(pier_mid.x, pier_mid.z, pier_len * 0.55)

	fisher_piers_meta.append({
		"hut_pos": Vector3(land_pos.x, pier_y, land_pos.z),
		"water_dir": wd,
		"yaw_deg": yaw_deg,
		"pier_y": pier_y,
		"pier_start": pier_start,
		"pier_end": pier_end,
		"pier_len": pier_len,
		"tip_seabed_y": tip_seabed_y,
		"is_harbor": with_boat,
	})

	if with_boat:
		var boat_pos := pier_start + wd * (pier_len - 1.5) + side_vec * 2.55
		boat_pos.y = float(TerrainGenerator.SEA_LEVEL) + 0.14
		var boat := FishingBoat.new()
		boat.name = "Fischerboot_1"
		boat.position = boat_pos
		boat.rotation_degrees.y = yaw_deg
		var exit_p := pier_start + wd * (pier_len - 2.0)
		exit_p.y = pier_y + 1.2
		boat.set_pier_exit_pos(exit_p)
		parent.add_child(boat)
		boats.append(boat)

		var lm := pier_start + wd * (pier_len - 3.0)
		lm.y = pier_y + 1.6
		landmarks["hafen"] = lm
		landmarks["steg"] = lm
		landmarks["boot"] = lm

	return hut


func _place_ocean_harbor(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	# Suche echten Kuestenpunkt am Meer-Biom (oder naechstes tiefes Gewaesser)
	var ocean_res := generator.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_OCEAN, 12000)
	var target_origin := spawn_pos
	if bool(ocean_res.get("found", false)):
		target_origin = ocean_res["pos"]

	var coast := _find_waterfront_pier_site(generator, target_origin.x, target_origin.z, 0.0, 560.0, 16.0, 22.0)
	if not bool(coast.get("found", false)):
		coast = _find_waterfront_pier_site(generator, target_origin.x, target_origin.z, 0.0, 560.0, 16.0, 14.0)
	if not bool(coast.get("found", false)):
		coast = _find_waterfront_pier_site(generator, spawn_pos.x, spawn_pos.z, 0.0, 680.0, 16.0, 12.0)
	if not bool(coast.get("found", false)):
		return

	var land_p: Vector3 = coast["land_pos"]
	var water_dir: Vector3 = coast["water_dir"]

	var harbor_root := Node3D.new()
	harbor_root.name = "Ocean_Harbor"
	add_child(harbor_root)
	_register_cullable(harbor_root, land_p.x, land_p.z, 460.0)

	var style := VillageBiomeStyles.get_style(TerrainGenerator.BIOME_OCEAN)
	_build_fisherman_hut_and_pier(harbor_root, generator, land_p, water_dir, style, 16.0, true)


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
			if not _is_far_from_villages(wx, wz, 80.0):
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
		var fb := _find_flat_spot(generator, spawn_pos, 120.0, 420.0, 24.0, 12.0, 16.0, 80.0)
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
	landmarks["mine"] = Transform3D(Basis(Vector3.UP, deg_to_rad(best_yaw)), best_pos) * lm_local
	var inward_dir := -Vector3(sin(deg_to_rad(best_yaw)), 0.0, cos(deg_to_rad(best_yaw)))
	generator.register_surface_mine_tunnel(best_pos, inward_dir)


func _place_surface_cave_entries(generator: TerrainGenerator) -> void:
	var timber_m := StandardMaterial3D.new()
	timber_m.albedo_color = Color(0.36, 0.24, 0.14)
	timber_m.roughness = 0.92
	var iron_m := StandardMaterial3D.new()
	iron_m.albedo_color = Color(0.28, 0.30, 0.34)
	iron_m.metallic = 0.72
	iron_m.roughness = 0.44
	var concrete_m := StandardMaterial3D.new()
	concrete_m.albedo_color = Color(0.38, 0.39, 0.40)
	concrete_m.roughness = 0.94

	# 1) Oberboden-Schachtkopf (Holz-Foerderturm + Laterne ueber shaft_showcase_mine)
	var sh_p := generator.get_surface_shaft_pos()
	if sh_p != Vector3.ZERO:
		var sh_root := Node3D.new()
		sh_root.name = "Surface_Schachtkopf"
		sh_root.position = Vector3(sh_p.x, sh_p.y, sh_p.z)
		add_child(sh_root)
		_register_cullable(sh_root, sh_p.x, sh_p.z, 420.0)
		StructureCatalog.register_clear_zone(sh_p.x, sh_p.z, 7.5)
		for sx in [-3.4, 3.4]:
			for sz in [-3.4, 3.4]:
				_add_bunker_box(sh_root, "HeadPost", Vector3(0.42, 6.2, 0.42), Vector3(sx, 2.8, sz), timber_m)
		_add_bunker_box(sh_root, "HeadBeamTopX1", Vector3(7.4, 0.42, 0.42), Vector3(0.0, 5.7, -3.4), timber_m)
		_add_bunker_box(sh_root, "HeadBeamTopX2", Vector3(7.4, 0.42, 0.42), Vector3(0.0, 5.7, 3.4), timber_m)
		_add_bunker_box(sh_root, "HeadBeamTopZ1", Vector3(0.42, 0.42, 7.4), Vector3(-3.4, 5.7, 0.0), timber_m)
		_add_bunker_box(sh_root, "HeadBeamTopZ2", Vector3(0.42, 0.42, 7.4), Vector3(3.4, 5.7, 0.0), timber_m)
		# Seilwinde / Balken oben quer ueber dem Schacht
		_add_bunker_box(sh_root, "WinchBeam", Vector3(7.2, 0.36, 0.36), Vector3(0.0, 4.9, 0.0), iron_m, false)
		# Schutzgelaender an 3 Seiten (+X bleibt offen als Einstieg!)
		_add_bunker_box(sh_root, "RailN", Vector3(7.0, 0.24, 0.24), Vector3(0.0, 1.05, -3.4), timber_m)
		_add_bunker_box(sh_root, "RailS", Vector3(7.0, 0.24, 0.24), Vector3(0.0, 1.05, 3.4), timber_m)
		_add_bunker_box(sh_root, "RailW", Vector3(0.24, 0.24, 7.0), Vector3(-3.4, 1.05, 0.0), timber_m)
		# Warme Laterne zur klaren Lesbarkeit an der Oberflaeche
		_add_bunker_light(sh_root, Vector3(3.6, 3.8, 0.0), Color(1.0, 0.78, 0.40), 3.0, 16.0)
		landmarks["schachtkopf"] = sh_p + Vector3(5.2, 1.8, 0.0)

	# 2) Oberboden-Bunkertuer (Beton-Rahmen + interaktive Eisentuer ueber bunker_surface_stair)
	var be_p := generator.get_surface_bunker_entry_pos()
	if be_p != Vector3.ZERO:
		var be_root := Node3D.new()
		be_root.name = "Surface_Bunkertuer"
		be_root.position = Vector3(be_p.x, be_p.y, be_p.z)
		add_child(be_root)
		_register_cullable(be_root, be_p.x, be_p.z, 420.0)
		StructureCatalog.register_clear_zone(be_p.x, be_p.z, 7.5)
		_add_bunker_box(be_root, "EntryWallL", Vector3(1.6, 3.2, 4.4), Vector3(-2.3, 1.2, 0.0), concrete_m)
		_add_bunker_box(be_root, "EntryWallR", Vector3(1.6, 3.2, 4.4), Vector3(2.3, 1.2, 0.0), concrete_m)
		_add_bunker_box(be_root, "EntryRoof", Vector3(6.4, 0.65, 4.6), Vector3(0.0, 2.85, 0.0), concrete_m)
		var b_style := {"wood": Color(0.28, 0.30, 0.34), "trim": Color(0.45, 0.36, 0.22)}
		var b_door := BuildingDoor.new()
		b_door.name = "SurfaceBunkerDoor"
		b_door.position = Vector3(0.0, 0.0, 1.9)
		b_door.setup("Oberboden-Bunkertür", 1.85, 2.38, false, 96.0, b_style)
		be_root.add_child(b_door)
		building_doors.append(b_door)
		_add_bunker_light(be_root, Vector3(0.0, 2.3, 2.6), Color(1.0, 0.62, 0.26), 2.4, 12.0)
		landmarks["bunkertuer_oben"] = be_p + Vector3(0.0, 1.8, 5.2)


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
	var kc_mat := StandardMaterial3D.new()
	kc_mat.albedo_color = Color(0.26, 0.88, 1.0)
	kc_mat.emission_enabled = true
	kc_mat.emission = Color(0.22, 0.82, 1.0)
	kc_mat.emission_energy_multiplier = 2.4

	# Boden & Decke ueber alle 4 verbundenen Raeume (Eingang, Lager, Schlafbereich, Technik)
	_add_bunker_box(ab_root, "AB_Boden", Vector3(15.6, 0.4, 16.8), Vector3(0.0, -0.2, -3.5), _bunker_floor_mat)
	_add_bunker_box(ab_root, "AB_Decke", Vector3(15.6, 0.4, 16.8), Vector3(0.0, 3.8, -3.5), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_L", Vector3(0.4, 4.0, 16.8), Vector3(-7.6, 1.8, -3.5), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_R", Vector3(0.4, 4.0, 16.8), Vector3(7.6, 1.8, -3.5), rusty_m)
	# Echter 2.4 m breiter Eingangsdurchgang in AB_Wand_V (Z = +4.8) fuer Treppengang & Schacht-Stollen!
	_add_bunker_box(ab_root, "AB_Wand_V_L", Vector3(6.6, 4.0, 0.4), Vector3(-4.5, 1.8, 4.8), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_V_R", Vector3(6.6, 4.0, 0.4), Vector3(4.5, 1.8, 4.8), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_V_Oben", Vector3(2.5, 1.4, 0.4), Vector3(0.0, 3.1, 4.8), rusty_m)
	var ab_door := BuildingDoor.new()
	ab_door.name = "AbandonedBunkerDoor"
	ab_door.position = Vector3(0.0, 0.0, 4.8)
	ab_door.setup("Verlassene Bunkertür", 2.25, 2.38, false, 98.0, {"wood": Color(0.32, 0.25, 0.20), "trim": Color(0.42, 0.34, 0.24)})
	ab_root.add_child(ab_door)
	building_doors.append(ab_door)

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
	_add_bunker_box(ab_root, "Keycard_Beacon", Vector3(0.42, 0.14, 0.28), Vector3(4.8, 1.18, -9.3), kc_mat, false)
	_abandoned_bunker_console_pos = Vector3(bx + 4.8, by + 1.1, bz - 8.5)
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

	# 1) Vorraum (Z = +0.2 .. +4.6) mit echtem Durchgang hinten (Z = +4.9) & Durchgang rechts zur Sicherheits-Nische!
	_add_bunker_box(vault_root, "Vorraum_Boden", Vector3(6.2, 0.4, 4.8), Vector3(0.0, -0.2, 2.5), _bunker_floor_mat)
	_add_bunker_box(vault_root, "Vorraum_Decke", Vector3(6.2, 0.4, 4.8), Vector3(0.0, 3.6, 2.5), _bunker_mat)
	_add_bunker_box(vault_root, "Vorraum_Wand_L", Vector3(0.4, 3.8, 4.8), Vector3(-2.9, 1.7, 2.5), _bunker_mat)
	_add_bunker_box(vault_root, "Vorraum_Rueck_L", Vector3(1.8, 3.8, 0.4), Vector3(-2.2, 1.7, 4.9), _bunker_mat)
	_add_bunker_box(vault_root, "Vorraum_Rueck_R", Vector3(1.8, 3.8, 0.4), Vector3(2.2, 1.7, 4.9), _bunker_mat)
	_add_bunker_box(vault_root, "Vorraum_Rueck_Oben", Vector3(2.7, 1.2, 0.4), Vector3(0.0, 3.0, 4.9), _bunker_mat)

	# Sicherheits-Nebenraum rechts vom Vorraum (X = +3.0 .. +8.8, Z = +0.2 .. +4.8) mit Wartungsluke (Nebeneingang!)
	_add_bunker_box(vault_root, "Sec_Boden", Vector3(6.0, 0.4, 4.8), Vector3(5.9, -0.2, 2.5), _bunker_floor_mat)
	_add_bunker_box(vault_root, "Sec_Decke", Vector3(6.0, 0.4, 4.8), Vector3(5.9, 3.6, 2.5), _bunker_mat)
	_add_bunker_box(vault_root, "Sec_Wand_R_V", Vector3(0.4, 3.8, 1.5), Vector3(8.7, 1.7, 0.85), _bunker_mat)
	_add_bunker_box(vault_root, "Sec_Wand_R_H", Vector3(0.4, 3.8, 1.5), Vector3(8.7, 1.7, 4.15), _bunker_mat)
	_add_bunker_box(vault_root, "Sec_Wand_R_Oben", Vector3(0.4, 1.3, 1.9), Vector3(8.7, 3.0, 2.5), _bunker_mat)
	var hatch_door := BuildingDoor.new()
	hatch_door.name = "MaintenanceHatchDoor"
	hatch_door.position = Vector3(8.7, 0.0, 2.5)
	hatch_door.rotation_degrees.y = 90.0
	hatch_door.setup("Wartungsluke (Nebeneingang)", 1.72, 2.30, false, 96.0, {"wood": Color(0.28, 0.34, 0.38), "trim": Color(0.82, 0.56, 0.16)})
	vault_root.add_child(hatch_door)
	building_doors.append(hatch_door)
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

	# Schwenkende Sicherheitskamera im Vorraum oben (mit Status-LED)
	var cam_mount := Node3D.new()
	cam_mount.name = "SecurityCameraMount"
	cam_mount.position = Vector3(-2.1, 3.15, 0.65)
	vault_root.add_child(cam_mount)
	_add_bunker_box(cam_mount, "CamBase", Vector3(0.24, 0.24, 0.24), Vector3.ZERO, _bunker_metal_mat, false)
	_security_camera_head = Node3D.new()
	_security_camera_head.name = "CameraHead"
	cam_mount.add_child(_security_camera_head)
	_add_bunker_box(_security_camera_head, "CamBody", Vector3(0.28, 0.22, 0.48), Vector3(0.0, -0.10, 0.24), _bunker_metal_mat, false)
	_security_camera_led_mat = StandardMaterial3D.new()
	_security_camera_led_mat.albedo_color = Color(0.98, 0.56, 0.12)
	_security_camera_led_mat.emission_enabled = true
	_security_camera_led_mat.emission = Color(0.98, 0.56, 0.12)
	_security_camera_led_mat.emission_energy_multiplier = 1.9
	_add_bunker_box(_security_camera_head, "CamLED", Vector3(0.10, 0.08, 0.06), Vector3(0.0, -0.10, 0.50), _security_camera_led_mat, false)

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

	# 3) Interaktive Eisen-Tresortuer + physischer Lock-Collider (mit E-Taste oeffnen/schliessen!)
	_vault_lock_collider = StaticBody3D.new()
	_vault_lock_collider.name = "VaultLockBlocker"
	_vault_lock_collider.collision_layer = 1
	_vault_lock_collider.position = Vector3(0.0, 1.25, 0.18)
	_vault_lock_col_shape = CollisionShape3D.new()
	var lbs := BoxShape3D.new()
	lbs.size = Vector3(2.2, 2.6, 0.45)
	_vault_lock_col_shape.shape = lbs
	_vault_lock_col_shape.disabled = false
	_vault_lock_collider.add_child(_vault_lock_col_shape)
	vault_root.add_child(_vault_lock_collider)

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
	var raw_ip: Vector3 = res["pos"]
	var flat_site := _find_flat_spot(generator, raw_ip, 0.0, 48.0, 8.0, 11.0, 13.0)
	var ip: Vector3 = flat_site["pos"]
	var base_y := float(generator.get_column_info(int(floor(ip.x)), int(floor(ip.z)))["surface_y_f"]) - 0.04
	var ig_root := Node3D.new()
	ig_root.name = "Cold_Igloo"
	add_child(ig_root)
	_register_cullable(ig_root, ip.x, ip.z, 440.0)
	var style := VillageBiomeStyles.get_style(TerrainGenerator.BIOME_FROST_TUNDRA)
	generator.register_terrain_pad(ip.x, ip.z, 5.2, 6.2, 0.0, base_y, 5.0, 2.6, false)
	_place_grounded_building(ig_root, "iglu_begehbar", ip.x, ip.z, 0.0, base_y, 0.0, null, style)
	landmarks["iglu"] = Vector3(ip.x, base_y + 1.8, ip.z + 7.2)
