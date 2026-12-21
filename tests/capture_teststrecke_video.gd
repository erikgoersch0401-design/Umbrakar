extends SceneTree

## Schlanke Teststrecken-Frame-Aufnahme (640x360, 40 Frames = 4 s bei 10 fps) fuer echtes MP4-Video.
## Flugroute: Naturstrand -> Wald -> Gebirge -> Sandgebirge -> Biom-Uebergang.

const SEED_STR := "482917305"
const TEST_BASE := "user://test_video_v014"
const OUT_DIR := "/tmp/teststrecke_frames"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(640, 360)
	HollowFoliage.clear_cache()
	HollowRocks.clear_cache()

	var packed := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := packed.instantiate()
	world.set("_initialized", true)
	root.add_child(world)
	current_scene = world
	await process_frame

	world.load_world({"id": "video-v014", "name": "Teststrecke v0.14.0", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 6)
	world._finish_world_preload()
	world.player.mouse_captured_enabled = false
	world.player.visible = false
	world.day_night.set_time_state(11.25 / 24.0, 1)
	world.weather_system.apply_weather("Klar", true)

	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.1
	cam.far = 700.0
	world.add_child(cam)
	cam.current = true

	var sp: Vector3 = world.player.global_position
	var gen: TerrainGenerator = world.chunk_manager.generator
	var start := sp + Vector3(-28.0, 12.0, -24.0)
	var end := sp + Vector3(36.0, 16.0, 26.0)
	var total_frames := 36

	for i in total_frames:
		var t := float(i) / float(total_frames - 1)
		var pos := start.lerp(end, t)
		var sy := float(gen.get_column_info(int(round(pos.x)), int(round(pos.z))).get("surface_y_f", 64.0))
		pos.y = maxf(pos.y, sy + 7.5)
		var look_t := start.lerp(end, minf(1.0, t + 0.12))
		look_t.y = maxf(sy + 2.0, look_t.y - 4.0)
		cam.global_position = pos
		cam.look_at(look_t, Vector3.UP)
		world.player.global_position = pos + Vector3(0.0, 10.0, 0.0)
		world.chunk_manager.update_player_position(pos, (look_t - pos).normalized())
		await _wait_frames(2)
		var path := OUT_DIR.path_join("f_%03d.png" % i)
		root.get_texture().get_image().save_png(path)
		if i % 9 == 0:
			print("FRAME: ", i, "/", total_frames)

	print("Finished video frames: ", total_frames)
	quit()
