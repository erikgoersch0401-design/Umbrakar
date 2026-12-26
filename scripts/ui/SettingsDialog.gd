extends Control

## Umfangreiches 4-Tab-Einstellungsmenue im dunklen Petrol-/Gold-Stil (v0.46.0):
## 0 = Anzeige & Grafik (Fensterrahmen, Monitor, Aufloesung, V-Sync, FPS, Grafikqualitaet)
## 1 = Steuerung (Maus, Kamera, Dual-Monitor-Fokus, Tastenbelegung mit Live-Rebind)
## 2 = Audio (5 Bus-Kanaele + Hintergrund-Stummschaltung)
## 3 = Spielwelt & HUD (Weltregeln & sichtbare Oberflaechen-Elemente)

const TAB_TITLES := [
	"ANZEIGE & GRAFIK",
	"STEUERUNG",
	"AUDIO",
	"SPIELWELT & HUD",
]

const COL_BG_CARD := Color(0.063, 0.098, 0.133, 0.96)
const COL_BORDER_DIM := Color(0.27, 0.35, 0.43, 0.92)
const COL_BORDER_GOLD := Color(0.79, 0.62, 0.33, 0.94)
const COL_BG_TAB_OFF := Color(0.075, 0.114, 0.153, 0.94)
const COL_BG_TAB_ON := Color(0.082, 0.255, 0.310, 0.98)
const COL_BG_BTN := Color(0.094, 0.137, 0.180, 0.96)
const COL_BG_BTN_PRI := Color(0.082, 0.255, 0.310, 0.98)
const COL_TEXT_MAIN := Color(0.93, 0.96, 0.99, 1.0)
const COL_TEXT_SUB := Color(0.70, 0.78, 0.85, 1.0)
const COL_TEXT_GOLD := Color(0.92, 0.78, 0.50, 1.0)
const COL_TEXT_WARN := Color(0.96, 0.66, 0.36, 1.0)

@onready var _root_vbox: VBoxContainer = $Center/Panel/RootVBox

var _updating_ui: bool = false
var _active_tab: int = 0
var _rebinding_action: String = ""
var _ui_built: bool = false

var _tab_buttons: Array[Button] = []
var _tab_scrolls: Array[ScrollContainer] = []

# Anzeige & Grafik
var window_mode_option: OptionButton = null
var _resolution_option: OptionButton = null
var _monitor_option: OptionButton = null
var _vsync_option: OptionButton = null
var _fps_limit_option: OptionButton = null
var performance_option: OptionButton = null
var _render_dist_slider: HSlider = null
var _render_dist_value: Label = null
var _fov_slider: HSlider = null
var _fov_value: Label = null
var _shadow_option: OptionButton = null
var _msaa_option: OptionButton = null
var _brightness_slider: HSlider = null
var _brightness_value: Label = null
var _ssao_toggle: CheckButton = null

# Steuerung & Fokus
var _mouse_sens_slider: HSlider = null
var _mouse_sens_value: Label = null
var _invert_y_toggle: CheckButton = null
var _third_person_toggle: CheckButton = null
var _sprint_toggle_btn: CheckButton = null
var _auto_focus_toggle: CheckButton = null
var _pause_on_blur_toggle: CheckButton = null
var _rebind_status_label: Label = null
var _keybind_buttons: Dictionary = {}

# Audio
var volume_slider: HSlider = null
var volume_value_label: Label = null
var _music_slider: HSlider = null
var _music_value: Label = null
var _ambient_slider: HSlider = null
var _ambient_value: Label = null
var _sfx_slider: HSlider = null
var _sfx_value: Label = null
var _ui_vol_slider: HSlider = null
var _ui_vol_value: Label = null
var _mute_bg_toggle: CheckButton = null

# Spielwelt & HUD
var events_toggle: CheckButton = null
var weather_toggle: CheckButton = null
var _crosshair_toggle: CheckButton = null
var _compass_toggle: CheckButton = null
var _controls_hint_toggle: CheckButton = null
var _fps_counter_toggle: CheckButton = null

# Footer
var reset_button: Button = null
var close_button: Button = null


func _ready() -> void:
	visible = false
	_build_ui()
	_populate_monitors()
	_sync_from_store()
	select_tab(0)


func open_dialog() -> void:
	_rebinding_action = ""
	_populate_monitors()
	_sync_from_store()
	_update_rebind_status("")
	visible = true


func close_dialog() -> void:
	_rebinding_action = ""
	_update_rebind_status("")
	visible = false


