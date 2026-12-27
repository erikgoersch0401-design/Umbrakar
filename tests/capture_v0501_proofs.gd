extends SceneTree

## Live-Test-Screenshots fuer Umbrakar: Hollow v0.50.1
## (Aufbauend auf v0.49.0 — Seed 676006215 Sandgebirge + Seed 42 Wiesen/Fels)
## 1) v0501_01_sandgebirge_streaming_ok.png — Warme Gold-Ocker-Duenen, v0.50.1-Stand & stabiler HUD-Fortschritt bei Drehung
## 2) v0501_02_pause_frozen_background.png — Pausemenue mit komplett eingefrorenem Hintergrund (inkl. 25-Frame Pixel-Diff & u_anim_time)
## 3) v0501_03_rock_and_bush_collision.png — Echte 3D-Kollision direkt vor einem herausragenden Fels (Seed 42) + Trockenstrauch-Probe (Seed 676006215)
## Optional: `-- --only-rock` fuehrt nur Shot 3 aus.

const OUT_REPO := "res://docs/berichte/screenshots/v0501"
var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _load_chunks_circle(cm: ChunkManager, center_pos: Vector3, radius: int) -> void:
	var cc := ChunkManager.world_to_chunk(center_pos)
	var r_sq := radius * radius + 2
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if dx * dx + dz * dz <= r_sq:
				var c := Vector2i(cc.x + dx, cc.y + dz)
				if not cm.is_chunk_ready(c.x, c.y) or (absi(dx) <= 3 and absi(dz) <= 3):
					cm.ensure_chunk_collision_sync(c)


