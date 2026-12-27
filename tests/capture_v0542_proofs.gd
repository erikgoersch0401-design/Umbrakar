extends SceneTree

## Live-Screenshots fuer v0.54.2:
## 1) v0542_01_marktstand_haendler_und_handelsfenster.png
## 2) v0542_02_dorfbrunnen_interaktiv_und_wasser_holen.png
## 3) v0542_03_daemmerung_dorf_schlaeft_in_betten.png
## 4) v0542_04_magierturm_zauberer_und_hexe_innen.png
## 5) v0542_05_zauberer_alchemie_handel_fenster.png
## 6) v0542_06_dorf_daemmerung_betten_und_turmwache.png

const OUT_REPO := "res://docs/berichte/screenshots/v0542"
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
	print("[V0542-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws_c: WorldStructures, cm: ChunkManager, gen: TerrainGenerator) -> void:
	if _ws != null and _ws.player != null:
		_ws.player.global_position = Vector3(pos.x, pos.y + 40.0, pos.z)
		_ws.player.velocity = Vector3.ZERO
	cm.update_player_position(pos, target - pos)
	if ws_c != null:
		ws_c.update_visibility(pos, maxf(800.0, _ws._get_structure_visibility_radius_m()))
	HollowMaterials.update_biome_maps(gen, pos, true)
	cam.global_position = pos
	cam.look_at(target, Vector3.UP)
	cam.current = true


func _set_doors_near(ws_c: WorldStructures, center: Vector3, radius: float, opened: bool) -> void:
	if ws_c == null:
		return
	for d in ws_c.building_doors:
		if d != null and is_instance_valid(d) and d.global_position.distance_to(center) <= radius:
			d.set_open_immediate(opened)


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


func _find_building(ws_c: WorldStructures, bid: String) -> Dictionary:
	for b_rec in ws_c.village_buildings_meta:
		if str(b_rec.get("id", "")) == bid:
			return b_rec
	return {}


func _b_xform(b_rec: Dictionary) -> Transform3D:
	var bp: Vector3 = b_rec.get("pos", Vector3.ZERO) as Vector3
	var yr := deg_to_rad(float(b_rec.get("yaw_deg", 0.0)))
	return Transform3D(Basis(Vector3.UP, yr), bp)


func _boot_world(tag: String, use_seed: String, temp_zone: String) -> void:
	if _ws != null and is_instance_valid(_ws):
		_ws.free()
		_ws = null
		await _pump_frames(2)
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v0542 " + tag,
		"seed": use_seed,
		"difficulty": "Sanft",
		"temperature_zone": temp_zone
	}, "user://tmp_" + tag, 6)
	for _w in 40:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(3)
	var cm: ChunkManager = _ws.chunk_manager
	cm.override_render_distance = 10
	cm.target_render_distance = 10
	cm._apply_prop_visibility_to_loaded_chunks()
	_ws._apply_performance_preset("Hoch")
	_ws._is_paused = false
	paused = false
	_ws.day_night.paused = true
	_ws.tide_cycle.paused = true
	_ws.tide_cycle.set_tide_phase(0.0)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	_ws.day_night.set_time_state(12.5 / 24.0, 1)
	var ws_c := _ws.get_node_or_null("WorldStructures") as WorldStructures
	if ws_c != null:
		ws_c.update_day_night_lights(12.5 / 24.0)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)

	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.08
	cam.far = 1400.0
	root.add_child(cam)

	var tag1 := "v0542_wiesen"
	await _boot_world(tag1, "482917305", "gemaessigt")
	var cm1: ChunkManager = _ws.chunk_manager
	var gen1: TerrainGenerator = cm1.generator
	var ws1 := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var p1: PlayerController = _ws.player
	p1.set_paused(true)
	p1.visible = false
	var inv: PlayerInventory = _ws.inventory
	inv.add_item("holz", 12)
	inv.add_item("stein", 14)
	inv.add_item("fasern", 10)
	inv.add_item("kohle", 6)
	inv.add_item("beeren", 12)
	inv.add_item("pilz", 6)
	inv.add_item("blume", 6)
	inv.add_item("heilkraeuter", 8)
	inv.add_item("kristall", 3)
	inv.add_item("wasser", 3)
	inv.add_item("holzbretter", 8)

	var fm1: FaunaManager = _ws.fauna_manager
	var vc: Vector3 = ws1.village_plaza_meta[0]["center"] as Vector3
	_load_chunks_around(cm1, vc, 6)
	ws1.update_visibility(vc, 900.0)

	if fm1 != null:
		fm1.set_process(false)
		fm1.clear_all()
		fm1.world_structures = ws1
		fm1.set_time_of_day(12.5 / 24.0)
		var cnt := fm1.spawn_residents_near(vc, 180.0)
		print("[V0542] Spawned residents=%d beds=%d" % [cnt, int(ws1.village_plaza_meta[0].get("bed_count", 0))])
		for d in ws1.building_doors:
			if d != null and is_instance_valid(d) and not d.is_open:
				d.toggle()
				d.step_animation(2.0)

	var merchant_r: VillageResident = null
	var wizard_r: VillageResident = null
	var witch_r: VillageResident = null
	for rr in fm1.get_active_residents():
		if rr.role_id == "haendler" and merchant_r == null:
			merchant_r = rr
		elif rr.role_id == "zauberer" and wizard_r == null:
			wizard_r = rr
		elif rr.role_id == "hexe" and witch_r == null:
			witch_r = rr

	if _ws.world_hud != null:
		_ws.world_hud.visible = true
	p1.global_position = vc + Vector3(0.0, 40.0, 0.0)

	# 1) Marktstand-Haendler & offenes Handelsfenster (Umbrakar-Blau)
	var stall := _find_building(ws1, "haus_marktstand")
	var st_xf := _b_xform(stall)
	if merchant_r != null:
		merchant_r.global_position = merchant_r.work_pos
		merchant_r.rotation.y = atan2((st_xf * Vector3(-0.15, 1.0, 2.6)).x - merchant_r.global_position.x, (st_xf * Vector3(-0.15, 1.0, 2.6)).z - merchant_r.global_position.z)
		_ws._open_trade_panel(merchant_r)
	_set_cam(cam, st_xf * Vector3(-0.2, 2.05, 4.9), st_xf * Vector3(-0.15, 1.2, 0.2), ws1, cm1, gen1)
	await _pump_frames(4)
	await _save_shot("v0542_01_marktstand_haendler_und_handelsfenster.png")
	_ws._close_trade_panel()

	# 2) Interaktiver Dorfbrunnen: Eimer gesenkt + Haendler holt mit Eimer Wasser
	var well_e := ws1.find_nearest_village_well(vc, 5.0)
	if not well_e.is_empty():
		ws1.trigger_well_draw_animation(well_e, "Markthändler")
		well_e["draw_anim_t"] = 1.2
		ws1.step_animations(0.01)
	if merchant_r != null:
		var stand_p := well_e.get("stand_pos", vc + Vector3(0.0, 0.0, 1.85)) as Vector3
		merchant_r.is_fetching_water = true
		merchant_r._fetch_stage = 2
		merchant_r._fetch_timer = 5.0
		merchant_r.global_position = stand_p
		merchant_r.rotation.y = atan2(vc.x - stand_p.x, vc.z - stand_p.z)
		if merchant_r._water_bucket_prop != null:
			merchant_r._water_bucket_prop.visible = true
	_set_cam(cam, vc + Vector3(3.4, 2.15, 3.8), vc + Vector3(0.0, 0.95, 0.2), ws1, cm1, gen1)
	await _pump_frames(4)
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("[E] Dorfbrunnen · Quellwasser schöpfen")
	await _save_shot("v0542_02_dorfbrunnen_interaktiv_und_wasser_holen.png")
	if merchant_r != null:
		merchant_r.is_fetching_water = false
		if merchant_r._water_bucket_prop != null:
			merchant_r._water_bucket_prop.visible = false
		merchant_r.global_position = merchant_r.work_pos

	# 4) Magierturm innen: Tuer zu (hinter Kamera), Zauberer & Hexe in gut lesbarer 3/4-Ansicht
	var wiz := _find_building(ws1, "haus_zauberer")
	var wz_xf := _b_xform(wiz)
	_set_doors_near(ws1, wz_xf * Vector3(0.0, 1.0, 2.2), 4.5, false)
	if wizard_r != null:
		wizard_r.global_position = wizard_r.work_pos
		wizard_r.is_working = true
		wizard_r.rotation.y = atan2((wz_xf * Vector3(-0.35, 1.0, 1.85)).x - wizard_r.global_position.x, (wz_xf * Vector3(-0.35, 1.0, 1.85)).z - wizard_r.global_position.z)
	if witch_r != null:
		witch_r.global_position = witch_r.work_pos
		witch_r.is_working = true
		witch_r.rotation.y = atan2((wz_xf * Vector3(0.35, 1.0, 1.85)).x - witch_r.global_position.x, (wz_xf * Vector3(0.35, 1.0, 1.85)).z - witch_r.global_position.z)
	_set_cam(cam, wz_xf * Vector3(0.0, 1.92, 1.92), wz_xf * Vector3(0.0, 1.12, -0.55), ws1, cm1, gen1)
	await _pump_frames(4)
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("Magierturm · Dorfzauberer & Dorfhexe brauen mit Quellwasser")
	await _save_shot("v0542_04_magierturm_zauberer_und_hexe_innen.png")
	_set_doors_near(ws1, wz_xf * Vector3(0.0, 1.0, 2.2), 4.5, true)

	# 5) Zauberer Alchemie-Handelsfenster mit Wasser-Rezepten & Live-Wasservorrat
	if wizard_r != null:
		_ws._open_trade_panel(wizard_r)
	await _pump_frames(4)
	await _save_shot("v0542_05_zauberer_alchemie_handel_fenster.png")
	_ws._close_trade_panel()

	# 3) Daemmerung (18:20): Dorf schlaeft in den Betten (Tuer zu fuer freie Sicht auf alle 3 Betten)
	_ws.day_night.set_time_state(18.33 / 24.0, 1)
	ws1.update_day_night_lights(18.33 / 24.0)
	fm1.set_time_of_day(18.33 / 24.0)
	for rr in fm1.get_active_residents():
		if rr.role_id != "wache" and rr.has_bed:
			rr._enter_sleep_immediately()
	var bh := _find_building(ws1, "haus_bauer")
	var bh_xf := _b_xform(bh)
	_set_doors_near(ws1, bh_xf * Vector3(0.0, 1.0, 2.2), 4.5, false)
	_set_cam(cam, bh_xf * Vector3(1.15, 2.05, 1.80), bh_xf * Vector3(-1.35, 0.85, -0.55), ws1, cm1, gen1)
	await _pump_frames(4)
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("Bauernhaus · Dämmerung 18:20 — Dorfbewohner schlafen")
	await _save_shot("v0542_03_daemmerung_dorf_schlaeft_in_betten.png")
	_set_doors_near(ws1, bh_xf * Vector3(0.0, 1.0, 2.2), 4.5, true)

	# 6) Dorf-Uebersicht in der Daemmerung (18:20, Laternen an, Marktstaende leer, Turmwache wach)
	var pm: Dictionary = ws1.village_plaza_meta[0]
	var ov_cam := vc + Vector3(24.0, 20.0, 28.0)
	ov_cam.y = maxf(ov_cam.y, gen1.get_surface_height_smooth(ov_cam.x, ov_cam.z) + 14.0)
	_set_cam(cam, ov_cam, vc + Vector3(0.0, 2.5, 0.0), ws1, cm1, gen1)
	await _pump_frames(4)
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("Dämmerung 18:20 · %d Betten für %d Bewohner · Dorfwache aktiv" % [int(pm.get("bed_count", 0)), int(pm.get("resident_plan_count", 0))])
	await _save_shot("v0542_06_dorf_daemmerung_betten_und_turmwache.png")

	if _ws != null and is_instance_valid(_ws):
		_ws.free()
	cam.free()
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag1))
	print("[V0542] ALL DONE")
	quit(0)
