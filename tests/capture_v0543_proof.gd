extends SceneTree

## Echter Live-Screenshot fuer v0.54.3:
## v0543_01_bunker_schalter_ohne_tuer.png — Sicherheits-Nebenraum im Tiefenfels-Bunker:
## Sicherheitsschalter buendig an durchgehend geschlossener Rueckwand (keine Nebentuer/Wartungsluke mehr dahinter!) + Waechter 2 im Schildblock.

const OUT_REPO := "res://docs/berichte/screenshots/v0543"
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
	print("[V0543-SHOT] %s -> repo_err=%d art_err=%d size=%dx%d" % [fname, e1, e2, img.get_width(), img.get_height()])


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

	var tag := "v0543_live"
	var packed: PackedScene = load("res://scenes/world/WorldScene.tscn") as PackedScene
	_ws = packed.instantiate()
	_ws._initialized = true
	root.add_child(_ws)
	_ws.load_world({
		"id": tag,
		"name": "v0543 Live-Verifikation",
		"seed": "UMBRAKAR-HOLLOW-V054",
		"difficulty": "Normal",
		"temperature_zone": "gemaessigt",
	}, "user://tmp_" + tag, 3)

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
	if _ws.world_hud != null:
		var focus_b = _ws.world_hud.get_node_or_null("FocusBanner")
		if focus_b != null:
			focus_b.visible = false

	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.far = 400.0
	root.add_child(cam)

	var bslot := gen.get_active_bunker_slot()
	_load_chunks_around(cm, bslot, 2)
	var guards := fm.ensure_bunker_guards_spawned(bslot)
	for g in guards:
		g.play_named_animation("Schildblock")

	var cam_pos := bslot + Vector3(3.9, 1.95, 5.5)
	var look_t := bslot + Vector3(9.4, 1.25, 3.0)
	if player != null:
		player.global_position = cam_pos
	cm.update_player_position(cam_pos, look_t - cam_pos)
	if structures != null:
		structures.update_visibility(cam_pos)
	HollowMaterials.update_biome_maps(gen, cam_pos, true)
	cam.global_position = cam_pos
	cam.look_at(look_t, Vector3.UP)
	cam.current = true
	await _pump_frames(6)
	await _save_shot("v0543_01_bunker_schalter_ohne_tuer.png")

	var tmp_abs := ProjectSettings.globalize_path("user://tmp_" + tag)
	_remove_dir_recursive(tmp_abs)
	quit(0)
