extends SceneTree

## Live-Screenshot-Capture fuer Etappe 6 (Mehrstufiger Abbau: Kerbe, Baumstumpf, gefaellter Stamm & HUD-Fortschritt).

const SEED_STR := "482917305"
const TEST_BASE := "user://test_cap_p3_e6"
const OUT_DIR := "res://docs/grafik-referenzen"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	HollowMaterials.ensure_initialized()
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	world.player.mouse_captured_enabled = false
	world.load_world({"id": "cap-p3-e6", "name": "Hollow E6", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 6)
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()
	world.player.set_physics_process(false)
	world.weather_system.apply_weather("Klar")
	world.day_night.set_time_state(11.0 / 24.0, 1)

	var gen := TerrainGenerator.new(SEED_STR)
	var sp := gen.find_spawn_position()
	var fwd := Vector3(0.0, 0.0, -1.0)
	world.player.set_spawn_state(sp + Vector3(0.0, 1.4, 2.5), 0.0, -0.14, 0)
	world.player.set_fly_mode(true)
	world.chunk_manager.update_player_position(sp, fwd)

	# Stehende Fichte + sichtbare Kerbe + gefaellter Stamm + Stumpf daneben + HUD-Fortschrittsbalken
	var tree_pos := sp + Vector3(-1.4, -0.6, -4.2)
	tree_pos.y = float(gen.get_column_info(int(floor(tree_pos.x)), int(floor(tree_pos.z)))["surface_y"]) - 0.35
	var t_mi := MeshInstance3D.new()
	t_mi.mesh = HollowFoliage.get_tree_mesh("spruce")
	t_mi.position = tree_pos
	world.add_child(t_mi)

	# Dunkle Kerbe im Stamm sichtbar
	var notch := MeshInstance3D.new()
	var nbox := BoxMesh.new()
	nbox.size = Vector3(0.36, 0.24, 0.42)
	var nmat := StandardMaterial3D.new()
	nmat.albedo_color = Color(0.68, 0.50, 0.28)
	nbox.material = nmat
	notch.mesh = nbox
	notch.position = tree_pos + Vector3(0.18, 1.45, 0.22)
	world.add_child(notch)

	# Gefaellter Stamm + Baumstumpf rechts daneben
	var f_pos := sp + Vector3(2.4, -0.4, -4.4)
	f_pos.y = float(gen.get_column_info(int(floor(f_pos.x)), int(floor(f_pos.z)))["surface_y"]) - 0.35
	var st_mi := MeshInstance3D.new()
	st_mi.mesh = HollowFoliage.get_tree_mesh("stump")
	st_mi.position = f_pos
	world.add_child(st_mi)
	var ft := FallenTree.new()
	world.fallen_trees_root.add_child(ft)
	ft.setup("spruce", f_pos, Vector3.ONE, 0.0, Vector3(0.92, 0.0, -0.38).normalized(), true, gen)

	if world.world_hud != null:
		world.world_hud.show_harvest_progress("Fichte", 3, 7, "Kerbe", 5.0)
	await _wait_frames(18)
	var abs_out := ProjectSettings.globalize_path(OUT_DIR.path_join("Umbrakar_Phase3_E6_Abbau-Kerbe-Risse.png"))
	root.get_texture().get_image().save_png(abs_out)
	print("SAVED: " + abs_out)

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	quit(0)
