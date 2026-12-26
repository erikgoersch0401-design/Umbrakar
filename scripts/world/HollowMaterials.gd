class_name HollowMaterials
extends RefCounted

## Echte CC0-PBR-Material- und Alpha-Foliage-Bibliothek fuer Umbrakar: Hollow (v0.6.0).
## Laedt 1K-Fotogrammetrie-Texturen (Poly Haven CC0, siehe assets/LICENSES.md) und
## 512x512 Alpha-Cutout-Vegetationskarten (assets/textures/foliage/) mit Mipmaps.
## Erzeugt weiterhin nahtlose 256x256 Wasser-Normalmaps im Code.

const WATER_TEX_SIZE := 256

static var _initialized: bool = false
static var _terrain_mat: ShaderMaterial = null
static var _distant_terrain_mat: ShaderMaterial = null
static var _water_mat: ShaderMaterial = null
static var _cave_water_mat: ShaderMaterial = null
static var _distant_water_mat: ShaderMaterial = null
static var _dummy_mask_tex: ImageTexture = null
static var _foliage_mat: ShaderMaterial = null
static var _grass_mat: ShaderMaterial = null
static var _bark_dark_mat: StandardMaterial3D = null
static var _bark_light_mat: StandardMaterial3D = null
static var _card_mats: Dictionary = {}
static var _rock_mats: Dictionary = {}

