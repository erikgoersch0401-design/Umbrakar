extends SceneTree

## Echte Live-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer v0.57.0 (Etappe 1):
## 1. v057_01_draufsicht_bucht_werkzeuge_pbr.png (Seed 774411, 1:1 Vergleich zu v055_01)
## 2. v057_02_dorf_beleuchtung_agx_schatten.png (Seed 482917305, Dorf-Uebersicht mit AgX/SSIL/Schatten)
## 3. v057_03_ufer_wasser_brechung_schaum.png (Ufer nah: Screen-Space-Brechung, Absorption & Schaum)
## 4. v057_04_wald_foliage_gras_nah.png (Wald & 6-Karten-Grasbueschel mit Root-AO & Krone-Normalen)
## 5. v057_05_werkzeuge_fackel_axt_nah.png (1st-Person Fackel & Steinaxt in warmer Abenddaemmerung)

const OUT_REPO := "res://docs/berichte/screenshots/v057"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/8faf4804-1491-4d31-92ce-78a9ec3ceecb/v057_live_screenshots"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait_streaming_settled(cm: ChunkManager, max_frames: int = 18) -> void:
	for i in max_frames:
		await process_frame
		var sp := cm.get_streaming_progress()
		if not bool(sp.get("active", true)) and i >= 3:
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


