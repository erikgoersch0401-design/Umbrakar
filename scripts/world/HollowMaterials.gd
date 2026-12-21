class_name HollowMaterials
extends RefCounted

## Prozedurale PBR-Material- und Textur-Bibliothek fuer Umbrakar: Hollow (v0.5.0).
## Erzeugt nahtlos kachelbare 256x256 Albedo- und Normal-Maps MIT Mipmaps im Code
## (kein Moire, kein UV-Strecken an Haengen, keine externen Assets kopiert).

const TEX_SIZE := 128

static var _initialized: bool = false
static var _terrain_mat: ShaderMaterial = null
static var _water_mat: ShaderMaterial = null
static var _foliage_mat: ShaderMaterial = null
static var _grass_mat: ShaderMaterial = null

static var _tex_grass: ImageTexture = null
static var _tex_earth: ImageTexture = null
static var _tex_sand: ImageTexture = null
static var _tex_rock: ImageTexture = null
static var _tex_snow: ImageTexture = null
static var _tex_rock_normal: ImageTexture = null
static var _tex_water_n1: ImageTexture = null
static var _tex_water_n2: ImageTexture = null


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_generate_textures()

	var t_shader := load("res://shaders/hollow_terrain.gdshader") as Shader
	_terrain_mat = ShaderMaterial.new()
	_terrain_mat.shader = t_shader
	_terrain_mat.set_shader_parameter("tex_grass", _tex_grass)
	_terrain_mat.set_shader_parameter("tex_earth", _tex_earth)
	_terrain_mat.set_shader_parameter("tex_sand", _tex_sand)
	_terrain_mat.set_shader_parameter("tex_rock", _tex_rock)
	_terrain_mat.set_shader_parameter("tex_snow", _tex_snow)
	_terrain_mat.set_shader_parameter("tex_rock_normal", _tex_rock_normal)
	_terrain_mat.set_shader_parameter("u_water_level", 64.0)
	_terrain_mat.set_shader_parameter("u_snow_line", 108.0)
	_terrain_mat.set_shader_parameter("u_rain_wetness", 0.0)
	_terrain_mat.set_shader_parameter("u_triplanar_scale", 0.14)

	var w_shader := load("res://shaders/hollow_water.gdshader") as Shader
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = w_shader
	_water_mat.set_shader_parameter("tex_normal_a", _tex_water_n1)
	_water_mat.set_shader_parameter("tex_normal_b", _tex_water_n2)
	_water_mat.set_shader_parameter("u_wind_strength", 0.35)

	var f_shader := load("res://shaders/hollow_foliage.gdshader") as Shader
	_foliage_mat = ShaderMaterial.new()
	_foliage_mat.shader = f_shader
	_foliage_mat.set_shader_parameter("u_wind_strength", 0.35)
	_foliage_mat.set_shader_parameter("u_rain_wetness", 0.0)
	_foliage_mat.set_shader_parameter("u_sway_scale", 0.16)
	_foliage_mat.set_shader_parameter("u_height_bias", 2.2)

	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = f_shader
	_grass_mat.set_shader_parameter("u_wind_strength", 0.35)
	_grass_mat.set_shader_parameter("u_rain_wetness", 0.0)
	_grass_mat.set_shader_parameter("u_sway_scale", 0.22)
	_grass_mat.set_shader_parameter("u_height_bias", 0.05)


static func get_terrain_material() -> ShaderMaterial:
	ensure_initialized()
	return _terrain_mat


static func get_water_material() -> ShaderMaterial:
	ensure_initialized()
	return _water_mat


static func get_foliage_material() -> ShaderMaterial:
	ensure_initialized()
	return _foliage_mat


static func get_grass_material() -> ShaderMaterial:
	ensure_initialized()
	return _grass_mat


static func set_global_weather_params(wind_strength: float, rain_wetness: float, water_level: float = -999.0) -> void:
	ensure_initialized()
	var w := clampf(wind_strength, 0.0, 1.5)
	var r := clampf(rain_wetness, 0.0, 1.0)
	_terrain_mat.set_shader_parameter("u_rain_wetness", r)
	_water_mat.set_shader_parameter("u_wind_strength", w)
	_foliage_mat.set_shader_parameter("u_wind_strength", w)
	_foliage_mat.set_shader_parameter("u_rain_wetness", r)
	_grass_mat.set_shader_parameter("u_wind_strength", w)
	_grass_mat.set_shader_parameter("u_rain_wetness", r)
	if water_level > -100.0:
		_terrain_mat.set_shader_parameter("u_water_level", water_level)


static func set_water_level(water_level: float) -> void:
	ensure_initialized()
	_terrain_mat.set_shader_parameter("u_water_level", water_level)


