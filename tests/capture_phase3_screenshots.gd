extends SceneTree

## Erzeugt 3 echte 3D-Screenshots aus Godot 4.8 (1280x720) fuer Phase 3:
## 1) Gigant-Berg-Sonder-Chunk mit geoeffnetem F3 Debug-Overlay (Minimap)
## 2) Kueste bei Ebbe (Y=62)
## 3) Exakt gleiche Kuesten-Kamera bei Flut (Y=66)

const OUT_DIR := "/tmp/umbrakar_p3_shots"
const TEST_BASE := "user://shot_p3_world"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _save_shot(fname: String) -> void:
	await _wait_frames(10)
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("Shot failed: " + fname)
		return
	var err := img.save_png(OUT_DIR.path_join(fname))
	if err != OK:
		printerr("Shot error %d: %s" % [err, fname])
	else:
		print("Saved Phase 3 screenshot: " + OUT_DIR.path_join(fname))


func _wait_for_streaming(cm: ChunkManager, max_frames: int = 180) -> void:
	for _i in max_frames:
		await process_frame
		if cm.get_pending_count() == 0:
			break
	await _wait_frames(8)


func _look_angles(from_pos: Vector3, target_pos: Vector3) -> Dictionary:
	var dir: Vector3 = (target_pos - from_pos).normalized()
	var yaw: float = atan2(-dir.x, -dir.z)
	var horiz: float = sqrt(dir.x * dir.x + dir.z * dir.z)
	var pitch: float = atan2(dir.y, horiz)
	return {"yaw": yaw, "pitch": pitch}


func _find_shore_spot(gen: TerrainGenerator, origin_x: int, origin_z: int) -> Dictionary:
	# Suche eine offene Kuestenstelle nahe SEA_LEVEL=64 mit trockenem Land und flachem Wasser daneben
	for radius in range(8, 220, 4):
		for a_idx in 24:
			var ang: float = TAU * float(a_idx) / 24.0
			var wx: int = origin_x + int(round(cos(ang) * float(radius)))
			var wz: int = origin_z + int(round(sin(ang) * float(radius)))
			var info: Dictionary = gen.get_column_info(wx, wz)
			var sy: int = int(info["surface_y"])
			if sy >= 65 and sy <= 67:
				# Suche in 4 Richtungen eine Wasserstelle <= 62 innerhalb von 12 Bloecken
				for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var found_water := false
					var found_high := false
					for d in range(2, 16, 2):
						var ny: int = int(gen.get_column_info(wx + dir.x * d, wz + dir.y * d)["surface_y"])
						if ny <= 62:
							found_water = true
					for d in range(2, 12, 2):
						var py: int = int(gen.get_column_info(wx - dir.x * d, wz - dir.y * d)["surface_y"])
						if py >= 67:
							found_high = true
					if found_water and found_high:
						var cam_x: float = float(wx - dir.x * 6) + 0.5
						var cam_z: float = float(wz - dir.y * 6) + 0.5
						var cam_y: float = float(int(gen.get_column_info(int(floor(cam_x)), int(floor(cam_z)))["surface_y"])) + 5.5
						var tgt_x: float = float(wx + dir.x * 10) + 0.5
						var tgt_z: float = float(wz + dir.y * 10) + 0.5
						return {
							"found": true,
							"cam": Vector3(cam_x, cam_y, cam_z),
							"target": Vector3(tgt_x, 63.5, tgt_z)
						}
	return {"found": false}


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_remove_dir_recursive(ProjectSettings.globalize_path(TEST_BASE))
	root.size = Vector2i(1280, 720)

	var world_data := {
		"id": "shot-p3-world",
		"name": "Hollow - Phase 3",
		"subtitle": "Hollow",
		"seed": "482917305",
		"difficulty": "Normal"
	}

	var gen := TerrainGenerator.new("482917305")
	var mountain: Dictionary = gen.gigant_mountain.get_mountain_in_region(0, 0)
	var m_wx: float = float(mountain.get("center_wx", 200.0))
	var m_wz: float = float(mountain.get("center_wz", 200.0))
	var m_peak: float = float(mountain.get("peak_y", 220.0))
	var m_rad: float = float(mountain.get("radius", 56.0))

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world(world_data, TEST_BASE, 8)
	await _wait_for_streaming(world.chunk_manager, 160)

	# 1) Gigant-Berg + F3 Debug-Overlay (naher Hero-Winkel, vollstaendig gestreamt)
	var view_dist: float = m_rad + 38.0
	var cam_m := Vector3(m_wx - view_dist * 0.72, 112.0, m_wz - view_dist * 0.72)
	var ground_under: int = int(gen.get_column_info(int(floor(cam_m.x)), int(floor(cam_m.z)))["surface_y"])
	cam_m.y = maxf(cam_m.y, float(ground_under) + 24.0)
	var tgt_m := Vector3(m_wx, m_peak * 0.76, m_wz)
	var ang_m: Dictionary = _look_angles(cam_m, tgt_m)

	world.day_night.set_time_state(10.8 / 24.0, 1)
	world.tide_cycle.paused = true
	world.tide_cycle.set_tide_phase(0.0)
	world.player.set_physics_process(false)
	world.player.set_spawn_state(cam_m, float(ang_m["yaw"]), float(ang_m["pitch"]), 0)
	world.chunk_manager.update_player_position(cam_m)
	await _wait_for_streaming(world.chunk_manager, 1000)

	if world.debug_overlay != null:
		world.debug_overlay.visible = true
	world._refresh_hud_meta()
	await _save_shot("01_p3_gigant_debug.png")

	if OS.get_environment("UMBRAKAR_SHOT_ONLY") == "gigant":
		world.chunk_manager.shutdown()
		world.queue_free()
		await _wait_frames(2)
		_remove_dir_recursive(ProjectSettings.globalize_path(TEST_BASE))
		quit(0)
		return

	# 2 & 3) Kueste bei Ebbe (Y=62) vs Flut (Y=66)
	var shore: Dictionary = _find_shore_spot(gen, 0, 0)
	var cam_s := Vector3(0.5, 72.0, 0.5)
	var tgt_s := Vector3(16.5, 63.5, 0.5)
	if bool(shore.get("found", false)):
		cam_s = shore["cam"]
		tgt_s = shore["target"]
	var ang_s: Dictionary = _look_angles(cam_s, tgt_s)

	if world.debug_overlay != null:
		world.debug_overlay.visible = true
	world.player.set_spawn_state(cam_s, float(ang_s["yaw"]), float(ang_s["pitch"]), 0)
	world.chunk_manager.update_player_position(cam_s)
	await _wait_for_streaming(world.chunk_manager, 220)

	world.tide_cycle.set_tide_phase(0.75) # Ebbe Y=62
	world._refresh_hud_meta()
	await _save_shot("02_p3_tide_low.png")

	world.tide_cycle.set_tide_phase(0.25) # Flut Y=66
	world._refresh_hud_meta()
	await _save_shot("03_p3_tide_high.png")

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
