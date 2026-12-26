extends SceneTree

## Screenshot-Beleg fuer v0.45.0: Hauptmenue-Auto-Update-Button & Update-Dialog-Modal.
## Laeuft unter xvfb + OpenGL3 Software-Rendering (llvmpipe) auf Linux.

const OUT_REPO_DIR := "res://docs/berichte/screenshots/v045"
const OUT_ARTIFACT_DIR := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/08673f78-8227-4092-bb46-203c5455d9f9"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(count: int) -> void:
	for _i in count:
		await process_frame


func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("[ERR] Leeres Bild fuer " + filename)
		return
	var repo_abs := ProjectSettings.globalize_path(OUT_REPO_DIR)
	DirAccess.make_dir_recursive_absolute(repo_abs)
	DirAccess.make_dir_recursive_absolute(OUT_ARTIFACT_DIR)
	var p1 := repo_abs.path_join(filename)
	var p2 := OUT_ARTIFACT_DIR.path_join(filename)
	var e1 := img.save_png(p1)
	var e2 := img.save_png(p2)
	print("[SHOT] %s -> repo=%d (%s) art=%d" % [filename, e1, p1, e2])


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var packed := ResourceLoader.load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	if packed == null:
		printerr("[ERR] MainMenu.tscn konnte nicht geladen werden.")
		quit(1)
		return

	var menu := packed.instantiate()
	root.add_child(menu)
	await _wait_frames(5)

	var fake_manifest := {
		"version": "v0.46.0",
		"phase": "Phase 4.6 · Vorschau-Release (Simulation)",
		"commit": "ab12cd3",
		"built_at": "26.12.2026 17:45 MEZ",
		"notes": "Vorschau-Ansicht: Neues Update steht bereit.\n• Eigenständiges Windows-Setup (Umbrakar-Hollow-Setup.exe)\n• Portable Einzeldatei (Umbrakar-Hollow.exe)\n• Automatischer Download, SHA-256-Prüfung & Neustart ohne Deinstallation",
		"sha256_exe": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
		"sha256_setup": "fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210",
		"assets": {
			"Umbrakar-Hollow-Setup.exe": {
				"name": "Umbrakar-Hollow-Setup.exe",
				"size": 169869312,
				"url": "https://github.com/erikgoersch0401-design/Umbrakar/releases/tag/latest",
			},
			"Umbrakar-Hollow.exe": {
				"name": "Umbrakar-Hollow.exe",
				"size": 241172480,
				"url": "https://github.com/erikgoersch0401-design/Umbrakar/releases/tag/latest",
			},
		},
		"release_url": "https://github.com/erikgoersch0401-design/Umbrakar/releases/tag/latest",
	}
	var fake_result := {
		"ok": true,
		"has_update": true,
		"local_version": "v0.45.0",
		"local_commit": "local",
		"remote_version": "v0.46.0",
		"remote_commit": "ab12cd3",
		"asset_name": "Umbrakar-Hollow-Setup.exe",
		"asset_size": 169869312,
		"notes": str(fake_manifest["notes"]),
		"auth_needed": false,
		"backend": "preview",
		"message": "Update verfügbar: v0.45.0 -> v0.46.0 (Simulation)",
	}
	var updater := root.get_node_or_null("AutoUpdater")
	if updater != null:
		updater.set_simulated_result(fake_result, fake_manifest)
	else:
		printerr("[ERR] Autoload AutoUpdater nicht gefunden!")
	await _wait_frames(3)
	await _save_shot("v045_01_hauptmenue_update_button.png")

	var dlg := menu.find_child("UpdateDialog", true, false)
	if dlg != null:
		dlg.open_dialog()
		dlg.set_progress_preview(64.0, "Lade Update… 103,7 MB / 162,0 MB (64 %)")
		await _wait_frames(3)
		await _save_shot("v045_02_auto_update_dialog.png")
	else:
		printerr("[ERR] UpdateDialog nicht gefunden!")

	menu.queue_free()
	await _wait_frames(2)
	quit(0)
