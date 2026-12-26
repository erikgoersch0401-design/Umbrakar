extends Node

## Persistente Spiel-Einstellungen unter user://settings.json (Schema v2).
## Umfasst Anzeige & Grafik (inkl. Fensterrahmen/Monitor/V-Sync/FOV/Schatten/MSAA/SSAO),
## Steuerung & Dual-Monitor-Fokus (inkl. Key-Rebinding), 5 Audio-Kanaele & Spielwelt/HUD.
## storage_path kann in automatisierten Tests auf eine isolierte Datei umgebogen werden.

signal settings_changed

const DEFAULT_PATH := "user://settings.json"
const SCHEMA_VERSION := 2

const WINDOW_MODES := ["windowed", "maximized", "borderless", "fullscreen"]
const WINDOW_MODE_LABELS := {
	"windowed": "Fenster (mit Rahmen)",
	"maximized": "Maximiertes Fenster (mit Rahmen)",
	"borderless": "Rahmenloses Vollbild",
	"fullscreen": "Exklusives Vollbild",
}

const WINDOW_RESOLUTIONS := ["1280x720", "1600x900", "1920x1080", "2560x1440", "3840x2160"]
const VSYNC_MODES := ["enabled", "disabled", "adaptive"]
const VSYNC_LABELS := {
	"enabled": "An (Standard)",
	"disabled": "Aus (Geringste Latenz)",
	"adaptive": "Adaptiv",
}
const FPS_LIMIT_OPTIONS := [0, 60, 90, 120, 144, 240]
const SHADOW_QUALITIES := ["Niedrig", "Mittel", "Hoch", "Ultra"]
const MSAA_OPTIONS := [0, 2, 4]

const DEFAULT_KEYBINDINGS := {
	"move_forward": KEY_W,
	"move_back": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"jump": KEY_SPACE,
	"sprint": KEY_SHIFT,
	"swap_hands": KEY_F,
	"inventory": KEY_I,
	"camera_toggle": KEY_V,
	"interact": KEY_E,
	"fly_toggle": KEY_F2,
	"console_toggle": KEY_F1,
}

const KEYBINDING_ORDER := [
	"move_forward", "move_back", "move_left", "move_right",
	"jump", "sprint", "swap_hands", "inventory",
	"camera_toggle", "interact", "fly_toggle", "console_toggle",
]

const KEYBINDING_LABELS := {
	"move_forward": "Vorwärts",
	"move_back": "Rückwärts",
	"move_left": "Links",
	"move_right": "Rechts",
	"jump": "Springen / Auftauchen",
	"sprint": "Sprinten",
	"swap_hands": "Hände tauschen",
	"inventory": "Inventar & Handwerk",
	"camera_toggle": "Kamera (1st / 3rd)",
	"interact": "Interagieren / Boot",
	"fly_toggle": "Flugmodus",
	"console_toggle": "Befehls-Chat",
}

const AUDIO_SUB_BUSES := ["Music", "Ambient", "SFX", "UI"]

var storage_path: String = DEFAULT_PATH

# --- Anzeige & Grafik ---
var window_mode: String = "windowed"
var fullscreen: bool = false
var window_resolution: String = "1280x720"
var monitor_index: int = -1
var vsync_mode: String = "enabled"
var max_fps: int = 0
var performance_preset: String = "Hoch"
var render_distance_chunks: int = 20
var fov: float = 72.0
var shadow_quality: String = "Hoch"
var msaa_level: int = 2
var brightness: float = 1.0
var ssao_enabled: bool = true

# --- Steuerung & Dual-Monitor-Fokus ---
var mouse_sensitivity: float = 1.0
var invert_y: bool = false
var default_third_person: bool = true
var sprint_toggle: bool = false
var auto_focus_on_click: bool = true
var pause_on_focus_loss: bool = false
var keybindings: Dictionary = {}

# --- Audio ---
var master_volume: float = 0.8
var music_volume: float = 0.7
var ambient_volume: float = 0.8
var sfx_volume: float = 0.85
var ui_volume: float = 0.8
var mute_on_focus_loss: bool = false
var _bg_muted: bool = false

# --- Spielwelt & Oberflaeche ---
var events_without_warning: bool = true
var weather_enabled: bool = true
var show_crosshair: bool = true
var show_compass: bool = true
var show_controls_hint: bool = true
var show_fps_counter: bool = false


