extends SceneTree

## Automatisierte Headless-Tests fuer Umbrakar: Hollow (Phase 1).
## Prueft WorldStore-Persistenz, SettingsStore-Persistenz und alle UI-Szenen.

var _passed := 0
var _failed := 0


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Umbrakar: Hollow - Headless Tests ===")
	_test_game_config()
	_test_world_store()
	_test_settings_store()
	_test_scenes_load_and_nodes()
	print("=== Ergebnis: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] " + label)
	else:
		_failed += 1
		printerr("[FAIL] " + label)


func _test_game_config() -> void:
	var cfg := root.get_node_or_null("GameConfig")
	_assert(cfg != null, "Autoload GameConfig vorhanden")
	if cfg == null:
		return
	_assert(cfg.GAME_TITLE == "Umbrakar", "Spielname ist Umbrakar")
	_assert(cfg.WORLD_SUBTITLE == "Hollow", "Untertitel ist Hollow")
	_assert(cfg.PLAYER_MAX_HEALTH == 10, "Spieler hat 10 Leben")
	_assert(cfg.BOSS_MAX_HEALTH == 30000, "Vorgrath hat 30.000 Leben")
	_assert(cfg.HEALTH_REGEN_ENABLED == false, "Keine Regeneration")
	_assert(cfg.DIFFICULTIES.size() == 4, "4 Schwierigkeitsstufen vorhanden")


func _test_world_store() -> void:
	var ws := root.get_node_or_null("WorldStore")
	_assert(ws != null, "Autoload WorldStore vorhanden")
	if ws == null:
		return

	var orig_path: String = ws.storage_path
	var test_path := "user://test_worlds_ci.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

	ws.storage_path = test_path
	ws.load_worlds()

	_assert(ws.get_worlds().size() == 1, "Erststart legt genau 1 Startwelt an")
	_assert(str(ws.get_selected_world().get("name", "")) == "Hollow - Erste Welt", "Startwelt heisst Hollow - Erste Welt")
	_assert(FileAccess.file_exists(test_path), "user://worlds.json Testdatei wird gespeichert")

	var bad: Dictionary = ws.create_world("   ", "12345", "Normal")
	_assert(not bool(bad.get("ok", true)), "Leerer Weltname wird abgewiesen")

	var res_custom: Dictionary = ws.create_world("Nordberg Test", "UMBRA-777", "Umbrakar")
	_assert(bool(res_custom.get("ok", false)), "Welt mit eigenem Seed erstellt")
	var custom_id := str(res_custom.get("world", {}).get("id", ""))
	_assert(str(res_custom.get("world", {}).get("seed", "")) == "UMBRA-777", "Eigener Seed exakt gespeichert")
	_assert(str(res_custom.get("world", {}).get("difficulty", "")) == "Umbrakar", "Schwierigkeit Umbrakar gespeichert")
	_assert(not str(res_custom.get("world", {}).get("created_at_display", "")).is_empty(), "Zeitstempel vorhanden")

	var res_rand: Dictionary = ws.create_world("Zufallswelt", "", "Hart")
	_assert(bool(res_rand.get("ok", false)), "Welt mit Zufalls-Seed erstellt")
	_assert(str(res_rand.get("world", {}).get("seed", "")).length() >= 8, "Zufalls-Seed wurde generiert")

	_assert(ws.update_world_difficulty(custom_id, "Sanft"), "Schwierigkeit laesst sich aktualisieren")
	ws.select_world(custom_id)

	# Neu-Laden aus Datei simulieren
	ws.worlds.clear()
	ws.selected_world_id = ""
	ws.load_worlds()
	_assert(ws.get_worlds().size() == 3, "Nach Reload sind alle 3 Welten vorhanden")
	_assert(str(ws.get_selected_world().get("id", "")) == custom_id, "Ausgewaehlte Welt bleibt nach Reload erhalten")
	_assert(str(ws.get_selected_world().get("difficulty", "")) == "Sanft", "Aktualisierte Schwierigkeit bleibt nach Reload erhalten")

	_assert(ws.delete_world(custom_id), "Welt laesst sich loeschen")
	ws.worlds.clear()
	ws.load_worlds()
	_assert(ws.get_worlds().size() == 2, "Nach Reload nach Loeschen bleiben 2 Welten")

	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	ws.storage_path = orig_path
	ws.load_worlds()


func _test_settings_store() -> void:
	var ss := root.get_node_or_null("SettingsStore")
	_assert(ss != null, "Autoload SettingsStore vorhanden")
	if ss == null:
		return

	var orig_path: String = ss.storage_path
	var test_path := "user://test_settings_ci.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

	ss.storage_path = test_path
	ss.load_settings()

	_assert(ss.events_without_warning == true, "Events ohne Ankuendigung standardmaessig aktiv")
	ss.set_events_without_warning(false)
	ss.set_performance_preset("Ultra")
	ss.set_master_volume(0.35)

	ss.events_without_warning = true
	ss.performance_preset = "Mittel"
	ss.master_volume = 1.0
	ss.load_settings()

	_assert(ss.events_without_warning == false, "Events-Toggle false bleibt nach Reload erhalten")
	_assert(ss.performance_preset == "Ultra", "Performance-Stufe Ultra bleibt nach Reload erhalten")
	_assert(ss.render_distance_chunks == 24, "Render-Distanz fuer Ultra ist 24 Chunks")
	_assert(absf(ss.master_volume - 0.35) < 0.01, "Lautstaerke 0.35 bleibt nach Reload erhalten")

	ss.reset_defaults()
	_assert(ss.events_without_warning == true and ss.performance_preset == "Hoch", "Reset stellt Defaults wieder her")

	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	ss.storage_path = orig_path
	ss.load_settings()


func _test_scenes_load_and_nodes() -> void:
	var scene_paths := [
		"res://scenes/main_menu/WorldCard.tscn",
		"res://scenes/main_menu/CreateWorldDialog.tscn",
		"res://scenes/main_menu/SettingsDialog.tscn",
		"res://scenes/main_menu/ModePreviewDialog.tscn",
		"res://scenes/main_menu/MainMenu.tscn"
	]
	for p in scene_paths:
		var packed := ResourceLoader.load(p) as PackedScene
		_assert(packed != null, "Szene ladbar: " + p)
		if packed == null:
			continue
		var inst := packed.instantiate()
		_assert(inst != null, "Szene instanziierbar: " + p)
		if p.ends_with("MainMenu.tscn"):
			root.add_child(inst)
			for req in ["SettingsButton", "SingleplayerButton", "HostButton", "ServerButton", "NewWorldButton", "QuitButton", "WorldListContainer", "DifficultyRow", "CreateWorldDialog", "SettingsDialog", "ModePreviewDialog", "WorldPreviewBanner"]:
				_assert(inst.find_child(req, true, false) != null, "MainMenu Pflicht-Node vorhanden: " + req)
			inst.queue_free()
		else:
			inst.free()
