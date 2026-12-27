extends SceneTree

## Live-Screenshots fuer v0.51.0 (Lebendige Doerfer, Ufer-Hafen & Schienenanschluss):
## 1) v051_01_dorf_wiesen_uebersicht_wege_marktplatz.png
## 2) v051_02_dorf_marktplatz_bewohner_nah.png
## 3) v051_03_dorf_sandgebirge_wege_bewohner.png
## 4) v051_04_hafen_ufer_modelle_fischer.png
## 5) v051_05_mine_schienen_anschluss.png

const OUT_REPO := "res://docs/berichte/screenshots/v051"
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
	print("[V051-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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


func _boot_world(seed_str: String, temp_zone: String, tag: String) -> Dictionary:
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v051 Live-Check",
		"seed": seed_str,
		"difficulty": "Sanft",
		"temperature_zone": temp_zone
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
	var ws_node := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var player: PlayerController = _ws.player

	cm.override_render_distance = 5
	cm.target_render_distance = 5
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	paused = false
	player.set_paused(true)
	player.visible = false
	_ws.day_night.paused = true
	_ws.day_night.set_time_state(16.2 / 24.0, 1)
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
	cam.far = 1150.0
	root.add_child(cam)
	return {"cm": cm, "gen": gen, "ws": ws_node, "player": player, "cam": cam}


func _teardown_world(ctx: Dictionary, tag: String) -> void:
	var cm: ChunkManager = ctx["cm"]
	var cam: Camera3D = ctx["cam"]
	cm.shutdown()
	_ws.queue_free()
	cam.queue_free()
	_ws = null
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag))


