extends SceneTree

## Live-Screenshot-Capture fuer Etappe 1 (Chunk-Stabilitaet, Randnormalen, DistantOcean & Ladefortschritt).

const SEED_STR := "482917305"
const TEST_BASE := "user://test_cap_p3_e1"
const OUT_DIR := "res://docs/grafik-referenzen"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world({"id": "cap-p3-e1", "name": "Hollow E1", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 8)
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()
	world.player.set_physics_process(false)
	world.player.set_fly_mode(true)
	world.weather_system.apply_weather("Klar")
	world.day_night.set_time_state(11.0 / 24.0, 1)

	var gen := TerrainGenerator.new(SEED_STR)
	var shore_res := gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_SHORE, 1200)
	var target: Vector3 = shore_res.get("pos", gen.find_spawn_position()) if bool(shore_res.get("found", false)) else gen.find_spawn_position()
	target.y = float(TerrainGenerator.SEA_LEVEL) + 18.0
	world.player.set_spawn_state(target, 0.6, -0.22, 0)
	world.player.set_fly_mode(true)
	world.chunk_manager.update_player_position(target, Vector3(0.56, 0.0, -0.82))
	await _wait_frames(22)

	# Zeige realistische Streaming-Fortschrittsanzeige im Screenshot (unten rechts)
	if world.world_hud != null:
		world.world_hud.update_streaming_progress(true, 18, 25, 72.0, "Umgebung wird geladen…")
		world.world_hud.show_status_toast("Welt gespeichert", 5.0)
	await _wait_frames(4)

	var abs_out := ProjectSettings.globalize_path(OUT_DIR.path_join("Umbrakar_Phase3_E1_Chunk-Stabilitaet.png"))
	var img := root.get_texture().get_image()
	img.save_png(abs_out)
	print("SAVED: " + abs_out)

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	quit(0)
