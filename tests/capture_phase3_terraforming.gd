extends SceneTree

## Deterministisches Aufnahme-Skript fuer alle 20 Gelaende (Vorher & Nachher exakt identische Kamera).
## Aufruf:
##   xvfb-run -a godot4 --rendering-driver opengl3 --path . --script res://tests/capture_phase3_terraforming.gd -- --mode=vorher
##   xvfb-run -a godot4 --rendering-driver opengl3 --path . --script res://tests/capture_phase3_terraforming.gd -- --mode=nachher
##   xvfb-run -a godot4 --rendering-driver opengl3 --path . --script res://tests/capture_phase3_terraforming.gd -- --mode=brush

const SEED_STR := "482917305"
const TEST_BASE := "user://test_cap_terra"
const SITES_JSON := "/tmp/terraforming_sites.json"


func _init() -> void:
	call_deferred("_run")


func _parse_mode() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			return a.trim_prefix("--mode=")
	return "nachher"


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _ensure_loaded_around(world: Node, pos: Vector3, radius: int = 1) -> void:
	var cm = world.chunk_manager
	cm.update_player_position(pos)
	var cc: Vector2i = cm.world_to_chunk(pos)
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var c := Vector2i(cc.x + dx, cc.y + dz)
			if not cm._chunks.has(c):
				var res: Dictionary = cm._generate_and_mesh_chunk(c, false)
				cm._commit_chunk_result(res)


