extends Control

## Dunkler nordischer Survival-Hintergrund mit Live-Lagerfeuer-Flackern,
## aufsteigenden Funken (Embers) und weichen Meeresnebel-Schwaden (v0.9.0).
## Nutzt echte GradientTexture2D (radial & linear) fuer komplett band- und kantenfreie Uebergaenge.

const BACKDROP_PATH := "res://assets/ui/main_menu_backdrop.png"
const FIRE_POS_NORM := Vector2(0.8522, 0.7399)
const EMBER_COUNT := 28

var _backdrop_tex: Texture2D = null
var _fire_glow_tex: GradientTexture2D = null
var _mist_tex: GradientTexture2D = null
var _left_vignette_tex: GradientTexture2D = null
var _bottom_vignette_tex: GradientTexture2D = null
var _time: float = 0.0
var _embers: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 20261221
	if ResourceLoader.exists(BACKDROP_PATH):
		_backdrop_tex = load(BACKDROP_PATH) as Texture2D
	_build_smooth_gradients()
	for i in EMBER_COUNT:
		_embers.append(_make_ember(true))
	resized.connect(queue_redraw)
	set_process(true)


func _build_smooth_gradients() -> void:
	# Weicher radialer Lagerfeuer-Schein (keine harten Ellipsenkanten!)
	var fg := Gradient.new()
	fg.offsets = PackedFloat32Array([0.0, 0.18, 0.45, 0.74, 1.0])
	fg.colors = PackedColorArray([
		Color(1.0, 0.86, 0.42, 0.50),
		Color(1.0, 0.56, 0.14, 0.30),
		Color(0.95, 0.36, 0.07, 0.13),
		Color(0.75, 0.22, 0.04, 0.03),
		Color(0.50, 0.12, 0.02, 0.0)
	])
	_fire_glow_tex = GradientTexture2D.new()
	_fire_glow_tex.gradient = fg
	_fire_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_fire_glow_tex.fill_from = Vector2(0.5, 0.5)
	_fire_glow_tex.fill_to = Vector2(1.0, 0.5)
	_fire_glow_tex.width = 256
	_fire_glow_tex.height = 256

	# Weiche Meeresnebel-Wolke
	var mg := Gradient.new()
	mg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	mg.colors = PackedColorArray([
		Color(0.68, 0.78, 0.88, 0.075),
		Color(0.60, 0.72, 0.82, 0.030),
		Color(0.55, 0.68, 0.78, 0.0)
	])
	_mist_tex = GradientTexture2D.new()
	_mist_tex.gradient = mg
	_mist_tex.fill = GradientTexture2D.FILL_RADIAL
	_mist_tex.fill_from = Vector2(0.5, 0.5)
	_mist_tex.fill_to = Vector2(1.0, 0.5)
	_mist_tex.width = 192
	_mist_tex.height = 128

	# Bandfreie linke Abdunklung fuer Sidebar & Weltkarte
	var lg := Gradient.new()
	lg.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	lg.colors = PackedColorArray([
		Color(0.015, 0.030, 0.048, 0.62),
		Color(0.015, 0.030, 0.048, 0.34),
		Color(0.015, 0.030, 0.048, 0.10),
		Color(0.015, 0.030, 0.048, 0.0)
	])
	_left_vignette_tex = GradientTexture2D.new()
	_left_vignette_tex.gradient = lg
	_left_vignette_tex.fill = GradientTexture2D.FILL_LINEAR
	_left_vignette_tex.fill_from = Vector2(0.0, 0.5)
	_left_vignette_tex.fill_to = Vector2(1.0, 0.5)
	_left_vignette_tex.width = 256
	_left_vignette_tex.height = 4

	# Bandfreie untere Abdunklung fuer Statusleiste
	var bg := Gradient.new()
	bg.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	bg.colors = PackedColorArray([
		Color(0.012, 0.022, 0.036, 0.0),
		Color(0.012, 0.022, 0.036, 0.24),
		Color(0.012, 0.022, 0.036, 0.56)
	])
	_bottom_vignette_tex = GradientTexture2D.new()
	_bottom_vignette_tex.gradient = bg
	_bottom_vignette_tex.fill = GradientTexture2D.FILL_LINEAR
	_bottom_vignette_tex.fill_from = Vector2(0.5, 0.0)
	_bottom_vignette_tex.fill_to = Vector2(0.5, 1.0)
	_bottom_vignette_tex.width = 4
	_bottom_vignette_tex.height = 128


