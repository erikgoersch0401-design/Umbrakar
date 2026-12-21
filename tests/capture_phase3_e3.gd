extends SceneTree

## Live-Screenshot-Capture fuer Etappe 3 (Zwergenwald-Baeume, Baumzustaende & Boden-Assets als echte Meshes).

const SEED_STR := "482917305"
const TEST_BASE := "user://test_cap_p3_e3"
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
	world.load_world({"id": "cap-p3-e3", "name": "Hollow E3", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 6)
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()
	world.player.set_physics_process(false)
	world.weather_system.apply_weather("Klar")
	world.day_night.set_time_state(11.0 / 24.0, 1)

	# Showcase-Buehne im offenen Bereich ueber dem Boden (damit alle 9+5 Silhouetten glasklar sichtbar sind)
	var stage_root := Node3D.new()
	stage_root.position = Vector3(0.0, 155.0, 0.0)
	world.add_child(stage_root)

	var floor_mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(56.0, 30.0)
	floor_mi.mesh = plane
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.24, 0.30, 0.20)
	fmat.roughness = 0.94
	floor_mi.material_override = fmat
	stage_root.add_child(floor_mi)

	var trees := ["dwarf_oak", "dwarf_birch", "dwarf_pine", "ancient_gnarled", "burned_tree", "decayed_tree", "stump", "fallen_log", "root_cluster"]
	for i in trees.size():
		var mi := MeshInstance3D.new()
		mi.mesh = HollowFoliage.get_tree_mesh(trees[i])
		mi.position = Vector3(float(i - 4) * 5.2, 0.0, -3.5)
		stage_root.add_child(mi)

	var grounds := ["mushroom_cluster", "moss_patch", "fallen_leaves", "twigs", "dry_shrub"]
	for i in grounds.size():
		var gmi := MeshInstance3D.new()
		gmi.mesh = HollowFoliage.get_ground_mesh(grounds[i])
		gmi.scale = Vector3.ONE * 2.2
		gmi.position = Vector3(float(i - 2) * 4.8, 0.0, 3.2)
		stage_root.add_child(gmi)

	world.player.set_spawn_state(Vector3(0.0, 161.0, 14.5), 0.0, -0.22, 0)
	world.player.set_fly_mode(true)
	await _wait_frames(12)
	var abs_out := ProjectSettings.globalize_path(OUT_DIR.path_join("Umbrakar_Phase3_E3_Baumzustaende-Assets.png"))
	root.get_texture().get_image().save_png(abs_out)
	print("SAVED: " + abs_out)

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	quit(0)
