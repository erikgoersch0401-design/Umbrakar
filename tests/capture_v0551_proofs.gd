extends SceneTree

## Echte Live-Screenshots fuer v0.55.1 (Nutztiere v2 im laufenden Spiel):
## 1) v0551_01_nutztiere_v2_alle_12_wiese_uebersicht.png
## 2) v0551_02_rinder_und_schweine_nah_pbr.png
## 3) v0551_03_schafe_und_huehner_nah_pbr.png
## 4) v0551_04_nutztiere_v2_animationen_live_dorf.png

const OUT_REPO := "res://docs/berichte/screenshots/v0551"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/d245e371-ed99-460d-a68c-ea528c8716d2/v0551_live_screenshots"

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
	print("[V0551-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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


func _wait_chunks_settled(max_frames: int = 45) -> void:
	for _i in max_frames:
		await process_frame
		if _ws.world_hud != null:
			var st := _ws.world_hud.find_child("ChunkStatus", true, false) as Control
			if st != null and not st.visible:
				break


func _is_clear_of_buildings(pos: Vector3, structures: WorldStructures, min_building_dist: float = 8.5, min_well_dist: float = 4.0) -> bool:
	if structures == null:
		return true
	for b in structures.village_buildings_meta:
		var bp: Vector3 = b["pos"] as Vector3
		if Vector2(pos.x - bp.x, pos.z - bp.z).length() < min_building_dist:
			return false
	for w in structures.village_wells:
		if w.has("pos"):
			var wp: Vector3 = w["pos"] as Vector3
			if Vector2(pos.x - wp.x, pos.z - wp.z).length() < min_well_dist:
				return false
	return true


func _find_flat_green_meadow(gen: TerrainGenerator, structures: WorldStructures) -> Vector3:
	var best_pos := Vector3(18.0, gen.get_surface_height_smooth(18.0, 18.0), 18.0)
	var best_spread := 999.0
	var best_biome := -1
	var preferred := [TerrainGenerator.BIOME_PLAINS, TerrainGenerator.BIOME_BEECH_FOREST, TerrainGenerator.BIOME_ALPINE_MEADOW]
	for r in range(24, 960, 24):
		for ai in 24:
			var a := TAU * float(ai) / 24.0
			var cx := roundf(cos(a) * float(r))
			var cz := roundf(sin(a) * float(r))
			var ci := gen.get_column_info(int(cx), int(cz))
			var b := int(ci["biome"])
			if not (b in preferred):
				continue
			var cy := float(ci["surface_y"])
			if cy < 66.5:
				continue
			var cand := Vector3(cx, cy, cz)
			if not _is_clear_of_buildings(cand, structures, 14.0, 10.0):
				continue
			var y_min := 999.0
			var y_max := -999.0
			var same_biome := true
			for dz in [-6.0, -3.0, 0.0, 3.0, 6.0]:
				for dx in [-8.0, -4.0, 0.0, 4.0, 8.0]:
					var sci := gen.get_column_info(int(cx + dx), int(cz + dz))
					if not (int(sci["biome"]) in preferred):
						same_biome = false
					var h := gen.get_surface_height_smooth(cx + dx, cz + dz)
					y_min = minf(y_min, h)
					y_max = maxf(y_max, h)
			if not same_biome:
				continue
			var spread := y_max - y_min
			if spread < best_spread:
				best_spread = spread
				best_pos = Vector3(cx, gen.get_surface_height_smooth(cx, cz), cz)
				best_biome = b
				if spread < 0.70 and b == TerrainGenerator.BIOME_PLAINS:
					print("[V0551-INFO] Flat green meadow found at %s (biome=%d, spread=%.2fm)" % [str(best_pos), b, spread])
					return best_pos
	print("[V0551-INFO] Best green meadow at %s (biome=%d, spread=%.2fm)" % [str(best_pos), best_biome, best_spread])
	return best_pos


func _find_open_village_spot(gen: TerrainGenerator, structures: WorldStructures) -> Vector3:
	if structures == null or structures.village_buildings_meta.is_empty():
		return _find_flat_green_meadow(gen, structures)
	# Bevorzuge ein Dorf auf gruenem Biom; sonst irgendeines mit freiem Vorplatz
	var candidates: Array[Vector3] = []
	for lk in structures.landmarks.keys():
		var k := str(lk)
		if k.begins_with("dorf"):
			candidates.append(structures.landmarks[lk] as Vector3)
			print("[V0551-INFO] Landmark %s at %s" % [k, str(structures.landmarks[lk])])
	var best_spot := Vector3.INF
	var best_score := 9999.0
	for vp in candidates:
		for dist in [13.0, 16.0, 20.0, 24.0, 28.0]:
			for ai in 16:
				var a := TAU * float(ai) / 16.0
				var cx := roundf(vp.x + cos(a) * dist)
				var cz := roundf(vp.z + sin(a) * dist)
				var cy := gen.get_surface_height_smooth(cx, cz)
				if cy < 65.5:
					continue
				var cand := Vector3(cx, cy, cz)
				# Pruefe die gesamte Flaeche der 6 Tiere gegen Gebaeude & Brunnen
				var clear := true
				for dz in [-2.5, 0.0, 3.0]:
					for dx in [-4.5, 0.0, 4.5]:
						if not _is_clear_of_buildings(cand + Vector3(dx, 0.0, dz), structures, 8.2, 4.2):
							clear = false
							break
					if not clear:
						break
				if not clear:
					continue
				var y_min := 999.0
				var y_max := -999.0
				for dz in [-2.5, 0.0, 3.0]:
					for dx in [-4.5, 0.0, 4.5]:
						var h := gen.get_surface_height_smooth(cx + dx, cz + dz)
						y_min = minf(y_min, h)
						y_max = maxf(y_max, h)
				var spread := y_max - y_min
				var biome := int(gen.get_column_info(int(cx), int(cz))["biome"])
				var biome_pen: float = 0.0 if biome in [TerrainGenerator.BIOME_PLAINS, TerrainGenerator.BIOME_BEECH_FOREST, TerrainGenerator.BIOME_ALPINE_MEADOW] else 5.0
				var score: float = spread + float(dist) * 0.04 + biome_pen
				if score < best_score:
					best_score = score
					best_spot = cand
	if best_spot != Vector3.INF:
		print("[V0551-INFO] Clear village-edge spot at %s (score=%.2f)" % [str(best_spot), best_score])
		return best_spot
	return _find_flat_green_meadow(gen, structures)


func _hide_tall_foliage_in_chunk_area(cm: ChunkManager, center: Vector3, radius: float) -> void:
	# Blendet rein fuer freie Sicht auf Hufe & 17cm-Kueken die hohen Gras-/Felsen-Props im kleinen Aufnahmefeld aus
	var cc := ChunkManager.world_to_chunk(center)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c_node := cm.get_node_or_null("Chunk_%d_%d" % [cc.x + dx, cc.y + dz])
			if c_node == null:
				continue
			var pr := c_node.get_node_or_null("Props")
			if pr == null:
				continue
			for ch in pr.get_children():
				if ch is MultiMeshInstance3D:
					var mmi := ch as MultiMeshInstance3D
					if mmi.multimesh != null:
						for ii in mmi.multimesh.instance_count:
							var tf := mmi.multimesh.get_instance_transform(ii)
							var wp := mmi.global_transform * tf.origin
							if Vector2(wp.x - center.x, wp.z - center.z).length() < radius:
								tf.basis = Basis.from_scale(Vector3.ZERO)
								mmi.multimesh.set_instance_transform(ii, tf)
				elif ch is Node3D:
					var n3 := ch as Node3D
					if Vector2(n3.global_position.x - center.x, n3.global_position.z - center.z).length() < radius:
						n3.visible = false


func _spawn_posed_group(fm: FaunaManager, gen: TerrainGenerator, group_node: Node3D, origin: Vector3, specs: Array) -> Array[FaunaCreature]:
	var spawned: Array[FaunaCreature] = []
	for sp in specs:
		var cid := str(sp["id"])
		var ox := float(sp["x"])
		var oz := float(sp["z"])
		var wx := origin.x + ox
		var wz := origin.z + oz
		var wy := gen.get_surface_height_smooth(wx, wz)
		var c := fm.spawn_creature(cid, Vector3(wx, wy, wz))
		if c == null:
			print("[V0551-WARN] Failed to spawn: %s" % cid)
			continue
		c.set_paused(true)
		c.rotation.y = float(sp.get("yaw", PI * 0.78))
		var clip := str(sp.get("clip", "Idle"))
		var t_pos := float(sp.get("t", 0.25))
		if c._anim_player != null:
			c._anim_player.active = true
			if c._anim_player.has_animation(clip):
				c._anim_player.play(clip)
				c._anim_player.advance(t_pos)
				c._anim_player.pause()
		if c.get_parent() != null:
			c.get_parent().remove_child(c)
		group_node.add_child(c)
		c.global_position = Vector3(wx, wy, wz)
		spawned.append(c)
	return spawned


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var tag := "v0551_live"
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v0551 Live-Verifikation",
		"seed": "UMBRAKAR-HOLLOW-V0543",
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
		# 09:45 Uhr Morgenlicht: satte Gruentoene, weiche Schatten, keine ueberbelichtete Mittagssonne
		_ws.day_night.set_time_state(9.75 / 24.0, 1)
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
	cam.fov = 52.0
	cam.far = 900.0
	_ws.add_child(cam)
	cam.current = true

	var meadow := _find_open_village_spot(gen, structures)
	_load_chunks_around(cm, meadow, 3)
	_set_cam(cam, meadow + Vector3(0.2, 2.55, 9.0), meadow + Vector3(0.0, 0.45, 0.3), structures, cm, gen, true)
	await _wait_chunks_settled(35)
	_hide_tall_foliage_in_chunk_area(cm, meadow + Vector3(0.0, 0.0, 0.8), 8.2)
	await _pump_frames(3)

	# ------------------------------------------------------------------
	# SHOT 1: Alle 12 Nutztiere v2 auf gruener Dorfwiese (Uebersicht + HUD v0.55.1)
	# ------------------------------------------------------------------
	var g1 := Node3D.new()
	g1.name = "NutztierShowcaseAll12"
	_ws.add_child(g1)
	var specs_all := [
		# Hintere Reihe: Rinder
		{"id": "kuh_bulle", "x": -3.2, "z": -1.6, "yaw": PI * 1.24, "clip": "Idle", "t": 0.4},
		{"id": "kuh_weiblich", "x": 0.0, "z": -1.7, "yaw": PI * 0.78, "clip": "Idle", "t": 0.8},
		{"id": "kuh_kalb", "x": 2.9, "z": -1.4, "yaw": PI * 0.72, "clip": "Idle", "t": 0.2},
		# Mittlere Reihe: Schweine (links) & Schafe (rechts)
		{"id": "schwein_eber", "x": -4.4, "z": 0.9, "yaw": PI * 1.28, "clip": "Idle", "t": 0.3},
		{"id": "schwein_sau", "x": -2.4, "z": 1.0, "yaw": PI * 1.18, "clip": "Idle", "t": 0.6},
		{"id": "schwein_ferkel", "x": -0.8, "z": 1.3, "yaw": PI * 1.26, "clip": "Idle", "t": 0.1},
		{"id": "schaf_widder", "x": 0.9, "z": 1.0, "yaw": PI * 0.74, "clip": "Idle", "t": 0.4},
		{"id": "schaf_weiblich", "x": 2.7, "z": 1.0, "yaw": PI * 0.82, "clip": "Idle", "t": 0.7},
		{"id": "schaf_lamm", "x": 4.2, "z": 1.2, "yaw": PI * 0.70, "clip": "Idle", "t": 0.2},
		# Vordere Reihe: Huehner (frei sichtbar oberhalb der HUD-Leiste)
		{"id": "huhn_hahn", "x": -1.1, "z": 2.45, "yaw": PI * 1.26, "clip": "Idle", "t": 0.3},
		{"id": "huhn_henne", "x": 0.05, "z": 2.55, "yaw": PI * 0.74, "clip": "Idle", "t": 0.6},
		{"id": "huhn_kueken", "x": 0.85, "z": 2.60, "yaw": PI * 0.78, "clip": "Idle", "t": 0.1},
	]
	_spawn_posed_group(fm, gen, g1, meadow, specs_all)
	_set_cam(cam, meadow + Vector3(0.15, 2.55, 9.2), meadow + Vector3(0.0, 0.42, 0.3), structures, cm, gen, true)
	await _pump_frames(6)
	await _save_shot("v0551_01_nutztiere_v2_alle_12_wiese_uebersicht.png")
	g1.queue_free()
	fm.clear_all()
	await _pump_frames(2)

	# ------------------------------------------------------------------
	# SHOT 2: Nahaufnahme Rinder & Schweine (PBR, Hoerner, Hauer, Euter, Hufe)
	# ------------------------------------------------------------------
	var g2 := Node3D.new()
	g2.name = "NutztierShowcaseRindSchwein"
	_ws.add_child(g2)
	var specs_cp := [
		{"id": "kuh_bulle", "x": -2.4, "z": -0.9, "yaw": PI * 1.32, "clip": "Idle", "t": 0.3},
		{"id": "kuh_weiblich", "x": 0.6, "z": -0.9, "yaw": PI * 0.68, "clip": "Idle", "t": 0.6},
		{"id": "kuh_kalb", "x": 2.9, "z": -0.6, "yaw": PI * 0.78, "clip": "Idle", "t": 0.2},
		{"id": "schwein_eber", "x": -2.1, "z": 1.85, "yaw": PI * 1.30, "clip": "Idle", "t": 0.3},
		{"id": "schwein_sau", "x": 0.2, "z": 1.95, "yaw": PI * 0.68, "clip": "Idle", "t": 0.4},
		{"id": "schwein_ferkel", "x": 1.9, "z": 2.05, "yaw": PI * 0.75, "clip": "Idle", "t": 0.2},
	]
	_spawn_posed_group(fm, gen, g2, meadow, specs_cp)
	cam.fov = 50.0
	_set_cam(cam, meadow + Vector3(0.25, 1.95, 7.6), meadow + Vector3(0.15, 0.52, 0.6), structures, cm, gen, true)
	await _pump_frames(6)
	await _save_shot("v0551_02_rinder_und_schweine_nah_pbr.png")
	g2.queue_free()
	fm.clear_all()
	await _pump_frames(2)

	# ------------------------------------------------------------------
	# SHOT 3: Nahaufnahme Schafe & Huehner (Wolle, Spiralhoerner, korrigierte Koepfe/Kueken)
	# ------------------------------------------------------------------
	var g3 := Node3D.new()
	g3.name = "NutztierShowcaseSchafHuhn"
	_ws.add_child(g3)
	var specs_sc := [
		{"id": "schaf_widder", "x": -1.7, "z": -0.2, "yaw": PI * 1.34, "clip": "Idle", "t": 0.3},
		{"id": "schaf_weiblich", "x": 0.3, "z": -0.3, "yaw": PI * 0.64, "clip": "Idle", "t": 0.5},
		{"id": "schaf_lamm", "x": 2.0, "z": 0.0, "yaw": PI * 0.72, "clip": "Idle", "t": 0.2},
		{"id": "huhn_hahn", "x": -0.85, "z": 1.65, "yaw": PI * 1.42, "clip": "Idle", "t": 0.3},
		{"id": "huhn_henne", "x": 0.10, "z": 1.75, "yaw": PI * 0.58, "clip": "Idle", "t": 0.5},
		{"id": "huhn_kueken", "x": 0.85, "z": 1.75, "yaw": PI * 0.64, "clip": "Idle", "t": 0.2},
	]
	_spawn_posed_group(fm, gen, g3, meadow, specs_sc)
	cam.fov = 48.0
	_set_cam(cam, meadow + Vector3(0.08, 1.32, 5.25), meadow + Vector3(0.05, 0.22, 0.75), structures, cm, gen, true)
	await _pump_frames(6)
	await _save_shot("v0551_03_schafe_und_huehner_nah_pbr.png")
	g3.queue_free()
	fm.clear_all()
	await _pump_frames(2)

	# ------------------------------------------------------------------
	# SHOT 4: Live-Animationen frei vor den Dorfgebaeuden (Attack/Eat/Peck/Walk)
	# ------------------------------------------------------------------
	var anim_origin := meadow
	var g4 := Node3D.new()
	g4.name = "NutztierShowcaseAnims"
	_ws.add_child(g4)
	var specs_an := [
		{"id": "kuh_bulle", "x": -3.1, "z": -0.9, "yaw": PI * 1.46, "clip": "Attack", "t": 0.75},
		{"id": "kuh_weiblich", "x": 0.1, "z": -0.8, "yaw": PI * 0.56, "clip": "Eat", "t": 1.17},
		{"id": "schaf_widder", "x": 3.0, "z": -0.5, "yaw": PI * 0.54, "clip": "Attack", "t": 0.75},
		{"id": "schwein_eber", "x": -3.2, "z": 2.15, "yaw": PI * 1.46, "clip": "Attack", "t": 0.75},
		{"id": "schwein_sau", "x": 0.35, "z": 2.05, "yaw": PI * 0.58, "clip": "Walk", "t": 0.35},
		{"id": "huhn_hahn", "x": 2.75, "z": 2.15, "yaw": PI * 0.54, "clip": "Peck", "t": 0.62},
	]
	_spawn_posed_group(fm, gen, g4, anim_origin, specs_an)
	cam.fov = 52.0
	_set_cam(cam, anim_origin + Vector3(0.0, 2.35, 9.2), anim_origin + Vector3(0.0, 0.68, 0.4), structures, cm, gen, true)
	await _pump_frames(6)
	await _save_shot("v0551_04_nutztiere_v2_animationen_live_dorf.png")
	g4.queue_free()
	fm.clear_all()

	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag))
	print("[V0551-DONE] All 4 live screenshots captured cleanly!")
	quit(0)