func select_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, maxi(0, _tab_scrolls.size() - 1))
	_rebinding_action = ""
	_update_rebind_status("")
	_refresh_keybind_labels()
	for i in _tab_scrolls.size():
		_tab_scrolls[i].visible = (i == _active_tab)
	for i in _tab_buttons.size():
		var active := (i == _active_tab)
		_tab_buttons[i].add_theme_stylebox_override(
			"normal",
			_make_box(COL_BG_TAB_ON if active else COL_BG_TAB_OFF, COL_BORDER_GOLD if active else COL_BORDER_DIM, 1, 3, 14, 9)
		)
		_tab_buttons[i].add_theme_stylebox_override(
			"hover",
			_make_box(COL_BG_TAB_ON, COL_BORDER_GOLD, 1, 3, 14, 9)
		)
		_tab_buttons[i].add_theme_stylebox_override(
			"pressed",
			_make_box(COL_BG_TAB_ON, COL_BORDER_GOLD, 1, 3, 14, 9)
		)
		_tab_buttons[i].add_theme_color_override("font_color", COL_TEXT_GOLD if active else COL_TEXT_SUB)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		var kc: Key = ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
		if not _rebinding_action.is_empty():
			if kc == KEY_ESCAPE or ke.keycode == KEY_ESCAPE:
				_rebinding_action = ""
				_update_rebind_status("Tastenänderung abgebrochen.")
				_refresh_keybind_labels()
				get_viewport().set_input_as_handled()
				return
			if kc == KEY_F11 or ke.keycode == KEY_F11:
				_update_rebind_status("F11 ist für Fensterrahmen / Vollbild reserviert.")
				get_viewport().set_input_as_handled()
				return
			if kc != KEY_NONE:
				var act := _rebinding_action
				_rebinding_action = ""
				SettingsStore.set_keybinding(act, int(kc))
				_refresh_keybind_labels()
				var act_label := str(SettingsStore.KEYBINDING_LABELS.get(act, act))
				_update_rebind_status("„%s“ wurde auf [%s] gelegt." % [act_label, SettingsStore.key_to_label(int(kc))])
				get_viewport().set_input_as_handled()
				return
		elif ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE:
			close_dialog()
			get_viewport().set_input_as_handled()


func _make_box(bg: Color, border: Color, bw: int = 1, radius: int = 4, pad_x: float = 14.0, pad_y: float = 10.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.border_width_left = bw
	box.border_width_right = bw
	box.border_width_top = bw
	box.border_width_bottom = bw
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


func _make_card(title: String, subtitle: String = "") -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _make_box(COL_BG_CARD, COL_BORDER_DIM, 1, 4, 16, 12))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	card.add_child(vb)

	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_color_override("font_color", COL_TEXT_GOLD)
	vb.add_child(t)

	if not subtitle.is_empty():
		var sub := Label.new()
		sub.text = subtitle
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.add_theme_font_size_override("font_size", 12)
		sub.add_theme_color_override("font_color", COL_TEXT_SUB)
		vb.add_child(sub)

	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 4)
	vb.add_child(sep)

	return vb


func _make_option_row(parent: VBoxContainer, label_text: String, opt_name: String = "", min_w: float = 290.0) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	row.add_child(lbl)

	var opt := OptionButton.new()
	if not opt_name.is_empty():
		opt.name = opt_name
	opt.custom_minimum_size = Vector2(min_w, 34)
	opt.focus_mode = Control.FOCUS_NONE
	opt.add_theme_stylebox_override("normal", _make_box(COL_BG_BTN, COL_BORDER_DIM, 1, 3, 10, 6))
	opt.add_theme_stylebox_override("hover", _make_box(COL_BG_BTN_PRI, COL_BORDER_GOLD, 1, 3, 10, 6))
	opt.add_theme_stylebox_override("pressed", _make_box(COL_BG_BTN_PRI, COL_BORDER_GOLD, 1, 3, 10, 6))
	opt.add_theme_color_override("font_color", COL_TEXT_MAIN)
	row.add_child(opt)
	parent.add_child(row)
	return opt


func _make_slider_row(parent: VBoxContainer, label_text: String, min_v: float, max_v: float, step_v: float, slider_name: String = "", val_name: String = "") -> Dictionary:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 3)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	top.add_child(lbl)

	var val_lbl := Label.new()
	if not val_name.is_empty():
		val_lbl.name = val_name
	val_lbl.custom_minimum_size = Vector2(96, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 13)
	val_lbl.add_theme_color_override("font_color", COL_TEXT_GOLD)
	top.add_child(val_lbl)
	wrap.add_child(top)

	var sl := HSlider.new()
	if not slider_name.is_empty():
		sl.name = slider_name
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.focus_mode = Control.FOCUS_NONE
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_child(sl)

	parent.add_child(wrap)
	return {"slider": sl, "value_label": val_lbl}