func _find_site_for_name(gen: TerrainGenerator, spawn: Vector3, name: String) -> Dictionary:
	var ox: float = spawn.x
	var oz: float = spawn.z
	var eye := Vector3.ZERO
	var target := Vector3.ZERO

	match name:
		"Naturstrand_und_Ufer":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_SHORE, 1400)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(12.0, 4.5, 14.0)
			target = p + Vector3(-8.0, -0.5, -8.0)
		"Wiesen":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_PLAINS, 1200)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(0.0, 5.2, 16.0)
			target = p + Vector3(0.0, 1.0, -10.0)
		"Hochland":
			var best: Vector3 = spawn
			var found_hl := false
			for dz in range(-280, 281, 20):
				for dx in range(-280, 281, 20):
					var inf: Dictionary = gen.get_column_info(int(ox) + dx, int(oz) + dz)
					var sy := float(inf["surface_y"])
					if sy >= 78.0 and sy <= 92.0 and int(inf["biome"]) != TerrainGenerator.BIOME_SAND_MOUNTAIN:
						best = Vector3(ox + dx, sy, oz + dz)
						found_hl = true
						break
				if found_hl:
					break
			eye = best + Vector3(10.0, 6.5, 18.0)
			target = best + Vector3(-6.0, 0.5, -14.0)
		"Waldboden_Fichtenwald":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_FOREST, 1200)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(6.0, 3.2, 12.0)
			target = p + Vector3(-4.0, 1.2, -10.0)
		"Waldboden_Buchenwald":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_BEECH_FOREST, 1400)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(6.0, 3.4, 12.0)
			target = p + Vector3(-4.0, 1.4, -10.0)
		"Gebirge":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_MOUNTAIN, 1600)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(26.0, 14.0, 28.0)
			target = p + Vector3(-10.0, 6.0, -10.0)
		"Gigant-Berg":
			var near_g: Dictionary = gen.gigant_mountain.find_nearest(ChunkManager.world_to_chunk(spawn), 3)
			var gpos: Vector3 = spawn
			if not near_g.is_empty():
				var gwx := float(near_g.get("center_wx", 0.0))
				var gwz := float(near_g.get("center_wz", 0.0))
				var gsy := float(gen.get_column_info(int(round(gwx)), int(round(gwz)))["surface_y"])
				gpos = Vector3(gwx, gsy, gwz)
			eye = gpos + Vector3(72.0, 22.0, 78.0)
			target = gpos + Vector3(0.0, -18.0, 0.0)
		"Glimmer-Hain":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_GLIMMER, 1800)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(12.0, 5.5, 16.0)
			target = p + Vector3(-4.0, 2.0, -10.0)
		"Futuro-Sektor":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_FUTURO, 1800)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(14.0, 6.0, 18.0)
			target = p + Vector3(-4.0, 1.5, -10.0)
		"Kristallstrand":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_CRYSTAL_SHORE, 1800)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(12.0, 4.8, 14.0)
			target = p + Vector3(-6.0, -0.4, -6.0)
		"Ascheforst":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_ASH_FOREST, 1800)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(12.0, 5.2, 16.0)
			target = p + Vector3(-6.0, 2.0, -10.0)
		"Sandgebirge":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_SAND_MOUNTAIN, 1800)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(22.0, 11.0, 24.0)
			target = p + Vector3(-10.0, 2.0, -10.0)
		"Zwergenwald":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_DWARF_FOREST, 1800)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(10.0, 4.8, 14.0)
			target = p + Vector3(-4.0, 1.2, -10.0)
		"Flussufer_und_Flussbett":
			var best := Vector3(ox, float(TerrainGenerator.SEA_LEVEL), oz)
			for r_step in range(16, 400, 12):
				var found := false
				for i in 16:
					var ang := float(i) * (TAU / 16.0)
					var px := int(ox + cos(ang) * r_step)
					var pz := int(oz + sin(ang) * r_step)
					var s0 := float(gen.get_column_info(px, pz)["surface_y"])
					var s1 := float(gen.get_column_info(px + 8, pz)["surface_y"])
					var s2 := float(gen.get_column_info(px - 8, pz)["surface_y"])
					if s0 < float(TerrainGenerator.SEA_LEVEL - 1) and s1 > float(TerrainGenerator.SEA_LEVEL + 2) and s2 > float(TerrainGenerator.SEA_LEVEL + 2):
						best = Vector3(float(px), float(TerrainGenerator.SEA_LEVEL), float(pz))
						found = true
						break
				if found:
					break
			eye = best + Vector3(10.0, 6.5, 16.0)
			target = best + Vector3(-2.0, -0.8, -6.0)
		"Seeufer":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_SHORE, 1400)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(-14.0, 5.2, 12.0)
			target = p + Vector3(8.0, -0.2, -8.0)
		"Kuestenlinie_Wasserlinie":
			var r: Dictionary = gen.find_nearest_biome(ox, oz, TerrainGenerator.BIOME_SHORE, 1400)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(18.0, 9.0, 18.0)
			target = p + Vector3(-6.0, -0.5, -10.0)
		"Schlucht":
			var best: Vector3 = spawn
			var best_diff := 0.0
			for dz in range(-320, 321, 16):
				for dx in range(-320, 321, 16):
					var px := int(ox) + dx
					var pz := int(oz) + dz
					var s0 := float(gen.get_column_info(px, pz)["surface_y"])
					var sl := maxf(float(gen.get_column_info(px + 6, pz)["surface_y"]), float(gen.get_column_info(px, pz + 6)["surface_y"]))
					var sr := maxf(float(gen.get_column_info(px - 6, pz)["surface_y"]), float(gen.get_column_info(px, pz - 6)["surface_y"]))
					var diff := minf(sl, sr) - s0
					if diff > best_diff:
						best_diff = diff
						best = Vector3(float(px), s0, float(pz))
			eye = best + Vector3(12.0, 12.0, 16.0)
			target = best + Vector3(-4.0, 1.0, -8.0)
		"Hoehleneingang_Faust":
			var ent: Vector3 = gen.get_hollow_entrance_pos()
			eye = ent + Vector3(10.0, 7.5, 13.0)
			target = ent + Vector3(-1.0, -2.5, -1.0)
		"Hoehleneingang_Orvex":
			var r: Dictionary = gen.find_orvex_cavern(ox, oz, 1000)
			var p: Vector3 = r["pos"]
			eye = p + Vector3(7.0, 3.8, 9.0)
			target = p + Vector3(-4.0, 0.5, -6.0)
		"Biom-Uebergang":
			var best: Vector3 = spawn
			var found := false
			for dz in range(-480, 481, 12):
				for dx in range(-480, 481, 12):
					var px := int(ox) + dx
					var pz := int(oz) + dz
					var b0 := int(gen.get_column_info(px, pz)["biome"])
					var b1 := int(gen.get_column_info(px + 12, pz)["biome"])
					if b0 != b1 and b0 != TerrainGenerator.BIOME_SHORE and b1 != TerrainGenerator.BIOME_SHORE:
						var sy := float(gen.get_column_info(px, pz)["surface_y"])
						best = Vector3(float(px), sy, float(pz))
						found = true
						break
				if found:
					break
			eye = best + Vector3(14.0, 11.0, 18.0)
			target = best + Vector3(4.0, 0.5, -4.0)

	return {
		"eye": [eye.x, eye.y, eye.z],
		"target": [target.x, target.y, target.z]
	}


