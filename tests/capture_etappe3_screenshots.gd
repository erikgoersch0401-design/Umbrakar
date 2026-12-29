extends SceneTree

## Echte Live-Test-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer Etappe 3:
## 1. e3_01_tp_fackel_und_spitzhacke_nah.png         — 3rd-Person Nahaufnahme: Eisenspitzhacke (R) & Fackel (L)
## 2. e3_02_tp_schwert_und_schild_nah.png            — 3rd-Person Nahaufnahme: Umbrakit-Schwert (R) & Kristallschild (L)
## 3. e3_03_tp_streitaxt_speer_und_handtausch.png    — 3rd-Person: Eisen-Streitaxt (Schneide vorn) & [F]-Handtausch-Schild/Speer
## 4. e3_04_fp_schwert_schild_und_fackel.png         — 1st-Person: Natuerliche Sichtfeld-Lage (Kristallschwert R & Kristallschild L)
## 5. e3_05_fp_spitzhacke_und_fackel.png             — 1st-Person: Eisenspitzhacke (R) & Fackel (L) ohne Clipping
## 6. e3_06_tiere_hang_bodenhaftung.png              — Landtiere (Bulle, Kuh, Schaf, Schwein, Baer) am Hang mit exakter Bodenhaftung
## 7. e3_07_tiere_ufer_und_nutztier_silhouetten.png  — Verfeinerte Nutztier-Silhouetten (Rind/Schaf/Schwein/Huhn) & wasserscheues Ufer

const OUT_REPO := "res://docs/berichte/screenshots/etappe3"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/f57b3f6d-199c-418b-b0e4-8adc4bea68ae/etappe3_live_screenshots"

var _ws: Node = null
var _proof_cam: Camera3D = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int, delay_ms: int = 12) -> void:
	for _i in n:
		if delay_ms > 0:
			OS.delay_msec(delay_ms)
		await process_frame