func _ready() -> void:
	keybindings = DEFAULT_KEYBINDINGS.duplicate()
	_ensure_audio_buses()
	load_settings()
	_apply_audio()
	_apply_display_settings()
	apply_keybindings_to_input_map()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_F11 or ke.physical_keycode == KEY_F11:
			if window_mode == "windowed" or window_mode == "maximized":
				set_window_mode("borderless")
			else:
				set_window_mode("maximized")
			get_viewport().set_input_as_handled()


static func parse_resolution(res_str: String) -> Vector2i:
	var parts := res_str.to_lower().split("x")
	if parts.size() == 2:
		var w := clampi(int(parts[0]), 800, 7680)
		var h := clampi(int(parts[1]), 600, 4320)
		return Vector2i(w, h)
	return Vector2i(1280, 720)


static func key_to_label(kc: int) -> String:
	match kc:
		KEY_SPACE:
			return "Leertaste"
		KEY_SHIFT:
			return "Umschalt"
		KEY_CTRL:
			return "Strg"
		KEY_ALT:
			return "Alt"
		KEY_TAB:
			return "Tab"
		KEY_ESCAPE:
			return "Esc"
		KEY_ENTER, KEY_KP_ENTER:
			return "Enter"
		KEY_UP:
			return "Pfeil Hoch"
		KEY_DOWN:
			return "Pfeil Runter"
		KEY_LEFT:
			return "Pfeil Links"
		KEY_RIGHT:
			return "Pfeil Rechts"
		KEY_NONE:
			return "-"
		_:
			var s := OS.get_keycode_string(kc as Key)
			return s if not s.is_empty() else str(kc)


