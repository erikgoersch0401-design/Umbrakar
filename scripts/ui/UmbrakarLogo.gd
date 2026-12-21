extends Control

## Kompaktes nordisches UMBRAKAR / HOLLOW Sidebar-Logo mit dezentem 4-Boegen-Wappen (v0.9.0).

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(288, 128)
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 10.0 or h <= 10.0:
		return
	var cx := w * 0.5
	var scale_f := minf(w / 296.0, h / 128.0)

	# Dezentes 4-Boegen-Umbrakar-Wappen oben mittig
	var emblem_c := Vector2(cx, 24.0 * scale_f)
	_draw_arc_band(emblem_c, 34.0 * scale_f, 13.0 * scale_f, 3.0 * scale_f, PI, TAU, Color(0.17, 0.83, 0.47, 0.85), 36)
	_draw_arc_band(emblem_c, 28.0 * scale_f, 9.5 * scale_f, 2.6 * scale_f, PI, TAU, Color(0.20, 0.60, 0.94, 0.90), 36)
	_draw_arc_band(emblem_c, 34.0 * scale_f, 13.0 * scale_f, 3.0 * scale_f, 0.0, PI, Color(0.05, 0.08, 0.11, 0.95), 36)
	_draw_arc_band(emblem_c, 28.0 * scale_f, 9.5 * scale_f, 2.6 * scale_f, 0.0, PI, Color(0.55, 0.62, 0.68, 0.80), 36)

	var font: Font = get_theme_default_font()
	if font == null:
		return

	# Haupttitel "UMBRAKAR" (kaltes Silber-Cyan mit subtiler Schattenkontur)
	var title_text := "UMBRAKAR"
	var title_size := maxi(16, int(round(38.0 * scale_f)))
	var title_w := font.get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var title_pos := Vector2(cx - title_w * 0.5, 68.0 * scale_f)
	draw_string_outline(font, title_pos, title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, maxi(2, int(round(6.0 * scale_f))), Color(0.02, 0.06, 0.10, 0.96))
	draw_string(font, title_pos + Vector2(0, 1.5), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, Color(0.18, 0.52, 0.68, 0.45))
	draw_string(font, title_pos, title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, Color("#D9ECF7"))

	# Untertitel "HOLLOW" mit zierlichen Linien
	var sub_text := "HOLLOW"
	var sub_size := maxi(11, int(round(19.0 * scale_f)))
	var sub_w := font.get_string_size(sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size).x
	var sub_y := 93.0 * scale_f
	var sub_pos := Vector2(cx - sub_w * 0.5, sub_y)
	var line_y := sub_y - 6.0 * scale_f
	var line_col := Color(0.46, 0.62, 0.72, 0.65)
	draw_line(Vector2(cx - sub_w * 0.5 - 44.0 * scale_f, line_y), Vector2(cx - sub_w * 0.5 - 10.0 * scale_f, line_y), line_col, 1.2)
	draw_line(Vector2(cx + sub_w * 0.5 + 10.0 * scale_f, line_y), Vector2(cx + sub_w * 0.5 + 44.0 * scale_f, line_y), line_col, 1.2)
	draw_circle(Vector2(cx - sub_w * 0.5 - 10.0 * scale_f, line_y), 2.0 * scale_f, Color(0.76, 0.64, 0.40, 0.85))
	draw_circle(Vector2(cx + sub_w * 0.5 + 10.0 * scale_f, line_y), 2.0 * scale_f, Color(0.76, 0.64, 0.40, 0.85))
	draw_string_outline(font, sub_pos, sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size, 3, Color(0.02, 0.04, 0.06, 0.95))
	draw_string(font, sub_pos, sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size, Color("#C6D9E8"))

	# Tagline
	var tag_text := "Open-World Survival Sandbox"
	var tag_size := maxi(9, int(round(12.0 * scale_f)))
	var tag_w := font.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size).x
	draw_string(font, Vector2(cx - tag_w * 0.5, 114.0 * scale_f), tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size, Color(0.68, 0.77, 0.84, 0.86))


func _draw_arc_band(center: Vector2, rx: float, ry: float, thickness: float, a_start: float, a_end: float, color: Color, segments: int) -> void:
	var pts := PackedVector2Array()
	var half_t := thickness * 0.5
	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var angle := lerpf(a_start, a_end, t)
		pts.append(center + Vector2(cos(angle) * (rx + half_t), sin(angle) * (ry + half_t)))
	for i in range(segments, -1, -1):
		var t := float(i) / float(segments)
		var angle := lerpf(a_start, a_end, t)
		pts.append(center + Vector2(cos(angle) * (rx - half_t), sin(angle) * (ry - half_t)))
	draw_colored_polygon(pts, color)
