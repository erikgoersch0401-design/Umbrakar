extends SceneTree

## Deterministisches Vergleichs-Skript fuer Vorher/Nachher-Screenshots (Umbrakar: Hollow).
## Nutzt exakt gleichen Seed ("482917305"), Sichtweite 8 und identische Kameras.
## Umgebungsvariablen:
##   UMBRAKAR_CAPTURE_DIR     Zielordner (Standard: /tmp/umbrakar_grafik_vorher)
##   UMBRAKAR_CAPTURE_PREFIX  Dateinamens-Praefix (Standard: Umbrakar_Grafik_Ist_Vorher)

const SEED_STR := "482917305"
const RENDER_RADIUS := 6
const TEST_BASE := "user://shot_compare_world"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _look_angles(from_pos: Vector3, target_pos: Vector3) -> Dictionary:
	var dir: Vector3 = (target_pos - from_pos).normalized()
	var yaw: float = atan2(-dir.x, -dir.z)
	var horiz: float = sqrt(dir.x * dir.x + dir.z * dir.z)
	var pitch: float = atan2(dir.y, horiz)
	return {"yaw": yaw, "pitch": pitch}


func _wait_for_streaming(cm: ChunkManager, max_frames: int = 240) -> void:
	for _i in max_frames:
		await process_frame
		if cm.get_pending_count() == 0:
			break
	await _wait_frames(8)


func _save_shot(out_dir: String, prefix: String, suffix: String, label: String, cm: ChunkManager) -> void:
	await _wait_frames(10)
	var fps: float = Performance.get_monitor(Performance.TIME_FPS)
	var draw_calls: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims: float = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var loaded: int = cm.get_loaded_chunk_count()
	print("[METRIC] %s | %s | FPS=%.1f | DrawCalls=%.0f | Prims=%.0f | Chunks=%d" % [prefix, label, fps, draw_calls, prims, loaded])
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("Shot failed: " + suffix)
		return
	var fname := "%s_%s.png" % [prefix, suffix]
	var full_path := out_dir.path_join(fname)
	var err := img.save_png(full_path)
	if err != OK:
		printerr("Shot error %d: %s" % [err, full_path])
	else:
		print("Saved screenshot: " + full_path)


func _find_shore_spot(gen: TerrainGenerator) -> Dictionary:
	for radius in range(10, 180, 4):
		for a_idx in 24:
			var ang: float = TAU * float(a_idx) / 24.0
			var wx: int = int(round(cos(ang) * float(radius)))
			var wz: int = int(round(sin(ang) * float(radius)))
			var sy: int = int(gen.get_column_info(wx, wz)["surface_y"])
			if sy >= 65 and sy <= 68:
				for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var has_water := false
					var has_land := false
					for d in range(4, 22, 3):
						if int(gen.get_column_info(wx + dir.x * d, wz + dir.y * d)["surface_y"]) <= 61:
							has_water = true
						if int(gen.get_column_info(wx - dir.x * d, wz - dir.y * d)["surface_y"]) >= 70:
							has_land = true
					if has_water and has_land:
						return {
							"found": true,
							"wx": wx,
							"wz": wz,
							"sy": sy,
							"dir": dir
						}
	return {"found": false, "wx": 0, "wz": 0, "sy": 66, "dir": Vector2i(1, 0)}


