extends SceneTree

## Echte Live-Test-Screenshots aus dem laufenden Umbrakar: Hollow (Godot 4.8) fuer Etappe 2 (Grafik-Upgrade):
## 1. e2_01_gigant_berg_tag.png          — Gigant-Berg bei klarem Tageslicht (vs. Ziel 01 / Ziel_Berg)
## 2. e2_02_wasser_see_ufer.png          — Klares See-/Kuestenufer mit Flachwasser-Tuerkis & Spuelsaum (vs. Ziel 02 / 07)
## 3. e2_03_fluss_ufer_schaum.png        — Fliessender Fluss mit Stroemung, Uferschaum & Uferbewuchs (vs. Ziel 03)
## 4. e2_04_wald_nadel_laub_boden.png    — Dichter Nadel-/Laubwald mit Wurzeln, Farnen & Wildblumen (vs. Ziel 04/05/06)
## 5. e2_05_hang_erde_felsen.png         — Geschichteter Hang (Oberboden/Lehm) & eingebettete Felsen (vs. Ziel 08/09)
## 6. e2_06_steinarten_galerie.png       — Alle 9 echten HollowRocks-Steinarten im Live-Sonnenlicht (vs. Ziel 10)
## 7. e2_07_regen_talnebel.png           — Schraege Regen-Straehnen, nasse Felsen & kontrastreicher Talnebel (vs. Ziel 11)
## 8. e2_08_gesamtlandschaft_tag.png     — Alpines Gesamtpanorama am Tag mit blauer Luftperspektive (vs. Ziel 12)
## 9. e2_09_gesamtlandschaft_abend.png   — Identische Perspektive im Abendlicht mit Alpengluehen & blauen Talschatten (vs. Ziel 13)

const OUT_REPO := "res://docs/berichte/screenshots/etappe2_grafik"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/e8b9b159-a261-4a64-8af4-dff558f47922/etappe2_live_screenshots"

var _ws: Node = null


func _init() -> void:
	call_deferred("_run")


func _pump_frames(n: int, delay_ms: int = 16) -> void:
	for _i in n:
		if delay_ms > 0:
			OS.delay_msec(delay_ms)
		await process_frame


func _wait_area_loaded(cm: ChunkManager, dt: DistantTerrain, _center_pos: Vector3, min_local_vis: int = 96, max_ms: int = 16000) -> void:
	var t0 := Time.get_ticks_msec()
	var iter := 0
	while (Time.get_ticks_msec() - t0) < max_ms:
		# Mehrere Commit-Ticks je Render-Frame pumpen (verhindert llvmpipe-Flaschenhals beim Laden!)
		for _k in 8:
			cm._process(0.016)
			OS.delay_msec(10)
		if dt != null:
			dt._process(0.016)
		await process_frame
		iter += 1
		var dt_ok := (dt == null) or (dt.is_ready() and dt.is_far_ring_ready())
		var vis_ok := cm.get_visible_chunk_count() >= min_local_vis or cm.get_pending_count() <= 16
		if dt_ok and vis_ok and iter >= 4:
			break
	if _ws != null and _ws.has_method("_update_distant_ocean"):
		_ws._update_distant_ocean(true)
	await _pump_frames(3, 12)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[E2-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d | %s" % [
		fname, e1, e2, img.get_width(), img.get_height(), _ws.execute_console_command("/perf")
	])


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


func _hide_fp_hands(player: PlayerController) -> void:
	if player._fp_tool_rig != null:
		player._fp_tool_rig.visible = false
	if player._fp_tool_rig_left != null:
		player._fp_tool_rig_left.visible = false


func _place_cam(pos: Vector3, yaw: float, pitch: float) -> void:
	var player: PlayerController = _ws.player
	player.global_position = pos
	player._yaw = yaw
	player._pitch = pitch
	player.rotation.y = yaw
	if player._camera_pivot != null:
		player._camera_pivot.rotation.x = pitch
	if player.has_method("set_third_person"):
		player.set_third_person(false)
	_hide_fp_hands(player)
	player.set_paused(true)


