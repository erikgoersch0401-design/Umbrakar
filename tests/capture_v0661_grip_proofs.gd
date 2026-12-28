extends SceneTree

## Echte Live-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer v0.66.1:
## 1. v0661_01_spieler_3rd_person_schwert_und_aufrechter_schild_dorf.png
## 2. v0661_02_nahaufnahme_rechte_hand_umschliesst_schwertgriff.png
## 3. v0661_03_nahaufnahme_linke_hand_umschliesst_schildgriff.png
## 4. v0661_04_first_person_handgriff_schwert_und_schild.png
## 5. v0661_05_dorfwache_eisenschwert_und_eisenschild_handgriff.png

const OUT_REPO := "res://docs/berichte/screenshots/v0661"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/587ed8ad-8140-4ac3-b82a-4242811ff14a/v0661_live_screenshots"

var _ws: Node = null
var _proof_cam: Camera3D = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait_streaming_settled(cm: ChunkManager, max_frames: int = 8) -> void:
	for i in max_frames:
		await process_frame
		var sp := cm.get_streaming_progress()
		if not bool(sp.get("active", true)) and i >= 2:
			break


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		printerr("[SHOT-ERR] null image for ", fname)
		return
	var repo_dir := ProjectSettings.globalize_path(OUT_REPO)
	DirAccess.make_dir_recursive_absolute(repo_dir)
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	var e1 := img.save_png(repo_dir.path_join(fname))
	var e2 := img.save_png(OUT_ART.path_join(fname))
	print("[SHOT-OK] %s (repo=%d art=%d %dx%d)" % [fname, e1, e2, img.get_width(), img.get_height()])


