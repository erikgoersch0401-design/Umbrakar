extends SceneTree

## Live-Screenshots fuer v0.54.5 (Schwierigkeitsgrade: Sanft friedlich, Regeneration 10s/20s/60s/Aus, Hart & Umbrakar):
## 1) v0545_01_welterstellung_sanft_friedlich.png
## 2) v0545_02_welterstellung_umbrakar_gnadenlos.png
## 3) v0545_03_hauptmenue_hart_vorschau_hinweis.png
## 4) v0545_04_live_sanft_braunbaer_friedlich_hud.png

const OUT_REPO := "res://docs/berichte/screenshots/v0545"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/08673f78-8227-4092-bb46-203c5455d9f9"


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[V0545-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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

	# 1–3: Hauptmenue & CreateWorldDialog
	var menu_scene := load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	await _pump_frames(6)

	var world_store := root.get_node_or_null("WorldStore")
	var orig_worlds_path: String = str(world_store.storage_path) if world_store != null else ""
	var tmp_worlds := "user://tmp_v0545_worlds.json"
	if world_store != null:
		world_store.storage_path = tmp_worlds
		world_store.load_worlds()
	await _pump_frames(3)

	var cwd := menu.find_child("CreateWorldDialog", true, false) as Control
	if cwd != null:
		cwd.open_dialog("Sanft")
		await _pump_frames(5)
		await _save_shot("v0545_01_welterstellung_sanft_friedlich.png")

		cwd._on_difficulty_clicked("Umbrakar")
		await _pump_frames(5)
		await _save_shot("v0545_02_welterstellung_umbrakar_gnadenlos.png")

		cwd.close_dialog()
		await _pump_frames(3)

	var wp := menu.find_child("WorldPanel", true, false) as Control
	if wp != null:
		wp.visible = true
	menu._on_difficulty_pressed("Hart")
	await _pump_frames(5)
	await _save_shot("v0545_03_hauptmenue_hart_vorschau_hinweis.png")

	menu.queue_free()
	await _pump_frames(3)
	if FileAccess.file_exists(tmp_worlds):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_worlds))
	if world_store != null:
		world_store.storage_path = orig_worlds_path
		world_store.load_worlds()

	# 4: Live-Welt auf Sanft direkt neben einem friedlichen Braunbaeren
	var tag := "v0545_live_sanft"
	var ws_scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var ws := ws_scene.instantiate()
	ws._initialized = true
	root.add_child(ws)
	ws.load_world({
		"id": tag,
		"name": "v0545 Friedlich-Check",
		"seed": "v0523_prob_3",
		"difficulty": "Sanft",
		"temperature_zone": "gemaessigt"
	}, "user://tmp_" + tag, 4)

	for _w in 40:
		await process_frame
		if ws.get_node_or_null("WorldStructures") != null:
			break
	if ws.has_method("_finish_world_preload"):
		ws._finish_world_preload()
	await _pump_frames(4)

	var cm: ChunkManager = ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var player_c: PlayerController = ws.player
	var fm: FaunaManager = ws.fauna_manager
	ws._is_paused = false
	paused = false
	player_c.set_paused(true)
	player_c.visible = false
	ws.day_night.paused = true
	ws.day_night.set_time_state(13.5 / 24.0, 1)
	ws.tide_cycle.paused = true
	ws.tide_cycle.set_tide_phase(0.0)
	if ws.weather_system != null:
		ws.weather_system.apply_weather("Klar", true)
	if ws.loading_overlay != null:
		ws.loading_overlay.visible = false
	if ws.world_hud != null:
		ws.world_hud.visible = true

	player_c.set_health_direct(7.5)
	ws.world_hud.update_health(player_c.current_hp, PlayerController.MAX_HP)

	var sp := player_c.global_position
	var bear_pos := sp + Vector3(0.0, 0.0, -3.6)
	bear_pos.y = cm.get_surface_height_world(bear_pos.x, bear_pos.z)
	if fm != null:
		fm.clear_all()
		fm.set_difficulty("Sanft")
		var bear := fm.spawn_creature("baer_braun", bear_pos)
		if bear != null:
			bear.rotation.y = 0.0
			for _t in 15:
				bear._physics_process(0.1)
			print("[V0545-BEAR] aggro=%s state=%d hud=%s" % [str(bear._aggro_active), bear._state, bear.get_target_hud_text()])
			if ws.world_hud != null:
				ws.world_hud.set_target_block(bear.get_target_hud_text())
				ws.world_hud.set_interaction_prompt("Sanft (Friedlich) · Braunbär greift nicht an · Regeneration: 1 LP / 10 Sek.")

	var cam := Camera3D.new()
	cam.fov = 64.0
	cam.near = 0.08
	cam.far = 1400.0
	root.add_child(cam)
	var cam_pos := bear_pos + Vector3(1.6, 1.55, 4.1)
	cam_pos.y = maxf(cam_pos.y, gen.get_surface_height_smooth(cam_pos.x, cam_pos.z) + 1.25)
	cam.global_position = cam_pos
	cam.look_at(bear_pos + Vector3(0.0, 0.95, 0.0), Vector3.UP)
	cam.current = true
	await _pump_frames(8)
	await _save_shot("v0545_04_live_sanft_braunbaer_friedlich_hud.png")

	if fm != null:
		fm.clear_all()
	cm.shutdown()
	ws.queue_free()
	cam.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag))
	print("[V0545] ALL DONE")
	quit(0)
