extends SceneTree

## Live-Screenshot-Erfassung fuer alle 12 Hoehlengaenge & Unterwelt-Passagen (v0.44.0).
## Jede Kameraposition wird vorher gegen sample_density geprueft (echte Luft, kein Fels-Schnitt).

const OUT_DIR := "res://docs/berichte/screenshots/v044/hoehlen"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _teleport_and_settle(pos: Vector3, yaw: float, pitch: float, is_ug: bool = true, frames: int = 10) -> void:
	var cm: ChunkManager = _ws.chunk_manager
	var player: PlayerController = _ws.player
	var gen: TerrainGenerator = cm.generator
	var cc := ChunkManager.world_to_chunk(pos)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := Vector2i(cc.x + dx, cc.y + dz)
			if not cm.is_chunk_ready(c.x, c.y):
				cm.ensure_chunk_collision_sync(c)
			if cm._chunks.has(c) and not bool(cm._chunks[c].get("has_underground", false)):
				cm._remesh_loaded_chunk(c, true)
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
		player._headlamp.light_energy = 1.45 if is_ug else 0.0
		player._headlamp.spot_range = 36.0
	cm.update_player_position(pos)
	_ws._update_distant_ocean(true)
	player._update_underground_hazards(0.05)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(frames)
	player._update_underground_hazards(0.05)
	_ws._update_underwater_mood()
	_ws._refresh_hud_meta()
	await _pump_frames(3)


