extends SceneTree

## Echte Live-Screenshots fuer v0.53.0 (Paket A + Paket B + Paket C):
## 1) v053_01_fast_lod_horizon_panorama.png         — 3-stufiges Chunk-LOD (LOD0/1/2) Voller Horizont ohne Luecken
## 2) v053_02_ascheforst_nahtlos_und_felsen.png     — Nahtloser Ascheforst-Boden + glatte organische Basalt-/Kieselfelsen
## 3) v053_03_wasserlinie_strand_klar.png           — Klare Wasserlinie & Tuerkis-Seichtwasser am Ufer
## 4) v053_04_unterwasser_blau_atmosphaere.png      — Echtes sattes Ozeanblau unter Wasser statt Grau-Nebel
## 5) v053_05_charakter_v2_springen_in_place.png    — Charakter-Rig v2 in natuerlicher athletischer Sprungpose (ohne Doppel-Bounce)
## 6) v053_06_abbau_risse_und_vorgrath_monolith.png — Sichtbare 3D-Boden-Abbaurisse (Stufe 1-3) + Obsidian Vorgrath-Runen-Monolith

const OUT_REPO := "res://docs/berichte/screenshots/v053"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/587ed8ad-8140-4ac3-b82a-4242811ff14a/v053_live_screenshots"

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
	print("[V053-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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


func _find_biome_spot(gen: TerrainGenerator, target_biome: int, min_h: float, max_h: float, search_r: int = 1600, step: int = 16) -> Vector3:
	for r in range(step, search_r, step):
		for ang_i in range(0, 32):
			var ang := TAU * float(ang_i) / 32.0
			var wx := int(round(cos(ang) * float(r)))
			var wz := int(round(sin(ang) * float(r)))
			var info := gen.get_column_info(wx, wz)
			var b := int(info["biome"])
			var sy := float(info.get("surface_y_f", float(info["surface_y"])))
			if b == target_biome and sy >= min_h and sy <= max_h:
				return Vector3(float(wx), sy, float(wz))
	return Vector3.INF


func _find_shore_spot(gen: TerrainGenerator) -> Dictionary:
	var sea := float(TerrainGenerator.SEA_LEVEL)
	for r in range(24, 1400, 12):
		for ang_i in range(0, 48):
			var ang := TAU * float(ang_i) / 48.0
			var wx := int(round(cos(ang) * float(r)))
			var wz := int(round(sin(ang) * float(r)))
			var sy := gen.get_surface_height_smooth(float(wx), float(wz))
			if sy >= sea + 1.0 and sy <= sea + 4.5:
				for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					var w2 := gen.get_surface_height_smooth(float(wx) + dir.x * 18.0, float(wz) + dir.y * 18.0)
					var w3 := gen.get_surface_height_smooth(float(wx) + dir.x * 36.0, float(wz) + dir.y * 36.0)
					if w2 < sea - 1.8 and w3 < sea - 4.0:
						return {
							"found": true,
							"land": Vector3(float(wx), sy, float(wz)),
							"water_dir": Vector3(dir.x, 0.0, dir.y),
							"deep": Vector3(float(wx) + dir.x * 28.0, sea - 3.0, float(wz) + dir.y * 28.0),
						}
	return {"found": false}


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
	var tag := "v053_live"
	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v053 Live-Verifikation",
		"seed": "UMBRAKAR-V053-LIVE",
		"difficulty": "Sanft",
		"temperature_zone": "gemaessigt"
	}, "user://tmp_" + tag, 4)

	for _w in 25:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(2)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var ws_c := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var player_c: PlayerController = _ws.player

	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	paused = false
	player_c.set_paused(true)
	player_c.visible = false
	_ws.day_night.paused = true
	_ws.day_night.set_time_state(13.5 / 24.0, 1)
	_ws.tide_cycle.paused = true
	_ws.tide_cycle.set_tide_phase(0.0)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false
	if _ws.world_hud != null:
		_ws.world_hud.visible = false

	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 1800.0
	root.add_child(cam)

	# =========================================================================
	# SHOT 1: Paket A — Voller 3-stufiger Chunk-LOD Horizont (LOD 0 + 1 + 2)
	# =========================================================================
	cm.override_render_distance = 11
	cm.target_render_distance = 11
	var sp0: Vector3 = gen.find_spawn_position()
	cm.update_player_position(sp0, Vector3(0.0, 0.0, -1.0))
	cm._refresh_chunk_targets(ChunkManager.world_to_chunk(sp0))
	var t_s1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_s1 < 45000:
		cm._process(0.05)
		var st: Dictionary = cm.get_streaming_progress()
		if int(st.get("loaded", 0)) >= int(st.get("total", 1)) and cm.get_pending_count() == 0:
			break
		OS.delay_msec(8)
	var st1: Dictionary = cm.get_streaming_progress()
	var lod_cnt := [0, 0, 0]
	for rec in cm._chunks.values():
		var lv := clampi(int(rec.get("lod_level", 0)), 0, 2)
		lod_cnt[lv] += 1
	print("[V053-S1] Horizon loaded=%d/%d in %dms | LOD0=%d LOD1=%d LOD2=%d" % [
		int(st1.get("loaded", 0)), int(st1.get("total", 0)), Time.get_ticks_msec() - t_s1, lod_cnt[0], lod_cnt[1], lod_cnt[2]
	])
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, sp0, true)
	var p1_cam := sp0 + Vector3(-8.0, 26.0, 14.0)
	var p1_tgt := sp0 + Vector3(32.0, 2.0, -90.0)
	_set_cam(cam, p1_cam, p1_tgt, ws_c, cm, gen, false)
	await _pump_frames(3)
	await _save_shot("v053_01_fast_lod_horizon_panorama.png")

	# Reduce render distance for fast targeted close-up shots
	cm.override_render_distance = 4
	cm.target_render_distance = 4

	# =========================================================================
	# SHOT 2: Paket B (B4 + B2) — Nahtloser Ascheforst-Boden + Glatte organische Felsen
	# =========================================================================
	var ash_pos := _find_biome_spot(gen, TerrainGenerator.BIOME_ASH_FOREST, 68.0, 108.0, 2600, 12)
	if not ash_pos.is_finite():
		ash_pos = _find_biome_spot(gen, TerrainGenerator.BIOME_ASH_BORDER, 68.0, 108.0, 2600, 12)
	if not ash_pos.is_finite():
		ash_pos = sp0
	print("[V053-S2] Ascheforst spot=%s" % str(ash_pos))
	_load_chunks_around(cm, ash_pos, 3)
	# Hide any trees immediately blocking the close-up camera lens (within 6.5m)
	for rec in cm._chunks.values():
		var tmmis: Dictionary = rec.get("tree_mmis", {})
		for mmi in tmmis.values():
			if mmi is MultiMeshInstance3D and is_instance_valid(mmi):
				var mm_node: MultiMeshInstance3D = mmi as MultiMeshInstance3D
				if mm_node.multimesh != null:
					var cpos: Vector3 = (rec["node"] as Node3D).global_position
					for ti in mm_node.multimesh.instance_count:
						var tr: Transform3D = mm_node.multimesh.get_instance_transform(ti)
						var twp: Vector3 = cpos + tr.origin
						if Vector2(twp.x - ash_pos.x, twp.z - (ash_pos.z + 2.0)).length() < 7.5:
							mm_node.multimesh.set_instance_transform(ti, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -500.0, 0.0)))
	# Showcase smooth organic rocks right in foreground (basalt_cluster, granit, pebble_cluster, schiefer)
	var rock_stage := Node3D.new()
	rock_stage.name = "V053RockShowcase"
	root.add_child(rock_stage)
	var showcase_rocks := [
		{"kind": "basalt_cluster", "off": Vector3(-2.3, 0.0, -0.8), "sc": Vector3(1.15, 1.15, 1.15)},
		{"kind": "granit", "off": Vector3(2.2, 0.0, -1.0), "sc": Vector3(1.15, 1.15, 1.15)},
		{"kind": "pebble_cluster", "off": Vector3(-0.2, 0.0, 0.9), "sc": Vector3(1.35, 1.35, 1.35)},
		{"kind": "schiefer", "off": Vector3(0.4, 0.0, -2.8), "sc": Vector3(1.1, 1.1, 1.1)},
	]
	for sr in showcase_rocks:
		var rpos: Vector3 = ash_pos + sr["off"]
		rpos.y = gen.get_surface_height_smooth(rpos.x, rpos.z) - 0.14
		var rmi := MeshInstance3D.new()
		rmi.mesh = HollowRocks.get_rock_mesh(str(sr["kind"]))
		rmi.position = rpos
		rmi.scale = sr["sc"]
		rock_stage.add_child(rmi)
	var ash_y := gen.get_surface_height_smooth(ash_pos.x, ash_pos.z)
	var cam2_pos := Vector3(ash_pos.x + 0.3, ash_y + 3.4, ash_pos.z + 6.2)
	_set_cam(cam, cam2_pos, Vector3(ash_pos.x, ash_y + 0.25, ash_pos.z - 0.8), ws_c, cm, gen, false)
	await _pump_frames(3)
	await _save_shot("v053_02_ascheforst_nahtlos_und_felsen.png")
	rock_stage.queue_free()

	# =========================================================================
	# SHOT 3 & SHOT 4: Paket B (B3) — Klare Wasserlinie & Sattes Unterwasser-Blau
	# =========================================================================
	var shore := _find_shore_spot(gen)
	var shore_land: Vector3 = shore.get("land", sp0)
	var wdir: Vector3 = shore.get("water_dir", Vector3(0, 0, -1))
	var deep_pt: Vector3 = shore.get("deep", sp0 + Vector3(0, -3.0, -24.0))
	print("[V053-S3/4] Shore found=%s land=%s deep=%s" % [str(shore.get("found", false)), str(shore_land), str(deep_pt)])
	_load_chunks_around(cm, shore_land, 4)
	var sea_y := float(TerrainGenerator.SEA_LEVEL)
	var cam3_pos := shore_land - wdir * 3.5 + Vector3(0.0, 4.6, 0.0)
	var cam3_tgt := shore_land + wdir * 16.0
	cam3_tgt.y = sea_y - 0.3
	_ws.day_night.is_underwater = false
	_ws.day_night.set_time_state(13.5 / 24.0, 1)
	_set_cam(cam, cam3_pos, cam3_tgt, ws_c, cm, gen, false)
	await _pump_frames(3)
	await _save_shot("v053_03_wasserlinie_strand_klar.png")

	# Shot 4: Real underwater view (camera 2.8m below sea level + DayNightCycle underwater atmosphere!)
	_load_chunks_around(cm, deep_pt, 3)
	var uw_cam := Vector3(deep_pt.x, sea_y - 2.6, deep_pt.z)
	var uw_tgt := Vector3(shore_land.x, sea_y - 0.8, shore_land.z)
	_ws.day_night.is_underwater = true
	_ws.day_night.underwater_depth = 2.6
	_ws.day_night.set_time_state(13.5 / 24.0, 1)
	_set_cam(cam, uw_cam, uw_tgt, ws_c, cm, gen, false)
	await _pump_frames(3)
	await _save_shot("v053_04_unterwasser_blau_atmosphaere.png")

	# Restore above-water atmosphere
	_ws.day_night.is_underwater = false
	_ws.day_night.underwater_depth = 0.0
	_ws.day_night.set_time_state(13.5 / 24.0, 1)

	# =========================================================================
	# SHOT 5: Paket B (B1) — Charakter-Rig v2 in natuerlicher athletischer Sprung- & Laufpose
	# =========================================================================
	_load_chunks_around(cm, sp0, 3)
	var av_stage := Node3D.new()
	av_stage.name = "V053AvatarShowcase"
	root.add_child(av_stage)
	var sp_y := gen.get_surface_height_smooth(sp0.x, sp0.z)
	var av_jump := PlayerAvatar.new()
	av_jump.position = Vector3(sp0.x - 1.05, sp_y + 0.56, sp0.z)
	av_jump.rotation.y = PI * 0.62
	av_stage.add_child(av_jump)
	var av_run := PlayerAvatar.new()
	av_run.position = Vector3(sp0.x + 1.05, sp_y + 0.02, sp0.z)
	av_run.rotation.y = -PI * 0.62
	av_stage.add_child(av_run)
	await _pump_frames(3)
	# Drive exact airborne jump pose (left) & stride walk/run pose (right), frozen at peak articulation
	av_jump.update_motion(0.05, Vector3(0.0, 0.0, -4.5), 3.8, false, false, false, 0.0, 0.0)
	if av_jump._anim_player != null and av_jump._anim_player.has_animation("Springen"):
		av_jump._anim_player.play("Springen", 0.0, 0.0)
		av_jump._anim_player.seek(0.42, true)
	av_run.update_motion(0.05, Vector3(0.0, 0.0, -5.2), 0.0, true, false, false, 0.0, 0.0)
	if av_run._anim_player != null and av_run._anim_player.has_animation("Walk_Run"):
		av_run._anim_player.play("Walk_Run", 0.0, 0.0)
		av_run._anim_player.seek(0.50, true)
	var cam5_pos := Vector3(sp0.x, sp_y + 1.55, sp0.z + 3.85)
	_set_cam(cam, cam5_pos, Vector3(sp0.x, sp_y + 1.15, sp0.z), ws_c, cm, gen, false)
	await _pump_frames(3)
	await _save_shot("v053_05_charakter_v2_springen_in_place.png")
	av_stage.queue_free()

	# =========================================================================
	# SHOT 6: Paket C (C1 + C2) — Sichtbare 3D-Boden-Abbaurisse (Stufe 1-3) + Vorgrath-Monolith
	# =========================================================================
	var c_base := Vector3(sp0.x + 12.0, 0.0, sp0.z - 8.0)
	_load_chunks_around(cm, c_base, 3)
	var c_y := gen.get_surface_height_smooth(c_base.x, c_base.z)
	# Place 3 real progressive terrain dig cracks (Stage 1, 2, 3) right on the live terrain surface!
	var crack_offsets := [
		{"key": "demo_crack_1", "off": Vector3(-2.6, 0.0, 1.5), "stage": 1},
		{"key": "demo_crack_2", "off": Vector3(-0.9, 0.0, 1.8), "stage": 2},
		{"key": "demo_crack_3", "off": Vector3(0.8, 0.0, 1.5), "stage": 3},
	]
	for ck in crack_offsets:
		var cp: Vector3 = c_base + ck["off"]
		cp.y = gen.get_surface_height_smooth(cp.x, cp.z)
		var hx0 := gen.get_surface_height_smooth(cp.x - 0.5, cp.z)
		var hx1 := gen.get_surface_height_smooth(cp.x + 0.5, cp.z)
		var hz0 := gen.get_surface_height_smooth(cp.x, cp.z - 0.5)
		var hz1 := gen.get_surface_height_smooth(cp.x, cp.z + 0.5)
		var sn := Vector3(hx0 - hx1, 1.0, hz0 - hz1).normalized()
		cm.set_terrain_crack_visual(str(ck["key"]), cp, sn, int(ck["stage"]))
	# Spawn real Vorgrath Obsidian Runen-Monolith right behind the cracks!
	var mono_pos := Vector3(c_base.x + 2.2, 0.0, c_base.z - 1.6)
	mono_pos.y = gen.get_surface_height_smooth(mono_pos.x, mono_pos.z)
	var mono := ChunkManager.build_vorgrath_monolith_node()
	mono.position = mono_pos
	root.add_child(mono)
	# Slight dusk-twilight lighting (17:45) so both the glowing Umbrakar-Blue runes AND dark terrain cracks pop!
	_ws.day_night.set_time_state(17.1 / 24.0, 1)
	var cam6_pos := Vector3(c_base.x - 0.6, c_y + 3.6, c_base.z + 6.4)
	_set_cam(cam, cam6_pos, Vector3(c_base.x + 0.4, c_y + 0.9, c_base.z - 0.2), ws_c, cm, gen, false)
	await _pump_frames(3)
	await _save_shot("v053_06_abbau_risse_und_vorgrath_monolith.png")
	mono.queue_free()

	# Clean up temporary save folder
	cm.shutdown()
	_ws.queue_free()
	await process_frame
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag))
	print("[V053] Alle 6 Live-Screenshots fertig!")
	quit(0)
