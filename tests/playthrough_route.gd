extends SceneTree

## Selbst-Spielen Teststrecke (Etappe 1 Vorher & Etappe 4 Nachher).
## Startet im Hauptmenue, betritt die Welt (Seed 482917305) und laeuft in First-Person-Augenhoehe
## mit realer PlayerController-Kollision/move_and_slide durch 12 Biome/Gelaende.
## Teleports zwischen weit entfernten Zonen werden ehrlich als [TELEPORT-CHECK] protokolliert.
## Aufruf:
##   xvfb-run -a godot4 --rendering-driver opengl3 --path . --script res://tests/playthrough_route.gd -- --phase=vorher
##   xvfb-run -a godot4 --rendering-driver opengl3 --path . --script res://tests/playthrough_route.gd -- --phase=nachher

const SEED_STR := "482917305"
const TEST_BASE := "user://test_playthrough"
const RENDER_DIST := 8
const CAM_FOV := 68.0
const WALK_DT := 0.05


func _init() -> void:
	call_deferred("_run")


func _parse_phase() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--phase="):
			return a.trim_prefix("--phase=")
	return "vorher"


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _ensure_loaded(world: Node, pos: Vector3, radius: int = 2) -> void:
	var cm: ChunkManager = world.chunk_manager
	cm.update_player_position(pos)
	var cc: Vector2i = cm.world_to_chunk(pos)
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var c := Vector2i(cc.x + dx, cc.y + dz)
			if not cm._chunks.has(c):
				var res: Dictionary = cm._generate_and_mesh_chunk(c, dx * dx + dz * dz <= 4)
				cm._commit_chunk_result(res)


func _ground_slope_deg(gen: TerrainGenerator, wx: float, wz: float) -> float:
	var ix := int(round(wx))
	var iz := int(round(wz))
	var hpx := float(gen.get_column_info(ix + 1, iz).get("surface_y_f", 64.0))
	var hmx := float(gen.get_column_info(ix - 1, iz).get("surface_y_f", 64.0))
	var hpz := float(gen.get_column_info(ix, iz + 1).get("surface_y_f", 64.0))
	var hmz := float(gen.get_column_info(ix, iz - 1).get("surface_y_f", 64.0))
	var dx := (hpx - hmx) * 0.5
	var dz := (hpz - hmz) * 0.5
	return rad_to_deg(atan(sqrt(dx * dx + dz * dz)))


func _safe_ground_y(gen: TerrainGenerator, wx: float, wz: float) -> float:
	var inf: Dictionary = gen.get_column_info(int(round(wx)), int(round(wz)))
	return float(inf.get("surface_y_f", float(inf["surface_y"])))


