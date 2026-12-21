extends SceneTree

## Live-Screenshot-Capture fuer Etappe 2 (Sandgebirge & Zwergenwald).

const SEED_STR := "482917305"
const TEST_BASE := "user://test_cap_p3_e2"
const OUT_DIR := "res://docs/grafik-referenzen"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _capture(world: Node, gen: TerrainGenerator, biome_id: int, out_name: String, yaw: float, pitch: float, elev_add: float, weather_name: String) -> void:
	var res := gen.find_nearest_biome(0.0, 0.0, biome_id, 2200)
	if not bool(res.get("found", false)):
		printerr("NOT FOUND biome: " + TerrainGenerator.get_biome_name(biome_id))
		return
	var target: Vector3 = res["pos"]
	target.y += elev_add
	world.weather_system.apply_weather(weather_name)
	world.day_night.set_time_state(10.5 / 24.0, 1)
	world.player.set_spawn_state(target, yaw, pitch, 0)
	world.player.set_fly_mode(true)
	world.chunk_manager.update_player_position(target, Vector3(-sin(yaw), 0.0, -cos(yaw)))
	var tc := ChunkManager.world_to_chunk(target)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			world.chunk_manager.ensure_chunk_collision_sync(tc + Vector2i(dx, dz))
	await _wait_frames(32)
	var abs_out := ProjectSettings.globalize_path(OUT_DIR.path_join(out_name))
	root.get_texture().get_image().save_png(abs_out)
	print("SAVED: " + abs_out)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world({"id": "cap-p3-e2", "name": "Hollow E2", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 8)
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()
	world.player.set_physics_process(false)
	var gen := TerrainGenerator.new(SEED_STR)

	await _capture(world, gen, TerrainGenerator.BIOME_SAND_MOUNTAIN, "Umbrakar_Phase3_E2_Sandgebirge.png", 0.4, -0.24, 14.0, "Klar")
	await _capture(world, gen, TerrainGenerator.BIOME_DWARF_FOREST, "Umbrakar_Phase3_E2_Zwergenwald.png", -0.35, -0.18, 9.0, "Nebel")

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	quit(0)