static var _tex_pbr: Dictionary = {}
static var _tex_water_albedo: Texture2D = null
static var _tex_water_n1: Texture2D = null
static var _tex_water_n2: Texture2D = null


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_load_pbr_textures()
	_load_water_textures()

	var dummy_img := Image.create_from_data(1, 1, false, Image.FORMAT_R8, PackedByteArray([0]))
	_dummy_mask_tex = ImageTexture.create_from_image(dummy_img)

	var t_shader := load("res://shaders/hollow_terrain.gdshader") as Shader
	_terrain_mat = ShaderMaterial.new()
	_terrain_mat.shader = t_shader
	_terrain_mat.set_shader_parameter("tex_grass", _tex_pbr["grass_diff"])
	_terrain_mat.set_shader_parameter("tex_grass_nor", _tex_pbr["grass_nor"])
	_terrain_mat.set_shader_parameter("tex_earth", _tex_pbr["earth_diff"])
	_terrain_mat.set_shader_parameter("tex_earth_nor", _tex_pbr["earth_nor"])
	_terrain_mat.set_shader_parameter("tex_sand", _tex_pbr["sand_diff"])
	_terrain_mat.set_shader_parameter("tex_sand_nor", _tex_pbr["sand_nor"])
	_terrain_mat.set_shader_parameter("tex_rock", _tex_pbr["rock_diff"])
	_terrain_mat.set_shader_parameter("tex_rock_nor", _tex_pbr["rock_nor"])
	_terrain_mat.set_shader_parameter("tex_snow", _tex_pbr["snow_diff"])
	_terrain_mat.set_shader_parameter("tex_snow_nor", _tex_pbr["snow_nor"])
	_terrain_mat.set_shader_parameter("u_water_level", 64.0)
	_terrain_mat.set_shader_parameter("u_snow_line", 108.0)
	_terrain_mat.set_shader_parameter("u_rain_wetness", 0.0)
	_terrain_mat.set_shader_parameter("u_triplanar_scale", 0.16)
	_terrain_mat.set_shader_parameter("u_is_distant_terrain", 0.0)
	_terrain_mat.set_shader_parameter("u_loaded_chunk_mask", _dummy_mask_tex)

	_distant_terrain_mat = ShaderMaterial.new()
	_distant_terrain_mat.shader = t_shader
	_distant_terrain_mat.set_shader_parameter("tex_grass", _tex_pbr["grass_diff"])
	_distant_terrain_mat.set_shader_parameter("tex_grass_nor", _tex_pbr["grass_nor"])
	_distant_terrain_mat.set_shader_parameter("tex_earth", _tex_pbr["earth_diff"])
	_distant_terrain_mat.set_shader_parameter("tex_earth_nor", _tex_pbr["earth_nor"])
	_distant_terrain_mat.set_shader_parameter("tex_sand", _tex_pbr["sand_diff"])
	_distant_terrain_mat.set_shader_parameter("tex_sand_nor", _tex_pbr["sand_nor"])
	_distant_terrain_mat.set_shader_parameter("tex_rock", _tex_pbr["rock_diff"])
	_distant_terrain_mat.set_shader_parameter("tex_rock_nor", _tex_pbr["rock_nor"])
	_distant_terrain_mat.set_shader_parameter("tex_snow", _tex_pbr["snow_diff"])
	_distant_terrain_mat.set_shader_parameter("tex_snow_nor", _tex_pbr["snow_nor"])
	_distant_terrain_mat.set_shader_parameter("u_water_level", 64.0)
	_distant_terrain_mat.set_shader_parameter("u_snow_line", 108.0)
	_distant_terrain_mat.set_shader_parameter("u_rain_wetness", 0.0)
	_distant_terrain_mat.set_shader_parameter("u_triplanar_scale", 0.16)
	_distant_terrain_mat.set_shader_parameter("u_is_distant_terrain", 1.0)
	_distant_terrain_mat.set_shader_parameter("u_loaded_chunk_mask", _dummy_mask_tex)

	var w_shader := load("res://shaders/hollow_water.gdshader") as Shader
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = w_shader
	_water_mat.set_shader_parameter("tex_water_albedo", _tex_water_albedo)
	_water_mat.set_shader_parameter("tex_normal_a", _tex_water_n1)
	_water_mat.set_shader_parameter("tex_normal_b", _tex_water_n2)
	_water_mat.set_shader_parameter("u_wind_strength", 0.35)
	_water_mat.set_shader_parameter("u_emissive_boost", 0.0)
	_water_mat.set_shader_parameter("u_is_distant", 0.0)
	_water_mat.set_shader_parameter("u_use_chunk_mask", 0.0)
	_water_mat.set_shader_parameter("u_loaded_chunk_mask", _dummy_mask_tex)

	_cave_water_mat = ShaderMaterial.new()
	_cave_water_mat.shader = w_shader
	_cave_water_mat.set_shader_parameter("tex_water_albedo", _tex_water_albedo)
	_cave_water_mat.set_shader_parameter("tex_normal_a", _tex_water_n1)
	_cave_water_mat.set_shader_parameter("tex_normal_b", _tex_water_n2)
	_cave_water_mat.set_shader_parameter("u_shallow_color", Color(0.08, 0.56, 0.66))
	_cave_water_mat.set_shader_parameter("u_deep_color", Color(0.02, 0.18, 0.32))
	_cave_water_mat.set_shader_parameter("u_sky_reflect", Color(0.18, 0.42, 0.52))
	_cave_water_mat.set_shader_parameter("u_wind_strength", 0.12)
	_cave_water_mat.set_shader_parameter("u_emissive_boost", 0.42)
	_cave_water_mat.set_shader_parameter("u_is_distant", 0.0)
	_cave_water_mat.set_shader_parameter("u_use_chunk_mask", 0.0)
	_cave_water_mat.set_shader_parameter("u_loaded_chunk_mask", _dummy_mask_tex)

	_distant_water_mat = ShaderMaterial.new()
	_distant_water_mat.shader = w_shader
	_distant_water_mat.set_shader_parameter("tex_water_albedo", _tex_water_albedo)
	_distant_water_mat.set_shader_parameter("tex_normal_a", _tex_water_n1)
	_distant_water_mat.set_shader_parameter("tex_normal_b", _tex_water_n2)
	_distant_water_mat.set_shader_parameter("u_wind_strength", 0.35)
	_distant_water_mat.set_shader_parameter("u_is_distant", 1.0)
	_distant_water_mat.set_shader_parameter("u_use_chunk_mask", 0.0)
	_distant_water_mat.set_shader_parameter("u_loaded_chunk_mask", _dummy_mask_tex)

	var f_shader := load("res://shaders/hollow_foliage.gdshader") as Shader
	_foliage_mat = ShaderMaterial.new()
	_foliage_mat.shader = f_shader
	_foliage_mat.set_shader_parameter("u_wind_strength", 0.35)
	_foliage_mat.set_shader_parameter("u_rain_wetness", 0.0)
	_foliage_mat.set_shader_parameter("u_sway_scale", 0.14)
	_foliage_mat.set_shader_parameter("u_height_bias", 2.2)

	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = f_shader
	_grass_mat.set_shader_parameter("u_wind_strength", 0.35)
	_grass_mat.set_shader_parameter("u_rain_wetness", 0.0)
	_grass_mat.set_shader_parameter("u_sway_scale", 0.20)
	_grass_mat.set_shader_parameter("u_height_bias", 0.05)

	_bark_dark_mat = _build_bark_material("bark_dark", Color(0.84, 0.78, 0.72), 0.92)
	_bark_light_mat = _build_bark_material("bark_light", Color(1.06, 1.05, 1.02), 0.88)


static func get_terrain_material() -> ShaderMaterial:
	ensure_initialized()
	return _terrain_mat


