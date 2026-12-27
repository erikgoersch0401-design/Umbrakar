extends SceneTree

## Live-Screenshots fuer v0.54.4 (Oberbunker breiter, breitere Zwischenetagen,
## kein Tuer-/Boden-Flattern, tuergesteuertes Innenlicht, Treppe einzeln abbaubar & Felsen aussen):
## 1) v0544_01_oberbunker_front_tuer_boden_ohne_flattern.png
## 2) v0544_02_oberbunker_geschlossen_innenlicht_aus.png
## 3) v0544_03_oberbunker_offen_innenlicht_an_breite_podeste.png
## 4) v0544_04_oberbunker_zwischenetage_nah_kein_fels_innen.png
## 5) v0544_05_oberbunker_treppe_einzelabbau_und_aussenfelsen.png

const OUT_REPO := "res://docs/berichte/screenshots/v0544"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/08673f78-8227-4092-bb46-203c5455d9f9"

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
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[V0544-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws_c: WorldStructures, cm: ChunkManager, gen: TerrainGenerator) -> void:
	if _ws != null and _ws.player != null:
		_ws.player.global_position = Vector3(pos.x, pos.y + 40.0, pos.z)
		_ws.player.velocity = Vector3.ZERO
	cm.update_player_position(pos, target - pos)
	if ws_c != null:
		ws_c.update_visibility(pos, maxf(800.0, _ws._get_structure_visibility_radius_m()))
	HollowMaterials.update_biome_maps(gen, pos, true)
	cam.global_position = pos
	cam.look_at(target, Vector3.UP)
	cam.current = true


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
			var cp := abs_path.path_join(entry)
			if dir.current_is_dir():
				_remove_dir_recursive(cp)
			else:
				DirAccess.remove_absolute(cp)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(abs_path)