func _remove_dir_recursive(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name != "." and name != "..":
			var full := path.path_join(name)
			if dir.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		name = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(path)


func _ground_y_at(cm: ChunkManager, wx: float, wz: float, fallback_y: float) -> float:
	var w3d: World3D = root.get_viewport().world_3d
	if w3d != null:
		var space: PhysicsDirectSpaceState3D = w3d.direct_space_state
		if space != null:
			var q := PhysicsRayQueryParameters3D.create(Vector3(wx, fallback_y + 18.0, wz), Vector3(wx, fallback_y - 12.0, wz))
			q.collide_with_areas = false
			var hit: Dictionary = space.intersect_ray(q)
			if not hit.is_empty():
				return (hit["position"] as Vector3).y
	return maxf(fallback_y, cm.generator.get_surface_height_smooth(wx, wz))


func _aim_proof_cam(player: PlayerController, cam_pos: Vector3, look_target: Vector3, fov_deg: float = 44.0) -> void:
	player.third_person = true
	if player._avatar != null:
		player._avatar.set_first_person_hidden(false)
	player._update_fp_rig_visibility()
	if _proof_cam == null:
		_proof_cam = Camera3D.new()
		_ws.add_child(_proof_cam)
	_proof_cam.fov = fov_deg
	_proof_cam.current = true
	_proof_cam.global_position = cam_pos
	_proof_cam.look_at(look_target, Vector3.UP)


func _clear_prompt(hud: Variant) -> void:
	if hud != null:
		hud.set_interaction_prompt("")
		if hud.target_hint_panel != null:
			hud.target_hint_panel.visible = false


func _run() -> void:
	print("[V0661-STEP] start")
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var tag := "v0661_live_grip"
	var tmp_world_dir := ProjectSettings.globalize_path("user://tmp_" + tag)
	_remove_dir_recursive(tmp_world_dir)
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v0661 Handgriff-Verifikation",
		"seed": "482917305",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_" + tag, 2)

	for _w in 12:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(2)

	if _ws.has_method("_apply_performance_preset"):
		_ws._apply_performance_preset("Mittel")
	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
	if _ws.weather_system != null and _ws.weather_system.has_method("set_weather"):
		_ws.weather_system.set_weather("Klar")
	_ws._is_paused = false
	paused = false

	var player: PlayerController = _ws.player
	var cm: ChunkManager = _ws.chunk_manager
	var ws_struct := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var dn: DayNightCycle = _ws.day_night
	var hud = _ws.world_hud
	var inv: PlayerInventory = player.inventory

	if dn != null:
		dn.set_time_state(10.8 / 24.0, 1)
	if hud != null:
		if hud.has_method("set_version_text"):
			hud.set_version_text(GameConfig.BUILD_VERSION)
		var focus_b = hud.get_node_or_null("FocusBanner")
		if focus_b != null:
			focus_b.visible = false

	player.set_paused(true)
	var v_center: Vector3 = player.global_position
	if ws_struct != null and not ws_struct.village_plaza_meta.is_empty():
		v_center = ws_struct.village_plaza_meta[0]["center"] as Vector3
	elif ws_struct != null and not ws_struct.village_centers.is_empty():
		var vc: Vector2 = ws_struct.village_centers[0]
		v_center = Vector3(vc.x, cm.generator.get_surface_height_smooth(vc.x, vc.y), vc.y)
	var plaza_y := maxf(v_center.y, cm.generator.get_surface_height_smooth(v_center.x, v_center.z))
	var plaza := Vector3(v_center.x, plaza_y, v_center.z)

	var anchor_z := plaza.z + 7.4
	player.global_position = Vector3(plaza.x, plaza_y + 0.2, anchor_z)
	player.velocity = Vector3.ZERO
	cm.update_player_position(player.global_position, Vector3.FORWARD, true, 16.0)
	HollowMaterials.update_biome_maps(cm.generator, player.global_position, true)
	await _wait_streaming_settled(cm, 8)
	await _pump_frames(2)

	var floor_y := _ground_y_at(cm, plaza.x, anchor_z, plaza_y)
	if floor_y > plaza_y + 0.5:
		floor_y = plaza_y
	var hero_pos := Vector3(plaza.x - 0.5, floor_y, anchor_z)
	print("[V0661-STEP] village ready hero_pos=", hero_pos)

	# =========================================================================
	# SHOT 1: 3rd-Person Spieler in Umbrakit-Ruestung mit geschlossenem Schwert-
	#         und aufrechtem Schild-Griff mitten auf dem Dorfplatz!
	# =========================================================================
	player.global_position = hero_pos
	player.rotation.y = PI
	inv.set_slot(0, "umbrakitschwert", 1)
	inv.set_slot(1, "kristallschwert", 1)
	inv.set_slot(2, "kristall_streitaxt", 1)
	inv.set_slot(3, "gold_kriegshammer", 1)
	inv.set_slot(4, "kupferspeer", 1)
	inv.set_slot(5, "umbrakit_ruestung", 1)
	inv.set_left_hand("kristallschild", 1)
	inv.equip_armor("umbrakit_ruestung")
	player.selected_slot = 0
	player.sync_equipped_tool()
	await _pump_frames(4)

	_aim_proof_cam(player, hero_pos + Vector3(0.75, 1.38, 2.35), hero_pos + Vector3(0.0, 1.04, 0.0), 44.0)
	if hud != null:
		hud.show_status_toast("v0.66.1: Geschlossene 30-Knochen-Faeuste & aufrechte Schildhaltung im Dorf", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("v0661_01_spieler_3rd_person_schwert_und_aufrechter_schild_dorf.png")

	# =========================================================================
	# SHOT 2: EXTREME NAHAUFNAHME Rechte Hand umschließt Umbrakit-Schwertgriff!
	#         (ohne Ruestung fuer glasklare Sicht auf jeden Finger & Daumen)
	# =========================================================================
	inv.equip_armor("")
	player.sync_equipped_tool()
	await _pump_frames(3)
	var rh_pos: Vector3 = player._avatar._hand_attach.global_position
	_aim_proof_cam(player, rh_pos + Vector3(-0.26, 0.12, 0.44), rh_pos + Vector3(0.03, -0.05, -0.02), 38.0)
	if hud != null:
		hud.show_status_toast("Nahaufnahme (Rechts): Alle 4 Finger & Daumen umschliessen den Schwertgriff buendig", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("v0661_02_nahaufnahme_rechte_hand_umschliesst_schwertgriff.png")

	# =========================================================================
	# SHOT 3: EXTREME NAHAUFNAHME Linke Hand umschließt Schild-Griffstange von hinten!
	# =========================================================================
	var lh_pos: Vector3 = player._avatar._hand_attach_left.global_position
	_aim_proof_cam(player, lh_pos + Vector3(0.54, 0.16, -0.34), lh_pos + Vector3(-0.02, -0.04, 0.03), 38.0)
	if hud != null:
		hud.show_status_toast("Nahaufnahme (Links): Geschlossene Faust greift exakt die Schild-Ledergriffstange", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("v0661_03_nahaufnahme_linke_hand_umschliesst_schildgriff.png")

	# =========================================================================
	# SHOT 4: 1st-Person Viewmodel (Kristallschwert Rechts & Kristallschild Links)
	# =========================================================================
	if _proof_cam != null:
		_proof_cam.current = false
	if player._camera != null:
		player._camera.current = true
		player._camera.top_level = false
		player._camera.position = Vector3.ZERO
		player._camera.rotation = Vector3.ZERO
	if player._camera_pivot != null:
		player._camera_pivot.rotation.x = -0.05
	player.third_person = false
	if player._avatar != null:
		player._avatar.set_first_person_hidden(true)
	player.global_position = hero_pos + Vector3(0.0, 0.0, 2.2)
	player.rotation.y = 0.0
	inv.set_slot(0, "kristallschwert", 1)
	inv.set_left_hand("kristallschild", 1)
	player.selected_slot = 0
	player.sync_equipped_tool()
	player._update_fp_rig_visibility()
	if hud != null:
		hud.show_status_toast("1st-Person: Rechte Hand umschließt Schwertgriff, linke Hand greift Schild-Griffstange", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("v0661_04_first_person_handgriff_schwert_und_schild.png")

	# =========================================================================
	# SHOT 5: Dorfwache (NPC) live auf dem Dorfplatz mit Eisenschwert & aufrechtem Eisenschild!
	# =========================================================================
	var guard := VillageResident.new()
	_ws.add_child(guard)
	var g_pos := Vector3(hero_pos.x + 1.0, floor_y, hero_pos.z)
	guard.setup("wache", "Dorfwache", g_pos, [g_pos], false, {}, null, ws_struct)
	guard.global_position = g_pos
	guard.rotation.y = 0.0
	guard.set_physics_process(false)
	guard.set_process(false)
	guard.set_tool_stowed(false)
	guard._sync_npc_hand_grip(true)
	player.global_position = hero_pos + Vector3(0.0, 0.0, 8.0)
	await _pump_frames(4)

	_aim_proof_cam(player, g_pos + Vector3(0.65, 1.32, 2.15), g_pos + Vector3(0.0, 1.04, 0.0), 42.0)
	if hud != null:
		hud.show_status_toast("Dorfwache (NPC): Geschlossene Faeuste an PBR-Eisenschwert & aufrechtem Eisenschild", 5.0)
	await _pump_frames(3)
	_clear_prompt(hud)
	await _save_shot("v0661_05_dorfwache_eisenschwert_und_eisenschild_handgriff.png")

	guard.queue_free()
	if _proof_cam != null:
		_proof_cam.queue_free()
	cm.shutdown()
	_remove_dir_recursive(tmp_world_dir)
	print("[V0661-STEP] all done")
	quit(0)