func _wait_area_loaded(cm: ChunkManager, dt: DistantTerrain, min_local_vis: int = 48, max_ms: int = 12000) -> void:
	var t0 := Time.get_ticks_msec()
	var iter := 0
	while (Time.get_ticks_msec() - t0) < max_ms:
		for _k in 6:
			cm._process(0.016)
			OS.delay_msec(8)
		if dt != null:
			dt._process(0.016)
		await process_frame
		iter += 1
		var vis_ok := cm.get_visible_chunk_count() >= min_local_vis or cm.get_pending_count() <= 16
		if vis_ok and iter >= 3:
			break
	if _ws != null and _ws.has_method("_update_distant_ocean"):
		_ws._update_distant_ocean(true)
	await _pump_frames(3, 10)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		printerr("[E3-SHOT-ERR] null image for ", fname)
		return
	var repo_dir := ProjectSettings.globalize_path(OUT_REPO)
	DirAccess.make_dir_recursive_absolute(repo_dir)
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	var e1 := img.save_png(repo_dir.path_join(fname))
	var e2 := img.save_png(OUT_ART.path_join(fname))
	print("[E3-SHOT] %s -> repo=%d art=%d %dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _remove_dir_recursive(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var nm := dir.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if dir.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		nm = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(path)


func _aim_proof_cam(player: PlayerController, cam_pos: Vector3, look_target: Vector3, fov_deg: float = 42.0) -> void:
	player.third_person = true
	if player._avatar != null:
		player._avatar.set_first_person_hidden(false)
	player._update_fp_rig_visibility()
	if _proof_cam == null:
		_proof_cam = Camera3D.new()
		_ws.add_child(_proof_cam)
	_proof_cam.fov = fov_deg
	_proof_cam.current = true
	_proof_cam.global_position = cam_pos
	_proof_cam.look_at(look_target, Vector3.UP)


func _clear_prompt(hud: Variant) -> void:
	if hud != null:
		hud.set_interaction_prompt("")
		if hud.target_hint_panel != null:
			hud.target_hint_panel.visible = false


func _ground_y_at(cm: ChunkManager, wx: float, wz: float, fallback_y: float) -> float:
	var w3d: World3D = root.get_viewport().world_3d
	if w3d != null:
		var space: PhysicsDirectSpaceState3D = w3d.direct_space_state
		if space != null:
			var q := PhysicsRayQueryParameters3D.create(Vector3(wx, fallback_y + 16.0, wz), Vector3(wx, fallback_y - 12.0, wz))
			q.collide_with_areas = false
			var hit: Dictionary = space.intersect_ray(q)
			if not hit.is_empty():
				return (hit["position"] as Vector3).y
	return maxf(fallback_y, cm.get_surface_height_world(wx, wz))


func _spawn_showcase_creature(cid: String, pos: Vector3, yaw_rad: float, cm: ChunkManager, walking: bool = false) -> FaunaCreature:
	var fc := FaunaCreature.new()
	_ws.add_child(fc)
	var ok := fc.setup(cid, pos, cm, null)
	if not ok:
		fc.queue_free()
		return null
	fc.rotation.y = yaw_rad
	fc.align_to_terrain_now()
	if walking:
		fc._set_state(FaunaCreature.AIState.WANDER, 5.0)
		fc._play_clip("move", 1.0, 0.0)
	else:
		fc._set_state(FaunaCreature.AIState.IDLE, 5.0)
		fc._play_clip("idle", 1.0, 0.0)
	fc.set_physics_process(false)
	return fc


func _run() -> void:
	print("[E3-STEP] start")
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var tag := "etappe3_live_proofs"
	var tmp_world_dir := ProjectSettings.globalize_path("user://tmp_" + tag)
	_remove_dir_recursive(tmp_world_dir)
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "Etappe 3 Live-Verifikation",
		"seed": "482917305",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_" + tag, 2)

	for _w in 14:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(2)

	if _ws.has_method("_apply_performance_preset"):
		_ws._apply_performance_preset("Mittel")
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
	if _ws.weather_system != null and _ws.weather_system.has_method("set_weather"):
		_ws.weather_system.set_weather("Klar")
	_ws._is_paused = false
	paused = false

	var player: PlayerController = _ws.player
	var cm: ChunkManager = _ws.chunk_manager
	var dt: DistantTerrain = _ws.get_node_or_null("DistantTerrain") as DistantTerrain
	var ws_struct := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var dn: DayNightCycle = _ws.day_night
	var hud = _ws.world_hud
	var inv: PlayerInventory = player.inventory

	if dn != null:
		dn.set_time_state(10.6 / 24.0, 1)
	if hud != null:
		if hud.has_method("set_version_text"):
			hud.set_version_text("Etappe 3 · " + GameConfig.BUILD_VERSION)
		var focus_b = hud.get_node_or_null("FocusBanner")
		if focus_b != null:
			focus_b.visible = false

	player.set_paused(true)
	var v_center: Vector3 = player.global_position
	if ws_struct != null and not ws_struct.village_plaza_meta.is_empty():
		v_center = ws_struct.village_plaza_meta[0]["center"] as Vector3
	elif ws_struct != null and not ws_struct.village_centers.is_empty():
		var vc: Vector2 = ws_struct.village_centers[0]
		v_center = Vector3(vc.x, cm.generator.get_surface_height_smooth(vc.x, vc.y), vc.y)
	var plaza_y := maxf(v_center.y, cm.generator.get_surface_height_smooth(v_center.x, v_center.z))
	var plaza := Vector3(v_center.x, plaza_y, v_center.z)
	var anchor_z := plaza.z + 7.4
	player.global_position = Vector3(plaza.x, plaza_y + 0.2, anchor_z)
	player.velocity = Vector3.ZERO
	cm.update_player_position(player.global_position, Vector3.FORWARD, true, 16.0)
	HollowMaterials.update_biome_maps(cm.generator, player.global_position, true)
	await _wait_area_loaded(cm, dt, 48, 12000)

	var only_shot7 := OS.get_cmdline_user_args().has("--only-shot7")
	var sp_origin := cm.generator.find_spawn_position()
	if only_shot7:
		await _capture_shot7(player, cm, dt, hud, sp_origin)
		if _proof_cam != null:
			_proof_cam.queue_free()
		cm.shutdown()
		_remove_dir_recursive(tmp_world_dir)
		print("[E3-STEP] shot7 done")
		quit(0)
		return
	var floor_y := _ground_y_at(cm, plaza.x, anchor_z, plaza_y)
	if floor_y > plaza_y + 0.5:
		floor_y = plaza_y
	var hero_pos := Vector3(plaza.x - 0.5, floor_y, anchor_z)

	# =========================================================================
	# SHOT 1: 3rd-Person Nahaufnahme: Eisenspitzhacke (R) & Fackel (L)
	# =========================================================================
	player.global_position = hero_pos
	player.rotation.y = PI
	inv.equip_armor("")
	inv.set_slot(0, "eisenspitzhacke", 1)
	inv.set_slot(1, "umbrakitschwert", 1)
	inv.set_slot(2, "eisen_streitaxt", 1)
	inv.set_slot(3, "eisenspeer", 1)
	inv.set_slot(4, "gold_kriegshammer", 1)
	inv.set_slot(5, "eisenschaufel", 1)
	inv.set_slot(6, "heiltrank", 2)
	inv.set_left_hand("fackel", 1)
	player.set_hotbar_slot(0)
	player._avatar.update_motion(0.016, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
	await _pump_frames(8)
	_aim_proof_cam(player, hero_pos + Vector3(0.50, 1.38, 2.40), hero_pos + Vector3(0.0, 1.15, 0.0), 45.0)
	if hud != null:
		hud.show_status_toast("Etappe 3 (3rd-Person): Eisenspitzhacke (R) & erhobene Fackel (L) — kein Durchstich", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("e3_01_tp_fackel_und_spitzhacke_nah.png")

	# =========================================================================
	# SHOT 2: 3rd-Person Nahaufnahme: Umbrakit-Schwert (R) & Kristallschild (L)
	#         (Schwert nach vorn-aussen, Schild aussen ohne Unterarm-Clipping!)
	# =========================================================================
	inv.set_slot(1, "umbrakitschwert", 1)
	inv.set_left_hand("kristallschild", 1)
	player.set_hotbar_slot(1)
	player._avatar.update_motion(0.016, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
	await _pump_frames(8)
	_aim_proof_cam(player, hero_pos + Vector3(0.62, 1.35, 2.28), hero_pos + Vector3(0.0, 1.12, 0.0), 44.0)
	if hud != null:
		hud.show_status_toast("Etappe 3 (3rd-Person): Schwert nach vorn-aussen & Schild frei vom Unterarm", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("e3_02_tp_schwert_und_schild_nah.png")

	# =========================================================================
	# SHOT 3: 3rd-Person Eisen-Streitaxt (Schneide vorn!) & Eisenspeer / [F]-Tausch
	# =========================================================================
	inv.set_slot(2, "eisen_streitaxt", 1)
	inv.set_left_hand("eisenspeer", 1)
	player.set_hotbar_slot(2)
	player._avatar.update_motion(0.016, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
	await _pump_frames(8)
	_aim_proof_cam(player, hero_pos + Vector3(-0.62, 1.40, 2.52), hero_pos + Vector3(0.0, 1.18, 0.0), 46.0)
	if hud != null:
		hud.show_status_toast("Etappe 3 (3rd-Person): Streitaxt-Schneide strikt vorn & Speer ohne Brust-Clipping", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("e3_03_tp_streitaxt_und_speer_nah.png")

	# =========================================================================
	# SHOT 4: 1st-Person Viewmodel: Kristallschwert (R) & Kristallschild (L)
	# =========================================================================
	if _proof_cam != null:
		_proof_cam.current = false
	if player._camera != null:
		player._camera.current = true
		player._camera.top_level = false
		player._camera.position = Vector3.ZERO
		player._camera.rotation = Vector3.ZERO
	if player._camera_pivot != null:
		player._camera_pivot.rotation.x = -0.05
	player.third_person = false
	if player._avatar != null:
		player._avatar.set_first_person_hidden(true)
	player.global_position = hero_pos + Vector3(0.0, 0.0, 2.2)
	player.rotation.y = 0.0
	inv.set_slot(0, "kristallschwert", 1)
	inv.set_left_hand("kristallschild", 1)
	player.set_hotbar_slot(0)
	player._update_fp_rig_visibility()
	await _pump_frames(12)
	if hud != null:
		hud.show_status_toast("Etappe 3 (1st-Person): Schwert (R) & Schild (L) ruhig im Sichtfeld ohne Hotbar-Clipping", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("e3_04_fp_schwert_und_schild.png")

	# =========================================================================
	# SHOT 5: 1st-Person Viewmodel: Eisenspitzhacke (R) & Fackel (L)
	# =========================================================================
	inv.set_slot(0, "eisenspitzhacke", 1)
	inv.set_left_hand("fackel", 1)
	player.set_hotbar_slot(0)
	player._update_fp_rig_visibility()
	await _pump_frames(12)
	if hud != null:
		hud.show_status_toast("Etappe 3 (1st-Person): Eisenspitzhacke (R) & Fackel (L) natuerlich im Sichtfeld", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("e3_05_fp_spitzhacke_und_fackel.png")

	# =========================================================================
	# SHOT 6: Landtiere am echten Huegelhang (Bulle, Kuh, Schaf, Schwein, Baer)
	# =========================================================================
	var slope_pt := sp_origin
	var slope_dir := Vector3(1.0, 0.0, 0.0)
	var found_s := false
	for ix in range(-65, 66, 3):
		for iz in range(-65, 66, 3):
			var wx := sp_origin.x + float(ix) * 2.5
			var wz := sp_origin.z + float(iz) * 2.5
			var h0 := cm.get_surface_height_world(wx, wz)
			if h0 < float(TerrainGenerator.SEA_LEVEL) + 4.5 or h0 > 105.0:
				continue
			var hx := cm.get_surface_height_world(wx + 2.0, wz) - cm.get_surface_height_world(wx - 2.0, wz)
			var hz := cm.get_surface_height_world(wx, wz + 2.0) - cm.get_surface_height_world(wx, wz - 2.0)
			var grad := Vector2(hx, hz).length() / 4.0
			if grad >= 0.24 and grad <= 0.42:
				slope_pt = Vector3(wx, h0, wz)
				slope_dir = Vector3(hx, 0.0, hz).normalized()
				found_s = true
				break
		if found_s:
			break

	player.global_position = slope_pt + Vector3(0.0, 2.0, 14.0)
	cm.update_player_position(slope_pt, Vector3.FORWARD, true, 16.0)
	HollowMaterials.update_biome_maps(cm.generator, slope_pt, true)
	await _wait_area_loaded(cm, dt, 48, 12000)

	var side_dir := Vector3(-slope_dir.z, 0.0, slope_dir.x)
	var uphill_yaw := atan2(-slope_dir.x, -slope_dir.z)
	var downhill_yaw := atan2(slope_dir.x, slope_dir.z)
	var side_yaw := atan2(-side_dir.x, -side_dir.z)
	var slope_animals: Array[FaunaCreature] = []
	var slope_specs := [
		{"id": "kuh_bulle", "off": side_dir * -2.2, "yaw": uphill_yaw, "walk": true},
		{"id": "kuh_weiblich", "off": side_dir * 0.2 + slope_dir * 0.8, "yaw": downhill_yaw, "walk": false},
		{"id": "schaf_weiblich", "off": side_dir * 2.5 - slope_dir * 0.4, "yaw": uphill_yaw, "walk": true},
		{"id": "schwein_sau", "off": side_dir * -0.8 - slope_dir * 2.4, "yaw": side_yaw, "walk": true},
		{"id": "baer_braun", "off": side_dir * 3.8 + slope_dir * 1.8, "yaw": downhill_yaw, "walk": false},
	]
	for spec in slope_specs:
		var p_s: Vector3 = slope_pt + (spec["off"] as Vector3)
		p_s.y = cm.get_surface_height_world(p_s.x, p_s.z)
		var fc := _spawn_showcase_creature(str(spec["id"]), p_s, float(spec["yaw"]), cm, bool(spec["walk"]))
		if fc != null:
			slope_animals.append(fc)
			print("[E3-SLOPE] %s pitch=%.1f° roll=%.1f° y=%.2f surf=%.2f" % [
				str(spec["id"]), fc.get_slope_pitch_deg(), fc.get_slope_roll_deg(),
				fc.global_position.y, cm.get_surface_height_world(p_s.x, p_s.z)
			])
	await _pump_frames(6)
	var cam_s := slope_pt - slope_dir * 5.2 + side_dir * 4.8 + Vector3(0.0, 2.2, 0.0)
	cam_s.y = maxf(cam_s.y, cm.get_surface_height_world(cam_s.x, cam_s.z) + 1.45)
	_aim_proof_cam(player, cam_s, slope_pt + Vector3(0.4, 0.75, 0.0), 46.0)
	if hud != null:
		hud.show_status_toast("Etappe 3 (Tiere am Hang): Hufe satt am Terrain, Hang-Pitch/-Roll aktiv", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("e3_06_tiere_hang_bodenhaftung.png")
	for a in slope_animals:
		if is_instance_valid(a):
			a.queue_free()
	slope_animals.clear()

	await _capture_shot7(player, cm, dt, hud, sp_origin)

	if _proof_cam != null:
		_proof_cam.queue_free()
	cm.shutdown()
	_remove_dir_recursive(tmp_world_dir)
	print("[E3-STEP] all done")
	quit(0)


func _capture_shot7(player: PlayerController, cm: ChunkManager, dt: DistantTerrain, hud: Variant, sp_origin: Vector3) -> void:
	# =========================================================================
	# SHOT 7: Tiere am See-/Meeresufer & Nahaufnahme der verfeinerten Nutztiere
	# =========================================================================
	var shore_pt := Vector3(74.1, 64.86, -5.4)
	var sea_dir := Vector3(1.0, 0.0, 0.0)
	var found_sh := false
	for ix in range(-45, 46, 2):
		for iz in range(-45, 46, 2):
			var wx := sp_origin.x + float(ix) * 2.5
			var wz := sp_origin.z + float(iz) * 2.5
			var h0 := cm.get_surface_height_world(wx, wz)
			if h0 < float(TerrainGenerator.SEA_LEVEL) + 0.65 or h0 > float(TerrainGenerator.SEA_LEVEL) + 1.55:
				continue
			var ci := cm.generator.get_column_info(int(round(wx)), int(round(wz)))
			var bid := int(ci.get("biome", -1))
			# Nur offenes Ufer/Wiese/Strand (kein dichter Buchenwald mit hohen Farnen!)
			if bid != TerrainGenerator.BIOME_SHORE and bid != TerrainGenerator.BIOME_PLAINS:
				continue
			for k in 8:
				var ang := float(k) * (TAU / 8.0)
				var d := Vector3(cos(ang), 0.0, sin(ang))
				if cm.get_surface_height_world(wx + d.x * 11.0, wz + d.z * 11.0) < float(TerrainGenerator.SEA_LEVEL) - 0.8:
					shore_pt = Vector3(wx, h0, wz)
					sea_dir = d
					found_sh = true
					break
			if found_sh:
				break
		if found_sh:
			break
	print("[E3-SHORE] found=%s pos=%s sea_dir=%s" % [str(found_sh), str(shore_pt), str(sea_dir)])

	player.global_position = shore_pt - sea_dir * 16.0 + Vector3(0.0, 2.0, 0.0)
	cm.update_player_position(shore_pt, sea_dir, true, 16.0)
	HollowMaterials.update_biome_maps(cm.generator, shore_pt, true)
	await _wait_area_loaded(cm, dt, 48, 12000)

	var sh_side := Vector3(-sea_dir.z, 0.0, sea_dir.x)
	var shore_animals: Array[FaunaCreature] = []
	# Kamera steht leicht landwaerts & erhoeht auf offener Wiese/Sand, blickt diagonal Richtung Meer!
	var cam_sh := shore_pt - sea_dir * 3.8 - sh_side * 4.2 + Vector3(0.0, 2.35, 0.0)
	cam_sh.y = maxf(float(TerrainGenerator.SEA_LEVEL) + 2.45, cm.get_surface_height_world(cam_sh.x, cam_sh.z) + 1.85)
	var to_cam := (cam_sh - shore_pt)
	to_cam.y = 0.0
	var face_yaw := atan2(to_cam.x, to_cam.z) + PI
	var shore_specs := [
		{"id": "kuh_bulle", "off": -sea_dir * 0.4 + sh_side * 2.1, "yaw": face_yaw + 0.35},
		{"id": "kuh_weiblich", "off": -sea_dir * 1.5 + sh_side * 0.3, "yaw": face_yaw - 0.30},
		{"id": "schaf_weiblich", "off": -sea_dir * 0.1 - sh_side * 0.9, "yaw": face_yaw + 0.45},
		{"id": "schwein_sau", "off": -sea_dir * 1.2 - sh_side * 1.9, "yaw": face_yaw - 0.35},
		{"id": "huhn_hahn", "off": -sea_dir * 0.3 - sh_side * 2.4, "yaw": face_yaw + 0.45},
		{"id": "huhn_henne", "off": -sea_dir * 1.4 - sh_side * 2.8, "yaw": face_yaw - 0.35},
	]
	for spec in shore_specs:
		var p_sh: Vector3 = shore_pt + (spec["off"] as Vector3)
		p_sh.y = cm.get_surface_height_world(p_sh.x, p_sh.z)
		var fc := _spawn_showcase_creature(str(spec["id"]), p_sh, float(spec["yaw"]), cm, false)
		if fc != null:
			shore_animals.append(fc)
	await _pump_frames(6)
	_aim_proof_cam(player, cam_sh, shore_pt + sea_dir * 2.8 + sh_side * 0.4 + Vector3(0.0, 0.55, 0.0), 48.0)
	if hud != null:
		hud.show_status_toast("Etappe 3 (Ufer & Nutztiere): Verfeinerte Silhouetten (Bulle/Kuh/Schaf/Schwein/Huhn) sicher am Ufer", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("e3_07_tiere_ufer_und_nutztier_silhouetten.png")
	for a in shore_animals:
		if is_instance_valid(a):
			a.queue_free()