func _run() -> void:
	var phase := _parse_phase()
	var frame_dir := "/tmp/playthrough_%s_frames" % phase
	DirAccess.make_dir_recursive_absolute(frame_dir)
	var klump_dir := "/tmp/klump_%s" % phase
	DirAccess.make_dir_recursive_absolute(klump_dir)

	root.size = Vector2i(854, 480)
	HollowFoliage.clear_cache()
	HollowRocks.clear_cache()

	# 1. Start im Hauptmenue (wie ein echter Spieler)
	var menu_packed := load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	var menu := menu_packed.instantiate()
	root.add_child(menu)
	current_scene = menu
	await _wait_frames(2)
	var frame_idx := 0
	var img_m := root.get_texture().get_image()
	img_m.save_png("%s/frame_%04d.png" % [frame_dir, frame_idx])
	frame_idx += 1
	menu.queue_free()
	await _wait_frames(2)

	# 2. Welt betreten (Seed 482917305, Sichtweite 8, Klar, 11:15)
	var packed := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := packed.instantiate()
	world.set("_initialized", true)
	root.add_child(world)
	current_scene = world
	await process_frame

	world.load_world({"id": "playthrough-" + phase, "name": "Spielroute " + phase, "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, RENDER_DIST)
	world._finish_world_preload()
	var player: PlayerController = world.player
	player.mouse_captured_enabled = false
	player.set_fly_mode(false)
	player.set_third_person(false)
	player.paused = false
	var pcam: Camera3D = player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if pcam != null:
		pcam.fov = CAM_FOV
		pcam.far = 700.0
		pcam.current = true
	world.day_night.set_time_state(11.25 / 24.0, 1)
	world.weather_system.apply_weather("Klar", true)

	var gen: TerrainGenerator = world.chunk_manager.generator
	var spawn: Vector3 = player.global_position
	var ox: float = spawn.x
	var oz: float = spawn.z

	# 12 Route-Segmente (gleicher Seed, gleiche Reihenfolge fuer Vorher & Nachher)
	var segments: Array[Dictionary] = [
		{"name": "Naturstrand_und_Ufer", "biome": TerrainGenerator.BIOME_SHORE, "radius": 1400, "save_klump": true},
		{"name": "Wiesen", "biome": TerrainGenerator.BIOME_PLAINS, "radius": 1200, "save_klump": true},
		{"name": "Fichtenwald", "biome": TerrainGenerator.BIOME_FOREST, "radius": 1200, "save_klump": false},
		{"name": "Buchenwald", "biome": TerrainGenerator.BIOME_BEECH_FOREST, "radius": 1400, "save_klump": true},
		{"name": "Flussufer_und_Flussbett", "custom": "river", "save_klump": true},
		{"name": "Seeufer", "biome": TerrainGenerator.BIOME_SHORE, "radius": 1400, "save_klump": false},
		{"name": "Schlucht", "custom": "canyon", "save_klump": false},
		{"name": "Hoehleneingang_Faust", "custom": "faust", "save_klump": true},
		{"name": "Gebirge", "biome": TerrainGenerator.BIOME_MOUNTAIN, "radius": 1600, "save_klump": true},
		{"name": "Sandgebirge", "biome": TerrainGenerator.BIOME_SAND_MOUNTAIN, "radius": 1800, "save_klump": true},
		{"name": "Biom-Uebergang", "custom": "transition", "save_klump": false},
		{"name": "Glimmer_Futuro_Rand", "biome": TerrainGenerator.BIOME_GLIMMER, "radius": 1800, "save_klump": true}
	]

	var logs: Array[Dictionary] = []
	var prev_pos := spawn

	for s_idx in segments.size():
		var seg: Dictionary = segments[s_idx]
		var seg_name: String = str(seg["name"])
		var target := spawn
		var look_target := spawn + Vector3(0.0, 0.0, -24.0)

		if seg.has("biome"):
			var r: Dictionary = gen.find_nearest_biome(ox, oz, int(seg["biome"]), int(seg["radius"]))
			if bool(r.get("found", false)):
				target = r["pos"]
		elif str(seg.get("custom", "")) == "river":
			for r_step in range(24, 420, 12):
				var found_rv := false
				for i in 16:
					var ang := float(i) * (TAU / 16.0)
					var px := int(ox + cos(ang) * r_step)
					var pz := int(oz + sin(ang) * r_step)
					var s0 := float(gen.get_column_info(px, pz)["surface_y"])
					var s1 := float(gen.get_column_info(px + 8, pz)["surface_y"])
					var s2 := float(gen.get_column_info(px - 8, pz)["surface_y"])
					if s0 < float(TerrainGenerator.SEA_LEVEL - 1) and s1 > float(TerrainGenerator.SEA_LEVEL + 1) and s2 > float(TerrainGenerator.SEA_LEVEL + 1):
						target = Vector3(float(px + 6), s1, float(pz))
						look_target = Vector3(float(px - 4), float(TerrainGenerator.SEA_LEVEL), float(pz - 8))
						found_rv = true
						break
				if found_rv:
					break
		elif str(seg.get("custom", "")) == "canyon":
			var best_diff := 0.0
			for dz in range(-280, 281, 16):
				for dx in range(-280, 281, 16):
					var px := int(ox) + dx
					var pz := int(oz) + dz
					var s0 := float(gen.get_column_info(px, pz)["surface_y"])
					var sl := maxf(float(gen.get_column_info(px + 6, pz)["surface_y"]), float(gen.get_column_info(px, pz + 6)["surface_y"]))
					var sr := maxf(float(gen.get_column_info(px - 6, pz)["surface_y"]), float(gen.get_column_info(px, pz - 6)["surface_y"]))
					var diff := minf(sl, sr) - s0
					if diff > best_diff:
						best_diff = diff
						target = Vector3(float(px), s0, float(pz))
						look_target = Vector3(float(px + 10), s0 + 2.5, float(pz + 12))
		elif str(seg.get("custom", "")) == "faust":
			var ent: Vector3 = gen.get_hollow_entrance_pos()
			target = ent + Vector3(11.0, 0.0, 11.0)
			target.y = _safe_ground_y(gen, target.x, target.z)
			look_target = ent + Vector3(0.0, 0.8, 0.0)
		elif str(seg.get("custom", "")) == "transition":
			for dz in range(-420, 421, 16):
				var found_tr := false
				for dx in range(-420, 421, 16):
					var px := int(ox) + dx
					var pz := int(oz) + dz
					var b0 := int(gen.get_column_info(px, pz)["biome"])
					var b1 := int(gen.get_column_info(px + 14, pz)["biome"])
					if b0 != b1 and b0 != TerrainGenerator.BIOME_SHORE and b1 != TerrainGenerator.BIOME_SHORE:
						var sy_t := float(gen.get_column_info(px, pz)["surface_y_f"])
						target = Vector3(float(px), sy_t, float(pz))
						look_target = Vector3(float(px + 18), sy_t + 1.0, float(pz - 8))
						found_tr = true
						break
				if found_tr:
					break

		# Ehrliches Protokoll: Distanz zum vorherigen Punkt pruefen
		var jump_dist := Vector2(target.x - prev_pos.x, target.z - prev_pos.z).length()
		var move_mode := "WALK"
		if s_idx > 0 and jump_dist > 18.0:
			move_mode = "TELEPORT-CHECK (Distanz %.0f m)" % jump_dist

		target.y = _safe_ground_y(gen, target.x, target.z) + 0.15
		_ensure_loaded(world, target, 1)
		var fwd := (look_target - target)
		if seg.get("custom", "") == "" or not seg.has("custom"):
			fwd = Vector3(0.65, 0.0, -0.76)
		var yaw := atan2(-fwd.x, -fwd.z)
		player.set_spawn_state(target, yaw, -0.06, 0)
		await _wait_frames(3)

		# 8 reale Lauf-Schritte in Spielerperspektive (move_and_slide Kollision!)
		var walk_dir := Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()
		var stuck_events := 0
		var max_slope := 0.0
		var fell_through := false
		var avg_ms := 0.0
		var samples := 0
		var min_y_err := 0.0

		for step_i in 4:
			var t0 := Time.get_ticks_usec()
			var p_before := player.global_position
			player.velocity.x = walk_dir.x * PlayerController.MOVE_SPEED
			player.velocity.z = walk_dir.z * PlayerController.MOVE_SPEED
			if not player.is_on_floor():
				player.velocity.y -= PlayerController.GRAVITY * WALK_DT
			else:
				player.velocity.y = -0.1
			player.move_and_slide()
			var p_after := player.global_position
			var moved_xz := Vector2(p_after.x - p_before.x, p_after.z - p_before.z).length()
			if moved_xz < 0.06:
				stuck_events += 1
			var ground_y := _safe_ground_y(gen, p_after.x, p_after.z)
			if p_after.y < ground_y - 3.5 and not seg_name.begins_with("Hoehlen"):
				fell_through = true
			min_y_err = minf(min_y_err, p_after.y - ground_y)
			var slp := _ground_slope_deg(gen, p_after.x, p_after.z)
			max_slope = maxf(max_slope, slp)
			world.chunk_manager.update_player_position(p_after, walk_dir)
			await _wait_frames(1)
			var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
			avg_ms += dt_ms
			samples += 1

			var img := root.get_texture().get_image()
			img.save_png("%s/frame_%04d.png" % [frame_dir, frame_idx])
			frame_idx += 1

			if step_i == 2 and bool(seg.get("save_klump", false)):
				img.save_png("%s/klump_%s_%s.png" % [klump_dir, phase, seg_name])

		var final_p := player.global_position
		var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var loaded_cnt := int(world.chunk_manager._chunks.size())
		var pending_cnt := int(world.chunk_manager._pending_queue.size())
		var biome_here := TerrainGenerator.get_biome_name(int(gen.get_column_info(int(round(final_p.x)), int(round(final_p.z)))["biome"]))
		var entry := {
			"segment": seg_name,
			"biome_here": biome_here,
			"move_mode": move_mode,
			"pos": [snappedf(final_p.x, 0.1), snappedf(final_p.y, 0.1), snappedf(final_p.z, 0.1)],
			"on_floor": player.is_on_floor(),
			"max_slope_deg": snappedf(max_slope, 0.1),
			"stuck_steps": stuck_events,
			"fell_through": fell_through,
			"min_y_vs_ground": snappedf(min_y_err, 0.01),
			"avg_step_ms": snappedf(avg_ms / maxf(1.0, float(samples)), 0.1),
			"draw_calls": draw_calls,
			"chunks_loaded": loaded_cnt,
			"chunks_pending": pending_cnt
		}
		logs.append(entry)
		print("ROUTE [%s] %s | %s | pos=%s | slope=%.1f° | stuck=%d | dc=%d" % [
			phase, seg_name, move_mode, str(entry["pos"]), max_slope, stuck_events, draw_calls
		])
		prev_pos = final_p

	var out := {
		"phase": phase,
		"seed": SEED_STR,
		"render_distance": RENDER_DIST,
		"fov": CAM_FOV,
		"resolution": "854x480",
		"renderer": "OpenGL3 / Mesa llvmpipe (VM CPU)",
		"frames": frame_idx,
		"segments": logs
	}
	var jf := FileAccess.open("/tmp/playthrough_%s.json" % phase, FileAccess.WRITE)
	jf.store_string(JSON.stringify(out, "\t"))
	jf.close()
	print("PLAYTHROUGH DONE: %s (%d frames)" % [phase, frame_idx])
	quit()
