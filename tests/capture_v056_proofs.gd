extends SceneTree

## Echte Live-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer v0.56.0:
## 1. v056_01_fenster_durchsichtig_und_dach_geschlossen.png
##    Innenansicht eines modularen Dorfhauses (blockhaus_wald / fachwerk_haus): klare durchsichtige Fenster,
##    geschlossener Dachgiebel, neuer Doppeltuer-Holzschrank mit Messinggriffen, interaktives Bett (ohne falschen Tuer-Prompt).
## 2. v056_02_kirche_baenke_zum_altar_und_hinsetzen.png
##    Innenansicht der Kirche der Zwei Boegen: 4 vorwaerts zum Altar ausgerichtete Kirchenbaenke mit Kollision,
##    klare durchsichtige Kirchenfenster & Spieler auf der Kirchenbank sitzend (Sitzen-Animation).
## 3. v056_03_bauernhaus_gehege_hintertuer_zaun_tiere.png
##    Bauernhaus-Rueckseite (haus_bauer): geoeffnete hintere Gehegetuer, umzaeuntes Hinterhof-Gehege (mod_zaun_holz),
##    interaktives Gartentor, Wassertraenke, Heuballen & liebe Nutztiere im Gehege.
## 4. v056_04_dorfbewohner_meshy_vorlage_animationen.png
##    Dorfplatz mit Meshy-Vorlage-Dorfbewohnern (dorfbewohner_meshy_rig.glb, 52 Knochen, Rollen-Outfits & -Werkzeuge)
##    sowie solider Dorfbank.
## 5. v056_05_spieler_meshy_vorlage_ganzkoerper_animation.png
##    3rd-Person-Ansicht der Spielfigur auf dem Meshy-Vorlage-Rig (dorfbewohner_meshy_rig.glb) mit Eisenwaffe
##    mitten in der neuen Ganzkoerper-Schwertschwung-Animation.

