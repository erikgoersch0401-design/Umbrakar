extends SceneTree

## Live-Screenshots fuer v0.54.1:
## 1) v0541_01_schmiede_innen_moebel_und_schmied_am_amboss.png
## 2) v0541_02_bauernhaus_moebel_innen.png
## 3) v0541_03_metzger_aussen_und_innen_hackblock.png
## 4) v0541_04_wachturm_wendeltreppe_und_aussicht_mit_wache.png
## 5) v0541_05_dorf_uebersicht_mindestbestand_und_turm.png
## 6) v0541_06_wachturm_wendeltreppe_innen.png

const OUT_REPO := "res://docs/berichte/screenshots/v0541"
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
	print("[V0541-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws_c: WorldStructures, cm: ChunkManager, gen: TerrainGenerator) -> void:
	if _ws != null and _ws.player != null:
		_ws.player.global_position = pos
		_ws.player.velocity = Vector3.ZERO
	cm.update_player_position(pos, target - pos)
	if ws_c != null:
		ws_c.update_visibility(pos, maxf(800.0, _ws._get_structure_visibility_radius_m()))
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
		"name": "v0541 " + tag,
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
	_ws.day_night.set_time_state(13.5 / 24.0, 1)
	var ws_c := _ws.get_node_or_null("WorldStructures") as WorldStructures
	if ws_c != null:
		ws_c.update_day_night_lights(13.5 / 24.0)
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

	var tag1 := "v0541_wiesen"
	await _boot_world(tag1, "482917305", "gemaessigt")
	var cm1: ChunkManager = _ws.chunk_manager
	var gen1: TerrainGenerator = cm1.generator
	var ws1 := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var p1: PlayerController = _ws.player
	p1.set_paused(true)
	p1.visible = false
	var fm1: FaunaManager = _ws.fauna_manager
	var vc: Vector3 = ws1.village_plaza_meta[0]["center"] as Vector3
	_load_chunks_around(cm1, vc, 6)
	ws1.update_visibility(vc, 900.0)

	# Alle Dorfbewohner inkl. Dorfschmied, Dorfmetzger & Dorfwache spawnen
	if fm1 != null:
		fm1.set_process(false)
		fm1.clear_all()
		fm1.world_structures = ws1
		var cnt := fm1.spawn_residents_near(vc, 180.0)
		print("[V0541] Spawned residents=%d" % cnt)
		for d in ws1.building_doors:
			if d != null and is_instance_valid(d) and not d.is_open:
				d.toggle()
				d.step_animation(2.0)

	if _ws.world_hud != null:
		_ws.world_hud.visible = true

	# 1) Schmiede: unverstellte Sicht auf Dorfschmied mit Hammer am Amboss
	var sm := _find_building(ws1, "haus_schmied")
	var sm_xf := _b_xform(sm)
	if fm1 != null:
		for r in fm1.get_active_residents():
			if r.role_id == "schmied":
				for _t in 6:
					r._physics_process(0.15)
			elif r.role_id == "metzger":
				for _t in 6:
					r._physics_process(0.15)
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("Schmiede (begehbar) · Dorfschmied arbeitet am Amboss")
	var sm_cam := sm_xf * Vector3(1.85, 2.10, 4.35)
	var sm_tgt := sm_xf * Vector3(3.35, 1.05, 0.65)
	_set_cam(cam, sm_cam, sm_tgt, ws1, cm1, gen1)
	await _pump_frames(4)
	await _save_shot("v0541_01_schmiede_innen_moebel_und_schmied_am_amboss.png")

	# 2) Bauernhaus innen mit Bett, Tisch, Stuehlen, Schrank, Herdofen & Teppich
	var bh := _find_building(ws1, "haus_bauer")
	var bh_xf := _b_xform(bh)
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("Bauernhaus (Fachwerk) · Innenausbau")
	var bh_cam := bh_xf * Vector3(-0.15, 1.92, 1.95)
	var bh_tgt := bh_xf * Vector3(0.20, 0.95, -0.95)
	_set_cam(cam, bh_cam, bh_tgt, ws1, cm1, gen1)
	await _pump_frames(4)
	await _save_shot("v0541_02_bauernhaus_moebel_innen.png")

	# 3) Metzger aussen (rot-weisse Markise, Schild) & Blick hinein auf Hackblock, Tresen & Metzger
	var mz := _find_building(ws1, "metzger")
	var mz_xf := _b_xform(mz)
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("Metzger (begehbar) · Dorfmetzger am Hackblock")
	var mz_cam := mz_xf * Vector3(-0.95, 2.05, 5.45)
	var mz_tgt := mz_xf * Vector3(0.35, 1.45, -0.15)
	_set_cam(cam, mz_cam, mz_tgt, ws1, cm1, gen1)
	await _pump_frames(4)
	await _save_shot("v0541_03_metzger_aussen_und_innen_hackblock.png")

	# 4) Erhoehter Wachturm: Aussichtsplattform mit Dorfwache & weiter Aussicht
	var wt := _find_building(ws1, "wachturm")
	var wt_xf := _b_xform(wt)
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("Stein-Wachturm · Aussichtsplattform & Dorfwache")
	var wt_cam := wt_xf * Vector3(6.8, 12.1, 7.2)
	var wt_tgt := wt_xf * Vector3(-0.6, 10.1, 0.4)
	_set_cam(cam, wt_cam, wt_tgt, ws1, cm1, gen1)
	await _pump_frames(4)
	await _save_shot("v0541_04_wachturm_wendeltreppe_und_aussicht_mit_wache.png")

	# 5) Gesamtuebersicht Dorf mit Mindestbestand (Haeuser, 2 Marktstaende, Schmied, Metzger, hoher Turm)
	var pm: Dictionary = ws1.village_plaza_meta[0]
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("Dorf-Übersicht · %d Häuser, %d Marktstände, %d Schmied, %d Metzger, %d Wachturm" % [
			int(pm.get("house_count", 0)), int(pm.get("stall_count", 0)),
			int(pm.get("smith_count", 0)), int(pm.get("butcher_count", 0)), int(pm.get("watchtower_count", 0))
		])
	var ov_cam := vc + Vector3(30.0, 26.0, 34.0)
	ov_cam.y = maxf(ov_cam.y, gen1.get_surface_height_smooth(ov_cam.x, ov_cam.z) + 18.0)
	_set_cam(cam, ov_cam, vc + Vector3(0.0, 3.0, 0.0), ws1, cm1, gen1)
	await _pump_frames(4)
	await _save_shot("v0541_05_dorf_uebersicht_mindestbestand_und_turm.png")

	# 6) Wachturm innen durch geoeffnete Turmtuer: Wendeltreppe, Spindel, Gelaender & Waffenstaender
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("Stein-Wachturm · Wendeltreppe innen")
	var wt_in_cam := wt_xf * Vector3(-1.05, 2.05, 4.55)
	var wt_in_tgt := wt_xf * Vector3(0.05, 2.65, -0.15)
	_set_cam(cam, wt_in_cam, wt_in_tgt, ws1, cm1, gen1)
	await _pump_frames(4)
	await _save_shot("v0541_06_wachturm_wendeltreppe_innen.png")

	if _ws != null and is_instance_valid(_ws):
		_ws.free()
	cam.free()
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag1))
	print("[V0541] ALL DONE")
	quit(0)
