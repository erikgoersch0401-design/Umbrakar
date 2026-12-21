extends SceneTree

## Live-Screenshot-Capture fuer Etappe 4 (Wetter: Tornado-Trichter + Gewitter/Wind-Partikel).

const SEED_STR := "482917305"
const TEST_BASE := "user://test_cap_p3_e4"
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
	world.load_world({"id": "cap-p3-e4", "name": "Hollow E4", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 8)
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()
	world.player.set_physics_process(false)
	var gen := TerrainGenerator.new(SEED_STR)
	var sp := gen.find_spawn_position()
	sp.y += 18.0
	world.player.set_spawn_state(sp, -0.65, -0.05, 0)
	world.player.set_fly_mode(true)
	world.chunk_manager.update_player_position(sp, Vector3(-sin(-0.65), 0.0, -cos(-0.65)))
	world.day_night.set_time_state(15.0 / 24.0, 1)

	# Tornado + Blitz-Effekt klar sichtbar einfangen
	world.weather_system.apply_weather("Tornado", true)
	world.debug_overlay.visible = false
	await _wait_frames(18)
	world.weather_system.trigger_lightning_flash(Vector2(20.0, -30.0))
	await _wait_frames(1)
	var abs_out := ProjectSettings.globalize_path(OUT_DIR.path_join("Umbrakar_Phase3_E4_Wetter-Gewitter-Tornado.png"))
	root.get_texture().get_image().save_png(abs_out)
	print("SAVED: " + abs_out)

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	quit(0)
