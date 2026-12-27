extends SceneTree

## Live-Screenshots fuer v0.52.0 (Phase 5.2 · Video-Fixes):
## 1) v052_01_gigant_berg_ohne_linien_und_gipfel.png
## 2) v052_02_ascheforst_boden_steine_und_haltung.png
## 3) v052_03_wasser_kante_und_schwimmen_idle.png
## 4) v052_04_schachtkopf_leiter_winde_korb.png
## 5) v052_05_wachturm_iglu_und_dorfloot.png

const OUT_REPO := "res://docs/berichte/screenshots/v052"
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
	print("[V052-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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


func _boot_world(seed_str: String, temp_zone: String, tag: String) -> Dictionary:
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v052 Live-Check",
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

	cm.override_render_distance = 6
	cm.target_render_distance = 6
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	paused = false
	player.set_paused(true)
	player.visible = false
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
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 1400.0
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


func _find_shore_spot(gen: TerrainGenerator, origin: Vector3) -> Dictionary:
	var sea := float(TerrainGenerator.SEA_LEVEL)
	for r_i in range(4, 180):
		var r := float(r_i) * 8.0
		for a_i in 16:
			var ang := float(a_i) * (TAU / 16.0)
			var wx := origin.x + cos(ang) * r
			var wz := origin.z + sin(ang) * r
			var sy := float(gen.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y_f"])
			if sy >= sea - 2.3 and sy <= sea - 1.35:
				# Suche nahes trockenes Ufer in 8 Richtungen
				for d_i in 8:
					var da := float(d_i) * (TAU / 8.0)
					var lx := wx + cos(da) * 9.0
					var lz := wz + sin(da) * 9.0
					var ly := float(gen.get_column_info(int(floor(lx)), int(floor(lz)))["surface_y_f"])
					if ly >= sea + 0.8 and ly <= sea + 4.5:
						return {"water_pos": Vector3(wx, sea, wz), "land_pos": Vector3(lx, ly, lz), "found": true}
	return {"water_pos": origin + Vector3(0.0, 0.0, 12.0), "land_pos": origin, "found": false}


func _parse_shots() -> Array[int]:
	var out: Array[int] = [1, 2, 3, 4, 5]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out.clear()
			for part in a.trim_prefix("--shots=").split(",", false):
				var n := int(part.strip_edges())
				if n >= 1 and n <= 5:
					out.append(n)
	return out


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	var shots := _parse_shots()
	print("[V052] Aktivierte Shots: %s" % str(shots))

	if shots.has(1) or shots.has(4) or shots.has(5):
		# --- Welt A: Seed 885222120 (Kalt / Gebirge — wie im Video) ---
		var ctx_c := await _boot_world("885222120", "kalt", "v052_cold")
		var cm_c: ChunkManager = ctx_c["cm"]
		var gen_c: TerrainGenerator = ctx_c["gen"]
		var ws_c: WorldStructures = ctx_c["ws"]
		var player_c: PlayerController = ctx_c["player"]
		var cam_c: Camera3D = ctx_c["cam"]

		if shots.has(1):
			# 1) Gigant-Berg: glatte Schneeflanken ohne weisse Chunk-Zickzack-Linien & Gipfel ohne Krater
			var gm_info := gen_c.gigant_mountain.find_nearest(Vector2i(0, 0), 3)
			if not gm_info.is_empty():
				var gc: Vector2i = gm_info["chunk"]
				var m_wx := float(gm_info.get("center_wx", float(gc.x * 16 + 8)))
				var m_wz := float(gm_info.get("center_wz", float(gc.y * 16 + 8)))
				var m_py := float(gen_c.get_column_info(int(round(m_wx)), int(round(m_wz)))["surface_y_f"])
				print("[V052-GIGANT] center=(%.1f, %.1f, %.1f)" % [m_wx, m_py, m_wz])
				_load_chunks_around(cm_c, Vector3(m_wx, m_py, m_wz), 5)
				if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
					_ws._distant_terrain.setup(gen_c, Vector3(m_wx + 120.0, m_py, m_wz + 120.0), true)
				var cam1_pos := Vector3(m_wx + 112.0, m_py - 8.0, m_wz + 118.0)
				var cam1_g := gen_c.get_surface_height_smooth(cam1_pos.x, cam1_pos.z)
				cam1_pos.y = maxf(cam1_pos.y, cam1_g + 26.0)
				_set_cam(cam_c, cam1_pos, Vector3(m_wx, m_py - 18.0, m_wz), ws_c, cm_c, gen_c)
				await _pump_frames(8)
				await _save_shot("v052_01_gigant_berg_ohne_linien_und_gipfel.png")
			else:
				printerr("[V052] Kein Gigant-Berg gefunden!")

		if shots.has(4):
			# 4) Surface_Schachtkopf (ohne ShaftApron, offenes Holzportal, Schienen buendig, ShaftLadder, ShaftWinchControl & ShaftCage)
			var sh_root := ws_c.get_node_or_null("Surface_Schachtkopf") as Node3D
			if sh_root != null:
				var sp := sh_root.global_position
				print("[V052-SCHACHT] pos=%s apron=%s ladder=%s winch=%s cage=%s" % [
					str(sp),
					str(sh_root.get_node_or_null("ShaftApron") != null),
					str(sh_root.get_node_or_null("ShaftLadder") != null),
					str(sh_root.get_node_or_null("ShaftWinchControl") != null),
					str(sh_root.get_node_or_null("ShaftCage") != null)
				])
				_load_chunks_around(cm_c, sp, 4)
				if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
					_ws._distant_terrain.setup(gen_c, sp, true)
				player_c.visible = false
				var cam4_pos := sp + Vector3(9.0, 3.6, 5.2)
				cam4_pos.y = maxf(cam4_pos.y, gen_c.get_surface_height_smooth(cam4_pos.x, cam4_pos.z) + 2.0)
				_set_cam(cam_c, cam4_pos, sp + Vector3(0.8, 1.4, 0.0), ws_c, cm_c, gen_c)
				await _pump_frames(6)
				await _save_shot("v052_04_schachtkopf_leiter_winde_korb.png")
			else:
				printerr("[V052] Surface_Schachtkopf fehlt!")

		if shots.has(5):
			# 5) Showcase: 2x2 Wachturm + offener Schneetunnel Iglu + Dorf-Vorratstruhe am Marktplatz
			var fr_lm := ws_c.get_landmark("dorf_frosttundra")
			if fr_lm == Vector3.ZERO:
				fr_lm = ws_c.get_landmark("dorf")
			var fr_vc := Vector3(fr_lm.x, fr_lm.y - 1.8, fr_lm.z - 5.0)
			_load_chunks_around(cm_c, fr_vc, 4)
			if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
				_ws._distant_terrain.setup(gen_c, fr_vc, true)
			var showcase := Node3D.new()
			showcase.name = "V052_Showcase"
			root.add_child(showcase)
			var base_y := gen_c.get_surface_height_smooth(fr_vc.x, fr_vc.z)
			var wt := ModularBuildingSystem.build_modular_building("wachturm", false)
			var wt_p := fr_vc + Vector3(-5.8, 0.0, -3.5)
			wt.position = Vector3(wt_p.x, gen_c.get_surface_height_smooth(wt_p.x, wt_p.z) - 0.12, wt_p.z)
			wt.rotation_degrees.y = 20.0
			showcase.add_child(wt)
			var ig_style := VillageBiomeStyles.get_style(TerrainGenerator.BIOME_FROST_TUNDRA)
			var ig := StructureCatalog.instantiate_structure("iglu_begehbar", false, ig_style)
			var ig_p := fr_vc + Vector3(5.6, 0.0, -2.0)
			if ig != null:
				ig.position = Vector3(ig_p.x, gen_c.get_surface_height_smooth(ig_p.x, ig_p.z) - 0.08, ig_p.z)
				ig.rotation_degrees.y = -24.0
				showcase.add_child(ig)
			var chest_demo := Node3D.new()
			var cp := fr_vc + Vector3(0.4, 0.0, 2.2)
			var cy := gen_c.get_surface_height_smooth(cp.x, cp.z) - 0.02
			chest_demo.position = Vector3(cp.x, cy, cp.z)
			var cw := StandardMaterial3D.new(); cw.albedo_color = Color(0.50, 0.32, 0.18); cw.roughness = 0.72
			var ci := StandardMaterial3D.new(); ci.albedo_color = Color(0.24, 0.24, 0.26); ci.metallic = 0.65; ci.roughness = 0.45
			var cb := StandardMaterial3D.new(); cb.albedo_color = Color(0.84, 0.68, 0.26); cb.metallic = 0.78; cb.roughness = 0.32
			for spec in [
				[Vector3(1.1, 0.62, 0.72), Vector3(0.0, 0.31, 0.0), cw],
				[Vector3(1.12, 0.22, 0.74), Vector3(0.0, 0.73, 0.0), cw],
				[Vector3(0.08, 0.86, 0.77), Vector3(-0.40, 0.43, 0.0), ci],
				[Vector3(0.08, 0.86, 0.77), Vector3(0.40, 0.43, 0.0), ci],
				[Vector3(0.20, 0.22, 0.07), Vector3(0.0, 0.54, 0.37), cb],
			]:
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new(); bm.size = spec[0]
				mi.mesh = bm; mi.position = spec[1]; mi.material_override = spec[2]
				chest_demo.add_child(mi)
			showcase.add_child(chest_demo)
			var cam5_pos := fr_vc + Vector3(0.4, 4.4, 13.8)
			cam5_pos.y = maxf(cam5_pos.y, gen_c.get_surface_height_smooth(cam5_pos.x, cam5_pos.z) + 3.2)
			_set_cam(cam_c, cam5_pos, Vector3(fr_vc.x, base_y + 2.8, fr_vc.z - 2.0), ws_c, cm_c, gen_c)
			await _pump_frames(6)
			await _save_shot("v052_05_wachturm_iglu_und_dorfloot.png")
			showcase.queue_free()
			await _pump_frames(2)

		await _teardown_world(ctx_c, "v052_cold")

	# --- Welt B: Seed 211668696 (Ascheforst — wie im Video) fuer Shot 2 ---
	if shots.has(2):
		var ctx_a := await _boot_world("211668696", "heiss", "v052_ash")
		var cm_a: ChunkManager = ctx_a["cm"]
		var gen_a: TerrainGenerator = ctx_a["gen"]
		var ws_a: WorldStructures = ctx_a["ws"]
		var player_a: PlayerController = ctx_a["player"]
		var cam_a: Camera3D = ctx_a["cam"]

		var ash_res := gen_a.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_ASH_FOREST, 12000)
		var ash_p: Vector3 = ash_res.get("pos", Vector3.ZERO) if bool(ash_res.get("found", false)) else Vector3(0.0, float(gen_a.get_column_info(0, 0)["surface_y_f"]), 0.0)
		ash_p.y = gen_a.get_surface_height_smooth(ash_p.x, ash_p.z)
		print("[V052-ASH] pos=%s biome=%s" % [str(ash_p), TerrainGenerator.get_biome_name(int(gen_a.get_column_info(int(floor(ash_p.x)), int(floor(ash_p.z)))["biome"]))])
		_load_chunks_around(cm_a, ash_p, 4)
		if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
			_ws._distant_terrain.setup(gen_a, ash_p, true)

		var ash_demo := MeshInstance3D.new()
		ash_demo.mesh = HollowFoliage.get_ground_mesh("ash_mound")
		ash_demo.material_override = HollowMaterials.get_rock_material("basalt")
		var am_p := ash_p + Vector3(-2.1, 0.0, -1.6)
		am_p.y = gen_a.get_surface_height_smooth(am_p.x, am_p.z) - 0.08
		ash_demo.position = am_p
		ash_demo.scale = Vector3(1.5, 1.35, 1.5)
		root.add_child(ash_demo)

		player_a.visible = true
		player_a.third_person = true
		player_a.selected_slot = 1 # steinspitzhacke
		player_a.inventory.set_left_hand("fackel", 1)
		player_a.global_position = ash_p
		player_a.rotation.y = deg_to_rad(30.0)
		player_a.sync_equipped_tool()
		if player_a._avatar != null:
			player_a._avatar.set_first_person_hidden(false)
			player_a._avatar.update_motion(0.05, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0, false, false, false, Vector2.ZERO)
			if player_a._avatar._anim_player != null:
				player_a._avatar._anim_player.advance(0.15)
		var cam2_pos := ash_p + Vector3(3.6, 2.0, -3.9)
		cam2_pos.y = maxf(cam2_pos.y, gen_a.get_surface_height_smooth(cam2_pos.x, cam2_pos.z) + 1.4)
		_set_cam(cam_a, cam2_pos, ash_p + Vector3(-0.35, 1.05, -0.3), ws_a, cm_a, gen_a, false)
		await _pump_frames(6)
		await _save_shot("v052_02_ascheforst_boden_steine_und_haltung.png")
		ash_demo.queue_free()
		await _teardown_world(ctx_a, "v052_ash")

	# --- Welt C: Kuesten-Welt fuer Shot 3 (Wasserkante & swim_idle) ---
	if shots.has(3):
		var ctx_w := await _boot_world("32052940", "gemaessigt", "v052_water")
		var cm_w: ChunkManager = ctx_w["cm"]
		var gen_w: TerrainGenerator = ctx_w["gen"]
		var ws_w: WorldStructures = ctx_w["ws"]
		var player_w: PlayerController = ctx_w["player"]
		var cam_w: Camera3D = ctx_w["cam"]

		var sea := float(TerrainGenerator.SEA_LEVEL)
		var shore := _find_shore_spot(gen_w, Vector3.ZERO)
		var wp: Vector3 = shore["water_pos"]
		var lp: Vector3 = shore["land_pos"]
		print("[V052-WATER] found=%s water=%s land=%s" % [str(shore["found"]), str(wp), str(lp)])
		_load_chunks_around(cm_w, wp, 4)
		if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
			_ws._distant_terrain.setup(gen_w, wp, true)

		player_w.visible = true
		player_w.third_person = true
		player_w.global_position = Vector3(wp.x, sea - 1.05, wp.z)
		player_w.rotation.y = atan2(lp.x - wp.x, lp.z - wp.z) + PI
		player_w.sync_equipped_tool()
		if player_w._avatar != null:
			player_w._avatar.set_first_person_hidden(false)
			for _wi in 10:
				player_w._avatar.update_motion(0.05, Vector3.ZERO, 0.0, false, false, false, 0.0, 0.0, true, false, false, Vector2.ZERO)
			if player_w._avatar._anim_player != null:
				player_w._avatar._anim_player.advance(0.30)
		var to_land := (lp - wp)
		to_land.y = 0.0
		to_land = to_land.normalized() if to_land.length() > 0.01 else Vector3.RIGHT
		var side_w := Vector3(-to_land.z, 0.0, to_land.x)
		var cam3_pos := wp - to_land * 4.8 + side_w * 4.2 + Vector3(0.0, 2.5, 0.0)
		_set_cam(cam_w, cam3_pos, wp.lerp(lp, 0.35) + Vector3(0.0, -0.15, 0.0), ws_w, cm_w, gen_w, false)
		await _pump_frames(6)
		await _save_shot("v052_03_wasser_kante_und_schwimmen_idle.png")

		await _teardown_world(ctx_w, "v052_water")
	print("[V052] Screenshots abgeschlossen: %s" % str(shots))
	quit(0)