func _make_toggle(parent: VBoxContainer, text_str: String, node_name: String = "", note_text: String = "") -> CheckButton:
	var btn := CheckButton.new()
	if not node_name.is_empty():
		btn.name = node_name
	btn.text = text_str
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", COL_TEXT_MAIN)
	parent.add_child(btn)
	if not note_text.is_empty():
		var note := Label.new()
		note.text = note_text
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", 12)
		note.add_theme_color_override("font_color", COL_TEXT_SUB)
		parent.add_child(note)
	return btn


func _make_tab_scroll(container: Control, tab_name: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = tab_name
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container.add_child(sc)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	sc.add_child(vb)

	_tab_scrolls.append(sc)
	return vb


func _build_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	for child in _root_vbox.get_children():
		child.queue_free()

	# Header
	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 3)
	var title := Label.new()
	title.text = "EINSTELLUNGEN"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COL_TEXT_MAIN)
	header.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "F11 wechselt jederzeit zwischen Fensterrahmen & Vollbild  ·  Alle Änderungen werden sofort lokal gespeichert (user://settings.json)"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", COL_TEXT_SUB)
	header.add_child(subtitle)
	_root_vbox.add_child(header)

	# Tab Bar
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 8)
	for i in TAB_TITLES.size():
		var tb := Button.new()
		tb.name = "TabButton_%d" % i
		tb.text = TAB_TITLES[i]
		tb.focus_mode = Control.FOCUS_NONE
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 38)
		tb.add_theme_font_size_override("font_size", 13)
		tb.pressed.connect(select_tab.bind(i))
		tab_bar.add_child(tb)
		_tab_buttons.append(tb)
	_root_vbox.add_child(tab_bar)

	# Content Stack
	var stack := MarginContainer.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(stack)

	_build_tab_display(stack)
	_build_tab_controls(stack)
	_build_tab_audio(stack)
	_build_tab_world_hud(stack)

	# Footer
	var sep := HSeparator.new()
	_root_vbox.add_child(sep)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)

	reset_button = Button.new()
	reset_button.name = "ResetButton"
	reset_button.text = "Alle Standardwerte"
	reset_button.focus_mode = Control.FOCUS_NONE
	reset_button.custom_minimum_size = Vector2(180, 40)
	reset_button.add_theme_color_override("font_color", COL_TEXT_MAIN)
	reset_button.add_theme_stylebox_override("normal", _make_box(COL_BG_BTN, COL_BORDER_DIM, 1, 3, 14, 8))
	reset_button.add_theme_stylebox_override("hover", _make_box(COL_BG_BTN_PRI, COL_BORDER_GOLD, 1, 3, 14, 8))
	reset_button.pressed.connect(_on_reset_pressed)
	footer.add_child(reset_button)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = "Schließen [ESC]"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.custom_minimum_size = Vector2(170, 40)
	close_button.add_theme_color_override("font_color", Color(0.97, 0.90, 0.77, 1.0))
	close_button.add_theme_stylebox_override("normal", _make_box(COL_BG_BTN_PRI, COL_BORDER_GOLD, 1, 3, 16, 8))
	close_button.add_theme_stylebox_override("hover", _make_box(Color(0.11, 0.31, 0.38, 1.0), COL_BORDER_GOLD, 1, 3, 16, 8))
	close_button.pressed.connect(close_dialog)
	footer.add_child(close_button)

	_root_vbox.add_child(footer)