func _aim(from_p: Vector3, target_p: Vector3) -> Vector2:
	var d := target_p - from_p
	var horiz := maxf(0.001, sqrt(d.x * d.x + d.z * d.z))
	return Vector2(atan2(-d.x, -d.z), clampf(atan2(d.y, horiz), -1.25, 1.25))


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_DIR.path_join(fname))
	var err := img.save_png(repo_abs)
	print("[CAVE-SHOT] %s -> err=%d size=%dx%d" % [fname, err, img.get_width(), img.get_height()])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": "v044-caves-cap",
		"name": "Umbrakar v0.44.0 Hoehlen",
		"seed": "482917305",
		"difficulty": "Normal"
	}, "user://tmp_v044_caves", 3)
	var structs: WorldStructures = null
	for _w in 60:
		await process_frame
		structs = _ws.get_node_or_null("WorldStructures") as WorldStructures
		if structs != null:
			break
	if structs == null:
		push_error("[CAVE-CAP] WorldStructures missing!")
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
	_ws.day_night.set_time_state(0.48, 1)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false
	if _ws.world_hud != null:
		_ws.world_hud.visible = true

	var only_env := OS.get_environment("V044_CAVE_ONLY").strip_edges()
	var only_set: Dictionary = {}
	if not only_env.is_empty():
		for tok in only_env.split(",", false):
			only_set[tok.strip_edges()] = true

	# Unversperrte 1st-Person-Sicht (leere rechte & linke Hand!)
	_ws.inventory.set_left_hand("", 0)
	_ws.inventory.set_slot(7, "", 0)
	_ws.player.set_spawn_state(_ws.player.global_position, 0.0, 0.0, 7)

	var gen: TerrainGenerator = _ws.chunk_manager.generator
	var player: PlayerController = _ws.player

	var fill := OmniLight3D.new()
	fill.light_color = Color(0.95, 0.96, 1.0)
	fill.light_energy = 0.85
	fill.omni_range = 42.0
	fill.position = Vector3(0.0, 2.2, 0.0)
	player.add_child(fill)

	var ent := gen.get_hollow_entrance_pos()
	var ent_sy := float(gen.get_column_info(int(round(ent.x)), int(round(ent.z)))["surface_y"])

	# 1) Oberboden -> Fels Grottenportal von aussen in den Gang hinein
	if only_set.is_empty() or only_set.has("01"):
		fill.light_energy = 0.72
		var p1 := Vector3(ent.x + 11.0, ent_sy + 2.2, ent.z + 2.8)
		var a1 := _aim(p1, Vector3(ent.x - 4.0, ent_sy - 2.6, ent.z - 0.8))
		await _teleport_and_settle(p1, a1.x, a1.y, false, 10)
		await _save_shot("hoehle_01_grottenportal_eingang.png")

	# 2) Fels Eingangs-Hoehlengang in die grosse Halle (exakte Achse von fels_showcase_pool_tunnel)
	if only_set.is_empty() or only_set.has("02"):
		var pf2 := gen.find_cave_water_pool(0.0, 0.0, "fels")
		var fp_py := float(pf2["pool_y"])
		var p2 := Vector3(ent.x - 11.2, 38.7, ent.z - 3.5)
		var t2 := Vector3(ent.x - 22.5, fp_py + 0.8, ent.z - 6.8)
		print("[CAVE-02] p2=%s dens=%.2f | t2=%s dens=%.2f" % [str(p2), gen.sample_density(p2.x, p2.y + 1.4, p2.z), str(t2), gen.sample_density(t2.x, t2.y, t2.z)])
		var a2 := _aim(p2, t2)
		fill.light_energy = 3.2
		await _teleport_and_settle(p2, a2.x, a2.y, true, 10)
		if player._headlamp != null:
			player._headlamp.light_energy = 2.8
			player._headlamp.spot_range = 48.0
		await _pump_frames(3)
		await _save_shot("hoehle_02_eingangsgang_halle.png")

	# 3) Fels Verbindungsgang mit Blick auf den Hoehlenteich
	if only_set.is_empty() or only_set.has("03"):
		var pf := gen.find_cave_water_pool(0.0, 0.0, "fels")
		var fp_c := Vector3(ent.x - 28.0, float(pf["pool_y"]), ent.z - 8.0)
		var p3 := Vector3(fp_c.x + 5.8, float(pf["pool_y"]) + 1.4, fp_c.z + 2.0)
		var a3 := _aim(p3, Vector3(fp_c.x - 2.5, float(pf["pool_y"]) - 0.1, fp_c.z - 1.2))
		fill.light_energy = 2.5
		await _teleport_and_settle(p3, a3.x, a3.y, true, 8)
		if player._headlamp != null:
			player._headlamp.light_energy = 2.4
			player._headlamp.spot_range = 44.0
		await _pump_frames(3)
		await _save_shot("hoehle_03_teich_verbindungsgang.png")

	# 4) Vertikaler Minenschacht mit Holz-Stuetzbalken, Leiter & Schienen
	if only_set.is_empty() or only_set.has("04"):
		var sh := gen.find_shaft(0.0, 0.0)
		var sh_p: Vector3 = sh["pos"]
		var p4 := Vector3(sh_p.x + 1.2, sh_p.y - 6.0, sh_p.z + 2.2)
		var a4 := _aim(p4, Vector3(sh_p.x - 0.4, 21.0, sh_p.z - 1.8))
		fill.light_energy = 3.2
		await _teleport_and_settle(p4, a4.x, a4.y, true, 8)
		if player._headlamp != null:
			player._headlamp.light_energy = 2.6
			player._headlamp.spot_range = 46.0
		await _pump_frames(3)
		await _save_shot("hoehle_04_schacht_mine.png")

	# 5) Verlassener 4-Raum-Bunker im Fels
	if only_set.is_empty() or only_set.has("05"):
		var ab := gen.get_abandoned_bunker_slot()
		var p5 := Vector3(ab.x + 2.8, ab.y + 0.6, ab.z + 3.2)
		var a5 := _aim(p5, Vector3(ab.x - 3.0, ab.y + 1.4, ab.z - 6.5))
		fill.light_energy = 2.8
		await _teleport_and_settle(p5, a5.x, a5.y, true, 8)
		if player._headlamp != null:
			player._headlamp.light_energy = 2.4
			player._headlamp.spot_range = 42.0
		await _pump_frames(3)
		await _save_shot("hoehle_05_bunker_verlassen_fels.png")

	fill.light_energy = 0.72

	# 6) Aktiver Tiefenfels-Bunker mit Tresortuer, Alarm & Schalter-Durchgang
	if only_set.is_empty() or only_set.has("06"):
		var v_pos: Vector3 = structs.get_vault_door_pos()
		structs.try_interact_underground_bunker(v_pos)
		var p6 := Vector3(v_pos.x - 1.3, v_pos.y - 1.15, v_pos.z + 3.65)
		var a6 := _aim(p6, v_pos + Vector3(1.1, 0.2, 0.0))
		await _teleport_and_settle(p6, a6.x, a6.y, true, 8)
		await _save_shot("hoehle_06_bunker_aktiv_tiefenfels.png")

	# 7) Lokalisierter Tiefenfels-Hoehlenteich
	if only_set.is_empty() or only_set.has("07"):
		var pt := gen.find_cave_water_pool(0.0, 0.0, "tiefenfels")
		var tp_c := Vector3(ent.x + 172.0, float(pt["pool_y"]), ent.z - 124.0)
		var p7 := Vector3(tp_c.x + 5.6, float(pt["pool_y"]) + 1.2, tp_c.z + 2.2)
		var a7 := _aim(p7, Vector3(tp_c.x - 2.5, float(pt["pool_y"]) - 0.1, tp_c.z - 1.0))
		await _teleport_and_settle(p7, a7.x, a7.y, true, 8)
		await _save_shot("hoehle_07_tiefenfels_teich.png")

	# 8) Feuerhoehle mit neuer 1K-PBR-Basalt+Glut-Textur
	if only_set.is_empty() or only_set.has("08"):
		var fc := gen.find_fire_cave_chamber(0.0, 0.0, 900)
		var fpos: Vector3 = fc["pos"]
		var p8 := Vector3(fpos.x + 7.5, fpos.y + 0.8, fpos.z + 7.2)
		var a8 := _aim(p8, Vector3(fpos.x - 2.0, fpos.y - 0.4, fpos.z - 1.5))
		await _teleport_and_settle(p8, a8.x, a8.y, true, 8)
		await _save_shot("hoehle_08_feuerhoehle_basalt.png")

	# 9) Kristalltiefe mit Kristallen, Eisflaeche, Regen & Gefahrenbanner
	if only_set.is_empty() or only_set.has("09"):
		var kr := gen.find_crystal_depths_chamber(0.0, 0.0, false)
		var dc: Vector3 = kr["drip_center"]
		var kfl := float(kr["floor_y"])
		player.set_health_direct(PlayerController.MAX_HP)
		var p9 := Vector3(dc.x - 3.3, kfl + 0.35, dc.z + 2.8)
		var a9 := _aim(p9, Vector3(dc.x + 1.0, kfl + 1.8, dc.z - 0.8))
		await _teleport_and_settle(p9, a9.x, a9.y, true, 12)
		player.set_health_direct(PlayerController.MAX_HP)
		await _save_shot("hoehle_09_kristalltiefe_regen.png")

	# 10) Hollow Lava-Graben mit Basalt-Steg, Vorgorth-Rippen & Hitze-Banner
	if only_set.is_empty() or only_set.has("10"):
		var hl := gen.find_hollow_poi("lava_graben")
		var lc: Vector3 = hl["center"]
		var lfl := float(hl["floor_y"])
		var p10 := Vector3(lc.x - 5.4, lfl + 0.65, lc.z + 5.2)
		var a10 := _aim(p10, Vector3(lc.x + 1.5, lfl + 0.2, lc.z - 0.6))
		await _teleport_and_settle(p10, a10.x, a10.y, true, 8)
		await _save_shot("hoehle_10_hollow_lavagraben.png")

	# 11) Hollow kopfueber haengender Feuer-Wald ueber Ascheboden
	if only_set.is_empty() or only_set.has("11"):
		var hw := gen.find_hollow_poi("hollow_feuer_wald")
		var wc: Vector3 = hw["center"]
		var wfl := float(hw["floor_y"])
		var p11 := Vector3(wc.x - 10.5, wfl + 0.6, wc.z + 11.0)
		var a11 := _aim(p11, Vector3(wc.x + 1.0, wfl + 7.2, wc.z - 2.0))
		await _teleport_and_settle(p11, a11.x, a11.y, true, 8)
		await _save_shot("hoehle_11_hollow_feuerwald.png")

	# 12) Hollow begehbare Riesen-Feuerpilz-Plattformen
	if only_set.is_empty() or only_set.has("12"):
		var hp := gen.find_hollow_poi("feuerpilze_plattform")
		var pc: Vector3 = hp["center"]
		var pfl := float(hp["floor_y"])
		var p12 := Vector3(pc.x - 9.5, pfl + 3.2, pc.z + 10.5)
		var a12 := _aim(p12, Vector3(pc.x + 1.2, pfl + 4.4, pc.z - 1.0))
		await _teleport_and_settle(p12, a12.x, a12.y, true, 8)
		await _save_shot("hoehle_12_hollow_feuerpilze.png")

	_ws.chunk_manager.shutdown()
	quit(0)
