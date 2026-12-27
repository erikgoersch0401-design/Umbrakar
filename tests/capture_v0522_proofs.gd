extends SceneTree

## Live-Screenshots fuer v0.52.2 (Aufzug-Schienen, Volltiefgang bis Sohle Y=18.50 & ausgerichtete Untergrund-Schienen):
## 1) v0522_01_aufzug_oben_schienen_buendig.png
##    - Nahaufnahme oben: echte schiene_gerade auf ShaftCage buendig an ShaftSill & Oberflaechen-Schienen
## 2) v0522_02_aufzug_unten_sohle_schienen_stollen.png
##    - Unten auf Sohle Y=18.50: Korb komplett unten, CageMineRail fluchtet mit BottomRail_0..6 im Holz-Stollen + unterer Hebel (-112°)
## 3) v0522_03_aufzug_unten_nahaufnahme_schienenuebergang.png
##    - Nahaufnahme des Schienenuebergangs bei x=3.05, Y=18.50 (0 Luecke, 0 Hoehenversatz, kein Fels-Clipping)

const OUT_REPO := "res://docs/berichte/screenshots/v0522"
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
	print("[V0522-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	var tag := "v0522_cold"
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v0522 Live-Check",
		"seed": "885222120",
		"difficulty": "Sanft",
		"temperature_zone": "kalt"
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
	_ws.day_night.set_time_state(14.5 / 24.0, 1)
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

	var sh_root := ws_c.get_node_or_null("Surface_Schachtkopf") as Node3D
	if sh_root == null or ws_c.shaft_lifts.is_empty():
		printerr("[V0522] Surface_Schachtkopf / shaft_lifts fehlt!")
	else:
		var sp := sh_root.global_position
		var s_ent: Dictionary = ws_c.shaft_lifts[0]
		var bot_ly := float(s_ent["bottom_y"])
		var bot_wy := sp.y + bot_ly
		_load_chunks_around(cm, sp, 4)
		if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
			_ws._distant_terrain.setup(gen, sp, true)

		# Shot 1: Nahaufnahme oben — echte schiene_gerade auf ShaftCage buendig an Oberflaechen-Schienen
		var cam1_pos := sp + Vector3(6.2, 2.2, 2.4)
		cam1_pos.y = maxf(cam1_pos.y, gen.get_surface_height_smooth(cam1_pos.x, cam1_pos.z) + 1.4)
		_set_cam(cam, cam1_pos, sp + Vector3(2.8, 0.25, 0.0), ws_c, cm, gen, true)
		await _pump_frames(6)
		var cage_n := sh_root.get_node_or_null("ShaftCage") as Node3D
		print("[V0522-S1] sp=%s bot_wy=%.2f cage_x=%.2f cage_y=%.2f has_cage_rail=%s" % [
			str(sp), bot_wy,
			cage_n.position.x if cage_n != null else -99.0,
			cage_n.position.y if cage_n != null else -99.0,
			str(cage_n != null and cage_n.get_node_or_null("CageMineRail") != null)
		])
		await _save_shot("v0522_01_aufzug_oben_schienen_buendig.png")

		# Aufzug komplett bis auf Sohle (Y=18.50) abfahren lassen + Hebel -112°
		ws_c.interact_shaft(s_ent, player_c)
		for _i in 220:
			ws_c.step_shaft_lifts(0.1, null)
		_load_chunks_around(cm, Vector3(sp.x + 8.0, bot_wy + 1.5, sp.z), 3)
		await _pump_frames(4)

		# Shot 2: Unterirdische Sohle (Y=18.50) — Blick aus dem Schienen-Stollen auf den abgesenkten Korb, Hebel (-112°), Leiter & Rahmen
		var cam2_pos := sp + Vector3(9.8, bot_ly + 1.95, -0.85)
		_set_cam(cam, cam2_pos, sp + Vector3(2.6, bot_ly + 0.95, 0.25), ws_c, cm, gen, true)
		await _pump_frames(6)
		print("[V0522-S2] cage_local_y=%.2f target_y=%.2f cage_world_y=%.2f lever_deg=%.1f bottom_rails=%d" % [
			float(s_ent["cage_local_y"]),
			float(s_ent["target_local_y"]),
			sp.y + (cage_n.position.y if cage_n != null else 0.0),
			float(s_ent["lever_angle_deg"]),
			sh_root.get_node("ShaftBottomRails").get_child_count() if sh_root.get_node_or_null("ShaftBottomRails") != null else -1
		])
		await _save_shot("v0522_02_aufzug_unten_sohle_schienen_stollen.png")

		# Shot 3: Nahaufnahme des Schienenuebergangs bei x=3.05, Y=18.50 (CageMineRail -> BottomRail_0)
		var cam3_pos := sp + Vector3(5.2, bot_ly + 1.18, 1.55)
		_set_cam(cam, cam3_pos, sp + Vector3(2.95, bot_ly + 0.14, 0.0), ws_c, cm, gen, true)
		await _pump_frames(6)
		print("[V0522-S3] junction_world=(%.2f, %.2f, %.2f)" % [sp.x + 3.05, bot_wy, sp.z])
		await _save_shot("v0522_03_aufzug_unten_nahaufnahme_schienenuebergang.png")

	cm.shutdown()
	_ws.queue_free()
	cam.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag))
	quit(0)
