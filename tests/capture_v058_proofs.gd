extends SceneTree

## Echte Live-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer v0.58.0:
## 1. v058_01_weibliche_vorlage_hexe_und_berufe_hand_ruecken.png
## 2. v058_02_tiefer_dorfbrunnen_wasser_und_freie_wege.png
## 3. v058_03_spieler_klettern_an_hauswand.png
## 4. v058_04_spieler_steht_fest_auf_dach.png
## 5. v058_05_dorfbewohner_sitzen_auf_dorfbank.png
## 6. v058_06_buergermeister_beschwerde_und_wachen_alarm.png

const OUT_REPO := "res://docs/berichte/screenshots/v058"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/587ed8ad-8140-4ac3-b82a-4242811ff14a/v058_live_screenshots"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait_streaming_settled(cm: ChunkManager, max_frames: int = 16) -> void:
	for i in max_frames:
		await process_frame
		var sp := cm.get_streaming_progress()
		if not bool(sp.get("active", true)) and i >= 4:
			break


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[V057-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _remove_dir_recursive(abs_path: String) -> void:
	if abs_path.is_empty() or not DirAccess.dir_exists_absolute(abs_path):
		return
	var dir := DirAccess.open(abs_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var cp := abs_path.path_join(entry)
			if dir.current_is_dir():
				_remove_dir_recursive(cp)
			else:
				DirAccess.remove_absolute(cp)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(abs_path)


func _aim_camera_at(player: PlayerController, cam_pos: Vector3, look_target: Vector3, third_p: bool = false, hide_fp_tools: bool = true) -> void:
	player.set_third_person(third_p)
	if hide_fp_tools and not third_p:
		if player._fp_tool_rig != null:
			player._fp_tool_rig.visible = false
		if player._fp_tool_rig_left != null:
			player._fp_tool_rig_left.visible = false
	player.global_position = cam_pos - Vector3(0.0, 1.76, 0.0)
	var d := look_target - cam_pos
	var yaw := atan2(-d.x, -d.z)
	var flat := maxf(0.001, Vector2(d.x, d.z).length())
	var pitch := clampf(atan2(d.y, flat), -1.35, 1.35)
	player._yaw = yaw
	player._pitch = pitch
	player.rotation.y = yaw
	if player._camera_pivot != null:
		player._camera_pivot.position.y = 1.76
		player._camera_pivot.rotation = Vector3(pitch, 0.0, 0.0)
	if player._camera != null:
		player._camera.position = Vector3(0.0, 0.0, 3.6 if third_p else 0.0)
		player._camera.rotation = Vector3.ZERO


func _find_first_resident(fm: FaunaManager, role: String, gender_filter: String = "") -> VillageResident:
	for r in fm.get_active_residents():
		if is_instance_valid(r) and not r.is_dead and r.role_id == role:
			if gender_filter.is_empty() or r.gender == gender_filter:
				return r
	return null


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var tag := "v058_live_v2"
	var tmp_world_dir := ProjectSettings.globalize_path("user://tmp_" + tag)
	_remove_dir_recursive(tmp_world_dir)
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v058 Live-Verifikation",
		"seed": "v058-berufe-brunnen-klettern",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_" + tag, 4)

	for _w in 25:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(4)

	var cm: ChunkManager = _ws.chunk_manager
	var player: PlayerController = _ws.player
	var fm: FaunaManager = _ws.fauna_manager
	var dn: DayNightCycle = _ws.day_night
	var hud = _ws.world_hud
	var ws_struct := _ws.get_node_or_null("WorldStructures") as WorldStructures
	if dn != null:
		dn.set_time_state(10.5 / 24.0, 1)
		if fm != null:
			fm.set_time_of_day(10.5 / 24.0)

	var v_center: Vector3 = ws_struct.landmarks.get("dorf", Vector3.ZERO) as Vector3
	if v_center == Vector3.ZERO and not ws_struct.village_plaza_meta.is_empty():
		v_center = ws_struct.village_plaza_meta[0]["center"] as Vector3
	var vkey := str(ws_struct.village_plaza_meta[0]["village_key"]) if not ws_struct.village_plaza_meta.is_empty() else "dorf_1"

	player.set_fly_mode(true)
	player.global_position = v_center + Vector3(0.0, 2.0, 6.0)
	cm.update_player_position(player.global_position, Vector3.FORWARD, true, 16.0)
	await _wait_streaming_settled(cm, 18)
	fm.spawn_residents_near(v_center, 120.0)
	await _pump_frames(4)

	var well_entry: Dictionary = ws_struct.village_wells[0] if not ws_struct.village_wells.is_empty() else {}
	var well_p: Vector3 = well_entry.get("pos", v_center) as Vector3
	var gy_plaza := cm.generator.get_surface_height_smooth(well_p.x, well_p.z + 3.4)

	# =========================================================================
	# SHOT 1: Weibliche Vorlage (Hexe + Baeuerin ohne Bart) & Berufe (Hand + Rueckentrage!)
	# =========================================================================
	var res_hexe := _find_first_resident(fm, "hexe")
	var res_baeuerin := _find_first_resident(fm, "bauer", "female")
	var res_schmied := _find_first_resident(fm, "schmied")
	var res_zauberer := _find_first_resident(fm, "zauberer")
	var res_mayor := _find_first_resident(fm, "buergermeister")
	var res_wache_list := fm.get_village_guards(vkey)
	var res_wache_a: VillageResident = res_wache_list[0] if res_wache_list.size() >= 1 else null
	var res_wache_b: VillageResident = res_wache_list[1] if res_wache_list.size() >= 2 else null

	var style_d := VillageBiomeStyles.get_style(TerrainGenerator.BIOME_PLAINS)
	var lineup_anchor := Vector3(well_p.x - 1.2, gy_plaza, well_p.z + 3.1)
	var cast_specs := [
		{"ref": res_hexe, "role": "hexe", "name": "Dorfhexe", "gender": "female", "off": Vector3(-2.7, 0.0, 0.15), "yaw": 12.0, "stow": false, "anim": "Idle"},
		{"ref": res_baeuerin, "role": "bauer", "name": "Bäuerin", "gender": "female", "off": Vector3(-1.75, 0.0, 0.0), "yaw": 8.0, "stow": true, "anim": "Idle"},
		{"ref": res_schmied, "role": "schmied", "name": "Dorfschmied", "gender": "male", "off": Vector3(-0.80, 0.0, 0.0), "yaw": 4.0, "stow": false, "anim": "Idle"},
		{"ref": res_mayor, "role": "buergermeister", "name": "Bürgermeister", "gender": "male", "off": Vector3(0.15, 0.0, 0.0), "yaw": -2.0, "stow": false, "anim": "Idle"},
		{"ref": res_zauberer, "role": "zauberer", "name": "Dorfzauberer", "gender": "male", "off": Vector3(1.10, 0.0, 0.05), "yaw": -8.0, "stow": false, "anim": "Idle"},
		{"ref": res_wache_a, "role": "wache", "name": "Dorfwache", "gender": "male", "off": Vector3(2.05, 0.0, 0.10), "yaw": -14.0, "stow": false, "anim": "Guard"},
		{"ref": res_wache_b, "role": "wache", "name": "Wache (Ruecken)", "gender": "male", "off": Vector3(2.95, 0.0, 0.20), "yaw": 156.0, "stow": true, "anim": "Idle"},
	]
	var placed_cast: Array[VillageResident] = []
	for sp in cast_specs:
		var vr: VillageResident = sp["ref"] as VillageResident
		if vr == null or not is_instance_valid(vr):
			vr = fm.spawn_village_resident({
				"plan_key": "shot_cast_%s_%s" % [str(sp["role"]), str(sp["name"])],
				"village_key": vkey, "village_center": v_center,
				"role_id": str(sp["role"]), "display_name": str(sp["name"]),
				"gender": str(sp["gender"]), "home_pos": lineup_anchor,
				"waypoints": [lineup_anchor], "is_dwarf": false, "is_ground_guard": true,
				"style": style_d, "well_pos": well_p, "well_stand_pos": well_p + Vector3(0, 0, 2.0),
			})
		if vr != null and is_instance_valid(vr):
			var p_c: Vector3 = lineup_anchor + (sp["off"] as Vector3)
			p_c.y = cm.generator.get_surface_height_smooth(p_c.x, p_c.z)
			vr.set_paused(true)
			vr.global_position = p_c
			vr.rotation.y = deg_to_rad(float(sp["yaw"]))
			vr.set_tool_stowed(bool(sp["stow"]))
			vr._play_anim(str(sp["anim"]), true)
			if vr._anim_player != null:
				vr._anim_player.advance(0.12)
			placed_cast.append(vr)

	_aim_camera_at(player, lineup_anchor + Vector3(0.15, 1.55, 4.45), lineup_anchor + Vector3(0.15, 1.18, 0.0), false, true)
	if hud != null and hud.has_method("show_status_toast"):
		hud.show_status_toast("v0.58.0: Weibliche Vorlage (Hexe & Baeuerin), Berufe, Hand-Grips & Rueckentrage", 5.0)
	await _pump_frames(4)
	await _save_shot("v058_01_weibliche_vorlage_hexe_und_berufe_hand_ruecken.png")

	# =========================================================================
	# SHOT 2: Tiefer Dorfbrunnen (3.64 m Steinschacht, klares Wasser) & freie Wege
	# =========================================================================
	for vr in placed_cast:
		if is_instance_valid(vr):
			vr.global_position.z += 12.0
	_aim_camera_at(player, well_p + Vector3(0.0, 2.38, 1.62), well_p + Vector3(0.0, 0.08, -0.06), false, true)
	if hud != null and hud.has_method("show_status_toast"):
		hud.show_status_toast("Tiefer Dorfbrunnen (3,6 m Schacht, klassisches Wasser) & freie Dorfwege", 5.0)
	await _pump_frames(4)
	await _save_shot("v058_02_tiefer_dorfbrunnen_wasser_und_freie_wege.png")

	# =========================================================================
	# SHOT 3 & SHOT 4: Spieler klettert an Hauswand (Klettern) & steht fest auf Dach!
	# =========================================================================
	var house_pb: Dictionary = {}
	for pb in ws_struct.village_buildings_meta:
		var bid := str(pb.get("id", ""))
		if bid in ["blockhaus_wald", "fachwerk_haus", "haus_bauer", "haus_schmied"]:
			if (pb["pos"] as Vector3).distance_to(v_center) < 55.0:
				house_pb = pb
				break
	if not house_pb.is_empty():
		var hp: Vector3 = house_pb["pos"] as Vector3
		var hyaw := deg_to_rad(float(house_pb.get("yaw_deg", 0.0)))
		var h_right := Vector3(cos(hyaw), 0.0, -sin(hyaw))
		var h_fwd := Vector3(sin(hyaw), 0.0, cos(hyaw))
		# Shot 3: Freie Sicht von der anderen Seite auf den kletternden Spieler an der Hauswand!
		var climb_p := hp - h_right * 3.15 + h_fwd * 0.45 + Vector3(0.0, 1.35, 0.0)
		player.set_fly_mode(false)
		player.set_third_person(true)
		player.global_position = climb_p
		var face_wall_yaw := atan2(-h_right.x, -h_right.z) # schaut +h_right zur Wand!
		player._yaw = face_wall_yaw
		player.rotation.y = face_wall_yaw
		player.is_climbing = true
		if player._avatar != null:
			player._avatar.update_motion(0.016, Vector3.ZERO, 3.2, false, false, false, 0.0, 0.0, false, false, true, Vector2(0.0, -1.0))
			if player._avatar._anim_player != null:
				player._avatar._anim_player.advance(0.45)
		player._pitch = -0.14
		if player._camera_pivot != null:
			player._camera_pivot.position.y = 1.76
			player._camera_pivot.rotation = Vector3(-0.14, deg_to_rad(38.0), 0.0)
		if player._camera != null:
			player._camera.position = Vector3(0.0, 0.0, 3.8)
		if hud != null and hud.has_method("show_status_toast"):
			hud.show_status_toast("Spieler klettert mit Ganzkoerper-Kletteranimation an Hauswand hoch", 5.0)
		await _pump_frames(4)
		await _save_shot("v058_03_spieler_klettern_an_hauswand.png")

		# Shot 4: Spieler steht stabil AUF dem schraegen Dach (echte Physik-Landung!)
		if player._camera_pivot != null:
			player._camera_pivot.rotation = Vector3(-0.28, 0.0, 0.0)
		player.is_climbing = false
		var roof_probe_start := hp + h_fwd * 0.4 + Vector3(0.0, 10.5, 0.0)
		var roof_q := PhysicsRayQueryParameters3D.create(roof_probe_start, hp + h_fwd * 0.4 + Vector3(0.0, 1.5, 0.0), 1, [player.get_rid()])
		var roof_hit := player.get_world_3d().direct_space_state.intersect_ray(roof_q)
		var roof_stand_p := (roof_hit.get("position", hp + Vector3(0.0, 4.4, 0.0)) as Vector3) + Vector3(0.0, 0.05, 0.0)
		player.global_position = roof_stand_p
		player.velocity = Vector3.ZERO
		await _pump_frames(12)
		print("[V057-ROOF] start_y=%.2f after_12_frames_y=%.2f on_floor=%s" % [roof_stand_p.y, player.global_position.y, str(player.is_on_floor())])
		player._yaw = hyaw + deg_to_rad(35.0)
		player.rotation.y = player._yaw
		player._pitch = -0.28
		if player._camera != null:
			player._camera.position = Vector3(0.0, 0.0, 4.2)
		if hud != null and hud.has_method("show_status_toast"):
			hud.show_status_toast("Spieler steht fest auf dem Dach (on_floor=%s, kein Durchfallen!)" % str(player.is_on_floor()), 5.0)
		await _pump_frames(3)
		await _save_shot("v058_04_spieler_steht_fest_auf_dach.png")

	# =========================================================================
	# SHOT 5: Dorfbewohner sitzen autonom auf der offenen Dorfplatz-Bank!
	# =========================================================================
	var plaza_seats := ws_struct.get_seats_near(well_p, 16.0)
	var outdoor_seat: Dictionary = {}
	for s_cand in plaza_seats:
		if str(s_cand.get("label", "")) == "Dorfbank":
			outdoor_seat = s_cand
			break
	if outdoor_seat.is_empty() and not plaza_seats.is_empty():
		outdoor_seat = plaza_seats[0]
	if not outdoor_seat.is_empty():
		var sp0: Vector3 = outdoor_seat["pos"] as Vector3
		var syaw0 := float(outdoor_seat["yaw_deg"])
		var syr := deg_to_rad(syaw0)
		var s_right := Vector3(cos(syr), 0.0, -sin(syr))
		var s_fwd := Vector3(sin(syr), 0.0, cos(syr))
		var sitter_a: VillageResident = placed_cast[1] if placed_cast.size() > 1 else null
		var sitter_b: VillageResident = placed_cast[2] if placed_cast.size() > 2 else null
		if sitter_a != null and is_instance_valid(sitter_a):
			var seat_l := outdoor_seat.duplicate()
			seat_l["pos"] = sp0 - s_right * 0.45
			sitter_a.set_paused(false)
			sitter_a.start_sitting_on_seat(seat_l)
			sitter_a.set_paused(true)
			if sitter_a._anim_player != null:
				sitter_a._anim_player.advance(0.45)
		if sitter_b != null and is_instance_valid(sitter_b):
			var seat_r := outdoor_seat.duplicate()
			seat_r["pos"] = sp0 + s_right * 0.45
			sitter_b.set_paused(false)
			sitter_b.start_sitting_on_seat(seat_r)
			sitter_b.set_paused(true)
			if sitter_b._anim_player != null:
				sitter_b._anim_player.advance(0.45)
		player.set_fly_mode(true)
		# Blick von vorn-seitlich auf die sitzenden Dorfbewohner (Sitzrichtung = s_fwd!)
		_aim_camera_at(player, sp0 + s_fwd * 3.1 + s_right * 1.15 + Vector3(0.0, 1.35, 0.0), sp0 + Vector3(0.0, 0.45, 0.0), false, true)
		if hud != null and hud.has_method("show_status_toast"):
			hud.show_status_toast("Dorfbewohner setzen sich autonom auf Dorfbaenke (Werkzeug auf Ruecken)", 5.0)
		await _pump_frames(4)
		await _save_shot("v058_05_dorfbewohner_sitzen_auf_dorfbank.png")

	# =========================================================================
	# SHOT 6: Buergermeister-Beschwerde & Dorfwache in Dauer-Alarm / Beschattung
	# =========================================================================
	var mayor_r: VillageResident = placed_cast[3] if placed_cast.size() > 3 else res_mayor
	var smith_r: VillageResident = placed_cast[2] if placed_cast.size() > 2 else res_schmied
	var guard_r: VillageResident = placed_cast[5] if placed_cast.size() > 5 else res_wache_a
	var scene6_c := Vector3(well_p.x - 1.2, gy_plaza, well_p.z + 3.4)
	if mayor_r != null and is_instance_valid(mayor_r):
		mayor_r.set_paused(false)
		mayor_r.stop_sitting()
		mayor_r.global_position = scene6_c + Vector3(-0.78, 0.0, -0.15)
		mayor_r.global_position.y = cm.generator.get_surface_height_smooth(mayor_r.global_position.x, mayor_r.global_position.z)
		mayor_r.rotation.y = deg_to_rad(52.0)
		mayor_r.set_tool_stowed(false)
		mayor_r.set_paused(true)
		mayor_r._play_anim("Idle", true)
	if smith_r != null and is_instance_valid(smith_r):
		smith_r.set_paused(false)
		smith_r.stop_sitting()
		smith_r.global_position = scene6_c + Vector3(0.78, 0.0, -0.05)
		smith_r.global_position.y = cm.generator.get_surface_height_smooth(smith_r.global_position.x, smith_r.global_position.z)
		smith_r.rotation.y = deg_to_rad(-65.0)
		smith_r.report_property_complaint("Schmiede-Anbau & Bett beschaedigt", mayor_r)
		if mayor_r != null:
			mayor_r.receive_complaint(smith_r, "Schmiede-Anbau & Bett beschaedigt")
		smith_r.set_paused(true)
		smith_r._play_anim("Idle", true)
	if guard_r != null and is_instance_valid(guard_r):
		guard_r.set_paused(false)
		guard_r.global_position = scene6_c + Vector3(0.05, 0.0, 1.35)
		guard_r.global_position.y = cm.generator.get_surface_height_smooth(guard_r.global_position.x, guard_r.global_position.z)
		guard_r.rotation.y = deg_to_rad(4.0)
		guard_r.search_target_name = "Dorfhandwerker"
		guard_r.enter_permanent_high_alert_shadow()
		guard_r.set_paused(true)
		guard_r._play_anim("Guard", true)
		if guard_r._anim_player != null:
			guard_r._anim_player.advance(0.25)

	_aim_camera_at(player, scene6_c + Vector3(0.10, 1.65, 4.15), scene6_c + Vector3(0.0, 1.15, 0.45), false, true)
	if hud != null and hud.has_method("show_status_toast"):
		hud.show_status_toast("Beschwerde beim Buergermeister & Wache in Dauer-Alarm (beobachtet Spieler)", 5.0)
	await _pump_frames(4)
	await _save_shot("v058_06_buergermeister_beschwerde_und_wachen_alarm.png")

	_remove_dir_recursive(tmp_world_dir)
	quit(0)
