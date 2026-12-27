extends SceneTree

## Echte Live-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer v0.55.0:
## 1. v055_01_draufsicht_einheitliches_laden.png
##    Draufsicht im Flugmodus (SURFACE_OVERVIEW): Terrain + 100% Baeume + Buesche + Felsen + Gras
##    ueber den gesamten sichtbaren Horizont gleichzeitig geladen + F3-Overlay zeigt Lade-Ebene: Oberflaeche (Draufsicht).
## 2. v055_02_f3_topografie_minimap_echte_optik.png
##    Kuesten-/Sandgebirge-Uebergang mit geoeffneter F3-Topografie-Minimap (96x96 hoehenschattierte
##    echte Biom-Farben, Kuestentiefe, Dorf- & Hollow-Marker, drehender Blickrichtungspfeil).
## 3. v055_03_f1_konsole_list_und_spielmodus.png
##    F1-Konsole mit /list (inkl. /spielmodus <survival|kreativ|spectator>) + ausgefuehrtem
##    /spielmodus kreativ + [KREATIV]-Badge im HUD + unendlichen Hotbar-Slots.
## 4. v055_04_kreativ_inventar_katalog_unendlich.png
##    Inventar ([I]) im Kreativ-Modus mit Unendlich-Symbolen und blauem Umbrakar-Kreativ-Katalog.

