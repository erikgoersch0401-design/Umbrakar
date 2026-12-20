extends Control

## Modal zum Erstellen einer neuen prozeduralen Welt (Name, Seed, Schwierigkeit).

signal world_created(world: Dictionary)

var selected_difficulty: String = "Normal"
var _diff_buttons: Dictionary = {}

@onready var name_input: LineEdit = %WorldNameInput
@onready var seed_input: LineEdit = %SeedInput
@onready var random_seed_button: Button = %RandomSeedButton
@onready var diff_container: HBoxContainer = %DifficultyRow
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
	_build_difficulty_buttons()


func open_dialog(default_difficulty: String = "Normal") -> void:
	selected_difficulty = default_difficulty if default_difficulty in GameConfig.DIFFICULTIES else "Normal"
	var next_index := WorldStore.get_worlds().size() + 1
	name_input.text = "Hollow - Welt %d" % next_index
	seed_input.text = WorldStore.generate_random_seed()
	error_label.text = ""
	error_label.visible = false
	_refresh_difficulty_buttons()
	visible = true
	name_input.grab_focus()
	name_input.select_all()


func close_dialog() -> void:
	visible = false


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
		var active: bool = (diff == selected_difficulty)
		var box := StyleBoxFlat.new()
		box.corner_radius_top_left = 7
		box.corner_radius_top_right = 7
		box.corner_radius_bottom_left = 7
		box.corner_radius_bottom_right = 7
		box.border_width_left = 1
		box.border_width_right = 1
		box.border_width_top = 1
		box.border_width_bottom = 1
		if active:
			box.bg_color = GameConfig.COLOR_ICE_WHITE
			box.border_color = GameConfig.COLOR_ICE_WHITE
			btn.add_theme_color_override("font_color", GameConfig.COLOR_TEXT_DARK)
			btn.add_theme_color_override("font_hover_color", GameConfig.COLOR_TEXT_DARK)
		else:
			box.bg_color = Color("#132F4A")
			box.border_color = Color("#456A8A")
			btn.add_theme_color_override("font_color", Color("#E6F4FF"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", box)
		btn.add_theme_stylebox_override("pressed", box)
		btn.add_theme_stylebox_override("focus", box)


func _on_difficulty_clicked(diff: String) -> void:
	selected_difficulty = diff
	_refresh_difficulty_buttons()


func _on_random_seed_pressed() -> void:
	seed_input.text = WorldStore.generate_random_seed()


func _on_create_pressed() -> void:
	var result := WorldStore.create_world(name_input.text, seed_input.text, selected_difficulty)
	if not bool(result.get("ok", false)):
		error_label.text = str(result.get("error", "Fehler beim Erstellen der Welt."))
		error_label.visible = true
		return
	visible = false
	world_created.emit(result.get("world", {}))
