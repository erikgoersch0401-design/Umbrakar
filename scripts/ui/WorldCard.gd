extends PanelContainer

## Einzelne Welten-Karte in der Weltauswahl (Name, Schwierigkeit, Seed, Datum, Loeschen).

signal selected(world_id: String)
signal delete_requested(world_id: String, world_name: String)

var world_id: String = ""
var world_name: String = ""
var is_selected: bool = false

@onready var name_label: Label = %NameLabel
@onready var difficulty_badge: Label = %DifficultyBadge
@onready var meta_label: Label = %MetaLabel
@onready var delete_button: Button = %DeleteButton


func _ready() -> void:
	gui_input.connect(_on_gui_input)
	delete_button.pressed.connect(_on_delete_pressed)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func setup(world: Dictionary, selected_state: bool) -> void:
	world_id = str(world.get("id", ""))
	world_name = str(world.get("name", "Unbenannte Welt"))
	is_selected = selected_state
	var seed_val := str(world.get("seed", "-"))
	var diff := str(world.get("difficulty", "Normal"))
	var date_disp := str(world.get("created_at_display", ""))
	name_label.text = world_name
	difficulty_badge.text = diff
	meta_label.text = "Seed: %s  ·  %s" % [seed_val, date_disp]
	_apply_style()


func _apply_style() -> void:
	var box := StyleBoxFlat.new()
	box.corner_radius_top_left = 10
	box.corner_radius_top_right = 10
	box.corner_radius_bottom_left = 10
	box.corner_radius_bottom_right = 10
	box.content_margin_left = 12
	box.content_margin_right = 10
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	if is_selected:
		box.bg_color = GameConfig.COLOR_BUTTON_SELECTED
		box.border_color = GameConfig.COLOR_BUTTON_SELECTED_BORDER
		box.border_width_left = 2
		box.border_width_right = 2
		box.border_width_top = 2
		box.border_width_bottom = 2
	else:
		box.bg_color = Color("#16324A")
		box.border_color = Color("#3F6380")
		box.border_width_left = 1
		box.border_width_right = 1
		box.border_width_top = 1
		box.border_width_bottom = 1
	add_theme_stylebox_override("panel", box)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		selected.emit(world_id)


func _on_delete_pressed() -> void:
	delete_requested.emit(world_id, world_name)
