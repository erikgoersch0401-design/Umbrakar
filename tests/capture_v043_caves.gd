extends SceneTree

## Erzeugt 5 Live-Screenshots fuer v0.43.0 (6-Ebenen-Hoehlensystem, lokalisierte Hoehlenteiche,
## aktiver Tiefenfels-Bunker, Kristalltiefe-Regen, Hollow Lava-Graben & haengender Feuer-Wald).

const ART_DIR := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/08673f78-8227-4092-bb46-203c5455d9f9"
const OUT_DIR := "res://docs/berichte/screenshots/v043"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _teleport_and_settle(pos: Vector3, yaw: float, pitch: float, frames: int = 18) -> void:
	var cm: ChunkManager = _ws.chunk_manager
	var player: PlayerController = _ws.player
	var cc := ChunkManager.world_to_chunk(pos)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := Vector2i(cc.x + dx, cc.y + dz)
			cm._remesh_loaded_chunk(c, true) if cm.is_chunk_ready(c.x, c.y) else cm.ensure_chunk_collision_sync(c)
	player.fly_mode = true
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player._fly_velocity = Vector3.ZERO
	player._yaw = yaw
	player._pitch = pitch
	player._apply_look_rotation()
	player.set_third_person(false)
	player.headlamp_enabled = true
	if player._headlamp != null:
		player._headlamp.visible = true
		player._headlamp.light_energy = 1.25
		player._headlamp.spot_range = 34.0
	cm.update_player_position(pos)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(frames)
	# ensure surrounding cave chunks finished async updates
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c2 := Vector2i(cc.x + dx, cc.y + dz)
			if cm._chunks.has(c2) and not bool(cm._chunks[c2].get("has_underground", false)):
				cm._remesh_loaded_chunk(c2, true)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(3)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_DIR.path_join(fname))
	var art_abs := ART_DIR.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[SHOT] %s -> repo=%d art=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": "v043-live-capture",
		"name": "Umbrakar v0.43.0 Live",
		"seed": "482917305",
		"difficulty": "Normal"
	}, "user://tmp_v043_cap", 3)
	var structs: WorldStructures = null
	for _w in 80:
		await process_frame
		structs = _ws.get_node_or_null("WorldStructures") as WorldStructures
		if structs != null:
			break
	if structs == null:
		push_error("[CAPTURE] WorldStructures konnte nach load_world() nicht gefunden werden!")
		if _ws.chunk_manager != null:
			_ws.chunk_manager.shutdown()
		quit(1)
		return
	await _pump_frames(4)
	_ws.chunk_manager.override_render_distance = 3
	_ws.chunk_manager.target_render_distance = 3
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	_ws.player.set_paused(false)
	_ws.day_night.paused = true
	_ws.day_night.set_time_state(0.50, 1)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false
	var player: PlayerController = _ws.player
	var gen: TerrainGenerator = _ws.chunk_manager.generator

	# Dezentes Fill-Light ueber dem Spieler, damit Fels-/Eis-/Basalt-Strukturen in llvmpipe klar ablesbar sind ohne Ueberstrahlung
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.92, 0.95, 1.0)
	fill.light_energy = 0.55
	fill.omni_range = 32.0
	fill.position = Vector3(0.0, 2.2, 0.0)
	player.add_child(fill)

	var shots_env := OS.get_environment("V043_SHOTS").strip_edges()
	var want_shot := func(id: String) -> bool:
		if shots_env.is_empty():
			return true
		return shots_env.split(",").has(id)

	# 1) Fels-Hoehlenteich (lokalisiertes Wasserbecken in echter Fels-Ebene, kein globales Meer)
	if want_shot.call("1"):
		var pf := gen.find_cave_water_pool(0.0, 0.0, "fels")
		var pf_c := Vector3(gen.get_hollow_entrance_pos().x - 28.0, float(pf["pool_y"]), gen.get_hollow_entrance_pos().z - 8.0)
		var p1_pos := Vector3(pf_c.x + 5.8, float(pf["pool_y"]) + 1.4, pf_c.z + 2.0)
		var d1 := Vector3(pf_c.x - 2.5, float(pf["pool_y"]) - 0.1, pf_c.z - 1.2) - p1_pos
		await _teleport_and_settle(p1_pos, atan2(-d1.x, -d1.z), -0.22, 6)
		await _save_shot("v043_01_fels_teich_schacht.png")

	# 2) Tiefenfels aktiver geschuetzter Bunker (Alarm ausloesen + Tresortuer & offene Sicherheitsnische rechts)
	if want_shot.call("2"):
		var v_pos: Vector3 = structs.get_vault_door_pos()
		structs.try_interact_underground_bunker(v_pos) # Alarm sichtbar rot blinken lassen!
		var p2_pos := Vector3(v_pos.x - 1.3, v_pos.y - 1.15, v_pos.z + 3.65)
		var d2 := (v_pos + Vector3(1.1, 0.2, 0.0)) - p2_pos
		await _teleport_and_settle(p2_pos, atan2(-d2.x, -d2.z), 0.02, 6)
		await _pump_frames(4)
		await _save_shot("v043_02_tiefenfels_bunker_aktiv.png")

	# 3) Kristalltiefe mit Eisflaeche, Kristallcluster, sichtbarem Kristalltropfen-Regen & organischer HUD-Warnung
	if want_shot.call("3"):
		var kr := gen.find_crystal_depths_chamber(0.0, 0.0, false)
		var dc: Vector3 = kr["drip_center"]
		var kfl := float(kr["floor_y"])
		player.set_health_direct(PlayerController.MAX_HP)
		var p3_pos := Vector3(dc.x - 3.3, kfl + 0.35, dc.z + 2.8)
		var d3 := Vector3(dc.x + 1.0, kfl + 1.8, dc.z - 0.8) - p3_pos
		await _teleport_and_settle(p3_pos, atan2(-d3.x, -d3.z), -0.02, 8)
		player.set_health_direct(PlayerController.MAX_HP)
		player._update_underground_hazards(0.05)
		_ws._update_underwater_mood()
		await _pump_frames(12) # Partikel fallen sichtbar herab
		player.set_health_direct(PlayerController.MAX_HP)
		_ws.world_hud.update_health(PlayerController.MAX_HP, PlayerController.MAX_HP)
		await _save_shot("v043_03_kristalltiefe_regen.png")

	# 4) Hollow Lava-Graben mit Basalt-Steg, Vorgorth-Rippen & organischer Hitzewarnung
	if want_shot.call("4"):
		var hl := gen.find_hollow_poi("lava_graben")
		var lc: Vector3 = hl["center"]
		var lfl := float(hl["floor_y"])
		var p4_pos := Vector3(lc.x - 5.4, lfl + 0.65, lc.z + 5.2)
		var d4 := Vector3(lc.x + 1.5, lfl + 0.2, lc.z - 0.6) - p4_pos
		await _teleport_and_settle(p4_pos, atan2(-d4.x, -d4.z), -0.18, 6)
		player._update_underground_hazards(0.05)
		_ws._update_underwater_mood()
		await _pump_frames(6)
		await _save_shot("v043_04_hollow_lavagraben.png")

	# 5) Hollow haengender Feuer-Wald (Wurzeln an Decke, mehrteilige gluehende Kronen ueber grauem Ascheboden)
	if want_shot.call("5"):
		var hw := gen.find_hollow_poi("hollow_feuer_wald")
		var wc: Vector3 = hw["center"]
		var wfl := float(hw["floor_y"])
		var p5_pos := Vector3(wc.x - 10.5, wfl + 0.6, wc.z + 11.0)
		var d5 := Vector3(wc.x + 1.0, wfl + 7.2, wc.z - 2.0) - p5_pos
		await _teleport_and_settle(p5_pos, atan2(-d5.x, -d5.z), 0.14, 6)
		player._update_underground_hazards(0.05)
		_ws._update_underwater_mood()
		await _pump_frames(4)
		await _save_shot("v043_05_hollow_feuerwald.png")

	_ws.chunk_manager.shutdown()
	quit(0)
