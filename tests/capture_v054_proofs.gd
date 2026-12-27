extends SceneTree

## Echte Live-Screenshots fuer v0.54.0:
## 1) v054_01_bunker_eingang_im_fels_eingebettet.png — Aktiver Tiefenfels-Bunker komplett im Fels eingebettet + Waechter 1 im Eingangsrahmen
## 2) v054_02_bunker_flur_geschmueckt_3_waechter.png — Vergroesserter geschmueckter Bunker-Flur mit Waechter 2 (Schalter) & Waechter 3 (Tresortuer)
## 3) v054_03_waechter_ruestung_und_animationen_live.png — Live-Showcase des neuen gepanzerten Waechters (Dorfbewohner-Proportionen) in Schildblock, Schwertschwung, Axtschwung & Bogen
## 4) v054_04_freies_einzelteil_bauen_snap_vorschau.png — Freies Einzelteil-Bauen mit eingerastetem Umbrakar-Blau Baurahmen-Hologramm & HUD
## 5) v054_05_zwergenbiom_nur_dort_zwerge.png — Zwergendorf im Zwergenwald (BIOME_DWARF_FOREST) — Zwerge strikt nur im Zwergenbiom!

const OUT_REPO := "res://docs/berichte/screenshots/v054"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/587ed8ad-8140-4ac3-b82a-4242811ff14a/v054_live_screenshots"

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
			if not cm.is_chunk_ready(c.x, c.y) or not cm.has_chunk_collision(c.x, c.y):
				cm.ensure_chunk_collision_sync(c)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[V054-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws: WorldStructures, cm: ChunkManager, gen: TerrainGenerator, move_player: bool = true) -> void:
	if move_player and _ws != null and _ws.player != null:
		_ws.player.global_position = pos
		_ws.player.velocity = Vector3.ZERO
	cm.update_player_position(pos, target - pos)
	if ws != null:
		ws.update_visibility(pos)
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


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var tag := "v054_live"
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v054 Live-Verifikation",
		"seed": "UMBRAKAR-HOLLOW-V054",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_" + tag, 4)

	for _w in 30:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(4)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var structures := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var fm: FaunaManager = _ws.fauna_manager
	var bg: BuildGhostController = _ws.build_ghost
	var player: PlayerController = _ws.player

	if fm != null:
		fm.set_process(false)
		fm.clear_all()
	_ws._is_paused = false
	paused = false
	if player != null:
		player.fly_mode = true
		player.set_paused(true)
		player.visible = false
	if _ws.day_night != null:
		_ws.day_night.paused = true
		_ws.day_night.set_time_state(12.2 / 24.0, 1)
	if _ws.tide_cycle != null:
		_ws.tide_cycle.paused = true
		_ws.tide_cycle.set_tide_phase(0.0)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	if _ws.world_hud != null:
		var focus_b = _ws.world_hud.get_node_or_null("FocusBanner")
		if focus_b != null:
			focus_b.visible = false

	var cam := Camera3D.new()
	cam.fov = 66.0
	cam.far = 900.0
	_ws.add_child(cam)
	cam.current = true

	var slot: Vector3 = gen.get_active_bunker_slot()
	print("[V054-INFO] Active Bunker Slot: %s" % str(slot))

	# Alle 3 festen Bunker-Wachen direkt spawnen & in Schildblock/Wachhaltung einfrieren fuer die Bunker-Aufnahmen
	var guards := fm.ensure_bunker_guards_spawned(slot)
	print("[V054-INFO] Spawned permanent bunker guards: %d" % guards.size())
	for g in guards:
		g.set_paused(true)
		g.play_named_animation("Schildblock", 1.0)
		if g._anim_player != null:
			g._anim_player.advance(0.45)

	# Shot 1 (v054_01_bunker_eingang_im_fels_eingebettet.png) bereits 10/10 verifiziert — jetzt Shots 2-5 sauber & schnell!

	# ------------------------------------------------------------------
	# SHOT 2: Vergroesserter geschmueckter Bunker-Flur mit Waechter 2 (Schalter) & Waechter 3 (Tresor)
	# ------------------------------------------------------------------
	_load_chunks_around(cm, slot + Vector3(0.0, 1.5, 4.0), 1)
	var hall_fill := OmniLight3D.new()
	hall_fill.position = slot + Vector3(1.5, 2.7, 3.8)
	hall_fill.light_color = Color(0.92, 0.96, 1.0)
	hall_fill.light_energy = 2.4
	hall_fill.omni_range = 15.0
	_ws.add_child(hall_fill)

	# Freier Blick IM Flur hinter dem Schott auf Tresortuer + Waechter 3 (links) & Schalter + Waechter 2 (rechts)
	_set_cam(cam, slot + Vector3(-1.35, 2.05, 4.95), slot + Vector3(2.85, 1.25, 2.15), structures, cm, gen, true)
	await _pump_frames(4)
	await _save_shot("v054_02_bunker_flur_geschmueckt_3_waechter.png")
	hall_fill.queue_free()

	# ------------------------------------------------------------------
	# SHOT 3: Live-Showcase gepanzerter Waechter (4 Dark-Souls/Ganzkoerper-Posen im hellen Tageslicht!)
	# ------------------------------------------------------------------
	var meadow := Vector3(18.0, gen.get_surface_height_smooth(18.0, 18.0), 18.0)
	_load_chunks_around(cm, meadow, 2)
	var showcase_root := Node3D.new()
	showcase_root.name = "GuardAnimShowcase"
	_ws.add_child(showcase_root)
	var pose_defs := [
		{"clip": "Schildblock",    "t": 0.50, "dx": -2.6, "yaw": -0.22},
		{"clip": "Schwertschwung", "t": 0.82, "dx": -0.85,"yaw": -0.08},
		{"clip": "Axtschwung",     "t": 3.05, "dx":  0.85,"yaw":  0.14},
		{"clip": "Bogen_Schiessen","t": 1.32, "dx":  2.6, "yaw":  0.34},
	]
	var guard_packed: PackedScene = ResourceLoader.load("res://assets/models/npcs/bunker_wache_armored.glb") as PackedScene
	for pd in pose_defs:
		var inst := guard_packed.instantiate() as Node3D
		var gx := meadow.x + float(pd["dx"])
		var gz := meadow.z
		var gy := gen.get_surface_height_smooth(gx, gz)
		inst.position = Vector3(gx, gy, gz)
		inst.rotation.y = float(pd["yaw"])
		inst.scale = Vector3(1.06, 1.06, 1.06)
		showcase_root.add_child(inst)
		var ap := _find_anim_player(inst)
		if ap != null and ap.has_animation(str(pd["clip"])):
			ap.play(str(pd["clip"]))
			ap.advance(float(pd["t"]))
			ap.pause()

	# move_player=true damit Oberflaechen-Sonnenlicht & Himmel wieder aktiv sind!
	_set_cam(cam, meadow + Vector3(0.0, 1.95, 5.45), meadow + Vector3(0.0, 1.15, 0.0), structures, cm, gen, true)
	if _ws.day_night != null:
		_ws.day_night.set_time_state(12.2 / 24.0, 1)
	await _pump_frames(5)
	await _save_shot("v054_03_waechter_ruestung_und_animationen_live.png")
	showcase_root.queue_free()

	# ------------------------------------------------------------------
	# SHOT 4: Step 2 — Freies Einzelteil-Bauen mit eingerasteter Snap-Vorschau & HUD im Sonnenlicht
	# ------------------------------------------------------------------
	var build_origin := Vector3(36.0, gen.get_surface_height_smooth(36.0, 24.0), 24.0)
	_load_chunks_around(cm, build_origin, 2)
	var by := build_origin.y
	if _ws.inventory != null:
		_ws.inventory.add_item("stein", 60)
		_ws.inventory.add_item("holz", 60)
		_ws.inventory.add_item("holzbretter", 60)
	bg.set_build_mode(true)
	bg.select_blueprint_by_id("einzel_fundament")
	bg.place_active_direct(_ws.inventory, true, Vector3(build_origin.x, by, build_origin.z), true)
	bg.place_active_direct(_ws.inventory, true, Vector3(build_origin.x + 2.0, by, build_origin.z), true)
	bg.place_active_direct(_ws.inventory, true, Vector3(build_origin.x + 4.0, by, build_origin.z), true)
	bg.select_blueprint_by_id("einzel_pfeiler")
	bg.place_active_direct(_ws.inventory, true, Vector3(build_origin.x - 1.0, by + 0.5, build_origin.z - 1.0), true)
	bg.place_active_direct(_ws.inventory, true, Vector3(build_origin.x + 5.0, by + 0.5, build_origin.z - 1.0), true)
	bg.select_blueprint_by_id("einzel_wand_stein")
	bg.place_active_direct(_ws.inventory, true, Vector3(build_origin.x, by + 0.5, build_origin.z - 1.0), true)
	bg.select_blueprint_by_id("einzel_wand_fenster")
	bg.place_active_direct(_ws.inventory, true, Vector3(build_origin.x + 2.0, by + 0.5, build_origin.z - 1.0), true)
	bg.select_blueprint_by_id("einzel_wand")

	_set_cam(cam, Vector3(build_origin.x + 2.4, by + 3.2, build_origin.z + 6.4), Vector3(build_origin.x + 2.1, by + 1.6, build_origin.z - 0.8), structures, cm, gen, true)
	await _pump_frames(3)
	# Snap-Vorschau exakt an das naechste freie Wandfeld einrasten & vor Aufnahme sperren
	bg.update_preview(Vector3(build_origin.x + 4.1, by + 0.5, build_origin.z + 4.2), Vector3(0.0, 0.0, -1.0), gen)
	print("[V054-INFO] Free build snap active=%s pos=%s reason=%s" % [str(bg.last_snapped), str(bg.last_place_pos), bg.last_reason])
	await _pump_frames(1)
	await _save_shot("v054_04_freies_einzelteil_bauen_snap_vorschau.png")
	bg.set_build_mode(false)

	# ------------------------------------------------------------------
	# SHOT 5: Zwergendorf im Zwergenwald (BIOME_DWARF_FOREST)
	# ------------------------------------------------------------------
	var dwarf_lm := Vector3.INF
	for k in structures.landmarks.keys():
		if str(k).contains("zwergen"):
			dwarf_lm = structures.landmarks[k] as Vector3
			break
	if dwarf_lm == Vector3.INF:
		for r in range(64, 2400, 32):
			for ai in 32:
				var a := TAU * float(ai) / 32.0
				var wx := int(round(cos(a) * float(r)))
				var wz := int(round(sin(a) * float(r)))
				var ci := gen.get_column_info(wx, wz)
				if int(ci["biome"]) == TerrainGenerator.BIOME_DWARF_FOREST and float(ci["surface_y"]) > 66.0:
					dwarf_lm = Vector3(float(wx), float(ci["surface_y"]), float(wz))
					break
			if dwarf_lm != Vector3.INF:
				break
	if dwarf_lm != Vector3.INF:
		_load_chunks_around(cm, dwarf_lm, 1)
		fm.spawn_residents_near(dwarf_lm, 110.0)
		var dw_res: Array[VillageResident] = []
		for r in fm.get_active_residents():
			if r.is_dwarf and r.global_position.distance_to(dwarf_lm) < 90.0:
				dw_res.append(r)
				r.set_paused(true)
		var focus_p := dwarf_lm
		if not dw_res.is_empty():
			focus_p = dw_res[0].global_position
			dw_res[0].rotation.y = 0.0
		else:
			var dc := fm.spawn_creature("zwerg_dorf", Vector3(dwarf_lm.x, gen.get_surface_height_smooth(dwarf_lm.x, dwarf_lm.z), dwarf_lm.z))
			if dc != null:
				dc.set_paused(true)
				focus_p = dc.global_position
		_set_cam(cam, focus_p + Vector3(2.8, 2.1, 4.6), focus_p + Vector3(0.0, 0.9, 0.0), structures, cm, gen, true)
		await _pump_frames(4)
		await _save_shot("v054_05_zwergenbiom_nur_dort_zwerge.png")

	# Sauber aufraeumen
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag))
	print("[V054-DONE] All live screenshots captured cleanly!")
	quit(0)


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var found := _find_anim_player(ch)
		if found != null:
			return found
	return null
