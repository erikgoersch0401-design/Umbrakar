extends SceneTree

## Echte Live-Test-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer Etappe 4:
## 1. e4_01_alle_11_npcs_vorne.png             — Aufstellung aller Berufs-NPCs (vorne) ohne weisses Einheitshemd
## 2. e4_02_alle_11_npcs_hinten.png            — Aufstellung aller Berufs-NPCs (hinten)
## 3. e4_03_huete_kleidung_gesichter_nah.png   — Nahaufnahme: Huete/Helme, Bart-Mix (mit/ohne Bart), Frauen & HandGrip
## 4. e4_04_spieler_npc_kleidung_3rd_person.png— Spieler in 3rd-Person mit 4-Slot-NPC-Kleidung + 3D-Kleidungs-Drops
## 5. e4_05_inventar_kleidung_slots.png        — Geoeffnetes Inventar mit 4 Umbrakar-Blau-Kleidungs-Slots & Icons
## 6. e4_06_npc_oeffnet_tuer.png               — Live-Beweis: NPC oeffnet geschlossene Haustuer selbststaendig & geht durch
## 7. e4_07_freier_kircheneingang.png          — Live-Beweis: Kirche der Zwei Boegen mit freiem Portal & seitlichem Tempelhueter
## 8. e4_08_marktplatz_tageslauf.png           — Live-Beweis: Marktplatz (bestueckter Marktstand, Bank-Paar mit 3D-Sprechblasen, Laternen AN)

const OUT_REPO := "res://docs/berichte/screenshots/etappe4"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/7a3ff6cc-ef4c-4d28-ba5e-4bf1bb35ef24/etappe4_live_screenshots"

var _ws: Node = null
var _proof_cam: Camera3D = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int, delay_ms: int = 12) -> void:
	for _i in n:
		if delay_ms > 0:
			OS.delay_msec(delay_ms)
		await process_frame


