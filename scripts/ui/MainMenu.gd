extends Control

## Hauptmenue fuer Umbrakar: Hollow (Phase 1).
## Blau/Grau gemaess Mockup mit 4-Boegen-Logo, Weltauswahl, Schwierigkeit, Einstellungen & Beenden.

const WORLD_CARD_SCENE := preload("res://scenes/main_menu/WorldCard.tscn")

var _pending_difficulty: String = "Normal"
var _pending_delete_world_id: String = ""
var _difficulty_buttons: Dictionary = {}

@onready var settings_button: Button = %SettingsButton
@onready var status_label: Label = %TopStatusLabel
@onready var singleplayer_button: Button = %SingleplayerButton
@onready var host_button: Button = %HostButton
@onready var server_button: Button = %ServerButton
@onready var events_status_label: Label = %EventsStatusLabel

@onready var preview_banner: Control = %WorldPreviewBanner
@onready var world_list_container: VBoxContainer = %WorldListContainer
@onready var empty_worlds_label: Label = %EmptyWorldsLabel
@onready var new_world_button: Button = %NewWorldButton
@onready var difficulty_row: HBoxContainer = %DifficultyRow
@onready var difficulty_hint_label: Label = %DifficultyHintLabel

@onready var quit_button: Button = %QuitButton
@onready var footer_label: Label = %FooterLabel

@onready var create_world_dialog: Control = %CreateWorldDialog
@onready var settings_dialog: Control = %SettingsDialog
@onready var mode_preview_dialog: Control = %ModePreviewDialog


func _ready() -> void:
	status_label.text = "%s  ·  %s  ·  %s" % [GameConfig.FULL_TITLE, GameConfig.BUILD_PHASE, GameConfig.ENGINE_LABEL]
	footer_label.text = "Spieler %d Leben  ·  %s ca. 30.000 Leben  ·  keine Regeneration" % [GameConfig.PLAYER_MAX_HEALTH, GameConfig.BOSS_NAME]

	settings_button.pressed.connect(func(): settings_dialog.open_dialog())
	singleplayer_button.pressed.connect(_on_singleplayer_pressed)
	host_button.pressed.connect(_on_host_pressed)
	server_button.pressed.connect(_on_server_pressed)
	new_world_button.pressed.connect(_on_new_world_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	mode_preview_dialog.confirmed.connect(_on_delete_confirmed)
	WorldStore.worlds_changed.connect(_rebuild_world_list)
	WorldStore.selected_world_changed.connect(_on_selected_world_changed)
	SettingsStore.settings_changed.connect(_refresh_events_status)

	_build_difficulty_buttons()
	_rebuild_world_list()
	_on_selected_world_changed(WorldStore.get_selected_world())
	_refresh_events_status()


func _build_difficulty_buttons() -> void:
	for child in difficulty_row.get_children():
		child.queue_free()
	_difficulty_buttons.clear()
	for diff in GameConfig.DIFFICULTIES:
		var btn := Button.new()
		btn.text = diff
		btn.name = "Difficulty_" + diff
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 38)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(_on_difficulty_pressed.bind(diff))
		difficulty_row.add_child(btn)
		_difficulty_buttons[diff] = btn