func _build_tab_display(stack: Control) -> void:
	var page := _make_tab_scroll(stack, "TabDisplayGraphics")

	# Card 1: Fenster & Dual-Monitor
	var c_win := _make_card(
		"Fenster & Dual-Monitor",
		"Standardmäßig startet Umbrakar im Fenster mit Rahmen, damit Tastatur & Maus zwischen zwei Bildschirmen zuverlässig den Fokus übernehmen."
	)
	page.add_child(c_win.get_parent())

	window_mode_option = _make_option_row(c_win, "Anzeigemodus", "WindowModeOption", 320.0)
	for wm in SettingsStore.WINDOW_MODES:
		window_mode_option.add_item(str(SettingsStore.WINDOW_MODE_LABELS.get(wm, wm)))
	window_mode_option.item_selected.connect(_on_window_mode_selected)

	_resolution_option = _make_option_row(c_win, "Fensterauflösung", "ResolutionOption", 320.0)
	for res_s in SettingsStore.WINDOW_RESOLUTIONS:
		_resolution_option.add_item(res_s.replace("x", " × "))
	_resolution_option.item_selected.connect(_on_resolution_selected)

	_monitor_option = _make_option_row(c_win, "Monitor (Dual-Monitor-Auswahl)", "MonitorOption", 320.0)
	_monitor_option.item_selected.connect(_on_monitor_selected)

	_vsync_option = _make_option_row(c_win, "V-Sync", "VsyncOption", 320.0)
	for vs in SettingsStore.VSYNC_MODES:
		_vsync_option.add_item(str(SettingsStore.VSYNC_LABELS.get(vs, vs)))
	_vsync_option.item_selected.connect(_on_vsync_selected)

	_fps_limit_option = _make_option_row(c_win, "FPS-Limit", "FpsLimitOption", 320.0)
	for fps_val in SettingsStore.FPS_LIMIT_OPTIONS:
		_fps_limit_option.add_item("Unbegrenzt" if fps_val <= 0 else "%d FPS" % fps_val)
	_fps_limit_option.item_selected.connect(_on_fps_limit_selected)

	# Card 2: Grafikqualitaet & Visuell
	var c_gfx := _make_card("Grafikqualität & Visuell")
	page.add_child(c_gfx.get_parent())

	performance_option = _make_option_row(c_gfx, "Performance-Voreinstellung", "PerformanceOption", 320.0)
	for preset in GameConfig.PERFORMANCE_PRESETS:
		var radius := int(GameConfig.PERFORMANCE_CHUNK_RADIUS.get(preset, 20))
		performance_option.add_item("%s (%d Chunks / %d m)" % [preset, radius, radius * 16])
	performance_option.item_selected.connect(_on_performance_selected)

	var rd := _make_slider_row(c_gfx, "Sichtweite (Chunk-Radius)", 8.0, 36.0, 1.0, "RenderDistSlider", "RenderDistValue")
	_render_dist_slider = rd["slider"]
	_render_dist_value = rd["value_label"]
	_render_dist_slider.value_changed.connect(_on_render_dist_changed)

	var fv := _make_slider_row(c_gfx, "Sichtfeld (FOV)", 60.0, 105.0, 1.0, "FovSlider", "FovValue")
	_fov_slider = fv["slider"]
	_fov_value = fv["value_label"]
	_fov_slider.value_changed.connect(_on_fov_changed)

	_shadow_option = _make_option_row(c_gfx, "Schattenqualität", "ShadowQualityOption", 320.0)
	for sq in SettingsStore.SHADOW_QUALITIES:
		_shadow_option.add_item(sq)
	_shadow_option.item_selected.connect(_on_shadow_selected)

	_msaa_option = _make_option_row(c_gfx, "Kantenglättung (MSAA)", "MsaaOption", 320.0)
	for ms in SettingsStore.MSAA_OPTIONS:
		_msaa_option.add_item("Aus" if ms == 0 else "%d× MSAA" % ms)
	_msaa_option.item_selected.connect(_on_msaa_selected)

	var br := _make_slider_row(c_gfx, "Helligkeit", 75.0, 135.0, 1.0, "BrightnessSlider", "BrightnessValue")
	_brightness_slider = br["slider"]
	_brightness_value = br["value_label"]
	_brightness_slider.value_changed.connect(_on_brightness_changed)

	_ssao_toggle = _make_toggle(c_gfx, "Umgebungsverdeckung (SSAO)", "SsaoToggle")
	_ssao_toggle.toggled.connect(_on_ssao_toggled)


