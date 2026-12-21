extends Control

## Deterministisches Berg- & Wald-Vorschaubild abgeleitet vom Welt-Seed.
## Gleicher Seed erzeugt exakt dasselbe Panorama; anderer Seed veraendert Berge und Wald.

var preview_seed: String = "482917305":
	set(value):
		preview_seed = value
		queue_redraw()

var preview_difficulty: String = "Normal":
	set(value):
		preview_difficulty = value
		queue_redraw()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(280, 54)
	resized.connect(queue_redraw)


func set_world_preview(world_seed: String, difficulty: String = "Normal") -> void:
	preview_seed = world_seed
	preview_difficulty = difficulty
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 2.0 or h <= 2.0:
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = int(abs(preview_seed.hash()))

	# Dunkler nordischer Sturm- und Mondhimmel, fein nach Schwierigkeit getoent
	var sky_top := Color("#0B1621")
	var sky_bottom := Color("#1E3345")
	match preview_difficulty:
		"Sanft":
			sky_top = Color("#102233")
			sky_bottom = Color("#2C495E")
		"Hart":
			sky_top = Color("#0D151E")
			sky_bottom = Color("#233240")
		"Umbrakar":
			sky_top = Color("#070B10")
			sky_bottom = Color("#1B212A")

	draw_rect(Rect2(0.0, 0.0, w, h * 0.56), sky_top, true)
	draw_rect(Rect2(0.0, h * 0.56, w, h * 0.44), sky_bottom, true)
	# Dezenter Mondschimmer
	draw_circle(Vector2(w * rng.randf_range(0.18, 0.78), h * 0.28), 6.5, Color(0.84, 0.91, 0.97, 0.55))

	# 3-4 deterministische dunkle Gebirgs-Silhouetten
	var peak_count := rng.randi_range(3, 4)
	var spacing := w / float(peak_count)
	for i in peak_count:
		var cx := (float(i) + rng.randf_range(0.28, 0.72)) * spacing
		var peak_h := h * rng.randf_range(0.54, 0.84)
		var base_half := w * rng.randf_range(0.20, 0.30)
		var shade := rng.randf_range(0.88, 1.12)
		var m_col := Color(0.09 * shade, 0.14 * shade, 0.19 * shade)
		var tri := PackedVector2Array([
			Vector2(cx - base_half, h),
			Vector2(cx, h - peak_h),
			Vector2(cx + base_half, h)
		])
		draw_colored_polygon(tri, m_col)
		var snow_edge := PackedVector2Array([
			Vector2(cx, h - peak_h),
			Vector2(cx + base_half * 0.16, h - peak_h * 0.68),
			Vector2(cx - base_half * 0.10, h - peak_h * 0.75)
		])
		draw_colored_polygon(snow_edge, Color(0.68, 0.79, 0.88, 0.28))

	# Dunkler Vordergrund-Kamm
	var hill_pts := PackedVector2Array([Vector2(0.0, h)])
	var steps := 10
	for s in range(steps + 1):
		var x := w * float(s) / float(steps)
		var hill_y := h * rng.randf_range(0.68, 0.84)
		hill_pts.append(Vector2(x, hill_y))
	hill_pts.append(Vector2(w, h))
	draw_colored_polygon(hill_pts, Color("#0C181C"))

	# Wald-Basisstreifen + feine Rahmenkante
	draw_rect(Rect2(0.0, h * 0.82, w, h * 0.18), Color("#071014"), true)
	draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color(0.32, 0.40, 0.48, 0.65), false, 1.0)

	# Dunkles nordisches Kuestenwasser ganz unten (Anspielung auf Flut und Ebbe)
	if rng.randf() > 0.35:
		draw_rect(Rect2(0.0, h * 0.90, w, h * 0.10), Color(0.08, 0.21, 0.29, 0.85), true)

	# 4-7 dunkle Nadelbaeume deterministisch platziert
	var tree_count := rng.randi_range(4, 7)
	for t in tree_count:
		var tx := w * (0.09 + 0.82 * float(t) / float(max(1, tree_count - 1))) + rng.randf_range(-10.0, 10.0)
		var th := h * rng.randf_range(0.32, 0.48)
		var base_y := h * rng.randf_range(0.86, 0.94)
		var tw := th * 0.42
		draw_rect(Rect2(tx - 2.2, base_y - th * 0.26, 4.4, th * 0.30), Color("#1C1612"), true)
		var c1 := PackedVector2Array([
			Vector2(tx - tw, base_y - th * 0.22),
			Vector2(tx, base_y - th * 0.78),
			Vector2(tx + tw, base_y - th * 0.22)
		])
		var c2 := PackedVector2Array([
			Vector2(tx - tw * 0.78, base_y - th * 0.50),
			Vector2(tx, base_y - th),
			Vector2(tx + tw * 0.78, base_y - th * 0.50)
		])
		draw_colored_polygon(c1, Color("#0A1716"))
		draw_colored_polygon(c2, Color("#102421"))

	# Dezenter Stahl-Gold-Rahmen
	draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color("#3A4B5B"), false, 1.0)

	# Kleine Seed-Anzeige unten rechts
	var font: Font = get_theme_default_font()
	if font != null:
		var label_txt := "Seed: %s" % preview_seed
		var fs := 10
		var tw_txt := font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pill := Rect2(w - tw_txt - 14.0, h - 20.0, tw_txt + 10.0, 16.0)
		draw_rect(pill, Color(0.03, 0.055, 0.08, 0.88), true)
		draw_string(font, Vector2(pill.position.x + 5.0, pill.position.y + 12.0), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#C7D8E4"))