static func _make_tileable_noise(seed_val: int, freq: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	n.frequency = freq
	return n


## Nahtlose Torus-Projektion fuer echte kachelbare 2D-Noise-Werte ohne Kanten-Naht.
static func _tile_noise(noise: FastNoiseLite, x: int, y: int, size: int, radius: float) -> float:
	var u := TAU * float(x) / float(size)
	var v := TAU * float(y) / float(size)
	var nx := cos(u) * radius
	var ny := sin(u) * radius
	var nz := cos(v) * radius
	var nw := sin(v) * radius
	return noise.get_noise_3d(nx + nw * 0.45, ny - nz * 0.35, nz + nx * 0.25)


static func _build_normal_from_height(heights: PackedFloat32Array, size: int, strength: float) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		var ym := posmod(y - 1, size)
		var yp := posmod(y + 1, size)
		for x in size:
			var xm := posmod(x - 1, size)
			var xp := posmod(x + 1, size)
			var dx := (heights[y * size + xp] - heights[y * size + xm]) * strength
			var dy := (heights[yp * size + x] - heights[ym * size + x]) * strength
			var n := Vector3(-dx, -dy, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _generate_textures() -> void:
	var sz := TEX_SIZE
	var n_grass := _make_tileable_noise(101, 0.9, 3)
	var n_earth := _make_tileable_noise(202, 1.1, 4)
	var n_sand := _make_tileable_noise(303, 1.4, 3)
	var n_rock := _make_tileable_noise(404, 0.85, 4)
	var n_snow := _make_tileable_noise(505, 0.8, 3)
	var n_w1 := _make_tileable_noise(606, 0.95, 3)
	var n_w2 := _make_tileable_noise(707, 1.25, 3)

	var img_grass := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_earth := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_sand := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_rock := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_snow := Image.create(sz, sz, false, Image.FORMAT_RGBA8)

	var rock_h := PackedFloat32Array()
	var w1_h := PackedFloat32Array()
	var w2_h := PackedFloat32Array()
	rock_h.resize(sz * sz)
	w1_h.resize(sz * sz)
	w2_h.resize(sz * sz)

	for y in sz:
		for x in sz:
			var idx := y * sz + x
			var h_fine := float(((x * 73856093) ^ (y * 19349663)) & 0xFF) / 255.0

			# Gras / Moos (sattes natuerliches Nordisch-Moosgruen)
			var gv := _tile_noise(n_grass, x, y, sz, 2.2) * 0.5 + 0.5
			var g_col := Color("#1E331D").lerp(Color("#365229"), clampf(gv * 0.85 + h_fine * 0.15, 0.0, 1.0))
			if h_fine > 0.88:
				g_col = g_col.lerp(Color("#475E32"), 0.45)
			img_grass.set_pixel(x, y, g_col)

			# Erde / Lehm (dunkler kruemeliger Oberboden + warme Braun-Koernung)
			var ev := _tile_noise(n_earth, x, y, sz, 2.4) * 0.5 + 0.5
			var e_col := Color("#231A12").lerp(Color("#453322"), clampf(ev * 0.78 + h_fine * 0.22, 0.0, 1.0))
			if h_fine > 0.92:
				e_col = e_col.lerp(Color("#5C564E"), 0.55) # kleine Steinchen
			img_earth.set_pixel(x, y, e_col)

			# Sand (feine Koernung + sanfte Windwellen, nicht ueberstrahlt!)
			var ripple := sin(TAU * float(y) / float(sz) * 3.0 + _tile_noise(n_sand, x, y, sz, 1.6) * 2.2) * 0.5 + 0.5
			var sv := clampf(ripple * 0.55 + h_fine * 0.45, 0.0, 1.0)
			var s_col := Color("#625643").lerp(Color("#877860"), sv)
			if h_fine > 0.94:
				s_col = s_col.darkened(0.28)
			img_sand.set_pixel(x, y, s_col)

			# Felsen (geschichteter grauer Klippenfels mit Rissen)
			var rv := _tile_noise(n_rock, x, y, sz, 2.0) * 0.5 + 0.5
			var strata := sin(TAU * float(y) / float(sz) * 4.0 + rv * 3.0) * 0.5 + 0.5
			var rh := clampf(rv * 0.62 + strata * 0.28 + h_fine * 0.10, 0.0, 1.0)
			rock_h[idx] = rh
			var r_col := Color("#2D333A").lerp(Color("#626970"), rh)
			if rv < 0.26:
				r_col = r_col.darkened(0.32)
			img_rock.set_pixel(x, y, r_col)

			# Schnee (kaltweiss ohne Ueberstrahlung)
			var snv := _tile_noise(n_snow, x, y, sz, 1.8) * 0.5 + 0.5
			var sn_col := Color("#AAB8C7").lerp(Color("#CFD9E3"), clampf(snv * 0.78 + h_fine * 0.22, 0.0, 1.0))
			img_snow.set_pixel(x, y, sn_col)

			# Zwei verschiedene Wasser-Hoehenfelder fuer dual-scrolling Normal-Maps (kein Moire!)
			w1_h[idx] = _tile_noise(n_w1, x, y, sz, 2.5) * 0.5 + 0.5
			w2_h[idx] = _tile_noise(n_w2, x, y, sz, 3.1) * 0.5 + 0.5

	img_grass.generate_mipmaps()
	img_earth.generate_mipmaps()
	img_sand.generate_mipmaps()
	img_rock.generate_mipmaps()
	img_snow.generate_mipmaps()

	_tex_grass = ImageTexture.create_from_image(img_grass)
	_tex_earth = ImageTexture.create_from_image(img_earth)
	_tex_sand = ImageTexture.create_from_image(img_sand)
	_tex_rock = ImageTexture.create_from_image(img_rock)
	_tex_snow = ImageTexture.create_from_image(img_snow)
	_tex_rock_normal = _build_normal_from_height(rock_h, sz, 5.2)
	_tex_water_n1 = _build_normal_from_height(w1_h, sz, 3.8)
	_tex_water_n2 = _build_normal_from_height(w2_h, sz, 3.2)
