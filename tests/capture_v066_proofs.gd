extends SceneTree

## Echte Live-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer v0.66.0:
## 1. v066_01_alle_7_ruestungen_im_dorf.png
## 2. v066_02_spieler_3rd_person_umbrakit_ruestung_schwert_schild.png
## 3. v066_03_spieler_3rd_person_kristall_und_leder_ruestung.png
## 4. v066_04_first_person_kristallschwert_und_schild.png
## 5. v066_05_inventar_ruestung_anlegen_und_waffen_icons.png

const OUT_REPO := "res://docs/berichte/screenshots/v066"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/587ed8ad-8140-4ac3-b82a-4242811ff14a/v066_live_screenshots"

var _ws: Node = null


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


var _proof_cam: Camera3D = null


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


func _aim_proof_cam(player: PlayerController, cam_pos: Vector3, look_target: Vector3) -> void:
	player.third_person = true
	if player._avatar != null:
		player._avatar.set_first_person_hidden(false)
	player._update_fp_rig_visibility()
	if _proof_cam == null:
		_proof_cam = Camera3D.new()
		_proof_cam.fov = 52.0
		_ws.add_child(_proof_cam)
	_proof_cam.current = true
	_proof_cam.global_position = cam_pos
	_proof_cam.look_at(look_target, Vector3.UP)


