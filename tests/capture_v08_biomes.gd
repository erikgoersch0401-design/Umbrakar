extends SceneTree

## Echte In-Game-Screenshots der 4 exklusiven v0.8.0-Biome (1280x720):
## 01_Glimmer-Hain   — leuchtende Glaspflanzen, Glas-Lotus, tuerkiser Boden, Kristallsteine
## 02_Futuro-Sektor  — dunkle Monolithen, Graphit-Boden, Cyan-Leitlinien, Metall-Gesteine
## 03_Kristallstrand — heller VIP-Quarzsand, Strand-Kristalle, Aquamarin-Steine, Ozean
## 04_Ascheforst     — verkohlte Baeume, Ascheboden, Aschehaufen, Glutrisse, Aschenregen

const SEED_STR := "482917305"
const OUT_DIR := "/tmp/umbrakar_grafik_v08"
const TEST_BASE := "user://test_capture_v08_biomes"
const RENDER_RADIUS := 6


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _look_angles(from_pos: Vector3, to_pos: Vector3) -> Dictionary:
	var dir := (to_pos - from_pos).normalized()
	var yaw := atan2(-dir.x, -dir.z)
	var pitch := asin(clampf(dir.y, -0.95, 0.95))
	return {"yaw": yaw, "pitch": pitch}


func _wait_stream(cm: ChunkManager, max_frames: int) -> void:
	for i in max_frames:
		await process_frame
		if i > 24 and cm.get_pending_count() == 0:
			break
	await _wait_frames(8)


func _save(name: String, cm: ChunkManager) -> void:
	await _wait_frames(6)
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		var path := OUT_DIR.path_join("Umbrakar_Grafik_Ist_v08_%s.png" % name)
		img.save_png(path)
		var fps := Performance.get_monitor(Performance.TIME_FPS)
		var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		print("[METRIC] v08_biome | %s | FPS=%.1f | DrawCalls=%d | Prims=%d | Chunks=%d" % [name, fps, dc, prims, cm.get_loaded_chunk_count()])
		print("Saved screenshot: " + path)


func _find_biome_core(gen: TerrainGenerator, target_biome: int, max_radius: int = 1800) -> Vector3:
	var step := 16
	var best_pos := Vector3.ZERO
	var best_score := -1
	for r in range(64, max_radius + 1, step):
		var steps := maxi(1, int(floor(float(r * 2) / float(step))))
		for i in range(steps + 1):
			var off := -r + i * step
			var pts := [
				Vector2i(off, -r), Vector2i(off, r),
				Vector2i(-r, off), Vector2i(r, off)
			]
			for p in pts:
				var info := gen.get_column_info(p.x, p.y)
				if int(info["biome"]) != target_biome:
					continue
				var sy := int(info["surface_y"])
				if target_biome != TerrainGenerator.BIOME_CRYSTAL_SHORE and sy < TerrainGenerator.SEA_LEVEL + 3:
					continue
				var score := 0
				for dz in [-16, 0, 16]:
					for dx in [-16, 0, 16]:
						if int(gen.get_column_info(p.x + dx, p.y + dz)["biome"]) == target_biome:
							score += 1
				if score > best_score:
					best_score = score
					best_pos = Vector3(float(p.x) + 0.5, float(sy), float(p.y) + 0.5)
					if best_score >= 8:
						return best_pos
	if best_score > 0:
		return best_pos
	var fb := gen.find_nearest_biome(0.0, 0.0, target_biome, max_radius)
	if bool(fb.get("found", false)):
		return fb["pos"]
	return Vector3(0.0, 72.0, 0.0)