func _look_angles(from_pos: Vector3, to_pos: Vector3) -> Vector2:
	var d := (to_pos - from_pos).normalized()
	var yaw := atan2(-d.x, -d.z)
	var pitch := asin(clampf(d.y, -0.92, 0.92))
	return Vector2(yaw, pitch)


func _move_and_load(cm: ChunkManager, dt: DistantTerrain, ws_struct: WorldStructures, gen: TerrainGenerator, cam_pos: Vector3, look_pos: Vector3, min_vis: int = 96) -> void:
	var ang := _look_angles(cam_pos, look_pos)
	var fwd := (look_pos - cam_pos).normalized()
	_place_cam(cam_pos, ang.x, ang.y)
	cm.update_player_position(cam_pos, fwd, false, 6.0, Vector3.ZERO)
	HollowMaterials.update_biome_maps(gen, cam_pos, true)
	if dt != null:
		dt.update_player_position(cam_pos, Vector3(fwd.x, 0.0, fwd.z))
	if ws_struct != null:
		ws_struct.update_visibility(cam_pos, _ws._get_structure_visibility_radius_m())
	await _wait_area_loaded(cm, dt, cam_pos, min_vis, 14000)
	_hide_fp_hands(_ws.player)
	_ws._update_underwater_mood()
	if _ws.weather_system != null:
		_ws.weather_system.global_position = cam_pos + Vector3(0.0, 14.0, 0.0)
	await _pump_frames(3, 12)


func _set_weather(wname: String) -> void:
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather(wname, true)
		_ws._on_weather_changed(wname)


func _sample_slope(gen: TerrainGenerator, x: float, z: float, step: float = 2.0) -> float:
	var hx1 := gen.sample_surface_height_fast(x + step, z)
	var hx0 := gen.sample_surface_height_fast(x - step, z)
	var hz1 := gen.sample_surface_height_fast(x, z + step)
	var hz0 := gen.sample_surface_height_fast(x, z - step)
	var gx := (hx1 - hx0) / (2.0 * step)
	var gz := (hz1 - hz0) / (2.0 * step)
	return sqrt(gx * gx + gz * gz)


func _find_shore_spot(gen: TerrainGenerator, origin: Vector3) -> Dictionary:
	# Suche sanft abfallenden Sand-/See-Uferabschnitt mit Flachwasser + tieferem Wasser
	var sea := float(TerrainGenerator.SEA_LEVEL)
	var shore_res := gen.find_nearest_biome(origin.x, origin.z, TerrainGenerator.BIOME_SHORE, 2400)
	var sx := float(shore_res.get("wx", origin.x))
	var sz := float(shore_res.get("wz", origin.z))
	var best_score := -1e9
	var best := {"cam": Vector3(sx, sea + 4.0, sz), "look": Vector3(sx + 40.0, sea, sz)}
	for r_i in range(0, 32):
		var rad := 16.0 + float(r_i) * 14.0
		for a_i in 16:
			var ang := float(a_i) * (TAU / 16.0)
			var cx := sx + cos(ang) * rad
			var cz := sz + sin(ang) * rad
			var h := gen.sample_surface_height_fast(cx, cz)
			if h < sea + 1.4 or h > sea + 5.5:
				continue
			# Finde Richtung ins Wasser (flach -> tief)
			for dir_i in 8:
				var da := float(dir_i) * (TAU / 8.0)
				var dx := cos(da)
				var dz := sin(da)
				var h10 := gen.sample_surface_height_fast(cx + dx * 12.0, cz + dz * 12.0)
				var h28 := gen.sample_surface_height_fast(cx + dx * 28.0, cz + dz * 28.0)
				var h60 := gen.sample_surface_height_fast(cx + dx * 60.0, cz + dz * 60.0)
				# Ideal: h10 nahe Wasseroberflaeche (Spuelsaum), h28 flaches Tuerkis (61..63), h60 tiefer (< 58)
				if h10 > sea - 1.5 and h10 < sea + 1.2 and h28 < sea - 0.6 and h28 > sea - 4.2 and h60 < sea - 4.5:
					var score := (sea - h60) * 0.4 - absf(h28 - (sea - 2.0)) * 2.5 - absf(h - (sea + 2.8)) * 1.5
					if score > best_score:
						best_score = score
						# Kamera leicht schraeg am Ufer fuer Sand->Nass->Flachwasser->Tiefenwasser-Blick
						var side := Vector3(-dz, 0.0, dx)
						var cam_p := Vector3(cx, h + 3.2, cz)
						var look_p := Vector3(cx + dx * 36.0 + side.x * 16.0, sea - 1.2, cz + dz * 36.0 + side.z * 16.0)
						best = {"cam": cam_p, "look": look_p}
	return best


