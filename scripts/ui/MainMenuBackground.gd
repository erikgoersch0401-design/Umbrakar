extends Control

## Atmosphärischer Blau-/Dunkelwald-Berghintergrund im Umbrakar-Stil.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return

	# Vertikaler blauer Himmel-zu-Nacht-Gradient
	var top_col := Color("#1B5287")
	var mid_col := Color("#0E3256")
	var bot_col := Color("#061722")
	var bands := 32
	for i in bands:
		var t0 := float(i) / float(bands)
		var t1 := float(i + 1) / float(bands)
		var c := top_col.lerp(mid_col, t0 * 1.45) if t0 < 0.65 else mid_col.lerp(bot_col, (t0 - 0.65) / 0.35)
		draw_rect(Rect2(0.0, t0 * h, w, (t1 - t0) * h + 1.5), c, true)

	# Ferne schattige Berge (hinten)
	var far_poly := PackedVector2Array([
		Vector2(0.0, h),
		Vector2(0.0, h * 0.72),
		Vector2(w * 0.14, h * 0.56),
		Vector2(w * 0.28, h * 0.67),
		Vector2(w * 0.43, h * 0.49),
		Vector2(w * 0.56, h * 0.66),
		Vector2(w * 0.72, h * 0.52),
		Vector2(w * 0.87, h * 0.64),
		Vector2(w, h * 0.50),
		Vector2(w, h)
	])
	draw_colored_polygon(far_poly, Color("#0E2A3D"))

	# Mittlere dunkle Bergflanken (dunkelblau-gruen)
	var mid_poly := PackedVector2Array([
		Vector2(0.0, h),
		Vector2(0.0, h * 0.84),
		Vector2(w * 0.18, h * 0.60),
		Vector2(w * 0.36, h * 0.78),
		Vector2(w * 0.53, h * 0.59),
		Vector2(w * 0.66, h * 0.77),
		Vector2(w * 0.83, h * 0.62),
		Vector2(w, h * 0.51),
		Vector2(w, h)
	])
	draw_colored_polygon(mid_poly, Color("#0B2428"))

	# Vordergrund-Silhouetten (dunkelster Wald-Grund)
	var front_poly := PackedVector2Array([
		Vector2(0.0, h),
		Vector2(0.0, h * 0.86),
		Vector2(w * 0.10, h * 0.74),
		Vector2(w * 0.24, h * 0.86),
		Vector2(w * 0.52, h * 0.84),
		Vector2(w * 0.76, h * 0.85),
		Vector2(w * 0.91, h * 0.70),
		Vector2(w, h * 0.79),
		Vector2(w, h)
	])
	draw_colored_polygon(front_poly, Color("#051714"))

	# Dezente Nebel-Vignette am unteren Rand fuer klare Lesbarkeit des Beenden-Buttons
	draw_rect(Rect2(0.0, h * 0.86, w, h * 0.14), Color(0.015, 0.06, 0.055, 0.72), true)
