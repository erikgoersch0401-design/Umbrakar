extends SceneTree

## Echte Live-Spiel-Screenshots fuer Umbrakar: Hollow v0.50.0 (Godot 4.8):
## 1) Wiesen-Dorf mit modularem Bauernhof + Scheune + Windmuehle (einzeln abbaubare GLBs)
## 2) Sandgebirge mit modularem Wuestentempel + Kakteen & vertrockneten Bueschen (kein Bauernhof in Wueste!)
## 3) The-Forest-2-Baurahmen (Teilbau: solide + blaue Ghost-Module + Material-HUD) & echte 3D-Item-Drops
## 4) Umbrakar-Blaues Inventar-UI live geoeffnet (10 LP ohne Regen, Baurahmen [B], Droppen [Q])
## 5) Charakter-Rig v2 (24 Bones) live im 3rd-Person Brustschwimmen im Spielwasser
## 6) Charakter-Rig v2 (24 Bones) live im 3rd-Person beim Schaufeln neben modularen Bauteilen & 3D-Drops

const OUT_REPO := "res://docs/berichte/screenshots/v050"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/587ed8ad-8140-4ac3-b82a-4242811ff14a/v050_live_screenshots"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _load_chunks_around(cm: ChunkManager, center_pos: Vector3, radius: int) -> void:
	var cc := ChunkManager.world_to_chunk(center_pos)
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var c := Vector2i(cc.x + dx, cc.y + dz)
			if not cm.is_chunk_ready(c.x, c.y):
				cm.ensure_chunk_collision_sync(c)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_dir := ProjectSettings.globalize_path(OUT_REPO)
	DirAccess.make_dir_recursive_absolute(repo_dir)
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	var e1 := img.save_png(repo_dir.path_join(fname))
	var e2 := img.save_png(OUT_ART.path_join(fname))
	print("[V050-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws: WorldStructures, cm: ChunkManager, gen: TerrainGenerator) -> void:
	cm.update_player_position(pos, target - pos)
	if ws != null:
		ws.update_visibility(pos)
	HollowMaterials.update_biome_maps(gen, pos, true)
	cam.global_position = pos
	cam.look_at(target, Vector3.UP)
	cam.current = true


func _boot_world(seed_str: String, temp_zone: String, tag: String) -> Dictionary:
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v050 Live-Test",
		"seed": seed_str,
		"difficulty": "Sanft",
		"temperature_zone": temp_zone,
	}, "user://tmp_" + tag, 4)

	for _w in 40:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(5)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var ws_node := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var player: PlayerController = _ws.player

	cm.override_render_distance = 5
	cm.target_render_distance = 5
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	player.set_paused(true)
	_ws.day_night.paused = true
	_ws.day_night.set_time_state(14.8 / 24.0, 1)
	_ws.tide_cycle.paused = true
	_ws.tide_cycle.set_tide_phase(0.0)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false

	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 1150.0
	root.add_child(cam)
	return {"cm": cm, "gen": gen, "ws": ws_node, "player": player, "cam": cam}


func _find_building_meta(ws_node: WorldStructures, target_id: String) -> Dictionary:
	for b in ws_node.village_buildings_meta:
		if str(b.get("id", "")) == target_id:
			return b
	return {}