func _find_river_spot(gen: TerrainGenerator, origin: Vector3) -> Dictionary:
	var sea := float(TerrainGenerator.SEA_LEVEL)
	var best_score := -1e9
	var best := {"cam": Vector3(origin.x, sea + 5.0, origin.z), "look": Vector3(origin.x + 30.0, sea, origin.z)}
	for gx in range(-36, 37, 2):
		for gz in range(-36, 37, 2):
			var wx := origin.x + float(gx) * 18.0
			var wz := origin.z + float(gz) * 18.0
			var rf := gen.sample_river_flow_fast(wx, wz)
			if rf.z < 0.30:
				continue
			var h := gen.sample_surface_height_fast(wx, wz)
			if h > sea - 0.6 or h < sea - 7.5:
				continue
			# Pruefe Ufer rechts/links senkrecht zur Flussrichtung
			var fdir := Vector2(rf.x, rf.y).normalized()
			var perp := Vector2(-fdir.y, fdir.x)
			var bank_h := gen.sample_surface_height_fast(wx + perp.x * 16.0, wz + perp.y * 16.0)
			var bank_sign := 1.0
			var bank_h2 := gen.sample_surface_height_fast(wx - perp.x * 16.0, wz - perp.y * 16.0)
			if bank_h2 > bank_h:
				bank_h = bank_h2
				bank_sign = -1.0
			if bank_h < sea + 1.2 or bank_h > sea + 10.0:
				continue
			# Pruefe 32m flussabwaerts bleibt Wasser sichtbar
			var h_fwd := gen.sample_surface_height_fast(wx + fdir.x * 32.0, wz + fdir.y * 32.0)
			if h_fwd > sea - 0.3:
				continue
			var score := rf.z * 12.0 + clampf(bank_h - sea, 0.0, 6.0) - absf(h - (sea - 2.6))
			if score > best_score:
				best_score = score
				var bx := wx + perp.x * bank_sign * 13.0
				var bz := wz + perp.y * bank_sign * 13.0
				var bh := maxf(gen.sample_surface_height_fast(bx, bz), sea + 1.5)
				best = {
					"cam": Vector3(bx, bh + 3.8, bz),
					"look": Vector3(wx + fdir.x * 38.0, sea - 0.6, wz + fdir.y * 38.0)
				}
	return best