func _build_tab_controls(stack: Control) -> void:
	var page := _make_tab_scroll(stack, "TabControls")

	# Card 1: Maus, Kamera & Dual-Monitor-Fokus
	var c_cam := _make_card("Maus, Kamera & Dual-Monitor-Fokus")
	page.add_child(c_cam.get_parent())

	var ms := _make_slider_row(c_cam, "Mausempfindlichkeit", 20.0, 250.0, 5.0, "MouseSensSlider", "MouseSensValue")
	_mouse_sens_slider = ms["slider"]
	_mouse_sens_value = ms["value_label"]
	_mouse_sens_slider.value_changed.connect(_on_mouse_sens_changed)

	_invert_y_toggle = _make_toggle(c_cam, "Y-Achse umkehren (Maus hoch/runter)", "InvertYToggle")
	_invert_y_toggle.toggled.connect(_on_invert_y_toggled)

	_third_person_toggle = _make_toggle(c_cam, "Standard-Kamera: 3rd-Person (über die Schulter)", "ThirdPersonToggle")
	_third_person_toggle.toggled.connect(_on_third_person_toggled)

	_sprint_toggle_btn = _make_toggle(c_cam, "Sprint-Umschalten (einmal drücken statt halten)", "SprintToggleBtn")
	_sprint_toggle_btn.toggled.connect(_on_sprint_toggle_changed)

	_auto_focus_toggle = _make_toggle(
		c_cam,
		"Automatischer Fokus-Fang bei Klick ins Spielfenster",
		"AutoFocusToggle",
		"Holt das Spielfenster bei Dual-Monitor-Setup per Linksklick aktiv in den Vordergrund und bindet die Tastatur sofort ein."
	)
	_auto_focus_toggle.toggled.connect(_on_auto_focus_toggled)

	_pause_on_blur_toggle = _make_toggle(
		c_cam,
		"Spiel automatisch pausieren, wenn Fenster Fokus verliert",
		"PauseOnBlurToggle",
		"Praktisch auf zwei Bildschirmen, wenn du kurz im Browser oder Discord arbeitest."
	)
	_pause_on_blur_toggle.toggled.connect(_on_pause_on_blur_toggled)

	# Card 2: Tastenbelegung
	var c_keys := _make_card(
		"Tastenbelegung (klicken zum Ändern)",
		"Klicke auf eine Taste und drücke danach die gewünschte neue Taste. Esc bricht ab, F11 bleibt für Fensterrahmen / Vollbild reserviert."
	)
	page.add_child(c_keys.get_parent())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	c_keys.add_child(grid)

	_keybind_buttons.clear()
	for action in SettingsStore.KEYBINDING_ORDER:
		var item_row := HBoxContainer.new()
		item_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_row.add_theme_constant_override("separation", 8)

		var lbl := Label.new()
		lbl.text = str(SettingsStore.KEYBINDING_LABELS.get(action, action))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
		item_row.add_child(lbl)

		var kbtn := Button.new()
		kbtn.name = "Keybind_" + action
		kbtn.custom_minimum_size = Vector2(128, 32)
		kbtn.focus_mode = Control.FOCUS_NONE
		kbtn.add_theme_font_size_override("font_size", 13)
		kbtn.add_theme_stylebox_override("normal", _make_box(COL_BG_BTN, COL_BORDER_DIM, 1, 3, 10, 4))
		kbtn.add_theme_stylebox_override("hover", _make_box(COL_BG_BTN_PRI, COL_BORDER_GOLD, 1, 3, 10, 4))
		kbtn.add_theme_color_override("font_color", COL_TEXT_GOLD)
		kbtn.pressed.connect(_on_keybind_button_pressed.bind(action))
		item_row.add_child(kbtn)

		grid.add_child(item_row)
		_keybind_buttons[action] = kbtn

	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 12)
	_rebind_status_label = Label.new()
	_rebind_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rebind_status_label.add_theme_font_size_override("font_size", 12)
	_rebind_status_label.add_theme_color_override("font_color", COL_TEXT_WARN)
	foot_row.add_child(_rebind_status_label)

	var reset_keys_btn := Button.new()
	reset_keys_btn.name = "ResetKeysButton"
	reset_keys_btn.text = "Standardtasten wiederherstellen"
	reset_keys_btn.focus_mode = Control.FOCUS_NONE
	reset_keys_btn.custom_minimum_size = Vector2(240, 34)
	reset_keys_btn.add_theme_color_override("font_color", COL_TEXT_MAIN)
	reset_keys_btn.add_theme_stylebox_override("normal", _make_box(COL_BG_BTN, COL_BORDER_DIM, 1, 3, 12, 6))
	reset_keys_btn.add_theme_stylebox_override("hover", _make_box(COL_BG_BTN_PRI, COL_BORDER_GOLD, 1, 3, 12, 6))
	reset_keys_btn.pressed.connect(_on_reset_keys_pressed)
	foot_row.add_child(reset_keys_btn)

	c_keys.add_child(foot_row)


func _build_tab_audio(stack: Control) -> void:
	var page := _make_tab_scroll(stack, "TabAudio")

	var c_aud := _make_card(
		"Lautstärke-Kanäle",
		"Audio-Busse aktiv gespeichert; Musik- & SFX-Spuren folgen im Audio-Ausbau."
	)
	page.add_child(c_aud.get_parent())

	var r_master := _make_slider_row(c_aud, "Gesamtlautstärke (Master)", 0.0, 100.0, 1.0, "VolumeSlider", "VolumeValueLabel")
	volume_slider = r_master["slider"]
	volume_value_label = r_master["value_label"]
	volume_slider.value_changed.connect(_on_volume_changed)

	var r_music := _make_slider_row(c_aud, "Musik", 0.0, 100.0, 1.0, "MusicSlider", "MusicValueLabel")
	_music_slider = r_music["slider"]
	_music_value = r_music["value_label"]
	_music_slider.value_changed.connect(_on_music_volume_changed)

	var r_amb := _make_slider_row(c_aud, "Umgebung & Wetter (Ambient)", 0.0, 100.0, 1.0, "AmbientSlider", "AmbientValueLabel")
	_ambient_slider = r_amb["slider"]
	_ambient_value = r_amb["value_label"]
	_ambient_slider.value_changed.connect(_on_ambient_volume_changed)

	var r_sfx := _make_slider_row(c_aud, "Effekte & Kampf (SFX)", 0.0, 100.0, 1.0, "SfxSlider", "SfxValueLabel")
	_sfx_slider = r_sfx["slider"]
	_sfx_value = r_sfx["value_label"]
	_sfx_slider.value_changed.connect(_on_sfx_volume_changed)

	var r_ui := _make_slider_row(c_aud, "Menü & Oberfläche (UI)", 0.0, 100.0, 1.0, "UiVolSlider", "UiVolValueLabel")
	_ui_vol_slider = r_ui["slider"]
	_ui_vol_value = r_ui["value_label"]
	_ui_vol_slider.value_changed.connect(_on_ui_volume_changed)

	_mute_bg_toggle = _make_toggle(
		c_aud,
		"Audio stummschalten, wenn das Spielfenster im Hintergrund ist",
		"MuteBgToggle",
		"Schaltet den Master-Bus automatisch stumm, sobald du zum zweiten Bildschirm wechselst."
	)
	_mute_bg_toggle.toggled.connect(_on_mute_bg_toggled)


