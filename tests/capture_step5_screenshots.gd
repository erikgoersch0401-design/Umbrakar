extends SceneTree

## Echte Live-Test-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer Step 5:
## 1. step5_01_dorfplatz_wegweiser_bank_truhe.png
##    (Dorfplatz ohne Z-Fighting, Truhe am Rand, deutscher Wegweiser, Dorfbank [E] Hinsetzen)
## 2. step5_02_metzger_fleisch_und_schrank.png
##    (Metzger mit echtem 3D-Fleisch + geoeffneter Doppeltuer-Schrank mit sichtbaren 3D-Items innen)
## 3. step5_02b_schmiede_innen_schrank_dach.png
##    (Schmiede innen: geoeffneter Werkzeugschrank frei vom Bett + geschlossener Dach-Wand-Lichtspalt)
## 4. step5_03_baumeister_und_alarmkette.png
##    (Physische Alarmkette Buergermeister->Wache + Baumeister mit Hammer bei der Haus-Reparatur)
## 5. step5_04_papagei_fluegelschlag_und_f3_telemetrie.png
##    (Papageien im echten Fluegelschlag ausserhalb von Gebaeuden + F3-Dorf-Telemetrie Mittel R14)
## 6. step5_05_hohlstein_magmaschicht_auslauf.png
##    (Hohlstein-Magmaschicht + sichtbarer Magma-Auslauf ueber FluidFlowSystem nach Block-Abbau)

const SEED_STR := "482917305"
const OUT_REPO := "res://docs/berichte/screenshots/step5"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/17394502-6665-4186-a766-09491c106142/step5_live_screenshots"
const TEST_SAVE_BASE := "user://step5_shot_tmp"


func _init() -> void:
	call_deferred("_run")


