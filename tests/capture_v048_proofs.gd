extends SceneTree

## Live-Screenshots fuer v0.48.0:
## 1) Neue Welt erstellen Dialog mit Start-Temperaturzone unter Seed
## 2) Sandgebirge (Start-Zone 'heiss'): keine Himmelsrisse, geerdete Felsen/Buesche
## 3) Fischerhuette trocken + Boot auf Ebbe-Wasser (Y=62) ohne Schweben
## 4) Oberboden-Schachtkopf & Bunkertuer (trocken!) mit umbrochenem Top-Right Status-Toast
## 5) Aktiver Tiefenfels-Bunker: Innenansicht mit Kamera, Wache, rotem Alarm & grauem Fels
## 6) Kristalltiefe: Kristall-Hetzer-Rudel, Erze, Eisflaeche & Kristalltropfen-Regen

const OUT_REPO := "res://docs/berichte/screenshots/v048"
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
	print("[V048-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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

	# 1) Neue Welt erstellen Dialog mit Temperaturzonen-Auswahl unter Seed
	var mm_packed := load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	if mm_packed != null:
		var mm := mm_packed.instantiate()
		root.add_child(mm)
		await _pump_frames(4)
		var cwd := mm.get_node_or_null("CreateWorldDialog")
		if cwd != null:
			if cwd.has_method("open_dialog"):
				cwd.open_dialog()
			else:
				cwd.visible = true
			if cwd.has_method("set_temperature_zone"):
				cwd.set_temperature_zone("heiss")
			var name_ed := cwd.find_child("WorldNameEdit", true, false) as LineEdit
			if name_ed != null:
				name_ed.text = "Wüsten-Expedition"
			var seed_ed := cwd.find_child("SeedEdit", true, false) as LineEdit
			if seed_ed != null:
				seed_ed.text = "32052940"
		await _pump_frames(6)
		await _save_shot("v048_01_neue_welt_temperaturzone.png")
		mm.queue_free()
		await _pump_frames(3)
	else:
		printerr("[V048-SHOT] MainMenu.tscn konnte nicht geladen werden!")

	# Welt fuer In-Game-Beweisbilder (Seed 32052940, Startzone 'heiss' -> Sandgebirge!)
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": "v048-proof",
		"name": "v048 Live-Check",
		"seed": "32052940",
		"difficulty": "Sanft",
		"temperature_zone": "heiss"
	}, "user://tmp_v048_shots", 4)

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
	cam.far = 1100.0
	root.add_child(cam)

	# 2) Sandgebirge: keine vertikalen Himmelsrisse, geerdete Felsen/Buesche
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
	var cam2_pos := Vector3(sp_sand.x + 18.0, sy_sand + 12.0, sp_sand.z + 24.0)
	var cam2_tgt := Vector3(sp_sand.x - 16.0, sy_sand + 3.0, sp_sand.z - 22.0)
	if _ws.world_hud != null:
		_ws.world_hud.visible = false
	_set_cam(cam, cam2_pos, cam2_tgt, ws_node, cm, gen)
	await _pump_frames(12)
	await _save_shot("v048_02_sandgebirge_keine_risse_keine_schweber.png")

	# 3) Fischerhuette trocken & Boot auf Ebbe-Wasser (phase=0.75 -> Y=62.0!)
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
	var side_v := Vector3(-w_dir.z, 0.0, w_dir.x)
	_load_chunks_around(cm, (hut_p + p_end) * 0.5, 4)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, (hut_p + p_end) * 0.5, true)
	for b in ws_node.boats:
		if is_instance_valid(b):
			for _bi in 40:
				b.step_boat(0.1, 0.0, 0.0, gen, ebbe_wl)
	var mid_h := (hut_p + p_end) * 0.5
	var cam3_pos := mid_h + side_v * 18.0 + w_dir * 11.0 + Vector3(0.0, 6.8, 0.0)
	print("[V048-HARBOR] hut=%s ebbe_wl=%.2f pier_y=%.2f boats=%d" % [str(hut_p), ebbe_wl, float(harbor_meta.get("pier_y", 0.0)), ws_node.boats.size()])
	if _ws.world_hud != null:
		_ws.world_hud.visible = false
	_set_cam(cam, cam3_pos, mid_h + Vector3(0.0, 0.2, 0.0), ws_node, cm, gen)
	await _pump_frames(10)
	await _save_shot("v048_03_fischerhuette_boot_ebbe_wasser.png")

	# Normalwasser fuer Oberflaechen-Zugaenge
	_ws.tide_cycle.set_tide_phase(0.0)
	cm.set_water_level_offset(0.0)

	# 4) Oberboden-Schachtkopf & Bunkertuer (beide trocken >= Y=67!) + umbrochener Top-Right Status-Toast im HUD
	var sh_pos := gen.get_surface_shaft_pos()
	var bk_pos := gen.get_surface_bunker_entry_pos()
	print("[V048-ENTRIES] sh=%s bk=%s" % [str(sh_pos), str(bk_pos)])
	var focus_mid := (sh_pos + bk_pos) * 0.5 if (sh_pos != Vector3.ZERO and bk_pos != Vector3.ZERO) else sh_pos
	_load_chunks_around(cm, focus_mid, 4)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, focus_mid, true)
	if _ws.world_hud != null:
		_ws.world_hud.visible = true
		_ws.world_hud.set_target_block("")
		_ws.world_hud.set_interaction_prompt("")
		_ws.world_hud.update_streaming_progress(false, 100, 100, 100.0, "")
		_ws.world_hud.show_status_toast("Hinweis: Schachtkopf & Bunkertür führen direkt von der Oberfläche durch den Fels in den Tiefenfels-Bunker und zur Kristalltiefe.", 20.0)
	var cam4_pos := Vector3(sh_pos.x + 12.0, sh_pos.y + 8.5, sh_pos.z + 18.0)
	var cam4_tgt := sh_pos + Vector3(0.0, 1.8, 0.0)
	if sh_pos != Vector3.ZERO and bk_pos != Vector3.ZERO:
		var dir_sb := (bk_pos - sh_pos).normalized()
		var perp := Vector3(-dir_sb.z, 0.0, dir_sb.x)
		var cand_a := focus_mid + perp * 26.0
		var cand_b := focus_mid - perp * 26.0
		var ga := float(gen.get_column_info(int(floor(cand_a.x)), int(floor(cand_a.z)))["surface_y_f"])
		var gb := float(gen.get_column_info(int(floor(cand_b.x)), int(floor(cand_b.z)))["surface_y_f"])
		var best_c := cand_a if ga <= gb else cand_b
		var g_cam4 := minf(ga, gb)
		cam4_pos = Vector3(best_c.x, maxf(focus_mid.y + 10.5, g_cam4 + 7.5), best_c.z)
		cam4_tgt = focus_mid + Vector3(0.0, 1.5, 0.0)
	player.global_position = cam4_pos + Vector3(0.0, 4.0, 0.0)
	_set_cam(cam, cam4_pos, cam4_tgt, ws_node, cm, gen)
	await _pump_frames(10)
	if _ws.world_hud != null:
		_ws.world_hud.update_streaming_progress(false, 100, 100, 100.0, "")
	await _save_shot("v048_04_oberboden_schachtkopf_bunkertuer.png")

	if _ws.world_hud != null:
		_ws.world_hud.visible = false

	# Soft Fill-Light fuer klare Hoehlen-Lesbarkeit in llvmpipe
	var cave_fill := OmniLight3D.new()
	cave_fill.light_color = Color(0.90, 0.94, 1.0)
	cave_fill.light_energy = 0.85
	cave_fill.omni_range = 24.0
	root.add_child(cave_fill)

	# 5) Aktiver Tiefenfels-Bunker: Innenansicht im Vorraum (Tresortuer, Deckenkamera, roter Alarm, Wache & Sicherheitsnische)
	var vp_pos := ws_node.get_vault_door_pos()
	ws_node.try_interact_underground_bunker(vp_pos, false)
	if _ws.fauna_manager != null:
		_ws.fauna_manager.clear_all()
		var guard: FaunaCreature = _ws.fauna_manager.spawn_underground_mob("bunker_wache", Vector3(vp_pos.x + 1.45, vp_pos.y - 1.18, vp_pos.z + 1.75), "cap_bunker")
		if guard != null:
			guard.set_physics_process(false)
			guard.rotation.y = PI + 0.35 # Visier (-Z lokal) schaut Richtung Kamera (+Z)
	var cam5_pos := Vector3(vp_pos.x + 0.35, vp_pos.y + 0.55, vp_pos.z + 4.15)
	var cam5_tgt := Vector3(vp_pos.x + 0.05, vp_pos.y + 0.55, vp_pos.z + 0.15)
	cave_fill.global_position = Vector3(vp_pos.x + 0.2, vp_pos.y + 1.7, vp_pos.z + 2.8)
	await _settle_underground(cm, player, cam, cam5_pos, cam5_tgt, ws_node, gen, 10)
	await _save_shot("v048_05_tiefenfels_bunker_kamera_wache.png")

	# 6) Kristalltiefe mit Kristall-Hetzer-Rudel, Erzen, Eisflaeche & Kristalltropfen-Regen
	var kr_res := gen.find_crystal_depths_chamber(0.0, 0.0, false)
	var dc: Vector3 = kr_res.get("drip_center", kr_res.get("pos", Vector3(180.0, 0.0, 140.0)))
	var kfl := float(kr_res.get("floor_y", dc.y - 4.4))
	if _ws.fauna_manager != null:
		var pack_offsets: Array[Vector3] = [
			Vector3(-1.4, 0.05, -0.8),
			Vector3(1.4, 0.05, -2.0),
			Vector3(2.6, 0.05, 0.5),
		]
		for pi in pack_offsets.size():
			var km: FaunaCreature = _ws.fauna_manager.spawn_underground_mob("kristall_hetzer", Vector3(dc.x, kfl, dc.z) + pack_offsets[pi], "cap_kristall")
			if km != null:
				km.set_physics_process(false)
				km.rotation.y = -0.35 + float(pi) * 0.4
	var cam6_pos := Vector3(dc.x - 4.2, kfl + 2.1, dc.z + 4.8)
	var cam6_tgt := Vector3(dc.x + 1.0, kfl + 1.4, dc.z - 2.0)
	cave_fill.light_color = Color(0.75, 0.90, 1.0)
	cave_fill.light_energy = 1.25
	cave_fill.omni_range = 32.0
	cave_fill.global_position = Vector3(dc.x, kfl + 4.2, dc.z + 2.0)
	await _settle_underground(cm, player, cam, cam6_pos, cam6_tgt, ws_node, gen, 14)
	await _save_shot("v048_06_kristalltiefe_stollen_mobs.png")

	cave_fill.queue_free()
	cm.shutdown()
	_ws.queue_free()
	cam.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_v048_shots"))
	quit(0)