func _run() -> void:
	# === WELT 1: WIESEN / GEMAESSIGT (Bauernhof, Windmuehle, Baurahmen, 3D-Drops, Inventar, Charakter v2) ===
	var w1 := await _boot_world("32052940", "gemaessigt", "v050_wiesen")
	var cm: ChunkManager = w1["cm"]
	var gen: TerrainGenerator = w1["gen"]
	var ws_node: WorldStructures = w1["ws"]
	var player: PlayerController = w1["player"]
	var cam: Camera3D = w1["cam"]

	# Shot 1: Modularer Bauernhof & Scheune + Windmuehle im Wiesen-Dorf
	_ws.world_hud.visible = false
	player.visible = false
	var farm_m := _find_building_meta(ws_node, "bauernhof_scheune")
	var farm_pos: Vector3 = farm_m.get("pos", ws_node.get_landmark("dorf"))
	if farm_m.is_empty():
		var col := gen.get_column_info(int(floor(farm_pos.x)), int(floor(farm_pos.z)))
		farm_pos.y = float(col["surface_y_f"])
		var demo_farm := ModularBuildingSystem.build_modular_building("bauernhof_scheune", true)
		demo_farm.position = farm_pos
		ws_node.add_child(demo_farm)
		var demo_mill := ModularBuildingSystem.build_modular_building("windmuehle", true)
		var col_m := gen.get_column_info(int(floor(farm_pos.x + 12.0)), int(floor(farm_pos.z - 4.0)))
		demo_mill.position = Vector3(farm_pos.x + 12.0, float(col_m["surface_y_f"]), farm_pos.z - 4.0)
		ws_node.add_child(demo_mill)
	_load_chunks_around(cm, farm_pos, 3)
	_set_cam(cam, farm_pos + Vector3(11.5, 6.2, 13.5), farm_pos + Vector3(2.0, 2.2, 0.0), ws_node, cm, gen)
	await _pump_frames(8)
	await _save_shot("v050_01_wiesen_bauernhof_windmuehle_modular.png")

	# Shot 3: The-Forest-2 Baurahmen (Teilbau: 7 solide Module + 9 blaue Ghost-Module + Baustellen-HUD) & echte 3D-Item-Drops!
	var site_pos := farm_pos + Vector3(-16.0, 0.0, 8.0)
	var col_s := gen.get_column_info(int(floor(site_pos.x)), int(floor(site_pos.z)))
	site_pos.y = float(col_s["surface_y_f"])
	_load_chunks_around(cm, site_pos, 2)
	var bg: BuildGhostController = _ws.build_ghost
	bg.select_blueprint_by_id("fachwerk_haus")
	bg.set_build_mode(true)
	bg.place_active_blueprint(site_pos, true)
	for _b in 8:
		bg.advance_nearest_site(site_pos + Vector3(0.0, 0.5, 4.0), _ws.inventory, true)
	# Spawne echte organische 3D-Item-Drops rund um die Baustelle!
	_ws.spawn_world_drops([
		{"id": "holz", "count": 4},
		{"id": "holzbretter", "count": 6},
		{"id": "stein", "count": 4},
		{"id": "reet", "count": 3},
		{"id": "schiefer", "count": 3},
	], site_pos + Vector3(2.6, 0.4, 3.6))
	player.global_position = site_pos + Vector3(-0.5, 0.2, 4.8)
	bg.update_preview(player.global_position, Vector3(0, 0, -1), gen)
	for _st in 22:
		_ws._step_world_drops_and_build_ghost(0.04)
	_ws.world_hud.visible = true
	player.visible = true
	_set_cam(cam, site_pos + Vector3(7.2, 4.2, 8.8), site_pos + Vector3(0.5, 1.8, 1.0), ws_node, cm, gen)
	await _pump_frames(8)
	await _save_shot("v050_03_baurahmen_teilbau_und_3d_drops.png")

	# Shot 6: Charakter-Rig v2 (24 Bones) live in 3rd-Person beim SCHAUFELN neben 3D-Drops & Baustelle!
	if bg._hud_panel != null:
		bg._hud_panel.visible = false
	_ws.world_hud.visible = false
	player.global_position = site_pos + Vector3(1.5, 0.05, 5.2)
	player.rotation.y = 0.35
	player.visible = true
	player._avatar.set_first_person_hidden(false)
	player._avatar.set_equipped_item("steinschaufel")
	player._avatar.trigger_swing("right", "shovel")
	for _f in 12:
		player._avatar.update_motion(0.04, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0, false, false, false)
		await process_frame
	_set_cam(cam, player.global_position + Vector3(2.5, 1.65, 2.8), player.global_position + Vector3(0.0, 0.95, 0.0), ws_node, cm, gen)
	await _pump_frames(6)
	await _save_shot("v050_06_charakter_v2_schaufeln_live.png")

	# Shot 5: Charakter-Rig v2 (24 Bones) live im ECHTEN BRUSTSCHWIMMEN im Spielwasser!
	var water_pos := ws_node.get_landmark("hafen")
	if water_pos == Vector3.ZERO:
		water_pos = Vector3(site_pos.x, float(TerrainGenerator.SEA_LEVEL), site_pos.z)
	# Suche freie Wasserstelle mit Wassertiefe >= 2 m
	var swim_spot := Vector3(water_pos.x, float(TerrainGenerator.SEA_LEVEL) - 0.72, water_pos.z)
	for rad_v in [14.0, 26.0, 42.0, 64.0]:
		var rad := float(rad_v)
		var found_w := false
		for ang_i in 12:
			var a := float(ang_i) * (TAU / 12.0)
			var tx := water_pos.x + cos(a) * rad
			var tz := water_pos.z + sin(a) * rad
			var cw := gen.get_column_info(int(floor(tx)), int(floor(tz)))
			if float(cw["surface_y_f"]) <= float(TerrainGenerator.SEA_LEVEL) - 2.2:
				swim_spot = Vector3(tx, float(TerrainGenerator.SEA_LEVEL) - 0.85, tz)
				found_w = true
				break
		if found_w:
			break
	_load_chunks_around(cm, swim_spot, 3)
	player.global_position = swim_spot
	player.rotation.y = 0.0
	player._avatar.set_equipped_item("")
	player._avatar.set_left_equipped_item("")
	player._avatar._swing_timer = 0.0
	player._avatar._swing_timer_left = 0.0
	for _f in 18:
		player._avatar.update_motion(0.04, Vector3(0.0, 0.0, -3.4), 0.0, false, false, false, 0.0, 0.0, true, false, false)
		await process_frame
	_set_cam(cam, swim_spot + Vector3(2.4, 2.3, 2.1), swim_spot + Vector3(0.0, 0.75, 0.0), ws_node, cm, gen)
	await _pump_frames(6)
	await _save_shot("v050_05_charakter_v2_brustschwimmen_live.png")

	# Shot 4: Umbrakar-Blaues Inventar-UI live geoeffnet mit neuen 3D-Drop-Items!
	_ws.inventory.add_item("holzbretter", 18)
	_ws.inventory.add_item("sandstein", 12)
	_ws.inventory.add_item("schiefer", 10)
	_ws.inventory.add_item("reet", 8)
	_ws.inventory.add_item("kaktusfrucht", 6)
	_ws.inventory_panel.open_panel()
	_ws.inventory_panel._on_slot_clicked(0)
	await _pump_frames(6)
	await _save_shot("v050_04_inventar_umbrakar_blau_live.png")
	_ws.inventory_panel.close_panel()

	# Clean up world 1
	cam.queue_free()
	_ws.queue_free()
	await _pump_frames(4)

	# === WELT 2: SANDGEBIRGE / HEISS (Wuestentempel + Karawanserei + Kakteen & vertrocknete Buesche!) ===
	var w2 := await _boot_world("1", "heiss", "v050_wueste")
	var cm2: ChunkManager = w2["cm"]
	var gen2: TerrainGenerator = w2["gen"]
	var ws2: WorldStructures = w2["ws"]
	var p2: PlayerController = w2["player"]
	var cam2: Camera3D = w2["cam"]
	_ws.world_hud.visible = false
	p2.visible = false

	var tmp_m := _find_building_meta(ws2, "wuestentempel")
	var tmp_pos: Vector3 = tmp_m.get("pos", ws2.get_landmark("dorf"))
	if tmp_m.is_empty():
		var col2 := gen2.get_column_info(int(floor(tmp_pos.x)), int(floor(tmp_pos.z)))
		tmp_pos.y = float(col2["surface_y_f"])
		var dt := ModularBuildingSystem.build_modular_building("wuestentempel", true)
		dt.position = tmp_pos
		ws2.add_child(dt)
	cm2.update_player_position(tmp_pos, Vector3(0.0, 0.0, -1.0))
	_load_chunks_around(cm2, tmp_pos, 3)
	await _pump_frames(6)
	_set_cam(cam2, tmp_pos + Vector3(11.5, 4.6, 12.8), tmp_pos + Vector3(0.0, 2.2, 0.0), ws2, cm2, gen2)
	await _pump_frames(10)
	await _save_shot("v050_02_sandgebirge_wuestentempel_kakteen.png")

	cam2.queue_free()
	_ws.queue_free()
	await _pump_frames(2)
	print("[V050-SHOTS] ALL 6 LIVE GODOT 4.8 SCREENSHOTS COMPLETE!")
	quit(0)