func _run() -> void:
	var out_dir := OS.get_environment("UMBRAKAR_CAPTURE_DIR")
	if out_dir.is_empty():
		out_dir = "/tmp/umbrakar_grafik_vorher"
	var prefix := OS.get_environment("UMBRAKAR_CAPTURE_PREFIX")
	if prefix.is_empty():
		prefix = "Umbrakar_Grafik_Ist_Vorher"

	DirAccess.make_dir_recursive_absolute(out_dir)
	_remove_dir_recursive(ProjectSettings.globalize_path(TEST_BASE))
	root.size = Vector2i(1280, 720)
	print("[TIME] %s | Capture start: %s" % [Time.get_datetime_string_from_system(true), prefix])

	var gen := TerrainGenerator.new(SEED_STR)
	var shore: Dictionary = _find_shore_spot(gen)
	var sx: int = int(shore["wx"])
	var sz: int = int(shore["wz"])
	var ssy: int = int(shore["sy"])
	var sdir: Vector2i = shore["dir"]

	var spawn := gen.find_spawn_position()
	var m: Dictionary = gen.gigant_mountain.get_mountain_in_region(0, 0)
	var m_wx: float = float(m.get("center_wx", 200.0))
	var m_wz: float = float(m.get("center_wz", 200.0))
	var m_peak: float = float(m.get("peak_y", 220.0))

	var world_data := {
		"id": "shot-compare-world",
		"name": "Hollow - Grafik Vergleich",
		"subtitle": "Hollow",
		"seed": SEED_STR,
		"difficulty": "Normal"
	}

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world(world_data, TEST_BASE, RENDER_RADIUS)
	world.player.set_physics_process(false)
	world.tide_cycle.paused = true
	world.tide_cycle.set_tide_phase(0.0)
	if world.debug_overlay != null:
		world.debug_overlay.visible = false

	# 1) See und Berg (Tag 11:00)
	var cam1_x: float = float(sx - sdir.x * 10) + 0.5
	var cam1_z: float = float(sz - sdir.y * 10) + 0.5
	var g1: int = int(gen.get_column_info(int(floor(cam1_x)), int(floor(cam1_z)))["surface_y"])
	var cam1 := Vector3(cam1_x, maxf(float(ssy) + 10.0, float(g1) + 5.5), cam1_z)
	var tgt1 := Vector3(float(sx + sdir.x * 22) + 0.5, 68.0, float(sz + sdir.y * 22) + 0.5)
	if not m.is_empty():
		var m_dir := Vector2(m_wx - cam1.x, m_wz - cam1.z).normalized()
		tgt1 = Vector3(cam1.x + m_dir.x * 60.0, 82.0, cam1.z + m_dir.y * 60.0)
	var ang1 := _look_angles(cam1, tgt1)
	world.day_night.set_time_state(11.0 / 24.0, 1)
	world.player.set_spawn_state(cam1, float(ang1["yaw"]), float(ang1["pitch"]), 0)
	world.chunk_manager.update_player_position(cam1)
	await _wait_for_streaming(world.chunk_manager, 260)
	world._refresh_hud_meta()
	await _save_shot(out_dir, prefix, "01_See-und-Berg", "01_See-und-Berg", world.chunk_manager)

	# 2) Wald und Felsen (nahe Spawn)
	var f_cam := Vector3(spawn.x, spawn.y + 4.5, spawn.z)
	var f_tgt := Vector3(spawn.x + 18.0, spawn.y + 2.0, spawn.z + 10.0)
	var ang2 := _look_angles(f_cam, f_tgt)
	world.player.set_spawn_state(f_cam, float(ang2["yaw"]), float(ang2["pitch"]), 0)
	world.chunk_manager.update_player_position(f_cam)
	await _wait_for_streaming(world.chunk_manager, 200)
	world._refresh_hud_meta()
	await _save_shot(out_dir, prefix, "02_Wald-und-Felsen", "02_Wald-und-Felsen", world.chunk_manager)

	# 3) Ufer und Sand (Nahaufnahme Wasserlinie)
	var u_x: float = float(sx - sdir.x * 2) + 0.5
	var u_z: float = float(sz - sdir.y * 2) + 0.5
	var gu: int = int(gen.get_column_info(int(floor(u_x)), int(floor(u_z)))["surface_y"])
	var u_cam := Vector3(u_x, maxf(float(ssy) + 2.8, float(gu) + 2.8), u_z)
	var u_tgt := Vector3(float(sx + sdir.x * 10) + 0.5, 63.8, float(sz + sdir.y * 10) + 0.5)
	var ang3 := _look_angles(u_cam, u_tgt)
	world.player.set_spawn_state(u_cam, float(ang3["yaw"]), float(ang3["pitch"]), 0)
	world.chunk_manager.update_player_position(u_cam)
	await _wait_for_streaming(world.chunk_manager, 180)
	world._refresh_hud_meta()
	await _save_shot(out_dir, prefix, "03_Ufer-und-Sand", "03_Ufer-und-Sand", world.chunk_manager)

	# 4) Abendstimmung (18:30)
	world.day_night.set_time_state(18.5 / 24.0, 1)
	world.player.set_spawn_state(cam1, float(ang1["yaw"]), float(ang1["pitch"]), 0)
	world.chunk_manager.update_player_position(cam1)
	await _wait_for_streaming(world.chunk_manager, 160)
	world._refresh_hud_meta()
	await _save_shot(out_dir, prefix, "04_Abendstimmung", "04_Abendstimmung", world.chunk_manager)

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	_remove_dir_recursive(ProjectSettings.globalize_path(TEST_BASE))
	quit(0)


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