func _find_forest_spot(gen: TerrainGenerator, origin: Vector3) -> Dictionary:
	# Suche Waldrand-Uebergang (offene Wiese/Strand -> dichter Nadel-/Laubwald), damit kein Ast direkt vor der Linse haengt
	var sea := float(TerrainGenerator.SEA_LEVEL)
	var fres := gen.find_nearest_biome(origin.x, origin.z, TerrainGenerator.BIOME_FOREST, 1400)
	var fx := float(fres.get("wx", origin.x))
	var fz := float(fres.get("wz", origin.z))
	# Kamera leicht erhoeht (5.8 m) auf sanftem Waldrücken mit tiefem Blick in Stämme, Kronen, Farne & Wildblumen
	for r_i in 18:
		var rad := 20.0 + float(r_i) * 14.0
		for a_i in 12:
			var ang := float(a_i) * (TAU / 12.0)
			var cx := fx + cos(ang) * rad
			var cz := fz + sin(ang) * rad
			var h := gen.sample_surface_height_fast(cx, cz)
			if h < sea + 5.5 or h > sea + 30.0:
				continue
			var b_cam := int(gen.get_column_info(int(cx), int(cz))["biome"])
			if b_cam != TerrainGenerator.BIOME_PLAINS and b_cam != TerrainGenerator.BIOME_SHORE:
				continue
			for d_i in 8:
				var da := float(d_i) * (TAU / 8.0)
				var lx := cx + cos(da) * 26.0
				var lz := cz + sin(da) * 26.0
				var b_look := int(gen.get_column_info(int(lx), int(lz))["biome"])
				if b_look == TerrainGenerator.BIOME_FOREST or b_look == TerrainGenerator.BIOME_BEECH_FOREST:
					var lh := gen.sample_surface_height_fast(lx, lz)
					return {"cam": Vector3(cx, h + 2.6, cz), "look": Vector3(lx, lh + 4.2, lz)}
	var fh := gen.sample_surface_height_fast(fx + 14.0, fz + 18.0)
	var lh2 := gen.sample_surface_height_fast(fx + 42.0, fz - 8.0)
	return {"cam": Vector3(fx + 14.0, fh + 5.2, fz + 18.0), "look": Vector3(fx + 42.0, lh2 + 3.4, fz - 8.0)}


func _find_steep_slope_spot(gen: TerrainGenerator, origin: Vector3) -> Dictionary:
	# Suche echte steile, sonnenbeschienene Boeschung (sl 0.72..1.35 -> normal.y 0.59..0.81) fuer 3-Schicht-Hang-Erde & Felsen (Ziel 08/09)
	var sea := float(TerrainGenerator.SEA_LEVEL)
	var best_score := -1e9
	var best_info := ""
	var best := {"cam": Vector3(origin.x, sea + 14.0, origin.z), "look": Vector3(origin.x + 12.0, sea + 16.0, origin.z)}
	var anchors: Array[Vector2] = [Vector2(origin.x, origin.z)]
	var sc := ChunkManager.world_to_chunk(origin)
	var brx := int(floor(float(sc.x) / float(GigantMountain.REGION_CHUNKS)))
	var brz := int(floor(float(sc.y) / float(GigantMountain.REGION_CHUNKS)))
	for rdz in range(-5, 6):
		for rdx in range(-5, 6):
			var m := gen.gigant_mountain.get_mountain_in_region(brx + rdx, brz + rdz)
			if m.is_empty():
				continue
			var mx := float(m["center_wx"])
			var mz := float(m["center_wz"])
			if gen.sample_surface_height_fast(mx, mz) >= 155.0:
				anchors.append(Vector2(mx, mz))
				break
		if anchors.size() >= 2:
			break
	for anchor in anchors:
		for gx in range(-28, 29, 2):
			for gz in range(-28, 29, 2):
				var wx := anchor.x + float(gx) * 12.0
				var wz := anchor.y + float(gz) * 12.0
				var v := gen.sample_surface_fast_v4(wx, wz)
				var h := v.x
				var b_h := int(round(v.y))
				if h < sea + 6.0 or h > 88.0:
					continue
				if b_h == TerrainGenerator.BIOME_FROST_TUNDRA or b_h == TerrainGenerator.BIOME_SAND_MOUNTAIN or b_h == TerrainGenerator.BIOME_OCEAN:
					continue
				var hx1 := gen.sample_surface_height_fast(wx + 2.0, wz)
				var hx0 := gen.sample_surface_height_fast(wx - 2.0, wz)
				var hz1 := gen.sample_surface_height_fast(wx, wz + 2.0)
				var hz0 := gen.sample_surface_height_fast(wx, wz - 2.0)
				var grad := Vector2((hx1 - hx0) * 0.25, (hz1 - hz0) * 0.25)
				var sl := grad.length()
				if sl < 0.72 or sl > 1.75:
					continue
				var down_dir := -grad.normalized()
				# Nachmittags-Sonne (14:30) in DayNightCycle steht bei sky_sun_dir ~= (-0.52, +0.79, -0.52)
				var sun_2d := Vector2(-0.52, -0.52).normalized()
				var sun_align := down_dir.dot(sun_2d)
				if sun_align < 0.45:
					continue
				var cx := wx + down_dir.x * 16.0
				var cz := wz + down_dir.y * 16.0
				var cv := gen.sample_surface_fast_v4(cx, cz)
				var ch := cv.x
				var b_cam := int(round(cv.y))
				if ch > h - 4.5:
					continue
				var cam_open := (ch <= sea + 2.0) or (b_cam == TerrainGenerator.BIOME_PLAINS) or (b_cam == TerrainGenerator.BIOME_SHORE) or (b_cam == TerrainGenerator.BIOME_ALPINE_MEADOW) or (b_cam == TerrainGenerator.BIOME_MOUNTAIN)
				if not cam_open:
					continue
				var cam_y := maxf(ch + 4.0, sea + 3.0)
				var green_bonus := 10.0 if (b_h == TerrainGenerator.BIOME_ALPINE_MEADOW or b_h == TerrainGenerator.BIOME_PLAINS or b_h == TerrainGenerator.BIOME_MOUNTAIN) else 4.0
				var score := (1.0 - absf(sl - 1.08)) * 20.0 + green_bonus + sun_align * 16.0 + clampf(h - ch, 4.5, 18.0) * 0.5
				if score > best_score:
					best_score = score
					var ny := 1.0 / sqrt(1.0 + sl * sl)
					best_info = "wx=%.1f wz=%.1f h=%.1f ch=%.1f sl=%.2f ny=%.2f sun=%.2f b_h=%d b_cam=%d" % [wx, wz, h, ch, sl, ny, sun_align, b_h, b_cam]
					best = {
						"cam": Vector3(cx, cam_y, cz),
						"look": Vector3(wx, h - 1.2, wz)
					}
	print("[E2-SLOPE] %s" % best_info)
	return best


