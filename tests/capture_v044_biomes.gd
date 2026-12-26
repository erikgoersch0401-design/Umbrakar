extends SceneTree

## Multi-Winkel Live-Screenshot-Erfassung fuer alle 16 neuen 1K-PBR-Biom-Boeden (v0.44.0).
## Pro Biom 3 Winkel: 01_nah (Bodenstruktur), 02_weit (Landschaft), 03_uebersicht (Kachelung).
## Optional: V044_BATCH=1 (Biome 1..8) oder V044_BATCH=2 (Biome 9..16).

const OUT_DIR := "res://docs/berichte/screenshots/v044/biome"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _ensure_ring_loaded(pos: Vector3, want_ug: bool = false, radius: int = 2) -> void:
	var cm: ChunkManager = _ws.chunk_manager
	var cc := ChunkManager.world_to_chunk(pos)
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var c := Vector2i(cc.x + dx, cc.y + dz)
			if not cm.is_chunk_ready(c.x, c.y):
				cm.ensure_chunk_collision_sync(c)
			elif want_ug and cm._chunks.has(c) and not bool(cm._chunks[c].get("has_underground", false)):
				cm._remesh_loaded_chunk(c, true)
			elif not want_ug and abs(dx) <= 1 and abs(dz) <= 1 and not cm._chunks.has(c):
				cm._remesh_loaded_chunk(c, false)


func _set_camera(pos: Vector3, yaw: float, pitch: float, is_ug: bool, settle_frames: int = 8) -> void:
	var cm: ChunkManager = _ws.chunk_manager
	var player: PlayerController = _ws.player
	var gen: TerrainGenerator = cm.generator
	HollowMaterials.update_biome_maps(gen, pos, true)
	player.fly_mode = true
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player._fly_velocity = Vector3.ZERO
	player._yaw = yaw
	player._pitch = pitch
	player._apply_look_rotation()
	player.set_third_person(false)
	player.headlamp_enabled = is_ug
	if player._headlamp != null:
		player._headlamp.visible = is_ug
		player._headlamp.light_energy = 1.35 if is_ug else 0.0
		player._headlamp.spot_range = 34.0
	cm.update_player_position(pos)
	_ws._update_distant_ocean(true)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(settle_frames)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(2)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_DIR.path_join(fname))
	var err := img.save_png(repo_abs)
	print("[BIOME-SHOT] %s -> err=%d size=%dx%d" % [fname, err, img.get_width(), img.get_height()])