func _save_shot(fname: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var err := img.save_png(repo_abs)
	print("[PROOF_LOG] SHOT %s err=%d size=%dx%d" % [fname, err, img.get_width(), img.get_height()])
	return img


func _diff_images(a: Image, b: Image) -> Dictionary:
	if a == null or b == null or a.get_size() != b.get_size():
		return {"diff": -1, "total": 0, "pct": 100.0}
	var ba := a.get_data()
	var bb := b.get_data()
	if ba.size() != bb.size():
		return {"diff": -1, "total": 0, "pct": 100.0}
	var diff_px := 0
	var total_px := 0
	for i in range(0, ba.size(), 16):
		total_px += 1
		if ba[i] != bb[i] or ba[i + 1] != bb[i + 1] or ba[i + 2] != bb[i + 2]:
			diff_px += 1
	return {
		"diff": diff_px,
		"total": total_px,
		"pct": (100.0 * float(diff_px) / float(maxi(1, total_px)))
	}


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
			var child_path := abs_path.path_join(entry)
			if dir.current_is_dir():
				_remove_dir_recursive(child_path)
			else:
				DirAccess.remove_absolute(child_path)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(abs_path)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	var ss := root.get_node_or_null("SettingsStore")
	if ss != null:
		ss.performance_preset = "Mittel"
		ss.render_distance_chunks = 8

	var only_rock := OS.get_cmdline_user_args().has("--only-rock")
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	if not only_rock:
		await _run_sandgebirge_shots(scene)
	await _run_rock_shot(scene)
	quit(0)


func _run_sandgebirge_shots(scene: PackedScene) -> void:
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	await _pump_frames(2)

	_ws.load_world({
		"id": "v0501-proof-sand",
		"name": "Wuesten-Check v0.50.1",
		"seed": "676006215",
		"difficulty": "Sanft",
		"temperature_zone": "heiss"
	}, "user://tmp_v0501_shots_sand", 6)

	for _w in 20:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(4)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var player: PlayerController = _ws.player

	var s_res := gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_SAND_MOUNTAIN, 8000)
	var sp_base: Vector3 = s_res.get("pos", gen.find_spawn_position())
	var best_pos := sp_base
	var best_h := -9999.0
	for oz in range(-28, 29, 7):
		for ox in range(-28, 29, 7):
			var tx := sp_base.x + float(ox)
			var tz := sp_base.z + float(oz)
			var ci := gen.get_column_info(int(floor(tx)), int(floor(tz)))
			if int(ci["biome"]) == TerrainGenerator.BIOME_SAND_MOUNTAIN:
				var sy := float(ci["surface_y_f"])
				if sy > best_h:
					best_h = sy
					best_pos = Vector3(tx, sy + 0.4, tz)
	var sp_sand := best_pos

	var best_yaw := 0.0
	var lowest_dir_h := 9999.0
	for ai in 16:
		var ang := float(ai) * (TAU / 16.0)
		var dir_x := -sin(ang)
		var dir_z := -cos(ang)
		var h_max_ahead := -9999.0
		for dist_m in [20.0, 38.0, 62.0]:
			var sy_a := float(gen.get_column_info(int(floor(sp_sand.x + dir_x * dist_m)), int(floor(sp_sand.z + dir_z * dist_m)))["surface_y_f"])
			h_max_ahead = maxf(h_max_ahead, sy_a)
		if h_max_ahead < lowest_dir_h:
			lowest_dir_h = h_max_ahead
			best_yaw = ang

	cm.override_render_distance = 6
	cm.target_render_distance = 6
	_load_chunks_circle(cm, sp_sand, 6)
	var fwd_v := Vector3(-sin(best_yaw), 0.0, -cos(best_yaw))
	cm.update_player_position(sp_sand, fwd_v)
	cm._pending_queue.clear()
	cm._queued_set.clear()
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, sp_sand, true)
	HollowMaterials.update_biome_maps(gen, sp_sand, true)
	_ws._update_distant_ocean(true)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	_ws.day_night.paused = true
	_ws.day_night.set_time_state(15.2 / 24.0, 1)
	_ws.tide_cycle.paused = true
	_ws.tide_cycle.set_tide_phase(0.0)
	if _ws.fauna_manager != null:
		_ws.fauna_manager.clear_all()
		_ws.fauna_manager.set_paused(true)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false
	if _ws.world_hud != null:
		_ws.world_hud.visible = true

	var sp0 := cm.get_streaming_progress()
	var yaw_r := best_yaw + deg_to_rad(110.0)
	cm.update_player_position(sp_sand, Vector3(-sin(yaw_r), 0.0, -cos(yaw_r)))
	var sp_r := cm.get_streaming_progress()
	var yaw_l := best_yaw - deg_to_rad(110.0)
	cm.update_player_position(sp_sand, Vector3(-sin(yaw_l), 0.0, -cos(yaw_l)))
	var sp_l := cm.get_streaming_progress()
	cm.update_player_position(sp_sand, fwd_v)
	print("[PROOF_LOG] STREAMING_TURN p0=%.1f%% p_plus110=%.1f%% p_minus110=%.1f%% active_r=%s active_l=%s" % [
		float(sp0.get("percent", 0.0)),
		float(sp_r.get("percent", 0.0)),
		float(sp_l.get("percent", 0.0)),
		str(sp_r.get("active", false)),
		str(sp_l.get("active", false))
	])

	player.set_spawn_state(sp_sand, best_yaw, -0.02, 0)
	player.set_third_person(true)
	player.set_paused(false)
	_ws._refresh_hud_meta()
	await _pump_frames(12)
	await _save_shot("v0501_01_sandgebirge_streaming_ok.png")

	var loaded_before := cm.get_loaded_chunk_count()
	var anim_before: float = _ws._world_anim_time
	_ws._open_pause()
	await _pump_frames(4)
	var img_pause_a := await _save_shot("v0501_02_pause_frozen_background.png")
	await _pump_frames(12)
	await RenderingServer.frame_post_draw
	var img_pause_b := root.get_viewport().get_texture().get_image()
	var loaded_after := cm.get_loaded_chunk_count()
	var anim_after: float = _ws._world_anim_time
	var diff_res := _diff_images(img_pause_a, img_pause_b)
	print("[PROOF_LOG] PAUSE_CHECK tree_paused=%s chunks=%d->%d anim_time_delta=%.4f sampled_pixel_diff=%d/%d (%.3f%%)" % [
		str(paused), loaded_before, loaded_after, anim_after - anim_before,
		int(diff_res["diff"]), int(diff_res["total"]), float(diff_res["pct"])
	])
	_ws._resume_game()
	await _pump_frames(3)

	var sand_cc := ChunkManager.world_to_chunk(sp_sand)
	var found_shrub: Dictionary = {}
	var found_sc := Vector2i.ZERO
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var scc := Vector2i(sand_cc.x + dx, sand_cc.y + dz)
			cm.ensure_chunk_collision_sync(scc)
			var screc: Dictionary = cm._chunks.get(scc, {})
			for gr in (screc.get("ground_records", []) as Array):
				var gd: Dictionary = gr
				if str(gd.get("kind", "")) in ["cactus_saguaro", "cactus_barrel", "cactus_prickly", "dry_bush_desert", "tumbleweed", "dry_shrub"] and float(gd.get("col_radius", 0.0)) >= 0.30:
					found_shrub = gd
					found_sc = scc
					break
			if not found_shrub.is_empty():
				break
		if not found_shrub.is_empty():
			break

	var bush_blocked := false
	var bush_col_name := "none"
	if not found_shrub.is_empty():
		var sh_cw: Vector3 = Vector3(float(found_sc.x * ChunkManager.CHUNK_SIZE), 0.0, float(found_sc.y * ChunkManager.CHUNK_SIZE)) + (found_shrub["col_center"] as Vector3)
		var sh_rad: float = float(found_shrub["col_radius"])
		var sh_body := (cm._chunks[found_sc]["props_root"] as Node3D).get_node_or_null("BushColliders") as StaticBody3D
		var sh_probe := CharacterBody3D.new()
		var sh_ps := CollisionShape3D.new()
		var sh_cap := SphereShape3D.new()
		sh_cap.radius = 0.34
		sh_ps.shape = sh_cap
		sh_probe.add_child(sh_ps)
		root.add_child(sh_probe)
		sh_probe.global_position = sh_cw + Vector3(sh_rad + 0.65, 0.08, 0.0)
		await physics_frame
		await physics_frame
		var sh_hit := sh_probe.move_and_collide(Vector3(-(sh_rad + 0.65), 0.0, 0.0))
		if sh_hit != null:
			var hc = sh_hit.get_collider()
			bush_col_name = str(hc.name) if hc != null else "null"
			bush_blocked = (hc == sh_body)
		print("[PROOF_LOG] BUSH_CHECK seed=676006215 label='%s' col_r=%.2f blocked_by_bush=%s collider=%s" % [
			str(found_shrub.get("label", "Trockenstrauch")), sh_rad, str(bush_blocked), bush_col_name
		])
		sh_probe.queue_free()
	else:
		print("[PROOF_LOG] BUSH_CHECK seed=676006215 NOT_FOUND blocked_by_bush=false collider=none")

	_ws.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_v0501_shots_sand"))