func _refresh_difficulty_buttons(active_diff: String) -> void:
	for diff in _difficulty_buttons.keys():
		var btn: Button = _difficulty_buttons[diff]
		var is_active: bool = (diff == active_diff)
		var box := StyleBoxFlat.new()
		box.corner_radius_top_left = 8
		box.corner_radius_top_right = 8
		box.corner_radius_bottom_left = 8
		box.corner_radius_bottom_right = 8
		box.border_width_left = 1
		box.border_width_right = 1
		box.border_width_top = 1
		box.border_width_bottom = 1
		if is_active:
			box.bg_color = GameConfig.COLOR_ICE_WHITE
			box.border_color = GameConfig.COLOR_ICE_WHITE
			btn.add_theme_color_override("font_color", GameConfig.COLOR_TEXT_DARK)
			btn.add_theme_color_override("font_hover_color", GameConfig.COLOR_TEXT_DARK)
			btn.add_theme_color_override("font_pressed_color", GameConfig.COLOR_TEXT_DARK)
		else:
			box.bg_color = Color("#122D46")
			box.border_color = Color("#466D8E")
			btn.add_theme_color_override("font_color", Color("#E6F4FF"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
		var hover_box := box.duplicate()
		if not is_active:
			hover_box.bg_color = Color("#1B3F60")
			hover_box.border_color = Color("#6BA8D6")
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", hover_box)
		btn.add_theme_stylebox_override("pressed", box)
		btn.add_theme_stylebox_override("focus", box)
	difficulty_hint_label.text = str(GameConfig.DIFFICULTY_DESCRIPTIONS.get(active_diff, ""))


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
		preview_banner.set_world_preview("000000000", _pending_difficulty)
		_refresh_difficulty_buttons(_pending_difficulty)
		return
	var diff := str(world.get("difficulty", "Normal"))
	_pending_difficulty = diff
	preview_banner.set_world_preview(str(world.get("seed", "482917305")), diff)
	_refresh_difficulty_buttons(diff)


func _on_difficulty_pressed(diff: String) -> void:
	_pending_difficulty = diff
	var selected := WorldStore.get_selected_world()
	if not selected.is_empty():
		WorldStore.update_world_difficulty(str(selected["id"]), diff)
	else:
		preview_banner.set_world_preview("000000000", diff)
		_refresh_difficulty_buttons(diff)


func _refresh_events_status() -> void:
	if SettingsStore.events_without_warning:
		events_status_label.text = "Events/Bossfights ohne Ankündigung: Aktiv (in Einstellungen abschaltbar)."
		events_status_label.add_theme_color_override("font_color", Color("#BFE0F7"))
	else:
		events_status_label.text = "Events/Bossfights ohne Ankündigung: Deaktiviert (in Einstellungen)."
		events_status_label.add_theme_color_override("font_color", Color("#91ADC5"))


func _on_new_world_pressed() -> void:
	create_world_dialog.open_dialog(_pending_difficulty)


func _on_singleplayer_pressed() -> void:
	var selected := WorldStore.get_selected_world()
	if selected.is_empty():
		create_world_dialog.open_dialog(_pending_difficulty)
		return
	var msg := (
		"Ausgewählte Welt ist gespeichert und bereit:\n\n"
		+ "Name: %s\n" % str(selected.get("name", ""))
		+ "Untertitel: %s\n" % str(selected.get("subtitle", GameConfig.WORLD_SUBTITLE))
		+ "Seed: %s\n" % str(selected.get("seed", ""))
		+ "Schwierigkeit: %s\n" % str(selected.get("difficulty", "Normal"))
		+ "Erstellt: %s\n\n" % str(selected.get("created_at_display", ""))
		+ "Ehrlicher Stand: Die prozedurale 3D-Welt wird erst in Phase 2 gebaut (nach Vorab-Mockup und Eriks Freigabe). "
		+ "Es gibt keinen Welteditor — Terrain, Biome, Chunks und Delta-Speicherung entstehen direkt im Code."
	)
	mode_preview_dialog.open_info("Einzelspieler — Welt gespeichert", "Folgt in Phase 2", msg, "Alles klar")


func _on_host_pressed() -> void:
	var msg := (
		"Dieser Eintrag ist in Phase 1 bewusst nur Oberfläche.\n\n"
		+ "Geplant für Phase 5a: Lokales Hosten über Godot ENetMultiplayerPeer. "
		+ "Die Welt läuft dabei direkt auf dem Rechner des Hosts und ist erreichbar, solange der Host online ist."
	)
	mode_preview_dialog.open_info("Spiel hosten (lokal)", "Nur Oberfläche · Phase 5", msg, "Verstanden")


func _on_server_pressed() -> void:
	var msg := (
		"Dieser Eintrag ist in Phase 1 bewusst nur Oberfläche.\n\n"
		+ "Geplant für Phase 5b: Externer 24/7-Server (Godot Headless Dedicated Server) "
		+ "mit Einladungscode für Freunde. Anbieter und Kosten werden vor Phase 5 entschieden."
	)
	mode_preview_dialog.open_info("Server (extern, rund um die Uhr)", "Nur Oberfläche · Phase 5", msg, "Verstanden")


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
