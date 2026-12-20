extends SceneTree

## E2E-Screenshot-Beweis: Startet echtes MainMenu, klickt Einzelspieler,
## prueft den Wechsel zu WorldScene und speichert beide Ansichten (1280x720).

const OUT_DIR := "/tmp/umbrakar_debug"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _save_shot(fname: String) -> void:
	await _wait_frames(8)
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("Shot failed: " + fname)
		return
	var err := img.save_png(OUT_DIR.path_join(fname))
	if err != OK:
		printerr("Shot save error %d: %s" % [err, fname])
	else:
		print("Saved E2E screenshot: " + OUT_DIR.path_join(fname))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)

	var ws := root.get_node("WorldStore")
	var orig_path: String = ws.storage_path
	var test_path := "user://e2e_shot_worlds.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	ws.storage_path = test_path
	ws.load_worlds()

	var menu_packed := load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	var menu := menu_packed.instantiate()
	root.add_child(menu)
	current_scene = menu
	await _save_shot("e2e_01_menu.png")

	var sp_btn := menu.find_child("SingleplayerButton", true, false) as Button
	sp_btn.pressed.emit()
	await _wait_frames(16)

	if current_scene != null and current_scene.name == "WorldScene":
		current_scene.player.mouse_captured_enabled = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# Warten bis einige Chunks gestreamt sind
		for _i in 35:
			await process_frame
		print("E2E WorldScene loaded chunks: %d" % current_scene.chunk_manager.get_loaded_chunk_count())
		await _save_shot("e2e_02_world.png")
		current_scene.chunk_manager.shutdown()
		current_scene.queue_free()
		await _wait_frames(4)
	else:
		printerr("E2E FAILED: Did not transition to WorldScene!")
		quit(1)
		return

	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	ws.storage_path = orig_path
	ws.load_worlds()
	quit(0)
