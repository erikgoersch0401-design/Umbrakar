extends Control

## Schlankes HUD im blauen Umbrakar-Stil (Phase 3.5 — kein Minecraft-Block-Look!).
## Top-Kompass mit direktem Marker zum naechsten Gigant-Berg & Hollow-Eingang,
## Werkzeugleiste (1 Hacke, 2 Fels, 3 Lampe, 4 Scanner) und Tiden-Test-Hinweis.

const TOOL_LABELS := ["Hacke", "Fels", "Lampe", "Scanner"]
const TOOL_COLORS := [
	Color("#7CC4FA"),
	Color("#8B98A5"),
	Color("#FFD97D"),
	Color("#2BD478")
]

@onready var world_title_label: Label = %WorldTitleLabel
@onready var world_meta_label: Label = %WorldMetaLabel
@onready var phase_badge_label: Label = %PhaseBadgeLabel
@onready var target_hint_panel: PanelContainer = %TargetHintPanel
@onready var target_hint_label: Label = %TargetHintLabel
@onready var hotbar_panel: PanelContainer = $BottomVBox/HotbarPanel
@onready var hotbar_row: HBoxContainer = %HotbarRow

var _slot_panels: Array[PanelContainer] = []
var _compass_canvas: Control = null
var _compass_yaw: float = 0.0
var _gigant_bearing: float = 0.0
var _gigant_dist_m: int = 0
var _has_gigant: bool = false
var _hollow_bearing: float = 0.0
var _hollow_dist_m: int = 0
var _streaming_box: PanelContainer = null
var _streaming_label: Label = null
var _streaming_bar: ProgressBar = null
var _toast_panel: PanelContainer = null
var _toast_label: Label = null
var _toast_timer: float = 0.0
var _harvest_box: PanelContainer = null
var _harvest_label: Label = null
var _harvest_bar: ProgressBar = null
var _harvest_timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	phase_badge_label.text = "Umbrakar: Hollow  ·  %s" % GameConfig.BUILD_VERSION
	target_hint_panel.visible = false
	if hotbar_panel != null:
		hotbar_panel.visible = false
	_build_compass_bar()
	_build_streaming_indicator()
	_build_status_toast()
	_build_harvest_progress()
	_build_hotbar()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false
	if _harvest_timer > 0.0:
		_harvest_timer -= delta
		if _harvest_timer <= 0.0 and _harvest_box != null:
			_harvest_box.visible = false


func set_world_header(world_name: String, world_seed: String) -> void:
	world_title_label.text = "%s  ·  Seed: %s" % [world_name, world_seed]


func update_meta(day_count: int, time_str: String, period_label: String, chunk_coord: Vector2i, player_y: int, preset: String, radius: int, biome_name: String = "", fly_active: bool = false) -> void:
	var bio_part := (" · " + biome_name) if not biome_name.is_empty() else ""
	var fly_part := " [FLUG]" if fly_active else ""
	world_meta_label.text = "Tag %d · %s (%s)%s%s  ·  Chunk %d, %d · Y %d  ·  %s (%d)" % [
		day_count, time_str, period_label, bio_part, fly_part, chunk_coord.x, chunk_coord.y, player_y, preset, radius
	]


func update_compass(player_yaw: float, has_gigant: bool, gigant_bearing: float, gigant_dist_m: int, hollow_bearing: float, hollow_dist_m: int) -> void:
	_compass_yaw = player_yaw
	_has_gigant = has_gigant
	_gigant_bearing = gigant_bearing
	_gigant_dist_m = gigant_dist_m
	_hollow_bearing = hollow_bearing
	_hollow_dist_m = hollow_dist_m
	if _compass_canvas != null:
		_compass_canvas.queue_redraw()


func set_target_block(block_name: String) -> void:
	if block_name.is_empty():
		target_hint_panel.visible = false
	else:
		if block_name.contains("Verrottung") or block_name.contains("LMB Fällen"):
			target_hint_label.text = block_name
		else:
			target_hint_label.text = "%s  ·  LMB Graben  ·  RMB Fels" % block_name
		target_hint_panel.visible = true


func set_interaction_prompt(prompt_text: String) -> void:
	if prompt_text.is_empty():
		return
	target_hint_label.text = prompt_text
	target_hint_panel.visible = true


func set_active_slot(active_idx: int) -> void:
	for i in _slot_panels.size():
		var panel := _slot_panels[i]
		var box := StyleBoxFlat.new()
		box.corner_radius_top_left = 3
		box.corner_radius_top_right = 3
		box.corner_radius_bottom_left = 3
		box.corner_radius_bottom_right = 3
		box.content_margin_left = 10
		box.content_margin_right = 10
		box.content_margin_top = 6
		box.content_margin_bottom = 5
		if i == active_idx:
			box.bg_color = Color(0.082, 0.255, 0.310, 0.94)
			box.border_color = Color("#C99E54")
			box.border_width_left = 2
			box.border_width_right = 2
			box.border_width_top = 2
			box.border_width_bottom = 2
		else:
			box.bg_color = Color(0.043, 0.071, 0.102, 0.86)
			box.border_color = Color(0.27, 0.35, 0.43, 0.78)
			box.border_width_left = 1
			box.border_width_right = 1
			box.border_width_top = 1
			box.border_width_bottom = 1
		panel.add_theme_stylebox_override("panel", box)