func _build_tab_world_hud(stack: Control) -> void:
	var page := _make_tab_scroll(stack, "TabWorldHud")

	var c_world := _make_card("Weltregeln")
	page.add_child(c_world.get_parent())

	events_toggle = _make_toggle(
		c_world,
		"Events & Mob-Bossfights ohne Ankündigung",
		"EventsToggle",
		"Überraschende Ereignisse ohne Vorwarnung. Dauerhaft abschaltbar; greift aktiv ab Phase 6."
	)
	events_toggle.toggled.connect(_on_events_toggled)

	weather_toggle = _make_toggle(
		c_world,
		"Dynamisches Wetter aktiv (Klar / Bewölkt / Regen / Nebel / Gewitter)",
		"WeatherToggle"
	)
	weather_toggle.toggled.connect(_on_weather_toggled)

	var c_hud := _make_card("Oberfläche (HUD)")
	page.add_child(c_hud.get_parent())

	_crosshair_toggle = _make_toggle(c_hud, "Fadenkreuz in der Bildschirmmitte anzeigen", "CrosshairToggle")
	_crosshair_toggle.toggled.connect(_on_crosshair_toggled)

	_compass_toggle = _make_toggle(c_hud, "Kompassleiste oben anzeigen", "CompassToggle")
	_compass_toggle.toggled.connect(_on_compass_toggled)

	_controls_hint_toggle = _make_toggle(c_hud, "Steuerungshinweis unten anzeigen", "ControlsHintToggle")
	_controls_hint_toggle.toggled.connect(_on_controls_hint_toggled)

	_fps_counter_toggle = _make_toggle(c_hud, "FPS- & Fokus-Anzeige oben rechts einblenden", "FpsCounterToggle")
	_fps_counter_toggle.toggled.connect(_on_fps_counter_toggled)


func _populate_monitors() -> void:
	if _monitor_option == null:
		return
	var prev_updating := _updating_ui
	_updating_ui = true
	_monitor_option.clear()
	_monitor_option.add_item("Standard / Primärbildschirm", -1)
	if DisplayServer.get_name() != "headless":
		var cnt := DisplayServer.get_screen_count()
		for i in cnt:
			var sz := DisplayServer.screen_get_size(i)
			_monitor_option.add_item("Bildschirm %d (%d × %d)" % [i + 1, sz.x, sz.y], i)
	else:
		_monitor_option.add_item("Bildschirm 1 (Headless)", 0)
	_select_option_by_id(_monitor_option, SettingsStore.monitor_index)
	_updating_ui = prev_updating


func _select_option_by_id(opt: OptionButton, target_id: int) -> void:
	for i in opt.item_count:
		if opt.get_item_id(i) == target_id:
			opt.selected = i
			return
	opt.selected = 0


