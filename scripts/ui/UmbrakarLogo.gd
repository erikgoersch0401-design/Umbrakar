extends Control

## Renault-inspiriertes 4-Boegen-Logo fuer Umbrakar: Hollow.
## Oben: Gruen (aussen) und Blau (innen) — friedlich.
## Unten: Schwarz (aussen) und Grau (innen) — gefaehrlich.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(560, 172)
	resized.connect(queue_redraw)


func _draw() -> void:
	var cx := size.x * 0.5
	var cy := size.y * 0.455
	var scale_f := minf(size.x / 620.0, size.y / 236.0)
	if scale_f <= 0.1:
		return

	# Dunkler Ellipsen-Hintergrund fuer maximalen Kontrast
	_draw_filled_ellipse(Vector2(cx, cy), 220.0 * scale_f, 78.0 * scale_f, Color(0.04, 0.12, 0.22, 0.90), 72)

	# Obere Boegen (friedlich): Gruen aussen, Blau innen
	_draw_arc_band(Vector2(cx, cy), 236.0 * scale_f, 92.0 * scale_f, 15.0 * scale_f, PI, TAU, GameConfig.COLOR_ARC_GREEN, 72)
	_draw_arc_band(Vector2(cx, cy), 214.0 * scale_f, 74.0 * scale_f, 13.0 * scale_f, PI, TAU, GameConfig.COLOR_ARC_BLUE, 72)

	# Untere Boegen (gefaehrlich): Schwarz aussen, Grau innen
	_draw_arc_band(Vector2(cx, cy), 236.0 * scale_f, 92.0 * scale_f, 15.0 * scale_f, 0.0, PI, GameConfig.COLOR_ARC_BLACK, 72)
	_draw_arc_band(Vector2(cx, cy), 214.0 * scale_f, 74.0 * scale_f, 13.0 * scale_f, 0.0, PI, GameConfig.COLOR_ARC_GRAY, 72)

	var font: Font = get_theme_default_font()
	if font == null:
		return

	# Haupttitel "UMBRAKAR"
	var title_text := "UMBRAKAR"
	var title_size := int(round(62.0 * scale_f))
	var title_width := font.get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var title_pos := Vector2(cx - title_width * 0.5, cy + 8.0 * scale_f)
	draw_string_outline(font, title_pos, title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, int(round(8.0 * scale_f)), Color("#050B14"))
	draw_string(font, title_pos, title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, Color("#FFFFFF"))

	# Welt-Untertitel "H O L L O W"
	var sub_text := "H  O  L  L  O  W"
	var sub_size := int(round(26.0 * scale_f))
	var sub_width := font.get_string_size(sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size).x
	var sub_pos := Vector2(cx - sub_width * 0.5, cy + 43.0 * scale_f)
	draw_string_outline(font, sub_pos, sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size, int(round(5.0 * scale_f)), Color("#050B14"))
	draw_string(font, sub_pos, sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size, Color("#E6F4FF"))

	# Tagline direkt unter dem Emblem
	var tag_text := "Open-World Survival Sandbox  ·  prozedurale Welt  ·  Superboss Vorgrath"
	var tag_size := int(round(18.0 * scale_f))
	var tag_width := font.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size).x
	var tag_pos := Vector2(cx - tag_width * 0.5, cy + 114.0 * scale_f)
	draw_string_outline(font, tag_pos, tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size, 3, Color(0.02, 0.06, 0.12, 0.85))
	draw_string(font, tag_pos, tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size, Color("#CBE4FA"))


func _draw_filled_ellipse(center: Vector2, rx: float, ry: float, color: Color, segments: int) -> void:
	var pts := PackedVector2Array()
	for i in segments:
		var angle := TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	draw_colored_polygon(pts, color)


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