func _spawn_and_pose_residents(center: Vector3, max_d: float, pose_wave_first: bool = false) -> Array[VillageResident]:
	if _ws.fauna_manager == null:
		return []
	_ws.fauna_manager.clear_all()
	_ws.fauna_manager.spawn_residents_near(center, max_d)
	var list: Array[VillageResident] = _ws.fauna_manager.get_active_residents()
	if pose_wave_first:
		var did_wave := false
		for r in list:
			if not r.is_dwarf and not did_wave:
				r.force_wave_for_preview()
				did_wave = true
			else:
				r.force_walk_for_preview()
	return list


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)

	# --- Welt A: Gemaessigte Wiesen-Welt fuer Screenshots 1 & 2 ---
	var ctx_m := await _boot_world("UMBRA-V050-TEST", "gemaessigt", "v051_wiesen")
	var cm_m: ChunkManager = ctx_m["cm"]
	var gen_m: TerrainGenerator = ctx_m["gen"]
	var ws_m: WorldStructures = ctx_m["ws"]
	var cam_m: Camera3D = ctx_m["cam"]

	var w_lm := ws_m.get_landmark("dorf_wiesen")
	if w_lm == Vector3.ZERO:
		w_lm = ws_m.get_landmark("dorf")
	var w_vc := Vector3(w_lm.x, w_lm.y - 1.8, w_lm.z - 5.0)
	print("[V051-WIESEN] lm=%s vc=%s plazas=%d res_plans=%d" % [str(w_lm), str(w_vc), ws_m.village_plaza_meta.size(), ws_m.village_resident_plans.size()])
	_load_chunks_around(cm_m, w_vc, 4)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen_m, w_vc, true)
	var w_res := _spawn_and_pose_residents(w_vc, 65.0, false)
	print("[V051-WIESEN] spawned_residents=%d" % w_res.size())

	# 1) Uebersicht Wiesendorf mit modularen Gebaeuden, Wegen, Marktplatz, Laternen & Bewohnern
	var ov_y := float(gen_m.get_column_info(int(floor(w_vc.x + 28.0)), int(floor(w_vc.z + 32.0)))["surface_y_f"])
	_set_cam(cam_m, Vector3(w_vc.x + 28.0, maxf(w_vc.y + 18.0, ov_y + 14.0), w_vc.z + 32.0), w_vc + Vector3(-1.0, 1.0, -2.0), ws_m, cm_m, gen_m)
	await _pump_frames(6)
	await _save_shot("v051_01_dorf_wiesen_uebersicht_wege_marktplatz.png")

	# 2) Nahaufnahme Marktplatz mit Bewohnern (1 winkt!), Zwerg, Brunnen, Stand, Laterne, Bank
	var w_res2 := _spawn_and_pose_residents(w_vc, 65.0, true)
	var hero_p := w_vc + Vector3(0.0, 0.0, 4.2)
	var found_human := false
	for r in w_res2:
		if not r.is_dwarf and not found_human:
			hero_p = r.global_position
			r.rotation.y = atan2((w_vc + Vector3(6.8, 2.2, 9.2)).x - hero_p.x, (w_vc + Vector3(6.8, 2.2, 9.2)).z - hero_p.z)
			r.force_wave_for_preview()
			if r._anim_player != null:
				r._anim_player.advance(0.45)
			found_human = true
	var cam2_pos := hero_p + Vector3(4.8, 2.25, 5.4)
	cam2_pos.y = maxf(cam2_pos.y, gen_m.get_surface_height_smooth(cam2_pos.x, cam2_pos.z) + 1.9)
	_set_cam(cam_m, cam2_pos, w_vc.lerp(hero_p, 0.55) + Vector3(0.0, 1.15, 0.0), ws_m, cm_m, gen_m)
	await _pump_frames(5)
	await _save_shot("v051_02_dorf_marktplatz_bewohner_nah.png")

	await _teardown_world(ctx_m, "v051_wiesen")

	# --- Welt B: Wuesten-Welt (Seed 32052940, heiss) fuer Screenshots 3, 4 & 5 ---
	var ctx_d := await _boot_world("32052940", "heiss", "v051_desert")
	var cm_d: ChunkManager = ctx_d["cm"]
	var gen_d: TerrainGenerator = ctx_d["gen"]
	var ws_d: WorldStructures = ctx_d["ws"]
	var cam_d: Camera3D = ctx_d["cam"]

	# 3) Sandgebirge-Dorf (modulare Wuestentempel/Karawanserei, Kakteen, Sandstein-Wege, Bewohner)
	var d_lm := ws_d.get_landmark("dorf_sandgebirge")
	if d_lm == Vector3.ZERO:
		d_lm = ws_d.get_landmark("dorf")
	var d_vc := Vector3(d_lm.x, d_lm.y - 1.8, d_lm.z - 5.0)
	_load_chunks_around(cm_d, d_vc, 4)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen_d, d_vc, true)
	var d_res := _spawn_and_pose_residents(d_vc, 65.0, true)
	print("[V051-DESERT] vc=%s spawned_residents=%d harbor_meta=%s" % [str(d_vc), d_res.size(), str(ws_d.harbor_props_meta)])
	var dc_y := float(gen_d.get_column_info(int(floor(d_vc.x + 19.0)), int(floor(d_vc.z + 22.0)))["surface_y_f"])
	_set_cam(cam_d, Vector3(d_vc.x + 19.0, maxf(d_vc.y + 10.5, dc_y + 7.5), d_vc.z + 22.0), d_vc + Vector3(-1.5, 1.2, -1.5), ws_d, cm_d, gen_d)
	await _pump_frames(6)
	await _save_shot("v051_03_dorf_sandgebirge_wege_bewohner.png")

	# 4) Smarter Ufer-Hafen (Modelle, Unterstand, Netze, Kisten, Lagerfeuer, Laternen, Fischer & Boot bei Ebbe)
	_ws.tide_cycle.set_tide_phase(0.75)
	var ebbe_wl: float = _ws.tide_cycle.get_water_level()
	cm_d.set_water_level_offset(_ws.tide_cycle.get_tide_offset())
	var harbor_meta: Dictionary = {}
	for pm in ws_d.fisher_piers_meta:
		if bool(pm.get("is_harbor", false)):
			harbor_meta = pm
			break
	if harbor_meta.is_empty() and not ws_d.fisher_piers_meta.is_empty():
		harbor_meta = ws_d.fisher_piers_meta[0]
	var hut_p: Vector3 = harbor_meta.get("hut_pos", ws_d.get_landmark("hafen"))
	var w_dir: Vector3 = harbor_meta.get("water_dir", Vector3(0.0, 0.0, 1.0))
	var p_end: Vector3 = harbor_meta.get("pier_end", hut_p + w_dir * 16.0)
	var p_len: float = float(harbor_meta.get("pier_len", 16.0))
	var side_v := Vector3(-w_dir.z, 0.0, w_dir.x)
	_load_chunks_around(cm_d, hut_p, 4)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen_d, hut_p, true)
	for b in ws_d.boats:
		if is_instance_valid(b):
			for _bi in 40:
				b.step_boat(0.1, 0.0, 0.0, gen_d, ebbe_wl)
	var h_res := _spawn_and_pose_residents(hut_p, 40.0, true)
	print("[V051-HARBOR] hut=%s p_len=%.1f ebbe=%.2f spawned_residents=%d" % [str(hut_p), p_len, ebbe_wl, h_res.size()])
	var mid_h := (hut_p + p_end) * 0.5
	var p_sc := clampf(p_len / 16.0, 1.0, 1.45)
	var cam4_pos := hut_p + side_v * (15.5 * p_sc) + w_dir * (11.5 * p_sc) + Vector3(0.0, 6.2, 0.0)
	cam4_pos.y = maxf(cam4_pos.y, gen_d.get_surface_height_smooth(cam4_pos.x, cam4_pos.z) + 2.8)
	_set_cam(cam_d, cam4_pos, mid_h - w_dir * 2.2 + Vector3(0.0, -0.6, 0.0), ws_d, cm_d, gen_d)
	await _pump_frames(6)
	await _save_shot("v051_04_hafen_ufer_modelle_fischer.png")

	# Normalwasser fuer Mine
	_ws.tide_cycle.set_tide_phase(0.0)
	cm_d.set_water_level_offset(0.0)

	# 5) Mine_Entrance Nahaufnahme der 90°-Schienenkurve & des Prellbocks
	var mine_n := ws_d.get_node_or_null("Mine_Entrance") as Node3D
	if mine_n != null:
		_load_chunks_around(cm_d, mine_n.global_position, 4)
		if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
			_ws._distant_terrain.setup(gen_d, mine_n.global_position, true)
		var m_tf := mine_n.global_transform
		var cam5_pos := m_tf * Vector3(5.6, 4.4, 15.2)
		var cam5_tgt := m_tf * Vector3(1.1, 0.35, 8.2)
		cam5_pos.y = maxf(cam5_pos.y, gen_d.get_surface_height_smooth(cam5_pos.x, cam5_pos.z) + 2.0)
		_set_cam(cam_d, cam5_pos, cam5_tgt, ws_d, cm_d, gen_d)
		await _pump_frames(6)
		await _save_shot("v051_05_mine_schienen_anschluss.png")
	else:
		printerr("[V051] Mine_Entrance fehlt!")

	await _teardown_world(ctx_d, "v051_desert")
	print("[V051] Alle 5 Screenshots abgeschlossen.")
	quit(0)