func _find_crystal_shore_view(gen: TerrainGenerator) -> Dictionary:
	for r in range(64, 1800, 16):
		var steps := maxi(1, int(floor(float(r * 2) / 16.0)))
		for i in range(steps + 1):
			var off := -r + i * 16
			for p in [Vector2i(off, -r), Vector2i(off, r), Vector2i(-r, off), Vector2i(r, off)]:
				var info := gen.get_column_info(p.x, p.y)
				if int(info["biome"]) != TerrainGenerator.BIOME_CRYSTAL_SHORE:
					continue
				var sy := int(info["surface_y"])
				if sy < TerrainGenerator.SEA_LEVEL or sy > TerrainGenerator.SEA_LEVEL + 2:
					continue
				for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var wy_water := int(gen.get_column_info(p.x + dir.x * 18, p.y + dir.y * 18)["surface_y"])
					if wy_water <= TerrainGenerator.SEA_LEVEL - 2:
						return {"wx": p.x, "wz": p.y, "sy": sy, "dir": dir}
	var fb := gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_CRYSTAL_SHORE, 1800)
	var fp: Vector3 = fb.get("pos", Vector3(0.0, 65.0, 0.0))
	return {"wx": int(fp.x), "wz": int(fp.z), "sy": int(fp.y), "dir": Vector2i(1, 0)}


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	var gen := TerrainGenerator.new(SEED_STR)

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world({"id": "v08-biomes", "name": "Hollow - Biome v0.8.0", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, RENDER_RADIUS)
	world.player.set_physics_process(false)
	world.tide_cycle.paused = true
	world.tide_cycle.set_tide_phase(0.0)
	world.debug_overlay.visible = false

	# 01) Glimmer-Hain
	var gl_pos := _find_biome_core(gen, TerrainGenerator.BIOME_GLIMMER)
	var gl_cam := Vector3(gl_pos.x, gl_pos.y + 6.0, gl_pos.z + 15.0)
	var gl_cam_sy := float(gen.get_column_info(int(floor(gl_cam.x)), int(floor(gl_cam.z)))["surface_y"])
	gl_cam.y = maxf(gl_cam.y, gl_cam_sy + 4.0)
	var gl_tgt := Vector3(gl_pos.x, gl_pos.y + 2.0, gl_pos.z - 6.0)
	var gl_ang := _look_angles(gl_cam, gl_tgt)
	world.weather_system.apply_weather("Klar")
	world.day_night.set_time_state(15.6 / 24.0, 1)
	world.player.set_fly_mode(true)
	world.player.set_spawn_state(gl_cam, float(gl_ang["yaw"]), float(gl_ang["pitch"]), 0)
	world.chunk_manager.update_player_position(gl_cam)
	await _wait_stream(world.chunk_manager, 260)
	world._update_distant_ocean()
	world._update_underwater_mood()
	world._refresh_hud_meta()
	print("[BIOME] Glimmer-Hain pos=%s" % str(gl_pos))
	await _save("01_Glimmer-Hain", world.chunk_manager)

	# 02) Futuro-Sektor
	var fu_pos := _find_biome_core(gen, TerrainGenerator.BIOME_FUTURO)
	var fu_cam := Vector3(fu_pos.x + 8.0, fu_pos.y + 5.5, fu_pos.z + 13.0)
	var fu_cam_sy := float(gen.get_column_info(int(floor(fu_cam.x)), int(floor(fu_cam.z)))["surface_y"])
	fu_cam.y = maxf(fu_cam.y, fu_cam_sy + 4.0)
	var fu_tgt := Vector3(fu_pos.x, fu_pos.y + 2.8, fu_pos.z - 4.0)
	var fu_ang := _look_angles(fu_cam, fu_tgt)
	world.weather_system.apply_weather("Leicht bewölkt")
	world.day_night.set_time_state(15.2 / 24.0, 1)
	world.player.set_spawn_state(fu_cam, float(fu_ang["yaw"]), float(fu_ang["pitch"]), 0)
	world.chunk_manager.update_player_position(fu_cam)
	await _wait_stream(world.chunk_manager, 260)
	world._update_distant_ocean()
	world._update_underwater_mood()
	world._refresh_hud_meta()
	print("[BIOME] Futuro-Sektor pos=%s" % str(fu_pos))
	await _save("02_Futuro-Sektor", world.chunk_manager)

	# 03) Kristallstrand
	var cs := _find_crystal_shore_view(gen)
	var sx: int = int(cs["wx"])
	var sz: int = int(cs["wz"])
	var ssy: int = int(cs["sy"])
	var sdir: Vector2i = cs["dir"]
	var cs_cam := Vector3(float(sx - sdir.x * 10) + 0.5, float(ssy) + 6.5, float(sz - sdir.y * 10) + 0.5)
	var cs_sy_cam := float(gen.get_column_info(int(floor(cs_cam.x)), int(floor(cs_cam.z)))["surface_y"])
	cs_cam.y = maxf(cs_cam.y, cs_sy_cam + 4.2)
	var cs_tgt := Vector3(float(sx + sdir.x * 14) + 0.5, float(TerrainGenerator.SEA_LEVEL) + 1.2, float(sz + sdir.y * 14) + 0.5)
	var cs_ang := _look_angles(cs_cam, cs_tgt)
	world.weather_system.apply_weather("Klar")
	world.day_night.set_time_state(11.0 / 24.0, 1)
	world.player.set_spawn_state(cs_cam, float(cs_ang["yaw"]), float(cs_ang["pitch"]), 0)
	world.chunk_manager.update_player_position(cs_cam)
	await _wait_stream(world.chunk_manager, 260)
	world._update_distant_ocean()
	world._update_underwater_mood()
	world._refresh_hud_meta()
	print("[BIOME] Kristallstrand pos=(%d,%d,%d)" % [sx, ssy, sz])
	await _save("03_Kristallstrand", world.chunk_manager)

	# 04) Ascheforst mit Aschenregen
	var as_pos := _find_biome_core(gen, TerrainGenerator.BIOME_ASH_FOREST)
	var as_cam := Vector3(as_pos.x, as_pos.y + 6.5, as_pos.z + 18.0)
	var as_cam_sy := float(gen.get_column_info(int(floor(as_cam.x)), int(floor(as_cam.z)))["surface_y"])
	as_cam.y = maxf(as_cam.y, as_cam_sy + 4.5)
	var as_tgt := Vector3(as_pos.x, as_pos.y + 2.5, as_pos.z - 6.0)
	var as_ang := _look_angles(as_cam, as_tgt)
	world.weather_system.apply_weather("Aschenregen")
	world.day_night.set_time_state(13.2 / 24.0, 1)
	world.player.set_spawn_state(as_cam, float(as_ang["yaw"]), float(as_ang["pitch"]), 0)
	world.chunk_manager.update_player_position(as_cam)
	await _wait_stream(world.chunk_manager, 260)
	# Extra Frames damit Aschenregen-Partikel sichtbar fallen
	await _wait_frames(22)
	world._update_distant_ocean()
	world._update_underwater_mood()
	world._refresh_hud_meta()
	print("[BIOME] Ascheforst pos=%s weather=%s" % [str(as_pos), world.weather_system.current_weather])
	await _save("04_Ascheforst", world.chunk_manager)

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	quit(0)