func _sync_from_store() -> void:
	_updating_ui = true

	# Anzeige & Grafik
	var wm_idx := SettingsStore.WINDOW_MODES.find(SettingsStore.window_mode)
	window_mode_option.selected = maxi(0, wm_idx)

	var res_idx := SettingsStore.WINDOW_RESOLUTIONS.find(SettingsStore.window_resolution)
	_resolution_option.selected = maxi(0, res_idx)
	_resolution_option.disabled = (SettingsStore.window_mode != "windowed")

	_select_option_by_id(_monitor_option, SettingsStore.monitor_index)

	var vs_idx := SettingsStore.VSYNC_MODES.find(SettingsStore.vsync_mode)
	_vsync_option.selected = maxi(0, vs_idx)

	var fps_idx := SettingsStore.FPS_LIMIT_OPTIONS.find(SettingsStore.max_fps)
	_fps_limit_option.selected = maxi(0, fps_idx)

	var p_idx := GameConfig.PERFORMANCE_PRESETS.find(SettingsStore.performance_preset)
	performance_option.selected = maxi(0, p_idx)

	_render_dist_slider.value = float(SettingsStore.render_distance_chunks)
	_render_dist_value.text = "%d Chunks (%d m)" % [SettingsStore.render_distance_chunks, SettingsStore.render_distance_chunks * 16]

	_fov_slider.value = SettingsStore.fov
	_fov_value.text = "%d°" % int(round(SettingsStore.fov))

	var sq_idx := SettingsStore.SHADOW_QUALITIES.find(SettingsStore.shadow_quality)
	_shadow_option.selected = maxi(0, sq_idx)

	var ms_idx := SettingsStore.MSAA_OPTIONS.find(SettingsStore.msaa_level)
	_msaa_option.selected = maxi(0, ms_idx)

	var br_pct := int(round(SettingsStore.brightness * 100.0))
	_brightness_slider.value = float(br_pct)
	_brightness_value.text = "%d %%" % br_pct

	_ssao_toggle.button_pressed = SettingsStore.ssao_enabled

	# Steuerung & Fokus
	var sens_pct := int(round(SettingsStore.mouse_sensitivity * 100.0))
	_mouse_sens_slider.value = float(sens_pct)
	_mouse_sens_value.text = "%d %%" % sens_pct
	_invert_y_toggle.button_pressed = SettingsStore.invert_y
	_third_person_toggle.button_pressed = SettingsStore.default_third_person
	_sprint_toggle_btn.button_pressed = SettingsStore.sprint_toggle
	_auto_focus_toggle.button_pressed = SettingsStore.auto_focus_on_click
	_pause_on_blur_toggle.button_pressed = SettingsStore.pause_on_focus_loss
	_refresh_keybind_labels()

	# Audio
	_sync_pct_slider(volume_slider, volume_value_label, SettingsStore.master_volume)
	_sync_pct_slider(_music_slider, _music_value, SettingsStore.music_volume)
	_sync_pct_slider(_ambient_slider, _ambient_value, SettingsStore.ambient_volume)
	_sync_pct_slider(_sfx_slider, _sfx_value, SettingsStore.sfx_volume)
	_sync_pct_slider(_ui_vol_slider, _ui_vol_value, SettingsStore.ui_volume)
	_mute_bg_toggle.button_pressed = SettingsStore.mute_on_focus_loss

	# Spielwelt & HUD
	events_toggle.button_pressed = SettingsStore.events_without_warning
	weather_toggle.button_pressed = SettingsStore.weather_enabled
	_crosshair_toggle.button_pressed = SettingsStore.show_crosshair
	_compass_toggle.button_pressed = SettingsStore.show_compass
	_controls_hint_toggle.button_pressed = SettingsStore.show_controls_hint
	_fps_counter_toggle.button_pressed = SettingsStore.show_fps_counter

	_updating_ui = false


func _sync_pct_slider(sl: HSlider, lbl: Label, vol: float) -> void:
	var pct := int(round(vol * 100.0))
	sl.value = float(pct)
	lbl.text = "%d %%" % pct


func _refresh_keybind_labels() -> void:
	for action in _keybind_buttons.keys():
		var btn: Button = _keybind_buttons[action]
		if action == _rebinding_action:
			btn.text = "Taste drücken…"
			btn.add_theme_stylebox_override("normal", _make_box(COL_BG_TAB_ON, COL_BORDER_GOLD, 2, 3, 10, 4))
			btn.add_theme_color_override("font_color", COL_TEXT_WARN)
		else:
			btn.text = SettingsStore.key_to_label(int(SettingsStore.get_keybinding(action)))
			btn.add_theme_stylebox_override("normal", _make_box(COL_BG_BTN, COL_BORDER_DIM, 1, 3, 10, 4))
			btn.add_theme_color_override("font_color", COL_TEXT_GOLD)


func _update_rebind_status(msg: String) -> void:
	if _rebind_status_label != null:
		_rebind_status_label.text = msg


# --- Callbacks: Anzeige & Grafik ---
func _on_window_mode_selected(index: int) -> void:
	if _updating_ui:
		return
	if index >= 0 and index < SettingsStore.WINDOW_MODES.size():
		var mode: String = SettingsStore.WINDOW_MODES[index]
		SettingsStore.set_window_mode(mode)
		_resolution_option.disabled = (mode != "windowed")


func _on_resolution_selected(index: int) -> void:
	if _updating_ui:
		return
	if index >= 0 and index < SettingsStore.WINDOW_RESOLUTIONS.size():
		SettingsStore.set_window_resolution(SettingsStore.WINDOW_RESOLUTIONS[index])


func _on_monitor_selected(index: int) -> void:
	if _updating_ui:
		return
	var mon_id := _monitor_option.get_item_id(index)
	SettingsStore.set_monitor_index(mon_id)


func _on_vsync_selected(index: int) -> void:
	if _updating_ui:
		return
	if index >= 0 and index < SettingsStore.VSYNC_MODES.size():
		SettingsStore.set_vsync_mode(SettingsStore.VSYNC_MODES[index])


