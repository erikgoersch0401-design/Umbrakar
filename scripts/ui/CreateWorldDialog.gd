extends Control

## Modal zum Erstellen einer neuen prozeduralen Welt (Name, Seed, Schwierigkeit).

signal world_created(world: Dictionary)

var selected_difficulty: String = "Normal"
var _selected_temp_zone: String = "zufaellig"
var _diff_buttons: Dictionary = {}
var _temp_buttons: Dictionary = {}

@onready var name_input: LineEdit = %WorldNameInput
@onready var seed_input: LineEdit = %SeedInput
@onready var random_seed_button: Button = %RandomSeedButton
@onready var temp_btn_random: Button = %TempBtnRandom
@onready var temp_btn_cold: Button = %TempBtnCold
@onready var temp_btn_cool: Button = %TempBtnCool
@onready var temp_btn_temperate: Button = %TempBtnTemperate
@onready var temp_btn_warm: Button = %TempBtnWarm
@onready var temp_btn_hot: Button = %TempBtnHot
@onready var temp_zone_hint: Label = %TempZoneHint
@onready var diff_container: HBoxContainer = %DifficultyRow
@onready var difficulty_hint: Label = %DifficultyHint
@onready var error_label: Label = %ErrorLabel
@onready var cancel_button: Button = %CancelButton
@onready var create_button: Button = %CreateButton


func _ready() -> void:
	visible = false
	random_seed_button.pressed.connect(_on_random_seed_pressed)
	cancel_button.pressed.connect(close_dialog)
	create_button.pressed.connect(_on_create_pressed)
	name_input.text_submitted.connect(func(_t: String): _on_create_pressed())
	seed_input.text_submitted.connect(func(_t: String): _on_create_pressed())
	_bind_temperature_buttons()
	_build_difficulty_buttons()


func open_dialog(default_difficulty: String = "Normal") -> void:
	selected_difficulty = default_difficulty if default_difficulty in GameConfig.DIFFICULTIES else "Normal"
	_selected_temp_zone = "zufaellig"
	var next_index := WorldStore.get_worlds().size() + 1
	name_input.text = "Hollow - Welt %d" % next_index
	seed_input.text = WorldStore.generate_random_seed()
	error_label.text = ""
	error_label.visible = false
	_refresh_temperature_buttons()
	_refresh_difficulty_buttons()
	visible = true
	name_input.grab_focus()
	name_input.select_all()


func close_dialog() -> void:
	visible = false


func set_temperature_zone(zone: String) -> void:
	_selected_temp_zone = TerrainGenerator.normalize_temperature_zone(zone)
	_refresh_temperature_buttons()


func get_selected_temperature_zone() -> String:
	return _selected_temp_zone


func _bind_temperature_buttons() -> void:
	_temp_buttons = {
		"zufaellig": temp_btn_random,
		"kalt": temp_btn_cold,
		"kuehl": temp_btn_cool,
		"gemaessigt": temp_btn_temperate,
		"warm": temp_btn_warm,
		"heiss": temp_btn_hot,
	}
	for zone_id in _temp_buttons.keys():
		var btn: Button = _temp_buttons[zone_id]
		if btn != null:
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.pressed.connect(_on_temp_zone_clicked.bind(zone_id))
	_refresh_temperature_buttons()


func _refresh_temperature_buttons() -> void:
	for zone_id in _temp_buttons.keys():
		var btn: Button = _temp_buttons[zone_id]
		if btn == null:
			continue
		var active: bool = (zone_id == _selected_temp_zone)
		_apply_pill_style(btn, active)
	if temp_zone_hint != null:
		if _selected_temp_zone == "zufaellig":
			temp_zone_hint.text = "Zufällig: Alle 15 Oberflächen-Biome mit gleicher Wahrscheinlichkeit."
		else:
			var b_names: Array[String] = []
			for bid in TerrainGenerator.get_spawn_biomes_for_temperature_zone(_selected_temp_zone):
				b_names.append(TerrainGenerator.get_biome_name(bid))
			temp_zone_hint.text = "%s (%s): %s" % [
				TerrainGenerator.get_temperature_zone_label(_selected_temp_zone),
				TerrainGenerator.get_temperature_zone_range_text(_selected_temp_zone),
				", ".join(b_names)
			]


func _on_temp_zone_clicked(zone_id: String) -> void:
	_selected_temp_zone = TerrainGenerator.normalize_temperature_zone(zone_id)
	_refresh_temperature_buttons()


func _apply_pill_style(btn: Button, active: bool) -> void:
	var box := StyleBoxFlat.new()
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.corner_radius_bottom_right = 3
	box.border_width_left = 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	if active:
		box.bg_color = Color("#4B381B")
		box.border_color = Color("#D8A24A")
		btn.add_theme_color_override("font_color", Color("#F7E6C4"))
		btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	else:
		box.bg_color = Color("#18232E")
		box.border_color = Color("#475C70")
		btn.add_theme_color_override("font_color", Color("#D8E2EB"))
		btn.add_theme_color_override("font_hover_color", Color("#F7E6C4"))
	btn.add_theme_stylebox_override("normal", box)
	btn.add_theme_stylebox_override("hover", box)
	btn.add_theme_stylebox_override("pressed", box)
	btn.add_theme_stylebox_override("focus", box)


func _build_difficulty_buttons() -> void:
	for child in diff_container.get_children():
		child.queue_free()
	_diff_buttons.clear()
	for diff in GameConfig.DIFFICULTIES:
		var btn := Button.new()
		btn.text = diff
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 36)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(_on_difficulty_clicked.bind(diff))
		diff_container.add_child(btn)
		_diff_buttons[diff] = btn
	_refresh_difficulty_buttons()


func _refresh_difficulty_buttons() -> void:
	for diff in _diff_buttons.keys():
		var btn: Button = _diff_buttons[diff]
		_apply_pill_style(btn, diff == selected_difficulty)
	if difficulty_hint != null:
		difficulty_hint.text = DifficultyRules.get_description(selected_difficulty)


func _on_difficulty_clicked(diff: String) -> void:
	selected_difficulty = diff
	_refresh_difficulty_buttons()


func _on_random_seed_pressed() -> void:
	seed_input.text = WorldStore.generate_random_seed()


func _on_create_pressed() -> void:
	var result := WorldStore.create_world(name_input.text, seed_input.text, selected_difficulty, _selected_temp_zone)
	if not bool(result.get("ok", false)):
		error_label.text = str(result.get("error", "Fehler beim Erstellen der Welt."))
		error_label.visible = true
		return
	visible = false
	world_created.emit(result.get("world", {}))