func load_settings() -> void:
	if keybindings.is_empty():
		keybindings = DEFAULT_KEYBINDINGS.duplicate()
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

	var d: Dictionary = parsed
	var schema_ver := int(d.get("schema_version", 1))

	# Anzeige & Grafik (mit Migration von Schema v1 fullscreen:true -> maximized mit Fensterrahmen)
	if d.has("window_mode"):
		var wm := str(d.get("window_mode", "windowed"))
		window_mode = wm if wm in WINDOW_MODES else "windowed"
		fullscreen = (window_mode == "borderless" or window_mode == "fullscreen")
	else:
		if bool(d.get("fullscreen", false)):
			window_mode = "maximized"
		else:
			window_mode = "windowed"
		fullscreen = false

	var wr := str(d.get("window_resolution", "1280x720"))
	window_resolution = wr if wr in WINDOW_RESOLUTIONS else "1280x720"
	monitor_index = clampi(int(d.get("monitor_index", -1)), -1, 15)
	var vs := str(d.get("vsync_mode", "enabled"))
	vsync_mode = vs if vs in VSYNC_MODES else "enabled"
	max_fps = clampi(int(d.get("max_fps", 0)), 0, 500)

	var preset := str(d.get("performance_preset", "Hoch"))
	performance_preset = preset if preset in GameConfig.PERFORMANCE_PRESETS else "Hoch"
	var default_rad := int(GameConfig.PERFORMANCE_CHUNK_RADIUS.get(performance_preset, 20))
	if schema_ver >= 2 and d.has("render_distance_chunks"):
		render_distance_chunks = clampi(int(d.get("render_distance_chunks", default_rad)), 8, 36)
	else:
		render_distance_chunks = default_rad
	fov = clampf(float(d.get("fov", 72.0)), 60.0, 105.0)
	var sq := str(d.get("shadow_quality", performance_preset))
	shadow_quality = sq if sq in SHADOW_QUALITIES else "Hoch"
	var ms := int(d.get("msaa_level", 0 if performance_preset == "Mittel" else 2))
	msaa_level = ms if ms in MSAA_OPTIONS else 2
	brightness = clampf(float(d.get("brightness", 1.0)), 0.75, 1.35)
	ssao_enabled = bool(d.get("ssao_enabled", true))

	# Steuerung & Dual-Monitor-Fokus
	mouse_sensitivity = clampf(float(d.get("mouse_sensitivity", 1.0)), 0.20, 2.50)
	invert_y = bool(d.get("invert_y", false))
	default_third_person = bool(d.get("default_third_person", true))
	sprint_toggle = bool(d.get("sprint_toggle", false))
	auto_focus_on_click = bool(d.get("auto_focus_on_click", true))
	pause_on_focus_loss = bool(d.get("pause_on_focus_loss", false))

	var merged_kb := DEFAULT_KEYBINDINGS.duplicate()
	var saved_kb = d.get("keybindings", {})
	if typeof(saved_kb) == TYPE_DICTIONARY:
		for act in DEFAULT_KEYBINDINGS.keys():
			if (saved_kb as Dictionary).has(act):
				var val := int((saved_kb as Dictionary)[act])
				if val > 0 and val != KEY_F11 and val != KEY_ESCAPE:
					merged_kb[act] = val
	keybindings = merged_kb

	# Audio
	master_volume = clampf(float(d.get("master_volume", 0.8)), 0.0, 1.0)
	music_volume = clampf(float(d.get("music_volume", 0.7)), 0.0, 1.0)
	ambient_volume = clampf(float(d.get("ambient_volume", 0.8)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", 0.85)), 0.0, 1.0)
	ui_volume = clampf(float(d.get("ui_volume", 0.8)), 0.0, 1.0)
	mute_on_focus_loss = bool(d.get("mute_on_focus_loss", false))

	# Spielwelt & HUD
	events_without_warning = bool(d.get("events_without_warning", true))
	weather_enabled = bool(d.get("weather_enabled", true))
	show_crosshair = bool(d.get("show_crosshair", true))
	show_compass = bool(d.get("show_compass", true))
	show_controls_hint = bool(d.get("show_controls_hint", true))
	show_fps_counter = bool(d.get("show_fps_counter", false))

	_ensure_audio_buses()
	_apply_audio()
	_apply_display_settings()
	apply_keybindings_to_input_map()
	if schema_ver < SCHEMA_VERSION:
		save_settings()
	settings_changed.emit()


func save_settings() -> bool:
	var payload := {
		"schema_version": SCHEMA_VERSION,
		"window_mode": window_mode,
		"fullscreen": fullscreen,
		"window_resolution": window_resolution,
		"monitor_index": monitor_index,
		"vsync_mode": vsync_mode,
		"max_fps": max_fps,
		"performance_preset": performance_preset,
		"render_distance_chunks": render_distance_chunks,
		"fov": fov,
		"shadow_quality": shadow_quality,
		"msaa_level": msaa_level,
		"brightness": brightness,
		"ssao_enabled": ssao_enabled,
		"mouse_sensitivity": mouse_sensitivity,
		"invert_y": invert_y,
		"default_third_person": default_third_person,
		"sprint_toggle": sprint_toggle,
		"auto_focus_on_click": auto_focus_on_click,
		"pause_on_focus_loss": pause_on_focus_loss,
		"keybindings": keybindings,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"ambient_volume": ambient_volume,
		"sfx_volume": sfx_volume,
		"ui_volume": ui_volume,
		"mute_on_focus_loss": mute_on_focus_loss,
		"events_without_warning": events_without_warning,
		"weather_enabled": weather_enabled,
		"show_crosshair": show_crosshair,
		"show_compass": show_compass,
		"show_controls_hint": show_controls_hint,
		"show_fps_counter": show_fps_counter,
	}
	var file := FileAccess.open(storage_path, FileAccess.WRITE)
	if file == null:
		push_error("SettingsStore: Konnte Einstellungen nicht schreiben: " + storage_path)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


# --- Setter: Anzeige & Grafik ---
func set_window_mode(mode: String) -> void:
	if not (mode in WINDOW_MODES):
		return
	window_mode = mode
	fullscreen = (window_mode == "borderless" or window_mode == "fullscreen")
	_apply_display_settings()
	save_settings()
	settings_changed.emit()


func set_fullscreen(enabled: bool) -> void:
	set_window_mode("borderless" if enabled else "windowed")


func set_window_resolution(res: String) -> void:
	if not (res in WINDOW_RESOLUTIONS):
		return
	window_resolution = res
	_apply_display_settings()
	save_settings()
	settings_changed.emit()


func set_monitor_index(idx: int) -> void:
	monitor_index = clampi(idx, -1, 15)
	_apply_display_settings()
	save_settings()
	settings_changed.emit()


func set_vsync_mode(mode: String) -> void:
	if not (mode in VSYNC_MODES):
		return
	vsync_mode = mode
	_apply_display_settings()
	save_settings()
	settings_changed.emit()


func set_max_fps(limit: int) -> void:
	max_fps = clampi(limit, 0, 500)
	_apply_display_settings()
	save_settings()
	settings_changed.emit()


func set_performance_preset(preset: String) -> void:
	if not (preset in GameConfig.PERFORMANCE_PRESETS):
		return
	performance_preset = preset
	render_distance_chunks = int(GameConfig.PERFORMANCE_CHUNK_RADIUS.get(preset, 20))
	shadow_quality = preset
	msaa_level = 0 if preset == "Mittel" else 2
	ssao_enabled = true
	save_settings()
	settings_changed.emit()


func set_render_distance_chunks(chunks: int) -> void:
	render_distance_chunks = clampi(chunks, 8, 36)
	save_settings()
	settings_changed.emit()


func set_fov(val: float) -> void:
	fov = clampf(val, 60.0, 105.0)
	save_settings()
	settings_changed.emit()


func set_shadow_quality(q: String) -> void:
	if not (q in SHADOW_QUALITIES):
		return
	shadow_quality = q
	save_settings()
	settings_changed.emit()


func set_msaa_level(level: int) -> void:
	if not (level in MSAA_OPTIONS):
		return
	msaa_level = level
	save_settings()
	settings_changed.emit()


func set_brightness(val: float) -> void:
	brightness = clampf(val, 0.75, 1.35)
	save_settings()
	settings_changed.emit()


func set_ssao_enabled(enabled: bool) -> void:
	ssao_enabled = enabled
	save_settings()
	settings_changed.emit()


# --- Setter: Steuerung & Fokus ---
func set_mouse_sensitivity(mult: float) -> void:
	mouse_sensitivity = clampf(mult, 0.20, 2.50)
	save_settings()
	settings_changed.emit()


func set_invert_y(enabled: bool) -> void:
	invert_y = enabled
	save_settings()
	settings_changed.emit()


func set_default_third_person(enabled: bool) -> void:
	default_third_person = enabled
	save_settings()
	settings_changed.emit()


func set_sprint_toggle(enabled: bool) -> void:
	sprint_toggle = enabled
	save_settings()
	settings_changed.emit()


func set_auto_focus_on_click(enabled: bool) -> void:
	auto_focus_on_click = enabled
	save_settings()
	settings_changed.emit()


func set_pause_on_focus_loss(enabled: bool) -> void:
	pause_on_focus_loss = enabled
	save_settings()
	settings_changed.emit()


func get_keybinding(action: String) -> Key:
	if keybindings.has(action):
		return int(keybindings[action]) as Key
	return int(DEFAULT_KEYBINDINGS.get(action, KEY_NONE)) as Key


func set_keybinding(action: String, kc: int) -> void:
	if not DEFAULT_KEYBINDINGS.has(action) or kc <= 0 or kc == KEY_F11 or kc == KEY_ESCAPE:
		return
	keybindings[action] = kc
	apply_keybindings_to_input_map()
	save_settings()
	settings_changed.emit()


func reset_keybindings() -> void:
	keybindings = DEFAULT_KEYBINDINGS.duplicate()
	apply_keybindings_to_input_map()
	save_settings()
	settings_changed.emit()


# --- Setter: Audio ---
func set_master_volume(volume: float) -> void:
	master_volume = clampf(volume, 0.0, 1.0)
	_apply_audio()
	save_settings()
	settings_changed.emit()


func set_music_volume(volume: float) -> void:
	music_volume = clampf(volume, 0.0, 1.0)
	_apply_audio()
	save_settings()
	settings_changed.emit()


func set_ambient_volume(volume: float) -> void:
	ambient_volume = clampf(volume, 0.0, 1.0)
	_apply_audio()
	save_settings()
	settings_changed.emit()


func set_sfx_volume(volume: float) -> void:
	sfx_volume = clampf(volume, 0.0, 1.0)
	_apply_audio()
	save_settings()
	settings_changed.emit()


func set_ui_volume(volume: float) -> void:
	ui_volume = clampf(volume, 0.0, 1.0)
	_apply_audio()
	save_settings()
	settings_changed.emit()


func set_mute_on_focus_loss(enabled: bool) -> void:
	mute_on_focus_loss = enabled
	if not enabled and _bg_muted:
		_bg_muted = false
		_apply_audio()
	save_settings()
	settings_changed.emit()


func set_background_muted(muted: bool) -> void:
	if _bg_muted == muted:
		return
	_bg_muted = muted
	_apply_audio()


# --- Setter: Spielwelt & HUD ---
func set_weather_enabled(enabled: bool) -> void:
	weather_enabled = enabled
	save_settings()
	settings_changed.emit()


func set_events_without_warning(enabled: bool) -> void:
	events_without_warning = enabled
	save_settings()
	settings_changed.emit()


func set_show_crosshair(enabled: bool) -> void:
	show_crosshair = enabled
	save_settings()
	settings_changed.emit()


func set_show_compass(enabled: bool) -> void:
	show_compass = enabled
	save_settings()
	settings_changed.emit()


func set_show_controls_hint(enabled: bool) -> void:
	show_controls_hint = enabled
	save_settings()
	settings_changed.emit()


func set_show_fps_counter(enabled: bool) -> void:
	show_fps_counter = enabled
	save_settings()
	settings_changed.emit()


func reset_defaults() -> void:
	window_mode = "windowed"
	fullscreen = false
	window_resolution = "1280x720"
	monitor_index = -1
	vsync_mode = "enabled"
	max_fps = 0
	performance_preset = "Hoch"
	render_distance_chunks = int(GameConfig.PERFORMANCE_CHUNK_RADIUS["Hoch"])
	fov = 72.0
	shadow_quality = "Hoch"
	msaa_level = 2
	brightness = 1.0
	ssao_enabled = true

	mouse_sensitivity = 1.0
	invert_y = false
	default_third_person = true
	sprint_toggle = false
	auto_focus_on_click = true
	pause_on_focus_loss = false
	keybindings = DEFAULT_KEYBINDINGS.duplicate()

	master_volume = 0.8
	music_volume = 0.7
	ambient_volume = 0.8
	sfx_volume = 0.85
	ui_volume = 0.8
	mute_on_focus_loss = false
	_bg_muted = false

	events_without_warning = true
	weather_enabled = true
	show_crosshair = true
	show_compass = true
	show_controls_hint = true
	show_fps_counter = false

	_ensure_audio_buses()
	_apply_audio()
	_apply_display_settings()
	apply_keybindings_to_input_map()
	save_settings()
	settings_changed.emit()


func _ensure_audio_buses() -> void:
	for bname in AUDIO_SUB_BUSES:
		if AudioServer.get_bus_index(bname) < 0:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bname)
			AudioServer.set_bus_send(idx, "Master")


func _apply_bus_volume(bus_name: String, vol: float, force_mute: bool = false) -> void:
	var bus_idx := AudioServer.get_bus_index(bus_name)
	if bus_idx < 0:
		return
	if force_mute or vol <= 0.001:
		AudioServer.set_bus_mute(bus_idx, true)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(vol))