static func get_distant_terrain_material() -> ShaderMaterial:
	ensure_initialized()
	return _distant_terrain_mat


static func get_water_material() -> ShaderMaterial:
	ensure_initialized()
	return _water_mat


static func get_cave_water_material() -> ShaderMaterial:
	ensure_initialized()
	return _cave_water_mat


static func get_distant_water_material() -> ShaderMaterial:
	ensure_initialized()
	return _distant_water_mat


static func get_foliage_material() -> ShaderMaterial:
	ensure_initialized()
	return _foliage_mat


static func get_grass_material() -> ShaderMaterial:
	ensure_initialized()
	return _grass_mat


static func get_bark_material(light_bark: bool = false) -> StandardMaterial3D:
	ensure_initialized()
	return _bark_light_mat if light_bark else _bark_dark_mat


static func get_foliage_card_material(card_key: String, tint: Color = Color.WHITE, sway_scale: float = 0.14, height_bias: float = 1.6) -> ShaderMaterial:
	ensure_initialized()
	var safe_key := card_key
	var tex_path := "res://assets/textures/foliage/%s.png" % safe_key
	if not ResourceLoader.exists(tex_path):
		push_warning("HollowMaterials: Fehlende Blatt-Textur '%s' -> Fallback auf 'oak_leaves'" % safe_key)
		safe_key = "oak_leaves"
		tex_path = "res://assets/textures/foliage/oak_leaves.png"
	var cache_key := "%s_%.2f_%.2f_%s" % [safe_key, sway_scale, height_bias, tint.to_html(false)]
	if _card_mats.has(cache_key):
		return _card_mats[cache_key]
	var tex := _load_tex(tex_path, true)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/hollow_foliage_card.gdshader") as Shader
	mat.set_shader_parameter("tex_albedo", tex)
	mat.set_shader_parameter("u_tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("u_wind_strength", 0.35)
	mat.set_shader_parameter("u_rain_wetness", 0.0)
	mat.set_shader_parameter("u_sway_scale", sway_scale)
	mat.set_shader_parameter("u_height_bias", height_bias)
	mat.set_shader_parameter("u_alpha_cut", 0.40)
	_card_mats[cache_key] = mat
	return mat


static func get_rock_material(rock_type: String) -> ShaderMaterial:
	ensure_initialized()
	if _rock_mats.has(rock_type):
		return _rock_mats[rock_type]
	var base := "rock"
	var tint := Color(0.86, 0.88, 0.90)
	var moss := 0.50
	var rough := 0.90
	var scale := 0.42
	var em_col := Color(0.0, 0.0, 0.0)
	var em_str := 0.0
	match rock_type:
		"felsen":
			base = "rock"; tint = Color(0.54, 0.57, 0.62); moss = 0.55; rough = 0.92; scale = 0.86
		"granit":
			base = "rock"; tint = Color(0.68, 0.69, 0.70); moss = 0.34; rough = 0.90; scale = 0.96
		"basalt":
			base = "basalt"; tint = Color(1.45, 1.52, 1.62); moss = 0.22; rough = 0.88; scale = 0.88
		"sandstein":
			base = "sandstone"; tint = Color(0.72, 0.58, 0.44); moss = 0.14; rough = 0.93; scale = 0.78
		"kalkstein":
			base = "rock"; tint = Color(0.84, 0.83, 0.78); moss = 0.38; rough = 0.92; scale = 0.92
		"schiefer":
			base = "basalt"; tint = Color(1.60, 1.72, 1.88); moss = 0.46; rough = 0.86; scale = 1.02
		"flusskiesel":
			base = "rock"; tint = Color(0.58, 0.60, 0.62); moss = 0.10; rough = 0.82; scale = 1.12
		"nachtglanz":
			base = "basalt"; tint = Color(1.38, 1.48, 1.72); moss = 0.08; rough = 0.82; scale = 0.92
			em_col = Color(0.18, 0.74, 1.0); em_str = 1.85
		"glutader":
			base = "basalt"; tint = Color(1.42, 1.28, 1.22); moss = 0.05; rough = 0.84; scale = 0.92
			em_col = Color(1.0, 0.40, 0.10); em_str = 1.95
		_:
			pass
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/hollow_rock.gdshader") as Shader
	mat.set_shader_parameter("tex_albedo", _tex_pbr[base + "_diff"])
	mat.set_shader_parameter("tex_normal", _tex_pbr[base + "_nor"])
	mat.set_shader_parameter("tex_rough", _tex_pbr[base + "_rough"])
	mat.set_shader_parameter("tex_moss", _tex_pbr["grass_diff"])
	mat.set_shader_parameter("u_tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("u_triplanar_scale", scale)
	mat.set_shader_parameter("u_moss_amount", moss)
	mat.set_shader_parameter("u_base_roughness", rough)
	mat.set_shader_parameter("u_rain_wetness", 0.0)
	mat.set_shader_parameter("u_emissive_color", Vector3(em_col.r, em_col.g, em_col.b))
	mat.set_shader_parameter("u_emissive_strength", em_str)
	_rock_mats[rock_type] = mat
	return mat


static var _inst_rock_mat: ShaderMaterial = null
static var _simple_mats: Dictionary = {}


static func get_instanced_rock_material() -> ShaderMaterial:
	ensure_initialized()
	if _inst_rock_mat != null:
		return _inst_rock_mat
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/hollow_rock.gdshader") as Shader
	mat.set_shader_parameter("tex_albedo", _tex_pbr["rock_diff"])
	mat.set_shader_parameter("tex_normal", _tex_pbr["rock_nor"])
	mat.set_shader_parameter("tex_rough", _tex_pbr["rock_rough"])
	mat.set_shader_parameter("tex_moss", _tex_pbr["grass_diff"])
	mat.set_shader_parameter("u_tint", Vector3(1.0, 1.0, 1.0))
	mat.set_shader_parameter("u_triplanar_scale", 0.88)
	mat.set_shader_parameter("u_moss_amount", 0.42)
	mat.set_shader_parameter("u_base_roughness", 0.88)
	mat.set_shader_parameter("u_rain_wetness", 0.0)
	mat.set_shader_parameter("u_emissive_color", Vector3(0.0, 0.0, 0.0))
	mat.set_shader_parameter("u_emissive_strength", 0.0)
	_inst_rock_mat = mat
	return mat


static func get_cached_standard_material(key: String, albedo: Color, rough: float, metallic: float = 0.0, emissive: Color = Color.BLACK, em_energy: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	if _simple_mats.has(key):
		return _simple_mats[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(albedo.r, albedo.g, albedo.b, alpha)
	mat.roughness = rough
	mat.metallic = metallic
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha < 0.99:
		# Kein unsortiertes TRANSPARENCY_ALPHA auf MultiMeshInstance3D (verhindert Z-Sortier-Flackern bei Glimmer-Glasbaeumen!)
		mat.albedo_color = Color(albedo.r, albedo.g, albedo.b, 1.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.85
		mat.clearcoat_roughness = 0.14
		mat.rim_enabled = true
		mat.rim = 0.52
		mat.rim_tint = 0.65
	if em_energy > 0.01:
		mat.emission_enabled = true
		mat.emission = emissive
		mat.emission_energy_multiplier = em_energy
	_simple_mats[key] = mat
	return mat


static func set_global_weather_params(wind_strength: float, rain_wetness: float, water_level: float = -999.0) -> void:
	ensure_initialized()
	var w := clampf(wind_strength, 0.0, 1.5)
	var r := clampf(rain_wetness, 0.0, 1.0)
	_terrain_mat.set_shader_parameter("u_rain_wetness", r)
	if _distant_terrain_mat != null:
		_distant_terrain_mat.set_shader_parameter("u_rain_wetness", r)
	_water_mat.set_shader_parameter("u_wind_strength", w)
	_distant_water_mat.set_shader_parameter("u_wind_strength", w)
	_foliage_mat.set_shader_parameter("u_wind_strength", w)
	_foliage_mat.set_shader_parameter("u_rain_wetness", r)
	_grass_mat.set_shader_parameter("u_wind_strength", w)
	_grass_mat.set_shader_parameter("u_rain_wetness", r)
	for cm in _card_mats.values():
		var m := cm as ShaderMaterial
		if m != null:
			m.set_shader_parameter("u_wind_strength", w)
			m.set_shader_parameter("u_rain_wetness", r)
	for rm in _rock_mats.values():
		var m := rm as ShaderMaterial
		if m != null:
			m.set_shader_parameter("u_rain_wetness", r)
	if _inst_rock_mat != null:
		_inst_rock_mat.set_shader_parameter("u_rain_wetness", r)
	if water_level > -100.0:
		_terrain_mat.set_shader_parameter("u_water_level", water_level)
		if _distant_terrain_mat != null:
			_distant_terrain_mat.set_shader_parameter("u_water_level", water_level)


static func set_water_level(water_level: float) -> void:
	ensure_initialized()
	_terrain_mat.set_shader_parameter("u_water_level", water_level)
	if _distant_terrain_mat != null:
		_distant_terrain_mat.set_shader_parameter("u_water_level", water_level)


static func set_water_sky_reflect(col: Color) -> void:
	if not _initialized:
		return
	if _water_mat != null:
		_water_mat.set_shader_parameter("u_sky_reflect", col)
	if _distant_water_mat != null:
		_distant_water_mat.set_shader_parameter("u_sky_reflect", col)


static func has_pbr_textures_loaded() -> bool:
	ensure_initialized()
	return _tex_pbr.size() >= 27 and _tex_pbr.get("rock_diff", null) != null


static func _build_bark_material(prefix: String, tint: Color, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = _tex_pbr[prefix + "_diff"]
	mat.normal_enabled = true
	mat.normal_texture = _tex_pbr[prefix + "_nor"]
	mat.normal_scale = 1.25
	mat.roughness = rough
	mat.roughness_texture = _tex_pbr[prefix + "_rough"]
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_scale = Vector3(1.5, 3.0, 1.0)
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	return mat


static func _load_tex(res_path: String, generate_mipmaps: bool = true) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			return loaded
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			if generate_mipmaps:
				img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	# Minimal Fallback damit kein Crash entsteht
	var fallback := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	fallback.fill(Color(0.5, 0.5, 0.5, 1.0))
	return ImageTexture.create_from_image(fallback)


static func _load_pbr_textures() -> void:
	var sets := ["grass", "earth", "sand", "rock", "basalt", "sandstone", "snow", "bark_dark", "bark_light"]
	var maps := ["diff", "nor", "rough"]
	for s in sets:
		for m in maps:
			var key := "%s_%s" % [s, m]
			_tex_pbr[key] = _load_tex("res://assets/textures/pbr/%s.jpg" % key, true)


static func _make_tileable_noise(seed_val: int, freq: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	n.frequency = freq
	return n


static func _tile_noise(noise: FastNoiseLite, x: int, y: int, size: int, radius: float) -> float:
	var u := TAU * float(x) / float(size)
	var v := TAU * float(y) / float(size)
	var nx := cos(u) * radius
	var ny := sin(u) * radius
	var nz := cos(v) * radius + sin(v) * radius * 0.5
	return noise.get_noise_3d(nx, ny, nz) * 0.5 + 0.5


static func _build_normal_from_heights(hmap: PackedFloat32Array, size: int, strength: float) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		var ym := (y - 1 + size) % size
		var yp := (y + 1) % size
		for x in size:
			var xm := (x - 1 + size) % size
			var xp := (x + 1) % size
			var dx := (hmap[y * size + xp] - hmap[y * size + xm]) * strength
			var dy := (hmap[yp * size + x] - hmap[ym * size + x]) * strength
			var n := Vector3(-dx, -dy, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _load_water_textures() -> void:
	var alb_path := "res://assets/textures/water/water_surface_albedo.png"
	var n1_path := "res://assets/textures/water/water_normal_primary.png"
	var n2_path := "res://assets/textures/water/water_normal_detail.png"
	if FileAccess.file_exists(ProjectSettings.globalize_path(alb_path)) and FileAccess.file_exists(ProjectSettings.globalize_path(n1_path)) and FileAccess.file_exists(ProjectSettings.globalize_path(n2_path)):
		_tex_water_albedo = _load_tex(alb_path, true)
		_tex_water_n1 = _load_tex(n1_path, true)
		_tex_water_n2 = _load_tex(n2_path, true)
		return
	_generate_water_normals()
	var fallback := Image.create(8, 8, false, Image.FORMAT_RGB8)
	fallback.fill(Color(0.08, 0.28, 0.34))
	_tex_water_albedo = ImageTexture.create_from_image(fallback)


static func _generate_water_normals() -> void:
	var w1 := _make_tileable_noise(401, 0.34, 4)
	var w2 := _make_tileable_noise(502, 0.48, 3)
	var wh1 := PackedFloat32Array(); wh1.resize(WATER_TEX_SIZE * WATER_TEX_SIZE)
	var wh2 := PackedFloat32Array(); wh2.resize(WATER_TEX_SIZE * WATER_TEX_SIZE)
	for y in WATER_TEX_SIZE:
		for x in WATER_TEX_SIZE:
			var idx := y * WATER_TEX_SIZE + x
			wh1[idx] = _tile_noise(w1, x, y, WATER_TEX_SIZE, 2.2)
			wh2[idx] = _tile_noise(w2, x, y, WATER_TEX_SIZE, 2.6)
	_tex_water_n1 = _build_normal_from_heights(wh1, WATER_TEX_SIZE, 5.2)
	_tex_water_n2 = _build_normal_from_heights(wh2, WATER_TEX_SIZE, 4.4)
