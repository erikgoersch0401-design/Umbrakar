extends SceneTree

## Deterministischer Vorher/Nachher-Benchmark fuer Etappe 1 (Umbrakar: Hollow).
## Misst CPU-Micro-Benchmarks + 5 Live-Szenarien (Oberflaeche, Schnellflug 52.8 m/s,
## Tiefen/Hoehlen, Dorf mit NPCs/Interieurs, Kampf/Fauna) reproduzierbar auf Seed 482917305.

const SEED_STR := "482917305"
const TEST_BASE := "user://bench_etappe1_tmp"


func _init() -> void:
	call_deferred("_run")


func _percentile(sorted_vals: Array[float], p: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx := clampi(int(ceil(p * float(sorted_vals.size()))) - 1, 0, sorted_vals.size() - 1)
	return sorted_vals[idx]


func _stats(vals: Array[float]) -> Dictionary:
	if vals.is_empty():
		return {"avg": 0.0, "p95": 0.0, "p99": 0.0, "max": 0.0}
	var s := vals.duplicate()
	s.sort()
	var sum := 0.0
	for v in s:
		sum += v
	return {
		"avg": sum / float(s.size()),
		"p95": _percentile(s, 0.95),
		"p99": _percentile(s, 0.99),
		"max": s[s.size() - 1],
	}


func _audit_scene_tree(root_node: Node) -> Dictionary:
	var counts := {
		"mesh_vis": 0,
		"mmi_vis": 0,
		"mmi_instances": 0,
		"shadow_casters": 0,
		"omni_vis": 0,
		"omni_no_fade": 0,
	}
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).is_visible_in_tree():
			continue
		if n is MultiMeshInstance3D:
			var mmi := n as MultiMeshInstance3D
			if mmi.multimesh != null and mmi.multimesh.instance_count > 0:
				counts["mmi_vis"] = int(counts["mmi_vis"]) + 1
				counts["mmi_instances"] = int(counts["mmi_instances"]) + mmi.multimesh.instance_count
				if mmi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					counts["shadow_casters"] = int(counts["shadow_casters"]) + 1
		elif n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				counts["mesh_vis"] = int(counts["mesh_vis"]) + 1
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					counts["shadow_casters"] = int(counts["shadow_casters"]) + 1
		elif n is OmniLight3D:
			var ol := n as OmniLight3D
			if ol.light_energy > 0.001:
				counts["omni_vis"] = int(counts["omni_vis"]) + 1
				if not ol.distance_fade_enabled:
					counts["omni_no_fade"] = int(counts["omni_no_fade"]) + 1
		for ch in n.get_children():
			stack.append(ch)
	return counts


