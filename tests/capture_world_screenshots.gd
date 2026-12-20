extends SceneTree

## Erzeugt 4 echte 3D-Screenshots aus Godot 4.8 (1280x720) fuer Phase 2:
## 1) Tag-Ansicht mit weitem Blick ueber Gelaende, Nadelwald, Wasser & Berge
## 2) Nach Abbauen & Platzieren einer kleinen Stein-/Holzstruktur mit Auswahlrahmen
## 3) Nacht-Ansicht (22:15) mit geoeffnetem blauen Pause-Menu (ohne HUD-Ueberlappung!)
## 4) Frischer Reload aus Seed + DeltaStorage (exakt selbe Kamera & Struktur!)

const OUT_DIR := "/tmp/umbrakar_phase2_shots"
const TEST_BASE := "user://shot_p2_world"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _save_shot(fname: String) -> void:
	await _wait_frames(8)
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("Shot failed: " + fname)
		return
	var err := img.save_png(OUT_DIR.path_join(fname))
	if err != OK:
		printerr("Shot error %d: %s" % [err, fname])
	else:
		print("Saved 3D screenshot: " + OUT_DIR.path_join(fname))


func _wait_for_streaming(cm: ChunkManager, max_frames: int = 120) -> void:
	for _i in max_frames:
		await process_frame
		if cm.get_pending_count() == 0:
			break
	await _wait_frames(6)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_remove_dir_recursive(ProjectSettings.globalize_path(TEST_BASE))
	root.size = Vector2i(1280, 720)

	var world_data := {
		"id": "shot-p2-world",
		"name": "Hollow - Erste Welt",
		"subtitle": "Hollow",
		"seed": "482917305",
		"difficulty": "Normal"
	}

	var gen := TerrainGenerator.new("482917305")
	var sp := gen.find_spawn_position()
	var sx := int(floor(sp.x))
	var sz := int(floor(sp.z))
	var sy := int(gen.get_column_info(sx, sz)["surface_y"])

	# Besten Ausblick in 8 Richtungen finden (weiten Horizont & keinen Block direkt vor der Nase)
	var best_yaw: float = 0.0
	var best_open: float = -1.0
	for a_idx in 16:
		var ang := TAU * float(a_idx) / 16.0
		var dx := -sin(ang)
		var dz := -cos(ang)
		var openness := 0.0
		for dist in range(2, 16, 2):
			var tx := int(floor(float(sx) + dx * float(dist)))
			var tz := int(floor(float(sz) + dz * float(dist)))
			var ty := int(gen.get_column_info(tx, tz)["surface_y"])
			if ty <= sy + 2:
				openness += 1.0
			else:
				break
		if openness > best_open:
			best_open = openness
			best_yaw = ang

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world(world_data, TEST_BASE, 6)
	await _wait_for_streaming(world.chunk_manager, 140)

	# Leicht erhoehte Position (auf dem freien Grasfeld) mit weitem Blick ueber Wald & Berge
	world.player.set_spawn_state(Vector3(float(sx) + 0.5, float(sy) + 3.05, float(sz) + 0.5), best_yaw, -0.10, 0)
	world.day_night.set_time_state(10.5 / 24.0, 1)
	world._refresh_hud_meta()

	# 1) Tag-Ansicht (Panorama)
	await _save_shot("01_world_day.png")

	# 2) Kleine Stein-/Holz-Torstruktur auf offenem Boden 6 Bloecke vor dem Spieler bauen
	var fwd: Vector3 = -world.player.transform.basis.z
	var side: Vector3 = world.player.transform.basis.x
	var center_wx := int(floor(world.player.global_position.x + fwd.x * 5.0))
	var center_wz := int(floor(world.player.global_position.z + fwd.z * 5.0))
	var gy := int(gen.get_column_info(center_wx, center_wz)["surface_y"])

	var right_x := int(round(side.x))
	var right_z := int(round(side.z))
	if right_x == 0 and right_z == 0:
		right_x = 1

	# Bodenblock unter Tor abbauen (sichtbare Grube) + 2 Saeulen & Sturz bauen
	world.chunk_manager.set_block_world(center_wx, gy, center_wz, BlockRegistry.AIR, false)
	for dy in range(1, 4):
		world.chunk_manager.set_block_world(center_wx - right_x, gy + dy, center_wz - right_z, BlockRegistry.WOOD, true)
		world.chunk_manager.set_block_world(center_wx + right_x, gy + dy, center_wz + right_z, BlockRegistry.STONE, true)
	world.chunk_manager.set_block_world(center_wx, gy + 3, center_wz, BlockRegistry.WOOD, true)
	world.chunk_manager.set_block_world(center_wx - right_x, gy + 4, center_wz - right_z, BlockRegistry.STONE, true)
	world.chunk_manager.set_block_world(center_wx, gy + 4, center_wz, BlockRegistry.STONE, true)
	world.chunk_manager.set_block_world(center_wx + right_x, gy + 4, center_wz + right_z, BlockRegistry.WOOD, true)

	# Genau auf den gebauten Steinblock schauen, sodass Auswahlrahmen & Struktur perfekt im Bild sind
	var build_cam := Vector3(float(sx) + 0.5, float(gy) + 2.4, float(sz) + 0.5)
	var target_pos := Vector3(float(center_wx + right_x) + 0.5, float(gy + 2) + 0.5, float(center_wz + right_z) + 0.5)
	var look_dir: Vector3 = (target_pos - build_cam).normalized()
	var tyaw: float = atan2(-look_dir.x, -look_dir.z)
	var tpitch: float = asin(clampf(look_dir.y, -0.85, 0.85))
	world.player.set_spawn_state(Vector3(float(sx) + 0.5, float(gy) + 1.05, float(sz) + 0.5), tyaw, tpitch, 2)
	world._refresh_hud_meta()
	await _save_shot("02_world_build.png")

	# 3) Nacht-Ansicht (22:15) + Pause-Menu (ohne HUD-Ueberlappung!)
	world.day_night.set_time_state(22.25 / 24.0, 1)
	world._open_pause()
	world._refresh_hud_meta()
	await _save_shot("03_world_night_pause.png")

	# Speichern & komplett frisch neu laden
	world.day_night.set_time_state(10.5 / 24.0, 1)
	world.save_current_world()
	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(6)

	var world2 := scene.instantiate()
	root.add_child(world2)
	world2.player.mouse_captured_enabled = false
	world2.load_world(world_data, TEST_BASE, 6)
	await _wait_for_streaming(world2.chunk_manager, 140)
	world2._refresh_hud_meta()

	# 4) Reload-Ansicht (Beweis: identische Kamera & gebaute Struktur noch da!)
	await _save_shot("04_world_reloaded.png")

	world2.chunk_manager.shutdown()
	world2.queue_free()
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
