extends SceneTree

## Live-Screenshots fuer v0.52.4:
## 1) v0524_01_mineneingang_offen_schienen_innen_tag_lampe_aus.png
## 2) v0524_02_mineneingang_nacht_lampe_an.png
## 3) v0524_03_minenschacht_foerderaufzug_hud_und_tag_lampe_aus.png
## 4) v0524_04_minenschacht_foerderaufzug_nacht_lampe_an.png

const OUT_REPO := "res://docs/berichte/screenshots/v0524"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/08673f78-8227-4092-bb46-203c5455d9f9"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _load_chunks_around(cm: ChunkManager, center_pos: Vector3, radius: int) -> void:
	var cc := ChunkManager.world_to_chunk(center_pos)
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var c := Vector2i(cc.x + dx, cc.y + dz)
			if not cm.is_chunk_ready(c.x, c.y):
				cm.ensure_chunk_collision_sync(c)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[V0524-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws: WorldStructures, cm: ChunkManager, gen: TerrainGenerator, player_pos_override: Vector3 = Vector3.INF) -> void:
	if _ws != null and _ws.player != null:
		_ws.player.global_position = pos if player_pos_override == Vector3.INF else player_pos_override
		_ws.player.velocity = Vector3.ZERO
	cm.update_player_position(pos, target - pos)
	if ws != null:
		ws.update_visibility(pos)
	HollowMaterials.update_biome_maps(gen, pos, true)
	cam.global_position = pos
	cam.look_at(target, Vector3.UP)
	cam.current = true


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


func _pick_starter_shaft_seed() -> String:
	for i in 120:
		var sd := "v0524_test_%d" % i
		if TerrainGenerator.should_spawn_starter_surface_shaft(sd):
			return sd
	return "v0524_test_0"


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	var tag := "v0524_mine"
	var use_seed := _pick_starter_shaft_seed()
	print("[V0524] Using starter-shaft seed: %s" % use_seed)

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v0524 Live-Check",
		"seed": use_seed,
		"difficulty": "Sanft",
		"temperature_zone": "gemaessigt"
	}, "user://tmp_" + tag, 4)

	for _w in 40:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(4)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var ws_c := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var player_c: PlayerController = _ws.player

	cm.override_render_distance = 6
	cm.target_render_distance = 6
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	paused = false
	player_c.set_paused(true)
	player_c.visible = false
	_ws.day_night.paused = true
	_ws.tide_cycle.paused = true
	_ws.tide_cycle.set_tide_phase(0.0)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false
	if _ws.world_hud != null:
		_ws.world_hud.visible = false

	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 1400.0
	root.add_child(cam)

	# 1 & 2: Mine_Entrance (offen ohne grauen Kasten, Schienen 4-5 m innen, Lampe Tag AUS / Nacht AN)
	var mine_n := ws_c.get_node_or_null("Mine_Entrance") as Node3D
	if mine_n == null:
		printerr("[V0524] Mine_Entrance fehlt!")
	else:
		var m_gt := mine_n.global_transform
		var m_p := m_gt.origin
		_load_chunks_around(cm, m_p, 4)
		if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
			_ws._distant_terrain.setup(gen, m_p, true)

		var cam_m_pos := m_gt * Vector3(0.45, 1.55, 7.6)
		var cam_m_tgt := m_gt * Vector3(0.0, 1.25, -4.5)

		_ws.day_night.set_time_state(14.5 / 24.0, 1)
		ws_c.update_day_night_lights(14.5 / 24.0)
		_set_cam(cam, cam_m_pos, cam_m_tgt, ws_c, cm, gen)
		await _pump_frames(8)
		print("[V0524-S1] lamps_day=%s" % str(ws_c.get_night_only_lamp_states()))
		await _save_shot("v0524_01_mineneingang_offen_schienen_innen_tag_lampe_aus.png")

		_ws.day_night.set_time_state(20.5 / 24.0, 1)
		ws_c.update_day_night_lights(20.5 / 24.0)
		_set_cam(cam, cam_m_pos, cam_m_tgt, ws_c, cm, gen)
		await _pump_frames(8)
		print("[V0524-S2] lamps_night=%s" % str(ws_c.get_night_only_lamp_states()))
		await _save_shot("v0524_02_mineneingang_nacht_lampe_an.png")

	# 3 & 4: Surface_Schachtkopf ("Minenschacht mit Förderaufzug") mit HUD & Nachtlampe
	var sh_n := ws_c.get_node_or_null("Surface_Schachtkopf") as Node3D
	if sh_n == null:
		printerr("[V0524] Surface_Schachtkopf fehlt!")
	else:
		var sp := sh_n.global_position
		_load_chunks_around(cm, sp, 4)
		if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
			_ws._distant_terrain.setup(gen, sp, true)

		var cam_s_pos := sp + Vector3(11.4, 2.35, 3.2)
		cam_s_pos.y = maxf(cam_s_pos.y, gen.get_surface_height_smooth(cam_s_pos.x, cam_s_pos.z) + 1.55)
		var cam_s_tgt := sp + Vector3(2.8, 2.05, 0.4)
		var stand_pos := sp + Vector3(8.2, 0.25, 0.5)

		_ws.day_night.set_time_state(14.5 / 24.0, 1)
		ws_c.update_day_night_lights(14.5 / 24.0)
		_set_cam(cam, cam_s_pos, cam_s_tgt, ws_c, cm, gen, stand_pos)
		player_c.rotation.y = deg_to_rad(90.0) # schaut Richtung Portal (-X) -> Kompass zeigt Schacht mittig!
		if _ws.world_hud != null:
			_ws.world_hud.visible = true
		_ws._step_structures_and_interactions(0.016)
		_ws._update_compass_bar()
		await _pump_frames(8)
		print("[V0524-S3] nearby_name='%s'" % ws_c.get_nearby_structure_name(stand_pos))
		await _save_shot("v0524_03_minenschacht_foerderaufzug_hud_und_tag_lampe_aus.png")

		if _ws.world_hud != null:
			_ws.world_hud.visible = false
		_ws.day_night.set_time_state(20.5 / 24.0, 1)
		ws_c.update_day_night_lights(20.5 / 24.0)
		_set_cam(cam, cam_s_pos, cam_s_tgt, ws_c, cm, gen, stand_pos)
		await _pump_frames(8)
		await _save_shot("v0524_04_minenschacht_foerderaufzug_nacht_lampe_an.png")

	cm.shutdown()
	_ws.queue_free()
	cam.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag))
	quit(0)
