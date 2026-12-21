extends SceneTree

## Mess-Skript fuer Phase 3 (Etappe 0 Vorher / Etappe 1 & 7 Nachher).
## Erfasst Ladezeit, Chunks, Cache, FPS, DrawCalls, statischen Speicher sowie feste Testorte.

const SEED_STR := "482917305"
const TEST_BASE := "user://test_metrics_phase3"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var ts := Time.get_datetime_string_from_system(false, true)
	print("=== UMBRAKAR PHASE 3 METRIKEN (Seed %s, %s UTC) ===" % [SEED_STR, ts])
	root.size = Vector2i(1280, 720)

	var gen := TerrainGenerator.new(SEED_STR)
	var sp := gen.find_spawn_position()
	var ent := gen.get_hollow_entrance_pos()
	var gm_near := gen.gigant_mountain.find_nearest(Vector2i.ZERO, 3)
	print("Spawn: (%.1f, %.1f, %.1f)" % [sp.x, sp.y, sp.z])
	print("Hollow-Eingang: (%.1f, %.1f, %.1f)" % [ent.x, ent.y, ent.z])
	if not gm_near.is_empty():
		print("Gigant-Berg: Chunk %s, Center (%.0f, %.0f)" % [str(gm_near["chunk"]), float(gm_near.get("center_wx", 0.0)), float(gm_near.get("center_wz", 0.0))])

	var biome_ids := [
		TerrainGenerator.BIOME_SHORE,
		TerrainGenerator.BIOME_PLAINS,
		TerrainGenerator.BIOME_FOREST,
		TerrainGenerator.BIOME_BEECH_FOREST,
		TerrainGenerator.BIOME_MOUNTAIN,
		TerrainGenerator.BIOME_GLIMMER,
		TerrainGenerator.BIOME_FUTURO,
		TerrainGenerator.BIOME_CRYSTAL_SHORE,
		TerrainGenerator.BIOME_ASH_FOREST,
	]
	var cmap: Dictionary = (gen.get_script() as Script).get_script_constant_map()
	if cmap.has("BIOME_SAND_MOUNTAIN"):
		biome_ids.append(int(cmap["BIOME_SAND_MOUNTAIN"]))
	if cmap.has("BIOME_DWARF_FOREST"):
		biome_ids.append(int(cmap["BIOME_DWARF_FOREST"]))

	print("--- Testorte je Biom ---")
	for bid in biome_ids:
		var r := gen.find_nearest_biome(0.0, 0.0, bid, 2000)
		var bname := TerrainGenerator.get_biome_name(bid)
		if bool(r.get("found", false)):
			var p: Vector3 = r["pos"]
			print("  [%2d] %-20s -> (%.1f, %.1f, %.1f)" % [bid, bname, p.x, p.y, p.z])
		else:
			print("  [%2d] %-20s -> NICHT GEFUNDEN" % [bid, bname])

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	for preset_cfg in [["Mittel", 8], ["Hoch", 12], ["Ultra", 16]]:
		var p_name: String = str(preset_cfg[0])
		var p_rad: int = int(preset_cfg[1])
		var world := scene.instantiate()
		root.add_child(world)
		world.player.mouse_captured_enabled = false
		var t0 := Time.get_ticks_msec()
		world.load_world({"id": "metrics-" + p_name.to_lower(), "name": "Metrics " + p_name, "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, p_rad)
		var t_init_ms := Time.get_ticks_msec() - t0
		if world.has_method("_finish_world_preload"):
			world._finish_world_preload()
		world.player.set_physics_process(false)
		world.chunk_manager.update_player_position(sp, Vector3(0.0, 0.0, -1.0))
		await _wait_frames(35)
		var loaded := int(world.chunk_manager.get_loaded_chunk_count())
		var pending := int(world.chunk_manager.get_pending_count())
		var vis := int(world.chunk_manager.get_visible_chunk_count()) if world.chunk_manager.has_method("get_visible_chunk_count") else loaded
		var hid := int(world.chunk_manager.get_cached_hidden_chunk_count()) if world.chunk_manager.has_method("get_cached_hidden_chunk_count") else 0
		var mem_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
		var fps := float(Performance.get_monitor(Performance.TIME_FPS))
		var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		print("[METRIC] Preset=%-6s Radius=%2d | InitMs=%4d | Loaded=%3d Vis=%3d Hid=%3d Pending=%3d | FPS=%5.1f | DrawCalls=%4d | StaticMemMB=%6.1f" % [
			p_name, p_rad, t_init_ms, loaded, vis, hid, pending, fps, dc, mem_mb
		])
		world.chunk_manager.shutdown()
		world.queue_free()
		await _wait_frames(3)

	print("=== ENDE METRIKEN ===")
	quit(0)