func _run_micro_benchmarks() -> void:
	print("=== 1. CPU MICRO-BENCHMARKS (Seed %s) ===" % SEED_STR)
	var gen := TerrainGenerator.new(SEED_STR)
	var sp := gen.find_spawn_position()
	var sc := ChunkManager.world_to_chunk(sp)

	# 1a) TerrainGenerator Height Sampling (4.000 Samples)
	var n_samples := 4000
	var t0 := Time.get_ticks_usec()
	var acc := 0.0
	for i in n_samples:
		var wx := sp.x + float((i * 17) % 512) - 256.0 + 0.35
		var wz := sp.z + float((i * 31) % 512) - 256.0 + 0.65
		acc += gen.get_surface_height_smooth(wx, wz)
	var smooth_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	print("[MICRO] get_surface_height_smooth x%d = %.2f ms (%.2f us/call, chk=%.0f)" % [n_samples, smooth_ms, (smooth_ms * 1000.0) / float(n_samples), acc])

	if gen.has_method("sample_surface_height_fast"):
		var tf0 := Time.get_ticks_usec()
		var acc_f := 0.0
		for i in n_samples:
			var wx := sp.x + float((i * 17) % 512) - 256.0 + 0.35
			var wz := sp.z + float((i * 31) % 512) - 256.0 + 0.65
			acc_f += float(gen.call("sample_surface_height_fast", wx, wz))
		var fast_ms := float(Time.get_ticks_usec() - tf0) / 1000.0
		print("[MICRO] sample_surface_height_fast x%d = %.2f ms (%.2f us/call, speedup=%.2fx, chk=%.0f)" % [n_samples, fast_ms, (fast_ms * 1000.0) / float(n_samples), smooth_ms / maxf(0.01, fast_ms), acc_f])

	# 1b) SmoothChunkMesher LOD 0 / 1 / 2 (je 6 Chunks)
	for lod in [0, 1, 2]:
		var tm0 := Time.get_ticks_usec()
		var cnt := 6
		for k in cnt:
			SmoothChunkMesher.build_smooth_chunk(sc.x + k + lod * 6, sc.y + k, gen, null, lod == 0, false, {}, lod)
		var tot_ms := float(Time.get_ticks_usec() - tm0) / 1000.0
		print("[MICRO] SmoothChunkMesher LOD %d (x%d) = %.2f ms total | %.2f ms/chunk" % [lod, cnt, tot_ms, tot_ms / float(cnt)])

	# 1c) DistantTerrain Ring A (+ Ring B falls vorhanden)
	var td0 := Time.get_ticks_usec()
	var dt_res := DistantTerrain._build_grid_data(Vector2(sp.x, sp.z), gen)
	var dt_ms := float(Time.get_ticks_usec() - td0) / 1000.0
	var dt_verts := (dt_res["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if not (dt_res.get("arrays", []) as Array).is_empty() else 0
	print("[MICRO] DistantTerrain Ring A (%d verts) = %.2f ms" % [dt_verts, dt_ms])
	var dtb_t0 := Time.get_ticks_usec()
	var dtb_res: Dictionary = DistantTerrain._build_far_ring_data(Vector2(sp.x, sp.z), gen)
	var dtb_ms := float(Time.get_ticks_usec() - dtb_t0) / 1000.0
	var dtb_verts := (dtb_res["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if not (dtb_res.get("arrays", []) as Array).is_empty() else 0
	print("[MICRO] DistantTerrain Ring B (%d verts) = %.2f ms" % [dtb_verts, dtb_ms])

	# 1d) HollowMaterials.update_biome_maps Main-Thread-Kosten
	HollowMaterials.ensure_initialized()
	var tb0 := Time.get_ticks_usec()
	HollowMaterials.update_biome_maps(gen, sp, true)
	var bm_sync_ms := float(Time.get_ticks_usec() - tb0) / 1000.0
	var tb1 := Time.get_ticks_usec()
	HollowMaterials.update_biome_maps(gen, sp + Vector3(120.0, 0.0, 0.0), false)
	var bm_live_ms := float(Time.get_ticks_usec() - tb1) / 1000.0
	print("[MICRO] HollowMaterials.update_biome_maps sync=%.2f ms | live_move(120m)=%.2f ms" % [bm_sync_ms, bm_live_ms])
	HollowMaterials.shutdown_async_biome_maps()


func _run_live_scenarios() -> void:
	print("=== 2. LIVE 5-SZENARIEN-BENCHMARK (Seed %s, Hoch r=20, 1280x720) ===" % SEED_STR)
	root.size = Vector2i(1280, 720)
	var packed := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := packed.instantiate()
	world.set("_initialized", true)
	root.add_child(world)
	current_scene = world
	await process_frame

	var t_init := Time.get_ticks_msec()
	world.load_world({"id": "bench-e1", "name": "Bench E1", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 20)
	var init_ms := Time.get_ticks_msec() - t_init
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()
	world.player.mouse_captured_enabled = false
	for _i in 10:
		await process_frame
	print("[INIT] InitMs=%d LoadedStart=%d" % [init_ms, world.chunk_manager.get_loaded_chunk_count()])

	var cm: ChunkManager = world.chunk_manager
	var start_pos: Vector3 = world.player.global_position
	var fixed_dt := 1.0 / 60.0

	# --- Szenario 1: Oberflaeche (Sprint 9.8 m/s, 80 Frames) ---
	var s1_ft: Array[float] = []
	var s1_commit: Array[float] = []
	var s1_hud_active := 0
	var s1_dir := Vector3(0.72, 0.0, -0.69).normalized()
	var s1_pos := start_pos
	for i in 80:
		s1_pos += s1_dir * (9.8 * fixed_dt)
		s1_pos.y = cm.get_surface_height_world(s1_pos.x, s1_pos.z) + 0.1
		var t0 := Time.get_ticks_usec()
		world.player.global_position = s1_pos
		if cm.has_method("update_player_position"):
			cm.update_player_position(s1_pos, s1_dir, false, 9.8)
		await process_frame
		s1_ft.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		if cm.has_method("get_last_frame_budget_usec"):
			s1_commit.append(float(cm.call("get_last_frame_budget_usec")) / 1000.0)
		if bool(cm.get_streaming_progress().get("active", false)):
			s1_hud_active += 1
	var st1 := _stats(s1_ft)
	var c1 := _stats(s1_commit)
	var aud1 := _audit_scene_tree(world)
	var dc1 := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("[SCEN 1 Oberflaeche-Sprint] FT avg=%.2f p95=%.2f max=%.2f ms | Commit avg=%.2f p95=%.2f max=%.2f ms | HUD_Active=%d/80 | Mesh=%d MMI=%d Inst=%d Shad=%d Omni=%d(NoFade=%d) DC=%d | Batches=%d Loaded=%d Pend=%d" % [
		st1["avg"], st1["p95"], st1["max"], c1["avg"], c1["p95"], c1["max"], s1_hud_active,
		aud1["mesh_vis"], aud1["mmi_vis"], aud1["mmi_instances"], aud1["shadow_casters"], aud1["omni_vis"], aud1["omni_no_fade"], dc1,
		cm.get_region_batch_count(), cm.get_loaded_chunk_count(), cm.get_pending_count()
	])

	# --- Szenario 2: Schnellflug (52.8 m/s ueber ~420 m, 80 Frames) ---
	world.player.set_fly_mode(true)
	var s2_ft: Array[float] = []
	var s2_commit: Array[float] = []
	var s2_hud_active := 0
	var s2_front_hits := 0
	var s2_front_total := 0
	var s2_dir := Vector3(0.60, 0.0, -0.80).normalized()
	var s2_pos := s1_pos + Vector3(0.0, 34.0, 0.0)
	for i in 80:
		s2_pos += s2_dir * (52.8 * fixed_dt)
		var t0 := Time.get_ticks_usec()
		world.player.global_position = s2_pos
		cm.update_player_position(s2_pos, s2_dir, true, 52.8, s2_dir * 52.8)
		await process_frame
		s2_ft.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		if cm.has_method("get_last_frame_budget_usec"):
			s2_commit.append(float(cm.call("get_last_frame_budget_usec")) / 1000.0)
		if bool(cm.get_streaming_progress().get("active", false)):
			s2_hud_active += 1
		var pc2 := ChunkManager.world_to_chunk(s2_pos + s2_dir * 48.0)
		s2_front_total += 1
		if cm.is_chunk_ready(pc2.x, pc2.y):
			s2_front_hits += 1
	var st2 := _stats(s2_ft)
	var c2 := _stats(s2_commit)
	var aud2 := _audit_scene_tree(world)
	var dc2 := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("[SCEN 2 Schnellflug 52.8m/s] FT avg=%.2f p95=%.2f max=%.2f ms | Commit avg=%.2f p95=%.2f max=%.2f ms | HUD_Active=%d/80 | FrontHit=%d/%d | Mesh=%d MMI=%d Shad=%d Omni=%d DC=%d | Batches=%d Loaded=%d Vis=%d Pend=%d" % [
		st2["avg"], st2["p95"], st2["max"], c2["avg"], c2["p95"], c2["max"], s2_hud_active, s2_front_hits, s2_front_total,
		aud2["mesh_vis"], aud2["mmi_vis"], aud2["shadow_casters"], aud2["omni_vis"], dc2,
		cm.get_region_batch_count(), cm.get_loaded_chunk_count(), cm.get_visible_chunk_count(), cm.get_pending_count()
	])

	# --- Szenario 2b: Steady-State Schnellflug nach Preload (realistischer 60-FPS-Takt, verifiziert RegionBatches & HUD_Active=0) ---
	var ss_t0 := Time.get_ticks_msec()
	while cm.get_loaded_chunk_count() < 160 and (Time.get_ticks_msec() - ss_t0) < 6000:
		OS.delay_msec(10)
		await process_frame
	var s2b_ft: Array[float] = []
	var s2b_commit: Array[float] = []
	var s2b_hud_active := 0
	var s2b_front_hits := 0
	var s2b_pos := s2_pos
	for i in 60:
		s2b_pos += s2_dir * (52.8 * fixed_dt)
		var t0 := Time.get_ticks_usec()
		world.player.global_position = s2b_pos
		cm.update_player_position(s2b_pos, s2_dir, true, 52.8, s2_dir * 52.8)
		await process_frame
		var ft_ms := float(Time.get_ticks_usec() - t0) / 1000.0
		s2b_ft.append(ft_ms)
		s2b_commit.append(float(cm.get_last_frame_budget_usec()) / 1000.0)
		if bool(cm.get_streaming_progress().get("active", false)):
			s2b_hud_active += 1
		var pc2b := ChunkManager.world_to_chunk(s2b_pos + s2_dir * 48.0)
		if cm.is_chunk_ready(pc2b.x, pc2b.y):
			s2b_front_hits += 1
		if ft_ms < 15.0:
			OS.delay_msec(int(15.0 - ft_ms))
	var st2b := _stats(s2b_ft)
	var c2b := _stats(s2b_commit)
	var aud2b := _audit_scene_tree(world)
	print("[SCEN 2b Steady-Flug 60Hz]   FT avg=%.2f p95=%.2f max=%.2f ms | Commit avg=%.2f p95=%.2f max=%.2f ms | HUD_Active=%d/60 | FrontHit=%d/60 | MMI=%d Inst=%d Shad=%d | Batches=%d Loaded=%d Vis=%d" % [
		st2b["avg"], st2b["p95"], st2b["max"], c2b["avg"], c2b["p95"], c2b["max"], s2b_hud_active, s2b_front_hits,
		aud2b["mmi_vis"], aud2b["mmi_instances"], aud2b["shadow_casters"],
		cm.get_region_batch_count(), cm.get_loaded_chunk_count(), cm.get_visible_chunk_count()
	])

	# --- Szenario 3: Tiefen / Hoehlen (UNDERGROUND, 40 Frames) ---
	var ov: Dictionary = cm.generator.find_orvex_cavern(start_pos.x, start_pos.z, 900)
	var cave_pos: Vector3 = ov.get("pos", cm.generator.get_hollow_entrance_pos() + Vector3(0.0, -28.0, 0.0))
	world.player.global_position = cave_pos
	cm.update_player_position(cave_pos, Vector3(0.0, 0.0, -1.0), true, 16.0)
	for _w in 15:
		await process_frame
	var s3_ft: Array[float] = []
	var s3_commit: Array[float] = []
	for i in 40:
		var cp := cave_pos + Vector3(float(i) * 0.35, 0.0, -float(i) * 0.25)
		var t0 := Time.get_ticks_usec()
		world.player.global_position = cp
		cm.update_player_position(cp, Vector3(0.8, 0.0, -0.6).normalized(), true, 14.0)
		await process_frame
		s3_ft.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		if cm.has_method("get_last_frame_budget_usec"):
			s3_commit.append(float(cm.call("get_last_frame_budget_usec")) / 1000.0)
	var st3 := _stats(s3_ft)
	var c3 := _stats(s3_commit)
	var aud3 := _audit_scene_tree(world)
	print("[SCEN 3 Tiefen/Hoehlen]      FT avg=%.2f p95=%.2f max=%.2f ms | Commit avg=%.2f max=%.2f ms | Mode=%s | Mesh=%d MMI=%d Shad=%d Omni=%d(NoFade=%d)" % [
		st3["avg"], st3["p95"], st3["max"], c3["avg"], c3["max"], cm.get_stream_layer_mode_name(),
		aud3["mesh_vis"], aud3["mmi_vis"], aud3["shadow_casters"], aud3["omni_vis"], aud3["omni_no_fade"]
	])

	# --- Szenario 4: Dorf (Bewohner + Gebaeude + Interieurs-Cull, 40 Frames) ---
	world.player.set_fly_mode(false)
	var ws_s := world.get_node_or_null("WorldStructures") as WorldStructures
	var v_center := start_pos
	if ws_s != null and not ws_s.village_plaza_meta.is_empty():
		v_center = (ws_s.village_plaza_meta[0] as Dictionary).get("center", start_pos) as Vector3
	world.player.global_position = v_center + Vector3(0.0, 1.5, 6.0)
	cm.ensure_chunk_collision_sync(ChunkManager.world_to_chunk(world.player.global_position))
	cm.update_player_position(world.player.global_position, Vector3.FORWARD, false, 6.0)
	if ws_s != null:
		ws_s.update_visibility(world.player.global_position, world._get_structure_visibility_radius_m())
	if world.fauna_manager != null:
		world.fauna_manager.populate_around(world.player.global_position)
	for _w in 12:
		await process_frame

	var res_list: Array = world.fauna_manager.get_active_residents() if world.fauna_manager != null else []
	var s4_phys_us: Array[float] = []
	for i in 40:
		var tp0 := Time.get_ticks_usec()
		for r in res_list:
			if is_instance_valid(r):
				r._physics_process(fixed_dt)
		s4_phys_us.append(float(Time.get_ticks_usec() - tp0) / 1000.0)
		await process_frame
	var st4p := _stats(s4_phys_us)
	var aud4_20 := _audit_scene_tree(ws_s) if ws_s != null else {"mesh_vis": 0, "omni_vis": 0, "omni_no_fade": 0, "shadow_casters": 0}
	if ws_s != null:
		ws_s.update_visibility(v_center + Vector3(130.0, 0.0, 0.0), world._get_structure_visibility_radius_m())
	var aud4_130 := _audit_scene_tree(ws_s) if ws_s != null else {"mesh_vis": 0, "omni_vis": 0, "shadow_casters": 0}
	if ws_s != null:
		ws_s.update_visibility(v_center + Vector3(360.0, 0.0, 0.0), world._get_structure_visibility_radius_m())
	var aud4_360 := _audit_scene_tree(ws_s) if ws_s != null else {"mesh_vis": 0, "omni_vis": 0, "shadow_casters": 0}
	print("[SCEN 4 Dorf]                Residents=%d | NPC-Phys avg=%.2f max=%.2f ms/tick | WS_Mesh(20m/130m/360m)=%d/%d/%d | WS_Shad(20m/130m)=%d/%d | WS_Omni=%d(NoFade=%d)" % [
		res_list.size(), st4p["avg"], st4p["max"],
		aud4_20["mesh_vis"], aud4_130["mesh_vis"], aud4_360["mesh_vis"],
		aud4_20["shadow_casters"], aud4_130["shadow_casters"], aud4_20["omni_vis"], aud4_20["omni_no_fade"]
	])

	# --- Szenario 5: Kampf & Fauna (Tiere + aktive Verfolgung, 40 Frames) ---
	world.player.global_position = start_pos + Vector3(12.0, 1.0, -12.0)
	if world.fauna_manager != null:
		for k in 8:
			var ang := float(k) * (TAU / 8.0)
			var cpos: Vector3 = (world.player.global_position as Vector3) + Vector3(cos(ang) * 10.0, 0.0, sin(ang) * 10.0)
			cpos.y = cm.get_surface_height_world(cpos.x, cpos.z) + 0.1
			world.fauna_manager.spawn_creature("wolf", cpos, null, "bench_fight_%d" % k)
	await process_frame
	var cr_list: Array = world.fauna_manager.get_active_creatures() if world.fauna_manager != null else []
	var s5_phys_ms: Array[float] = []
	for i in 40:
		var tp0 := Time.get_ticks_usec()
		for c in cr_list:
			if is_instance_valid(c):
				c._physics_process(fixed_dt)
		s5_phys_ms.append(float(Time.get_ticks_usec() - tp0) / 1000.0)
		await process_frame
	var st5p := _stats(s5_phys_ms)
	var aud5 := _audit_scene_tree(world.fauna_manager) if world.fauna_manager != null else {"shadow_casters": 0, "mesh_vis": 0}
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	print("[SCEN 5 Kampf/Fauna]         Creatures=%d | Fauna-Phys avg=%.2f max=%.2f ms/tick | FaunaShad=%d | StaticMemMB=%.1f" % [
		cr_list.size(), st5p["avg"], st5p["max"], aud5["shadow_casters"], mem_mb
	])
	print("[PERF CMD] %s" % world.execute_console_command("/perf"))
	print("[PS CHECK] ssao_half=%s ssil_half=%s" % [
		str(ProjectSettings.get_setting("rendering/environment/ssao/half_size", "N/A")),
		str(ProjectSettings.get_setting("rendering/environment/ssil/half_size", "N/A"))
	])

	print("=== ENDE ETAPPE-1 BENCHMARK ===")
	cm.shutdown()
	HollowMaterials.shutdown_async_biome_maps()
	if world._distant_terrain != null and is_instance_valid(world._distant_terrain):
		world._distant_terrain.shutdown()
	world.queue_free()
	await process_frame
	quit(0)


func _run() -> void:
	_run_micro_benchmarks()
	await _run_live_scenarios()
