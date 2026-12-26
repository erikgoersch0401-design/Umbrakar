extends SceneTree

## Live-Screenshots fuer v0.47.0:
## 1) Natuerliches Dorf ohne Kasten-Podest / Terrasse
## 2) Fischerhuette + Holzsteg bei HOCHWASSER (Flut) sauber ins Wasser ausgerichtet + Boot
## 3) Bauernhaus (haus_bauer) mit per E geoeffneter Tuer & freier Durchgangsoeffnung + Rampe
## 4) Blick aus dem Innenraum von haus_bauer durch die offene Tuer nach draussen ins Dorf

const OUT_REPO := "res://docs/berichte/screenshots/v047"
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
	print("[V047-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws: WorldStructures, cm: ChunkManager, gen: TerrainGenerator) -> void:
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

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": "v047-proof",
		"name": "v047 Live-Check",
		"seed": "32052940",
		"difficulty": "Sanft"
	}, "user://tmp_v047_shots", 4)

	for _w in 30:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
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
	_ws.day_night.set_time_state(11.5 / 24.0, 1)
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
	cam.far = 900.0
	root.add_child(cam)

	# 1) Natuerliches Startdorf ohne Kasten/Terrasse (offene Talseite ohne Klippe waehlen!)
	var d_center := ws_node.get_landmark("dorf")
	var v_start := ws_node.get_node_or_null("Village_Starter") as Node3D
	if v_start != null:
		var sum_p := Vector3.ZERO
		var cnt_p := 0
		for bnm in ["Dorfbrunnen", "haus_kirche_zwei_boegen", "haus_marktstand", "haus_schmied", "haus_bauer", "haus_zauberer"]:
			var bn := v_start.get_node_or_null(bnm) as Node3D
			if bn != null:
				sum_p += bn.global_position
				cnt_p += 1
		if cnt_p > 0:
			d_center = sum_p / float(cnt_p)
	_load_chunks_around(cm, d_center, 4)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, d_center, true)
	var cam1_pos := d_center + Vector3(38.0, 26.0, 44.0)
	var best_cam_score := 999999.0
	for ci in 8:
		var ang := float(ci) * (TAU / 8.0)
		var cand := d_center + Vector3(cos(ang) * 46.0, 0.0, sin(ang) * 46.0)
		var mid := (d_center + cand) * 0.5
		var h_cand := float(gen.get_column_info(int(floor(cand.x)), int(floor(cand.z)))["surface_y_f"])
		var h_mid := float(gen.get_column_info(int(floor(mid.x)), int(floor(mid.z)))["surface_y_f"])
		var sc_cam := maxf(h_cand, h_mid) + h_mid * 0.5
		if sc_cam < best_cam_score:
			best_cam_score = sc_cam
			cam1_pos = Vector3(cand.x, maxf(d_center.y + 26.0, h_cand + 12.0), cand.z)
	_set_cam(cam, cam1_pos, d_center + Vector3(0.0, 1.8, 0.0), ws_node, cm, gen)
	await _pump_frames(8)
	await _save_shot("v047_01_dorf_natuerlich_ohne_kasten.png")

	# 2) Fischerhuette & Holzsteg bei HOCHWASSER (Flut = PI * 0.5 -> Y = 66.0!)
	_ws.tide_cycle.set_tide_phase(PI * 0.5)
	cm.set_water_level_offset(2.0)
	var harbor_meta: Dictionary = {}
	for pm in ws_node.fisher_piers_meta:
		if bool(pm.get("is_harbor", false)):
			harbor_meta = pm
			break
	if harbor_meta.is_empty() and not ws_node.fisher_piers_meta.is_empty():
		harbor_meta = ws_node.fisher_piers_meta[0]
	var hut_p: Vector3 = harbor_meta.get("hut_pos", ws_node.get_landmark("hafen"))
	var w_dir: Vector3 = harbor_meta.get("water_dir", Vector3(0.0, 0.0, 1.0))
	var p_end: Vector3 = harbor_meta.get("pier_end", hut_p + w_dir * 16.0)
	var side_v := Vector3(-w_dir.z, 0.0, w_dir.x)
	_load_chunks_around(cm, (hut_p + p_end) * 0.5, 4)
	var mid_h := (hut_p + p_end) * 0.5
	var cam2_pos := mid_h + side_v * 18.0 + w_dir * 10.0 + Vector3(0.0, 7.2, 0.0)
	print("[V047-HARBOR] hut=%s pier_y=%.2f tip_seabed=%.2f tide_water_y=66.20" % [str(hut_p), float(harbor_meta.get("pier_y", 0.0)), float(harbor_meta.get("tip_seabed_y", 0.0))])
	_set_cam(cam, cam2_pos, mid_h + Vector3(0.0, 0.8, 0.0), ws_node, cm, gen)
	await _pump_frames(10)
	await _save_shot("v047_02_fischerhuette_steg_wasser.png")

	# Flut zurueck auf Normal fuer Dorf-Aufnahmen
	_ws.tide_cycle.set_tide_phase(0.0)
	cm.set_water_level_offset(0.0)

	# 3) Bauernhaus (haus_bauer) aussen mit per E geoeffneter Tuer & Rampe
	var bauer := ws_node.get_node_or_null("Village_Starter/haus_bauer") as Node3D
	if bauer != null:
		var door := bauer.get_meta("building_door", null) as BuildingDoor
		if door != null:
			var t_res := ws_node.try_interact_building_door(door.get_interact_world_pos())
			door.set_open_immediate(true)
			print("[V047-DOOR] bauer toggle -> %s" % str(t_res))
		_load_chunks_around(cm, bauer.global_position, 3)
		var cam3_pos := bauer.to_global(Vector3(1.15, 1.85, 6.2))
		var cam3_tgt := bauer.to_global(Vector3(0.0, 1.35, 2.1))
		_set_cam(cam, cam3_pos, cam3_tgt, ws_node, cm, gen)
		await _pump_frames(8)
		await _save_shot("v047_03_gebaeude_tuer_offen_e.png")

		# 4) Innenraum von haus_bauer mit Blick durch die offene Tuer nach draussen
		var cam4_pos := bauer.to_global(Vector3(0.35, 1.85, -1.6))
		var cam4_tgt := bauer.to_global(Vector3(0.0, 1.45, 5.5))
		_set_cam(cam, cam4_pos, cam4_tgt, ws_node, cm, gen)
		await _pump_frames(8)
		await _save_shot("v047_04_gebaeude_innenraum_begehbar.png")
	else:
		printerr("[V047-SHOT] Village_Starter/haus_bauer nicht gefunden!")

	cm.shutdown()
	_ws.queue_free()
	cam.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_v047_shots"))
	quit(0)
