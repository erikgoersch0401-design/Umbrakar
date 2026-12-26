extends SceneTree

## Non-Headless E2E-Verifikation fuer Umbrakar: Hollow v0.45.1:
## Laedt WorldScene im 1280x720-Viewport (custom_render_radius=3 fuer schnelles llvmpipe-Rendering),
## wartet auf Preload-Abschluss, testet echtes WASD-Laufen, F2-Fliegen, F1-Konsole (inkl. Fokusverlust + ESC),
## I-Inventar (inkl. Tab), /ebene fels (automatisches Konsole-Schliessen), /befreien und speichert einen Screenshot.

const OUT_PATH := "res://docs/berichte/screenshots/v0451/v0451_bewegung_test.png"
const ART_PATH := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/08673f78-8227-4092-bb46-203c5455d9f9/v0451_bewegung_test.png"


func _init() -> void:
	call_deferred("_run")


func _pump_frames(count: int) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _send_key(kc: Key) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = kc
	ev.physical_keycode = kc
	root.push_input(ev)
	var up := InputEventKey.new()
	up.pressed = false
	up.keycode = kc
	up.physical_keycode = kc
	root.push_input(up)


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
			var child_path := abs_path.path_join(entry)
			if dir.current_is_dir():
				_remove_dir_recursive(child_path)
			else:
				DirAccess.remove_absolute(child_path)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(abs_path)


