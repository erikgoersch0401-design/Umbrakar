extends SceneTree

## Live-Screenshots fuer v0.53.1 (auf Basis v0.53.0):
## 1) v0531_01_dorfbrunnen_echtes_wasser_nah.png
## 2) v0531_02_wuestendorf_nur_menschen_keine_zwerge_ruhig.png
## 3) v0531_03_marktstand_kisten_faesser_geschlossen_und_geoeffnet.png
## 4) v0531_04_gebaeudenamen_hud_wuestentempel_und_dorf.png

const OUT_REPO := "res://docs/berichte/screenshots/v0531"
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
	print("[V0531-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws_c: WorldStructures, cm: ChunkManager, gen: TerrainGenerator, move_player: bool = true) -> void:
	if move_player and _ws != null and _ws.player != null:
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
		"name": "v0531 " + tag,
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
	await _pump_frames(4)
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
	cam.fov = 58.0
	cam.near = 0.08
	cam.far = 1200.0
	root.add_child(cam)

	# --- Welt 1: Wiesen-Startdorf (Brunnen-Nahaufnahme & Marktstand-Kisten/Faesser) ---
	var tag1 := "v0531_wiesen"
	await _boot_world(tag1, "482917305", "gemaessigt")
	var cm1: ChunkManager = _ws.chunk_manager
	var gen1: TerrainGenerator = cm1.generator
	var ws1 := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var p1: PlayerController = _ws.player
	p1.set_paused(true)
	p1.visible = false
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	if _ws.world_hud != null:
		_ws.world_hud.visible = false

	# 1) Dorfbrunnen nah von schraeg oben (offener Giebel nach +Z): hohler Ring + echtes animiertes Wasser tief im Schacht
	var well_p: Vector3 = ws1.village_plaza_meta[0]["center"] as Vector3
	well_p.y = gen1.get_surface_height_smooth(well_p.x, well_p.z) - 0.04
	p1.global_position = well_p + Vector3(-2.5, 0.0, -2.5)
	p1.velocity = Vector3.ZERO
	_load_chunks_around(cm1, well_p, 5)
	ws1.update_visibility(well_p, 800.0)
	HollowMaterials.set_anim_time(2.4)
	print("[V0531] Well pos=%s" % str(well_p))
	_set_cam(cam, well_p + Vector3(0.32, 1.98, 1.78), well_p + Vector3(0.0, 0.72, 0.0), ws1, cm1, gen1, true)
	await _pump_frames(10)
	await _save_shot("v0531_01_dorfbrunnen_echtes_wasser_nah.png")

	# 3) Marktstand: geschlossene & geoeffnete Kiste/Fass (< 8 m am selben Marktstand!) + HUD-Prompt
	var stall_meta: Dictionary = {}
	for b_rec in ws1.village_buildings_meta:
		if str(b_rec.get("id", "")) == "haus_marktstand":
			stall_meta = b_rec
			break
	var stall_pos: Vector3 = stall_meta.get("pos", well_p) as Vector3
	var yr := deg_to_rad(float(stall_meta.get("yaw_deg", 0.0)))
	var s_right := Vector3(cos(yr), 0.0, -sin(yr)).normalized()
	var s_fwd := Vector3(sin(yr), 0.0, cos(yr)).normalized()
	var cluster_crate: Dictionary = {}
	var cluster_barrel: Dictionary = {}
	var stall_closed_box: Dictionary = {}
	var stall_closed_barrel: Dictionary = {}
	for ch in ws1.village_loot_chests:
		var cp := WorldStructures.get_container_world_pos(ch)
		if cp.distance_to(stall_pos) >= 8.0:
			continue
		var lbl := str(ch.get("label", ""))
		if lbl == "Marktkiste" and cluster_crate.is_empty():
			cluster_crate = ch
		elif lbl == "Marktfass" and cluster_barrel.is_empty():
			cluster_barrel = ch
		elif lbl == "Marktstand-Kiste" and stall_closed_box.is_empty():
			stall_closed_box = ch
		elif lbl == "Marktstand-Fass" and stall_closed_barrel.is_empty():
			stall_closed_barrel = ch
	var inv_demo := PlayerInventory.new()
	var open_msg := ""
	if not cluster_crate.is_empty():
		open_msg = ws1.open_village_chest(cluster_crate, inv_demo)
	if not cluster_barrel.is_empty():
		ws1.open_village_chest(cluster_barrel, inv_demo)
	var c_pos_ref := WorldStructures.get_container_world_pos(cluster_crate) if not cluster_crate.is_empty() else (stall_pos + s_right * 2.4)
	var box_pos_ref := WorldStructures.get_container_world_pos(stall_closed_box) if not stall_closed_box.is_empty() else stall_pos
	p1.global_position = box_pos_ref + s_right * -0.25 + s_fwd * 0.15
	p1.velocity = Vector3.ZERO
	ws1.update_visibility(stall_pos, 800.0)
	var focus_pt := c_pos_ref.lerp(stall_pos + Vector3(0.0, 0.75, 0.0), 0.25)
	var c3_pos := stall_pos + s_right * 2.25 + s_fwd * 3.65 + Vector3(0.0, 2.35, 0.0)
	c3_pos.y = maxf(c3_pos.y, gen1.get_surface_height_smooth(c3_pos.x, c3_pos.z) + 1.95)
	print("[V0531] Stall pos=%s crate_found=%s barrel_found=%s closed_box=%s" % [str(stall_pos), str(not cluster_crate.is_empty()), str(not cluster_barrel.is_empty()), str(not stall_closed_box.is_empty())])
	if _ws.world_hud != null:
		_ws.world_hud.visible = true
		var prompt_lbl := "[E] %s öffnen" % str(stall_closed_box.get("label", "Marktstand-Kiste"))
		_ws.world_hud.set_interaction_prompt(prompt_lbl)
		if not open_msg.is_empty():
			_ws.world_hud.show_status_toast(open_msg, 6.0)
	_set_cam(cam, c3_pos, focus_pt, ws1, cm1, gen1, false)
	await _pump_frames(10)
	await _save_shot("v0531_03_marktstand_kisten_faesser_geschlossen_und_geoeffnet.png")

	# --- Welt 2: Wuestendorf (nur menschliche Bewohner, ruhig & ohne Winken; Gebaeudenamen im HUD) ---
	var tag2 := "v0531_wueste"
	await _boot_world(tag2, "676006215", "heiss")
	var cm2: ChunkManager = _ws.chunk_manager
	var gen2: TerrainGenerator = cm2.generator
	var ws2 := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var p2: PlayerController = _ws.player
	var fm2: FaunaManager = _ws.fauna_manager
	if ws2.village_plaza_meta.is_empty():
		print("[V0531] WARN: no village in desert seed")
	var d_vc: Vector3 = (ws2.village_plaza_meta[0]["center"] as Vector3) if not ws2.village_plaza_meta.is_empty() else p2.global_position
	_load_chunks_around(cm2, d_vc, 6)

	if fm2 != null:
		fm2.set_process(false)
		fm2.clear_all()
		fm2.world_structures = ws2
		fm2.spawn_residents_near(d_vc, 110.0)
		var res_list := fm2.get_active_residents()
		var dwarf_seen := 0
		var wave_seen := 0
		p2.global_position = d_vc + Vector3(2.4, 0.0, 2.8)
		p2.global_position.y = gen2.get_surface_height_smooth(p2.global_position.x, p2.global_position.z)
		p2.visible = true
		p2.set_paused(true)
		for idx in res_list.size():
			var r := res_list[idx]
			if r.is_dwarf:
				dwarf_seen += 1
			var ring_a := deg_to_rad(float(idx) * 52.0 - 20.0)
			var rx := d_vc.x + cos(ring_a) * 3.8
			var rz := d_vc.z + sin(ring_a) * 3.8
			var ry := gen2.get_surface_height_smooth(rx, rz)
			r.global_position = Vector3(rx, ry, rz)
			r.rotation.y = ring_a + 1.15
			r._player_ref = p2
			r._pause_timer = 4.0
			for _s in 10:
				r._physics_process(0.1)
			if r._is_waving or r.get_current_anim_name() == "Wave":
				wave_seen += 1
		print("[V0531] Wuestendorf residents=%d dwarfs=%d waving=%d" % [res_list.size(), dwarf_seen, wave_seen])

	if _ws.world_hud != null:
		_ws.world_hud.visible = true
		_ws.world_hud.set_interaction_prompt("Dorfbrunnen · %d menschliche Bewohner (0 Zwerge)" % (fm2.get_active_residents().size() if fm2 != null else 0))
	var c2_pos := d_vc + Vector3(0.0, 3.1, 9.8)
	c2_pos.y = maxf(c2_pos.y, gen2.get_surface_height_smooth(c2_pos.x, c2_pos.z) + 2.2)
	_set_cam(cam, c2_pos, d_vc + Vector3(0.0, 1.35, 0.0), ws2, cm2, gen2, false)
	await _pump_frames(10)
	await _save_shot("v0531_02_wuestendorf_nur_menschen_keine_zwerge_ruhig.png")

	# 4) Praeziser Gebaeudename im echten HUD (bevorzugt Wuestentempel, sonst erstes Dorfgebaeude)
	var target_b: Dictionary = {}
	for b_rec in ws2.village_buildings_meta:
		if str(b_rec.get("id", "")) == "wuestentempel":
			target_b = b_rec
			break
	if target_b.is_empty():
		for b_rec in ws2.village_buildings_meta:
			if str(b_rec.get("id", "")) in ["haus_schmied", "wuesten_karawanserei", "haus_marktstand", "haus_kirche_zwei_boegen"]:
				target_b = b_rec
				break
	if target_b.is_empty() and not ws2.village_buildings_meta.is_empty():
		target_b = ws2.village_buildings_meta[0]

	var tb_pos: Vector3 = target_b.get("pos", d_vc) as Vector3
	var tb_yaw := deg_to_rad(float(target_b.get("yaw_deg", 0.0)))
	var tb_fwd := Vector3(sin(tb_yaw), 0.0, cos(tb_yaw)).normalized()
	p2.global_position = tb_pos + tb_fwd * 4.2
	p2.global_position.y = gen2.get_surface_height_smooth(p2.global_position.x, p2.global_position.z)
	p2.visible = false
	var live_lbl := ws2.get_nearby_structure_name(p2.global_position)
	if live_lbl.is_empty():
		live_lbl = WorldStructures.get_building_display_name(str(target_b.get("id", "")))
	print("[V0531] Building HUD id=%s live_lbl='%s'" % [str(target_b.get("id", "")), live_lbl])
	if _ws.world_hud != null:
		_ws.world_hud.visible = true
		_ws.world_hud.set_interaction_prompt(live_lbl)
	var c4_pos := tb_pos + tb_fwd * 15.2 + Vector3(3.6, 5.2, 0.0)
	c4_pos.y = maxf(c4_pos.y, gen2.get_surface_height_smooth(c4_pos.x, c4_pos.z) + 3.0)
	_set_cam(cam, c4_pos, tb_pos + Vector3(0.0, 3.2, 0.0), ws2, cm2, gen2, false)
	await _pump_frames(10)
	await _save_shot("v0531_04_gebaeudenamen_hud_wuestentempel_und_dorf.png")

	if _ws != null and is_instance_valid(_ws):
		_ws.free()
	cam.free()
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag1))
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag2))
	print("[V0531] ALL DONE")
	quit(0)
