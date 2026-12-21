extends SceneTree

## Echte 1280x720 Live-Screenshots fuer Umbrakar: Hollow v0.9.0 (Phase 3.10):
## 01_Neues-Hauptmenue — Dunkel-nordisches Hauptmenue mit Sidebar, Karte, Feuer & Funken
## 02_Futuro-Netz      — Futuro-Sektor mit organischem Voronoi-Bodennetz (ohne Raster, keine Linien auf Pflanzen/Steinen)

const SEED_STR := "482917305"
const OUT_DIR := "/tmp/umbrakar_grafik_v09"
const TEST_BASE := "user://test_capture_v09"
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
	await _wait_frames(10)


func _find_futuro_core(gen: TerrainGenerator, max_radius: int = 1800) -> Vector3:
	var step := 16
	var best_pos := Vector3.ZERO
	var best_score := -1
	for r in range(64, max_radius + 1, step):
		var steps := maxi(1, int(floor(float(r * 2) / float(step))))
		for i in range(steps + 1):
			var off := -r + i * step
			for p in [Vector2i(off, -r), Vector2i(off, r), Vector2i(-r, off), Vector2i(r, off)]:
				var info := gen.get_column_info(p.x, p.y)
				if int(info["biome"]) != TerrainGenerator.BIOME_FUTURO:
					continue
				var sy := int(info["surface_y"])
				if sy < TerrainGenerator.SEA_LEVEL + 3:
					continue
				var score := 0
				for dz in [-16, 0, 16]:
					for dx in [-16, 0, 16]:
						if int(gen.get_column_info(p.x + dx, p.y + dz)["biome"]) == TerrainGenerator.BIOME_FUTURO:
							score += 1
				if score > best_score:
					best_score = score
					best_pos = Vector3(float(p.x) + 0.5, float(sy), float(p.y) + 0.5)
					if best_score >= 8:
						return best_pos
	var fb := gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_FUTURO, max_radius)
	if bool(fb.get("found", false)):
		return fb["pos"]
	return Vector3(0.0, 72.0, 0.0)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)

	# 01) Live-Render Neues Hauptmenue
	var ws := root.get_node_or_null("WorldStore")
	var orig_path: String = ws.storage_path if ws != null else ""
	if ws != null:
		ws.storage_path = "user://test_capture_v09_worlds.json"
		ws.load_worlds()
	var menu_packed := load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	var menu := menu_packed.instantiate()
	root.add_child(menu)
	await _wait_frames(28)
	var menu_img := root.get_texture().get_image()
	if menu_img != null and not menu_img.is_empty():
		var m_path := OUT_DIR.path_join("Umbrakar_Grafik_Ist_v09_01_Neues-Hauptmenue.png")
		menu_img.save_png(m_path)
		print("Saved screenshot: " + m_path)
	menu.queue_free()
	await _wait_frames(4)
	if ws != null:
		ws.storage_path = orig_path
		ws.load_worlds()

	# 02) Live-Render Futuro-Sektor mit organischem Voronoi-Bodennetz
	var gen := TerrainGenerator.new(SEED_STR)
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world({"id": "v09-futuro", "name": "Hollow - Futuro v0.9.0", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, RENDER_RADIUS)
	world.player.set_physics_process(false)
	world.tide_cycle.paused = true
	world.tide_cycle.set_tide_phase(0.0)
	world.debug_overlay.visible = false
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()

	var fu_pos := _find_futuro_core(gen)
	var fu_cam := Vector3(fu_pos.x + 8.0, fu_pos.y + 6.8, fu_pos.z + 13.0)
	var fu_cam_sy := float(gen.get_column_info(int(floor(fu_cam.x)), int(floor(fu_cam.z)))["surface_y"])
	fu_cam.y = maxf(fu_cam.y, fu_cam_sy + 4.8)
	var fu_tgt := Vector3(fu_pos.x, fu_pos.y + 1.4, fu_pos.z - 3.5)
	var fu_ang := _look_angles(fu_cam, fu_tgt)
	world.weather_system.apply_weather("Leicht bewölkt")
	world.day_night.set_time_state(15.2 / 24.0, 1)
	world.player.set_fly_mode(true)
	world.player.set_spawn_state(fu_cam, float(fu_ang["yaw"]), float(fu_ang["pitch"]), 0)
	world.chunk_manager.update_player_position(fu_cam, (fu_tgt - fu_cam).normalized())
	await _wait_stream(world.chunk_manager, 260)
	world._update_distant_ocean()
	world._update_underwater_mood()
	world._refresh_hud_meta()
	await _wait_frames(8)
	var fu_img := root.get_texture().get_image()
	if fu_img != null and not fu_img.is_empty():
		var f_path := OUT_DIR.path_join("Umbrakar_Grafik_Ist_v09_02_Futuro-Netz.png")
		fu_img.save_png(f_path)
		var fps := Performance.get_monitor(Performance.TIME_FPS)
		var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		print("[METRIC] v09 | Futuro-Netz | FPS=%.1f | DrawCalls=%d | Chunks=%d" % [fps, dc, world.chunk_manager.get_loaded_chunk_count()])
		print("Saved screenshot: " + f_path)

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	quit(0)