func _on_fps_limit_selected(index: int) -> void:
	if _updating_ui:
		return
	if index >= 0 and index < SettingsStore.FPS_LIMIT_OPTIONS.size():
		SettingsStore.set_max_fps(int(SettingsStore.FPS_LIMIT_OPTIONS[index]))


func _on_performance_selected(index: int) -> void:
	if _updating_ui:
		return
	if index >= 0 and index < GameConfig.PERFORMANCE_PRESETS.size():
		SettingsStore.set_performance_preset(GameConfig.PERFORMANCE_PRESETS[index])
		_sync_from_store()


func _on_render_dist_changed(value: float) -> void:
	var c := int(round(value))
	_render_dist_value.text = "%d Chunks (%d m)" % [c, c * 16]
	if _updating_ui:
		return
	SettingsStore.set_render_distance_chunks(c)


func _on_fov_changed(value: float) -> void:
	_fov_value.text = "%d°" % int(round(value))
	if _updating_ui:
		return
	SettingsStore.set_fov(value)


func _on_shadow_selected(index: int) -> void:
	if _updating_ui:
		return
	if index >= 0 and index < SettingsStore.SHADOW_QUALITIES.size():
		SettingsStore.set_shadow_quality(SettingsStore.SHADOW_QUALITIES[index])


func _on_msaa_selected(index: int) -> void:
	if _updating_ui:
		return
	if index >= 0 and index < SettingsStore.MSAA_OPTIONS.size():
		SettingsStore.set_msaa_level(int(SettingsStore.MSAA_OPTIONS[index]))


func _on_brightness_changed(value: float) -> void:
	_brightness_value.text = "%d %%" % int(round(value))
	if _updating_ui:
		return
	SettingsStore.set_brightness(value / 100.0)


func _on_ssao_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_ssao_enabled(pressed)


# --- Callbacks: Steuerung & Fokus ---
func _on_mouse_sens_changed(value: float) -> void:
	_mouse_sens_value.text = "%d %%" % int(round(value))
	if _updating_ui:
		return
	SettingsStore.set_mouse_sensitivity(value / 100.0)


func _on_invert_y_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_invert_y(pressed)


func _on_third_person_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_default_third_person(pressed)


func _on_sprint_toggle_changed(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_sprint_toggle(pressed)


func _on_auto_focus_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_auto_focus_on_click(pressed)


func _on_pause_on_blur_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_pause_on_focus_loss(pressed)


func _on_keybind_button_pressed(action: String) -> void:
	_rebinding_action = action
	var lbl := str(SettingsStore.KEYBINDING_LABELS.get(action, action))
	_update_rebind_status("Drücke die neue Taste für „%s“ (Esc zum Abbrechen)…" % lbl)
	_refresh_keybind_labels()


func _on_reset_keys_pressed() -> void:
	_rebinding_action = ""
	SettingsStore.reset_keybindings()
	_refresh_keybind_labels()
	_update_rebind_status("Alle Tasten auf Standardwerte zurückgesetzt.")


# --- Callbacks: Audio ---
func _on_volume_changed(value: float) -> void:
	volume_value_label.text = "%d %%" % int(round(value))
	if _updating_ui:
		return
	SettingsStore.set_master_volume(value / 100.0)


func _on_music_volume_changed(value: float) -> void:
	_music_value.text = "%d %%" % int(round(value))
	if _updating_ui:
		return
	SettingsStore.set_music_volume(value / 100.0)


func _on_ambient_volume_changed(value: float) -> void:
	_ambient_value.text = "%d %%" % int(round(value))
	if _updating_ui:
		return
	SettingsStore.set_ambient_volume(value / 100.0)


func _on_sfx_volume_changed(value: float) -> void:
	_sfx_value.text = "%d %%" % int(round(value))
	if _updating_ui:
		return
	SettingsStore.set_sfx_volume(value / 100.0)


func _on_ui_volume_changed(value: float) -> void:
	_ui_vol_value.text = "%d %%" % int(round(value))
	if _updating_ui:
		return
	SettingsStore.set_ui_volume(value / 100.0)


func _on_mute_bg_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_mute_on_focus_loss(pressed)


# --- Callbacks: Spielwelt & HUD ---
func _on_events_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_events_without_warning(pressed)


func _on_weather_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_weather_enabled(pressed)


func _on_crosshair_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_show_crosshair(pressed)


func _on_compass_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_show_compass(pressed)


func _on_controls_hint_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_show_controls_hint(pressed)


func _on_fps_counter_toggled(pressed: bool) -> void:
	if _updating_ui:
		return
	SettingsStore.set_show_fps_counter(pressed)


func _on_reset_pressed() -> void:
	_rebinding_action = ""
	SettingsStore.reset_defaults()
	_populate_monitors()
	_sync_from_store()
	_update_rebind_status("Alle Einstellungen auf Standardwerte zurückgesetzt.")
