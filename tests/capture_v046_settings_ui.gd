extends SceneTree

## Erzeugt 4 Live-Screenshots aller neuen Einstellungs-Tabs (v0.46.0) ueber das MainMenu.

const OUT_REPO := "/home/antigravity/erikgoersch0401-design/Umbrakar/docs/berichte/screenshots/v046"
const OUT_ART := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/08673f78-8227-4092-bb46-203c5455d9f9"

const FILES := [
	"v046_01_einstellungen_anzeige_grafik.png",
	"v046_02_einstellungen_steuerung.png",
	"v046_03_einstellungen_audio.png",
	"v046_04_einstellungen_spielwelt_hud.png",
]


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_REPO)
	var packed := load("res://scenes/main_menu/MainMenu.tscn") as PackedScene
	if packed == null:
		printerr("MainMenu.tscn konnte nicht geladen werden")
		quit(1)
		return
	var menu: Control = packed.instantiate()
	root.add_child(menu)
	await _wait_frames(10)

	var dlg: Control = menu.get_node_or_null("%SettingsDialog")
	if dlg == null:
		printerr("SettingsDialog nicht gefunden")
		quit(1)
		return
	dlg.call("open_dialog")
	await _wait_frames(6)

	for i in 4:
		dlg.call("select_tab", i)
		await _wait_frames(8)
		var img := root.get_texture().get_image()
		if img == null:
			printerr("Screenshot-Image null fuer Tab %d" % i)
			quit(1)
			return
		var repo_p := OUT_REPO.path_join(FILES[i])
		var art_p := OUT_ART.path_join(FILES[i])
		var err1 := img.save_png(repo_p)
		var err2 := img.save_png(art_p)
		print("Saved Tab %d: %s (err=%d / %d, %dx%d)" % [i, FILES[i], err1, err2, img.get_width(), img.get_height()])

	quit(0)