func _build_compass_bar() -> void:
	_compass_canvas = Control.new()
	_compass_canvas.custom_minimum_size = Vector2(360, 34)
	_compass_canvas.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_compass_canvas.offset_left = -180.0
	_compass_canvas.offset_top = 16.0
	_compass_canvas.offset_right = 180.0
	_compass_canvas.offset_bottom = 50.0
	_compass_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_canvas.draw.connect(_draw_compass)
	add_child(_compass_canvas)


func _draw_compass() -> void:
	var w := _compass_canvas.size.x
	var h := _compass_canvas.size.y
	var cx := w * 0.5
	var fov_rad := PI * 0.85

	# Dezenter dunkler Kompass-Streifen im nordischen Petrol/Gold-Stil
	_compass_canvas.draw_rect(Rect2(0, 0, w, 24), Color(0.043, 0.071, 0.102, 0.82), true)
	_compass_canvas.draw_line(Vector2(0, 24), Vector2(w, 24), Color(0.79, 0.62, 0.33, 0.72), 1.5)
	_compass_canvas.draw_line(Vector2(cx, 0), Vector2(cx, 24), Color(0.95, 0.85, 0.65, 0.65), 1.2)

	var font := ThemeDB.fallback_font
	# Himmelsrichtungen (Nord = 0, Ost = PI/2, Sued = PI, West = -PI/2)
	var player_heading := -_compass_yaw # Godot: yaw=0 schaut nach -Z (Nord)
	var cards := [
		["N", 0.0], ["O", PI * 0.5], ["S", PI], ["W", -PI * 0.5]
	]
	for item in cards:
		var lbl: String = item[0]
		var ang: float = item[1]
		var diff := _wrap_angle(ang - player_heading)
		if absf(diff) > fov_rad * 0.52:
			continue
		var px := cx + (diff / (fov_rad * 0.5)) * (w * 0.46)
		_compass_canvas.draw_string(font, Vector2(px - 5, 16), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ECEFF2"))

	# Gigant-Berg-Marker (Gold Raute)
	if _has_gigant:
		var g_diff := _wrap_angle(_gigant_bearing - player_heading)
		var g_clamped := clampf(g_diff, -fov_rad * 0.48, fov_rad * 0.48)
		var gx := cx + (g_clamped / (fov_rad * 0.5)) * (w * 0.46)
		var diamond := PackedVector2Array([
			Vector2(gx, 2), Vector2(gx + 6, 9), Vector2(gx, 16), Vector2(gx - 6, 9)
		])
		_compass_canvas.draw_colored_polygon(diamond, Color("#D8A24A"))
		var gtxt := "Berg %dm" % _gigant_dist_m
		_compass_canvas.draw_string(font, Vector2(gx - 22, 34), gtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#F2D299"))

	# Hollow-Eingang-Marker (Petrol-Gruen Punkt)
	var h_diff := _wrap_angle(_hollow_bearing - player_heading)
	if absf(h_diff) <= fov_rad * 0.5:
		var hx := cx + (h_diff / (fov_rad * 0.5)) * (w * 0.46)
		_compass_canvas.draw_circle(Vector2(hx, 20), 4.0, Color("#3EC9A8"))


static func _wrap_angle(a: float) -> float:
	var r := fposmod(a + PI, TAU) - PI
	return r


func _build_hotbar() -> void:
	for c in hotbar_row.get_children():
		c.queue_free()
	_slot_panels.clear()

	for i in TOOL_LABELS.size():
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(82, 54)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 3)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(vbox)

		var top_row := HBoxContainer.new()
		top_row.alignment = BoxContainer.ALIGNMENT_CENTER
		top_row.add_theme_constant_override("separation", 5)
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(top_row)

		var dot := ColorRect.new()
		dot.color = TOOL_COLORS[i]
		dot.custom_minimum_size = Vector2(8, 8)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_child(dot)

		var num_lbl := Label.new()
		num_lbl.text = str(i + 1)
		num_lbl.add_theme_font_size_override("font_size", 10)
		num_lbl.add_theme_color_override("font_color", Color("#A8D2F5"))
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_child(num_lbl)

		var name_lbl := Label.new()
		name_lbl.text = TOOL_LABELS[i]
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.add_theme_color_override("font_color", Color("#E6F4FF"))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(name_lbl)

		hotbar_row.add_child(panel)
		_slot_panels.append(panel)

	set_active_slot(0)


func _build_streaming_indicator() -> void:
	_streaming_box = PanelContainer.new()
	_streaming_box.name = "StreamingProgressBox"
	_streaming_box.visible = false
	_streaming_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streaming_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_streaming_box.offset_left = -258.0
	_streaming_box.offset_top = -62.0
	_streaming_box.offset_right = -18.0
	_streaming_box.offset_bottom = -16.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.043, 0.071, 0.102, 0.88)
	box.border_color = Color(0.79, 0.62, 0.33, 0.78)
	box.border_width_left = 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.corner_radius_bottom_right = 3
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	_streaming_box.add_theme_stylebox_override("panel", box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streaming_box.add_child(vb)

	_streaming_label = Label.new()
	_streaming_label.text = "Chunks werden geladen…"
	_streaming_label.add_theme_font_size_override("font_size", 11)
	_streaming_label.add_theme_color_override("font_color", Color("#E6D4AE"))
	_streaming_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_streaming_label)

	_streaming_bar = ProgressBar.new()
	_streaming_bar.custom_minimum_size = Vector2(216, 8)
	_streaming_bar.show_percentage = false
	_streaming_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.11, 0.15, 0.96)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.14, 0.45, 0.52, 1.0)
	_streaming_bar.add_theme_stylebox_override("background", bg)
	_streaming_bar.add_theme_stylebox_override("fill", fill)
	vb.add_child(_streaming_bar)

	add_child(_streaming_box)