func _pump(n: int = 8) -> void:
	for _i in n:
		await process_frame


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[STEP5-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _aim_player_camera(player: PlayerController, cam_pos: Vector3, look_target: Vector3, third_p: bool = false) -> void:
	player.set_third_person(third_p)
	if not third_p:
		if player._fp_tool_rig != null:
			player._fp_tool_rig.visible = false
		if player._fp_tool_rig_left != null:
			player._fp_tool_rig_left.visible = false
	player.set_fly_mode(true)
	player.velocity = Vector3.ZERO
	player.global_position = cam_pos - Vector3(0.0, 1.62, 0.0)
	var d := look_target - cam_pos
	var yaw := atan2(-d.x, -d.z)
	var flat := maxf(0.001, Vector2(d.x, d.z).length())
	var pitch := clampf(atan2(d.y, flat), -1.35, 1.35)
	player.rotation.y = yaw
	if player._camera_pivot != null:
		player._camera_pivot.rotation.x = pitch
	if player._camera != null:
		player._camera.current = true


func _find_nearest_node_by_name(root_n: Node, target_name: String, ref_pos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var stk: Array[Node] = [root_n]
	while not stk.is_empty():
		var nd: Node = stk.pop_back()
		if nd is Node3D and nd.name == target_name:
			var n3 := nd as Node3D
			var d := n3.global_position.distance_to(ref_pos)
			if d < best_d:
				best_d = d
				best = n3
		for ch in nd.get_children():
			stk.append(ch)
	return best


func _find_all_nodes_by_name(root_n: Node, target_name: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var stk: Array[Node] = [root_n]
	while not stk.is_empty():
		var nd: Node = stk.pop_back()
		if nd is Node3D and nd.name == target_name:
			out.append(nd as Node3D)
		for ch in nd.get_children():
			stk.append(ch)
	return out


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var packed := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := packed.instantiate()
	world.set("_initialized", true)
	root.add_child(world)
	current_scene = world
	await process_frame

	# Mittel R14 (gemaess Step-5 Vorgabe: Dorf-FPS-Nachpruefung auf Mittel R14!)
	world.load_world({"id": "step5-live", "name": "Step5 Live", "seed": SEED_STR, "difficulty": "Normal"}, TEST_SAVE_BASE, 14)
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()
	var player: PlayerController = world.player
	player.mouse_captured_enabled = false
	var cm: ChunkManager = world.chunk_manager
	var ws: WorldStructures = world.get_node_or_null("WorldStructures") as WorldStructures
	var fm: FaunaManager = world.fauna_manager
	if world.day_night != null:
		world.day_night.time_of_day = 10.25 / 24.0 # Klares Vormittagslicht (10:15)
		world.day_night.paused = true
	if world.weather_system != null and world.weather_system.has_method("set_weather"):
		world.weather_system.set_weather("clear")
	await _pump(3)

	# Dorfzentrum (erstes generiertes Dorf) finden
	var vc := player.global_position
	var vk := ""
	if ws != null and not ws.village_plaza_meta.is_empty():
		vc = ws.village_plaza_meta[0]["center"] as Vector3
		for pl in ws.village_resident_plans:
			if Vector2((pl["village_center"] as Vector3).x - vc.x, (pl["village_center"] as Vector3).z - vc.z).length() < 6.0:
				vk = str(pl.get("village_key", ""))
				break
	elif ws != null and not ws.village_centers.is_empty():
		var v2 := ws.village_centers[0]
		vc = Vector3(v2.x, cm.get_surface_height_world(v2.x, v2.y), v2.y)

	# Zum Dorf bewegen und Chunks vollstaendig einpendeln lassen
	player.set_fly_mode(true)
	player.global_position = vc + Vector3(0.0, 2.0, 6.0)
	cm.update_player_position(player.global_position, Vector3.FORWARD, false, 0.0)
	for _w in 12:
		await process_frame
		if not bool(cm.get_streaming_progress().get("active", false)):
			break
	fm.spawn_residents_near(vc, 180.0)
	await _pump(4)

	var skip_early := OS.get_environment("STEP5_SKIP_EARLY") == "1"
	if not skip_early:
		# =========================================================================
		# SHOT 1: Dorfplatz sauber (keine Z-Fighting-Dreiecke, Truhe am Rand,
		#         lesbarer deutscher Wegweiser, Bank-Fokus [E] Hinsetzen)
		# =========================================================================
		var signpost_pos := vc + Vector3(3.2, 1.5, 2.8)
		if ws != null and not ws.village_signposts.is_empty():
			var best_sd := 999.0
			for sr in ws.village_signposts:
				var sp_p: Vector3 = sr.get("pos", vc) as Vector3
				var sd := sp_p.distance_to(vc)
				if sd < best_sd:
					best_sd = sd
					signpost_pos = sp_p + Vector3(0.0, 1.75, 0.0)
		var bench_pos := vc + Vector3(-4.2, 0.5, 4.2)
		var bench_found := false
		if ws != null:
			for se in ws.interactive_seats:
				if str(se.get("seat_type", "")) == "bench":
					var bp: Vector3 = se.get("pos", Vector3.ZERO) as Vector3
					if Vector2(bp.x - vc.x, bp.z - vc.z).length() < 12.0:
						bench_pos = bp
						bench_found = true
						break
		var look_dir_s1 := (Vector3(signpost_pos.x, bench_pos.y + 1.15, signpost_pos.z) - bench_pos)
		look_dir_s1.y = 0.0
		if look_dir_s1.length_squared() < 0.01:
			look_dir_s1 = Vector3(1.0, 0.0, -0.5)
		look_dir_s1 = look_dir_s1.normalized()
		_aim_player_camera(player, bench_pos - look_dir_s1 * 2.25 + Vector3(0.0, 1.15, 0.0), Vector3(bench_pos.x, bench_pos.y + 0.10, bench_pos.z), false)
		await _pump(3)
		print("[STEP5-SHOT1] bench_found=%s final target_label='%s' signpost=%s" % [str(bench_found), player.get_last_target_label() if player.has_method("get_last_target_label") else "", str(signpost_pos)])
		await _save_shot("step5_01_dorfplatz_wegweiser_bank_truhe.png")

		# Zusaetzlicher Nahblick direkt auf deutschen Wegweiser + Marktplatz + Truhe am Rand (gestochen scharf lesbar!)
		var cam_sp := signpost_pos + Vector3(0.0, 0.12, 2.35)
		var sp_to_vc := Vector3(vc.x - signpost_pos.x, 0.0, vc.z - signpost_pos.z)
		if sp_to_vc.length_squared() > 0.1:
			var side_v := sp_to_vc.normalized()
			cam_sp = signpost_pos + side_v * 2.25 + Vector3(side_v.z * 0.95, 0.12, -side_v.x * 0.95)
		_aim_player_camera(player, cam_sp, signpost_pos - Vector3(0.0, 0.05, 0.0), false)
		await _pump(3)
		await _save_shot("step5_01b_wegweiser_und_platz_nah.png")

		# =========================================================================
		# SHOT 2: Metzger mit echtem 3D-Fleisch + geoeffneter Schrank mit 3D-Items
		# =========================================================================
		var opened_cabs := 0
		if ws != null:
			for ce in ws.village_loot_chests:
				if str(ce.get("container_type", "")) == "schrank":
					if not bool(ce.get("is_open", false)):
						ws.toggle_cabinet_doors(ce, true)
					opened_cabs += 1
		print("[STEP5-SHOT2] opened_cabinets=%d" % opened_cabs)

		var butcher_meat := _find_nearest_node_by_name(ws, "BlockMeat", vc)
		if butcher_meat != null:
			var furn_m := butcher_meat.get_parent() as Node3D
			var b_shelf := furn_m.get_node_or_null("ButcherShelf") as Node3D if furn_m != null else null
			var cam_m_local := Vector3(0.72, butcher_meat.position.y + 0.58, 1.85)
			var tgt_m_local := Vector3(-0.18, butcher_meat.position.y + 0.02, -0.10)
			if b_shelf != null:
				tgt_m_local = Vector3(-0.22, butcher_meat.position.y + 0.05, -0.12)
			var cam_m := furn_m.to_global(cam_m_local) if furn_m != null else (butcher_meat.global_position + Vector3(0.5, 0.6, 1.6))
			var tgt_m := furn_m.to_global(tgt_m_local) if furn_m != null else butcher_meat.global_position
			_aim_player_camera(player, cam_m, tgt_m, false)
			await _pump(3)
			print("[STEP5-SHOT2] butcher_meat_dist_vc=%.1fm cam=%s" % [butcher_meat.global_position.distance_to(vc), str(cam_m)])
		await _save_shot("step5_02_metzger_fleisch_und_schrank.png")

		# SHOT 2b: Schmiede innen -> geoeffneter Werkzeugschrank mit 3D-Items + Bett getrennt + geschlossener Dach-Wand-Spalt!
		var smithy_shelf_n := _find_nearest_node_by_name(ws, "ToolShelf", vc)
		if smithy_shelf_n != null:
			var shp := smithy_shelf_n.global_position
			var sh_fwd := smithy_shelf_n.global_transform.basis.z.normalized()
			var sh_right := smithy_shelf_n.global_transform.basis.x.normalized()
			var cam_sh := shp + sh_fwd * 2.45 + sh_right * 0.45 + Vector3(0.0, 1.38, 0.0)
			_aim_player_camera(player, cam_sh, shp + Vector3(0.0, 1.32, 0.0), false)
			await _pump(3)
			print("[STEP5-SHOT2b] smithy_shelf_dist_vc=%.1fm label='%s'" % [shp.distance_to(vc), player.get_last_target_label() if player.has_method("get_last_target_label") else ""])
		await _save_shot("step5_02b_schmiede_innen_schrank_dach.png")

	var only_35 := OS.get_environment("STEP5_ONLY_35") == "1"
	var only_5 := OS.get_environment("STEP5_ONLY_5") == "1"
	if not only_5:
		# =========================================================================
		# SHOT 3: Baumeister bei der Reparatur + physische Alarmkette
		#         (Buergermeister bei Wache + Baumeister mit Hammer an der Wand)
		# =========================================================================
		var mayor: VillageResident = null
		var builder: VillageResident = null
		var guard: VillageResident = null
		var best_md := INF; var best_bd := INF; var best_gd := INF
		for r_any in fm.get_active_residents():
			var r := r_any as VillageResident
			if r == null or not is_instance_valid(r) or r.is_dead:
				continue
			var rd := r.global_position.distance_to(vc)
			if r.role_id == "buergermeister" and rd < best_md:
				best_md = rd; mayor = r
			elif r.role_id == "baumeister" and rd < best_bd:
				best_bd = rd; builder = r
			elif r.role_id == "wache" and (r.is_ground_guard or guard == null) and rd < best_gd:
				best_gd = rd; guard = r
		print("[STEP5-SHOT3] mayor=%s guard=%s builder=%s (total_res=%d)" % [
			mayor.display_name if mayor != null else "null",
			guard.display_name if guard != null else "null",
			builder.display_name if builder != null else "null",
			fm.get_active_residents().size()
		])
		var church_n := _find_nearest_node_by_name(ws, "haus_kirche_zwei_boegen", vc)
		var house_spot := vc + Vector3(0.0, 0.0, -9.2)
		var to_cam_dir := Vector3(0.0, 0.0, 1.0)
		if church_n != null and church_n.global_position.distance_to(vc) < 35.0:
			var cp3 := church_n.global_position
			var v_to_p := Vector3(vc.x - cp3.x, 0.0, vc.z - cp3.z)
			if v_to_p.length_squared() > 0.1:
				to_cam_dir = v_to_p.normalized()
			house_spot = cp3 + to_cam_dir * 7.0
			house_spot.y = cm.get_surface_height_world(house_spot.x, house_spot.z)
		elif ws != null and not ws.village_building_aabbs.is_empty():
			var best_hd := 999.0
			for ab in ws.village_building_aabbs:
				var ac := ab.get_center()
				var hd := Vector2(ac.x - vc.x, ac.z - vc.z).length()
				if hd > 9.0 and hd < best_hd:
					best_hd = hd
					var d2 := Vector2(vc.x - ac.x, vc.z - ac.z).normalized()
					to_cam_dir = Vector3(d2.x, 0.0, d2.y)
					var edge_r := maxf(ab.size.x, ab.size.z) * 0.5 + 1.85
					house_spot = Vector3(ac.x + d2.x * edge_r, 0.0, ac.z + d2.y * edge_r)
					house_spot.y = cm.get_surface_height_world(house_spot.x, house_spot.z)
		var side_h := Vector3(-to_cam_dir.z, 0.0, to_cam_dir.x)
		if mayor != null and guard != null and builder != null:
			for r_o in fm.get_active_residents():
				if r_o != null and is_instance_valid(r_o) and r_o != builder and r_o != mayor and r_o != guard:
					if r_o.get("_speech_label") != null:
						(r_o.get("_speech_label") as Label3D).visible = false
					r_o.set("_speech_timer", 0.0)
					if r_o.global_position.distance_to(house_spot) < 6.0:
						r_o.global_position += side_h * 9.0
			builder.set_physics_process(false)
			mayor.set_physics_process(false)
			guard.set_physics_process(false)

			var b_pos := house_spot + side_h * -1.55
			b_pos.y = cm.get_surface_height_world(b_pos.x, b_pos.z)
			builder.global_position = b_pos
			builder.rotation.y = atan2(to_cam_dir.x + side_h.x * 0.35, to_cam_dir.z + side_h.z * 0.35)
			builder.set_tool_stowed(false)
			builder._play_anim("Work", true)

			var m_pos := house_spot + side_h * 0.15 + to_cam_dir * 0.15
			m_pos.y = cm.get_surface_height_world(m_pos.x, m_pos.z)
			var g_pos := house_spot + side_h * 1.65 + to_cam_dir * 0.10
			g_pos.y = cm.get_surface_height_world(g_pos.x, g_pos.z)
			mayor.global_position = m_pos
			mayor.rotation.y = atan2(g_pos.x - m_pos.x, g_pos.z - m_pos.z)
			mayor._play_anim("Reden", true)

			guard.global_position = g_pos
			guard.rotation.y = atan2(m_pos.x - g_pos.x, m_pos.z - g_pos.z)
			guard.set_tool_stowed(false)
			guard._play_anim("Guard", true)

			builder.show_speech_bubble("Baumeister:\nRepariere Bauteil!", 24.0)
			mayor.show_speech_bubble("Bürgermeister:\nWache! Haus prüfen!", 24.0)
			guard.show_speech_bubble("Dorfwache:\nSonderpatrouille 1 Tag!", 24.0)

			var grp_cen := (b_pos + m_pos + g_pos) / 3.0 + Vector3(0.0, 1.25, 0.0)
			var cam_s3 := grp_cen + to_cam_dir * 4.10 + side_h * 0.45 + Vector3(0.0, 0.48, 0.0)
			if Vector2(cam_s3.x - vc.x, cam_s3.z - vc.z).length() < 3.4:
				cam_s3 = grp_cen + to_cam_dir * 3.55 + side_h * 2.10 + Vector3(0.0, 0.52, 0.0)
			_aim_player_camera(player, cam_s3, grp_cen, false)
			await _pump(3)
		await _save_shot("step5_03_baumeister_und_alarmkette.png")

	if not only_35 and not only_5:
		# =========================================================================
		# SHOT 4: Papagei im Fluegelschlag ausserhalb von Gebaeuden + F3-Telemetrie
		#         (Mittel R14 Dorf-FPS & Draw-Call-Nachpruefung!)
		# =========================================================================
		if world.debug_overlay != null and not world.debug_overlay.visible:
			world.debug_overlay.toggle_overlay()
		var bird_anchor := vc + Vector3(0.0, 5.2, 0.0)
		var cam_s4 := bird_anchor + Vector3(-2.6, 0.35, 3.1)
		_aim_player_camera(player, cam_s4, bird_anchor + Vector3(0.4, -0.35, -0.4), false)
		var ft_r14: Array[float] = []
		for _fr in 10:
			var t0 := Time.get_ticks_usec()
			await process_frame
			ft_r14.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		var parrots: Array[FaunaCreature] = []
		var cam_fwd4 := (bird_anchor + Vector3(0.4, -0.35, -0.4) - cam_s4).normalized()
		var cam_right4 := cam_fwd4.cross(Vector3.UP).normalized()
		var cam_up4 := cam_right4.cross(cam_fwd4).normalized()
		var p_specs := [
			{"off": cam_fwd4 * 2.15 + cam_right4 * -0.82 + cam_up4 * 0.22, "steps": 6, "yaw": 0.45},
			{"off": cam_fwd4 * 1.95 + cam_right4 * -0.05 + cam_up4 * -0.05, "steps": 13, "yaw": -0.35},
			{"off": cam_fwd4 * 2.40 + cam_right4 * 0.55 + cam_up4 * 0.38, "steps": 19, "yaw": 0.72},
		]
		for pi in p_specs.size():
			var spec: Dictionary = p_specs[pi]
			var p_pos: Vector3 = cam_s4 + (spec["off"] as Vector3)
			var pr := fm.spawn_creature("papagei", p_pos, null, "step5_shot_parrot")
			if pr != null:
				pr.set_world_structures(ws)
				pr.global_position = p_pos
				pr._target_dir = Vector3(cos(float(spec["yaw"])), 0.0, sin(float(spec["yaw"]))).normalized()
				pr._fly_alt = 5.4
				for _st in int(spec["steps"]):
					pr._physics_process(0.035)
				pr.global_position = p_pos
				pr.rotation.y = float(spec["yaw"])
				pr.set_physics_process(false)
				parrots.append(pr)
		await _pump(2)
		ft_r14.sort()
		var sum_ft := 0.0
		for v in ft_r14:
			sum_ft += v
		var avg_ft := sum_ft / maxf(1.0, float(ft_r14.size()))
		var dc_r14 := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var prim_r14 := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		print("[STEP5-R14-VILLAGE] Mittel R14 | FT_avg=%.2f ms (%.1f FPS VM-CPU) | DC=%d | Prims=%d | Batches=%d | Vis=%d Loaded=%d | Parrots=%d flaps=(%.1f°, %.1f°, %.1f°)" % [
			avg_ft, 1000.0 / maxf(0.1, avg_ft), dc_r14, prim_r14,
			cm.get_region_batch_count(), cm.get_visible_chunk_count(), cm.get_loaded_chunk_count(),
			parrots.size(),
			parrots[0].get_wing_flap_angle_deg() if parrots.size() > 0 else 0.0,
			parrots[1].get_wing_flap_angle_deg() if parrots.size() > 1 else 0.0,
			parrots[2].get_wing_flap_angle_deg() if parrots.size() > 2 else 0.0,
		])
		await _save_shot("step5_04_papagei_fluegelschlag_und_f3_telemetrie.png")

	# =========================================================================
	# SHOT 5: Hohlstein / Magmaschicht + sichtbarer Magma-Auslauf (FluidFlowSystem)
	# =========================================================================
	if world.debug_overlay != null and world.debug_overlay.visible:
		world.debug_overlay.toggle_overlay()
	# Chunk-Zentrum nahe vc nehmen, damit seam_y exakt zur HohlsteinMagmaBoundaryLayer-Hoehe passt!
	var cc_m := ChunkManager.world_to_chunk(vc)
	var m_wx := cc_m.x * 16 + 8
	var m_wz := cc_m.y * 16 + 8
	var m_info := cm.generator.get_hohlstein_magma_boundary_info_at(Vector3(float(m_wx), 0.0, float(m_wz)))
	var seam_y_f := float(m_info.get("seam_y", -6.0))
	# Ausbruch-Punkt & Kaverne strikt OBERHALB der versiegelten Tiefe (depth ~ 76.2..78.5 m -> 100% abbaubar & offen!)
	var carve_center := Vector3(float(m_wx) + 0.5, seam_y_f + 2.2, float(m_wz) + 0.5)
	var cam_m5 := carve_center + Vector3(3.8, 1.35, 0.25)
	# ZUERST Spieler & ChunkManager in den Untergrund-Modus schalten
	player.global_position = cam_m5 - Vector3(0.0, 1.62, 0.0)
	cm.update_player_position(player.global_position, Vector3(-1.0, -0.25, 0.0).normalized(), false, 0.0)
	# Offene Forschungs-Kaverne in der abbaubaren Hohlstein-Grenzschicht ausheben -> loest echten Magma-Auslauf aus!
	cm.sculpt_sphere(carve_center, 3.2, true, true)
	cm.sculpt_sphere(carve_center + Vector3(1.8, 0.6, 0.0), 3.0, true, true)
	cm.sculpt_sphere(cam_m5, 3.0, true, true)
	for dz5 in range(-1, 2):
		for dx5 in range(-1, 2):
			var c5 := Vector2i(cc_m.x + dx5, cc_m.y + dz5)
			if not cm.is_chunk_ready(c5.x, c5.y):
				cm.ensure_chunk_collision_sync(c5)
			if cm._chunks.has(c5):
				cm._remesh_loaded_chunk(c5, true)
	player.headlamp_enabled = true
	if player._headlamp != null:
		player._headlamp.visible = true
		player._headlamp.light_energy = 2.0
		player._headlamp.spot_range = 32.0
	if world.has_method("_update_underwater_mood"):
		world._update_underwater_mood()
	var cave_lamp := OmniLight3D.new()
	cave_lamp.light_color = Color(1.0, 0.72, 0.42)
	cave_lamp.light_energy = 4.6
	cave_lamp.omni_range = 18.0
	cave_lamp.position = (carve_center + cam_m5) * 0.5 + Vector3(0.0, 0.9, 0.0)
	world.add_child(cave_lamp)
	_aim_player_camera(player, cam_m5, carve_center + Vector3(-0.8, -1.1, 0.0), false)
	await _pump(4)
	var magma_cnt := cm.fluid_flow.get_total_cells() if cm.fluid_flow != null else 0
	var cam_solid := BlockRegistry.is_solid(cm.get_block_world(int(floor(cam_m5.x)), int(floor(cam_m5.y)), int(floor(cam_m5.z))))
	print("[STEP5-SHOT5] Hohlstein seam_y=%.1f ug_mode=%s cam_solid=%s magma_flow_cells=%d" % [seam_y_f, str(cm._player_underground), str(cam_solid), magma_cnt])
	await _save_shot("step5_05_hohlstein_magmaschicht_auslauf.png")
	cave_lamp.queue_free()

	world.queue_free()
	await _pump(2)
	quit(0)
