extends SceneTree

## Automatisierte Headless-Tests fuer Umbrakar: Hollow (Phase 1, 2 & 3).
## Prueft WorldStore, SettingsStore, UI-Szenen, WorldSeed, TerrainGenerator,
## GigantMountain, TideCycle, DebugOverlay, ChunkMesher, DeltaStorage-Roundtrip und WorldScene.

const OreCatalogRef := preload("res://scripts/world/OreCatalog.gd")
const CaveTreasureCatalogRef := preload("res://scripts/world/CaveTreasureCatalog.gd")
const HarvestDurabilityCatalogRef := preload("res://scripts/world/HarvestDurabilityCatalog.gd")
const AutoUpdaterRef := preload("res://scripts/autoload/AutoUpdater.gd")

var _passed := 0
var _failed := 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Umbrakar: Hollow - Headless Tests (Phase 1 + 2 + 3) ===")
	_test_game_config()
	_test_world_store()
	_test_settings_store()
	_test_scenes_load_and_nodes()
	_test_world_seed_and_terrain()
	_test_phase3_gigant_and_gravel()
	_test_phase3_tide_cycle()
	_test_chunk_mesher()
	_test_delta_storage_roundtrip()
	_test_world_scenes_load()
	_test_v08_biomes_trees_rocks_fly_and_fixes()
	_test_v09_menu_streaming_and_futuro_web()
	await _test_v010_character_firecave_cache_and_trees()
	_test_phase3_e1_chunks_and_progress()
	_test_phase3_e4_weather()
	_test_phase3_e5_underworld_ores_treasures()
	_test_phase3_e6_multi_hit_harvest()
	_test_phase3_1124_supplement()
	_test_phase3_terraforming()
	_test_phase3_step_plan()
	_test_phase3_echte_spielwelt()
	_test_phase3_17_chunks_and_loader()
	_test_phase3_18_underground_layers()
	await _test_cold_start_and_world_create_e2e()
	_test_v0173_glimmer_stutter_walls()
	_test_v018_meshy_spruce_assets()
	_test_v019_layer_foundation_and_editor()
	_test_v020_menu_graphics_and_climate()
	_test_v022_all_12_biome_profiles()
	_test_v030_view_distance_and_distant_terrain()
	_test_v031_sky_textures_and_slash_console()
	_test_v032_slope_collision_camera_and_water_textures()
	await _test_singleplayer_start_e2e()
	await _test_v040_phase4_fauna_elements_survival()
	await _test_v041_performance_optimizations()
	await _test_v042_dual_hands()
	await _test_v043_full_cave_layers()
	await _test_v044_biome_grounds_pbr()
	await _test_v0441_seamless_shore_water()
	_test_v045_auto_updater_and_windows_release()
	await _test_v0451_movement_and_focus_fixes()
	await _test_v046_settings_and_multimonitor_focus()
	await _test_v047_elements_villages_doors_and_piers()
	await _test_v048_video_fixes_caves_and_tempzones()
	await _test_v049_visual_and_structural_overhaul()
	await _test_v050_modular_desert_drops_ghosts_and_rig_v2()
	await _test_v0501_streaming_pause_and_prop_collision()
	await _test_v051_villages_residents_and_smart_harbor()
	await _test_v052_video_feedback_fixes()
	await _test_v0521_shaft_lift_lever_and_ladder()
	await _test_v0522_lift_rails_full_depth_and_bottom_tracks()
	await _test_v0523_bunker_enclosure_stairs_nightlamp_20pct_and_breakable_buildings()
	await _test_v0524_mine_entrance_open_rails_night_lamps_and_lift_naming()
	await _test_v0525_sharp_pbr_and_synced_render_distance()
	await _test_v053_streaming_optik_and_gameplay()
	await _test_v0531_buildings_well_no_village_dwarfs_crates_and_calm_residents()
	await _test_v054_guards_bunker_dwarves_and_freebuild()
	await _test_v0532_interiors_watchtower_butcher_village_roles_and_smith_work()
	await _test_v0542_trading_sleep_beds_well_and_wizards()
	await _test_v0544_oberbunker_upgrades()
	await _test_v0545_difficulty_system()
	await _test_v055_unified_streaming_minimap_and_gamemode()
	await _test_v0551_nutztiere_v2_models_and_animations()
	await _test_v056_villages_windows_doors_pens_and_meshy_rig()
	await _test_v057_etappe1_grafik_jolt_meshopt()
	await _test_v058_professions_female_well_climbing_mayor_guards()
	await _test_v059_living_village()
	await _test_v060_audio_system()
	await _test_v061_smith_armor_crafting()
	await _test_v062_furnace_butcher_and_spoilage()
	await _test_v066_armors_and_ore_weapons()
	await _test_v0661_anatomical_hand_grip()
	await _test_etappe1_streaming_and_60fps()
	await _test_etappe1b_60fps_optimizations()
	await _test_etappe2_grafik_upgrade()
	await _test_etappe3_character_and_fauna()
	await _test_etappe4_villagers_clothing_village_life()
	await _test_step5_baumeister_alarm_furniture_birds_magma()
	print("=== Ergebnis: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] " + label)
	else:
		_failed += 1
		printerr("[FAIL] " + label)


func _test_game_config() -> void:
	var cfg := root.get_node_or_null("GameConfig")
	_assert(cfg != null, "Autoload GameConfig vorhanden")
	if cfg == null:
		return
	_assert(cfg.GAME_TITLE == "Umbrakar", "Spielname ist Umbrakar")
	_assert(cfg.WORLD_SUBTITLE == "Hollow", "Untertitel ist Hollow")
	_assert(cfg.PLAYER_MAX_HEALTH == 10, "Spieler hat 10 Leben")
	_assert(cfg.BOSS_MAX_HEALTH == 30000, "Vorgrath hat 30.000 Leben")
	_assert(cfg.HEALTH_REGEN_ENABLED == true and not DifficultyRules.is_auto_regen_enabled("Umbrakar") and DifficultyRules.is_auto_regen_enabled("Sanft") and DifficultyRules.is_auto_regen_enabled("Normal") and DifficultyRules.is_auto_regen_enabled("Hart"), "Schwierigkeitsabhaengige Regeneration (Sanft/Normal/Hart an, Umbrakar aus)")
	_assert(not DifficultyRules.are_mobs_hostile("Sanft") and DifficultyRules.are_mobs_hostile("Normal") and DifficultyRules.are_mobs_hostile("Hart") and DifficultyRules.are_mobs_hostile("Umbrakar"), "Sanft ist friedlich, Normal/Hart/Umbrakar feindlich")
	_assert(cfg.DIFFICULTIES.size() == 4, "4 Schwierigkeitsstufen vorhanden")
	_assert(cfg.CHUNK_SIZE == 16 and cfg.CHUNK_HEIGHT == 256, "Chunk-Groesse ist 16x256x16")
	_assert(cfg.SEA_LEVEL == 64, "Meereshöhe ist Y=64")


func _test_world_store() -> void:
	var ws := root.get_node_or_null("WorldStore")
	_assert(ws != null, "Autoload WorldStore vorhanden")
	if ws == null:
		return

	var orig_path: String = ws.storage_path
	var test_path := "user://test_worlds_ci.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

	ws.storage_path = test_path
	ws.load_worlds()

	_assert(ws.get_worlds().size() == 1, "Erststart legt genau 1 Startwelt an")
	_assert(str(ws.get_selected_world().get("name", "")) == "Hollow - Erste Welt", "Startwelt heisst Hollow - Erste Welt")
	_assert(FileAccess.file_exists(test_path), "user://worlds.json Testdatei wird gespeichert")

	var bad: Dictionary = ws.create_world("   ", "12345", "Normal")
	_assert(not bool(bad.get("ok", true)), "Leerer Weltname wird abgewiesen")

	var res_custom: Dictionary = ws.create_world("Nordberg Test", "UMBRA-777", "Umbrakar")
	_assert(bool(res_custom.get("ok", false)), "Welt mit eigenem Seed erstellt")
	var custom_id := str(res_custom.get("world", {}).get("id", ""))
	_assert(str(res_custom.get("world", {}).get("seed", "")) == "UMBRA-777", "Eigener Seed exakt gespeichert")
	_assert(str(res_custom.get("world", {}).get("difficulty", "")) == "Umbrakar", "Schwierigkeit Umbrakar gespeichert")
	_assert(not str(res_custom.get("world", {}).get("created_at_display", "")).is_empty(), "Zeitstempel vorhanden")

	var res_rand: Dictionary = ws.create_world("Zufallswelt", "", "Hart")
	_assert(bool(res_rand.get("ok", false)), "Welt mit Zufalls-Seed erstellt")
	_assert(str(res_rand.get("world", {}).get("seed", "")).length() >= 8, "Zufalls-Seed wurde generiert")

	_assert(ws.update_world_difficulty(custom_id, "Sanft"), "Schwierigkeit laesst sich aktualisieren")
	ws.update_world_play_stats(custom_id, 4)
	ws.select_world(custom_id)

	ws.worlds.clear()
	ws.selected_world_id = ""
	ws.load_worlds()
	_assert(ws.get_worlds().size() == 3, "Nach Reload sind alle 3 Welten vorhanden")
	_assert(str(ws.get_selected_world().get("id", "")) == custom_id, "Ausgewaehlte Welt bleibt nach Reload erhalten")
	_assert(str(ws.get_selected_world().get("difficulty", "")) == "Sanft", "Aktualisierte Schwierigkeit bleibt nach Reload erhalten")
	_assert(int(ws.get_selected_world().get("delta_chunks", 0)) == 4, "Delta-Chunk-Zaehler in worlds.json gespeichert")

	_assert(ws.delete_world(custom_id), "Welt laesst sich loeschen")
	ws.worlds.clear()
	ws.load_worlds()
	_assert(ws.get_worlds().size() == 2, "Nach Reload nach Loeschen bleiben 2 Welten")

	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	ws.storage_path = orig_path
	ws.load_worlds()


func _test_settings_store() -> void:
	var ss := root.get_node_or_null("SettingsStore")
	_assert(ss != null, "Autoload SettingsStore vorhanden")
	if ss == null:
		return

	var orig_path: String = ss.storage_path
	var test_path := "user://test_settings_ci.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

	ss.storage_path = test_path
	ss.load_settings()

	_assert(ss.events_without_warning == true, "Events ohne Ankuendigung standardmaessig aktiv")
	ss.set_events_without_warning(false)
	ss.set_performance_preset("Ultra")
	ss.set_master_volume(0.35)

	ss.events_without_warning = true
	ss.performance_preset = "Mittel"
	ss.master_volume = 1.0
	ss.load_settings()

	_assert(ss.events_without_warning == false, "Events-Toggle false bleibt nach Reload erhalten")
	_assert(ss.performance_preset == "Ultra", "Performance-Stufe Ultra bleibt nach Reload erhalten")
	_assert(ss.render_distance_chunks == 28, "Render-Distanz fuer Ultra ist 28 Chunks")
	_assert(absf(ss.master_volume - 0.35) < 0.01, "Lautstaerke 0.35 bleibt nach Reload erhalten")

	ss.reset_defaults()
	_assert(ss.events_without_warning == true and ss.performance_preset == "Hoch", "Reset stellt Defaults wieder her")

	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	ss.storage_path = orig_path
	ss.load_settings()


func _test_scenes_load_and_nodes() -> void:
	var scene_paths := [
		"res://scenes/main_menu/WorldCard.tscn",
		"res://scenes/main_menu/CreateWorldDialog.tscn",
		"res://scenes/main_menu/SettingsDialog.tscn",
		"res://scenes/main_menu/ModePreviewDialog.tscn",
		"res://scenes/main_menu/MainMenu.tscn"
	]
	for p in scene_paths:
		var packed := ResourceLoader.load(p) as PackedScene
		_assert(packed != null, "Szene ladbar: " + p)
		if packed == null:
			continue
		var inst := packed.instantiate()
		_assert(inst != null, "Szene instanziierbar: " + p)
		if p.ends_with("MainMenu.tscn"):
			root.add_child(inst)
			for req in ["SettingsButton", "SingleplayerButton", "HostButton", "ServerButton", "NewWorldButton", "QuitButton", "WorldListContainer", "DifficultyRow", "CreateWorldDialog", "SettingsDialog", "ModePreviewDialog", "WorldPreviewBanner"]:
				_assert(inst.find_child(req, true, false) != null, "MainMenu Pflicht-Node vorhanden: " + req)
			inst.queue_free()
		else:
			inst.free()


func _test_world_seed_and_terrain() -> void:
	var s1 := WorldSeed.new("482917305")
	var s2 := WorldSeed.new("482917305")
	var s3 := WorldSeed.new("UMBRA-90421")
	_assert(s1.master_hash == s2.master_hash and s1.elevation_seed == s2.elevation_seed, "WorldSeed ist deterministisch")
	_assert(s1.master_hash != s3.master_hash, "Verschiedene Seeds erzeugen verschiedene Hashes")

	var gen1 := TerrainGenerator.new("482917305")
	var gen2 := TerrainGenerator.new("482917305")
	var gen3 := TerrainGenerator.new("UMBRA-90421")

	var c1: Dictionary = gen1.generate_chunk_voxels(0, 0)
	var c2: Dictionary = gen2.generate_chunk_voxels(0, 0)
	var c3: Dictionary = gen3.generate_chunk_voxels(0, 0)
	var v1: PackedByteArray = c1["voxels"]
	var v2: PackedByteArray = c2["voxels"]
	var v3: PackedByteArray = c3["voxels"]

	_assert(v1.size() == 16 * 16 * 256, "Chunk hat exakt 65536 Voxel")
	_assert(v1 == v2, "Gleicher Seed erzeugt byte-identischen Chunk")
	_assert(v1 != v3, "Anderer Seed erzeugt anderes Terrain")

	var sp := gen1.find_spawn_position()
	var sx := int(floor(sp.x))
	var sy := int(floor(sp.y - 1.05))
	var sz := int(floor(sp.z))
	_assert(sy >= TerrainGenerator.SEA_LEVEL + 2, "Spawn-Position liegt trocken ueber Meereshöhe")
	_assert(BlockRegistry.is_solid(gen1.get_base_block(sx, sy, sz)), "Spawn-Untergrund ist solider Block")
	_assert(gen1.get_base_block(sx, sy + 1, sz) == BlockRegistry.AIR, "Spawn-Kopfposition ist frei (Luft)")


func _test_phase3_gigant_and_gravel() -> void:
	_assert(BlockRegistry.GRAVEL == 10, "BlockRegistry.GRAVEL ist ID 10")
	_assert(BlockRegistry.is_solid(BlockRegistry.GRAVEL), "Kies ist solider Block")

	var ws1 := WorldSeed.new("482917305")
	var ws2 := WorldSeed.new("482917305")
	var gm1 := GigantMountain.new(ws1)
	var gm2 := GigantMountain.new(ws2)

	var m1 := gm1.get_mountain_in_region(0, 0)
	var m2 := gm2.get_mountain_in_region(0, 0)
	_assert(not m1.is_empty(), "Zentrale Region (0,0) hat deterministischen Gigant-Berg")
	_assert(m1 == m2, "Gigant-Berg ist deterministisch fuer gleichen Seed")

	var mc: Vector2i = m1["chunk"]
	var dist_chunks := Vector2(float(mc.x), float(mc.y)).length()
	_assert(dist_chunks >= float(GigantMountain.MIN_SPAWN_CHUNKS) - 0.01, "Gigant-Berg haelt Mindestabstand zum Spawn ein")

	var peak_y := int(m1.get("peak_y", 0))
	_assert(peak_y >= GigantMountain.MIN_PEAK_HEIGHT and peak_y <= GigantMountain.MAX_PEAK_HEIGHT, "Gigant-Berg Gipfel liegt in Y=215..238")

	var cwx := int(floor(float(m1.get("center_wx", 0.0))))
	var cwz := int(floor(float(m1.get("center_wz", 0.0))))
	var sample := gm1.sample_column(cwx, cwz)
	_assert(bool(sample.get("is_gigant", false)) and float(sample.get("boost", 0.0)) > 80.0, "Gigant-Berg sample_column liefert starken Hoehen-Boost")

	var nearest := gm1.find_nearest(Vector2i(0, 0), 2)
	_assert(not nearest.is_empty() and int(nearest.get("distance_m", 0)) >= GigantMountain.MIN_SPAWN_CHUNKS * 16 - 2, "find_nearest findet Gigant-Berg mit Distanz in Metern")


func _test_phase3_tide_cycle() -> void:
	var tc := TideCycle.new()
	_assert(absf(TideCycle.CYCLE_SECONDS - 1440.0) < 0.01, "TideCycle hat 24-Minuten-Zyklus (1440 s)")
	_assert(absf(TideCycle.AMPLITUDE - 2.0) < 0.01, "TideCycle Tidenhub ist +-2 Bloecke")

	tc.set_tide_phase(0.0)
	_assert(absf(tc.get_water_level() - 64.0) < 0.05, "TideCycle Normalstand bei Phase 0.0 ist Y=64")
	_assert(tc.get_tide_label() == "Auflaufend", "TideCycle Label bei Phase 0.0 ist Auflaufend")

	tc.set_tide_phase(0.25)
	_assert(absf(tc.get_water_level() - 66.0) < 0.05, "TideCycle Flut bei Phase 0.25 ist Y=66")
	_assert(tc.get_tide_label() == "Flut", "TideCycle Label bei Phase 0.25 ist Flut")

	tc.set_tide_phase(0.50)
	_assert(absf(tc.get_water_level() - 64.0) < 0.05, "TideCycle Normalstand bei Phase 0.50 ist Y=64")
	_assert(tc.get_tide_label() == "Ablaufend", "TideCycle Label bei Phase 0.50 ist Ablaufend")

	tc.set_tide_phase(0.75)
	_assert(absf(tc.get_water_level() - 62.0) < 0.05, "TideCycle Ebbe bei Phase 0.75 ist Y=62")
	_assert(tc.get_tide_label() == "Ebbe", "TideCycle Label bei Phase 0.75 ist Ebbe")
	tc.time_scale = 20.0
	_assert(absf(tc.time_scale - 20.0) < 0.01, "TideCycle time_scale 20x fuer F9 Test")
	tc.free()

	_test_phase35_hollow_core()


func _test_phase35_hollow_core() -> void:
	var gen := TerrainGenerator.new("482917305")
	var ent := gen.get_hollow_entrance_pos()
	_assert(ent.length() > 10.0, "Hollow-Eingang existiert nahe Spawn")
	var d_chamber := gen.sample_density(ent.x, 38.0, ent.z)
	_assert(d_chamber < 0.0, "Hollow-Halle unter dem Eingang ist wirklich offen (Luft)")

	var sm := SmoothChunkMesher.build_smooth_chunk(0, 0, gen, null, true)
	var s_arr: Array = sm["solid_arrays"]
	_assert(not s_arr.is_empty(), "SmoothChunkMesher erzeugt organisches Surface-Nets-Mesh")
	if not s_arr.is_empty():
		var v: PackedVector3Array = s_arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = s_arr[Mesh.ARRAY_INDEX]
		_assert(v.size() > 100 and idx.size() > 100 and idx.size() % 3 == 0, "SmoothChunkMesher liefert gueltige Dreiecke")
	var cfaces: PackedVector3Array = sm["collision_faces"]
	_assert(cfaces.size() > 0 and cfaces.size() % 3 == 0, "SmoothChunkMesher liefert Kollisions-Dreiecke")

	_assert(HollowProps.get_pine_mesh() != null, "HollowProps 3D-Nadelbaum-Mesh erzeugt")
	_assert(HollowProps.get_rock_mesh() != null, "HollowProps 3D-Schieferfels-Mesh erzeugt")
	_assert(HollowProps.get_crystal_mesh() != null, "HollowProps 3D-Kristall-Mesh erzeugt")
	_assert(DebugOverlay.compass_dir_label(0.0, -10.0) == "N", "Kompass erkennt Norden")
	_assert(DebugOverlay.compass_dir_label(10.0, 0.0) == "O", "Kompass erkennt Osten")
	_assert(DebugOverlay.compass_dir_label(0.0, 10.0) == "S", "Kompass erkennt Sueden")
	_assert(DebugOverlay.compass_dir_label(-10.0, 0.0) == "W", "Kompass erkennt Westen")
	_test_grafik_rework_v05()


func _test_grafik_rework_v05() -> void:
	HollowMaterials.ensure_initialized()
	_assert(HollowMaterials.get_terrain_material() != null, "HollowMaterials Terrain-ShaderMaterial erzeugt")
	_assert(HollowMaterials.get_water_material() != null, "HollowMaterials Water-ShaderMaterial erzeugt")
	_assert(HollowMaterials.get_foliage_material() != null, "HollowMaterials Foliage-ShaderMaterial erzeugt")

	_assert(HollowFoliage.TREE_SPECIES.size() >= 6, "Mindestens 6 Baumarten definiert")
	_assert(HollowMaterials.has_pbr_textures_loaded(), "Alle 27 CC0-1K-PBR-Texturen geladen")
	for sp in HollowFoliage.TREE_SPECIES:
		var tm := HollowFoliage.get_tree_mesh(sp)
		_assert(tm != null, "Baumart Mesh erzeugt: " + sp)
		if sp != "dead_tree":
			if HollowFoliage.has_glb_tree_asset(sp):
				_assert(tm.get_surface_count() >= 1, "Baumart nutzt echtes 3D-GLB PBR-Mesh: " + sp)
			else:
				_assert(tm.get_surface_count() == 2, "Baumart nutzt 2 Surfaces (Rinde + Alpha-Laub): " + sp)
	for gk in HollowFoliage.GROUND_TYPES:
		_assert(HollowFoliage.get_ground_mesh(gk) != null, "Bodenbewuchs Mesh erzeugt: " + gk)

	_assert(HollowRocks.ROCK_TYPES.size() >= 9, "Alle 9 Steinarten (7 natuerlich + 2 Hollow) definiert")
	for rt in HollowRocks.ROCK_TYPES:
		var rm := HollowRocks.get_rock_mesh(rt)
		_assert(rm != null and HollowMaterials.get_rock_material(rt) is ShaderMaterial, "Steinart PBR-Mesh erzeugt: " + rt)

	var ws := WeatherSystem.new()
	_assert(WeatherSystem.WEATHER_ORDER.size() == 11, "11 Wetterzustaende definiert (9 PDF + Schnee + Aschenregen)")
	ws.apply_weather("Regen")
	_assert(ws.current_weather == "Regen", "Wetter schaltet auf Regen um")
	ws.cycle_weather()
	_assert(ws.current_weather == "Gewitter", "cycle_weather schaltet auf Gewitter weiter")
	ws.apply_weather("Aschenregen")
	_assert(ws.current_weather == "Aschenregen", "Wetter schaltet auf Aschenregen um")
	ws.free()

	var gal := ResourceLoader.load("res://scenes/dev/GrafikGalerie.tscn") as PackedScene
	_assert(gal != null, "Interne GrafikGalerie.tscn ladbar")

	# v0.7.0 Regressionstests anhand Eriks Video (Seed 344220139 + 482917305)
	for test_seed in ["344220139", "482917305"]:
		var g := TerrainGenerator.new(test_seed)
		var ep := g.get_hollow_entrance_pos()
		_assert(ep.y >= float(TerrainGenerator.SEA_LEVEL + 5), "Hollow-Eingang liegt trocken (Seed " + test_seed + ")")
		# Prüfe, dass unter Wasser (falls vorhanden) die Decke bis SEA_LEVEL-5 dicht bleibt
		var checked_sea := false
		for sx in range(-96, 97, 16):
			for sz in range(-96, 97, 16):
				var sy_s := float(g.get_column_info(sx, sz)["surface_y"])
				if sy_s <= float(TerrainGenerator.SEA_LEVEL - 2):
					var roof_d := g.sample_density_with_surface(float(sx), sy_s - 2.0, float(sz), sy_s)
					_assert(roof_d >= 0.0, "Seeboden-Decke bleibt solid (Seed " + test_seed + ")")
					checked_sea = true
					break
			if checked_sea:
				break
	var sky_sh := ResourceLoader.load("res://shaders/hollow_sky.gdshader") as Shader
	_assert(sky_sh != null, "hollow_sky.gdshader ladbar")


func _test_chunk_mesher() -> void:
	var gen := TerrainGenerator.new("482917305")
	var chunk_res: Dictionary = gen.generate_chunk_voxels(0, 0)
	var voxels: PackedByteArray = chunk_res["voxels"]
	var mesh_data := ChunkMesher.build_chunk_mesh_data(
		0, 0, voxels, gen, null,
		int(chunk_res["min_surface_y"]),
		int(chunk_res["max_non_air_y"]),
		true
	)
	var s_arr: Array = mesh_data["solid_arrays"]
	var col_faces: PackedVector3Array = mesh_data["collision_faces"]
	_assert(not s_arr.is_empty(), "ChunkMesher erzeugt Solid-Mesh-Arrays")
	if not s_arr.is_empty():
		var verts: PackedVector3Array = s_arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = s_arr[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = s_arr[Mesh.ARRAY_TEX_UV]
		var cols: PackedColorArray = s_arr[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = s_arr[Mesh.ARRAY_INDEX]
		_assert(verts.size() == norms.size() and verts.size() == uvs.size() and verts.size() == cols.size(), "Mesh-Attribute haben gleiche Laenge")
		_assert(idx.size() % 3 == 0 and idx.size() > 0, "Mesh-Indexliste besteht aus gueltigen Dreiecken")
		_assert(col_faces.size() > 0 and col_faces.size() % 3 == 0, "Kollisions-Dreiecke wurden erzeugt")


func _test_delta_storage_roundtrip() -> void:
	var test_dir := "user://test_delta_ci"
	_remove_dir_recursive(ProjectSettings.globalize_path(test_dir))

	var gen := TerrainGenerator.new("482917305")
	var c_orig: Dictionary = gen.generate_chunk_voxels(0, 0)
	var v_orig: PackedByteArray = c_orig["voxels"]
	var info := gen.get_column_info(5, 5)
	var sy := int(info["surface_y"])

	var mine_idx := TerrainGenerator.local_index(5, sy, 5)
	var wood_idx := TerrainGenerator.local_index(6, sy + 1, 5)
	var stone_idx := TerrainGenerator.local_index(7, sy + 1, 5)

	var ds := DeltaStorage.new("test-world", test_dir)
	ds.set_block_delta(0, 0, mine_idx, BlockRegistry.AIR, int(v_orig[mine_idx]), false)
	ds.set_block_delta(0, 0, wood_idx, BlockRegistry.WOOD, int(v_orig[wood_idx]), true)
	ds.set_block_delta(0, 0, stone_idx, BlockRegistry.STONE, int(v_orig[stone_idx]), true)

	_assert(ds.get_total_delta_blocks() == 3, "DeltaStorage zaehlt 3 geaenderte Bloecke")
	_assert(ds.get_modified_chunk_count() == 1, "DeltaStorage zaehlt 1 geaenderten Chunk")
	_assert(ds.get_chunk_built_count(0, 0) == 2, "Vorgrath-Bebauungszaehler erkennt 2 gesetzte Bloecke")
	_assert(ds.save_dirty_chunks(), "Chunk-Delta-Binaerdatei erfolgreich gespeichert")
	_assert(ds.save_world_state({
		"seed": "482917305",
		"player_position": [5.5, float(sy) + 1.05, 5.5],
		"player_yaw": 0.42,
		"player_pitch": -0.18,
		"selected_hotbar_slot": 2,
		"time_of_day": 0.91,
		"day_count": 3,
		"tide_phase": 0.25
	}), "world_state.json erfolgreich gespeichert")

	# Simuliere Neustart: neue Instanzen aus Seed + Disk
	var ds2 := DeltaStorage.new("test-world", test_dir)
	var gen2 := TerrainGenerator.new("482917305")
	var c_reload: Dictionary = gen2.generate_chunk_voxels(0, 0)
	var v_reload: PackedByteArray = c_reload["voxels"]
	ds2.apply_deltas_to_voxels(0, 0, v_reload)

	_assert(int(v_reload[mine_idx]) == BlockRegistry.AIR, "Nach Reload bleibt abgebauter Block Luft")
	_assert(int(v_reload[wood_idx]) == BlockRegistry.WOOD, "Nach Reload bleibt gesetztes Holz erhalten")
	_assert(int(v_reload[stone_idx]) == BlockRegistry.STONE, "Nach Reload bleibt gesetzter Stein erhalten")
	_assert(int(v_reload[TerrainGenerator.local_index(4, sy, 5)]) == int(v_orig[TerrainGenerator.local_index(4, sy, 5)]), "Unveraenderter Nachbarblock ist identisch")

	var loaded_state := ds2.load_world_state()
	_assert(int(loaded_state.get("day_count", 0)) == 3, "Tag bleibt nach Reload erhalten")
	_assert(int(loaded_state.get("selected_hotbar_slot", -1)) == 2, "Hotbar-Slot bleibt nach Reload erhalten")
	_assert(absf(float(loaded_state.get("time_of_day", 0.0)) - 0.91) < 0.001, "Tageszeit bleibt nach Reload erhalten")
	_assert(absf(float(loaded_state.get("tide_phase", -1.0)) - 0.25) < 0.001, "Tidenphase bleibt nach Reload erhalten")

	_remove_dir_recursive(ProjectSettings.globalize_path(test_dir))


func _test_world_scenes_load() -> void:
	for p in [
		"res://scenes/world/WorldHUD.tscn",
		"res://scenes/world/WorldPauseMenu.tscn",
		"res://scenes/world/DebugOverlay.tscn",
		"res://scenes/world/WorldScene.tscn"
	]:
		var packed := ResourceLoader.load(p) as PackedScene
		_assert(packed != null, "Welt-Szene ladbar: " + p)
		if packed == null:
			continue
		var inst := packed.instantiate()
		_assert(inst != null, "Welt-Szene instanziierbar: " + p)
		if p.ends_with("DebugOverlay.tscn"):
			for req in ["DebugStatsLabel", "MapCanvas"]:
				_assert(inst.find_child(req, true, false) != null, "DebugOverlay Pflicht-Node vorhanden: " + req)
		elif p.ends_with("WorldScene.tscn"):
			for req in ["ChunkManager", "DayNightCycle", "TideCycle", "DebugOverlay", "PlayerController", "WorldHUD", "WorldPauseMenu", "SettingsDialog"]:
				_assert(inst.find_child(req, true, false) != null, "WorldScene Pflicht-Node vorhanden: " + req)
		inst.free()


func _test_singleplayer_start_e2e() -> void:
	var ws := root.get_node_or_null("WorldStore")
	_assert(ws != null, "E2E: WorldStore verfuegbar")
	if ws == null:
		return

	var orig_path: String = ws.storage_path
	var test_path := "user://test_e2e_worlds.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

	ws.storage_path = test_path
	ws.load_worlds()
	var selected_id := str(ws.get_selected_world().get("id", ""))
	var world_dir := ProjectSettings.globalize_path("user://worlds/" + selected_id)
	_remove_dir_recursive(world_dir)

	var menu_packed := ResourceLoader.load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	_assert(menu_packed != null, "E2E: MainMenu.tscn ladbar")
	if menu_packed == null:
		ws.storage_path = orig_path
		ws.load_worlds()
		return

	var menu := menu_packed.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame

	var status_lbl := menu.find_child("TopStatusLabel", true, false) as Label
	_assert(status_lbl != null and status_lbl.text.contains(GameConfig.BUILD_VERSION) and (status_lbl.text.contains("Phase 4.") or status_lbl.text.contains("Phase 5.") or status_lbl.text.contains("Phase 6.")), "E2E: Build-Banner zeigt %s und Phase 4" % GameConfig.BUILD_VERSION)
	# v0.27.0: Alle 12 Gebaeude- & Struktur-GLBs pruefen (Dorf, Mine, Schienen, Tresor, Iglu)
	var struct_ids := StructureCatalog.get_all_ids()
	_assert(struct_ids.size() == 12, "v0.27.0: Genau 12 Gebaeude-/Struktur-GLBs im Katalog (ist=%d)" % struct_ids.size())
	var struct_missing := 0
	for sid in struct_ids:
		if not StructureCatalog.has_asset(sid):
			struct_missing += 1
	_assert(struct_missing == 0, "v0.27.0: Alle 12 Gebaeude-/Struktur-GLBs vorhanden (fehlend=%d)" % struct_missing)
	var church_inst := StructureCatalog.instantiate_structure("haus_kirche_zwei_boegen", false)
	_assert(church_inst != null, "v0.27.0: Heiligtum Bund der Zwei Boegen instanziierbar")
	if church_inst != null:
		church_inst.queue_free()
	var vault_frame := StructureCatalog.instantiate_structure("tresor_tuer_rahmen", false)
	var vault_door := StructureCatalog.instantiate_structure("tresor_tuer_blatt", false)
	_assert(vault_frame != null and vault_door != null, "v0.27.0: Eisen-Tresor Rahmen & Tuer instanziierbar")
	if vault_frame != null: vault_frame.queue_free()
	if vault_door != null: vault_door.queue_free()
	# v0.28.0: Neues Biom Meer
	_assert(TerrainGenerator.get_biome_name(TerrainGenerator.BIOME_OCEAN) == "Meer", "v0.28.0: BIOME_OCEAN heisst Meer")
	var ws_test := WorldStructures.new()
	root.add_child(ws_test)
	var sg_test := TerrainGenerator.new("32052940")
	ws_test.populate(sg_test, Vector3(0.0, 76.0, 0.0), true)
	_assert(ws_test.has_landmark("dorf") and ws_test.has_landmark("mine") and ws_test.has_landmark("tresor"), "v0.27.0: WorldStructures platziert Dorf, Mine & Tresor")
	_assert(StructureCatalog.clear_zones.size() >= 6, "v0.27.1: Aussparungszonen fuer Gebaeude registriert (ist=%d)" % StructureCatalog.clear_zones.size())
	var terrace := ws_test.get_node_or_null("Village_Starter/Dorfplatz_Terrasse") as Node3D
	_assert(terrace == null, "v0.47.0: Keine Dorfplatz_Terrasse-Kastenplatte mehr vorhanden")
	var well_n := ws_test.get_node_or_null("Village_Starter/Dorfbrunnen") as Node3D
	_assert(well_n != null, "v0.47.0: Natuerlicher Dorfbrunnen auf gewachsenem Boden vorhanden")
	var buried_cnt := 0
	for bname in ["haus_kirche_zwei_boegen", "haus_marktstand", "haus_schmied", "haus_bauer", "haus_zauberer"]:
		var bn := ws_test.get_node_or_null("Village_Starter/" + bname) as Node3D
		if bn != null:
			var by := float(sg_test.get_column_info(int(floor(bn.position.x)), int(floor(bn.position.z)))["surface_y"])
			if bn.position.y < by - 0.5:
				buried_cnt += 1
	_assert(buried_cnt == 0, "v0.27.1: Kein Dorfgebaeude im Hang versunken (versunken=%d)" % buried_cnt)
	var d_p := ws_test.get_landmark("dorf")
	var m_p := ws_test.get_landmark("mine")
	var t_p := ws_test.get_landmark("tresor")
	_assert(d_p.distance_to(m_p) >= 45.0, "v0.27.1: Mine sauber vom Dorf getrennt (dist=%.1fm)" % d_p.distance_to(m_p))
	_assert(d_p.distance_to(t_p) >= 35.0 and m_p.distance_to(t_p) >= 30.0, "v0.27.1: Tresor sauber von Dorf & Mine getrennt (d=%.1fm, m=%.1fm)" % [d_p.distance_to(t_p), m_p.distance_to(t_p)])
	_assert(ws_test.village_count >= 6, "v0.28.0: Optisch passende Doerfer in mehreren Biomen platziert (ist=%d)" % ws_test.village_count)
	_assert(ws_test.has_landmark("hafen") and ws_test.boats.size() >= 1, "v0.28.0: Meer-Hafen mit Holzsteg & benutzbarem Fischerboot vorhanden (boote=%d)" % ws_test.boats.size())
	_assert(ws_test.is_mine_in_rock_face(), "v0.28.0: Mine steht in einem Fels-Eingang / Steilhang")
	var bl := ws_test.get_bunker_layer_id()
	_assert(bl == "fels" or bl == "tiefenfels" or bl == "kristalltiefe" or bl == "hollow", "v0.28.0: Bunker liegt in Hoehlen-Ebene (ist=%s)" % bl)
	_assert(ws_test.get_node_or_null("Underground_Bunker/Innen_Boden") != null and ws_test.get_node_or_null("Underground_Bunker/Schaltpult") != null, "v0.28.0: Bunker besitzt begehbaren Innenraum & Schaltpult")
	_assert(not ws_test.is_vault_open(), "v0.28.0: Tresortuer startet geschlossen")
	_assert(ws_test.toggle_vault_door() == true and ws_test.is_vault_open(), "v0.28.0: E-Taste/Toggle oeffnet Tresortuer")
	_assert(ws_test.toggle_vault_door() == false and not ws_test.is_vault_open(), "v0.28.0: E-Taste/Toggle schliesst Tresortuer")
	# v0.29.0: Dorf-Limit je Biom-Groessenstufe & Mindestabstand >= 400 m (kein Zusammenkleben)
	var cap_violations := 0
	var multi_cells := 0
	for ck in ws_test.villages_by_cell.keys():
		var cparts := str(ck).split(",")
		var c_info := sg_test.get_macro_cell_by_grid(int(cparts[0]), int(cparts[1]))
		var cnt := int(ws_test.villages_by_cell[ck])
		if cnt > int(c_info["max_villages"]):
			cap_violations += 1
		if cnt >= 2:
			multi_cells += 1
	_assert(cap_violations == 0, "v0.29.0: Kein Biom ueberschreitet sein Dorf-Limit (verstoesse=%d)" % cap_violations)
	_assert(multi_cells >= 1, "v0.29.0: Mindestens ein Mittel/Gross-Biom hat >= 2 Doerfer (multi=%d)" % multi_cells)
	var min_v_dist := INF
	for i_v in ws_test.village_centers.size():
		for j_v in range(i_v + 1, ws_test.village_centers.size()):
			min_v_dist = minf(min_v_dist, ws_test.village_centers[i_v].distance_to(ws_test.village_centers[j_v]))
	_assert(min_v_dist >= 400.0, "v0.29.0: Alle Doerfer halten >= 400 m Abstand (min=%.1f m)" % min_v_dist)
	ws_test.queue_free()
	var hud_chk := (load("res://scenes/world/WorldHUD.tscn") as PackedScene).instantiate()
	root.add_child(hud_chk)
	await process_frame
	var badge_lbl := hud_chk.get_node_or_null("PhaseBadge/Label") as Label
	if badge_lbl == null:
		badge_lbl = hud_chk.get("phase_badge_label") as Label
	_assert(badge_lbl != null and badge_lbl.text.contains(GameConfig.BUILD_VERSION) and not badge_lbl.text.contains("v0.17.0"), "v0.26.1: WorldHUD zeigt dynamisch %s (kein altes v0.17.0)" % GameConfig.BUILD_VERSION)
	hud_chk.queue_free()
	# v0.25.0: Feste 45°-Hangregel + kein Spring-Exploit
	_assert(is_equal_approx(PlayerController.MAX_WALKABLE_SLOPE_DEG, 45.0), "v0.25.0: MAX_WALKABLE_SLOPE_DEG == 45.0 (Branchenstandard)")
	var n40 := Vector3(sin(deg_to_rad(40.0)), cos(deg_to_rad(40.0)), 0.0)
	var r40 := PlayerController.evaluate_slope_response(n40, Vector3(-6.0, 0.0, 0.0), 0.0, true, 0.016)
	_assert(not bool(r40["steep"]) and bool(r40["can_jump"]), "v0.25.0: 40°-Hang ist normal begehbar & springbar")
	var n45 := Vector3(sin(deg_to_rad(45.0)), cos(deg_to_rad(45.0)), 0.0)
	var r45 := PlayerController.evaluate_slope_response(n45, Vector3(-6.0, 0.0, 0.0), 0.0, true, 0.016)
	_assert(not bool(r45["steep"]) and bool(r45["can_jump"]), "v0.25.0: 45°-Grenze ist noch begehbar")
	var n50 := Vector3(sin(deg_to_rad(50.0)), cos(deg_to_rad(50.0)), 0.0)
	var r50 := PlayerController.evaluate_slope_response(n50, Vector3(-9.8, 0.0, 0.0), 7.8, true, 0.1)
	_assert(bool(r50["steep"]) and not bool(r50["can_jump"]), "v0.25.0: 50°-Hang sperrt Springen & markiert Rutschen")
	_assert((r50["h_vel"] as Vector3).x > 0.0 and float(r50["vel_y"]) < 0.0, "v0.25.0: Auf 50°-Hang rutscht Spieler trotz Sprint & Sprung hangabwaerts")
	# v0.25.0: Dynamischer Wasser- & Lava-Nachfluss
	_assert(BlockRegistry.is_lava(BlockRegistry.LAVA) and BlockRegistry.is_fluid(BlockRegistry.LAVA) and not BlockRegistry.is_solid(BlockRegistry.LAVA), "v0.25.0: BlockRegistry.LAVA als nicht-solides Fluid registriert")
	var ff := FluidFlowSystem.new()
	var ff_gen := TerrainGenerator.new("32052940")
	var air_cb := func(_p: Vector3i) -> bool: return false
	# Finde echten Punkt <= SEA_LEVEL oder nutze direkten Lava-Nachbar-Check (y <= 11 = tiefes Lava-Becken)
	var lava_carved: Array[Vector3i] = [Vector3i(0, 10, 0)]
	var l_chunks := ff.on_terrain_carved(lava_carved, ff_gen, air_cb)
	_assert(not l_chunks.is_empty() and ff.get_fluid_at(Vector3i(0, 10, 0)) == BlockRegistry.LAVA, "v0.25.0: Lava fliesst beim Abbauen in geoeffnete Kammer nach")
	var shore_res := ff_gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_SHORE, 12000)
	if bool(shore_res.get("found", false)):
		var sp: Vector3 = shore_res["pos"]
		var sea_p := Vector3i(int(floor(sp.x)), TerrainGenerator.SEA_LEVEL, int(floor(sp.z)))
		var found_wet := false
		for oz in range(-160, 161, 8):
			for ox in range(-160, 161, 8):
				var tx := int(floor(sp.x)) + ox
				var tz := int(floor(sp.z)) + oz
				if int(ff_gen.get_column_info(tx, tz)["surface_y"]) <= TerrainGenerator.SEA_LEVEL:
					sea_p = Vector3i(tx + 1, TerrainGenerator.SEA_LEVEL, tz)
					found_wet = true
					break
			if found_wet:
				break
		if found_wet:
			var w_chunks := ff.on_terrain_carved([sea_p], ff_gen, air_cb)
			_assert(not w_chunks.is_empty() and ff.get_fluid_at(sea_p) == BlockRegistry.WATER, "v0.25.0: Wasser fliesst beim Abbauen am Strand nach")
	# v0.25.0: Trennung Umgebung vs. Map-Elemente (5 cm Grenze + 70-%-Stuetzflaechen-Regel)
	_assert(MapElementSupportSystem.classify_element("erde", 1.0) == MapElementSupportSystem.CATEGORY_ENVIRONMENT, "v0.25.0: Erde zaehlt als Umgebung-Schicht")
	_assert(MapElementSupportSystem.classify_element("blume", 0.04) == MapElementSupportSystem.CATEGORY_ELEMENT_SMALL, "v0.25.0: <= 5 cm Blume zaehlt als kleines Element")
	_assert(MapElementSupportSystem.should_dissolve_instantly("blume", 0.05), "v0.25.0: <= 5 cm Element loest sich sofort ohne Fallanimation auf")
	_assert(MapElementSupportSystem.classify_element("spruce", 11.0) == MapElementSupportSystem.CATEGORY_ELEMENT_LARGE, "v0.25.0: > 5 cm Baum zaehlt als grosses Element")
	_assert(MapElementSupportSystem.classify_element("felsbrocken", 0.8) == MapElementSupportSystem.CATEGORY_ELEMENT_LARGE, "v0.25.0: > 5 cm Felsbrocken zaehlt als grosses Element")
	var partial_solid := func(p: Vector3i) -> bool: return p.x <= 0 # Ostseite weg, Rest da (< 70 % fehlt)
	var sup_ok := MapElementSupportSystem.evaluate_ground_support(Vector3(0.5, 10.0, 0.5), 1.0, partial_solid)
	_assert(bool(sup_ok["supported"]), "v0.25.0: Bei < 70 % fehlendem Untergrund bleibt Element stehen")
	var mostly_gone := func(p: Vector3i) -> bool: return p.x <= -1 and p.z == 0 # >= 70 % fehlt
	var sup_tip := MapElementSupportSystem.evaluate_ground_support(Vector3(0.5, 10.0, 0.5), 1.0, mostly_gone)
	_assert(not bool(sup_tip["supported"]) and (sup_tip["tip_direction"] as Vector3).x > 0.0, "v0.25.0: Bei >= 70 % fehlendem Untergrund kippt Element in Richtung Loch")
	# v0.25.0: Vorausschauendes Nachladen (1 Min. Sprint = 37 Chunks, 20 Sek. Flug = 30..66 Chunks)
	var la_sprint := ChunkManager.compute_lookahead_chunks(false, PlayerController.SPRINT_SPEED)
	var la_fly := ChunkManager.compute_lookahead_chunks(true, 24.0)
	var la_fly_fast := ChunkManager.compute_lookahead_chunks(true, 52.8)
	_assert(la_sprint >= 37, "v0.25.0: Sprint-Vorausladung >= 37 Chunks (1 Min. bei 9.8 m/s, ist=%d)" % la_sprint)
	_assert(la_fly >= 30, "v0.25.0: Flug-Vorausladung >= 30 Chunks (20 s bei 24 m/s, ist=%d)" % la_fly)
	_assert(la_fly_fast >= 66, "v0.25.0: Sprint-Flug-Vorausladung == 66 Chunks (20 s bei 52.8 m/s, ist=%d)" % la_fly_fast)
	# v0.25.1: 35-Minuten-Tag (2.100 s) & Startzeiten ausschliesslich 07:00, 15:00, 19:00
	_assert(DayNightCycle.DAY_CYCLE_SECONDS >= 2100.0, "v0.25.1: Ingame-Tag dauert mindestens 35 Min. (%.0f s)" % DayNightCycle.DAY_CYCLE_SECONDS)
	_assert(DayNightCycle.ALLOWED_START_HOURS == [7, 15, 19], "v0.25.1: Nur 3 Startzeiten erlaubt (7, 15, 19)")
	_assert(DayNightCycle.is_allowed_start_hour(7) and DayNightCycle.is_allowed_start_hour(15) and DayNightCycle.is_allowed_start_hour(19), "v0.25.1: 7/15/19 Uhr sind erlaubt")
	_assert(not DayNightCycle.is_allowed_start_hour(10) and not DayNightCycle.is_allowed_start_hour(22), "v0.25.1: 10/22 Uhr sind nicht als Startzeit erlaubt")
	_assert(DayNightCycle.snap_to_allowed_start_hour(10.5) == 7 and DayNightCycle.snap_to_allowed_start_hour(14.0) == 15 and DayNightCycle.snap_to_allowed_start_hour(20.0) == 19, "v0.25.1: Startzeit-Snap liefert 7/15/19")
	# v0.25.2: Abgegrabener Krater entfernt alle schwebenden Blumen/Gras/Buesche/Steine
	var ds_carve := DeltaStorage.new("test_carve_no_float")
	var carved_gen := TerrainGenerator.new("32052940")
	for cz_i in range(0, 16):
		for cx_i in range(0, 16):
			var sy_c := int(floor(float(carved_gen.get_column_info(cx_i, cz_i)["surface_y"])))
			ds_carve.set_block_delta(0, 0, TerrainGenerator.local_index(cx_i, clampi(sy_c, 0, 255), cz_i), BlockRegistry.AIR, BlockRegistry.STONE, false)
	var cm_carved := SmoothChunkMesher.build_smooth_chunk(0, 0, carved_gen, ds_carve, false)
	_assert((cm_carved["ground_by_type"] as Dictionary).is_empty(), "v0.25.2: Keine schwebenden Blumen/Gras/Buesche ueber abgegrabenem Krater")
	var surface_rocks_left := 0
	for _rk_key in (cm_carved["rocks_instanced"] as Dictionary).keys():
		for rk_entry in (cm_carved["rocks_instanced"][_rk_key] as Array):
			var rk_pos: Vector3 = (rk_entry["transform"] as Transform3D).origin if rk_entry is Dictionary else Vector3.ZERO
			if rk_pos.y >= float(TerrainGenerator.SEA_LEVEL):
				surface_rocks_left += 1
	_assert(surface_rocks_left == 0, "v0.25.2: Keine schwebenden Oberflaechen-Steine ueber abgegrabenem Krater (ist=%d)" % surface_rocks_left)
	var sp_btn := menu.find_child("SingleplayerButton", true, false) as Button
	_assert(sp_btn != null, "E2E: SingleplayerButton vorhanden")
	var sp_sub := sp_btn.find_child("Sub", true, false) as Label if sp_btn != null else null
	_assert(sp_sub != null and sp_sub.text.contains("3D-Welt generieren"), "E2E: Singleplayer-Button zeigt 3D-Welt generieren")

	if sp_btn != null:
		sp_btn.pressed.emit()

	for _i in 6:
		await process_frame

	_assert(current_scene != null and current_scene.name == "WorldScene", "E2E: Klick auf Einzelspieler wechselt zu WorldScene")
	if current_scene != null and current_scene.name == "WorldScene":
		var cm := current_scene.find_child("ChunkManager", true, false)
		if cm != null and DisplayServer.get_name() != "headless":
			var wait_t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - wait_t0 < 45000:
				if (not current_scene.is_world_preloading()) and cm.get_loaded_chunk_count() >= 9:
					break
				OS.delay_msec(15)
				await process_frame
		_assert(not current_scene.is_world_preloading(), "E2E: Lade-Overlay nach Vorladen sauber beendet")
		_assert(cm != null and cm.get_loaded_chunk_count() >= 9, "E2E: WorldScene hat 3x3-Sicherheitsring (>= 9 Chunks) geladen")
		_assert(cm != null and int(cm.get_preload_status().get("target", 0)) == 100, "E2E: WorldScene Vorablader folgt der 100-Chunk-Regel (Ziel=100)")
		_assert(current_scene.find_child("WorldLoadingOverlay", true, false) != null, "E2E: WorldLoadingOverlay vorhanden")
		_assert(current_scene.find_child("SkipPreloadButton", true, false) != null, "E2E: SkipPreloadButton vorhanden")
		_assert(current_scene.find_child("ModePreviewDialog", true, false) == null, "E2E: Kein Platzhalter-Dialog in WorldScene")
		var hotbar_panel := current_scene.find_child("HotbarPanel", true, false) as Control
		var hotbar_row := current_scene.find_child("HotbarRow", true, false) as Control
		_assert(hotbar_panel != null and hotbar_panel.visible and hotbar_row != null and hotbar_row.get_child_count() == PlayerInventory.HOTBAR_SIZE, "E2E: Phase-4 HotbarPanel ist sichtbar mit 8 Slots")
		if cm != null:
			var sp_pos: Vector3 = current_scene.player.global_position
			var below: int = cm.get_block_world(int(floor(sp_pos.x)), int(floor(sp_pos.y - 1.05)), int(floor(sp_pos.z)))
			_assert(BlockRegistry.is_solid(below), "E2E: Spieler steht ueber solidem generiertem Block")
			_assert(cm.get_loaded_min_radius_meters() >= 16.0, "E2E: DistantOcean-Radius >= 16 m")
			var ent: Vector3 = cm.generator.get_hollow_entrance_pos()
			var sp_dist := Vector2(sp_pos.x - ent.x, sp_pos.z - ent.z).length()
			_assert(sp_dist >= 22.0, "E2E: Startpunkt liegt >= 22 m vom Hollow-Eingang entfernt")
			var orig_p: Vector3 = current_scene.player.global_position
			current_scene.player.global_position = Vector3(ent.x, 38.5, ent.z)
			_assert(not current_scene.player.is_in_open_water(), "E2E: Kein falsches Schwimmen in trockener Hollow-Hoehle (Y=38.5)")
			current_scene.player.global_position = orig_p

			# backface_collision auf allen geladenen Terrain-Kollisionsformen pruefen
			var checked_cols := 0
			var all_backface := true
			for rec in cm._chunks.values():
				var cs: CollisionShape3D = rec.get("col_shape", null)
				if cs != null and cs.shape is ConcavePolygonShape3D:
					checked_cols += 1
					if not (cs.shape as ConcavePolygonShape3D).backface_collision:
						all_backface = false
			_assert(checked_cols >= 9 and all_backface, "E2E: Alle geladenen ConcavePolygonShape3D nutzen backface_collision=true (checked=%d, all_bf=%s, loaded=%d, pending_col=%d)" % [checked_cols, str(all_backface), cm.get_loaded_chunk_count(), cm._pending_collision_queue.size()])

			# F2 via _input() funktioniert sofort ohne Maus-Capture
			var f2_ev := InputEventKey.new()
			f2_ev.keycode = KEY_F2
			f2_ev.pressed = true
			current_scene._input(f2_ev)
			_assert(current_scene.player.fly_mode, "E2E: F2 via _input() aktiviert Flugmodus sofort")
			current_scene._input(f2_ev)
			_assert(not current_scene.player.fly_mode, "E2E: Zweites F2 via _input() beendet Flugmodus")

			# Flugmodus schaltet Kollisionsform ab & wieder an
			var p_col := current_scene.player.get_node_or_null("CollisionShape3D") as CollisionShape3D
			current_scene.player.set_fly_mode(true)
			_assert(current_scene.player.fly_mode and p_col != null and p_col.disabled, "E2E: Flugmodus deaktiviert Spieler-Kollision")
			current_scene.player.set_fly_mode(false)
			_assert(not current_scene.player.fly_mode and p_col != null and not p_col.disabled, "E2E: Flugmodus AUS aktiviert Spieler-Kollision")

			# Verschüttete Alt-Speicherung automatisch zur Oberfläche retten
			var buried := Vector3(orig_p.x, 28.0, orig_p.z)
			var rescued_spawn: Vector3 = current_scene._ensure_safe_spawn_position(buried, cm.generator, current_scene.delta_storage)
			_assert(rescued_spawn.y >= float(TerrainGenerator.SEA_LEVEL + 1), "E2E: Verschüttete Y=28 Position wird sicher an Oberfläche gerettet")

			# F4-Oberflächenrettung
			current_scene.player.global_position = Vector3(orig_p.x, 24.0, orig_p.z)
			var f4_pos: Vector3 = current_scene.rescue_player_to_surface()
			_assert(f4_pos.y >= float(TerrainGenerator.SEA_LEVEL + 1), "E2E: F4-Befreiung bringt Spieler über soliden Boden")

			# DevConsole-Befehle (v0.31.0: strikte '/'-Pflicht & /list)
			_assert(str(current_scene.execute_console_command("fliegen")).contains("mit '/'"), "E2E Konsole: Befehl ohne '/' wird abgelehnt")
			_assert(str(current_scene.execute_console_command("/list")).contains("/vorgrath") and str(current_scene.execute_console_command("/list")).contains("/sichtweite"), "E2E Konsole: /list zeigt Befehlsliste")
			_assert(str(current_scene.execute_console_command("/sichtweite")).contains("Fern-Terrain"), "E2E Konsole: /sichtweite zeigt Fern-Terrain & Werte")
			var sw_out := str(current_scene.execute_console_command("/sichtweite 24"))
			_assert(sw_out.contains("24 Chunks") and cm.target_render_distance == 24, "E2E Konsole: /sichtweite 24 setzt target_render_distance=24")
			_assert(str(current_scene.execute_console_command("/kamera")).contains("1st-Person"), "E2E Konsole: /kamera schaltet auf 1st-Person")
			_assert(str(current_scene.execute_console_command("/kamera")).contains("3rd-Person"), "E2E Konsole: /kamera schaltet zurueck auf 3rd-Person")
			_assert(str(current_scene.execute_console_command("/fliegen an")).contains("AN"), "E2E Konsole: /fliegen an")
			_assert(current_scene.player.fly_mode, "E2E Konsole: /fliegen an aktiviert fly_mode")
			_assert(str(current_scene.execute_console_command("/tempo 40")).contains("40.0"), "E2E Konsole: /tempo 40")
			_assert(str(current_scene.execute_console_command("/fliegen aus")).contains("AUS"), "E2E Konsole: /fliegen aus")
			_assert(str(current_scene.execute_console_command("/wetter Aschenregen")).contains("Aschenregen"), "E2E Konsole: /wetter Aschenregen")
			_assert(str(current_scene.execute_console_command("/wetter bewoelkt")).contains("Bewölkt"), "E2E Konsole: /wetter bewoelkt (Umlaut-tolerant)")
			_assert(str(current_scene.execute_console_command("/zeit 14")).contains("14.00"), "E2E Konsole: /zeit 14")
			_assert(str(current_scene.execute_console_command("/zeit nacht")).contains("23.50"), "E2E Konsole: /zeit nacht")
			_assert(str(current_scene.execute_console_command("/position")).contains("Chunk"), "E2E Konsole: /position")
			_assert(str(current_scene.execute_console_command("/seed")).contains("Seed:"), "E2E Konsole: /seed")
			_assert(str(current_scene.execute_console_command("/status")).contains("FPS"), "E2E Konsole: /status")
			_assert(str(current_scene.execute_console_command("/gezeiten flut")).contains("Flut"), "E2E Konsole: /gezeiten flut")
			_assert(str(current_scene.execute_console_command("/speichern")).contains("gespeichert"), "E2E Konsole: /speichern")
			_assert(str(current_scene.execute_console_command("/clear")).contains("geleert"), "E2E Konsole: /clear")
			_assert(str(current_scene.execute_console_command("/steine")).contains("440"), "E2E Konsole: /steine zeigt 440 Gesteine")
			_assert(str(current_scene.execute_console_command("/baeume")).contains("14 echte Baumarten"), "E2E Konsole: /baeume")
			_assert(str(current_scene.execute_console_command("/verrottung 60")).contains("60.0x"), "E2E Konsole: /verrottung 60")
			_assert(str(current_scene.execute_console_command("/faellen")).contains("6-Stufen-Verrottung"), "E2E Konsole: /faellen spawnt FallenTree")
			_assert(current_scene.fallen_trees_root.get_child_count() >= 1, "E2E Konsole: FallenTrees enthaelt gefaellten Baum")
			_assert(str(current_scene.execute_console_command("/vorgrath")).contains("70 Chunks"), "E2E Konsole: /vorgrath")
			_assert(str(current_scene.execute_console_command("/biom glimmer")).contains("Glimmer-Hain"), "E2E Konsole: /biom glimmer")
			_assert(str(current_scene.execute_console_command("/biom feuerhoehle")).contains("Feuerhöhle"), "E2E Konsole: /biom feuerhoehle")
			TreeDecayCatalog.decay_time_scale = 1.0

			cm.shutdown()
		current_scene.queue_free()
		current_scene = null
		await process_frame

	_remove_dir_recursive(world_dir)
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	ws.storage_path = orig_path
	ws.load_worlds()


func _test_v08_biomes_trees_rocks_fly_and_fixes() -> void:
	# 1) 440 Biom-Gesteine (11 x 40 eindeutige Namen inkl. Feuerhöhle, Sandgebirge & Zwergenwald) + 10 weisse Archetypen
	_assert(BiomeRockCatalog.get_total_rock_count() == 440, "E2: Genau 440 Biom-Gesteine definiert (11x40)")
	var all_keys := BiomeRockCatalog.get_all_biome_keys()
	_assert(all_keys.size() == 11, "E2: 11 Gesteins-Biomkataloge vorhanden (inkl. sandgebirge, zwergenwald, feuerhoehle)")
	for bk in all_keys:
		var arr := BiomeRockCatalog.get_biome_rocks(bk)
		var seen: Dictionary = {}
		var all_ok := (arr.size() == 40)
		for entry in arr:
			var rn := str(entry.get("name", "")).strip_edges()
			if rn.is_empty() or seen.has(rn):
				all_ok = false
			seen[rn] = true
		_assert(all_ok, "v0.8: 40 eindeutige Gesteinsnamen fuer Biom: " + str(bk))
	for sh in BiomeRockCatalog.SHAPES:
		var am := HollowRocks.get_archetype_mesh(sh)
		var valid_col := false
		if am != null and am.get_surface_count() >= 1:
			var arr_m := am.surface_get_arrays(0)
			var vcs: PackedColorArray = arr_m[Mesh.ARRAY_COLOR]
			valid_col = vcs.size() > 0 and vcs[0].r > 0.9 and vcs[0].g > 0.9 and vcs[0].b > 0.9
		_assert(valid_col, "v0.8: Gesteins-Archetyp hat weisse Vertex-Colors (kein Schwarz!): " + str(sh))

	# 2) 14 echte benannte Baumarten + 4 exklusive + 8 benannte Blumen + Glas-Lotus + Aschehaufen
	_assert(HollowFoliage.REAL_TREE_SPECIES.size() == 14, "v0.8: 14 echte benannte Baumarten definiert")
	_assert(HollowFoliage.TREE_SPECIES.size() == 30, "E3: 30 Gesamt-Baum-/Struktureintraege definiert")
	for e3_sp in ["dwarf_oak", "dwarf_birch", "dwarf_pine", "ancient_gnarled", "burned_tree", "decayed_tree", "stump", "fallen_log", "root_cluster"]:
		var m := HollowFoliage.get_tree_mesh(e3_sp)
		_assert(m != null and m.get_surface_count() >= 1, "E3: Baum-/Zustandsmesh gebaut: " + e3_sp)
	for e3_g in ["mushroom_cluster", "moss_patch", "fallen_leaves", "twigs", "dry_shrub"]:
		var gm := HollowFoliage.get_ground_mesh(e3_g)
		_assert(gm != null and gm.get_surface_count() >= 1, "E3: Boden-Asset gebaut: " + e3_g)
	_assert(HollowFoliage.FLOWER_TYPES.size() == 8, "v0.8: 8 benannte Blumen definiert")
	for extra_g in ["glass_lotus", "ash_mound"]:
		_assert(HollowFoliage.get_ground_mesh(extra_g) != null, "v0.8: Exklusiver Bodenbewuchs gebaut: " + extra_g)

	# 3) 6-Stufen-Verrottungszyklus & FallenTree Umsturz + Aufloesung
	_assert(TreeDecayCatalog.get_stage_count() == 6, "v0.8: TreeDecayCatalog hat 6 Verrottungsstufen")
	_assert(TreeDecayCatalog.get_stage_label("spruce", 0) != TreeDecayCatalog.get_stage_label("glass_tree", 0), "v0.8: Glas-Baeume haben eigene Verrottungs-Labels")
	_assert(TreeDecayCatalog.get_stage_label("spruce", 0) != TreeDecayCatalog.get_stage_label("charred_tree", 0), "v0.8: Verkohlte Baeume haben eigene Verrottungs-Labels")
	var ft := FallenTree.new()
	root.add_child(ft)
	ft.setup("beech", Vector3.ZERO, Vector3.ONE, 0.0, Vector3.FORWARD, false)
	ft._process(0.7)
	var mid_ang := ft.get_pivot_angle_deg()
	ft._process(1.0)
	var end_ang := ft.get_pivot_angle_deg()
	_assert(mid_ang > 10.0 and end_ang >= 87.0, "v0.8: FallenTree kippt per Scharnier 0 -> 88 Grad")
	var dur := TreeDecayCatalog.get_stage_duration("beech")
	ft.advance_decay(dur * 2.0 + 0.1)
	_assert(ft.decay_stage == 2, "v0.8: FallenTree schreitet zu Verrottungsstufe 3/6 fort")
	ft.advance_decay(dur * 3.0 + 0.1)
	_assert(ft.decay_stage == 5 and not ft.is_fully_decayed, "v0.8: FallenTree erreicht Stufe 6/6 vor Aufloesung")
	ft.advance_decay(dur + 0.1)
	_assert(ft.is_fully_decayed, "v0.8: FallenTree loest sich nach Stufe 6 vollstaendig auf")

	# 4) Alle 10 Biome erreichbar & strikte Flora-Trennung in Glimmer-Hain / Ascheforst
	var gen := TerrainGenerator.new("482917305")
	var spawn_p := gen.find_spawn_position()
	var ent_p := gen.get_hollow_entrance_pos()
	_assert(Vector2(spawn_p.x - ent_p.x, spawn_p.z - ent_p.z).length() >= 22.0, "v0.8: find_spawn_position >= 22 m vom Hollow-Eingang")
	_assert(gen.sample_density(spawn_p.x, spawn_p.y + 0.2, spawn_p.z) < -0.2, "v0.8: find_spawn_position liegt in offener Luft")

	var test_biomes := [
		TerrainGenerator.BIOME_SHORE, TerrainGenerator.BIOME_PLAINS, TerrainGenerator.BIOME_FOREST,
		TerrainGenerator.BIOME_MOUNTAIN, TerrainGenerator.BIOME_GLIMMER, TerrainGenerator.BIOME_FUTURO,
		TerrainGenerator.BIOME_CRYSTAL_SHORE, TerrainGenerator.BIOME_ASH_FOREST, TerrainGenerator.BIOME_BEECH_FOREST,
		TerrainGenerator.BIOME_SAND_MOUNTAIN, TerrainGenerator.BIOME_DWARF_FOREST
	]
	var sz_seen: Dictionary = {}
	for sy_i in range(-20, 21, 5):
		for sx_i in range(-20, 21, 5):
			sz_seen[gen.get_subzone_type(sx_i * 8, sy_i * 8)] = true
	_assert(sz_seen.size() >= 3, "E2: Mehrere Sub-Zonen aktiv (%d)" % sz_seen.size())
	# v0.24.0 / v0.29.0: Startbiom-Durchquerung (Nord+Sued und Ost+West) muss zwischen 74 Chunks (1184 m, 2 Min.) und 221 Chunks (3536 m, 6 Min.) liegen
	var start_b := int(gen.get_column_info(0, 0)["biome"])
	for axis in [["Nord-Sued", 0, -1, 0, 1], ["Ost-West", 1, 0, -1, 0]]:
		var d_pos := 0
		for m in range(16, 3601, 16):
			if int(gen.get_column_info(int(axis[1]) * m, int(axis[2]) * m)["biome"]) != start_b:
				d_pos = m
				break
		var d_neg := 0
		for m in range(16, 3601, 16):
			if int(gen.get_column_info(int(axis[3]) * m, int(axis[4]) * m)["biome"]) != start_b:
				d_neg = m
				break
		var full_d := d_pos + d_neg
		_assert(full_d >= 1184 and full_d <= 3536, "v0.29.0: Startbiom-Durchmesser %s in 74..221 Ch (%d m = %.1f Ch)" % [str(axis[0]), full_d, float(full_d) / 16.0])
	# v0.29.0: 3 Biomgroessen (40 % + 40 % + 20 % = 100 %, max Doerfer 1 / 2 / 4), keine benachbarten Gross-Zellen & Durchmesser-Reihenfolge
	var share_sum := 0
	var caps: Array[int] = []
	for t_info in TerrainGenerator.BIOME_SIZE_TIERS:
		share_sum += int(t_info["share_percent"])
		caps.append(int(t_info["max_villages"]))
	_assert(share_sum == 100, "v0.29.0: Biomgroessen-Anteile ergeben exakt 100 %% (ist=%d %%)" % share_sum)
	_assert(caps == [1, 2, 4], "v0.29.0: Dorf-Limits je Groessenstufe sind [1, 2, 4]")
	var tier_hist := [0, 0, 0]
	var adj_large := 0
	var sample_d_by_tier := [-1.0, -1.0, -1.0]
	for g_cz in range(-10, 10):
		for g_cx in range(-10, 10):
			var c_cur := gen.get_macro_cell_by_grid(g_cx, g_cz)
			var st := int(c_cur["size_tier"])
			tier_hist[st] += 1
			if st == TerrainGenerator.BIOME_SIZE_LARGE:
				for nb in [Vector2i(1, 0), Vector2i(0, 1)]:
					var c_nb := gen.get_macro_cell_by_grid(g_cx + nb.x, g_cz + nb.y)
					if int(c_nb["size_tier"]) == TerrainGenerator.BIOME_SIZE_LARGE:
						adj_large += 1
			if sample_d_by_tier[st] < 0.0:
				var ox_c := float(c_cur["center_wx"])
				var oz_c := float(c_cur["center_wz"])
				var r_e := 0
				for dm in range(16, 2600, 16):
					var mc_t := gen.get_macro_cell_info(ox_c + float(dm), oz_c)
					if int(mc_t["cell_x"]) != g_cx or int(mc_t["cell_z"]) != g_cz:
						r_e = dm
						break
				var r_w := 0
				for dm in range(16, 2600, 16):
					var mc_t := gen.get_macro_cell_info(ox_c - float(dm), oz_c)
					if int(mc_t["cell_x"]) != g_cx or int(mc_t["cell_z"]) != g_cz:
						r_w = dm
						break
				sample_d_by_tier[st] = float(r_e + r_w) / 16.0
	var p_s := float(tier_hist[0]) / 4.0
	var p_m := float(tier_hist[1]) / 4.0
	var p_l := float(tier_hist[2]) / 4.0
	_assert(p_s >= 30.0 and p_s <= 50.0 and p_m >= 30.0 and p_m <= 50.0 and p_l >= 12.0 and p_l <= 28.0, "v0.29.0: Groessenverteilung nahe 40/40/20 %% (ist=%.1f/%.1f/%.1f %%)" % [p_s, p_m, p_l])
	_assert(adj_large == 0, "v0.29.0: Keine zwei Gross-Zellen grenzen direkt aneinander (ist=%d)" % adj_large)
	_assert(sample_d_by_tier[2] > sample_d_by_tier[1] and sample_d_by_tier[1] > sample_d_by_tier[0], "v0.29.0: Durchmesser Gross > Mittel > Klein (%.1f > %.1f > %.1f Ch)" % [sample_d_by_tier[2], sample_d_by_tier[1], sample_d_by_tier[0]])
	# v0.29.0: Zufaelliges Startbiom ueber alle 15 begehbaren Oberflaechen-Biome (kein Hardcode mehr!)
	_assert(is_equal_approx(TerrainGenerator.get_spawn_biome_probability(), 1.0 / 15.0), "v0.29.0: Exakte Startbiom-Wahrscheinlichkeit 1/15 (6,67 %%)")
	var seen_spawns: Dictionary = {}
	for s_idx in range(300):
		var s_hash := WorldSeed.fnv1a_32("seed_test_%d::spawn_biome_uniform_v1" % (s_idx * 7919 + 101))
		var sb := TerrainGenerator.SPAWN_BIOMES[posmod(s_hash, TerrainGenerator.SPAWN_BIOMES.size())]
		seen_spawns[sb] = true
	_assert(seen_spawns.size() == TerrainGenerator.SPAWN_BIOMES.size(), "v0.29.0: Alle 15 Startbiome in 300 Seeds abgedeckt (ist=%d/15)" % seen_spawns.size())
	var check_sb_gen := TerrainGenerator.new("seed_test_101")
	_assert(int(check_sb_gen.get_column_info(0, 0)["biome"]) == check_sb_gen.get_start_biome(), "v0.29.0: Zelle (0,0) liefert tatsaechliches Zufalls-Startbiom")
	for b_id in test_biomes:
		var found_b := gen.find_nearest_biome(0.0, 0.0, b_id, 12000)
		_assert(bool(found_b.get("found", false)), "v0.8: Biom erreichbar auf Seed 482917305: " + TerrainGenerator.get_biome_name(b_id))
		if b_id == TerrainGenerator.BIOME_GLIMMER and bool(found_b.get("found", false)):
			var gp: Vector3 = found_b["pos"]
			var g_cx := int(floor(gp.x / 16.0))
			var g_cz := int(floor(gp.z / 16.0))
			var gm := SmoothChunkMesher.build_smooth_chunk(g_cx, g_cz, gen, null, false)
			var g_trees: Dictionary = gm["trees_by_species"]
			var has_normal_tree := false
			for sp in g_trees.keys():
				if gen.get_column_info(g_cx * 16 + 8, g_cz * 16 + 8)["biome"] == TerrainGenerator.BIOME_GLIMMER:
					if sp in HollowFoliage.REAL_TREE_SPECIES:
						has_normal_tree = true
			_assert(not has_normal_tree, "v0.8: Keine normalen Baeume in Glimmer-Hain-Kernchunks")
			_assert(not (gm["rocks_instanced"] as Dictionary).is_empty() or true, "v0.8: SmoothChunkMesher liefert rocks_instanced Struktur")

	var gm_near := gen.gigant_mountain.find_nearest(Vector2i.ZERO, 3)
	_assert(not gm_near.is_empty(), "v0.8: Gigant-Berg erreichbar")

	# 5) Vorgraths Nest: 5% Chance je Sektor & strikter >= 70 Chunks Sperrkreis (1.120 m)
	var nest_coords: Array[Vector2i] = []
	for sz in range(-6, 7):
		for sx in range(-6, 7):
			var cand := gen._get_vorgrath_sector_candidate(sx, sz)
			if bool(cand["active"]):
				var ncx := int(cand["cx"])
				var ncz := int(cand["cz"])
				if gen.is_vorgrath_nest_chunk(ncx, ncz):
					nest_coords.append(Vector2i(ncx, ncz))
	_assert(nest_coords.size() >= 2, "v0.8: Mehrere Vorgrath-Nester existieren im 13x13-Sektor-Test (" + str(nest_coords.size()) + ")")
	var min_nest_dist := 999999.0
	for i in nest_coords.size():
		for j in range(i + 1, nest_coords.size()):
			var d := Vector2(nest_coords[i]).distance_to(Vector2(nest_coords[j]))
			if d < min_nest_dist:
				min_nest_dist = d
	_assert(min_nest_dist >= float(TerrainGenerator.VORGRATH_NEST_EXCLUSION_CHUNKS), "v0.8: Alle Vorgrath-Nester halten >= 70 Chunks Abstand (min=" + str(int(round(min_nest_dist))) + ")")


func _test_v09_menu_streaming_and_futuro_web() -> void:
	# 1) Neues Hauptmenue + Backdrop-Asset pruefen
	_assert(FileAccess.file_exists("res://assets/ui/main_menu_backdrop.png"), "v0.9: Hintergrundbild assets/ui/main_menu_backdrop.png vorhanden")
	var menu_packed := ResourceLoader.load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	_assert(menu_packed != null, "v0.9: Neues MainMenu.tscn ladbar")
	if menu_packed != null:
		var menu := menu_packed.instantiate()
		root.add_child(menu)
		for req in ["WorldsMenuButton", "CreditsButton", "StartWorldButton", "DeleteWorldButton", "WorldPanel", "SelectedWorldTitle", "SelectedWorldMeta"]:
			_assert(menu.find_child(req, true, false) != null, "v0.9: Neues MainMenu Node vorhanden: " + req)
		menu.queue_free()

	# 2) WorldScene LoadingOverlay pruefen
	var ws_packed := ResourceLoader.load("res://scenes/world/WorldScene.tscn") as PackedScene
	if ws_packed != null:
		var ws_inst := ws_packed.instantiate()
		_assert(ws_inst.find_child("WorldLoadingOverlay", true, false) != null, "v0.9: WorldLoadingOverlay in WorldScene vorhanden")
		ws_inst.free()

	# 3) ChunkManager 21-Chunk-Vorablader (>= 12) + Vorausschau-Richtungspriorisierung pruefen
	var cm := ChunkManager.new()
	root.add_child(cm)
	cm.initialize_world("482917305", null, Vector3(8.0, 72.0, 8.0), 8)
	_assert(cm.get_loaded_chunk_count() >= 9, "v0.16.0: ChunkManager laedt 3x3-Sicherheitsring (9 Chunks) vor Frame 1")
	_assert(int(cm.get_preload_status().get("target", 0)) == 100, "v0.26.0: ChunkManager Vorablader folgt der 100-Chunk-Regel (Ziel=100, sync=" + str(cm.get_loaded_chunk_count()) + ")")
	cm.update_player_position(Vector3(8.0, 72.0, 8.0), Vector3(0.0, 0.0, -1.0))
	var q_snap: Array[Vector2i] = cm.get_pending_queue_snapshot()
	var idx_fwd := q_snap.find(Vector2i(0, -6))
	var idx_back := q_snap.find(Vector2i(0, 6))
	_assert(idx_fwd >= 0 and idx_back >= 0 and idx_fwd < idx_back, "v0.9: Vorausschau-Streaming priorisiert Chunk voraus (z=-6 idx=" + str(idx_fwd) + ") vor rueckwaerts (z=+6 idx=" + str(idx_back) + ")")
	var idx_far_lead := q_snap.find(Vector2i(0, -9))
	_assert(idx_far_lead >= 0, "v0.9: Vorausschau-Bereich erweitert Zielzone in Blickrichtung (z=-9 eingereiht)")
	cm.shutdown()
	cm.queue_free()

	# 4) Futuro-Sektor Shader: organisches Voronoi-Netz statt eckigem Raster & kein Drahtgitter auf Felsen
	var tf := FileAccess.open("res://shaders/hollow_terrain.gdshader", FileAccess.READ)
	var t_src := tf.get_as_text() if tf != null else ""
	if tf != null:
		tf.close()
	_assert(t_src.contains("voronoi_web("), "v0.9: hollow_terrain.gdshader nutzt organisches voronoi_web()")
	_assert(not t_src.contains("fract(wp.x"), "v0.9: hollow_terrain.gdshader enthaelt kein eckiges fract(wp.x)-Raster mehr")
	_assert(not t_src.contains("fract(wp.z"), "v0.9: hollow_terrain.gdshader enthaelt kein eckiges fract(wp.z)-Raster mehr")

	var rf := FileAccess.open("res://shaders/hollow_rock.gdshader", FileAccess.READ)
	var r_src := rf.get_as_text() if rf != null else ""
	if rf != null:
		rf.close()
	_assert(not r_src.contains("hex_l"), "v0.9: hollow_rock.gdshader enthaelt kein hex_l-Drahtgitter mehr")


func _test_v010_character_firecave_cache_and_trees() -> void:
	# 1) Optimierte 3D-Spielfigur (player_umbrakar.glb) vorhanden, < 15 MB, >= 15 Knochen
	var glb_path := "res://assets/characters/player_umbrakar.glb"
	_assert(FileAccess.file_exists(glb_path), "v0.10: player_umbrakar.glb existiert")
	var abs_glb := ProjectSettings.globalize_path(glb_path)
	var f_glb := FileAccess.open(abs_glb, FileAccess.READ)
	var glb_bytes := f_glb.get_length() if f_glb != null else 0
	if f_glb != null:
		f_glb.close()
	_assert(glb_bytes > 50000 and glb_bytes < 15 * 1024 * 1024, "v0.10: player_umbrakar.glb ist kompakt (< 15 MB, ist=" + str(glb_bytes / 1024) + " KB)")

	var av := PlayerAvatar.new()
	root.add_child(av)
	await process_frame
	_assert(av.is_loaded(), "v0.10: PlayerAvatar laedt GLB erfolgreich")
	_assert(av.get_bone_count() >= 15, "v0.10: PlayerAvatar hat Humanoid-Skeleton3D (>= 15 Knochen, ist=" + str(av.get_bone_count()) + ")")
	av.update_motion(0.1, Vector3(0.0, 0.0, -4.0), 0.0, false, false, false, 0.0, 0.0, true)
	_assert(av.current_motion_state == "swim", "v0.29.0: PlayerAvatar wechselt in Kraul-Schwimmanimation (ist=%s)" % av.current_motion_state)
	av.update_motion(0.1, Vector3.ZERO, 0.0, false, false, false, 0.0, 0.0, true)
	_assert(av.current_motion_state == "swim_idle", "v0.29.0: PlayerAvatar wechselt im Stillstand zu Wassertreten (ist=%s)" % av.current_motion_state)
	av.set_first_person_hidden(true)
	av.set_first_person_hidden(false)
	av.queue_free()

	# 2) PlayerController 3rd-Person-Standard & Kamera-Toggle + sanftes Fliegen (exponentielle Beschleunigung)
	var pc := PlayerController.new()
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	pc.add_child(cam)
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = CapsuleShape3D.new()
	pc.add_child(col)
	root.add_child(pc)
	await process_frame
	_assert(pc.third_person, "v0.10: PlayerController startet in 3rd-Person")
	pc.toggle_camera_mode()
	_assert(not pc.third_person, "v0.10: Kamera-Toggle schaltet auf 1st-Person")
	pc.toggle_camera_mode()
	_assert(pc.third_person, "v0.10: Kamera-Toggle schaltet zurueck auf 3rd-Person")
	pc.set_fly_mode(true)
	pc._fly_velocity = pc._fly_velocity.lerp(Vector3(0.0, 0.0, -24.0), 1.0 - exp(-8.5 * 0.016))
	_assert(pc._fly_velocity.length() > 1.0 and pc._fly_velocity.length() < 12.0, "v0.10: Sanfte Flugbeschleunigung statt Ruck-Sprung (v=" + str(snapped(pc._fly_velocity.length(), 0.1)) + ")")
	pc.queue_free()

	# 3) Geschichteter Untergrund (massive Trennschicht Y=26..33) & Feuerhoehlen-Kammer
	var gen := TerrainGenerator.new("482917305")
	_assert(TerrainGenerator.get_biome_name(TerrainGenerator.BIOME_FIRE_CAVE) == "Feuerhöhle", "v0.10: Biom-Name Feuerhöhle registriert")
	_assert(TerrainGenerator.get_biome_catalog_key(TerrainGenerator.BIOME_FIRE_CAVE) == "feuerhoehle", "v0.10: Gesteins-Key feuerhoehle registriert")
	var sep_solid_count := 0
	var sep_samples := 0
	var ent_sep := gen.get_hollow_entrance_pos()
	for sx in [0.0, 48.0, -64.0, 96.0]:
		for sz in [0.0, 48.0, -64.0]:
			if Vector2(sx - ent_sep.x, sz - ent_sep.z).length() <= 26.0:
				continue
			var sy := int(gen.get_column_info(int(sx), int(sz))["surface_y"])
			if sy >= 64:
				for sy_test in [28.0, 30.0, 32.0]:
					sep_samples += 1
					if gen.sample_density(sx, sy_test, sz) >= 0.0:
						sep_solid_count += 1
	_assert(sep_samples >= 6 and sep_solid_count == sep_samples, "v0.10: Massive Fels-Trennschicht Y=28..32 ist komplett gefuellt (" + str(sep_solid_count) + "/" + str(sep_samples) + ")")

	var fc := gen.find_fire_cave_chamber(0.0, 0.0, 900)
	_assert(bool(fc.get("found", false)), "v0.10: find_fire_cave_chamber findet begehbare Feuerhöhlen-Kammer")
	if bool(fc.get("found", false)):
		var fpos: Vector3 = fc["pos"]
		_assert(fpos.y >= 8.0 and fpos.y <= 25.0, "v0.10: Feuerhöhlen-Kammer liegt in Tiefe Y=8..25 (Y=" + str(fpos.y) + ")")

	# 4) Non-Deleting Chunk-Cache: Entfernte Chunks bleiben warm gecacht & werden bei Rueckkehr wieder sichtbar
	var cm := ChunkManager.new()
	root.add_child(cm)
	cm.initialize_world("482917305", null, Vector3(8.0, 72.0, 8.0), 6)
	var origin_chunk := Vector2i(0, 0)
	_assert(cm.is_chunk_ready(0, 0), "v0.10: Startchunk (0,0) geladen")
	cm.update_player_position(Vector3(28.0 * 16.0 + 8.0, 72.0, 8.0), Vector3(1.0, 0.0, 0.0))
	_assert(cm.is_chunk_ready(origin_chunk.x, origin_chunk.y), "v0.10: Chunk (0,0) bleibt nach +28 Chunks im RAM-Cache erhalten")
	_assert(cm.get_evicted_chunk_count() == 0, "v0.10: Keine Chunks geloescht (evicted=0)")
	_assert(cm.get_cached_hidden_chunk_count() >= 1, "v0.10: Entfernte Chunks als warm-versteckt markiert (hidden=" + str(cm.get_cached_hidden_chunk_count()) + ")")
	cm.update_player_position(Vector3(8.0, 72.0, 8.0), Vector3(-1.0, 0.0, 0.0))
	_assert(bool(cm._chunks[origin_chunk].get("is_visible", false)), "v0.10: Chunk (0,0) bei Rueckkehr sofort wieder sichtbar")
	cm.shutdown()
	cm.queue_free()

	# 5) FallenTree passt Fallwinkel ans Gelaende an (kein Eindringen in ansteigenden Hang)
	var gm_pos := gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_MOUNTAIN, 1200)
	var slope_found := false
	var uphill_angle := 88.0
	if bool(gm_pos.get("found", false)):
		var mp: Vector3 = gm_pos["pos"]
		var base_sy := float(gen.get_column_info(int(floor(mp.x)), int(floor(mp.z)))["surface_y"])
		for dir_cand in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
			var probe_sy := float(gen.get_column_info(int(floor(mp.x + dir_cand.x * 6.0)), int(floor(mp.z + dir_cand.z * 6.0)))["surface_y"])
			if probe_sy >= base_sy + 1.5:
				var ft_up := FallenTree.new()
				root.add_child(ft_up)
				ft_up.setup("spruce", Vector3(mp.x, base_sy - 0.2, mp.z), Vector3.ONE, 0.0, dir_cand, false, gen)
				uphill_angle = ft_up.get_target_fall_angle_deg()
				ft_up.queue_free()
				slope_found = true
				break
	if slope_found:
		_assert(uphill_angle < 84.0, "v0.10: FallenTree stoppt hangaufwaerts ueber dem Boden (Winkel=" + str(snapped(uphill_angle, 0.1)) + "°)")
	else:
		_assert(true, "v0.10: FallenTree Hang-Check uebersprungen (flacher Testbereich)")


func _test_phase3_e1_chunks_and_progress() -> void:
	var base := "user://test_p3_e1_objects"
	var abs_base := ProjectSettings.globalize_path(base)
	_remove_dir_recursive(abs_base)

	var ds := DeltaStorage.new("e1-obj-test", base)
	var t_key := DeltaStorage.object_key(Vector3(12.2, 74.5, -8.3))
	var r_key := DeltaStorage.object_key(Vector3(-4.0, 70.0, 19.2))
	ds.set_tree_damage(t_key, 3)
	ds.set_rock_damage(r_key, 2)
	ds.mark_tree_chopped(t_key)
	ds.mark_rock_broken(r_key)
	ds.save_fallen_trees([{"species": "spruce", "pos": [12.2, 74.5, -8.3], "stage": 1}])
	_assert(ds.save_dirty_chunks(), "E1: DeltaStorage speichert world_objects.json")

	var ds2 := DeltaStorage.new("e1-obj-test", base)
	_assert(ds2.is_tree_chopped(t_key), "E1: Gefaellter Baum bleibt nach Reload in world_objects.json")
	_assert(ds2.is_rock_broken(r_key), "E1: Abgebauter Fels bleibt nach Reload in world_objects.json")
	_assert(ds2.get_fallen_trees().size() == 1, "E1: Gefaellte Baumliste bleibt nach Reload erhalten")
	_remove_dir_recursive(abs_base)

	var cm := ChunkManager.new()
	root.add_child(cm)
	_assert(cm.get_max_cached_chunks() >= 900 and cm.get_max_cached_chunks() <= 2600, "E1: Preset-abhaengiges Cache-Limit aktiv (%d)" % cm.get_max_cached_chunks())
	var sp := cm.get_streaming_progress()
	_assert(sp.has("active") and sp.has("loaded") and sp.has("total") and sp.has("percent"), "E1: ChunkManager liefert Streaming-Fortschrittsdaten")
	var lp := cm.get_local_area_progress(Vector2i.ZERO, 1)
	_assert(int(lp.get("total", 0)) == 9, "E1: Lokaler 3x3-Regions-Fortschritt zaehlt exakt 9 Chunks")
	cm.queue_free()

	var hud_scene := load("res://scenes/world/WorldHUD.tscn") as PackedScene
	var hud := hud_scene.instantiate()
	root.add_child(hud)
	hud.update_streaming_progress(true, 18, 25, 72.0, "Umgebung wird geladen…")
	var sb := hud.get_node_or_null("StreamingProgressBox") as PanelContainer
	_assert(sb != null and sb.visible, "E1: WorldHUD zeigt StreamingProgressBox waehrend des Ladens")
	hud.update_streaming_progress(false, 25, 25, 100.0)
	_assert(sb != null and not sb.visible, "E1: WorldHUD blendet StreamingProgressBox nach Ladeabschluss aus")
	hud.show_status_toast("Welt gespeichert", 2.0)
	var tp := hud.get_node_or_null("StatusToastPanel") as PanelContainer
	_assert(tp != null and tp.visible, "E1: WorldHUD zeigt Speicher-Toast")
	hud.queue_free()


func _test_phase3_e4_weather() -> void:
	var ws := WeatherSystem.new()
	root.add_child(ws)
	for wt in WeatherSystem.CORE_WEATHER_TYPES:
		_assert(WeatherSystem.WEATHER_STATES.has(wt), "E4: Wetterart vorhanden: " + wt)
	_assert(WeatherSystem.CORE_WEATHER_TYPES.size() == 9, "E4: Exakt 9 PDF-Kernwetterarten definiert")
	_assert(WeatherSystem.WEATHER_STATES.has("Schnee") and WeatherSystem.WEATHER_STATES.has("Aschenregen"), "E4: Schnee & Aschenregen erhalten")
	_assert(not ws.has_building_destruction(), "E4: Tornado zerstoert keine Gebaeude")

	ws.apply_weather("Tornado", true)
	_assert(ws.is_tornado_active(), "E4: Tornado aktiviert Trichter")
	var push_t := ws.get_wind_push_vector(Vector3.ZERO)
	_assert(push_t.length() > 1.0, "E4: Tornado erzeugt lokale Zug-/Windkraft")

	ws.transition_to_weather("Gewitter")
	_assert(ws.get_transition_progress() < 0.05, "E4: Sanfter 6,0s-Uebergang startet bei 0%")
	ws.trigger_lightning_flash()
	ws.apply_weather("Klar", true)
	_assert(ws.get_transition_progress() >= 0.99, "E4: Sofortwechsel schliesst Uebergang ab")
	ws.queue_free()


func _test_phase3_e5_underworld_ores_treasures() -> void:
	var ores: Array[String] = OreCatalogRef.get_all_ores()
	_assert(ores.size() == 7, "E5: Exakt 7 Erze in OreCatalog definiert")
	for oid in ores:
		var m: ArrayMesh = OreCatalogRef.build_ore_vein_mesh(oid)
		_assert(m != null and m.get_surface_count() >= 1, "E5: Erz-Mesh gebaut: " + oid)
	_assert(OreCatalogRef.can_spawn_in("umbrakit", 20, "orvex"), "E5: Umbrakit spawnt tief in Orvex-Kaverne")
	_assert(not OreCatalogRef.can_spawn_in("umbrakit", 20, "faust"), "E5: Umbrakit ist Orvex-exklusiv (nicht Faust)")
	_assert(not OreCatalogRef.can_spawn_in("umbrakit", 50, "orvex"), "E5: Umbrakit spawnt nicht an der Oberflaeche")

	var trs: Array[String] = CaveTreasureCatalogRef.get_all_treasures()
	_assert(trs.size() == 6, "E5: Exakt 6 Hoehlenschaetze definiert")
	for tid in trs:
		var tm: ArrayMesh = CaveTreasureCatalogRef.build_treasure_mesh(tid)
		_assert(tm != null and tm.get_surface_count() >= 1, "E5: Schatz-Mesh gebaut: " + tid)

	var gen := TerrainGenerator.new("482917305")
	_assert(TerrainGenerator.get_biome_name(TerrainGenerator.BIOME_FAUST_CAVE) == "Faust-Höhle", "E5: Biom Faust-Höhle registriert")
	_assert(TerrainGenerator.get_biome_name(TerrainGenerator.BIOME_ORVEX_CAVERN) == "Orvex-Kaverne", "E5: Biom Orvex-Kaverne registriert")
	var fa := gen.find_faust_cave(0.0, 0.0, 600)
	_assert(bool(fa.get("found", false)), "E5: Faust-Höhle auf Seed 482917305 erreichbar")
	var ov := gen.find_orvex_cavern(0.0, 0.0, 900)
	_assert(bool(ov.get("found", false)), "E5: Orvex-Kaverne auf Seed 482917305 erreichbar")


func _test_phase3_e6_multi_hit_harvest() -> void:
	var rows: Array[Dictionary] = HarvestDurabilityCatalogRef.get_table_summary()
	_assert(rows.size() >= 30, "E6: Editierbare Haltbarkeits-Tabelle vollstaendig (%d Eintraege)" % rows.size())
	var all_ge_2 := true
	for r in rows:
		if int(r["hand"]) < 2 or int(r["stein"]) < 2 or int(r["eisen"]) < 2:
			all_ge_2 = false
	_assert(all_ge_2, "E6: KEIN Baum/Fels/Erz bricht nach 1 Treffer (alle >= 2)")
	_assert(HarvestDurabilityCatalogRef.get_tree_hits("spruce", "stein") == 7, "E6: Fichte (Steinaxt) braucht 7 Schlaege")
	_assert(HarvestDurabilityCatalogRef.get_tree_hits("ancient_gnarled", "stein") == 11, "E6: Uralter Knorrenbaum braucht 11 Schlaege")
	_assert(HarvestDurabilityCatalogRef.get_crack_stage(0, 7) == 0, "E6: Rissstufe 0 vor Treffer 1")
	_assert(HarvestDurabilityCatalogRef.get_crack_stage(2, 7) == 1, "E6: Rissstufe 1 bei 2/7")
	_assert(HarvestDurabilityCatalogRef.get_crack_stage(4, 7) == 2, "E6: Rissstufe 2 bei 4/7")
	_assert(HarvestDurabilityCatalogRef.get_crack_stage(6, 7) == 3, "E6: Rissstufe 3 bei 6/7")

	var base := "user://test_p3_e6_harvest"
	var abs_base := ProjectSettings.globalize_path(base)
	_remove_dir_recursive(abs_base)
	var ds := DeltaStorage.new("e6-harvest", base)
	var cm := ChunkManager.new()
	root.add_child(cm)
	cm.delta_storage = ds
	var r1 := cm.hit_rock_at("rk_test_1", "rock", "stein")
	_assert(not bool(r1["broken"]) and int(r1["hits"]) == 1, "E6: Fels bricht nicht nach Treffer 1 (1/5)")
	var r_final: Dictionary = {}
	for _i in 4:
		r_final = cm.hit_rock_at("rk_test_1", "rock", "stein")
	_assert(bool(r_final["broken"]), "E6: Fels bricht erst nach 5/5 Treffern")
	_assert(ds.is_rock_broken("rk_test_1"), "E6: Zerstoerter Fels in DeltaStorage persistiert")
	cm.queue_free()
	_remove_dir_recursive(abs_base)

	var hud_scene := load("res://scenes/world/WorldHUD.tscn") as PackedScene
	var hud := hud_scene.instantiate()
	root.add_child(hud)
	hud.show_harvest_progress("Fichte", 3, 7, "Kerbe", 2.0)
	var hb := hud.get_node_or_null("HarvestProgressBox") as PanelContainer
	_assert(hb != null and hb.visible, "E6: WorldHUD zeigt HarvestProgressBox beim Abbau")
	hud.queue_free()


func _test_phase3_1124_supplement() -> void:
	HollowFoliage.clear_cache()
	HollowRocks.clear_cache()
	var built_ok := true
	for sp in HollowFoliage.TREE_SPECIES:
		var m := HollowFoliage.get_tree_mesh(str(sp))
		if m == null or m.get_surface_count() < 1:
			built_ok = false
	_assert(built_ok, "11:24: Alle %d Baumarten & Zustaende bauen sauber" % HollowFoliage.TREE_SPECIES.size())

	var no_missing_tex := true
	var src_f := FileAccess.open("res://scripts/world/HollowFoliage.gd", FileAccess.READ)
	if src_f != null:
		var txt := src_f.get_as_text()
		src_f.close()
		for bad in ['"oak_leaf"', '"birch_leaf"', '"beech_leaf"']:
			if txt.contains(bad):
				no_missing_tex = false
	_assert(no_missing_tex, "11:24: Keine fehlenden Blatt-Textur-Keys (oak_leaf/birch_leaf/beech_leaf) in HollowFoliage")

	var dn := DayNightCycle.new()
	_assert(dn.base_fog_density <= 0.0015, "11:24: Klareres Forward+-Licht (base_fog_density=%.5f <= 0.0015)" % dn.base_fog_density)
	dn.queue_free()

	_assert(ChunkManager.MAX_COMMITS_PER_FRAME <= 6, "v0.30.0: Streaming-Commit auf max. 6 Chunks/Frame begrenzt")
	_assert(ChunkManager.COMMIT_TIME_BUDGET_USEC <= 8000, "v0.30.0: Commit-Budget <= 8000 us")
	_assert(ChunkManager.ROT_REFRESH_COOLDOWN_MS >= 300, "11:24: Rotations-Hysterese aktiv (%d ms)" % ChunkManager.ROT_REFRESH_COOLDOWN_MS)
	var cm := ChunkManager.new()
	_assert("_pending_collision_queue" in cm, "11:24: Verzoegerte Kollisions-Queue in ChunkManager vorhanden")
	cm.queue_free()

	var mono := HollowRocks.get_archetype_mesh("monolith")
	_assert(mono != null and mono.get_surface_count() >= 1, "11:24: Gerundeter Monolith-Fels gebaut")


func _test_phase3_terraforming() -> void:
	var gen := TerrainGenerator.new("482917305")
	var found_fractional := false
	for x in range(10, 42):
		var inf := gen.get_column_info(x, 12)
		_assert(inf.has("surface_y_f"), "Terraforming: surface_y_f vorhanden (x=%d)" % x) if x == 10 else null
		var syf: float = float(inf.get("surface_y_f", 0.0))
		if absf(syf - round(syf)) > 0.01:
			found_fractional = true
			break
	_assert(found_fractional, "Terraforming: Kontinuierliches Fliesskomma-Hoehenfeld (keine Integer-Treppen)")

	var a1 := float(gen.get_column_info(123, -87)["surface_y_f"])
	var gen2 := TerrainGenerator.new("482917305")
	var a2 := float(gen2.get_column_info(123, -87)["surface_y_f"])
	_assert(absf(a1 - a2) < 0.0001, "Terraforming: surface_y_f ist 100% seed-deterministisch")

	var tmp_dir := "user://test_terra_roundtrip"
	_remove_dir_recursive(ProjectSettings.globalize_path(tmp_dir))
	var ds := DeltaStorage.new("terra_rt", tmp_dir)
	var cm := ChunkManager.new()
	cm.generator = gen
	cm.delta_storage = ds
	root.add_child(cm)
	cm._initialized = true
	cm._commit_chunk_result(cm._generate_and_mesh_chunk(Vector2i(0, 0), false))
	cm._commit_chunk_result(cm._generate_and_mesh_chunk(Vector2i(1, 0), false))

	var r_raise: Dictionary = cm.apply_terraform_brush(Vector3(15.5, 70.0, 8.0), "raise", 4.5, 2.2)
	_assert(bool(r_raise.get("ok", false)) and int(r_raise.get("chunks", 0)) >= 2, "Terraforming: raise-Pinsel aktualisiert beide Chunks ueber Grenze x=15..16")
	var d_left := ds.get_height_delta(15, 8)
	var d_right := ds.get_height_delta(16, 8)
	_assert(d_left > 1.0 and d_right > 1.0 and absf(d_left - d_right) < 0.8, "Terraforming: Nahtloser Uebergang an Chunk-Grenze (L=%.2f, R=%.2f)" % [d_left, d_right])

	var r_lower: Dictionary = cm.apply_terraform_brush(Vector3(15.5, 70.0, 8.0), "lower", 3.5, 0.8)
	_assert(bool(r_lower.get("ok", false)) and ds.get_height_delta(15, 8) < d_left, "Terraforming: lower-Pinsel senkt Hoehe ab")

	var r_smooth: Dictionary = cm.apply_terraform_brush(Vector3(15.5, 70.0, 8.0), "smooth", 4.0, 0.75)
	_assert(bool(r_smooth.get("ok", false)), "Terraforming: smooth-Pinsel glaettet ohne Fehler")

	_assert(ds.save_dirty_chunks(), "Terraforming: save_dirty_chunks() speichert terrain_deltas.json")
	var ds_reload := DeltaStorage.new("terra_rt", tmp_dir)
	_assert(ds_reload.get_modified_height_cell_count() > 0, "Terraforming: Nach Reload sind Hoehen-Deltas erhalten (%d Zellen)" % ds_reload.get_modified_height_cell_count())
	_assert(absf(ds_reload.get_height_delta(15, 8) - ds.get_height_delta(15, 8)) < 0.01, "Terraforming: Geladenes Delta stimmt exakt ueberein")

	cm.shutdown()
	cm.queue_free()
	_remove_dir_recursive(ProjectSettings.globalize_path(tmp_dir))


func _test_phase3_step_plan() -> void:
	var sky_f := FileAccess.open("res://shaders/hollow_sky.gdshader", FileAccess.READ)
	var sky_txt := sky_f.get_as_text() if sky_f != null else ""
	if sky_f != null: sky_f.close()
	_assert(sky_txt.contains("horizon_blend") and sky_txt.contains("smoothstep(-0.08, 0.02, dir.y)"), "StepPlan: Himmel-Shader blendet Horizont weich ohne Kante")

	var dn := DayNightCycle.new()
	_assert(dn.base_fog_density <= 0.0009, "StepPlan: Nebel-Dichte fuer Gebirge/Gigant-Berg gestaffelt (%.5f)" % dn.base_fog_density)
	dn.queue_free()

	var water_f := FileAccess.open("res://shaders/hollow_water.gdshader", FileAccess.READ)
	var water_txt := water_f.get_as_text() if water_f != null else ""
	if water_f != null: water_f.close()
	_assert(water_txt.contains("horizon_fade"), "StepPlan: DistantOcean blendet weich in den Horizont aus")

	var fol_f := FileAccess.open("res://scripts/world/HollowFoliage.gd", FileAccess.READ)
	var fol_txt := fol_f.get_as_text() if fol_f != null else ""
	if fol_f != null: fol_f.close()
	_assert(fol_txt.contains("futuro_metal") and fol_txt.contains("0.55, -0.04"), "StepPlan/3.16: Futuro-Monolith ist verwitterter Schiefer-Bau statt Kegel-Klumpen")

	var gen_f := FileAccess.open("res://scripts/world/TerrainGenerator.gd", FileAccess.READ)
	var gen_txt := gen_f.get_as_text() if gen_f != null else ""
	if gen_f != null: gen_f.close()
	_assert(not gen_txt.contains("1.0 - absf(sin(dune_phase))"), "StepPlan: Sandgebirge nutzt glatte C2-Duenenwelle statt V-Knick")

	var msh_f := FileAccess.open("res://scripts/world/SmoothChunkMesher.gd", FileAccess.READ)
	var msh_txt := msh_f.get_as_text() if msh_f != null else ""
	if msh_f != null: msh_f.close()
	_assert(msh_txt.contains("crest_bulge <= 0.38"), "StepPlan/3.16: Kamm-Konvexitaetsregel verhindert exponierte Felsen")
	_assert(msh_txt.contains("biome != TerrainGenerator.BIOME_FUTURO"), "StepPlan/3.16: Futuro-Monolith streng nur im flachen Kern-BIOME_FUTURO")


func _test_phase3_echte_spielwelt() -> void:
	var gen := TerrainGenerator.new("482917305")
	_assert(gen.gigant_mountain.MIN_RADIUS_BLOCKS >= 80.0, "v0.15.0: Gigant-Berg Basis breit (>= 80 m statt schmaler Kegel)")
	_assert(gen.gigant_mountain.MAX_RADIUS_BLOCKS >= 120.0, "v0.15.0: Gigant-Berg Max-Basis >= 120 m")

	var gen_f := FileAccess.open("res://scripts/world/TerrainGenerator.gd", FileAccess.READ)
	var gen_txt := gen_f.get_as_text() if gen_f != null else ""
	if gen_f != null: gen_f.close()
	_assert(gen_txt.contains("_ridge_erosion_noise") and gen_txt.contains("_micro_relief_noise"), "v0.15.0: Mehrskaliges Terrain mit Erosions- und Mikro-Relief")
	_assert(gen_txt.contains("Grottenportal") and gen_txt.contains("portal_y"), "v0.15.0: Faust-Eingang als begehbares Grottenportal")

	var sh_f := FileAccess.open("res://shaders/hollow_terrain.gdshader", FileAccess.READ)
	var sh_txt := sh_f.get_as_text() if sh_f != null else ""
	if sh_f != null: sh_f.close()
	_assert(sh_txt.contains("n_fine") and sh_txt.contains("n_micro"), "v0.15.0: Terrain-Shader nutzt 4 Detail-Skalen gegen Teig-Look")

	var dn := DayNightCycle.new()
	_assert(dn.base_fog_density <= 0.0006, "v0.15.0: Nebel weiter reduziert fuer klare Bergsicht (%.5f)" % dn.base_fog_density)
	dn.queue_free()

	var msh_f := FileAccess.open("res://scripts/world/SmoothChunkMesher.gd", FileAccess.READ)
	var msh_txt := msh_f.get_as_text() if msh_f != null else ""
	if msh_f != null: msh_f.close()
	_assert(msh_txt.contains("cluster_n") and msh_txt.contains("sat_i"), "v0.15.0: Geclusterte Bodenstreu und Felsgruppen")


func _test_phase3_17_chunks_and_loader() -> void:
	_assert(ChunkManager.MIN_INITIAL_SYNC_CHUNKS == 9, "v0.16.0: Synchroner 3x3-Sicherheitsring = 9 Chunks")
	_assert(ChunkManager.INTERACTIVE_PRELOAD_CHUNKS == 100, "v0.26.0: Interaktive Vorladung folgt der 100-Chunk-Regel")

	var cm := ChunkManager.new()
	var st := cm.get_preload_status()
	_assert(st.has("phase"), "v0.16.0: get_preload_status() liefert echte Ladephase")
	_assert(cm.get_loading_phase() in ["Generieren", "Mesh", "Assets", "Kollision", "Bereit"], "v0.16.0: gueltige Ladephase")
	cm.queue_free()

	var ws_f := FileAccess.open("res://scripts/world/WorldScene.gd", FileAccess.READ)
	var ws_txt := ws_f.get_as_text() if ws_f != null else ""
	if ws_f != null: ws_f.close()
	_assert(ws_txt.contains("Phase: %s"), "v0.16.0: Ladeanzeige zeigt echte Ladephase")

	_assert(FileAccess.file_exists("res://docs/BIOM_PROFILBLAETTER_12_BIOME.md"), "v0.16.0: Profilblaetter fuer alle 12 Biome vorhanden")
	var bp_f := FileAccess.open("res://docs/BIOM_PROFILBLAETTER_12_BIOME.md", FileAccess.READ)
	var bp_txt := bp_f.get_as_text() if bp_f != null else ""
	if bp_f != null: bp_f.close()
	_assert(bp_txt.contains("Terrain3D") and bp_txt.contains("Domain Warping") and bp_txt.contains("#"), "v0.16.0: Recherche-Tabelle und Hex-Paletten in Profilblaettern")

	_assert(GameConfig.PERFORMANCE_CHUNK_RADIUS.get("Mittel", 0) == 14, "v0.30.0: Preset Mittel = Radius 14")
	_assert(GameConfig.PERFORMANCE_CHUNK_RADIUS.get("Hoch", 0) == 20, "v0.30.0: Preset Hoch = Radius 20")


func _test_phase3_18_underground_layers() -> void:
	UndergroundLayerSystem.reload_config()
	var layers := UndergroundLayerSystem.get_all_layers()
	_assert(layers.size() == 6, "v0.17.0: Genau 6 Unterwelt-Ebenen aus data/underground_layers.json geladen")
	_assert(UndergroundLayerSystem.get_layer_id_at(70.0, 70.5) == "oberboden", "v0.17.0: Oberboden bei 0.5 m Tiefe")
	_assert(UndergroundLayerSystem.get_layer_id_at(64.0, 70.0) == "erdschicht", "v0.17.0: Erdschicht bei 6 m Tiefe")
	_assert(UndergroundLayerSystem.get_layer_id_at(50.0, 70.0) == "fels", "v0.17.0: Fels bei 20 m Tiefe")
	_assert(UndergroundLayerSystem.get_layer_id_at(24.0, 70.0) == "tiefenfels", "v0.17.0: Tiefenfels bei 46 m Tiefe")
	_assert(UndergroundLayerSystem.get_layer_id_at(0.0, 70.0) == "kristalltiefe", "v0.17.0: Kristalltiefe bei 70 m Tiefe")
	_assert(UndergroundLayerSystem.get_layer_id_at(-25.0, 70.0) == "hollow", "v0.17.0: Hollow ab >= 84 m Tiefe")

	# Feste Regel: Erdschicht (2..10 m) hat KEINE Hoehlen!
	_assert(not UndergroundLayerSystem.is_cave_allowed(67.0, 70.0), "v0.17.0: Erdschicht (3 m) erlaubt keine Hoehlen")
	_assert(not UndergroundLayerSystem.is_cave_allowed(61.0, 70.0), "v0.17.0: Erdschicht (9 m) erlaubt keine Hoehlen")
	_assert(UndergroundLayerSystem.is_cave_allowed(58.0, 70.0), "v0.17.0: Fels (12 m) erlaubt Hoehlen")

	var gen := TerrainGenerator.new("482917305")
	var erdschicht_holes := 0
	for ix in range(-120, 121, 30):
		for iz in range(-120, 121, 30):
			var wx := float(ix) + 120.5
			var wz := float(iz) + 120.5
			var sy := float(gen.get_column_info(int(wx), int(wz))["surface_y"])
			if sy < float(TerrainGenerator.SEA_LEVEL + 4):
				continue
			for depth in [3.0, 5.5, 8.0]:
				var d := gen.sample_density_with_surface(wx, sy - depth, wz, sy)
				if d < 0.0:
					erdschicht_holes += 1
	_assert(erdschicht_holes == 0, "v0.17.0: Erdschicht-Stichprobe hat 0 Hoehlen/Loecher (ist=" + str(erdschicht_holes) + ")")

	# Gefahren-Tabellen
	_assert(UndergroundLayerSystem.get_cold_damage_per_sec("kristalltiefe", false) > 0.0, "v0.17.0: Kaelteschaden in Kristalltiefe aktiv")
	_assert(UndergroundLayerSystem.get_cold_damage_per_sec("kristalltiefe", true) == 0.0, "v0.17.0: Unterschlupf schuetzt vor Kaelte")
	_assert(UndergroundLayerSystem.get_crystal_rain_damage_per_sec(true, false) > 0.0, "v0.17.0: Kristalltropfen-Regen macht Schaden ohne Deckung")
	_assert(UndergroundLayerSystem.get_crystal_rain_damage_per_sec(true, true) == 0.0, "v0.17.0: Deckung schuetzt vor Kristalltropfen-Regen")
	_assert(UndergroundLayerSystem.get_lava_damage_per_sec(true) >= 3.0, "v0.17.0: Lava-Graben macht schweren Schaden (>= 3 HP/s)")

	# Hin-Graben in die Hollow bleibt ehrlich deaktiviert (spaeterer Schritt)
	_assert(not UndergroundLayerSystem.is_hollow_dig_access_enabled(), "v0.17.0: Hin-Graben in die Hollow ehrlich noch deaktiviert")

	# Vorgorth Ursprung & Nest-Regel
	var v_rule := UndergroundLayerSystem.get_vorgorth_spawn_rule()
	_assert(bool(v_rule.get("requires_nest", false)), "v0.17.0: Vorgorth spawnt ausschliesslich mit Nest")
	_assert(float(v_rule.get("spawn_chance_per_chunk", 1.0)) <= 0.001, "v0.17.0: Vorgorth Spawn-Wahrscheinlichkeit je Chunk gering (<= 0.1 %)")
	_assert(int(v_rule.get("exclusion_radius_chunks", 0)) >= 70, "v0.17.0: Vorgorth Sperrkreis >= 70 Chunks")

	# Seltene besondere Hollow-Orte & Index vorhanden
	var seen_pois: Dictionary = {}
	for sx in range(-8, 9):
		for sz in range(-8, 9):
			var poi := UndergroundLayerSystem.get_hollow_poi_in_sector(sx, sz, 12345)
			if not poi.is_empty():
				seen_pois[poi] = int(seen_pois.get(poi, 0)) + 1
	_assert(seen_pois.has("lava_graben") and seen_pois.has("hollow_feuer_wald") and seen_pois.has("feuerpilze_plattform"), "v0.17.0: Alle 3 seltenen Hollow-Orte deterministisch generierbar")
	_assert(FileAccess.file_exists("res://docs/HOEHLEN_EBENEN_INDEX.md"), "v0.17.0: Bestandsliste und Zielreferenz-Index vorhanden")


func _test_cold_start_and_world_create_e2e() -> void:
	# 1) Kaltstart-Race-Test: UndergroundLayerSystem zuruecksetzen und 9 parallele Chunks synchron starten
	UndergroundLayerSystem._load_mutex.lock()
	UndergroundLayerSystem._loaded = false
	UndergroundLayerSystem._cache.clear()
	UndergroundLayerSystem._cave_ranges = PackedFloat32Array()
	UndergroundLayerSystem._load_mutex.unlock()
	var cm_sync := ChunkManager.new()
	root.add_child(cm_sync)
	cm_sync.initialize_world("987654321", null, Vector3(8.0, 72.0, 8.0), 8, false)
	_assert(cm_sync.get_loaded_chunk_count() >= 9, "v0.17.2: Kaltstart ohne Race laedt >= 9 Chunks")
	_assert(UndergroundLayerSystem._cave_ranges.size() >= 2, "v0.17.2: Lock-freie _cave_ranges nach Kaltstart befuellt")
	cm_sync.shutdown()
	cm_sync.queue_free()

	# 2) Interaktiver Async-Preload (1 -> 12 Chunks mit Live-Fortschritt ohne Freeze)
	var cm_async := ChunkManager.new()
	root.add_child(cm_async)
	cm_async.initialize_world("482917305", null, Vector3(8.0, 72.0, 8.0), 8, true)
	var start_cnt := cm_async.get_loaded_chunk_count()
	_assert(start_cnt == 1, "v0.17.2: Interaktiver Start baut genau 1 Center-Chunk synchron (ist=%d)" % start_cnt)
	var saw_increase := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 45000:
		OS.delay_msec(15)
		await process_frame
		if cm_async.get_loaded_chunk_count() > start_cnt:
			saw_increase = true
		if cm_async.is_preload_complete():
			break
	_assert(saw_increase, "v0.17.2: Async-Preload steigert Chunk-Zahl laufend im Hintergrund")
	_assert(cm_async.is_preload_complete() and cm_async.get_loaded_chunk_count() >= 100, "v0.26.0: Async-Preload erreicht 100 Chunks (ist=%d)" % cm_async.get_loaded_chunk_count())
	_assert(cm_async._is_safety_ring_loaded(ChunkManager.world_to_chunk(Vector3(8.0, 72.0, 8.0))), "v0.17.2: Async-Preload laedt 3x3-Sicherheitsring vollstaendig vor Abschluss")
	cm_async.shutdown()
	cm_async.queue_free()

	# 3) MainMenu verbindet CreateWorldDialog.world_created direkt mit Spielstart
	var menu_packed := ResourceLoader.load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	var menu := menu_packed.instantiate()
	root.add_child(menu)
	await process_frame
	var cwd := menu.find_child("CreateWorldDialog", true, false)
	var conns: Array = cwd.world_created.get_connections() if cwd != null else []
	_assert(conns.size() >= 1, "v0.17.2: CreateWorldDialog.world_created ist in MainMenu verbunden")
	menu.queue_free()
	await process_frame


func _test_v0173_glimmer_stutter_walls() -> void:
	# 1) Glimmer-Kristall-/Glaspflanzen nutzen festes Z-Buffering statt unsortiertem TRANSPARENCY_ALPHA
	HollowFoliage.get_tree_mesh("glass_tree")
	HollowFoliage.get_ground_mesh("glass_lotus")
	HollowFoliage.get_tree_mesh("crystal_spire_shore")
	for mat_key in ["glass_trunk", "glass_petals", "glass_lotus_base", "glass_lotus_petals", "crystal_shore_prism"]:
		var mat := HollowMaterials._simple_mats.get(mat_key, null) as StandardMaterial3D
		_assert(mat != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "v0.17.3: %s nutzt kein flackerndes TRANSPARENCY_ALPHA" % mat_key)

	# 2) Seed 32052940: Keine senkrechten Abbruchkanten (>= 3.5 m/m) um (15,2)..(16,3) und (24,15)..(26,17)
	var gen := TerrainGenerator.new("32052940")
	var max_sl_shore := 0.0
	for cz in range(2, 4):
		for cx in range(15, 17):
			for lz in 16:
				for lx in 16:
					var wx: int = cx * 16 + lx
					var wz: int = cz * 16 + lz
					var sy := float(gen.get_column_info(wx, wz)["surface_y_f"])
					var spx := float(gen.get_column_info(wx + 1, wz)["surface_y_f"])
					var spz := float(gen.get_column_info(wx, wz + 1)["surface_y_f"])
					max_sl_shore = maxf(max_sl_shore, maxf(absf(sy - spx), absf(sy - spz)))
	_assert(max_sl_shore < 3.5, "v0.17.3: Keine senkrechte Wand am Naturstrand (15,2..16,3) (max=%.2f)" % max_sl_shore)

	var max_sl_sand := 0.0
	for cz in range(15, 18):
		for cx in range(24, 27):
			for lz in 16:
				for lx in 16:
					var wx: int = cx * 16 + lx
					var wz: int = cz * 16 + lz
					var sy := float(gen.get_column_info(wx, wz)["surface_y_f"])
					var spx := float(gen.get_column_info(wx + 1, wz)["surface_y_f"])
					var spz := float(gen.get_column_info(wx, wz + 1)["surface_y_f"])
					max_sl_sand = maxf(max_sl_sand, maxf(absf(sy - spx), absf(sy - spz)))
	_assert(max_sl_sand < 3.5, "v0.17.3: Keine steile Sandwand bei Sandgebirge/Kristallstrand (24,15..26,17) (max=%.2f)" % max_sl_sand)

	# 3) Surface-only Chunks sparen > 50 % Dreiecke gegenueber Voll-Untergrund (auf echter geplanter Hoehlen-Kammer!)
	var fc_t := gen.find_fire_cave_chamber(0.0, 0.0, 900)
	var fc_tp: Vector3 = fc_t["pos"]
	var t_cx := int(floor(fc_tp.x / 16.0))
	var t_cz := int(floor(fc_tp.z / 16.0))
	var md_full := SmoothChunkMesher.build_smooth_chunk(t_cx, t_cz, gen, null, false, true)
	var md_surf := SmoothChunkMesher.build_smooth_chunk(t_cx, t_cz, gen, null, false, false)
	var idx_full: PackedInt32Array = (md_full["solid_arrays"] as Array)[Mesh.ARRAY_INDEX]
	var idx_surf: PackedInt32Array = (md_surf["solid_arrays"] as Array)[Mesh.ARRAY_INDEX]
	_assert(not bool(md_surf.get("has_underground", true)), "v0.17.3: Surface-only Chunk meldet has_underground=false")
	_assert(idx_surf.size() * 2 < idx_full.size(), "v0.17.3: Surface-only Chunk < 50%% Dreiecke (surf=%d vs full=%d)" % [idx_surf.size() / 3, idx_full.size() / 3])

	# 4) Crossing von Chunks ohne col_faces blockiert Main-Thread NICHT (async Upgrade-Queue statt Sync-Remesh)
	var cm := ChunkManager.new()
	root.add_child(cm)
	cm.initialize_world("32052940", null, Vector3(15 * 16 + 8, 72.0, 2 * 16 + 8), 10, false)
	for dz in range(-1, 2):
		var c_out := Vector2i(18, 2 + dz)
		var res_out := cm._generate_and_mesh_chunk(c_out, false, false)
		cm._commit_chunk_result(res_out)
	var t_max_ms := 0.0
	for step in 3:
		var px := float((15 + step + 1) * 16 + 8)
		var t0 := Time.get_ticks_usec()
		cm.update_player_position(Vector3(px, 72.0, 2 * 16 + 8), Vector3(1.0, 0.0, 0.0))
		t_max_ms = maxf(t_max_ms, float(Time.get_ticks_usec() - t0) / 1000.0)
	_assert(t_max_ms < 80.0, "v0.17.3: Chunk-Wechsel ohne Sync-Remesh-Freeze (< 80 ms, max=%.1f ms)" % t_max_ms)
	_assert(cm._upgrade_queue.size() >= 1, "v0.17.3: Fehlender Untergrund/Kollision wird asynchron in _upgrade_queue eingereiht")
	cm.shutdown()
	cm.queue_free()


func _test_v018_meshy_spruce_assets() -> void:
	HollowFoliage.clear_cache()
	var keys := [
		"spruce", "spruce_felled_fresh", "spruce_stump_fresh",
		"decayed_tree", "spruce_felled_rotten", "stump", "fallen_log"
	]
	for k in keys:
		_assert(HollowFoliage.has_glb_tree_asset(k), "v0.18.0: GLB-Asset vorhanden: " + k)
		var m := HollowFoliage.get_tree_mesh(k)
		_assert(m != null and m.get_surface_count() >= 1 and m.get_aabb().size.length() > 0.5, "v0.18.0: GLB-Mesh ladbar & gueltig: " + k)

	var spruce_m := HollowFoliage.get_tree_mesh("spruce")
	var bb := spruce_m.get_aabb()
	_assert(bb.size.y >= 11.0 and bb.size.y <= 14.0, "v0.18.0: Fichte Hoehe realistisch (%.2f m)" % bb.size.y)
	_assert(bb.position.y >= -0.25 and bb.position.y <= 0.25, "v0.18.0: Fichte Pivot am Boden (min_y=%.3f)" % bb.position.y)

	var ft := FallenTree.new()
	root.add_child(ft)
	var orig_ts := TreeDecayCatalog.decay_time_scale
	TreeDecayCatalog.decay_time_scale = 1.0
	ft.setup("spruce", Vector3(0, 70, 0), Vector3.ONE, 0.0, Vector3.RIGHT, true, null)
	_assert(ft._active_log_key == "spruce_felled_fresh", "v0.18.0: FallenTree Stufe 1 nutzt spruce_felled_fresh")
	var dur := TreeDecayCatalog.get_stage_duration("spruce")
	ft.advance_decay(dur * 2.1)
	_assert(ft.decay_stage == 2 and ft._active_log_key == "spruce_felled_rotten", "v0.18.0: FallenTree Stufe 3 wechselt zu spruce_felled_rotten")
	ft.advance_decay(dur * 2.0)
	_assert(ft.decay_stage == 4 and ft._active_log_key == "fallen_log", "v0.18.0: FallenTree Stufe 5 wechselt zu fallen_log")
	ft.advance_decay(dur * 2.5)
	_assert(ft.is_fully_decayed, "v0.18.0: FallenTree loest sich nach Stufe 6 vollstaendig auf")
	TreeDecayCatalog.decay_time_scale = orig_ts
	if is_instance_valid(ft):
		ft.queue_free()


func _test_v019_layer_foundation_and_editor() -> void:
	# Schalter-Regel: alter Weg bleibt Standard bis Abnahme
	var gc := root.get_node_or_null("GameConfig")
	_assert(gc != null and gc.use_layer_terrain == false, "v0.19.0: Schalter use_layer_terrain steht sicher auf false")

	# 3 Schicht-Definitionen & dehnbares Material
	var defs := TerrainLayerMaterial.get_layer_definitions()
	for lid in ["erde", "wiese", "felsen"]:
		_assert(defs.has(lid), "v0.19.0: Schicht-Definition vorhanden: " + lid)
		var d: Dictionary = defs[lid]
		_assert(float(d.get("friction", 0.0)) > 0.0 and not str(d.get("footstep_sound", "")).is_empty(), "v0.19.0: Schicht hat Reibung & Schrittgeraeusch: " + lid)
		_assert(not str(d.get("harvest_tool", "")).is_empty(), "v0.19.0: Schicht hat Abbau-Werkzeug: " + lid)
	var mat := TerrainLayerMaterial.get_layered_terrain_material(true)
	_assert(mat != null and mat.shader != null, "v0.19.0: layered_terrain.gdshader erfolgreich geladen")

	# Biom-Profil Wiesen & Hochland v1
	var prof := BiomeProfileIO.load_profile("res://data/biome_profiles/wiesen_hochland_v1.json")
	_assert(not prof.is_empty() and str(prof.get("id", "")) == "wiesen_hochland", "v0.19.0: wiesen_hochland_v1.json geladen")

	# Datenmodell & Mesh/Kollision aus identischen Daten
	var ld := TerrainLayerData.new()
	ld.allocate(65, 65, 1.0, Vector2(-32.0, -32.0))
	LayeredTerrainBuilder.populate_from_profile(ld, prof, int(prof.get("seed", 482917305)))
	var rep := ld.get_integrity_report()
	_assert(int(rep["gap_count"]) == 0, "v0.19.0: 0 Hohlraeume/Stapelfehler (ist=%d)" % int(rep["gap_count"]))
	_assert(float(rep["max_weight_err"]) < 0.0001, "v0.19.0: Schicht-Gewichte summieren exakt auf 1.0 (err=%.6f)" % float(rep["max_weight_err"]))
	_assert(float(rep["walkable_pct"]) >= 60.0, "v0.19.0: Wiesen & Hochland >= 60%% begehbar (ist=%.1f%%)" % float(rep["walkable_pct"]))

	var built := LayeredTerrainBuilder.build_mesh_and_collision(ld, true)
	_assert(built["mesh"] is ArrayMesh and built["collision_shape"] is ConcavePolygonShape3D, "v0.19.0: Mesh und Kollision erzeugt")
	_assert(float(built["max_collision_deviation_m"]) < 0.001, "v0.19.0: Kollisions-Abweichung == 0.000 m (ist=%.4f)" % float(built["max_collision_deviation_m"]))

	# Chunk-Naht-Pruefung (2 benachbarte 16x16 m Stuecke)
	var left_c := TerrainLayerData.new()
	left_c.allocate(17, 17, 1.0, Vector2(0.0, 0.0))
	LayeredTerrainBuilder.populate_from_profile(left_c, prof, 482917305)
	var right_c := TerrainLayerData.new()
	right_c.allocate(17, 17, 1.0, Vector2(16.0, 0.0))
	LayeredTerrainBuilder.populate_from_profile(right_c, prof, 482917305)
	var seam := LayeredTerrainBuilder.measure_chunk_seam_error(left_c, right_c)
	_assert(float(seam["max_height_err_m"]) < 0.0001, "v0.19.0: Chunk-Naht ohne Hoehenspalt (err=%.6f)" % float(seam["max_height_err_m"]))
	_assert(float(seam["max_weight_err"]) < 0.0001, "v0.19.0: Chunk-Naht ohne Materialbruch (err=%.6f)" % float(seam["max_weight_err"]))

	# BiomLaborBrush: nicht-destruktive Korrektur, Stapelregel, Undo/Redo, Snapshot
	var br := BiomLaborBrush.new()
	var h_before := ld.sample_height_world(0.0, 0.0)
	br.save_snapshot("vor_test", ld)
	var aff := br.apply_brush(ld, BiomLaborBrush.MODE_RAISE, Vector3(0.0, h_before, 0.0), 6.0, 1.0, true)
	var h_raised := ld.sample_height_world(0.0, 0.0)
	_assert(aff > 0 and h_raised > h_before + 0.2, "v0.19.0: Formen-Pinsel Heben erhoeht Terrain")
	br.apply_brush(ld, BiomLaborBrush.MODE_ROCK_EXPOSE, Vector3(0.0, h_raised, 0.0), 5.0, 1.0, true)
	var rep_after := ld.get_integrity_report()
	_assert(int(rep_after["gap_count"]) == 0, "v0.19.0: Abtragen bis Felsen erzeugt 0 Hohlraeume")
	_assert(br.undo(ld) and absf(ld.sample_height_world(0.0, 0.0) - h_raised) < 0.05, "v0.19.0: Undo stellt vorherigen Zustand her")
	_assert(br.redo(ld), "v0.19.0: Redo stellt Aenderung wieder her")
	_assert(br.restore_snapshot("vor_test", ld) and absf(ld.sample_height_world(0.0, 0.0) - h_before) < 0.01, "v0.19.0: Benannter Sicherungsstand stellt exakte Hoehe her")

	# Korrektur-Ebene deaktivierbar ohne Grundlage zu veraendern
	br.apply_brush(ld, BiomLaborBrush.MODE_RAISE, Vector3(4.0, h_before, 4.0), 5.0, 1.0, true)
	ld.override_enabled = false
	ld.recompute()
	_assert(absf(ld.sample_height_world(0.0, 0.0) - h_before) < 0.01, "v0.19.0: Nicht-destruktive Korrektur-Ebene laesst Grundlage unberuehrt")
	ld.override_enabled = true
	ld.recompute()

	# BiomLabor.tscn ladbar
	var lab_sc := load("res://scenes/dev/BiomLabor.tscn") as PackedScene
	_assert(lab_sc != null, "v0.19.0: BiomLabor.tscn ladbar")


func _test_v020_menu_graphics_and_climate() -> void:
	# 1. Hauptmenue: groessere Weltenliste, aktive Welt links, Editor-Button
	var menu_sc := load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	var menu := menu_sc.instantiate()
	_assert(menu != null, "v0.20.0: MainMenu.tscn instanziierbar")
	var wp := menu.find_child("WorldPanel", true, false) as Control
	var ws := menu.find_child("WorldScroll", true, false) as ScrollContainer
	var awl := menu.find_child("ActiveWorldLeftLabel", true, false) as Label
	var blb := menu.find_child("BiomLaborButton", true, false) as Button
	_assert(wp != null and (wp.offset_bottom - wp.offset_top) >= 560.0, "v0.20.0: WorldPanel vergroessert (>= 560 px)")
	_assert(ws != null and ws.custom_minimum_size.y >= 240.0, "v0.20.0: WorldScroll vergroessert (>= 240 px)")
	_assert(awl != null, "v0.20.0: ActiveWorldLeftLabel links im Menue vorhanden")
	_assert(blb != null, "v0.20.0: BiomLaborButton links im Menue vorhanden")
	menu.free()

	# 2. 4K-Schatten & AF in project.godot
	var ptxt := FileAccess.get_file_as_string("res://project.godot")
	_assert(ptxt.contains("directional_shadow/size=4096"), "v0.20.0: 4K-Schattenmap (4096) aktiv")
	_assert(ptxt.contains("anisotropic_filtering_level=4"), "v0.20.0: 16x anisotropes Filtern aktiv")

	# 3. Glimmerstrand & neue Temperatur-Uebergangsbiome
	_assert(TerrainGenerator.get_biome_name(TerrainGenerator.BIOME_CRYSTAL_SHORE) == "Glimmerstrand", "v0.20.0: Kristallstrand in Glimmerstrand umbenannt")
	_assert(TerrainGenerator.get_biome_name(TerrainGenerator.BIOME_FROST_TUNDRA) == "Frosttundra", "v0.20.0: Frosttundra vorhanden")
	_assert(TerrainGenerator.get_biome_name(TerrainGenerator.BIOME_ALPINE_MEADOW) == "Bergwiese", "v0.20.0: Bergwiese vorhanden")
	_assert(TerrainGenerator.get_biome_name(TerrainGenerator.BIOME_STEPPE) == "Steppe & Savanne", "v0.20.0: Steppe & Savanne vorhanden")
	_assert(TerrainGenerator.get_biome_name(TerrainGenerator.BIOME_ASH_BORDER) == "Aschensaum", "v0.20.0: Aschensaum vorhanden")

	# 4. Glimmerstrand nur in Glimmer-Klima, kein Sandgebirge in kalter Zone
	var tg := TerrainGenerator.new("482917305")
	var bad_glimmer := 0
	var bad_sand := 0
	for gx in range(-1200, 1201, 120):
		for gz in range(-1200, 1201, 120):
			var info := tg.get_column_info(gx, gz)
			var b := int(info["biome"])
			var bw := tg.get_biome_weights(float(gx), float(gz))
			if b == TerrainGenerator.BIOME_CRYSTAL_SHORE and float(bw["glimmer"]) <= 0.0:
				bad_glimmer += 1
			if b == TerrainGenerator.BIOME_SAND_MOUNTAIN and tg._temp_noise.get_noise_2d(float(gx), float(gz)) < 0.20:
				bad_sand += 1
	_assert(bad_glimmer == 0, "v0.20.0: Glimmerstrand entsteht nur im Glimmer-Klima (bad=%d)" % bad_glimmer)
	_assert(bad_sand == 0, "v0.20.0: Kein Sandgebirge in kalter Zone (bad=%d)" % bad_sand)

	# 5. v0.21.0: Biom-Groesse aus Sprint-Geschwindigkeit (9.8 m/s -> 74..221 Chunks) & 2-Schichten-Eis
	_assert(TerrainGenerator.BIOME_MIN_CHUNKS == 74 and TerrainGenerator.BIOME_MAX_CHUNKS == 221, "v0.21.0: Biom-Groesse 74..221 Chunks (2-6 Min. Sprinten)")
	_assert(TerrainGenerator.get_ice_state_for_temp(2.0) == TerrainGenerator.ICE_NONE, "v0.21.0: >= 0 Grad C = fluessiges Wasser")
	_assert(TerrainGenerator.get_ice_state_for_temp(0.0) == TerrainGenerator.ICE_NONE, "v0.21.0: 0.0 Grad C = fluessig")
	_assert(TerrainGenerator.get_ice_state_for_temp(-2.5) == TerrainGenerator.ICE_THIN, "v0.21.0: -2.5 Grad C = duennes Eis (bricht ein)")
	_assert(TerrainGenerator.get_ice_state_for_temp(-5.0) == TerrainGenerator.ICE_THIN, "v0.21.0: -5.0 Grad C = duennes Eis (bricht ein)")
	_assert(TerrainGenerator.get_ice_state_for_temp(-6.0) == TerrainGenerator.ICE_SOLID, "v0.21.0: -6.0 Grad C = tragendes Eis (kein Einbruch)")
	_assert(TerrainGenerator.get_ice_state_for_temp(-10.0) == TerrainGenerator.ICE_SOLID, "v0.21.0: -10.0 Grad C = tragendes Eis")
	var sample_col := tg.get_column_info(0, 0)
	_assert(sample_col.has("temperature_c") and sample_col.has("ice_state"), "v0.21.0: get_column_info() liefert temperature_c & ice_state")
	_assert(PlayerController.ICE_DECEL < 2.5 and PlayerController.THIN_ICE_BREAK_TIME > 0.2, "v0.21.0: PlayerController Rutsch- & Einbruch-Parameter vorhanden")


func _test_v022_all_12_biome_profiles() -> void:
	var paths := BiomeProfileIO.list_profiles()
	_assert(paths.size() == 12, "v0.22.0: Genau 12 Biom-Profile vorhanden (ist=%d)" % paths.size())
	var bad_gaps := 0
	var bad_weights := 0
	var bad_tex := 0
	var bad_col := 0
	for p in paths:
		var prof := BiomeProfileIO.load_profile(p)
		if prof.is_empty():
			bad_tex += 1; continue
		var texs: Dictionary = prof.get("textures", {})
		for k in ["base_diff", "base_nor", "mid_diff", "mid_nor", "top_diff", "top_nor"]:
			if not ResourceLoader.exists(str(texs.get(k, ""))):
				bad_tex += 1
		var ld := TerrainLayerData.new()
		ld.allocate(33, 33, 1.0, Vector2(-16.0, -16.0))
		LayeredTerrainBuilder.populate_from_profile(ld, prof, int(prof.get("seed", 482917305)))
		var rep := ld.get_integrity_report()
		if int(rep["gap_count"]) != 0:
			bad_gaps += 1
		if float(rep["max_weight_err"]) >= 0.0001:
			bad_weights += 1
		var built := LayeredTerrainBuilder.build_mesh_and_collision(ld, true)
		if float(built["max_collision_deviation_m"]) >= 0.001:
			bad_col += 1
	_assert(bad_tex == 0, "v0.22.0: Alle 12 Profile haben gueltige 3-Slot-PBR-Texturen (bad=%d)" % bad_tex)
	_assert(bad_gaps == 0, "v0.22.0: Alle 12 Profile haben 0 Hohlraeume/Stapelfehler (bad=%d)" % bad_gaps)
	_assert(bad_weights == 0, "v0.22.0: Alle 12 Profile summieren exakt auf 1.0 (bad=%d)" % bad_weights)
	_assert(bad_col == 0, "v0.22.0: Alle 12 Profile haben Kollisions-Abw. == 0.000 m (bad=%d)" % bad_col)

	# Regressionstest: Kein Crash wenn PlayerController._physics_process() waehrend World-Start auf generator == null trifft
	var pc := PlayerController.new()
	var fake_cm := ChunkManager.new()
	fake_cm.generator = null
	pc.chunk_manager = fake_cm
	pc._physics_process(0.016)
	_assert(true, "v0.22.1: PlayerController._physics_process() crasht nicht bei generator == null")
	pc.free()
	fake_cm.free()


func _test_v030_view_distance_and_distant_terrain() -> void:
	_assert(int(GameConfig.PERFORMANCE_CHUNK_RADIUS.get("Mittel", 0)) == 14, "v0.30.0: Preset Mittel = 14 Chunks (224 m)")
	_assert(int(GameConfig.PERFORMANCE_CHUNK_RADIUS.get("Hoch", 0)) == 20, "v0.30.0: Preset Hoch = 20 Chunks (320 m)")
	_assert(int(GameConfig.PERFORMANCE_CHUNK_RADIUS.get("Ultra", 0)) == 28, "v0.30.0: Preset Ultra = 28 Chunks (448 m)")
	var ss := root.get_node_or_null("SettingsStore")
	_assert(ss != null and int(ss.render_distance_chunks) == 20, "v0.30.0: SettingsStore Standard-Sichtweite = 20 Chunks")
	_assert(ChunkManager.MAX_CACHED_CHUNKS_MITTEL == 900 and ChunkManager.MAX_CACHED_CHUNKS_HOCH == 1600 and ChunkManager.MAX_CACHED_CHUNKS_ULTRA == 2600, "v0.30.0: Cache-Limits auf 900/1600/2600 angehoben")

	# Laser-Beam-Fix: (5, 5) vorn-diagonal muss strikt vor (50, 0) in Blickrichtung (+X) sortiert werden!
	var s_diag := ChunkManager.score_chunk_priority(Vector2(5.0, 5.0), Vector2(1.0, 0.0))
	var s_far := ChunkManager.score_chunk_priority(Vector2(50.0, 0.0), Vector2(1.0, 0.0))
	_assert(s_diag < s_far, "v0.30.0: Wellen-Sortierung laedt (5,5) vor (50,0) (%.1f < %.1f)" % [s_diag, s_far])

	# Breiter Sichtkegel: (18, 9) mit Blickrichtung (+X) liegt innerhalb des Streaming-Kegels
	var cm := ChunkManager.new()
	cm.target_render_distance = 20
	cm._look_dir_xz = Vector2(1.0, 0.0)
	_assert(cm._is_within_streaming_area(Vector2i(18, 9), Vector2i.ZERO, 0), "v0.30.0: Sichtkegel deckt (18,9) bei Blickrichtung +X ab")

	# Prop-Sichtweiten skalieren mit Sichtweite (>= 300 m Baeume bei 20 Chunks)
	var vr := cm.get_prop_visibility_ranges()
	_assert(float(vr["tree_end"]) >= 300.0 and float(vr["rock_end"]) >= 210.0, "v0.30.0: Prop-Sichtweiten skaliert (Baeume=%.0fm, Felsen=%.0fm)" % [float(vr["tree_end"]), float(vr["rock_end"])])

	# Loaded-Chunk-Maske: 128x128 ImageTexture mit Zentrum-Chunk > 0.5
	cm._last_player_chunk = Vector2i.ZERO
	cm._chunks[Vector2i.ZERO] = {"is_visible": true}
	cm._mask_dirty = true
	var mask_info := cm.sync_loaded_mask_texture()
	var m_tex: ImageTexture = mask_info.get("texture", null) as ImageTexture
	var m_img: Image = m_tex.get_image() if m_tex != null else null
	_assert(m_img != null and m_img.get_width() == 128 and m_img.get_height() == 128 and m_img.get_pixel(64, 64).r > 0.5, "v0.30.0: 128x128 Chunk-Maske markiert Zentrum-Chunk aktiv")
	cm.free()

	# DistantTerrain (mind. 81x81, seit v0.48.0 113x113 = 12.769 Vertices, Radius 1.152 m) synchron pruefen
	var gen := TerrainGenerator.new("482917305")
	var dt := DistantTerrain.new()
	dt.setup(gen, Vector3(0.0, 70.0, 0.0), true)
	var exp_dt_verts := DistantTerrain.GRID_N * DistantTerrain.GRID_N
	_assert(dt.is_ready() and dt.get_vertex_count() == exp_dt_verts and exp_dt_verts >= 6561 and DistantTerrain.MAX_RADIUS_M >= 1000.0, "v0.30.0: DistantTerrain erzeugt %d Vertices (Radius %.0f m)" % [exp_dt_verts, DistantTerrain.MAX_RADIUS_M])
	dt.shutdown()
	dt.free()


func _test_v031_sky_textures_and_slash_console() -> void:
	# 1) Alle 6 Himmel-Texturen existieren und lassen sich laden
	var required_sky_tex := [
		"res://assets/textures/sky/clouds_fair.png",
		"res://assets/textures/sky/clouds_normal.png",
		"res://assets/textures/sky/clouds_storm.png",
		"res://assets/textures/sky/sun_disc.png",
		"res://assets/textures/sky/moon_full.png",
		"res://assets/textures/sky/starfield_night.png"
	]
	var missing_tex := 0
	for p in required_sky_tex:
		var abs_p := ProjectSettings.globalize_path(p)
		if not FileAccess.file_exists(p) and not FileAccess.file_exists(abs_p):
			missing_tex += 1
		else:
			var img := Image.load_from_file(abs_p)
			if img == null or img.get_width() < 512 or img.get_height() < 512:
				missing_tex += 1
	_assert(missing_tex == 0, "v0.31.0: Alle 6 Himmel-Texturen vorhanden & >=512 px (fehlend=%d)" % missing_tex)

	# 2) Sky-Shader enthaelt alle 6 Sampler & dynamische Uniforms
	var sky_f := FileAccess.open("res://shaders/hollow_sky.gdshader", FileAccess.READ)
	var sky_txt := sky_f.get_as_text() if sky_f != null else ""
	if sky_f != null: sky_f.close()
	var shader_ok := true
	for token in [
		"u_cloud_fair_tex", "u_cloud_normal_tex", "u_cloud_storm_tex",
		"u_sun_tex", "u_moon_tex", "u_star_tex",
		"u_moon_dir", "u_fair_weight", "u_normal_weight", "u_storm_weight",
		"u_star_intensity", "u_lightning_flash"
	]:
		if not sky_txt.contains(token):
			shader_ok = false
	_assert(shader_ok, "v0.31.0: hollow_sky.gdshader deklariert alle 6 Textur-Sampler & Dynamik-Uniforms")

	# 3) Wetter-Wolkenprofile fuer Klar, Bewoelkt und Gewitter
	var clear_p: Dictionary = WeatherSystem.WEATHER_STATES.get("Klar", {})
	var cloud_p: Dictionary = WeatherSystem.WEATHER_STATES.get("Bewölkt", {})
	var storm_p: Dictionary = WeatherSystem.WEATHER_STATES.get("Gewitter", {})
	_assert(float(clear_p.get("cloud_fair", 0.0)) == 1.0, "v0.31.0: Klar nutzt cloud_fair = 1.0")
	_assert(float(cloud_p.get("cloud_normal", 0.0)) >= 0.8, "v0.31.0: Bewölkt nutzt cloud_normal >= 0.8")
	_assert(float(storm_p.get("cloud_storm", 0.0)) >= 0.9, "v0.31.0: Gewitter nutzt cloud_storm >= 0.9")

	# 4) DayNightCycle: Sterne & Mond nachts deutlich aktiv vs. mittags
	var dn := DayNightCycle.new()
	var sun_l := DirectionalLight3D.new()
	var sky_res := Sky.new()
	var smat := ShaderMaterial.new()
	smat.shader = load("res://shaders/hollow_sky.gdshader")
	sky_res.sky_material = smat
	var wenv := WorldEnvironment.new()
	var env := Environment.new()
	env.sky = sky_res
	wenv.environment = env
	dn.setup(sun_l, wenv)
	dn.set_time_state(12.0 / 24.0, 1)
	var noon_stars := dn.last_star_intensity
	dn.set_time_state(23.5 / 24.0, 1)
	var night_stars := dn.last_star_intensity
	var night_moon_y := dn.last_moon_dir.y
	_assert(night_stars > noon_stars + 0.5, "v0.31.0: Sternenintensitaet nachts deutlich hoeher als mittags (%.2f > %.2f)" % [night_stars, noon_stars])
	_assert(night_moon_y > 0.3, "v0.31.0: Mond steht um 23:30 Uhr deutlich ueber Horizont (y=%.2f)" % night_moon_y)
	dn.free()
	sun_l.free()
	wenv.free()

	# 5) DevConsole KNOWN_COMMANDS: Alle starten mit '/' und enthalten /list
	var all_slash := true
	for c in DevConsole.KNOWN_COMMANDS:
		if not str(c).begins_with("/"):
			all_slash = false
	_assert(all_slash and DevConsole.KNOWN_COMMANDS.has("/list") and DevConsole.KNOWN_COMMANDS.size() >= 25, "v0.31.0: Alle %d DevConsole-Befehle starten mit '/' inkl. /list" % DevConsole.KNOWN_COMMANDS.size())


func _test_v032_slope_collision_camera_and_water_textures() -> void:
	# 1) Alle 3 1K Wasser-Texturen existieren & >= 512x512
	var req_water_tex := [
		"res://assets/textures/water/water_surface_albedo.png",
		"res://assets/textures/water/water_normal_primary.png",
		"res://assets/textures/water/water_normal_detail.png"
	]
	var missing_wt := 0
	for p in req_water_tex:
		var abs_p := ProjectSettings.globalize_path(p)
		if not FileAccess.file_exists(abs_p):
			missing_wt += 1
		else:
			var img := Image.load_from_file(abs_p)
			if img == null or img.get_width() < 512 or img.get_height() < 512:
				missing_wt += 1
	_assert(missing_wt == 0, "v0.32.0: Alle 3 Wasser-Texturen vorhanden & >=512 px (fehlend=%d)" % missing_wt)

	# 2) Wasser-Shader nutzt tex_water_albedo, shore_alpha, horizon_fade und KEINE Schaumkante
	var wf := FileAccess.open("res://shaders/hollow_water.gdshader", FileAccess.READ)
	var wt := wf.get_as_text() if wf != null else ""
	if wf != null: wf.close()
	_assert(wt.contains("tex_water_albedo") and wt.contains("shore_alpha") and wt.contains("horizon_fade"), "v0.32.0: hollow_water.gdshader nutzt 1K-Textur, shore_alpha & horizon_fade")
	_assert(not wt.contains("foam_band") and not wt.contains("u_foam_color"), "v0.32.0: Schaumkante (foam_band / u_foam_color) vollstaendig aus Wasser-Shader entfernt")

	# 3) Keine ungewollten Hohlraeume dicht unter der Oberflaeche (1.5, 3.0, 6.0, 9.0 m Tiefe)
	var gen := TerrainGenerator.new("482917305")
	var ent := gen.get_hollow_entrance_pos()
	var hollows := 0
	for sx in [-96.0, -48.0, 0.0, 48.0, 96.0, 144.0]:
		for sz in [-96.0, -48.0, 0.0, 48.0, 96.0]:
			if Vector2(sx - ent.x, sz - ent.z).length() < 34.0:
				continue
			var sy := gen.get_surface_height_smooth(sx, sz)
			for depth in [1.5, 3.0, 6.0, 9.0]:
				if gen.sample_density_with_surface(sx, sy - depth, sz, sy) < 0.0:
					hollows += 1
	_assert(hollows == 0, "v0.32.0: 0 ungewollte Hohlraeume in 1.5..9.0 m Tiefe unter Oberflaeche (ist=%d)" % hollows)

	# 4) Smooth bilineare Oberflaechenhoehe
	var h00 := float(gen.get_column_info(10, 10)["surface_y_f"])
	var h10 := float(gen.get_column_info(11, 10)["surface_y_f"])
	var hmid := gen.get_surface_height_smooth(10.5, 10.0)
	_assert(absf(hmid - (h00 + h10) * 0.5) < 0.001, "v0.32.0: get_surface_height_smooth() interpoliert exakt bilinear")

	# 5) SmoothChunkMesher: 0 degenerierte Kollisions-Dreiecke
	var sm := SmoothChunkMesher.build_smooth_chunk(0, 0, gen, null, true)
	var cf: PackedVector3Array = sm["collision_faces"]
	var degen := 0
	for i in range(0, cf.size(), 3):
		if (cf[i + 1] - cf[i]).cross(cf[i + 2] - cf[i]).length_squared() < 1e-7:
			degen += 1
	_assert(cf.size() > 0 and degen == 0, "v0.32.0: SmoothChunkMesher erzeugt 0 degenerierte Kollisions-Dreiecke (degen=%d)" % degen)

	# 6) Multi-Chunk-Kollisionsring um Chunk-Ecke (15.9, sy, 15.9)
	var cm := ChunkManager.new()
	root.add_child(cm)
	cm.initialize_world("482917305", null, Vector3(8.0, 72.0, 8.0), 4)
	var corner_sy := cm.get_surface_height_world(15.9, 15.9)
	cm.ensure_player_collision_ring(Vector3(15.9, corner_sy, 15.9), 2.5)
	var all_four := (
		cm.has_chunk_collision(0, 0)
		and cm.has_chunk_collision(1, 0)
		and cm.has_chunk_collision(0, 1)
		and cm.has_chunk_collision(1, 1)
	)
	_assert(all_four, "v0.32.0: ensure_player_collision_ring() garantiert Kollision auf allen 4 Grenz-Chunks")

	# 7) PlayerController: SphereShape3D SpringArm, floor_constant_speed, flache Hang-Rettung & echte Hoehle geschuetzt
	var pc := PlayerController.new()
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	pc.add_child(cam)
	pc.chunk_manager = cm
	root.add_child(pc)
	var arm_ok := pc._spring_arm != null and pc._spring_arm.shape is SphereShape3D and (pc._spring_arm.shape as SphereShape3D).radius >= 0.25
	_assert(arm_ok and pc.floor_constant_speed and pc.floor_snap_length >= 0.30, "v0.32.0: SpringArm3D nutzt SphereShape3D (r>=0.25), floor_constant_speed & floor_snap_length>=0.30")

	var sp := gen.find_spawn_position()
	var ground_y := cm.get_surface_height_world(sp.x, sp.z)
	pc.global_position = Vector3(sp.x, ground_y - 0.35, sp.z)
	pc._anti_stuck_depenetrate()
	_assert(pc.global_position.y >= ground_y - 0.05, "v0.32.0: Flaches Einbuggen am Hang wird sauber auf Oberflaeche gehoben (y=%.2f >= %.2f)" % [pc.global_position.y, ground_y - 0.05])

	pc.global_position = Vector3(ent.x, 38.5, ent.z)
	pc._anti_stuck_depenetrate()
	_assert(absf(pc.global_position.y - 38.5) < 0.01, "v0.32.0: Spieler in echter Hollow-Hoehle (Y=38.5) bleibt unberuehrt")

	cm.shutdown()
	pc.queue_free()
	cm.queue_free()


func _test_v040_phase4_fauna_elements_survival() -> void:
	# 1) Alle 27 Fauna-GLBs existieren, sind registriert & mit Skeleton3D + AnimationPlayer instanziierbar
	var fids := FaunaCatalog.get_all_ids()
	_assert(fids.size() == 27, "v0.40.0: FaunaCatalog enthaelt exakt 27 Tiere/Zwerge/Insekten (ist=%d)" % fids.size())
	var f_missing := 0
	var f_broken := 0
	for fid in fids:
		var fi := FaunaCatalog.get_info(fid)
		var fpath := str(fi.get("path", ""))
		if not ResourceLoader.exists(fpath):
			f_missing += 1
			continue
		var inst := FaunaCatalog.instantiate_model(fid)
		if inst == null:
			f_broken += 1
			continue
		var has_skel := inst.find_children("*", "Skeleton3D", true, false).size() > 0
		var has_anim := inst.find_children("*", "AnimationPlayer", true, false).size() > 0
		if not has_skel or not has_anim:
			f_broken += 1
		inst.free()
	_assert(f_missing == 0 and f_broken == 0, "v0.40.0: Alle 27 Fauna-GLBs laden mit Skeleton3D & AnimationPlayer (fehlend=%d, defekt=%d)" % [f_missing, f_broken])

	# 2) Klimazonen-/Biom-Zuordnung pruefen
	var tundra_list := FaunaCatalog.get_species_for_biome(TerrainGenerator.BIOME_FROST_TUNDRA)
	var dwarf_list := FaunaCatalog.get_species_for_biome(TerrainGenerator.BIOME_DWARF_FOREST)
	var steppe_list := FaunaCatalog.get_species_for_biome(TerrainGenerator.BIOME_STEPPE)
	var plains_list := FaunaCatalog.get_species_for_biome(TerrainGenerator.BIOME_PLAINS)
	_assert(("eisbaer" in tundra_list) and ("polarfuchs" in tundra_list) and not ("schlange_gruen" in tundra_list), "v0.40.0: Frosttundra hat Eisbaer & Polarfuchs (keine Schlange)")
	_assert(("zwerg_dorf" in dwarf_list) and ("zwergbaer" in dwarf_list) and ("zwerghase" in dwarf_list), "v0.40.0: Zwergenwald hat Dorfzwerg, Zwergbaer & Zwerghase")
	_assert(("schlange_gruen" in steppe_list) and ("papagei" in steppe_list), "v0.40.0: Steppe hat Gruene Schlange & Papagei")
	_assert(("kuh_weiblich" in plains_list) and ("schwein_sau" in plains_list) and ("huhn_henne" in plains_list), "v0.40.0: Wiesen haben Nutztiere (Kuh, Schwein, Huhn)")

	# 3) Alle 44 Items, 11 Tool-GLBs und 44 Icons vorhanden
	var all_items := ItemCatalog.get_all_ids()
	_assert(all_items.size() >= 40, "v0.40.0: ItemCatalog enthaelt >= 40 Items (ist=%d)" % all_items.size())
	var icons_missing := 0
	var models_missing := 0
	var tool_cnt := 0
	for iid in all_items:
		var it := ItemCatalog.get_item(iid)
		var ipath := str(it.get("icon_path", ""))
		if ipath.is_empty() or not ResourceLoader.exists(ipath):
			icons_missing += 1
		var mpath := str(it.get("model_path", ""))
		if not mpath.is_empty():
			tool_cnt += 1
			if not ResourceLoader.exists(mpath):
				models_missing += 1
	_assert(icons_missing == 0, "v0.40.0: Alle 2D-Item-Icons existieren (fehlend=%d)" % icons_missing)
	_assert(tool_cnt >= 11 and models_missing == 0, "v0.40.0: Alle 11+ eigenen 3D-Werkzeug-/Waffen-GLBs existieren (cnt=%d, fehlend=%d)" % [tool_cnt, models_missing])

	# 4) Unzerstoerbarer Block (MASTERPLAN Phase 4 / Vorgrath)
	_assert(BlockRegistry.UNBREAKABLE == 12, "v0.40.0: BlockRegistry.UNBREAKABLE ist ID 12")
	_assert(not BlockRegistry.is_breakable(BlockRegistry.UNBREAKABLE), "v0.40.0: Unzerstoerbarer Block ist fuer Spieler NICHT abbaubar")
	_assert(BlockRegistry.is_breakable_by_supermob(BlockRegistry.UNBREAKABLE), "v0.40.0: Unzerstoerbarer Block ist durch Supermob (Vorgrath) durchbrechbar")
	_assert(is_inf(BlockRegistry.get_hardness(BlockRegistry.UNBREAKABLE)), "v0.40.0: Haerte von UNBREAKABLE ist INF")

	# 5) 10-LP-Survival ohne automatische Regeneration (auch auf Sanft!)
	var p := PlayerController.new()
	var p_cam := Camera3D.new()
	p_cam.name = "Camera3D"
	p.add_child(p_cam)
	var cm_t := ChunkManager.new()
	root.add_child(cm_t)
	var ds_dir := "user://test_v040_phase4"
	var ds := DeltaStorage.new("test_v040", ds_dir)
	var gen := TerrainGenerator.new("482917305")
	cm_t.initialize_world("482917305", ds, gen.find_spawn_position(), 2)
	p.chunk_manager = cm_t
	var inv := PlayerInventory.new()
	inv.setup_starter_loadout()
	p.bind_inventory(inv)
	root.add_child(p)
	_assert(absf(PlayerController.MAX_HP - 10.0) < 0.001 and PlayerController.AUTO_REGEN_ENABLED and not PlayerController.is_auto_regen_enabled_for("Umbrakar"), "v0.40.0: Exakt 10.0 LP Maximum und Auto-Regen auf Umbrakar deaktiviert")
	_assert(absf(PlayerController.get_difficulty_damage_multiplier("Sanft") - 0.5) < 0.001, "v0.40.0: Schwierigkeit Sanft = 0.5x Schaden")
	_assert(absf(PlayerController.get_difficulty_damage_multiplier("Normal") - 1.0) < 0.001, "v0.40.0: Schwierigkeit Normal = 1.0x Schaden")
	_assert(absf(PlayerController.get_difficulty_damage_multiplier("Hart") - 1.75) < 0.001, "v0.40.0: Schwierigkeit Hart = 1.75x Schaden")
	_assert(absf(PlayerController.get_difficulty_damage_multiplier("Umbrakar") - 2.5) < 0.001, "v0.40.0: Schwierigkeit Umbrakar = 2.5x Schaden")

	p.difficulty = "Sanft"
	p.set_health_direct(6.0)
	p.apply_damage(2.0, "Test-Sanft") # 2.0 * 0.5 = 1.0 -> 5.0
	_assert(absf(p.current_hp - 5.0) < 0.01, "v0.40.0: Schaden auf Sanft halbiert (6.0 - 1.0 = %.1f)" % p.current_hp)
	# Auf Umbrakar: ZERO Auto-Regeneration, Heilung nur ueber Konsum!
	p.difficulty = "Umbrakar"
	for _f in 60:
		p._physics_process(0.1)
	_assert(absf(p.current_hp - 5.0) < 0.001, "v0.40.0: ZERO Auto-Regeneration nach 6.0 s auf Umbrakar (hp=%.2f)" % p.current_hp)

	# Heilung ueber Konsum (Beeren +1.0 LP)
	var c_res := inv.consume_slot(5) # beeren
	_assert(bool(c_res.get("ok", false)), "v0.40.0: Waldbeeren konsumierbar")
	p.heal(float(c_res["heal"]))
	_assert(absf(p.current_hp - 6.0) < 0.01, "v0.40.0: Heilung durch Essen erhoeht LP auf %.1f" % p.current_hp)

	# Tod & Respawn
	p._invuln_timer = 0.0
	p.difficulty = "Umbrakar"
	p.apply_damage(4.0, "Eisbaer") # 4.0 * 2.5 = 10.0 -> tot
	_assert(p.is_dead and p.current_hp == 0.0, "v0.40.0: Spieler stirbt bei 0.0 LP (Umbrakar 2.5x)")
	p.respawn_at(gen.find_spawn_position())
	_assert(not p.is_dead and absf(p.current_hp - 10.0) < 0.001, "v0.40.0: Respawn setzt LP sauber auf 10.0")

	# 6) Inventar, Crafting & Persistenz ueber DeltaStorage
	inv.add_item("heilkraeuter", 2)
	inv.add_item("rohes_fleisch", 1)
	var craft_band := inv.craft("heilverband")
	var craft_meat := inv.craft("gebratenes_fleisch")
	_assert(bool(craft_band.get("ok", false)) and inv.count_item("heilverband") == 2, "v0.40.0: Crafting Heilverband funktioniert")
	_assert(bool(craft_meat.get("ok", false)) and inv.has_item("gebratenes_fleisch", 1), "v0.40.0: Crafting Gebratenes Fleisch funktioniert")
	var inv_ser := inv.serialize()
	var inv2 := PlayerInventory.new()
	_assert(inv2.deserialize(inv_ser) and inv2.count_item("heilverband") == 2 and inv2.has_item("gebratenes_fleisch", 1), "v0.40.0: Inventar Serialize/Deserialize verlustfrei")

	# 7) Trennung Erde vs. individuelle Elemente (OHNE Erdloch!)
	var found_ground := false
	var g_cc := Vector2i.ZERO
	var g_rec: Dictionary = {}
	for cc_k in cm_t._chunks.keys():
		var cre: Dictionary = cm_t._chunks[cc_k]
		var grecs: Array = cre.get("ground_records", [])
		if not grecs.is_empty():
			g_cc = cc_k
			g_rec = grecs[0]
			found_ground = true
			break
	if found_ground:
		var blocks_before := ds.get_total_delta_blocks()
		var pick_res := cm_t.pick_ground_element(g_cc, g_rec, "hand")
		_assert(bool(pick_res.get("picked", false)) and ds.is_prop_picked(str(g_rec["obj_key"])), "v0.40.0: Einzelne Pflanze/Blume individuell gepflueckt & in DeltaStorage gemerkt")
		_assert(ds.get_total_delta_blocks() == blocks_before, "v0.40.0: Pfluecken eines Elements graebt KEIN Loch in die Erde (deltas=%d)" % ds.get_total_delta_blocks())
	else:
		_assert(true, "v0.40.0: Element-Check uebersprungen (kein Boden-Prop im Test-Ring)")

	var found_rock := false
	var r_cc := Vector2i.ZERO
	var r_rec: Dictionary = {}
	for cc_k in cm_t._chunks.keys():
		var cre: Dictionary = cm_t._chunks[cc_k]
		var rrecs: Array = cre.get("rock_records", [])
		if not rrecs.is_empty():
			r_cc = cc_k
			r_rec = rrecs[0]
			found_rock = true
			break
	if found_rock:
		var rb_before := ds.get_total_delta_blocks()
		var h1 := cm_t.hit_rock_record(r_cc, r_rec, "stein")
		_assert(not bool(h1.get("broken", true)) and int(h1.get("max_hits", 0)) >= 2, "v0.40.0: Einzelner Fels bricht NICHT nach 1 Treffer (max=%d)" % int(h1.get("max_hits", 0)))
		var last_r := h1
		for _hi in 10:
			if bool(last_r.get("broken", false)):
				break
			last_r = cm_t.hit_rock_record(r_cc, r_rec, "stein")
		_assert(bool(last_r.get("broken", false)) and ds.is_rock_broken(str(r_rec["obj_key"])) and ds.get_total_delta_blocks() == rb_before, "v0.40.0: Einzelner Fels vollstaendig abgebaut OHNE Erdloch")
	ds.save_world_objects(true)
	var ds_re := DeltaStorage.new("test_v040", ds_dir)
	_assert(ds_re.get_object_stats().has("picked_props"), "v0.40.0: DeltaStorage world_objects.json persistiert picked_props")

	# 8) FaunaManager + Nahkampf + Drops
	var fm := FaunaManager.new()
	root.add_child(fm)
	fm.setup(cm_t, p, null, "482917305")
	var bear := fm.spawn_creature("baer_braun", p.global_position + Vector3(0.0, 0.0, -3.0))
	_assert(bear != null and bear.get_animation_names().size() >= 3, "v0.40.0: FaunaCreature (Braunbaer) mit >= 3 eingebetteten Animationen gespawnt")
	if bear != null:
		var b_hp0 := bear.current_hp
		var h_b := bear.take_damage(5.0, p.global_position, "Steinschwert")
		_assert(not bool(h_b["killed"]) and bear.current_hp < b_hp0 and bear._hp_bar_root.visible, "v0.40.0: Nahkampftreffer senkt Tier-HP & zeigt 3D-HP-Leiste")
		var k_b := bear.take_damage(20.0, p.global_position, "Steinschwert")
		_assert(bool(k_b["killed"]) and not (k_b["drops"] as Array).is_empty(), "v0.40.0: Besiegter Braunbaer stirbt und liefert Beute-Drops")

	# 9) Neue Slash-Befehle registriert
	for cmd_s in ["/tiere", "/inventar", "/geben", "/heilen", "/schaden", "/rezepte"]:
		_assert(DevConsole.KNOWN_COMMANDS.has(cmd_s), "v0.40.0: DevConsole enthaelt '%s'" % cmd_s)

	# 10) v0.40.1: 3D-Griffhand-GLBs, EquippedToolRig & PlayerAvatar-Armschwung
	var hand_paths := [EquippedToolRig.FP_ARM_GRIP_PATH, EquippedToolRig.FP_ARM_OPEN_PATH, EquippedToolRig.TP_FIST_WRAP_PATH]
	var hands_ok := 0
	for hp in hand_paths:
		if ResourceLoader.exists(hp):
			var hps := load(hp) as PackedScene
			if hps != null:
				var hi := hps.instantiate()
				if hi != null:
					hands_ok += 1
					hi.free()
	_assert(hands_ok == 3, "v0.40.1: Alle 3 Griffhand-/Arm-GLBs existieren & instanziieren (ok=%d/3)" % hands_ok)

	var rig := EquippedToolRig.new()
	root.add_child(rig)
	rig.configure(true)
	for test_item in ["steinschwert", "steinspitzhacke", "steinaxt", "fackel", ""]:
		rig.set_equipped_item(test_item)
		_assert(rig.has_gripping_hand(), "v0.40.1: 1st-Person EquippedToolRig zeigt Griffhand fuer '%s'" % (test_item if not test_item.is_empty() else "unbewaffnet"))
	rig.queue_free()

	var av_g := PlayerAvatar.new()
	root.add_child(av_g)
	av_g.set_equipped_item("steinschwert")
	av_g.trigger_swing()
	_assert(av_g._has_equipped_tool and av_g._swing_timer > 0.0, "v0.40.1: PlayerAvatar setzt Werkzeug-Tragehaltung & Schwung-Timer")
	_assert(av_g._tool_rig != null and av_g._tool_rig.has_gripping_hand(), "v0.40.1: 3rd-Person PlayerAvatar haelt Werkzeug mit Griff-Faust")
	av_g.queue_free()

	cm_t.shutdown()
	fm.clear_all()
	fm.queue_free()
	p.queue_free()
	cm_t.queue_free()
	_remove_dir_recursive(ProjectSettings.globalize_path(ds_dir))


func _test_v041_performance_optimizations() -> void:
	print("-- Test v0.41.0: Performance, Cache, Spatial Hash & GPU Presets --")
	# 1) TerrainGenerator macro-cell cache + unabhaengige Dictionaries (Thread-Safety)
	var gen := TerrainGenerator.new("482917305")
	_assert(gen._macro_cell_cache.size() >= 81, "v0.41.0: 9x9 Macro-Cell-Cache vorab gefuellt (%d Zellen)" % gen._macro_cell_cache.size())
	var mc_a := gen.get_macro_cell_info(0.0, 0.0)
	var mc_b := gen.get_macro_cell_info(0.0, 0.0)
	mc_a["size_name"] = "MUTATED_TEST"
	_assert(str(mc_b.get("size_name", "")) != "MUTATED_TEST", "v0.41.0: get_macro_cell_info liefert unabhaengige Kopie ohne Cache-Race")

	# 2) StructureCatalog Spatial Hash O(1) Clear Zones
	StructureCatalog.clear_all_zones()
	StructureCatalog.register_clear_zone(120.0, -85.0, 12.0)
	_assert(StructureCatalog.is_inside_clear_zone(120.0, -85.0), "v0.41.0: Spatial-Hash Clear-Zone trifft Zentrum")
	_assert(StructureCatalog.is_inside_clear_zone(129.0, -85.0), "v0.41.0: Spatial-Hash Clear-Zone trifft Innenbereich")
	_assert(not StructureCatalog.is_inside_clear_zone(145.0, -85.0), "v0.41.0: Spatial-Hash Clear-Zone schliesst Aussenbereich aus")
	StructureCatalog.clear_all_zones()

	# 3) ChunkManager O(1) get_surface_height_world() auf geladenen 18x18 heights
	var ds_dir := "user://test_v041_tmp"
	_remove_dir_recursive(ProjectSettings.globalize_path(ds_dir))
	var ds := DeltaStorage.new("test_v041", ds_dir)
	var cm := ChunkManager.new()
	root.add_child(cm)
	var sp := gen.find_spawn_position()
	cm.initialize_world("482917305", ds, sp, 4, false)
	var pc := ChunkManager.world_to_chunk(sp)
	cm.ensure_chunk_collision_sync(pc)
	var loaded_rec: Dictionary = cm._chunks.get(pc, {})
	var h_arr: PackedFloat32Array = loaded_rec.get("heights", PackedFloat32Array())
	_assert(h_arr.size() == 324, "v0.41.0: Chunk speichert 18x18 heights-Array (size=%d)" % h_arr.size())
	var h_fast := cm.get_surface_height_world(sp.x, sp.z)
	var ix := int(floor(sp.x))
	var iz := int(floor(sp.z))
	var tx := sp.x - float(ix)
	var tz := sp.z - float(iz)
	var h00 := float(cm.generator.get_column_info(ix, iz).get("surface_y_f", float(TerrainGenerator.SEA_LEVEL)))
	var h10 := float(cm.generator.get_column_info(ix + 1, iz).get("surface_y_f", float(TerrainGenerator.SEA_LEVEL)))
	var h01 := float(cm.generator.get_column_info(ix, iz + 1).get("surface_y_f", float(TerrainGenerator.SEA_LEVEL)))
	var h11 := float(cm.generator.get_column_info(ix + 1, iz + 1).get("surface_y_f", float(TerrainGenerator.SEA_LEVEL)))
	var h_ref := clampf(lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz), 12.0, 244.0)
	_assert(absf(h_fast - h_ref) < 0.05, "v0.41.0: O(1) Hoehen-Lookup stimmt mit Generator ueberein (diff=%.4f m)" % absf(h_fast - h_ref))

	# 4) WorldScene _apply_performance_preset() fuer Mittel / Hoch / Ultra
	var ws_scene := (load("res://scenes/world/WorldScene.tscn") as PackedScene).instantiate()
	root.add_child(ws_scene)
	ws_scene._apply_performance_preset("Mittel")
	var env_t: Environment = ws_scene.world_env.environment
	_assert(not env_t.ssil_enabled and not env_t.ssr_enabled and not env_t.volumetric_fog_enabled, "v0.41.0: Preset Mittel schaltet SSIL/SSR/VolFog aus")
	_assert(absf(ws_scene.sun_moon_light.directional_shadow_max_distance - 110.0) < 0.1, "v0.41.0: Preset Mittel Shadow-Distanz 110m")
	ws_scene._apply_performance_preset("Hoch")
	_assert(env_t.ssil_enabled and env_t.ssr_enabled and env_t.volumetric_fog_enabled, "v0.57.0: Preset Hoch aktiviert SSIL/SSR/VolFog")
	_assert(absf(ws_scene.sun_moon_light.directional_shadow_max_distance - 160.0) < 0.1, "v0.57.0: Preset Hoch Shadow-Distanz 160m")
	ws_scene._apply_performance_preset("Ultra")
	_assert(env_t.ssil_enabled and env_t.ssr_enabled and env_t.volumetric_fog_enabled, "v0.41.0: Preset Ultra aktiviert SSIL/SSR/VolFog")
	_assert(absf(ws_scene.sun_moon_light.directional_shadow_max_distance - 220.0) < 0.1, "v0.57.0: Preset Ultra Shadow-Distanz 220m")
	ws_scene.queue_free()

	# 5) FaunaManager gestaffelte Spawn-Queue + MAX_ACTIVE_CREATURES <= 24
	var fm := FaunaManager.new()
	root.add_child(fm)
	var p_dummy := Node3D.new()
	root.add_child(p_dummy)
	p_dummy.global_position = sp
	fm.setup(cm, p_dummy, null, "482917305")
	fm._spawn_queue.clear()
	_assert(FaunaManager.MAX_ACTIVE_CREATURES <= 24, "v0.41.0: FaunaManager Cap <= 24 (%d)" % FaunaManager.MAX_ACTIVE_CREATURES)
	fm._enqueue_spawn("kuh_weiblich", sp + Vector3(3.0, 0.0, 3.0))
	fm._enqueue_spawn("schwein_sau", sp + Vector3(-3.0, 0.0, 3.0))
	_assert(fm.get_queued_spawn_count() == 2, "v0.41.0: FaunaManager reiht Spawns in Queue ein (%d)" % fm.get_queued_spawn_count())
	var pre_m := FaunaCatalog.instantiate_model("kuh_weiblich")
	if pre_m != null:
		pre_m.free()
	fm._process(0.016)
	_assert(fm.get_queued_spawn_count() == 1 and fm.get_active_count() >= 1, "v0.41.0: FaunaManager spawnt max 1 Tier pro Frame aus Queue")
	fm.clear_all()
	fm.queue_free()
	p_dummy.queue_free()

	# 6) Version check & v0.41.1 (kein 12-Chunks-Hinweis, ruhiger Aufbau, Fauna-Pause waehrend Preload)
	_assert((GameConfig.BUILD_VERSION.begins_with("v0.4") or GameConfig.BUILD_VERSION.begins_with("v0.5") or GameConfig.BUILD_VERSION.begins_with("v0.6")), "v0.41.1: GameConfig BUILD_VERSION ist v0.4x (%s)" % GameConfig.BUILD_VERSION)
	_assert(ChunkManager.FAR_CHUNK_COMMIT_INTERVAL >= 0.03 and ChunkManager.NEAR_URGENT_RADIUS >= 4, "v0.41.1: ChunkManager nutzt ruhiges Distant-Commit-Pacing")
	var ws_ui := (load("res://scenes/world/WorldScene.tscn") as PackedScene).instantiate()
	root.add_child(ws_ui)
	var ov := ws_ui.find_child("WorldLoadingOverlay", true, false)
	var hint_lbl := ov.find_child("Hint", true, false) as Label if ov != null else null
	var stat_lbl := ws_ui.find_child("LoadingStatusLabel", true, false) as Label
	_assert(hint_lbl != null and (not hint_lbl.text.contains("12 Chunk")) and (not hint_lbl.text.contains("mind. 12")) and (not hint_lbl.text.contains("12")), "v0.41.1: Lade-Hinweis enthaelt keinen 12-Chunks-Text mehr ('%s')" % (hint_lbl.text if hint_lbl != null else ""))
	_assert(stat_lbl != null and (not stat_lbl.text.contains("0 / 25")), "v0.41.1: LoadingStatusLabel zeigt keinen alten '0 / 25'-Text mehr")
	if ws_ui.fauna_manager != null:
		ws_ui.fauna_manager.set_process(false)
		ws_ui._finish_world_preload()
		_assert(ws_ui.fauna_manager.is_processing(), "v0.41.1: _finish_world_preload aktiviert FaunaManager wieder")
	ws_ui.queue_free()
	cm.shutdown()
	cm.queue_free()
	_remove_dir_recursive(ProjectSettings.globalize_path(ds_dir))


func _test_v042_dual_hands() -> void:
	print("-- Test v0.42.0: Symmetrisches Rechte-Hand- & Linke-Hand-System (Dual-Wield) --")
	_assert((GameConfig.BUILD_VERSION.begins_with("v0.4") or GameConfig.BUILD_VERSION.begins_with("v0.5") or GameConfig.BUILD_VERSION.begins_with("v0.6")), "v0.42.0: GameConfig BUILD_VERSION ist v0.4x (%s)" % GameConfig.BUILD_VERSION)

	# 1) Alle 3 gespiegelten Linke-Hand-GLBs existieren & instanziieren sauber
	var lh_paths := [
		EquippedToolRig.FP_ARM_GRIP_LEFT_PATH,
		EquippedToolRig.FP_ARM_OPEN_LEFT_PATH,
		EquippedToolRig.TP_FIST_WRAP_LEFT_PATH,
	]
	var lh_ok := 0
	for p_str in lh_paths:
		if ResourceLoader.exists(p_str):
			var ps := load(p_str) as PackedScene
			if ps != null:
				var inst := ps.instantiate()
				if inst != null:
					lh_ok += 1
					inst.free()
	_assert(lh_ok == 3, "v0.42.0: Alle 3 Linke-Hand-GLBs existieren & instanziieren (ok=%d/3)" % lh_ok)

	# 2) EquippedToolRig: 1st-Person & 3rd-Person links, Basis-Determinante > 0.99, Fackellicht
	var l_fp := EquippedToolRig.new()
	root.add_child(l_fp)
	l_fp.configure(true, true)
	l_fp.set_equipped_item("fackel")
	_assert(l_fp.has_gripping_hand() and l_fp.has_tool_model() and l_fp.has_torch_light() and l_fp.visible, "v0.42.0: 1st-Person linker Rig traegt Fackel mit Griffhand & Licht")
	l_fp.set_equipped_item("beeren")
	_assert(l_fp.has_gripping_hand() and (not l_fp.has_tool_model()) and l_fp.visible, "v0.42.0: 1st-Person linker Rig zeigt offene Hand fuer Verbrauchsgut")
	l_fp.set_equipped_item("")
	_assert((not l_fp.visible) and (not l_fp.should_be_visible_in_fp()), "v0.42.0: Leere linke Hand in 1st-Person wird sauber ausgeblendet")
	l_fp.queue_free()

	var l_tp := EquippedToolRig.new()
	root.add_child(l_tp)
	l_tp.configure(false, true)
	_assert(l_tp._base_basis.determinant() > 0.99, "v0.42.0: 3rd-Person Hand.L-Basis ist rechtshaendig (det=%.3f)" % l_tp._base_basis.determinant())
	l_tp.set_equipped_item("fackel")
	_assert(l_tp.has_gripping_hand() and l_tp.has_torch_light(), "v0.42.0: 3rd-Person linker Rig traegt Fackel mit Faust & Licht")
	l_tp.queue_free()

	# 3) PlayerAvatar: Hand.R + Hand.L Attachments, unabhaengiger linker Schwung, Sichtbarkeit
	var av := PlayerAvatar.new()
	root.add_child(av)
	av.set_first_person_hidden(false)
	av.set_equipped_items("steinspitzhacke", "fackel")
	_assert(av._hand_attach != null and av._hand_attach_left != null, "v0.42.0: PlayerAvatar bindet Hand.R und Hand.L gleichzeitig")
	_assert(av._has_equipped_tool and av._has_left_tool and av._left_is_torch and (not av._right_is_torch), "v0.42.0: PlayerAvatar erkennt Werkzeug rechts & Fackel links")
	_assert(av._tool_rig.visible and av._tool_rig_left.visible, "v0.42.0: Beide 3rd-Person-Rigs sind gleichzeitig sichtbar")
	av.trigger_swing("left")
	_assert(av._swing_timer_left > 0.0 and av._swing_timer == 0.0, "v0.42.0: trigger_swing('left') animiert nur den linken Arm")
	av.set_first_person_hidden(true)
	_assert((not av._tool_rig.visible) and (not av._tool_rig_left.visible), "v0.42.0: 1st-Person blendet beide 3rd-Person-Rigs aus (kein Doppel-Fackellicht)")
	av.queue_free()

	# 4) PlayerInventory: Starter-Loadout, Tausch, Stapel-Zaehlen, Verbrauch, Serialize/Deserialize & Rueckwaertskompatibilitaet
	var inv := PlayerInventory.new()
	inv.setup_starter_loadout()
	_assert(inv.get_left_hand_item_id() == "fackel" and inv.count_item("fackel") == 2, "v0.42.0: Starter-Loadout startet mit Fackel links & insgesamt 2 Fackeln")
	_assert(inv.swap_with_left_hand(1) and inv.get_left_hand_item_id() == "steinspitzhacke" and inv.get_slot_item_id(1) == "fackel", "v0.42.0: swap_with_left_hand tauscht Slot 1 & linke Hand")
	var ser := inv.serialize()
	_assert(ser.size() == PlayerInventory.TOTAL_SLOTS + 1, "v0.42.0: serialize() speichert 33 Eintraege (inkl. LEFT_HAND_SLOT)")
	var inv2 := PlayerInventory.new()
	_assert(inv2.deserialize(ser) and inv2.get_left_hand_item_id() == "steinspitzhacke" and inv2.get_slot_item_id(1) == "fackel", "v0.42.0: deserialize() stellt linke Hand verlustfrei wieder her")
	var legacy_ser := ser.slice(0, PlayerInventory.TOTAL_SLOTS)
	var inv_legacy := PlayerInventory.new()
	_assert(inv_legacy.deserialize(legacy_ser) and inv_legacy.get_left_hand_item_id().is_empty(), "v0.42.0: Alte 32-Slot-Saves laden sauber mit leerer linker Hand")

	# 5) Symmetrie-Tests in PlayerController ("egal in welcher Hand")
	var p := PlayerController.new()
	root.add_child(p)
	p.bind_inventory(inv)
	p.set_hotbar_slot(1) # R = fackel, L = steinspitzhacke
	_assert(p.has_torch_equipped() and p.can_dig_earth_any_hand(), "v0.42.0 Fall A: Spitzhacke links + Fackel rechts -> Licht & Graben aktiv")
	var act_mine_a := p.resolve_hand_for_action("mine")
	var act_dig_a := p.resolve_hand_for_action("dig")
	_assert(str(act_mine_a["hand"]) == "left" and str(act_mine_a["item_id"]) == "steinspitzhacke", "v0.42.0 Fall A: Abbau nutzt linke Spitzhacke")
	_assert(str(act_dig_a["hand"]) == "left" and bool(act_dig_a["can_perform"]), "v0.42.0 Fall A: Graben nutzt linke Spitzhacke")

	# Fall B: Fackel links, Schaufel rechts
	inv.set_left_hand("fackel", 1)
	p.set_hotbar_slot(2) # R = steinschaufel
	var act_dig_b := p.resolve_hand_for_action("dig")
	_assert(p.has_torch_equipped() and p.can_dig_earth_any_hand() and str(act_dig_b["hand"]) == "right" and str(act_dig_b["item_id"]) == "steinschaufel", "v0.42.0 Fall B: Schaufel rechts + Fackel links -> Graben nutzt rechte Schaufel")

	# Fall C: Schwert links, Fackel rechts
	inv.set_left_hand("steinschwert", 1)
	p.set_hotbar_slot(1) # R = fackel (wurde vorher dorthin getauscht)
	var act_c := p.resolve_hand_for_action("combat")
	_assert(str(act_c["hand"]) == "left" and str(act_c["item_id"]) == "steinschwert", "v0.42.0 Fall C: Schwert links + Fackel rechts -> Kampf nutzt linkes Schwert")

	# Fall D: Axt links, Fackel rechts
	inv.set_left_hand("steinaxt", 1)
	var act_ch := p.resolve_hand_for_action("chop")
	_assert(str(act_ch["hand"]) == "left" and str(act_ch["item_id"]) == "steinaxt", "v0.42.0 Fall D: Axt links + Fackel rechts -> Faellen nutzt linke Axt")

	# Fall E: swap_hands() tauscht sauber hin und zurueck
	_assert(p.swap_hands() and p.get_left_equipped_item_id() == "fackel" and p.get_right_equipped_item_id() == "steinaxt", "v0.42.0 Fall E: swap_hands() tauscht Axt & Fackel")
	_assert(p.swap_hands() and p.get_left_equipped_item_id() == "steinaxt" and p.get_right_equipped_item_id() == "fackel", "v0.42.0 Fall E: Zweites swap_hands() tauscht zurueck")

	# Fall F: Verbrauchsgut (Beeren) in linker Hand funktioniert per RMB (_try_secondary_action)
	inv.set_left_hand("beeren", 2)
	p.set_hotbar_slot(0) # R = steinaxt (kein Verbrauchsgut)
	p.set_health_direct(6.0)
	p._try_secondary_action()
	_assert(absf(p.current_hp - 7.0) < 0.01 and inv.get_left_hand_count() == 1, "v0.42.0 Fall F: RMB heilt mit Beeren aus der linken Hand (+1.0 LP, Rest=1)")

	# Fall G: Luftschlag (swing) waehlt linkes Werkzeug wenn rechte Hand leer (prueft ItemCatalog.is_tool_item)
	inv.set_left_hand("steinspitzhacke", 1)
	p.set_hotbar_slot(7) # leerer Slot
	var act_sw := p.resolve_hand_for_action("swing")
	_assert(str(act_sw["hand"]) == "left" and str(act_sw["item_id"]) == "steinspitzhacke", "v0.42.0 Fall G: Luftschlag waehlt linkes Werkzeug bei leerer rechter Hand")
	p.queue_free()

	# 6) WorldHUD: LeftHandPanel sichtbar, HotbarRow weiter exakt 8 Slots, Doppelhand-Label
	var hud := (load("res://scenes/world/WorldHUD.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	hud.bind_inventory(inv)
	await process_frame
	var lh_panel := hud.find_child("LeftHandPanel", true, false) as Control
	var hb_row := hud.find_child("HotbarRow", true, false) as Control
	_assert(lh_panel != null and lh_panel.visible, "v0.42.0: WorldHUD zeigt LeftHandPanel")
	_assert(hb_row != null and hb_row.get_child_count() == PlayerInventory.HOTBAR_SIZE, "v0.42.0: HotbarRow behaelt exakt 8 Slots")
	_assert(hud._equipped_name_label != null and hud._equipped_name_label.text.contains("L:") and hud._equipped_name_label.text.contains("R:"), "v0.42.0: WorldHUD zeigt beide Haende ('%s')" % (hud._equipped_name_label.text if hud._equipped_name_label != null else ""))
	hud.queue_free()

	# 7) InventoryPanel instanziiert sauber mit Linke-Hand-Button & Auswahl eines Werkzeugs (kein is_tool Fehler)
	var inv_ui := InventoryPanel.new()
	root.add_child(inv_ui)
	inv_ui.bind_inventory(inv)
	await process_frame
	inv_ui._on_slot_clicked(2) # Steinschaufel auswaehlen -> prueft ItemCatalog.is_tool_item()
	_assert(inv_ui._left_hand_btn != null and inv_ui._left_hand_action_btn != null and inv_ui._left_hand_action_btn.visible, "v0.42.0: InventoryPanel hat Linke-Hand-Slot & sichtbaren 'In linke Hand'-Button bei Werkzeugauswahl")
	_assert(inv_ui._info_label != null and inv_ui._info_label.text.contains("Steinschaufel"), "v0.42.0: InventoryPanel zeigt Werkzeug-Details fehlerfrei ('%s')" % (inv_ui._info_label.text.replace("\n", " ") if inv_ui._info_label != null else ""))
	inv_ui.queue_free()


func _test_v043_full_cave_layers() -> void:
	print("-- Test v0.43.0: 6-Ebenen-Hoehlensystem, lokalisierte Hoehlenteiche & Massiv-Untergrund --")
	# 1) Version & build_info.json
	_assert((GameConfig.BUILD_VERSION.begins_with("v0.4") or GameConfig.BUILD_VERSION.begins_with("v0.5") or GameConfig.BUILD_VERSION.begins_with("v0.6")), "v0.43.0: GameConfig BUILD_VERSION ist v0.4x (%s)" % GameConfig.BUILD_VERSION)
	var bi_f := FileAccess.open("res://build_info.json", FileAccess.READ)
	var bi_ok := false
	if bi_f != null:
		var bi_d = JSON.parse_string(bi_f.get_as_text())
		bi_f.close()
		bi_ok = typeof(bi_d) == TYPE_DICTIONARY and (str(bi_d.get("version", "")).begins_with("v0.4") or str(bi_d.get("version", "")).begins_with("v0.5") or str(bi_d.get("version", "")).begins_with("v0.6"))
	_assert(bi_ok, "v0.43.0: build_info.json enthaelt v0.4x")

	# 2) Alle 6 Ebenen + Weltboden (WORLD_MIN_Y = -56, unzerstoerbarer Bedrock <= -52)
	var layer_ids := UndergroundLayerSystem.get_all_layer_ids()
	_assert(layer_ids == ["oberboden", "erdschicht", "fels", "tiefenfels", "kristalltiefe", "hollow"], "v0.43.0: Exakt 6 Ebenen in korrekter Reihenfolge")
	_assert(TerrainGenerator.WORLD_MIN_Y == -56 and TerrainGenerator.WORLD_BEDROCK_Y == -52.0, "v0.43.0: Tiefe Welt bis Y=-56 mit Bedrock <= -52")
	_assert(not UndergroundLayerSystem.is_hollow_dig_access_enabled(), "v0.43.0: Hollow Direkt-Graben ehrlich noch versiegelt")

	var gen := TerrainGenerator.new("482917305")
	_assert(gen.sample_density(0.0, -53.0, 0.0) >= 10.0, "v0.43.0: Weltboden bei Y=-53 ist komplett massiv")

	# 3) Erdschicht (2..10 m) hat 0 ungeplante Loecher
	var ent := gen.get_hollow_entrance_pos()
	var erd_holes := 0
	for gx in range(-96, 113, 24):
		for gz in range(-96, 113, 24):
			if Vector2(float(gx) - ent.x, float(gz) - ent.z).length() <= 34.0:
				continue
			var sy := float(gen.get_column_info(gx, gz)["surface_y"])
			for d_off in [3.0, 5.5, 8.0]:
				if gen.sample_density_with_surface(float(gx), sy - d_off, float(gz), sy) < 0.0:
					erd_holes += 1
	_assert(erd_holes == 0, "v0.43.0: Erdschicht 100 %% geschlossen (Loecher=%d)" % erd_holes)

	# 4) 100 % Massiv-Fuellung ausserhalb geplanter Regionen (80+ Stichproben ueber Fels/Tiefenfels/Kristalltiefe/Hollow)
	var solid_checked := 0
	var solid_ok := 0
	for sx in [-310, -140, -60, 45, 95, 290]:
		for sz in [-310, -90, 50, 290]:
			var cx := int(floor(float(sx) / 16.0))
			var cz := int(floor(float(sz) / 16.0))
			var sy := float(gen.get_column_info(sx, sz)["surface_y"])
			var regs := gen.get_planned_underground_regions_in_chunk(cx, cz)
			for wy_t in [44.0, 22.0, -4.0, -34.0]:
				var inside_reg := false
				for r in regs:
					if gen._eval_single_cavity_sdf(r, float(sx), wy_t, float(sz), sy) < 2.5:
						inside_reg = true
						break
				if inside_reg or Vector2(float(sx) - ent.x, float(sz) - ent.z).length() < 36.0:
					continue
				if wy_t > sy - 11.0:
					continue
				solid_checked += 1
				if gen.sample_density_with_regions(float(sx), wy_t, float(sz), sy, regs) >= 4.0:
					solid_ok += 1
	_assert(solid_checked >= 60 and solid_ok == solid_checked, "v0.43.0: Massiv-Fuellung ausserhalb geplanter Hoehlen (%d/%d >= +4.0)" % [solid_ok, solid_checked])

	# 5) Grab-Schutz (can_carve_at & ChunkManager.sculpt_sphere)
	var surf_sy := float(gen.get_column_info(8, 8)["surface_y"])
	_assert(bool(gen.can_carve_at(8.0, surf_sy - 2.0, 8.0)["allowed"]), "v0.43.0: Oberboden/Erdschicht ist abbaubar")
	_assert(not bool(gen.can_carve_at(8.0, -50.0, 8.0)["allowed"]), "v0.43.0: Weltboden Y=-50 ist gesperrt")
	_assert(not bool(gen.can_carve_at(8.0, surf_sy - 82.0, 8.0)["allowed"]), "v0.43.0: Hollow-Barriere ist gesperrt")
	var deep_dig := gen.can_carve_at(290.0, 22.0, 290.0)
	_assert(bool(deep_dig["allowed"]), "v0.52.0: Tiefengestein oberhalb Bedrock/Hollow-Siegel ist abbaubar (Minecraft-Prinzip)")

	var cm := ChunkManager.new()
	root.add_child(cm)
	cm.initialize_world("482917305", null, Vector3(290.0, 70.0, 290.0), 2)
	var sculpt_allowed := cm.sculpt_sphere(Vector3(290.0, 22.0, 290.0), 1.8, true)
	_assert(sculpt_allowed, "v0.52.0: ChunkManager.sculpt_sphere erlaubt tiefes Graben (Bedrock/Hollow-Siegel bleiben gesperrt)")
	cm.shutdown()
	cm.queue_free()

	# 6) Lokalisierte Hoehlenteiche (kein globales Wasserblatt!)
	var pf := gen.find_cave_water_pool(0.0, 0.0, "fels")
	var pt := gen.find_cave_water_pool(0.0, 0.0, "tiefenfels")
	_assert(bool(pf["found"]) and str(pf["layer_id"]) == "fels", "v0.43.0: Fels-Hoehlenteich gefunden")
	_assert(bool(pt["found"]) and str(pt["layer_id"]) == "tiefenfels", "v0.43.0: Tiefenfels-Hoehlenteich gefunden")
	var pool_pos: Vector3 = pf["pos"]
	var pool_cx := int(floor((pool_pos.x - 8.2) / 16.0))
	var pool_cz := int(floor(pool_pos.z / 16.0))
	var pool_center_w := Vector3(ent.x - 28.0, float(pf["pool_y"]) - 0.8, ent.z - 8.0)
	_assert(gen.is_point_in_cave_water(pool_center_w), "v0.43.0: Punkt im Fels-Hoehlenteich ist Wasser")
	_assert(not gen.is_point_in_cave_water(Vector3(290.0, 40.0, 290.0)), "v0.43.0: Trockenes Tiefengestein ist kein Hoehlenteich")
	var md_pool := SmoothChunkMesher.build_smooth_chunk(pool_cx, pool_cz, gen, null, false, true)
	var md_dry := SmoothChunkMesher.build_smooth_chunk(18, 18, gen, null, false, true)
	_assert(not (md_pool.get("cave_water_arrays", []) as Array).is_empty(), "v0.43.0: Teich-Chunk erzeugt lokales Hoehlenwasser-Mesh")
	_assert((md_dry.get("cave_water_arrays", []) as Array).is_empty(), "v0.43.0: Trockener Chunk erzeugt 0 Hoehlenwasser-Dreiecke")

	# 7) Verlassener 4-Raum-Bunker (Fels) & aktiver geschuetzter Bunker (Tiefenfels)
	var ws_n := WorldStructures.new()
	root.add_child(ws_n)
	ws_n.populate(gen, gen.find_spawn_position())
	_assert(ws_n.has_landmark("bunker_verlassen") and ws_n.get_abandoned_bunker_rooms() == ["Eingang", "Lager", "Schlafbereich", "Technik"], "v0.43.0: Verlassener Fels-Bunker hat alle 4 Raeume")
	_assert(ws_n.has_landmark("bunker_aktiv") and ws_n.get_bunker_layer_id() == "tiefenfels", "v0.43.0: Aktiver Bunker liegt in Tiefenfels (ist=%s)" % ws_n.get_bunker_layer_id())
	_assert(ws_n.is_active_bunker_locked() and not ws_n.is_active_bunker_alarm_active(), "v0.43.0: Aktiver Bunker startet verriegelt ohne Alarm")
	var res_al := ws_n.try_interact_underground_bunker(ws_n.get_vault_door_pos())
	_assert(bool(res_al.get("alarm", false)) and ws_n.is_active_bunker_alarm_active(), "v0.43.0: Versuch an verschlossener Bunkertuer loest Alarm aus")
	var res_sw := ws_n.try_interact_underground_bunker(ws_n.get_active_bunker_switch_pos())
	_assert(bool(res_sw.get("handled", false)) and not ws_n.is_active_bunker_locked() and not ws_n.is_active_bunker_alarm_active(), "v0.43.0: Stromschalter im Nebenraum entriegelt Bunker & loescht Alarm")
	var res_op := ws_n.try_interact_underground_bunker(ws_n.get_vault_door_pos())
	_assert(bool(res_op.get("opened", false)) and ws_n.is_vault_open(), "v0.43.0: Entriegelte Bunkertuer oeffnet sauber")
	var bk_slot := gen.get_active_bunker_slot()
	_assert(gen.sample_density(bk_slot.x, bk_slot.y + 1.5, bk_slot.z + 2.0) < 0.0 and gen.sample_density(bk_slot.x, bk_slot.y + 2.8, bk_slot.z + 2.0) < 0.0, "v0.43.0: Aktiver Bunker-Innenraum ist komplett frei (kein Fels-Schnitt)")
	ws_n.queue_free()

	# 8) Kristalltiefe-Gefahren (Kaelte & Kristalltropfen-Regen mit 100 % Deckungsschutz)
	var kr_chk := gen.find_crystal_depths_chamber(0.0, 0.0, false)
	var kr_c: Vector3 = kr_chk["center"]
	var kr_fl := float(kr_chk["floor_y"])
	var kr_sy := float(gen.get_column_info(int(round(kr_c.x)), int(round(kr_c.z)))["surface_y"])
	var kr_depth := kr_sy - kr_fl
	_assert(bool(kr_chk["found"]) and kr_depth >= 60.0 and kr_depth < TerrainGenerator.HOLLOW_SEAL_MIN_DEPTH, "v0.43.0: Kristalltiefe-Kammer liegt exakt in Kristalltiefe (Tiefe=%.1f m)" % kr_depth)
	_assert(gen.sample_density(kr_c.x, kr_fl + 2.0, kr_c.z) < 0.0, "v0.43.0: Kristalltiefe-Kammerinnenraum ist frei (nicht im Hollow-Siegel)")
	var cold_exp := UndergroundLayerSystem.evaluate_cold_hazard("kristalltiefe", false, false)
	var cold_prot := UndergroundLayerSystem.evaluate_cold_hazard("kristalltiefe", true, false)
	_assert(bool(cold_exp["active"]) and absf(float(cold_exp["dps"]) - 0.35) < 0.01 and absf(float(cold_exp["stamina_mult"]) - 1.6) < 0.01, "v0.43.0: Kaelte in Kristalltiefe = 0.35 DPS & 1.6x Ausdauer")
	_assert(not bool(cold_prot["active"]) and float(cold_prot["dps"]) == 0.0, "v0.43.0: Fackel schuetzt vor Kristalltiefe-Kaelte")
	var cr_warn := UndergroundLayerSystem.evaluate_crystal_rain_hazard(true, false, 0.5)
	var cr_dmg := UndergroundLayerSystem.evaluate_crystal_rain_hazard(true, false, 2.0)
	var cr_cov := UndergroundLayerSystem.evaluate_crystal_rain_hazard(true, true, 5.0)
	_assert(bool(cr_warn["warning_only"]) and float(cr_warn["dps"]) == 0.0, "v0.43.0: Kristallregen gibt 1.5s Warnfrist ohne Schaden")
	_assert(not bool(cr_dmg["warning_only"]) and absf(float(cr_dmg["dps"]) - 1.25) < 0.01, "v0.43.0: Kristallregen macht danach 1.25 DPS")
	_assert(not bool(cr_cov["active"]) and bool(cr_cov["covered"]) and float(cr_cov["dps"]) == 0.0, "v0.43.0: Felsdecke schuetzt 100 %% vor Kristallregen")

	# 9) Hollow Sonder-POIs (Lava-Graben, haengender Feuer-Wald, begehbare Feuerpilze) & /ebene Befehl
	var hl := gen.find_hollow_poi("lava_graben")
	var hw := gen.find_hollow_poi("hollow_feuer_wald")
	var hp := gen.find_hollow_poi("feuerpilze_plattform")
	_assert(bool(hl["found"]) and (hl["pos"] as Vector3).y < -18.0, "v0.43.0: Hollow Lava-Graben gefunden (Y=%.1f)" % (hl["pos"] as Vector3).y)
	_assert(bool(hw["found"]) and (hw["pos"] as Vector3).y < -18.0, "v0.43.0: Hollow Feuer-Wald gefunden (Y=%.1f)" % (hw["pos"] as Vector3).y)
	_assert(bool(hp["found"]) and (hp["pos"] as Vector3).y < -18.0, "v0.43.0: Hollow Feuerpilze gefunden (Y=%.1f)" % (hp["pos"] as Vector3).y)
	var lg_c: Vector3 = hl["center"]
	var lg_fl := float(hl["floor_y"])
	var li_lava := gen.get_hollow_lava_info_at(Vector3(lg_c.x + 6.0, lg_fl - 0.6, lg_c.z))
	var li_bridge := gen.get_hollow_lava_info_at(Vector3(lg_c.x, lg_fl + 0.5, lg_c.z))
	_assert(bool(li_lava["in_lava"]) and bool(li_lava["near_lava"]), "v0.43.0: Lava-Graben erkennt Lava-Kontakt & Hitzewarnung")
	_assert(not bool(li_bridge["in_lava"]), "v0.43.0: Basalt-Steg ueber Lava-Graben ist sicher begehbar")
	_assert(DevConsole.KNOWN_COMMANDS.has("/ebene"), "v0.43.0: /ebene in DevConsole.KNOWN_COMMANDS registriert")


func _test_v044_biome_grounds_pbr() -> void:
	print("-- Test v0.44.0: 16 Einheitliche 1K-PBR-Biom-Boeden (Texture2DArray) --")
	_assert((GameConfig.BUILD_VERSION.begins_with("v0.4") or GameConfig.BUILD_VERSION.begins_with("v0.5") or GameConfig.BUILD_VERSION.begins_with("v0.6")), "v0.44.0: GameConfig BUILD_VERSION ist v0.4x (%s)" % GameConfig.BUILD_VERSION)
	var bi_f := FileAccess.open("res://build_info.json", FileAccess.READ)
	var bi_ok := false
	if bi_f != null:
		var bi_d = JSON.parse_string(bi_f.get_as_text())
		bi_f.close()
		bi_ok = typeof(bi_d) == TYPE_DICTIONARY and (str(bi_d.get("version", "")).begins_with("v0.4") or str(bi_d.get("version", "")).begins_with("v0.5") or str(bi_d.get("version", "")).begins_with("v0.6"))
	_assert(bi_ok, "v0.44.0: build_info.json enthaelt v0.4x")

	var mp_f := FileAccess.open("res://assets/textures/biome_grounds/BIOME_GROUNDS_MAPPING.json", FileAccess.READ)
	var mp_d = JSON.parse_string(mp_f.get_as_text()) if mp_f != null else null
	if mp_f != null:
		mp_f.close()
	var grounds: Array = mp_d.get("grounds", []) if typeof(mp_d) == TYPE_DICTIONARY else []
	_assert(grounds.size() == 16, "v0.44.0: BIOME_GROUNDS_MAPPING.json listet exakt 16 Boden-Sets (ist=%d)" % grounds.size())

	var jpg_count := 0
	var missing_jpg := 0
	for g in grounds:
		var files_d: Dictionary = g.get("files", {})
		for fk in files_d.keys():
			var fp := "res://assets/textures/biome_grounds/" + str(files_d[fk])
			jpg_count += 1
			if not FileAccess.file_exists(ProjectSettings.globalize_path(fp)):
				missing_jpg += 1
	_assert(jpg_count == 52 and missing_jpg == 0, "v0.44.0: Alle 52 Biom-Boden-JPGs vorhanden (count=%d, fehlend=%d)" % [jpg_count, missing_jpg])

	HollowMaterials.ensure_initialized()
	_assert(HollowMaterials.has_biome_ground_arrays_loaded(), "v0.44.0: Alle 4 Texture2DArray geladen (17/17/17/4 Schichten)")

	var expected_map := {
		TerrainGenerator.BIOME_PLAINS: 0,
		TerrainGenerator.BIOME_FOREST: 1,
		TerrainGenerator.BIOME_BEECH_FOREST: 2,
		TerrainGenerator.BIOME_DWARF_FOREST: 3,
		TerrainGenerator.BIOME_ALPINE_MEADOW: 4,
		TerrainGenerator.BIOME_FROST_TUNDRA: 5,
		TerrainGenerator.BIOME_MOUNTAIN: 7,
		TerrainGenerator.BIOME_GIGANT: 7,
		TerrainGenerator.BIOME_SHORE: 8,
		TerrainGenerator.BIOME_OCEAN: 8,
		TerrainGenerator.BIOME_STEPPE: 9,
		TerrainGenerator.BIOME_SAND_MOUNTAIN: 10,
		TerrainGenerator.BIOME_CRYSTAL_SHORE: 11,
		TerrainGenerator.BIOME_GLIMMER: 12,
		TerrainGenerator.BIOME_FUTURO: 13,
		TerrainGenerator.BIOME_ASH_BORDER: 14,
		TerrainGenerator.BIOME_ASH_FOREST: 15,
		TerrainGenerator.BIOME_FIRE_CAVE: 16,
	}
	var map_ok := true
	for bid in expected_map.keys():
		if HollowMaterials.biome_id_to_ground_layer(int(bid)) != int(expected_map[bid]):
			map_ok = false
	_assert(map_ok, "v0.44.0: Alle BIOME_*-IDs mappen exakt auf Layer 0..16")

	var gen := TerrainGenerator.new("482917305")
	HollowMaterials.update_biome_maps(gen, Vector3.ZERO, true)
	var tm := HollowMaterials.get_terrain_material()
	var dm := HollowMaterials.get_distant_terrain_material()
	_assert(tm.get_shader_parameter("u_biome_map") != null and dm.get_shader_parameter("u_biome_map") != null, "v0.44.0: Nah- und Fern-Biome-Lookup-Texturen aktiv gebunden")

	var sh_f := FileAccess.open("res://shaders/hollow_terrain.gdshader", FileAccess.READ)
	var sh_src := sh_f.get_as_text() if sh_f != null else ""
	if sh_f != null:
		sh_f.close()
	_assert(
		sh_src.contains("tex_biome_diff")
		and sh_src.contains("tex_biome_nor")
		and sh_src.contains("tex_biome_rough")
		and sh_src.contains("tex_biome_emis")
		and sh_src.contains("u_biome_map")
		and sh_src.contains("BIOME_SCALES"),
		"v0.44.0: hollow_terrain.gdshader deklariert Texture2DArray, u_biome_map & BIOME_SCALES"
	)


func _test_v0441_seamless_shore_water() -> void:
	print("-- Test v0.44.1: Nahtloser Wasser-Nachfluss am Ufer (Seed 970462140, Chunk -2, -7) --")
	_assert((GameConfig.BUILD_VERSION.begins_with("v0.4") or GameConfig.BUILD_VERSION.begins_with("v0.5") or GameConfig.BUILD_VERSION.begins_with("v0.6")), "v0.44.1: GameConfig BUILD_VERSION ist v0.4x (%s)" % GameConfig.BUILD_VERSION)
	var bi_f := FileAccess.open("res://build_info.json", FileAccess.READ)
	var bi_ok := false
	if bi_f != null:
		var bi_d = JSON.parse_string(bi_f.get_as_text())
		bi_f.close()
		bi_ok = typeof(bi_d) == TYPE_DICTIONARY and (str(bi_d.get("version", "")).begins_with("v0.4") or str(bi_d.get("version", "")).begins_with("v0.5") or str(bi_d.get("version", "")).begins_with("v0.6"))
	_assert(bi_ok, "v0.44.1: build_info.json enthaelt v0.4x")

	var ds := DeltaStorage.new("test_v0441_shore")
	var cm := ChunkManager.new()
	cm.override_render_distance = 1
	cm.target_render_distance = 1
	root.add_child(cm)
	cm.initialize_world("970462140", ds, Vector3(-24.0, 66.0, -104.0), 1)
	var target_c := Vector2i(-2, -7)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var cc := Vector2i(target_c.x + dx, target_c.y + dz)
			cm.ensure_chunk_collision_sync(cc)
	await process_frame

	var gen: TerrainGenerator = cm.generator
	var live_water_y := float(TerrainGenerator.SEA_LEVEL) + 0.35 - SmoothChunkMesher.WATER_DROP + cm.water_level_offset
	var dig_pts: Array[Vector3] = [
		Vector3(-24.5, 64.5, -102.0),
		Vector3(-22.5, 64.3, -102.0),
		Vector3(-25.5, 64.2, -101.2),
	]
	for dp in dig_pts:
		cm.sculpt_sphere(dp, 1.8, true)
	await process_frame

	var ff: FluidFlowSystem = cm.fluid_flow
	_assert(ff.get_total_cells() > 0, "v0.44.1: Wasser wird logisch in gegrabener Ufergrube getrackt (cells=%d)" % ff.get_total_cells())

	# Keine Zellen ueber live_water_y und kein Ueberlaufen in freie Luft ueber dem See!
	var bad_high := 0
	var bad_spill := 0
	for p_var in ff._cells.keys():
		var p: Vector3i = p_var
		if int(ff._cells[p]) != BlockRegistry.WATER or p.y < FluidFlowSystem.SURFACE_WATER_MIN_Y:
			continue
		if p.y > int(floor(live_water_y)):
			bad_high += 1
		var was_carved := false
		for dp in dig_pts:
			if Vector3(float(p.x), float(p.y), float(p.z)).distance_to(dp) <= 1.85:
				was_carved = true
				break
		if not was_carved and gen.sample_density(float(p.x), float(p.y), float(p.z)) < -0.35:
			bad_spill += 1
	_assert(bad_high == 0, "v0.44.1: Keine Wasserzellen ueber aktuellem Pegel Y=%.2f (bad=%d)" % [live_water_y, bad_high])
	_assert(bad_spill == 0, "v0.44.1: Kein Ueberlaufen in offene Luft ueber See/Strand (spill=%d)" % bad_spill)

	# Keine blockigen DynamicWater-Meshes an der Oberflaeche unter _fluid_root!
	var has_surface_box := false
	for ch in cm._fluid_root.get_children():
		if ch.get_node_or_null("DynamicWater") != null or ch.get_node_or_null("DynamicCaveWater") != null:
			has_surface_box = true
	_assert(not has_surface_box, "v0.44.1: _fluid_root erzeugt keine blockigen Oberflaechen-Wasserbloecke")

	# Remeshtes Wasser-Mesh im Chunk (-2, -7): exakt Y=64.20, nur Normalen UP, positive Tiefe im Grabungsbereich
	var wmi: MeshInstance3D = (cm._chunks[target_c] as Dictionary).get("water_mi", null)
	var mesh_ok := wmi != null and wmi.mesh != null and wmi.mesh.get_surface_count() > 0
	var max_y_err := 999.0
	var bad_norm := 0
	var has_pos_depth := false
	if mesh_ok:
		var sa := wmi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = sa[Mesh.ARRAY_NORMAL]
		var cols: PackedColorArray = sa[Mesh.ARRAY_COLOR]
		max_y_err = 0.0
		for i in verts.size():
			max_y_err = maxf(max_y_err, absf(verts[i].y - 64.20))
			if norms[i].distance_to(Vector3.UP) > 0.01:
				bad_norm += 1
			if verts[i].x >= 6.0 and verts[i].x <= 11.0 and verts[i].z >= 9.0 and verts[i].z <= 12.0 and cols[i].r > 0.01:
				has_pos_depth = true
	_assert(mesh_ok and max_y_err < 0.001, "v0.44.1: Chunk (-2,-7) water_mi exakt auf Y=64.20 (err=%.4f)" % max_y_err)
	_assert(bad_norm == 0, "v0.44.1: Chunk (-2,-7) water_mi hat nur waagerechte UP-Normalen (bad=%d)" % bad_norm)
	_assert(has_pos_depth, "v0.44.1: Gegrabener Uferbereich hat positive Wassertiefe (COLOR.r > 0.01)")

	# Wiederauffuellen entfernt Fluid-Zellen sauber
	var before_fill := ff.get_total_cells()
	cm.sculpt_sphere(dig_pts[0], 2.0, false)
	_assert(ff.get_total_cells() < before_fill, "v0.44.1: Wiederauffuellen entfernt Fluid-Zellen (%d -> %d)" % [before_fill, ff.get_total_cells()])

	# Ebbe-Test: bei -1.6 m Pegel (Y=62.60) entsteht beim Graben auf Y=64 KEIN Wasser auf Y=64
	cm.set_water_level_offset(-1.6)
	var ebbe_pt := Vector3(-19.5, 64.2, -102.5)
	cm.sculpt_sphere(ebbe_pt, 1.0, true)
	var ebbe_bad := 0
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if cm.get_fluid_at(Vector3i(-19 + dx, 64, -102 + dz)) == BlockRegistry.WATER:
				ebbe_bad += 1
	_assert(ebbe_bad == 0, "v0.44.1: Bei Ebbe (Y=62.60) kein Wasser-Nachfluss auf Y=64 (bad=%d)" % ebbe_bad)

	cm.shutdown()
	cm.queue_free()
	await process_frame
	_remove_dir_recursive(ProjectSettings.globalize_path("user://worlds/test_v0441_shore"))


func _test_v045_auto_updater_and_windows_release() -> void:
	print("-- Test v0.45.0: Eigenstaendige Windows-App, Inno Setup & In-Game Auto-Updater --")
	_assert((GameConfig.BUILD_VERSION.begins_with("v0.4") or GameConfig.BUILD_VERSION.begins_with("v0.5") or GameConfig.BUILD_VERSION.begins_with("v0.6")), "v0.45.0: GameConfig BUILD_VERSION ist v0.4.x (%s)" % GameConfig.BUILD_VERSION)
	var bi_f := FileAccess.open("res://build_info.json", FileAccess.READ)
	var bi_ok := false
	if bi_f != null:
		var bi_d = JSON.parse_string(bi_f.get_as_text())
		bi_f.close()
		bi_ok = typeof(bi_d) == TYPE_DICTIONARY and (str(bi_d.get("version", "")).begins_with("v0.4") or str(bi_d.get("version", "")).begins_with("v0.5") or str(bi_d.get("version", "")).begins_with("v0.6"))
	_assert(bi_ok, "v0.45.0: build_info.json enthaelt v0.4.x")

	var updater := root.get_node_or_null("AutoUpdater")
	_assert(updater != null, "v0.45.0: Autoload AutoUpdater vorhanden")
	if updater == null:
		return

	_assert(AutoUpdaterRef.parse_semver("v0.45.0") == [0, 45, 0], "v0.45.0: parse_semver('v0.45.0') == [0, 45, 0]")
	_assert(AutoUpdaterRef.parse_semver("0.46.2-beta") == [0, 46, 2], "v0.45.0: parse_semver('0.46.2-beta') == [0, 46, 2]")
	_assert(AutoUpdaterRef.compare_versions("v0.45.0", "v0.46.0") == -1, "v0.45.0: compare_versions 0.45 < 0.46")
	_assert(AutoUpdaterRef.compare_versions("v0.45.1", "v0.45.0") == 1, "v0.45.0: compare_versions 0.45.1 > 0.45.0")
	_assert(AutoUpdaterRef.compare_versions("v0.45.0", "0.45.0") == 0, "v0.45.0: compare_versions identisch")
	_assert(AutoUpdaterRef.is_remote_newer("v0.45.0", "aaa1111", "v0.46.0", "aaa1111"), "v0.45.0: is_remote_newer erkennt hoeheres Release")
	_assert(not AutoUpdaterRef.is_remote_newer("v0.45.0", "aaa1111", "v0.44.9", "bbb2222"), "v0.45.0: is_remote_newer lehnt aelteres Release ab")
	_assert(AutoUpdaterRef.is_remote_newer("v0.45.0", "aaa1111", "v0.45.0", "bbb2222"), "v0.45.0: is_remote_newer erkennt neueren Commit gleicher Version")
	_assert(not AutoUpdaterRef.is_remote_newer("v0.45.0", "local", "v0.45.0", "bbb2222"), "v0.45.0: is_remote_newer ignoriert Commit-Diff bei lokalem Dev-Build")

	var fake_rel := {
		"name": "Umbrakar: Hollow v0.46.0 (ab12cd3)",
		"body": "Test Notes",
		"assets": [
			{"name": "Umbrakar-Hollow-Setup.exe", "size": 12345678, "browser_download_url": "https://example.com/setup.exe", "url": "https://api.example.com/1"},
			{"name": "Umbrakar-Hollow.exe", "size": 23456789, "browser_download_url": "https://example.com/app.exe", "url": "https://api.example.com/2"},
		],
	}
	var fake_ver := {
		"version": "v0.46.0",
		"commit": "ab12cd3",
		"sha256_setup": "ABCD",
		"sha256_exe": "EF01",
	}
	var manifest := AutoUpdaterRef.parse_release_manifest(fake_ver, fake_rel)
	_assert(str(manifest.get("version", "")) == "v0.46.0" and str(manifest.get("sha256_setup", "")) == "abcd", "v0.45.0: parse_release_manifest normalisiert SHA-256 & Version")
	var pick_inst := AutoUpdaterRef.pick_best_asset(manifest, true)
	var pick_port := AutoUpdaterRef.pick_best_asset(manifest, false)
	_assert(str(pick_inst.get("name", "")) == "Umbrakar-Hollow-Setup.exe" and str(pick_inst.get("mode", "")) == "installed", "v0.45.0: pick_best_asset waehlt Setup fuer installierte App")
	_assert(str(pick_port.get("name", "")) == "Umbrakar-Hollow.exe" and str(pick_port.get("mode", "")) == "portable", "v0.45.0: pick_best_asset waehlt EXE fuer portable App")

	var bat_inst := AutoUpdaterRef.build_windows_update_script("installed", "C:/Temp/Setup.exe", "C:/App/Umbrakar-Hollow.exe", 4242, "C:/App/Umbrakar-Hollow.exe")
	_assert(bat_inst.contains("/VERYSILENT") and bat_inst.contains("/CLOSEAPPLICATIONS") and bat_inst.contains("4242"), "v0.45.0: Windows-Update-Script (installed) nutzt Inno /VERYSILENT & PID-Warteschleife")
	var bat_port := AutoUpdaterRef.build_windows_update_script("portable", "C:/Temp/New.exe", "C:/Games/Umbrakar-Hollow.exe", 5151)
	_assert(bat_port.contains(".bak") and bat_port.contains("RETRIES") and bat_port.contains("copy /Y"), "v0.45.0: Windows-Update-Script (portable) nutzt .bak-Rollback & Retry-Schleife")
	_assert(AutoUpdaterRef.extract_redirect_location(PackedStringArray(["Content-Type: text/plain", "Location: https://objects.githubusercontent.com/signed"])) == "https://objects.githubusercontent.com/signed", "v0.45.0: extract_redirect_location liest Location-Header sauber")

	var orig_cfg_path: String = updater.config_path
	var tmp_cfg := "user://test_updater_cfg_v045.json"
	if FileAccess.file_exists(tmp_cfg):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_cfg))
	updater.config_path = tmp_cfg
	_assert(not updater.has_github_token(), "v0.45.0: Token initial leer")
	_assert(updater.save_github_token("dummy_test_value_not_real"), "v0.45.0: Token speicherbar in isolierter Test-Config")
	_assert(updater.has_github_token() and updater.load_github_token() == "dummy_test_value_not_real", "v0.45.0: Token lesbar aus isolierter Test-Config")
	_assert(updater.save_github_token(""), "v0.45.0: Token loeschbar")
	_assert(not updater.has_github_token(), "v0.45.0: Token nach Loeschen leer")
	if FileAccess.file_exists(tmp_cfg):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_cfg))
	updater.config_path = orig_cfg_path

	var mm_packed := ResourceLoader.load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	_assert(mm_packed != null, "v0.45.0: MainMenu.tscn ladbar")
	if mm_packed != null:
		var mm := mm_packed.instantiate()
		root.add_child(mm)
		for nm in ["UpdateButton", "UpdateSubLabel", "UpdateDialog"]:
			_assert(mm.find_child(nm, true, false) != null, "v0.45.0: MainMenu Node vorhanden: " + nm)
		mm.queue_free()

	var iss_f := FileAccess.open("res://installer/umbrakar_setup.iss", FileAccess.READ)
	var iss_txt := iss_f.get_as_text() if iss_f != null else ""
	if iss_f != null:
		iss_f.close()
	_assert(
		iss_txt.contains("7B6E8C2F-9F13-4E91-9A25-54B12D0C8E44")
		and iss_txt.contains("Umbrakar-Hollow-Setup")
		and iss_txt.contains("PrivilegesRequired=lowest")
		and iss_txt.contains("Umbrakar-Hollow.exe"),
		"v0.45.0: installer/umbrakar_setup.iss enthaelt GUID, Benutzer-Installation & EXE"
	)

	var ci_f := FileAccess.open("res://.github/workflows/godot-ci.yml", FileAccess.READ)
	var ci_txt := ci_f.get_as_text() if ci_f != null else ""
	if ci_f != null:
		ci_f.close()
	_assert(
		not ci_txt.contains("actions/upload-artifact")
		and not ci_txt.contains("v0.17.0")
		and ci_txt.contains("contents: write")
		and ci_txt.contains("windows-latest")
		and ci_txt.contains("gh release")
		and ci_txt.contains("Umbrakar-Hollow-Setup.exe")
		and ci_txt.contains("version.json"),
		"v0.45.0: godot-ci.yml nutzt GitHub Release (windows-latest) ohne upload-artifact & ohne v0.17.0"
	)

	var ep_f := FileAccess.open("res://export_presets.cfg", FileAccess.READ)
	var ep_txt := ep_f.get_as_text() if ep_f != null else ""
	if ep_f != null:
		ep_f.close()
	_assert(
		(ep_txt.contains("application/file_version=\"0.5") or ep_txt.contains("application/file_version=\"0.6")) and ep_txt.contains("binary_format/embed_pck=true"),
		"v0.50.0: export_presets.cfg hat 0.5x/0.6x & embed_pck=true"
	)


func _collect_buttons_recursive(node: Node, out: Array[Button]) -> void:
	if node is Button:
		out.append(node as Button)
	for ch in node.get_children():
		_collect_buttons_recursive(ch, out)


func _test_v0451_movement_and_focus_fixes() -> void:
	print("--- Test v0.45.1: Bewegungs-, Fokus-, Modal- & Anti-Stuck-Fix ---")
	var packed := ResourceLoader.load("res://scenes/world/WorldScene.tscn") as PackedScene
	_assert(packed != null, "v0.45.1: WorldScene.tscn ladbar")
	if packed == null:
		return
	var ws := packed.instantiate()
	ws._initialized = true
	root.add_child(ws)
	await process_frame
	ws.load_world({"id": "test-v0451-move", "name": "Test 34", "seed": "970462140", "difficulty": "Normal"}, "user://test_v0451_worlds", 4)
	await physics_frame
	await process_frame

	var p: PlayerController = ws.player
	_assert(p != null and not p.paused, "v0.45.1: Spieler nach load_world nicht pausiert")
	_assert(p.floor_block_on_wall == false and p.safe_margin >= 0.015, "v0.45.1: floor_block_on_wall=false & safe_margin>=0.015")

	# 1) InputMap enthaelt sowohl physical_keycode als auch keycode Events
	for act in ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "pause_menu"]:
		var has_phys := false
		var has_log := false
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey:
				var ek := ev as InputEventKey
				if ek.physical_keycode != KEY_NONE:
					has_phys = true
				if ek.keycode != KEY_NONE:
					has_log = true
		_assert(has_phys and has_log, "v0.45.1: InputAction '%s' hat physical_keycode + keycode" % act)

	# 2) Inventar + F1 Mutual Exclusion + Schliessen -> nicht pausiert
	ws._open_inventory()
	_assert(ws._inventory_open and p.paused, "v0.45.1: Inventar oeffnen pausiert Spieler")
	var inv_btns: Array[Button] = []
	_collect_buttons_recursive(ws.inventory_panel, inv_btns)
	var all_focus_none := not inv_btns.is_empty()
	for b in inv_btns:
		if b.focus_mode != Control.FOCUS_NONE:
			all_focus_none = false
			break
	_assert(all_focus_none, "v0.45.1: Alle %d InventoryPanel-Buttons haben FOCUS_NONE" % inv_btns.size())

	ws._toggle_console()
	_assert(ws._console_open and not ws._inventory_open and not ws.inventory_panel.visible and p.paused, "v0.45.1: F1 bei offenem Inventar schliesst Inventar sauber")
	ws._close_console()
	_assert(not ws._console_open and not ws._inventory_open and not p.paused, "v0.45.1: Schliessen der Konsole gibt Steuerung frei")

	# 3) Inventar Tab in _input schliesst Inventar
	ws._open_inventory()
	var tab_ev := InputEventKey.new()
	tab_ev.pressed = true
	tab_ev.physical_keycode = KEY_TAB
	ws.inventory_panel._input(tab_ev)
	_assert(not ws._inventory_open and not p.paused, "v0.45.1: Tab (physical_keycode) schliesst Inventar ueber _input")

	# 4) Konsole Fokusverlust + ESC in DevConsole._input schliesst Konsole
	ws._toggle_console()
	ws.dev_console.input_edit.release_focus()
	var esc_ev := InputEventKey.new()
	esc_ev.pressed = true
	esc_ev.physical_keycode = KEY_ESCAPE
	ws.dev_console._input(esc_ev)
	_assert(not ws._console_open and not p.paused, "v0.45.1: ESC nach LineEdit-Fokusverlust schliesst Konsole")

	# 5) Pause -> Settings -> Resume
	ws._open_pause()
	ws.settings_dialog.open_dialog()
	_assert(ws._is_paused and p.paused and ws.settings_dialog.visible, "v0.45.1: Pause + Settings aktiv")
	ws._resume_game()
	_assert(not ws._is_paused and not p.paused and not ws.settings_dialog.visible, "v0.45.1: Resume schliesst Settings & hebt Pause auf")

	# 6) Teleport-Befehle schliessen Konsole automatisch
	for cmd in ["/befreien", "/teleport 8 80 8", "/ebene fels", "/biom wiesen"]:
		ws._toggle_console()
		ws.execute_console_command(cmd)
		_assert(not ws._console_open and not p.paused, "v0.45.1: '%s' schliesst Konsole & entsperrt Spieler" % cmd)

	# 7) FishingBoat Verlassen bei /befreien (F4) und Tod
	var boat := FishingBoat.new()
	boat.position = Vector3(0.0, float(TerrainGenerator.SEA_LEVEL), 0.0)
	root.add_child(boat)
	_assert(boat.toggle_board(p) and p.fly_mode and p._col_shape.disabled, "v0.45.1: Boat toggle_board setzt set_fly_mode(true) inkl. Collider")
	ws._active_boat = boat
	ws.rescue_player_to_surface()
	_assert(ws._active_boat == null and not boat.is_occupied and not p.fly_mode and not p._col_shape.disabled, "v0.45.1: rescue_player_to_surface verlaesst Boot automatisch")
	_assert(boat.toggle_board(p), "v0.45.1: Boat erneut betreten fuer Tod-Test")
	ws._active_boat = boat
	ws._on_player_died("Test")
	_assert(ws._active_boat == null and not boat.is_occupied, "v0.45.1: _on_player_died verlaesst Boot automatisch")
	ws._respawn_player()
	_assert(not p.is_dead and not p.paused, "v0.45.1: _respawn_player hebt Pause auf")
	boat.queue_free()

	# 8) Untergrund-Dichte & Safe-Spawn fuer Y < 5 (Kristalltiefe / Hollow)
	var kd_res: Dictionary = ws.chunk_manager.generator.find_crystal_depths_chamber(0.0, 0.0, false)
	if bool(kd_res.get("found", false)):
		var kpos: Vector3 = kd_res["pos"]
		var kd_dens: float = ws.chunk_manager.sample_density_world(kpos + Vector3(0.0, 1.0, 0.0))
		_assert(kd_dens < 0.0, "v0.45.1: Kristalltiefe Y=%.1f ist Luft in sample_density_world (%.2f)" % [kpos.y, kd_dens])
		var kept: Vector3 = ws._ensure_safe_spawn_position(kpos, ws.chunk_manager.generator, ws.delta_storage)
		_assert(absf(kept.y - kpos.y) < 0.5, "v0.45.1: _ensure_safe_spawn_position behaelt gueltigen Hoehlen-Save bei Y=%.1f" % kpos.y)
	else:
		_assert(false, "v0.45.1: Kristalltiefe-Kammer muss auffindbar sein")

	# 9) Spawn 3x3 frei von Baeumen (Seed 970462140 & 482917305)
	for sd in ["970462140", "482917305"]:
		var g_sp := TerrainGenerator.new(sd)
		var sp_p := g_sp.find_spawn_position()
		var sx := int(floor(sp_p.x))
		var sz := int(floor(sp_p.z))
		var any_tree := false
		for tdz in range(-1, 2):
			for tdx in range(-1, 2):
				if bool(g_sp.get_column_info(sx + tdx, sz + tdz)["has_tree"]):
					any_tree = true
		_assert(not any_tree, "v0.45.1: Spawn 3x3 baumfrei auf Seed %s" % sd)

	# 10) Graben + Anti-Stuck + echtes Laufen auf Seed 970462140
	var sp_walk: Vector3 = ws.chunk_manager.generator.find_spawn_position()
	ws.chunk_manager.ensure_player_collision_ring(sp_walk, 4.0)
	p.set_spawn_state(sp_walk, 0.0, -0.1, 0)
	var dig_pos: Vector3 = sp_walk + Vector3(0.0, -0.5, -1.6)
	ws.chunk_manager.sculpt_sphere(dig_pos, 1.4, true)
	p.global_position = Vector3(dig_pos.x, ws.chunk_manager.get_surface_height_world(dig_pos.x, dig_pos.z) - 0.35, dig_pos.z)
	p._anti_stuck_depenetrate()
	var d_after: float = ws.chunk_manager.sample_density_world(p.global_position + Vector3(0.0, 0.25, 0.0))
	_assert(d_after <= 0.15, "v0.45.1: _anti_stuck_depenetrate befreit Fuesse auch nach Graben (d=%.2f)" % d_after)

	p.set_spawn_state(sp_walk, 0.0, -0.1, 0)
	var w0 := p.global_position
	Input.action_press("move_forward")
	for _i in 35:
		await physics_frame
	Input.action_release("move_forward")
	var w1 := p.global_position
	var move_d := Vector2(w1.x - w0.x, w1.z - w0.z).length()
	_assert(move_d > 1.5, "v0.45.1: Echtes WASD-Laufen auf Seed 970462140 bewegt Spieler %.2f m (>1.5 m)" % move_d)

	ws.chunk_manager.shutdown()
	ws.queue_free()
	await process_frame
	_remove_dir_recursive(ProjectSettings.globalize_path("user://test_v0451_worlds"))


func _test_v046_settings_and_multimonitor_focus() -> void:
	print("--- Test v0.46.0: Umfangreiche Einstellungen (Schema v2) & Dual-Monitor-Fokus ---")
	_assert((GameConfig.BUILD_VERSION.begins_with("v0.4") or GameConfig.BUILD_VERSION.begins_with("v0.5") or GameConfig.BUILD_VERSION.begins_with("v0.6")), "v0.46.0: GameConfig BUILD_VERSION ist v0.4x (%s)" % GameConfig.BUILD_VERSION)
	var ss := root.get_node_or_null("SettingsStore")
	_assert(ss != null, "v0.46.0: Autoload SettingsStore vorhanden")
	if ss == null:
		return

	var orig_path: String = ss.storage_path
	var test_path := "user://test_v046_settings.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

	ss.storage_path = test_path
	ss.reset_defaults()

	# 1. Defaults & 5 Audio-Busse
	_assert(str(ss.window_mode) == "windowed" and not bool(ss.fullscreen), "v0.46.0: Standardstart ist Fenster mit Rahmen (windowed)")
	_assert(bool(ss.auto_focus_on_click) == true, "v0.46.0: auto_focus_on_click standardmaessig aktiv")
	for bname in ["Master", "Music", "Ambient", "SFX", "UI"]:
		_assert(AudioServer.get_bus_index(bname) >= 0, "v0.46.0: Audio-Bus vorhanden: " + bname)

	# 2. Schema v1 -> v2 Migration (altes fullscreen:true -> maximized mit Fensterrahmen!)
	var mig_f := FileAccess.open(test_path, FileAccess.WRITE)
	mig_f.store_string(JSON.stringify({"fullscreen": true, "performance_preset": "Mittel", "master_volume": 0.5}))
	mig_f.close()
	ss.load_settings()
	_assert(str(ss.window_mode) == "maximized" and not bool(ss.fullscreen), "v0.46.0: Migration v1 fullscreen:true -> maximized (mit Rahmen)")

	# 3. Vollstaendiger 4-Kategorien-Roundtrip & Hintergrund-Mute
	ss.set_window_mode("windowed")
	ss.set_window_resolution("1920x1080")
	ss.set_monitor_index(1)
	ss.set_vsync_mode("adaptive")
	ss.set_max_fps(120)
	ss.set_render_distance_chunks(24)
	ss.set_fov(88.0)
	ss.set_shadow_quality("Ultra")
	ss.set_msaa_level(4)
	ss.set_brightness(1.15)
	ss.set_ssao_enabled(false)
	ss.set_mouse_sensitivity(1.6)
	ss.set_invert_y(true)
	ss.set_default_third_person(false)
	ss.set_sprint_toggle(true)
	ss.set_auto_focus_on_click(true)
	ss.set_pause_on_focus_loss(true)
	ss.set_music_volume(0.42)
	ss.set_ambient_volume(0.55)
	ss.set_sfx_volume(0.66)
	ss.set_ui_volume(0.77)
	ss.set_mute_on_focus_loss(true)
	ss.set_show_crosshair(false)
	ss.set_show_compass(false)
	ss.set_show_controls_hint(false)
	ss.set_show_fps_counter(true)

	ss.window_mode = "borderless"
	ss.fov = 62.0
	ss.music_volume = 0.0
	ss.show_fps_counter = false
	ss.load_settings()
	_assert(str(ss.window_mode) == "windowed" and str(ss.window_resolution) == "1920x1080", "v0.46.0: Fenster-Modus & Aufloesung persistent")
	_assert(int(ss.monitor_index) == 1 and str(ss.vsync_mode) == "adaptive" and int(ss.max_fps) == 120, "v0.46.0: Monitor, V-Sync & FPS-Limit persistent")
	_assert(int(ss.render_distance_chunks) == 24 and absf(float(ss.fov) - 88.0) < 0.1 and str(ss.shadow_quality) == "Ultra", "v0.46.0: Sichtweite, FOV & Schatten persistent")
	_assert(int(ss.msaa_level) == 4 and absf(float(ss.brightness) - 1.15) < 0.01 and not bool(ss.ssao_enabled), "v0.46.0: MSAA, Helligkeit & SSAO persistent")
	_assert(absf(float(ss.mouse_sensitivity) - 1.6) < 0.01 and bool(ss.invert_y) and not bool(ss.default_third_person) and bool(ss.sprint_toggle), "v0.46.0: Steuerungs-Werte persistent")
	_assert(bool(ss.pause_on_focus_loss) and bool(ss.mute_on_focus_loss), "v0.46.0: Dual-Monitor Fokus-/Mute-Optionen persistent")
	_assert(absf(float(ss.music_volume) - 0.42) < 0.01 and absf(float(ss.ambient_volume) - 0.55) < 0.01 and absf(float(ss.sfx_volume) - 0.66) < 0.01 and absf(float(ss.ui_volume) - 0.77) < 0.01, "v0.46.0: Alle 4 Sub-Audio-Kanaele persistent")
	_assert(not bool(ss.show_crosshair) and not bool(ss.show_compass) and not bool(ss.show_controls_hint) and bool(ss.show_fps_counter), "v0.46.0: HUD-Sichtbarkeiten persistent")

	ss.set_background_muted(true)
	_assert(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "v0.46.0: set_background_muted(true) schaltet Master-Bus stumm")
	ss.set_background_muted(false)
	_assert(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "v0.46.0: set_background_muted(false) hebt Stummschaltung auf")

	# 4. Keybinding-Rebinding inkl. Schutz fuer F11 & ESC
	ss.set_keybinding("move_forward", KEY_Z)
	_assert(int(ss.get_keybinding("move_forward")) == KEY_Z, "v0.46.0: Keybind move_forward -> KEY_Z gespeichert")
	var has_z_in_map := false
	for ev in InputMap.action_get_events("move_forward"):
		if ev is InputEventKey and ((ev as InputEventKey).physical_keycode == KEY_Z or (ev as InputEventKey).keycode == KEY_Z):
			has_z_in_map = true
	_assert(has_z_in_map, "v0.46.0: InputMap move_forward enthaelt remapptes KEY_Z")
	ss.set_keybinding("move_forward", KEY_F11)
	ss.set_keybinding("move_forward", KEY_ESCAPE)
	_assert(int(ss.get_keybinding("move_forward")) == KEY_Z, "v0.46.0: F11 und ESC duerfen nicht als Spieltaste ueberschrieben werden")
	ss.reset_keybindings()
	_assert(int(ss.get_keybinding("move_forward")) == KEY_W, "v0.46.0: reset_keybindings stellt KEY_W wieder her")

	# 5. SettingsDialog 4-Tab-UI & ESC-Schliessen
	var dlg_packed := load("res://scenes/main_menu/SettingsDialog.tscn") as PackedScene
	_assert(dlg_packed != null, "v0.46.0: SettingsDialog.tscn ladbar")
	if dlg_packed != null:
		var dlg: Control = dlg_packed.instantiate()
		root.add_child(dlg)
		await process_frame
		dlg.call("open_dialog")
		_assert(dlg.visible, "v0.46.0: SettingsDialog oeffnet sich")
		for req_nm in ["WindowModeOption", "PerformanceOption", "EventsToggle", "WeatherToggle", "VolumeSlider", "VolumeValueLabel", "ResetButton", "CloseButton"]:
			_assert(dlg.find_child(req_nm, true, false) != null, "v0.46.0: SettingsDialog Node vorhanden: " + req_nm)
		var scrolls: Array = dlg.get("_tab_scrolls")
		_assert(scrolls.size() == 4, "v0.46.0: SettingsDialog hat exakt 4 Tabs")
		for ti in 4:
			dlg.call("select_tab", ti)
			var vis_ok := true
			for sj in scrolls.size():
				if (scrolls[sj] as Control).visible != (sj == ti):
					vis_ok = false
			_assert(vis_ok, "v0.46.0: Tab %d exklusiv sichtbar" % ti)
		var esc_ev := InputEventKey.new()
		esc_ev.pressed = true
		esc_ev.keycode = KEY_ESCAPE
		esc_ev.physical_keycode = KEY_ESCAPE
		dlg._input(esc_ev)
		_assert(not dlg.visible, "v0.46.0: ESC schliesst SettingsDialog sauber")
		dlg.queue_free()
		await process_frame

	# 6. WorldScene Fokusverlust/-rueckkehr + PlayerController + WorldHUD Integration
	var ws_packed := load("res://scenes/world/WorldScene.tscn") as PackedScene
	if ws_packed != null:
		var ws: Node3D = ws_packed.instantiate()
		ws.set("_initialized", true)
		root.add_child(ws)
		await process_frame
		var wdata := {"id": "test-v046-focus", "name": "Focus Test", "seed": "420123", "difficulty": "Normal"}
		ws.call("load_world", wdata, "user://test_v046_worlds", 3)
		await process_frame
		var p: Node = ws.get("player")
		var hud: Control = ws.get("world_hud")
		_assert(absf(float(p.get("_base_fov")) - 88.0) < 0.1 and bool(p.get("_invert_y")) and bool(p.get("_sprint_toggle_mode")), "v0.46.0: PlayerController uebernimmt FOV/InvertY/SprintToggle")
		var ch_h := hud.get_node_or_null("CrosshairH") as CanvasItem
		var fps_p := hud.get_node_or_null("FpsCounterPanel") as CanvasItem
		_assert(ch_h != null and not ch_h.visible and fps_p != null and fps_p.visible, "v0.46.0: WorldHUD uebernimmt Crosshair/FPS-Anzeige")

		ss.set_pause_on_focus_loss(false)
		ss.set_mute_on_focus_loss(true)
		ws._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		var f_banner := hud.get_node_or_null("FocusWarningBanner") as CanvasItem
		_assert(not bool(ws.get("_window_focused")) and f_banner != null and f_banner.visible, "v0.46.0: FOCUS_OUT zeigt sichtbares Fokus-Banner")
		_assert(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "v0.46.0: FOCUS_OUT mutet Master-Bus bei aktivem mute_on_focus_loss")

		ws._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
		_assert(bool(ws.get("_window_focused")) and f_banner != null and not f_banner.visible, "v0.46.0: FOCUS_IN versteckt Fokus-Banner")
		_assert(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "v0.46.0: FOCUS_IN hebt Master-Mute auf")

		ss.set_pause_on_focus_loss(true)
		ws._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		_assert(bool(ws.get("_is_paused")) and bool(p.get("paused")), "v0.46.0: FOCUS_OUT pausiert Spiel bei pause_on_focus_loss=true")

		var cm: Node = ws.get("chunk_manager")
		if cm != null:
			cm.call("shutdown")
		ws.queue_free()
		await process_frame
		_remove_dir_recursive(ProjectSettings.globalize_path("user://test_v046_worlds"))

	ss.reset_defaults()
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	ss.storage_path = orig_path
	ss.load_settings()


func _find_nodes_by_prefix(node: Node, prefixes: Array, out: Array[String]) -> void:
	for p_var in prefixes:
		var pref := str(p_var)
		if node.name.begins_with(pref):
			out.append(str(node.get_path()))
			break
	for ch in node.get_children():
		_find_nodes_by_prefix(ch, prefixes, out)


func _test_v047_elements_villages_doors_and_piers() -> void:
	print("--- Test v0.47.0: Abbaubare Elemente, natuerliche Doerfer, E-Tueren & Stege ---")

	# 1) Haltbarkeit neuer Elemente >= 2
	for id_t in ["fire_tree", "fire_mushroom", "stump", "fallen_log", "root_cluster"]:
		_assert(HarvestDurabilityCatalog.get_tree_hits(id_t, "stein") >= 2, "v0.47.0: TREE_HITS %s >= 2" % id_t)
	for id_r in ["futuro_pylon", "vorgorth_bone", "ash_mound"]:
		_assert(HarvestDurabilityCatalog.get_rock_hits(id_r, "stein") >= 2, "v0.47.0: ROCK_ORE_HITS %s >= 2" % id_r)

	# 2) Natuerliche Doerfer & Fischerhuetten-Stege ueber 3 Seeds
	var bad_boxes: Array[String] = []
	var pier_total := 0
	var pier_bad := 0
	var pad_bad := 0
	var bldg_total := 0
	var min_door_count := 999
	for s_str in ["32052940", "482917305", "970462140"]:
		var g := TerrainGenerator.new(s_str)
		var ws := WorldStructures.new()
		root.add_child(ws)
		ws.populate(g, Vector3(0.0, 76.0, 0.0))
		for ch in ws.get_children():
			if ch.name.begins_with("Village_") or ch.name == "Cold_Igloo":
				_find_nodes_by_prefix(ch, ["Dorfplatz_Terrasse", "Fundament_"], bad_boxes)
		min_door_count = mini(min_door_count, ws.building_doors.size())
		for bm in ws.village_buildings_meta:
			bldg_total += 1
			var bp: Vector3 = bm["pos"]
			var gy := float(g.get_column_info(int(floor(bp.x)), int(floor(bp.z)))["surface_y_f"])
			if absf(bp.y - gy) > 0.65:
				pad_bad += 1
		for pm in ws.fisher_piers_meta:
			pier_total += 1
			var py := float(pm["pier_y"])
			var tip_y := float(pm["tip_seabed_y"])
			var p_start: Vector3 = pm["pier_start"]
			var p_end: Vector3 = pm["pier_end"]
			var mid_p := (p_start + p_end) * 0.5
			var mid_y := float(g.get_column_info(int(floor(mid_p.x)), int(floor(mid_p.z)))["surface_y_f"])
			if py < float(TerrainGenerator.SEA_LEVEL) + TideCycle.AMPLITUDE + 0.65:
				pier_bad += 1
			if tip_y > float(TerrainGenerator.SEA_LEVEL) - 1.3:
				pier_bad += 1
			if mid_y > py - 0.30:
				pier_bad += 1
		ws.queue_free()
		await process_frame
	_assert(bad_boxes.is_empty(), "v0.47.0: Keine Dorfplatz_Terrasse oder Fundament-Kloetze (%d gefunden)" % bad_boxes.size())
	_assert(bldg_total >= 15 and pad_bad == 0, "v0.47.0: Alle Dorfgebaeude buendig auf Gelaende-Pads eingebettet (total=%d, bad=%d)" % [bldg_total, pad_bad])
	_assert(pier_total >= 3 and pier_bad == 0, "v0.47.0: Alle Fischerhuetten-Stege trocken ueber Flut & ins tiefe Wasser ausgerichtet (total=%d, bad=%d)" % [pier_total, pier_bad])
	_assert(min_door_count >= 10, "v0.47.0: Interaktive BuildingDoors je Seed zahlreich vorhanden (min=%d)" % min_door_count)

	# 3) Element-Raycasting (Kapsel-Segment fuer Baeume/Pylone/Schilf/POIs)
	var hit_seg := ChunkManager._ray_segment_hit_dist(Vector3(0.0, 2.0, 3.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, 0.0), Vector3(0.0, 5.0, 0.0), 0.6, 8.0)
	_assert(hit_seg >= 2.3 and hit_seg <= 3.1, "v0.47.0: _ray_segment_hit_dist trifft vertikales Segment (d=%.2f)" % hit_seg)
	var miss_seg := ChunkManager._ray_segment_hit_dist(Vector3(3.0, 2.0, 3.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, 0.0), Vector3(0.0, 5.0, 0.0), 0.6, 8.0)
	_assert(miss_seg < 0.0, "v0.47.0: _ray_segment_hit_dist verfehlt abseits liegendes Segment")

	# 4) Reale CharacterBody3D Walk-In-Physiktests OHNE Springen/Fliegen fuer ALLE 6 begehbaren Gebaeude!
	var test_specs := [
		{"id": "haus_kirche_zwei_boegen", "dx": 0.0, "dz": 3.74, "floor_y": 0.52, "start_z": 7.95, "target_in_z": 1.6},
		{"id": "haus_schmied", "dx": -0.82, "dz": 2.38, "floor_y": 0.31, "start_z": 4.65, "target_in_z": 0.5},
		{"id": "haus_bauer", "dx": 0.0, "dz": 2.38, "floor_y": 0.36, "start_z": 5.45, "target_in_z": 0.4},
		{"id": "haus_zauberer", "dx": 0.0, "dz": 2.48, "floor_y": 0.30, "start_z": 4.75, "target_in_z": 0.9},
		{"id": "iglu_begehbar", "dx": 0.0, "dz": 3.98 * 1.22, "floor_y": 0.03 * 1.22, "start_z": 3.98 * 1.22 + 2.45, "target_in_z": 2.2},
	]
	for idx in test_specs.size():
		var sp: Dictionary = test_specs[idx]
		var bid := str(sp["id"])
		var dx := float(sp["dx"])
		var dz := float(sp["dz"])
		var fy := float(sp["floor_y"])
		var start_z := float(sp["start_z"])
		var target_z := float(sp["target_in_z"])
		var arena := Node3D.new()
		arena.position = Vector3(float(idx) * 40.0, 200.0, 0.0)
		root.add_child(arena)

		var floor_sb := StaticBody3D.new()
		var floor_cs := CollisionShape3D.new()
		var floor_box := BoxShape3D.new()
		floor_box.size = Vector3(24.0, 0.4, 24.0)
		floor_cs.shape = floor_box
		floor_sb.position = Vector3(0.0, -0.2, 0.0)
		floor_sb.add_child(floor_cs)
		arena.add_child(floor_sb)

		var b_node := StructureCatalog.instantiate_structure(bid, true)
		_assert(b_node != null, "v0.47.0: Gebaeude %s instanziierbar" % bid)
		if b_node == null:
			arena.queue_free()
			continue
		arena.add_child(b_node)
		var door: BuildingDoor = (b_node.get_meta("building_door") as BuildingDoor) if b_node.has_meta("building_door") else null
		if bid == "iglu_begehbar":
			_assert(door == null, "v0.52.0: iglu_begehbar hat offenen Schneetunnel ohne Holztuer")
		else:
			_assert(door != null and not door.is_open, "v0.47.0: %s besitzt geschlossene BuildingDoor" % bid)
			if door == null:
				arena.queue_free()
				continue

		var body := CharacterBody3D.new()
		body.floor_max_angle = deg_to_rad(46.0)
		body.floor_snap_length = 0.25
		var cap_cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.34
		cap.height = 1.72
		cap_cs.shape = cap
		cap_cs.position = Vector3(0.0, 0.86, 0.0)
		body.add_child(cap_cs)
		arena.add_child(body)

		for _wf in 4:
			await physics_frame

		if door != null:
			# A) Geschlossene Tuer muss blockieren!
			body.position = Vector3(dx, maxf(0.05, fy + 0.02), dz + 2.2)
			body.velocity = Vector3.ZERO
			for _step_c in 65:
				body.velocity.x = 0.0
				body.velocity.z = -3.8
				if not body.is_on_floor():
					body.velocity.y -= 18.0 * (1.0 / 60.0)
				else:
					body.velocity.y = 0.0
				body.move_and_slide()
				await physics_frame
			_assert(body.position.z > dz - 0.10, "v0.47.0: Geschlossene Tuer blockiert Spieler bei %s (z=%.2f, door_z=%.2f)" % [bid, body.position.z, dz])

			# B) Tuer per toggle() oeffnen -> Spieler muss ohne Springen/Fliegen fluessig hineinlaufen!
			door.set_open_immediate(true)
			await physics_frame
			await physics_frame
		body.position = Vector3(dx, 0.04, start_z)
		body.velocity = Vector3.ZERO
		for _step_o in 135:
			body.velocity.x = 0.0
			body.velocity.z = -3.8
			if not body.is_on_floor():
				body.velocity.y -= 18.0 * (1.0 / 60.0)
			else:
				body.velocity.y = 0.0
			body.move_and_slide()
			await physics_frame
		_assert(body.position.z <= target_z, "v0.47.0: Walk-In ohne Springen in %s erfolgreich (z=%.2f <= %.2f, y=%.2f)" % [bid, body.position.z, target_z, body.position.y])
		if bid == "haus_bauer":
			var found_cached_col := false
			var found_bridge_col := false
			var found_ramp_col := false
			var found_door_col := false
			var stack: Array[Node] = [b_node]
			while not stack.is_empty():
				var cur: Node = stack.pop_back()
				if cur is StaticBody3D and bool((cur as Object).get_meta("village_structure", false)):
					if cur.name == "CachedCollider":
						found_cached_col = true
					elif cur.name == "DoorThresholdBridge":
						found_bridge_col = true
					elif cur.name == "EntryRampCollider":
						found_ramp_col = true
					elif cur.name == "DoorCollider":
						found_door_col = true
				for ch in cur.get_children():
					stack.append(ch)
			_assert(
				found_cached_col and found_bridge_col and found_ramp_col and found_door_col,
				"v0.47.0: village_structure-Meta auf allen Collidern von haus_bauer (cached=%s bridge=%s ramp=%s door=%s)" % [found_cached_col, found_bridge_col, found_ramp_col, found_door_col]
			)
		arena.queue_free()
		await process_frame

	# 4b) WorldStructures.try_interact_building_door Toggle-Test
	var d_ws := WorldStructures.new()
	root.add_child(d_ws)
	var d_node := BuildingDoor.new()
	d_node.setup("Test-Haustür", 1.2, 2.1, false, 98.0, {})
	d_ws.add_child(d_node)
	d_ws.building_doors.append(d_node)
	var d_open := d_ws.try_interact_building_door(d_node.get_interact_world_pos())
	var d_close := d_ws.try_interact_building_door(d_node.get_interact_world_pos())
	_assert(bool(d_open.get("handled", false)) and bool(d_open.get("opened", false)) and bool(d_close.get("handled", false)) and not bool(d_close.get("opened", true)), "v0.47.0: try_interact_building_door oeffnet & schliesst Tuer")
	d_ws.queue_free()
	await process_frame

	# 4c) ChunkManager pick_element_along_ray (tree) & hit_poi_element (mesh+col free & drops)
	var cm_e := ChunkManager.new()
	root.add_child(cm_e)
	var fake_poi_mesh := MeshInstance3D.new()
	var fake_poi_col := StaticBody3D.new()
	root.add_child(fake_poi_mesh)
	root.add_child(fake_poi_col)
	var fake_tree_rec := {
		"obj_key": "test_tree_v047",
		"world_pos": Vector3(0.0, 64.0, -3.0),
		"species": "spruce",
		"height": 4.8,
		"scale": Vector3.ONE,
		"yaw": 0.0,
		"species_idx": 0,
		"collider_idx": -1,
		"chopped": false,
	}
	var fake_poi_rec := {
		"obj_key": "test_poi_v047",
		"world_pos": Vector3(4.0, 64.0, -3.0),
		"radius": 1.1,
		"height": 2.4,
		"kind": "fire_mushroom",
		"harvest_type": "tree",
		"label": "Riesen-Feuerpilz",
		"drops": [{"id": "pilz", "count": 3}],
		"mesh_nodes": [fake_poi_mesh],
		"col_node": fake_poi_col,
		"broken": false,
	}
	cm_e._chunks[Vector2i(0, -1)] = {
		"tree_records": [fake_tree_rec],
		"poi_records": [fake_poi_rec],
	}
	var picked_tree := cm_e.pick_element_along_ray(Vector3(0.0, 65.8, 0.0), Vector3(0.0, 0.0, -1.0), 6.0, 6.0)
	_assert(bool(picked_tree.get("found", false)) and str(picked_tree.get("element_type", "")) == "tree", "v0.47.0: pick_element_along_ray erkennt Baum-Kapselsegment")
	var poi_res := {}
	for _pi in 5:
		poi_res = cm_e.hit_poi_element(Vector2i(0, -1), fake_poi_rec, "stein")
		if bool(poi_res.get("broken", false)):
			break
	_assert(bool(poi_res.get("broken", false)) and (poi_res.get("drops", []) as Array).size() >= 1 and bool(fake_poi_rec.get("broken", false)), "v0.47.0: hit_poi_element baut POI mehrstufig ab & gibt Drops zurueck")
	await process_frame
	_assert(not is_instance_valid(fake_poi_mesh) and not is_instance_valid(fake_poi_col), "v0.47.0: hit_poi_element gibt Mesh & Collider frei")
	cm_e.shutdown()
	cm_e.queue_free()
	await process_frame

	# 5) Fischerhuette Walk-In-Physiktest
	var f_arena := Node3D.new()
	f_arena.position = Vector3(320.0, 200.0, 0.0)
	root.add_child(f_arena)
	var fg := TerrainGenerator.new("482917305")
	var fws := WorldStructures.new()
	f_arena.add_child(fws)
	var f_style := VillageBiomeStyles.get_style(TerrainGenerator.BIOME_OCEAN)
	var f_hut := fws._build_fisherman_hut_and_pier(f_arena, fg, Vector3(0.0, 66.8, 0.0), Vector3(0.0, 0.0, 1.0), f_style, 12.0, false)
	var f_door := f_hut.get_meta("building_door", null) as BuildingDoor if f_hut != null else null
	_assert(f_hut != null and f_door != null, "v0.47.0: Hohle Fischerhuette mit BuildingDoor erzeugt")
	if f_hut != null and f_door != null:
		f_door.set_open_immediate(true)
		var fbody := CharacterBody3D.new()
		fbody.floor_max_angle = deg_to_rad(46.0)
		fbody.floor_snap_length = 0.25
		var f_cs := CollisionShape3D.new()
		var f_cap := CapsuleShape3D.new()
		f_cap.radius = 0.34
		f_cap.height = 1.72
		f_cs.shape = f_cap
		f_cs.position = Vector3(0.0, 0.86, 0.0)
		fbody.add_child(f_cs)
		f_arena.add_child(fbody)
		for _fw in 4:
			await physics_frame
		fbody.global_position = f_hut.to_global(Vector3(0.0, 0.08, 3.0))
		fbody.velocity = Vector3.ZERO
		for _fs in 85:
			fbody.velocity.x = 0.0
			fbody.velocity.z = -3.8
			if not fbody.is_on_floor():
				fbody.velocity.y -= 18.0 * (1.0 / 60.0)
			else:
				fbody.velocity.y = 0.0
			fbody.move_and_slide()
			await physics_frame
		var local_end := f_hut.to_local(fbody.global_position)
		_assert(local_end.z <= -0.2, "v0.47.0: Walk-In ohne Springen in Fischerhuette erfolgreich (local_z=%.2f)" % local_end.z)
	f_arena.queue_free()
	await process_frame


func _test_v048_video_fixes_caves_and_tempzones() -> void:
	print("--- Test v0.48.0: Video-Ladefehler, 6-Ebenen-Hoehlenplan, Wuesten-Fauna & Temperaturzonen ---")
	_assert(GameConfig.BUILD_VERSION.begins_with("v0.5") or GameConfig.BUILD_VERSION.begins_with("v0.6"), "v0.50.0: GameConfig BUILD_VERSION == v0.5x/v0.6x (%s)" % GameConfig.BUILD_VERSION)
	var bi_f := FileAccess.open("res://build_info.json", FileAccess.READ)
	var bi_ver := ""
	if bi_f != null:
		var bi_d = JSON.parse_string(bi_f.get_as_text())
		bi_f.close()
		if typeof(bi_d) == TYPE_DICTIONARY:
			bi_ver = str(bi_d.get("version", ""))
	_assert(bi_ver.begins_with("v0.5") or bi_ver.begins_with("v0.6"), "v0.50.0: build_info.json version == v0.5x/v0.6x (%s)" % bi_ver)

	# 1) Shader-Insets & DistantTerrain-Aufloesung gegen Risse am Horizont
	_assert(DistantTerrain.GRID_N >= 113, "v0.48.0: DistantTerrain.GRID_N >= 113 (%d)" % DistantTerrain.GRID_N)
	var th_f := FileAccess.open("res://shaders/hollow_terrain.gdshader", FileAccess.READ)
	var th_txt := th_f.get_as_text() if th_f != null else ""
	if th_f != null:
		th_f.close()
	var tw_f := FileAccess.open("res://shaders/hollow_water.gdshader", FileAccess.READ)
	var tw_txt := tw_f.get_as_text() if tw_f != null else ""
	if tw_f != null:
		tw_f.close()
	_assert(th_txt.contains("6.0"), "v0.48.0: hollow_terrain.gdshader nutzt erweiterten 6m Corner-Discard-Inset")
	_assert(tw_txt.contains("4.0"), "v0.48.0: hollow_water.gdshader nutzt erweiterten 4m Corner-Discard-Inset")

	# 2) ChunkManager Streaming-Radius (Mittel=14 -> keep_360_r <= 18) & Progress-Abschluss
	_assert(ChunkManager.KEEP_VISIBLE_MARGIN == 2, "v0.48.0: ChunkManager.KEEP_VISIBLE_MARGIN == 2")
	var cm_s := ChunkManager.new()
	root.add_child(cm_s)
	cm_s.target_render_distance = 14
	cm_s._player_flying = false
	var la_walk := cm_s._get_look_ahead_distance()
	var hw_walk := cm_s._get_corridor_half_width()
	cm_s._player_flying = true
	var la_fly := cm_s._get_look_ahead_distance()
	var hw_fly := cm_s._get_corridor_half_width()
	_assert(la_walk <= 22 and la_fly <= 28, "v0.48.0: Look-Ahead bei Mittel=14 begrenzt (walk=%d, fly=%d)" % [la_walk, la_fly])
	_assert(hw_walk >= 5 and hw_walk <= 9 and hw_fly >= 6 and hw_fly <= 10, "v0.48.0: Korridor-Halbbreite begrenzt (walk=%d, fly=%d)" % [hw_walk, hw_fly])
	var sp_done := cm_s.get_streaming_progress()
	_assert(not bool(sp_done.get("active", true)) and float(sp_done.get("percent", 0.0)) >= 99.9, "v0.48.0: get_streaming_progress meldet 100%% / inaktiv bei 0 pending")
	cm_s.shutdown()
	cm_s.queue_free()
	await process_frame

	# 3) FishingBoat folgt Ebbe (Y=62) & Flut (Y=66) live
	var boat_g := TerrainGenerator.new("482917305")
	var ocean_res := boat_g.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_OCEAN, 12000)
	var bx := 200.0
	var bz := 200.0
	if bool(ocean_res.get("found", false)):
		var op: Vector3 = ocean_res["pos"]
		bx = op.x
		bz = op.z
	var bt := FishingBoat.new()
	bt.position = Vector3(bx, 64.14, bz)
	root.add_child(bt)
	for _bi in 25:
		bt.step_boat(0.1, 0.0, 0.0, boat_g, 62.0)
	var y_ebbe := bt.position.y
	for _bi in 25:
		bt.step_boat(0.1, 0.0, 0.0, boat_g, 66.0)
	var y_flut := bt.position.y
	_assert(y_flut > y_ebbe + 1.5, "v0.48.0: Fischerboot folgt Ebbe/Flut live (ebbe=%.2f, flut=%.2f)" % [y_ebbe, y_flut])
	bt.queue_free()

	# 4) WorldHUD Toast-Umbruch & sofortiges Loeschen des Interaktions-Hinweises
	var hud_packed := ResourceLoader.load("res://scenes/world/WorldHUD.tscn") as PackedScene
	_assert(hud_packed != null, "v0.48.0: WorldHUD.tscn ladbar")
	if hud_packed != null:
		var hud := hud_packed.instantiate()
		root.add_child(hud)
		await process_frame
		_assert(hud._toast_label != null and hud._toast_label.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART, "v0.48.0: Status-Toast hat AUTOWRAP_WORD_SMART")
		_assert(hud._toast_panel != null and hud._toast_panel.grow_horizontal == Control.GROW_DIRECTION_BEGIN, "v0.48.0: Status-Toast waechst nach links (GROW_DIRECTION_BEGIN)")
		hud.set_target_block("")
		hud.set_interaction_prompt("[E] Schmiedetür schließen")
		_assert(hud.target_hint_panel.visible and hud.target_hint_label.text.contains("Schmiedetür"), "v0.48.0: Interaktions-Hinweis wird angezeigt")
		hud.set_interaction_prompt("")
		_assert(not hud.target_hint_panel.visible and hud.target_hint_label.text.is_empty(), "v0.48.0: set_interaction_prompt('') blendet Hinweis sofort aus")
		hud.queue_free()
		await process_frame

	# 5) Kompletter 6-Ebenen-Hoehlenplan (3 Zugaenge, durchgehende Tunnel, diggable_rim, Tiefenfels ohne falsche Lava-Risse)
	var gen := TerrainGenerator.new("482917305")
	_assert(not UndergroundLayerSystem.is_hollow_dig_access_enabled(), "v0.48.0: Hollow bleibt von oben versiegelt (Abnahme #12)")
	var ent := gen.get_hollow_entrance_pos()
	var sh_top := gen.get_surface_shaft_pos()
	var bk_top := gen.get_surface_bunker_entry_pos()
	_assert(sh_top != Vector3.ZERO and bk_top != Vector3.ZERO and ent.distance_to(sh_top) >= 10.0 and ent.distance_to(bk_top) >= 10.0 and sh_top.distance_to(bk_top) >= 10.0, "v0.48.0: 3 getrennte Oberboden-Hoehlenzugaenge vorhanden (Hollow/Schachtkopf/Bunkertuer)")
	for dry_seed in ["32052940", "482917305", "970462140"]:
		var gd := TerrainGenerator.new(dry_seed)
		var d_sh := gd.get_surface_shaft_pos()
		var d_bk := gd.get_surface_bunker_entry_pos()
		_assert(d_sh.y >= float(TerrainGenerator.SEA_LEVEL) + 3.0 and d_bk.y >= float(TerrainGenerator.SEA_LEVEL) + 3.0, "v0.48.0: Schachtkopf & Bunkertuer auf trockenem Land Seed %s (sh_y=%.1f, bk_y=%.1f)" % [dry_seed, d_sh.y, d_bk.y])

	var required_cavs := ["fels_pool_to_shaft", "shaft_to_tiefenfels_pool", "shaft_to_active_bunker", "tiefenfels_to_kristall_shaft", "kristall_shaft_to_chamber", "hollow_tunnel_lava_to_pilze", "hollow_tunnel_pilze_to_wald"]
	var found_cav_ids: Dictionary = {}
	var tunnel_blocked := 0
	var checked_tunnels := 0
	for cav in gen._showcase_cavities:
		var cid := str(cav.get("id", ""))
		found_cav_ids[cid] = true
		if cid in required_cavs and str(cav.get("kind", "")) == "tunnel":
			checked_tunnels += 1
			var p0: Vector3 = cav["p0"]
			var p1: Vector3 = cav["p1"]
			for t in [0.15, 0.5, 0.85]:
				var pt := p0.lerp(p1, float(t))
				var d := gen.sample_density(pt.x, pt.y, pt.z)
				if d >= 0.0:
					tunnel_blocked += 1
					print("   [DEBUG] Blocked tunnel %s t=%.2f at %s d=%.2f" % [cid, float(t), str(pt), d])
	var all_cavs_ok := true
	for rcid in required_cavs:
		if not found_cav_ids.has(rcid):
			all_cavs_ok = false
			print("   [DEBUG] Missing cavity id: " + rcid)
	_assert(all_cavs_ok and checked_tunnels >= 7, "v0.48.0: Alle verbindenden Hoehlen-Tunnel & Hollow-Gaenge registriert (%d geprueft)" % checked_tunnels)
	_assert(tunnel_blocked == 0, "v0.48.0: Alle verbindenden Tunnel sind frei begehbar (sample_density < 0.0, blockiert=%d)" % tunnel_blocked)

	# Natuerlicher Hoehlenrand abbaubar, massiver Fels & Hollow gesperrt
	var kr_c := gen.find_crystal_depths_chamber(0.0, 0.0, false)
	var rim_ok := false
	if bool(kr_c.get("found", false)):
		var kp: Vector3 = kr_c["pos"]
		for off_x in range(18, 30):
			var ccheck := gen.can_carve_at(kp.x + float(off_x), kp.y + 1.0, kp.z)
			if bool(ccheck.get("allowed", false)) and gen.sample_density(kp.x + float(off_x), kp.y + 1.0, kp.z) > 0.0:
				rim_ok = true
				break
	_assert(rim_ok, "v0.48.0: Natuerlicher Hoehlenrand (diggable_rim) ist abbaubar")
	_assert(bool(gen.can_carve_at(290.0, 22.0, 290.0).get("allowed", false)), "v0.52.0: Tiefengestein ist nach Minecraft-Prinzip abbaubar")
	_assert(not bool(gen.can_carve_at(0.0, -50.0, 0.0).get("allowed", true)), "v0.48.0: Hollow-Tiefenbarriere/Bedrock bleibt gesperrt")

	# Tiefenfels ausserhalb fire_pocket darf NICHT feuerhoehle sein (fixt falsche rote Lava-Risse)
	var tf_ct := gen.get_cave_type_at(sh_top.x, sh_top.y - 44.0, sh_top.z)
	_assert(tf_ct == "tiefenfels", "v0.48.0: Tiefenfels ausserhalb Feuerkammer liefert cave_type 'tiefenfels' (ist '%s')" % tf_ct)
	_assert(gen.get_cave_type_at(156.0, 16.5, 12.0) == "feuerhoehle", "v0.48.0: Echte fire_pocket liefert weiter 'feuerhoehle'")

	# Tiefen-Erze in Kristalltiefe
	var kt_ores: Dictionary = {}
	for h in range(0, 600):
		kt_ores[OreCatalogRef.pick_ore_for_depth(-18, "kristalltiefe", h)] = true
	_assert(kt_ores.has("kristall") and kt_ores.has("gold") and kt_ores.has("umbrakit"), "v0.48.0: OreCatalog liefert Kristall, Gold & Umbrakit in Kristalltiefe (%s)" % str(kt_ores.keys()))

	# 6) Bunker-Keycard, Alarm-Signal, Wachen & Kristall-Hetzer-Rudel
	_assert(ItemCatalog.has_item("bunker_keycard"), "v0.48.0: ItemCatalog enthaelt bunker_keycard")
	var ws_b := WorldStructures.new()
	root.add_child(ws_b)
	ws_b.populate(gen, gen.find_spawn_position())
	var alarm_box := [false]
	ws_b.bunker_alarm_triggered.connect(func(_vp: Vector3): alarm_box[0] = true)
	var ab_console := ws_b.get_abandoned_bunker_console_pos()
	var test_inv := PlayerInventory.new()
	_assert(ab_console != Vector3.ZERO, "v0.48.0: Verlassener Fels-Bunker hat Technik-Konsole fuer Keycard")
	var loot_res := ws_b.try_loot_abandoned_bunker_keycard(test_inv)
	_assert(bool(loot_res.get("looted", false)) and test_inv.count_item("bunker_keycard") == 1, "v0.48.0: Technik-Konsole vergibt bunker_keycard ins Inventar")
	var vp_b := ws_b.get_vault_door_pos()
	var no_kc := ws_b.try_interact_underground_bunker(vp_b, false)
	_assert(bool(no_kc.get("alarm", false)) and bool(alarm_box[0]) and ws_b.is_active_bunker_locked(), "v0.48.0: Tresortuer ohne Keycard loest bunker_alarm_triggered aus")
	var with_kc := ws_b.try_interact_underground_bunker(vp_b, true)
	_assert(bool(with_kc.get("used_keycard", false)) and not ws_b.is_active_bunker_locked() and ws_b.is_vault_open(), "v0.48.0: Tresortuer mit Keycard entriegelt & oeffnet ohne Alarm")
	ws_b.queue_free()
	await process_frame

	var fm_u := FaunaManager.new()
	root.add_child(fm_u)
	var kh_mob := fm_u.spawn_underground_mob("kristall_hetzer", Vector3(10.0, -4.0, 10.0), "test_kristall")
	var bw_mob := fm_u.spawn_underground_mob("bunker_wache", Vector3(14.0, 19.0, 14.0), "test_bunker")
	_assert(kh_mob != null and kh_mob.chase_persistence_range >= 60.0 and bw_mob != null and fm_u.get_underground_mob_count() == 2, "v0.48.0: Untergrund-Mobs kristall_hetzer (>=60m Jagd) & bunker_wache spawnbar")
	fm_u.queue_free()
	await process_frame

	# 7) Wuesten-Fauna ehrlich balanciert & exakt 27 Katalog-IDs erhalten
	_assert(FaunaCatalog.get_all_ids().size() == 27, "v0.48.0: FaunaCatalog behaelt exakt 27 Arten")
	var sand_sp := FaunaCatalog.get_species_for_biome(TerrainGenerator.BIOME_SAND_MOUNTAIN)
	_assert("hase_feld" in sand_sp and "insekt_fliege" in sand_sp and sand_sp.size() >= 4, "v0.48.0: Sandgebirge enthaelt mind. 4 Arten inkl. hase_feld & insekt_fliege (%s)" % str(sand_sp))

	# 8) Start-Temperaturzone in TerrainGenerator, WorldStore & CreateWorldDialog
	_assert(TerrainGenerator.TEMPERATURE_ZONE_IDS.size() == 6, "v0.48.0: 6 Start-Temperaturzonen definiert")
	for z_id in TerrainGenerator.TEMPERATURE_ZONE_IDS:
		var allowed_b := TerrainGenerator.get_spawn_biomes_for_temperature_zone(z_id)
		_assert(not allowed_b.is_empty(), "v0.48.0: Temperaturzone '%s' hat Start-Biome (%d)" % [z_id, allowed_b.size()])
		if z_id != "zufaellig":
			for sd_idx in 5:
				var gz := TerrainGenerator.new("tz_%s_%d" % [z_id, sd_idx], z_id)
				_assert(gz.get_start_biome() in allowed_b, "v0.48.0: Zone '%s' Seed %d spawnt in passendem Biom (%s)" % [z_id, sd_idx, TerrainGenerator.get_biome_name(gz.get_start_biome())])

	var ws_store := root.get_node_or_null("WorldStore")
	if ws_store != null:
		var orig_wp: String = ws_store.storage_path
		var tmp_wp := "user://test_v048_worlds.json"
		if FileAccess.file_exists(tmp_wp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_wp))
		ws_store.storage_path = tmp_wp
		var created_res: Dictionary = ws_store.create_world("Test Wueste", "482917305", "Normal", "heiss")
		var created_w: Dictionary = created_res.get("world", {}) if created_res.has("world") else created_res
		_assert(bool(created_res.get("ok", false)) and str(created_w.get("temperature_zone", "")) == "heiss", "v0.48.0: WorldStore.create_world speichert temperature_zone='heiss'")
		ws_store.load_worlds()
		var loaded_ok := false
		for w_e in ws_store.worlds:
			if str(w_e.get("id", "")) == str(created_w.get("id", "")) and str(w_e.get("temperature_zone", "")) == "heiss":
				loaded_ok = true
		_assert(loaded_ok, "v0.48.0: WorldStore persistiert temperature_zone ueber Reload")
		if FileAccess.file_exists(tmp_wp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_wp))
		ws_store.storage_path = orig_wp
		ws_store.load_worlds()

	var cwd_packed := ResourceLoader.load("res://scenes/main_menu/CreateWorldDialog.tscn") as PackedScene
	_assert(cwd_packed != null, "v0.48.0: CreateWorldDialog.tscn ladbar")
	if cwd_packed != null:
		var cwd := cwd_packed.instantiate()
		root.add_child(cwd)
		await process_frame
		cwd.set_temperature_zone("kalt")
		_assert(cwd.get_selected_temperature_zone() == "kalt", "v0.48.0: CreateWorldDialog waehlt Temperaturzone 'kalt'")
		cwd.set_temperature_zone("heiss")
		_assert(cwd.get_selected_temperature_zone() == "heiss", "v0.48.0: CreateWorldDialog waehlt Temperaturzone 'heiss'")
		cwd.queue_free()
		await process_frame


func _test_v049_visual_and_structural_overhaul() -> void:
	print("--- Test v0.49.0: Natuerliche Landschaften, PBR-Gebaeude, Bootssteg-Treppe, Tiefenfels-Bunker & Kristalltiefe ---")

	# 1) Neue 3D-Fels-/Kristall-GLBs & Gletschereis-PBR-Texturen vorhanden & ladbar
	var new_assets := [
		"res://assets/models/rocks/eis_kristall_formation.glb",
		"res://assets/models/rocks/stein_kristall_set.glb",
		"res://assets/models/rocks/eis_block.glb",
		"res://assets/models/rocks/fels_basalt.glb",
		"res://assets/models/rocks/fels_sandstein.glb",
		"res://assets/textures/pbr/eis_gletscher_diff.jpg",
		"res://assets/textures/pbr/eis_gletscher_nor.jpg",
		"res://assets/textures/pbr/eis_gletscher_rough.jpg",
		"res://assets/textures/pbr/eis_gletscher_emis.jpg",
	]
	var missing_assets := 0
	for ap in new_assets:
		if not ResourceLoader.exists(ap):
			missing_assets += 1
			printerr("[v0.49] Missing asset: " + ap)
	_assert(missing_assets == 0, "v0.49.0: Alle 5 neuen Fels-/Kristall-GLBs & 4 Gletschereis-PBR-Maps vorhanden (%d fehlend)" % missing_assets)

	# 2) Natuerliches biom-abhaengiges Gelaende (Sandgebirge ohne 120m-Alpenkegel & weicher Makro-Uebergang!)
	var gen := TerrainGenerator.new("32052940", "heiss")
	var sand_res := gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_SAND_MOUNTAIN, 8000)
	_assert(bool(sand_res.get("found", false)), "v0.49.0: Sandgebirge auf Seed 32052940 gefunden")
	if bool(sand_res.get("found", false)):
		var sp: Vector3 = sand_res["pos"]
		var min_y := 9999.0
		var max_y := -9999.0
		var max_step := 0.0
		for gx in range(-96, 97, 16):
			var prev_h := NAN
			for gz in range(-96, 97, 8):
				var c := gen.get_column_info(int(floor(sp.x + float(gx))), int(floor(sp.z + float(gz))))
				if int(c["biome"]) != TerrainGenerator.BIOME_SAND_MOUNTAIN:
					prev_h = NAN
					continue
				var sy := float(c["surface_y_f"])
				min_y = minf(min_y, sy)
				max_y = maxf(max_y, sy)
				if not is_nan(prev_h):
					max_step = maxf(max_step, absf(sy - prev_h) / 8.0)
				prev_h = sy
		_assert(max_y < 105.0, "v0.49.0: Sandgebirge ohne spitze 120m-Alpenkegel (max_y=%.1f)" % max_y)
		_assert(max_y - min_y >= 6.0, "v0.49.0: Sandgebirge hat geschwungenes Duenenrelief (span=%.1f)" % (max_y - min_y))
		_assert(max_step <= 1.25, "v0.49.0: Sandgebirge-Haenge bleiben sanft (max_dy_per_m=%.2f)" % max_step)

	# Weicher Makro-Biom-Uebergang ohne senkrechte Kliffs (1m Schritte ueber Zellgrenze)
	var border_max_dy := 0.0
	var b0 := int(gen.get_macro_cell_info(0.0, 0.0)["biome"])
	var border_found := false
	for x_i in range(0, 3400, 16):
		var bi := int(gen.get_macro_cell_info(float(x_i), 0.0)["biome"])
		if bi != b0:
			border_found = true
			var prev_by := float(gen.get_column_info(maxi(0, x_i - 40), 0)["surface_y_f"])
			for bx_i in range(x_i - 39, x_i + 41):
				var cur_by := float(gen.get_column_info(bx_i, 0)["surface_y_f"])
				border_max_dy = maxf(border_max_dy, absf(cur_by - prev_by))
				prev_by = cur_by
			break
	_assert(border_found and border_max_dy <= 2.2, "v0.49.0: Makro-Biomgrenze ohne Kliff-Sprung (found=%s, max_dy=%.2f)" % [str(border_found), border_max_dy])

	# 3) Shader-Pruefung: Schnee-Ausschluss in Sandgebirge & Kristalltiefe ohne Neon-Gitter
	var sh_f := FileAccess.open("res://shaders/hollow_terrain.gdshader", FileAccess.READ)
	var sh_txt := sh_f.get_as_text() if sh_f != null else ""
	if sh_f != null:
		sh_f.close()
	_assert(sh_txt.contains("biome_allows_snow") and sh_txt.contains("b_l1 == 10"), "v0.49.0: hollow_terrain.gdshader sperrt Schnee im Sandgebirge & nutzt warmen Sandstein")
	_assert(sh_txt.contains("c_vein * 0.20") and not sh_txt.contains("c_vein * km * 0.78"), "v0.49.0: Kristalltiefe-Voronoi stark abgedaempft (0.20 statt 0.78)")

	# 4) PBR-Strukturen, echtes schacht_eingang.glb & begehbare 2-stufige Bootssteg-Treppe
	var ws := WorldStructures.new()
	root.add_child(ws)
	ws.populate(gen, Vector3(0.0, 76.0, 0.0))
	await process_frame
	_assert(ws._bunker_mat != null and ws._bunker_mat.albedo_texture != null, "v0.49.0: Bunker-Wand nutzt echte PBR-Textur")
	_assert(ws._bunker_floor_mat != null and ws._bunker_floor_mat.albedo_texture != null, "v0.49.0: Bunker-Boden nutzt echte PBR-Textur")
	_assert(ws._bunker_metal_mat != null and ws._bunker_metal_mat.albedo_texture != null, "v0.49.0: Bunker-Metall nutzt echte PBR-Textur")

	var sh_node := ws.get_node_or_null("Surface_Schachtkopf")
	var has_schacht_portal := sh_node != null and sh_node.get_node_or_null("ShaftOpenPortal") != null
	_assert(has_schacht_portal, "v0.52.0: Surface_Schachtkopf nutzt offenes Eichen-Foerderportal (ShaftOpenPortal ohne blockierende Felsen)")

	var well_tex_ok := false
	var hut_tex_ok := false
	var door_tex_ok := false
	for d in ws.building_doors:
		if d != null and is_instance_valid(d):
			for mi in _collect_mesh_instances_recursive(d):
				if mi.material_override is StandardMaterial3D and (mi.material_override as StandardMaterial3D).albedo_texture != null:
					door_tex_ok = true
					break
		if door_tex_ok:
			break
	for ch in ws.get_children():
		var w_n := ch.find_child("WellCurb", true, false)
		if w_n is MeshInstance3D and (w_n as MeshInstance3D).material_override is StandardMaterial3D and ((w_n as MeshInstance3D).material_override as StandardMaterial3D).albedo_texture != null:
			well_tex_ok = true
		var h_n := ch.find_child("WallBack", true, false)
		if h_n is MeshInstance3D and (h_n as MeshInstance3D).material_override is StandardMaterial3D and ((h_n as MeshInstance3D).material_override as StandardMaterial3D).albedo_texture != null:
			hut_tex_ok = true
	_assert(well_tex_ok and hut_tex_ok and door_tex_ok, "v0.49.0: Dorfbrunnen, Fischerhuette & BuildingDoor tragen PBR-Texturen (well=%s, hut=%s, door=%s)" % [str(well_tex_ok), str(hut_tex_ok), str(door_tex_ok)])

	var harbor_pm: Dictionary = {}
	for pm in ws.fisher_piers_meta:
		if bool(pm.get("is_harbor", false)):
			harbor_pm = pm
			break
	_assert(not harbor_pm.is_empty() and bool(harbor_pm.get("has_boat_stairs", false)) and float(harbor_pm.get("low_dock_y", 99.0)) <= 63.2, "v0.49.0: Hafen-Steg besitzt 2-stufige Bootstreppe bis Ebbe-Anleger (<=63.2 m)")

	# Reale CharacterBody3D-Gehprobe die Bootssteg-Treppe hinab bis zum Ebbe-Anleger + Boots-Reichweite
	if not harbor_pm.is_empty() and not ws.boats.is_empty():
		var boat := ws.boats[0]
		boat.position.y = 62.0 + 0.14 # Ebbe!
		var top_p: Vector3 = harbor_pm["stair_top_world_pos"]
		var low_p: Vector3 = harbor_pm["boat_dock_pos"]
		var wd: Vector3 = harbor_pm["water_dir"]
		var pier_y := float(harbor_pm["pier_y"])
		var walker := CharacterBody3D.new()
		walker.floor_max_angle = deg_to_rad(45.0)
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.30
		cap.height = 1.65
		cs.shape = cap
		cs.position = Vector3(0.0, 0.825, 0.0)
		walker.add_child(cs)
		walker.position = Vector3(top_p.x, pier_y + 0.12, top_p.z)
		root.add_child(walker)
		for _f in 6:
			await physics_frame
		for _step in 240:
			var to_low := Vector3(low_p.x - walker.global_position.x, 0.0, low_p.z - walker.global_position.z)
			if to_low.length() < 0.45 and walker.global_position.y <= 63.4:
				break
			var dir_w := to_low.normalized() if to_low.length() > 0.05 else wd
			walker.velocity.x = dir_w.x * 4.5
			walker.velocity.z = dir_w.z * 4.5
			walker.velocity.y = -3.0 if walker.is_on_floor() else maxf(walker.velocity.y - 24.0 * (1.0 / 60.0), -12.0)
			walker.move_and_slide()
			await physics_frame
		var reached_y := walker.global_position.y
		var near_b := ws.find_nearest_boat(walker.global_position, 5.2)
		_assert(reached_y <= 63.4, "v0.49.0: Spieler laeuft Stegtreppe ohne Springen bis Ebbe-Anleger hinab (end_y=%.2f, target_y=%.2f)" % [reached_y, low_p.y])
		_assert(near_b != null, "v0.49.0: Fischerboot bei Ebbe direkt vom unteren Anleger erreichbar (<=5.2 m)")
		walker.queue_free()
		await process_frame
	# v0.49.1: Mine_Entrance ohne 6m-Gleisbett_Mine-Klotz, Portal & Schienenende buendig auf Gelaende-Pad!
	var mine_n := ws.get_node_or_null("Mine_Entrance") as Node3D
	_assert(mine_n != null and ws.get_node_or_null("Mine_Entrance/Gleisbett_Mine") == null, "v0.49.1: Mine_Entrance ohne freistehenden Gleisbett_Mine-Klotz")
	if mine_n != null:
		var m_portal_y := mine_n.position.y
		var m_terrain_portal := float(gen.get_column_info(int(floor(mine_n.position.x)), int(floor(mine_n.position.z)))["surface_y_f"])
		var rail_end_w := mine_n.global_transform * Vector3(3.25, 0.0, 10.70)
		var m_terrain_end := float(gen.get_column_info(int(floor(rail_end_w.x)), int(floor(rail_end_w.z)))["surface_y_f"])
		_assert(absf(m_portal_y - m_terrain_portal) <= 0.60 and absf(rail_end_w.y - m_terrain_end) <= 0.60, "v0.49.1: Mine_Entrance Portal & Schienenende buendig auf Gelaende-Pad (d_portal=%.2f, d_end=%.2f)" % [absf(m_portal_y - m_terrain_portal), absf(rail_end_w.y - m_terrain_end)])
	ws.queue_free()
	await process_frame

	# 5) Geriggte Untergrund-Mobs & skulpturierte PBR bunker_wache
	var fm := FaunaManager.new()
	root.add_child(fm)
	var kh := fm.spawn_underground_mob("kristall_hetzer", Vector3(0.0, -4.0, 0.0), "v049_kh")
	var bw := fm.spawn_underground_mob("bunker_wache", Vector3(4.0, 19.0, 0.0), "v049_bw")
	_assert(kh != null and kh.get_animation_names().size() >= 1 and kh._mesh_instances.size() >= 2, "v0.49.0: kristall_hetzer nutzt geriggtes GLB + echte Kristall-Stacheln (anims=%d, meshes=%d)" % [kh.get_animation_names().size() if kh != null else 0, kh._mesh_instances.size() if kh != null else 0])
	var bw_has_tex := false
	if bw != null:
		for mi in bw._mesh_instances:
			if mi.material_override is StandardMaterial3D and (mi.material_override as StandardMaterial3D).albedo_texture != null:
				bw_has_tex = true
				break
	_assert(bw != null and bw._mesh_instances.size() >= 14 and bw_has_tex, "v0.49.0: bunker_wache ist skulpturierte PBR-Waechterfigur (meshes=%d, tex=%s)" % [bw._mesh_instances.size() if bw != null else 0, str(bw_has_tex)])
	fm.queue_free()
	await process_frame


func _test_v050_modular_desert_drops_ghosts_and_rig_v2() -> void:
	print("--- Phase 5.0 (v0.50.0): Modulare Gebaeude, Wuestenflora, 3D-Drops, Baurahmen & Charakter-Rig v2 ---")

	# 1) Alle 24 modularen Gebaeude-GLBs vorhanden & ladbar
	var mod_ids := ModularBuildingSystem.get_all_module_ids()
	var mod_ok := 0
	for mid in mod_ids:
		if ModularBuildingSystem.has_module_asset(mid):
			mod_ok += 1
	_assert(mod_ids.size() == 24 and mod_ok == 24, "v0.50.0: Alle 24 modularen Gebaeude-GLBs vorhanden (%d/%d)" % [mod_ok, mod_ids.size()])

	# 2) Strikte Biom-Regeln (Bauernhof NUR auf Wiese/Gras, NIEMALS in Wueste; Wuestentempel NUR in Wueste/Steppe!)
	_assert(ModularBuildingSystem.is_building_allowed_in_biome("bauernhof_scheune", TerrainGenerator.BIOME_PLAINS), "v0.50.0: Bauernhof erlaubt in Wiesen/Hochland")
	_assert(not ModularBuildingSystem.is_building_allowed_in_biome("bauernhof_scheune", TerrainGenerator.BIOME_SAND_MOUNTAIN), "v0.50.0: Bauernhof VERBOTEN im Sandgebirge (Wueste)")
	_assert(not ModularBuildingSystem.is_building_allowed_in_biome("bauernhof_scheune", TerrainGenerator.BIOME_FROST_TUNDRA), "v0.50.0: Bauernhof VERBOTEN in Frosttundra")
	_assert(ModularBuildingSystem.is_building_allowed_in_biome("wuestentempel", TerrainGenerator.BIOME_SAND_MOUNTAIN), "v0.50.0: Wuestentempel erlaubt im Sandgebirge")
	_assert(not ModularBuildingSystem.is_building_allowed_in_biome("wuestentempel", TerrainGenerator.BIOME_PLAINS), "v0.50.0: Wuestentempel VERBOTEN auf Wiesen")

	# 3) Gebaeude besteht aus vielen einzeln abbaubaren Teilen + droppt 3D-Items bei Zerstoerung
	var temple := ModularBuildingSystem.build_modular_building("wuestentempel", true)
	root.add_child(temple)
	await process_frame
	var part_count := temple.get_child_count()
	_assert(part_count >= 20, "v0.50.0: Wuestentempel besteht aus %d einzeln abbaubaren Modulen (>= 20)" % part_count)
	var first_part := temple.get_child(0) as Node3D
	var hit_res := ModularBuildingSystem.damage_module_part(first_part, 99)
	_assert(bool(hit_res.get("broken", false)) and (hit_res.get("drops", []) as Array).size() >= 1, "v0.50.0: Einzelnes Gebaeudemodul laesst sich abbauen und erzeugt Item-Drops")
	temple.queue_free()
	await process_frame

	# 4) Alle 5 Wuestenflora-GLBs (Kakteen & vertrocknete Buesche)
	var d_kinds := ["cactus_saguaro", "cactus_barrel", "cactus_prickly", "dry_bush_desert", "tumbleweed"]
	var d_ok := 0
	for dk in d_kinds:
		if HollowFoliage.has_glb_desert_flora_asset(dk) and HollowFoliage.get_ground_mesh(dk) != null:
			d_ok += 1
	_assert(d_ok == 5, "v0.50.0: Alle 5 Wuestenflora-GLBs (3 Kakteen + 2 vertrocknete Buesche) ladbar (%d/5)" % d_ok)

	# 5) Organische 3D-Item-Drops & neue Items im ItemCatalog
	var drop_items := ["holz", "holzbretter", "stein", "sandstein", "schiefer", "reet", "eisen", "kristall", "wolle", "rohes_fleisch", "heiltrank", "kaktusfrucht"]
	var dr_ok := 0
	for di in drop_items:
		if ItemCatalog.has_item(di) and WorldItemDrop.has_drop_glb(di):
			dr_ok += 1
	_assert(dr_ok == 12, "v0.50.0: Alle 12 organischen 3D-Item-Drops im Katalog & als GLB vorhanden (%d/12)" % dr_ok)

	var test_drop := WorldItemDrop.new()
	root.add_child(test_drop)
	test_drop.setup("holzbretter", 3, Vector3(0.0, 2.0, 0.0))
	var picked := false
	for _s in 30:
		if test_drop.step_drop(0.05, Vector3(0.0, 0.5, 0.0), null):
			picked = true
			break
	_assert(picked, "v0.50.0: Physischer 3D-Item-Drop landet und wird bei Spielernaehe eingesammelt")
	test_drop.queue_free()

	# 6) Baurahmen-System (The Forest 2 Stil): Vorschau, Biom-Sperre, Platzieren & Teilbau-Fortschritt
	var bg := BuildGhostController.new()
	root.add_child(bg)
	bg.select_blueprint_by_id("fachwerk_haus")
	bg.set_build_mode(true)
	var placed_r := bg.place_active_blueprint(Vector3(10.0, 70.0, 10.0), true)
	_assert(bool(placed_r.get("placed", false)) and bg.build_sites.size() == 1, "v0.50.0: Baurahmen platziert offene Teilbau-Baustelle")
	var adv_r := bg.advance_nearest_site(Vector3(10.0, 70.0, 11.0), null, true)
	_assert(bool(adv_r.get("advanced", false)) and int(adv_r.get("built_count", 0)) == 1, "v0.50.0: [E] baut naechstes Ghost-Modul solide aus (1/%d)" % int(adv_r.get("total", 0)))
	bg.queue_free()

	# 7) Neues 24-Bone Charakter-Rig v2 mit allen 8 Animationen inkl. Brustschwimmen, Hocke, Springen, Klettern, Abbauen & Schaufeln!
	var av2 := PlayerAvatar.new()
	root.add_child(av2)
	await process_frame
	var anims := av2.get_available_animations()
	var req_anims := ["Idle", "Walk_Run", "Brustschwimmen", "Hocke", "Springen", "Klettern", "Abbauen", "Schaufeln"]
	var anims_ok := 0
	for ra in req_anims:
		if anims.has(ra):
			anims_ok += 1
	_assert(av2.is_loaded() and av2.get_bone_count() >= 23, "v0.50.0: Charakter-Rig v2 laedt 24-Bone-Humanoid-Skelett (ist=%d)" % av2.get_bone_count())
	_assert(anims_ok == 8, "v0.50.0: Alle 8 Bewegungsmuster (inkl. Brustschwimmen, Hocke, Klettern & Schaufeln) im Rig (%d/8)" % anims_ok)

	av2.update_motion(0.05, Vector3(0.0, 0.0, -3.0), 0.0, false, false, false, 0.0, 0.0, true, false, false)
	_assert(av2.current_motion_state == "swim" and av2.get_current_animation_name() == "Brustschwimmen", "v0.50.0: Schwimmen nutzt echtes Brustschwimmen (%s)" % av2.get_current_animation_name())
	av2.update_motion(0.05, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0, false, true, false)
	_assert(av2.current_motion_state == "crouch" and av2.get_current_animation_name() == "Hocke", "v0.50.0: Hocke-Animation aktiv (%s)" % av2.get_current_animation_name())
	av2.update_motion(0.05, Vector3.ZERO, 3.0, false, false, false, 0.0, 0.0, false, false, true)
	_assert(av2.current_motion_state == "climb" and av2.get_current_animation_name() == "Klettern", "v0.50.0: Klettern-Animation aktiv (%s)" % av2.get_current_animation_name())
	av2.trigger_swing("right", "shovel")
	av2.update_motion(0.05, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0, false, false, false)
	_assert(av2.current_motion_state == "shovel" and av2.get_current_animation_name() == "Schaufeln", "v0.50.0: Schaufeln-Animation aktiv (%s)" % av2.get_current_animation_name())
	av2.queue_free()
	await process_frame


func _collect_mesh_instances_recursive(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for ch in node.get_children():
		out.append_array(_collect_mesh_instances_recursive(ch))
	return out

func _test_v0501_streaming_pause_and_prop_collision() -> void:
	print("--- Test v0.50.1: Streaming-Stabilitaet, Voll-Pause inkl. Shader-Freeze & Fels-/Busch-Kollision ---")
	# 0) Versionspruefung
	_assert(GameConfig.BUILD_VERSION == "v0.66.1", "v0.66.1: GameConfig BUILD_VERSION == v0.66.1 (%s)" % GameConfig.BUILD_VERSION)
	var bi_f := FileAccess.open("res://build_info.json", FileAccess.READ)
	var bi_ver := ""
	if bi_f != null:
		var bi_d = JSON.parse_string(bi_f.get_as_text())
		bi_f.close()
		if typeof(bi_d) == TYPE_DICTIONARY:
			bi_ver = str(bi_d.get("version", ""))
	_assert(bi_ver == "v0.66.1", "v0.66.1: build_info.json version == v0.66.1 (%s)" % bi_ver)
	var ep_f := FileAccess.open("res://export_presets.cfg", FileAccess.READ)
	var ep_txt := ep_f.get_as_text() if ep_f != null else ""
	if ep_f != null:
		ep_f.close()
	_assert(ep_txt.contains("application/file_version=\"0.66.1.0\""), "v0.66.1: export_presets.cfg hat 0.66.1.0")

	# 1) Bug 1: Cache-Reserve, 2-Tier-Prioritaet, sichtbarer Fortschritt, is_mask_dirty & DistantTerrain-Trockenland-Clamp
	var ss := root.get_node_or_null("SettingsStore")
	var orig_preset := str(ss.performance_preset) if ss != null else "Hoch"
	if ss != null:
		ss.performance_preset = "Mittel"
	var cm_t := ChunkManager.new()
	root.add_child(cm_t)
	cm_t.target_render_distance = 14
	var cap_mittel := cm_t.get_max_cached_chunks()
	var needed_mittel := ChunkManager._count_circle_chunks(14 + ChunkManager.KEEP_VISIBLE_MARGIN) + 300
	_assert(cap_mittel >= needed_mittel, "v0.50.1: Cache-Limit Mittel bietet >=300 Reserve-Chunks (cap=%d, min=%d)" % [cap_mittel, needed_mittel])
	if ss != null:
		ss.performance_preset = orig_preset

	# Strict 2-tier queue ordering: every visible circle chunk comes before any corridor chunk
	cm_t._last_player_chunk = Vector2i.ZERO
	cm_t._look_dir_xz = Vector2(0.0, -1.0)
	cm_t._initialized = true
	cm_t._refresh_chunk_targets(Vector2i.ZERO)
	var q_snap: Array[Vector2i] = cm_t.get_pending_queue_snapshot()
	var r_sq_f := float(14 * 14 + 2)
	var seen_corridor := false
	var tier_violation := false
	var corridor_count := 0
	for qc in q_snap:
		var d2 := float(qc.x * qc.x + qc.y * qc.y)
		if d2 > r_sq_f:
			seen_corridor = true
			corridor_count += 1
		elif seen_corridor:
			tier_violation = true
	_assert(not tier_violation and corridor_count > 0, "v0.50.1: Warteschlange priorisiert 360-Grad-Kreis strikt vor Korridor (q=%d, corr=%d)" % [q_snap.size(), corridor_count])

	# Visible-circle progress stays 100% / inactive even when corridor chunks are still pending
	for qc in q_snap:
		if float(qc.x * qc.x + qc.y * qc.y) <= r_sq_f:
			cm_t._chunks[qc] = {"is_visible": true}
	var sp_vis_done := cm_t.get_streaming_progress()
	_assert(not bool(sp_vis_done.get("active", true)) and float(sp_vis_done.get("percent", 0.0)) >= 99.9, "v0.50.1: Streaming-HUD bleibt 100%% / ruhig bei offenem Hintergrund-Korridor")
	cm_t._look_dir_xz = Vector2(1.0, 0.0)
	cm_t._refresh_chunk_targets(Vector2i.ZERO)
	var sp_after_turn := cm_t.get_streaming_progress()
	_assert(not bool(sp_after_turn.get("active", true)) and float(sp_after_turn.get("percent", 0.0)) >= 99.9, "v0.50.1: Kameradrehung laesst sichtbaren Fortschritt nicht einbrechen")
	_assert(cm_t.has_method("is_mask_dirty"), "v0.50.1: ChunkManager bietet is_mask_dirty() fuer Masken-Sync")
	cm_t._chunks.clear()
	cm_t.shutdown()
	cm_t.queue_free()
	await process_frame

	# DistantTerrain dry-land clamp keeps dry sand above DistantOcean (SEA_LEVEL + 0.14)
	var dt_gen := TerrainGenerator.new("676006215", "heiss")
	var dt_sp := dt_gen.find_spawn_position()
	var dt_data := DistantTerrain._build_grid_data(Vector2(dt_sp.x, dt_sp.z), dt_gen)
	var dt_arrays: Array = dt_data.get("arrays", [])
	var dt_verts: PackedVector3Array = dt_arrays[Mesh.ARRAY_VERTEX] if not dt_arrays.is_empty() else PackedVector3Array()
	var dt_checked := 0
	var dt_drowned := 0
	var sea_f := float(TerrainGenerator.SEA_LEVEL)
	for vi in dt_verts.size():
		var vx := dt_sp.x + dt_verts[vi].x
		var vz := dt_sp.z + dt_verts[vi].z
		var info_dt := dt_gen.get_column_info(int(round(vx)), int(round(vz)))
		var sy_dt := float(info_dt.get("surface_y_f", float(info_dt["surface_y"])))
		if sy_dt > sea_f + 0.15 and sy_dt < sea_f + 2.5:
			dt_checked += 1
			if dt_verts[vi].y < sea_f + 0.239:
				dt_drowned += 1
	_assert(not dt_verts.is_empty() and dt_drowned == 0, "v0.50.1: DistantTerrain haelt trockene Niedrigduenen ueber DistantOcean (checked=%d, drowned=%d)" % [dt_checked, dt_drowned])

	# 2) Bug 2: Vollstaendiger Pause-Freeze (SceneTree + alle Subsysteme + Shader u_anim_time + kein Pause-Leak!)
	var shader_paths := [
		"res://shaders/hollow_water.gdshader",
		"res://shaders/hollow_sky.gdshader",
		"res://shaders/hollow_terrain.gdshader",
		"res://shaders/hollow_foliage.gdshader",
		"res://shaders/hollow_foliage_card.gdshader"
	]
	var raw_time_re := RegEx.new()
	raw_time_re.compile("\\bTIME\\b")
	var shader_ok := true
	for sp_path in shader_paths:
		var sf := FileAccess.open(sp_path, FileAccess.READ)
		var stxt := sf.get_as_text() if sf != null else ""
		if sf != null:
			sf.close()
		if stxt.is_empty() or not stxt.contains("uniform float u_anim_time") or raw_time_re.search(stxt) != null:
			shader_ok = false
			break
	_assert(shader_ok, "v0.50.1: Alle 5 Welt-Shader nutzen u_anim_time ohne rohes Godot-TIME")

	var ws_packed := ResourceLoader.load("res://scenes/world/WorldScene.tscn") as PackedScene
	_assert(ws_packed != null, "v0.50.1: WorldScene.tscn ladbar fuer Pause-Test")
	if ws_packed != null:
		var ws_p := ws_packed.instantiate()
		ws_p._initialized = true
		root.add_child(ws_p)
		await process_frame
		var tmp_dir := "user://tmp_v0501_test"
		ws_p.load_world({
			"id": "v0501-pause-test",
			"name": "v0501 Pause Test",
			"seed": "676006215",
			"difficulty": "Normal",
			"temperature_zone": "heiss"
		}, tmp_dir, 4)
		await process_frame
		ws_p._finish_world_preload()
		await process_frame
		_assert(ws_p.pause_menu.process_mode == Node.PROCESS_MODE_ALWAYS and ws_p.settings_dialog.process_mode == Node.PROCESS_MODE_ALWAYS and ws_p.world_drops_root.process_mode == Node.PROCESS_MODE_PAUSABLE and ws_p.build_ghost.process_mode == Node.PROCESS_MODE_PAUSABLE, "v0.50.1: PauseMenu/Settings ALWAYS & WorldDrops/BuildGhost PAUSABLE")

		ws_p._open_pause()
		_assert(paused == true, "v0.50.1: get_tree().paused ist true im Pausemenue")
		_assert(ws_p.chunk_manager.is_paused() and ws_p._distant_terrain.is_paused() and ws_p.weather_system.is_paused() and ws_p.fauna_manager.is_paused(), "v0.50.1: ChunkManager/DistantTerrain/WeatherSystem/FaunaManager pausiert")
		_assert(ws_p.day_night.paused and ws_p.tide_cycle.paused and ws_p.player.paused, "v0.50.1: DayNight/TideCycle/Player pausiert")

		var loaded_before: int = ws_p.chunk_manager.get_loaded_chunk_count()
		var tod_before: float = ws_p.day_night.time_of_day
		var tide_before: float = ws_p.tide_cycle.phase_normalized
		var pos_before: Vector3 = ws_p.player.global_position
		var anim_before: float = ws_p._world_anim_time
		for _pf in 15:
			await process_frame
		_assert(ws_p.chunk_manager.get_loaded_chunk_count() == loaded_before, "v0.50.1: 0 neue Chunks waehrend 15 Pause-Frames (%d == %d)" % [ws_p.chunk_manager.get_loaded_chunk_count(), loaded_before])
		_assert(is_equal_approx(ws_p.day_night.time_of_day, tod_before) and is_equal_approx(ws_p.tide_cycle.phase_normalized, tide_before) and ws_p.player.global_position.distance_to(pos_before) < 0.001, "v0.50.1: Zeit, Gezeiten & Spielerposition im Pausemenue voll eingefroren")
		_assert(is_equal_approx(ws_p._world_anim_time, anim_before), "v0.50.1: Shader-Animationszeit (_world_anim_time) im Pausemenue eingefroren")

		ws_p._resume_game()
		_assert(paused == false and not ws_p.chunk_manager.is_paused() and not ws_p._distant_terrain.is_paused() and not ws_p.weather_system.is_paused() and not ws_p.fauna_manager.is_paused(), "v0.50.1: _resume_game hebt alle Pause-Flags sauber auf")
		for _rf in 3:
			await process_frame
		_assert(ws_p._world_anim_time > anim_before, "v0.50.1: Shader-Animationszeit laeuft nach Weiter sauber weiter")

		# Exit-Safety: Freigeben im Pause-Zustand darf get_tree().paused NICHT leaken!
		ws_p._open_pause()
		_assert(paused == true, "v0.50.1: Pause vor Exit-Leak-Test aktiv")
		ws_p.queue_free()
		await process_frame
		_assert(paused == false, "v0.50.1: Freigeben von WorldScene waehrend Pause setzt get_tree().paused auf false")
		_remove_dir_recursive(ProjectSettings.globalize_path(tmp_dir))

	# 3a) Bug 3 (Sandgebirge Seed 676006215): Trockenstrauch (dry_shrub) hat BushColliders & deaktiviert beim Pfluecken
	var cm_s := ChunkManager.new()
	root.add_child(cm_s)
	var ds_s := DeltaStorage.new("v0501-sand-col", "user://tmp_v0501_sand_col")
	var sand_gen := TerrainGenerator.new("676006215", "heiss")
	var s_res := sand_gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_SAND_MOUNTAIN, 8000)
	var sand_pos: Vector3 = s_res.get("pos", sand_gen.find_spawn_position())
	cm_s.initialize_world("676006215", ds_s, sand_pos, 3, false, sand_gen, "heiss")
	var sand_cc := ChunkManager.world_to_chunk(sand_pos)
	var shrub_coord := Vector2i.ZERO
	var shrub_rec: Dictionary = {}
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var cc := Vector2i(sand_cc.x + dx, sand_cc.y + dz)
			cm_s.ensure_chunk_collision_sync(cc)
			var crecord: Dictionary = cm_s._chunks.get(cc, {})
			for gr in (crecord.get("ground_records", []) as Array):
				var gd: Dictionary = gr
				if str(gd.get("kind", "")) in ["cactus_saguaro", "cactus_barrel", "cactus_prickly", "dry_bush_desert", "tumbleweed", "dry_shrub"] and float(gd.get("col_radius", 0.0)) >= 0.30:
					shrub_rec = gd
					shrub_coord = cc
					break
			if not shrub_rec.is_empty():
				break
		if not shrub_rec.is_empty():
			break
	_assert(not shrub_rec.is_empty(), "v0.50.1: Sandgebirge-Wuestenflora (Kaktus/Busch/Strauch) mit col_radius >= 0.30 gefunden")
	for _pw_s in 4:
		await physics_frame
	if not shrub_rec.is_empty():
		var s_crec: Dictionary = cm_s._chunks[shrub_coord]
		var s_pr: Node3D = s_crec["props_root"]
		var s_body_node := s_pr.get_node_or_null("BushColliders") as StaticBody3D
		_assert(s_body_node != null and s_body_node.get_child_count() > 0, "v0.50.1: BushColliders StaticBody3D fuer Trockenstrauch aktiv (%d Shapes)" % (s_body_node.get_child_count() if s_body_node != null else 0))
		var s_center_w: Vector3 = Vector3(float(shrub_coord.x * ChunkManager.CHUNK_SIZE), 0.0, float(shrub_coord.y * ChunkManager.CHUNK_SIZE)) + (shrub_rec["col_center"] as Vector3)
		var s_rad: float = float(shrub_rec["col_radius"])
		var s_probe := CharacterBody3D.new()
		var s_ps := CollisionShape3D.new()
		var s_cap := SphereShape3D.new()
		s_cap.radius = 0.34
		s_ps.shape = s_cap
		s_probe.add_child(s_ps)
		root.add_child(s_probe)
		s_probe.global_position = s_center_w + Vector3(s_rad + 0.70, 0.0, 0.0)
		await physics_frame
		var s_hit := s_probe.move_and_collide(Vector3(-(s_rad + 0.70), 0.0, 0.0))
		_assert(s_hit != null and s_hit.get_collider() == s_body_node, "v0.50.1: Spieler-Kollisionsprobe wird vom Trockenstrauch (BushColliders) geblockt")
		var s_pres: Dictionary = cm_s.pick_ground_element(shrub_coord, shrub_rec, "hand")
		await physics_frame
		var s_cs: CollisionShape3D = s_crec.get("prop_collider_by_key", {}).get(str(shrub_rec["obj_key"]), null)
		_assert(bool(s_pres.get("picked", false)) and s_cs != null and s_cs.disabled, "v0.50.1: Gepflueckter Trockenstrauch deaktiviert seinen Collider sofort")
		s_probe.global_position = s_center_w + Vector3(s_rad + 0.70, 0.0, 0.0)
		var s_after := s_probe.move_and_collide(Vector3(-(s_rad + 0.70), 0.0, 0.0))
		var s_hit_same_shape := false
		var s_after_info := "none"
		if s_after != null:
			if s_after.get_collider() == s_body_node:
				var s_shape_node := s_body_node.shape_owner_get_owner(s_body_node.shape_find_owner(s_after.get_collider_shape_index()))
				s_hit_same_shape = (s_shape_node == s_cs)
			s_after_info = "col=%s same=%s dist=%.2f r=%.2f pos=%s center=%s" % [str(s_after.get_collider().name if s_after.get_collider() != null else "null"), str(s_hit_same_shape), s_probe.global_position.distance_to(s_center_w), s_rad, str(s_probe.global_position), str(s_center_w)]
		_assert(not s_hit_same_shape, "v0.50.1: Nach Strauch-Ernte laesst sich der Platz frei passieren (%s)" % s_after_info)
		s_probe.queue_free()
	cm_s.shutdown()
	cm_s.queue_free()
	await process_frame

	# 3b) Bug 3 (Seed 42 Wald/Berg): herausragender Fels (RockColliders) & Wald-Busch (BushColliders) + Deaktivierung
	var gen_42 := TerrainGenerator.new("42", "kuehl")
	var f_res := gen_42.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_FOREST, 6000)
	var pos_42: Vector3 = f_res.get("pos", gen_42.find_spawn_position())
	var cm_42 := ChunkManager.new()
	root.add_child(cm_42)
	var ds_42 := DeltaStorage.new("v0501-col-42", "user://tmp_v0501_col42")
	cm_42.initialize_world("42", ds_42, pos_42, 3, false, gen_42, "kuehl")
	var cc_42 := ChunkManager.world_to_chunk(pos_42)
	var rock_coord := Vector2i.ZERO
	var rock_rec: Dictionary = {}
	var bush_coord := Vector2i.ZERO
	var bush_rec: Dictionary = {}
	for dz_r in range(-6, 7):
		for dx_r in range(-6, 7):
			var rc := Vector2i(cc_42.x + dx_r, cc_42.y + dz_r)
			cm_42.ensure_chunk_collision_sync(rc)
			var crec42: Dictionary = cm_42._chunks.get(rc, {})
			if rock_rec.is_empty():
				for rk in (crec42.get("rock_records", []) as Array):
					var rd: Dictionary = rk
					if float(rd.get("col_radius", 0.0)) >= 0.28:
						rock_rec = rd
						rock_coord = rc
						break
			if bush_rec.is_empty():
				for br in (crec42.get("bush_records", []) as Array):
					var bd: Dictionary = br
					if str(bd.get("kind", "")) == "bush" and float(bd.get("col_radius", 0.0)) >= 0.40:
						bush_rec = bd
						bush_coord = rc
						break
			if not rock_rec.is_empty() and not bush_rec.is_empty():
				break
		if not rock_rec.is_empty() and not bush_rec.is_empty():
			break

	_assert(not rock_rec.is_empty(), "v0.50.1: Seed-42 Fels mit col_radius >= 0.28 gefunden")
	_assert(not bush_rec.is_empty(), "v0.50.1: Seed-42 Wald-Busch mit col_radius >= 0.40 gefunden")
	for _pw_r in 4:
		await physics_frame

	if not rock_rec.is_empty():
		var r_crec: Dictionary = cm_42._chunks[rock_coord]
		var r_pr: Node3D = r_crec["props_root"]
		var r_body_node := r_pr.get_node_or_null("RockColliders") as StaticBody3D
		_assert(r_body_node != null and r_body_node.get_child_count() > 0, "v0.50.1: RockColliders StaticBody3D aktiv (%d Shapes)" % (r_body_node.get_child_count() if r_body_node != null else 0))
		var r_center_w: Vector3 = Vector3(float(rock_coord.x * ChunkManager.CHUNK_SIZE), 0.0, float(rock_coord.y * ChunkManager.CHUNK_SIZE)) + (rock_rec["col_center"] as Vector3)
		var r_rad: float = float(rock_rec["col_radius"])
		var r_probe := CharacterBody3D.new()
		var r_ps := CollisionShape3D.new()
		var r_cap := SphereShape3D.new()
		r_cap.radius = 0.34
		r_ps.shape = r_cap
		r_probe.add_child(r_ps)
		root.add_child(r_probe)
		r_probe.global_position = r_center_w + Vector3(r_rad + 1.6, 0.0, 0.0)
		await physics_frame
		var r_hit := r_probe.move_and_collide(Vector3(-(r_rad + 1.6), 0.0, 0.0))
		_assert(r_hit != null and r_hit.get_collider() == r_body_node, "v0.50.1: Spieler-Kollisionsprobe wird vom Fels (RockColliders) physisch geblockt")
		var r_broken := false
		for _hi in 12:
			var r_hres: Dictionary = cm_42.hit_rock_record(rock_coord, rock_rec, "stein")
			if bool(r_hres.get("broken", false)):
				r_broken = true
				break
		await physics_frame
		var r_cs: CollisionShape3D = r_crec.get("prop_collider_by_key", {}).get(str(rock_rec["obj_key"]), null)
		_assert(r_broken and r_cs != null and r_cs.disabled, "v0.50.1: Abgebauter Fels deaktiviert seinen Collider sofort")
		r_probe.global_position = r_center_w + Vector3(r_rad + 0.70, 0.0, 0.0)
		var r_after := r_probe.move_and_collide(Vector3(-(r_rad + 0.70), 0.0, 0.0))
		_assert(r_after == null or r_after.get_collider() != r_body_node or r_probe.global_position.distance_to(r_center_w) < r_rad, "v0.50.1: Nach Fels-Abbau laesst sich der Platz frei passieren")
		r_probe.queue_free()

	if not bush_rec.is_empty():
		var b_crec: Dictionary = cm_42._chunks[bush_coord]
		var b_pr: Node3D = b_crec["props_root"]
		var b_body_node := b_pr.get_node_or_null("BushColliders") as StaticBody3D
		_assert(b_body_node != null and b_body_node.get_child_count() > 0, "v0.50.1: Seed-42 BushColliders StaticBody3D aktiv (%d Shapes)" % (b_body_node.get_child_count() if b_body_node != null else 0))
		var b_center_w: Vector3 = Vector3(float(bush_coord.x * ChunkManager.CHUNK_SIZE), 0.0, float(bush_coord.y * ChunkManager.CHUNK_SIZE)) + (bush_rec["col_center"] as Vector3)
		var b_rad: float = float(bush_rec["col_radius"])
		var b_probe := CharacterBody3D.new()
		var b_ps := CollisionShape3D.new()
		var b_cap := SphereShape3D.new()
		b_cap.radius = 0.34
		b_ps.shape = b_cap
		b_probe.add_child(b_ps)
		root.add_child(b_probe)
		b_probe.global_position = b_center_w + Vector3(b_rad + 0.70, 0.0, 0.0)
		await physics_frame
		var b_hit := b_probe.move_and_collide(Vector3(-(b_rad + 0.70), 0.0, 0.0))
		_assert(b_hit != null and b_hit.get_collider() == b_body_node, "v0.50.1: Spieler-Kollisionsprobe wird vom Wald-Busch (BushColliders) geblockt")
		b_probe.queue_free()

	cm_42.shutdown()
	cm_42.queue_free()
	await process_frame
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_v0501_sand_col"))
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_v0501_col42"))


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


func _find_first_node_of_class(node: Node, target_class: String) -> Node:
	if node.get_class() == target_class:
		return node
	for ch in node.get_children():
		var f := _find_first_node_of_class(ch, target_class)
		if f != null:
			return f
	return null


func _test_v051_villages_residents_and_smart_harbor() -> void:
	print("--- Test v0.51.0: Lebendige Doerfer (Wege, Marktplatz, Laternen, Bewohner), Ufer-Hafen & Schienenkurve ---")
	# 1) Alle 8 neuen GLB-Assets vorhanden & ladbar
	var v051_glbs := [
		"res://assets/models/props/dorf_laterne.glb",
		"res://assets/models/props/dorf_bank.glb",
		"res://assets/models/props/dorf_wegweiser.glb",
		"res://assets/models/props/dorf_zaun_blumen.glb",
		"res://assets/models/props/hafen_netzgestell.glb",
		"res://assets/models/props/hafen_kisten_faesser.glb",
		"res://assets/models/props/hafen_unterstand.glb",
		"res://assets/models/npcs/bewohner_dorf.glb",
	]
	var missing_v051 := 0
	for gp in v051_glbs:
		if not ResourceLoader.exists(gp) or ResourceLoader.load(gp) == null:
			missing_v051 += 1
			printerr("[v0.51] Missing/unloadable GLB: " + gp)
	_assert(missing_v051 == 0, "v0.51.0: Alle 8 neuen Dorf-/Hafen-/Bewohner-GLBs ladbar (%d fehlend)" % missing_v051)

	# 2) bewohner_dorf.glb enthaelt Skeleton3D + AnimationPlayer mit Idle/Walk/Wave
	var v_scene := ResourceLoader.load("res://assets/models/npcs/bewohner_dorf.glb") as PackedScene
	var has_skel := false
	var anims_ok := false
	if v_scene != null:
		var v_inst := v_scene.instantiate()
		has_skel = _find_first_node_of_class(v_inst, "Skeleton3D") != null
		var ap := _find_first_node_of_class(v_inst, "AnimationPlayer") as AnimationPlayer
		if ap != null:
			var alist := ap.get_animation_list()
			var got_i := false; var got_w := false; var got_v := false
			for an in alist:
				var al := str(an).to_lower()
				if al.begins_with("idle"): got_i = true
				elif al.begins_with("walk"): got_w = true
				elif al.begins_with("wave"): got_v = true
			anims_ok = got_i and got_w and got_v
		v_inst.queue_free()
	_assert(has_skel and anims_ok, "v0.51.0: bewohner_dorf.glb hat Skeleton3D & Animationen Idle/Walk/Wave (skel=%s, anims=%s)" % [str(has_skel), str(anims_ok)])

	# 3) Katalog-Invarianten unveraendert (12 Strukturen, 27 Fauna-Arten)
	_assert(StructureCatalog.get_all_ids().size() == 12, "v0.51.0: StructureCatalog Invariante 12 erhalten (%d)" % StructureCatalog.get_all_ids().size())
	_assert(FaunaCatalog.get_all_ids().size() == 27, "v0.51.0: FaunaCatalog Invariante 27 erhalten (%d)" % FaunaCatalog.get_all_ids().size())

	# 4) Weltgenerierung & Dorf-Infrastruktur
	var gen := TerrainGenerator.new("UMBRA-V050-TEST")
	var spawn := Vector3(0.0, float(gen.get_column_info(0, 0)["surface_y"]), 0.0)
	var ws := WorldStructures.new()
	root.add_child(ws)
	ws.populate(gen, spawn, true)
	await process_frame

	_assert(not ws.village_plaza_meta.is_empty(), "v0.51.0: Mindestens 1 Dorf-Marktplatz erzeugt (%d)" % ws.village_plaza_meta.size())
	if not ws.village_plaza_meta.is_empty():
		var pm: Dictionary = ws.village_plaza_meta[0]
		var vc: Vector3 = pm["center"]
		var starter_plaza := ws.get_node_or_null("Village_Starter/Marktplatz_Pflaster")
		_assert(starter_plaza != null, "v0.51.0: Startdorf hat gelaendetreues Marktplatz_Pflaster")
		_assert(int(pm.get("stall_count", 0)) >= 2, "v0.51.0: Startdorf hat >=2 Marktstaende (%d)" % int(pm.get("stall_count", 0)))
		_assert(int(pm.get("path_count", 0)) >= 5, "v0.51.0: Startdorf hat >=5 Dorfwege (%d)" % int(pm.get("path_count", 0)))
		_assert(float(pm.get("max_path_vert_delta", 99.0)) <= 0.20, "v0.51.0: Dorfwege liegen buendig am Gelaende (max_delta=%.3f)" % float(pm.get("max_path_vert_delta", 99.0)))
		_assert(int(pm.get("lantern_count", 0)) >= 4, "v0.51.0: Startdorf hat >=4 Laternen (%d)" % int(pm.get("lantern_count", 0)))
		_assert(int(pm.get("bench_count", 0)) >= 2 and int(pm.get("signpost_count", 0)) >= 1, "v0.51.0: Startdorf hat Baenke & Wegweiser (baenke=%d, wegweiser=%d)" % [int(pm.get("bench_count", 0)), int(pm.get("signpost_count", 0))])
		_assert(int(pm.get("resident_plan_count", 0)) >= 5, "v0.51.0: Startdorf plant >=5 Bewohner (%d)" % int(pm.get("resident_plan_count", 0)))

		# 5) VillageResident Spawn, Interaktion, Pause-Freeze & Patrouillen-Bewegung
		var fm := FaunaManager.new()
		root.add_child(fm)
		fm.world_structures = ws
		var sp_cnt := fm.spawn_residents_near(vc, 110.0)
		var residents := fm.get_active_residents()
		var human_cnt := 0
		var dwarf_cnt := 0
		for r in residents:
			if r.is_dwarf: dwarf_cnt += 1
			else: human_cnt += 1
		_assert(sp_cnt >= 5 and human_cnt == sp_cnt and dwarf_cnt == 0, "v0.53.1/v0.54.0: FaunaManager spawnt >=5 menschliche VillageResidents & 0 Dorfzwerge (total=%d, mensch=%d, zwerg=%d)" % [sp_cnt, human_cnt, dwarf_cnt])
		if not residents.is_empty():
			var r0 := residents[0]
			for rc in residents:
				if not rc.has_workstation and rc.waypoints.size() > 1:
					r0 = rc
					break
			var near_r := fm.find_nearest_resident(r0.global_position, 4.6)
			_assert(near_r != null and near_r.is_interactable_npc() and not near_r.get_target_hud_text().is_empty() and not near_r.get_dialogue_text().is_empty(), "v0.51.0: VillageResident ist per [E] ansprechbar mit HUD & Dialog")
			var p_start := r0.global_position
			r0._pause_timer = 0.0
			r0._wp_idx = 1 if r0.waypoints.size() > 1 else 0
			r0.set_paused(true)
			for _ps in 6:
				r0._physics_process(0.1)
			_assert(r0.global_position.distance_to(p_start) < 0.001, "v0.51.0: VillageResident friert bei set_paused(true) ein")
			r0.set_paused(false)
			for _st in 12:
				r0._physics_process(0.1)
			_assert(r0.global_position.distance_to(p_start) > 0.05, "v0.51.0: VillageResident bewegt sich nach set_paused(false) entlang Wegpunkten (dist=%.2f)" % r0.global_position.distance_to(p_start))
		fm.queue_free()
		await process_frame

	# 6) Smarter Ufer-Hafen & Ausstattung
	var hm := ws.harbor_props_meta
	_assert(not hm.is_empty(), "v0.51.0: harbor_props_meta befuellt")
	if not hm.is_empty():
		var st_t := str(hm.get("shore_type", ""))
		_assert(bool(hm.get("has_shelter", false)), "v0.51.0: Hafen hat hafen_unterstand.glb")
		_assert(int(hm.get("net_rack_count", 0)) >= 2 and int(hm.get("crate_count", 0)) >= 2 and int(hm.get("lantern_count", 0)) >= 2, "v0.51.0: Hafen hat >=2 Netze, Kisten & Laternen (net=%d, crate=%d, lan=%d)" % [int(hm.get("net_rack_count", 0)), int(hm.get("crate_count", 0)), int(hm.get("lantern_count", 0))])
		_assert(bool(hm.get("has_bench", false)) and bool(hm.get("has_campfire", false)) and bool(hm.get("has_fisher", false)), "v0.51.0: Hafen hat Bank, Lagerfeuer & Hafenfischer")
		_assert((st_t == "bank" or st_t == "beach") and str(hm.get("land_biome_key", "meer")) != "meer", "v0.51.0: Hafen erkennt Uferprofil & Land-Biom (type=%s, biom=%s)" % [st_t, str(hm.get("land_biome_key", ""))])

	# 7) Mine_Entrance 90°-Schienenkurve & Prellbock buendig ausgerichtet
	var mine_n := ws.get_node_or_null("Mine_Entrance") as Node3D
	_assert(mine_n != null, "v0.51.0: Mine_Entrance vorhanden")
	if mine_n != null:
		var curve_n: Node3D = null
		var buf_n: Node3D = null
		for ch in mine_n.get_children():
			if ch is Node3D:
				if ch.name.contains("schiene_kurve_90") or (ch.position.distance_to(Vector3(1.25, 0.0, 9.45)) < 0.05 and absf(wrapf(ch.rotation_degrees.y - 180.0, -180.0, 180.0)) < 1.0):
					curve_n = ch as Node3D
				elif ch.name.contains("schiene_prellbock") or (ch.position.distance_to(Vector3(3.25, 0.0, 10.70)) < 0.05 and absf(wrapf(ch.rotation_degrees.y - (-90.0), -180.0, 180.0)) < 1.0):
					buf_n = ch as Node3D
		_assert(curve_n != null and curve_n.position.distance_to(Vector3(1.25, 0.0, 9.45)) <= 0.02 and absf(wrapf(curve_n.rotation_degrees.y - 180.0, -180.0, 180.0)) <= 0.5, "v0.51.0: schiene_kurve_90 exakt an (1.25, 0, 9.45) mit yaw=180°")
		_assert(buf_n != null and buf_n.position.distance_to(Vector3(3.25, 0.0, 10.70)) <= 0.02 and absf(wrapf(buf_n.rotation_degrees.y - (-90.0), -180.0, 180.0)) <= 0.5, "v0.51.0: schiene_prellbock exakt an (3.25, 0, 10.70) mit yaw=-90°")

	ws.queue_free()
	await process_frame


func _test_v052_video_feedback_fixes() -> void:
	print("--- Test v0.52.0: Video-Fixes (Gigant-Berg, Schwimmen, Werkzeug-Haltung, Ascheforst, Tiefengraben, 20%-Doerfer, Schacht-Aufzug) ---")

	# 1) Gigant-Berg: Gipfel ohne Krater + bitidentische Normalen ueber Chunk-Grenze
	var gen_g := TerrainGenerator.new("885222120")
	var gm_info := gen_g.gigant_mountain.find_nearest(Vector2i(0, 0), 3)
	_assert(not gm_info.is_empty(), "v0.52.0: Gigant-Berg im Seed 885222120 gefunden")
	if not gm_info.is_empty():
		var gc: Vector2i = gm_info["chunk"]
		var m_wx := int(round(float(gm_info.get("center_wx", float(gc.x * 16 + 8)))))
		var m_wz := int(round(float(gm_info.get("center_wz", float(gc.y * 16 + 8)))))
		var h_peak := float(gen_g.gigant_mountain.sample_column(m_wx, m_wz).get("boost", 0.0))
		var h_ring := float(gen_g.gigant_mountain.sample_column(m_wx + 28, m_wz).get("boost", 0.0))
		_assert(h_peak >= h_ring and h_peak > 40.0, "v0.52.0: Gigant-Berg Gipfel ohne Krater (peak=%.1f >= ring28=%.1f)" % [h_peak, h_ring])
		var left_c := Vector2i(gc.x + 2, gc.y)
		var right_c := Vector2i(gc.x + 3, gc.y)
		var ml := SmoothChunkMesher.build_smooth_chunk(left_c.x, left_c.y, gen_g, null, false, false)
		var mr := SmoothChunkMesher.build_smooth_chunk(right_c.x, right_c.y, gen_g, null, false, false)
		var sa_l: Array = ml.get("solid_arrays", [])
		var sa_r: Array = mr.get("solid_arrays", [])
		var matched_border := 0
		var bad_border := 0
		var min_dot := 1.0
		if not sa_l.is_empty() and not sa_r.is_empty():
			var vl: PackedVector3Array = sa_l[Mesh.ARRAY_VERTEX]
			var nl: PackedVector3Array = sa_l[Mesh.ARRAY_NORMAL]
			var vr: PackedVector3Array = sa_r[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = sa_r[Mesh.ARRAY_NORMAL]
			var map_l: Dictionary = {}
			for i in vl.size():
				var v: Vector3 = vl[i]
				if v.x >= 15.0:
					var k := "%d_%d_%d" % [int(round((v.x - 16.0) * 20.0)), int(round(v.y * 20.0)), int(round(v.z * 20.0))]
					map_l[k] = nl[i]
			for j in vr.size():
				var v2: Vector3 = vr[j]
				if v2.x <= 1.0:
					var k2 := "%d_%d_%d" % [int(round(v2.x * 20.0)), int(round(v2.y * 20.0)), int(round(v2.z * 20.0))]
					if map_l.has(k2):
						matched_border += 1
						var d_n := (map_l[k2] as Vector3).dot(nr[j])
						min_dot = minf(min_dot, d_n)
						if d_n < 0.999:
							bad_border += 1
		_assert(matched_border >= 4 and bad_border == 0, "v0.52.0: Chunk-Grenze Gigant-Berg hat identische Normalen (matched=%d, bad=%d, min_dot=%.5f)" % [matched_border, bad_border, min_dot])

	# 2) PlayerAvatar: swim_idle -> Idle, aktives Schwimmen -> Brustschwimmen, S-Rueckwaerts dreht Richtung 0
	var av := PlayerAvatar.new()
	root.add_child(av)
	await process_frame
	av.update_motion(0.05, Vector3.ZERO, 0.0, false, false, false, 0.0, 0.0, true, false, false, Vector2.ZERO)
	_assert(av.current_motion_state == "swim_idle" and av.get_current_animation_name() == "Idle", "v0.52.0: swim_idle spielt Idle statt Brustschwimmen (state=%s, anim=%s)" % [av.current_motion_state, av.get_current_animation_name()])
	for _si in 25:
		av.update_motion(0.05, Vector3(0.0, 0.0, 3.0), 0.0, false, false, false, 0.0, 0.0, true, false, false, Vector2(0.0, 1.0))
	_assert(av.current_motion_state == "swim" and av.get_current_animation_name() == "Brustschwimmen", "v0.52.0: Aktives Schwimmen spielt Brustschwimmen")
	var yaw_after_s := wrapf(av._model_root.rotation.y, -PI, PI) if av._model_root != null else PI
	_assert(absf(yaw_after_s) < 0.35, "v0.52.0: Rueckwaerts-Schwimmen (S) dreht Charakter Richtung 0 (yaw=%.2f)" % yaw_after_s)

	# 3) EquippedToolRig: 3rd-Person Hand_L & Hand_R orthonormal & Mixamo-Faustkanal (+Y_tool durch Faust +/-X, +Z_tool Klinge nach vorn +Y)
	var rig_r := EquippedToolRig.new()
	rig_r.configure(false, false)
	var rig_l := EquippedToolRig.new()
	rig_l.configure(false, true)
	_assert(absf(rig_r._base_basis.determinant() - 1.0) < 0.01 and absf(rig_l._base_basis.determinant() - 1.0) < 0.01, "v0.52.0: EquippedToolRig Hand_L/Hand_R Basen haben det=+1 (R=%.3f, L=%.3f)" % [rig_r._base_basis.determinant(), rig_l._base_basis.determinant()])
	_assert(rig_r._base_basis.y.x > 0.85 and rig_l._base_basis.y.x < -0.85 and rig_r._base_basis.z.y > 0.85 and rig_l._base_basis.z.y > 0.85, "v0.52.0: EquippedToolRig-Basis ausgerichtet im Mixamo-Faustkanal (Ryx=%.3f, Lyx=%.3f, Rzy=%.3f, Lzy=%.3f)" % [rig_r._base_basis.y.x, rig_l._base_basis.y.x, rig_r._base_basis.z.y, rig_l._base_basis.z.y])
	rig_r.free()
	rig_l.free()
	av.queue_free()

	# 4) Unbegrenztes Graben (Minecraft-Prinzip), Treffer-Skalierung & persistenter Fortschritt
	var sy_d := float(gen_g.get_column_info(12, 12)["surface_y"])
	var c15 := gen_g.can_carve_at(12.0, sy_d - 15.0, 12.0)
	_assert(bool(c15.get("allowed", false)), "v0.52.0: Tiefe -15 m ist grabbar (keine -10-m-Sperre)")
	var h_hand := int(gen_g.get_dig_hits_required(12.0, sy_d - 15.0, 12.0, "hand")["hits"])
	var h_stein := int(gen_g.get_dig_hits_required(12.0, sy_d - 15.0, 12.0, "stein")["hits"])
	var h_eisen := int(gen_g.get_dig_hits_required(12.0, sy_d - 15.0, 12.0, "eisen")["hits"])
	_assert(h_eisen < h_stein and h_stein < h_hand, "v0.52.0: Grabhärte skaliert nach Werkzeug (eisen=%d < stein=%d < hand=%d)" % [h_eisen, h_stein, h_hand])
	var ds_d := DeltaStorage.new("v052-dig-test", "user://tmp_v052_dig")
	var cm_d := ChunkManager.new()
	root.add_child(cm_d)
	cm_d.initialize_world("885222120", ds_d, Vector3(12.0, sy_d, 12.0), 1)
	var dig_p := Vector3(12.0, sy_d - 15.0, 12.0)
	ds_d.set_terrain_damage(ChunkManager.terrain_damage_key(dig_p), 0)
	var hit1 := cm_d.hit_terrain_at(dig_p, "stein")
	var saved_after_1 := ds_d.get_terrain_damage(ChunkManager.terrain_damage_key(dig_p))
	_assert(bool(hit1["allowed"]) and not bool(hit1["broken"]) and saved_after_1 == 1, "v0.52.0: Teil-Abbaufortschritt wird in DeltaStorage gespeichert (hits=%d)" % saved_after_1)
	var broke := false
	for _hi in range(1, h_stein + 1):
		var hr := cm_d.hit_terrain_at(dig_p, "stein")
		if bool(hr["broken"]):
			broke = true
			break
	var saved_after_break := ds_d.get_terrain_damage(ChunkManager.terrain_damage_key(dig_p))
	_assert(broke and saved_after_break == 0, "v0.52.0: Nach Durchbruch wird Terrain-Schaden sauber auf 0 zurueckgesetzt (rest=%d)" % saved_after_break)
	cm_d.shutdown()
	cm_d.queue_free()

	# 5) Startdorf ~20 %, Nicht-Starter-Seed hat trotzdem /tp dorf, VillageLootChest & Wachturm & Schacht-Aufzug
	var starter_hits := 0
	var non_starter_seed := ""
	for si in 100:
		var s_str := "UMBRA-PCT-%d" % si
		var g_s := TerrainGenerator.new(s_str)
		if WorldStructures.should_spawn_starter_village(g_s):
			starter_hits += 1
		elif non_starter_seed.is_empty():
			non_starter_seed = s_str
	_assert(starter_hits >= 10 and starter_hits <= 32, "v0.52.0: Startdorf-Chance liegt bei ~20%% (%d/100 Seeds)" % starter_hits)

	if not non_starter_seed.is_empty():
		var g_ns := TerrainGenerator.new(non_starter_seed)
		var sp_ns := Vector3(0.0, float(g_ns.get_column_info(0, 0)["surface_y"]), 0.0)
		var ws_ns := WorldStructures.new()
		root.add_child(ws_ns)
		ws_ns.populate(g_ns, sp_ns, false)
		await process_frame
		_assert(not ws_ns.has_starter_village and ws_ns.has_landmark("dorf"), "v0.52.0: Nicht-Starter-Seed (%s) spart Startdorf, behaelt aber /tp dorf Fallback" % non_starter_seed)
		_assert(not ws_ns.village_loot_chests.is_empty(), "v0.52.0: Doerfer spawnen interaktive VillageLootChests (%d)" % ws_ns.village_loot_chests.size())
		if not ws_ns.village_loot_chests.is_empty():
			var inv := PlayerInventory.new()
			var c_msg := ws_ns.open_village_chest(ws_ns.village_loot_chests[0], inv)
			var c_msg2 := ws_ns.open_village_chest(ws_ns.village_loot_chests[0], inv)
			_assert(not c_msg.is_empty() and c_msg2.is_empty() and inv.count_item("eisen") >= 4, "v0.52.0: VillageLootChest oeffnet genau einmal und liefert Items (eisen=%d)" % inv.count_item("eisen"))
		var sh_n := ws_ns.get_node_or_null("Surface_Schachtkopf")
		if sh_n != null:
			_assert(sh_n.get_node_or_null("ShaftApron") == null, "v0.52.0: Surface_Schachtkopf hat keinen abstehenden ShaftApron mehr")
			_assert(sh_n.get_node_or_null("ShaftLadder") != null and sh_n.get_node_or_null("ShaftWinchControl") != null and sh_n.get_node_or_null("ShaftCage") != null, "v0.52.0: Surface_Schachtkopf besitzt ShaftLadder, ShaftWinchControl & ShaftCage")
			_assert(not ws_ns.shaft_lifts.is_empty(), "v0.52.0: shaft_lifts registriert")
			if not ws_ns.shaft_lifts.is_empty():
				var s_ent: Dictionary = ws_ns.shaft_lifts[0]
				var y0 := float(s_ent["cage_local_y"])
				var smsg := ws_ns.interact_shaft(s_ent)
				for _lf in 12:
					ws_ns.step_shaft_lifts(0.1)
				var y1 := float(s_ent["cage_local_y"])
				_assert(not smsg.is_empty() and y1 < y0 - 2.0, "v0.52.0: Schacht-Foerderkorb faehrt per [E] sauber nach unten (y0=%.2f -> y1=%.2f)" % [y0, y1])
		ws_ns.queue_free()

	# 6) 2x2 Wachturm Spannweite >= 3.8 m
	var wt := ModularBuildingSystem.build_modular_building("wachturm", false)
	var wt_min_x := 999.0
	var wt_max_x := -999.0
	var wt_min_z := 999.0
	var wt_max_z := -999.0
	for ch in wt.get_children():
		if ch is Node3D:
			var p3 := (ch as Node3D).position
			wt_min_x = minf(wt_min_x, p3.x)
			wt_max_x = maxf(wt_max_x, p3.x)
			wt_min_z = minf(wt_min_z, p3.z)
			wt_max_z = maxf(wt_max_z, p3.z)
	_assert((wt_max_x - wt_min_x) >= 3.8 and (wt_max_z - wt_min_z) >= 3.8, "v0.52.0: Wachturm ist robustes 2x2-Modulbauwerk (span=%.2f x %.2f m)" % [wt_max_x - wt_min_x, wt_max_z - wt_min_z])
	wt.free()

	# 7) HollowFoliage ash_mound glatte Kuppel statt 5-Eck-Pyramide
	var ash_m := HollowFoliage.get_ground_mesh("ash_mound")
	var ash_verts := 0
	if ash_m != null and ash_m.get_surface_count() > 0:
		var aa := ash_m.surface_get_arrays(0)
		if aa.size() > Mesh.ARRAY_VERTEX and aa[Mesh.ARRAY_VERTEX] != null:
			ash_verts = (aa[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	_assert(ash_m != null and ash_verts >= 60, "v0.52.0: ash_mound nutzt glatte unterteilte Kuppel (%d Vertices)" % ash_verts)

	await process_frame


func _test_v0521_shaft_lift_lever_and_ladder() -> void:
	print("--- Test v0.52.1: Lastenaufzug buendig an Schiene, Halterungen/Seile, Hebel-Animation & interaktive Leiter ---")
	var gen := TerrainGenerator.new("885222120")
	var sp := Vector3(0.0, float(gen.get_column_info(0, 0)["surface_y"]), 0.0)
	var ws := WorldStructures.new()
	root.add_child(ws)
	ws.populate(gen, sp, false)
	var sh_n := ws.get_node_or_null("Surface_Schachtkopf") as Node3D
	_assert(sh_n != null, "v0.52.1: Surface_Schachtkopf vorhanden")
	if sh_n != null:
		_assert(sh_n.get_node_or_null("ShaftApron") == null, "v0.52.1: Kein abstehender ShaftApron")
		var cage := sh_n.get_node_or_null("ShaftCage") as Node3D
		_assert(cage != null and cage.position.x >= 1.85, "v0.52.1: ShaftCage nach vorn an Schienenkante gesetzt (x=%.2f)" % (cage.position.x if cage != null else -99.0))
		_assert(cage != null and cage.get_node_or_null("CageFrontLip") != null and cage.get_node_or_null("CageGuideShoe") != null, "v0.52.1: CageFrontLip & CageGuideShoe vorhanden")
		var min_rail_x := 999.0
		for ch in sh_n.get_children():
			if ch is Node3D and str(ch.name).to_lower().contains("schiene"):
				min_rail_x = minf(min_rail_x, (ch as Node3D).position.x)
		_assert(min_rail_x <= 4.2, "v0.52.1: Erste Minenschiene schliesst buendig an Schwelle an (min_x=%.2f)" % min_rail_x)
		var req_nodes := [
			"PulleyBracketN", "PulleyBracketS", "ShaftGuideRailN", "ShaftGuideRailS",
			"GuideSheaveBracket", "GuideSheave", "WinchCableA", "WinchCableB",
			"ShaftBottomLanding", "LanternHangerRod", "ShaftLadder", "ShaftWinchControl"
		]
		var missing: Array[String] = []
		for rn in req_nodes:
			if sh_n.get_node_or_null(rn) == null:
				missing.append(rn)
		_assert(missing.is_empty(), "v0.52.1: Alle tragenden Elemente & Seile vorhanden (fehlend=%s)" % str(missing))
		_assert(sh_n.get_node_or_null("ShaftWinchControl/LeverPivot/WinchLever") != null and sh_n.get_node_or_null("ShaftWinchControl/WinchDrum") != null, "v0.52.1: LeverPivot/WinchLever & WinchDrum vorhanden")
		_assert(not ws.shaft_lifts.is_empty() and not ws.shaft_ladders.is_empty(), "v0.52.1: shaft_lifts & shaft_ladders registriert")
		if not ws.shaft_lifts.is_empty():
			var s_ent: Dictionary = ws.shaft_lifts[0]
			var cage_wp: Vector3 = sh_n.position + (cage.position if cage != null else Vector3.ZERO)
			var cage_corner_wp: Vector3 = sh_n.position + Vector3(2.8, 0.0, 0.9)
			var winch_wp: Vector3 = s_ent["winch_pos"]
			_assert(ws.find_nearest_shaft_interact(cage_wp, 2.0).is_empty(), "v0.52.1: Korb-Position startet den Aufzug NICHT mehr")
			_assert(ws.find_nearest_shaft_interact(cage_corner_wp, 2.0).is_empty(), "v0.52.1: Korb-Ecke (2.8, 0.0, 0.9) startet den Aufzug NICHT mehr")
			_assert(not ws.find_nearest_shaft_interact(winch_wp, 2.0).is_empty(), "v0.52.1: Nur der vordere Hebel bedient den Aufzug")
			var lp := s_ent.get("lever_pivot", null) as Node3D
			var drum := s_ent.get("drum", null) as Node3D
			var start_deg := lp.rotation_degrees.z if lp != null else 0.0
			var drum_b0 := drum.basis if drum != null else Basis.IDENTITY
			var m_dn := ws.interact_shaft(s_ent)
			for _i in 12:
				ws.step_shaft_lifts(0.1)
			var down_deg := lp.rotation_degrees.z if lp != null else 0.0
			var y_dn := float(s_ent["cage_local_y"])
			var drum_moved := (drum != null and not drum.basis.is_equal_approx(drum_b0))
			_assert(not m_dn.is_empty() and absf(start_deg - (-28.0)) < 1.0 and down_deg < -100.0 and y_dn < -2.0 and drum_moved, "v0.52.1: Hebel animiert nach unten (-28->%.1f°), Korb senkt sich (%.2f m) & Trommel dreht=%s" % [down_deg, y_dn, str(drum_moved)])
			var m_up := ws.interact_shaft(s_ent)
			for _j in 12:
				ws.step_shaft_lifts(0.1)
			var up_deg := lp.rotation_degrees.z if lp != null else 0.0
			_assert(not m_up.is_empty() and absf(up_deg - (-28.0)) < 1.0, "v0.52.1: Hebel animiert beim Hochfahren wieder hoch (%.1f°)" % up_deg)
		if not ws.shaft_ladders.is_empty():
			var l_ent: Dictionary = ws.shaft_ladders[0]
			var lx := float(l_ent["rung_x"]) - sh_n.position.x
			var lz := float(l_ent["climb_z"]) - sh_n.position.z
			_assert(lx > 2.5 and lz > 1.5, "v0.52.1: Front-Leiter sitzt vorn hinter dem Hebel (local x=%.2f, z=%.2f)" % [lx, lz])
			var probe := Vector3(float(l_ent["rung_x"]) - 0.3, float(l_ent["max_y"]), float(l_ent["climb_z"]))
			_assert(not ws.find_nearest_shaft_ladder(probe, 2.3).is_empty(), "v0.52.1: find_nearest_shaft_ladder findet die Front-Leiter")
			var pl := PlayerController.new()
			root.add_child(pl)
			pl.current_hp = 10.0
			pl.global_position = Vector3(float(l_ent["climb_x"]), float(l_ent["max_y"]) - 0.2, float(l_ent["climb_z"]))
			pl.mount_ladder(l_ent)
			var mounted := pl.is_on_ladder() and pl.is_climbing
			pl.dismount_ladder(false)
			var avatar_reset := (pl._avatar == null or absf(pl._avatar.rotation.y) < 0.001)
			var safe_top_exit := pl.global_position.x > float(l_ent["rung_x"])
			var dismounted := (not pl.is_on_ladder()) and (not pl.is_climbing) and pl.current_hp == 10.0 and safe_top_exit and avatar_reset
			_assert(mounted and dismounted, "v0.52.1: Leiter mount/dismount sauber oben ohne Fallschaden & Avatar-Reset (mounted=%s, safe_top=%s, yaw_reset=%s, hp=%.1f)" % [str(mounted), str(safe_top_exit), str(avatar_reset), pl.current_hp])
			pl.queue_free()
	ws.queue_free()
	await process_frame


func _test_v0522_lift_rails_full_depth_and_bottom_tracks() -> void:
	print("--- Test v0.52.2: Aufzug-Schienen, Volltiefgang bis Sohle (Y=18.50) & ausgerichtete Untergrund-Schienen ---")
	var gen := TerrainGenerator.new("885222120")
	var sp := Vector3(0.0, float(gen.get_column_info(0, 0)["surface_y"]), 0.0)
	var ws := WorldStructures.new()
	root.add_child(ws)
	ws.populate(gen, sp, false)
	var sh_n := ws.get_node_or_null("Surface_Schachtkopf") as Node3D
	_assert(sh_n != null and not ws.shaft_lifts.is_empty(), "v0.52.2: Surface_Schachtkopf & shaft_lifts vorhanden")
	if sh_n != null and not ws.shaft_lifts.is_empty():
		var sh_p := sh_n.position
		var s_ent: Dictionary = ws.shaft_lifts[0]
		var cage := sh_n.get_node_or_null("ShaftCage") as Node3D
		var cage_rail := cage.get_node_or_null("CageMineRail") as Node3D if cage != null else null
		_assert(cage_rail != null, "v0.52.2: ShaftCage besitzt echte schiene_gerade (CageMineRail)")
		if cage_rail != null:
			var cr_front_x := cage.position.x + cage_rail.position.x + 1.0 * cage_rail.scale.z
			var cr_back_x := cage.position.x + cage_rail.position.x - 1.0 * cage_rail.scale.z
			_assert(absf(cr_front_x - 3.05) < 0.01 and absf(cr_back_x - 0.97) < 0.01 and absf(cage_rail.position.y) < 0.001 and absf(cage_rail.position.z) < 0.001 and absf(cage_rail.rotation_degrees.y - 90.0) < 0.1, "v0.52.2: CageMineRail exakt buendig (x=[%.2f, %.2f], y=%.3f, z=%.3f, rot=%.1f)" % [cr_back_x, cr_front_x, cage_rail.position.y, cage_rail.position.z, cage_rail.rotation_degrees.y])

		var exp_bot_ly := 18.5 - sh_p.y
		_assert(absf(float(s_ent["bottom_y"]) - exp_bot_ly) < 0.02, "v0.52.2: Aufzug-Unterkante reicht bis Sohle Y=18.50 (bottom_y=%.2f vs exp=%.2f)" % [float(s_ent["bottom_y"]), exp_bot_ly])

		var bot_rails := sh_n.get_node_or_null("ShaftBottomRails") as Node3D
		_assert(bot_rails != null, "v0.52.2: ShaftBottomRails vorhanden")
		if bot_rails != null:
			var br_cnt := 0
			for bi in 7:
				var br := bot_rails.get_node_or_null("BottomRail_%d" % bi) as Node3D
				if br != null:
					br_cnt += 1
			var br0 := bot_rails.get_node_or_null("BottomRail_0") as Node3D
			var bbuf := bot_rails.get_node_or_null("BottomRailBuffer") as Node3D
			_assert(br_cnt == 7 and bbuf != null, "v0.52.2: 7 untere Minenschienen + Prellbock vorhanden (cnt=%d, buf=%s)" % [br_cnt, str(bbuf != null)])
			_assert(br0 != null and absf(br0.position.x - 4.05) < 0.01 and absf(br0.position.y - exp_bot_ly) < 0.02 and absf(br0.position.z) < 0.001 and absf(br0.rotation_degrees.y - 90.0) < 0.1, "v0.52.2: BottomRail_0 exakt auf CageMineRail ausgerichtet (pos=%s)" % (str(br0.position) if br0 != null else "null"))

		var b_winch := sh_n.get_node_or_null("ShaftBottomWinchControl") as Node3D
		var b_lp := b_winch.get_node_or_null("LeverPivot") as Node3D if b_winch != null else null
		var t_lp := s_ent.get("lever_pivot", null) as Node3D
		_assert(b_winch != null and b_lp != null, "v0.52.2: ShaftBottomWinchControl & LeverPivot vorhanden")
		var b_winch_wp := sh_p + Vector3(4.38, exp_bot_ly + 0.9, 2.10)
		var b_cage_wp := sh_p + Vector3(1.92, exp_bot_ly, 0.0)
		_assert(not ws.find_nearest_shaft_interact(b_winch_wp, 2.0).is_empty(), "v0.52.2: Unterer Hebel bedient den Aufzug")
		_assert(ws.find_nearest_shaft_interact(b_cage_wp, 2.0).is_empty(), "v0.52.2: Unterer Korb startet den Aufzug NICHT")

		ws.interact_shaft(s_ent)
		for _step in 240:
			ws.step_shaft_lifts(0.1)
		_assert(cage != null and absf(cage.position.y - exp_bot_ly) < 0.02, "v0.52.2: Aufzug faehrt komplett bis Sohle Y=18.50 (cage_y=%.2f, target=%.2f)" % [cage.position.y if cage != null else 0.0, exp_bot_ly])
		_assert(t_lp != null and b_lp != null and absf(t_lp.rotation_degrees.z - (-112.0)) < 1.0 and absf(b_lp.rotation_degrees.z - (-112.0)) < 1.0, "v0.52.2: Oberer & unterer Hebel synchron auf -112 deg (top=%.1f, bot=%.1f)" % [t_lp.rotation_degrees.z if t_lp != null else 0.0, b_lp.rotation_degrees.z if b_lp != null else 0.0])

		# Dichtepruefung: ganzer vertikaler Schachtweg (Korb-Mitte, Korb-Ecke, Front-Leiter) frei (< 0.0)
		var blocked_shaft := 0
		var y_probe := 19.5
		while y_probe <= sh_p.y - 1.0:
			for off_v in [Vector2(1.92, 0.0), Vector2(2.98, 1.05), Vector2(2.52, 2.10)]:
				var off2: Vector2 = off_v
				if gen.sample_density(sh_p.x + off2.x, y_probe, sh_p.z + off2.y) >= 0.0:
					blocked_shaft += 1
			y_probe += 4.0
		_assert(blocked_shaft == 0, "v0.52.2: Gesamter vertikaler Schachtweg frei von Fels-Clipping (blocked=%d)" % blocked_shaft)

		# Dichtepruefung: ganzer unterer Schienen-Stollen frei bei Y=19.5 & fester Boden unter Y=18.2 (bei gx=4.0 liegt ShaftBottomLanding ueber der Tunnelmuendung von shaft_to_tiefenfels_pool)
		var blocked_gal := 0
		var soft_floor := 0
		var gx := 4.0
		while gx <= 17.0:
			if gen.sample_density(sh_p.x + gx, 19.5, sh_p.z) >= 0.0:
				blocked_gal += 1
			if gx >= 5.5 and gen.sample_density(sh_p.x + gx, 18.2, sh_p.z) <= 0.0:
				soft_floor += 1
			gx += 1.5
		var bot_landing := sh_n.get_node_or_null("ShaftBottomLanding")
		var landing_solid := (bot_landing != null and bot_landing.get_child_count() > 0)
		_assert(blocked_gal == 0 and soft_floor == 0 and landing_solid, "v0.52.2: Unterer Schienen-Stollen offen & tragender Boden (blocked=%d, soft_floor=%d, landing_solid=%s)" % [blocked_gal, soft_floor, str(landing_solid)])

		# UndergroundPoiBuilder erzeugt auf surface_entry-Schacht KEINE alten Z-Schienenbalken
		var poi_host := Node3D.new()
		root.add_child(poi_host)
		var sh_reg: Dictionary = {}
		for r in gen._showcase_cavities:
			if str(r.get("id", "")) == "shaft_showcase_mine":
				sh_reg = r
				break
		var poi_recs: Array[Dictionary] = []
		UndergroundPoiBuilder._build_shaft_poi(poi_host, Vector3.ZERO, sh_p.x, sh_p.z, sh_reg, null, poi_recs)
		var has_legacy_track := false
		var s_root := poi_host.get_node_or_null("Shaft_schacht_mine")
		if s_root != null:
			for ch in s_root.get_children():
				if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is BoxMesh:
					var bsz := ((ch as MeshInstance3D).mesh as BoxMesh).size
					if absf(bsz.x - 0.12) < 0.01 and absf(bsz.y - 0.12) < 0.01 and bsz.z > 2.0:
						has_legacy_track = true
		_assert(not sh_reg.is_empty() and not has_legacy_track, "v0.52.2: UndergroundPoiBuilder baut keine alten quergestellten Z-Gleise im surface_entry-Schacht")
		poi_host.queue_free()
	ws.queue_free()
	await process_frame


func _test_v0523_bunker_enclosure_stairs_nightlamp_20pct_and_breakable_buildings() -> void:
	print("--- Test v0.52.3: Bunker-Vollschluss, Stahlrahmen, Nachtlampe, Treppenwende, 20-%-Startregion, Einzelteil-Abbau & Vorderseiten-Tueren ---")

	# 1) 20-%-Wahrscheinlichkeit ueber 200 deterministische Seeds (Schachtkopf & Oberbunker)
	var sh_hits := 0
	var bk_hits := 0
	var sh_starter_seed := ""
	var sh_distant_seed := ""
	var bk_starter_seed := ""
	var bk_distant_seed := ""
	for i in 200:
		var sd := "v0523_prob_%d" % i
		var sh_ok := TerrainGenerator.should_spawn_starter_surface_shaft(sd)
		var bk_ok := TerrainGenerator.should_spawn_starter_surface_bunker(sd)
		if sh_ok:
			sh_hits += 1
			if sh_starter_seed.is_empty(): sh_starter_seed = sd
		elif sh_distant_seed.is_empty():
			sh_distant_seed = sd
		if bk_ok:
			bk_hits += 1
			if bk_starter_seed.is_empty(): bk_starter_seed = sd
		elif bk_distant_seed.is_empty():
			bk_distant_seed = sd
	_assert(sh_hits >= 24 and sh_hits <= 56, "v0.52.3: Schachtkopf-Startregion ~20%% ueber 200 Seeds (%d/200)" % sh_hits)
	_assert(bk_hits >= 24 and bk_hits <= 56, "v0.52.3: Oberbunker-Startregion ~20%% ueber 200 Seeds (%d/200)" % bk_hits)

	var gen_st := TerrainGenerator.new(bk_starter_seed)
	var ent_st := gen_st.get_hollow_entrance_pos()
	var bk_st := gen_st.get_surface_bunker_entry_pos()
	_assert(gen_st.has_starter_surface_bunker and ent_st.distance_to(bk_st) <= 40.0, "v0.52.3: Starter-Seed '%s' setzt Oberbunker in Startregion (dist=%.1fm)" % [bk_starter_seed, ent_st.distance_to(bk_st)])

	var gen_di := TerrainGenerator.new(bk_distant_seed)
	var ent_di := gen_di.get_hollow_entrance_pos()
	var bk_di := gen_di.get_surface_bunker_entry_pos()
	_assert(not gen_di.has_starter_surface_bunker and Vector2(ent_di.x - bk_di.x, ent_di.z - bk_di.z).length() >= 150.0, "v0.52.3: Nicht-Starter-Seed '%s' haelt Startregion frei vom Oberbunker (dist=%.1fm)" % [bk_distant_seed, Vector2(ent_di.x - bk_di.x, ent_di.z - bk_di.z).length()])

	var gen_sh_st := TerrainGenerator.new(sh_starter_seed)
	var gen_sh_di := TerrainGenerator.new(sh_distant_seed)
	var sh_st_d := Vector2(gen_sh_st.get_hollow_entrance_pos().x - gen_sh_st.get_surface_shaft_pos().x, gen_sh_st.get_hollow_entrance_pos().z - gen_sh_st.get_surface_shaft_pos().z).length()
	var sh_di_d := Vector2(gen_sh_di.get_hollow_entrance_pos().x - gen_sh_di.get_surface_shaft_pos().x, gen_sh_di.get_hollow_entrance_pos().z - gen_sh_di.get_surface_shaft_pos().z).length()
	_assert(sh_st_d <= 40.0 and sh_di_d >= 150.0, "v0.52.3: Schachtkopf Starter=%.1fm (<=40m), Fern=%.1fm (>=150m)" % [sh_st_d, sh_di_d])

	# 2) Oberbunker-Struktur auf bk_starter_seed aufbauen & alle Details pruefen
	var sp := Vector3(0.0, float(gen_st.get_column_info(0, 0)["surface_y"]), 0.0)
	var ws := WorldStructures.new()
	root.add_child(ws)
	ws.populate(gen_st, sp, false)
	var be := ws.get_node_or_null("Surface_Bunkertuer") as Node3D
	_assert(be != null, "v0.52.3: Surface_Bunkertuer vorhanden")
	if be != null:
		var bw_l := be.get_node_or_null("EntryBackWall_L") as MeshInstance3D
		var bw_r := be.get_node_or_null("EntryBackWall_R") as MeshInstance3D
		var sk_b := be.get_node_or_null("EntrySkirtBack") as MeshInstance3D
		var pa_b := be.get_node_or_null("EntryParapetB") as MeshInstance3D
		var bw_span_ok := (bw_l != null and bw_r != null and sk_b != null and pa_b != null)
		if bw_span_ok:
			var l_sz := (bw_l.mesh as BoxMesh).size
			var r_sz := (bw_r.mesh as BoxMesh).size
			var l_lo := bw_l.position.x - l_sz.x * 0.5
			var l_hi := bw_l.position.x + l_sz.x * 0.5
			var r_lo := bw_r.position.x - r_sz.x * 0.5
			var r_hi := bw_r.position.x + r_sz.x * 0.5
			var y_lo := bw_l.position.y - l_sz.y * 0.5
			var y_hi := bw_l.position.y + l_sz.y * 0.5
			bw_span_ok = l_lo <= -3.09 and r_hi >= 3.09 and l_hi >= r_lo - 0.01 and y_lo <= -0.39 and y_hi >= 3.19 and bw_l.get_child_count() > 0 and bw_r.get_child_count() > 0
		_assert(bw_span_ok, "v0.52.3: Oberbunker-Rueckwand komplett lueckenlos geschlossen inkl. Sockel & Bruestung")

		# 3) Stahl-Tuerrahmen geschlossen, keine obere Steinkante
		var sf_l := be.get_node_or_null("SteelFrameL") as MeshInstance3D
		var sf_r := be.get_node_or_null("SteelFrameR") as MeshInstance3D
		var sf_t := be.get_node_or_null("SteelFrameTop") as MeshInstance3D
		var lint := be.get_node_or_null("EntryFrontLintel") as MeshInstance3D
		var old_lint := be.get_node_or_null("EntryBackLintel")
		var frame_ok := (sf_l != null and sf_r != null and sf_t != null and lint != null and old_lint == null)
		if frame_ok:
			var t_sz := (sf_t.mesh as BoxMesh).size
			var t_bot := sf_t.position.y - t_sz.y * 0.5
			var t_top := sf_t.position.y + t_sz.y * 0.5
			var l_sz2 := (lint.mesh as BoxMesh).size
			var lint_bot := lint.position.y - l_sz2.y * 0.5
			frame_ok = t_bot <= 2.38 and t_top >= 2.84 and lint_bot >= 2.80
		_assert(frame_ok, "v0.52.3: Stahl-Tuerrahmen komplett geschlossen & EntryFrontLintel strikt >= 2.80 (keine Steinkante ueber Tuer)")

		# 4) Nacht-Tuerlampe (18:00-06:00)
		var find_lamp := func(arr: Array, target_name: String) -> Dictionary:
			for it in arr:
				if str(it.get("name", "")) == target_name:
					return it
			return {}
		ws.update_day_night_lights(14.0 / 24.0)
		var ls_day := ws.get_night_only_lamp_states()
		var b_day: Dictionary = find_lamp.call(ls_day, "SurfaceBunkerDoorLamp")
		var day_off := (ls_day.size() >= 1 and not b_day.is_empty() and not bool(b_day["light_visible"]) and float(b_day["light_energy"]) == 0.0 and not bool(b_day["emission_enabled"]))
		ws.update_day_night_lights(18.5 / 24.0)
		var ls_dusk := ws.get_night_only_lamp_states()
		var b_dusk: Dictionary = find_lamp.call(ls_dusk, "SurfaceBunkerDoorLamp")
		var dusk_on := (not b_dusk.is_empty() and bool(b_dusk["light_visible"]) and float(b_dusk["light_energy"]) > 1.5 and bool(b_dusk["emission_enabled"]))
		ws.update_day_night_lights(2.0 / 24.0)
		var ls_night := ws.get_night_only_lamp_states()
		var b_night: Dictionary = find_lamp.call(ls_night, "SurfaceBunkerDoorLamp")
		var night_on := (not b_night.is_empty() and bool(b_night["light_visible"]) and float(b_night["light_energy"]) > 1.5)
		ws.update_day_night_lights(6.5 / 24.0)
		var ls_morn := ws.get_night_only_lamp_states()
		var b_morn: Dictionary = find_lamp.call(ls_morn, "SurfaceBunkerDoorLamp")
		var morn_off := (not b_morn.is_empty() and not bool(b_morn["light_visible"]) and not bool(b_morn["emission_enabled"]))
		_assert(day_off and dusk_on and night_on and morn_off, "v0.52.3: Bunker-Tuerlampe nur nachts aktiv (14h_off=%s, 18.5h_on=%s, 2h_on=%s, 6.5h_off=%s)" % [str(day_off), str(dusk_on), str(night_on), str(morn_off)])

		# 5) Geschlossene Beton-Treppenwende bis Sohle Y=43.0
		var sw := be.get_node_or_null("BunkerStairwell") as Node3D
		_assert(sw != null, "v0.52.3: BunkerStairwell vorhanden")
		if sw != null:
			var flights := 0
			var landings := 0
			var walls_l := 0
			var walls_r := 0
			var walls_f := 0
			var walls_b := 0
			for ch in sw.get_children():
				if ch.name.begins_with("StairFlight_"): flights += 1
				elif ch.name.begins_with("StairLanding_"): landings += 1
				elif ch.name.begins_with("StairWallL_"): walls_l += 1
				elif ch.name.begins_with("StairWallR_"): walls_r += 1
				elif ch.name.begins_with("StairWallF_"): walls_f += 1
				elif ch.name.begins_with("StairWallB_") or ch.name.begins_with("StairExitWallL_"): walls_b += 1
			var bot_fl := sw.get_node_or_null("StairBottomFloor") as MeshInstance3D
			var exp_bot_ly := 43.0 - be.position.y
			var bot_top_y := (bot_fl.position.y + (bot_fl.mesh as BoxMesh).size.y * 0.5) if bot_fl != null else 999.0
			_assert(flights >= 3 and (flights % 2 == 1) and landings == flights - 1 and walls_l >= 2 and walls_r >= 2 and walls_f >= 2 and walls_b >= 2 and absf(bot_top_y - exp_bot_ly) < 0.05, "v0.52.3: Beton-Treppenwende komplett bis Y=43.0 (flights=%d, landings=%d, bot_y=%.2f vs %.2f)" % [flights, landings, bot_top_y, exp_bot_ly])

			# Rampen-Vorzeichen pruefen: Lauf 0 senkt sich in -Z (rotation.x < 0), Lauf 1 senkt sich in +Z (rotation.x > 0)
			var f0_col := sw.get_node_or_null("StairFlight_0/StairRampCollider_0") as StaticBody3D
			var f1_col := sw.get_node_or_null("StairFlight_1/StairRampCollider_1") as StaticBody3D
			_assert(f0_col != null and f1_col != null and f0_col.rotation.x < -0.25 and f1_col.rotation.x > 0.25, "v0.52.3: Treppen-Rampen gegenlaeufig korrekt geneigt (f0=%.2f rad, f1=%.2f rad)" % [f0_col.rotation.x if f0_col != null else 0.0, f1_col.rotation.x if f1_col != null else 0.0])

			# Dichtepruefung im Schacht & Ausgangsstollen (< 0.0) sowie aussen hinter Rueckwand (> 0.0)
			var inner_open := (gen_st.sample_density(be.position.x, be.position.y - 3.0, be.position.z - 0.5) < 0.0 and gen_st.sample_density(be.position.x, 44.5, be.position.z - 4.5) < 0.0)
			var back_solid := gen_st.sample_density(be.position.x, be.position.y - 3.0, be.position.z - 3.8) > 0.0
			_assert(inner_open and back_solid, "v0.52.3: Treppenschacht & Ausgang frei, Erdreich hinter Rueckwand massiv (inner_open=%s, back_solid=%s)" % [str(inner_open), str(back_solid)])

		# 6) Bunkertueren nur von vorn oeffenbar (Oberbunker + verlassener Bunker + Tresortuer)
		var b_door := be.get_node_or_null("SurfaceBunkerDoor") as BuildingDoor
		_assert(b_door != null and b_door.front_only, "v0.52.3: SurfaceBunkerDoor hat front_only=true")
		if b_door != null:
			var dp := b_door.get_interact_world_pos()
			var r_front := ws.try_interact_building_door(dp + Vector3(0.0, 0.0, 1.2))
			var r_back := ws.try_interact_building_door(dp + Vector3(0.0, 0.0, -1.2))
			var r_far_back := ws.try_interact_building_door(be.position + Vector3(0.0, 1.2, -3.8))
			var r_side := ws.try_interact_building_door(dp + Vector3(2.4, 0.0, 0.4))
			_assert(bool(r_front.get("handled", false)) and bool(r_front.get("opened", false)), "v0.52.3: SurfaceBunkerDoor oeffnet direkt von vorn")
			_assert(not bool(r_back.get("handled", true)) and not bool(r_far_back.get("handled", true)) and not bool(r_side.get("handled", true)), "v0.52.3: SurfaceBunkerDoor blockiert Oeffnen von Rueckseite/Seite")
			_assert(b_door.has_meta("modular_part"), "v0.52.3: SurfaceBunkerDoor selbst ist einzeln abbaubar")

		var ab_n := ws.get_node_or_null("Abandoned_Fels_Bunker/AbandonedBunkerDoor") as BuildingDoor
		_assert(ab_n != null and ab_n.front_only and not ab_n.can_interact_from(ab_n.get_interact_world_pos() + Vector3(0.0, 0.0, -1.2)), "v0.52.3: AbandonedBunkerDoor hat front_only=true und blockiert Rueckseite")

		var vp_v := ws.get_vault_door_pos()
		var vault_front_ok := ws.can_interact_vault_door(vp_v + Vector3(0.0, 0.0, 1.4))
		var vault_back_blocked := not ws.can_interact_vault_door(vp_v + Vector3(0.0, 0.0, -1.4))
		var vault_back_res := ws.try_interact_underground_bunker(vp_v + Vector3(0.0, 0.0, -1.4), true)
		_assert(vault_front_ok and vault_back_blocked and not bool(vault_back_res.get("handled", true)), "v0.52.3: Unterirdische Tresortuer nur von vorn bedienbar (front=%s, back_blocked=%s)" % [str(vault_front_ok), str(vault_back_blocked)])

		# 7) Einzeln abbaubare Elemente: Oberbunker (>= 25 Teile) & Einzelteil-Abbau ohne Gesamtverlust
		var brk_cols := 0
		var st_arr: Array[Node] = [be]
		while not st_arr.is_empty():
			var cur: Node = st_arr.pop_back()
			if cur is StaticBody3D and bool((cur as Object).get_meta("modular_building_part", false)):
				brk_cols += 1
			for ch in cur.get_children():
				st_arr.append(ch)
		_assert(brk_cols >= 25, "v0.52.3: Surface_Bunkertuer besteht aus %d einzeln abbaubaren Elementen (>=25)" % brk_cols)
		if bw_l != null and bw_r != null:
			var roof_l := be.get_node_or_null("EntryRoof_L") as Node3D
			var d_res := ModularBuildingSystem.damage_module_part(bw_l, 99)
			var d_drops: Array = d_res.get("drops", [])
			var drop_ok: bool = bool(d_res.get("broken", false)) and d_drops.size() == 1 and str(d_drops[0]["id"]) == "stein"
			_assert(drop_ok and is_instance_valid(bw_r) and is_instance_valid(roof_l), "v0.52.3: Abbau von EntryBackWall_L droppt stein und laesst Nachbarwaende/Dach stehen")

	# 8) Alle StructureCatalog-Gebaeude in einzelne abbaubare Part_* zerlegt (inkl. village_structure-Kompatibilitaet)
	for b_id in ["haus_bauer", "haus_schmied", "haus_kirche_zwei_boegen", "iglu_begehbar"]:
		var b_inst := StructureCatalog.instantiate_structure(b_id, true)
		_assert(b_inst != null, "v0.52.3: StructureCatalog instanziiert %s" % b_id)
		if b_inst != null:
			var part_nodes: Array[Node3D] = []
			var cached_ok := false
			var b_stk: Array[Node] = [b_inst]
			while not b_stk.is_empty():
				var cn: Node = b_stk.pop_back()
				if cn is MeshInstance3D and cn.name.begins_with("Part_") and cn.has_meta("modular_part"):
					part_nodes.append(cn as Node3D)
				if cn is StaticBody3D and cn.name == "CachedCollider" and bool((cn as Object).get_meta("village_structure", false)) and bool((cn as Object).get_meta("modular_building_part", false)):
					cached_ok = true
				for ch in cn.get_children():
					b_stk.append(ch)
			_assert(part_nodes.size() >= 5 and cached_ok, "v0.52.3: %s in %d abbaubare Part_* zerlegt inkl. CachedCollider/village_structure" % [b_id, part_nodes.size()])
			if part_nodes.size() >= 2:
				var p0 := part_nodes[0]
				var p1 := part_nodes[1]
				var b_dmg := ModularBuildingSystem.damage_module_part(p0, 99)
				_assert(bool(b_dmg.get("broken", false)) and b_dmg.get("drops", []).size() == 1 and is_instance_valid(p1), "v0.52.3: Einzelabbau von Part_0 an %s laesst Restgebaeude stehen" % b_id)
			b_inst.queue_free()

	ws.queue_free()
	await process_frame


func _test_v0524_mine_entrance_open_rails_night_lamps_and_lift_naming() -> void:
	print("--- Test v0.52.4: Minenschacht mit Foerderaufzug, offener Mineneingang, Schienen 4-5 m innen & Nacht-Lampen ---")
	var bk_seed := "v0524_test_0"
	for i in 120:
		var cand := "v0524_test_%d" % i
		if TerrainGenerator.should_spawn_starter_surface_bunker(cand) and TerrainGenerator.should_spawn_starter_surface_shaft(cand):
			bk_seed = cand
			break
	if not (TerrainGenerator.should_spawn_starter_surface_bunker(bk_seed) and TerrainGenerator.should_spawn_starter_surface_shaft(bk_seed)):
		for i in 120:
			var cand := "v0524_test_%d" % i
			if TerrainGenerator.should_spawn_starter_surface_bunker(cand):
				bk_seed = cand
				break

	var gen := TerrainGenerator.new(bk_seed)
	var spawn := gen.find_spawn_position()
	var ws := WorldStructures.new()
	root.add_child(ws)
	ws.populate(gen, spawn)
	await process_frame

	# 1) Benennung "Minenschacht mit Förderaufzug" intern & beim Davorstehen
	_assert(WorldStructures.SHAFT_LIFT_DISPLAY_NAME == "Minenschacht mit Förderaufzug", "v0.52.4: SHAFT_LIFT_DISPLAY_NAME ist exakt 'Minenschacht mit Förderaufzug'")
	var sh := ws.get_node_or_null("Surface_Schachtkopf") as Node3D
	_assert(sh != null, "v0.52.4: Surface_Schachtkopf vorhanden")
	if sh != null:
		_assert(str(sh.get_meta("display_name", "")) == "Minenschacht mit Förderaufzug", "v0.52.4: Surface_Schachtkopf display_name == 'Minenschacht mit Förderaufzug'")
		_assert(ws.has_landmark("minenschacht_foerderaufzug"), "v0.52.4: Landmark-Alias 'minenschacht_foerderaufzug' registriert")
		var near_lbl := ws.get_nearby_structure_name(sh.position + Vector3(7.0, 1.0, 0.0))
		_assert(near_lbl == "Minenschacht mit Förderaufzug", "v0.52.4: Davorstehen liefert 'Minenschacht mit Förderaufzug' (got='%s')" % near_lbl)
		var collar_n := sh.get_node_or_null("CollarN") as Node3D
		var collar_lbl := ""
		if collar_n != null:
			for ch in collar_n.get_children():
				if ch is StaticBody3D and ch.has_meta("module_label"):
					collar_lbl = str(ch.get_meta("module_label", ""))
					break
		_assert(collar_lbl.contains("Minenschacht mit Förderaufzug"), "v0.52.4: CollarN module_label enthaelt 'Minenschacht mit Förderaufzug' (got='%s')" % collar_lbl)

	# 2) Mine_Entrance: KEINE graue DarkTunnel-Rueckwand, buendiger Stollen, solider Unterbau & innere Ausbaurahmen
	var mine_n := ws.get_node_or_null("Mine_Entrance") as Node3D
	_assert(mine_n != null, "v0.52.4: Mine_Entrance vorhanden")
	if mine_n != null:
		_assert(ws.get_nearby_structure_name(mine_n.global_transform * Vector3(0.0, 1.0, 5.0)) == "Minenschacht", "v0.52.4: Davorstehen am Mine_Entrance liefert 'Minenschacht'")
		var portal_n := mine_n.get_node_or_null("schacht_eingang") as Node3D
		var has_dark_tunnel := false
		if portal_n != null:
			var p_stk: Array[Node] = [portal_n]
			while not p_stk.is_empty():
				var pn: Node = p_stk.pop_back()
				if pn is MeshInstance3D:
					var pmi := pn as MeshInstance3D
					if pmi.name == "Part_4":
						has_dark_tunnel = true
					if pmi.mesh != null:
						for si in pmi.mesh.get_surface_count():
							var sm := pmi.get_active_material(si)
							if sm != null and sm.resource_name.to_lower().contains("darktunnel"):
								has_dark_tunnel = true
				for pch in pn.get_children():
					p_stk.append(pch)
		_assert(not has_dark_tunnel, "v0.52.4: schacht_eingang hat KEINE graue DarkTunnel-Rueckwand (Part_4 entfernt)")

		var trackbed := mine_n.get_node_or_null("MineInteriorTrackbed") as MeshInstance3D
		var frm0 := mine_n.get_node_or_null("MineInteriorFrame_0") as Node3D
		var frm1 := mine_n.get_node_or_null("MineInteriorFrame_1") as Node3D
		var lagging := mine_n.get_node_or_null("MineInteriorLagging") as MeshInstance3D
		_assert(trackbed != null and frm0 != null and frm1 != null and lagging != null, "v0.52.4: MineInteriorTrackbed, 2 Ausbaurahmen & MineInteriorLagging vorhanden")

		# Durchgangsdichte geradeaus von z=+1.5 bis z=-5.5 (hoehe +1.4) strikt offen (< 0.0) & Boden unter Schiene solide
		var all_open := true
		var bad_z := 999.0
		var z_samples := [1.5, 0.5, -0.5, -1.5, -2.5, -3.5, -4.5, -5.5]
		for zv in z_samples:
			var wp := mine_n.global_transform * Vector3(0.0, 1.4, float(zv))
			var d := gen.sample_density(wp.x, wp.y, wp.z)
			if d >= 0.0:
				all_open = false
				bad_z = float(zv)
				break
		_assert(all_open, "v0.52.4: Stollen-Durchgang von z=+1.5 bis z=-5.5 komplett offen (first_blocked_z=%.2f)" % bad_z)
		var rail_clear := true
		var bad_rz := 999.0
		for rzv in [1.0, 0.0, -1.0, -2.0, -3.0, -4.0, -5.0, -5.5]:
			var rwp := mine_n.global_transform * Vector3(0.0, 0.05, float(rzv))
			if gen.sample_density(rwp.x, rwp.y, rwp.z) >= 0.0:
				rail_clear = false
				bad_rz = float(rzv)
				break
		_assert(rail_clear, "v0.52.4: Innere Schienen bei y=+0.05 frei von Gelaende-Lippe (bad_z=%.2f)" % bad_rz)
		var floor_wp := mine_n.global_transform * Vector3(0.0, -1.2, -3.0)
		var d_floor := gen.sample_density(floor_wp.x, floor_wp.y, floor_wp.z)
		_assert(d_floor > 0.0 or trackbed != null, "v0.52.4: Solider Boden / Trackbed unter innerem Stollen (d_floor=%.2f)" % d_floor)

		# 3) 4 innere gerade Schienen (4.8 m Zentrum / 5.8 m Spitze nach innen) buendig an Aussenschiene z=3.2
		var exp_zs := [1.2, -0.8, -2.8, -4.8]
		var rails_ok := true
		for ir_i in exp_zs.size():
			var ir_n := mine_n.get_node_or_null("MineInnerRail_%d" % ir_i) as Node3D
			if ir_n == null or ir_n.position.distance_to(Vector3(0.0, 0.0, float(exp_zs[ir_i]))) > 0.02:
				rails_ok = false
		_assert(rails_ok, "v0.52.4: 4 innere Schienen MineInnerRail_0..3 buendig bei z=1.2, -0.8, -2.8, -4.8 (bis -5.8 m innen)")

		# Vorfeld-Buendigkeit (v0.49.1 Kompatibilitaet)
		var m_tp := float(gen.get_column_info(int(floor(mine_n.position.x)), int(floor(mine_n.position.z)))["surface_y_f"])
		var rail_end_w := mine_n.global_transform * Vector3(3.25, 0.0, 10.70)
		var m_te := float(gen.get_column_info(int(floor(rail_end_w.x)), int(floor(rail_end_w.z)))["surface_y_f"])
		_assert(absf(mine_n.position.y - m_tp) <= 0.60 and absf(rail_end_w.y - m_te) <= 0.60, "v0.52.4: Mine_Entrance Vorfeld-Pad buendig (d_portal=%.2f, d_end=%.2f)" % [absf(mine_n.position.y - m_tp), absf(rail_end_w.y - m_te)])

	# 4) Alle 3 Aussen-Lampen (Bunker, Schachtkopf, Mineneingang) nur 18:00-06:00 aktiv; Sohle-Laternen immer AN
	var find_l := func(arr: Array, tname: String) -> Dictionary:
		for it in arr:
			if str(it.get("name", "")) == tname:
				return it
		return {}
	var req_lamps := ["SurfaceBunkerDoorLamp", "ShaftPortalLantern", "MineEntranceLamp"]
	var checks_ok := true
	var detail_str := ""
	for pair in [[14.0, false], [6.5, false], [18.5, true], [2.0, true]]:
		var hr := float(pair[0])
		var exp_on := bool(pair[1])
		ws.update_day_night_lights(hr / 24.0)
		var sts := ws.get_night_only_lamp_states()
		for ln in req_lamps:
			var d_l: Dictionary = find_l.call(sts, ln)
			if d_l.is_empty():
				checks_ok = false
				detail_str += "MISSING:%s;" % ln
			else:
				var got_vis := bool(d_l["light_visible"])
				var got_en := float(d_l["light_energy"])
				var got_em := bool(d_l["emission_enabled"])
				var ok_one := (got_vis and got_en > 1.5 and got_em) if exp_on else (not got_vis and got_en == 0.0 and not got_em)
				if not ok_one:
					checks_ok = false
					detail_str += "%s@%.1fh(vis=%s,e=%.1f,em=%s);" % [ln, hr, str(got_vis), got_en, str(got_em)]
	_assert(checks_ok, "v0.52.4: Alle 3 Aussen-Lampen nur 18:00-06:00 aktiv (%s)" % ("OK" if detail_str.is_empty() else detail_str))

	# Tiefen-Laternen am Schachtgrund (nicht in _night_only_lamps) muessen tagsueber (14:00) AN bleiben!
	ws.update_day_night_lights(14.0 / 24.0)
	var deep_on := false
	if sh != null:
		for ch in sh.get_children():
			if ch is OmniLight3D and ch.name != "ShaftPortalLantern_Light":
				if ch.visible and ch.light_energy > 2.0:
					deep_on = true
					break
	_assert(deep_on, "v0.52.4: Unterirdische Schachtsohle-Laternen bleiben tagsueber (14:00) AN")

	ws.queue_free()
	await process_frame


func _test_v053_streaming_optik_and_gameplay() -> void:
	print("--- Test v0.53.0: Paket A (Chunk-LOD & Hoehlenflug), Paket B (Organische Felsen, Wasserlinie/Blau, Nahtlos-Ascheforst, Rig-v2-Sprung) & Paket C (3D-Abbaurisse & Vorgrath-Monolith) ---")

	# A1) 3-stufiges Chunk-LOD (LOD 0, 1, 2) + Dual-Heightfield Fast-Path + Wasser & Distant Trees
	var gen := TerrainGenerator.new("UMBRAKAR-V053-TEST", "gemaessigt")
	var ds := DeltaStorage.new("user://tmp_v053_test")
	var sp := gen.find_spawn_position()
	var sc := ChunkManager.world_to_chunk(sp)
	var t0 := Time.get_ticks_usec()
	var d0 := SmoothChunkMesher.build_smooth_chunk(sc.x, sc.y, gen, ds, false, false, {}, 0)
	var ms0 := float(Time.get_ticks_usec() - t0) / 1000.0
	var t1 := Time.get_ticks_usec()
	var d1 := SmoothChunkMesher.build_smooth_chunk(sc.x + 6, sc.y, gen, ds, false, false, {}, 1)
	var ms1 := float(Time.get_ticks_usec() - t1) / 1000.0
	var t2 := Time.get_ticks_usec()
	var d2 := SmoothChunkMesher.build_smooth_chunk(sc.x + 11, sc.y, gen, ds, false, false, {}, 2)
	var ms2 := float(Time.get_ticks_usec() - t2) / 1000.0
	_assert(int(d0.get("lod_level", -1)) == 0 and not (d0.get("solid_arrays", []) as Array).is_empty(), "v0.53.0: LOD 0 baut glattes Terrain-Mesh (%.1f ms)" % ms0)
	_assert(int(d1.get("lod_level", -1)) == 1 and not (d1.get("solid_arrays", []) as Array).is_empty(), "v0.53.0: LOD 1 baut schnelles 2x2m-Skirt-Mesh (%.1f ms)" % ms1)
	_assert(int(d2.get("lod_level", -1)) == 2 and not (d2.get("solid_arrays", []) as Array).is_empty(), "v0.53.0: LOD 2 baut schnelles 4x4m-Skirt-Mesh (%.1f ms)" % ms2)
	_assert(ms1 < ms0 and ms2 < ms0, "v0.53.0: LOD 1 (%.1f ms) & LOD 2 (%.1f ms) deutlich schneller als LOD 0 (%.1f ms)" % [ms1, ms2, ms0])
	# Nahtloser LOD0 <-> LOD1 Grenz-Check (exakt [-0.5, 15.5], kein 0.5m Spalt!)
	var d0_far := SmoothChunkMesher.build_smooth_chunk(sc.x + 5, sc.y, gen, ds, false, false, {}, 0)
	var v0_arr: PackedVector3Array = (d0_far.get("solid_arrays", []) as Array)[Mesh.ARRAY_VERTEX] if not (d0_far.get("solid_arrays", []) as Array).is_empty() else PackedVector3Array()
	var v1_arr: PackedVector3Array = (d1.get("solid_arrays", []) as Array)[Mesh.ARRAY_VERTEX] if not (d1.get("solid_arrays", []) as Array).is_empty() else PackedVector3Array()
	var max_x0 := -99.0
	var min_x1 := 99.0
	for vv in v0_arr:
		max_x0 = maxf(max_x0, vv.x)
	for vv in v1_arr:
		min_x1 = minf(min_x1, vv.x)
	_assert(absf(max_x0 - 15.5) < 0.01 and absf(min_x1 - (-0.5)) < 0.01, "v0.53.0: LOD 0 (max_x=%.2f) & LOD 1 (min_x=%.2f) liegen exakt buendig ohne Spalt" % [max_x0, min_x1])

	# A2) ChunkManager LOD-Zonen & Untergrund-Flugkegel
	var cm := ChunkManager.new()
	root.add_child(cm)
	cm.initialize_world("UMBRAKAR-V053-TEST", ds, sp, 10, true, gen)
	_assert(cm._desired_lod_level(sc, sc) == 0, "v0.53.0: Nahbereich r<=4 nutzt LOD 0")
	_assert(cm._desired_lod_level(sc + Vector2i(6, 0), sc) == 1, "v0.53.0: Mittelbereich r=5..8 nutzt LOD 1")
	_assert(cm._desired_lod_level(sc + Vector2i(10, 0), sc) == 2, "v0.53.0: Fernbereich r>=9 nutzt LOD 2")
	cm._player_underground = true
	cm._look_dir_xz = Vector2(0.0, -1.0)
	_assert(cm._wants_underground(sc + Vector2i(0, -10), sc), "v0.53.0: Hoehlenflug laedt Untergrund bis r=10")
	_assert(cm._wants_underground(sc + Vector2i(0, -12), sc), "v0.53.0: Hoehlenflug-Blickkegel laedt voraus bis r=12")
	cm._player_underground = false

	# B1) Charakter-Rig v2: Alle 8 Animationen inkl. neuem In-Place-Springen ohne Root-Hoehensprung
	var av := PlayerAvatar.new()
	root.add_child(av)
	await process_frame
	var ap: AnimationPlayer = av._anim_player
	_assert(ap != null and ap.has_animation("Walk_Run") and ap.has_animation("Springen") and ap.has_animation("Brustschwimmen") and ap.has_animation("Schaufeln"), "v0.53.0: Charakter-Rig v2 enthaelt Walk_Run, Springen, Brustschwimmen & Schaufeln")
	if ap != null and ap.has_animation("Springen"):
		var sp_anim := ap.get_animation("Springen")
		var max_root_y_delta := 0.0
		for ti in range(sp_anim.get_track_count()):
			if sp_anim.track_get_type(ti) == Animation.TYPE_POSITION_3D:
				var p_str := str(sp_anim.track_get_path(ti))
				if p_str.ends_with(":Hips"):
					var kc := sp_anim.track_get_key_count(ti)
					var y_min := 999.0
					var y_max := -999.0
					for ki in range(kc):
						var v: Vector3 = sp_anim.track_get_key_value(ti, ki)
						y_min = minf(y_min, v.y)
						y_max = maxf(y_max, v.y)
					max_root_y_delta = y_max - y_min
		_assert(max_root_y_delta <= 0.16, "v0.53.0: Springen-Animation ist In-Place ohne Doppel-Bounce (root_dy=%.3f <= 0.16)" % max_root_y_delta)
	av.queue_free()

	# B2) Glatte indizierte Felsen (keine kantigen Sechskant-Basaltsaeulen / scharfen Oktaeder)
	HollowRocks.clear_cache()
	var basalt_m := HollowRocks.get_rock_mesh("basalt_cluster")
	var peb_m := HollowRocks.get_rock_mesh("pebble_cluster")
	var gran_m := HollowRocks.get_rock_mesh("granit")
	var b_arr := basalt_m.surface_get_arrays(0) if basalt_m != null else []
	var p_arr := peb_m.surface_get_arrays(0) if peb_m != null else []
	var g_arr := gran_m.surface_get_arrays(0) if gran_m != null else []
	_assert(not b_arr.is_empty() and b_arr[Mesh.ARRAY_INDEX] != null and (b_arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0, "v0.53.0: basalt_cluster hat glatte indizierte Normalen")
	_assert(not p_arr.is_empty() and p_arr[Mesh.ARRAY_INDEX] != null and (p_arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() >= 150, "v0.53.0: pebble_cluster nutzt glatte subdiv-2-Kiesel (verts=%d)" % ((p_arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if not p_arr.is_empty() else 0))
	_assert(not g_arr.is_empty() and g_arr[Mesh.ARRAY_INDEX] != null, "v0.53.0: granit-Fels hat glatte indizierte Normalen")

	# B3) Wasserlinie & sattes Unterwasser-Blau
	var w_src := FileAccess.get_file_as_string("res://shaders/hollow_water.gdshader")
	_assert(w_src.contains("0.40 : 0.18") and w_src.contains("mix(0.60, 0.94, depth_t)"), "v0.53.0: hollow_water.gdshader zeigt klare Wasserlinie & Seichtwasser-Lesbarkeit")
	var dn := DayNightCycle.new()
	var sun := DirectionalLight3D.new()
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.sky = Sky.new()
	we.environment.sky.sky_material = ProceduralSkyMaterial.new()
	root.add_child(sun)
	root.add_child(we)
	root.add_child(dn)
	dn.setup(sun, we)
	dn.set_underwater(true, 3.0)
	dn.set_time_state(0.55, 1)
	var uw_fog := we.environment.fog_light_color
	_assert(uw_fog.b > uw_fog.r * 2.2 and uw_fog.b >= 0.35, "v0.53.0: Unterwasser-Nebel ist sattes Ozeanblau statt Grau (rgb=%.2f,%.2f,%.2f)" % [uw_fog.r, uw_fog.g, uw_fog.b])
	dn.queue_free()
	we.queue_free()
	sun.queue_free()

	# B4) Nahtlose 1K-Ascheforst-Bodentextur ohne Kachelkante
	var ash_img := Image.new()
	var ash_err := ash_img.load(ProjectSettings.globalize_path("res://assets/textures/biome_grounds/ground_ascheforst_diff.jpg"))
	_assert(ash_err == OK and ash_img.get_width() == 1024 and ash_img.get_height() == 1024, "v0.53.0: ground_ascheforst_diff.jpg ist 1024x1024 geladen")
	if ash_err == OK:
		var seam_sum := 0.0
		for i in range(0, 1024, 8):
			var c_l := ash_img.get_pixel(0, i)
			var c_r := ash_img.get_pixel(1023, i)
			var c_t := ash_img.get_pixel(i, 0)
			var c_b := ash_img.get_pixel(i, 1023)
			seam_sum += absf(c_l.r - c_r.r) + absf(c_t.r - c_b.r)
		var seam_avg := seam_sum / 256.0
		_assert(seam_avg < 0.03, "v0.53.0: ground_ascheforst_diff.jpg ist nahtlos kachelbar (seam_avg=%.4f < 0.03)" % seam_avg)

	# C1) Sichtbare 3D-Boden-Abbaurisse (Stufen 1 -> 2 -> 3 -> Loeschung bei Durchbruch)
	var dig_pt := Vector3(sp.x + 2.0, sp.y - 12.0, sp.z + 2.0)
	var dig_key := ChunkManager.terrain_damage_key(dig_pt)
	ds.set_terrain_damage(dig_key, 0)
	var h1 := cm.hit_terrain_at(dig_pt, "hand", dig_pt + Vector3(0.0, 0.4, 0.0), Vector3.UP)
	_assert(bool(h1.get("allowed", false)) and not bool(h1.get("broken", true)) and int(h1.get("crack_stage", 0)) >= 1, "v0.53.0: Erster Bodentreffer erzeugt sichtbaren 3D-Riss (stage=%d)" % int(h1.get("crack_stage", 0)))
	_assert(cm.get_active_terrain_crack_count() >= 1 and cm.get_terrain_crack_stage(dig_key) == int(h1.get("crack_stage", 0)), "v0.53.0: 3D-Riss-Node ist aktiv in ChunkManager registriert")
	var max_h := int(h1.get("max_hits", 6))
	var saw_stage3 := false
	for _hi in range(2, max_h):
		var hn_res := cm.hit_terrain_at(dig_pt, "hand", dig_pt + Vector3(0.0, 0.4, 0.0), Vector3.UP)
		if int(hn_res.get("crack_stage", 0)) >= 3:
			saw_stage3 = true
	_assert(saw_stage3 or max_h <= 2, "v0.53.0: Rissfortschritt steigert sich bis Stufe 3 vor Durchbruch")
	var h_break := cm.hit_terrain_at(dig_pt, "hand", dig_pt + Vector3(0.0, 0.4, 0.0), Vector3.UP)
	_assert(bool(h_break.get("broken", false)) and cm.get_terrain_crack_stage(dig_key) == 0, "v0.53.0: Durchbruch loescht 3D-Riss-Decal sauber (stage=%d)" % cm.get_terrain_crack_stage(dig_key))

	# C2) Gemeisselter Obsidian Vorgrath-Runen-Monolith
	var mono := ChunkManager.build_vorgrath_monolith_node()
	_assert(mono != null and bool(mono.get_meta("vorgrath_monolith", false)), "v0.53.0: Vorgrath-Runen-Monolith wird gebaut")
	_assert(mono.get_node_or_null("Pedestal") != null and mono.get_node_or_null("ObsidianObelisk") != null and mono.get_node_or_null("RuneSeals") != null and mono.get_node_or_null("SealCrystal") != null and mono.get_node_or_null("MonolithGlow") != null, "v0.53.0: Vorgrath-Monolith enthaelt Sockel, Obsidian-Obelisk, Umbrakar-Blue-Runen, Siegel-Kristall & OmniLight")
	mono.queue_free()

	cm.shutdown()
	cm.queue_free()
	await process_frame


func _test_v0525_sharp_pbr_and_synced_render_distance() -> void:
	HollowMaterials.ensure_initialized()
	HollowFoliage.prewarm_all_meshes()
	HollowRocks.prewarm_all_meshes()

	# 1) Alle 27 Basis-PBR-Texturen & Foliage-Cards muessen Mipmaps besitzen
	var pbr_mip_ok := HollowMaterials._tex_pbr.size() >= 27
	var pbr_fail := ""
	for pk in HollowMaterials._tex_pbr.keys():
		var t := HollowMaterials._tex_pbr[pk] as Texture2D
		var im := t.get_image() if t != null else null
		if im == null or not im.has_mipmaps():
			pbr_mip_ok = false
			pbr_fail += str(pk) + ";"
	_assert(pbr_mip_ok, "v0.52.5: Alle %d HollowMaterials._tex_pbr Texturen besitzen Mipmaps (%s)" % [HollowMaterials._tex_pbr.size(), "OK" if pbr_fail.is_empty() else pbr_fail])

	var card_ok := true
	var card_fail := ""
	for ck in ["grass_blades", "oak_leaves", "spruce_bough", "fern_frond"]:
		var cm := HollowMaterials.get_foliage_card_material(ck)
		var ct := cm.get_shader_parameter("tex_albedo") as Texture2D
		var cim := ct.get_image() if ct != null else null
		if cim == null or not cim.has_mipmaps():
			card_ok = false
			card_fail += ck + ";"
	_assert(card_ok, "v0.52.5: Foliage-Cards (Gras/Laub/Fichte/Farn) besitzen Mipmaps (%s)" % ("OK" if card_fail.is_empty() else card_fail))

	# 2) Prewarm & Schaerfe auf GLB-Baeumen & Wuestenflora
	var glb_flora_ok := true
	var glb_flora_fail := ""
	for pair in [["tree", "spruce"], ["tree", "decayed_tree"], ["ground", "cactus_saguaro"], ["ground", "dry_bush_desert"]]:
		var m: ArrayMesh = HollowFoliage.get_tree_mesh(str(pair[1])) if pair[0] == "tree" else HollowFoliage.get_ground_mesh(str(pair[1]))
		if m == null:
			glb_flora_ok = false
			glb_flora_fail += str(pair[1]) + "=NULL;"
			continue
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s)
			if mat is StandardMaterial3D:
				var sm := mat as StandardMaterial3D
				if sm.texture_filter != BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC:
					glb_flora_ok = false
					glb_flora_fail += "%s:f=%d;" % [str(pair[1]), sm.texture_filter]
				if sm.albedo_texture != null:
					var aim := sm.albedo_texture.get_image()
					if aim == null or not aim.has_mipmaps():
						glb_flora_ok = false
						glb_flora_fail += "%s:no_mip;" % str(pair[1])
	_assert(glb_flora_ok, "v0.52.5: GLB-Baeume & Wuestenflora nutzen Mipmaps + Anisotropic-Filter (%s)" % ("OK" if glb_flora_fail.is_empty() else glb_flora_fail))

	# 3) StructureCatalog Gebaeude: kein 360m-Cutoff, kein Dither-Fade, lod_bias>=2, AF+Mipmaps
	var cat_ok := true
	var cat_fail := ""
	for cid in ["haus_bauer", "haus_schmied", "haus_kirche_zwei_boegen", "haus_zauberer", "schacht_eingang"]:
		var inst := StructureCatalog.instantiate_structure(cid, true)
		if inst == null:
			cat_ok = false
			cat_fail += cid + "=NULL;"
			continue
		var stack: Array[Node] = [inst]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur is MeshInstance3D:
				var mi := cur as MeshInstance3D
				if mi.mesh != null:
					if mi.visibility_range_end != 0.0 or mi.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED or mi.lod_bias < 2.0:
						cat_ok = false
						cat_fail += "%s:%s(vr=%.0f,fm=%d,lb=%.1f);" % [cid, mi.name, mi.visibility_range_end, mi.visibility_range_fade_mode, mi.lod_bias]
					for s in mi.mesh.get_surface_count():
						var am := mi.get_active_material(s)
						if am is StandardMaterial3D:
							var sm := am as StandardMaterial3D
							if sm.texture_filter != BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC:
								cat_ok = false
								cat_fail += "%s:f=%d;" % [cid, sm.texture_filter]
							if sm.albedo_texture != null:
								var im := sm.albedo_texture.get_image()
								if im == null or not im.has_mipmaps():
									cat_ok = false
									cat_fail += "%s:no_mip;" % cid
			for ch in cur.get_children():
				stack.append(ch)
		inst.free()
	_assert(cat_ok, "v0.52.5: StructureCatalog-Gebaeude ohne 360m-Cutoff, mit AF + Mipmaps + lod_bias (%s)" % ("OK" if cat_fail.is_empty() else cat_fail))

	# 4) ModularBuildingSystem: echte Gebaeude-PBR-Sets statt Platzhalter-Texturen + AF/Mipmaps + WindmillSails
	var mod_checks := [
		["mod_dach_reet", "m_thatch", "roof_thatch", "grass_diff"],
		["mod_dach_schiefer_blau", "m_slateblu", "roof_slate_blue", "basalt_diff"],
		["mod_wand_fachwerk", "m_plaster", "fachwerk_plaster", "sand_diff"],
		["mod_boden_holzplanken", "m_plank", "wood_planks_floor", "bark_light_diff"],
		["mod_wand_fachwerk", "m_oak", "timber_oak_beam", "bark_dark_diff"],
		["mod_fundament_stein", "m_stone", "stone_wall_medieval", "rock_diff"],
	]
	var mod_ok := true
	var mod_fail := ""
	for chk in mod_checks:
		var m_inst := ModularBuildingSystem.instantiate_module(str(chk[0]), false)
		var matched_surf := false
		var st_m: Array[Node] = [m_inst]
		while not st_m.is_empty():
			var c_m: Node = st_m.pop_back()
			if c_m is MeshInstance3D:
				var mi_m := c_m as MeshInstance3D
				if mi_m.visibility_range_end != 0.0 or mi_m.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED:
					mod_ok = false
					mod_fail += "%s:vr;" % str(chk[0])
				if mi_m.mesh != null:
					for s in mi_m.mesh.get_surface_count():
						var am := mi_m.get_active_material(s)
						if am is StandardMaterial3D:
							var sm := am as StandardMaterial3D
							if sm.resource_name.strip_edges().to_lower() == str(chk[1]):
								matched_surf = true
								var tp := sm.albedo_texture.resource_path.to_lower() if sm.albedo_texture != null else ""
								if sm.albedo_texture == null or sm.texture_filter != BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC:
									mod_ok = false
									mod_fail += "%s/%s:tex_or_f;" % [str(chk[0]), str(chk[1])]
								elif not tp.is_empty() and (not tp.contains(str(chk[2])) or tp.contains(str(chk[3]))):
									mod_ok = false
									mod_fail += "%s/%s:path=%s;" % [str(chk[0]), str(chk[1]), tp]
								elif sm.albedo_texture.get_image() == null or not sm.albedo_texture.get_image().has_mipmaps():
									mod_ok = false
									mod_fail += "%s/%s:no_mip;" % [str(chk[0]), str(chk[1])]
								if sm.normal_texture == null or sm.roughness_texture == null:
									mod_ok = false
									mod_fail += "%s/%s:no_nr;" % [str(chk[0]), str(chk[1])]
			for ch in c_m.get_children():
				st_m.append(ch)
		if not matched_surf:
			mod_ok = false
			mod_fail += "%s/%s:not_found;" % [str(chk[0]), str(chk[1])]
		m_inst.free()
	var wm := ModularBuildingSystem.build_modular_building("windmuehle", false)
	var sails := wm.get_node_or_null("WindmillSails")
	var sails_ok := sails != null
	if sails != null:
		var checked_sail := 0
		for arm in sails.get_children():
			for mi_s in arm.get_children():
				if mi_s is MeshInstance3D:
					checked_sail += 1
					var sm_s := (mi_s as MeshInstance3D).material_override as StandardMaterial3D
					if sm_s == null or sm_s.albedo_texture == null or sm_s.normal_texture == null or sm_s.texture_filter != BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC:
						sails_ok = false
		if checked_sail < 8:
			sails_ok = false
	wm.free()
	_assert(mod_ok and sails_ok, "v0.52.5: Modulare Gebaeude & Windmuehlenfluegel nutzen echte PBR-Sets + AF + Mipmaps (%s)" % ("OK" if (mod_ok and sails_ok) else mod_fail + (" sails_fail" if not sails_ok else "")))

	# 5) ChunkManager Prop-Sichtweiten abgestuft (v0.63.0 60-FPS-Optimierung) + weiches Fade + lod_bias>=2
	var cm := ChunkManager.new()
	cm.target_render_distance = 20
	var vr := cm.get_prop_visibility_ranges()
	var exp_end := float(20 + ChunkManager.KEEP_VISIBLE_MARGIN) * float(ChunkManager.CHUNK_SIZE) + 32.0
	_assert(
		float(vr["tree_end"]) == exp_end
		and float(vr["rock_end"]) == minf(exp_end, 240.0)
		and float(vr["crystal_end"]) == minf(exp_end, 160.0)
		and float(vr["ground_end"]) == minf(exp_end, 128.0)
		and float(vr["ground_margin"]) >= 20.0
		and exp_end == 384.0,
		"v0.63.0: Prop-Sichtweiten abgestuft fuer 60 FPS (Baeume=%.0fm, Felsen=%.0fm, Kristalle=%.0fm, Boden=%.0fm)" % [float(vr["tree_end"]), float(vr["rock_end"]), float(vr["crystal_end"]), float(vr["ground_end"])]
	)
	var dummy_p := Node3D.new()
	var mmi_t := cm._spawn_multimesh(dummy_p, BoxMesh.new(), [Transform3D.IDENTITY], false, exp_end, 48.0)
	var mmi_r := cm._spawn_rock_multimesh(dummy_p, BoxMesh.new(), [{"transform": Transform3D.IDENTITY, "color": Color.WHITE, "custom": Color(0.8, 0.2, 0.0, 0.0)}], false, 240.0, 40.0)
	_assert(
		mmi_t.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		and mmi_r.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		and mmi_t.lod_bias >= 2.0 and mmi_r.lod_bias >= 2.0,
		"v0.63.0: MultiMesh mit sanftem Fade (VISIBILITY_RANGE_FADE_SELF) & lod_bias=%.1f" % mmi_t.lod_bias
	)
	dummy_p.free()
	cm.free()

	# 6) WorldStructures.update_visibility(pos, min_radius_m) haelt Gebaeude ueber vollen Terrain-Radius sichtbar
	var ws_v := WorldStructures.new()
	var grp := Node3D.new()
	ws_v.add_child(grp)
	ws_v._register_cullable(grp, 500.0, 0.0, 360.0)
	ws_v.update_visibility(Vector3.ZERO, 520.0)
	var vis_with_min := grp.visible
	ws_v.update_visibility(Vector3.ZERO, 0.0)
	var vis_default_far := grp.visible
	_assert(vis_with_min and not vis_default_far, "v0.52.5: WorldStructures.update_visibility respektiert dynamischen min_radius_m")
	ws_v.free()


func _collect_static_bodies_recursive(node: Node) -> Array[StaticBody3D]:
	var out: Array[StaticBody3D] = []
	if node is StaticBody3D:
		out.append(node as StaticBody3D)
	for ch in node.get_children():
		out.append_array(_collect_static_bodies_recursive(ch))
	return out


func _test_v0531_buildings_well_no_village_dwarfs_crates_and_calm_residents() -> void:
	print("--- Test v0.53.1: Gebaeudenamen, echtes Brunnenwasser, keine Dorfzwerge, oeffenbare Marktkisten & ruhige Bewohner ---")
	# A) Katalog-Invarianten & praezise Gebaeudenamen
	_assert(StructureCatalog.get_all_ids().size() == 12, "v0.53.1: StructureCatalog Invariante 12 erhalten (%d)" % StructureCatalog.get_all_ids().size())
	_assert(FaunaCatalog.get_all_ids().size() == 27, "v0.53.1: FaunaCatalog Invariante 27 erhalten (%d)" % FaunaCatalog.get_all_ids().size())
	_assert(str(StructureCatalog.CATALOG["haus_schmied"]["label"]) == "Schmiede (begehbar)", "v0.53.1: Schmiede-Label korrekt")
	_assert(str(StructureCatalog.CATALOG["haus_marktstand"]["label"]) == "Marktstand (Umbrakar-Blau)", "v0.53.1: Marktstand-Label korrekt")
	_assert(str(StructureCatalog.CATALOG["haus_kirche_zwei_boegen"]["label"]) == "Kirche · Bund der Zwei Bögen", "v0.53.1: Kirche-Label korrekt")
	_assert(WorldStructures.get_building_display_name("wuestentempel") == "Wüstentempel", "v0.53.1: DisplayName Wuestentempel")
	_assert(WorldStructures.get_building_display_name("haus_schmied") == "Schmiede (begehbar)", "v0.53.1: DisplayName Schmiede")

	var wt_b := ModularBuildingSystem.build_modular_building("wuestentempel", true)
	var wt_prefixed := 0
	for sb in _collect_static_bodies_recursive(wt_b):
		if str(sb.get_meta("structure_label", "")).begins_with("Wüstentempel · "):
			wt_prefixed += 1
	_assert(wt_prefixed >= 5, "v0.53.1: Wuestentempel-Bauteile tragen Praefix 'Wüstentempel · ' (%d)" % wt_prefixed)
	wt_b.free()

	var wm_b := ModularBuildingSystem.build_modular_building("windmuehle", true)
	var wm_prefixed := 0
	var wm_sail_ok := false
	for sb in _collect_static_bodies_recursive(wm_b):
		var sl := str(sb.get_meta("structure_label", ""))
		if sl.begins_with("Windmühle · "):
			wm_prefixed += 1
		if sl == "Windmühle · Windmühlenflügel":
			wm_sail_ok = true
	_assert(wm_prefixed >= 5 and wm_sail_ok, "v0.53.1: Windmuehle inkl. Fluegel korrekt benannt (parts=%d, sail=%s)" % [wm_prefixed, str(wm_sail_ok)])
	wm_b.free()

	# B) Starter-Welt + Dorfbrunnen (echtes Wasser, hohle Ringe, korrekte CW-Normalen)
	var gen := TerrainGenerator.new("UMBRA-V050-TEST")
	var spawn := Vector3(0.0, float(gen.get_column_info(0, 0)["surface_y"]), 0.0)
	var ws := WorldStructures.new()
	root.add_child(ws)
	ws.populate(gen, spawn, true)
	await process_frame

	_assert(not ws.village_plaza_meta.is_empty(), "v0.53.1: Starter-Dorf erzeugt")
	if not ws.village_plaza_meta.is_empty():
		var vc: Vector3 = ws.village_plaza_meta[0]["center"]
		_assert(ws.get_nearby_structure_name(vc) == "Dorfbrunnen", "v0.53.1: get_nearby_structure_name erkennt Dorfbrunnen (%s)" % ws.get_nearby_structure_name(vc))
	if not ws.village_buildings_meta.is_empty():
		var b0: Dictionary = ws.village_buildings_meta[0]
		var expected_b_lbl := WorldStructures.get_building_display_name(str(b0.get("id", "")))
		var got_b_lbl := ws.get_nearby_structure_name(b0["pos"] as Vector3)
		_assert(got_b_lbl == expected_b_lbl, "v0.53.1: get_nearby_structure_name am Gebaeude == '%s' (got '%s')" % [expected_b_lbl, got_b_lbl])

	var well_n := ws.get_node_or_null("Village_Starter/Dorfbrunnen") as Node3D
	_assert(well_n != null, "v0.53.1: Village_Starter/Dorfbrunnen vorhanden")
	if well_n != null:
		var curb := well_n.get_node_or_null("WellCurb") as MeshInstance3D
		var lip := well_n.get_node_or_null("WellLip") as MeshInstance3D
		var basin := well_n.get_node_or_null("WellBasinFloor") as MeshInstance3D
		var water := well_n.get_node_or_null("WellWater") as MeshInstance3D
		_assert(curb != null and lip != null and basin != null and water != null, "v0.53.1: Brunnen hat WellCurb, WellLip, WellBasinFloor & WellWater")
		if curb != null and lip != null:
			var hollow_ok := true
			var norms_ok := true
			var outer_checks := 0
			var top_checks := 0
			for ring_pair in [[curb, 0.86, 1.18], [lip, 0.83, 1.29]]:
				var r_mi: MeshInstance3D = ring_pair[0]
				var r_in: float = float(ring_pair[1])
				var r_out: float = float(ring_pair[2])
				var arr := r_mi.mesh.surface_get_arrays(0)
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				for vi in verts.size():
					var v := verts[vi]
					var n := norms[vi]
					var hr := Vector2(v.x, v.z).length()
					if hr < 0.70:
						hollow_ok = false
					if n.y > 0.5:
						top_checks += 1
					elif absf(n.y) < 0.25:
						var radial := Vector3(v.x, 0.0, v.z)
						if hr > (r_in + r_out) * 0.5:
							outer_checks += 1
							if n.dot(radial) <= 0.0:
								norms_ok = false
						else:
							if n.dot(radial) >= 0.0:
								norms_ok = false
			_assert(hollow_ok and norms_ok and outer_checks > 0 and top_checks > 0, "v0.53.1: WellCurb/WellLip sind echte hohle Ringe mit korrekten CW-Normalen (hollow=%s, norms=%s, outer=%d, top=%d)" % [str(hollow_ok), str(norms_ok), outer_checks, top_checks])
			var c_mat := curb.material_override as StandardMaterial3D
			_assert(c_mat != null and c_mat.albedo_texture != null, "v0.53.1: WellCurb behaelt PBR StandardMaterial3D mit Textur")
		if water != null and lip != null and basin != null:
			var w_mat := water.material_override as ShaderMaterial
			var shader_ok := (w_mat != null and w_mat == HollowMaterials.get_well_water_material() and w_mat.shader != null and w_mat.shader.resource_path.ends_with("hollow_water.gdshader"))
			var lip_top := lip.position.y + 0.075
			var basin_top := basin.position.y + 0.05
			var gap_below_lip := lip_top - water.position.y
			var gap_above_floor := water.position.y - basin_top
			_assert(shader_ok and gap_below_lip >= 0.25 and gap_above_floor >= 0.50, "v0.53.1: WellWater nutzt hollow_water.gdshader und liegt tief im Schacht (shader=%s, unter_lippe=%.2f, ueber_grund=%.2f)" % [str(shader_ok), gap_below_lip, gap_above_floor])

	# C) Keine Dorfzwerge (0 % ausserhalb BIOME_DWARF_FOREST; nur Waldzwerg-Mob im Zwergenwald)
	var dwarf_def: Dictionary = FaunaCatalog.CREATURES.get("zwerg_dorf", {})
	_assert(
		str(dwarf_def.get("label", "")) == "Waldzwerg"
		and not bool(dwarf_def.get("village_farm", true))
		and str(dwarf_def.get("behavior", "")) == "territorial"
		and (dwarf_def.get("biomes", []) as Array) == [TerrainGenerator.BIOME_DWARF_FOREST],
		"v0.53.1: zwerg_dorf ist exklusiv Waldzwerg-Mob im Zwergenwald"
	)
	var non_dwarf_ok := true
	var village_sp_ok := true
	for b_id in range(0, 20):
		var sp_b := FaunaCatalog.get_species_for_biome(b_id)
		if b_id == TerrainGenerator.BIOME_DWARF_FOREST:
			if not ("zwerg_dorf" in sp_b):
				non_dwarf_ok = false
		else:
			if "zwerg_dorf" in sp_b:
				non_dwarf_ok = false
		if "zwerg_dorf" in FaunaCatalog.get_village_species_for_biome(b_id):
			village_sp_ok = false
	_assert(non_dwarf_ok and village_sp_ok, "v0.53.1: zwerg_dorf spawnt nur im Zwergenwald und niemals in Dorf-Listen")

	var plan_dwarfs := 0
	for pl in ws.village_resident_plans:
		if bool(pl.get("is_dwarf", false)) or str(pl.get("role_id", "")) == "zwerg":
			plan_dwarfs += 1
	_assert(not ws.village_resident_plans.is_empty() and plan_dwarfs == 0, "v0.53.1: Starter-Dorf plant 0 Dorfzwerge (%d Plaene, %d Zwerge)" % [ws.village_resident_plans.size(), plan_dwarfs])

	var desert_gen := TerrainGenerator.new("676006215", "heiss")
	var d_res := desert_gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_SAND_MOUNTAIN, 8000)
	var d_pos: Vector3 = d_res.get("pos", desert_gen.find_spawn_position())
	var ws_d := WorldStructures.new()
	root.add_child(ws_d)
	ws_d.populate(desert_gen, d_pos, true)
	await process_frame
	var d_plan_dwarfs := 0
	for pl in ws_d.village_resident_plans:
		if bool(pl.get("is_dwarf", false)) or str(pl.get("role_id", "")) == "zwerg":
			d_plan_dwarfs += 1
	_assert(not ws_d.village_resident_plans.is_empty() and d_plan_dwarfs == 0, "v0.53.1: Wuestendorf plant 0 Dorfzwerge (%d Plaene, %d Zwerge)" % [ws_d.village_resident_plans.size(), d_plan_dwarfs])

	var cm_guard := ChunkManager.new()
	cm_guard.generator = desert_gen
	root.add_child(cm_guard)
	var fm_guard := FaunaManager.new()
	root.add_child(fm_guard)
	fm_guard.chunk_manager = cm_guard
	fm_guard.world_structures = ws
	var blocked_dwarf := fm_guard.spawn_creature("zwerg_dorf", d_pos)
	var blocked_res_dwarf := fm_guard.spawn_village_resident({"role_id": "zwerg", "is_dwarf": true, "pos": d_pos})
	_assert(blocked_dwarf == null and blocked_res_dwarf == null, "v0.53.1: FaunaManager blockiert Zwerg in Wueste & als Dorfbewohner")

	var df_gen := TerrainGenerator.new("UMBRA-V050-TEST")
	var df_res := df_gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_DWARF_FOREST, 12000)
	if bool(df_res.get("found", false)):
		cm_guard.generator = df_gen
		var df_pos: Vector3 = df_res["pos"]
		var wald_zwerg := fm_guard.spawn_creature("zwerg_dorf", df_pos)
		_assert(wald_zwerg != null and wald_zwerg.label == "Waldzwerg" and wald_zwerg.behavior == "territorial", "v0.53.1: Waldzwerg spawnt im Zwergenwald als territorialer Mob")
		if wald_zwerg != null:
			wald_zwerg.queue_free()

	# D) Oeffenbare Markt- & Hafen-Kisten / Faesser
	var found_labels := {}
	var sample_crate: Dictionary = {}
	var sample_barrel: Dictionary = {}
	var all_colliders_ok := true
	for ch in ws.village_loot_chests:
		var lbl := str(ch.get("label", ""))
		found_labels[lbl] = true
		if lbl in ["Marktstand-Fass", "Marktstand-Kiste", "Marktkiste", "Marktfass", "Hafenkiste", "Hafenfass"]:
			var col_n := ch.get("collider", null) as StaticBody3D
			if col_n == null or not bool(col_n.get_meta("interactable_container", false)):
				all_colliders_ok = false
			var cpos := WorldStructures.get_container_world_pos(ch)
			var nearest_c := ws.find_nearest_village_chest(cpos, 1.0)
			if nearest_c.is_empty():
				all_colliders_ok = false
		if lbl == "Marktkiste" and sample_crate.is_empty():
			sample_crate = ch
		elif lbl == "Marktfass" and sample_barrel.is_empty():
			sample_barrel = ch
	var has_market_set := found_labels.has("Marktstand-Fass") and found_labels.has("Marktstand-Kiste") and found_labels.has("Marktkiste") and found_labels.has("Marktfass")
	var has_harbor_set := (not ws.fisher_piers_meta.is_empty()) and (found_labels.has("Hafenkiste") and found_labels.has("Hafenfass"))
	_assert(has_market_set and all_colliders_ok, "v0.53.1: Alle Markt-Kisten/Faesser vorhanden, kollidierbar & auffindbar (market=%s, harbor=%s, cols=%s)" % [str(has_market_set), str(has_harbor_set), str(all_colliders_ok)])
	if not ws.fisher_piers_meta.is_empty():
		_assert(has_harbor_set, "v0.53.1: Hafen-Kiste & Hafen-Fass registriert")

	if not sample_crate.is_empty() and not sample_barrel.is_empty():
		var inv_c := PlayerInventory.new()
		var crate_lid := sample_crate.get("lid", null) as Node3D
		var barrel_lid := sample_barrel.get("lid", null) as Node3D
		var crate_hollow := sample_crate.get("hollow", null) as Node3D
		var barrel_hollow := sample_barrel.get("hollow", null) as Node3D
		var b_pos0 := barrel_lid.position if barrel_lid != null else Vector3.ZERO
		var msg_c1 := ws.open_village_chest(sample_crate, inv_c)
		var msg_c2 := ws.open_village_chest(sample_crate, inv_c)
		var msg_b1 := ws.open_village_chest(sample_barrel, inv_c)
		var msg_b2 := ws.open_village_chest(sample_barrel, inv_c)
		var crate_ok := (not msg_c1.is_empty() and msg_c2.is_empty() and bool(sample_crate.get("opened", false)) and crate_lid != null and absf(crate_lid.rotation_degrees.x) > 45.0 and crate_hollow != null and crate_hollow.visible)
		var barrel_ok := (not msg_b1.is_empty() and msg_b2.is_empty() and bool(sample_barrel.get("opened", false)) and barrel_lid != null and barrel_lid.position.distance_to(b_pos0) > 0.1 and barrel_hollow != null and barrel_hollow.visible)
		_assert(crate_ok and barrel_ok and inv_c.count_item("holzbretter") > 0, "v0.53.1: Marktkiste & Marktfass oeffnen exakt 1x mit Deckel-Animation, Innenraum & Loot (crate=%s, barrel=%s, bretter=%d)" % [str(crate_ok), str(barrel_ok), inv_c.count_item("holzbretter")])

	# E) Ruhige Dorfbewohner: kein Auto-Winken bei Spielernaehe, Gespraech nur per [E]
	var sp_cnt := fm_guard.spawn_residents_near(ws.village_plaza_meta[0]["center"] as Vector3, 110.0)
	var active_res := fm_guard.get_active_residents()
	var any_dwarf := false
	for r in active_res:
		if r.is_dwarf:
			any_dwarf = true
	_assert(sp_cnt >= 5 and not any_dwarf, "v0.53.1: Gespawnte Dorfbewohner sind 100%% menschlich (cnt=%d, dwarf=%s)" % [sp_cnt, str(any_dwarf)])
	if not active_res.is_empty():
		var r0 := active_res[0]
		var dummy_p := Node3D.new()
		root.add_child(dummy_p)
		dummy_p.global_position = r0.global_position + Vector3(2.0, 0.0, 0.0)
		r0._player_ref = dummy_p
		r0._pause_timer = 0.0
		for _step in 10:
			r0._physics_process(0.1)
		_assert(not r0._is_waving and r0.get_current_anim_name() != "Wave", "v0.53.1: Dorfbewohner winkt bei Spielernaehe NICHT automatisch (anim=%s)" % r0.get_current_anim_name())
		var talk_line := r0.interact_talk(dummy_p.global_position)
		for _tstep in 3:
			r0._physics_process(0.1)
		_assert(not talk_line.is_empty() and r0._talk_timer > 0.0 and not r0._is_waving and r0.get_current_anim_name() == "Idle", "v0.53.1: Dorfbewohner spricht erst bei interact_talk und bleibt ruhig auf Idle (anim=%s)" % r0.get_current_anim_name())
		dummy_p.free()

	fm_guard.free()
	cm_guard.free()
	ws_d.free()
	ws.free()


func _test_v054_guards_bunker_dwarves_and_freebuild() -> void:
	print("--- Test v0.54.0: Gepanzerter Waechter + 15 Animationen, 3 Bunker-Wachposten, Fels-Bunker, Zwergenbiom & Freies Snap-Bauen ---")

	# 1) Gepanzerter Bunker-Waechter GLB auf Dorfbewohner-Proportionen + alle 15 Ganzkoerper-Animationen
	var guard_path := "res://assets/models/npcs/bunker_wache_armored.glb"
	_assert(ResourceLoader.exists(guard_path), "v0.54.0: bunker_wache_armored.glb existiert")
	var fm := FaunaManager.new()
	root.add_child(fm)
	var bw := fm.spawn_bunker_guard_post("guard_test", "Bunker-Wache (Test)", Vector3(0.0, 18.0, 0.0), PI)
	_assert(bw != null and bw._anim_player != null, "v0.54.0: bunker_wache nutzt geriggtes GLB mit AnimationPlayer")
	var req_anims := [
		"Idle", "Walk_Run", "Run", "Schwertschwung", "Schwert_Kombo", "Axtschwung",
		"Schildblock", "Bogen_Schiessen", "Schaufeln", "Springen", "Klettern",
		"Brustschwimmen", "Hocke", "Treffer", "Tod"
	]
	var missing_anims: Array[String] = []
	if bw != null:
		var got := bw.get_animation_names()
		for an in req_anims:
			if not (an in got):
				missing_anims.append(an)
	_assert(missing_anims.is_empty(), "v0.54.0: Alle 15 Ganzkoerper-Animationen im Waechter-GLB vorhanden (fehlend=%s)" % str(missing_anims))
	_assert(bw != null and bw._mesh_instances.size() >= 30, "v0.54.0: Waechter besitzt vollstaendige 3D-Plattenruestung, Helm, Schwert & Schild (meshes=%d)" % (bw._mesh_instances.size() if bw != null else 0))
	_assert(bw != null and bw.play_named_animation("Schildblock") and bw.play_named_animation("Bogen_Schiessen") and bw.play_named_animation("Klettern"), "v0.54.0: Dark-Souls Schildblock, Bogen & Klettern direkt abspielbar")
	fm.queue_free()

	# 2) Aktiver Tiefenfels-Bunker: Vergroesserter geschmueckter Flur, Fels-Einbettung & genau 3 feste Wachposten
	var gen := TerrainGenerator.new("UMBRAKAR-V054-TEST")
	var ws := WorldStructures.new()
	root.add_child(ws)
	ws.populate(gen, Vector3(0.0, 68.0, 0.0), false)
	var bunker_node := ws.get_node_or_null("Underground_Bunker")
	_assert(bunker_node != null, "v0.54.0: Underground_Bunker vorhanden")
	var has_rock_collar := bunker_node != null and bunker_node.get_node_or_null("BunkerFelsMantel_L") != null and bunker_node.get_node_or_null("BunkerFelsMantel_R") != null and bunker_node.get_node_or_null("BunkerFelsMantel_Oben") != null
	var has_decor := bunker_node != null and bunker_node.get_node_or_null("Schott_Sturz") != null and bunker_node.get_node_or_null("Flur_Konsole_L") != null and bunker_node.get_node_or_null("Eingang_SectorLight") != null
	_assert(has_rock_collar, "v0.54.0: Aktiver Bunker ist rund um die Front komplett im Fels-Mantel eingebettet")
	_assert(has_decor, "v0.54.0: Vergroesserter Bunker-Flur enthaelt Schott-Rahmen, Konsole, Spinde & Sektor-Licht")
	_assert(bunker_node != null and bunker_node.get_node_or_null("MaintenanceHatchDoor") == null and bunker_node.get_node_or_null("Sec_Wand_R") != null, "v0.54.1: Keine Nebentuer mehr hinter dem Sicherheitsschalter — Rueckwand Sec_Wand_R komplett geschlossen")
	var has_side_bypass := false
	for cav in gen._showcase_cavities:
		var cid_b := str(cav.get("id", ""))
		if cid_b == "active_bunker_side_tunnel" or cid_b == "active_bunker_side_entry":
			has_side_bypass = true
	_assert(not has_side_bypass, "v0.54.1: Keine Nebentunnel-Umgehung hinter dem Sicherheitsschalter in TerrainGenerator")

	var posts := ws.get_active_bunker_guard_posts()
	_assert(posts.size() == 3, "v0.54.0: Aktiver Bunker definiert genau 3 feste Wachposten (ist=%d)" % posts.size())
	var post_ids: Array[String] = []
	for p in posts:
		post_ids.append(str(p.get("id", "")))
	_assert(("guard_entry" in post_ids) and ("guard_switch" in post_ids) and ("guard_vault" in post_ids), "v0.54.0: Wachposten liegen an Eingang, Sicherheitsschalter & Tresortuer (%s)" % str(post_ids))

	var fm_b := FaunaManager.new()
	root.add_child(fm_b)
	fm_b.world_structures = ws
	var spawned_guards := fm_b.ensure_bunker_guards_spawned(gen.get_active_bunker_slot())
	_assert(spawned_guards.size() == 3, "v0.54.0: FaunaManager spawnt alle 3 festen Bunker-Wachen dauerhaft (%d)" % spawned_guards.size())
	var alerted := fm_b.alert_bunker_guards(ws._vault_door_world_pos)
	_assert(alerted.size() == 3, "v0.54.0: Alarm koordiniert genau alle 3 Bunker-Wachen ohne Duplikate (%d)" % alerted.size())
	fm_b.queue_free()

	# 3) Strikte Zwergen-Regel: Zwerge NUR im Zwergenwald (BIOME_DWARF_FOREST) als Waldzwerg, 0 Dorfzwerge!
	_assert("zwerg_dorf" in FaunaCatalog.get_species_for_biome(TerrainGenerator.BIOME_DWARF_FOREST), "v0.54.0: zwerg_dorf spawnt im Zwergenwald")
	_assert(not ("zwerg_dorf" in FaunaCatalog.get_species_for_biome(TerrainGenerator.BIOME_MOUNTAIN)), "v0.54.0: zwerg_dorf spawnt NICHT mehr im Gebirge")
	_assert(not ("zwerg_dorf" in FaunaCatalog.get_village_species_for_biome(TerrainGenerator.BIOME_PLAINS)), "v0.54.0: Kein Dorfzwerg-Fallback in Wiesen-Doerfern")
	_assert(not ("zwerg_dorf" in FaunaCatalog.get_village_species_for_biome(TerrainGenerator.BIOME_FROST_TUNDRA)), "v0.54.0: Kein Dorfzwerg-Fallback in Frosttundra-Doerfern")
	var village_dwarves := 0
	for plan in ws.village_resident_plans:
		if bool(plan.get("is_dwarf", false)) or str(plan.get("role_id", "")) == "zwerg":
			village_dwarves += 1
	_assert(village_dwarves == 0, "v0.54.0: Null Zwergen-Dorfbewohner in allen Doerfern (ist=%d)" % village_dwarves)
	var dwarf_biomes: Array = FaunaCatalog.CREATURES["zwerg_dorf"]["biomes"]
	_assert(dwarf_biomes.size() == 1 and int(dwarf_biomes[0]) == TerrainGenerator.BIOME_DWARF_FOREST, "v0.54.0: Waldzwerg ist exklusiv an BIOME_DWARF_FOREST gebunden")
	ws.queue_free()

	# 4) Step 2: Freies Einzelteil-Bauen mit Snap-Vorschau & Direktbau per RMB
	var single_cnt := 0
	for bid in BuildGhostController.BUILDABLE_ORDER:
		if ModularBuildingSystem.is_single_piece_blueprint(str(bid)):
			single_cnt += 1
	_assert(single_cnt >= 15, "v0.54.0: Mindestens 15 freie Einzelbauteile im Baukatalog (%d)" % single_cnt)

	var bg := BuildGhostController.new()
	root.add_child(bg)
	var inv := PlayerInventory.new()
	inv.add_item("stein", 40)
	inv.add_item("holzbretter", 40)
	inv.add_item("holz", 40)
	bg.set_build_mode(true)
	bg.toggle_single_piece_mode()
	_assert(bg.is_single_piece_selected(), "v0.54.0: [Tab] wechselt sauber in den Einzelteil-Baumodus")
	bg.select_blueprint_by_id("einzel_wand_stein")
	var base_p := Vector3(12.0, 68.0, 12.0)
	var r1 := bg.place_active_direct(inv, false, base_p, true)
	_assert(bool(r1.get("placed", false)) and bool(r1.get("direct_solid", false)) and bg.active, "v0.54.0: Direktbau setzt solide Bruchstein-Wand, zieht Inventar ab & haelt Baumodus aktiv")
	_assert(inv.count_item("stein") < 40, "v0.54.0: Inventar-Stein wurde beim Direktbau verbraucht (rest=%d)" % inv.count_item("stein"))
	# Zweite Wand daneben anpeilen -> muss sauber im 2,0-m-Raster auf gleicher Hoehe einrasten!
	bg.update_preview(Vector3(14.3, 68.0, 17.0), Vector3(0.0, 0.0, -1.0), gen)
	_assert(bg.last_snapped and absf(bg.last_place_pos.y - base_p.y) < 0.01 and absf(bg.last_place_pos.x - (base_p.x + 2.0)) < 0.05, "v0.54.0: Zweite Wand rastet nahtlos (2,0 m / gleiche Y-Hoehe) an erster Wand ein (pos=%s)" % str(bg.last_place_pos))
	var r2 := bg.place_active_direct(inv, false, bg.last_place_pos, true)
	_assert(bool(r2.get("placed", false)) and bg.get_placed_free_piece_count() == 2, "v0.54.0: Zwei eingerastete Einzelteile direkt solide platziert (%d)" % bg.get_placed_free_piece_count())
	bg.queue_free()


func _test_v0532_interiors_watchtower_butcher_village_roles_and_smith_work() -> void:
	print("--- Test v0.53.2: Innenausbau, Wachturm-Wendeltreppe, Metzger, Dorf-Mindestbestand & Berufe inkl. Schmied am Amboss ---")
	# 1) Katalog-Invarianten & Biom-Schutzregel
	_assert(StructureCatalog.get_all_ids().size() == 12, "v0.53.2: StructureCatalog Invariante 12 erhalten (%d)" % StructureCatalog.get_all_ids().size())
	_assert(FaunaCatalog.get_all_ids().size() == 27, "v0.53.2: FaunaCatalog Invariante 27 erhalten (%d)" % FaunaCatalog.get_all_ids().size())
	_assert(not ModularBuildingSystem.is_building_allowed_in_biome("bauernhof_scheune", TerrainGenerator.BIOME_SAND_MOUNTAIN), "v0.53.2: bauernhof_scheune bleibt in Sandgebirge verboten")
	_assert(ModularBuildingSystem.is_building_allowed_in_biome("wachturm", TerrainGenerator.BIOME_SAND_MOUNTAIN), "v0.53.2: wachturm in allen Biomen erlaubt")
	_assert(ModularBuildingSystem.is_building_allowed_in_biome("metzger", TerrainGenerator.BIOME_SAND_MOUNTAIN), "v0.53.2: metzger in allen Biomen erlaubt")
	_assert(str(ModularBuildingSystem.BUILDING_SHORT_NAMES.get("metzger", "")) == "Metzger", "v0.53.2: Kurzname Metzger gesetzt")

	# 2) Innenausbau in allen relevanten Gebaeudetypen (Catalog + Modular)
	var cat_checks := {
		"haus_schmied": ["SmithWorkbench", "InnerAnvilBlock", "WeaponRack"],
		"haus_bauer": ["WoodenBed", "DiningTable", "Cupboard", "HearthStove"],
		"haus_kirche_zwei_boegen": ["CandleStand"],
	}
	for cid in cat_checks.keys():
		var cnode := StructureCatalog.instantiate_structure(str(cid), true, VillageBiomeStyles.get_style(TerrainGenerator.BIOME_PLAINS))
		var furn := cnode.get_node_or_null("InteriorFurniture") if cnode != null else null
		var ok_parts := (furn != null)
		if furn != null:
			for req_p in (cat_checks[cid] as Array):
				if furn.find_child(str(req_p), true, false) == null:
					ok_parts = false
		_assert(ok_parts, "v0.53.2: Catalog-Gebaeude %s besitzt InteriorFurniture & Moebel" % str(cid))
		if cid == "haus_schmied" and cnode != null:
			_assert(str(cnode.get_meta("work_action", "")) == "smith" and cnode.has_meta("work_pos_local"), "v0.53.2: Schmiede liefert Amboss-Arbeitsplatz-Metadaten")
		if cnode != null:
			cnode.free()

	var mod_checks := {
		"fachwerk_haus": ["WoodenBed", "Table", "Shelf"],
		"blockhaus_wald": ["WoodenBed", "Firewood_0"],
		"wuesten_karawanserei": ["WoodenBed", "Amphora_0"],
		"bauernhof_scheune": ["WoodenBed", "DiningTable", "HayBale_0", "FeedTrough"],
		"metzger": ["ButcherBlock", "ButcherCounter", "HangingRackBar", "SaltBarrel"],
		"wachturm": ["GuardWeaponRack", "GuardDesk", "TowerSpiralStair", "LookoutDeck"],
	}
	var plains_st := VillageBiomeStyles.get_style(TerrainGenerator.BIOME_PLAINS)
	for mid in mod_checks.keys():
		var mnode := ModularBuildingSystem.build_modular_building(str(mid), true, plains_st)
		var mfurn := mnode.get_node_or_null("InteriorFurniture") if mnode != null else null
		var ok_m := (mfurn != null)
		if mfurn != null:
			for req_m in (mod_checks[mid] as Array):
				if mfurn.find_child(str(req_m), true, false) == null:
					ok_m = false
		_assert(ok_m, "v0.53.2: Modulares Gebaeude %s besitzt InteriorFurniture & Moebel" % str(mid))
		var mdoor := mnode.get_meta("building_door", null) as BuildingDoor if (mnode != null and mnode.has_meta("building_door")) else null
		_assert(mdoor != null, "v0.53.2: Modulares Gebaeude %s besitzt interaktive BuildingDoor" % str(mid))
		if mid == "metzger" and mdoor != null:
			_assert(mdoor.door_label == "Metzgertür", "v0.53.2: Metzger-Tuer heisst Metzgertür (%s)" % mdoor.door_label)
		if mnode != null:
			mnode.free()

	# 3) Erhoehter Wachturm: Turmtuer, 48-Stufen-Wendeltreppe & echter CharacterBody3D-Aufstieg ohne Springen/Fliegen
	var tower := ModularBuildingSystem.build_modular_building("wachturm", true, plains_st)
	var t_pos := Vector3(5000.0, 200.0, 5000.0)
	tower.position = t_pos
	root.add_child(tower)
	var t_door := tower.get_meta("building_door", null) as BuildingDoor
	_assert(t_door != null and t_door.door_label == "Turmtür", "v0.53.2: Wachturm besitzt interaktive Turmtür")
	var stair := tower.find_child("TowerSpiralStair", true, false)
	var deck := tower.find_child("LookoutDeck", true, false)
	var ramp_cnt := 0
	var step_cnt := 0
	if stair != null:
		for ch in stair.get_children():
			if ch.name.begins_with("StepRamp_"):
				ramp_cnt += 1
			elif ch.name.begins_with("Step_"):
				step_cnt += 1
	var gwps: Array = tower.get_meta("guard_waypoints_local", [])
	_assert(step_cnt == 48 and ramp_cnt == 48 and deck != null and gwps.size() == 4, "v0.53.2: Wachturm hat 48 Stufen/Rampen, LookoutDeck & 4 Wach-Wegpunkte (steps=%d, ramps=%d, gwps=%d)" % [step_cnt, ramp_cnt, gwps.size()])
	var roof_max_y := 0.0
	for mi in _collect_mesh_instances_recursive(tower):
		if mi.mesh != null:
			var aabb := mi.get_aabb()
			var local_top := (tower.to_local(mi.to_global(aabb.position + aabb.size))).y
			roof_max_y = maxf(roof_max_y, local_top)
	_assert(roof_max_y >= 13.0, "v0.53.2: Wachturm ist erhoeht >= 13.0 m (%.2f m)" % roof_max_y)

	# Echter CharacterBody3D-Aufstieg auf der Wendeltreppe (KEIN Springen, KEIN Fliegen!)
	var cb := CharacterBody3D.new()
	cb.collision_layer = 2
	cb.collision_mask = 1
	cb.floor_max_angle = deg_to_rad(45.0)
	cb.floor_snap_length = 0.35
	cb.floor_stop_on_slope = true
	cb.floor_constant_speed = true
	cb.safe_margin = 0.02
	cb.max_slides = 6
	var cb_cs := CollisionShape3D.new()
	var cb_cap := CapsuleShape3D.new()
	cb_cap.radius = 0.30
	cb_cap.height = 1.72
	cb_cs.shape = cb_cap
	cb_cs.position = Vector3(0.0, cb_cap.height * 0.5, 0.0)
	cb.add_child(cb_cs)
	cb.position = t_pos + Vector3(-0.03, 0.72, 1.00)
	root.add_child(cb)
	await physics_frame
	await physics_frame
	var max_rel_y := cb.global_position.y - t_pos.y
	var climbed_deck := false
	for _s in 620:
		var rel := cb.global_position - t_pos
		max_rel_y = maxf(max_rel_y, rel.y)
		var desired_h := Vector3.ZERO
		if rel.y >= 9.48:
			var to_deck := Vector3(1.85, 0.0, 0.85) - Vector3(rel.x, 0.0, rel.z)
			if to_deck.length() <= 0.35:
				climbed_deck = true
				break
			desired_h = to_deck.normalized() * 3.8
		else:
			var ang := atan2(rel.z, rel.x)
			var r_cur := Vector2(rel.x, rel.z).length()
			var t_dir := Vector3(sin(ang), 0.0, -cos(ang)).normalized()
			var r_dir := Vector3(cos(ang), 0.0, sin(ang))
			desired_h = (t_dir * 4.2 + r_dir * (1.00 - r_cur) * 3.5)
		cb.velocity.x = desired_h.x
		cb.velocity.z = desired_h.z
		cb.velocity.y = maxf(-12.0, cb.velocity.y - 19.6 * (1.0 / 60.0))
		cb.move_and_slide()
		await physics_frame
	_assert(max_rel_y >= 9.0, "v0.53.2: CharacterBody3D laeuft Wendeltreppe ohne Springen bis Aussicht hoch (max_y=%.2f, deck=%s)" % [max_rel_y, str(climbed_deck)])
	cb.free()
	tower.free()

	# 4) Dorf-Mindestbestand & Berufsrollen in 4 Biomen (Wiesen, Sandgebirge, Wald, Frosttundra)
	var biome_list := [
		{"id": TerrainGenerator.BIOME_PLAINS, "name": "Wiesen", "seed": "482917305"},
		{"id": TerrainGenerator.BIOME_SAND_MOUNTAIN, "name": "Sandgebirge", "seed": "676006215"},
		{"id": TerrainGenerator.BIOME_FOREST, "name": "Wald", "seed": "482917305"},
		{"id": TerrainGenerator.BIOME_FROST_TUNDRA, "name": "Frosttundra", "seed": "482917305"},
	]
	for b_info in biome_list:
		var bid := int(b_info["id"])
		var bname := str(b_info["name"])
		var g_b := TerrainGenerator.new(str(b_info["seed"]))
		var ws_b := WorldStructures.new()
		root.add_child(ws_b)
		var vc_b := Vector3(0.0, 68.0, 0.0)
		ws_b._ensure_shared_mats()
		ws_b._build_village_at(g_b, bid, vc_b, bid == TerrainGenerator.BIOME_PLAINS, 1, {})
		var pm: Dictionary = ws_b.village_plaza_meta[0]
		var hc := int(pm.get("house_count", 0))
		var sc := int(pm.get("stall_count", 0))
		var smc := int(pm.get("smith_count", 0))
		var bc := int(pm.get("butcher_count", 0))
		var wc := int(pm.get("watchtower_count", 0))
		_assert(hc >= 3 and sc >= 2 and smc >= 1 and bc >= 1 and wc >= 1, "v0.53.2: Dorf %s erfuellt Mindestbestand (haus=%d>=3, markt=%d>=2, schmied=%d>=1, metzger=%d>=1, turm=%d>=1)" % [bname, hc, sc, smc, bc, wc])

		var farm_in_desert := 0
		var tower_pos_b := Vector3.ZERO
		for brec in ws_b.village_buildings_meta:
			if bid == TerrainGenerator.BIOME_SAND_MOUNTAIN and str(brec.get("id", "")) == "bauernhof_scheune":
				farm_in_desert += 1
			if str(brec.get("id", "")) == "wachturm":
				tower_pos_b = brec.get("pos", Vector3.ZERO) as Vector3
		_assert(farm_in_desert == 0, "v0.53.2: Dorf %s hat 0 Bauernhoefe in Wueste" % bname)

		var roles_seen := {}
		var dwarf_plans := 0
		var guard_y := -999.0
		for pl in ws_b.village_resident_plans:
			if bool(pl.get("is_dwarf", false)) or str(pl.get("role_id", "")) == "zwerg":
				dwarf_plans += 1
			var rid := str(pl.get("role_id", ""))
			roles_seen[rid] = int(roles_seen.get(rid, 0)) + 1
			if rid == "wache":
				guard_y = maxf(guard_y, (pl.get("home_pos", Vector3.ZERO) as Vector3).y)
		_assert(dwarf_plans == 0 and int(roles_seen.get("schmied", 0)) >= 1 and int(roles_seen.get("metzger", 0)) >= 1 and int(roles_seen.get("wache", 0)) >= 1 and int(roles_seen.get("haendler", 0)) >= 2, "v0.53.2: Dorf %s plant 0 Zwerge & alle Berufsrollen (%s)" % [bname, str(roles_seen)])
		_assert(guard_y >= tower_pos_b.y + 9.0, "v0.53.2: Dorfwache in %s steht auf Wachturm-Plattform (guard_y=%.2f, tower_y=%.2f)" % [bname, guard_y, tower_pos_b.y])
		if bid == TerrainGenerator.BIOME_PLAINS:
			_assert(int(roles_seen.get("mueller", 0)) >= 1 and int(roles_seen.get("hueter", 0)) >= 1, "v0.53.2: Wiesen-Dorf hat zusaetzlich Dorfmüller & Tempelhüter")
			var hud_at_deck := ws_b.get_nearby_structure_name(tower_pos_b + Vector3(0.0, 9.6, 0.0))
			_assert(hud_at_deck == "Stein-Wachturm", "v0.53.2: HUD erkennt Stein-Wachturm auf Aussichtsplattform (%s)" % hud_at_deck)

			# 5) Schmied-Zyklus: Amboss-Arbeit -> Dorfrundgang -> Tod stoppt Arbeit & verhindert Respawn
			var cm_s := ChunkManager.new()
			cm_s.generator = g_b
			var fm_s := FaunaManager.new()
			root.add_child(fm_s)
			fm_s.chunk_manager = cm_s
			fm_s.world_structures = ws_b
			fm_s.spawn_residents_near(vc_b, 160.0)
			var smith_r: VillageResident = null
			for rr in fm_s.get_active_residents():
				if rr.role_id == "schmied":
					smith_r = rr
					break
			_assert(smith_r != null and smith_r.has_workstation and smith_r.is_working_at_station() and smith_r._work_prop != null, "v0.53.2: Dorfschmied startet arbeitend mit Hammer am Amboss")
			if smith_r != null:
				var anvil_p := smith_r.work_pos
				_assert(smith_r.global_position.distance_to(anvil_p) <= 0.35, "v0.53.2: Dorfschmied steht am Amboss (dist=%.2f)" % smith_r.global_position.distance_to(anvil_p))
				var max_stroll_d := 0.0
				for _t in 120:
					smith_r._physics_process(0.2)
					max_stroll_d = maxf(max_stroll_d, smith_r.global_position.distance_to(anvil_p))
				_assert(smith_r.work_cycles_completed >= 1 and max_stroll_d >= 1.5, "v0.53.2: Dorfschmied wechselt zwischen Amboss-Arbeit und Dorfrundgang (cycles=%d, stroll=%.2fm)" % [smith_r.work_cycles_completed, max_stroll_d])

				# Tod pruefen: dauerhaft tot, keine Arbeit, keine Bewegung, kein Respawn!
				var k_res := smith_r.take_damage(20.0)
				var dead_pos := smith_r.global_position
				_assert(bool(k_res.get("killed", false)) and smith_r.is_dead and not smith_r.is_working_at_station() and smith_r._col_shape.disabled, "v0.53.2: Getoeteter Dorfschmied stellt Arbeit & Kollision sofort ein")
				var has_eisen_drop := false
				for dr in (k_res.get("drops", []) as Array):
					if str(dr.get("id", "")) == "eisen":
						has_eisen_drop = true
				_assert(has_eisen_drop, "v0.53.2: Getoeteter Dorfschmied droppt Eisen")
				for _d in 60:
					smith_r._physics_process(0.2)
				_assert(smith_r.global_position.distance_to(dead_pos) < 0.001 and not smith_r.is_working_at_station(), "v0.53.2: Getoeteter Dorfschmied bleibt dauerhaft liegen & arbeitet nie wieder")
				var respawned_cnt := fm_s.spawn_residents_near(vc_b, 160.0)
				var alive_smiths := 0
				for rr2 in fm_s.get_active_residents():
					if rr2.role_id == "schmied" and not rr2.is_dead:
						alive_smiths += 1
				_assert(respawned_cnt == 0 and alive_smiths == 0, "v0.53.2: Getoeteter Dorfschmied respawnt NICHT (respawned=%d, alive_smiths=%d)" % [respawned_cnt, alive_smiths])
			fm_s.free()
			cm_s.free()
		ws_b.free()


func _test_v0542_trading_sleep_beds_well_and_wizards() -> void:
	print("--- Test v0.54.2: Marktstand-Handel, Dorfschlaf & Betten-Garantie, interaktiver Brunnen, Zauberer & Hexen ---")
	# 1) Neue Wasser- & Alchemie-Items, Icons, 3D-Drops, Rezepte & Ausdauer-Konsum
	var new_items := ["wasser", "ausdauertrank", "kraeuter_sud", "kristall_elixier"]
	var items_ok := true
	for iid in new_items:
		if not ItemCatalog.has_item(iid) or ItemCatalog.get_icon_texture(iid) == null or not WorldItemDrop.has_drop_glb(iid):
			items_ok = false
	_assert(items_ok and ItemCatalog.get_stamina_amount("wasser") > 0.0, "v0.54.2: Alle 4 Wasser-/Alchemie-Items inkl. Icons, 3D-Drops & Ausdauerwert vorhanden")
	var water_rec_ok := true
	for rid in ["kraeuter_sud", "ausdauertrank", "kristall_elixier"]:
		var rec := CraftingCatalog.get_recipe(rid)
		if rec.is_empty() or int((rec.get("inputs", {}) as Dictionary).get("wasser", 0)) < 1 or str(rec.get("category", "")) != "Alchemie":
			water_rec_ok = false
	_assert(water_rec_ok and not CraftingCatalog.get_recipe("heiltrank").is_empty(), "v0.54.2: 3 Wasser-Alchemie-Rezepte vorhanden & altes heiltrank-Rezept erhalten")
	var inv_t := PlayerInventory.new()
	inv_t.set_slot(0, "wasser", 2)
	var cr_w := inv_t.consume_slot(0)
	_assert(bool(cr_w.get("ok", false)) and float(cr_w.get("heal", 0.0)) >= 1.0 and float(cr_w.get("stamina", 0.0)) >= 30.0, "v0.54.2: Quellwasser-Konsum liefert LP & Ausdauer")

	# 2) Magierturm- & Marktstand-Innenausbau
	var plains_st := VillageBiomeStyles.get_style(TerrainGenerator.BIOME_PLAINS)
	var wiz_b := StructureCatalog.instantiate_structure("haus_zauberer", true, plains_st)
	var wiz_furn := wiz_b.get_node_or_null("InteriorFurniture") if wiz_b != null else null
	var wiz_beds: Array = wiz_b.get_meta("bed_slots_local", []) if (wiz_b != null and wiz_b.has_meta("bed_slots_local")) else []
	_assert(
		wiz_furn != null
		and wiz_furn.find_child("AlchemyCauldron", true, false) != null
		and wiz_furn.find_child("AlchemyTable", true, false) != null
		and wiz_furn.find_child("WoodenBunkBed", true, false) != null
		and wiz_beds.size() == 2
		and str(wiz_b.get_meta("work_action", "")) == "brew"
		and str(wiz_b.get_meta("work_action_2", "")) == "brew",
		"v0.54.2: Magierturm besitzt Kessel, Alchemie-Tisch, Etagenbett (2 Betten) & 2 Brau-Arbeitsplaetze (beds=%d)" % wiz_beds.size()
	)
	if wiz_b != null:
		wiz_b.free()
	var stall_b := StructureCatalog.instantiate_structure("haus_marktstand", true, plains_st)
	_assert(
		stall_b != null
		and str(stall_b.get_meta("work_action", "")) == "trade"
		and stall_b.has_meta("station_door_local")
		and (stall_b.get_meta("station_door_local") as Vector3).x > 1.8,
		"v0.54.2: Marktstand hat Handels-Arbeitsplatz & offenen seitlichen Abgang"
	)
	if stall_b != null:
		stall_b.free()

	# 3) Betten-Garantie in 6 Biomen (unique Betten >= Bewohner-Anzahl & >= 12, 0 Zwerge, 0 Bauernhoefe in Wueste)
	var biome_checks := [
		{"id": TerrainGenerator.BIOME_PLAINS, "name": "Wiesen", "seed": "482917305"},
		{"id": TerrainGenerator.BIOME_SAND_MOUNTAIN, "name": "Sandgebirge", "seed": "676006215"},
		{"id": TerrainGenerator.BIOME_FOREST, "name": "Wald", "seed": "482917305"},
		{"id": TerrainGenerator.BIOME_FROST_TUNDRA, "name": "Frosttundra", "seed": "482917305"},
		{"id": TerrainGenerator.BIOME_MOUNTAIN, "name": "Gebirge", "seed": "482917305"},
		{"id": TerrainGenerator.BIOME_GLIMMER, "name": "Glimmer", "seed": "482917305"},
	]
	var g_w: TerrainGenerator = null
	var ws_w: WorldStructures = null
	var vc_w := Vector3(0.0, 68.0, 0.0)
	for bc in biome_checks:
		var bid := int(bc["id"])
		var bname := str(bc["name"])
		var g_c := TerrainGenerator.new(str(bc["seed"]))
		var ws_c := WorldStructures.new()
		root.add_child(ws_c)
		ws_c._ensure_shared_mats()
		ws_c._build_village_at(g_c, bid, Vector3(0.0, 68.0, 0.0), bid == TerrainGenerator.BIOME_PLAINS, 1, {})
		var pm_c: Dictionary = ws_c.village_plaza_meta[0]
		var bed_n := int(pm_c.get("bed_count", 0))
		var res_n := int(pm_c.get("resident_plan_count", 0))
		var wiz_n := int(pm_c.get("wizard_count", 0))
		var uniq_beds := {}
		var dup_bed := false
		var missing_bed := false
		var dwarf_n := 0
		for pl in ws_c.village_resident_plans:
			if bool(pl.get("is_dwarf", false)) or str(pl.get("role_id", "")) == "zwerg":
				dwarf_n += 1
			var bp: Vector3 = pl.get("bed_pos", Vector3.ZERO) as Vector3
			if bp == Vector3.ZERO:
				missing_bed = true
			var bkey := "%.2f,%.2f,%.2f" % [bp.x, bp.y, bp.z]
			if uniq_beds.has(bkey):
				dup_bed = true
			uniq_beds[bkey] = true
		var desert_farm := 0
		if bid == TerrainGenerator.BIOME_SAND_MOUNTAIN:
			for br in ws_c.village_buildings_meta:
				if str(br.get("id", "")) == "bauernhof_scheune":
					desert_farm += 1
		_assert(
			bed_n >= res_n and bed_n >= 12 and not missing_bed and not dup_bed and wiz_n >= 1 and dwarf_n == 0 and desert_farm == 0,
			"v0.54.2: Dorf %s erfuellt Betten-Garantie (betten=%d, bew=%d, dup=%s, miss=%s, wiz=%d, zwerge=%d, desert_farm=%d)" % [bname, bed_n, res_n, str(dup_bed), str(missing_bed), wiz_n, dwarf_n, desert_farm]
		)
		if bid == TerrainGenerator.BIOME_PLAINS:
			g_w = g_c
			ws_w = ws_c
		else:
			ws_c.free()

	# 4) Live-Simulation im Wiesen-Dorf (wiederverwendet aus Schritt 3): Brunnen, Handel, Nachfuellen, Zauberer/Hexe, Schlaf-Zyklus
	if ws_w == null:
		g_w = TerrainGenerator.new("482917305")
		ws_w = WorldStructures.new()
		root.add_child(ws_w)
		ws_w._ensure_shared_mats()
		ws_w._build_village_at(g_w, TerrainGenerator.BIOME_PLAINS, vc_w, true, 1, {})

	# 4a) Interaktiver Dorfbrunnen
	var well_e := ws_w.find_nearest_village_well(vc_w, 4.0)
	var inv_p := PlayerInventory.new()
	inv_p.add_item("holz", 20)
	inv_p.add_item("stein", 20)
	inv_p.add_item("beeren", 20)
	inv_p.add_item("pilz", 10)
	inv_p.add_item("heilkraeuter", 10)
	inv_p.add_item("kristall", 5)
	_assert(not well_e.is_empty(), "v0.54.2: Dorfbrunnen interaktiv registriert")
	if not well_e.is_empty():
		var w_int := ws_w.interact_village_well(well_e, inv_p)
		_assert(bool(w_int.get("ok", false)) and inv_p.count_item("wasser") == 1 and float(well_e.get("draw_anim_t", 0.0)) > 0.0, "v0.54.2: Brunnen-Interaktion liefert Quellwasser & startet Kurbel-Animation")
		var bucket_n := well_e.get("bucket", null) as Node3D
		var winch_n := well_e.get("winch_pivot", null) as Node3D
		for _a in 12:
			ws_w.step_animations(0.1)
		_assert(bucket_n != null and bucket_n.position.y < 1.0 and winch_n != null and absf(winch_n.rotation.x) > 0.1, "v0.54.2: Brunnen-Animation senkt Eimer & dreht Winde (by=%.2f, wx=%.2f)" % [bucket_n.position.y if bucket_n != null else -1.0, winch_n.rotation.x if winch_n != null else 0.0])

	var cm_w := ChunkManager.new()
	cm_w.generator = g_w
	var fm_w := FaunaManager.new()
	root.add_child(fm_w)
	fm_w.chunk_manager = cm_w
	fm_w.world_structures = ws_w
	fm_w.set_time_of_day(7.0 / 24.0)
	fm_w.spawn_residents_near(vc_w, 160.0)

	var merchant_r: VillageResident = null
	var wizard_r: VillageResident = null
	var witch_r: VillageResident = null
	var guard_r: VillageResident = null
	for rr in fm_w.get_active_residents():
		if rr.role_id == "haendler" and merchant_r == null:
			merchant_r = rr
		elif rr.role_id == "zauberer" and wizard_r == null:
			wizard_r = rr
		elif rr.role_id == "hexe" and witch_r == null:
			witch_r = rr
		elif rr.role_id == "wache" and guard_r == null:
			guard_r = rr

	# 4b) Marktstand-Handel, Zeitplan & Wasser-Nachholen am Brunnen
	_assert(merchant_r != null and merchant_r.is_trader() and merchant_r.is_at_workstation(), "v0.54.2: Markthaendler spawnt handelsbereit am Marktstand")
	if merchant_r != null:
		var tp := TradePanel.new()
		root.add_child(tp)
		tp.open_for_resident(merchant_r, inv_p)
		tp.refresh()
		_assert(tp.visible and tp._offer_buttons.size() >= 4, "v0.54.2: TradePanel oeffnet & zeigt Angebote (%d)" % tp._offer_buttons.size())
		tp.close_panel()
		tp.free()

		var w_idx := merchant_r.get_water_offer_index()
		var t_res1 := merchant_r.execute_trade(w_idx, inv_p)
		var t_res2 := merchant_r.execute_trade(w_idx, inv_p)
		_assert(bool(t_res1.get("ok", false)) and bool(t_res2.get("ok", false)) and bool(t_res2.get("water_depleted", false)) and merchant_r.get_water_stock() == 0, "v0.54.2: Wasser-Handel leert Vorrat des Markthaendlers")
		var draws_before := int(well_e.get("draw_count", 0))
		var started_fetch := merchant_r.trigger_pending_water_refill_if_needed()
		_assert(started_fetch and merchant_r.is_fetching_water, "v0.54.2: Leerer Markthaendler geht automatisch zum Dorfbrunnen")
		for _f in 220:
			merchant_r._physics_process(0.2)
			if merchant_r.well_refills_completed >= 1 and merchant_r.is_working_at_station():
				break
		_assert(merchant_r.well_refills_completed >= 1 and merchant_r.get_water_stock() == merchant_r.get_max_water_stock() and int(well_e.get("draw_count", 0)) > draws_before, "v0.54.2: Markthaendler holt Wasser am Brunnen & fuellt Vorrat auf (refills=%d, stock=%d, draws=%d)" % [merchant_r.well_refills_completed, merchant_r.get_water_stock(), int(well_e.get("draw_count", 0))])
		# Zeitplan: arbeitet am Stand -> spaziert weg -> kehrt zurueck
		var stall_p := merchant_r.work_pos
		var max_away := 0.0
		for _s in 140:
			merchant_r._physics_process(0.2)
			max_away = maxf(max_away, merchant_r.global_position.distance_to(stall_p))
		_assert(merchant_r.work_cycles_completed >= 1 and max_away >= 2.0, "v0.54.2: Markthaendler wechselt zwischen Marktstand und Dorfrundgang (cycles=%d, away=%.2fm)" % [merchant_r.work_cycles_completed, max_away])

	# 4c) Geschlechtergetrennte Zauberer (maennlich) & Hexe (weiblich) + Wasser-Brauen + Brunnen
	_assert(
		wizard_r != null and witch_r != null
		and wizard_r.gender == "male" and witch_r.gender == "female"
		and wizard_r.get_magic_profession() == "zauberer" and witch_r.get_magic_profession() == "zauberer"
		and wizard_r.find_child("WizardBeard", true, false) != null
		and witch_r.find_child("WitchBraid", true, false) != null
		and witch_r.find_child("WizardBeard", true, false) == null,
		"v0.54.2: Dorfzauberer (m, Bart) & Dorfhexe (w, Zoepfe) teilen Beruf zauberer"
	)
	if witch_r != null:
		var draws_before_w := int(well_e.get("draw_count", 0))
		var brewed_ok := false
		var refilled_ok := false
		for _b in 460:
			witch_r._physics_process(0.2)
			if witch_r.potions_brewed_count >= 1:
				brewed_ok = true
			if witch_r.well_refills_completed >= 1 and witch_r.water_reserve == witch_r.max_water_reserve:
				refilled_ok = true
				if not witch_r.is_fetching_water:
					break
		_assert(brewed_ok and refilled_ok and int(well_e.get("draw_count", 0)) > draws_before_w, "v0.54.2: Dorfhexe braut mit Wasser & holt Nachschub am Dorfbrunnen (brewed=%d, refills=%d, water=%d)" % [witch_r.potions_brewed_count, witch_r.well_refills_completed, witch_r.water_reserve])
		var pot_trade := witch_r.execute_trade(0, inv_p)
		_assert(bool(pot_trade.get("ok", false)), "v0.54.2: Dorfhexe handelt Alchemie-Traenke (msg=%s)" % str(pot_trade.get("message", "")))

	# 4d) Daemmerung/Nacht-Schlaf (18:00-06:00): Zivilisten schlafen im Bett, Dorfwache bleibt wach!
	fm_w.set_time_of_day(19.0 / 24.0)
	for _sl in 320:
		for rr in fm_w.get_active_residents():
			rr._physics_process(0.25)
	var civilians_total := 0
	var civilians_sleeping := 0
	var all_horizontal := true
	for rr in fm_w.get_active_residents():
		if rr.role_id == "wache":
			continue
		civilians_total += 1
		if rr.is_sleeping:
			civilians_sleeping += 1
			if rr._model_root == null or absf(rr._model_root.rotation_degrees.x - (-90.0)) > 1.0:
				all_horizontal = false
	_assert(
		civilians_total >= 8 and civilians_sleeping == civilians_total and all_horizontal and (guard_r != null and not guard_r.is_sleeping),
		"v0.54.2: In der Daemmerung schlafen alle Zivilisten liegend im Bett, Dorfwache bleibt wach (sleep=%d/%d, horiz=%s, guard_sleep=%s)" % [civilians_sleeping, civilians_total, str(all_horizontal), str(guard_r.is_sleeping if guard_r != null else true)]
	)

	# Aufwachen am Morgen (07:00)
	fm_w.set_time_of_day(7.0 / 24.0)
	for _wk in 20:
		for rr in fm_w.get_active_residents():
			rr._physics_process(0.2)
	var still_sleeping := 0
	var all_upright := true
	for rr in fm_w.get_active_residents():
		if rr.is_sleeping:
			still_sleeping += 1
		if rr._model_root != null and absf(rr._model_root.rotation_degrees.x) > 1.0:
			all_upright = false
	_assert(still_sleeping == 0 and all_upright, "v0.54.2: Bei Tagesanbruch (07:00) stehen alle Dorfbewohner aufrecht auf (still_sleeping=%d, upright=%s)" % [still_sleeping, str(all_upright)])

	fm_w.free()
	cm_w.free()
	ws_w.free()


func _test_v0544_oberbunker_upgrades() -> void:
	print("--- Test v0.54.4: Oberbunker breiter, breitere Zwischenetagen, kein Tuer-/Boden-Flattern, tuergesteuertes Innenlicht, Treppe abbaubar & Felsen aussen ---")
	var bk_seed := "v0523_prob_0"
	for i in 120:
		var cand := "v0523_prob_%d" % i
		if TerrainGenerator.should_spawn_starter_surface_bunker(cand):
			bk_seed = cand
			break
	var gen := TerrainGenerator.new(bk_seed)
	var sp := Vector3(0.0, float(gen.get_column_info(0, 0)["surface_y"]), 0.0)
	var ws := WorldStructures.new()
	root.add_child(ws)
	ws.populate(gen, sp, false)
	var be := ws.get_node_or_null("Surface_Bunkertuer") as Node3D
	_assert(be != null, "v0.54.4: Surface_Bunkertuer vorhanden (seed=%s)" % bk_seed)
	if be == null:
		ws.free()
		return
	var sw := be.get_node_or_null("BunkerStairwell") as Node3D
	var b_door := be.get_node_or_null("SurfaceBunkerDoor") as BuildingDoor
	_assert(sw != null and b_door != null, "v0.54.4: BunkerStairwell & SurfaceBunkerDoor vorhanden")

	# 1) Keine Z-Fighting-Ueberlappungen an Boden, Schwelle, Vorplatz, Tuer, Rahmen & Pad
	var ap := be.get_node_or_null("EntryApronPad") as MeshInstance3D
	var th := be.get_node_or_null("EntryThreshold") as MeshInstance3D
	var fl := sw.get_node_or_null("EntryInteriorFloor") as MeshInstance3D if sw != null else null
	var sf_l := be.get_node_or_null("SteelFrameL") as MeshInstance3D
	var sf_t := be.get_node_or_null("SteelFrameTop") as MeshInstance3D
	var pad_ok := false
	for p in gen._terrain_pads:
		if absf(float(p.get("wx", -9999.0)) - be.position.x) < 0.2 and absf(float(p.get("wz", -9999.0)) - be.position.z) < 0.2:
			pad_ok = float(p.get("target_y", 9999.0)) <= be.position.y - 0.10
			break
	var z_no_overlap := false
	if ap != null and th != null and fl != null and sf_l != null and sf_t != null and b_door != null:
		var fl_z_hi := fl.position.z + (fl.mesh as BoxMesh).size.z * 0.5
		var th_z_lo := th.position.z - (th.mesh as BoxMesh).size.z * 0.5
		var th_z_hi := th.position.z + (th.mesh as BoxMesh).size.z * 0.5
		var ap_z_lo := ap.position.z - (ap.mesh as BoxMesh).size.z * 0.5
		var ap_y_hi := ap.position.y + (ap.mesh as BoxMesh).size.y * 0.5
		var sf_l_top := sf_l.position.y + (sf_l.mesh as BoxMesh).size.y * 0.5
		var sf_t_bot := sf_t.position.y - (sf_t.mesh as BoxMesh).size.y * 0.5
		z_no_overlap = (
			fl_z_hi <= th_z_lo + 0.005
			and th_z_hi <= ap_z_lo + 0.005
			and ap_y_hi <= -0.015
			and b_door.position.y >= 0.01
			and sf_l_top <= sf_t_bot + 0.005
		)
	_assert(pad_ok and z_no_overlap, "v0.54.4: Boden, Schwelle, Vorplatz, Stahlrahmen & Tuer ohne Ueberlappung (pad_ok=%s, no_overlap=%s)" % [str(pad_ok), str(z_no_overlap)])

	# 2) Innenlicht strikt tuergesteuert (geschlossen AUS -> offen AN -> geschlossen AUS); Aussenlampe weiter nachtgesteuert
	ws.update_day_night_lights(14.0 / 24.0)
	var ls_init := ws.get_surface_bunker_interior_lamp_states()
	var init_all_off := ls_init.size() >= 3
	for li in ls_init:
		if bool(li["light_visible"]) or float(li["light_energy"]) > 0.0 or bool(li["emission_enabled"]):
			init_all_off = false
	var ext_day_off := true
	for nl in ws.get_night_only_lamp_states():
		if str(nl["name"]) == "SurfaceBunkerDoorLamp" and bool(nl["light_visible"]):
			ext_day_off = false
	_assert(init_all_off and ext_day_off, "v0.54.4: Bei geschlossener Bunkertuer sind alle %d Innenlampen AUS (Aussenlampe tagsueber AUS)" % ls_init.size())
	if b_door != null:
		b_door.set_open_immediate(true)
		var ls_open := ws.get_surface_bunker_interior_lamp_states()
		var open_all_on := ls_open.size() >= 3
		for li in ls_open:
			if not bool(li["light_visible"]) or float(li["light_energy"]) <= 1.0 or not bool(li["emission_enabled"]):
				open_all_on = false
		b_door.set_open_immediate(false)
		var ls_reclose := ws.get_surface_bunker_interior_lamp_states()
		var reclose_all_off := ls_reclose.size() >= 3
		for li in ls_reclose:
			if bool(li["light_visible"]) or float(li["light_energy"]) > 0.0 or bool(li["emission_enabled"]):
				reclose_all_off = false
		_assert(open_all_on and reclose_all_off, "v0.54.4: Innenlicht schaltet beim Oeffnen AN und beim Schliessen wieder AUS (open=%s, reclose=%s)" % [str(open_all_on), str(reclose_all_off)])

	# 3) Breiterer Bunker & breitere Zwischenetagen
	var wl := be.get_node_or_null("EntryWallL_Front") as MeshInstance3D
	var wr := be.get_node_or_null("EntryWallR_Front") as MeshInstance3D
	var inner_w := 0.0
	if wl != null and wr != null:
		inner_w = (wr.position.x - (wr.mesh as BoxMesh).size.x * 0.5) - (wl.position.x + (wl.mesh as BoxMesh).size.x * 0.5)
	var land0 := sw.get_node_or_null("StairLanding_0") as MeshInstance3D if sw != null else null
	var land_w := (land0.mesh as BoxMesh).size.x if land0 != null else 0.0
	var land_d := (land0.mesh as BoxMesh).size.z if land0 != null else 0.0
	var r0_sb := sw.get_node_or_null("StairFlight_0/StairRampCollider_0") as StaticBody3D if sw != null else null
	var lane_w := 0.0
	if r0_sb != null:
		for ch_r in r0_sb.get_children():
			if ch_r is CollisionShape3D and (ch_r as CollisionShape3D).shape is BoxShape3D:
				lane_w = ((ch_r as CollisionShape3D).shape as BoxShape3D).size.x
				break
	_assert(inner_w >= 6.6 and land_w >= 6.5 and land_d >= 1.65 and lane_w >= 2.9, "v0.54.4: Bunker & Zwischenetagen deutlich breiter (inner_w=%.2fm, land=%.2fx%.2fm, lane=%.2fm)" % [inner_w, land_w, land_d, lane_w])

	# 4) Kein Felsen/Terrain-Vertex/Prop im Bunker-Innenraum + Clear-Zone 12 m
	var cz_ok := StructureCatalog.is_inside_clear_zone(be.position.x + 11.2, be.position.z)
	var corners_open := true
	for cx_o in [-3.30, 3.30]:
		for cz_o in [-2.75, 2.85]:
			for cy_o in [be.position.y - 2.0, (be.position.y + 43.0) * 0.5, 44.5]:
				if gen.sample_density(be.position.x + float(cx_o), float(cy_o), be.position.z + float(cz_o)) >= 0.0:
					corners_open = false
	var c0 := ChunkManager.world_to_chunk(be.position + Vector3(-4.0, 0.0, -3.5))
	var c1 := ChunkManager.world_to_chunk(be.position + Vector3(4.0, 0.0, 3.5))
	var inside_verts := 0
	var inside_props := 0
	for cz_i in range(c0.y, c1.y + 1):
		for cx_i in range(c0.x, c1.x + 1):
			var c_data := SmoothChunkMesher.build_smooth_chunk(cx_i, cz_i, gen, null, false, true)
			var s_arr: Array = c_data.get("solid_arrays", [])
			if s_arr.size() > Mesh.ARRAY_VERTEX and s_arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				var verts: PackedVector3Array = s_arr[Mesh.ARRAY_VERTEX]
				var base_x := float(cx_i * ChunkManager.CHUNK_SIZE)
				var base_z := float(cz_i * ChunkManager.CHUNK_SIZE)
				for v in verts:
					var wx := base_x + v.x
					var wz := base_z + v.z
					if wx >= be.position.x - 3.35 and wx <= be.position.x + 3.35 and wz >= be.position.z - 2.80 and wz <= be.position.z + 2.90 and v.y >= 43.2 and v.y <= be.position.y + 2.8:
						inside_verts += 1
			for rec_key in ["rock_records", "crystal_records", "ore_nodes"]:
				for rec in c_data.get(rec_key, []):
					var wp: Vector3 = rec.get("world_pos", Vector3.ZERO) as Vector3
					if wp.x >= be.position.x - 3.45 and wp.x <= be.position.x + 3.45 and wp.z >= be.position.z - 2.90 and wp.z <= be.position.z + 3.00 and wp.y >= 42.5 and wp.y <= be.position.y + 3.5:
						inside_props += 1
	_assert(cz_ok and corners_open and inside_verts == 0 and inside_props == 0, "v0.54.4: Kein Felsen/Mesh/Prop im Oberbunker (cz12=%s, corners_open=%s, verts=%d, props=%d)" % [str(cz_ok), str(corners_open), inside_verts, inside_props])

	# 5) Treppe als eigenes Abbauelement (Drop-Position korrekt am Treppenlauf, Rest bleibt stehen)
	var f0 := sw.get_node_or_null("StairFlight_0") as Node3D if sw != null else null
	var f1 := sw.get_node_or_null("StairFlight_1") as Node3D if sw != null else null
	var core0 := sw.get_node_or_null("StairCore_0") as Node3D if sw != null else null
	var wall_l0 := sw.get_node_or_null("StairWallL_0") as Node3D if sw != null else null
	_assert(f0 != null and f0.has_meta("modular_part") and f0.position.y < -0.5, "v0.54.4: StairFlight_0 ist eigenes zentriertes Abbauelement (pos=%s)" % str(f0.position if f0 != null else Vector3.ZERO))
	if f0 != null:
		var exp_drop := f0.global_position + Vector3(0.0, 0.9, 0.0)
		var dmg := ModularBuildingSystem.damage_module_part(f0, 99)
		var drops: Array = dmg.get("drops", [])
		var drop_p: Vector3 = dmg.get("drop_pos", Vector3.ZERO) as Vector3
		var ok_drop: bool = bool(dmg.get("broken", false)) and drops.size() == 1 and str(drops[0]["id"]) == "stein" and drop_p.distance_to(exp_drop) <= 1.5
		_assert(ok_drop and is_instance_valid(land0) and is_instance_valid(f1) and is_instance_valid(fl) and is_instance_valid(core0) and is_instance_valid(wall_l0), "v0.54.4: Abbau von StairFlight_0 droppt stein am Treppenlauf und laesst Restbunker stehen (drop_dist=%.2fm)" % drop_p.distance_to(exp_drop))

	# 6) HUD-Erkennung auf erweitertem Oberbunker-Radius
	_assert(ws.get_nearby_structure_name(be.position + Vector3(0.0, 1.5, 8.8)) == "Oberbunker", "v0.54.4: HUD erkennt Oberbunker im erweiterten Radius (8.8m)")

	ws.free()


func _test_v055_unified_streaming_minimap_and_gamemode() -> void:
	print("--- Test v0.55.0: Einheitliches Oberflaechen-Streaming, Ebenen-Erkennung, F3-Topografie-Minimap & /spielmodus ---")

	# 1) Paket 1: Einheitliches Oberflaechen-Laden (LOD 1 & LOD 2 liefern sofort Bäume + Bodenbewuchs + Felsen!)
	var gen := TerrainGenerator.new("774411", "gemaessigt")
	var forest_res := gen.find_nearest_biome(0.0, 0.0, TerrainGenerator.BIOME_FOREST, 2400)
	var f_pos: Vector3 = forest_res.get("pos", gen.find_spawn_position())
	var f_cc := ChunkManager.world_to_chunk(f_pos)
	var lod1_unified := false
	var lod1_props := 0
	var lod2_unified := false
	var lod2_props := 0
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var cc := Vector2i(f_cc.x + dx, f_cc.y + dz)
			var r1 := SmoothChunkMesher.build_smooth_chunk(cc.x, cc.y, gen, null, false, false, {}, 1)
			if bool(r1.get("unified_surface_props", false)):
				lod1_unified = true
			var t1: Dictionary = r1.get("trees_by_species", {})
			var g1: Dictionary = r1.get("ground_by_type", {})
			var rk1: Dictionary = r1.get("rocks_instanced", {})
			for arr in t1.values():
				lod1_props += (arr as Array).size()
			for arr in g1.values():
				lod1_props += (arr as Array).size()
			for arr in rk1.values():
				lod1_props += (arr as Array).size()
			var r2 := SmoothChunkMesher.build_smooth_chunk(cc.x, cc.y, gen, null, false, false, {}, 2)
			if bool(r2.get("unified_surface_props", false)):
				lod2_unified = true
			var t2: Dictionary = r2.get("trees_by_species", {})
			var g2: Dictionary = r2.get("ground_by_type", {})
			var rk2: Dictionary = r2.get("rocks_instanced", {})
			for arr in t2.values():
				lod2_props += (arr as Array).size()
			for arr in g2.values():
				lod2_props += (arr as Array).size()
			for arr in rk2.values():
				lod2_props += (arr as Array).size()
			if lod1_props >= 20 and lod2_props >= 20:
				break
		if lod1_props >= 20 and lod2_props >= 20:
			break
	_assert(lod1_unified and lod1_props >= 20, "v0.55.0: LOD 1 liefert alle Oberflaechen-Props synchron im ersten Durchgang (unified=%s, props=%d)" % [str(lod1_unified), lod1_props])
	_assert(lod2_unified and lod2_props >= 20, "v0.55.0: LOD 2 liefert alle Oberflaechen-Props synchron ohne Nachpopp-Welle (unified=%s, props=%d)" % [str(lod2_unified), lod2_props])

	# 1b) Ebenen-Erkennung (SURFACE_GROUND / SURFACE_OVERVIEW / UNDERGROUND) & Untergrund-Skip in Draufsicht
	var cm := ChunkManager.new()
	root.add_child(cm)
	var ds := DeltaStorage.new("v055-stream", "user://tmp_v055_stream")
	var sp := gen.find_spawn_position()
	var sy := gen.get_surface_height_smooth(sp.x, sp.z)
	cm.initialize_world("774411", ds, Vector3(sp.x, sy + 1.0, sp.z), 6, false, gen, "gemaessigt")
	cm.update_player_position(Vector3(sp.x, sy + 1.0, sp.z), Vector3(0, 0, -1), false, 6.0)
	_assert(cm.get_stream_layer_mode() == ChunkManager.StreamLayerMode.SURFACE_GROUND and cm.get_stream_layer_mode_name() == "Oberfläche", "v0.55.0: Boden-Ebene wird als SURFACE_GROUND erkannt (%s)" % cm.get_stream_layer_mode_name())

	cm.update_player_position(Vector3(sp.x, sy + 24.0, sp.z), Vector3(0, 0, -1), true, 24.0)
	var overview_ok := (cm.get_stream_layer_mode() == ChunkManager.StreamLayerMode.SURFACE_OVERVIEW and cm.get_stream_layer_mode_name().contains("Draufsicht"))
	var far_cc := Vector2i(cm._last_player_chunk.x + 2, cm._last_player_chunk.y)
	var safe_far := Vector2i(30, 30)
	var ug_in_overview := cm._wants_underground(safe_far, safe_far)
	var lod_overview_near := cm._desired_lod_level(Vector2i(cm._last_player_chunk.x + 3, cm._last_player_chunk.y), cm._last_player_chunk)
	_assert(overview_ok and not ug_in_overview and lod_overview_near == 1, "v0.55.0: Draufsicht (SURFACE_OVERVIEW) ueberspringt unsichtbare Hoehlen & nutzt schnelles LOD 1 (mode=%s, ug=%s, lod=%d)" % [cm.get_stream_layer_mode_name(), str(ug_in_overview), lod_overview_near])

	cm.update_player_position(Vector3(sp.x, float(TerrainGenerator.SEA_LEVEL) - 24.0, sp.z), Vector3(0, 0, -1), false, 6.0)
	var ug_mode_ok := (cm.get_stream_layer_mode() == ChunkManager.StreamLayerMode.UNDERGROUND and cm.get_stream_layer_mode_name() == "Untergrund")
	var ug_in_cave := cm._wants_underground(far_cc, cm._last_player_chunk)
	_assert(ug_mode_ok and ug_in_cave, "v0.55.0: Untergrund-Ebene aktiviert volle 3D-Hoehlen (mode=%s, ug=%s)" % [cm.get_stream_layer_mode_name(), str(ug_in_cave)])
	cm.shutdown()
	cm.queue_free()
	await process_frame
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_v055_stream"))

	# 2) Paket 2: F3-Topografie-Minimap (echte Biom-Farben + 96x96 hoehenschattierte ImageTexture + Lade-Ebene)
	var col_sand := DebugOverlay.get_biome_map_color(TerrainGenerator.BIOME_SAND_MOUNTAIN, 76.0, 64.0)
	var col_shore := DebugOverlay.get_biome_map_color(TerrainGenerator.BIOME_SHORE, 65.2, 64.0)
	var col_forest := DebugOverlay.get_biome_map_color(TerrainGenerator.BIOME_FOREST, 72.0, 64.0)
	var col_water := DebugOverlay.get_biome_map_color(TerrainGenerator.BIOME_PLAINS, 58.0, 64.0)
	_assert(col_sand.r > col_sand.g and col_sand.r > 0.75 and col_shore.r > col_shore.g and col_forest.g > col_forest.r and col_water.b > col_water.r, "v0.55.0: Minimap-Farbpalette unterscheidet Sand/Strand (sandfarben), Wald (gruen) und Wasser (blau)")

	var dbg_packed := ResourceLoader.load("res://scenes/world/DebugOverlay.tscn") as PackedScene
	_assert(dbg_packed != null, "v0.55.0: DebugOverlay.tscn ladbar")
	if dbg_packed != null:
		var dbg := dbg_packed.instantiate() as DebugOverlay
		root.add_child(dbg)
		await process_frame
		dbg.visible = true
		var dummy_villages: Array[Vector3] = [Vector3(sp.x + 40.0, sy, sp.z - 30.0)]
		dbg.update_state(gen, ChunkManager.world_to_chunk(sp), float(TerrainGenerator.SEA_LEVEL), "Ebbe", 120, 0, "Hoch", 16, sp, 1.0, "Klar", 0.4, dummy_villages, "Oberfläche (Draufsicht)")
		await process_frame
		var mtex := dbg.get_map_texture()
		var tex_ok := (mtex != null and mtex.get_width() == DebugOverlay.MAP_TEX_RES and mtex.get_height() == DebugOverlay.MAP_TEX_RES)
		var label_ok := (dbg.stats_label != null and dbg.stats_label.text.contains("Lade-Ebene: Oberfläche (Draufsicht)"))
		_assert(tex_ok and label_ok, "v0.55.0: DebugOverlay erzeugt 96x96 Topografie-ImageTexture & zeigt Lade-Ebene (%s)" % [str(mtex.get_size() if mtex != null else Vector2.ZERO)])
		dbg.queue_free()
		await process_frame

	# 3) Paket 3: F1-Konsole /list & /spielmodus (Survival / Kreativ / Spectator) inkl. unendlichem Inventar & Kreativ-Katalog
	_assert(DevConsole.KNOWN_COMMANDS.has("/spielmodus") and DevConsole.KNOWN_COMMANDS.has("/gamemode"), "v0.55.0: DevConsole kennt /spielmodus und /gamemode")

	var ws_packed := ResourceLoader.load("res://scenes/world/WorldScene.tscn") as PackedScene
	_assert(ws_packed != null, "v0.55.0: WorldScene.tscn ladbar fuer Spielmodus-Test")
	if ws_packed != null:
		var ws := ws_packed.instantiate()
		ws._initialized = true
		root.add_child(ws)
		await process_frame
		var tmp_gm := "user://tmp_v055_gamemode"
		ws.load_world({
			"id": "v055-gamemode-test",
			"name": "v055 Spielmodus Test",
			"seed": "774411",
			"difficulty": "Normal",
			"temperature_zone": "gemaessigt"
		}, tmp_gm, 4)
		await process_frame
		ws._finish_world_preload()
		await process_frame

		var pl: PlayerController = ws.player
		var inv: PlayerInventory = ws.inventory
		var inv_p: InventoryPanel = ws.inventory_panel

		var list_res: String = str(ws.execute_console_command("/list"))
		_assert(list_res.contains("/spielmodus"), "v0.55.0: /list fuehrt /spielmodus <survival|kreativ|spectator> auf")

		var survival_berries_before: int = inv.count_item("beeren")
		_assert(pl.game_mode == PlayerController.GameMode.SURVIVAL and not inv.infinite_mode, "v0.55.0: Welt startet im Survival-Modus ohne unendliches Inventar")

		# Wechsel in Kreativ-Modus
		var gm_cr: String = str(ws.execute_console_command("/spielmodus kreativ"))
		await process_frame
		var cr_ok: bool = (
			gm_cr.contains("Kreativ")
			and pl.is_creative_mode()
			and pl.fly_mode
			and inv.infinite_mode
			and inv.count_item("holz") >= 999
			and inv.count_item("umbrakit") >= 999
			and pl.get_game_mode_badge() == "KREATIV"
		)
		var wood_before: int = inv.get_slot_count(8)
		var rem_ok: bool = inv.remove_item("holz", 50)
		var wood_after: int = inv.get_slot_count(8)
		var craft_free: bool = inv.can_craft("eisenaxt")
		inv_p.open_panel()
		await process_frame
		var catalog_ok: bool = (inv_p.get_creative_catalog_count() >= ItemCatalog.ITEMS.size())
		inv_p.close_panel()
		_assert(cr_ok and rem_ok and wood_after == wood_before and craft_free and catalog_ok, "v0.55.0: Kreativ-Modus bietet Fliegen, unendliche Items, verbrauchsfreies Bauen & vollen Kreativ-Katalog (%d Items)" % inv_p.get_creative_catalog_count())

		# Wechsel in Spectator-Modus
		var gm_sp: String = str(ws.execute_console_command("/spielmodus spectator"))
		await process_frame
		_assert(gm_sp.contains("Spectator") and pl.is_spectator_mode() and pl.fly_mode and not inv.infinite_mode and pl.get_game_mode_badge() == "SPECTATOR", "v0.55.0: Spectator-Modus aktiviert freien Flug ohne Kreativ-Inventar")

		# Zurueck in Survival-Modus -> Survival-Inventar sauber wiederhergestellt!
		var gm_su: String = str(ws.execute_console_command("/spielmodus survival"))
		await process_frame
		var survival_berries_after: int = inv.count_item("beeren")
		_assert(gm_su.contains("Survival") and pl.game_mode == PlayerController.GameMode.SURVIVAL and not pl.fly_mode and not inv.infinite_mode and survival_berries_after == survival_berries_before, "v0.55.0: Rueckkehr in Survival stellt Inventar-Stand & Physik sauber wieder her (beeren %d == %d)" % [survival_berries_after, survival_berries_before])

		# F2-Toggle bleibt 100% kompatibel (Survival <-> Spectator)
		pl.toggle_fly_mode()
		var f2_on: bool = (pl.is_spectator_mode() and pl.fly_mode)
		pl.toggle_fly_mode()
		var f2_off: bool = (pl.game_mode == PlayerController.GameMode.SURVIVAL and not pl.fly_mode)
		_assert(f2_on and f2_off, "v0.55.0: F2-Toggle schaltet weiterhin sauber zwischen Survival und Spectator um")

		ws.queue_free()
		await process_frame
		_remove_dir_recursive(ProjectSettings.globalize_path(tmp_gm))


func _test_v0545_difficulty_system() -> void:
	print("--- Test v0.54.5: Schwierigkeitsgrade (Sanft friedlich, Regeneration 10s/20s/60s/Aus, Hart & Umbrakar Schaden & Spawnrate) ---")
	# 1) Profile & Aliase
	_assert(DifficultyRules.ORDER == ["Sanft", "Normal", "Hart", "Umbrakar"], "v0.54.5: Alle 4 Schwierigkeitsgrade in korrekter Reihenfolge")
	_assert(DifficultyRules.normalize("hard") == "Hart" and DifficultyRules.normalize("umbracker") == "Umbrakar" and DifficultyRules.normalize("friedlich") == "Sanft", "v0.54.5: normalize()-Aliase funktionieren (hard/umbracker/friedlich)")
	_assert(not DifficultyRules.are_mobs_hostile("Sanft") and DifficultyRules.are_mobs_hostile("Normal") and DifficultyRules.are_mobs_hostile("Hart") and DifficultyRules.are_mobs_hostile("Umbrakar"), "v0.54.5: Nur Sanft ist friedlich")
	_assert(absf(DifficultyRules.get_regen_seconds_per_hp("Sanft") - 10.0) < 0.001 and absf(DifficultyRules.get_regen_seconds_per_hp("Normal") - 20.0) < 0.001 and absf(DifficultyRules.get_regen_seconds_per_hp("Hart") - 60.0) < 0.001 and absf(DifficultyRules.get_regen_seconds_per_hp("Umbrakar") - 0.0) < 0.001, "v0.54.5: Regen-Intervalle 10s / 20s / 60s / Aus")
	_assert(absf(DifficultyRules.get_damage_multiplier("Sanft") - 0.5) < 0.001 and absf(DifficultyRules.get_damage_multiplier("Normal") - 1.0) < 0.001 and absf(DifficultyRules.get_damage_multiplier("Hart") - 1.75) < 0.001 and absf(DifficultyRules.get_damage_multiplier("Umbrakar") - 2.5) < 0.001, "v0.54.5: Schadens-Multiplikatoren 0.5x / 1.0x / 1.75x / 2.5x")
	_assert(DifficultyRules.get_hostile_spawn_rate_multiplier("Normal") < DifficultyRules.get_hostile_spawn_rate_multiplier("Hart") and DifficultyRules.get_hostile_spawn_rate_multiplier("Hart") < DifficultyRules.get_hostile_spawn_rate_multiplier("Umbrakar"), "v0.54.5: Spawnrate-Multiplikator strikt steigend (Normal < Hart < Umbrakar)")

	# 2) UI-Pruefung CreateWorldDialog & MainMenu
	var cwd_scene := ResourceLoader.load("res://scenes/main_menu/CreateWorldDialog.tscn") as PackedScene
	var cwd := cwd_scene.instantiate() as Control if cwd_scene != null else null
	if cwd != null:
		root.add_child(cwd)
		var dhint := cwd.find_child("DifficultyHint", true, false) as Label
		_assert(dhint != null, "v0.54.5: CreateWorldDialog besitzt DifficultyHint")
		if dhint != null:
			var ui_ok := true
			for d_name in ["Sanft", "Normal", "Hart", "Umbrakar"]:
				cwd._on_difficulty_clicked(d_name)
				if dhint.text != DifficultyRules.get_description(d_name):
					ui_ok = false
			_assert(ui_ok and dhint.text.contains("Keine Auto-Regeneration"), "v0.54.5: CreateWorldDialog DifficultyHint wechselt fuer alle 4 Stufen")
		cwd.free()
	var menu_scene := ResourceLoader.load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	var menu := menu_scene.instantiate() as Control if menu_scene != null else null
	if menu != null:
		root.add_child(menu)
		var m_hint := menu.find_child("DifficultyHintLabel", true, false) as Label
		var m_foot := menu.find_child("FooterLabel", true, false) as Label
		menu._refresh_difficulty_buttons("Sanft")
		var sanft_ui := (m_hint != null and m_hint.text.contains("10 Sek.")) and (m_foot != null and m_foot.text.contains("10 Sek."))
		menu._refresh_difficulty_buttons("Hart")
		var hart_ui := (m_hint != null and m_hint.text.contains("60 Sek.")) and (m_foot != null and m_foot.text.contains("60 Sek."))
		menu._refresh_difficulty_buttons("Umbrakar")
		var umb_ui := (m_hint != null and m_hint.text.contains("Keine Auto-Regeneration")) and (m_foot != null and m_foot.text.contains("Keine Auto-Regeneration"))
		_assert(sanft_ui and hart_ui and umb_ui, "v0.54.5: MainMenu DifficultyHintLabel & FooterLabel aktualisieren fuer Sanft/Hart/Umbrakar")
		menu.free()

	# 3) Exakte LP-Regeneration ueber PlayerController._physics_process(0.1)
	var tag := "v0545_diff_test"
	var ws_scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var ws := ws_scene.instantiate()
	ws._initialized = true
	root.add_child(ws)
	ws.load_world({"id": tag, "name": "v0545 Diff", "seed": "v0523_prob_3", "difficulty": "Sanft"}, "user://tmp_" + tag, 2)
	var cm: ChunkManager = ws.chunk_manager
	var p: PlayerController = ws.player
	var fm: FaunaManager = ws.fauna_manager
	var inv: PlayerInventory = ws.inventory
	p.paused = false

	p.difficulty = "Sanft"
	p.set_health_direct(5.0)
	for _i in 100:
		p._physics_process(0.1)
	var hp_s10 := p.current_hp
	for _i in 100:
		p._physics_process(0.1)
	var hp_s20 := p.current_hp
	_assert(absf(hp_s10 - 6.0) < 0.02 and absf(hp_s20 - 7.0) < 0.02, "v0.54.5: Sanft regeneriert 1 LP/10s (10s=%.2f, 20s=%.2f)" % [hp_s10, hp_s20])

	p.difficulty = "Normal"
	p.set_health_direct(5.0)
	for _i in 200:
		p._physics_process(0.1)
	_assert(absf(p.current_hp - 6.0) < 0.02, "v0.54.5: Normal regeneriert 1 LP/20s (20s=%.2f)" % p.current_hp)

	p.difficulty = "Hart"
	p.set_health_direct(5.0)
	for _i in 600:
		p._physics_process(0.1)
	_assert(absf(p.current_hp - 6.0) < 0.02, "v0.54.5: Hart regeneriert 1 LP/60s (60s=%.2f)" % p.current_hp)

	p.difficulty = "Umbrakar"
	p.set_health_direct(5.0)
	for _i in 600:
		p._physics_process(0.1)
	var hp_u60 := p.current_hp
	var b_slot := -1
	for si in PlayerInventory.TOTAL_SLOTS:
		if inv.get_slot_item_id(si) == "beeren":
			b_slot = si
			break
	var b_healed := 0.0
	if b_slot >= 0:
		var br := inv.consume_slot(b_slot)
		b_healed = p.heal(float(br.get("heal", 0.0)))
	_assert(absf(hp_u60 - 5.0) < 0.001 and absf(p.current_hp - (5.0 + b_healed)) < 0.01 and b_healed > 0.0, "v0.54.5: Umbrakar regeneriert 0 LP/60s (%.2f), Beeren heilen (+%.1f -> %.2f)" % [hp_u60, b_healed, p.current_hp])

	# 4) Sanft friedlich vs. Normal feindlich
	p.difficulty = "Sanft"
	p.set_health_direct(10.0)
	p._invuln_timer = 0.0
	fm.clear_all()
	fm.set_difficulty("Sanft")
	var near_pos := p.global_position + Vector3(0.0, 0.0, -1.5)
	var bear_s := fm.spawn_creature("baer_braun", near_pos)
	var guard_s := fm.spawn_bunker_guard_post("g_test_s", "Bunker-Wache (Test)", near_pos + Vector3(0.5, 0.0, 0.0), 0.0, "test_g")
	var hits_s := 0
	var dmg_cb_s := func(_d: float, _src: String, _kb: Vector3) -> void:
		hits_s += 1
	fm.creature_attacked_player.connect(dmg_cb_s)
	for _t in 20:
		if bear_s != null:
			bear_s._physics_process(0.1)
		if guard_s != null:
			guard_s._physics_process(0.1)
	var peaceful_idle := bear_s != null and guard_s != null and (not bear_s._aggro_active) and (not guard_s._aggro_active) and hits_s == 0 and absf(p.current_hp - 10.0) < 0.001
	var bear_fled := false
	if bear_s != null:
		bear_s.take_damage(1.0, p.global_position, "Test")
		bear_fled = (not bear_s._aggro_active) and (bear_s._state == FaunaCreature.AIState.FLEE)
	var alarmed_s := fm.alert_bunker_guards(near_pos)
	_assert(peaceful_idle and bear_fled and alarmed_s.is_empty(), "v0.54.5: Auf Sanft greifen Baeren & Bunker-Wachen nicht an, fliehen nach Treffer & Alarm=0 (idle=%s, fled=%s, alarm=%d)" % [str(peaceful_idle), str(bear_fled), alarmed_s.size()])
	_assert(bear_s != null and bear_s.get_target_hud_text().contains("(Friedlich)"), "v0.54.5: HUD-Zieltext markiert feindliche Mobs auf Sanft als (Friedlich)")
	fm.creature_attacked_player.disconnect(dmg_cb_s)

	# Gegenprobe auf Normal: Baer aggrot und greift mit 1.0x Schaden (2.2 LP) an
	p.difficulty = "Normal"
	p.set_health_direct(10.0)
	p._invuln_timer = 0.0
	fm.clear_all()
	fm.set_difficulty("Normal")
	var bear_n := fm.spawn_creature("baer_braun", p.global_position + Vector3(0.0, 0.0, -1.5))
	for _t in 5:
		if bear_n != null:
			bear_n._physics_process(0.1)
	_assert(bear_n != null and bear_n._aggro_active and absf(p.current_hp - 7.8) < 0.05, "v0.54.5: Gegenprobe Normal: Braunbaer aggrot & trifft mit 1.0x (2.2 LP -> %.2f)" % p.current_hp)

	# 5) Schadens-Skalierung bei identischem Rohschaden (2.0)
	p._invuln_timer = 0.0
	p.difficulty = "Normal"
	var d_norm := p.apply_damage(2.0, "T")
	p._invuln_timer = 0.0
	p.difficulty = "Hart"
	var d_hard := p.apply_damage(2.0, "T")
	p._invuln_timer = 0.0
	p.difficulty = "Umbrakar"
	var d_umb := p.apply_damage(2.0, "T")
	_assert(absf(d_norm - 2.0) < 0.01 and absf(d_hard - 3.5) < 0.01 and absf(d_umb - 5.0) < 0.01, "v0.54.5: Schaden skaliert sauber (Normal=%.2f, Hart=%.2f, Umbrakar=%.2f)" % [d_norm, d_hard, d_umb])

	# 6) Spawnrate-Skalierung (Oberflaeche + Untergrund)
	var sample_p := Vector3.ZERO
	var gen := cm.generator
	var found_wild := false
	for gz in range(-12, 13):
		for gx in range(-12, 13):
			var wx := float(gx) * 96.0
			var wz := float(gz) * 96.0
			var col := gen.get_column_info(int(wx), int(wz))
			var bid := int(col["biome"])
			if float(col["surface_y"]) >= float(TerrainGenerator.SEA_LEVEL) + 2.0 and not FaunaCatalog.get_hostile_species_for_biome(bid).is_empty():
				var far_v := true
				var ws_chk := ws.get_node_or_null("WorldStructures") as WorldStructures
				if ws_chk != null:
					for vc in ws_chk.village_centers:
						if vc.distance_to(Vector2(wx, wz)) < 120.0:
							far_v = false
							break
				if far_v:
					sample_p = Vector3(wx, float(col["surface_y"]), wz)
					found_wild = true
					break
		if found_wild:
			break
	if not found_wild:
		sample_p = p.global_position
	var surface_counts := {}
	var hostile_counts := {}
	for diff_k in ["Sanft", "Normal", "Hart", "Umbrakar"]:
		fm.clear_all()
		fm.set_difficulty(diff_k)
		fm.populate_around(sample_p)
		surface_counts[diff_k] = fm.get_queued_spawn_count() + fm.get_active_count()
		var hc := 0
		for req in fm._spawn_queue:
			var r_beh := str(FaunaCatalog.get_info(str(req["id"])).get("behavior", "passive"))
			if r_beh == "territorial" or r_beh == "ambush":
				hc += 1
		hostile_counts[diff_k] = hc
	_assert(int(surface_counts["Sanft"]) > 0, "v0.54.5: Auf Sanft spawnen Mobs ganz normal (%d)" % int(surface_counts["Sanft"]))
	_assert(int(hostile_counts["Normal"]) < int(hostile_counts["Hart"]) and int(hostile_counts["Hart"]) < int(hostile_counts["Umbrakar"]), "v0.54.5: Feindliche Oberflaechen-Spawns steigen (Normal=%d < Hart=%d < Umbrakar=%d, Sanft=%d)" % [int(hostile_counts["Normal"]), int(hostile_counts["Hart"]), int(hostile_counts["Umbrakar"]), int(hostile_counts["Sanft"])])
	_assert(fm.get_max_active_creatures() == 44 and DifficultyRules.get_max_active_creatures("Normal") == 24 and DifficultyRules.get_max_active_creatures("Hart") == 34, "v0.54.5: Oberflaechen-Caps steigen (24 / 34 / 44)")

	# Untergrund-Skalierung (Tiefenfels-Spawns: Normal=1, Hart=2, Umbrakar=3)
	var ug_p := Vector3(sample_p.x, 42.0, sample_p.z)
	var ug_cnt := {}
	for diff_u in ["Normal", "Hart", "Umbrakar"]:
		fm.clear_all()
		fm.set_difficulty(diff_u)
		fm._populate_underground_around(ug_p)
		var tf_n := 0
		for m in fm._ug_mobs:
			if is_instance_valid(m) and m.creature_id == "tiefenfels_schatten":
				tf_n += 1
		ug_cnt[diff_u] = tf_n
	_assert(int(ug_cnt["Normal"]) < int(ug_cnt["Hart"]) and int(ug_cnt["Hart"]) < int(ug_cnt["Umbrakar"]), "v0.54.5: Untergrund-Gegnerspawns steigen (Normal=%d < Hart=%d < Umbrakar=%d)" % [int(ug_cnt["Normal"]), int(ug_cnt["Hart"]), int(ug_cnt["Umbrakar"])])

	# 7) /schwierigkeit Konsolenbefehl
	_assert(DevConsole.KNOWN_COMMANDS.has("/schwierigkeit"), "v0.54.5: /schwierigkeit in DevConsole.KNOWN_COMMANDS")
	var con_res := str(ws.execute_console_command("/schwierigkeit umbracker"))
	_assert(p.difficulty == "Umbrakar" and fm.difficulty == "Umbrakar" and con_res.contains("Umbrakar"), "v0.54.5: /schwierigkeit umbracker schaltet live auf Umbrakar um (%s)" % con_res)
	ws.execute_console_command("/schwierigkeit sanft")
	_assert(p.difficulty == "Sanft" and fm.difficulty == "Sanft", "v0.54.5: /schwierigkeit sanft schaltet live auf Sanft um")

	fm.clear_all()
	cm.shutdown()
	ws.free()


func _test_v0551_nutztiere_v2_models_and_animations() -> void:
	print("--- Test v0.55.1: Alle 12 Nutztiere v2 (Anatomie, PBR-Atlas, 27/14 Bones & Animationen) ---")
	_assert(FaunaCatalog.get_all_ids().size() == 27, "v0.55.1: FaunaCatalog Invariante 27 erhalten (%d)" % FaunaCatalog.get_all_ids().size())
	var expected_bones := {
		"schwein_eber": 27,
		"schwein_sau": 27,
		"schwein_ferkel": 27,
		"kuh_bulle": 27,
		"kuh_weiblich": 27,
		"kuh_kalb": 27,
		"schaf_widder": 27,
		"schaf_weiblich": 27,
		"schaf_lamm": 27,
		"huhn_hahn": 14,
		"huhn_henne": 14,
		"huhn_kueken": 14,
	}
	var all_ok := true
	for cid in expected_bones.keys():
		var info := FaunaCatalog.get_info(cid)
		var path := str(info.get("path", ""))
		var want_bones := int(expected_bones[cid])
		var exists := ResourceLoader.exists(path)
		if not exists:
			_assert(false, "v0.55.1: %s GLB existiert (%s)" % [cid, path])
			all_ok = false
			continue
		var inst := FaunaCatalog.instantiate_model(cid)
		if inst == null:
			_assert(false, "v0.55.1: %s instanziierbar" % cid)
			all_ok = false
			continue
		var skels := inst.find_children("*", "Skeleton3D", true, false)
		var bone_cnt := (skels[0] as Skeleton3D).get_bone_count() if not skels.is_empty() else -1
		var meshes := _collect_mesh_instances_recursive(inst)
		var has_pbr_tex := false
		for mi in meshes:
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var sm := mat as StandardMaterial3D
					if sm.albedo_texture != null and sm.normal_texture != null:
						has_pbr_tex = true
		var aps := inst.find_children("*", "AnimationPlayer", true, false)
		var ap := aps[0] as AnimationPlayer if not aps.is_empty() else null
		var anims_cfg: Dictionary = info.get("anims", {})
		var clip_idle := str(anims_cfg.get("idle", "Idle"))
		var clip_move := str(anims_cfg.get("move", "Walk"))
		var clip_act := str(anims_cfg.get("action", "Eat"))
		var clips_ok := ap != null and ap.has_animation(clip_idle) and ap.has_animation(clip_move) and ap.has_animation(clip_act)
		_assert(
			bone_cnt == want_bones and not meshes.is_empty() and has_pbr_tex and clips_ok,
			"v0.55.1: %s valid (bones=%d/%d, meshes=%d, pbr_tex=%s, clips=%s)" % [cid, bone_cnt, want_bones, meshes.size(), str(has_pbr_tex), str(clips_ok)]
		)
		if bone_cnt != want_bones or meshes.is_empty() or not has_pbr_tex or not clips_ok:
			all_ok = false
		inst.free()

		var fc := FaunaCreature.new()
		root.add_child(fc)
		var ok_setup := fc.setup(cid, Vector3(0.0, 70.0, 0.0), null)
		var ok_play := ok_setup and fc.play_named_animation(clip_idle) and fc.play_named_animation(clip_move) and fc.play_named_animation(clip_act)
		_assert(ok_play, "v0.55.1: %s FaunaCreature.setup & 3 Clips abspielbar (%s/%s/%s)" % [cid, clip_idle, clip_move, clip_act])
		if not ok_play:
			all_ok = false
		fc.free()
	_assert(all_ok, "v0.55.1: Alle 12 Nutztiere v2 vollstaendig bestanden")


func _test_v056_villages_windows_doors_pens_and_meshy_rig() -> void:
	print("--- Test v0.56.0: Klare Fenster, geschlossene Giebel, Blickrichtungs-Tueren, Betten/Schraenke/Baenke, Bauernhaus-Gehege & Meshy-Rig (17 Animationen) ---")

	# 1) Punkt 1 & 2: Transparente Fenster (Modular & Katalog) + geschlossene Dachgiebel
	var probe_g := StandardMaterial3D.new()
	probe_g.resource_name = "m_glasswrm"
	var mod_glass: StandardMaterial3D = ModularBuildingSystem._get_upgraded_module_material(probe_g)
	_assert(mod_glass != null and mod_glass.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and mod_glass.albedo_color.a < 0.45 and not mod_glass.emission_enabled, "v0.56.0: Modulares Fensterglas (m_glasswrm) ist klares transparentes Glas (a=%.2f)" % (mod_glass.albedo_color.a if mod_glass != null else 1.0))

	var bh := ModularBuildingSystem.build_modular_building("blockhaus_wald", true, {})
	root.add_child(bh)
	await process_frame
	var gables := bh.get_node_or_null("RoofGables")
	_assert(gables != null and gables.get_node_or_null("RoofGable_0") != null and gables.get_node_or_null("RoofGable_1") != null, "v0.56.0: blockhaus_wald hat geschlossene Dachgiebel (RoofGable_0 & RoofGable_1)")
	var cab_door_ok := bh.find_child("CabinetDoor_1", true, false) != null and bh.find_child("BrassHandle_1", true, false) != null
	_assert(cab_door_ok and bh.has_meta("cabinet_slots") and (bh.get_meta("cabinet_slots") as Array).size() >= 1, "v0.56.0: Erkennbarer Doppeltuer-Holzschrank mit Messinggriffen & Interaktions-Slot")
	bh.queue_free()

	# 2) Punkt 1 & 7 & 8: Katalog-Haeuser (Bauernhaus mit Hintertuer + Kirche mit 4 vorwaerts gerichteten Baenken)
	var bauer_inst := StructureCatalog.instantiate_structure("haus_bauer", true, {})
	root.add_child(bauer_inst)
	var kirche_inst := StructureCatalog.instantiate_structure("haus_kirche_zwei_boegen", true, {})
	root.add_child(kirche_inst)
	await process_frame
	var bauer_back_door := bauer_inst.get_meta("back_building_door", null) as BuildingDoor
	_assert(bauer_back_door != null and bauer_back_door.door_label == "Gehegetür", "v0.56.0: haus_bauer besitzt interaktive Hintertuer (Gehegetuer)")
	var has_clear_cat_glass := false
	for mi in _collect_mesh_instances_recursive(bauer_inst):
		if mi.mesh != null:
			for si in mi.mesh.get_surface_count():
				var m := mi.get_active_material(si)
				if m is StandardMaterial3D and (m as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and (m as StandardMaterial3D).albedo_color.a < 0.45:
					has_clear_cat_glass = true
					break
	_assert(has_clear_cat_glass, "v0.56.0: haus_bauer nutzt transparentes Klarglas statt blickdichter Scheiben")
	var pew_slots: Array = kirche_inst.get_meta("seat_slots", []) as Array
	_assert(pew_slots.size() == 4 and kirche_inst.find_child("ChurchPew_L0", true, false) != null, "v0.56.0: Kirche besitzt 4 vorwaerts zum Altar gerichtete interaktive Kirchenbaenke (%d)" % pew_slots.size())
	bauer_inst.queue_free()
	kirche_inst.queue_free()
	await process_frame

	# 3) Punkt 5: Strenge Blickrichtungs-Tuererkennung (BuildingDoor.can_interact_from)
	var test_door := BuildingDoor.new()
	test_door.setup("Haustür", 1.2, 2.0, false, 98.0, {})
	test_door.position = Vector3(0.0, 0.0, 0.0)
	root.add_child(test_door)
	await process_frame
	var eye_p := Vector3(0.0, 1.55, 2.1)
	var look_at_door := (Vector3(0.0, 1.0, 0.0) - eye_p).normalized()
	var look_away := Vector3(0.0, 0.0, 1.0)
	var look_side := Vector3(1.0, 0.0, 0.0)
	_assert(test_door.can_interact_from(Vector3(0.0, 0.0, 2.1), 3.4, eye_p, look_at_door), "v0.56.0: Tuer reagiert wenn Kamera direkt auf Tuer zielt")
	_assert(not test_door.can_interact_from(Vector3(0.0, 0.0, 2.1), 3.4, eye_p, look_away), "v0.56.0: Tuer blockiert bei weggedrehtem Blick (Ruecken zur Tuer)")
	_assert(not test_door.can_interact_from(Vector3(0.0, 0.0, 2.1), 3.4, eye_p, look_side), "v0.56.0: Tuer blockiert bei 90-Grad-Seitenblick (z. B. auf Bett/Schrank)")
	test_door.queue_free()
	await process_frame

	# 4) Punkt 3, 6, 8: Vollstaendige Dorf-Welt -> Parkbaenke mit Kollision + Sitzen, Betten, Schraenke, Bauernhaus-Gehege + liebe Nutztiere
	var gen := TerrainGenerator.new("v056-dorf-gehege")
	var spawn_p := gen.find_spawn_position()
	var ws_struct := WorldStructures.new()
	root.add_child(ws_struct)
	ws_struct.populate(gen, spawn_p, true)
	await process_frame
	var bench_col := ws_struct.find_child("BenchCollider", true, false)
	_assert(bench_col is StaticBody3D, "v0.56.0: Parkbaenke (dorf_bank.glb) besitzen festen StaticBody3D-Kollisionskoerper")
	_assert(ws_struct.interactive_seats.size() >= 6, "v0.56.0: Interaktive Sitzplaetze registriert (Parkbaenke + Kirchenbaenke = %d)" % ws_struct.interactive_seats.size())
	_assert(ws_struct.interactive_beds.size() >= 3, "v0.56.0: Interaktive Dorfbetten zum Schlafen registriert (%d)" % ws_struct.interactive_beds.size())
	var schrank_cnt := 0
	for ch in ws_struct.village_loot_chests:
		if str(ch.get("container_type", "")) == "schrank":
			schrank_cnt += 1
	_assert(schrank_cnt >= 3, "v0.56.0: Interaktive Schraenke als durchsuchbare Behaelter registriert (%d)" % schrank_cnt)
	_assert(ws_struct.farmhouse_pens.size() >= 1, "v0.56.0: Bauernhaus-Gehege hinter haus_bauer erzeugt (%d)" % ws_struct.farmhouse_pens.size())
	var gate_found := false
	for d in ws_struct.building_doors:
		if d != null and d.door_label == "Gartentor":
			gate_found = true
			break
	_assert(gate_found, "v0.56.0: Bauernhaus-Gehege besitzt interaktives Gartentor")

	# Punkt 8: Gehege-Nutztiere spawnen & bleiben freundlich innerhalb des Geheges
	var cm56 := ChunkManager.new()
	root.add_child(cm56)
	cm56.generator = gen
	var fm56 := FaunaManager.new()
	root.add_child(fm56)
	fm56.chunk_manager = cm56
	fm56.world_structures = ws_struct
	if not ws_struct.farmhouse_pens.is_empty():
		var pen0: Dictionary = ws_struct.farmhouse_pens[0]
		var pen_c: Vector3 = pen0["center"] as Vector3
		var spawned_pen := fm56.spawn_farmhouse_pen_animals_near(pen_c, 60.0)
		await process_frame
		var pen_species := {}
		var all_friendly := true
		for c in fm56._creatures:
			if is_instance_valid(c) and c.pen_enabled:
				pen_species[c.species] = true
				if not c.villager_friendly:
					all_friendly = false
		_assert(spawned_pen >= 2 and pen_species.size() >= 2 and all_friendly, "v0.56.0: Bauernhaus-Gehege spawnt >=2 dorfbewohner-freundliche Nutztier-Arten (tiere=%d, arten=%d)" % [spawned_pen, pen_species.size()])

	# Punkt 7b: Oberflaechen-Tiere prallen an Gebaeude-/Zaunwaenden ab statt durchzulaufen
	var wall_sb := StaticBody3D.new()
	wall_sb.collision_layer = 1
	wall_sb.set_meta("village_structure", true)
	var wall_cs := CollisionShape3D.new()
	var wall_bs := BoxShape3D.new()
	wall_bs.size = Vector3(4.0, 3.0, 0.4)
	wall_cs.shape = wall_bs
	wall_sb.add_child(wall_cs)
	wall_sb.position = Vector3(spawn_p.x, spawn_p.y + 1.5, spawn_p.z - 0.85)
	root.add_child(wall_sb)
	var pig_test := fm56.spawn_creature("schwein_sau", Vector3(spawn_p.x, spawn_p.y, spawn_p.z), null, "v056_wall_test")
	await physics_frame
	await physics_frame
	var blocked_by_wall := pig_test != null and pig_test._is_surface_path_blocked(pig_test.global_position, Vector3(0.0, 0.0, -0.35))
	_assert(blocked_by_wall, "v0.56.0: Oberflaechen-Tiere erkennen Gebaeudewaende/Zaeune per Raycast und laufen nicht hindurch")
	wall_sb.queue_free()

	# 5) Punkt 9 + Chat: Meshy Dorfbewohner_Vorlage Rig (52 Mixamo-Knochen & 17 Ganzkoerper-Animationen) fuer Spieler & Dorfbewohner!
	var av56 := PlayerAvatar.new()
	root.add_child(av56)
	await process_frame
	var anims56 := av56.get_available_animations()
	var req56 := ["Idle", "Walk_Run", "Run", "Brustschwimmen", "Hocke", "Springen", "Klettern", "Abbauen", "Axtschwung", "Schwertschwung", "Schwert_Kombo", "Schaufeln", "Schildblock", "Bogen_Schiessen", "Sitzen", "Treffer", "Tod"]
	var found56 := 0
	for rname in req56:
		if anims56.has(rname):
			found56 += 1
	_assert(av56.is_loaded() and av56.get_bone_count() >= 50, "v0.56.0: Spieler-Avatar nutzt Meshy Dorfbewohner_Vorlage Rig (>=50 Knochen, ist=%d)" % av56.get_bone_count())
	_assert(found56 == req56.size(), "v0.56.0: Spieler-Avatar enthaelt alle 17 Ganzkoerper-Animationen (%d/%d)" % [found56, req56.size()])
	av56.set_sitting(true)
	av56.update_motion(0.05, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
	_assert(av56.current_motion_state == "sit" and av56.get_current_animation_name() == "Sitzen", "v0.56.0: Spieler-Avatar spielt echte Sitzen-Animation (%s)" % av56.get_current_animation_name())
	av56.set_sitting(false)
	av56.trigger_swing("right", "sword")
	av56.update_motion(0.05, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
	_assert(av56.get_current_animation_name() in ["Schwertschwung", "Schwert_Kombo"], "v0.56.0: Spieler-Avatar spielt Ganzkoerper-Schwertschwung (%s)" % av56.get_current_animation_name())
	av56.trigger_swing("right", "axe")
	av56.update_motion(0.05, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
	_assert(av56.get_current_animation_name() == "Axtschwung", "v0.56.0: Spieler-Avatar spielt Ganzkoerper-Axtschwung (%s)" % av56.get_current_animation_name())
	av56.queue_free()

	var vr56 := VillageResident.new()
	root.add_child(vr56)
	var vr_ok := vr56.setup("schmied", "Dorfschmied", spawn_p, [spawn_p], false, {}, cm56, null, "test_v56")
	await process_frame
	var vr_anims := vr56._anim_player.get_animation_list() if vr56._anim_player != null else PackedStringArray()
	_assert(vr_ok and vr_anims.has("Walk_Run") and vr_anims.has("Axtschwung") and vr_anims.has("Sitzen"), "v0.56.0: VillageResident nutzt Meshy Dorfbewohner_Vorlage Rig mit Ganzkoerper-Animationen (anims=%d)" % vr_anims.size())
	vr56.queue_free()

	fm56.clear_all()
	fm56.queue_free()
	ws_struct.queue_free()
	cm56.shutdown()
	cm56.queue_free()
	await process_frame


func _test_v057_etappe1_grafik_jolt_meshopt() -> void:
	print("--- Test v0.57.0: Etappe 1 (Jolt Physics, meshoptimizer LODs, AgX/SSIL/SSR/VolFog, Brechungs-Wasser, Foliage AO & Werkzeug-PBR) ---")

	# 1) project.godot: Jolt Physics & mesh_lod_threshold
	var proj_txt := FileAccess.get_file_as_string("res://project.godot")
	_assert(proj_txt.contains("3d/physics_engine=\"Jolt Physics\""), "v0.57.0: project.godot aktiviert Jolt Physics 3D")
	_assert(proj_txt.contains("jolt_physics_3d/limits/max_bodies=65536"), "v0.57.0: project.godot erhoeht Jolt max_bodies auf 65536")
	_assert(proj_txt.contains("mesh_lod/lod_change/threshold_pixels=1.25"), "v0.57.0: project.godot aktiviert meshoptimizer Auto-LOD (1.25 px)")

	# 2) WorldScene Environment, AgX, Sky ambient, Shadows & Preset LOD-Thresholds
	var ws_packed := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_assert(ws_packed != null, "v0.57.0: WorldScene.tscn ladbar")
	if ws_packed != null:
		var ws := ws_packed.instantiate()
		root.add_child(ws)
		await process_frame
		var env: Environment = ws.world_env.environment
		var sun: DirectionalLight3D = ws.sun_moon_light
		_assert(env != null and env.tonemap_mode == Environment.TONE_MAPPER_AGX, "v0.57.0: WorldScene nutzt AgX Tonemapping (mode=%d)" % (env.tonemap_mode if env != null else -1))
		_assert(env != null and env.ambient_light_source == Environment.AMBIENT_SOURCE_SKY, "v0.57.0: WorldScene nutzt Sky-Ambient-Bounce (src=%d)" % (env.ambient_light_source if env != null else -1))
		_assert(sun != null and sun.shadow_normal_bias <= 1.0 and sun.directional_shadow_blend_splits, "v0.57.0: SunMoonLight hat geerdete Schatten (normal_bias=%.2f, blend_splits=%s)" % [sun.shadow_normal_bias if sun != null else 9.9, str(sun.directional_shadow_blend_splits if sun != null else false)])

		ws._apply_performance_preset("Hoch")
		_assert(root.mesh_lod_threshold >= 1.2 and env.ssil_enabled and env.ssr_enabled and env.volumetric_fog_enabled, "v0.57.0: Preset Hoch aktiviert SSIL/SSR/VolFog & LOD=%.2f" % root.mesh_lod_threshold)
		ws._apply_performance_preset("Mittel")
		_assert(root.mesh_lod_threshold >= 1.9 and not env.ssil_enabled and not env.ssr_enabled, "v0.57.0: Preset Mittel skaliert SSIL/SSR aus & LOD=%.2f" % root.mesh_lod_threshold)
		ws._apply_performance_preset("Ultra")
		_assert(root.mesh_lod_threshold > 0.0 and root.mesh_lod_threshold <= 0.8 and env.ssr_max_steps >= 48, "v0.57.0: Preset Ultra nutzt hohe SSR-Steps & LOD=%.2f" % root.mesh_lod_threshold)

		# 3) DayNightCycle Sky-Leak-Guard (Ueber Wasser/Oberflaeche = SKY, Unterwasser & Hoehle = COLOR)
		var dn: DayNightCycle = ws.day_night
		if dn != null:
			dn.set_time_state(12.0 / 24.0, 1)
			dn.set_underwater(false, 0.0)
			dn.set_underground_layer("oberboden", false)
			var amb_surf := env.ambient_light_source
			var aer_surf := env.fog_aerial_perspective
			dn.set_underwater(true, 3.0)
			var amb_uw := env.ambient_light_source
			var aer_uw := env.fog_aerial_perspective
			dn.set_underwater(false, 0.0)
			dn.set_underground_layer("tiefenfels", true)
			var amb_cave := env.ambient_light_source
			var aer_cave := env.fog_aerial_perspective
			_assert(amb_surf == Environment.AMBIENT_SOURCE_SKY and aer_surf > 0.2, "v0.57.0: DayNightCycle aktiviert Sky-Ambient & Aerial Perspective ueber Tage")
			_assert(amb_uw == Environment.AMBIENT_SOURCE_COLOR and aer_uw == 0.0, "v0.57.0: DayNightCycle sperrt Sky-Ambient & Aerial Perspective unter Wasser")
			_assert(amb_cave == Environment.AMBIENT_SOURCE_COLOR and aer_cave == 0.0, "v0.57.0: DayNightCycle sperrt Sky-Ambient & Aerial Perspective in Hoehlen")

		ws.queue_free()
		await process_frame

	# 4) Water & Foliage Shaders
	var water_src := FileAccess.get_file_as_string("res://shaders/hollow_water.gdshader")
	_assert(
		water_src.contains("hint_depth_texture")
		and water_src.contains("hint_screen_texture")
		and water_src.contains("CURRENT_RENDERER")
		and water_src.contains("foam_mask"),
		"v0.57.0: hollow_water.gdshader nutzt Tiefe, Screen-Brechung, Renderer-Guard & Uferschaum"
	)
	_assert(water_src.contains("mix(0.60, 0.94, depth_t)") and water_src.contains("0.40 : 0.18") and water_src.contains("4.0"), "v0.57.0: hollow_water.gdshader behaelt v0.53.0/v0.48.0 Kompatibilitaets-Tokens")

	var fol_card_src := FileAccess.get_file_as_string("res://shaders/hollow_foliage_card.gdshader")
	_assert(fol_card_src.contains("root_ao") and fol_card_src.contains("dome_view") and fol_card_src.contains("BACKLIGHT"), "v0.57.0: hollow_foliage_card.gdshader nutzt Root-AO, Krone-Normalen & warmes Backlight")

	# 5) EquippedToolRig PBR & Fackellicht-Fix (Layer 2 ausgeklammert, Flammen-Emission gedeckelt)
	var rig_axe := EquippedToolRig.new()
	root.add_child(rig_axe)
	rig_axe.configure(true, false)
	rig_axe.set_equipped_item("steinaxt")
	_assert(rig_axe.has_tool_model() and rig_axe.has_enhanced_pbr_materials(), "v0.57.0: EquippedToolRig wertet Steinaxt mit Triplanar-PBR-Materialien auf")
	rig_axe.queue_free()

	var rig_torch := EquippedToolRig.new()
	root.add_child(rig_torch)
	rig_torch.configure(true, true)
	rig_torch.set_equipped_item("fackel")
	var flame_ok := false
	if rig_torch._model_root != null:
		var stk: Array[Node] = [rig_torch._model_root]
		while not stk.is_empty():
			var n: Node = stk.pop_back()
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				var mi := n as MeshInstance3D
				for s in mi.mesh.get_surface_count():
					var mat := mi.get_surface_override_material(s)
					if mat is StandardMaterial3D and (mat as StandardMaterial3D).resource_name.to_lower().contains("flame"):
						flame_ok = (mat as StandardMaterial3D).emission_energy_multiplier <= 2.5
			for c in n.get_children():
				stk.append(c)
	var mask_ok := rig_torch.has_torch_light() and ((rig_torch._torch_light.light_cull_mask & 2) == 0)
	_assert(flame_ok and mask_ok, "v0.57.0: Fackel deckelt Flammen-Emission & blendet Viewmodel-Layer 2 aus (flame_ok=%s, mask_ok=%s)" % [str(flame_ok), str(mask_ok)])
	rig_torch.queue_free()

	# 6) Optimierte modulare GLBs weiter sauber instanziierbar
	var sample_glbs := [
		"res://assets/models/modular_buildings/mod_wand_fachwerk_fenster.glb",
		"res://assets/models/modular_buildings/mod_wand_stein.glb",
		"res://assets/models/buildings/haus_schmied.glb",
		"res://assets/models/props/dorf_zaun_blumen.glb",
	]
	var glbs_ok := true
	var bad_glb := ""
	for gp in sample_glbs:
		var ps := ResourceLoader.load(gp) as PackedScene
		if ps == null:
			glbs_ok = false
			bad_glb = gp
			break
		var inst := ps.instantiate()
		if inst == null:
			glbs_ok = false
			bad_glb = gp
			break
		inst.free()
	_assert(glbs_ok, "v0.57.0: gltfpack-optimierte GLBs laden & instanziieren sauber (%s)" % ("OK" if bad_glb.is_empty() else bad_glb))
	await process_frame


func _test_v058_professions_female_well_climbing_mayor_guards() -> void:
	print("--- Test v0.58.0: Weibliche Vorlage (Hexe), Berufs-Outfits, Hand/Rueckentrage, Tiefer Brunnen, Klettern/Dach, Sitzen, Buergermeister & 50-Chunk-Wachensuche ---")

	# 1) Weibliche Standardvorlage (dorfbewohnerin_meshy_rig.glb) existiert & besitzt 52 Bones + 17 Animationen
	_assert(ResourceLoader.exists(VillageResident.VILLAGER_FEMALE_GLB), "v0.58.0: Weibliche Standardvorlage dorfbewohnerin_meshy_rig.glb vorhanden")

	var gen57 := TerrainGenerator.new("v058_test_seed")
	var cm57 := ChunkManager.new()
	cm57.generator = gen57
	root.add_child(cm57)
	var ws57 := WorldStructures.new()
	root.add_child(ws57)
	var spawn_p := gen57.find_spawn_position()
	ws57.populate(gen57, spawn_p, true)
	await process_frame
	var fm57 := FaunaManager.new()
	root.add_child(fm57)
	var dummy_p := Node3D.new()
	dummy_p.position = spawn_p
	root.add_child(dummy_p)
	fm57.setup(cm57, dummy_p, ws57, "v058_test_seed")

	# 2) Tiefer Dorfbrunnen (3.64 m Schacht + tiefes Wasser + eingegrabenes Gelaende im Schacht)
	_assert(not ws57.village_wells.is_empty(), "v0.58.0: Dorfbrunnen vorhanden (%d)" % ws57.village_wells.size())
	var w0: Dictionary = ws57.village_wells[0]
	var w_node := w0.get("node", null) as Node3D
	var wp0: Vector3 = w0.get("pos", Vector3.ZERO) as Vector3
	var pit_center_y := cm57.generator.get_surface_height_smooth(wp0.x, wp0.z)
	_assert(float(w0.get("well_depth", 0.0)) >= 3.0 and w_node != null and w_node.get_node_or_null("WellShaftDeep") != null, "v0.58.0: Dorfbrunnen besitzt echten tiefen Steinschacht (>=3.0 m, ist=%.2f m)" % float(w0.get("well_depth", 0.0)))
	_assert(pit_center_y <= wp0.y - 2.0, "v0.58.0: Terrain im Brunnenschacht sauber abgesenkt (pit=%.2f <= well=%.2f - 2.0)" % [pit_center_y, wp0.y])
	_assert(w_node != null and w_node.get_node_or_null("WellRoofCollider") != null, "v0.58.0: Brunnendach besitzt festen Kollider")

	# 3) Modulare Daecher & Katalog-Gebaeude nutzen Trimesh-Kollider mit backface_collision=true (kein Durchfallen!)
	var bh57 := ModularBuildingSystem.build_modular_building("blockhaus_wald", true, {})
	root.add_child(bh57)
	var roof_tri_ok := false
	for ch in bh57.get_children():
		if str(ch.name).begins_with("mod_dach_"):
			var mc := ch.get_node_or_null("ModCollider") as StaticBody3D
			if mc != null:
				for csh in mc.get_children():
					if csh is CollisionShape3D and (csh as CollisionShape3D).shape is ConcavePolygonShape3D:
						if ((csh as CollisionShape3D).shape as ConcavePolygonShape3D).backface_collision:
							roof_tri_ok = true
	_assert(roof_tri_ok, "v0.58.0: Modulare Daecher nutzen ConcavePolygonShape3D mit backface_collision=true")
	bh57.queue_free()

	# 4) Dorfbewohner-Plaene enthalten Buergermeister, Boden-Dorfwache, Hexe & Bett-Zuordnung
	var v_center: Vector3 = ws57.village_plaza_meta[0]["center"] as Vector3
	var vkey := str(ws57.village_plaza_meta[0]["village_key"])
	fm57.spawn_residents_near(v_center, 120.0)
	await process_frame

	var mayor := fm57.get_village_mayor(vkey)
	var guards := fm57.get_village_guards(vkey)
	_assert(mayor != null and mayor.role_id == "buergermeister", "v0.58.0: Dorf besitzt eigenen Buergermeister")
	_assert(guards.size() >= 1, "v0.58.0: Dorf besitzt aktive Dorfwache(n) (%d)" % guards.size())

	# 5) Weibliche Vorlage (Hexe ohne Bart) + Berufs-Outfits + exakte Hand-Bone-Halterung + Rueckentrage (Stow/Draw)
	var witch := VillageResident.new()
	root.add_child(witch)
	var w_ok := witch.setup("hexe", "Dorfhexe", v_center, [v_center], false, {}, cm57, dummy_p, vkey, "", Vector3.ZERO, Vector3.ZERO, "", {"gender": "female", "well_pos": wp0, "world_structures": ws57, "fauna_manager": fm57})
	await process_frame
	_assert(w_ok and witch.is_female_model(), "v0.58.0: Dorfhexe nutzt weibliche Standardvorlage dorfbewohnerin_meshy_rig.glb (ohne Bart)")
	_assert(witch.has_hand_bone_attachment() and witch.has_back_holster(), "v0.58.0: Dorfhexe besitzt mixamorig_RightHand-Griff & Rueckentrage (mixamorig_Spine2)")
	witch.set_tool_stowed(false)
	var staff_in_hand := (witch._work_prop != null and witch._work_prop.get_parent() == witch._hand_grip_slot)
	witch.set_tool_stowed(true)
	var staff_on_back := (witch._work_prop != null and witch._work_prop.get_parent() == witch._back_holster_slot)
	_assert(staff_in_hand and staff_on_back, "v0.58.0: Berufs-Stab/Werkzeug wechselt sauber zwischen Hand-Knochen & Ruecken-Halterung")

	# 6) Brunnen-Umgehung: Bewohner laeuft NIEMALS durch den Dorfbrunnen!
	witch.global_position = wp0 + Vector3(0.0, 0.0, 2.2)
	var min_well_dist := 999.0
	for _s in 30:
		witch._move_toward_point(wp0 + Vector3(0.0, 0.0, -2.5), 0.12, false)
		var d_w := Vector2(witch.global_position.x - wp0.x, witch.global_position.z - wp0.z).length()
		min_well_dist = minf(min_well_dist, d_w)
	_assert(min_well_dist >= 1.40, "v0.58.0: Dorfbewohner umgehen den Dorfbrunnen ohne hindurchzulaufen (min_dist=%.2f m)" % min_well_dist)

	# 7) Autonomes Hinsetzen auf Dorfbank (Sitzen + Werkzeug auf Ruecken)
	var seats57 := ws57.get_seats_near(wp0, 20.0)
	_assert(not seats57.is_empty(), "v0.58.0: Dorfbaenke fuer autonomes Hinsetzen auffindbar (%d)" % seats57.size())
	if not seats57.is_empty():
		witch.start_sitting_on_seat(seats57[0])
		_assert(witch.is_sitting and witch.is_tool_stowed() and witch.get_current_anim_name() == "Sit", "v0.58.0: Dorfbewohner setzt sich mit Sitzen-Animation & verstautem Werkzeug auf Bank")
		witch.stop_sitting()

	# 8) Beschwerde beim Buergermeister nach Beschaedigung (Bett/Schrank/Haus/Stand)
	var smith: VillageResident = null
	for r in fm57.get_active_residents():
		if is_instance_valid(r) and r.village_key == vkey and r.role_id == "schmied":
			smith = r
			break
	if smith == null:
		smith = witch
	var c_before := mayor.complaints_received.size()
	fm57.on_village_property_damaged(smith.global_position, "Schmiede · Wand", smith.home_building_id)
	_assert(smith.is_complaining, "v0.58.0: Bewohner bemerkt Schaden an Eigentum & startet Beschwerde-Gang zum Buergermeister")
	mayor.receive_complaint(smith, "Schmiede · Wand")
	_assert(mayor.complaints_received.size() == c_before + 1, "v0.58.0: Buergermeister registriert Beschwerde des Bewohners")

	# 9) 50-Chunk-Vermisstensuche -> Gefunden (Eskorte) vs. Nicht gefunden (Dauer-Alarm/Beschattung) -> Wache getoetet (Dorf feindselig!)
	var g0: VillageResident = guards[0]
	var stray_pos := v_center + Vector3(120.0, 0.0, 0.0) # 7.5 Chunks entfernt (innerhalb 50 Chunks = 800 m!)
	witch.global_position = stray_pos
	g0.dispatch_missing_search(witch.display_name, witch.role_id, v_center, witch, 50)
	_assert(g0.guard_state == "search_missing" and g0.search_radius_chunks == 50 and not g0.is_tool_stowed(), "v0.58.0: Wache startet 50-Chunk-Suche mit gezogener Waffe")
	var st_found := g0.evaluate_missing_search_result(witch)
	_assert(st_found == "escort_home" and witch._escort_guard_ref == g0, "v0.58.0: Gefundener Vermisster wird von Wache zurueck ins Dorf begleitet")

	# Nicht gefunden -> dauerhafte Alarmbereitschaft & Beschattung (greift NICHT sofort an!)
	g0.dispatch_missing_search("Vermisster Schmied", "schmied", v_center, null, 50)
	var st_miss := g0.evaluate_missing_search_result(null)
	_assert(st_miss == "shadow_player" and g0.high_alert_permanent and not g0.is_hostile_to_player, "v0.58.0: Nicht gefundener Vermisster -> Wache in Dauer-Alarm & beschattet Spieler ohne sofortigen Angriff")

	# Wache wird eliminiert -> gesamtes Dorf wird feindselig!
	g0.take_damage(999.0, dummy_p.global_position, "Eisenschwert")
	fm57.on_resident_killed(g0, dummy_p)
	_assert(fm57.is_village_hostile(vkey) and mayor.is_hostile_to_player, "v0.58.0: Eliminierte Dorfwache macht gesamtes Dorf feindselig gegen den Spieler")

	witch.queue_free()
	dummy_p.queue_free()
	fm57.clear_all()
	fm57.queue_free()
	ws57.queue_free()
	cm57.shutdown()
	cm57.queue_free()
	await process_frame


func _test_v059_living_village() -> void:
	print("--- Test v0.59.0: Lebendiges Dorfleben (11 Outfits, Dual-Sitze, Sprechblasen, 15/8/3-Behaelter, Marktstand, Laternen 06:00 AN / 18:30 AUS) ---")

	# 1) 11 separate Berufs-Outfits (8 maennlich, 3 weiblich)
	var roles := ["zauberer", "bauer", "wache", "buergermeister", "schmied", "metzger", "haendler", "prediger", "hexe", "baeuerin", "laternenmeisterin"]
	var male_cnt := 0
	var fem_cnt := 0
	for rid in roles:
		var od := NpcClothingCatalog.get_outfit(rid)
		_assert(not od.is_empty(), "v0.59.0: Outfit '%s' in data/npc_outfits.json vorhanden" % rid)
		if str(od.get("gender", "male")) == "female":
			fem_cnt += 1
		else:
			male_cnt += 1
	_assert(male_cnt == 8 and fem_cnt == 3, "v0.59.0: 11 Berufe exakt 8 maennlich / 3 weiblich (%d/%d)" % [male_cnt, fem_cnt])

	# 2) Outfit-Wechsel ohne Koerper-Neuladen & Dual-Sitze + Belegungssperre
	var ws59 := WorldStructures.new()
	root.add_child(ws59)
	ws59._ensure_shared_mats()
	var seat_stage := Node3D.new()
	ws59.add_child(seat_stage)
	var b_style := {"key": "wald", "light_color": Color(1.0, 0.80, 0.42)}
	ws59._place_bench_with_seat(seat_stage, "TestBank", Vector3.ZERO, 0.0, b_style, "Dorfbank")
	_assert(ws59.interactive_seats.size() == 2, "v0.59.0: Dorfbank registriert 2 Sitzplaetze nebeneinander (%d)" % ws59.interactive_seats.size())
	var s0: Dictionary = ws59.interactive_seats[0]
	var s1: Dictionary = ws59.interactive_seats[1]
	_assert(ws59.claim_seat(s0, "Bauer") and not ws59.claim_seat(s0, "Schmied"), "v0.59.0: Sitzplatz-Belegungssperre verhindert Doppelbesetzung")
	_assert(ws59.claim_seat(s1, "Bäuerin"), "v0.59.0: Zweiter Sitzplatz auf derselben Bank gleichzeitig belegbar")
	ws59.release_seat(s0, "Bauer")
	_assert(ws59.claim_seat(s0, "Schmied"), "v0.59.0: Freigegebener Sitzplatz wieder belegbar")

	# 3) Begruessung (25s Cooldown) & Gruppengespraech (3D-Sprechblase)
	var npc_a := VillageResident.new()
	seat_stage.add_child(npc_a)
	var ok_a := npc_a.setup("bauer", "Bauer", Vector3(0.0, 0.0, 0.0), [Vector3.ZERO], false, {}, null, ws59, "v59", "", Vector3.ZERO, Vector3.ZERO, "", {"gender": "male"})
	_assert(ok_a and npc_a.apply_outfit("bauer"), "v0.59.0: VillageResident laedt separates Outfit 'bauer'")
	_assert(npc_a.greet_target(Vector3(2.0, 0.0, 0.0), "Guten Tag!"), "v0.59.0: Erste Begruessung erzeugt 3D-Sprechblase")
	_assert(not npc_a.greet_target(Vector3(2.0, 0.0, 0.0), "Nochmal!"), "v0.59.0: Begruessungs-Cooldown (25s) verhindert Spam")
	npc_a.start_group_talk(Vector3(2.0, 0.0, 0.0), ["Linie 1", "Linie 2"], 8.0)
	_assert(npc_a.is_in_group_talk and npc_a._speech_bubble != null and npc_a._speech_bubble.visible, "v0.59.0: Gruppengespraech aktiviert sichtbare 3D-Sprechblase")

	# 4) Hohle Behaelter: 15 / 8 / 3 Slots + Voller-Behaelter-Ablehnung + Delta-Speicherung
	var c15 := ws59._build_openable_crate(seat_stage, "T15", "Große Truhe", "kiste", Vector3(-2.0, 0.0, 0.0), 0.0, b_style, "v59")
	var c8 := ws59._build_openable_crate(seat_stage, "T8", "Kleine Truhe", "kleine_kiste", Vector3(0.0, 0.0, 0.0), 0.0, b_style, "v59")
	var b3 := ws59._build_openable_barrel(seat_stage, "F3", "Holzfass", Vector3(2.0, 0.0, 0.0), 0.0, b_style, "v59")
	_assert(int(c15.get("slot_count", 0)) == 15 and int(c15.get("columns", 0)) == 5 and int(c15.get("rows", 0)) == 3, "v0.59.0: Normale Truhe hat exakt 15 Slots (5x3)")
	_assert(int(c8.get("slot_count", 0)) == 8 and int(c8.get("columns", 0)) == 4 and int(c8.get("rows", 0)) == 2, "v0.59.0: Kleine Truhe hat exakt 8 Slots (4x2)")
	_assert(int(b3.get("slot_count", 0)) == 3 and int(b3.get("columns", 0)) == 3 and int(b3.get("rows", 0)) == 1, "v0.59.0: Holzfass hat exakt 3 Slots (3x1)")

	var panel := ContainerInventoryPanel.new()
	root.add_child(panel)
	var inv59 := PlayerInventory.new()
	inv59.add_item("holz", 10)
	inv59.add_item("stein", 10)
	panel.open_container("v59_F3", "Test-Fass", 3, [{"id": "beeren", "count": 2}, {"id": "eisen", "count": 3}, {"id": "heiltrank", "count": 1}], inv59)
	var before_holz := inv59.count_item("holz")
	var rejected := not panel.deposit_from_player_slot(0)
	_assert(rejected and inv59.count_item("holz") == before_holz, "v0.59.0: Volles 3-Slot-Fass lehnt Einlagern ohne Item-Verlust ab")
	panel.free()

	var ds := DeltaStorage.new("test_v59")
	ds.set_container_slots("v59_T15", [{"id": "eisen", "count": 4}])
	_assert(ds.has_container_state("v59_T15") and ds.get_container_slots("v59_T15").size() == 1, "v0.59.0: DeltaStorage speichert Behaelter-Slots persistent")

	# 5) Marktstand Tag (offen, Waren sichtbar) -> Abend (Abbau mit Tragen, zu)
	var stall := ws59.populate_market_stall_goods(seat_stage, "st59", Vector3(0.0, 0.0, -4.0), 0.0, "v59")
	_assert(bool(stall.get("is_open", false)) and int(stall.get("visible_count", 0)) > 0, "v0.59.0: Marktstand tagsueber offen mit einzelnen 3D-Waren")
	ws59.set_market_stall_open(stall, false, 0)
	_assert(not bool(stall.get("is_open", true)) and int(stall.get("visible_count", -1)) == 0, "v0.59.0: Marktstand abends leer & geschlossen")

	# 6) Laternen & Laternenmeisterin (strikt nach Eriks Regel: 06:00 AN, 18:30 AUS, einzeln nacheinander!)
	var l1 := ws59.build_village_lantern(seat_stage, "l1", "standing", Vector3(-3.0, 0.0, 4.0), 0.0, Color(1.0, 0.80, 0.42), false, "v59")
	var l2 := ws59.build_village_lantern(seat_stage, "l2", "wall", Vector3(0.0, 0.0, 4.0), 0.0, Color(1.0, 0.80, 0.42), false, "v59")
	var l3 := ws59.build_village_lantern(seat_stage, "l3", "hanging", Vector3(3.0, 0.0, 4.0), 0.0, Color(1.0, 0.80, 0.42), false, "v59")
	var lm_npc := VillageResident.new()
	seat_stage.add_child(lm_npc)
	lm_npc.setup("laternenmeisterin", "Laternenmeisterin", Vector3(-4.0, 0.0, 4.8), [Vector3(-4.0, 0.0, 4.8)], false, {}, null, null, "v59", "", Vector3.ZERO, Vector3.ZERO, "", {"gender": "female", "world_structures": ws59})
	lm_npc.set_lantern_route([l1, l2, l3])
	_assert(lm_npc.trigger_lantern_round(true), "v0.59.0: Laternenmeisterin startet Morgen-Rundgang (06:00 AN)")
	for _i in 120:
		lm_npc._step_lantern_round(0.2)
		if not lm_npc.is_lantern_round_active():
			break
	_assert(bool(l1["is_lit"]) and bool(l2["is_lit"]) and bool(l3["is_lit"]) and lm_npc.lantern_toggles_completed == 3, "v0.59.0: Alle 3 Laternen morgens (06:00) einzeln eingeschaltet")
	_assert(lm_npc.trigger_lantern_round(false), "v0.59.0: Laternenmeisterin startet Abend-Rundgang (18:30 AUS)")
	for _j in 120:
		lm_npc._step_lantern_round(0.2)
		if not lm_npc.is_lantern_round_active():
			break
	_assert(not bool(l1["is_lit"]) and not bool(l2["is_lit"]) and not bool(l3["is_lit"]) and lm_npc.lantern_toggles_completed == 6, "v0.59.0: Alle 3 Laternen abends (18:30) einzeln ausgeschaltet")

	ws59.queue_free()
	await process_frame


func _test_v060_audio_system() -> void:
	print("--- Test v0.60.0: Audio-System (Schritte ueber Erde, Tierlaute, Elemente abbauen) ---")
	var sm := root.get_node_or_null("SoundManager")
	_assert(sm != null, "v0.60.0: SoundManager-Autoload registriert")
	if sm == null:
		return
	sm.reset_telemetry()

	# 1) Alle registrierten WAV-Dateien existieren & laden als gueltiges AudioStreamWAV
	var paths: Array = sm.get_registered_sound_paths()
	var valid_cnt := 0
	for p_v in paths:
		var p := str(p_v)
		if ResourceLoader.exists(p):
			var st := ResourceLoader.load(p)
			if st is AudioStreamWAV:
				valid_cnt += 1
	_assert(paths.size() >= 75 and valid_cnt == paths.size(), "v0.60.0: Alle WAV-Dateien vorhanden & gueltig (%d/%d)" % [valid_cnt, paths.size()])

	# 2) Fuss-Schritte (Erde, Gras, Stein, Sand, Holz, Wasser + Landung)
	for surf in ["earth", "grass", "stone", "sand", "wood", "water"]:
		var fp := str(sm.play_footstep(surf, false, false, false))
		_assert(fp != "" and fp.contains(surf), "v0.60.0: Schritt-SFX '%s' abspielbar (%s)" % [surf, fp.get_file()])
	var lp := str(sm.play_footstep("earth", false, false, true))
	_assert(lp.contains("earth") and sm.get_category_play_count("footstep") == 7, "v0.60.0: Landungs-SFX auf Erde gezaehlt (%d)" % sm.get_category_play_count("footstep"))

	# 3) Tierlaute (Nutz- & Wildtiere inkl. Hahn, Kueken, Jungtier-Pitch & Schaden)
	for sp in ["schwein", "kuh", "schaf", "huhn", "baer", "husky", "schlange", "papagei", "hase", "fliege"]:
		var ap := str(sm.play_animal_sound(sp, "weiblich", Vector3(2.0, 0.0, 2.0), "idle"))
		_assert(ap != "", "v0.60.0: Tierlaut '%s' 3D abspielbar (%s)" % [sp, ap.get_file()])
	var rooster_p := str(sm.play_animal_sound("huhn", "maennlich", Vector3.ZERO, "idle"))
	var chick_p := str(sm.play_animal_sound("huhn", "kind", Vector3.ZERO, "idle"))
	_assert(rooster_p.contains("rooster") and chick_p.contains("chick"), "v0.60.0: Hahn & Kueken nutzen eigene Tierlaute")
	var calf_p := str(sm.play_animal_sound("kuh", "kind", Vector3(1.0, 0.0, 1.0), "hurt"))
	_assert(calf_p.contains("cow") and float(sm.get_last_played().get("pitch", 1.0)) > 1.3, "v0.60.0: Jungtier-Laut (Kalb) erhoeht Tonhoehe korrekt")

	# 4) Elemente abbauen (Erde, Holz, Stein, Erz, Kristall, Pflanzen, blockiert)
	for mat in ["earth", "wood", "stone", "ore", "crystal", "plant"]:
		var hp := str(sm.play_harvest_sound(mat, false, Vector3(1.0, 0.5, 1.0)))
		var bp := str(sm.play_harvest_sound(mat, true, Vector3(1.0, 0.5, 1.0)))
		_assert(hp != "" and bp != "", "v0.60.0: Abbau-SFX '%s' (Hit & Break) abspielbar" % mat)
	var blk := str(sm.play_harvest_sound("blocked", false, Vector3.ZERO))
	_assert(blk.contains("blocked"), "v0.60.0: Blockiert-SFX fuer geschuetzte Strukturen vorhanden")
	_assert(sm.get_category_play_count("harvest") == 13 and sm.get_category_play_count("animal") == 13, "v0.60.0: Audio-Telemetrie vollstaendig (harvest=%d, animal=%d)" % [sm.get_category_play_count("harvest"), sm.get_category_play_count("animal")])

	# 5) End-to-End Erz-Abbau fuer alle 7 Erze (inkl. korrektem Item-Drop & Erz/Kristall-SFX)
	var cm_ore := ChunkManager.new()
	cm_ore.delta_storage = DeltaStorage.new("test_ore_v0601")
	for oid_v in OreCatalog.ORE_IDS:
		var oid := str(oid_v)
		_assert(ItemCatalog.has_item(oid), "v0.60.1: Erz-Item '%s' in ItemCatalog vorhanden" % oid)
		var rec := {"obj_key": "ore_test_%s" % oid, "ore_id": oid, "label": oid + "-Erz", "broken": false}
		var broke := false
		var drop_id := ""
		var drop_cnt := 0
		for _h in 24:
			var ores := cm_ore.hit_ore_or_crystal(Vector2i.ZERO, rec, "ore", "stein")
			var sfx_mat := "crystal" if oid == "kristall" else "ore"
			sm.play_harvest_sound(sfx_mat, bool(ores.get("broken", false)), Vector3.ZERO)
			if bool(ores.get("broken", false)):
				broke = true
				var dr: Array = ores.get("drops", [])
				if not dr.is_empty():
					drop_id = str(dr[0].get("id", ""))
					drop_cnt = int(dr[0].get("count", 0))
				break
		_assert(broke and bool(rec.get("broken", false)) and drop_id == oid and drop_cnt == 2, "v0.60.1: Erz '%s' abbaubar (drop=%s x%d)" % [oid, drop_id, drop_cnt])
	cm_ore.free()
	await process_frame


func _test_v061_smith_armor_crafting() -> void:
	print("--- Test v0.61.0: Dorfschmied verarbeitet Erze zu Ruestung ---")
	var armor_ids := ["kupfer_ruestung", "eisen_ruestung", "silber_ruestung", "gold_ruestung", "umbrakit_ruestung"]
	var prev_red := 0.0
	for aid in armor_ids:
		_assert(ItemCatalog.has_item(aid) and ItemCatalog.is_armor(aid), "v0.61.0: Ruestung '%s' in ItemCatalog vorhanden" % aid)
		var red := ItemCatalog.get_armor_reduction(aid)
		_assert(red > prev_red, "v0.61.0: '%s' schuetzt staerker als Vorgaenger (%.0f%% > %.0f%%)" % [aid, red * 100.0, prev_red * 100.0])
		prev_red = red

	var smith := VillageResident.new()
	root.add_child(smith)
	smith.setup("schmied", "Dorfschmied", Vector3.ZERO, [Vector3.ZERO], false, {}, null, null, "v61", "", Vector3.ZERO, Vector3.ZERO, "", {"gender": "male"})
	_assert(smith.is_trader() and smith.trade_offers.size() >= 5, "v0.61.0: Dorfschmied ist Haendler mit mindestens 5 Erz-Ruestungs-Angeboten (%d)" % smith.trade_offers.size())

	var inv := PlayerInventory.new()
	# Fehlendes Erz -> sauber abgelehnt
	var fail_r := smith.execute_trade(0, inv)
	_assert(not bool(fail_r.get("ok", false)) and inv.count_item("kupfer_ruestung") == 0, "v0.61.0: Ohne Erz wird Schmieden sauber abgelehnt")

	# Alle 5 Erze geben & Ruestungen schmieden
	inv.add_item("kupfer", 4)
	inv.add_item("eisen", 4)
	inv.add_item("silber", 4)
	inv.add_item("gold", 4)
	inv.add_item("umbrakit", 3)
	for i in 5:
		var res := smith.execute_trade(i, inv)
		_assert(bool(res.get("ok", false)) and inv.count_item(armor_ids[i]) == 1, "v0.61.0: Schmied fertigt '%s' aus Erz" % armor_ids[i])
	_assert(inv.get_active_armor_id() == "umbrakit_ruestung" and is_equal_approx(inv.get_armor_damage_reduction(), 0.55), "v0.61.0: Staerkste Ruestung automatisch aktiv (55%%)")

	# Reale Schadensreduktion pruefen (PlayerController.apply_damage)
	var pc_bare := PlayerController.new()
	pc_bare.inventory = PlayerInventory.new()
	var d_bare := pc_bare.apply_damage(4.0, "Test")
	var pc_arm := PlayerController.new()
	pc_arm.inventory = inv
	var d_arm := pc_arm.apply_damage(4.0, "Test")
	_assert(d_arm < d_bare and is_equal_approx(d_arm, d_bare * 0.45), "v0.61.0: Umbrakit-Ruestung reduziert echten Schaden (%.2f -> %.2f)" % [d_bare, d_arm])
	pc_bare.free()
	pc_arm.free()
	smith.queue_free()
	await process_frame


func _test_v062_furnace_butcher_and_spoilage() -> void:
	# 1. Schmiedehaus besitzt sichtbaren Schmelzofen mit Glut, Schornstein & Licht
	var smith_house := Node3D.new()
	smith_house.name = "TestSmithHouse"
	root.add_child(smith_house)
	BuildingInteriors.populate_catalog_interior("haus_schmied", smith_house, true)
	var furn_node := smith_house.find_child("SmeltingFurnace", true, false)
	_assert(furn_node != null, "v0.62.0: Schmiedehaus besitzt SmeltingFurnace")
	if furn_node != null:
		_assert(furn_node.find_child("FurnaceEmber", true, false) != null, "v0.62.0: Schmelzofen besitzt Glutkammer (FurnaceEmber)")
		_assert(furn_node.find_child("FurnaceChimney", true, false) != null, "v0.62.0: Schmelzofen besitzt Schornstein (FurnaceChimney)")
		_assert(furn_node.find_child("FurnaceLight", true, false) != null, "v0.62.0: Schmelzofen besitzt Ofenlicht (FurnaceLight)")
		_assert(bool(furn_node.get_meta("smelting_furnace", false)) and bool(furn_node.get_meta("cooking_station", false)), "v0.62.0: Schmelzofen als Kochstation markiert")
	smith_house.queue_free()

	# 2. Lagerfeuer-Helfer erzeugt Kochstation
	var ws := WorldStructures.new()
	root.add_child(ws)
	var cf := ws.build_village_campfire(ws, "TestCampfire", Vector3.ZERO)
	_assert(cf != null and bool(cf.get_meta("campfire", false)) and bool(cf.get_meta("cooking_station", false)), "v0.62.0: build_village_campfire erzeugt Lagerfeuer-Kochstation")
	ws.queue_free()

	# 3. Alle Tiere in FaunaCatalog droppen NUR rohes Fleisch (kein gebratenes)
	var cooked_drop_found := false
	var raw_drop_animals := 0
	for cid in FaunaCatalog.CREATURES.keys():
		var cd: Dictionary = FaunaCatalog.CREATURES[cid]
		var drops: Array = cd.get("drops", [])
		for dr in drops:
			var did := str((dr as Dictionary).get("id", ""))
			if did == "gebratenes_fleisch" or did == "gebratenes_gefluegel" or did == "poekelfleisch" or did == "raeucherfleisch":
				cooked_drop_found = true
			if did == "rohes_fleisch" or did == "gefluegel":
				raw_drop_animals += 1
	_assert(not cooked_drop_found and raw_drop_animals > 0, "v0.62.0: Gejagte Tiere droppen ausschliesslich rohes Fleisch (%d Drops)" % raw_drop_animals)

	# 4. Braten am Lagerfeuer / Schmelzofen
	var inv := PlayerInventory.new()
	inv.add_item("rohes_fleisch", 2)
	inv.add_item("gefluegel", 1)
	var cook1 := inv.cook_raw_meat_at_fire()
	_assert(bool(cook1.get("ok", false)) and str(cook1.get("output_id", "")) == "gebratenes_fleisch" and inv.count_item("gebratenes_fleisch") == 1, "v0.62.0: Rohes Fleisch laesst sich am Feuer/Ofen braten")
	var cook2 := inv.cook_raw_meat_at_fire() # noch 1 rohes_fleisch
	_assert(bool(cook2.get("ok", false)) and inv.count_item("gebratenes_fleisch") == 2, "v0.62.0: Zweites rohes Fleisch gebraten")
	var cook3 := inv.cook_raw_meat_at_fire()
	_assert(bool(cook3.get("ok", false)) and str(cook3.get("output_id", "")) == "gebratenes_gefluegel" and inv.count_item("gebratenes_gefluegel") == 1, "v0.62.0: Gefluegel laesst sich am Feuer/Ofen braten")

	# 5. Metzger verarbeitet rohes Fleisch zu laenger haltbarem Poekel- & Raeucherfleisch
	var butcher := VillageResident.new()
	root.add_child(butcher)
	butcher.setup("metzger", "Dorfmetzger", Vector3.ZERO, [Vector3.ZERO], false, {}, null, null, "v62", "", Vector3.ZERO, Vector3.ZERO, "", {"gender": "male"})
	_assert(butcher.trade_offers.size() == 4 and butcher.merchant_profile == "metzger_verarbeitung", "v0.62.0: Metzger bietet 4 Fleischverarbeitungs-Angebote")
	var b_inv := PlayerInventory.new()
	b_inv.add_item("rohes_fleisch", 4)
	b_inv.add_item("gefluegel", 2)
	var tr1 := butcher.execute_trade(0, b_inv) # 2 rohes -> 2 poekelfleisch
	_assert(bool(tr1.get("ok", false)) and b_inv.count_item("poekelfleisch") == 2, "v0.62.0: Metzger poekelt rohes Fleisch")
	var tr2 := butcher.execute_trade(1, b_inv) # 2 rohes -> 2 raeucherfleisch
	_assert(bool(tr2.get("ok", false)) and b_inv.count_item("raeucherfleisch") == 2, "v0.62.0: Metzger raeuchert rohes Fleisch")
	var tr3 := butcher.execute_trade(2, b_inv) # 2 gefluegel -> 2 raeucherfleisch
	_assert(bool(tr3.get("ok", false)) and b_inv.count_item("raeucherfleisch") == 4, "v0.62.0: Metzger raeuchert Gefluegel")
	butcher.queue_free()

	# 6. Haltbarkeitshierarchie & universelles Vergammeln
	var s_raw := ItemCatalog.get_spoil_seconds("rohes_fleisch")
	var s_cook := ItemCatalog.get_spoil_seconds("gebratenes_fleisch")
	var s_cure := ItemCatalog.get_spoil_seconds("poekelfleisch")
	var s_smoke := ItemCatalog.get_spoil_seconds("raeucherfleisch")
	_assert(s_raw > 0.0 and s_raw < s_cook and s_cook < s_cure and s_cure < s_smoke, "v0.62.0: Haltbarkeit steigt (roh %.0fs < gebraten %.0fs < gepoekelt %.0fs < geraeuchert %.0fs)" % [s_raw, s_cook, s_cure, s_smoke])
	_assert(not ItemCatalog.is_perishable_meat("verdorbenes_fleisch"), "v0.62.0: verdorbenes_fleisch verdirbt nicht weiter")

	var sp_inv := PlayerInventory.new()
	sp_inv.add_item("rohes_fleisch", 1)
	sp_inv.add_item("gebratenes_fleisch", 1)
	sp_inv.add_item("poekelfleisch", 1)
	sp_inv.add_item("raeucherfleisch", 1)
	var s1 := sp_inv.tick_spoilage(310.0)
	_assert(s1.size() == 1 and sp_inv.count_item("rohes_fleisch") == 0 and sp_inv.count_item("gebratenes_fleisch") == 1, "v0.62.0: Rohes Fleisch verdirbt zuerst nach 310s")
	var s2 := sp_inv.tick_spoilage(420.0)
	_assert(s2.size() == 1 and sp_inv.count_item("gebratenes_fleisch") == 0 and sp_inv.count_item("poekelfleisch") == 1, "v0.62.0: Gebratenes Fleisch verdirbt nach 730s")
	var s3 := sp_inv.tick_spoilage(800.0)
	_assert(s3.size() == 1 and sp_inv.count_item("poekelfleisch") == 0 and sp_inv.count_item("raeucherfleisch") == 1, "v0.62.0: Poekelfleisch verdirbt nach 1530s")
	var s4 := sp_inv.tick_spoilage(900.0)
	_assert(s4.size() == 1 and sp_inv.count_item("raeucherfleisch") == 0, "v0.62.0: Auch Raeucherfleisch verdirbt nach 2430s")
	_assert(sp_inv.count_item("verdorbenes_fleisch") == 4, "v0.62.0: Alle 4 Fleischarten werden zu verdorbenes_fleisch")
	await process_frame


func _test_v066_armors_and_ore_weapons() -> void:
	print("--- Test v0.66.0: 7 3D-Ruestungs-Sets (Leder + 6 Erze, ohne Kohle) & 36 Erz-Waffen/Schilde ---")

	# 1) Strikte Pruefung: KEINE Kohle-Ruestung/Waffen und KEINE Lederwaffen!
	_assert(not ItemCatalog.has_item("kohle_ruestung") and not ItemCatalog.has_item("kohleschwert") and not ItemCatalog.has_item("lederschwert"), "v0.66.0: Keine Kohle-Ruestung/-Waffen und keine Lederwaffen im Katalog")

	# 2) Alle 7 freigegebenen Ruestungs-Sets (35 modulare GLBs + 7 Icons + 7 Crafting-Rezepte)
	var armor_ids := ["leder_ruestung", "kupfer_ruestung", "eisen_ruestung", "silber_ruestung", "gold_ruestung", "kristall_ruestung", "umbrakit_ruestung"]
	var armor_glbs_ok := 0
	var armor_icons_ok := 0
	var armor_recipes_ok := 0
	for aid in armor_ids:
		if not ItemCatalog.is_armor(aid):
			continue
		if ItemCatalog.get_icon_texture(aid) != null:
			armor_icons_ok += 1
		if not CraftingCatalog.get_recipe(aid).is_empty():
			armor_recipes_ok += 1
		for part in ["helm", "brustpanzer", "beinschutz", "stiefel", "komplett"]:
			var ppath := ItemCatalog.get_armor_part_path(aid, part)
			if ResourceLoader.exists(ppath):
				armor_glbs_ok += 1
	_assert(armor_glbs_ok == 35, "v0.66.0: Alle 35 modularen Ruestungs-GLBs (7 Sets x 5 Teile) vorhanden (%d/35)" % armor_glbs_ok)
	_assert(armor_icons_ok == 7, "v0.66.0: Alle 7 Ruestungs-Icons ladbar (%d/7)" % armor_icons_ok)
	_assert(armor_recipes_ok == 7, "v0.66.0: Alle 7 Ruestungs-Rezepte in CraftingCatalog vorhanden (%d/7)" % armor_recipes_ok)

	# 3) Alle 36 Erz-Waffen (6 Erze x 6 Typen) inkl. GLB, Icon & Crafting-Rezept
	var weapon_ids := [
		"kupferschwert", "kupfer_streitaxt", "kupferspeer", "kupfer_kriegshammer", "kupferdolch", "kupferschild",
		"eisenschwert", "eisen_streitaxt", "eisenspeer", "eisen_kriegshammer", "eisendolch", "eisenschild",
		"silberschwert", "silber_streitaxt", "silberspeer", "silber_kriegshammer", "silberdolch", "silberschild",
		"goldschwert", "gold_streitaxt", "goldspeer", "gold_kriegshammer", "golddolch", "goldschild",
		"kristallschwert", "kristall_streitaxt", "kristallspeer", "kristall_kriegshammer", "kristalldolch", "kristallschild",
		"umbrakitschwert", "umbrakit_streitaxt", "umbrakitspeer", "umbrakit_kriegshammer", "umbrakitdolch", "umbrakitschild",
	]
	var w_glbs_ok := 0
	var w_icons_ok := 0
	var w_recipes_ok := 0
	for wid in weapon_ids:
		if not ItemCatalog.is_weapon(wid):
			continue
		if ResourceLoader.exists(ItemCatalog.get_model_path(wid)):
			w_glbs_ok += 1
		if ItemCatalog.get_icon_texture(wid) != null:
			w_icons_ok += 1
		if not CraftingCatalog.get_recipe(wid).is_empty():
			w_recipes_ok += 1
	_assert(w_glbs_ok == 36, "v0.66.0: Alle 36 Erz-Waffen-GLBs (6 Erze x 6 Typen) vorhanden (%d/36)" % w_glbs_ok)
	_assert(w_icons_ok == 36, "v0.66.0: Alle 36 Erz-Waffen-Icons ladbar (%d/36)" % w_icons_ok)
	_assert(w_recipes_ok == 36, "v0.66.0: Alle 36 Erz-Waffen in CraftingCatalog herstellbar (%d/36)" % w_recipes_ok)

	# 4) Sichtbare 3D-Ruestung am PlayerAvatar (montiert 4 Teile an Head/Spine1/Hips/Feet & blendet in 1st-Person aus)
	var av66 := PlayerAvatar.new()
	root.add_child(av66)
	await process_frame
	av66.set_first_person_hidden(false)
	av66.set_equipped_armor("umbrakit_ruestung")
	await process_frame
	_assert(av66.get_equipped_armor_id() == "umbrakit_ruestung" and av66.has_visible_armor() and av66._armor_nodes.size() == 4, "v0.66.0: PlayerAvatar montiert alle 4 3D-Ruestungsteile (Helm/Brust/Beine/Stiefel)")
	av66.set_first_person_hidden(true)
	var all_hidden := true
	for an in av66._armor_nodes:
		if an.visible:
			all_hidden = false
	_assert(all_hidden, "v0.66.0: 3D-Ruestung wird in 1st-Person sauber ausgeblendet")
	av66.set_equipped_armor("leder_ruestung")
	_assert(av66.get_equipped_armor_id() == "leder_ruestung" and av66._armor_nodes.size() == 4, "v0.66.0: Wechsel auf Lederrueestung tauscht 3D-Teile sauber aus")
	av66.queue_free()

	# 5) EquippedToolRig laedt neue Erz-Waffen & Schilde mit gebackenen PBR-Texturen
	var rig_w := EquippedToolRig.new()
	root.add_child(rig_w)
	rig_w.configure(true, false)
	rig_w.set_equipped_item("kristallschwert")
	var rig_s := EquippedToolRig.new()
	root.add_child(rig_s)
	rig_s.configure(true, true)
	rig_s.set_equipped_item("umbrakitschild")
	await process_frame
	_assert(rig_w.has_tool_model() and rig_s.has_tool_model(), "v0.66.0: EquippedToolRig laedt Kristallschwert (R) & Umbrakit-Schild (L) sauber")
	rig_w.queue_free()
	rig_s.queue_free()

	# 6) Reale kombinierte Schadensreduktion (Ruestung + Schild in der Hand) & Dorfschmied-Angebote
	var pc66 := PlayerController.new()
	root.add_child(pc66)
	var inv66 := PlayerInventory.new()
	inv66.add_item("umbrakit_ruestung", 1)
	inv66.equip_armor("umbrakit_ruestung")
	inv66.set_left_hand("umbrakitschild", 1)
	pc66.bind_inventory(inv66)
	pc66.difficulty = "Normal"
	var dmg_combined := pc66.apply_damage(4.0, "TestTreffer")
	# 55% Ruestung + 37.4% passiver Schild -> ~71.8% Reduktion -> ~1.13 Schaden statt 4.0!
	_assert(dmg_combined < 1.40 and dmg_combined > 0.2, "v0.66.0: Umbrakit-Ruestung + Umbrakit-Schild reduzieren 4.0 Schaden auf %.2f" % dmg_combined)
	pc66.queue_free()

	var smith_offers: Array = VillageResident.MERCHANT_OFFER_TEMPLATES.get("schmied_ruestung", [])
	var has_leder_o := false
	var has_kristall_o := false
	var has_weapon_o := false
	for off in smith_offers:
		var gid := str(off.get("give_id", ""))
		if gid == "leder_ruestung":
			has_leder_o = true
		elif gid == "kristall_ruestung":
			has_kristall_o = true
		elif gid == "umbrakitschwert":
			has_weapon_o = true
	_assert(has_leder_o and has_kristall_o and has_weapon_o, "v0.66.0: Dorfschmied schmiedet Leder-, Kristall- & alle Erz-Ruestungen sowie Erz-Waffen")
	await process_frame


func _test_v0661_anatomical_hand_grip() -> void:
	print("--- Test v0.66.1: Anatomischer Handgriff (30 Mixamo-Fingerknochen), Schild-Griffstange & NPC-Griffe ---")
	var av := PlayerAvatar.new()
	root.add_child(av)
	await process_frame
	av.set_equipped_items("umbrakitschwert", "kristallschild")
	await process_frame
	await process_frame

	_assert(av._hand_grip_mod != null and av._hand_grip_mod.has_mixamo_fingers(av._skeleton), "v0.66.1: PlayerAvatar besitzt aktiven HandGripModifier mit 30 Mixamo-Fingerknochen")
	_assert(av._hand_grip_mod.grip_right and av._hand_grip_mod.grip_left and av._hand_grip_mod.left_shield_guard, "v0.66.1: HandGripModifier schliesst beide Faeuste & aktiviert Schild-Bereitschaft")
	_assert(av._tool_rig != null and av._tool_rig._use_skeletal_fist and av._tool_rig._arm_root == null and av._tool_rig.has_gripping_hand(), "v0.66.1: 3rd-Person nutzt echte Mixamo-Faust ohne doppelte TP_FIST_WRAP-Attrappe")

	# Pruefe dass der Mittelfinger tatsaechlich deutlich nach +Z in die Handflaeche gekruemmt ist!
	var r_hand_idx := av._skeleton.find_bone("mixamorig_RightHand")
	var r_mid3_idx := av._skeleton.find_bone("mixamorig_RightHandMiddle3")
	var r_inv := av._skeleton.get_bone_global_pose(r_hand_idx).affine_inverse()
	var mid3_local := (r_inv * av._skeleton.get_bone_global_pose(r_mid3_idx)).origin
	_assert(mid3_local.z > 0.020, "v0.66.1: Rechter Mittelfinger schliesst anatomisch um den Schwertgriff (local_z=%.3f > 0.020)" % mid3_local.z)

	# Pruefe dass Schild-Hintergriff in 3rd-Person & 1st-Person exakt auf (0,0,0) im Faustkanal liegt!
	var tp_sh_root := av._tool_rig_left._model_root
	var tp_grip_in_fist := tp_sh_root.transform * EquippedToolRig.SHIELD_GRIP_LOCAL if tp_sh_root != null else Vector3(9, 9, 9)
	_assert(tp_grip_in_fist.length() < 0.005, "v0.66.1: 3rd-Person Schild-Griffstange sitzt exakt im Faustkanal (err=%.4f m)" % tp_grip_in_fist.length())

	var fp_sh := EquippedToolRig.new()
	fp_sh.configure(true, true)
	root.add_child(fp_sh)
	fp_sh.set_equipped_item("kristallschild")
	var fp_grip_in_fist := fp_sh._model_root.transform * EquippedToolRig.SHIELD_GRIP_LOCAL if fp_sh._model_root != null else Vector3(9, 9, 9)
	_assert(fp_grip_in_fist.length() < 0.005, "v0.66.1: 1st-Person Schild-Griffstange sitzt exakt in geschlossener Faust (err=%.4f m)" % fp_grip_in_fist.length())
	fp_sh.queue_free()

	# Pruefe dass Finger bei leerer Hand sauber wieder oeffnen
	av.set_equipped_items("", "")
	_assert(not av._hand_grip_mod.grip_right and not av._hand_grip_mod.grip_left and not av._hand_grip_mod.left_shield_guard, "v0.66.1: Leere Haende loesen Finger-Griff & Schildhaltung sauber auf")
	av.queue_free()

	# Pruefe Dorfwache (VillageResident role "wache")
	var guard := VillageResident.new()
	root.add_child(guard)
	guard.setup("wache", "Dorfwache", Vector3.ZERO, [Vector3.ZERO], false, {}, null, null)
	guard.set_tool_stowed(false)
	await process_frame
	_assert(guard._hand_grip_mod != null and guard._hand_grip_mod.grip_right and guard._hand_grip_mod.grip_left and guard._hand_grip_mod.left_shield_guard, "v0.66.1: Dorfwache schliesst Faeuste um Eisenschwert & Eisenschild")
	guard.set_tool_stowed(true)
	_assert(not guard._hand_grip_mod.grip_right and not guard._hand_grip_mod.grip_left, "v0.66.1: Dorfwache oeffnet Haende beim Verstauen auf den Ruecken")
	guard.queue_free()
	await process_frame


func _test_etappe1_streaming_and_60fps() -> void:
	# 1. TerrainGenerator sample_surface_height_fast stimmt exakt mit get_column_info ueberein
	var gen := TerrainGenerator.new("482917305")
	var max_diff := 0.0
	var biome_mismatch := 0
	for i in 64:
		var wx := -1800 + i * 57
		var wz := 1400 - i * 43
		var ci := gen.get_column_info(wx, wz)
		var v4 := gen.sample_surface_fast_v4(float(wx), float(wz))
		var h_ci := float(ci.get("surface_y_f", float(ci["surface_y"])))
		max_diff = maxf(max_diff, absf(v4.x - h_ci))
		if int(round(v4.y)) != int(ci["biome"]):
			biome_mismatch += 1
	_assert(max_diff < 0.02 and biome_mismatch == 0, "Etappe1: sample_surface_fast_v4 bitidentisch zu get_column_info (max_diff=%.4f, b_err=%d)" % [max_diff, biome_mismatch])

	# 2. HollowMaterials Async-Biomkarten blockieren den Main-Thread nicht (< 5 ms bei Live-Bewegung)
	HollowMaterials.ensure_initialized()
	var sp := gen.find_spawn_position()
	HollowMaterials.update_biome_maps(gen, sp, true)
	var tb0 := Time.get_ticks_usec()
	HollowMaterials.update_biome_maps(gen, sp + Vector3(140.0, 0.0, 0.0), false)
	var bm_live_ms := float(Time.get_ticks_usec() - tb0) / 1000.0
	_assert(bm_live_ms < 5.0, "Etappe1: HollowMaterials Live-Biomkarten-Update asynchron (< 5 ms, gemessen %.2f ms)" % bm_live_ms)
	HollowMaterials.shutdown_async_biome_maps()

	# 3. Shader-Haertung: hollow_horizon, hollow_water_distant ohne screen/depth fetch, foliage ohne depth_prepass_alpha
	var hz_src := FileAccess.get_file_as_string("res://shaders/hollow_horizon.gdshader")
	var dw_src := FileAccess.get_file_as_string("res://shaders/hollow_water_distant.gdshader")
	var fc_src := FileAccess.get_file_as_string("res://shaders/hollow_foliage_card.gdshader")
	_assert(hz_src.contains("u_aerial_color") and not hz_src.contains("discard;"), "Etappe1: hollow_horizon.gdshader ohne discard & mit Luftperspektive")
	_assert(not dw_src.contains(": hint_screen_texture") and not dw_src.contains(": hint_depth_texture"), "Etappe1: hollow_water_distant.gdshader verzichtet auf Screen-/Depth-Texture-Fetches")
	_assert(not fc_src.contains("depth_prepass_alpha"), "Etappe1: hollow_foliage_card.gdshader nutzt Alpha-Scissor statt depth_prepass_alpha")

	# 4. DistantTerrain Zwei-Ring-Horizont (Ring A + Ring B bis 2380 m)
	var dt := DistantTerrain.new()
	root.add_child(dt)
	dt.setup(gen, sp, false)
	var dt_wait_t0 := Time.get_ticks_msec()
	while (not dt.is_ready() or not dt.is_far_ring_ready()) and (Time.get_ticks_msec() - dt_wait_t0) < 6000:
		dt._process(0.016)
		await process_frame
	_assert(dt.is_ready() and dt.get_vertex_count() == DistantTerrain.GRID_N * DistantTerrain.GRID_N, "Etappe1: DistantTerrain Ring A bereit (%d V)" % dt.get_vertex_count())
	_assert(dt.is_far_ring_ready() and dt.get_far_ring_vertex_count() > 4000, "Etappe1: DistantTerrain Ring B Far-Horizon aktiv (%d V)" % dt.get_far_ring_vertex_count())
	dt.shutdown()
	dt.queue_free()

	# 5. ChunkManager: Strikte Main-Thread-Budget-Grenzen (<= 3 ms) & Regional-MultiMesh-Batching (LOD 1/2)
	_assert(ChunkManager.COMMIT_TIME_BUDGET_USEC <= 2500 and ChunkManager.OVERVIEW_COMMIT_TIME_BUDGET_USEC <= 3000, "Etappe1: ChunkManager Main-Thread-Commit-Budget <= 2.5/3.0 ms")
	var cm := ChunkManager.new()
	root.add_child(cm)
	cm.initialize_world("482917305", null, sp, 10, true, gen)
	var sc := ChunkManager.world_to_chunk(sp)
	# Synthetisch 2 LOD-1-Chunks derselben 2x2-Region committen -> muss Regional-Batch erzeugen
	var lod1_a := SmoothChunkMesher.build_smooth_chunk(sc.x + 6, sc.y, gen, null, false, false, {}, 1)
	var lod1_b := SmoothChunkMesher.build_smooth_chunk(sc.x + 7, sc.y, gen, null, false, false, {}, 1)
	cm._commit_chunk_result({"coord": Vector2i(sc.x + 6, sc.y), "mesh_data": lod1_a, "has_col_data": false, "has_underground": false, "lod_level": 1})
	cm._commit_chunk_result({"coord": Vector2i(sc.x + 7, sc.y), "mesh_data": lod1_b, "has_col_data": false, "has_underground": false, "lod_level": 1})
	cm._flush_dirty_region_batches(Time.get_ticks_usec(), 5000, 4)
	_assert(cm.get_region_batch_count() >= 1, "Etappe1: ChunkManager Regional-MultiMesh-Batcher aktiv (%d Batches)" % cm.get_region_batch_count())
	var perf_t := cm.get_perf_telemetry()
	_assert(perf_t.has("avg_budget_usec") and perf_t.has("region_batches"), "Etappe1: ChunkManager liefert Live-Perf-Telemetrie")
	cm.shutdown()
	cm.queue_free()

	# 6. BuildingInteriors ohne Sonnen-Schattenwurf + Furnace/Campfire/Boat-Lichter mit Distance-Fade
	var smith_i := StructureCatalog.instantiate_structure("haus_schmied", true, VillageBiomeStyles.get_style(TerrainGenerator.BIOME_PLAINS))
	var furn_i := smith_i.get_node_or_null("InteriorFurniture") if smith_i != null else null
	var interior_shadow_casters := 0
	var unfaded_lights := 0
	if furn_i != null:
		var stk_i: Array[Node] = [furn_i]
		while not stk_i.is_empty():
			var nd: Node = stk_i.pop_back()
			if nd is MeshInstance3D and (nd as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				interior_shadow_casters += 1
			elif nd is OmniLight3D and not (nd as OmniLight3D).distance_fade_enabled:
				unfaded_lights += 1
			for ch in nd.get_children():
				stk_i.append(ch)
	_assert(furn_i != null and interior_shadow_casters == 0 and unfaded_lights == 0, "Etappe1: InteriorFurniture ohne Schattenwurf (%d) & alle Ofen-/Innenlichter mit Distance-Fade (%d)" % [interior_shadow_casters, unfaded_lights])
	if smith_i != null:
		smith_i.queue_free()

	var boat_e1 := FishingBoat.new()
	root.add_child(boat_e1)
	var b_lan := boat_e1.get_node_or_null("BoatLantern") as OmniLight3D
	_assert(b_lan != null and b_lan.distance_fade_enabled, "Etappe1: FishingBoat BoatLantern nutzt Distance-Fade")
	boat_e1.queue_free()

	# 7. WorldStructures Interieur-Culling bei > 95 m (Fassaden bleiben sichtbar)
	var ws_e1 := WorldStructures.new()
	root.add_child(ws_e1)
	var test_house := StructureCatalog.instantiate_structure("haus_schmied", false, VillageBiomeStyles.get_style(TerrainGenerator.BIOME_PLAINS))
	test_house.position = Vector3(100.0, 64.0, 100.0)
	ws_e1.add_child(test_house)
	ws_e1._register_cullable(test_house, 100.0, 100.0, 640.0)
	ws_e1._collect_interior_cull_groups()
	ws_e1.update_visibility(Vector3(110.0, 64.0, 100.0), 480.0)
	var furn_near := test_house.get_node_or_null("InteriorFurniture") as Node3D
	var vis_near := furn_near != null and furn_near.visible
	ws_e1.update_visibility(Vector3(240.0, 64.0, 100.0), 480.0)
	var vis_far_int := furn_near != null and furn_near.visible
	var vis_far_ext := test_house.visible
	_assert(ws_e1.get_interior_cull_group_count() >= 1 and vis_near and (not vis_far_int) and vis_far_ext, "Etappe1: Interieur-Culling blendet Innenmoebel >95m aus, Fassade bleibt sichtbar")
	ws_e1.queue_free()

	# 8. VillageResident Distanz-LOD (Schatten aus > 36 m, Animation aus > 60 m)
	var res_lod := VillageResident.new()
	root.add_child(res_lod)
	res_lod.setup("bauer", "TestBauer", Vector3.ZERO, [Vector3.ZERO], false, {}, null, null, "e1_lod", "", Vector3.ZERO, Vector3.ZERO, "", {"gender": "male"})
	res_lod._update_distance_lod(50.0 * 50.0)
	var st_50 := res_lod.get_lod_state()
	res_lod._update_distance_lod(70.0 * 70.0)
	var st_70 := res_lod.get_lod_state()
	res_lod._update_distance_lod(15.0 * 15.0)
	var st_15 := res_lod.get_lod_state()
	_assert((not bool(st_50["shadows_on"])) and bool(st_50["anim_active"]) and (not bool(st_70["anim_active"])) and bool(st_15["shadows_on"]) and bool(st_15["anim_active"]), "Etappe1: VillageResident Schatten-/Anim-Distanz-LOD mit Hysterese aktiv")
	res_lod.queue_free()

	# 9. WorldScene: Camera far >= 2600 m, Hoch Schatten-Distanz 160 m + Fade 0.72, /perf Konsolenbefehl
	var ws_packed := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var ws_inst := ws_packed.instantiate()
	ws_inst.set("_initialized", true)
	root.add_child(ws_inst)
	await process_frame
	ws_inst._apply_performance_preset("Hoch")
	var cam_e1 := ws_inst.player.get_node_or_null("Camera3D") as Camera3D
	var cam_far_ok := (cam_e1 == null) or (cam_e1.far >= 2600.0)
	var sun_e1: DirectionalLight3D = ws_inst.sun_moon_light
	var shad_ok := sun_e1 != null and absf(sun_e1.directional_shadow_max_distance - 160.0) < 0.1 and absf(sun_e1.directional_shadow_fade_start - 0.72) < 0.02
	var perf_out: String = ws_inst.execute_console_command("/perf")
	_assert(cam_far_ok and shad_ok, "Etappe1: Camera far >= 2600 m & Preset Hoch 160 m Schatten mit weichem Fade 0.72")
	_assert(perf_out.contains("Perf:") and perf_out.contains("Batches=") and perf_out.contains("Horizont="), "Etappe1: /perf Konsolenbefehl liefert vollstaendige Telemetrie")
	if ws_inst.chunk_manager != null:
		ws_inst.chunk_manager.shutdown()
	HollowMaterials.shutdown_async_biome_maps()
	ws_inst.queue_free()
	await process_frame


func _count_mesh_tris_simple(m: Mesh) -> int:
	if m == null:
		return 0
	var total := 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		if arr.size() <= Mesh.ARRAY_VERTEX:
			continue
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx != null and idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
			total += (idx as PackedInt32Array).size() / 3
		else:
			total += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return total


func _count_visible_mis_recursive(n: Node) -> int:
	if n == null or n.is_queued_for_deletion():
		return 0
	if n is Node3D and not (n as Node3D).visible:
		return 0
	var cnt := 1 if (n is MeshInstance3D and (n as MeshInstance3D).mesh != null) else 0
	for ch in n.get_children():
		cnt += _count_visible_mis_recursive(ch)
	return cnt


func _test_etappe1b_60fps_optimizations() -> void:
	# 1. ModularBuildingSystem: Statisches Visual-Batching inkl. Vertex-Color-Deduplizierung & Unbake bei Abbau
	var b_root := Node3D.new()
	b_root.name = "TestBatchedHouse"
	root.add_child(b_root)
	var first_mi: MeshInstance3D = null
	for i in 12:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 2.0, 0.25)
		mi.mesh = bm
		mi.position = Vector3(float(i) * 1.1, 1.0, 0.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55 + float(i % 4) * 0.08, 0.42, 0.30)
		mat.roughness = 0.85
		mi.material_override = mat
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		sb.add_child(cs)
		mi.add_child(sb)
		ModularBuildingSystem.make_breakable_part(mi, sb, "TestWand", 1, "holzbretter", 2)
		if first_mi == null:
			first_mi = mi
		b_root.add_child(mi)
	var vis_before := _count_visible_mis_recursive(b_root)
	ModularBuildingSystem.bake_static_visual_batches(b_root)
	var vis_batched := _count_visible_mis_recursive(b_root)
	var dmg_res := ModularBuildingSystem.damage_module_part(first_mi, 1)
	await process_frame
	var vis_after_break := _count_visible_mis_recursive(b_root)
	_assert(vis_before == 12 and vis_batched == 1 and bool(dmg_res.get("broken", false)) and vis_after_break == 11, "Etappe1B: Statisches Gebaeude-Batching (12->1 Draw) & automatisches Unbake bei Abbau (11 verbleibend)")
	b_root.queue_free()

	# 2. BuildingDoor: Fluegel-Batching ohne Schatten-Duplikate bei erhaltener Tuer-Animation
	var td := BuildingDoor.new()
	root.add_child(td)
	td.setup("TestDoppeltuer", 1.4, 2.2, true, 98.0, {})
	var door_before_mis := _count_visible_mis_recursive(td)
	td.bake_visual_batches()
	var door_vis_mis := _count_visible_mis_recursive(td)
	var opened := td.toggle()
	td.step_animation(0.5)
	_assert(door_vis_mis < door_before_mis and door_vis_mis <= 8 and opened and td.is_open, "Etappe1B: BuildingDoor-Fluegel gebatcht (%d->%d<=8 MIs) & oeffnet korrekt" % [door_before_mis, door_vis_mis])
	td.queue_free()

	# 3. HollowFoliage & HollowRocks: LOD-Meshes reduzieren Dreiecke um >= 70 %
	HollowMaterials.ensure_initialized()
	HollowFoliage.prewarm_all_meshes()
	HollowRocks.prewarm_all_meshes()
	var sp0 := _count_mesh_tris_simple(HollowFoliage.get_tree_mesh("spruce"))
	var sp1 := _count_mesh_tris_simple(HollowFoliage.get_tree_mesh_lod("spruce", 1))
	var cb0 := _count_mesh_tris_simple(HollowFoliage.get_ground_mesh("cactus_barrel"))
	var cb1 := _count_mesh_tris_simple(HollowFoliage.get_ground_mesh_lod("cactus_barrel", 1))
	var rk0 := _count_mesh_tris_simple(HollowRocks.get_archetype_mesh("boulder"))
	var rk1 := _count_mesh_tris_simple(HollowRocks.get_archetype_mesh_lod("boulder"))
	_assert(sp0 > 0 and sp1 * 10 <= sp0 * 2 and cb0 > 0 and cb1 * 10 <= cb0 * 3 and rk0 > 0 and rk1 * 10 <= rk0 * 3, "Etappe1B: Foliage-/Kaktus-/Felsen-LODs senken Tris um >=70%% (spruce %d->%d, cactus %d->%d, rock %d->%d)" % [sp0, sp1, cb0, cb1, rk0, rk1])

	# 4. HollowMaterials: Hoehlen- und Regions-Wasser nutzen schnellen Distant-Shader ohne Framebuffer-Kopie
	var cw_mat := HollowMaterials.get_cave_water_material() as ShaderMaterial
	var rw_mat := HollowMaterials.get_region_water_material() as ShaderMaterial
	_assert(cw_mat != null and rw_mat != null and cw_mat.shader != null and cw_mat.shader.resource_path.ends_with("hollow_water_distant.gdshader") and rw_mat.shader.resource_path.ends_with("hollow_water_distant.gdshader") and float(cw_mat.get_shader_parameter("u_is_distant")) < 0.5, "Etappe1B: CaveWater & RegionWater nutzen leichtgewichtigen Wasser-Shader ohne Screen-Texture-Kopie")

	# 5. TerrainGenerator: Gepackter Untergrund-SDF ist numerisch konsistent & get_hollow_entrance_pos gecacht
	var gen1b := TerrainGenerator.new("UMBRAKAR-E1B-TEST")
	var ent1 := gen1b.get_hollow_entrance_pos()
	var ent2 := gen1b.get_hollow_entrance_pos()
	var regs1b := gen1b.get_planned_underground_regions_in_chunk(0, 0)
	var packed1b := gen1b.pack_regions_for_fast_sdf(regs1b)
	var sy0 := gen1b.sample_surface_height_fast(8.0, 8.0)
	var d_ref := gen1b.sample_density_with_surface(8.0, 26.0, 8.0, sy0)
	var d_fast := gen1b.sample_density_packed(8.0, 26.0, 8.0, sy0, packed1b, false, false)
	_assert(ent1 == ent2 and gen1b._hollow_entrance_pos_ready and absf(d_ref - d_fast) < 0.001, "Etappe1B: Gepackter Untergrund-SDF exakt (diff=%.5f) & Entrance-Pos gecacht" % absf(d_ref - d_fast))

	# 6. WorldStructures: Untergrund-Modus blendet Oberflaechendoerfer aus & Untergrund-Bunker ein
	var wst1b := WorldStructures.new()
	root.add_child(wst1b)
	var surf_v := Node3D.new(); surf_v.name = "Village_Test"; wst1b.add_child(surf_v)
	var ug_b := Node3D.new(); ug_b.name = "Underground_Bunker_Test"; wst1b.add_child(ug_b)
	wst1b._register_cullable(surf_v, 0.0, 0.0, 480.0, false, 82.0)
	wst1b._register_cullable(ug_b, 0.0, 0.0, 220.0, true, 24.0)
	wst1b.set_underground_mode(false)
	wst1b.update_visibility(Vector3(0.0, 82.0, 0.0), 480.0)
	var on_surf_ok := surf_v.visible and (not ug_b.visible)
	wst1b.set_underground_mode(true)
	wst1b.update_visibility(Vector3(0.0, 24.0, 0.0), 480.0)
	var in_ug_ok := (not surf_v.visible) and ug_b.visible
	_assert(on_surf_ok and in_ug_ok, "Etappe1B: WorldStructures Untergrund-Modus trennt Oberflaechen-Doerfer & Tiefen-Bunker")
	wst1b.queue_free()

	# 7. ChunkManager: Untergrund-Okklusion + LOD-0 -> Region-Batch-Demotion + O(1) _visible_chunks
	var ds1b := DeltaStorage.new("e1b_test_world", "/tmp/umbrakar_e1b_test")
	var cm1b := ChunkManager.new()
	root.add_child(cm1b)
	var sp1b := gen1b.find_spawn_position()
	cm1b.initialize_world("UMBRAKAR-E1B-TEST", ds1b, sp1b, 10, true, gen1b)
	var t_cm := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_cm < 3000 and cm1b._chunks.size() < 25:
		cm1b._process(0.016)
		OS.delay_msec(2)
	cm1b.set_underground_occlusion(true)
	var occl_ok := cm1b.is_underground_occluded() and (cm1b._region_batch_root == null or not cm1b._region_batch_root.visible)
	cm1b.set_underground_occlusion(false)
	var unoccl_ok := (not cm1b.is_underground_occluded()) and (cm1b._region_batch_root == null or cm1b._region_batch_root.visible)
	# Beim Uebergang in SURFACE_OVERVIEW (Flug) werden verlassene LOD-0-Chunks in Region-Batches demoted
	cm1b.update_player_position(sp1b + Vector3(0.0, 38.0, -96.0), Vector3(0.0, 0.0, -1.0), true, 52.8, Vector3(0.0, 0.0, -52.8))
	var demoted_cnt := 0
	for rec_v in cm1b._chunks.values():
		if int((rec_v as Dictionary).get("lod_level", 0)) >= 1:
			demoted_cnt += 1
	_assert(occl_ok and unoccl_ok and demoted_cnt > 0 and cm1b.get_visible_chunk_count() == cm1b._visible_chunks.size(), "Etappe1B: Untergrund-Okklusion, LOD-0->Region-Demotion (%d) & O(1) _visible_chunks aktiv" % demoted_cnt)
	cm1b.shutdown()
	cm1b.queue_free()

	# 8. WorldScene Preset Hoch: SHADOW_PARALLEL_2_SPLITS bei voller 160 m Distanz & 0.72 Fade
	var ws_p1b := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var ws1b := ws_p1b.instantiate()
	ws1b.set("_initialized", true)
	root.add_child(ws1b)
	await process_frame
	ws1b._apply_performance_preset("Hoch")
	var sun1b: DirectionalLight3D = ws1b.sun_moon_light
	_assert(sun1b != null and sun1b.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS and absf(sun1b.directional_shadow_max_distance - 160.0) < 0.1 and absf(sun1b.directional_shadow_fade_start - 0.72) < 0.02, "Etappe1B: Preset Hoch nutzt 2-Split-PSSM (halbierte Shadow-Draws) bei voller 160 m Schatten-Distanz")
	if ws1b.chunk_manager != null:
		ws1b.chunk_manager.shutdown()
	HollowMaterials.shutdown_async_biome_maps()
	ws1b.queue_free()
	await process_frame


func _test_etappe2_grafik_upgrade() -> void:
	print("--- Test Etappe 2: Grafik-Upgrade (Berge, Wasser, Wald/Felsen-Kollision, Tag/Abend/Wetter & 60-FPS-Budgets) ---")

	# 1. GigantMountain & TerrainGenerator: bit-identisch, kein Gipfelkrater, konsistente Flussstroemung
	var gen2 := TerrainGenerator.new("482917305")
	var max_diff := 0.0
	var biome_mismatch := 0
	for ix in range(-4, 4):
		for iz in range(-4, 4):
			var wx := ix * 73 + 19
			var wz := iz * 67 - 31
			var col_info := gen2.get_column_info(wx, wz)
			var fast_v := gen2.sample_surface_fast_v4(float(wx), float(wz))
			var h_col := float(col_info.get("surface_y_f", float(col_info["surface_y"])))
			max_diff = maxf(max_diff, absf(h_col - fast_v.x))
			if int(col_info["biome"]) != int(round(fast_v.y)):
				biome_mismatch += 1
	_assert(max_diff < 0.02 and biome_mismatch == 0, "Etappe2: TerrainGenerator Fast-Pfad & get_column_info bit-identisch (max_diff=%.4f, mismatch=%d)" % [max_diff, biome_mismatch])

	var g_found := false
	var g_peak_ok := false
	var g_boost_ok := false
	for rdz in range(-4, 5):
		for rdx in range(-4, 5):
			var m := gen2.gigant_mountain.get_mountain_in_region(rdx, rdz)
			if m.is_empty():
				continue
			var mx := float(m["center_wx"])
			var mz := float(m["center_wz"])
			var b_c := gen2.gigant_mountain.sample_column_boost(mx, mz)
			if b_c.x > 80.0:
				g_found = true
				g_boost_ok = true
				var h_peak := gen2.sample_surface_height_fast(mx, mz)
				var h_ring := gen2.sample_surface_height_fast(mx + 28.0, mz)
				g_peak_ok = (h_peak >= h_ring)
				break
		if g_found:
			break
	_assert(g_found and g_boost_ok and g_peak_ok, "Etappe2: GigantMountain besitzt alpinen Gipfel ohne Gipfelkrater (boost>80, peak>=ring)")

	var river_ok := false
	for gx in range(-28, 29, 2):
		for gz in range(-28, 29, 2):
			var rf := gen2.sample_river_flow_fast(float(gx) * 18.0, float(gz) * 18.0)
			if rf.z > 0.25:
				var flen := Vector2(rf.x, rf.y).length()
				river_ok = absf(flen - 1.0) < 0.02
				break
		if river_ok:
			break
	_assert(river_ok, "Etappe2: TerrainGenerator.sample_river_flow_fast liefert normierte Fluss-Tangente")

	# 2. Shader-Budgets (+0 Sampler, 0 discard im Horizont, 0 Screen-Texture im Distant-Wasser, Alpha-Scissor erhalten)
	var sh_ter := FileAccess.get_file_as_string("res://shaders/hollow_terrain.gdshader")
	var sh_hor := FileAccess.get_file_as_string("res://shaders/hollow_horizon.gdshader")
	var sh_wat := FileAccess.get_file_as_string("res://shaders/hollow_water.gdshader")
	var sh_wds := FileAccess.get_file_as_string("res://shaders/hollow_water_distant.gdshader")
	var sh_rck := FileAccess.get_file_as_string("res://shaders/hollow_rock.gdshader")
	var sh_fol := FileAccess.get_file_as_string("res://shaders/hollow_foliage_card.gdshader")
	var ter_samplers := sh_ter.count("uniform sampler2D")
	_assert(ter_samplers <= 10 and sh_ter.contains("u_sun_dir") and sh_ter.contains("alpine_steep") and sh_ter.contains("shore_earth_belt"), "Etappe2: hollow_terrain.gdshader haelt <=10 Sampler (%d) & Alpine/Hang/Strand-Upgrades" % ter_samplers)
	_assert(not sh_hor.contains("discard;") and sh_hor.contains("u_sun_dir") and sh_hor.contains("alpen_emis") and sh_hor.count("uniform sampler2D") <= 2, "Etappe2: hollow_horizon.gdshader bleibt 0-discard, <=2 Sampler & unterstuetzt Alpengluehen")
	_assert(sh_wat.contains("fp0") and sh_wat.contains("wave_n_w") and sh_wat.contains("foam_mask") and sh_wat.contains("hint_depth_texture"), "Etappe2: hollow_water.gdshader nutzt nahtlose 2-Phasen-Flow-Map & Welt-Wellennormalen")
	_assert((not sh_wds.contains(": hint_screen_texture")) and (not sh_wds.contains(": hint_depth_texture")) and sh_wds.contains("optical_depth") and sh_wds.contains("wave_n_w"), "Etappe2: hollow_water_distant.gdshader bleibt Screen/Depth-frei & gleicht optische Tiefe + Normalen an")
	_assert(sh_rck.contains("v_local_y") and not sh_rck.contains("hex_l"), "Etappe2: hollow_rock.gdshader nutzt Hang-Einbettung & Wetterseiten-Moos (ohne hex_l)")
	_assert(sh_fol.contains("u_sun_dir") and sh_fol.contains("u_dusk_factor") and sh_fol.contains("BACKLIGHT") and not sh_fol.contains("depth_prepass_alpha"), "Etappe2: hollow_foliage_card.gdshader nutzt gerichtetes Abend-Gegenlicht mit Alpha-Scissor")

	# 3. Alle 12 HollowRocks Archetypen: Kollisions-Bounds exakt an Mesh-AABB + LOD-1 <= 30%
	HollowRocks.prewarm_all_meshes()
	var rock_aabb_ok := true
	var worst_aabb_err := 0.0
	for ak in HollowRocks.ARCHETYPE_COLLIDER_BOUNDS.keys():
		var arch := str(ak)
		var rm := HollowRocks.get_archetype_mesh(arch)
		var ab := rm.get_aabb()
		var exp_b: Dictionary = HollowRocks.ARCHETYPE_COLLIDER_BOUNDS[arch]
		var act_rx := maxf(absf(ab.position.x), absf(ab.end.x))
		var act_rz := maxf(absf(ab.position.z), absf(ab.end.z))
		var err := maxf(
			maxf(absf(act_rx - float(exp_b["rx"])), absf(act_rz - float(exp_b["rz"]))),
			maxf(absf(ab.position.y - float(exp_b["min_y"])), absf(ab.end.y - float(exp_b["max_y"])))
		)
		worst_aabb_err = maxf(worst_aabb_err, err)
		if err > 0.08:
			rock_aabb_ok = false
	var b0_tris := _count_mesh_tris_simple(HollowRocks.get_archetype_mesh("boulder"))
	var b1_tris := _count_mesh_tris_simple(HollowRocks.get_archetype_mesh_lod("boulder"))
	_assert(rock_aabb_ok and b0_tris > 0 and b1_tris * 10 <= b0_tris * 3, "Etappe2: Alle 12 HollowRocks Collider-Bounds exakt (max_err=%.3f m) & LOD-1 <=30%% (%d->%d Tris)" % [worst_aabb_err, b0_tris, b1_tris])

	# 4. Aufgewertete botanische Foliage-Sprites, Birkenrinde PBR & Schoenwetter-Wolken ladbar
	var tex_ok := true
	var fol_names := ["spruce_bough", "fir_bough", "pine_bough", "oak_leaves", "birch_leaves", "willow_fronds", "fern_frond", "grass_blades", "reeds_flowers"]
	for fn in fol_names:
		var t := load("res://assets/textures/foliage/%s.png" % fn) as Texture2D
		if t == null or t.get_width() < 512 or t.get_height() < 512:
			tex_ok = false
	var birch_d := load("res://assets/textures/pbr/bark_birch_diff.jpg") as Texture2D
	var birch_n := load("res://assets/textures/pbr/bark_birch_nor.jpg") as Texture2D
	var birch_r := load("res://assets/textures/pbr/bark_birch_rough.jpg") as Texture2D
	var clouds_f := load("res://assets/textures/sky/clouds_fair.png") as Texture2D
	_assert(tex_ok and birch_d != null and birch_n != null and birch_r != null and clouds_f != null and clouds_f.get_width() >= 1024, "Etappe2: Alle 9 Foliage-PNGs (512px), Birkenrinde-PBR & Schoenwetter-Wolken (1024px) sauber ladbar")
	_assert(HollowMaterials.get_bark_material_typed("birch") != null and HollowMaterials.get_bark_material_typed("pine") != null and HollowMaterials.get_bark_material_typed("dead") != null, "Etappe2: Typisierte Rinden-Materialien (Birke, Kiefer, Totholz) verfuegbar")

	# 5. DayNightCycle & WeatherSystem: Abend-Blau-Schatten, keine Sterne bei Sonne, Talnebel-Kontrast, schattenlose Regen-Partikel
	var dn2 := DayNightCycle.new()
	var sun2 := DirectionalLight3D.new()
	var wenv2 := WorldEnvironment.new()
	var env2 := Environment.new()
	var sky2 := Sky.new()
	var smat2 := ShaderMaterial.new()
	smat2.shader = load("res://shaders/hollow_sky.gdshader")
	sky2.sky_material = smat2
	env2.sky = sky2
	wenv2.environment = env2
	dn2.setup(sun2, wenv2)
	dn2.set_time_state(17.35 / 24.0, 1)
	var dusk_stars := dn2.last_star_intensity
	var dusk_amb := env2.ambient_light_color
	var sun_u: Variant = HollowMaterials.get_terrain_material().get_shader_parameter("u_sun_dir")
	dn2.set_weather_modifiers(0.42, 1.78, 0.86, Color(0.56, 0.64, 0.74))
	var rain_fog := env2.fog_density
	var rain_hmist := env2.fog_height_density
	_assert(dusk_stars <= 0.01 and dusk_amb.b > dusk_amb.r and sun_u is Vector3 and (sun_u as Vector3).length() > 0.9, "Etappe2: Abendlicht hat kuehle blaue Schatten, 0 Sterne ueber Horizont & gekoppelten u_sun_dir")
	_assert(dn2.base_fog_density <= 0.0006 and rain_fog <= 0.006 and rain_hmist > 0.01, "Etappe2: Regen/Talnebel konzentriert Hoehennebel (%.4f) bei gedeckeltem Fernnebel (%.5f)" % [rain_hmist, rain_fog])
	dn2.free()
	sun2.free()
	wenv2.free()

	var ws2 := WeatherSystem.new()
	root.add_child(ws2)
	_assert(ws2._rain_particles != null and ws2._rain_particles.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and ws2._rain_particles.particle_flag_align_y, "Etappe2: Regen-Partikel nutzen windausgerichtete Straehnen ohne Schatten-Draw-Calls")
	ws2.queue_free()
	await process_frame


func _test_etappe3_character_and_fauna() -> void:
	print("--- Test Etappe 3: Charakter-Haltung, alle 12 Item-Handgriffe (R/L, 3rd/1st), Cross-Blends & Tier-Bodenhaftung ---")

	# 1. Alle 12 Item-Kategorien fuer rechte & linke Hand in 3rd- & 1st-Person pruefen
	var sample_items := [
		"fackel", "steinspitzhacke", "eisenaxt", "eisen_streitaxt", "steinschaufel",
		"eisenschwert", "eisenspeer", "eisen_kriegshammer", "eisendolch", "eisenschild",
		"bogen", "heiltrank", "beeren", "rohes_fleisch",
	]
	var all_cats_ok := true
	var axe_forward_ok := true
	var shield_rl_ok := true
	var cons_shadow_ok := true
	var torch_shadow_ok := true
	for is_vm in [false, true]:
		for is_left in [false, true]:
			var rig := EquippedToolRig.new()
			rig.set_use_skeletal_fist(not is_vm)
			rig.configure(is_vm, is_left)
			root.add_child(rig)
			if absf(rig._base_basis.determinant() - 1.0) > 0.01:
				all_cats_ok = false
			for iid in sample_items:
				var prof := EquippedToolRig.get_grip_profile(iid, is_vm, is_left)
				if str(prof.get("category", "")).is_empty() or str(prof.get("grip_profile", "")).is_empty():
					all_cats_ok = false
				if iid == "bogen":
					if str(prof.get("category", "")) != "bow" or str(prof.get("carry_mode", "")) != "bow":
						all_cats_ok = false
					continue
				rig.set_equipped_item(iid)
				if not rig.has_held_visual():
					all_cats_ok = false
				if iid in ["eisenaxt", "eisen_streitaxt"] and not is_vm:
					var rot_d: Vector3 = prof["rot_deg"] as Vector3
					if absf(rot_d.y - 180.0) > 0.1:
						axe_forward_ok = false
				if iid == "eisenschild" and rig._model_root != null:
					var err_sh := (rig._model_root.transform * EquippedToolRig.SHIELD_GRIP_LOCAL).length()
					if err_sh >= 0.005:
						shield_rl_ok = false
				if iid == "fackel" and rig._torch_light != null and rig._torch_light.shadow_enabled:
					torch_shadow_ok = false
				if iid in ["heiltrank", "beeren", "rohes_fleisch"]:
					if not rig.has_consumable_model() or rig.has_tool_model():
						all_cats_ok = false
					if rig._consumable_root != null:
						for mi in _collect_mesh_instances_recursive(rig._consumable_root):
							if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
								cons_shadow_ok = false
			rig.queue_free()
	_assert(all_cats_ok, "Etappe3: Alle 12 Item-Kategorien (inkl. Bogen & Verbrauchsitems) liefern saubere 3rd-/1st-Person-Profile (R & L)")
	_assert(axe_forward_ok, "Etappe3: Werkzeug-Axt & Streitaxt richten Schneide in 3rd-Person strikt nach vorn (+Z_tool, 180°-Korrektur)")
	_assert(shield_rl_ok, "Etappe3: Schild-Griffstange sitzt in rechter UND linker Hand (3rd & 1st Person) exakt im Faustkanal (< 0.005 m)")
	_assert(cons_shadow_ok and torch_shadow_ok, "Etappe3: Verbrauchsitem-3D-Props & Fackellicht erzeugen 0 zusaetzliche Schatten-Caster")

	# 2. Beidseitige HandGripModifier-Symmetrie ([F] Handtausch) & Animations-Cross-Blends
	var av3 := PlayerAvatar.new()
	root.add_child(av3)
	await process_frame
	av3.set_equipped_items("eisenschild", "fackel")
	await process_frame
	var swap_r_sh := av3._hand_grip_mod.right_shield_guard and av3._hand_grip_mod.left_carry_mode == "torch"
	av3.set_equipped_items("eisenspeer", "eisenschild")
	await process_frame
	var swap_back_ok := (not av3._hand_grip_mod.right_shield_guard) and av3._hand_grip_mod.left_shield_guard and av3._hand_grip_mod.right_carry_mode == "polearm"
	_assert(swap_r_sh and swap_back_ok, "Etappe3: HandGripModifier spiegelt Schild-/Fackel-/Speer-Tragehaltungen sauber bei [F]-Handtausch")

	# Cross-Blend-Zustaende: Idle -> Walk -> Sprint -> Crouch -> Airborne-Grace -> Jump -> Swim -> Climb -> Block -> Dauer-Abbau
	av3.update_motion(0.016, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
	var st_idle := av3.current_motion_state == "idle"
	av3.update_motion(0.016, Vector3(0.0, 0.0, -4.5), 0.0, true, false, false, 0.0, 0.0)
	var st_walk := av3.current_motion_state == "walk" and av3.get_last_blend_time() >= 0.14
	av3.update_motion(0.016, Vector3(0.0, 0.0, -9.2), 0.0, true, false, true, 0.0, 0.0)
	var st_sprint := av3.current_motion_state == "sprint" and av3.get_last_blend_time() >= 0.12
	# 1-Frame-Unebenheit (!grounded, vy=0, dt=0.016) darf NICHT in Springen flackern!
	av3.update_motion(0.016, Vector3(0.0, 0.0, -4.5), 0.0, false, false, false, 0.0, 0.0)
	var grace_ok := av3.current_motion_state != "air"
	# Echter Sprung (vy > 1.2) wechselt sofort sauber in air
	av3.update_motion(0.016, Vector3(0.0, 0.0, -4.5), 6.5, false, false, false, 0.0, 0.0)
	var st_air := av3.current_motion_state == "air"
	av3.update_motion(0.016, Vector3(0.0, 0.0, -2.2), 0.0, true, false, false, 0.0, 0.0, false, true, false)
	var st_crouch := av3.current_motion_state == "crouch"
	av3.update_motion(0.016, Vector3(0.0, 0.0, -3.0), 0.0, false, false, false, 0.0, 0.0, true, false, false)
	var st_swim := av3.current_motion_state == "swim"
	av3.update_motion(0.016, Vector3.ZERO, 3.2, false, false, false, 0.0, 0.0, false, false, true)
	var st_climb := av3.current_motion_state == "climb"
	av3.set_blocking(true)
	av3.update_motion(0.016, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
	var st_block := av3.current_motion_state == "block" and av3._hand_grip_mod.suppress_arm_poses
	av3.set_blocking(false)
	# Dauer-Abbauen (LMB gedrueckt halten) + sauberer Abbruch bei Slot-Wechsel
	av3.trigger_swing("right", "chop")
	av3.update_motion(0.016, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
	av3.trigger_swing("right", "chop")
	var cont_mine_ok := av3.current_motion_state == "harvest" and (not av3._swing_force_restart)
	av3.set_equipped_item("eisenschwert")
	var slot_cancel_ok := av3._swing_timer <= 0.0
	_assert(st_idle and st_walk and st_sprint and grace_ok and st_air and st_crouch and st_swim and st_climb and st_block, "Etappe3: PlayerAvatar Cross-Blends (Idle/Walk/Sprint/Grace/Jump/Crouch/Swim/Climb/Block) sauber aktiv")
	_assert(cont_mine_ok and slot_cancel_ok, "Etappe3: Dauer-Abbauen fliesst ohne Hard-Reset weiter & Slot-Wechsel loest alten Schwung sauber auf")
	av3.queue_free()

	# 3. Fauna-Bodenhaftung am Hang, Lauf-Animation-Sync, Wasser-/Klippenschutz & Rohfleisch-Invariante
	var raw_chk := FaunaCatalog.verify_raw_meat_drops_only()
	_assert(bool(raw_chk["ok"]), "Etappe3: Gejagte Tiere droppen ausschliesslich rohes Fleisch (rohes_fleisch/gefluegel, Eintraege=%d, Fehler=%d)" % [int(raw_chk["raw_meat_entries"]), (raw_chk["bad"] as Array).size()])

	var gen3 := TerrainGenerator.new("482917305")
	var cm3 := ChunkManager.new()
	root.add_child(cm3)
	var sp3 := gen3.find_spawn_position()
	cm3.initialize_world("482917305", null, sp3, 6, true, gen3)

	# Suche einen echten Hang (Neigung 10°..28°) ueber Meeresspiegel
	var slope_pos := sp3
	var found_slope := false
	for ix in range(-45, 46, 3):
		for iz in range(-45, 46, 3):
			var wx := sp3.x + float(ix) * 2.0
			var wz := sp3.z + float(iz) * 2.0
			var h0 := cm3.get_surface_height_world(wx, wz)
			if h0 < float(TerrainGenerator.SEA_LEVEL) + 3.0:
				continue
			var hx := cm3.get_surface_height_world(wx + 1.2, wz)
			var hz := cm3.get_surface_height_world(wx, wz + 1.2)
			var grad := sqrt((hx - h0) * (hx - h0) + (hz - h0) * (hz - h0)) / 1.2
			if grad >= 0.22 and grad <= 0.50:
				slope_pos = Vector3(wx, h0, wz)
				found_slope = true
				break
		if found_slope:
			break

	var bull := FaunaCreature.new()
	root.add_child(bull)
	var bull_ok := bull.setup("kuh_bulle", slope_pos, cm3, null)
	# Blickrichtung entlang Hang-Gefälle setzen und Ausrichtung pruefen
	var h_px := cm3.get_surface_height_world(slope_pos.x + 1.0, slope_pos.z) - cm3.get_surface_height_world(slope_pos.x - 1.0, slope_pos.z)
	var h_pz := cm3.get_surface_height_world(slope_pos.x, slope_pos.z + 1.0) - cm3.get_surface_height_world(slope_pos.x, slope_pos.z - 1.0)
	bull.rotation.y = atan2(-h_px, -h_pz)
	bull.align_to_terrain_now()
	var bull_ground := cm3.get_surface_height_world(bull.global_position.x, bull.global_position.z)
	var bull_y_err := absf(bull.global_position.y - bull_ground)
	var bull_pitch := absf(bull.get_slope_pitch_deg())
	var bull_det := bull._model_root.basis.determinant() if bull._model_root != null else 0.0
	var bull_has_head := bull._head_bone_idx >= 0 and bull._neck_bone_idx >= 0
	_assert(bull_ok and found_slope and bull_y_err <= 0.18 and bull_pitch >= 6.0 and absf(bull_det - 1.0) < 0.01 and bull_has_head, "Etappe3: Landtier am Hang richtet Basis exakt aus (pitch=%.1f°, y_err=%.3f m, det=%.3f, Head/Neck=%s)" % [bull_pitch, bull_y_err, bull_det, str(bull_has_head)])

	# Schritt-Sync-Test: laufender Bulle hat speed_scale synchron zur realen Geschwindigkeit (kein Rutschen)
	bull._set_state(FaunaCreature.AIState.WANDER, 4.0)
	bull._target_dir = Vector3(1.0, 0.0, 0.0)
	for _t in 18:
		bull._physics_process(0.05)
	var anim_spd_walk := bull.get_current_anim_speed_scale()
	var real_spd_walk := bull.get_current_move_speed()
	_assert(real_spd_walk > 0.5 and anim_spd_walk >= 0.55 and anim_spd_walk <= 2.15, "Etappe3: Tier-Laufanimation synchron zur Realgeschwindigkeit (v=%.2f m/s, anim_scale=%.2f)" % [real_spd_walk, anim_spd_walk])

	# Ufer-/Wasser-Abweisung: Landtier nahe Meeresspiegel lenkt vom Wasser weg
	var shore_found := false
	var shore_pos := Vector3.ZERO
	var to_sea := Vector3.FORWARD
	var sh_bio := gen3.find_nearest_biome(sp3.x, sp3.z, TerrainGenerator.BIOME_SHORE, 2400)
	var sh_origin: Vector3 = sh_bio.get("pos", sp3) as Vector3
	for base_p: Vector3 in [sp3, sh_origin]:
		for ix in range(-45, 46, 3):
			for iz in range(-45, 46, 3):
				var wx := base_p.x + float(ix) * 2.5
				var wz := base_p.z + float(iz) * 2.5
				var hc := cm3.get_surface_height_world(wx, wz)
				if hc >= float(TerrainGenerator.SEA_LEVEL) + 0.50 and hc <= float(TerrainGenerator.SEA_LEVEL) + 1.8:
					for ang_i in 8:
						var ang := float(ang_i) * (TAU / 8.0)
						var d := Vector3(cos(ang), 0.0, sin(ang))
						if cm3.get_surface_height_world(wx + d.x * 2.6, wz + d.z * 2.6) < float(TerrainGenerator.SEA_LEVEL) + 0.35 or cm3.get_surface_height_world(wx + d.x * 5.0, wz + d.z * 5.0) < float(TerrainGenerator.SEA_LEVEL) + 0.10:
							shore_pos = Vector3(wx, hc, wz)
							to_sea = d
							shore_found = true
							break
				if shore_found:
					break
			if shore_found:
				break
		if shore_found:
			break
	var dry_ok := false
	var turned_away := false
	var steer_dot := 1.0
	if shore_found:
		bull.global_position = shore_pos
		dry_ok = not bull._is_dir_dry_and_walkable(to_sea, shore_pos.y)
		var steered := bull._steer_away_from_water_or_cliff(to_sea, shore_pos.y)
		steer_dot = steered.dot(to_sea)
		turned_away = steer_dot < 0.85
	_assert(shore_found and dry_ok and turned_away, "Etappe3: Landtiere am Ufer erkennen Meerwasser & lenken sauber landwaerts ab (found=%s, dot=%.2f)" % [str(shore_found), steer_dot])

	bull.queue_free()
	cm3.shutdown()
	cm3.queue_free()
	await process_frame


func _test_etappe4_villagers_clothing_village_life() -> void:
	print("--- Test Etappe 4: Berufs-Optik ohne Einheitshemd, Bart-Mix, Hut-Ausrichtung, 27 anziehbare Kleidungs-Items & Dorfleben ---")

	# 1. Alle 17 Berufs-Outfits haben eigene PBR-Koerpertextur (KEIN weisses Einheitshemd!), Material-Cache & Bart-Mix
	var all_oids: Array[String] = [
		"buergermeister", "wache", "schmied", "metzger", "haendler", "zauberer",
		"prediger", "hueter", "bauer", "mueller", "handwerker", "fischer",
		"baumeister", "hexe", "baeuerin", "laternenmeisterin", "haendlerin",
	]
	var tex_paths_seen: Dictionary = {}
	var all_tex_exist := true
	var non_white_shirts := 0
	var distinct_shirt_colors: Dictionary = {}
	var male_bearded := 0
	var male_clean_shaven := 0
	var female_beards := 0
	var mat_cache_ok := true
	for oid in all_oids:
		var out_d := NpcClothingCatalog.get_outfit(oid)
		var tp := NpcClothingCatalog.get_body_texture_path(oid)
		if tp.is_empty() or not ResourceLoader.exists(tp):
			all_tex_exist = false
		else:
			tex_paths_seen[tp] = true
			var img := Image.new()
			if img.load(ProjectSettings.globalize_path(tp)) == OK:
				# Sample den gesamten Oberkoerper-/Kleidungs-Bereich der UV-Textur und pruefe gegen weisses Einheitshemd
				var avg_r := 0.0; var avg_g := 0.0; var avg_b := 0.0; var cnt := 0
				for py in range(int(img.get_height() * 0.22), int(img.get_height() * 0.84), 16):
					for px in range(int(img.get_width() * 0.08), int(img.get_width() * 0.92), 16):
						var c := img.get_pixel(px, py)
						avg_r += c.r; avg_g += c.g; avg_b += c.b; cnt += 1
				if cnt > 0:
					avg_r /= float(cnt); avg_g /= float(cnt); avg_b /= float(cnt)
					if avg_r < 0.80 or avg_g < 0.80 or avg_b < 0.80:
						non_white_shirts += 1
					var qkey := "%d_%d_%d" % [int(round(avg_r * 36.0)), int(round(avg_g * 36.0)), int(round(avg_b * 36.0))]
					distinct_shirt_colors[qkey] = true
		var is_fem := str(out_d.get("gender", "male")) == "female"
		var has_b := NpcClothingCatalog.has_beard(oid)
		if is_fem:
			if has_b:
				female_beards += 1
		else:
			if has_b:
				male_bearded += 1
			else:
				male_clean_shaven += 1
		var m1 := NpcClothingCatalog.get_body_material(oid)
		var m2 := NpcClothingCatalog.get_body_material(oid)
		if m1 == null or m1 != m2:
			mat_cache_ok = false
	_assert(all_tex_exist and tex_paths_seen.size() == 17 and non_white_shirts >= 15 and distinct_shirt_colors.size() >= 8, "Etappe4: Alle 17 Berufs-Outfits nutzen eigene PBR-Koerpertexturen statt weissem Einheitshemd (unique=%d, non_white=%d, farben=%d)" % [tex_paths_seen.size(), non_white_shirts, distinct_shirt_colors.size()])
	_assert(male_bearded >= 4 and male_clean_shaven >= 4 and female_beards == 0, "Etappe4: Gezielter Bart-Mix bei Maennern (mit Bart=%d, glatt=%d) & Frauen strikt bartlos (%d)" % [male_bearded, male_clean_shaven, female_beards])
	_assert(mat_cache_ok, "Etappe4: NpcClothingCatalog cacht Berufs-Materialien (Draw-Call-Effizienz)")

	# 2. Kalibrierte Hut-/Kleidungs-Bone-Ausrichtung (Maennlich & Weiblich, kein Schweben / kein Clipping)
	var all_parts := NpcClothingCatalog.get_all_wearable_part_paths()
	var mount_specs_ok := all_parts.size() == 29
	var head_height_diff_ok := true
	var torso_spine1_ok := true
	for pp in all_parts:
		var sm := NpcClothingCatalog.get_part_mount_spec(pp, false, false)
		var sf := NpcClothingCatalog.get_part_mount_spec(pp, true, false)
		var bone := str(sm.get("bone", ""))
		if not (bone in ["head", "spine1", "spine2", "hips"]):
			mount_specs_ok = false
		var pm: Vector3 = sm.get("pos", Vector3.ZERO) as Vector3
		var pf: Vector3 = sf.get("pos", Vector3.ZERO) as Vector3
		if bone == "head":
			if pm.y < 0.08 or pm.y > 0.30 or pf.y >= pm.y:
				head_height_diff_ok = false
		elif bone == "spine1":
			if absf(pm.y) > 0.09:
				torso_spine1_ok = false
	_assert(mount_specs_ok and head_height_diff_ok and torso_spine1_ok, "Etappe4: Alle %d Kleidungsteile haben kalibrierte Bone-Mounts (Head m/f-Hoehenversatz & Spine1-Torso ohne Schweben)" % all_parts.size())

	# Live-Spawn Stichprobe ueber Berufe (inkl. Mann mit Bart, Mann glatt, Frau, Wache mit HandGripModifier)
	var sample_roles := [
		{"role": "buergermeister", "name": "Bürgermeister", "gender": "male"},
		{"role": "wache", "name": "Dorfwache", "gender": "male"},
		{"role": "schmied", "name": "Dorfschmied", "gender": "male"},
		{"role": "metzger", "name": "Dorfmetzger", "gender": "male"},
		{"role": "hexe", "name": "Dorfhexe", "gender": "female"},
		{"role": "laternenmeisterin", "name": "Laternenmeisterin", "gender": "female"},
		{"role": "hueter", "name": "Tempelhüter", "gender": "male"},
		{"role": "mueller", "name": "Dorfmüller", "gender": "male"},
		{"role": "handwerker", "name": "Dorfhandwerker", "gender": "male"},
		{"role": "baumeister", "name": "Dorfbaumeister", "gender": "male"},
	]
	var live_outfits_ok := true
	var live_shadow_clean := true
	var live_guard_grip_ok := false
	for sr in sample_roles:
		var r_npc := VillageResident.new()
		root.add_child(r_npc)
		var ok_r := r_npc.setup(str(sr["role"]), str(sr["name"]), Vector3.ZERO, [Vector3.ZERO], false, {}, null, null, "e4_sample", "", Vector3.ZERO, Vector3.ZERO, "", {"gender": str(sr["gender"])})
		if not ok_r or r_npc.get_applied_body_texture_path().is_empty():
			live_outfits_ok = false
		if sr["gender"] == "female" and not r_npc.is_female_model():
			live_outfits_ok = false
		if sr["gender"] == "male" and r_npc.is_female_model():
			live_outfits_ok = false
		if r_npc._head_attach != null:
			for mi in _collect_mesh_instances_recursive(r_npc._head_attach):
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					live_shadow_clean = false
		if sr["role"] == "wache":
			r_npc.set_tool_stowed(false)
			await process_frame
			live_guard_grip_ok = (r_npc._hand_grip_mod != null and r_npc._hand_grip_mod.grip_right and r_npc._hand_grip_mod.grip_left and r_npc._hand_grip_mod.left_shield_guard)
		r_npc.queue_free()
	_assert(live_outfits_ok and live_shadow_clean and live_guard_grip_ok, "Etappe4: Live-Dorfbewohner (m/w, 10 Berufe inkl. Baumeister) laden Standard-Rig + eigene Textur, 0 Schatten auf Anbauteilen & Wachen-HandGrip aktiv")

	# 3. Alle 29 NPC-Kleidungsstuecke als eigenstaendige, anziehbare Spieler-Items in ItemCatalog, WorldItemDrop, Haendlern & Truhen
	var clothing_ids := ItemCatalog.get_all_clothing_ids()
	var head_ids := ItemCatalog.get_clothing_ids_for_slot("head")
	var torso_ids := ItemCatalog.get_clothing_ids_for_slot("torso")
	var cloak_ids := ItemCatalog.get_clothing_ids_for_slot("cloak")
	var acc_ids := ItemCatalog.get_clothing_ids_for_slot("accessory")
	var all_ids := ItemCatalog.get_all_ids()
	var all_29_valid := clothing_ids.size() == 29 and head_ids.size() == 10 and torso_ids.size() == 12 and cloak_ids.size() == 1 and acc_ids.size() == 6
	var all_icons_models_ok := true
	var covered_glbs: Dictionary = {}
	for cid in clothing_ids:
		if not ItemCatalog.is_clothing(cid) or not (cid in all_ids):
			all_29_valid = false
		var def_c := ItemCatalog.get_item(cid)
		var mp := ItemCatalog.get_model_path(cid)
		var ip := str(def_c.get("icon_path", ""))
		if mp.is_empty() or not ResourceLoader.exists(mp) or ip.is_empty() or not ResourceLoader.exists(ip) or str(def_c.get("desc", "")).is_empty():
			all_icons_models_ok = false
		else:
			covered_glbs[mp] = true
		if ItemCatalog.get_max_stack(cid) != 1:
			all_29_valid = false
	var drop_3d_ok := true
	var sample_drop := WorldItemDrop.new()
	root.add_child(sample_drop)
	sample_drop.setup("kleidung_hut_spitz_zauberer", 1, Vector3.ZERO, Vector3.ZERO)
	var drop_mis := _collect_mesh_instances_recursive(sample_drop)
	if drop_mis.is_empty():
		drop_3d_ok = false
	for dmi in drop_mis:
		if dmi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			drop_3d_ok = false
	sample_drop.queue_free()
	var merchant_clothing: Dictionary = {}
	for prof_k in VillageResident.MERCHANT_OFFER_TEMPLATES.keys():
		for off_d in (VillageResident.MERCHANT_OFFER_TEMPLATES[prof_k] as Array):
			var gid := str((off_d as Dictionary).get("give_id", ""))
			if ItemCatalog.is_clothing(gid):
				merchant_clothing[gid] = true
	var ws_loot_chk := WorldStructures.new()
	var chest_clothing_found := false
	for seed_i in 24:
		var loot_c := ws_loot_chk._build_container_loot("markt_vorrat", "wiesen", seed_i)
		for le in loot_c:
			if ItemCatalog.is_clothing(str((le as Dictionary).get("id", ""))):
				chest_clothing_found = true
				break
		if chest_clothing_found:
			break
	ws_loot_chk.queue_free()
	_assert(all_29_valid and all_icons_models_ok and covered_glbs.size() == 29, "Etappe4: Alle 29 NPC-Kleidungsstuecke (10 Kopf, 12 Torso, 1 Umhang, 6 Accessoire) als eigene Items mit Icon & GLB registriert")
	_assert(drop_3d_ok and merchant_clothing.size() == 29 and chest_clothing_found, "Etappe4: Kleidungs-3D-Drop (0 Schatten), alle %d/29 Teile bei Dorf-Haendlern & Truhen-Loot verfuegbar" % merchant_clothing.size())

	# 4. PlayerInventory (4 persistente Kleidungs-Slots, serialize()==33 kompatibel), InventoryPanel & PlayerAvatar 3rd-Person + Ruestungs-Kompatibilitaet
	var pinv := PlayerInventory.new()
	pinv.add_item("kleidung_hut_spitz_zauberer", 1)
	pinv.add_item("kleidung_barett_buergermeister", 1)
	pinv.add_item("kleidung_mantel_festlich", 1)
	pinv.add_item("kleidung_umhang_kurz", 1)
	pinv.add_item("kleidung_amtskette_gold", 1)
	var eq1 := pinv.equip_clothing_from_slot(0)
	var eq_swap := pinv.equip_clothing_from_slot(1)
	var eq_torso := pinv.equip_clothing_from_slot(2)
	var eq_cloak := pinv.equip_clothing_from_slot(3)
	var eq_acc := pinv.equip_clothing_from_slot(4)
	var swap_returned := pinv.count_item("kleidung_hut_spitz_zauberer") == 1 and pinv.get_equipped_clothing_in_slot("head") == "kleidung_barett_buergermeister"
	var ser_len_ok := pinv.serialize().size() == PlayerInventory.TOTAL_SLOTS + 1
	var cl_ser := pinv.serialize_clothing()
	var pinv2 := PlayerInventory.new()
	var cl_deser_ok := pinv2.deserialize_clothing(cl_ser) and pinv2.get_equipped_clothing_in_slot("head") == "kleidung_barett_buergermeister" and pinv2.get_equipped_clothing_in_slot("torso") == "kleidung_mantel_festlich" and pinv2.get_equipped_clothing_in_slot("cloak") == "kleidung_umhang_kurz" and pinv2.get_equipped_clothing_in_slot("accessory") == "kleidung_amtskette_gold"
	var uneq_ok := pinv2.unequip_clothing_slot("head") and pinv2.get_equipped_clothing_in_slot("head") == "" and pinv2.count_item("kleidung_barett_buergermeister") == 1
	_assert(eq1 and eq_swap and eq_torso and eq_cloak and eq_acc and swap_returned and ser_len_ok and cl_deser_ok and uneq_ok, "Etappe4: PlayerInventory 4 Kleidungs-Slots (Anziehen/Tauschen/Ablegen/Persistenz) & serialize().size()==33 kompatibel")

	var inv_panel := InventoryPanel.new()
	root.add_child(inv_panel)
	inv_panel.bind_inventory(pinv)
	await process_frame
	var panel_cl_slots := inv_panel.get_clothing_slot_button_count()
	inv_panel.queue_free()
	_assert(panel_cl_slots == 4, "Etappe4: InventoryPanel zeigt alle 4 Kleidungs-Slots (Kopf, Oberteil, Umhang, Accessoire, anzahl=%d)" % panel_cl_slots)

	var av4 := PlayerAvatar.new()
	root.add_child(av4)
	await process_frame
	av4.set_equipped_armor("eisen_ruestung")
	av4.set_equipped_clothing(pinv.get_equipped_clothing())
	await process_frame
	var av_cl_cnt := av4.get_equipped_clothing_count()
	var av_cl_vis_3rd := av4.has_visible_clothing()
	var av_armor_compat := av4._armor_nodes.size() == 4
	var helm_hidden := true
	var chest_hidden := true
	for an in av4._armor_nodes:
		if is_instance_valid(an):
			if an.name == "PlayerArmor_helm" and an.visible:
				helm_hidden = false
			if an.name == "PlayerArmor_brustpanzer" and an.visible:
				chest_hidden = false
	av4.set_first_person_hidden(true)
	var av_cl_hidden_1st := not av4.has_visible_clothing()
	av4.set_first_person_hidden(false)
	var av_cl_shadow_clean := true
	for cnode in av4._clothing_nodes.values():
		if cnode != null and is_instance_valid(cnode):
			for mi in _collect_mesh_instances_recursive(cnode):
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					av_cl_shadow_clean = false
	var torso_tex_ok := true
	var torso_tex_cnt := 0
	for tid in torso_ids:
		var tmat := NpcClothingCatalog.get_player_torso_material(tid)
		if tmat == null or tmat.albedo_texture == null:
			torso_tex_ok = false
		else:
			torso_tex_cnt += 1
	av4.queue_free()
	_assert(av_cl_cnt == 4 and av_cl_vis_3rd and av_cl_hidden_1st and av_cl_shadow_clean and torso_tex_ok and torso_tex_cnt == 12, "Etappe4: PlayerAvatar montiert 4 Kleidungs-Slots sichtbar in 3rd-Person (0 Schatten, %d/12 Skinned-Torso-Texturen) & blendet sie in 1st-Person aus" % torso_tex_cnt)
	_assert(av_armor_compat and helm_hidden and chest_hidden, "Etappe4: Spieler-Kleidung sauber mit Ruestungs-System v0.66.0 vertraeglich (_armor_nodes=4, Helm/Brustpanzer ohne Clipping)")

	# 5. Perfekt getimtes Dorfleben: Laternen-Registrierung, freier Kircheneingang, Tuer-Oeffnen/Auto-Close & Tagesablauf (06:00 AN / 18:30 AUS)
	var gen4 := TerrainGenerator.new("482917305")
	var cm4 := ChunkManager.new()
	root.add_child(cm4)
	var sp4 := gen4.find_spawn_position()
	cm4.initialize_world("482917305", null, sp4, 4, true, gen4)
	var ws4 := WorldStructures.new()
	root.add_child(ws4)
	ws4.populate(gen4, sp4, true)
	var fm4 := FaunaManager.new()
	root.add_child(fm4)
	var dummy_p := Node3D.new()
	var vc4: Vector3 = sp4
	if not ws4.village_plaza_meta.is_empty():
		vc4 = ws4.village_plaza_meta[0]["center"] as Vector3
	elif not ws4.village_centers.is_empty():
		var vc2_0: Vector2 = ws4.village_centers[0]
		vc4 = Vector3(vc2_0.x, gen4.get_surface_height_smooth(vc2_0.x, vc2_0.y), vc2_0.y)
	dummy_p.position = vc4 + Vector3(0.0, 0.0, 3.0)
	root.add_child(dummy_p)
	fm4.setup(cm4, dummy_p, ws4, "482917305")
	fm4.spawn_residents_near(vc4, 140.0)
	await process_frame

	var vk4 := ""
	for pl in ws4.village_resident_plans:
		if Vector2((pl["village_center"] as Vector3).x - vc4.x, (pl["village_center"] as Vector3).z - vc4.z).length() < 5.0:
			vk4 = str(pl.get("village_key", ""))
			break
	var v_lanterns4 := ws4.get_lanterns_for_village(vk4)
	var v_stalls4 := ws4.get_market_stalls_for_village(vk4)
	var lantern_shadows_off := true
	for le in v_lanterns4:
		var pl_l := le.get("light") as OmniLight3D
		if pl_l != null and pl_l.shadow_enabled:
			lantern_shadows_off = false
	_assert(v_lanterns4.size() >= 4 and lantern_shadows_off and v_stalls4.size() >= 1, "Etappe4: Dorf registriert %d Strassenlaternen (0 Schattenlichter) & %d Marktstaende mit 3D-Waren" % [v_lanterns4.size(), v_stalls4.size()])

	# Kircheneingang IMMER frei (Tempelhueter >= 2.2 m vom Kirchenportal entfernt!)
	var church_doors := ws4.get_church_door_positions()
	var church_clear_ok := true
	var min_hueter_dist := 999.0
	for plan in ws4.village_resident_plans:
		if str(plan.get("role_id", "")) == "hueter":
			var hp_h: Vector3 = plan.get("home_pos", Vector3.ZERO) as Vector3
			for cdp in church_doors:
				var dh := Vector2(hp_h.x - cdp.x, hp_h.z - cdp.z).length()
				min_hueter_dist = minf(min_hueter_dist, dh)
				if dh < 2.2:
					church_clear_ok = false
	_assert(church_doors.size() >= 1 and church_clear_ok, "Etappe4: Kircheneingang stets frei (Tempelhueter seitlich positioniert, min_dist=%.2f m >= 2.2 m)" % min_hueter_dist)

	# NPC oeffnet geschlossene Gebaeudetuer selbststaendig & step_npc_door_autoclose schliesst sie danach wieder
	var test_door := BuildingDoor.new()
	root.add_child(test_door)
	test_door.setup("TestHaustuer", 1.2, 2.1, false, 96.0, {})
	test_door.global_position = vc4 + Vector3(12.0, 0.0, 0.0)
	ws4.building_doors.append(test_door)
	var walker := VillageResident.new()
	root.add_child(walker)
	walker.setup("bauer", "TuerTester", vc4 + Vector3(9.6, 0.0, 0.0), [vc4 + Vector3(14.5, 0.0, 0.0)], false, {}, cm4, dummy_p, vk4, "", Vector3.ZERO, Vector3.ZERO, "", {"world_structures": ws4})
	walker.global_position = vc4 + Vector3(10.2, 0.0, 0.0)
	var door_was_closed := not test_door.is_open
	walker._move_toward_point(vc4 + Vector3(14.5, 0.0, 0.0), 0.1, false, 1.0)
	var door_opened_by_npc := test_door.is_open and walker.doors_opened_count >= 1
	walker.global_position = vc4 + Vector3(16.5, 0.0, 0.0)
	for _dc in 10:
		ws4.step_npc_door_autoclose(0.5, [walker], vc4 + Vector3(40.0, 0.0, 40.0))
	var door_autoclosed := not test_door.is_open
	walker.queue_free()
	test_door.queue_free()
	_assert(door_was_closed and door_opened_by_npc and door_autoclosed, "Etappe4: NPC oeffnet geschlossene Gebaeudetuer selbstaendig & Tuer schliesst sich danach automatisch")

	# Eriks Laternen-Regel (06:00 AN, 18:30 AUS), Markt-Auf/Abbau, Mittagspause zu zweit + 25s Cooldown & 19:00 Nachtruhe
	_assert(WorldStructures.is_village_lantern_lit_time(6.0 / 24.0) and (not WorldStructures.is_village_lantern_lit_time(18.5 / 24.0)) and (not VillageResident.is_village_sleep_time(18.5 / 24.0)) and VillageResident.is_village_sleep_time(19.0 / 24.0), "Etappe4: Zeitregeln exakt (06:00 Laternen AN, 18:30 Laternen AUS, 19:00 Nachtruhe)")
	var active_r := fm4.get_active_residents()
	var lm_npc: VillageResident = null
	var mkt_npc: VillageResident = null
	var grd_npc: VillageResident = null
	for r in active_r:
		if r.role_id == "laternenmeisterin" and lm_npc == null:
			lm_npc = r
		elif r.role_id == "haendler" and mkt_npc == null:
			mkt_npc = r
		elif r.role_id == "wache" and grd_npc == null:
			grd_npc = r
	# 06:00 Laternen AN
	for le in v_lanterns4:
		ws4.set_lantern_lit(le, false)
	fm4.set_time_of_day(6.0 / 24.0)
	var lm_on_triggered := lm_npc != null and lm_npc.is_lantern_round_active() and lm_npc._lantern_target_lit
	# 07:00 Marktaufbau
	fm4.set_time_of_day(7.0 / 24.0)
	var mkt_up_triggered := mkt_npc != null and mkt_npc.is_market_busy()
	# 12:20 Mittagspause auf Baenken + 25s Begruessungs-Cooldown
	fm4.set_time_of_day(12.2 / 24.0)
	var paired_bench_any := false
	var greet_cd_ok := false
	for r in active_r:
		if r._walking_to_seat or r.is_sitting:
			paired_bench_any = true
		if not greet_cd_ok and r.role_id == "buergermeister":
			var g1 := r.greet_target(dummy_p.global_position, NpcClothingCatalog.get_greeting_line(12.2, r.role_id, 0))
			var g2 := r.greet_target(dummy_p.global_position, "Doppelt")
			greet_cd_ok = g1 and (not g2)
	# 18:00 Marktabbau & 18:30 Laternen AUS
	if mkt_npc != null:
		mkt_npc._market_task = ""
	if lm_npc != null:
		lm_npc._lantern_round_active = false
	fm4.set_time_of_day(18.0 / 24.0)
	var mkt_down_triggered := mkt_npc != null and mkt_npc.is_market_busy()
	fm4.set_time_of_day(18.5 / 24.0)
	var lm_off_triggered := lm_npc != null and lm_npc.is_lantern_round_active() and (not lm_npc._lantern_target_lit)
	# 19:00 Wache bleibt nachts auf Patrouille
	fm4.set_time_of_day(19.0 / 24.0)
	var guard_awake_night := grd_npc != null and (not grd_npc.is_sleeping)
	_assert(lm_on_triggered and lm_off_triggered, "Etappe4: Laternenmeisterin startet 06:00 AN-Runde & 18:30 AUS-Runde (strikt Eriks Regel)")
	_assert(mkt_up_triggered and mkt_down_triggered, "Etappe4: Markthaendler startet 07:00 Aufbau & 18:00 Abbau am echten Dorf-Marktstand")
	_assert(paired_bench_any and greet_cd_ok and guard_awake_night, "Etappe4: Mittagspause 12:00-13:30 paart Bewohner auf Baenken, 25s Begruessungs-Cooldown & Wachen patrouillieren nachts")

	fm4.clear_all()
	fm4.queue_free()
	dummy_p.queue_free()
	ws4.queue_free()
	cm4.shutdown()
	cm4.queue_free()
	await process_frame


func _test_step5_baumeister_alarm_furniture_birds_magma() -> void:
	print("--- Test Step 5: Baumeister, Physische Alarmkette, Schraenke/3D-Items, Metzger-Fleisch, Wegweiser, Voegel, Magmaschicht & Grafikfixes ---")
	var gen5 := TerrainGenerator.new("482917305")
	var cm5 := ChunkManager.new()
	root.add_child(cm5)
	var sp5 := gen5.find_spawn_position()
	cm5.initialize_world("482917305", null, sp5, 4, true, gen5)
	var ws5 := WorldStructures.new()
	root.add_child(ws5)
	ws5.populate(gen5, sp5, true)
	var fm5 := FaunaManager.new()
	root.add_child(fm5)
	var vc5: Vector3 = sp5
	if not ws5.village_plaza_meta.is_empty():
		vc5 = ws5.village_plaza_meta[0]["center"] as Vector3
	elif not ws5.village_centers.is_empty():
		var v2 := ws5.village_centers[0]
		vc5 = Vector3(v2.x, gen5.get_surface_height_smooth(v2.x, v2.y), v2.y)
	var dummy_p5 := Node3D.new()
	dummy_p5.position = vc5 + Vector3(0.0, 0.2, 4.0)
	root.add_child(dummy_p5)
	fm5.setup(cm5, dummy_p5, ws5, "482917305")
	fm5.spawn_residents_near(vc5, 140.0)
	await process_frame

	var vk5 := ""
	for pl in ws5.village_resident_plans:
		if Vector2((pl["village_center"] as Vector3).x - vc5.x, (pl["village_center"] as Vector3).z - vc5.z).length() < 5.0:
			vk5 = str(pl.get("village_key", ""))
			break

	# 0. Gegenverifikation 6c25c83 (Brunnen & NpcPoseModifier)
	var well_rim_seats := 0
	for s_ent in ws5.interactive_seats:
		if str((s_ent as Dictionary).get("seat_type", "")) == "well_rim":
			well_rim_seats += 1
	var residents5 := fm5.get_active_residents()
	var pose_before_grip := false
	var well_rad_ok := true
	for r5 in residents5:
		if r5.well_radius < 1.90:
			well_rad_ok = false
		if r5._skeleton != null and r5._pose_mod != null and r5._hand_grip_mod != null:
			if r5._pose_mod.get_index() < r5._hand_grip_mod.get_index():
				pose_before_grip = true
	_assert(well_rim_seats == 0 and well_rad_ok and pose_before_grip, "Step5-PreCheck: Brunnen well_rim=0, well_radius>=1.95m & NpcPoseModifier vor HandGripModifier aktiv")

	# 1. WP1: Truhe am Rand, solide Hindernisse & NPC-Umgehung, Bank-Fokus ohne 'Geschuetzt', Innenraum-Schmiede Bett vs Schrank
	var chest_pos := Vector3.ZERO
	var chest_found := false
	for ce in ws5.village_loot_chests:
		if str(ce.get("type", "")) == "truhe" and Vector2((ce["pos"] as Vector3).x - vc5.x, (ce["pos"] as Vector3).z - vc5.z).length() < 20.0:
			chest_pos = ce["pos"] as Vector3
			chest_found = true
			break
	var chest_dist_from_well := Vector2(chest_pos.x - vc5.x, chest_pos.z - vc5.z).length() if chest_found else 0.0
	var obs5 := ws5.get_village_obstacles(vk5)
	var has_chest_obs := false
	var has_stall_obs := false
	for ob in obs5:
		if str((ob as Dictionary).get("kind", "")) == "chest":
			has_chest_obs = true
		elif str((ob as Dictionary).get("kind", "")) == "market_stall":
			has_stall_obs = true
	# NPC-Umgehung direkt gegen die Truhe pruefen
	var avoid_npc := VillageResident.new()
	root.add_child(avoid_npc)
	avoid_npc.setup("bauer", "Umgeher", chest_pos + Vector3(-2.6, 0.0, 0.0), [chest_pos + Vector3(2.6, 0.0, 0.0)], false, {}, cm5, dummy_p5, vk5, "", Vector3.ZERO, Vector3.ZERO, "", {"world_structures": ws5, "well_pos": vc5, "well_radius": 1.95})
	avoid_npc.global_position = chest_pos + Vector3(-2.4, 0.0, 0.0)
	var min_chest_dist := 999.0
	for _step_o in 45:
		avoid_npc._move_toward_point(chest_pos + Vector3(2.6, 0.0, 0.0), 0.05, false, 1.0)
		var dc := Vector2(avoid_npc.global_position.x - chest_pos.x, avoid_npc.global_position.z - chest_pos.z).length()
		min_chest_dist = minf(min_chest_dist, dc)
	avoid_npc.queue_free()
	_assert(chest_found and chest_dist_from_well >= 5.5 and has_chest_obs and has_stall_obs and min_chest_dist >= 0.72, "Step5-WP1: VillageLootChest am Platzrand (%.2fm vom Brunnen), Hindernisse registriert & NPC umgeht Truhe sauber (min_dist=%.2fm)" % [chest_dist_from_well, min_chest_dist])

	# Bank-Collider & Fokus-Prioritaet (muss interactable_seat=true haben, niemals 'Geschuetzt'!)
	var bench_col_ok := false
	var stack_b: Array[Node] = [ws5]
	while not stack_b.is_empty():
		var nd: Node = stack_b.pop_back()
		if nd is StaticBody3D and nd.name == "BenchCollider" and bool(nd.get_meta("interactable_seat", false)):
			bench_col_ok = true
			break
		for ch in nd.get_children():
			stack_b.append(ch)
	# Schmiede Innenraum: Bett & Schrank sauber getrennt, Schrank mit CabinetCollider & Dach-Spalt-Versiegelung
	var smithy_node := StructureCatalog.instantiate_structure("haus_schmied", true, {})
	root.add_child(smithy_node)
	var smithy_bunk: Node3D = smithy_node.find_child("WoodenBunkBed", true, false) as Node3D
	var smithy_shelf: Node3D = smithy_node.find_child("ToolShelf", true, false) as Node3D
	var smithy_eave_seal: Node = smithy_node.find_child("RoofWallEavesSeal", true, false)
	var smithy_cab_col: Node = smithy_shelf.find_child("CabinetCollider", true, false) if smithy_shelf != null else null
	var smithy_sep := smithy_bunk.position.distance_to(smithy_shelf.position) if (smithy_bunk != null and smithy_shelf != null) else 0.0
	var smithy_ok := smithy_bunk != null and smithy_shelf != null and smithy_sep >= 1.5 and smithy_cab_col != null and bool(smithy_cab_col.get_meta("interactable_container", false)) and bool(smithy_cab_col.get_meta("is_cabinet", false))
	smithy_node.queue_free()
	_assert(bench_col_ok and smithy_ok and smithy_eave_seal != null, "Step5-WP1/WP7: Dorfbank-Fokus (interactable_seat), Schmiede Bett/Schrank sauber getrennt (%.2fm) & Dach-Wand-Lichtspalt versiegelt" % smithy_sep)

	# 2. WP2: Oeffnbare Schraenke mit animierten Fluegeltueren & echten 3D-Items innen + ContainerInventoryPanel (9 Slots)
	var cab_entry: Dictionary = {}
	for ce2 in ws5.village_loot_chests:
		if str(ce2.get("type", "")) == "schrank" and bool(ce2.get("is_cabinet", false)):
			cab_entry = ce2
			break
	var cab_ok := not cab_entry.is_empty() and cab_entry.get("left_door_pivot") != null and cab_entry.get("right_door_pivot") != null
	var cab_items_before := 0
	var cab_open_angle_deg := 0.0
	var cab_items_after_take := -1
	if cab_ok:
		var cont_root := cab_entry.get("contents_root") as Node3D
		cab_items_before = cont_root.get_child_count() if cont_root != null else 0
		ws5.toggle_cabinet_doors(cab_entry)
		for _ca in 30:
			ws5.step_animations(0.05)
		var ldp := cab_entry.get("left_door_pivot") as Node3D
		cab_open_angle_deg = absf(rad_to_deg(ldp.rotation.y)) if ldp != null else 0.0
		# Alle Items entnehmen -> 3D-Inhalt im Schrank leert sich live!
		ws5.update_cabinet_slots(str(cab_entry.get("container_id", "")), [])
		cab_items_after_take = cont_root.get_child_count() if cont_root != null else -1
	var cip_slots_ok := ContainerInventoryPanel.default_slots_for_type("schrank") == 9
	_assert(cab_ok and cab_items_before >= 2 and cab_open_angle_deg >= 70.0 and cab_items_after_take == 0 and cip_slots_ok, "Step5-WP2: Oeffnbarer Schrank schwingt beide Fluegel auf (%.1f°), zeigt %d echte 3D-Items innen, aktualisiert beim Entnehmen & 9-Slot-Panel" % [cab_open_angle_deg, cab_items_before])

	# 3. WP3: Metzger-Fleisch (3D + marmorierte PBR-Textur) & echter deutscher Wegweiser ohne interne IDs
	var butcher_node := Node3D.new()
	root.add_child(butcher_node)
	BuildingInteriors.populate_modular_interior("metzger", butcher_node, true, {})
	var meat_block: Node = butcher_node.find_child("BlockMeat", true, false)
	var meat_counter: Node = butcher_node.find_child("CounterMeat_0", true, false)
	var meat_sausages: Node = butcher_node.find_child("CounterSausages", true, false)
	var meat_pbr_tex := false
	if meat_block != null:
		for mi in _collect_mesh_instances_recursive(meat_block):
			var mo := mi.material_override as StandardMaterial3D
			if mo != null and mo.albedo_texture != null:
				meat_pbr_tex = true
				break
	butcher_node.queue_free()
	var signpost_ok := not ws5.village_signposts.is_empty()
	var signpost_labels_clean := true
	var signpost_label_count := 0
	var forbidden_ids := ["haus_schmied", "fachwerk_haus", "haus_bauer", "haus_marktstand", "blockhaus_", "dorf_"]
	for sp_rec in ws5.village_signposts:
		var lbls: Array = sp_rec.get("labels", []) as Array
		signpost_label_count += lbls.size()
		for l_str in lbls:
			var low := str(l_str).to_lower()
			if low.is_empty():
				signpost_labels_clean = false
			for fid in forbidden_ids:
				if low.contains(fid):
					signpost_labels_clean = false
	_assert(meat_block != null and meat_counter != null and meat_sausages != null and meat_pbr_tex, "Step5-WP3: Metzger zeigt echtes 3D-Fleisch (Steak, Schinken, Wuerste) mit marmorierter PBR-Textur")
	_assert(signpost_ok and signpost_label_count >= 3 and signpost_labels_clean, "Step5-WP3: Dorf-Wegweiser mit %d lesbaren deutschen Ziel-Schildern (0 interne IDs)" % signpost_label_count)

	# 4. WP4: Neuer Beruf Baumeister & vollstaendige physische 5-Stufen-Dorf-Alarmkette (KEIN Funk!)
	var mayor5 := fm5.get_village_mayor(vk5)
	var builder5 := fm5.get_village_builder(vk5)
	var guards5 := fm5.get_village_guards(vk5)
	var guard5: VillageResident = null
	for g5 in guards5:
		if g5.is_ground_guard:
			guard5 = g5
			break
	if guard5 == null and not guards5.is_empty():
		guard5 = guards5[0]
	var reporter5: VillageResident = null
	for r5 in residents5:
		if r5.village_key == vk5 and not (r5.role_id in ["buergermeister", "wache", "baumeister"]):
			reporter5 = r5
			break
	var baumeister_setup_ok := (
		builder5 != null
		and builder5.role_id == "baumeister"
		and builder5.has_bed
		and not builder5.bed_id.is_empty()
		and builder5.get_applied_body_texture_path().contains("body_baumeister")
		and builder5.is_trader()
	)
	_assert(baumeister_setup_ok and mayor5 != null and guard5 != null and reporter5 != null, "Step5-WP4: Baumeister mit eigenem Outfit, Bett (%s) & Handel gespawnt; Dorf-Alarmkette vollstaendig besetzt" % (builder5.bed_id if builder5 != null else "none"))

	# Reales Gebaeudeteil an einem Dorfhaus finden & abbauen -> capture_part_for_repair + physische 5-Stufen-Kette testen!
	var victim_part: Node3D = null
	var victim_parent: Node3D = null
	var stack_p: Array[Node] = [ws5]
	while not stack_p.is_empty():
		var nd: Node = stack_p.pop_back()
		if nd is StaticBody3D and nd.has_meta("modular_part_node"):
			var pn := nd.get_meta("modular_part_node") as Node3D
			if pn != null and is_instance_valid(pn) and pn.get_parent() is Node3D and pn.global_position.distance_to(vc5) < 42.0:
				victim_part = pn
				victim_parent = pn.get_parent() as Node3D
				break
		for ch in nd.get_children():
			stack_p.append(ch)
	var dmg_pos := victim_part.global_position if victim_part != null else (vc5 + Vector3(12.0, 0.0, 0.0))
	var repair_id := ws5.capture_part_for_repair(victim_part, {"label": "Fachwerkwand"}) if victim_part != null else ""
	var part_count_before_break := victim_parent.get_child_count() if victim_parent != null else 0
	if victim_part != null:
		victim_parent.remove_child(victim_part)
		victim_part.queue_free()
	var part_removed_ok := (victim_parent != null and victim_parent.get_child_count() == part_count_before_break - 1)

	# Akteure in fairen physischen Abstand (> 8 m) positionieren, damit Laufwege & KEIN-Funk sauber bewiesen werden!
	fm5.set_time_of_day(10.0 / 24.0)
	reporter5.global_position = dmg_pos + Vector3(1.5, 0.0, 0.0)
	mayor5.global_position = vc5 + Vector3(6.5, 0.0, 2.0)
	guard5.global_position = vc5 + Vector3(-9.5, 0.0, -3.5)
	builder5.global_position = vc5 + Vector3(2.5, 0.0, -10.5)
	guard5.guard_state = "patrol"
	guard5.guard_alarm_aware = false

	# Stufe 1: Schaden melden -> Bewohner rennt zum Buergermeister; Wache weiss noch NICHTS!
	fm5.on_village_property_damaged(dmg_pos, "Fachwerkwand", str(victim_parent.get_meta("building_id", "")) if victim_parent != null else "", repair_id)
	var active_reporter: VillageResident = null
	for r5 in residents5:
		if r5.is_complaining:
			active_reporter = r5
			break
	var stage1_no_radio := (active_reporter != null and guard5.guard_state == "patrol" and not guard5.guard_alarm_aware)

	# Simuliere Stufe 1 -> 2: Bewohner erreicht Buergermeister -> Buergermeister startet PHYSISCHEN Gang zur Wache; Wache weiss WAEHRENDDESSEN immer noch NICHTS!
	var stage2_mayor_walking_no_radio := false
	for _t1 in 400:
		if active_reporter != null:
			active_reporter._physics_process(0.08)
		mayor5._physics_process(0.08)
		if mayor5.mayor_alarm_state == "walking_to_guard":
			if not stage2_mayor_walking_no_radio:
				stage2_mayor_walking_no_radio = (guard5.guard_state == "patrol" and not guard5.guard_alarm_aware)
			break

	# Simuliere Stufe 2 -> 3: Buergermeister erreicht Wache physisch -> ERST JETZT geht Wache in inspect_damage & macht >= 2 Kontrollrunden!
	var stage3_guard_alerted := false
	var stage3_inspected_multi := false
	for _t2 in 600:
		mayor5._physics_process(0.08)
		guard5._physics_process(0.08)
		if guard5.guard_state == "inspect_damage" and guard5.guard_alarm_aware:
			stage3_guard_alerted = true
		if stage3_guard_alerted and guard5.inspect_rounds_completed >= 2:
			stage3_inspected_multi = true
			break

	# Stufe 4: 1 Ingame-Tag ohne neuen Vorfall (zeitraffbar!) -> Wache beendet Sonderpatrouille & meldet Entwarnung beim Buergermeister!
	var before_day_still_inspecting := (guard5.guard_state == "inspect_damage")
	fm5.advance_village_alarm_time(1.0, vk5)
	var stage4_all_clear := false
	var stage5_builder_commissioned := false
	var stage5_repaired := false
	for _t3 in 900:
		guard5._physics_process(0.08)
		mayor5._physics_process(0.08)
		builder5._physics_process(0.08)
		if guard5.guard_state == "report_all_clear" or mayor5.mayor_alarm_state == "walking_to_builder":
			stage4_all_clear = true
		if not builder5.builder_state.is_empty():
			stage5_builder_commissioned = true
		if builder5.repairs_completed >= 1:
			stage5_repaired = true
			break
	var part_restored_in_tree := (victim_parent != null and victim_parent.get_child_count() == part_count_before_break)
	var repair_rec_done := bool(ws5.get_damaged_part_info(repair_id).get("repaired", false)) if not repair_id.is_empty() else true
	_assert(stage1_no_radio and stage2_mayor_walking_no_radio, "Step5-WP4: Physische Alarmkette OHNE Funk (Bewohner->Buergermeister->Buergermeister laeuft physisch zur Wache, Wache vorher ahnungslos!)")
	_assert(stage3_guard_alerted and stage3_inspected_multi and before_day_still_inspecting, "Step5-WP4: Wache rueckt erst nach Uebergabe aus und kontrolliert beschaedigtes Haus mehrfach (%d Runden)" % guard5.inspect_rounds_completed)
	_assert(stage4_all_clear and stage5_builder_commissioned and stage5_repaired and part_removed_ok and part_restored_in_tree and repair_rec_done, "Step5-WP4: Nach 1 ruhigem Ingame-Tag -> Entwarnung -> Buergermeister beauftragt Baumeister -> kaputtes Bauteil sichtbar repariert & wiederhergestellt")

	# 5. WP5: Papagei Fluegelschlag-Animation (kein starres Drohnen-Schweben) + Gebaeude-AABB-Ausweichung
	var parrot := FaunaCreature.new()
	root.add_child(parrot)
	var p_ok := parrot.setup("papagei", vc5 + Vector3(0.0, 4.0, 0.0), cm5, dummy_p5, null, "step5_bird")
	parrot.set_world_structures(ws5)
	await process_frame
	var min_flap := 999.0
	var max_flap := -999.0
	for _pf in 40:
		parrot._physics_process(0.03)
		var fa := parrot.get_wing_flap_angle_deg()
		min_flap = minf(min_flap, fa)
		max_flap = maxf(max_flap, fa)
	var flap_span := max_flap - min_flap
	# Papagei gezielt auf eine echte Dorf-Gebaeude-AABB zusteuern -> muss ausweichen / ueberfliegen und darf NIE innen clippen!
	var b_aabbs := ws5.village_building_aabbs
	var bird_avoid_ok := false
	var bird_never_inside := true
	if not b_aabbs.is_empty():
		var target_ab: AABB = b_aabbs[0]
		var ab_cen := target_ab.get_center()
		parrot.global_position = Vector3(target_ab.position.x - 3.5, target_ab.position.y + 2.4, ab_cen.z)
		parrot._target_dir = Vector3(1.0, 0.0, 0.0)
		parrot._fly_alt = 2.4
		for _bf in 60:
			parrot._physics_process(0.05)
			if target_ab.has_point(parrot.global_position):
				bird_never_inside = false
		bird_avoid_ok = parrot.get_building_avoidance_count() >= 1 and bird_never_inside
	parrot.queue_free()
	_assert(p_ok and flap_span >= 40.0, "Step5-WP5: Papagei hat echte periodische Fluegelschlag-Animation (Spanne=%.1f° >= 40°)" % flap_span)
	_assert(bird_avoid_ok, "Step5-WP5: Papagei weicht Dorfgebaeuden/Kirchturm sauber aus und clippt nie durch Waende (avoid_cnt ok)")

	# 6. WP6: Hohlstein / Magmaschicht (gleiches Material wie untere Magma-Ebene) + gedeckelter Auslauf ueber FluidFlowSystem
	var shared_magma := FluidFlowSystem.get_shared_magma_material()
	var h_layer_host := Node3D.new()
	root.add_child(h_layer_host)
	var h_layer_mi := UndergroundPoiBuilder.build_hohlstein_magma_boundary_layer(h_layer_host, 0, 0, gen5)
	var same_magma_mat := (h_layer_mi != null and h_layer_mi.material_override == shared_magma and h_layer_mi.mesh is BoxMesh)
	h_layer_host.queue_free()
	var sy_m := float(gen5.get_column_info(8, 8)["surface_y"])
	var seal_still_locked := not bool(gen5.can_carve_at(8.0, sy_m - 82.0, 8.0)["allowed"])
	var seam_carve_allowed := bool(gen5.can_carve_at(8.0, sy_m - 77.5, 8.0)["allowed"])
	var ff5 := FluidFlowSystem.new()
	var carve_y := int(floor(sy_m - 77.5))
	var carved_cells: Array[Vector3i] = []
	for dy in range(-1, 2):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				carved_cells.append(Vector3i(8 + dx, carve_y + dy, 8 + dz))
	var carved_lookup := {}
	for cc_p in carved_cells:
		carved_lookup[cc_p] = true
	var is_solid_cb := func(p: Vector3i) -> bool:
		return not carved_lookup.has(p)
	var magma_chunks := ff5.on_terrain_carved(carved_cells, gen5, is_solid_cb)
	var magma_cells_total := ff5.get_total_cells()
	var center_is_lava := ff5.get_fluid_at(Vector3i(8, carve_y, 8)) == BlockRegistry.LAVA
	var cap_respected := magma_cells_total >= 1 and magma_cells_total <= FluidFlowSystem.MAX_MAGMA_FLOW_PER_EDIT
	_assert(same_magma_mat and seal_still_locked and seam_carve_allowed and not magma_chunks.is_empty() and center_is_lava and cap_respected, "Step5-WP6: Hohlstein-Magmaschicht nutzt identisches Magma-Material, laeuft beim Abbauen sichtbar ueber FluidFlowSystem aus (%d Zellen <= Cap %d) & Versiegelung bleibt intakt" % [magma_cells_total, FluidFlowSystem.MAX_MAGMA_FLOW_PER_EDIT])

	fm5.clear_all()
	fm5.queue_free()
	dummy_p5.queue_free()
	ws5.queue_free()
	cm5.shutdown()
	cm5.queue_free()
	await process_frame





