extends SceneTree

## Erzeugt 3 echte 3D-Screenshots aus Godot 4.8 (1280x720) fuer Phase 3.5 (Hollow-Weltkern):
## 1) Oberwelt: Smooth Surface Nets, Triplanar PBR, echte 3D-Nadelbaeume, Kompass & Ebbe (Y=62)
## 2) Hollow-Hoehle: Einsturz-Schacht & blaue Kristalle unter Tage (mit Stirnlampe)
## 3) Oberwelt bei Flut (Y=66) — gleiche Kamera wie Screenshot 1

const OUT_DIR := "/tmp/umbrakar_p35_shots"
const TEST_BASE := "user://shot_p35_world"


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
		print("Saved Phase 3.5 screenshot: " + OUT_DIR.path_join(fname))


func _wait_for_streaming(cm: ChunkManager, max_frames: int = 360) -> void:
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
						var cam_wx := float(wx - dir.x * 8) + 0.5
						var cam_wz := float(wz - dir.y * 8) + 0.5
						var ground_y := int(gen.get_column_info(int(floor(cam_wx)), int(floor(cam_wz)))["surface_y"])
						var cam := Vector3(cam_wx, maxf(float(sy), float(ground_y)) + 11.5, cam_wz)
						var tgt := Vector3(float(wx + dir.x * 18) + 0.5, 64.0, float(wz + dir.y * 18) + 0.5)
						return {"found": true, "cam": cam, "target": tgt}
	return {"found": false, "cam": Vector3(0.5, 76.0, 0.5), "target": Vector3(24.0, 68.0, 12.0)}


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_remove_dir_recursive(ProjectSettings.globalize_path(TEST_BASE))
	root.size = Vector2i(1280, 720)

	var world_data := {
		"id": "shot-p35-world",
		"name": "Hollow - Rework",
		"subtitle": "Hollow",
		"seed": "482917305",
		"difficulty": "Normal"
	}

	var gen := TerrainGenerator.new("482917305")
	var shore: Dictionary = _find_shore_spot(gen)
	var cam_s: Vector3 = shore["cam"]
	var tgt_s: Vector3 = shore["target"]
	var ang_s: Dictionary = _look_angles(cam_s, tgt_s)

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world(world_data, TEST_BASE, 6)
	world.player.set_physics_process(false)
	world.day_night.set_time_state(10.6 / 24.0, 1)
	world.tide_cycle.paused = true

	# 1) Oberwelt bei Ebbe (Y=62) + Kompass + Debug-Overlay
	world.player.set_spawn_state(cam_s, float(ang_s["yaw"]), float(ang_s["pitch"]), 0)
	world.chunk_manager.update_player_position(cam_s)
	await _wait_for_streaming(world.chunk_manager, 420)
	world.tide_cycle.set_tide_phase(0.75)
	if world.debug_overlay != null:
		world.debug_overlay.visible = true
	world._refresh_hud_meta()
	await _save_shot("01_hollow_overworld_low.png")

	# 2) Gleiche Kamera bei Flut (Y=66)
	world.tide_cycle.set_tide_phase(0.25)
	world._refresh_hud_meta()
	await _save_shot("02_hollow_overworld_high.png")

	# 3) Tief in der Hollow-Halle unter dem Einsturz-Schacht (mit Stirnlampe & Tunnelblick!)
	var ent := gen.get_hollow_entrance_pos()
	var cam_c := Vector3(ent.x - 10.0, 38.5, ent.z - 6.0)
	var tgt_c := Vector3(ent.x + 2.0, 44.0, ent.z + 2.0)
	var ang_c: Dictionary = _look_angles(cam_c, tgt_c)
	world.player.headlamp_enabled = false
	world.player.toggle_headlamp()
	if world.debug_overlay != null:
		world.debug_overlay.visible = false
	world.player.set_spawn_state(cam_c, float(ang_c["yaw"]), float(ang_c["pitch"]), 2)
	world.chunk_manager.update_player_position(cam_c)
	await _wait_for_streaming(world.chunk_manager, 260)
	world._refresh_hud_meta()
	await _save_shot("03_hollow_cavern.png")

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
