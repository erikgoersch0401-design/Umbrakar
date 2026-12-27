extends SceneTree

## Live-Screenshots fuer v0.52.5:
## 1) v0525_01_dorf_panorama_volle_pflanzen_baeume_steine.png
## 2) v0525_02_gebaeude_nah_scharfe_pbr_texturen.png
## 3) v0525_03_pflanzen_baeume_steine_nah_scharf.png
## 4) v0525_04_wueste_modular_kaktus_felsen_scharf.png

const OUT_REPO := "res://docs/berichte/screenshots/v0525"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/08673f78-8227-4092-bb46-203c5455d9f9"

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
			if not cm.is_chunk_ready(c.x, c.y):
				cm.ensure_chunk_collision_sync(c)


func _save_shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO.path_join(fname))
	var art_abs := OUT_ART.path_join(fname)
	var e1 := img.save_png(repo_abs)
	var e2 := img.save_png(art_abs)
	print("[V0525-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, ws: WorldStructures, cm: ChunkManager, gen: TerrainGenerator) -> void:
	if _ws != null and _ws.player != null:
		_ws.player.global_position = pos
		_ws.player.velocity = Vector3.ZERO
	cm.update_player_position(pos, target - pos)
	if ws != null:
		ws.update_visibility(pos, _ws._get_structure_visibility_radius_m())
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


func _find_village_pos(ws_c: WorldStructures, prefer_key: String) -> Vector3:
	for k in ws_c.get_village_keys():
		if str(k).contains(prefer_key):
			return ws_c.get_landmark(str(k))
	var keys := ws_c.get_village_keys()
	if not keys.is_empty():
		return ws_c.get_landmark(str(keys[0]))
	return Vector3.ZERO


func _find_biome_spot(gen: TerrainGenerator, target_biome: int, origin: Vector3) -> Vector3:
	for r in range(0, 1800, 48):
		for deg in range(0, 360, 20):
			var a := deg_to_rad(float(deg))
			var wx := origin.x + cos(a) * float(r)
			var wz := origin.z + sin(a) * float(r)
			var mc := gen.get_macro_cell_info(wx, wz)
			if int(mc["biome"]) == target_biome:
				var sy := gen.get_surface_height_smooth(wx, wz)
				if sy > float(TerrainGenerator.SEA_LEVEL) + 2.0:
					return Vector3(wx, sy, wz)
	return origin


func _spawn_mesh_preview(parent: Node3D, mesh: Mesh, pos: Vector3, yaw_deg: float = 0.0, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees.y = yaw_deg
	mi.scale = scale_v
	mi.lod_bias = 4.0
	mi.visibility_range_end = 0.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(mi)
	return mi


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REPO))
	DirAccess.make_dir_recursive_absolute(OUT_ART)
	var tag := "v0525_sharp"
	var use_seed := "482917305"

	var scene := load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = scene.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v0525 Live-Check",
		"seed": use_seed,
		"difficulty": "Sanft",
		"temperature_zone": "gemaessigt"
	}, "user://tmp_" + tag, 6)

	for _w in 40:
		await process_frame
		if _ws.get_node_or_null("WorldStructures") != null:
			break
	if _ws.has_method("_finish_world_preload"):
		_ws._finish_world_preload()
	await _pump_frames(4)

	var cm: ChunkManager = _ws.chunk_manager
	var gen: TerrainGenerator = cm.generator
	var ws_c := _ws.get_node_or_null("WorldStructures") as WorldStructures
	var player_c: PlayerController = _ws.player

	cm.override_render_distance = 12
	cm.target_render_distance = 12
	cm._apply_prop_visibility_to_loaded_chunks()
	_ws._apply_performance_preset("Hoch")
	var vp := root.get_viewport()
	print("[V0525] vp lod=%.2f af=%d mip_bias=%.2f ssaa=%d msaa=%d prop_vr=%s" % [
		vp.mesh_lod_threshold, vp.anisotropic_filtering_level, vp.texture_mipmap_bias,
		vp.screen_space_aa, vp.msaa_3d, str(cm.get_prop_visibility_ranges())
	])

	if _ws.fauna_manager != null:
		_ws.fauna_manager.set_process(false)
		_ws.fauna_manager.clear_all()
	_ws._is_paused = false
	paused = false
	player_c.set_paused(true)
	player_c.visible = false
	_ws.day_night.paused = true
	_ws.tide_cycle.paused = true
	_ws.tide_cycle.set_tide_phase(0.0)
	if _ws.weather_system != null:
		_ws.weather_system.apply_weather("Klar", true)
	_ws.day_night.set_time_state(14.0 / 24.0, 1)
	ws_c.update_day_night_lights(14.0 / 24.0)
	if _ws.loading_overlay != null:
		_ws.loading_overlay.visible = false
	if _ws.world_hud != null:
		_ws.world_hud.visible = false

	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 1400.0
	root.add_child(cam)

	var showcase := Node3D.new()
	showcase.name = "V0525_Showcase"
	root.add_child(showcase)

	# 1) Dorf-Panorama mit voller Pflanzen-/Baum-/Stein-Sichtweite (kein 96 m kahler Kreis!)
	var v_pos := _find_village_pos(ws_c, "wiesen")
	if v_pos == Vector3.ZERO:
		v_pos = player_c.global_position
	print("[V0525] Village pos=%s" % str(v_pos))
	_load_chunks_around(cm, v_pos, 10)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, v_pos, true)
	var pan_pos := v_pos + Vector3(0.0, 32.0, 58.0)
	pan_pos.y = maxf(pan_pos.y, gen.get_surface_height_smooth(pan_pos.x, pan_pos.z) + 18.0)
	_set_cam(cam, pan_pos, v_pos + Vector3(0.0, 3.0, -35.0), ws_c, cm, gen)
	await _pump_frames(10)
	await _save_shot("v0525_01_dorf_panorama_volle_pflanzen_baeume_steine.png")

	# 2) Gebaeude nah: Katalog-Haus + Modulares Fachwerkhaus (Reetdach) + Windmuehle (Schiefer & Segel)
	var mod_pos := v_pos + Vector3(28.0, 0.0, 20.0)
	mod_pos.y = gen.get_surface_height_smooth(mod_pos.x, mod_pos.z) - 0.15
	var fh := ModularBuildingSystem.build_modular_building("fachwerk_haus", false)
	fh.position = mod_pos
	fh.rotation_degrees.y = -20.0
	showcase.add_child(fh)

	var wm_pos := mod_pos + Vector3(9.5, 0.0, -2.5)
	wm_pos.y = gen.get_surface_height_smooth(wm_pos.x, wm_pos.z) - 0.15
	var wm := ModularBuildingSystem.build_modular_building("windmuehle", false)
	wm.position = wm_pos
	wm.rotation_degrees.y = -32.0
	showcase.add_child(wm)

	var bauer := StructureCatalog.instantiate_structure("haus_bauer", false)
	bauer.position = mod_pos + Vector3(-9.0, 0.0, -2.0)
	bauer.position.y = gen.get_surface_height_smooth(bauer.position.x, bauer.position.z) - 0.15
	bauer.rotation_degrees.y = 18.0
	showcase.add_child(bauer)

	var b_cam_pos := mod_pos + Vector3(1.5, 4.4, 15.8)
	b_cam_pos.y = maxf(b_cam_pos.y, gen.get_surface_height_smooth(b_cam_pos.x, b_cam_pos.z) + 2.4)
	_set_cam(cam, b_cam_pos, mod_pos + Vector3(0.5, 2.8, -0.5), ws_c, cm, gen)
	await _pump_frames(8)
	await _save_shot("v0525_02_gebaeude_nah_scharfe_pbr_texturen.png")

	# 3) Pflanzen, Baeume & Steine nah: GLB-Fichte, Laubbaum, Gras/Farn/Blumen, PBR-Felsen
	var fl_pos := v_pos + Vector3(-34.0, 0.0, 26.0)
	fl_pos.y = gen.get_surface_height_smooth(fl_pos.x, fl_pos.z)
	_load_chunks_around(cm, fl_pos, 4)
	var fl_grp := Node3D.new()
	showcase.add_child(fl_grp)
	_spawn_mesh_preview(fl_grp, HollowFoliage.get_tree_mesh("spruce"), fl_pos + Vector3(-2.8, -0.05, -2.2), 20.0)
	_spawn_mesh_preview(fl_grp, HollowFoliage.get_tree_mesh("oak"), fl_pos + Vector3(3.4, -0.05, -2.8), -15.0)
	_spawn_mesh_preview(fl_grp, HollowRocks.get_rock_mesh("felsen"), fl_pos + Vector3(-1.4, -0.08, 1.3), 12.0, Vector3.ONE * 1.15)
	_spawn_mesh_preview(fl_grp, HollowRocks.get_rock_mesh("basalt"), fl_pos + Vector3(1.7, -0.08, 1.1), -28.0, Vector3.ONE * 1.10)
	_spawn_mesh_preview(fl_grp, HollowFoliage.get_ground_mesh("grass_tuft"), fl_pos + Vector3(-0.3, 0.0, 2.3), 0.0, Vector3.ONE * 1.35)
	_spawn_mesh_preview(fl_grp, HollowFoliage.get_ground_mesh("fern"), fl_pos + Vector3(0.7, 0.0, 2.4), 35.0, Vector3.ONE * 1.35)
	_spawn_mesh_preview(fl_grp, HollowFoliage.get_ground_mesh("poppy"), fl_pos + Vector3(-0.9, 0.0, 2.7), 18.0, Vector3.ONE * 1.45)
	_spawn_mesh_preview(fl_grp, HollowFoliage.get_ground_mesh("daisy"), fl_pos + Vector3(0.2, 0.0, 2.8), -12.0, Vector3.ONE * 1.45)
	var fl_cam := fl_pos + Vector3(0.4, 2.1, 7.6)
	fl_cam.y = maxf(fl_cam.y, gen.get_surface_height_smooth(fl_cam.x, fl_cam.z) + 1.6)
	_set_cam(cam, fl_cam, fl_pos + Vector3(0.2, 1.85, -0.8), ws_c, cm, gen)
	await _pump_frames(8)
	await _save_shot("v0525_03_pflanzen_baeume_steine_nah_scharf.png")

	# 4) Wueste: Sandstein-Tempel (modular), Kakteen/Wuestenbusch GLB & Sandstein-Felsen
	var d_pos := _find_village_pos(ws_c, "sandgebirge")
	if d_pos == Vector3.ZERO or d_pos == v_pos:
		d_pos = _find_biome_spot(gen, TerrainGenerator.BIOME_SAND_MOUNTAIN, v_pos)
	d_pos.y = gen.get_surface_height_smooth(d_pos.x, d_pos.z)
	print("[V0525] Desert pos=%s" % str(d_pos))
	_load_chunks_around(cm, d_pos, 6)
	if _ws._distant_terrain != null and is_instance_valid(_ws._distant_terrain):
		_ws._distant_terrain.setup(gen, d_pos, true)
	var d_grp := Node3D.new()
	showcase.add_child(d_grp)
	var tmpl_p := d_pos + Vector3(0.0, -0.15, -4.0)
	tmpl_p.y = gen.get_surface_height_smooth(tmpl_p.x, tmpl_p.z) - 0.15
	var tmpl := ModularBuildingSystem.build_modular_building("wuestentempel", false)
	tmpl.position = tmpl_p
	d_grp.add_child(tmpl)
	var k1_p := tmpl_p + Vector3(-5.8, 0.0, 4.5)
	k1_p.y = gen.get_surface_height_smooth(k1_p.x, k1_p.z) - 0.05
	_spawn_mesh_preview(d_grp, HollowFoliage.get_ground_mesh("cactus_saguaro"), k1_p, 15.0, Vector3.ONE * 1.25)
	var b1_p := tmpl_p + Vector3(5.6, 0.0, 4.8)
	b1_p.y = gen.get_surface_height_smooth(b1_p.x, b1_p.z) - 0.05
	_spawn_mesh_preview(d_grp, HollowFoliage.get_ground_mesh("dry_bush_desert"), b1_p, -22.0, Vector3.ONE * 1.2)
	var r1_p := tmpl_p + Vector3(3.8, 0.0, 6.2)
	r1_p.y = gen.get_surface_height_smooth(r1_p.x, r1_p.z) - 0.08
	_spawn_mesh_preview(d_grp, HollowRocks.get_rock_mesh("sandstein"), r1_p, 32.0, Vector3.ONE * 1.15)
	var d_cam := tmpl_p + Vector3(2.4, 3.8, 16.5)
	d_cam.y = maxf(d_cam.y, gen.get_surface_height_smooth(d_cam.x, d_cam.z) + 2.2)
	_set_cam(cam, d_cam, tmpl_p + Vector3(0.0, 2.2, 0.0), ws_c, cm, gen)
	await _pump_frames(8)
	await _save_shot("v0525_04_wueste_modular_kaktus_felsen_scharf.png")

	showcase.queue_free()
	cm.shutdown()
	_ws.queue_free()
	cam.queue_free()
	await _pump_frames(3)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://tmp_" + tag))
	quit(0)
