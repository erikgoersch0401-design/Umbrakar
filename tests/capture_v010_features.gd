extends SceneTree

## Echte 1280x720 Live-Screenshots fuer Umbrakar: Hollow v0.10.0 (Phase 3.11):
## 01_Spielfigur-3rdPerson — Geriggte 3D-Spielfigur in Third-Person (entspannte Pose, keine T-Pose)
## 02_Feuerhoehle          — Neue Feuerhöhle (Y=8..25) mit Basalt, Magma-Adern, Lava-Boden & warmem Licht
## 03_Einheitliche-Menues  — Pausenmenue im neuen dunkel-nordischen Petrol-/Gold-Stil
## 04_Gefaellter-Baum-Hang — Gefaellter Baum am Hang ohne Boden-Clipping (gelaendeabhaengiger Winkel)

const SEED_STR := "482917305"
const OUT_DIR := "/tmp/umbrakar_grafik_v010"
const TEST_BASE := "user://test_capture_v010"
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


func _save_shot(filename: String) -> void:
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		var path := OUT_DIR.path_join(filename)
		img.save_png(path)
		print("Saved screenshot: " + path)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)

	var gen := TerrainGenerator.new(SEED_STR)
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world({"id": "v010-capture", "name": "Hollow - Testwelt v0.10.0", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, RENDER_RADIUS)
	world.player.set_physics_process(false)
	world.tide_cycle.paused = true
	world.tide_cycle.set_tide_phase(0.0)
	world.debug_overlay.visible = false
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()

	# 01) Spielfigur in Third-Person im klaren Tageslicht (Blick ueber offene Landschaft)
	var sp_pos := gen.find_spawn_position()
	var sy_sp := float(gen.get_column_info(int(floor(sp_pos.x)), int(floor(sp_pos.z)))["surface_y"])
	sp_pos.y = sy_sp + 0.02
	world.weather_system.apply_weather("Klar")
	world.day_night.set_time_state(11.5 / 24.0, 1)
	world.player.set_fly_mode(false)
	world.player.set_third_person(true)
	world.player.set_spawn_state(sp_pos, -0.55, -0.14, 0)
	world.player._update_avatar_and_camera(0.016, Vector3.ZERO, true, false, false)
	world.chunk_manager.update_player_position(sp_pos, Vector3(0.5, 0.0, -0.85))
	await _wait_stream(world.chunk_manager, 260)
	world._update_distant_ocean()
	world._update_underwater_mood()
	world._refresh_hud_meta()
	await _wait_frames(8)
	_save_shot("Umbrakar_Grafik_Ist_v010_01_Spielfigur-3rdPerson.png")

	# Zusaetzlicher interner Front-3/4-Check fuer Rigging-/Deformations-Pruefung
	var check_cam := Camera3D.new()
	check_cam.fov = 46.0
	world.add_child(check_cam)
	var char_fwd: Vector3 = -world.player.global_transform.basis.z
	var char_right: Vector3 = world.player.global_transform.basis.x
	check_cam.global_position = sp_pos + char_fwd * 2.75 + char_right * 1.45 + Vector3(0.0, 1.32, 0.0)
	check_cam.look_at(sp_pos + Vector3(0.0, 0.96, 0.0), Vector3.UP)
	check_cam.current = true
	await _wait_frames(6)
	_save_shot("debug_char_front.png")
	world.player._camera.current = true
	check_cam.queue_free()

	# 03) Einheitliches Pausenmenue im dunkel-nordischen Stil (ueber der Tagwelt)
	world._open_pause()
	await _wait_frames(6)
	_save_shot("Umbrakar_Grafik_Ist_v010_03_Einheitliche-Menues.png")
	world.settings_dialog.open_dialog()
	await _wait_frames(6)
	_save_shot("debug_settings.png")
	world.settings_dialog.close_dialog()
	world._resume_game()
	await _wait_frames(4)

	# 02) Neue Feuerhoehle (Y=8..25) mit Basalt, Magma-Voronoi-Adern & Lava-Boden
	var fc_info := gen.find_fire_cave_chamber(sp_pos.x, sp_pos.z, 900)
	var fc_pos: Vector3 = fc_info.get("pos", Vector3(0.0, 14.0, 0.0))
	world.player.set_third_person(false)
	world.player.set_fly_mode(true)
	world.player.set_spawn_state(Vector3(fc_pos.x, maxf(12.2, fc_pos.y + 1.0), fc_pos.z), 0.65, -0.10, 0)
	world.chunk_manager.update_player_position(fc_pos, Vector3(-0.6, 0.0, -0.8))
	await _wait_stream(world.chunk_manager, 260)
	world._update_underwater_mood()
	world._refresh_hud_meta()
	await _wait_frames(10)
	_save_shot("Umbrakar_Grafik_Ist_v010_02_Feuerhoehle.png")

	# 04) Gefaellter Baum am Hang ohne Boden-Clipping
	var gm_res := gen.find_nearest_biome(sp_pos.x, sp_pos.z, TerrainGenerator.BIOME_MOUNTAIN, 1400)
	var tree_pos := sp_pos
	var fall_dir := Vector3.RIGHT
	if bool(gm_res.get("found", false)):
		var mp: Vector3 = gm_res["pos"]
		var base_sy := float(gen.get_column_info(int(floor(mp.x)), int(floor(mp.z)))["surface_y"])
		var found_slope := false
		for d_cand in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
			var sy4 := float(gen.get_column_info(int(floor(mp.x + d_cand.x * 4.0)), int(floor(mp.z + d_cand.z * 4.0)))["surface_y"])
			var sy8 := float(gen.get_column_info(int(floor(mp.x + d_cand.x * 8.0)), int(floor(mp.z + d_cand.z * 8.0)))["surface_y"])
			if sy4 >= base_sy + 0.8 and sy8 >= sy4 + 0.6 and sy8 <= base_sy + 5.0:
				tree_pos = Vector3(mp.x, base_sy - 0.12, mp.z)
				fall_dir = d_cand
				found_slope = true
				break
		if not found_slope:
			tree_pos = Vector3(mp.x, base_sy - 0.12, mp.z)
	world.weather_system.apply_weather("Klar")
	world.day_night.set_time_state(13.0 / 24.0, 1)
	world.chunk_manager.update_player_position(tree_pos, fall_dir)
	await _wait_stream(world.chunk_manager, 260)
	world._update_underwater_mood()
	var ft := FallenTree.new()
	world.fallen_trees_root.add_child(ft)
	ft.setup("spruce", tree_pos, Vector3.ONE, 0.0, fall_dir, false, gen)
	ft._process(2.5)
	print("[TREE_CHECK] target_fall_angle_deg=%.1f current_angle_deg=%.1f" % [ft.get_target_fall_angle_deg(), ft.get_pivot_angle_deg()])
	var side_dir := Vector3(-fall_dir.z, 0.0, fall_dir.x).normalized()
	var mid_tree := tree_pos + fall_dir * 3.8 + Vector3(0.0, 1.8, 0.0)
	var tree_cam_pos := mid_tree + side_dir * 11.5 + Vector3(0.0, 2.2, 0.0)
	var t_ang := _look_angles(tree_cam_pos, mid_tree)
	world.player.set_third_person(false)
	world.player.set_fly_mode(true)
	world.player.set_spawn_state(tree_cam_pos, float(t_ang["yaw"]), float(t_ang["pitch"]), 0)
	world._refresh_hud_meta()
	await _wait_frames(8)
	_save_shot("Umbrakar_Grafik_Ist_v010_04_Gefaellter-Baum-Hang.png")

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	quit(0)
