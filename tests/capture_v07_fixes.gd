extends SceneTree

## Echte In-Game-Verifikationsshots fuer Eriks Referenzvideo-Seed 344220139 (v0.7.0):
## 05_Hoehle-Innen: prueft dichte Hoehlenwaende/-decke & kein blaues Loch von unten
## 06_Ufer-Kein-Clipping: prueft Ufer, Hang ohne Wasser-Clipping, kein Tiefwasser-Schilf & Wolken

const SEED_STR := "344220139"
const OUT_DIR := "/tmp/umbrakar_grafik_v07"
const TEST_BASE := "user://test_capture_v07_fixes"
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


func _find_shore_spot(gen: TerrainGenerator) -> Dictionary:
	for r in range(8, 128, 4):
		for deg in range(0, 360, 15):
			var rad := float(deg) * PI / 180.0
			var wx := int(round(cos(rad) * float(r)))
			var wz := int(round(sin(rad) * float(r)))
			var sy := int(gen.get_column_info(wx, wz)["surface_y"])
			if sy >= TerrainGenerator.SEA_LEVEL + 1 and sy <= TerrainGenerator.SEA_LEVEL + 5:
				for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var wy_water := int(gen.get_column_info(wx + dir.x * 10, wz + dir.y * 10)["surface_y"])
					if wy_water <= TerrainGenerator.SEA_LEVEL - 2:
						return {"wx": wx, "wz": wz, "sy": sy, "dir": dir}
	return {"wx": 0, "wz": 0, "sy": 68, "dir": Vector2i(1, 0)}


func _wait_stream(cm: ChunkManager, max_frames: int) -> void:
	for i in max_frames:
		await process_frame
		if i > 20 and cm.get_pending_count() == 0:
			break
	await _wait_frames(6)


func _save(name: String, cm: ChunkManager) -> void:
	await _wait_frames(4)
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		var path := OUT_DIR.path_join("Umbrakar_Grafik_Ist_v07_%s.png" % name)
		img.save_png(path)
		var fps := Performance.get_monitor(Performance.TIME_FPS)
		var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		print("[METRIC] v07_fixes | %s | FPS=%.1f | DrawCalls=%d | Prims=%d | Chunks=%d" % [name, fps, dc, prims, cm.get_loaded_chunk_count()])
		print("Saved screenshot: " + path)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	var gen := TerrainGenerator.new(SEED_STR)
	var ent := gen.get_hollow_entrance_pos()
	var shore := _find_shore_spot(gen)

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world({"id": "v07-fixes", "name": "Hollow - Welt 4", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, RENDER_RADIUS)
	world.player.set_physics_process(false)
	world.tide_cycle.paused = true
	world.tide_cycle.set_tide_phase(0.0)
	world.debug_overlay.visible = false

	# 05) Hoehle-Innen: direkt in der Hollow-Halle unter dem trockenen Einsturz-Schacht
	var cave_cam := Vector3(ent.x + 2.0, 38.5, ent.z + 2.0)
	var cave_tgt := Vector3(ent.x - 8.0, 41.5, ent.z - 6.0)
	var ang_c := _look_angles(cave_cam, cave_tgt)
	world.day_night.set_time_state(12.0 / 24.0, 1)
	world.player.set_spawn_state(cave_cam, float(ang_c["yaw"]), float(ang_c["pitch"]), 2) # Lampe an!
	world.player.headlamp_enabled = true
	if world.player._headlamp != null:
		world.player._headlamp.visible = true
	world.chunk_manager.update_player_position(cave_cam)
	await _wait_stream(world.chunk_manager, 260)
	world._update_distant_ocean()
	world._update_underwater_mood()
	world._refresh_hud_meta()
	print("[CHECK] Hollow-Eingang Y=%.1f | in_open_water=%s | is_underwater=%s" % [ent.y, str(world.player.is_in_open_water()), str(world.day_night.is_underwater)])
	await _save("05_Hoehle-Innen", world.chunk_manager)

	# 06) Ufer-Kein-Clipping (inkl. Wolken, Schilf, Felsen, Wasser)
	var sx: int = int(shore["wx"])
	var sz: int = int(shore["wz"])
	var ssy: int = int(shore["sy"])
	var sdir: Vector2i = shore["dir"]
	var u_x: float = float(sx - sdir.x * 2) + 0.5
	var u_z: float = float(sz - sdir.y * 2) + 0.5
	var gu: int = int(gen.get_column_info(int(floor(u_x)), int(floor(u_z)))["surface_y"])
	var u_cam := Vector3(u_x, maxf(float(ssy) + 4.5, float(gu) + 4.2), u_z)
	var u_tgt := Vector3(float(sx + sdir.x * 26) + 0.5, float(TerrainGenerator.SEA_LEVEL) + 3.5, float(sz + sdir.y * 26) + 0.5)
	var ang_u := _look_angles(u_cam, u_tgt)
	world.player.headlamp_enabled = false
	if world.player._headlamp != null:
		world.player._headlamp.visible = false
	world.day_night.set_time_state(11.0 / 24.0, 1)
	world.player.set_spawn_state(u_cam, float(ang_u["yaw"]), float(ang_u["pitch"]), 0)
	world.chunk_manager.update_player_position(u_cam)
	await _wait_stream(world.chunk_manager, 260)
	world._update_distant_ocean()
	world._update_underwater_mood()
	world._refresh_hud_meta()
	await _save("06_Ufer-Kein-Clipping", world.chunk_manager)

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	quit(0)