const OUT_REPO := "res://docs/berichte/screenshots/v055"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/587ed8ad-8140-4ac3-b82a-4242811ff14a/v055_live_screenshots"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait_streaming_settled(cm: ChunkManager, max_frames: int = 28) -> void:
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
	print("[V055-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var part2_only := OS.get_cmdline_user_args().has("--part2") or OS.get_cmdline_args().has("--part2")
	var init_radius := 4 if part2_only else 7

	var tag := "v055_live"
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v055 Live-Verifikation",
		"seed": "774411",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_" + tag, init_radius)

	for _w in 20:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(3)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var player: PlayerController = _ws.player
	var fm: FaunaManager = _ws.fauna_manager
	var dn: DayNightCycle = _ws.day_night
	var dbg: DebugOverlay = _ws.debug_overlay
	var console: DevConsole = _ws.dev_console
	var inv_panel: InventoryPanel = _ws.inventory_panel

	if fm != null:
		fm.set_process(false)
	if dn != null:
		dn.time_of_day = 10.5 / 24.0 # klarer sonniger Vormittag
	if _ws.weather_system != null and _ws.weather_system.has_method("set_weather"):
		_ws.weather_system.set_weather("Klar")
	_ws._is_paused = false
	paused = false
	if _ws.world_hud != null:
		var focus_b = _ws.world_hud.get_node_or_null("FocusBanner")
		if focus_b != null:
			focus_b.visible = false

	var ws_struct := _ws.get_node_or_null("WorldStructures")
	var s_pos := gen.find_spawn_position()
	var s_sy := gen.get_surface_height_smooth(s_pos.x, s_pos.z)

	if not part2_only:
		# --- SHOT 1: Draufsicht (SURFACE_OVERVIEW) mit einheitlichem Laden ueber gesamten Horizont ---
		var forest_res := gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_FOREST, 2400)
		var f_pos: Vector3 = forest_res.get("pos", s_pos)
		var f_sy := gen.get_surface_height_smooth(f_pos.x, f_pos.z)
		var overview_pos := Vector3(f_pos.x, f_sy + 26.0, f_pos.z)

		player.set_game_mode(PlayerController.GameMode.SPECTATOR)
		player.global_position = overview_pos
		player._yaw = -0.55
		player._pitch = -0.44
		player.rotation.y = player._yaw
		if player._camera_pivot != null:
			player._camera_pivot.rotation.x = player._pitch
		if player.has_method("set_third_person"):
			player.set_third_person(false)
		player.set_paused(true)
		cm.update_player_position(overview_pos, -player.global_transform.basis.z, true, 24.0)
		HollowMaterials.update_biome_maps(gen, overview_pos, true)
		await _wait_streaming_settled(cm, 26)
		await _pump_frames(3)

		if dbg != null:
			dbg.visible = true
			var v_pos_arr: Array[Vector3] = []
			if ws_struct != null and ws_struct.has_method("get_village_positions"):
				v_pos_arr = ws_struct.get_village_positions()
			dbg.update_state(gen, ChunkManager.world_to_chunk(overview_pos), float(TerrainGenerator.SEA_LEVEL), "Ebbe", cm.get_loaded_chunk_count(), cm.get_pending_count(), "Hoch", cm.target_render_distance, overview_pos, 1.0, "Klar", player.rotation.y, v_pos_arr, cm.get_stream_layer_mode_name())
		await _pump_frames(3)
		await _save_shot("v055_01_draufsicht_einheitliches_laden.png")

		# --- SHOT 2: Kuesten-/Strand-Uebergang mit F3-Topografie-Minimap (echte Biom-Optik) ---
		var shore_res := gen.find_nearest_biome(f_pos.x, f_pos.z, TerrainGenerator.BIOME_SHORE, 3200)
		s_pos = shore_res.get("pos", f_pos)
		s_sy = gen.get_surface_height_smooth(s_pos.x, s_pos.z)
		var shore_cam_pos := Vector3(s_pos.x, maxf(s_sy, float(TerrainGenerator.SEA_LEVEL)) + 16.0, s_pos.z)
		player.global_position = shore_cam_pos
		player._yaw = 0.65
		player._pitch = -0.34
		player.rotation.y = player._yaw
		if player._camera_pivot != null:
			player._camera_pivot.rotation.x = player._pitch
		cm.update_player_position(shore_cam_pos, -player.global_transform.basis.z, true, 16.0)
		HollowMaterials.update_biome_maps(gen, shore_cam_pos, true)
		await _wait_streaming_settled(cm, 26)
		if dbg != null:
			dbg.visible = true
			var v_pos_arr2: Array[Vector3] = []
			if ws_struct != null and ws_struct.has_method("get_village_positions"):
				v_pos_arr2 = ws_struct.get_village_positions()
			dbg.update_state(gen, ChunkManager.world_to_chunk(shore_cam_pos), float(TerrainGenerator.SEA_LEVEL), "Ebbe", cm.get_loaded_chunk_count(), cm.get_pending_count(), "Hoch", cm.target_render_distance, shore_cam_pos, 1.0, "Klar", player.rotation.y, v_pos_arr2, cm.get_stream_layer_mode_name())
		await _pump_frames(3)
		await _save_shot("v055_02_f3_topografie_minimap_echte_optik.png")
	else:
		if player.has_method("set_third_person"):
			player.set_third_person(false)
		player.set_paused(true)
		await _wait_streaming_settled(cm, 14)

	# --- SHOT 3: F1-Konsole mit /list & /spielmodus kreativ + [KREATIV]-Badge & oo-Hotbar ---
	if dbg != null:
		dbg.visible = false
	var ground_cam := Vector3(s_pos.x, maxf(s_sy, float(TerrainGenerator.SEA_LEVEL)) + 3.2, s_pos.z)
	player.global_position = ground_cam
	player._yaw = -0.25
	player._pitch = -0.08
	player.rotation.y = player._yaw
	if player._camera_pivot != null:
		player._camera_pivot.rotation.x = player._pitch
	HollowMaterials.update_biome_maps(gen, ground_cam, true)
	if console != null:
		console.open_console()
		console.clear_log()
		console._on_submitted("/list")
		await _pump_frames(2)
		console._on_submitted("/spielmodus kreativ")
		await _pump_frames(2)
		if console.input_edit != null:
			console.input_edit.text = "/spielmodus "
			console._on_text_changed("/spielmodus ")
	await _pump_frames(4)
	await _save_shot("v055_03_f1_konsole_list_und_spielmodus.png")

	# --- SHOT 4: Kreativ-Inventar ([I]) mit oo-Slots & blauem Umbrakar Kreativ-Katalog ---
	if console != null:
		console.close_console()
	await _pump_frames(2)
	if inv_panel != null:
		inv_panel.open_panel()
	await _pump_frames(4)
	await _save_shot("v055_04_kreativ_inventar_katalog_unendlich.png")

	if inv_panel != null:
		inv_panel.close_panel()
	cm.shutdown()
	var tmp_abs := ProjectSettings.globalize_path("user://tmp_" + tag)
	_remove_dir_recursive(tmp_abs)
	quit(0)