func _run() -> void:
	print("[V066-STEP] start")
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var tag := "v066_live_eq"
	var tmp_world_dir := ProjectSettings.globalize_path("user://tmp_" + tag)
	_remove_dir_recursive(tmp_world_dir)
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v066 Ruestungen & Erz-Waffen",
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
	print("[V066-STEP] world loaded")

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
	var inv_panel = _ws.inventory_panel if "inventory_panel" in _ws else _ws.get_node_or_null("InventoryPanel")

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

	player.global_position = plaza + Vector3(0.0, 0.2, 6.2)
	player.velocity = Vector3.ZERO
	cm.update_player_position(player.global_position, Vector3.FORWARD, true, 16.0)
	HollowMaterials.update_biome_maps(cm.generator, player.global_position, true)
	await _wait_streaming_settled(cm, 8)
	await _pump_frames(2)

	# Exakte offene Dorfplatz-Pflasterhoehe (suedlich vom Brunnen, frei von Marktstanddach & Bank)
	var anchor_z := plaza.z + 7.4
	var floor_y := _ground_y_at(cm, plaza.x, anchor_z, plaza_y)
	# Falls ein Raycast lokal etwas Hoeheres traf, deckeln wir auf Pflasterhoehe (plaza_y + 0.15)
	if floor_y > plaza_y + 0.5:
		floor_y = plaza_y
	var anchor := Vector3(plaza.x, floor_y, anchor_z)
	print("[V066-STEP] village plaza=", plaza, " anchor=", anchor)

	# =========================================================================
	# SHOT 1: Alle 7 genehmigten 3D-Ruestungs-Sets (Leder + 6 Erze, OHNE Kohle)
	#         live auf dem freien Dorfplatz aufgereiht vor Kirche & Brunnen!
	# =========================================================================
	var showcase_root := Node3D.new()
	showcase_root.name = "V066ArmorShowcase"
	_ws.add_child(showcase_root)

	var armor_sets := ["leder", "kupfer", "eisen", "silber", "gold", "kristall", "umbrakit"]
	for i in armor_sets.size():
		var aset := str(armor_sets[i])
		var x_off := (float(i) - 3.0) * 0.88
		var ax := anchor.x + x_off
		var ps := ResourceLoader.load("res://assets/models/armor/%s/ruestung_%s_komplett.glb" % [aset, aset]) as PackedScene
		if ps != null:
			var inst := ps.instantiate() as Node3D
			if inst != null:
				inst.position = Vector3(ax, floor_y, anchor.z)
				inst.rotation_degrees.y = 0.0
				showcase_root.add_child(inst)

	# Spieler sauber geparkt ausserhalb des Bildes fuer die reine 7er-Reihe, aber Hotbar voll bestueckt
	player.global_position = Vector3(anchor.x, floor_y, anchor.z + 7.5)
	player.rotation.y = PI
	inv.set_slot(0, "umbrakitschwert", 1)
	inv.set_slot(1, "kristallschwert", 1)
	inv.set_slot(2, "gold_kriegshammer", 1)
	inv.set_slot(3, "silber_streitaxt", 1)
	inv.set_slot(4, "kupferspeer", 1)
	inv.set_slot(5, "umbrakit_ruestung", 1)
	inv.set_slot(6, "kristall_ruestung", 1)
	inv.set_slot(7, "leder_ruestung", 1)
	inv.set_left_hand("umbrakitschild", 1)
	inv.equip_armor("umbrakit_ruestung")
	player.selected_slot = 0
	player.sync_equipped_tool()

	_aim_proof_cam(player, anchor + Vector3(0.0, 1.75, 5.8), anchor + Vector3(0.0, 1.05, 0.0))
	if hud != null:
		hud.show_status_toast("v0.66.0: Alle 7 3D-Ruestungs-Sets (Leder, Kupfer, Eisen, Silber, Gold, Kristall, Umbrakit)", 5.0)
		hud.set_interaction_prompt("")
		if hud.target_hint_panel != null:
			hud.target_hint_panel.visible = false
	await _pump_frames(3)
	if hud != null:
		hud.set_interaction_prompt("")
		if hud.target_hint_panel != null:
			hud.target_hint_panel.visible = false
	await _save_shot("v066_01_alle_7_ruestungen_im_dorf.png")

	# =========================================================================
	# SHOT 2: Spieler in 3rd-Person mit angelegter Umbrakit-Ruestung + Schwert + Schild!
	# =========================================================================
	showcase_root.visible = false
	var hero_pos := Vector3(anchor.x - 0.6, floor_y, anchor.z + 0.4)
	player.global_position = hero_pos
	player.rotation.y = PI
	inv.equip_armor("umbrakit_ruestung")
	inv.set_slot(0, "umbrakitschwert", 1)
	inv.set_left_hand("umbrakitschild", 1)
	player.selected_slot = 0
	player.sync_equipped_tool()

	_aim_proof_cam(player, hero_pos + Vector3(0.65, 1.38, 2.55), hero_pos + Vector3(0.0, 1.02, 0.0))
	if hud != null:
		hud.show_status_toast("3rd-Person: Umbrakit-Ruestung (-55 %) + Umbrakit-Schwert & Umbrakit-Schild", 5.0)
	await _pump_frames(3)
	if hud != null:
		hud.set_interaction_prompt("")
		if hud.target_hint_panel != null:
			hud.target_hint_panel.visible = false
	await _save_shot("v066_02_spieler_3rd_person_umbrakit_ruestung_schwert_schild.png")

	# =========================================================================
	# SHOT 3: Spieler in 3rd-Person mit Kristallruestung + Kristall-Streitaxt + Kristallschild
	#         (neben Lederruestung als direkter Vergleich!)
	# =========================================================================
	inv.set_slot(0, "kristall_streitaxt", 1)
	inv.set_left_hand("kristallschild", 1)
	inv.equip_armor("kristall_ruestung")
	player.selected_slot = 0
	player.sync_equipped_tool()

	var leder_demo := Node3D.new()
	_ws.add_child(leder_demo)
	var ps_leder := ResourceLoader.load("res://assets/models/armor/leder/ruestung_leder_komplett.glb") as PackedScene
	if ps_leder != null:
		var li := ps_leder.instantiate() as Node3D
		if li != null:
			li.position = Vector3(hero_pos.x + 1.15, floor_y, hero_pos.z)
			li.rotation_degrees.y = -18.0
			leder_demo.add_child(li)

	_aim_proof_cam(player, hero_pos + Vector3(0.55, 1.38, 2.75), hero_pos + Vector3(0.52, 1.00, 0.0))
	if hud != null:
		hud.show_status_toast("Kristallruestung (-50 %) + Kristall-Streitaxt & Schild neben Lederruestung (-10 %)", 5.0)
	await _pump_frames(3)
	if hud != null:
		hud.set_interaction_prompt("")
		if hud.target_hint_panel != null:
			hud.target_hint_panel.visible = false
	await _save_shot("v066_03_spieler_3rd_person_kristall_und_leder_ruestung.png")
	leder_demo.queue_free()

	# =========================================================================
	# SHOT 4: 1st-Person mit Kristallschwert (Rechts) & Kristallschild (Links)
	# =========================================================================
	if _proof_cam != null:
		_proof_cam.current = false
	if player._camera != null:
		player._camera.current = true
		player._camera.top_level = false
		player._camera.position = Vector3.ZERO
		player._camera.rotation = Vector3.ZERO
	if player._camera_pivot != null:
		player._camera_pivot.rotation.x = -0.06
	player.third_person = false
	if player._avatar != null:
		player._avatar.set_first_person_hidden(true)
	player.global_position = hero_pos + Vector3(0.0, 0.0, 2.5)
	player.rotation.y = 0.0
	inv.set_slot(0, "kristallschwert", 1)
	inv.set_left_hand("kristallschild", 1)
	player.selected_slot = 0
	player.sync_equipped_tool()
	player._update_fp_rig_visibility()
	if hud != null:
		hud.show_status_toast("1st-Person: Kristallschwert (R) & Kristallschild (L) mit gebackenen PBR-Texturen", 5.0)
	await _pump_frames(3)
	await _save_shot("v066_04_first_person_kristallschwert_und_schild.png")

	# =========================================================================
	# SHOT 5: Inventar & Crafting mit den neuen Ruestungs- & Waffen-Icons + Anlegen-Button
	# =========================================================================
	inv.set_slot(8, "kupfer_ruestung", 1)
	inv.set_slot(9, "eisen_ruestung", 1)
	inv.set_slot(10, "silber_ruestung", 1)
	inv.set_slot(11, "gold_ruestung", 1)
	inv.set_slot(12, "gold_kriegshammer", 1)
	inv.set_slot(13, "silber_streitaxt", 1)
	inv.set_slot(14, "kupferspeer", 1)
	inv.set_slot(15, "umbrakitdolch", 1)
	if inv_panel != null:
		inv_panel.open_panel()
		inv_panel._selected_slot = 5  # umbrakit_ruestung ausgewaehlt!
		inv_panel.refresh()
	await _pump_frames(3)
	await _save_shot("v066_05_inventar_ruestung_anlegen_und_waffen_icons.png")
	if inv_panel != null:
		inv_panel.close_panel()

	showcase_root.queue_free()
	if _proof_cam != null:
		_proof_cam.queue_free()
	cm.shutdown()
	_remove_dir_recursive(tmp_world_dir)
	print("[V066-STEP] all done")
	quit(0)