func _make_ember(random_life: bool) -> Dictionary:
	return {
		"ox": _rng.randf_range(-0.018, 0.018),
		"y": _rng.randf_range(0.0, 0.28) if random_life else 0.0,
		"speed": _rng.randf_range(0.030, 0.082),
		"sway_freq": _rng.randf_range(1.6, 3.6),
		"sway_amp": _rng.randf_range(0.004, 0.018),
		"phase": _rng.randf_range(0.0, TAU),
		"size": _rng.randf_range(1.2, 2.8),
		"max_y": _rng.randf_range(0.17, 0.34)
	}


func _process(delta: float) -> void:
	_time += delta
	for i in _embers.size():
		var e: Dictionary = _embers[i]
		e["y"] = float(e["y"]) + float(e["speed"]) * delta
		if float(e["y"]) > float(e["max_y"]):
			_embers[i] = _make_ember(false)
	queue_redraw()


func _get_cover_rect(tex_size: Vector2, view_size: Vector2, zoom: float) -> Rect2:
	var tx := maxf(1.0, tex_size.x)
	var ty := maxf(1.0, tex_size.y)
	var scale_f := maxf(view_size.x / tx, view_size.y / ty) * zoom
	var rw := tx * scale_f
	var rh := ty * scale_f
	var rx := (view_size.x - rw) * 0.5
	var ry := (view_size.y - rh) * 0.5
	return Rect2(rx, ry, rw, rh)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return

	var zoom := 1.015 + sin(_time * 0.22) * 0.008
	var draw_rect_img := Rect2(0.0, 0.0, w, h)
	if _backdrop_tex != null:
		draw_rect_img = _get_cover_rect(_backdrop_tex.get_size(), size, zoom)
		draw_texture_rect(_backdrop_tex, draw_rect_img, false)
	else:
		_draw_procedural_fallback(w, h)

	# Bandfreie linke & untere Vignette
	if _left_vignette_tex != null:
		draw_texture_rect(_left_vignette_tex, Rect2(0.0, 0.0, w * 0.62, h), false)
	if _bottom_vignette_tex != null:
		draw_texture_rect(_bottom_vignette_tex, Rect2(0.0, h * 0.72, w, h * 0.28), false)

	# Zwei weich driftende Meeresnebel-Baender
	if _mist_tex != null:
		for m_idx in 2:
			var drift := fmod(_time * (14.0 + float(m_idx) * 8.0) + float(m_idx) * w * 0.52, w * 1.6) - w * 0.30
			var my := h * (0.62 + float(m_idx) * 0.11)
			var mw := w * (0.58 + float(m_idx) * 0.14)
			var mh := h * 0.22
			draw_texture_rect(_mist_tex, Rect2(drift - mw * 0.5, my - mh * 0.5, mw, mh), false)

	# Live-Lagerfeuer-Leuchten (weiche radiale GradientTexture2D!) + aufsteigende Glutfunken
	var fire_pt := draw_rect_img.position + Vector2(
		draw_rect_img.size.x * FIRE_POS_NORM.x,
		draw_rect_img.size.y * FIRE_POS_NORM.y
	)
	var flicker := 0.88 + sin(_time * 7.8) * 0.08 + sin(_time * 17.3 + 1.2) * 0.04
	var glow_sz := maxf(240.0, minf(w, h) * 0.54) * (0.96 + flicker * 0.05)
	if _fire_glow_tex != null:
		draw_texture_rect(
			_fire_glow_tex,
			Rect2(fire_pt.x - glow_sz * 0.5, fire_pt.y - glow_sz * 0.52, glow_sz, glow_sz * 0.88),
			false,
			Color(1.0, 1.0, 1.0, clampf(0.86 * flicker, 0.5, 1.0))
		)

	for e in _embers:
		var prog := clampf(float(e["y"]) / maxf(0.05, float(e["max_y"])), 0.0, 1.0)
		var sway := sin(_time * float(e["sway_freq"]) + float(e["phase"])) * float(e["sway_amp"])
		var ex := fire_pt.x + (float(e["ox"]) + sway) * draw_rect_img.size.x
		var ey := fire_pt.y - float(e["y"]) * draw_rect_img.size.y
		var alpha := sin(prog * PI) * 0.90 * flicker
		var col := Color(1.0, lerpf(0.86, 0.34, prog), lerpf(0.34, 0.08, prog), alpha)
		draw_circle(Vector2(ex, ey), float(e["size"]), col)


func _draw_procedural_fallback(w: float, h: float) -> void:
	draw_rect(Rect2(0.0, 0.0, w, h), Color("#0B1620"), true)