func _apply_audio() -> void:
	_ensure_audio_buses()
	_apply_bus_volume("Master", master_volume, _bg_muted)
	_apply_bus_volume("Music", music_volume)
	_apply_bus_volume("Ambient", ambient_volume)
	_apply_bus_volume("SFX", sfx_volume)
	_apply_bus_volume("UI", ui_volume)


func _apply_display_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var screen_cnt := DisplayServer.get_screen_count()
	if monitor_index >= 0 and monitor_index < screen_cnt:
		DisplayServer.window_set_current_screen(monitor_index)
	var scr := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(scr)

	var cur_mode := DisplayServer.window_get_mode()
	match window_mode:
		"maximized":
			if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		"borderless":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"fullscreen":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, false)
			var req_sz := parse_resolution(window_resolution)
			var sz := Vector2i(
				mini(req_sz.x, maxi(800, usable.size.x)),
				mini(req_sz.y, maxi(600, usable.size.y))
			)
			DisplayServer.window_set_size(sz)
			var pos := usable.position + (usable.size - sz) / 2
			DisplayServer.window_set_position(pos)

	match vsync_mode:
		"disabled":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		"adaptive":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ADAPTIVE)
		_:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)

	Engine.max_fps = clampi(max_fps, 0, 500)


func _add_key_pair_to_action(action: String, kc: Key) -> void:
	if kc == KEY_NONE:
		return
	var ev_phys := InputEventKey.new()
	ev_phys.physical_keycode = kc
	InputMap.action_add_event(action, ev_phys)
	var ev_log := InputEventKey.new()
	ev_log.keycode = kc
	InputMap.action_add_event(action, ev_log)


func apply_keybindings_to_input_map() -> void:
	var arrow_extras := {
		"move_forward": KEY_UP,
		"move_back": KEY_DOWN,
		"move_left": KEY_LEFT,
		"move_right": KEY_RIGHT,
	}
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var primary_kc := get_keybinding(action)
		_add_key_pair_to_action(action, primary_kc)
		if arrow_extras.has(action):
			var arrow_kc: Key = arrow_extras[action]
			if arrow_kc != primary_kc:
				_add_key_pair_to_action(action, arrow_kc)
	if not InputMap.has_action("pause_menu"):
		InputMap.add_action("pause_menu")
	InputMap.action_erase_events("pause_menu")
	_add_key_pair_to_action("pause_menu", KEY_ESCAPE)
