extends SceneTree

## Gezielte Live-Proof-Captures fuer v0.49.1:
## 1) v049_02_dorf_sandgebirge_integration.png (exakt gleicher Blickwinkel wie v0.49.0 -> beweist Gleisbett_Mine-Klotz ist weg!)
## 2) v0491_mine_eingebettet.png (Nahaufnahme der buendig eingebetteten Mine_Entrance samt Gleisen & Biom-Felsflanken)
## 3) v049_05_tiefenfels_bunker_pbr_wache.png (beweist sichtbaren roten Visier-Scanner der bunker_wache)

const OUT_REPO := "res://docs/berichte/screenshots/v049"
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


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws: WorldStructures, cm: ChunkManager, gen: TerrainGenerator) -> void:
	if _ws != null and _ws.player != null:
		_ws.player.global_position = pos
		_ws.player.velocity = Vector3.ZERO
	cm.update_player_position(pos, target - pos)
	if ws != null:
		ws.update_visibility(pos)
	HollowMaterials.update_biome_maps(gen, pos, true)
	cam.global_position = pos
	cam.look_at(target, Vector3.UP)
	cam.current = true


func _settle_underground(cm: ChunkManager, player: PlayerController, cam: Camera3D, cam_pos: Vector3, target: Vector3, ws: WorldStructures, gen: TerrainGenerator, frames: int = 10) -> void:
	player.fly_mode = true
	player.global_position = cam_pos
	player.velocity = Vector3.ZERO
	player._fly_velocity = Vector3.ZERO
	cm.update_player_position(cam_pos, target - cam_pos)
	var cc := ChunkManager.world_to_chunk(cam_pos)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var c := Vector2i(cc.x + dx, cc.y + dz)
			if cm.is_chunk_ready(c.x, c.y):
				cm._remesh_loaded_chunk(c, true)
			else:
				cm.ensure_chunk_collision_sync(c)
	if ws != null:
		ws.update_visibility(cam_pos)
	HollowMaterials.update_biome_maps(gen, cam_pos, true)
	cam.global_position = cam_pos
	cam.look_at(target, Vector3.UP)
	cam.current = true
	_ws._update_underwater_mood()
	await _pump_frames(frames)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[V0491-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": "v0491_fix",
		"name": "v0491 Live-Check",
		"seed": "32052940",
		"difficulty": "Sanft",
		"temperature_zone": "heiss"
	}, "user://tmp_v0491_fix", 4)

	for _w in 40:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(4)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var ws_node := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var player: PlayerController = _ws.player

	cm.override_render_distance = 5
	cm.target_render_distance = 5
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	player.set_paused(true)
	player.visible = false
	_ws.day_night.paused = true
	_ws.day_night.set_time_state(15.5 / 24.0, 1)
	_ws.tide_cycle.paused = true
	_ws.tide_cycle.set_tide_phase(0.0)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false
	if _ws.world_hud != null:
		_ws.world_hud.visible = false

	var cam := Camera3D.new()
	cam.fov = 64.0
	cam.near = 0.1
	cam.far = 1150.0
	root.add_child(cam)

	# 1) Exakt gleicher Blickwinkel auf das Sandgebirge-Dorf (rechts hinten Mine_Entrance OHNE Klotz!)
	var v_lm := ws_node.get_landmark("dorf_sandgebirge")
	if v_lm == Vector3.ZERO:
		v_lm = ws_node.get_landmark("dorf")
	_load_chunks_around(cm, v_lm, 4)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, v_lm, true)
	var vy_cam := float(gen.get_column_info(int(floor(v_lm.x + 16.0)), int(floor(v_lm.z + 18.0)))["surface_y_f"])
	_set_cam(cam, Vector3(v_lm.x + 16.0, maxf(v_lm.y + 8.5, vy_cam + 6.5), v_lm.z + 18.0), v_lm + Vector3(-4.0, 1.0, -6.0), ws_node, cm, gen)
	await _pump_frames(12)
	await _save_shot("v049_02_dorf_sandgebirge_integration.png")

	# 2) Nahaufnahme der eingebetteten Mine_Entrance samt Gleisen & Felsflanken
	var mine_node := ws_node.get_node_or_null("Mine_Entrance") as Node3D
	if mine_node != null:
		var mp := mine_node.position
		var fwd := Vector3(sin(mine_node.rotation.y), 0.0, cos(mine_node.rotation.y))
		var side := Vector3(cos(mine_node.rotation.y), 0.0, -sin(mine_node.rotation.y))
		var m_cam := mp + fwd * 18.5 + side * 11.5 + Vector3(0.0, 5.2, 0.0)
		var m_tgt := mp + fwd * 4.5 + Vector3(0.0, 1.2, 0.0)
		var g_mcam := float(gen.get_column_info(int(floor(m_cam.x)), int(floor(m_cam.z)))["surface_y_f"])
		m_cam.y = maxf(m_cam.y, g_mcam + 3.0)
		print("[V0491-MINE] pos=%s yaw=%.1f has_plinth=%s" % [str(mp), mine_node.rotation_degrees.y, str(mine_node.get_node_or_null("Gleisbett_Mine") != null)])
		_load_chunks_around(cm, mp, 4)
		if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
			_ws._distant_terrain.setup(gen, mp, true)
		_set_cam(cam, m_cam, m_tgt, ws_node, cm, gen)
		await _pump_frames(12)
		await _save_shot("v0491_mine_eingebettet.png")

	# 3) Aktiver Tiefenfels-Bunker: sichtbarer roter Visier-Scanner der bunker_wache
	var cave_fill := OmniLight3D.new()
	cave_fill.light_color = Color(0.90, 0.94, 1.0)
	cave_fill.light_energy = 0.85
	cave_fill.omni_range = 24.0
	root.add_child(cave_fill)

	var vp_pos := ws_node.get_vault_door_pos()
	ws_node.try_interact_underground_bunker(vp_pos, false)
	if _ws.fauna_manager != null:
		_ws.fauna_manager.clear_all()
		var guard: FaunaCreature = _ws.fauna_manager.spawn_underground_mob("bunker_wache", Vector3(vp_pos.x + 1.38, vp_pos.y - 1.18, vp_pos.z + 1.85), "cap_bunker")
		if guard != null:
			guard.set_physics_process(false)
			guard.rotation.y = PI + 0.42
	var cam5_pos := Vector3(vp_pos.x + 0.25, vp_pos.y + 0.55, vp_pos.z + 4.18)
	var cam5_tgt := Vector3(vp_pos.x + 0.15, vp_pos.y + 0.48, vp_pos.z + 0.15)
	cave_fill.global_position = Vector3(vp_pos.x + 0.2, vp_pos.y + 1.8, vp_pos.z + 2.8)
	await _settle_underground(cm, player, cam, cam5_pos, cam5_tgt, ws_node, gen, 10)
	await _save_shot("v049_05_tiefenfels_bunker_pbr_wache.png")

	cave_fill.queue_free()
	cm.shutdown()
	_ws.queue_free()
	cam.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_v0491_fix"))
	quit(0)