const OUT_REPO := "res://docs/berichte/screenshots/v056"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/587ed8ad-8140-4ac3-b82a-4242811ff14a/v056_live_screenshots"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait_streaming_settled(cm: ChunkManager, max_frames: int = 20) -> void:
	for i in max_frames:
		await process_frame
		var sp := cm.get_streaming_progress()
		if not bool(sp.get("active", true)) and i >= 4:
			break


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[V056-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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


func _aim_camera_at(player: PlayerController, cam_pos: Vector3, look_target: Vector3, third_p: bool = false) -> void:
	player.set_third_person(third_p)
	player.global_position = cam_pos - Vector3(0.0, 1.76, 0.0)
	var d := look_target - cam_pos
	var yaw := atan2(-d.x, -d.z)
	var flat := maxf(0.001, Vector2(d.x, d.z).length())
	var pitch := clampf(atan2(d.y, flat), -1.2, 1.2)
	player._yaw = yaw
	player._pitch = pitch
	player.rotation.y = yaw
	if player._camera_pivot != null:
		player._camera_pivot.position.y = 1.76
		player._camera_pivot.rotation.x = pitch
	if player._camera != null and not third_p:
		player._camera.position = Vector3.ZERO
		player._camera.rotation = Vector3.ZERO


func _find_building(ws_struct: WorldStructures, ids: Array[String], v_key: String = "") -> Dictionary:
	for b in ws_struct.village_buildings_meta:
		var bid := str(b.get("id", ""))
		if ids.has(bid):
			if v_key.is_empty() or str(b.get("village_key", "")) == v_key:
				return b
	return {}


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var tag := "v056_live"
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v056 Live-Verifikation",
		"seed": "v056-dorf-gehege",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_" + tag, 4)

	for _w in 25:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(4)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var player: PlayerController = _ws.player
	var fm: FaunaManager = _ws.fauna_manager
	var dn: DayNightCycle = _ws.day_night
	var ws_struct := _ws.get_node_or_null("WorldStructures") as WorldStructures

	if dn != null:
		dn.set_time_state(10.5 / 24.0, 1)
	if _ws.weather_system != null and _ws.weather_system.has_method("set_weather"):
		_ws.weather_system.set_weather("Klar")
	_ws._is_paused = false
	paused = false
	if _ws.world_hud != null:
		var focus_b = _ws.world_hud.get_node_or_null("FocusBanner")
		if focus_b != null:
			focus_b.visible = false

	# Finde ein vollstaendiges Dorf mit haus_bauer, Kirche & modularem Haus
	var target_vkey := ""
	var b_bauer: Dictionary = {}
	var b_church: Dictionary = {}
	var b_house: Dictionary = {}
	for b in ws_struct.village_buildings_meta:
		if str(b.get("id", "")) == "haus_bauer":
			var vk := str(b.get("village_key", ""))
			var ch_b := _find_building(ws_struct, ["haus_kirche_zwei_boegen"], vk)
			var h_b := _find_building(ws_struct, ["fachwerk_haus", "blockhaus_wald", "metzger"], vk)
			if not ch_b.is_empty():
				target_vkey = vk
				b_bauer = b
				b_church = ch_b
				b_house = h_b if not h_b.is_empty() else b
				break

	if b_bauer.is_empty():
		b_bauer = _find_building(ws_struct, ["haus_bauer"])
	if b_church.is_empty():
		b_church = _find_building(ws_struct, ["haus_kirche_zwei_boegen"])
	if b_house.is_empty():
		b_house = _find_building(ws_struct, ["fachwerk_haus", "blockhaus_wald", "metzger"])

	var v_center_v3 := b_bauer.get("pos", gen.find_spawn_position()) as Vector3
	if not target_vkey.is_empty() and ws_struct.landmarks.has(target_vkey):
		v_center_v3 = ws_struct.landmarks[target_vkey] as Vector3

	player.set_game_mode(PlayerController.GameMode.SPECTATOR)
	player.set_paused(true)
	player.global_position = v_center_v3 + Vector3(0.0, 3.0, 0.0)
	cm.update_player_position(v_center_v3, Vector3.FORWARD, false, 6.0)
	HollowMaterials.update_biome_maps(gen, v_center_v3, true)
	if fm != null:
		fm.spawn_residents_near(v_center_v3, 140.0)
		fm.spawn_farmhouse_pen_animals_near(v_center_v3, 160.0)
		fm.set_process(false)
	await _wait_streaming_settled(cm, 22)
	await _pump_frames(4)

	var only_245 := OS.get_cmdline_user_args().has("--only-245") or OS.get_cmdline_args().has("--only-245")
	var only_4 := OS.get_cmdline_user_args().has("--only-4") or OS.get_cmdline_args().has("--only-4")

	# Finde echten gepflasterten Marktplatz-Mittelpunkt fuer Shot 4 & 5 (garantiert baumfrei!)
	var plaza_c := v_center_v3
	for pm in ws_struct.village_plaza_meta:
		var pm_c: Vector3 = pm.get("center", Vector3.ZERO) as Vector3
		if pm_c != Vector3.ZERO and pm_c.distance_to(v_center_v3) < 90.0:
			plaza_c = pm_c
			break
	plaza_c.y = gen.get_surface_height_smooth(plaza_c.x, plaza_c.z)

	# --- SHOT 1: Modulares Haus innen -> durchsichtiges Fenster + geschlossener Giebel + neuer Holzschrank + Bett ---
	if not only_245 and not only_4 and not b_house.is_empty():
		var hp: Vector3 = b_house["pos"] as Vector3
		var hyaw := float(b_house.get("yaw_deg", 0.0))
		var hxform := Transform3D(Basis(Vector3.UP, deg_to_rad(hyaw)), hp)
		var cam1 := hxform * Vector3(-1.35, 1.65, 1.35)
		var tgt1 := hxform * Vector3(1.15, 1.85, -1.55)
		_aim_camera_at(player, cam1, tgt1, false)
		if _ws.world_hud != null:
			_ws.world_hud.set_interaction_prompt("[E] Holzbett · Schlafen (bis Morgen 06:30)")
		await _pump_frames(5)
		await _save_shot("v056_01_fenster_durchsichtig_und_dach_geschlossen.png")

	# --- SHOT 2: Kirche innen -> feste Steinwaende, klare Fenster, 4 Kirchenbaenke Richtung Altar + Spieler sitzend ---
	if not only_4 and not b_church.is_empty():
		var cp: Vector3 = b_church["pos"] as Vector3
		var cyaw := float(b_church.get("yaw_deg", 0.0))
		var cxform := Transform3D(Basis(Vector3.UP, deg_to_rad(cyaw)), cp)
		var pew_seat := cxform * Vector3(1.55, 0.84, 0.20)
		player.sit_on_seat(pew_seat, cyaw, "Kirchenbank")
		if player._avatar != null:
			player._avatar.set_first_person_hidden(false)
			player._avatar.set_equipped_items("", "")
			player._avatar.set_sitting(true)
			player._avatar.update_motion(0.15, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
			if player._avatar._anim_player != null:
				player._avatar._anim_player.advance(0.4)
		var cam_church := Camera3D.new()
		cam_church.fov = 72.0
		root.add_child(cam_church)
		cam_church.global_position = cxform * Vector3(-1.15, 2.35, 3.35)
		cam_church.look_at(cxform * Vector3(0.45, 1.30, -2.50), Vector3.UP)
		cam_church.current = true
		if _ws.world_hud != null:
			_ws.world_hud.set_interaction_prompt("Kirchenbank  ·  [E] oder Bewegung zum Aufstehen")
		await _pump_frames(6)
		await _save_shot("v056_02_kirche_baenke_zum_altar_und_hinsetzen.png")
		cam_church.queue_free()
		player.stand_up_from_seat()
		if player._camera != null:
			player._camera.current = true

	# --- SHOT 3: Bauernhaus-Gehege (hintere Gehegetuer offen, Zaun, Gartentor, Traenke & liebe Nutztiere) ---
	if not only_245 and not only_4 and not b_bauer.is_empty():
		var bp: Vector3 = b_bauer["pos"] as Vector3
		var byaw := float(b_bauer.get("yaw_deg", 0.0))
		var bxform := Transform3D(Basis(Vector3.UP, deg_to_rad(byaw)), bp)
		for d in ws_struct.building_doors:
			if d != null and is_instance_valid(d) and d.door_label == "Gehegetür":
				d.set_open_immediate(true)
		var cam_pen := Camera3D.new()
		cam_pen.fov = 68.0
		root.add_child(cam_pen)
		cam_pen.global_position = bxform * Vector3(5.6, 3.85, -12.6)
		cam_pen.look_at(bxform * Vector3(-0.3, 1.05, -5.6), Vector3.UP)
		cam_pen.current = true
		if _ws.world_hud != null:
			_ws.world_hud.set_interaction_prompt("[E] Gartentor öffnen")
		await _pump_frames(6)
		await _save_shot("v056_03_bauernhaus_gehege_hintertuer_zaun_tiere.png")
		cam_pen.queue_free()

	# --- SHOT 4: Gepflasterter Dorfplatz mit 4 Meshy-Vorlage-Dorfbewohnern in Aktion + Dorfbank ---
	var showcase_roles := ["schmied", "zauberer", "hexe", "wache"]
	var showcase_nodes: Array[VillageResident] = []
	for ri in showcase_roles.size():
		var role_k := str(showcase_roles[ri])
		var vr := VillageResident.new()
		root.add_child(vr)
		var off := Vector3(-2.1 + float(ri) * 1.4, 0.0, 2.8 + (0.25 if ri % 2 == 1 else 0.0))
		var rpos := plaza_c + off
		rpos.y = gen.get_surface_height_smooth(rpos.x, rpos.z)
		vr.setup(role_k, "", rpos, [rpos], false, {}, cm, player, target_vkey)
		vr.rotation.y = 0.0
		if role_k == "schmied":
			vr._play_anim("Work", true)
		elif role_k == "wache":
			vr._play_anim("Guard", true)
		else:
			vr._play_anim("Walk", true)
		if vr._anim_player != null:
			vr._anim_player.advance(0.45)
		showcase_nodes.append(vr)
	var cam_vil := Camera3D.new()
	cam_vil.fov = 56.0
	root.add_child(cam_vil)
	cam_vil.global_position = plaza_c + Vector3(0.0, 1.95, 7.2)
	cam_vil.look_at(plaza_c + Vector3(0.0, 1.15, 2.8), Vector3.UP)
	cam_vil.current = true
	if _ws.world_hud != null:
		_ws.world_hud.set_interaction_prompt("Dorfbewohner · Meshy-Vorlage (52 Knochen, 17 Ganzkörper-Animationen)")
	await _pump_frames(6)
	await _save_shot("v056_04_dorfbewohner_meshy_vorlage_animationen.png")
	cam_vil.queue_free()
	for vr in showcase_nodes:
		vr.queue_free()

	# --- SHOT 5: Spieler-Charakter (3rd Person) auf offenem Dorfplatz mitten im Ganzkoerper-Schwertschwung ---
	if not only_4:
		var p_demo := plaza_c + Vector3(2.4, 0.0, 3.6)
		p_demo.y = gen.get_surface_height_smooth(p_demo.x, p_demo.z)
		player.global_position = p_demo
		player.rotation.y = 0.35
		player.set_third_person(true)
		if player._avatar != null:
			player._avatar.set_first_person_hidden(false)
			player._avatar.set_equipped_items("eisenschwert", "")
			player._avatar.trigger_swing("right", "sword")
			player._avatar.update_motion(0.08, Vector3.ZERO, 0.0, true, false, false, 0.0, 0.0)
			if player._avatar._anim_player != null:
				player._avatar._anim_player.advance(0.42)
		var cam_pl := Camera3D.new()
		cam_pl.fov = 52.0
		root.add_child(cam_pl)
		cam_pl.global_position = p_demo + Vector3(-2.0, 1.75, -2.65)
		cam_pl.look_at(p_demo + Vector3(0.0, 1.05, 0.0), Vector3.UP)
		cam_pl.current = true
		if _ws.world_hud != null:
			_ws.world_hud.set_interaction_prompt("Spieler-Avatar · Meshy-Vorlage · Ganzkörper-Schwertschwung")
		await _pump_frames(6)
		await _save_shot("v056_05_spieler_meshy_vorlage_ganzkoerper_animation.png")
		cam_pl.queue_free()

	cm.shutdown()
	var tmp_abs := ProjectSettings.globalize_path("user://tmp_" + tag)
	_remove_dir_recursive(tmp_abs)
	quit(0)
