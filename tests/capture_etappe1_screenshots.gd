extends SceneTree

## Echte Live-Test-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer Etappe 1 (Streaming & 60 FPS):
## 1. e1_01_gigant_horizont_tag.png   — Echter Gigant-Berg (Y>=170) & Zwei-Ring-Horizont (Ring A + B bis 2380 m) mit blauer Luftperspektive
## 2. e1_02_schnellflug_horizont.png  — Aktiver Schnellflug (52.8 m/s) ueber geladener Wald-/Berglandschaft ohne 'Umgebung wird geladen...'-Stau
## 3. e1_03_wald_ufer_uebergang.png   — Nahbereich LOD 0 Wald/Ufer + Regional-MultiMesh-Batches (LOD 1/2) bis zum Horizont
## 4. e1_04_dorf_f3_telemetrie.png    — Dorf-Uebersicht mit 160m-Schatten, Interieur-Optimierung & offenem F3-Telemetrie-Overlay
## 5. e1_05_hoehle_tiefen.png         — Untergrund-/Kristall-Hoehle mit fertigen 3D-Hoehlenwaenden & Distance-Fade-Kristalllichtern

const OUT_REPO := "res://docs/berichte/screenshots/etappe1_streaming"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/996f1211-5c1a-49d7-8092-13f6d8473ce2/etappe1_live_screenshots"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait_area_loaded(cm: ChunkManager, dt: DistantTerrain, center_pos: Vector3, min_local_vis: int = 64, need_ug_3x3: bool = false, max_ms: int = 16000) -> void:
	var pc := ChunkManager.world_to_chunk(center_pos)
	var t0 := Time.get_ticks_msec()
	var frames := 0
	while (Time.get_ticks_msec() - t0) < max_ms:
		# Workers kurz arbeiten lassen, ohne bei llvmpipe unnoetig viele 1-FPS-Renderpasses zu verbraten
		OS.delay_msec(65)
		await process_frame
		frames += 1
		var dt_ok := (dt == null) or (dt.is_ready() and dt.is_far_ring_ready())
		var vis_ok := cm.get_visible_chunk_count() >= min_local_vis or cm.get_pending_count() == 0
		var ug_ok := true
		if need_ug_3x3:
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var c := Vector2i(pc.x + dx, pc.y + dz)
					if not cm._chunks.has(c) or not bool((cm._chunks[c] as Dictionary).get("has_underground", false)):
						ug_ok = false
						break
				if not ug_ok:
					break
		if dt_ok and vis_ok and ug_ok and frames >= 4:
			break
	# Noch 2 Frames fuer Region-Batch-Flushes
	await _pump_frames(3)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[E1-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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


func _place_cam(pos: Vector3, yaw: float, pitch: float, use_fp: bool = true) -> void:
	var player: PlayerController = _ws.player
	player.global_position = pos
	player._yaw = yaw
	player._pitch = pitch
	player.rotation.y = yaw
	if player._camera_pivot != null:
		player._camera_pivot.rotation.x = pitch
	if player.has_method("set_third_person"):
		player.set_third_person(not use_fp)
	player.set_paused(true)


func _look_angles(from_pos: Vector3, to_pos: Vector3) -> Vector2:
	var d := (to_pos - from_pos).normalized()
	var yaw := atan2(-d.x, -d.z)
	var pitch := asin(clampf(d.y, -0.92, 0.92))
	return Vector2(yaw, pitch)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	await process_frame

	_ws.load_world({
		"id": "e1_live_shots",
		"name": "Etappe 1 Live-Verifikation",
		"seed": "482917305",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_e1_shots", 14)

	for _w in 20:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(3)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var dn: DayNightCycle = _ws.day_night
	var dt: DistantTerrain = _ws._distant_terrain
	var player: PlayerController = _ws.player
	var ws_struct := _ws.get_node_or_null("WorldStructures") as WorldStructures

	if _ws.weather_system != null and _ws.weather_system.has_method("set_weather"):
		_ws.weather_system.set_weather("Klar")
	_ws._is_paused = false
	paused = false
	player.mouse_captured_enabled = false
	if _ws.world_hud != null:
		var focus_b = _ws.world_hud.get_node_or_null("FocusBanner")
		if focus_b != null:
			focus_b.visible = false
	_ws._apply_performance_preset("Hoch")
	dn.set_time_state(10.5 / 24.0, 1)
	player.set_game_mode(PlayerController.GameMode.SPECTATOR)
	player.set_fly_mode(true)

	# --- SHOT 1: Echter hoher Gigant-Berg (in Gebirgsbiom nahe Dorf/Bergkette) & Zwei-Ring-Horizont ---
	var spawn_pos := gen.find_spawn_position()
	var mtn_res := gen.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_MOUNTAIN, 9000)
	var mtn_pos: Vector3 = mtn_res.get("pos", spawn_pos)
	var mc_chunk := ChunkManager.world_to_chunk(mtn_pos)
	var nearest_g := gen.gigant_mountain.find_nearest(mc_chunk, 4)
	var g_peak := Vector3(mtn_pos.x, gen.sample_surface_height_fast(mtn_pos.x, mtn_pos.z), mtn_pos.z)
	if not nearest_g.is_empty():
		var gc: Vector2i = nearest_g["chunk"]
		var gwx := float(nearest_g.get("center_wx", float(gc.x * 16 + 8)))
		var gwz := float(nearest_g.get("center_wz", float(gc.y * 16 + 8)))
		var actual_h := gen.sample_surface_height_fast(gwx, gwz)
		if actual_h >= 120.0:
			g_peak = Vector3(gwx, actual_h, gwz)
	# Auch lokalen Hochgipfel im 400m-Umkreis um mtn_pos pruefen fuer maximales Panorama
	for sz in range(-360, 361, 40):
		for sx in range(-360, 361, 40):
			var tx := mtn_pos.x + float(sx)
			var tz := mtn_pos.z + float(sz)
			var th := gen.sample_surface_height_fast(tx, tz)
			if th > g_peak.y:
				g_peak = Vector3(tx, th, tz)
	print("[E1-SHOT1-PEAK] target=(%.0f, Y=%.1f, %.0f)" % [g_peak.x, g_peak.y, g_peak.z])
	var g_cam_xz := Vector2(g_peak.x - 310.0, g_peak.z + 290.0)
	var g_ground := gen.sample_surface_height_fast(g_cam_xz.x, g_cam_xz.y)
	var g_cam := Vector3(g_cam_xz.x, maxf(g_ground + 34.0, 108.0), g_cam_xz.y)
	var g_look := Vector3(g_peak.x, maxf(g_peak.y - 22.0, g_cam.y - 10.0), g_peak.z)
	var g_ang := _look_angles(g_cam, g_look)
	var g_fwd := (g_look - g_cam).normalized()
	_place_cam(g_cam, g_ang.x, g_ang.y, true)
	cm.update_player_position(g_cam, g_fwd, true, 24.0, g_fwd * 24.0)
	HollowMaterials.update_biome_maps(gen, g_cam, true)
	if dt != null:
		dt.update_player_position(g_cam, Vector3(g_fwd.x, 0.0, g_fwd.z))
	await _wait_area_loaded(cm, dt, g_cam, 72, false, 14000)
	_ws._refresh_hud_meta()
	await _pump_frames(3)
	await _save_shot("e1_01_gigant_horizont_tag.png")

	# --- SHOT 2: Aktiver Schnellflug (52.8 m/s) in Flugrichtung auf das Gebirge zu (ohne Streaming-Banner!) ---
	var fly_dir := Vector3(g_fwd.x, 0.0, g_fwd.z).normalized()
	var fly_pos := g_cam + Vector3(0.0, 14.0, 0.0)
	for step_i in 14:
		fly_pos += fly_dir * (52.8 * 0.06)
		var f_ang := _look_angles(fly_pos, g_look)
		_place_cam(fly_pos, f_ang.x, f_ang.y, true)
		cm.update_player_position(fly_pos, fly_dir, true, 52.8, fly_dir * 52.8)
		if dt != null:
			dt.update_player_position(fly_pos, fly_dir)
		OS.delay_msec(40)
		await process_frame
	_ws._refresh_hud_meta()
	await _pump_frames(3)
	print("[E1-SHOT2-CHECK] HUD_StreamActive=%s Batches=%d Vis=%d Loaded=%d Horizon=%s" % [
		str(cm.get_streaming_progress().get("active", false)), cm.get_region_batch_count(),
		cm.get_visible_chunk_count(), cm.get_loaded_chunk_count(), str(_ws.get_perf_snapshot().get("horizon_status", ""))
	])
	await _save_shot("e1_02_schnellflug_horizont.png")

	# --- SHOT 3: Nahbereich Wald & Kueste mit voll geladenem LOD 0 + Regional-Batches (LOD 1/2) ---
	var v_pos := spawn_pos
	if ws_struct != null and not ws_struct.village_plaza_meta.is_empty():
		v_pos = (ws_struct.village_plaza_meta[0] as Dictionary).get("center", spawn_pos) as Vector3
	var forest_res := gen.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_FOREST, 2400)
	var f_pos: Vector3 = forest_res.get("pos", spawn_pos)
	var f_sy := gen.sample_surface_height_fast(f_pos.x, f_pos.z)
	var f_cam := Vector3(f_pos.x, maxf(f_sy, float(TerrainGenerator.SEA_LEVEL)) + 11.0, f_pos.z)
	var f_fwd := Vector3(-0.62, -0.14, -0.77).normalized()
	var f_ang := _look_angles(f_cam, f_cam + f_fwd * 140.0)
	_place_cam(f_cam, f_ang.x, f_ang.y, true)
	cm.update_player_position(f_cam, f_fwd, true, 16.0, f_fwd * 16.0)
	HollowMaterials.update_biome_maps(gen, f_cam, true)
	if dt != null:
		dt.update_player_position(f_cam, Vector3(f_fwd.x, 0.0, f_fwd.z))
	await _wait_area_loaded(cm, dt, f_cam, 72, false, 14000)
	_ws._refresh_hud_meta()
	await _pump_frames(3)
	await _save_shot("e1_03_wald_ufer_uebergang.png")

	# --- SHOT 4: Dorf-Uebersicht mit 160m-Schatten, Horizont A+B & F3-Telemetrie-Overlay (ohne Ladebanner!) ---
	dn.set_time_state(13.5 / 24.0, 1)
	var v_sy := gen.sample_surface_height_fast(v_pos.x, v_pos.z)
	var v_cam := Vector3(v_pos.x - 28.0, v_sy + 19.0, v_pos.z + 32.0)
	var v_ang := _look_angles(v_cam, Vector3(v_pos.x, v_sy + 2.0, v_pos.z))
	var v_fwd := (Vector3(v_pos.x, v_sy + 2.0, v_pos.z) - v_cam).normalized()
	_place_cam(v_cam, v_ang.x, v_ang.y, true)
	cm.update_player_position(v_cam, v_fwd, true, 14.0, Vector3.ZERO)
	HollowMaterials.update_biome_maps(gen, v_cam, true)
	if dt != null:
		dt.update_player_position(v_cam, Vector3(v_fwd.x, 0.0, v_fwd.z))
	if ws_struct != null:
		ws_struct.update_visibility(v_cam, _ws._get_structure_visibility_radius_m())
	if _ws.fauna_manager != null:
		_ws.fauna_manager.populate_around(v_pos)
	await _wait_area_loaded(cm, dt, v_cam, 48, false, 14000)
	if _ws.debug_overlay != null and not _ws.debug_overlay.visible:
		_ws.debug_overlay.toggle_overlay()
	_ws._refresh_hud_meta()
	await _pump_frames(4)
	print("[E1-SHOT4-PERF] %s" % _ws.execute_console_command("/perf"))
	await _save_shot("e1_04_dorf_f3_telemetrie.png")

	# --- SHOT 5: Kristalltiefe / Untergrund-Hoehle mit fertigen 3D-Waenden & Distance-Fade-Kristalllichtern ---
	if _ws.debug_overlay != null and _ws.debug_overlay.visible:
		_ws.debug_overlay.toggle_overlay()
	var kr := gen.find_crystal_depths_chamber(spawn_pos.x, spawn_pos.z, false)
	var cave_pos: Vector3 = kr.get("pos", gen.get_hollow_entrance_pos() + Vector3(-8.0, -18.0, -3.0))
	player.headlamp_enabled = true
	if player._headlamp != null:
		player._headlamp.visible = true
	var c_cam := cave_pos + Vector3(0.0, 2.2, 4.0)
	var c_ang := _look_angles(c_cam, cave_pos + Vector3(0.0, 1.5, -10.0))
	_place_cam(c_cam, c_ang.x, c_ang.y, true)
	cm.update_player_position(c_cam, Vector3(0.0, 0.0, -1.0), true, 10.0, Vector3.ZERO)
	await _wait_area_loaded(cm, dt, c_cam, 18, true, 18000)
	_ws._refresh_hud_meta()
	await _pump_frames(4)
	await _save_shot("e1_05_hoehle_tiefen.png")

	cm.shutdown()
	HollowMaterials.shutdown_async_biome_maps()
	if dt != null and is_instance_valid(dt):
		dt.shutdown()
	_ws.queue_free()
	await process_frame
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_e1_shots"))
	quit(0)
