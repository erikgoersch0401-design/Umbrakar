extends Control

## Blaues Pause-Menu in der 3D-Welt (gemaess genehmigtem Phase-2-Nacht-Pause-Mockup).

signal resume_requested
signal rescue_requested
signal save_requested
signal settings_requested
signal save_and_quit_requested

@onready var info_label: Label = %DeltaInfoLabel
@onready var feedback_label: Label = %SaveFeedbackLabel
@onready var resume_button: Button = %ResumeButton
@onready var rescue_button: Button = %RescueButton
@onready var save_button: Button = %SaveButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_to_menu_button: Button = %SaveAndMenuButton


func _ready() -> void:
	visible = false
	resume_button.pressed.connect(func(): resume_requested.emit())
	if rescue_button != null:
		rescue_button.pressed.connect(func(): rescue_requested.emit())
	save_button.pressed.connect(func(): save_requested.emit())
	settings_button.pressed.connect(func(): settings_requested.emit())
	quit_to_menu_button.pressed.connect(func(): save_and_quit_requested.emit())


func open_menu(world_seed: String, delta_blocks: int, mod_chunks: int) -> void:
	info_label.text = "Seed: %s  ·  Terrain: aus Seed reproduziert\nDelta-Speicherung: %d geänderte Blöcke in %d Chunks" % [
		world_seed, delta_blocks, mod_chunks
	]
	feedback_label.text = ""
	feedback_label.visible = false
	visible = true


func show_saved_feedback(delta_blocks: int, mod_chunks: int) -> void:
	feedback_label.text = "Gespeichert (%d Blöcke in %d Chunks)." % [delta_blocks, mod_chunks]
	feedback_label.visible = true


func close_menu() -> void:
	visible = false
