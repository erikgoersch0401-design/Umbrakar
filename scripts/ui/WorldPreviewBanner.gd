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
	custom_minimum_size = Vector2(360, 88)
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

	# Himmel-Farbton leicht nach Schwierigkeit nuanciert (bleibt im blauen Stil)
	var sky_top := Color("#74C2F6")
	var sky_bottom := Color("#A8DCF9")
	match preview_difficulty:
		"Sanft":
			sky_top = Color("#7ECFF8")
			sky_bottom = Color("#BDE8FC")
		"Hart":
			sky_top = Color("#4E8EC2")
			sky_bottom = Color("#87BCE3")
		"Umbrakar":
			sky_top = Color("#24527E")
			sky_bottom = Color("#5886AE")

	draw_rect(Rect2(0.0, 0.0, w, h * 0.55), sky_top, true)
	draw_rect(Rect2(0.0, h * 0.55, w, h * 0.45), sky_bottom, true)

	# 3-5 deterministische Berge aus dem Seed
	var peak_count := rng.randi_range(3, 4)
	var spacing := w / float(peak_count)
	for i in peak_count:
		var cx := (float(i) + rng.randf_range(0.32, 0.68)) * spacing
		var peak_h := h * rng.randf_range(0.55, 0.88)
		var base_half := w * rng.randf_range(0.18, 0.28)
		var shade := rng.randf_range(0.92, 1.08)
		var m_col := Color(0.30 * shade, 0.37 * shade, 0.42 * shade)
		var tri := PackedVector2Array([
			Vector2(cx - base_half, h),
			Vector2(cx, h - peak_h),
			Vector2(cx + base_half, h)
		])
		draw_colored_polygon(tri, m_col)
		# Helle Ostflanke fuer leichte Tiefe
		var snow_edge := PackedVector2Array([
			Vector2(cx, h - peak_h),
			Vector2(cx + base_half * 0.16, h - peak_h * 0.72),
			Vector2(cx - base_half * 0.10, h - peak_h * 0.78)
		])
		draw_colored_polygon(snow_edge, Color(0.84, 0.92, 0.98, 0.42))

	# Vordergrund-Huegel (gruen, leicht seed-abhaengig)
	var hill_pts := PackedVector2Array([Vector2(0.0, h)])
	var steps := 10
	for s in range(steps + 1):
		var x := w * float(s) / float(steps)
		var hill_y := h * rng.randf_range(0.62, 0.78)
		hill_pts.append(Vector2(x, hill_y))
	hill_pts.append(Vector2(w, h))
	draw_colored_polygon(hill_pts, Color("#2E6034"))

	# Wald-Basisstreifen
	draw_rect(Rect2(0.0, h * 0.77, w, h * 0.23), Color("#25532A"), true)

	# Flaches Wasserufer ganz unten (Anspielung auf Flut und Ebbe)
	if rng.randf() > 0.35:
		draw_rect(Rect2(0.0, h * 0.92, w, h * 0.08), Color(0.18, 0.56, 0.80, 0.78), true)

	# 4-7 Nadelbaeume deterministisch platziert
	var tree_count := rng.randi_range(4, 7)
	for t in tree_count:
		var tx := w * (0.09 + 0.82 * float(t) / float(max(1, tree_count - 1))) + rng.randf_range(-10.0, 10.0)
		var th := h * rng.randf_range(0.28, 0.40)
		var base_y := h * rng.randf_range(0.86, 0.92)
		var tw := th * 0.44
		draw_rect(Rect2(tx - 3.5, base_y - th * 0.28, 7.0, th * 0.32), Color("#5D3520"), true)
		var c1 := PackedVector2Array([
			Vector2(tx - tw, base_y - th * 0.22),
			Vector2(tx, base_y - th * 0.78),
			Vector2(tx + tw, base_y - th * 0.22)
		])
		var c2 := PackedVector2Array([
			Vector2(tx - tw * 0.80, base_y - th * 0.50),
			Vector2(tx, base_y - th),
			Vector2(tx + tw * 0.80, base_y - th * 0.50)
		])
		draw_colored_polygon(c1, Color("#154020"))
		draw_colored_polygon(c2, Color("#1C5028"))

	# Dezenter Rahmen
	draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color("#4D7596"), false, 1.5)

	# Kleine Seed-Anzeige unten rechts
	var font: Font = get_theme_default_font()
	if font != null:
		var label_txt := "Seed: %s" % preview_seed
		var fs := 11
		var tw_txt := font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pill := Rect2(w - tw_txt - 16.0, h - 22.0, tw_txt + 12.0, 18.0)
		draw_rect(pill, Color(0.035, 0.10, 0.17, 0.84), true)
		draw_string(font, Vector2(pill.position.x + 6.0, pill.position.y + 13.0), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#E6F4FF"))