func _find_flat_meadow(gen: TerrainGenerator, origin: Vector3) -> Vector3:
	# Offene, sonnige Wiese/Strandterrasse OHNE Baumkronen ueber den 9 Ausstellungs-Steinen (Ziel 10)
	var sea := float(TerrainGenerator.SEA_LEVEL)
	var pres := gen.find_nearest_biome(origin.x, origin.z, TerrainGenerator.BIOME_PLAINS, 1800)
	var px := float(pres.get("wx", origin.x))
	var pz := float(pres.get("wz", origin.z))
	var base_list: Array[Vector2] = [Vector2(px, pz), Vector2(origin.x, origin.z)]
	for base_p in base_list:
		for r_i in 26:
			var rad := 10.0 + float(r_i) * 12.0
			for a_i in 12:
				var ang := float(a_i) * (TAU / 12.0)
				var cx := base_p.x + cos(ang) * rad
				var cz := base_p.y + sin(ang) * rad
				var h := gen.sample_surface_height_fast(cx, cz)
				if h < sea + 1.8 or h > sea + 14.0 or _sample_slope(gen, cx, cz, 5.0) >= 0.08:
					continue
				var b_m := int(gen.get_column_info(int(cx), int(cz))["biome"])
				if b_m == TerrainGenerator.BIOME_SHORE or b_m == TerrainGenerator.BIOME_PLAINS:
					# Pruefe freie Umgebung 8m voraus (fuer die 2 Reihen Steine)
					if _sample_slope(gen, cx, cz - 6.0, 4.0) < 0.10 and gen.sample_surface_height_fast(cx, cz - 6.0) > sea + 1.6:
						return Vector3(cx, h, cz)
	return Vector3(origin.x, gen.sample_surface_height_fast(origin.x, origin.z), origin.z)


