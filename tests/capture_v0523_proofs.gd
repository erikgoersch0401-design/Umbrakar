extends SceneTree

## Live-Screenshots fuer v0.52.3 (Bunker-Vollschluss, Stahlrahmen, Nachtlampe, Treppenwende & Einzelteil-Abbau):
## 1) v0523_01_oberbunker_front_tag_lampe_aus_rahmen_zu.png
## 2) v0523_02_oberbunker_front_nacht_lampe_an.png
## 3) v0523_03_oberbunker_rueckseite_komplett_zu.png
## 4) v0523_04_oberbunker_treppenwende_innen.png
## 5) v0523_05_bunker_und_gebaeude_einzelteil_abbau.png

const OUT_REPO := "res://docs/berichte/screenshots/v0523"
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
	print("[V0523-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws: WorldStructures, cm: ChunkManager, gen: TerrainGenerator, move_player: bool = true) -> void:
	if move_player and _ws != null and _ws.player != null:
		_ws.player.global_position = pos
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


func _pick_starter_bunker_seed() -> String:
	for i in 100:
		var sd := "v0523_prob_%d" % i
		if TerrainGenerator.should_spawn_starter_surface_bunker(sd):
			return sd
	return "v0523_prob_0"


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	var tag := "v0523_bunker"
	var use_seed := _pick_starter_bunker_seed()
	print("[V0523] Using starter-bunker seed: %s" % use_seed)

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v0523 Live-Check",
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
	cam.fov = 60.0
	cam.near = 0.1
	cam.far = 1400.0
	root.add_child(cam)

	var be := ws_c.get_node_or_null("Surface_Bunkertuer") as Node3D
	if be == null:
		printerr("[V0523] Surface_Bunkertuer fehlt!")
	else:
		var bp := be.global_position
		_load_chunks_around(cm, bp, 4)
		if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
			_ws._distant_terrain.setup(gen, bp, true)

		# Shot 1: Frontansicht TAG (14:30) — geschlossener Stahlrahmen ohne Steinkante, Lampe AUS
		_ws.day_night.set_time_state(14.5 / 24.0, 1)
		ws_c.update_day_night_lights(14.5 / 24.0)
		var cam1_pos := bp + Vector3(0.85, 1.85, 7.6)
		cam1_pos.y = maxf(cam1_pos.y, gen.get_surface_height_smooth(cam1_pos.x, cam1_pos.z) + 1.4)
		_set_cam(cam, cam1_pos, bp + Vector3(0.0, 1.65, 1.98), ws_c, cm, gen, true)
		await _pump_frames(8)
		print("[V0523-S1] lamp_day=%s" % str(ws_c.get_night_only_lamp_states()))
		await _save_shot("v0523_01_oberbunker_front_tag_lampe_aus_rahmen_zu.png")

		# Shot 2: Frontansicht NACHT (20:30) — Tuerlampe LEUCHTET warm!
		_ws.day_night.set_time_state(20.5 / 24.0, 1)
		ws_c.update_day_night_lights(20.5 / 24.0)
		_set_cam(cam, cam1_pos, bp + Vector3(0.0, 1.65, 1.98), ws_c, cm, gen, true)
		await _pump_frames(8)
		print("[V0523-S2] lamp_night=%s" % str(ws_c.get_night_only_lamp_states()))
		await _save_shot("v0523_02_oberbunker_front_nacht_lampe_an.png")

		# Shot 3: Rueckansicht TAG (14:30) — komplett geschlossene Beton-Rueckwand!
		_ws.day_night.set_time_state(14.5 / 24.0, 1)
		ws_c.update_day_night_lights(14.5 / 24.0)
		var cam3_pos := bp + Vector3(-4.8, 3.2, -9.2)
		cam3_pos.y = maxf(cam3_pos.y, gen.get_surface_height_smooth(cam3_pos.x, cam3_pos.z) + 2.0)
		_set_cam(cam, cam3_pos, bp + Vector3(0.0, 1.4, -2.5), ws_c, cm, gen, true)
		await _pump_frames(8)
		await _save_shot("v0523_03_oberbunker_rueckseite_komplett_zu.png")

		# Shot 4: Innenansicht — Tuer offen, Blick vom Einstiegspodest hinab in die Beton-Treppenwende!
		var b_door := be.get_node_or_null("SurfaceBunkerDoor") as BuildingDoor
		if b_door != null:
			b_door.set_open_immediate(true)
		var cam4_pos := bp + Vector3(0.25, 1.78, 1.72)
		_set_cam(cam, cam4_pos, bp + Vector3(-0.75, -1.65, -1.85), ws_c, cm, gen, true)
		await _pump_frames(8)
		await _save_shot("v0523_04_oberbunker_treppenwende_innen.png")

		# Shot 5: Einzelteil-Abbau — ein einzelnes Wandsegment + Fluegelmauer entfernt, Restbunker steht!
		if b_door != null:
			b_door.set_open_immediate(false)
		var fw_r := be.get_node_or_null("EntryFrontWallR") as Node3D
		var wg_r := be.get_node_or_null("EntryWingR") as Node3D
		var sw_r := be.get_node_or_null("EntryWallR_Front") as Node3D
		var brk_log := []
		for nd in [fw_r, wg_r, sw_r]:
			if nd != null:
				brk_log.append(ModularBuildingSystem.damage_module_part(nd, 99))
		print("[V0523-S5] broken_parts=%d" % brk_log.size())
		var cam5_pos := bp + Vector3(5.8, 2.35, 6.2)
		cam5_pos.y = maxf(cam5_pos.y, gen.get_surface_height_smooth(cam5_pos.x, cam5_pos.z) + 1.5)
		_set_cam(cam, cam5_pos, bp + Vector3(0.8, 1.35, 0.8), ws_c, cm, gen, true)
		await _pump_frames(8)
		await _save_shot("v0523_05_bunker_und_gebaeude_einzelteil_abbau.png")

	cm.shutdown()
	_ws.queue_free()
	cam.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag))
	quit(0)
