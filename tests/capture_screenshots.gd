extends SceneTree

## Erzeugt 4 echte Godot-4-Screenshots (1280x720) in /tmp/umbrakar_shots/.
## Verwendet eine isolierte Test-JSON, damit user://worlds.json unberuehrt bleibt.

const OUT_DIR := "/tmp/umbrakar_shots"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(count: int) -> void:
	for _i in count:
		await process_frame


func _save_shot(filename: String) -> void:
	await _wait_frames(6)
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("Shot failed (empty image): " + filename)
		return
	var err := img.save_png(OUT_DIR.path_join(filename))
	if err != OK:
		printerr("Shot save error %d: %s" % [err, filename])
	else:
		print("Saved screenshot: " + OUT_DIR.path_join(filename))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)

	var ws := root.get_node("WorldStore")
	var ss := root.get_node("SettingsStore")
	var shot_worlds := "user://shot_worlds_tmp.json"
	var shot_settings := "user://shot_settings_tmp.json"
	if FileAccess.file_exists(shot_worlds):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(shot_worlds))
	if FileAccess.file_exists(shot_settings):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(shot_settings))
	ws.storage_path = shot_worlds
	ws.load_worlds()
	ss.storage_path = shot_settings
	ss.load_settings()

	var scene := load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	var menu := scene.instantiate()
	root.add_child(menu)
	await _wait_frames(10)

	# 1) Startansicht Hauptmenue
	await _save_shot("01_main_menu.png")

	# 2) Neue Welt Dialog
	var cwd: Control = menu.get_node("%CreateWorldDialog")
	cwd.open_dialog("Normal")
	await _save_shot("02_create_world.png")
	cwd.close_dialog()

	# 3) Einstellungen Dialog
	var std: Control = menu.get_node("%SettingsDialog")
	std.open_dialog()
	await _save_shot("03_settings.png")
	std.close_dialog()

	# 4) Zweite Welt mit eigenem Seed + Schwierigkeit Umbrakar + Events deaktiviert
	ws.create_world("Hollow - Gigantkamm", "UMBRA-90421", "Umbrakar")
	ss.set_events_without_warning(false)
	await _save_shot("04_multi_worlds.png")

	# Aufraeumen
	if FileAccess.file_exists(shot_worlds):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(shot_worlds))
	if FileAccess.file_exists(shot_settings):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(shot_settings))

	quit(0)