func _load_world_seed(tag: String, seed_str: String, init_radius: int) -> void:
	if _ws != null:
		if _ws.chunk_manager != null:
			_ws.chunk_manager.shutdown()
		_ws.free()
		_ws = null
		await process_frame
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v057 Live-Verifikation",
		"seed": seed_str,
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_" + tag, init_radius)

	for _w in 20:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(2)

	var fm: FaunaManager = _ws.fauna_manager
	if fm != null:
		fm.set_process(false)
	if _ws.weather_system != null and _ws.weather_system.has_method("set_weather"):
		_ws.weather_system.set_weather("Klar")
	_ws._is_paused = false
	paused = false
	if _ws.world_hud != null:
		var focus_b = _ws.world_hud.get_node_or_null("FocusBanner")
		if focus_b != null:
			focus_b.visible = false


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


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var mode_village := OS.get_cmdline_user_args().has("--village") or OS.get_cmdline_args().has("--village")

	if not mode_village:
		# === WELT 1: Seed 774411 (1:1 Vorher/Nachher zu v055_01 + Ufer + Wald + Werkzeuge) ===
		await _load_world_seed("v057_w1", "774411", 6)
		var cm: ChunkManager = _ws.chunk_manager
		var gen: TerrainGenerator = cm.generator
		var dn: DayNightCycle = _ws.day_night
		var player: PlayerController = _ws.player

		dn.set_time_state(10.5 / 24.0, 1)
		_ws._apply_performance_preset("Hoch")

		# SHOT 1: Exakter 1:1-Vergleich zu v055_01 (Wald-Draufsicht auf Bucht + Werkzeuge)
		var forest_res := gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_FOREST, 2400)
		var f_pos: Vector3 = forest_res.get("pos", gen.find_spawn_position())
		var f_sy := gen.get_surface_height_smooth(f_pos.x, f_pos.z)
		var overview_pos := Vector3(f_pos.x, f_sy + 26.0, f_pos.z)
		player.set_game_mode(PlayerController.GameMode.SPECTATOR)
		_place_cam(overview_pos, -0.55, -0.44, true)
		cm.update_player_position(overview_pos, -player.global_transform.basis.z, true, 24.0)
		HollowMaterials.update_biome_maps(gen, overview_pos, true)
		await _wait_streaming_settled(cm, 18)
		await _pump_frames(3)
		await _save_shot("v057_01_draufsicht_bucht_werkzeuge_pbr.png")

		# SHOT 3: Ufer nah (Brechung, Tiefenabsorption & organischer Schaum)
		var shore_res := gen.find_nearest_biome(f_pos.x, f_pos.z, TerrainGenerator.BIOME_SHORE, 3200)
		var sh_pos: Vector3 = shore_res.get("pos", f_pos)
		# Finde exakte Uferlinie nahe SEA_LEVEL
		var best_water_pt := sh_pos
		var best_err := 999.0
		var sea_dir := Vector3(0.0, 0.0, -1.0)
		for rz in range(-64, 65, 4):
			for rx in range(-64, 65, 4):
				var wx := sh_pos.x + float(rx)
				var wz := sh_pos.z + float(rz)
				var h := gen.get_surface_height_smooth(wx, wz)
				var err := absf(h - (float(TerrainGenerator.SEA_LEVEL) + 0.6))
				if err < best_err:
					for dir_c in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
						var wh := gen.get_surface_height_smooth(wx + dir_c.x * 12.0, wz + dir_c.y * 12.0)
						if wh < float(TerrainGenerator.SEA_LEVEL) - 1.2:
							best_err = err
							best_water_pt = Vector3(wx, maxf(h, float(TerrainGenerator.SEA_LEVEL)) + 2.6, wz)
							sea_dir = Vector3(dir_c.x, 0.0, dir_c.y)
							break
		var shore_yaw := atan2(-sea_dir.x, -sea_dir.z)
		_place_cam(best_water_pt, shore_yaw, -0.32, true)
		cm.update_player_position(best_water_pt, -player.global_transform.basis.z, true, 3.0)
		HollowMaterials.update_biome_maps(gen, best_water_pt, true)
		await _wait_streaming_settled(cm, 16)
		await _pump_frames(3)
		await _save_shot("v057_03_ufer_wasser_brechung_schaum.png")

		# SHOT 4: Wald & Grasbueschel nah (Root-AO, Krone-Normalen, Backlight, Rinde)
		var forest_ground := Vector3(f_pos.x + 2.0, f_sy + 1.8, f_pos.z + 2.0)
		_place_cam(forest_ground, -0.45, -0.10, true)
		cm.update_player_position(forest_ground, -player.global_transform.basis.z, false, 1.8)
		HollowMaterials.update_biome_maps(gen, forest_ground, true)
		await _wait_streaming_settled(cm, 14)
		await _pump_frames(3)
		await _save_shot("v057_04_wald_foliage_gras_nah.png")

		# SHOT 5: 1st-Person Werkzeuge (Fackel links + Steinaxt rechts) in warmer Daemmerung ueber freiem Ufer
		dn.set_time_state(19.2 / 24.0, 1)
		await _pump_frames(2)
		var dusk_ground := Vector3(best_water_pt.x, best_water_pt.y + 0.6, best_water_pt.z)
		_place_cam(dusk_ground, shore_yaw, -0.14, true)
		await _pump_frames(3)
		await _save_shot("v057_05_werkzeuge_fackel_axt_nah.png")

		cm.shutdown()
		_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_v057_w1"))
	else:
		# === WELT 2: Seed 482917305 (Dorf-Uebersicht mit AgX, SSIL, Schatten & Wasser) ===
		await _load_world_seed("v057_w2", "482917305", 6)
		var cm2: ChunkManager = _ws.chunk_manager
		var gen2: TerrainGenerator = cm2.generator
		var dn2: DayNightCycle = _ws.day_night
		var player2: PlayerController = _ws.player
		var ws_struct := _ws.get_node_or_null("WorldStructures") as WorldStructures

		dn2.set_time_state(13.5 / 24.0, 1)
		_ws._apply_performance_preset("Hoch")

		var v_pos := gen2.find_spawn_position()
		if ws_struct != null and not ws_struct.village_centers.is_empty():
			var vc: Vector2 = ws_struct.village_centers[0]
			v_pos = Vector3(vc.x, gen2.get_surface_height_smooth(vc.x, vc.y), vc.y)
		var v_sy := gen2.get_surface_height_smooth(v_pos.x, v_pos.z)
		var cam_v := Vector3(v_pos.x - 32.0, v_sy + 21.0, v_pos.z + 36.0)
		var look_dir := (Vector3(v_pos.x, v_sy + 2.0, v_pos.z) - cam_v).normalized()
		var vyaw := atan2(-look_dir.x, -look_dir.z)
		var vpitch := asin(clampf(look_dir.y, -0.95, 0.95))
		player2.set_game_mode(PlayerController.GameMode.SPECTATOR)
		_place_cam(cam_v, vyaw, vpitch, true)
		cm2.update_player_position(cam_v, look_dir, true, 21.0)
		HollowMaterials.update_biome_maps(gen2, cam_v, true)
		await _wait_streaming_settled(cm2, 18)
		await _pump_frames(3)
		await _save_shot("v057_02_dorf_beleuchtung_agx_schatten.png")

		cm2.shutdown()
		_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_v057_w2"))

	quit(0)