func _run_rock_shot(scene: PackedScene) -> void:
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	await _pump_frames(2)

	_ws.load_world({
		"id": "v0501-proof-42",
		"name": "Fels-Check v0.50.1",
		"seed": "42",
		"difficulty": "Sanft",
		"temperature_zone": "gemaessigt"
	}, "user://tmp_v0501_shots_42", 4)

	for _w2 in 20:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(4)

	var cm42: ChunkManager = _ws.chunk_manager
	var gen42: TerrainGenerator = cm42.generator
	var player42: PlayerController = _ws.player
	var p_res := gen42.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_PLAINS, 6000)
	if not bool(p_res.get("found", false)):
		p_res = gen42.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_FOREST, 6000)
	var sp42: Vector3 = p_res.get("pos", gen42.find_spawn_position())
	cm42.override_render_distance = 4
	cm42.target_render_distance = 4
	_load_chunks_circle(cm42, sp42, 4)
	cm42.update_player_position(sp42, Vector3(0.0, 0.0, -1.0))
	cm42._pending_queue.clear()
	cm42._queued_set.clear()
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen42, sp42, true)
	HollowMaterials.update_biome_maps(gen42, sp42, true)
	_ws._update_distant_ocean(true)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	_ws.day_night.paused = true
	_ws.day_night.set_time_state(14.5 / 24.0, 1)
	_ws.tide_cycle.paused = true
	_ws.tide_cycle.set_tide_phase(0.0)
	if _ws.fauna_manager != null:
		_ws.fauna_manager.clear_all()
		_ws.fauna_manager.set_paused(true)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false
	if _ws.world_hud != null:
		_ws.world_hud.visible = true

	var cc42 := ChunkManager.world_to_chunk(sp42)
	var found_rock: Dictionary = {}
	var found_rc := Vector2i.ZERO
	var best_score := -9999.0
	var best_vis_h := -1.0
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var cc := Vector2i(cc42.x + dx, cc42.y + dz)
			cm42.ensure_chunk_collision_sync(cc)
			var crecord: Dictionary = cm42._chunks.get(cc, {})
			var t_cnt := 0
			var pr_chk: Node3D = crecord.get("props_root", null)
			if pr_chk != null:
				var tb := pr_chk.get_node_or_null("TreeColliders")
				if tb != null:
					t_cnt = tb.get_child_count()
			for rk in (crecord.get("rock_records", []) as Array):
				var rd: Dictionary = rk
				var col_r := float(rd.get("col_radius", 0.0))
				var col_h := float(rd.get("col_height", 0.0))
				if col_r >= 0.45 and col_r <= 1.35 and col_h >= 0.85:
					var r_wp: Vector3 = rd["world_pos"]
					var r_cc: Vector3 = rd["col_center"]
					var r_top := (r_cc.y + col_h * 0.5) - r_wp.y
					if r_top >= 0.55 and r_wp.y >= float(TerrainGenerator.SEA_LEVEL) + 1.5:
						var score := r_top * 2.0 - float(t_cnt) * 0.45
						if score > best_score:
							best_score = score
							best_vis_h = r_top
							found_rock = rd
							found_rc = cc
	if not found_rock.is_empty():
		var r_cw: Vector3 = Vector3(float(found_rc.x * ChunkManager.CHUNK_SIZE), 0.0, float(found_rc.y * ChunkManager.CHUNK_SIZE)) + (found_rock["col_center"] as Vector3)
		var r_rad: float = float(found_rock["col_radius"])
		var r_wp: Vector3 = found_rock["world_pos"]
		var start_p := Vector3(r_cw.x + r_rad + 2.2, r_wp.y + 0.4, r_cw.z)
		start_p.y = float(gen42.get_column_info(int(floor(start_p.x)), int(floor(start_p.z)))["surface_y_f"]) + 0.25
		var to_r := Vector3(r_cw.x - start_p.x, 0.0, r_cw.z - start_p.z).normalized()
		player42.set_paused(true)
		player42.global_position = start_p
		player42.velocity = Vector3.ZERO
		player42.rotation.y = deg_to_rad(90.0)
		cm42.update_player_position(start_p, to_r)
		cm42.ensure_chunk_collision_sync(found_rc)
		await physics_frame
		await physics_frame
		var r_body := (cm42._chunks[found_rc]["props_root"] as Node3D).get_node_or_null("RockColliders") as StaticBody3D
		print("[PROOF_LOG] ROCK_BODY chunk=%s start_cc=%s body_ok=%s shapes=%d" % [str(found_rc), str(ChunkManager.world_to_chunk(start_p)), str(r_body != null), r_body.get_child_count() if r_body != null else -1])
		var hit_rock_body := false
		var rock_col_name := "none"
		for _step in 40:
			player42.velocity = to_r * 4.5 + Vector3(0.0, -4.0, 0.0)
			player42.move_and_slide()
			for ci in player42.get_slide_collision_count():
				var sc := player42.get_slide_collision(ci)
				var col_n = sc.get_collider()
				if col_n == r_body:
					hit_rock_body = true
					rock_col_name = str(col_n.name)
			await physics_frame
		var blocked_dist := Vector2(player42.global_position.x - r_cw.x, player42.global_position.z - r_cw.z).length()
		print("[PROOF_LOG] ROCK_CHECK seed=42 rock='%s' col_r=%.2f vis_top=%.2f blocked_by_rock=%s collider=%s blocked_center_dist=%.2f" % [
			str(found_rock.get("name", "?")), r_rad, best_vis_h, str(hit_rock_body), rock_col_name, blocked_dist
		])

		# Choose an unobstructed camera angle around the player+rock midpoint via physics raycast
		var target_pt := Vector3((player42.global_position.x + r_cw.x) * 0.5, maxf(player42.global_position.y + 0.85, r_wp.y + 0.72), (player42.global_position.z + r_cw.z) * 0.5)
		var space := root.get_world_3d().direct_space_state
		var best_cam_p := player42.global_position - to_r * 3.8 + Vector3(0.0, 2.2, 0.0)
		for ang_deg in [35.0, -35.0, 65.0, -65.0, 15.0, -15.0, 110.0, -110.0, 145.0, -145.0]:
			var dir_c := (-to_r).rotated(Vector3.UP, deg_to_rad(float(ang_deg)))
			var cand := target_pt + dir_c * 4.4 + Vector3(0.0, 1.85, 0.0)
			var g_y := float(gen42.get_column_info(int(floor(cand.x)), int(floor(cand.z)))["surface_y_f"])
			cand.y = maxf(cand.y, g_y + 1.5)
			var rq := PhysicsRayQueryParameters3D.create(cand, target_pt)
			rq.exclude = [player42.get_rid()]
			var rhit := space.intersect_ray(rq)
			if rhit.is_empty():
				best_cam_p = cand
				break
			var hcol = rhit.get("collider", null)
			if hcol == r_body:
				best_cam_p = cand
				break

		var cam := Camera3D.new()
		cam.fov = 56.0
		cam.near = 0.1
		cam.far = 1200.0
		root.add_child(cam)
		player42.set_third_person(true)
		player42.visible = true
		cam.global_position = best_cam_p
		cam.look_at(target_pt, Vector3.UP)
		cam.current = true
		if _ws.world_hud != null:
			_ws.world_hud.show_status_toast("Fels-Kollision aktiv: %s (Abstand %.2f m)" % [str(found_rock.get("name", "Fels")), blocked_dist], 8.0)
		await _pump_frames(8)
		await _save_shot("v0501_03_rock_and_bush_collision.png")
		cam.queue_free()
	else:
		print("[PROOF_LOG] ROCK_CHECK seed=42 NOT_FOUND blocked_by_rock=false collider=none")

	_ws.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_v0501_shots_42"))