func _find_scenic_spot(gen: TerrainGenerator, bid: int, min_sy: int, max_sy: int, want_coast: bool = false) -> Vector3:
	if bid == TerrainGenerator.BIOME_GIGANT:
		var gm := gen.gigant_mountain.find_nearest(Vector2i.ZERO, 2)
		if not gm.is_empty():
			var gx := float(gm.get("center_wx", 0.0))
			var gz := float(gm.get("center_wz", 0.0))
			var best := Vector3(gx, 140.0, gz)
			var best_sy := -1
			for rad_v in [0.0, 24.0, 48.0, 72.0, 100.0]:
				var rad := float(rad_v)
				var cnt := 1 if rad < 1.0 else 12
				for k in cnt:
					var ang := float(k) * (TAU / float(cnt))
					var px := int(round(gx + cos(ang) * rad))
					var pz := int(round(gz + sin(ang) * rad))
					var info := gen.get_column_info(px, pz)
					var sy := int(info["surface_y"])
					if sy >= 122 and sy > best_sy:
						best_sy = sy
						best = Vector3(float(px) + 0.5, float(sy), float(pz) + 0.5)
			if best_sy >= 122:
				return best
			var raw_sy := int(gen.get_column_info(int(round(gx)), int(round(gz)))["surface_y"])
			return Vector3(gx, float(maxi(raw_sy, 122)), gz)

	var base := gen.find_nearest_biome(0.0, 0.0, bid, 14000)
	var bpos: Vector3 = base.get("pos", Vector3.ZERO)
	if not bool(base.get("found", false)):
		return Vector3(0.0, float(gen.get_column_info(0, 0)["surface_y"]), 0.0)
	var best_p := Vector3(bpos.x, float(gen.get_column_info(int(round(bpos.x)), int(round(bpos.z)))["surface_y"]), bpos.z)
	var best_score := -1e9
	for rad_v in [0.0, 32.0, 64.0, 110.0, 180.0, 260.0, 380.0, 520.0]:
		var rad := float(rad_v)
		var cnt := 1 if rad < 1.0 else 16
		for k in cnt:
			var ang := float(k) * (TAU / float(cnt)) + 0.23
			var px := int(round(bpos.x + cos(ang) * rad))
			var pz := int(round(bpos.z + sin(ang) * rad))
			var info := gen.get_column_info(px, pz)
			if int(info["biome"]) != bid:
				continue
			var too_close_struct := false
			for cz in StructureCatalog.clear_zones:
				if Vector2(float(px) - cz.x, float(pz) - cz.y).length() < cz.z + 32.0:
					too_close_struct = true
					break
			if too_close_struct:
				continue
			var sy := int(info["surface_y"])
			var mc := gen.get_macro_cell_info(float(px), float(pz))
			var bt := float(mc.get("border_t", 0.0))
			if sy >= min_sy and sy <= max_sy:
				var score := bt * 10.0
				if want_coast:
					# Naeher am Meeresspiegel aber trocken (65..68)
					score += 4.0 - absf(float(sy) - 66.5)
				else:
					# Sanfter Hang im Biom-Inneren
					var s_px := absf(float(gen.get_column_info(px + 2, pz)["surface_y"]) - float(sy))
					var s_pz := absf(float(gen.get_column_info(px, pz + 2)["surface_y"]) - float(sy))
					score -= (s_px + s_pz) * 0.45
				if score > best_score:
					best_score = score
					best_p = Vector3(float(px) + 0.5, float(sy), float(pz) + 0.5)
		if best_score > 6.5 and not want_coast:
			return best_p
	return best_p


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": "v044-biomes-cap",
		"name": "Umbrakar v0.44.0 Biome",
		"seed": "482917305",
		"difficulty": "Normal"
	}, "user://tmp_v044_biomes", 3)
	for _w in 20:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	await _pump_frames(4)
	_ws.chunk_manager.override_render_distance = 3
	_ws.chunk_manager.target_render_distance = 3
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	_ws.player.set_paused(false)
	_ws.day_night.paused = true
	_ws.day_night.set_time_state(0.42, 1) # 10:05 klares Morgenlicht
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false

	# Unversperrte 1st-Person-Sicht (leere rechte & linke Hand!)
	_ws.inventory.set_left_hand("", 0)
	_ws.inventory.set_slot(7, "", 0)
	_ws.player.set_spawn_state(_ws.player.global_position, 0.0, -0.2, 7)

	var gen: TerrainGenerator = _ws.chunk_manager.generator
	var player: PlayerController = _ws.player

	# Dezentes Fill-Light nur fuer Feuerhoehle (16)
	var cave_fill := OmniLight3D.new()
	cave_fill.light_color = Color(1.0, 0.80, 0.62)
	cave_fill.light_energy = 0.75
	cave_fill.omni_range = 36.0
	cave_fill.position = Vector3(0.0, 2.2, 0.0)
	cave_fill.visible = false
	player.add_child(cave_fill)

	var specs := [
		{"idx": "01", "key": "fichtenwald", "bid": TerrainGenerator.BIOME_FOREST, "min": 66, "max": 95, "coast": false},
		{"idx": "02", "key": "buchenwald", "bid": TerrainGenerator.BIOME_BEECH_FOREST, "min": 66, "max": 95, "coast": false},
		{"idx": "03", "key": "zwergenwald", "bid": TerrainGenerator.BIOME_DWARF_FOREST, "min": 66, "max": 95, "coast": false},
		{"idx": "04", "key": "bergwiese", "bid": TerrainGenerator.BIOME_ALPINE_MEADOW, "min": 66, "max": 95, "coast": false},
		{"idx": "05", "key": "frosttundra", "bid": TerrainGenerator.BIOME_FROST_TUNDRA, "min": 66, "max": 90, "coast": false},
		{"idx": "06", "key": "schnee_sauber", "bid": TerrainGenerator.BIOME_GIGANT, "min": 122, "max": 210, "coast": false},
		{"idx": "07", "key": "gebirge_fels", "bid": TerrainGenerator.BIOME_MOUNTAIN, "min": 76, "max": 95, "coast": false},
		{"idx": "08", "key": "naturstrand_kiesel", "bid": TerrainGenerator.BIOME_SHORE, "min": 65, "max": 69, "coast": true},
		{"idx": "09", "key": "steppe_savanne", "bid": TerrainGenerator.BIOME_STEPPE, "min": 66, "max": 95, "coast": false},
		{"idx": "10", "key": "sandgebirge", "bid": TerrainGenerator.BIOME_SAND_MOUNTAIN, "min": 68, "max": 98, "coast": false},
		{"idx": "11", "key": "glimmerstrand", "bid": TerrainGenerator.BIOME_CRYSTAL_SHORE, "min": 65, "max": 69, "coast": true},
		{"idx": "12", "key": "glimmer_hain", "bid": TerrainGenerator.BIOME_GLIMMER, "min": 66, "max": 98, "coast": false},
		{"idx": "13", "key": "futuro_sektor", "bid": TerrainGenerator.BIOME_FUTURO, "min": 66, "max": 98, "coast": false},
		{"idx": "14", "key": "aschensaum", "bid": TerrainGenerator.BIOME_ASH_BORDER, "min": 66, "max": 95, "coast": false},
		{"idx": "15", "key": "ascheforst", "bid": TerrainGenerator.BIOME_ASH_FOREST, "min": 66, "max": 98, "coast": false},
		{"idx": "16", "key": "feuerhoehle_basalt", "bid": TerrainGenerator.BIOME_FIRE_CAVE, "min": 10, "max": 24, "coast": false},
	]

	var only_env := OS.get_environment("V044_ONLY").strip_edges()
	var only_set: Dictionary = {}
	if not only_env.is_empty():
		for tok in only_env.split(",", false):
			only_set[tok.strip_edges()] = true

	var batch_env := OS.get_environment("V044_BATCH").strip_edges()
	var start_i := 0
	var end_i := specs.size()
	if batch_env == "1":
		start_i = 0; end_i = 8
	elif batch_env == "2":
		start_i = 8; end_i = 16

	for i in range(start_i, end_i):
		var sp: Dictionary = specs[i]
		var idx: String = sp["idx"]
		if not only_set.is_empty() and not only_set.has(idx):
			continue
		var key: String = sp["key"]
		var bid: int = int(sp["bid"])
		if bid == TerrainGenerator.BIOME_FIRE_CAVE:
			cave_fill.visible = true
			var fc := gen.find_fire_cave_chamber(0.0, 0.0, 900)
			var fpos: Vector3 = fc["pos"]
			var ffl := fpos.y - 1.8
			_ensure_ring_loaded(fpos, true, 2)
			# 3 Innenwinkel in der Feuerhoehlen-Kammer
			await _set_camera(Vector3(fpos.x - 4.5, ffl + 1.6, fpos.z + 5.0), -0.62, -0.34, true, 10)
			await _save_shot("%s_%s_01_nah.png" % [idx, key])
			await _set_camera(Vector3(fpos.x + 8.5, ffl + 2.4, fpos.z + 7.5), 0.78, -0.06, true, 6)
			await _save_shot("%s_%s_02_weit.png" % [idx, key])
			await _set_camera(Vector3(fpos.x - 9.0, ffl + 7.2, fpos.z - 6.0), -2.35, -0.45, true, 6)
			await _save_shot("%s_%s_03_uebersicht.png" % [idx, key])
			cave_fill.visible = false
			continue

		cave_fill.visible = false
		var spot := _find_scenic_spot(gen, bid, int(sp["min"]), int(sp["max"]), bool(sp["coast"]))
		var sy := spot.y
		if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
			_ws._distant_terrain.setup(gen, Vector3(spot.x, sy, spot.z), true)
		_ensure_ring_loaded(Vector3(spot.x, sy, spot.z), false, 2)
		# 01_nah: Bodenfokus auf die 1K-PBR-Textur
		await _set_camera(Vector3(spot.x, sy + 1.8, spot.z), 0.0, -0.42, false, 10)
		await _save_shot("%s_%s_01_nah.png" % [idx, key])
		# 02_weit: Landschafts-Horizont (+70°)
		await _set_camera(Vector3(spot.x, sy + 2.4, spot.z), 1.22, -0.10, false, 6)
		await _save_shot("%s_%s_02_weit.png" % [idx, key])
		# 03_uebersicht: Erhoehte Vogelperspektive (-55°) auf nahtlose Kachelung
		await _set_camera(Vector3(spot.x, sy + 15.0, spot.z), -0.96, -0.58, false, 6)
		await _save_shot("%s_%s_03_uebersicht.png" % [idx, key])

	_ws.chunk_manager.shutdown()
	quit(0)
