class_name DevConsole
extends PanelContainer

## Schlanke blaue Entwickler-Konsole (F1) fuer Umbrakar: Hollow (v0.8.0).
## Ermoeglicht Flugmodus, Biom-Teleports, Wetter, Tageszeit, Zeitraffer-Verrottung & Notfall-Befreiung.

signal command_submitted(cmd_line: String)
signal close_requested

@onready var log_label: RichTextLabel = %ConsoleLog
@onready var input_edit: LineEdit = %ConsoleInput


func _ready() -> void:
	visible = false
	if input_edit != null:
		input_edit.text_submitted.connect(_on_submitted)
		input_edit.gui_input.connect(_on_input_gui)


func open_console() -> void:
	visible = true
	if input_edit != null:
		input_edit.text = ""
		if DisplayServer.get_name() != "headless":
			input_edit.grab_focus()


func close_console() -> void:
	visible = false
	if input_edit != null:
		input_edit.release_focus()


func append_log(msg: String) -> void:
	if log_label == null:
		return
	log_label.append_text(msg + "\n")
	log_label.scroll_to_line(maxi(0, log_label.get_line_count() - 1))


func _on_submitted(raw: String) -> void:
	var txt := raw.strip_edges()
	if input_edit != null:
		input_edit.text = ""
	if txt.is_empty():
		return
	append_log("[color=#7CD6FF]> %s[/color]" % txt)
	command_submitted.emit(txt)


func _on_input_gui(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_F1:
			accept_event()
			close_requested.emit()
