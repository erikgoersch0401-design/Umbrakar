extends SceneTree

## Live-Screenshots fuer v0.49.0 (Eriks Kritikpunkte direkt im Spiel verifiziert):
## 1) Sandgebirge-Duenen-Panorama (gold-ocker, geschwungen, kein Schnee, keine spitzen Kegel)
## 2) Sandgebirge-Dorf & PBR-Dorfbrunnen (organisch eingebettet, warme Terrakotta-Harmonisierung)
## 3) PBR-Fischerhuette + Holzsteg + begehbare 2-stufige Bootstreppe + PBR-Boot bei Ebbe (Y=62)
## 4) Oberboden-Schachtkopf (echtes schacht_eingang.glb + A-Rahmen + Gleise) & PBR-Bunkertuer
## 5) Aktiver Tiefenfels-Bunker (PBR Beton/Basalt/Stahl, Rippen, Kaefigleuchten, CCTV-Kamera, PBR-Wache)
## 6) Kristalltiefe (echte 3D-Kristall-GLBs, Gletschereis-PBR, dunkle Mineralpfuetzen, feine Tropfen, geriggte Hetzer)
## 7) Gemaessigtes/Kuehles Wiesen- & Gebirgs-Panorama (weite gestufte Huegelketten statt Kegel)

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
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var c2 := Vector2i(cc.x + dx, cc.y + dz)
			if cm._chunks.has(c2) and not bool(cm._chunks[c2].get("has_underground", false)):
				cm._remesh_loaded_chunk(c2, true)
	_ws._update_underwater_mood()
	await _pump_frames(4)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[V049-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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
		"name": "v049 Live-Check",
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


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)

	var ctx := await _boot_world("32052940", "heiss", "v049_desert")
	var cm: ChunkManager = ctx["cm"]
	var gen: TerrainGenerator = ctx["gen"]
	var ws_node: WorldStructures = ctx["ws"]
	var player: PlayerController = ctx["player"]
	var cam: Camera3D = ctx["cam"]

	# 1) Sandgebirge Duenen-Panorama
	var sp_sand := gen.find_spawn_position()
	var s_info := gen.get_column_info(int(floor(sp_sand.x)), int(floor(sp_sand.z)))
	if int(s_info["biome"]) != TerrainGenerator.BIOME_SAND_MOUNTAIN:
		var sres := gen.find_nearest_biome(sp_sand.x, sp_sand.z, TerrainGenerator.BIOME_SAND_MOUNTAIN, 8000)
		if bool(sres.get("found", false)):
			sp_sand = sres["pos"]
	_load_chunks_around(cm, sp_sand, 5)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, sp_sand, true)
	var sy_sand := float(gen.get_column_info(int(floor(sp_sand.x)), int(floor(sp_sand.z)))["surface_y_f"])
	_set_cam(cam, Vector3(sp_sand.x + 28.0, sy_sand + 22.0, sp_sand.z + 36.0), Vector3(sp_sand.x - 40.0, sy_sand + 2.0, sp_sand.z - 55.0), ws_node, cm, gen)
	await _pump_frames(12)
	await _save_shot("v049_01_sandgebirge_duenen_panorama.png")

	# 2) Dorf & PBR-Dorfbrunnen im Sandgebirge
	var v_lm := ws_node.get_landmark("dorf_sandgebirge")
	if v_lm == Vector3.ZERO:
		v_lm = ws_node.get_landmark("dorf")
	print("[V049-VILLAGE] lm=%s" % str(v_lm))
	_load_chunks_around(cm, v_lm, 4)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, v_lm, true)
	var vy_cam := float(gen.get_column_info(int(floor(v_lm.x + 16.0)), int(floor(v_lm.z + 18.0)))["surface_y_f"])
	_set_cam(cam, Vector3(v_lm.x + 16.0, maxf(v_lm.y + 8.5, vy_cam + 6.5), v_lm.z + 18.0), v_lm + Vector3(-4.0, 1.0, -6.0), ws_node, cm, gen)
	await _pump_frames(12)
	await _save_shot("v049_02_dorf_sandgebirge_integration.png")

	# 3) PBR-Fischerhuette + Holzsteg + begehbare 2-stufige Bootstreppe + PBR-Boot bei Ebbe (Y=62.0!)
	_ws.tide_cycle.set_tide_phase(0.75)
	var ebbe_wl: float = _ws.tide_cycle.get_water_level()
	cm.set_water_level_offset(_ws.tide_cycle.get_tide_offset())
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
	var p_len: float = float(harbor_meta.get("pier_len", 16.0))
	var side_v := Vector3(-w_dir.z, 0.0, w_dir.x)
	_load_chunks_around(cm, (hut_p + p_end) * 0.5, 4)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, (hut_p + p_end) * 0.5, true)
	for b in ws_node.boats:
		if is_instance_valid(b):
			for _bi in 40:
				b.step_boat(0.1, 0.0, 0.0, gen, ebbe_wl)
	var mid_h := (hut_p + p_end) * 0.5
	var p_sc := clampf(p_len / 16.0, 1.0, 1.65)
	# Kamera auf der Treppen-/Boots-Seite (+side_v) schraeg aufs Wasser!
	var cam3_pos := mid_h + side_v * (14.5 * p_sc) + w_dir * (10.5 * p_sc) + Vector3(0.0, 4.4, 0.0)
	var cam3_tgt := mid_h + side_v * 1.4 + w_dir * 1.2 + Vector3(0.0, -1.6, 0.0)
	print("[V049-HARBOR] hut=%s p_len=%.1f ebbe_wl=%.2f pier_y=%.2f low_dock_y=%.2f boats=%d" % [str(hut_p), p_len, ebbe_wl, float(harbor_meta.get("pier_y", 0.0)), float(harbor_meta.get("low_dock_y", 0.0)), ws_node.boats.size()])
	_set_cam(cam, cam3_pos, cam3_tgt, ws_node, cm, gen)
	await _pump_frames(12)
	await _save_shot("v049_03_fischerhuette_steg_treppe_boot.png")

	# Normalwasser fuer Oberflaechen-Zugaenge
	_ws.tide_cycle.set_tide_phase(0.0)
	cm.set_water_level_offset(0.0)

	# 4) Oberboden-Schachtkopf (schacht_eingang.glb + A-Rahmen + Gleise) & PBR-Bunkertuer
	var sh_pos := gen.get_surface_shaft_pos()
	var bk_pos := gen.get_surface_bunker_entry_pos()
	print("[V049-ENTRIES] sh=%s bk=%s" % [str(sh_pos), str(bk_pos)])
	var focus_mid := (sh_pos + bk_pos) * 0.5 if (sh_pos != Vector3.ZERO and bk_pos != Vector3.ZERO) else sh_pos
	_load_chunks_around(cm, focus_mid, 4)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, focus_mid, true)
	var cam4_pos := Vector3(sh_pos.x + 14.0, sh_pos.y + 8.5, sh_pos.z + 16.0)
	var cam4_tgt := sh_pos + Vector3(2.0, 1.8, 0.0)
	if sh_pos != Vector3.ZERO and bk_pos != Vector3.ZERO:
		var dir_sb := (bk_pos - sh_pos).normalized()
		var perp := Vector3(-dir_sb.z, 0.0, dir_sb.x)
		var cand_a := focus_mid + perp * 22.0
		var cand_b := focus_mid - perp * 22.0
		var ga := float(gen.get_column_info(int(floor(cand_a.x)), int(floor(cand_a.z)))["surface_y_f"])
		var gb := float(gen.get_column_info(int(floor(cand_b.x)), int(floor(cand_b.z)))["surface_y_f"])
		var best_c := cand_a if ga <= gb else cand_b
		var g_cam4 := minf(ga, gb)
		cam4_pos = Vector3(best_c.x, maxf(focus_mid.y + 8.5, g_cam4 + 6.0), best_c.z)
		cam4_tgt = focus_mid + Vector3(0.0, 1.5, 0.0)
	_set_cam(cam, cam4_pos, cam4_tgt, ws_node, cm, gen)
	await _pump_frames(12)
	await _save_shot("v049_04_oberboden_schachtkopf_bunkertuer.png")

	# Soft Fill-Light fuer klare Hoehlen-Lesbarkeit in llvmpipe
	var cave_fill := OmniLight3D.new()
	cave_fill.light_color = Color(0.90, 0.94, 1.0)
	cave_fill.light_energy = 0.85
	cave_fill.omni_range = 24.0
	root.add_child(cave_fill)

	# 5) Aktiver Tiefenfels-Bunker: PBR-Waende/Boden, Stahlrippen, Rohre, Kaefigleuchten, Kamera & PBR-Wache
	var vp_pos := ws_node.get_vault_door_pos()
	ws_node.try_interact_underground_bunker(vp_pos, false)
	if _ws.fauna_manager != null:
		_ws.fauna_manager.clear_all()
		var guard: FaunaCreature = _ws.fauna_manager.spawn_underground_mob("bunker_wache", Vector3(vp_pos.x + 1.38, vp_pos.y - 1.18, vp_pos.z + 1.85), "cap_bunker")
		if guard != null:
			guard.set_physics_process(false)
			guard.rotation.y = PI + 0.42 # Visier schaut schraeg zur Kamera
	var cam5_pos := Vector3(vp_pos.x + 0.25, vp_pos.y + 0.55, vp_pos.z + 4.18)
	var cam5_tgt := Vector3(vp_pos.x + 0.15, vp_pos.y + 0.48, vp_pos.z + 0.15)
	cave_fill.global_position = Vector3(vp_pos.x + 0.2, vp_pos.y + 1.8, vp_pos.z + 2.8)
	await _settle_underground(cm, player, cam, cam5_pos, cam5_tgt, ws_node, gen, 10)
	await _save_shot("v049_05_tiefenfels_bunker_pbr_wache.png")

	# 6) Kristalltiefe: echte 3D-Kristall-GLBs, Gletschereis-PBR, dunkle Mineralpfuetzen, feine Tropfen, geriggte Hetzer
	var kr_res := gen.find_crystal_depths_chamber(0.0, 0.0, false)
	var kc: Vector3 = kr_res.get("pos", Vector3(180.0, 0.0, 140.0))
	var dc: Vector3 = kr_res.get("drip_center", kc)
	var ic: Vector3 = kr_res.get("ice_center", kc + Vector3(-7.5, 0.0, -2.0))
	var kfl := float(kr_res.get("floor_y", dc.y - 4.4))
	if _ws.fauna_manager != null:
		var pack_offsets: Array[Vector3] = [
			Vector3(-1.8, 0.05, -0.5),
			Vector3(1.2, 0.05, -2.2),
			Vector3(2.8, 0.05, 0.4),
		]
		for pi in pack_offsets.size():
			var km: FaunaCreature = _ws.fauna_manager.spawn_underground_mob("kristall_hetzer", Vector3(dc.x, kfl, dc.z) + pack_offsets[pi], "cap_kristall")
			if km != null:
				km.set_physics_process(false)
				km.rotation.y = -0.35 + float(pi) * 0.45
	var cam6_pos := Vector3((dc.x + ic.x) * 0.5 - 3.5, kfl + 2.35, dc.z + 6.4)
	var cam6_tgt := Vector3((dc.x + ic.x) * 0.5 + 1.0, kfl + 1.25, dc.z - 2.6)
	cave_fill.light_color = Color(0.68, 0.86, 1.0)
	cave_fill.light_energy = 1.05
	cave_fill.omni_range = 34.0
	cave_fill.global_position = Vector3((dc.x + ic.x) * 0.5, kfl + 4.4, dc.z + 2.2)
	await _settle_underground(cm, player, cam, cam6_pos, cam6_tgt, ws_node, gen, 14)
	await _save_shot("v049_06_kristalltiefe_real_crystals_mobs.png")

	cave_fill.queue_free()
	await _teardown_world(ctx, "v049_desert")

	# 7) Kuehles / Gemaessigtes Wiesen- & Gebirgs-Panorama (weite gestufte Huegelketten statt Kegel!)
	var ctx2 := await _boot_world("482917305", "kuehl", "v049_hills")
	var cm2: ChunkManager = ctx2["cm"]
	var gen2: TerrainGenerator = ctx2["gen"]
	var ws2: WorldStructures = ctx2["ws"]
	var cam2: Camera3D = ctx2["cam"]
	var sp2 := gen2.find_spawn_position()
	_load_chunks_around(cm2, sp2, 5)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen2, sp2, true)
	var sy2 := float(gen2.get_column_info(int(floor(sp2.x)), int(floor(sp2.z)))["surface_y_f"])
	_set_cam(cam2, Vector3(sp2.x + 26.0, sy2 + 24.0, sp2.z + 34.0), Vector3(sp2.x - 60.0, sy2 + 6.0, sp2.z - 80.0), ws2, cm2, gen2)
	await _pump_frames(12)
	await _save_shot("v049_07_gebirge_wiesen_panorama.png")
	await _teardown_world(ctx2, "v049_hills")
	quit(0)
