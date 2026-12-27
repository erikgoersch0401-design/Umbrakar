extends Control

## Hauptmenue fuer Umbrakar: Hollow (v0.9.0).
## Dunkler nordischer Survival-Stil nach Eriks Referenz:
## Vollhoehen-Sidebar links, schwebende Karte "WELT & SCHWIERIGKEIT", animierte Sturm-Kueste rechts.

const WORLD_SCENE_PATH := "res://scenes/world/WorldScene.tscn"
const BIOM_LABOR_SCENE_PATH := "res://scenes/dev/BiomLabor.tscn"
const WORLD_CARD_SCENE := preload("res://scenes/main_menu/WorldCard.tscn")

var _pending_difficulty: String = "Normal"
var _pending_delete_world_id: String = ""
var _difficulty_buttons: Dictionary = {}

@onready var settings_button: Button = %SettingsButton
@onready var update_button: Button = %UpdateButton
@onready var update_sub_label: Label = %UpdateSubLabel
@onready var status_label: Label = %TopStatusLabel
@onready var singleplayer_button: Button = %SingleplayerButton
@onready var active_world_left_label: Label = %ActiveWorldLeftLabel
@onready var biom_labor_button: Button = %BiomLaborButton
@onready var host_button: Button = %HostButton
@onready var server_button: Button = %ServerButton
@onready var worlds_menu_button: Button = %WorldsMenuButton
@onready var worlds_menu_sub_label: Label = %WorldsMenuSubLabel
@onready var credits_button: Button = %CreditsButton
@onready var events_status_label: Label = %EventsStatusLabel

@onready var world_panel: Control = %WorldPanel
@onready var selected_world_title: Label = %SelectedWorldTitle
@onready var selected_world_meta: Label = %SelectedWorldMeta
@onready var preview_banner: Control = %WorldPreviewBanner
@onready var world_list_container: VBoxContainer = %WorldListContainer
@onready var empty_worlds_label: Label = %EmptyWorldsLabel
@onready var start_world_button: Button = %StartWorldButton
@onready var new_world_button: Button = %NewWorldButton
@onready var delete_world_button: Button = %DeleteWorldButton
@onready var difficulty_row: HBoxContainer = %DifficultyRow
@onready var difficulty_hint_label: Label = %DifficultyHintLabel

@onready var quit_button: Button = %QuitButton
@onready var footer_label: Label = %FooterLabel

@onready var create_world_dialog: Control = %CreateWorldDialog
@onready var settings_dialog: Control = %SettingsDialog
@onready var mode_preview_dialog: Control = %ModePreviewDialog
@onready var update_dialog: Control = %UpdateDialog

var _update_btn_normal_default: StyleBox = null
var _update_btn_hover_default: StyleBox = null