func _run() -> void:
	var ok := true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/berichte/screenshots/v0451"))

	var packed := ResourceLoader.load("res://scenes/world/WorldScene.tscn") as PackedScene
	if packed == null:
		printerr("[FAIL] WorldScene.tscn konnte nicht geladen werden")
		quit(1)
		return
	var ws := packed.instantiate()
	ws._initialized = true
	root.add_child(ws)
	await _pump_frames(2)
	ws.load_world({"id": "e2e-v0451-move", "name": "Welt 34 E2E", "seed": "970462140", "difficulty": "Normal"}, "user://test_v0451_e2e_worlds", 3)
	if ws.is_world_preloading():
		var guard := 0
		while ws.is_world_preloading() and guard < 25:
			await process_frame
			guard += 1
		if ws.is_world_preloading():
			ws._on_skip_preload_pressed()
	await _pump_frames(3)

	var p: PlayerController = ws.player
	if p == null or p.paused:
		printerr("[FAIL] Spieler nach Preload noch pausiert! paused=%s" % str(p.paused if p != null else "null"))
		ok = false

	# 1) Echtes WASD-Laufen
	var p0 := p.global_position
	Input.action_press("move_forward")
	await _pump_frames(8)
	Input.action_release("move_forward")
	var p1 := p.global_position
	var walk_dist := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	printerr("[E2E] Step 1 Walk dist=%.2f m (from=%s to=%s paused=%s)" % [walk_dist, str(p0), str(p1), str(p.paused)])
	if walk_dist < 1.2:
		printerr("[FAIL] WASD-Laufen zu kurz: %.2f m" % walk_dist)
		ok = false

	# 2) F2-Fliegen
	_send_key(KEY_F2)
	await _pump_frames(2)
	if not p.fly_mode:
		printerr("[FAIL] F2 hat Flugmodus nicht aktiviert")
		ok = false
	var f0 := p.global_position
	Input.action_press("move_forward")
	Input.action_press("jump")
	await _pump_frames(4)
	Input.action_release("move_forward")
	Input.action_release("jump")
	var f1 := p.global_position
	var fly_dist := f1.distance_to(f0)
	printerr("[E2E] Step 2 Fly dist=%.2f m" % fly_dist)
	if fly_dist < 1.5:
		printerr("[FAIL] F2-Fliegen zu kurz: %.2f m" % fly_dist)
		ok = false
	_send_key(KEY_F2)
	await _pump_frames(2)

	# 3) F1-Konsole oeffnen -> Fokus verlieren -> ESC schliessen
	_send_key(KEY_F1)
	await _pump_frames(2)
	if not ws._console_open or not p.paused:
		printerr("[FAIL] F1-Konsole hat nicht geoeffnet/pausiert")
		ok = false
	ws.dev_console.input_edit.release_focus()
	await _pump_frames(2)
	_send_key(KEY_ESCAPE)
	await _pump_frames(2)
	if ws._console_open or p.paused:
		printerr("[FAIL] ESC nach Konsole-Fokusverlust hat Konsole nicht geschlossen!")
		ok = false
	printerr("[E2E] Step 3 Console blur+ESC OK")

	# 4) I-Inventar oeffnen -> Tab schliessen
	_send_key(KEY_I)
	await _pump_frames(2)
	if not ws._inventory_open or not p.paused:
		printerr("[FAIL] I-Inventar hat nicht geoeffnet/pausiert")
		ok = false
	_send_key(KEY_TAB)
	await _pump_frames(2)
	if ws._inventory_open or p.paused:
		printerr("[FAIL] Tab hat Inventar nicht geschlossen!")
		ok = false
	printerr("[E2E] Step 4 Inventory+Tab OK")

	# 5) Konsole /ebene fels -> Konsole schliesst automatisch -> Weiterlaufen
	_send_key(KEY_F1)
	await _pump_frames(2)
	var cmd_res: String = ws.execute_console_command("/ebene fels")
	printerr("[E2E] Step 5 /ebene fels: %s" % cmd_res)
	if ws.is_world_preloading():
		var g2 := 0
		while ws.is_world_preloading() and g2 < 15:
			await process_frame
			g2 += 1
		if ws.is_world_preloading():
			ws._finish_world_preload()
	await _pump_frames(2)
	if ws._console_open or p.paused:
		printerr("[FAIL] /ebene fels liess Konsole offen oder Spieler pausiert! con=%s paused=%s" % [str(ws._console_open), str(p.paused)])
		ok = false
	printerr("[E2E] Step 5 OK: pos=%s con=%s paused=%s" % [str(p.global_position), str(ws._console_open), str(p.paused)])

	# 6) /befreien & nochmal WASD laufen + Screenshot
	ws.execute_console_command("/befreien")
	await _pump_frames(3)
	var p2 := p.global_position
	Input.action_press("move_forward")
	await _pump_frames(8)
	Input.action_release("move_forward")
	var p3 := p.global_position
	var post_walk_dist := Vector2(p3.x - p2.x, p3.z - p2.z).length()
	printerr("[E2E] Step 6 Post-rescue walk dist=%.2f m (con=%s inv=%s paused=%s unstuck=%d)" % [
		post_walk_dist, str(ws._console_open), str(ws._inventory_open), str(p.paused), p.auto_unstuck_count
	])
	if post_walk_dist < 1.0 or p.paused or ws._console_open or ws._inventory_open:
		printerr("[FAIL] Nach /befreien blockiert! dist=%.2f paused=%s" % [post_walk_dist, str(p.paused)])
		ok = false

	# 7) Screenshot in Repo und Artifact-Ordner speichern
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var e1 := img.save_png(ProjectSettings.globalize_path(OUT_PATH))
		var e2 := img.save_png(ART_PATH)
		printerr("[E2E] Step 7 Screenshot gespeichert: %s (%dx%d, repo_err=%d, art_err=%d)" % [OUT_PATH, img.get_width(), img.get_height(), e1, e2])
		if e1 != OK or e2 != OK:
			ok = false
	else:
		printerr("[FAIL] Screenshot war leer!")
		ok = false

	ws.chunk_manager.shutdown()
	ws.queue_free()
	await _pump_frames(2)
	_remove_dir_recursive(ProjectSettings.globalize_path("user://test_v0451_e2e_worlds"))
	printerr("[E2E] Ergebnis: %s" % ("OK" if ok else "FEHLER"))
	quit(0 if ok else 1)