func _audit_rock_aabbs() -> void:
	print("[E2-ROCK-AABB] --- Pruefung HollowRocks Mesh-AABBs vs. ARCHETYPE_COLLIDER_BOUNDS ---")
	for arch in HollowRocks.ARCHETYPE_COLLIDER_BOUNDS.keys():
		var m := HollowRocks.get_archetype_mesh(str(arch))
		var ab := m.get_aabb()
		var expected: Dictionary = HollowRocks.ARCHETYPE_COLLIDER_BOUNDS[arch]
		var exp_rx := float(expected["rx"])
		var exp_rz := float(expected["rz"])
		var exp_miny := float(expected["min_y"])
		var exp_maxy := float(expected["max_y"])
		var act_rx := maxf(absf(ab.position.x), absf(ab.end.x))
		var act_rz := maxf(absf(ab.position.z), absf(ab.end.z))
		print("[E2-ROCK-AABB] %-16s rx=%.2f(exp=%.2f) rz=%.2f(exp=%.2f) minY=%.2f(exp=%.2f) maxY=%.2f(exp=%.2f)" % [
			str(arch), act_rx, exp_rx, act_rz, exp_rz, ab.position.y, exp_miny, ab.end.y, exp_maxy
		])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	_audit_rock_aabbs()

	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	await process_frame

	_ws.load_world({
		"id": "e2_live_shots",
		"name": "Etappe 2 Grafik-Upgrade Live-Verifikation",
		"seed": "482917305",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_e2_shots", 14)

	for _w in 24:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(4, 20)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var dn: DayNightCycle = _ws.day_night
	var dt: DistantTerrain = _ws._distant_terrain
	var player: PlayerController = _ws.player
	var ws_struct := _ws.get_node_or_null("WorldStructures") as WorldStructures

	_ws._is_paused = false
	paused = false
	player.mouse_captured_enabled = false
	if _ws.world_hud != null:
		_ws.world_hud.visible = false
	if _ws.debug_overlay != null:
		_ws.debug_overlay.visible = false
	_ws._apply_performance_preset("Hoch")
	player.set_game_mode(PlayerController.GameMode.SPECTATOR)
	player.set_fly_mode(true)
	_set_weather("Klar")

	var spawn_pos := gen.find_spawn_position()
	var spawn_chunk := ChunkManager.world_to_chunk(spawn_pos)

	var only_e2_05 := ("--only-e2-05" in OS.get_cmdline_user_args())
	if only_e2_05:
		dn.set_time_state(14.5 / 24.0, 1)
		_set_weather("Klar")
		var slope_only := _find_steep_slope_spot(gen, spawn_pos)
		await _move_and_load(cm, dt, ws_struct, gen, slope_only["cam"], slope_only["look"], 96)
		await _save_shot("e2_05_hang_erde_felsen.png")
		cm.shutdown()
		HollowMaterials.shutdown_async_biome_maps()
		if dt != null and is_instance_valid(dt):
			dt.shutdown()
		_ws.queue_free()
		await process_frame
		_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_e2_shots"))
		quit(0)
		return

	# Finde echten, hoch aufragenden Gigant-Berg (peak_h >= 155 m) mit gruenem Wald-/Gebirgs-Vorland (nicht Frosttundra!)
	var g_cx := spawn_pos.x + 800.0
	var g_cz := spawn_pos.z - 800.0
	var g_peak_h := 80.0
	var best_g_score := -1e9
	var brx := int(floor(float(spawn_chunk.x) / float(GigantMountain.REGION_CHUNKS)))
	var brz := int(floor(float(spawn_chunk.y) / float(GigantMountain.REGION_CHUNKS)))
	for rdz in range(-7, 8):
		for rdx in range(-7, 8):
			var m := gen.gigant_mountain.get_mountain_in_region(brx + rdx, brz + rdz)
			if m.is_empty():
				continue
			var mx := float(m["center_wx"])
			var mz := float(m["center_wz"])
			var ph := gen.sample_surface_height_fast(mx, mz)
			if ph < 155.0:
				continue
			var b_foot := int(gen.get_column_info(int(mx + 120.0), int(mz + 340.0))["biome"])
			var is_tundra := (b_foot == TerrainGenerator.BIOME_FROST_TUNDRA)
			var is_green := (b_foot == TerrainGenerator.BIOME_FOREST or b_foot == TerrainGenerator.BIOME_BEECH_FOREST or b_foot == TerrainGenerator.BIOME_PLAINS or b_foot == TerrainGenerator.BIOME_ALPINE_MEADOW or b_foot == TerrainGenerator.BIOME_MOUNTAIN)
			var dist_sp := Vector2(mx - spawn_pos.x, mz - spawn_pos.z).length()
			var sc := ph * 2.4 - dist_sp * 0.018 + (160.0 if is_green else 0.0) - (220.0 if is_tundra else 0.0)
			if sc > best_g_score:
				best_g_score = sc
				g_cx = mx
				g_cz = mz
				g_peak_h = ph
	var g_foot_b := int(gen.get_column_info(int(g_cx + 120.0), int(g_cz + 340.0))["biome"])
	print("[E2-GIGANT] center=(%.1f, %.1f) peak_h=%.1f foot_biome=%d" % [g_cx, g_cz, g_peak_h, g_foot_b])

	# --- SHOT 1: Gigant-Berg bei klarem Tageslicht (vs. Ziel 01 / Ziel_Berg) ---
	dn.set_time_state(10.75 / 24.0, 1)
	_set_weather("Klar")
	var g_cam_x := g_cx + 115.0
	var g_cam_z := g_cz + 370.0
	var g_mid_h := gen.sample_surface_height_fast(lerpf(g_cam_x, g_cx, 0.42), lerpf(g_cam_z, g_cz, 0.42))
	var g_cam_h := maxf(maxf(gen.sample_surface_height_fast(g_cam_x, g_cam_z) + 34.0, g_mid_h + 18.0), float(TerrainGenerator.SEA_LEVEL) + 64.0)
	var g_cam := Vector3(g_cam_x, g_cam_h, g_cam_z)
	var g_look := Vector3(g_cx, g_peak_h * 0.72 + float(TerrainGenerator.SEA_LEVEL) * 0.28, g_cz)
	await _move_and_load(cm, dt, ws_struct, gen, g_cam, g_look, 96)
	await _save_shot("e2_01_gigant_berg_tag.png")

	# --- SHOT 2: See-/Kuestenufer mit Flachwasser-Tuerkis & nassem Spuelsaum (vs. Ziel 02 / 07) ---
	dn.set_time_state(11.5 / 24.0, 1)
	_set_weather("Klar")
	var shore_s := _find_shore_spot(gen, spawn_pos)
	await _move_and_load(cm, dt, ws_struct, gen, shore_s["cam"], shore_s["look"], 96)
	await _save_shot("e2_02_wasser_see_ufer.png")

	# --- SHOT 3: Fliessender Fluss mit Stroemung & Uferschaum (vs. Ziel 03) ---
	dn.set_time_state(11.0 / 24.0, 1)
	_set_weather("Klar")
	var river_s := _find_river_spot(gen, spawn_pos)
	await _move_and_load(cm, dt, ws_struct, gen, river_s["cam"], river_s["look"], 96)
	await _save_shot("e2_03_fluss_ufer_schaum.png")

	# --- SHOT 4: Dichter Nadel-/Laubwald mit Bodenbewuchs (vs. Ziel 04 / 05 / 06) ---
	dn.set_time_state(10.25 / 24.0, 1)
	_set_weather("Klar")
	var forest_s := _find_forest_spot(gen, spawn_pos)
	await _move_and_load(cm, dt, ws_struct, gen, forest_s["cam"], forest_s["look"], 96)
	await _save_shot("e2_04_wald_nadel_laub_boden.png")

	# --- SHOT 5: Geschichteter Hang & eingebettete bemooste Felsen (vs. Ziel 08 / 09) ---
	dn.set_time_state(14.5 / 24.0, 1)
	_set_weather("Klar")
	var slope_s := _find_steep_slope_spot(gen, spawn_pos)
	await _move_and_load(cm, dt, ws_struct, gen, slope_s["cam"], slope_s["look"], 96)
	await _save_shot("e2_05_hang_erde_felsen.png")

	# --- SHOT 6: Alle 9 echten HollowRocks-Steinarten im Live-Sonnenlicht (vs. Ziel 10) ---
	dn.set_time_state(14.0 / 24.0, 1)
	_set_weather("Klar")
	var plateau := _find_flat_meadow(gen, spawn_pos)
	var showcase := Node3D.new()
	showcase.name = "RockShowcaseTemp"
	_ws.add_child(showcase)
	var rock_types := HollowRocks.ROCK_TYPES
	for idx in rock_types.size():
		var rtype: String = rock_types[idx]
		var row := idx / 5
		var col := idx % 5
		var cols_in_row := 5 if row == 0 else (rock_types.size() - 5)
		var ox := (float(col) - (float(cols_in_row) - 1.0) * 0.5) * 3.0
		var oz := -4.4 - float(row) * 3.1
		var rx := plateau.x + ox
		var rz := plateau.z + oz
		var ry := gen.sample_surface_height_fast(rx, rz)
		var mi := MeshInstance3D.new()
		mi.mesh = HollowRocks.get_rock_mesh(rtype)
		mi.material_override = HollowMaterials.get_rock_material(rtype)
		mi.position = Vector3(rx, ry - 0.08, rz)
		mi.scale = Vector3.ONE * (1.25 if rtype != "flusskiesel" else 1.60)
		mi.rotation.y = float(idx) * 0.65
		showcase.add_child(mi)
	var sc_cam := Vector3(plateau.x, plateau.y + 4.1, plateau.z + 4.2)
	var sc_look := Vector3(plateau.x, plateau.y + 0.6, plateau.z - 5.6)
	await _move_and_load(cm, dt, ws_struct, gen, sc_cam, sc_look, 64)
	await _save_shot("e2_06_steinarten_galerie.png")
	showcase.queue_free()
	await process_frame

	# --- SHOT 7: Regen, nasse Felsen & kontrastreicher Talnebel (vs. Ziel 11) ---
	dn.set_time_state(13.5 / 24.0, 1)
	_set_weather("Regen")
	var rain_h := gen.sample_surface_height_fast(spawn_pos.x, spawn_pos.z)
	var rain_cam := Vector3(spawn_pos.x, rain_h + 15.0, spawn_pos.z)
	var rain_look := Vector3(spawn_pos.x - 95.0, rain_h + 5.0, spawn_pos.z - 120.0)
	await _move_and_load(cm, dt, ws_struct, gen, rain_cam, rain_look, 96)
	if _ws.weather_system != null:
		_ws.weather_system.global_position = rain_cam + Vector3(0.0, 10.0, 0.0)
	await _pump_frames(14, 15)
	await _save_shot("e2_07_regen_talnebel.png")

	# --- SHOT 8: Alpines Gesamtpanorama am Tag (vs. Ziel 12) ---
	_set_weather("Klar")
	dn.set_time_state(11.0 / 24.0, 1)
	var pano_x := g_cx + 165.0
	var pano_z := g_cz + 530.0
	var pano_mid := gen.sample_surface_height_fast(lerpf(pano_x, g_cx, 0.45), lerpf(pano_z, g_cz, 0.45))
	var pano_ground := gen.sample_surface_height_fast(pano_x, pano_z)
	var pano_cam := Vector3(pano_x, maxf(maxf(pano_ground + 48.0, pano_mid + 24.0), float(TerrainGenerator.SEA_LEVEL) + 80.0), pano_z)
	var pano_look := Vector3(g_cx - 18.0, g_peak_h * 0.66 + float(TerrainGenerator.SEA_LEVEL) * 0.34, g_cz)
	await _move_and_load(cm, dt, ws_struct, gen, pano_cam, pano_look, 96)
	await _save_shot("e2_08_gesamtlandschaft_tag.png")

	# --- SHOT 9: Identisches Panorama im goldenen Abendlicht mit Alpengluehen (vs. Ziel 13) ---
	_set_weather("Klar")
	dn.set_time_state(17.35 / 24.0, 1)
	await _pump_frames(5, 16)
	await _save_shot("e2_09_gesamtlandschaft_abend.png")

	cm.shutdown()
	HollowMaterials.shutdown_async_biome_maps()
	if dt != null and is_instance_valid(dt):
		dt.shutdown()
	_ws.queue_free()
	await process_frame
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_e2_shots"))
	quit(0)
