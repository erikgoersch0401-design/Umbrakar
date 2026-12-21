extends SceneTree

## Live-Screenshot-Capture fuer Etappe 5 (Orvex-Kaverne, Faust-Hoehle, 7 Erze & 6 Hoehlenschaetze).

const OreCatalogRef := preload("res://scripts/world/OreCatalog.gd")
const CaveTreasureCatalogRef := preload("res://scripts/world/CaveTreasureCatalog.gd")

const SEED_STR := "482917305"
const TEST_BASE := "user://test_cap_p3_e5"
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
	world.load_world({"id": "cap-p3-e5", "name": "Hollow E5", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 6)
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()
	world.player.set_physics_process(false)
	var gen := TerrainGenerator.new(SEED_STR)

	# 1) Orvex-Kaverne (real generiert + warme/blaue Beleuchtung + Showcase-Erze)
	var ov := gen.find_orvex_cavern(0.0, 0.0, 900)
	var ov_pos: Vector3 = ov.get("pos", Vector3(120.0, 24.0, 120.0))
	ov_pos.y += 1.8
	world.player.set_spawn_state(ov_pos, 0.35, -0.10, 0)
	world.player.set_fly_mode(true)
	var ov_c := ChunkManager.world_to_chunk(ov_pos)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			world.chunk_manager.ensure_chunk_collision_sync(ov_c + Vector2i(dx, dz))
	var light1 := OmniLight3D.new()
	light1.position = ov_pos + Vector3(0.0, 3.0, -4.0)
	light1.light_color = Color(0.55, 0.85, 1.0)
	light1.light_energy = 4.2
	light1.omni_range = 34.0
	world.add_child(light1)
	var ores: Array[String] = OreCatalogRef.get_all_ores()
	for i in ores.size():
		var om := MeshInstance3D.new()
		om.mesh = OreCatalogRef.build_ore_vein_mesh(ores[i])
		om.scale = Vector3.ONE * 1.4
		om.position = ov_pos + Vector3(float(i - 3) * 1.65, -1.6, -5.8)
		world.add_child(om)
	var trs: Array[String] = CaveTreasureCatalogRef.get_all_treasures()
	for i in trs.size():
		var tm := MeshInstance3D.new()
		tm.mesh = CaveTreasureCatalogRef.build_treasure_mesh(trs[i])
		tm.position = ov_pos + Vector3(float(i - 2.5) * 1.9, -1.6, -8.2)
		world.add_child(tm)
	world.chunk_manager.update_player_position(ov_pos, Vector3(-sin(0.35), 0.0, -cos(0.35)))
	await _wait_frames(18)
	var out1 := ProjectSettings.globalize_path(OUT_DIR.path_join("Umbrakar_Phase3_E5_Orvex-Hoehle.png"))
	root.get_texture().get_image().save_png(out1)
	print("SAVED: " + out1)

	# 2) Faust-Hoehle (real generiert)
	var fa := gen.find_faust_cave(0.0, 0.0, 600)
	var fa_pos: Vector3 = fa.get("pos", gen.get_hollow_entrance_pos() + Vector3(0.0, -34.0, 0.0))
	fa_pos.y += 1.4
	light1.position = fa_pos + Vector3(0.0, 2.2, -3.0)
	light1.light_color = Color(0.96, 0.80, 0.56)
	world.player.set_spawn_state(fa_pos, 0.25, -0.08, 0)
	var fa_c := ChunkManager.world_to_chunk(fa_pos)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			world.chunk_manager.ensure_chunk_collision_sync(fa_c + Vector2i(dx, dz))
	world.chunk_manager.update_player_position(fa_pos, Vector3(-sin(0.25), 0.0, -cos(0.25)))
	await _wait_frames(18)
	var out2 := ProjectSettings.globalize_path(OUT_DIR.path_join("Umbrakar_Phase3_E5_Faust-Erze.png"))
	root.get_texture().get_image().save_png(out2)
	print("SAVED: " + out2)

	world.chunk_manager.shutdown()
	world.queue_free()
	await _wait_frames(2)
	quit(0)