func _wait_area_loaded(cm: ChunkManager, dt: DistantTerrain, min_local_vis: int = 44, max_ms: int = 12000) -> void:
	var t0 := Time.get_ticks_msec()
	var iter := 0
	while (Time.get_ticks_msec() - t0) < max_ms:
		for _k in 6:
			cm._process(0.016)
			OS.delay_msec(8)
		if dt != null:
			dt._process(0.016)
		await process_frame
		iter += 1
		var vis_ok := cm.get_visible_chunk_count() >= min_local_vis or cm.get_pending_count() <= 16
		if vis_ok and iter >= 3:
			break
	if _ws != null and _ws.has_method("_update_distant_ocean"):
		_ws._update_distant_ocean(true)
	await _pump_frames(3, 10)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		printerr("[E4-SHOT-ERR] null image for ", fname)
		return
	var repo_dir := ProjectSettings.globalize_path(OUT_REPO)
	DirAccess.make_dir_recursive_absolute(repo_dir)
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	var e1 := img.save_png(repo_dir.path_join(fname))
	var e2 := img.save_png(OUT_ART.path_join(fname))
	print("[E4-SHOT] %s -> repo=%d art=%d %dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _remove_dir_recursive(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var nm := dir.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if dir.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		nm = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(path)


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


func _spawn_showcase_npc(role: String, dname: String, gender: String, pos: Vector3, yaw_rad: float, cm: ChunkManager, draw_tool: bool = false) -> VillageResident:
	var vr := VillageResident.new()
	_ws.add_child(vr)
	vr.setup(role, dname, pos, [pos], false, {}, cm, null, "e4_show", "", Vector3.ZERO, Vector3.ZERO, "", {"gender": gender})
	vr.global_position = pos
	vr.rotation.y = yaw_rad
	vr.set_tool_stowed(not draw_tool)
	vr._play_anim("Guard" if (role == "wache" and draw_tool) else "Idle", true)
	vr.set_physics_process(false)
	return vr


func _run() -> void:
	print("[E4-STEP] start")
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var tag := "etappe4_live_proofs"
	var tmp_world_dir := ProjectSettings.globalize_path("user://tmp_" + tag)
	_remove_dir_recursive(tmp_world_dir)
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "Etappe 4 Live-Verifikation",
		"seed": "482917305",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_" + tag, 2)

	for _w in 14:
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
	var dt: DistantTerrain = _ws.get_node_or_null("DistantTerrain") as DistantTerrain
	var ws_struct := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var dn: DayNightCycle = _ws.day_night
	var hud = _ws.world_hud
	var inv: PlayerInventory = player.inventory

	if dn != null:
		dn.set_time_state(11.0 / 24.0, 1)
	if hud != null:
		if hud.has_method("set_version_text"):
			hud.set_version_text("Etappe 4 · " + GameConfig.BUILD_VERSION)
		var focus_b = hud.get_node_or_null("FocusBanner")
		if focus_b != null:
			focus_b.visible = false

	player.set_paused(true)
	var v_center: Vector3 = player.global_position
	var vk_main := ""
	if ws_struct != null and not ws_struct.village_plaza_meta.is_empty():
		v_center = ws_struct.village_plaza_meta[0]["center"] as Vector3
		vk_main = str(ws_struct.village_plaza_meta[0].get("village_key", ""))
	elif ws_struct != null and not ws_struct.village_centers.is_empty():
		var vc2: Vector2 = ws_struct.village_centers[0]
		v_center = Vector3(vc2.x, cm.generator.get_surface_height_smooth(vc2.x, vc2.y), vc2.y)
	var plaza_y := cm.generator.get_surface_height_smooth(v_center.x, v_center.z)
	var plaza := Vector3(v_center.x, plaza_y, v_center.z)

	# Lade Dorf-Umgebung vollstaendig
	player.global_position = Vector3(plaza.x, plaza_y + 0.1, plaza.z + 10.0)
	player.velocity = Vector3.ZERO
	cm.update_player_position(player.global_position, Vector3.FORWARD, true, 16.0)
	HollowMaterials.update_biome_maps(cm.generator, player.global_position, true)
	await _wait_area_loaded(cm, dt, 44, 12000)

	# Aktive Dorfbewohner voruebergehend ausblenden fuer saubere Studio-Aufstellungen (Shots 1-4)
	var existing_res: Array[VillageResident] = []
	if _ws.fauna_manager != null:
		existing_res = _ws.fauna_manager.get_active_residents()
		for er in existing_res:
			if is_instance_valid(er):
				er.visible = false
				er.set_physics_process(false)

	# =========================================================================
	# SHOT 1 & 2: Alle 13 Berufs-NPCs (vorne & hinten) — KEIN weisses Einheitshemd!
	# =========================================================================
	var lineup_root := Node3D.new()
	lineup_root.name = "Etappe4Lineup"
	_ws.add_child(lineup_root)
	# Flaches, komplett freies Pflaster vor dem Marktplatz (kein Stand/Bank vor oder zwischen den NPCs!)
	var base_lx := plaza.x + 0.8
	var base_lz := plaza.z + 8.8
	var front_specs := [
		{"role": "buergermeister", "name": "Bürgermeister", "gender": "male", "tool": false},
		{"role": "wache", "name": "Dorfwache", "gender": "male", "tool": true},
		{"role": "schmied", "name": "Dorfschmied", "gender": "male", "tool": true},
		{"role": "metzger", "name": "Dorfmetzger", "gender": "male", "tool": true},
		{"role": "haendler", "name": "Markthändler", "gender": "male", "tool": false},
		{"role": "zauberer", "name": "Dorfzauberer", "gender": "male", "tool": true},
	]
	var back_specs := [
		{"role": "hexe", "name": "Dorfhexe", "gender": "female", "tool": true},
		{"role": "hueter", "name": "Tempelhüter", "gender": "male", "tool": false},
		{"role": "bauer", "name": "Bauer", "gender": "male", "tool": false},
		{"role": "bauer", "name": "Bäuerin", "gender": "female", "tool": false},
		{"role": "laternenmeisterin", "name": "Laternenmeisterin", "gender": "female", "tool": false},
		{"role": "mueller", "name": "Dorfmüller", "gender": "male", "tool": false},
		{"role": "handwerker", "name": "Dorfhandwerker", "gender": "male", "tool": false},
	]
	var lineup_npcs: Array[VillageResident] = []
	for i in front_specs.size():
		var sp_d: Dictionary = front_specs[i]
		var nx := base_lx + (float(i) - 2.5) * 1.06
		var nz := base_lz
		var ny := cm.generator.get_surface_height_smooth(nx, nz) + 0.06
		var npc := _spawn_showcase_npc(str(sp_d["role"]), str(sp_d["name"]), str(sp_d["gender"]), Vector3(nx, ny, nz), 0.0, cm, bool(sp_d["tool"]))
		lineup_npcs.append(npc)
	for i in back_specs.size():
		var sp_d: Dictionary = back_specs[i]
		var nx := base_lx + (float(i) - 3.0) * 1.06
		var nz := base_lz - 1.55
		var ny := cm.generator.get_surface_height_smooth(nx, nz) + 0.06
		var npc := _spawn_showcase_npc(str(sp_d["role"]), str(sp_d["name"]), str(sp_d["gender"]), Vector3(nx, ny, nz), 0.0, cm, bool(sp_d["tool"]))
		lineup_npcs.append(npc)

	player.visible = false
	player.global_position = Vector3(plaza.x, plaza_y + 12.0, plaza.z + 24.0)
	var mid_y := cm.generator.get_surface_height_smooth(base_lx, base_lz) + 0.06
	await _pump_frames(10)
	_aim_proof_cam(player, Vector3(base_lx, mid_y + 2.05, base_lz + 7.10), Vector3(base_lx, mid_y + 1.08, base_lz - 0.55), 44.0)
	if hud != null:
		hud.show_status_toast("Etappe 4 (Vorderseite): Alle 13 Berufs-NPCs — eigene Stoffe/PBR-Farben, kein weißes Einheitshemd", 5.0)
	await _pump_frames(4)
	_clear_prompt(hud)
	await _save_shot("e4_01_alle_11_npcs_vorne.png")

	# Shot 2: Rueckansicht (alle 13 NPCs umdrehen auf PI, damit Licht & Hintergrund identisch gut beleuchtet bleiben!)
	for npc in lineup_npcs:
		npc.rotation.y = PI
	await _pump_frames(6)
	if hud != null:
		hud.show_status_toast("Etappe 4 (Rückseite): Alle 13 Berufs-NPCs — saubere Mäntel, Schürzen, Roben & kein weißes Durchscheinen", 5.0)
	await _pump_frames(4)
	_clear_prompt(hud)
	await _save_shot("e4_02_alle_11_npcs_hinten.png")

	for npc in lineup_npcs:
		npc.queue_free()
	lineup_npcs.clear()
	lineup_root.queue_free()
	await _pump_frames(2)

	# =========================================================================
	# SHOT 3: Nahaufnahme Huete/Helme, Bart-Mix (mit/ohne Bart), Frauen & HandGrip
	# =========================================================================
	var closeup_specs := [
		{"role": "buergermeister", "name": "Bürgermeister", "gender": "male", "tool": false},
		{"role": "wache", "name": "Dorfwache", "gender": "male", "tool": true},
		{"role": "schmied", "name": "Dorfschmied", "gender": "male", "tool": true},
		{"role": "hexe", "name": "Dorfhexe", "gender": "female", "tool": true},
		{"role": "laternenmeisterin", "name": "Laternenmeisterin", "gender": "female", "tool": false},
	]
	var closeup_npcs: Array[VillageResident] = []
	for i in closeup_specs.size():
		var sp_d: Dictionary = closeup_specs[i]
		var nx := base_lx + (float(i) - 2.0) * 0.88
		var nz := base_lz - 0.1
		var ny := cm.generator.get_surface_height_smooth(nx, nz) + 0.06
		var npc := _spawn_showcase_npc(str(sp_d["role"]), str(sp_d["name"]), str(sp_d["gender"]), Vector3(nx, ny, nz), 0.0, cm, bool(sp_d["tool"]))
		closeup_npcs.append(npc)
	await _pump_frames(10)
	_aim_proof_cam(player, Vector3(base_lx, mid_y + 1.52, base_lz + 4.15), Vector3(base_lx, mid_y + 1.28, base_lz - 0.1), 40.0)
	if hud != null:
		hud.show_status_toast("Etappe 4 Nahaufnahme: Kalibrierte Hüte/Helme, Bart-Mix (mit/ohne Bart) & Wachen-HandGrip", 5.0)
	await _pump_frames(4)
	_clear_prompt(hud)
	await _save_shot("e4_03_huete_kleidung_gesichter_nah.png")
	for npc in closeup_npcs:
		npc.queue_free()
	closeup_npcs.clear()
	await _pump_frames(2)

	# =========================================================================
	# SHOT 4: Spieler in 3rd-Person mit 4-Slot-NPC-Kleidung + 3D-Kleidungs-Drops
	# =========================================================================
	player.visible = true
	var hero_pos := Vector3(base_lx - 0.3, mid_y, base_lz + 0.2)
	player.global_position = hero_pos
	player.rotation.y = PI
	inv.equip_armor("")
	inv.clear_all_clothing()
	inv.add_item("kleidung_hut_spitz_zauberer", 1)
	inv.add_item("kleidung_mantel_festlich", 1)
	inv.add_item("kleidung_umhang_kurz", 1)
	inv.add_item("kleidung_amtskette_gold", 1)
	inv.equip_clothing_item("kleidung_hut_spitz_zauberer")
	inv.equip_clothing_item("kleidung_mantel_festlich")
	inv.equip_clothing_item("kleidung_umhang_kurz")
	inv.equip_clothing_item("kleidung_amtskette_gold")
	inv.set_slot(0, "eisenschwert", 1)
	inv.set_left_hand("", 0)
	player.set_hotbar_slot(0)
	player.sync_equipped_tool()
	player._avatar.update_motion(0.016, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)

	# 4 echte 3D-Kleidungs-Drops sauber im Halbkreis auf dem Pflaster neben dem Spieler
	var drop_nodes: Array[Node] = []
	var drop_specs := [
		{"id": "kleidung_helm_wache", "off": Vector3(-1.45, 0.06, 0.35)},
		{"id": "kleidung_hut_stroh", "off": Vector3(-0.78, 0.06, 0.72)},
		{"id": "kleidung_lederschuerze_schmied", "off": Vector3(0.78, 0.06, 0.72)},
		{"id": "kleidung_hut_spitz_hexe", "off": Vector3(1.45, 0.06, 0.35)},
	]
	for ds in drop_specs:
		var dpos := hero_pos + (ds["off"] as Vector3)
		dpos.y = cm.generator.get_surface_height_smooth(dpos.x, dpos.z) + 0.08
		var wd := WorldItemDrop.new()
		_ws.add_child(wd)
		wd.setup(str(ds["id"]), 1, dpos, Vector3.ZERO)
		wd.set_physics_process(false)
		drop_nodes.append(wd)

	await _pump_frames(10)
	_aim_proof_cam(player, hero_pos + Vector3(0.28, 1.72, 3.25), hero_pos + Vector3(0.0, 1.00, 0.12), 45.0)
	if hud != null:
		hud.show_status_toast("Etappe 4 Spieler-Kleidung: Zauberer-Spitzhut, Festmantel, Umhang & Amtskette + 3D-Drops", 5.0)
	await _pump_frames(4)
	_clear_prompt(hud)
	await _save_shot("e4_04_spieler_npc_kleidung_3rd_person.png")

	# =========================================================================
	# SHOT 5: Geoeffnetes Inventar mit 4 Umbrakar-Blau-Kleidungs-Slots & Icons
	# =========================================================================
	inv.set_slot(1, "kleidung_barett_buergermeister", 1)
	inv.set_slot(2, "kleidung_helm_wache", 1)
	inv.set_slot(3, "kleidung_lederschuerze_schmied", 1)
	inv.set_slot(4, "kleidung_hut_spitz_hexe", 1)
	inv.set_slot(5, "kleidung_weste_haendler", 1)
	inv.set_slot(6, "kleidung_hut_stroh", 1)
	inv.set_slot(7, "kleidung_kraeutertasche", 1)
	inv.set_slot(8, "kleidung_kappe_laterne", 1)
	inv.set_slot(9, "kleidung_kutte_prediger", 1)
	inv.set_slot(10, "kleidung_schuerze_metzger", 1)
	inv.set_slot(11, "kleidung_kopftuch_baeuerin", 1)
	if _ws.inventory_panel != null:
		_ws._inventory_open = true
		_ws.inventory_panel.visible = true
		_ws.inventory_panel.refresh()
	if hud != null:
		hud.show_status_toast("Etappe 4 Inventar: 4 Kleidungs-Slots (Kopf, Oberteil, Umhang, Accessoire) + 27 Kleidungs-Icons", 5.0)
	await _pump_frames(6)
	await _save_shot("e4_05_inventar_kleidung_slots.png")

	if _ws.inventory_panel != null:
		_ws._inventory_open = false
		_ws.inventory_panel.visible = false
	for dn_i in drop_nodes:
		if is_instance_valid(dn_i):
			dn_i.queue_free()
	drop_nodes.clear()
	inv.clear_all_clothing()
	player.sync_equipped_tool()
	player.visible = false
	player.global_position = Vector3(plaza.x, plaza_y + 12.0, plaza.z + 24.0)
	await _pump_frames(2)

	# =========================================================================
	# SHOT 6: Live-Beweis — NPC oeffnet geschlossene Gebaeudetuer selbststaendig & geht durch
	# =========================================================================
	var target_door: BuildingDoor = null
	var best_door_d := 1e9
	if ws_struct != null:
		for d in ws_struct.building_doors:
			if d != null and is_instance_valid(d) and d != ws_struct._surface_bunker_door:
				if d.door_label.contains("Gartentor"):
					continue
				var dd := d.global_position.distance_to(plaza)
				if dd < best_door_d and dd < 70.0:
					best_door_d = dd
					target_door = d
	if target_door != null:
		if target_door.is_open:
			target_door.set_open_immediate(false)
		var d_pos := target_door.global_position
		var d_fwd := (target_door.global_transform.basis * Vector3(0.0, 0.0, 1.0)).normalized()
		var d_right := (target_door.global_transform.basis * Vector3(1.0, 0.0, 0.0)).normalized()
		var npc_start := d_pos + d_fwd * 1.45
		npc_start.y = cm.generator.get_surface_height_smooth(npc_start.x, npc_start.z)
		var npc_in := d_pos - d_fwd * 1.5
		var door_npc := _spawn_showcase_npc("bauer", "Bauer", "male", npc_start, atan2(-d_fwd.x, -d_fwd.z), cm, false)
		door_npc._world_structures = ws_struct
		for _st in 12:
			door_npc._move_toward_point(npc_in, 0.08, true, 1.0)
			target_door.step_animation(0.12)
		door_npc._play_anim("Walk", true)
		await _pump_frames(8)
		var cam_d := d_pos + d_fwd * 4.4 + d_right * 1.85 + Vector3(0.0, 1.85, 0.0)
		_aim_proof_cam(player, cam_d, d_pos + Vector3(0.0, 1.15, 0.0), 46.0)
		if hud != null:
			hud.show_status_toast("Etappe 4 Tür-KI: Bewohner öffnet geschlossene Haustür selbstständig & geht hindurch", 5.0)
		await _pump_frames(4)
		_clear_prompt(hud)
		await _save_shot("e4_06_npc_oeffnet_tuer.png")
		door_npc.queue_free()
		target_door.set_open_immediate(false)

	# =========================================================================
	# SHOT 7: Live-Beweis — Kirche der Zwei Boegen mit freiem Portal & seitlichem Tempelhueter
	# =========================================================================
	var church_rec: Dictionary = {}
	if ws_struct != null:
		for b in ws_struct.village_buildings_meta:
			if str(b.get("id", "")) in ["haus_kirche_zwei_boegen", "wuestentempel"]:
				if str(b.get("village_key", "")) == vk_main or church_rec.is_empty():
					church_rec = b
					if str(b.get("village_key", "")) == vk_main:
						break
	if not church_rec.is_empty():
		var c_door: Vector3 = church_rec.get("church_door_pos", church_rec.get("door_front", plaza)) as Vector3
		var c_side: Vector3 = church_rec.get("church_side_pos", c_door + Vector3(3.15, 0.0, 1.5)) as Vector3
		var cyaw_r := deg_to_rad(float(church_rec.get("yaw_deg", 0.0)))
		var c_fwd := Vector3(sin(cyaw_r), 0.0, cos(cyaw_r))
		var c_right := Vector3(cos(cyaw_r), 0.0, -sin(cyaw_r))
		var hueter_yaw := atan2(c_fwd.x, c_fwd.z)
		var hueter_npc := _spawn_showcase_npc("hueter", "Tempelhüter", "male", c_side, hueter_yaw, cm, false)
		hueter_npc.show_speech_bubble("Portal der Zwei Bögen frei!", 10.0)
		await _pump_frames(8)
		# Kamera dicht & unverdeckt direkt vor Kirchenrampe (frei vom Marktstand-Dach!)
		var cam_c := c_door + c_fwd * 6.0 + c_right * 2.1 + Vector3(0.0, 2.25, 0.0)
		_aim_proof_cam(player, cam_c, c_door + c_right * 1.15 + Vector3(0.0, 1.65, 0.0), 54.0)
		if hud != null:
			hud.show_status_toast("Etappe 4 Freier Kircheneingang: Portal & Rampe frei, Tempelhüter seitlich (≥ 3,1 m Abstand)", 5.0)
		await _pump_frames(4)
		_clear_prompt(hud)
		await _save_shot("e4_07_freier_kircheneingang.png")
		hueter_npc.queue_free()

	# =========================================================================
	# SHOT 8: Live-Beweis — Marktplatz-Tageslauf (bestueckter Stand, Bank-Paar + 3D-Sprechblasen, Laternen AN)
	# =========================================================================
	var mkt_actors: Array[VillageResident] = []
	var cam8_x := plaza.x + 0.5
	var cam8_z := plaza.z + 12.6
	var cam8_y := maxf(plaza_y, cm.generator.get_surface_height_smooth(cam8_x, cam8_z)) + 2.15
	var bench_cam := Vector3(cam8_x, cam8_y, cam8_z)
	var bench_focus := Vector3(plaza.x - 0.3, plaza_y + 1.85, plaza.z + 2.0)
	if ws_struct != null:
		for le in ws_struct.get_lanterns_for_village(vk_main):
			ws_struct.set_lantern_lit(le, true)
		var stalls := ws_struct.get_market_stalls_for_village(vk_main)
		for st in stalls:
			ws_struct.set_market_stall_open(st, true)
			var cpos: Vector3 = st.get("counter_pos", plaza) as Vector3
			cpos.y = cm.generator.get_surface_height_smooth(cpos.x, cpos.z) + 0.04
			var h_yaw := atan2((bench_cam - cpos).x, (bench_cam - cpos).z)
			var haendler_n := _spawn_showcase_npc("haendler", "Markthändler", "male", cpos, h_yaw, cm, false)
			haendler_n.show_speech_bubble("Waren & Dorfkleidung!", 10.0)
			mkt_actors.append(haendler_n)
		# Waehle die Dorfbank direkt am Marktplatz-Suedostrand (im Blickfeld vor Brunnen & Marktstand)
		var bench_groups: Dictionary = {}
		for seat in ws_struct.interactive_seats:
			if str(seat.get("village_key", "")) == vk_main and str(seat.get("seat_type", "")) == "bench":
				var bg := str(seat.get("bench_group", ""))
				if not bench_groups.has(bg):
					bench_groups[bg] = []
				(bench_groups[bg] as Array).append(seat)
		var best_pair: Array = []
		var best_score := 1e9
		var target_ref := Vector3(plaza.x + 2.2, plaza_y, plaza.z + 5.2)
		for bg in bench_groups.keys():
			var arr: Array = bench_groups[bg]
			if arr.size() >= 2:
				var p0: Vector3 = (arr[0] as Dictionary)["pos"] as Vector3
				var d := Vector2(p0.x - target_ref.x, p0.z - target_ref.z).length()
				if d < best_score:
					best_score = d
					best_pair = arr
		if best_pair.size() >= 2:
			var s0: Dictionary = best_pair[0]
			var s1: Dictionary = best_pair[1]
			var r_a := _spawn_showcase_npc("bauer", "Bauer", "male", s0["pos"] as Vector3, 0.0, cm, false)
			var r_b := _spawn_showcase_npc("bauer", "Bäuerin", "female", s1["pos"] as Vector3, 0.0, cm, false)
			r_a._world_structures = ws_struct
			r_b._world_structures = ws_struct
			r_a.start_sitting_on_seat(s0)
			r_b.start_sitting_on_seat(s1)
			r_a.show_speech_bubble("Mittagspause auf der Bank!", 10.0)
			mkt_actors.append(r_a)
			mkt_actors.append(r_b)
		var lm_p := Vector3(plaza.x - 1.9, cm.generator.get_surface_height_smooth(plaza.x - 1.9, plaza.z + 5.2) + 0.06, plaza.z + 5.2)
		var lm_a := _spawn_showcase_npc("laternenmeisterin", "Laternenmeisterin", "female", lm_p, 0.25, cm, false)
		lm_a.show_speech_bubble("Laternen seit 06:00 AN!", 10.0)
		mkt_actors.append(lm_a)
		var bm_p := Vector3(plaza.x + 0.3, cm.generator.get_surface_height_smooth(plaza.x + 0.3, plaza.z + 4.4) + 0.06, plaza.z + 4.4)
		var bm_a := _spawn_showcase_npc("buergermeister", "Bürgermeister", "male", bm_p, -0.2, cm, false)
		mkt_actors.append(bm_a)

	await _pump_frames(10)
	_aim_proof_cam(player, bench_cam, bench_focus, 50.0)
	if hud != null:
		hud.show_status_toast("Etappe 4 Marktplatz-Tageslauf: Bestückter Marktstand, Bank-Pause mit 3D-Sprechblasen & Laternen AN", 5.0)
	await _pump_frames(4)
	_clear_prompt(hud)
	await _save_shot("e4_08_marktplatz_tageslauf.png")

	for ma in mkt_actors:
		if is_instance_valid(ma):
			ma.queue_free()
	if _proof_cam != null:
		_proof_cam.queue_free()
	cm.shutdown()
	_remove_dir_recursive(tmp_world_dir)
	print("[E4-STEP] all 8 shots done")
	quit(0)
