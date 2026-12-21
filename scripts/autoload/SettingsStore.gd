extends Node

## Persistente Spiel-Einstellungen unter user://settings.json.
## storage_path kann in automatisierten Tests auf eine isolierte Datei umgebogen werden.

signal settings_changed

const DEFAULT_PATH := "user://settings.json"
const SCHEMA_VERSION := 1

var storage_path: String = DEFAULT_PATH

var events_without_warning: bool = true
var weather_enabled: bool = true
var performance_preset: String = "Hoch"
var render_distance_chunks: int = 12
var master_volume: float = 0.8
var fullscreen: bool = false


func _ready() -> void:
	load_settings()
	_apply_audio()
	_apply_fullscreen()


func load_settings() -> void:
	if not FileAccess.file_exists(storage_path):
		save_settings()
		return
	var file := FileAccess.open(storage_path, FileAccess.READ)
	if file == null:
		return
	var raw := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	events_without_warning = bool(parsed.get("events_without_warning", true))
	weather_enabled = bool(parsed.get("weather_enabled", true))
	var preset := str(parsed.get("performance_preset", "Hoch"))
	if preset in GameConfig.PERFORMANCE_PRESETS:
		performance_preset = preset
	else:
		performance_preset = "Hoch"
	render_distance_chunks = int(GameConfig.PERFORMANCE_CHUNK_RADIUS.get(performance_preset, 12))
	master_volume = clampf(float(parsed.get("master_volume", 0.8)), 0.0, 1.0)
	fullscreen = bool(parsed.get("fullscreen", false))
	settings_changed.emit()


func save_settings() -> bool:
	var payload := {
		"schema_version": SCHEMA_VERSION,
		"events_without_warning": events_without_warning,
		"weather_enabled": weather_enabled,
		"performance_preset": performance_preset,
		"render_distance_chunks": render_distance_chunks,
		"master_volume": master_volume,
		"fullscreen": fullscreen
	}
	var file := FileAccess.open(storage_path, FileAccess.WRITE)
	if file == null:
		push_error("SettingsStore: Konnte Einstellungen nicht schreiben: " + storage_path)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func set_weather_enabled(enabled: bool) -> void:
	weather_enabled = enabled
	save_settings()
	settings_changed.emit()


func set_events_without_warning(enabled: bool) -> void:
	events_without_warning = enabled
	save_settings()
	settings_changed.emit()


func set_performance_preset(preset: String) -> void:
	if not (preset in GameConfig.PERFORMANCE_PRESETS):
		return
	performance_preset = preset
	render_distance_chunks = int(GameConfig.PERFORMANCE_CHUNK_RADIUS.get(preset, 12))
	save_settings()
	settings_changed.emit()


func set_master_volume(volume: float) -> void:
	master_volume = clampf(volume, 0.0, 1.0)
	_apply_audio()
	save_settings()
	settings_changed.emit()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	_apply_fullscreen()
	save_settings()
	settings_changed.emit()


func reset_defaults() -> void:
	events_without_warning = true
	performance_preset = "Hoch"
	render_distance_chunks = int(GameConfig.PERFORMANCE_CHUNK_RADIUS["Hoch"])
	master_volume = 0.8
	fullscreen = false
	_apply_audio()
	_apply_fullscreen()
	save_settings()
	settings_changed.emit()


func _apply_audio() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx < 0:
		return
	if master_volume <= 0.001:
		AudioServer.set_bus_mute(bus_idx, true)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(master_volume))


func _apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)