func _ready() -> void:
	var full_banner := GameConfig.get_build_banner()
	var ver_part := GameConfig.BUILD_VERSION
	var commit_part := "local"
	if FileAccess.file_exists(GameConfig.BUILD_INFO_PATH):
		var bf := FileAccess.open(GameConfig.BUILD_INFO_PATH, FileAccess.READ)
		if bf != null:
			var parsed = JSON.parse_string(bf.get_as_text())
			bf.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				ver_part = str(parsed.get("version", ver_part))
				commit_part = str(parsed.get("commit", commit_part))
	status_label.text = "%s · %s · %s · Build %s · %s" % [GameConfig.FULL_TITLE, ver_part, GameConfig.BUILD_PHASE, commit_part, GameConfig.ENGINE_LABEL]
	status_label.tooltip_text = full_banner
	footer_label.text = "Spieler: %d Leben · %s: ca. 30.000 Leben · %s" % [GameConfig.PLAYER_MAX_HEALTH, GameConfig.BOSS_NAME, DifficultyRules.get_short_regen_label(_pending_difficulty)]

	_update_btn_normal_default = update_button.get_theme_stylebox("normal")
	_update_btn_hover_default = update_button.get_theme_stylebox("hover")

	settings_button.pressed.connect(func(): settings_dialog.open_dialog())
	update_button.pressed.connect(func(): update_dialog.open_dialog())
	singleplayer_button.pressed.connect(_on_singleplayer_pressed)
	biom_labor_button.pressed.connect(_on_biom_labor_pressed)
	start_world_button.pressed.connect(_on_singleplayer_pressed)
	host_button.pressed.connect(_on_host_pressed)
	server_button.pressed.connect(_on_server_pressed)
	worlds_menu_button.pressed.connect(_on_worlds_menu_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	new_world_button.pressed.connect(_on_new_world_pressed)
	delete_world_button.pressed.connect(_on_delete_selected_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	mode_preview_dialog.confirmed.connect(_on_delete_confirmed)
	create_world_dialog.world_created.connect(_on_world_created)
	WorldStore.worlds_changed.connect(_rebuild_world_list)
	WorldStore.selected_world_changed.connect(_on_selected_world_changed)
	SettingsStore.settings_changed.connect(_refresh_events_status)

	AutoUpdater.check_started.connect(_on_update_check_started)
	AutoUpdater.check_finished.connect(_on_update_check_finished)

	_build_difficulty_buttons()
	_rebuild_world_list()
	_on_selected_world_changed(WorldStore.get_selected_world())
	_refresh_events_status()
	_refresh_update_button(AutoUpdater.last_result)

	if DisplayServer.get_name() != "headless":
		var t := get_tree().create_timer(1.5)
		t.timeout.connect(func():
			if is_instance_valid(self) and AutoUpdater.last_result.is_empty():
				AutoUpdater.check_for_updates(true)
		)


func _build_difficulty_buttons() -> void:
	for child in difficulty_row.get_children():
		child.queue_free()
	_difficulty_buttons.clear()
	for diff in GameConfig.DIFFICULTIES:
		var btn := Button.new()
		btn.text = diff.to_upper()
		btn.name = "Difficulty_" + diff
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 32)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(_on_difficulty_pressed.bind(diff))
		difficulty_row.add_child(btn)
		_difficulty_buttons[diff] = btn


func _refresh_difficulty_buttons(active_diff: String) -> void:
	for diff in _difficulty_buttons.keys():
		var btn: Button = _difficulty_buttons[diff]
		var is_active: bool = (diff == active_diff)
		var box := StyleBoxFlat.new()
		box.corner_radius_top_left = 3
		box.corner_radius_top_right = 3
		box.corner_radius_bottom_left = 3
		box.corner_radius_bottom_right = 3
		box.border_width_left = 1
		box.border_width_right = 1
		box.border_width_top = 1
		box.border_width_bottom = 1
		if is_active:
			box.bg_color = Color("#4B381B")
			box.border_color = Color("#D8A24A")
			btn.add_theme_color_override("font_color", Color("#F7E6C4"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
		else:
			box.bg_color = Color("#0F1822")
			box.border_color = Color("#2E3E4E")
			btn.add_theme_color_override("font_color", Color("#AEBAC5"))
			btn.add_theme_color_override("font_hover_color", Color("#EEF4F8"))
			btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
		var hover_box := box.duplicate()
		if not is_active:
			hover_box.bg_color = Color("#182532")
			hover_box.border_color = Color("#61788D")
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", hover_box)
		btn.add_theme_stylebox_override("pressed", box)
		btn.add_theme_stylebox_override("focus", box)
	difficulty_hint_label.text = DifficultyRules.get_description(active_diff)
	footer_label.text = "Spieler: %d Leben · %s: ca. 30.000 Leben · %s" % [GameConfig.PLAYER_MAX_HEALTH, GameConfig.BOSS_NAME, DifficultyRules.get_short_regen_label(active_diff)]


func _rebuild_world_list() -> void:
	for child in world_list_container.get_children():
		child.queue_free()
	var list := WorldStore.get_worlds()
	var current_id := WorldStore.selected_world_id
	empty_worlds_label.visible = list.is_empty()
	for w in list:
		var card: PanelContainer = WORLD_CARD_SCENE.instantiate()
		world_list_container.add_child(card)
		card.setup(w, str(w.get("id", "")) == current_id)
		card.selected.connect(_on_world_card_selected)
		card.delete_requested.connect(_on_world_delete_requested)


func _on_world_card_selected(world_id: String) -> void:
	WorldStore.select_world(world_id)


func _on_selected_world_changed(world: Dictionary) -> void:
	if world.is_empty():
		selected_world_title.text = "Keine Welt gewählt"
		selected_world_meta.text = "Lege unten eine neue prozedurale Welt an."
		worlds_menu_sub_label.text = "Keine Welt · " + _pending_difficulty
		if active_world_left_label != null:
			active_world_left_label.text = "Aktive Welt: Keine gewählt (klicke für Neue Welt)"
		delete_world_button.disabled = true
		preview_banner.set_world_preview("000000000", _pending_difficulty)
		_refresh_difficulty_buttons(_pending_difficulty)
		return
	var diff := str(world.get("difficulty", "Normal"))
	var wname := str(world.get("name", "Hollow - Erste Welt"))
	var seed_str := str(world.get("seed", "482917305"))
	var temp_z := TerrainGenerator.normalize_temperature_zone(str(world.get("temperature_zone", "zufaellig")))
	var zone_part := ("  ·  Zone: %s" % TerrainGenerator.get_temperature_zone_label(temp_z)) if temp_z != "zufaellig" else ""
	_pending_difficulty = diff
	selected_world_title.text = wname
	selected_world_meta.text = "Seed: %s%s  ·  %s: ca. 30.000 Leben" % [seed_str, zone_part, GameConfig.BOSS_NAME]
	worlds_menu_sub_label.text = "%s · %s" % [wname, diff]
	if active_world_left_label != null:
		active_world_left_label.text = "Spielt: %s · %s%s · Seed %s" % [wname, diff, (" · " + TerrainGenerator.get_temperature_zone_label(temp_z)) if temp_z != "zufaellig" else "", seed_str]
	delete_world_button.disabled = false
	preview_banner.set_world_preview(seed_str, diff)
	_refresh_difficulty_buttons(diff)


func _on_biom_labor_pressed() -> void:
	var packed := ResourceLoader.load(BIOM_LABOR_SCENE_PATH) as PackedScene
	if packed != null:
		get_tree().change_scene_to_packed(packed)
	else:
		mode_preview_dialog.open_info(
			"Biom-Labor (Editor)",
			"Szene nicht gefunden",
			"Die Editor-Szene (%s) konnte nicht geladen werden." % BIOM_LABOR_SCENE_PATH,
			"Verstanden"
		)


func _on_difficulty_pressed(diff: String) -> void:
	_pending_difficulty = diff
	var selected := WorldStore.get_selected_world()
	if not selected.is_empty():
		WorldStore.update_world_difficulty(str(selected["id"]), diff)
	else:
		worlds_menu_sub_label.text = "Keine Welt · " + diff
		preview_banner.set_world_preview("000000000", diff)
		_refresh_difficulty_buttons(diff)


func _refresh_events_status() -> void:
	if SettingsStore.events_without_warning:
		events_status_label.text = "Events/Bossfights ohne Ankündigung: Aktiv"
		events_status_label.add_theme_color_override("font_color", Color("#A7BDCB"))
	else:
		events_status_label.text = "Events/Bossfights ohne Ankündigung: Aus"
		events_status_label.add_theme_color_override("font_color", Color("#6E8292"))


func _on_worlds_menu_pressed() -> void:
	world_panel.visible = not world_panel.visible


func _on_credits_pressed() -> void:
	var msg := (
		"Umbrakar: Hollow\n"
		+ "Konzept, Spielwelt & Direktion: Erik\n"
		+ "Engine: Godot 4.8 Standard (Forward+)\n\n"
		+ "PBR-Texturen & Assets: CC0 (siehe assets/LICENSES.md)\n"
		+ "Build: " + GameConfig.get_build_banner()
	)
	mode_preview_dialog.open_info("Mitwirkende", GameConfig.BUILD_VERSION, msg, "Schließen")


func _on_new_world_pressed() -> void:
	create_world_dialog.open_dialog(_pending_difficulty)


func _on_world_created(_world: Dictionary) -> void:
	_on_singleplayer_pressed()


func _on_delete_selected_pressed() -> void:
	var selected := WorldStore.get_selected_world()
	if selected.is_empty():
		return
	_on_world_delete_requested(str(selected.get("id", "")), str(selected.get("name", "Welt")))


func _on_singleplayer_pressed() -> void:
	var selected := WorldStore.get_selected_world()
	if selected.is_empty():
		create_world_dialog.open_dialog(_pending_difficulty)
		return
	singleplayer_button.disabled = true
	start_world_button.disabled = true
	var prev_start_text := start_world_button.text
	var sp_sub := singleplayer_button.get_node_or_null("SPVBox/Sub") as Label
	var prev_sp_sub_text := sp_sub.text if sp_sub != null else ""
	start_world_button.text = "WELT WIRD GEÖFFNET…"
	if sp_sub != null:
		sp_sub.text = "Welt wird geladen…"
	status_label.text = "Welt „%s“ wird geöffnet…" % str(selected.get("name", "Welt"))
	if is_inside_tree():
		await get_tree().process_frame
	var packed := ResourceLoader.load(WORLD_SCENE_PATH) as PackedScene
	var err := ERR_CANT_OPEN
	if packed != null:
		err = get_tree().change_scene_to_packed(packed)
	if err != OK:
		singleplayer_button.disabled = false
		start_world_button.disabled = false
		start_world_button.text = prev_start_text
		if sp_sub != null:
			sp_sub.text = prev_sp_sub_text
		mode_preview_dialog.open_info(
			"Welt konnte nicht gestartet werden",
			"Fehlercode %d" % err,
			"Die 3D-Szene (%s) konnte nicht geladen werden. Bitte Build/Export prüfen." % WORLD_SCENE_PATH,
			"Verstanden"
		)


func _on_host_pressed() -> void:
	var msg := (
		"Umbrakar: Hollow wird zuerst als reines Singleplayer-Spiel bis einschließlich Superboss Vorgrath gebaut.\n\n"
		+ "Zukunft: Lokales Hosten über Godot ENetMultiplayerPeer (läuft, solange der Host online ist)."
	)
	mode_preview_dialog.open_info("Spiel hosten (lokal)", "Zukunft · Online", msg, "Verstanden")


func _on_server_pressed() -> void:
	var msg := (
		"Umbrakar: Hollow wird zuerst als reines Singleplayer-Spiel bis einschließlich Superboss Vorgrath gebaut.\n\n"
		+ "Zukunft: Externer 24/7-Server (Godot Headless Dedicated Server) mit Einladungscode für Freunde."
	)
	mode_preview_dialog.open_info("Server (extern, rund um die Uhr)", "Zukunft · Online", msg, "Verstanden")


func _on_world_delete_requested(world_id: String, world_name: String) -> void:
	_pending_delete_world_id = world_id
	mode_preview_dialog.open_confirm(
		"Welt entfernen?",
		"Gespeicherte Liste",
		"Soll die Welt \"%s\" dauerhaft aus der lokalen Welten-Liste (user://worlds.json) entfernt werden?" % world_name,
		"Entfernen",
		"Abbrechen"
	)


func _on_delete_confirmed() -> void:
	if not _pending_delete_world_id.is_empty():
		WorldStore.delete_world(_pending_delete_world_id)
		_pending_delete_world_id = ""


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_update_check_started() -> void:
	if update_sub_label != null:
		update_sub_label.text = "Prüfe GitHub Releases…"
		update_sub_label.add_theme_color_override("font_color", Color("#9CC2DF"))


func _on_update_check_finished(res: Dictionary) -> void:
	_refresh_update_button(res)


func _refresh_update_button(res: Dictionary) -> void:
	if update_button == null or update_sub_label == null:
		return
	var title_lbl := update_button.get_node_or_null("HBox/VBox/Title") as Label
	if res.is_empty():
		update_sub_label.text = "GitHub Releases · Prüfen"
		update_sub_label.add_theme_color_override("font_color", Color("#9DBCD6"))
		if title_lbl != null:
			title_lbl.add_theme_color_override("font_color", Color("#E0EDF7"))
		if _update_btn_normal_default != null:
			update_button.add_theme_stylebox_override("normal", _update_btn_normal_default)
		if _update_btn_hover_default != null:
			update_button.add_theme_stylebox_override("hover", _update_btn_hover_default)
		return

	var has_update := bool(res.get("has_update", false))
	var ok_check := bool(res.get("ok", false))
	var rem_ver := str(res.get("remote_version", "")).strip_edges()
	var loc_ver := str(AutoUpdater.get_local_build_info().get("version", GameConfig.BUILD_VERSION))

	if has_update:
		update_sub_label.text = "Neu: %s verfügbar!" % (rem_ver if not rem_ver.is_empty() else "Update")
		update_sub_label.add_theme_color_override("font_color", Color("#F7DC94"))
		if title_lbl != null:
			title_lbl.add_theme_color_override("font_color", Color("#FFF4D4"))
		var gold_normal := StyleBoxFlat.new()
		gold_normal.bg_color = Color(0.27, 0.20, 0.09, 0.72)
		gold_normal.border_width_left = 3
		gold_normal.border_color = Color(0.92, 0.70, 0.30, 0.98)
		gold_normal.content_margin_left = 14.0
		gold_normal.content_margin_top = 6.0
		gold_normal.content_margin_right = 12.0
		gold_normal.content_margin_bottom = 6.0
		var gold_hover := gold_normal.duplicate()
		gold_hover.bg_color = Color(0.35, 0.26, 0.12, 0.85)
		update_button.add_theme_stylebox_override("normal", gold_normal)
		update_button.add_theme_stylebox_override("hover", gold_hover)
	elif ok_check:
		update_sub_label.text = "Aktuell · %s" % (rem_ver if not rem_ver.is_empty() else loc_ver)
		update_sub_label.add_theme_color_override("font_color", Color("#8BE0A8"))
		if title_lbl != null:
			title_lbl.add_theme_color_override("font_color", Color("#E0EDF7"))
		if _update_btn_normal_default != null:
			update_button.add_theme_stylebox_override("normal", _update_btn_normal_default)
		if _update_btn_hover_default != null:
			update_button.add_theme_stylebox_override("hover", _update_btn_hover_default)
	else:
		update_sub_label.text = "Prüfung öffnen / Browser"
		update_sub_label.add_theme_color_override("font_color", Color("#E8B08A"))
		if title_lbl != null:
			title_lbl.add_theme_color_override("font_color", Color("#E0EDF7"))
		if _update_btn_normal_default != null:
			update_button.add_theme_stylebox_override("normal", _update_btn_normal_default)
		if _update_btn_hover_default != null:
			update_button.add_theme_stylebox_override("hover", _update_btn_hover_default)
