extends SceneTree

## Echte Live-Test-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer Etappe 1B (60-FPS-Haertung):
## 1. e1b_01_hochland_tag_f3.png          — Hochland (Seed 482917305) bei Tageslicht mit F3-Telemetrie
## 2. e1b_02_wueste_sandgebirge_f3.png    — Wueste (Sandgebirge) mit Meshopt-LOD-Kakteen/Bueschen & F3
## 3. e1b_03_dorf_gebatcht_f3.png         — Dorf mit Lazy-Visual-Batching (Gebaeude/Tueren/Interieurs) & Bewohnern + F3
## 4. e1b_04_schnellflug_horizont_f3.png  — Aktiver Schnellflug (52.8 m/s) ohne Nachlade-Patchwork & F3
## 5. e1b_05_untergrund_kristalltiefe_f3.png — Kristalltiefe mit Oberflaechen-Okklusion, schnellem Hoehlenwasser & F3

const OUT_REPO := "res://docs/berichte/screenshots/etappe1b_60fps"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/996f1211-5c1a-49d7-8092-13f6d8473ce2/etappe1b_live_screenshots"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait_area_loaded(cm: ChunkManager, dt: DistantTerrain, center_pos: Vector3, min_local_vis: int = 48, need_ug_3x3: bool = false, max_ms: int = 16000) -> void:
	var pc := ChunkManager.world_to_chunk(center_pos)
	var t0 := Time.get_ticks_msec()
	var frames := 0
	while (Time.get_ticks_msec() - t0) < max_ms:
		OS.delay_msec(60)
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
	await _pump_frames(4)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[E1B-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d | %s" % [
		fname, e1, e2, img.get_width(), img.get_height(), _ws.execute_console_command("/perf")
	])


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
		"id": "e1b_live_shots",
		"name": "Etappe 1B 60-FPS Live-Verifikation",
		"seed": "482917305",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_e1b_shots", 14)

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
	dn.set_time_state(11.0 / 24.0, 1)
	player.set_game_mode(PlayerController.GameMode.SPECTATOR)
	player.set_fly_mode(true)
	if _ws.debug_overlay != null and not _ws.debug_overlay.visible:
		_ws.debug_overlay.toggle_overlay()

	# --- SHOT 1: Hochland (Spawn-Umgebung Seed 482917305) bei Tageslicht mit F3-Telemetrie ---
	var spawn_pos := gen.find_spawn_position()
	var h_sy := gen.sample_surface_height_fast(spawn_pos.x, spawn_pos.z)
	var h_cam := Vector3(spawn_pos.x, h_sy + 4.5, spawn_pos.z)
	var h_look := Vector3(spawn_pos.x - 140.0, h_sy + 12.0, spawn_pos.z - 160.0)
	var h_ang := _look_angles(h_cam, h_look)
	var h_fwd := (h_look - h_cam).normalized()
	_place_cam(h_cam, h_ang.x, h_ang.y, true)
	cm.update_player_position(h_cam, h_fwd, false, 6.0, Vector3.ZERO)
	HollowMaterials.update_biome_maps(gen, h_cam, true)
	if dt != null:
		dt.update_player_position(h_cam, Vector3(h_fwd.x, 0.0, h_fwd.z))
	if ws_struct != null:
		ws_struct.update_visibility(h_cam, _ws._get_structure_visibility_radius_m())
	await _wait_area_loaded(cm, dt, h_cam, 64, false, 14000)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(4)
	await _save_shot("e1b_01_hochland_tag_f3.png")

	# --- SHOT 2: Wueste (Sandgebirge) mit extrahierten Meshopt-LOD-Kakteen/Bueschen & F3 ---
	var desert_pos := spawn_pos
	for lk in ws_struct.landmarks.keys():
		if str(lk).contains("sandgebirge"):
			desert_pos = (ws_struct.landmarks[lk] as Vector3) + Vector3(95.0, 0.0, 95.0)
			break
	var d_sy := gen.sample_surface_height_fast(desert_pos.x, desert_pos.z)
	var d_cam := Vector3(desert_pos.x, d_sy + 6.5, desert_pos.z)
	var d_look := Vector3(desert_pos.x - 120.0, d_sy + 8.0, desert_pos.z - 140.0)
	var d_ang := _look_angles(d_cam, d_look)
	var d_fwd := (d_look - d_cam).normalized()
	_place_cam(d_cam, d_ang.x, d_ang.y, true)
	cm.update_player_position(d_cam, d_fwd, false, 6.0, Vector3.ZERO)
	HollowMaterials.update_biome_maps(gen, d_cam, true)
	if dt != null:
		dt.update_player_position(d_cam, Vector3(d_fwd.x, 0.0, d_fwd.z))
	if ws_struct != null:
		ws_struct.update_visibility(d_cam, _ws._get_structure_visibility_radius_m())
	await _wait_area_loaded(cm, dt, d_cam, 64, false, 14000)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(4)
	await _save_shot("e1b_02_wueste_sandgebirge_f3.png")

	# --- SHOT 3: Dorf mit Lazy-Visual-Batching, gebatchten Tueren/Interieurs, Bewohnern & F3 ---
	dn.set_time_state(13.5 / 24.0, 1)
	var v_pos := spawn_pos
	if ws_struct != null and not ws_struct.village_plaza_meta.is_empty():
		v_pos = (ws_struct.village_plaza_meta[0] as Dictionary).get("center", spawn_pos) as Vector3
	var v_sy := gen.sample_surface_height_fast(v_pos.x, v_pos.z)
	var v_cam := Vector3(v_pos.x - 24.0, v_sy + 16.0, v_pos.z + 28.0)
	var v_ang := _look_angles(v_cam, Vector3(v_pos.x, v_sy + 2.0, v_pos.z))
	var v_fwd := (Vector3(v_pos.x, v_sy + 2.0, v_pos.z) - v_cam).normalized()
	_place_cam(v_cam, v_ang.x, v_ang.y, true)
	cm.update_player_position(v_cam, v_fwd, false, 6.0, Vector3.ZERO)
	HollowMaterials.update_biome_maps(gen, v_cam, true)
	if dt != null:
		dt.update_player_position(v_cam, Vector3(v_fwd.x, 0.0, v_fwd.z))
	if ws_struct != null:
		ws_struct.update_visibility(v_cam, _ws._get_structure_visibility_radius_m())
	if _ws.fauna_manager != null:
		_ws.fauna_manager.populate_around(v_pos)
	await _wait_area_loaded(cm, dt, v_cam, 48, false, 14000)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(4)
	await _save_shot("e1b_03_dorf_gebatcht_f3.png")

	# --- SHOT 4: Aktiver Schnellflug (52.8 m/s) in SURFACE_OVERVIEW mit nahtlosem Horizont & F3 ---
	dn.set_time_state(10.5 / 24.0, 1)
	var fly_dir := Vector3(0.0, 0.0, -1.0)
	var fly_pos := Vector3(spawn_pos.x, h_sy + 42.0, spawn_pos.z)
	var fly_look := fly_pos + Vector3(0.0, -18.0, -240.0)
	for _step in 16:
		fly_pos += fly_dir * (52.8 * 0.06)
		fly_look = fly_pos + Vector3(0.0, -18.0, -240.0)
		var f_ang := _look_angles(fly_pos, fly_look)
		_place_cam(fly_pos, f_ang.x, f_ang.y, true)
		cm.update_player_position(fly_pos, fly_dir, true, 52.8, fly_dir * 52.8)
		if dt != null:
			dt.update_player_position(fly_pos, fly_dir)
		OS.delay_msec(40)
		await process_frame
	if ws_struct != null:
		ws_struct.update_visibility(fly_pos, _ws._get_structure_visibility_radius_m())
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(4)
	await _save_shot("e1b_04_schnellflug_horizont_f3.png")

	# --- SHOT 5: Kristalltiefe / Untergrund mit aktiver Oberflaechen-Okklusion & F3 ---
	var kr := gen.find_crystal_depths_chamber(spawn_pos.x, spawn_pos.z, false)
	var cave_pos: Vector3 = kr.get("pos", Vector3(spawn_pos.x, 22.0, spawn_pos.z))
	player.headlamp_enabled = true
	if player._headlamp != null:
		player._headlamp.visible = true
	var c_cam := cave_pos + Vector3(0.0, 2.2, 4.0)
	var c_ang := _look_angles(c_cam, cave_pos + Vector3(0.0, 1.5, -10.0))
	_place_cam(c_cam, c_ang.x, c_ang.y, true)
	cm.update_player_position(c_cam, Vector3(0.0, 0.0, -1.0), true, 10.0, Vector3.ZERO)
	_ws._update_underwater_mood()
	if ws_struct != null:
		ws_struct.update_visibility(c_cam, _ws._get_structure_visibility_radius_m())
	await _wait_area_loaded(cm, dt, c_cam, 18, true, 18000)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(4)
	print("[E1B-SHOT5-UG] ug_occl=%s sun_vis=%s" % [str(cm.is_underground_occluded()), str(_ws.sun_moon_light.visible)])
	await _save_shot("e1b_05_untergrund_kristalltiefe_f3.png")

	cm.shutdown()
	HollowMaterials.shutdown_async_biome_maps()
	if dt != null and is_instance_valid(dt):
		dt.shutdown()
	_ws.queue_free()
	await process_frame
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_e1b_shots"))
	quit(0)