func _pick_starter_bunker_seed() -> String:
	for i in 120:
		var sd := "v0523_prob_%d" % i
		if TerrainGenerator.should_spawn_starter_surface_bunker(sd):
			return sd
	return "v0523_prob_0"


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	var tag := "v0544_bunker"
	var use_seed := _pick_starter_bunker_seed()
	print("[V0544] Using starter-bunker seed: %s" % use_seed)

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v0544 Live-Check",
		"seed": use_seed,
		"difficulty": "Sanft",
		"temperature_zone": "gemaessigt"
	}, "user://tmp_" + tag, 4)

	for _w in 40:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(4)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var ws_c := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var player_c: PlayerController = _ws.player

	cm.override_render_distance = 6
	cm.target_render_distance = 6
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	paused = false
	player_c.set_paused(true)
	player_c.visible = false
	_ws.day_night.paused = true
	_ws.tide_cycle.paused = true
	_ws.tide_cycle.set_tide_phase(0.0)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false
	if _ws.world_hud != null:
		_ws.world_hud.visible = true

	var cam := Camera3D.new()
	cam.fov = 66.0
	cam.near = 0.08
	cam.far = 1400.0
	root.add_child(cam)

	var be := ws_c.get_node_or_null("Surface_Bunkertuer") as Node3D
	if be == null:
		printerr("[V0544] Surface_Bunkertuer fehlt!")
	else:
		var bp := be.global_position
		_load_chunks_around(cm, bp, 4)
		if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
			_ws._distant_terrain.setup(gen, bp, true)

		var b_door := be.get_node_or_null("SurfaceBunkerDoor") as BuildingDoor
		var sw := be.get_node_or_null("BunkerStairwell") as Node3D

		# 1) Frontansicht TAG (14:30) — breiter Bunker, geschlossene Tuer, Boden/Schwelle/Vorplatz/Auffahrt ohne Flattern
		_ws.day_night.set_time_state(14.5 / 24.0, 1)
		ws_c.update_day_night_lights(14.5 / 24.0)
		if b_door != null:
			b_door.set_open_immediate(false)
		var cam1_pos := bp + Vector3(1.15, 1.55, 8.8)
		cam1_pos.y = maxf(cam1_pos.y, gen.get_surface_height_smooth(cam1_pos.x, cam1_pos.z) + 1.25)
		_set_cam(cam, cam1_pos, bp + Vector3(0.0, 1.15, 3.30), ws_c, cm, gen)
		await _pump_frames(6)
		if _ws.world_hud != null:
			_ws.world_hud.set_interaction_prompt("Oberbunker (8,70 m breit) · Boden/Schwelle/Tür sauber ohne Flattern")
		await _save_shot("v0544_01_oberbunker_front_tuer_boden_ohne_flattern.png")

		# 2) Innenansicht mit GESCHLOSSENER Bunkertuer -> Innenlicht AUS!
		if b_door != null:
			b_door.set_open_immediate(false)
		var cam_in_pos := bp + Vector3(0.15, 1.95, 2.75)
		var cam_in_tgt := bp + Vector3(-0.35, -1.65, -2.15)
		_set_cam(cam, cam_in_pos, cam_in_tgt, ws_c, cm, gen)
		await _pump_frames(6)
		if _ws.world_hud != null:
			_ws.world_hud.set_interaction_prompt("Bunkertür geschlossen · Innenlicht AUS")
		print("[V0544-S2] lamps_closed=%s" % str(ws_c.get_surface_bunker_interior_lamp_states()))
		await _save_shot("v0544_02_oberbunker_geschlossen_innenlicht_aus.png")

		# 3) Gleiche Innenansicht mit GEOEFFNETER Bunkertuer -> Innenlicht AN, breite Podeste & kein Fels!
		if b_door != null:
			b_door.set_open_immediate(true)
		_set_cam(cam, cam_in_pos, cam_in_tgt, ws_c, cm, gen)
		await _pump_frames(6)
		if _ws.world_hud != null:
			_ws.world_hud.set_interaction_prompt("Bunkertür geöffnet · Innenlicht AN · Breite Treppen & Podeste")
		print("[V0544-S3] lamps_open=%s" % str(ws_c.get_surface_bunker_interior_lamp_states()))
		await _save_shot("v0544_03_oberbunker_offen_innenlicht_an_breite_podeste.png")

		# 4) Mittlere breite Zwischenetage (StairLanding_0) — Nahaufnahme, null Felsen in Waenden/Ecken!
		var land0 := sw.get_node_or_null("StairLanding_0") as MeshInstance3D if sw != null else null
		var l0_y := (land0.global_position.y + 0.12) if land0 != null else (bp.y - 3.2)
		var cam4_pos := Vector3(bp.x - 2.95, l0_y + 1.85, bp.z - 2.35)
		var cam4_tgt := Vector3(bp.x + 1.65, l0_y + 0.45, bp.z - 0.15)
		_set_cam(cam, cam4_pos, cam4_tgt, ws_c, cm, gen)
		await _pump_frames(6)
		if _ws.world_hud != null:
			_ws.world_hud.set_interaction_prompt("Zwischenetage (6,78 × 1,70 m) · Felsen strikt außerhalb")
		await _save_shot("v0544_04_oberbunker_zwischenetage_nah_kein_fels_innen.png")

		# 5) StairFlight_0 einzeln abgebaut -> Podest, Mittelwand, Waende & Lauf 1 bleiben stehen!
		var f0 := sw.get_node_or_null("StairFlight_0") as Node3D if sw != null else null
		if f0 != null:
			var dmg := ModularBuildingSystem.damage_module_part(f0, 99)
			print("[V0544-S5] stair_break=%s" % str(dmg))
		_set_cam(cam, cam_in_pos, cam_in_tgt, ws_c, cm, gen)
		await _pump_frames(6)
		if _ws.world_hud != null:
			_ws.world_hud.set_interaction_prompt("Treppenlauf 0 einzeln abgebaut · Podest, Wände & Lauf 1 intakt")
		await _save_shot("v0544_05_oberbunker_treppe_einzelabbau_und_aussenfelsen.png")

	cm.shutdown()
	_ws.queue_free()
	cam.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag))
	print("[V0544] ALL DONE")
	quit(0)
