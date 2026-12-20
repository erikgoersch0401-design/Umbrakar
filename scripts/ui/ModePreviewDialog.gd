extends Control

## Wiederverwendbares Hinweis- und Bestaetigungs-Modal im blauen Umbrakar-Stil.

signal confirmed

@onready var title_label: Label = %DialogTitle
@onready var badge_label: Label = %StatusBadge
@onready var body_label: Label = %BodyLabel
@onready var cancel_button: Button = %CancelButton
@onready var ok_button: Button = %OkButton

var _has_cancel: bool = false


func _ready() -> void:
	visible = false
	cancel_button.pressed.connect(close_dialog)
	ok_button.pressed.connect(_on_ok_pressed)


func open_info(title: String, badge: String, body: String, ok_text: String = "Verstanden") -> void:
	_has_cancel = false
	title_label.text = title
	badge_label.text = badge
	badge_label.visible = not badge.is_empty()
	body_label.text = body
	cancel_button.visible = false
	ok_button.text = ok_text
	visible = true


func open_confirm(title: String, badge: String, body: String, confirm_text: String = "Löschen", cancel_text: String = "Abbrechen") -> void:
	_has_cancel = true
	title_label.text = title
	badge_label.text = badge
	badge_label.visible = not badge.is_empty()
	body_label.text = body
	cancel_button.text = cancel_text
	cancel_button.visible = true
	ok_button.text = confirm_text
	visible = true


func close_dialog() -> void:
	visible = false


func _on_ok_pressed() -> void:
	visible = false
	if _has_cancel:
		confirmed.emit()
