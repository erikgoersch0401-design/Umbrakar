class_name DevConsole
extends PanelContainer

## Schlanker Befehls-Chat (F1) fuer Umbrakar: Hollow (v0.31.0).
## Alle Befehle starten mit '/'. Live-Vorschlaege, Tab-Vervollstaendigung,
## Verlauf (Pfeil hoch/runter) und '/list' fuer die komplette Befehlsliste.

signal command_submitted(cmd_line: String)
signal close_requested

const KNOWN_COMMANDS: Array[String] = [
	"/list", "/clear", "/speichern", "/position", "/seed",
	"/spielmodus", "/gamemode",
	"/fliegen", "/tempo", "/kamera", "/befreien", "/teleport",
	"/zeit", "/wetter", "/gezeiten", "/sichtweite", "/status",
	"/biom", "/biominfo", "/ebene", "/dorf", "/ort", "/tuer",
	"/faellen", "/verrottung", "/formen", "/baeume", "/steine",
	"/erze", "/schaetze", "/vorgrath",
	"/tiere", "/inventar", "/geben", "/heilen", "/schaden", "/rezepte", "/schwierigkeit"
]

@onready var log_label: RichTextLabel = %ConsoleLog
@onready var hint_label: Label = %HintLabel
@onready var input_edit: LineEdit = %ConsoleInput

var _history: Array[String] = []
var _history_idx: int = -1
var _current_matches: Array[String] = []


func _ready() -> void:
	visible = false
	if log_label != null:
		log_label.focus_mode = Control.FOCUS_NONE
	if input_edit != null:
		input_edit.text_submitted.connect(_on_submitted)
		input_edit.text_changed.connect(_on_text_changed)
		input_edit.gui_input.connect(_on_input_gui)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE or ke.keycode == KEY_F1 or ke.physical_keycode == KEY_F1:
			get_viewport().set_input_as_handled()
			close_requested.emit()
			return
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not get_global_rect().has_point(mb.position):
			get_viewport().set_input_as_handled()
			close_requested.emit()
			return


func open_console() -> void:
	visible = true
	if input_edit != null:
		input_edit.text = ""
		_on_text_changed("")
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


func clear_log() -> void:
	if log_label == null:
		return
	log_label.clear()


func _on_text_changed(new_text: String) -> void:
	_current_matches.clear()
	if hint_label == null:
		return
	var txt := new_text.strip_edges()
	if txt.is_empty():
		hint_label.text = "Tipp: Mit '/' starten · Tab ergänzt den Vorschlag · Pfeil hoch/runter = Verlauf"
		hint_label.modulate = Color(0.76, 0.90, 1.0, 0.92)
		return
	if not txt.begins_with("/"):
		hint_label.text = "Hinweis: Befehle starten mit '/' (z. B. /list)"
		hint_label.modulate = Color(1.0, 0.78, 0.48, 0.96)
		return
	if txt == "/":
		_current_matches = KNOWN_COMMANDS.duplicate()
		hint_label.text = "Vorschlag: /list · /spielmodus <survival|kreativ|spectator> · /fliegen · /zeit · /biom · [Tab]"
		hint_label.modulate = Color(0.68, 0.92, 1.0, 0.96)
		return
	var first_tok := txt.split(" ", false)[0].to_lower()
	for c in KNOWN_COMMANDS:
		if c.begins_with(first_tok):
			_current_matches.append(c)
	if _current_matches.is_empty():
		hint_label.text = "Kein passender Befehl zu '%s' — tippe /list + Enter" % first_tok
		hint_label.modulate = Color(1.0, 0.68, 0.56, 0.95)
	else:
		var shown: Array[String] = []
		for i in mini(6, _current_matches.size()):
			shown.append(_current_matches[i])
		var tail := (" (+%d)" % (_current_matches.size() - 6)) if _current_matches.size() > 6 else ""
		hint_label.text = "Treffer [Tab]: %s%s" % [" · ".join(shown), tail]
		hint_label.modulate = Color(0.62, 0.94, 0.78, 0.96)


func _on_submitted(raw: String) -> void:
	var txt := raw.strip_edges()
	if input_edit != null:
		input_edit.text = ""
	_on_text_changed("")
	if txt.is_empty():
		return
	if _history.is_empty() or _history[_history.size() - 1] != txt:
		_history.append(txt)
		if _history.size() > 40:
			_history.pop_front()
	_history_idx = _history.size()
	append_log("[color=#7CD6FF]> %s[/color]" % txt)
	command_submitted.emit(txt)


func _on_input_gui(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_F1:
			accept_event()
			close_requested.emit()
		elif event.keycode == KEY_TAB and input_edit != null:
			accept_event()
			var txt := input_edit.text.strip_edges()
			if txt == "/":
				input_edit.text = "/list"
				input_edit.caret_column = input_edit.text.length()
				_on_text_changed(input_edit.text)
			elif not _current_matches.is_empty():
				input_edit.text = _current_matches[0] + " "
				input_edit.caret_column = input_edit.text.length()
				_on_text_changed(input_edit.text)
		elif event.keycode == KEY_UP and input_edit != null and not _history.is_empty():
			accept_event()
			_history_idx = maxi(0, _history_idx - 1) if _history_idx >= 0 else _history.size() - 1
			input_edit.text = _history[_history_idx]
			input_edit.caret_column = input_edit.text.length()
			_on_text_changed(input_edit.text)
		elif event.keycode == KEY_DOWN and input_edit != null and not _history.is_empty():
			accept_event()
			if _history_idx >= 0 and _history_idx < _history.size() - 1:
				_history_idx += 1
				input_edit.text = _history[_history_idx]
			else:
				_history_idx = _history.size()
				input_edit.text = ""
			input_edit.caret_column = input_edit.text.length()
			_on_text_changed(input_edit.text)
