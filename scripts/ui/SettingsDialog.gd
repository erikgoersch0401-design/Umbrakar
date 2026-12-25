extends Control

## Einstellungen-Overlay: Events/Bossfights ohne Ankuendigung, Performance-Stufe, Audio, Vollbild.

@onready var events_toggle: CheckButton = %EventsToggle
@onready var weather_toggle: CheckButton = %WeatherToggle
@onready var performance_option: OptionButton = %PerformanceOption
@onready var volume_slider: HSlider = %VolumeSlider
@onready var volume_value_label: Label = %VolumeValueLabel
@onready var fullscreen_toggle: CheckButton = %FullscreenToggle
@onready var reset_button: Button = %ResetButton
@onready var close_button: Button = %CloseButton

var _updating_ui: bool = false


func _ready() -> void:
	visible = false
	performance_option.clear()
	for preset in GameConfig.PERFORMANCE_PRESETS:
		var radius := int(GameConfig.PERFORMANCE_CHUNK_RADIUS.get(preset, 20))
		performance_option.add_item("%s (%d Chunks / %d m)" % [preset, radius, radius * 16])
	events_toggle.toggled.connect(_on_events_toggled)
	weather_toggle.toggled.connect(_on_weather_toggled)
	performance_option.item_selected.connect(_on_performance_selected)
	volume_slider.value_changed.connect(_on_volume_changed)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	reset_button.pressed.connect(_on_reset_pressed)
	close_button.pressed.connect(close_dialog)


func open_dialog() -> void:
	_sync_from_store()
	visible = true


func close_dialog() -> void:
	visible = false


func _sync_from_store() -> void:
	_updating_ui = true
	events_toggle.button_pressed = SettingsStore.events_without_warning
	weather_toggle.button_pressed = SettingsStore.weather_enabled
	var idx := GameConfig.PERFORMANCE_PRESETS.find(SettingsStore.performance_preset)
	performance_option.selected = maxi(0, idx)
	volume_slider.value = round(SettingsStore.master_volume * 100.0)
	volume_value_label.text = "%d %%" % int(round(SettingsStore.master_volume * 100.0))
	fullscreen_toggle.button_pressed = SettingsStore.fullscreen
	_updating_ui = false


func _on_events_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_events_without_warning(pressed)


func _on_weather_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_weather_enabled(pressed)


func _on_performance_selected(index: int) -> void:
	if _updating_ui:
		return
	if index >= 0 and index < GameConfig.PERFORMANCE_PRESETS.size():
		SettingsStore.set_performance_preset(GameConfig.PERFORMANCE_PRESETS[index])


func _on_volume_changed(value: float) -> void:
	volume_value_label.text = "%d %%" % int(round(value))
	if _updating_ui:
		return
	SettingsStore.set_master_volume(value / 100.0)


func _on_fullscreen_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_fullscreen(pressed)


func _on_reset_pressed() -> void:
	SettingsStore.reset_defaults()
	_sync_from_store()