func update_streaming_progress(active: bool, loaded: int, total: int, pct: float, label_text: String = "") -> void:
	if _streaming_box == null:
		return
	_streaming_box.visible = active
	if not active:
		return
	if _streaming_label != null:
		var base := label_text if not label_text.is_empty() else "Umgebung wird geladen…"
		_streaming_label.text = "%s %d/%d (%d %%)" % [base, loaded, total, int(round(pct))]
	if _streaming_bar != null:
		_streaming_bar.value = clampf(pct, 0.0, 100.0)


func _build_status_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "StatusToastPanel"
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_panel.offset_left = -280.0
	_toast_panel.offset_top = 60.0
	_toast_panel.offset_right = -18.0
	_toast_panel.offset_bottom = 92.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.043, 0.071, 0.102, 0.90)
	box.border_color = Color(0.24, 0.78, 0.65, 0.85)
	box.border_width_left = 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.corner_radius_bottom_right = 3
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	_toast_panel.add_theme_stylebox_override("panel", box)
	_toast_label = Label.new()
	_toast_label.add_theme_font_size_override("font_size", 11)
	_toast_label.add_theme_color_override("font_color", Color("#DCE9EE"))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_toast_label)
	add_child(_toast_panel)


func show_status_toast(text: String, duration: float = 2.2) -> void:
	if _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = text
	_toast_panel.visible = true
	_toast_timer = duration


func _build_harvest_progress() -> void:
	_harvest_box = PanelContainer.new()
	_harvest_box.name = "HarvestProgressBox"
	_harvest_box.visible = false
	_harvest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_harvest_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_harvest_box.offset_left = -135.0
	_harvest_box.offset_top = -108.0
	_harvest_box.offset_right = 135.0
	_harvest_box.offset_bottom = -64.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.043, 0.071, 0.102, 0.92)
	box.border_color = Color(0.84, 0.64, 0.30, 0.88)
	box.border_width_left = 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.corner_radius_bottom_right = 3
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	_harvest_box.add_theme_stylebox_override("panel", box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_harvest_box.add_child(vb)

	_harvest_label = Label.new()
	_harvest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_harvest_label.add_theme_font_size_override("font_size", 11)
	_harvest_label.add_theme_color_override("font_color", Color("#F2DFBA"))
	_harvest_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_harvest_label)

	_harvest_bar = ProgressBar.new()
	_harvest_bar.custom_minimum_size = Vector2(240, 8)
	_harvest_bar.show_percentage = false
	_harvest_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.10, 0.14, 0.96)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.84, 0.62, 0.24, 1.0)
	_harvest_bar.add_theme_stylebox_override("background", bg)
	_harvest_bar.add_theme_stylebox_override("fill", fill)
	vb.add_child(_harvest_bar)

	add_child(_harvest_box)


func show_harvest_progress(label_text: String, cur_hits: int, max_hits: int, noun: String = "Kerbe", duration: float = 2.6) -> void:
	if _harvest_box == null or _harvest_label == null or _harvest_bar == null:
		return
	var req := maxi(1, max_hits)
	_harvest_label.text = "%s · %s %d / %d" % [label_text, noun, mini(cur_hits, req), req]
	_harvest_bar.value = clampf(float(cur_hits) / float(req) * 100.0, 0.0, 100.0)
	_harvest_box.visible = true
	_harvest_timer = duration


