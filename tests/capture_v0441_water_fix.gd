extends SceneTree

## Live-Beweis-Screenshots fuer den behobenen Wasser-Nachfluss-Bug (v0.44.1)
## Exakter Ort aus Eriks Drive-Foto: Seed 970462140, Chunk (-2, -7), Y 65, 07:55, Wiesen & Hochland.

const OUT_REPO := "res://docs/berichte/screenshots/v0441"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/08673f78-8227-4092-bb46-203c5455d9f9"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _aim(from_p: Vector3, target_p: Vector3) -> Vector2:
	var d := target_p - from_p
	var horiz := maxf(0.001, sqrt(d.x * d.x + d.z * d.z))
	return Vector2(atan2(-d.x, -d.z), clampf(atan2(d.y, horiz), -1.25, 1.25))


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[WATER-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": "v0441-water-proof",
		"name": "Welt 34",
		"seed": "970462140",
		"difficulty": "Sanft"
	}, "user://tmp_v0441_water", 3)

	for _w in 30:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	await _pump_frames(4)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var player: PlayerController = _ws.player

	cm.override_render_distance = 3
	cm.target_render_distance = 3
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	player.set_paused(false)
	_ws.day_night.paused = true
	_ws.day_night.set_time_state(7.92 / 24.0, 1) # 07:55 (Tag) wie auf Eriks Screenshot
	_ws.tide_cycle.paused = true
	_ws.tide_cycle.set_tide_phase(0.0) # Normal Y=64.0 (Wasserflaeche Y=64.20)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false
	if _ws.world_hud != null:
		_ws.world_hud.visible = true

	# Schaufel in rechte Hand (Slot 3 wie in Eriks Foto)
	_ws.inventory.set_left_hand("", 0)
	player.set_hotbar_slot(2)

	# Ziel-Chunk (-2, -7) und Nachbarn synchron laden
	var anchor := Vector3(-24.0, 65.8, -104.0)
	var cc := ChunkManager.world_to_chunk(anchor)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var c := Vector2i(cc.x + dx, cc.y + dz)
			if not cm.is_chunk_ready(c.x, c.y):
				cm.ensure_chunk_collision_sync(c)
	HollowMaterials.update_biome_maps(gen, anchor, true)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, anchor, true)

	# 4 realistische Schaufel-Grabungen entlang der Uferkante in Chunk (-2, -7)
	var dig_pts: Array[Vector3] = [
		Vector3(-25.5, 64.4, -102.0),
		Vector3(-23.5, 64.3, -102.0),
		Vector3(-21.5, 64.2, -102.0),
		Vector3(-24.0, 64.1, -103.5),
	]
	for dp in dig_pts:
		cm.sculpt_sphere(dp, 1.8, true)
	await _pump_frames(6)

	var surf_boxes := 0
	for ch in cm._fluid_root.get_children():
		if ch.get_node_or_null("DynamicWater") != null:
			surf_boxes += 1
	print("[WATER-PROOF] total_fluid_cells=%d surf_box_meshes=%d" % [cm.fluid_flow.get_total_cells(), surf_boxes])

	# 1) 3rd-Person-Blick vom Ufer auf die gegrabene Bucht (wie Eriks Foto: Chunk -2,-7, Y 65, 07:55, O|S)
	var p1_sy := float(gen.get_column_info(-28, -104).get("surface_y_f", 66.0))
	var p1 := Vector3(-28.0, p1_sy + 0.05, -104.2)
	var aim1 := _aim(p1 + Vector3(0.0, 1.5, 0.0), Vector3(-22.8, 63.7, -101.4))
	player.fly_mode = true
	player.global_position = p1
	player.velocity = Vector3.ZERO
	player._fly_velocity = Vector3.ZERO
	player._yaw = aim1.x
	player._pitch = aim1.y
	player._apply_look_rotation()
	player.set_third_person(true)
	cm.update_player_position(p1)
	_ws._update_distant_ocean(true)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(12)
	await _save_shot("v0441_01_ufer_nach_graben_3rd_person.png")

	# 2) Nahaufnahme 1st-Person direkt auf die gegrabene Uferlinie & weiche Wasserflaeche
	var p2 := Vector3(-27.2, 66.8, -104.5)
	var aim2 := _aim(p2, Vector3(-22.5, 63.8, -101.6))
	player.global_position = p2
	player._yaw = aim2.x
	player._pitch = aim2.y
	player._apply_look_rotation()
	player.set_third_person(false)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(10)
	await _save_shot("v0441_02_ufer_nahaufnahme_wasserlinie.png")

	# 3) Gleiche gegrabene Uferbucht bei Ebbe (phase=0.72 -> Wasser zieht sich glatt zurueck!)
	_ws.tide_cycle.set_tide_phase(0.72)
	cm.set_water_level_offset(_ws.tide_cycle.get_tide_offset())
	_ws._update_distant_ocean(true)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(10)
	await _save_shot("v0441_03_ufer_ebbe_niedrigwasser.png")

	cm.shutdown()
	quit(0)