func _capture(path: String) -> void:
	await _wait_frames(3)
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SAVED: ", path)


func _run() -> void:
	var mode := _parse_mode()
	root.size = Vector2i(1280, 720)
	HollowFoliage.clear_cache()
	HollowRocks.clear_cache()

	var packed := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := packed.instantiate()
	world.set("_initialized", true)
	root.add_child(world)
	current_scene = world
	await process_frame

	world.load_world({"id": "cap-terra-" + mode, "name": "Terraforming Vergleich", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 8)
	world._finish_world_preload()
	world.player.mouse_captured_enabled = false
	world.player.visible = false
	world.day_night.set_time_state(11.25 / 24.0, 1)
	world.weather_system.apply_weather("Klar", true)

	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.1
	cam.far = 750.0
	world.add_child(cam)
	cam.current = true

	var spawn: Vector3 = world.player.global_position
	var gen: TerrainGenerator = world.chunk_manager.generator

	if mode == "brush":
		var border_x := float(int(floor(spawn.x / 16.0)) * 16 + 16)
		var border_z := float(int(round(spawn.z)))
		var sy0 := float(gen.get_column_info(int(border_x), int(border_z))["surface_y_f"])
		var brush_pos := Vector3(border_x, sy0, border_z)
		_ensure_loaded_around(world, brush_pos, 2)
		var eye := brush_pos + Vector3(14.0, 9.5, 16.0)
		var eye_sy := float(gen.get_column_info(int(round(eye.x)), int(round(eye.z)))["surface_y_f"])
		eye.y = maxf(eye.y, eye_sy + 3.5)
		var tgt := brush_pos + Vector3(0.0, 0.5, 0.0)
		cam.global_position = eye
		cam.look_at(tgt, Vector3.UP)
		if world.chunk_manager.has_method("apply_terraform_brush"):
			world.chunk_manager.apply_terraform_brush(brush_pos + Vector3(-2.5, 0.0, -0.5), "raise", 5.5, 4.2)
			world.chunk_manager.apply_terraform_brush(brush_pos + Vector3(4.5, 0.0, 2.5), "lower", 4.5, 3.2)
			world.chunk_manager.apply_terraform_brush(brush_pos + Vector3(0.5, 0.0, 0.5), "smooth", 5.2, 0.85)
		await _wait_frames(5)
		await _capture(ProjectSettings.globalize_path("res://docs/gelaende-referenzen/ist/Umbrakar_Live_Terraforming-Pinsel_21-12-2026.png"))
		quit()
		return

	var names := [
		"Naturstrand_und_Ufer", "Wiesen", "Hochland", "Waldboden_Fichtenwald",
		"Waldboden_Buchenwald", "Gebirge", "Gigant-Berg", "Glimmer-Hain",
		"Futuro-Sektor", "Kristallstrand", "Ascheforst", "Sandgebirge",
		"Zwergenwald", "Flussufer_und_Flussbett", "Seeufer",
		"Kuestenlinie_Wasserlinie", "Schlucht", "Hoehleneingang_Faust",
		"Hoehleneingang_Orvex", "Biom-Uebergang"
	]

	var sites: Dictionary = {}
	for nm in names:
		sites[nm] = _find_site_for_name(gen, spawn, nm)
	var f_s := FileAccess.open(SITES_JSON, FileAccess.WRITE)
	f_s.store_string(JSON.stringify(sites, "\t"))
	f_s.close()

	var out_dir := "/tmp/terraforming_vorher" if mode == "vorher" else ProjectSettings.globalize_path("res://docs/gelaende-referenzen/ist")
	var prefix := "Umbrakar_Vorher_Gelaende_" if mode == "vorher" else "Umbrakar_Ist_Gelaende_"
	var suffix := ".png" if mode == "vorher" else "_21-12-2026.png"

	var skip_existing := "--skip-existing" in OS.get_cmdline_user_args()
	var only_filter: Array[String] = []
	for ua in OS.get_cmdline_user_args():
		if ua.begins_with("--only="):
			for part in ua.trim_prefix("--only=").split(",", false):
				only_filter.append(part.strip_edges())
	for nm in names:
		if not only_filter.is_empty() and not (nm in only_filter):
			continue
		var out_path := out_dir.path_join(prefix + nm + suffix)
		if skip_existing and FileAccess.file_exists(out_path):
			print("SKIP: ", out_path)
			continue
		var s: Dictionary = sites[nm]
		var e_arr: Array = s["eye"]
		var t_arr: Array = s["target"]
		var eye := Vector3(float(e_arr[0]), float(e_arr[1]), float(e_arr[2]))
		var tgt := Vector3(float(t_arr[0]), float(t_arr[1]), float(t_arr[2]))
		var temp_light: OmniLight3D = null
		if nm == "Flussufer_und_Flussbett":
			var r_sy := float(gen.get_column_info(int(round(tgt.x + 14.0)), int(round(tgt.z + 14.0))).get("surface_y_f", float(TerrainGenerator.SEA_LEVEL)))
			eye = Vector3(tgt.x + 14.0, maxf(r_sy, float(TerrainGenerator.SEA_LEVEL) + 2.0) + 3.4, tgt.z + 14.0)
			tgt = Vector3(tgt.x - 10.0, float(TerrainGenerator.SEA_LEVEL) - 0.1, tgt.z - 10.0)
		elif nm == "Hoehleneingang_Faust":
			var ent: Vector3 = gen.get_hollow_entrance_pos()
			var fx_sy := float(gen.get_column_info(int(round(ent.x + 11.0)), int(round(ent.z + 2.0))).get("surface_y_f", ent.y))
			eye = Vector3(ent.x + 11.0, fx_sy + 1.95, ent.z + 2.0)
			tgt = Vector3(ent.x - 3.0, ent.y - 1.5, ent.z - 1.0)
		elif nm == "Hoehleneingang_Orvex":
			eye = Vector3(tgt.x + 2.5, tgt.y + 1.6, tgt.z + 3.0)
			tgt = Vector3(tgt.x - 10.0, tgt.y + 2.4, tgt.z - 10.0)
			temp_light = OmniLight3D.new()
			temp_light.position = eye + Vector3(-1.0, 2.0, -1.0)
			temp_light.light_color = Color(0.56, 0.80, 0.98)
			temp_light.light_energy = 5.5
			temp_light.omni_range = 42.0
			world.add_child(temp_light)
		elif nm == "Gigant-Berg":
			var near_g: Dictionary = gen.gigant_mountain.find_nearest(ChunkManager.world_to_chunk(spawn), 3)
			var gpos: Vector3 = tgt
			if not near_g.is_empty():
				var gwx := float(near_g.get("center_wx", tgt.x))
				var gwz := float(near_g.get("center_wz", tgt.z))
				var gsy := float(gen.get_column_info(int(round(gwx)), int(round(gwz)))["surface_y_f"])
				gpos = Vector3(gwx, gsy, gwz)
			eye = Vector3(gpos.x + 96.0, 0.0, gpos.z + 102.0)
			var g_eye_sy := float(gen.get_column_info(int(round(eye.x)), int(round(eye.z))).get("surface_y_f", 68.0))
			eye.y = maxf(g_eye_sy, float(TerrainGenerator.SEA_LEVEL) + 2.0) + 3.2
			tgt = Vector3(gpos.x, gpos.y - 42.0, gpos.z)
			_ensure_loaded_around(world, gpos, 4)
			_ensure_loaded_around(world, gpos.lerp(eye, 0.5), 3)
		elif nm == "Hochland":
			eye = Vector3(tgt.x + 16.0, 0.0, tgt.z + 24.0)
			var eye_sy := float(gen.get_column_info(int(round(eye.x)), int(round(eye.z))).get("surface_y_f", 78.0))
			var tgt_sy := float(gen.get_column_info(int(round(tgt.x)), int(round(tgt.z))).get("surface_y_f", 78.0))
			eye.y = maxf(eye_sy + 4.2, tgt_sy + 3.2)
			tgt.y = maxf(tgt_sy, float(TerrainGenerator.SEA_LEVEL) + 1.0) + 1.5
		elif nm == "Futuro-Sektor":
			eye = Vector3(tgt.x + 18.0, 0.0, tgt.z + 22.0)
			var eye_sy := float(gen.get_column_info(int(round(eye.x)), int(round(eye.z))).get("surface_y_f", 66.0))
			var tgt_sy := float(gen.get_column_info(int(round(tgt.x)), int(round(tgt.z))).get("surface_y_f", 66.0))
			eye.y = maxf(eye_sy + 4.4, tgt_sy + 3.0)
			tgt.y = maxf(tgt_sy, float(TerrainGenerator.SEA_LEVEL) + 0.5) + 1.4
		elif nm == "Zwergenwald":
			eye = Vector3(tgt.x + 8.0, 0.0, tgt.z + 11.0)
			var eye_sy := float(gen.get_column_info(int(round(eye.x)), int(round(eye.z))).get("surface_y_f", 66.0))
			var tgt_sy := float(gen.get_column_info(int(round(tgt.x)), int(round(tgt.z))).get("surface_y_f", 66.0))
			eye.y = maxf(eye_sy, float(TerrainGenerator.SEA_LEVEL) + 0.5) + 1.65
			tgt.y = maxf(tgt_sy, float(TerrainGenerator.SEA_LEVEL) + 0.5) + 0.65
		elif nm == "Schlucht":
			eye = Vector3(tgt.x + 2.0, 0.0, tgt.z + 20.0)
			var eye_sy := float(gen.get_column_info(int(round(eye.x)), int(round(eye.z))).get("surface_y_f", 64.0))
			var tgt_sy := float(gen.get_column_info(int(round(tgt.x)), int(round(tgt.z))).get("surface_y_f", 64.0))
			eye.y = maxf(eye_sy + 5.8, tgt_sy + 6.5)
			tgt = Vector3(tgt.x - 2.0, maxf(tgt_sy, float(TerrainGenerator.SEA_LEVEL) + 0.5) + 1.8, tgt.z - 12.0)
		elif nm == "Biom-Uebergang":
			eye = Vector3(tgt.x + 16.0, 0.0, tgt.z + 24.0)
			var eye_sy := float(gen.get_column_info(int(round(eye.x)), int(round(eye.z))).get("surface_y_f", 66.0))
			var tgt_sy := float(gen.get_column_info(int(round(tgt.x)), int(round(tgt.z))).get("surface_y_f", 66.0))
			eye.y = maxf(eye_sy + 6.2, tgt_sy + 4.5)
			tgt = Vector3(tgt.x + 2.0, maxf(tgt_sy, float(TerrainGenerator.SEA_LEVEL) + 0.5) + 1.4, tgt.z - 6.0)
		elif nm == "Waldboden_Buchenwald" or nm == "Sandgebirge":
			var eye_sy := float(gen.get_column_info(int(round(eye.x)), int(round(eye.z))).get("surface_y_f", 64.0))
			var tgt_sy := float(gen.get_column_info(int(round(tgt.x)), int(round(tgt.z))).get("surface_y_f", 64.0))
			# Ausreichend Abstand ueber steilen Kanten/Grasbuescheln, trotzdem auf menschlicher Sichthoehe
			eye.y = maxf(eye_sy + 2.4, tgt_sy + 1.8)
			tgt.y = maxf(tgt_sy, float(TerrainGenerator.SEA_LEVEL) + 0.5) + 1.2
		else:
			var eye_sy := float(gen.get_column_info(int(round(eye.x)), int(round(eye.z))).get("surface_y_f", 64.0))
			var tgt_sy := float(gen.get_column_info(int(round(tgt.x)), int(round(tgt.z))).get("surface_y_f", 64.0))
			eye.y = maxf(eye_sy, float(TerrainGenerator.SEA_LEVEL) + 0.5) + 1.95
			tgt.y = maxf(tgt_sy, float(TerrainGenerator.SEA_LEVEL) + 0.2) + (4.5 if nm == "Gebirge" else 1.2)
		_ensure_loaded_around(world, tgt, 1)
		_ensure_loaded_around(world, eye, 1)
		world.player.global_position = eye + Vector3(0.0, 12.0, 0.0)
		cam.global_position = eye
		cam.look_at(tgt, Vector3.UP)
		await _capture(out_path)
		if temp_light != null:
			temp_light.queue_free()

	print("Finished capture mode: ", mode)
	quit()
