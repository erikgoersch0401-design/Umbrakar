class_name HollowMaterials
extends RefCounted

## Echte CC0-PBR-Material- und Alpha-Foliage-Bibliothek fuer Umbrakar: Hollow (v0.6.0).
## Laedt 1K-Fotogrammetrie-Texturen (Poly Haven CC0, siehe assets/LICENSES.md) und
## 512x512 Alpha-Cutout-Vegetationskarten (assets/textures/foliage/) mit Mipmaps.
## Erzeugt weiterhin nahtlose 256x256 Wasser-Normalmaps im Code.

const WATER_TEX_SIZE := 256
const BIOME_MAP_SIZE := 64
const BIOME_MAP_NEAR_CELL_M := 10.0
const BIOME_MAP_FAR_CELL_M := 80.0

# 17 Schichten (0 = Wiesen & Hochland aus pbr/grass_*, 1..16 = 16 neue 1K-PBR-Boeden aus biome_grounds/)
const BIOME_GROUND_KEYS: Array[String] = [
	"plains_grass",
	"fichtenwald",
	"buchenwald",
	"zwergenwald",
	"bergwiese",
	"frosttundra",
	"schnee_sauber",
	"gebirge_fels",
	"naturstrand_kiesel",
	"steppe_savanne",
	"sandgebirge",
	"glimmerstrand",
	"glimmer_hain",
	"futuro_sektor",
	"aschensaum",
	"ascheforst",
	"feuerhoehle_basalt",
]

# 4 Emissive-Schichten (0..3) in _biome_emis_arr
const BIOME_EMIS_KEYS: Array[String] = [
	"glimmer_hain",
	"futuro_sektor",
	"ascheforst",
	"feuerhoehle_basalt",
]

static var _initialized: bool = false
static var _terrain_mat: ShaderMaterial = null
static var _distant_terrain_mat: ShaderMaterial = null
static var _horizon_terrain_mat: ShaderMaterial = null
static var _water_mat: ShaderMaterial = null
static var _cave_water_mat: ShaderMaterial = null
static var _well_water_mat: ShaderMaterial = null
static var _distant_water_mat: ShaderMaterial = null
static var _region_water_mat: ShaderMaterial = null
static var _dummy_mask_tex: ImageTexture = null
static var _foliage_mat: ShaderMaterial = null
static var _grass_mat: ShaderMaterial = null
static var _bark_dark_mat: StandardMaterial3D = null
static var _bark_light_mat: StandardMaterial3D = null
static var _bark_birch_mat: StandardMaterial3D = null
static var _bark_pine_mat: StandardMaterial3D = null
static var _bark_dead_mat: StandardMaterial3D = null
static var _card_mats: Dictionary = {}
static var _rock_mats: Dictionary = {}
static var _last_sun_dir := Vector3(0.3, 0.6, -0.7)
static var _last_dusk_factor: float = 0.0

static var _tex_pbr: Dictionary = {}
static var _mip_tex_cache: Dictionary = {}
static var _biome_diff_arr: Texture2DArray = null
static var _biome_nor_arr: Texture2DArray = null
static var _biome_rough_arr: Texture2DArray = null
static var _biome_emis_arr: Texture2DArray = null
static var _biome_arrays_ok: bool = false
static var _biome_map_near_img: Image = null
static var _biome_map_near_tex: ImageTexture = null
static var _biome_map_far_img: Image = null
static var _biome_map_far_tex: ImageTexture = null
static var _last_biome_center := Vector2(1e9, 1e9)
static var _bmap_mutex: Mutex = null
static var _bmap_task_id: int = -1
static var _bmap_generation: int = 0
static var _bmap_has_pending_result: bool = false
static var _bmap_pending_gen: int = 0
static var _bmap_pending_near_img: Image = null
static var _bmap_pending_far_img: Image = null
static var _bmap_pending_near_origin := Vector2.ZERO
static var _bmap_pending_far_origin := Vector2.ZERO
static var _bmap_has_queued: bool = false
static var _bmap_queued_center := Vector3.ZERO
static var _bmap_queued_gen: TerrainGenerator = null
static var _tex_water_albedo: Texture2D = null
static var _tex_water_n1: Texture2D = null
static var _tex_water_n2: Texture2D = null


static func biome_id_to_ground_layer(biome_id: int) -> int:
	match biome_id:
		TerrainGenerator.BIOME_PLAINS: return 0
		TerrainGenerator.BIOME_FOREST: return 1
		TerrainGenerator.BIOME_BEECH_FOREST: return 2
		TerrainGenerator.BIOME_DWARF_FOREST: return 3
		TerrainGenerator.BIOME_ALPINE_MEADOW: return 4
		TerrainGenerator.BIOME_FROST_TUNDRA: return 5
		TerrainGenerator.BIOME_MOUNTAIN, TerrainGenerator.BIOME_GIGANT: return 7
		TerrainGenerator.BIOME_SHORE, TerrainGenerator.BIOME_OCEAN: return 8
		TerrainGenerator.BIOME_STEPPE: return 9
		TerrainGenerator.BIOME_SAND_MOUNTAIN: return 10
		TerrainGenerator.BIOME_CRYSTAL_SHORE: return 11
		TerrainGenerator.BIOME_GLIMMER: return 12
		TerrainGenerator.BIOME_FUTURO: return 13
		TerrainGenerator.BIOME_ASH_BORDER: return 14
		TerrainGenerator.BIOME_ASH_FOREST: return 15
		TerrainGenerator.BIOME_FIRE_CAVE: return 16
		TerrainGenerator.BIOME_FAUST_CAVE, TerrainGenerator.BIOME_ORVEX_CAVERN: return 7
		_: return 0


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	if _bmap_mutex == null:
		_bmap_mutex = Mutex.new()
	_load_pbr_textures()
	_load_biome_ground_arrays()
	_init_biome_maps()
	_load_water_textures()

	var dummy_img := Image.create_from_data(1, 1, false, Image.FORMAT_R8, PackedByteArray([0]))
	_dummy_mask_tex = ImageTexture.create_from_image(dummy_img)

	var t_shader := load("res://shaders/hollow_terrain.gdshader") as Shader
	_terrain_mat = ShaderMaterial.new()
	_terrain_mat.shader = t_shader
	_bind_terrain_params(_terrain_mat, 0.0, _biome_map_near_tex, BIOME_MAP_NEAR_CELL_M)

	_distant_terrain_mat = ShaderMaterial.new()
	_distant_terrain_mat.shader = t_shader
	_bind_terrain_params(_distant_terrain_mat, 1.0, _biome_map_far_tex, BIOME_MAP_FAR_CELL_M)

	var h_shader := load("res://shaders/hollow_horizon.gdshader") as Shader
	_horizon_terrain_mat = ShaderMaterial.new()
	_horizon_terrain_mat.shader = h_shader
	_horizon_terrain_mat.set_shader_parameter("tex_biome_diff", _biome_diff_arr)
	_horizon_terrain_mat.set_shader_parameter("u_biome_map", _biome_map_far_tex)
	_horizon_terrain_mat.set_shader_parameter("u_biome_origin", Vector2(-BIOME_MAP_FAR_CELL_M * float(BIOME_MAP_SIZE) * 0.5, -BIOME_MAP_FAR_CELL_M * float(BIOME_MAP_SIZE) * 0.5))
	_horizon_terrain_mat.set_shader_parameter("u_biome_cell_m", BIOME_MAP_FAR_CELL_M)
	_horizon_terrain_mat.set_shader_parameter("u_biome_map_size", float(BIOME_MAP_SIZE))
	_horizon_terrain_mat.set_shader_parameter("u_water_level", 64.0)
	_horizon_terrain_mat.set_shader_parameter("u_snow_line", 108.0)
	_horizon_terrain_mat.set_shader_parameter("u_rain_wetness", 0.0)
	_horizon_terrain_mat.set_shader_parameter("u_sky_horizon", Color(0.68, 0.80, 0.92))
	_horizon_terrain_mat.set_shader_parameter("u_aerial_color", Color(0.44, 0.60, 0.77))
	_horizon_terrain_mat.set_shader_parameter("u_dusk_factor", 0.0)
	_horizon_terrain_mat.set_shader_parameter("u_sun_dir", _last_sun_dir)
	_horizon_terrain_mat.set_shader_parameter("u_anim_time", 0.0)

	var w_shader := load("res://shaders/hollow_water.gdshader") as Shader
	var wd_shader := load("res://shaders/hollow_water_distant.gdshader") as Shader
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = w_shader
	_water_mat.set_shader_parameter("tex_water_albedo", _tex_water_albedo)
	_water_mat.set_shader_parameter("tex_normal_a", _tex_water_n1)
	_water_mat.set_shader_parameter("tex_normal_b", _tex_water_n2)
	_water_mat.set_shader_parameter("u_shallow_color", Color(0.05, 0.34, 0.36))
	_water_mat.set_shader_parameter("u_deep_color", Color(0.012, 0.058, 0.132))
	_water_mat.set_shader_parameter("u_wind_strength", 0.35)
	_water_mat.set_shader_parameter("u_emissive_boost", 0.0)
	_water_mat.set_shader_parameter("u_is_distant", 0.0)
	_water_mat.set_shader_parameter("u_use_chunk_mask", 0.0)
	_water_mat.set_shader_parameter("u_loaded_chunk_mask", _dummy_mask_tex)

	_cave_water_mat = ShaderMaterial.new()
	_cave_water_mat.shader = wd_shader if wd_shader != null else w_shader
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

	_well_water_mat = ShaderMaterial.new()
	_well_water_mat.shader = w_shader
	_well_water_mat.set_shader_parameter("tex_water_albedo", _tex_water_albedo)
	_well_water_mat.set_shader_parameter("tex_normal_a", _tex_water_n1)
	_well_water_mat.set_shader_parameter("tex_normal_b", _tex_water_n2)
	_well_water_mat.set_shader_parameter("u_shallow_color", Color(0.06, 0.36, 0.44))
	_well_water_mat.set_shader_parameter("u_deep_color", Color(0.015, 0.09, 0.20))
	_well_water_mat.set_shader_parameter("u_sky_reflect", Color(0.58, 0.80, 0.95))
	_well_water_mat.set_shader_parameter("u_wind_strength", 0.22)
	_well_water_mat.set_shader_parameter("u_emissive_boost", 0.0)
	_well_water_mat.set_shader_parameter("u_is_distant", 0.0)
	_well_water_mat.set_shader_parameter("u_use_chunk_mask", 0.0)
	_well_water_mat.set_shader_parameter("u_loaded_chunk_mask", _dummy_mask_tex)

	_distant_water_mat = ShaderMaterial.new()
	_distant_water_mat.shader = wd_shader if wd_shader != null else w_shader
	_distant_water_mat.set_shader_parameter("tex_water_albedo", _tex_water_albedo)
	_distant_water_mat.set_shader_parameter("tex_normal_a", _tex_water_n1)
	_distant_water_mat.set_shader_parameter("tex_normal_b", _tex_water_n2)
	_distant_water_mat.set_shader_parameter("u_shallow_color", Color(0.05, 0.34, 0.36))
	_distant_water_mat.set_shader_parameter("u_deep_color", Color(0.012, 0.058, 0.132))
	_distant_water_mat.set_shader_parameter("u_wind_strength", 0.35)
	_distant_water_mat.set_shader_parameter("u_emissive_boost", 0.0)
	_distant_water_mat.set_shader_parameter("u_is_distant", 1.0)
	_distant_water_mat.set_shader_parameter("u_use_chunk_mask", 0.0)
	_distant_water_mat.set_shader_parameter("u_loaded_chunk_mask", _dummy_mask_tex)

	_region_water_mat = ShaderMaterial.new()
	_region_water_mat.shader = wd_shader if wd_shader != null else w_shader
	_region_water_mat.set_shader_parameter("tex_water_albedo", _tex_water_albedo)
	_region_water_mat.set_shader_parameter("tex_normal_a", _tex_water_n1)
	_region_water_mat.set_shader_parameter("tex_normal_b", _tex_water_n2)
	_region_water_mat.set_shader_parameter("u_shallow_color", Color(0.05, 0.34, 0.36))
	_region_water_mat.set_shader_parameter("u_deep_color", Color(0.012, 0.058, 0.132))
	_region_water_mat.set_shader_parameter("u_wind_strength", 0.35)
	_region_water_mat.set_shader_parameter("u_emissive_boost", 0.0)
	_region_water_mat.set_shader_parameter("u_is_distant", 0.0)
	_region_water_mat.set_shader_parameter("u_use_chunk_mask", 0.0)
	_region_water_mat.set_shader_parameter("u_loaded_chunk_mask", _dummy_mask_tex)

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

	_bark_dark_mat = _build_bark_material("bark_dark", Color(0.72, 0.66, 0.59), 0.92)
	# Helle glatte Rinde (Buche/Esche/Weide): hellgrau-braun statt dunklem bark_light
	_bark_light_mat = _build_bark_material("bark_dark", Color(0.96, 0.94, 0.89), 0.86)
	_bark_light_mat.normal_scale = 0.85
	# Weisse Birkenrinde mit dunklen Quer-Lentizellen (Ziel 05)
	var birch_pref := "bark_birch" if _tex_pbr.has("bark_birch_diff") else "bark_dark"
	_bark_birch_mat = _build_bark_material(birch_pref, Color(1.0, 1.0, 0.98), 0.82)
	_bark_birch_mat.uv1_scale = Vector3(1.2, 2.2, 1.0)
	_bark_birch_mat.normal_scale = 1.05
	# Kiefernrinde: Vertex-Color-Verlauf von dunkler Borke unten zu rotbrauner Spiegelrinde oben (Ziel 04)
	_bark_pine_mat = _build_bark_material("bark_dark", Color(1.0, 1.0, 1.0), 0.90)
	_bark_pine_mat.vertex_color_use_as_albedo = true
	# Verwittertes silbergraues Totholz (Ziel 05)
	_bark_dead_mat = _build_bark_material("bark_dark", Color(0.84, 0.86, 0.88), 0.95)
	_bark_dead_mat.normal_scale = 1.55


static func get_terrain_material() -> ShaderMaterial:
	ensure_initialized()
	return _terrain_mat


static func get_distant_terrain_material() -> ShaderMaterial:
	ensure_initialized()
	return _distant_terrain_mat


static func get_horizon_terrain_material() -> ShaderMaterial:
	ensure_initialized()
	return _horizon_terrain_mat


static func get_water_material() -> ShaderMaterial:
	ensure_initialized()
	return _water_mat


static func get_cave_water_material() -> ShaderMaterial:
	ensure_initialized()
	return _cave_water_mat


static func get_well_water_material() -> ShaderMaterial:
	ensure_initialized()
	return _well_water_mat


static func get_distant_water_material() -> ShaderMaterial:
	ensure_initialized()
	return _distant_water_mat


static func get_region_water_material() -> ShaderMaterial:
	ensure_initialized()
	return _region_water_mat


static func get_foliage_material() -> ShaderMaterial:
	ensure_initialized()
	return _foliage_mat


static func get_grass_material() -> ShaderMaterial:
	ensure_initialized()
	return _grass_mat


static func get_bark_material(light_bark: bool = false) -> StandardMaterial3D:
	ensure_initialized()
	return _bark_light_mat if light_bark else _bark_dark_mat


static func get_bark_material_typed(bark_kind: String) -> StandardMaterial3D:
	ensure_initialized()
	match bark_kind:
		"birch":
			return _bark_birch_mat
		"pine":
			return _bark_pine_mat
		"dead":
			return _bark_dead_mat
		"light":
			return _bark_light_mat
		_:
			return _bark_dark_mat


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
	mat.set_shader_parameter("u_anim_time", _anim_time)
	mat.set_shader_parameter("u_height_bias", height_bias)
	mat.set_shader_parameter("u_alpha_cut", 0.36)
	mat.set_shader_parameter("u_sun_dir", _last_sun_dir)
	mat.set_shader_parameter("u_dusk_factor", _last_dusk_factor)
	_card_mats[cache_key] = mat
	return mat


static func get_rock_material(rock_type: String) -> ShaderMaterial:
	ensure_initialized()
	if _rock_mats.has(rock_type):
		return _rock_mats[rock_type]
	var base := "alpine_rock"
	var tint := Color(0.86, 0.88, 0.90)
	var moss := 0.50
	var rough := 0.90
	var scale := 0.72
	var em_col := Color(0.0, 0.0, 0.0)
	var em_str := 0.0
	match rock_type:
		"felsen":
			base = "alpine_rock"; tint = Color(0.84, 0.87, 0.91); moss = 0.62; rough = 0.92; scale = 0.74
		"granit":
			base = "alpine_rock"; tint = Color(1.06, 1.07, 1.08); moss = 0.36; rough = 0.88; scale = 0.96
		"basalt":
			base = "basalt"; tint = Color(0.76, 0.82, 0.92); moss = 0.20; rough = 0.84; scale = 0.78
		"sandstein":
			base = "sandstone"; tint = Color(1.06, 0.84, 0.60); moss = 0.12; rough = 0.93; scale = 0.74
		"kalkstein":
			base = "alpine_rock"; tint = Color(1.26, 1.23, 1.13); moss = 0.32; rough = 0.94; scale = 0.86
		"schiefer":
			base = "basalt"; tint = Color(1.12, 1.22, 1.38); moss = 0.44; rough = 0.76; scale = 1.06
		"flusskiesel":
			base = "alpine_rock"; tint = Color(0.88, 0.90, 0.92); moss = 0.06; rough = 0.46; scale = 1.24
		"nachtglanz":
			base = "basalt"; tint = Color(0.72, 0.68, 0.96); moss = 0.04; rough = 0.34; scale = 0.90
			em_col = Color(0.32, 0.56, 1.0); em_str = 1.65
		"glutader":
			base = "basalt"; tint = Color(0.82, 0.72, 0.70); moss = 0.02; rough = 0.82; scale = 0.90
			em_col = Color(1.0, 0.38, 0.08); em_str = 2.10
		_:
			pass
	if not _tex_pbr.has(base + "_diff"):
		base = "rock"
	var moss_tex: Texture2D = _tex_pbr.get("moss_diff", _tex_pbr["grass_diff"])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/hollow_rock.gdshader") as Shader
	mat.set_shader_parameter("tex_albedo", _tex_pbr[base + "_diff"])
	mat.set_shader_parameter("tex_normal", _tex_pbr[base + "_nor"])
	mat.set_shader_parameter("tex_rough", _tex_pbr[base + "_rough"])
	mat.set_shader_parameter("tex_moss", moss_tex)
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
	var rock_pref := "alpine_rock" if _tex_pbr.has("alpine_rock_diff") else "rock"
	var moss_tex: Texture2D = _tex_pbr.get("moss_diff", _tex_pbr["grass_diff"])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/hollow_rock.gdshader") as Shader
	mat.set_shader_parameter("tex_albedo", _tex_pbr[rock_pref + "_diff"])
	mat.set_shader_parameter("tex_normal", _tex_pbr[rock_pref + "_nor"])
	mat.set_shader_parameter("tex_rough", _tex_pbr[rock_pref + "_rough"])
	mat.set_shader_parameter("tex_moss", moss_tex)
	mat.set_shader_parameter("u_tint", Vector3(1.0, 1.0, 1.0))
	mat.set_shader_parameter("u_triplanar_scale", 0.80)
	mat.set_shader_parameter("u_moss_amount", 0.44)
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
	if _horizon_terrain_mat != null:
		_horizon_terrain_mat.set_shader_parameter("u_rain_wetness", r)
	_water_mat.set_shader_parameter("u_wind_strength", w)
	_distant_water_mat.set_shader_parameter("u_wind_strength", w)
	if _region_water_mat != null:
		_region_water_mat.set_shader_parameter("u_wind_strength", w)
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
		if _horizon_terrain_mat != null:
			_horizon_terrain_mat.set_shader_parameter("u_water_level", water_level)


static func set_water_level(water_level: float) -> void:
	ensure_initialized()
	_terrain_mat.set_shader_parameter("u_water_level", water_level)
	if _distant_terrain_mat != null:
		_distant_terrain_mat.set_shader_parameter("u_water_level", water_level)
	if _horizon_terrain_mat != null:
		_horizon_terrain_mat.set_shader_parameter("u_water_level", water_level)


static func set_atmosphere_params(sky_horizon: Color, aerial_color: Color, dusk_factor: float = 0.0, sun_dir: Vector3 = Vector3(0.3, 0.6, -0.7)) -> void:
	if not _initialized:
		return
	var df := clampf(dusk_factor, 0.0, 1.0)
	var sd := sun_dir.normalized() if sun_dir.length_squared() > 0.0001 else Vector3(0.3, 0.6, -0.7).normalized()
	_last_sun_dir = sd
	_last_dusk_factor = df
	for m in [_terrain_mat, _distant_terrain_mat, _horizon_terrain_mat]:
		if m != null:
			m.set_shader_parameter("u_sky_horizon", sky_horizon)
			m.set_shader_parameter("u_aerial_color", aerial_color)
			m.set_shader_parameter("u_dusk_factor", df)
			m.set_shader_parameter("u_sun_dir", sd)
	for wm in [_water_mat, _well_water_mat, _distant_water_mat, _region_water_mat]:
		if wm != null:
			wm.set_shader_parameter("u_sky_horizon", sky_horizon)
			wm.set_shader_parameter("u_aerial_color", aerial_color)
			wm.set_shader_parameter("u_dusk_factor", df)
			wm.set_shader_parameter("u_sun_dir", sd)
	for fm in [_foliage_mat, _grass_mat]:
		if fm != null:
			fm.set_shader_parameter("u_dusk_factor", df)
	for cm in _card_mats.values():
		var m := cm as ShaderMaterial
		if m != null:
			m.set_shader_parameter("u_sun_dir", sd)
			m.set_shader_parameter("u_dusk_factor", df)


static var _anim_time: float = 0.0


static func set_anim_time(t: float) -> void:
	_anim_time = t
	if not _initialized:
		return
	for m in [_terrain_mat, _distant_terrain_mat, _horizon_terrain_mat, _water_mat, _cave_water_mat, _well_water_mat, _distant_water_mat, _region_water_mat, _foliage_mat, _grass_mat]:
		if m != null:
			m.set_shader_parameter("u_anim_time", t)
	for cm in _card_mats.values():
		var m := cm as ShaderMaterial
		if m != null:
			m.set_shader_parameter("u_anim_time", t)


static func set_water_sky_reflect(col: Color) -> void:
	if not _initialized:
		return
	if _water_mat != null:
		_water_mat.set_shader_parameter("u_sky_reflect", col)
	if _well_water_mat != null:
		_well_water_mat.set_shader_parameter("u_sky_reflect", col)
	if _distant_water_mat != null:
		_distant_water_mat.set_shader_parameter("u_sky_reflect", col)
	if _region_water_mat != null:
		_region_water_mat.set_shader_parameter("u_sky_reflect", col)


static func has_pbr_textures_loaded() -> bool:
	ensure_initialized()
	return _tex_pbr.size() >= 27 and _tex_pbr.get("rock_diff", null) != null


static func has_biome_ground_arrays_loaded() -> bool:
	ensure_initialized()
	return (
		_biome_arrays_ok
		and _biome_diff_arr != null and _biome_diff_arr.get_layers() == 17
		and _biome_nor_arr != null and _biome_nor_arr.get_layers() == 17
		and _biome_rough_arr != null and _biome_rough_arr.get_layers() == 17
		and _biome_emis_arr != null and _biome_emis_arr.get_layers() == 4
	)


static func _bind_terrain_params(mat: ShaderMaterial, is_distant: float, bmap_tex: Texture2D, cell_m: float) -> void:
	mat.set_shader_parameter("tex_biome_diff", _biome_diff_arr)
	mat.set_shader_parameter("tex_biome_nor", _biome_nor_arr)
	mat.set_shader_parameter("tex_biome_rough", _biome_rough_arr)
	mat.set_shader_parameter("tex_biome_emis", _biome_emis_arr)
	mat.set_shader_parameter("tex_earth", _tex_pbr["earth_diff"])
	mat.set_shader_parameter("tex_earth_nor", _tex_pbr["earth_nor"])
	mat.set_shader_parameter("tex_rock", _tex_pbr.get("alpine_rock_diff", _tex_pbr["rock_diff"]))
	mat.set_shader_parameter("tex_rock_nor", _tex_pbr.get("alpine_rock_nor", _tex_pbr["rock_nor"]))
	mat.set_shader_parameter("u_loaded_chunk_mask", _dummy_mask_tex)
	mat.set_shader_parameter("u_biome_map", bmap_tex)
	mat.set_shader_parameter("u_biome_origin", Vector2(-cell_m * float(BIOME_MAP_SIZE) * 0.5, -cell_m * float(BIOME_MAP_SIZE) * 0.5))
	mat.set_shader_parameter("u_biome_cell_m", cell_m)
	mat.set_shader_parameter("u_biome_map_size", float(BIOME_MAP_SIZE))
	mat.set_shader_parameter("u_water_level", 64.0)
	mat.set_shader_parameter("u_snow_line", 108.0)
	mat.set_shader_parameter("u_rain_wetness", 0.0)
	mat.set_shader_parameter("u_triplanar_scale", 0.16)
	mat.set_shader_parameter("u_is_distant_terrain", is_distant)
	mat.set_shader_parameter("u_sun_dir", _last_sun_dir)


static func _load_image_for_array(res_path: String, target_fmt: Image.Format) -> Image:
	var abs_path := ProjectSettings.globalize_path(res_path)
	var img: Image = null
	if FileAccess.file_exists(abs_path):
		img = Image.load_from_file(abs_path)
	elif ResourceLoader.exists(res_path):
		var res := ResourceLoader.load(res_path)
		if res is Texture2D:
			img = (res as Texture2D).get_image()
	if img == null or img.is_empty():
		img = Image.create(1024, 1024, false, target_fmt)
		img.fill(Color(0.5, 0.5, 0.5) if target_fmt != Image.FORMAT_R8 else Color(0.85, 0.85, 0.85))
	if img.is_compressed():
		img.decompress()
	if img.get_width() != 1024 or img.get_height() != 1024:
		img.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	if img.get_format() != target_fmt:
		img.convert(target_fmt)
	img.generate_mipmaps()
	return img


static func _load_biome_ground_arrays() -> void:
	var diff_imgs: Array[Image] = []
	var nor_imgs: Array[Image] = []
	var rough_imgs: Array[Image] = []
	for key in BIOME_GROUND_KEYS:
		if key == "plains_grass":
			diff_imgs.append(_load_image_for_array("res://assets/textures/pbr/grass_diff.jpg", Image.FORMAT_RGB8))
			nor_imgs.append(_load_image_for_array("res://assets/textures/pbr/grass_nor.jpg", Image.FORMAT_RGB8))
			rough_imgs.append(_load_image_for_array("res://assets/textures/pbr/grass_rough.jpg", Image.FORMAT_R8))
		else:
			var base := "res://assets/textures/biome_grounds/ground_%s" % key
			diff_imgs.append(_load_image_for_array(base + "_diff.jpg", Image.FORMAT_RGB8))
			nor_imgs.append(_load_image_for_array(base + "_nor.jpg", Image.FORMAT_RGB8))
			rough_imgs.append(_load_image_for_array(base + "_rough.jpg", Image.FORMAT_R8))

	var emis_imgs: Array[Image] = []
	for ekey in BIOME_EMIS_KEYS:
		var ep := "res://assets/textures/biome_grounds/ground_%s_emis.jpg" % ekey
		emis_imgs.append(_load_image_for_array(ep, Image.FORMAT_RGB8))

	_biome_diff_arr = Texture2DArray.new()
	_biome_nor_arr = Texture2DArray.new()
	_biome_rough_arr = Texture2DArray.new()
	_biome_emis_arr = Texture2DArray.new()
	var e1 := _biome_diff_arr.create_from_images(diff_imgs)
	var e2 := _biome_nor_arr.create_from_images(nor_imgs)
	var e3 := _biome_rough_arr.create_from_images(rough_imgs)
	var e4 := _biome_emis_arr.create_from_images(emis_imgs)
	_biome_arrays_ok = (e1 == OK and e2 == OK and e3 == OK and e4 == OK)
	if not _biome_arrays_ok:
		push_warning("HollowMaterials: Texture2DArray create_from_images Fehler (%d, %d, %d, %d)" % [e1, e2, e3, e4])


static func _init_biome_maps() -> void:
	_biome_map_near_img = Image.create(BIOME_MAP_SIZE, BIOME_MAP_SIZE, false, Image.FORMAT_RGBA8)
	_biome_map_near_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	_biome_map_near_tex = ImageTexture.create_from_image(_biome_map_near_img)
	_biome_map_far_img = Image.create(BIOME_MAP_SIZE, BIOME_MAP_SIZE, false, Image.FORMAT_RGBA8)
	_biome_map_far_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	_biome_map_far_tex = ImageTexture.create_from_image(_biome_map_far_img)
	_last_biome_center = Vector2(1e9, 1e9)


static func _build_biome_map_img(gen: TerrainGenerator, origin: Vector2, cell_m: float) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(BIOME_MAP_SIZE * BIOME_MAP_SIZE * 4)
	var o := 0
	for iz in BIOME_MAP_SIZE:
		var wz := origin.y + (float(iz) + 0.5) * cell_m
		for ix in BIOME_MAP_SIZE:
			var wx := origin.x + (float(ix) + 0.5) * cell_m
			var mv := gen.sample_macro_biome_fast_v4(wx, wz)
			var b1 := int(mv.x)
			var b2 := int(mv.y)
			var bt := mv.z
			var l1 := biome_id_to_ground_layer(b1)
			var l2 := biome_id_to_ground_layer(b2)
			var w2_b := clampi(int(round(clampf(0.5 - 0.5 * bt, 0.0, 0.5) * 255.0)), 0, 255)
			bytes[o] = l1
			bytes[o + 1] = l2
			bytes[o + 2] = w2_b
			bytes[o + 3] = 255 if mv.w > 0.5 else 0
			o += 4
	return Image.create_from_data(BIOME_MAP_SIZE, BIOME_MAP_SIZE, false, Image.FORMAT_RGBA8, bytes)


static func _apply_biome_map_result(near_img: Image, far_img: Image, near_origin: Vector2, far_origin: Vector2) -> void:
	if near_img != null and _biome_map_near_tex != null:
		_biome_map_near_img = near_img
		_biome_map_near_tex.update(_biome_map_near_img)
	if far_img != null and _biome_map_far_tex != null:
		_biome_map_far_img = far_img
		_biome_map_far_tex.update(_biome_map_far_img)
	if _terrain_mat != null:
		_terrain_mat.set_shader_parameter("u_biome_map", _biome_map_near_tex)
		_terrain_mat.set_shader_parameter("u_biome_origin", near_origin)
		_terrain_mat.set_shader_parameter("u_biome_cell_m", BIOME_MAP_NEAR_CELL_M)
		_terrain_mat.set_shader_parameter("u_biome_map_size", float(BIOME_MAP_SIZE))
	if _distant_terrain_mat != null:
		_distant_terrain_mat.set_shader_parameter("u_biome_map", _biome_map_far_tex)
		_distant_terrain_mat.set_shader_parameter("u_biome_origin", far_origin)
		_distant_terrain_mat.set_shader_parameter("u_biome_cell_m", BIOME_MAP_FAR_CELL_M)
		_distant_terrain_mat.set_shader_parameter("u_biome_map_size", float(BIOME_MAP_SIZE))
	if _horizon_terrain_mat != null:
		_horizon_terrain_mat.set_shader_parameter("u_biome_map", _biome_map_far_tex)
		_horizon_terrain_mat.set_shader_parameter("u_biome_origin", far_origin)
		_horizon_terrain_mat.set_shader_parameter("u_biome_cell_m", BIOME_MAP_FAR_CELL_M)
		_horizon_terrain_mat.set_shader_parameter("u_biome_map_size", float(BIOME_MAP_SIZE))


static func _worker_build_biome_maps(gen: TerrainGenerator, near_origin: Vector2, far_origin: Vector2, task_gen: int) -> void:
	var near_img := _build_biome_map_img(gen, near_origin, BIOME_MAP_NEAR_CELL_M)
	var far_img := _build_biome_map_img(gen, far_origin, BIOME_MAP_FAR_CELL_M)
	_bmap_mutex.lock()
	_bmap_pending_gen = task_gen
	_bmap_pending_near_img = near_img
	_bmap_pending_far_img = far_img
	_bmap_pending_near_origin = near_origin
	_bmap_pending_far_origin = far_origin
	_bmap_has_pending_result = true
	_bmap_mutex.unlock()


static func _dispatch_async_biome_maps(generator: TerrainGenerator, cxz: Vector2) -> void:
	var near_span := BIOME_MAP_NEAR_CELL_M * float(BIOME_MAP_SIZE)
	var far_span := BIOME_MAP_FAR_CELL_M * float(BIOME_MAP_SIZE)
	var near_origin := Vector2(
		floorf((cxz.x - near_span * 0.5) / BIOME_MAP_NEAR_CELL_M) * BIOME_MAP_NEAR_CELL_M,
		floorf((cxz.y - near_span * 0.5) / BIOME_MAP_NEAR_CELL_M) * BIOME_MAP_NEAR_CELL_M
	)
	var far_origin := Vector2(
		floorf((cxz.x - far_span * 0.5) / BIOME_MAP_FAR_CELL_M) * BIOME_MAP_FAR_CELL_M,
		floorf((cxz.y - far_span * 0.5) / BIOME_MAP_FAR_CELL_M) * BIOME_MAP_FAR_CELL_M
	)
	_bmap_generation += 1
	var my_gen := _bmap_generation
	_bmap_task_id = WorkerThreadPool.add_task(
		func() -> void:
			_worker_build_biome_maps(generator, near_origin, far_origin, my_gen),
		false,
		"HollowBiomeMaps"
	)


static func poll_async_biome_maps() -> bool:
	if not _initialized or _bmap_mutex == null:
		return false
	if _bmap_task_id != -1 and WorkerThreadPool.is_task_completed(_bmap_task_id):
		WorkerThreadPool.wait_for_task_completion(_bmap_task_id)
		_bmap_task_id = -1
	var uploaded := false
	_bmap_mutex.lock()
	var has_res := _bmap_has_pending_result
	var res_gen := _bmap_pending_gen
	var near_img := _bmap_pending_near_img
	var far_img := _bmap_pending_far_img
	var near_origin := _bmap_pending_near_origin
	var far_origin := _bmap_pending_far_origin
	if has_res:
		_bmap_has_pending_result = false
		_bmap_pending_near_img = null
		_bmap_pending_far_img = null
	_bmap_mutex.unlock()
	if has_res and res_gen == _bmap_generation:
		_apply_biome_map_result(near_img, far_img, near_origin, far_origin)
		uploaded = true
	if _bmap_task_id == -1 and _bmap_has_queued and _bmap_queued_gen != null:
		var q_gen := _bmap_queued_gen
		var q_pos := _bmap_queued_center
		_bmap_has_queued = false
		_bmap_queued_gen = null
		_dispatch_async_biome_maps(q_gen, Vector2(q_pos.x, q_pos.z))
	return uploaded


static func shutdown_async_biome_maps() -> void:
	if _bmap_task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_bmap_task_id)
		_bmap_task_id = -1
	_bmap_has_queued = false
	_bmap_queued_gen = null
	if _bmap_mutex != null:
		_bmap_mutex.lock()
		_bmap_has_pending_result = false
		_bmap_pending_near_img = null
		_bmap_pending_far_img = null
		_bmap_mutex.unlock()


static func is_biome_map_worker_busy() -> bool:
	return _bmap_task_id != -1


static func update_biome_maps(generator: TerrainGenerator, center_pos: Vector3, force: bool = false) -> void:
	ensure_initialized()
	poll_async_biome_maps()
	if generator == null or _biome_map_near_img == null or _biome_map_far_img == null:
		return
	var cxz := Vector2(center_pos.x, center_pos.z)
	if not force and cxz.distance_to(_last_biome_center) < 64.0:
		return
	_last_biome_center = cxz
	if force:
		_bmap_generation += 1
		_bmap_has_queued = false
		_bmap_queued_gen = null
		var near_span := BIOME_MAP_NEAR_CELL_M * float(BIOME_MAP_SIZE)
		var far_span := BIOME_MAP_FAR_CELL_M * float(BIOME_MAP_SIZE)
		var near_origin := Vector2(
			floorf((cxz.x - near_span * 0.5) / BIOME_MAP_NEAR_CELL_M) * BIOME_MAP_NEAR_CELL_M,
			floorf((cxz.y - near_span * 0.5) / BIOME_MAP_NEAR_CELL_M) * BIOME_MAP_NEAR_CELL_M
		)
		var far_origin := Vector2(
			floorf((cxz.x - far_span * 0.5) / BIOME_MAP_FAR_CELL_M) * BIOME_MAP_FAR_CELL_M,
			floorf((cxz.y - far_span * 0.5) / BIOME_MAP_FAR_CELL_M) * BIOME_MAP_FAR_CELL_M
		)
		var near_img := _build_biome_map_img(generator, near_origin, BIOME_MAP_NEAR_CELL_M)
		var far_img := _build_biome_map_img(generator, far_origin, BIOME_MAP_FAR_CELL_M)
		_apply_biome_map_result(near_img, far_img, near_origin, far_origin)
		return
	if _bmap_task_id != -1:
		_bmap_queued_center = center_pos
		_bmap_queued_gen = generator
		_bmap_has_queued = true
		return
	_dispatch_async_biome_maps(generator, cxz)


static func _build_bark_material(prefix: String, tint: Color, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = _tex_pbr[prefix + "_diff"]
	mat.normal_enabled = true
	mat.normal_texture = _tex_pbr[prefix + "_nor"]
	mat.normal_scale = 1.45
	mat.roughness = rough
	mat.roughness_texture = _tex_pbr[prefix + "_rough"]
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_scale = Vector3(1.5, 3.0, 1.0)
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	return mat


static func ensure_texture_mipmaps(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var rid_id := tex.get_rid().get_id()
	if _mip_tex_cache.has(rid_id):
		return _mip_tex_cache[rid_id] as Texture2D
	var img := tex.get_image()
	if img == null or img.is_empty() or img.has_mipmaps():
		_mip_tex_cache[rid_id] = tex
		return tex
	var copy := img.duplicate() as Image
	if copy == null or copy.is_empty():
		_mip_tex_cache[rid_id] = tex
		return tex
	if copy.is_compressed():
		var err := copy.decompress()
		if err != OK:
			_mip_tex_cache[rid_id] = tex
			return tex
	copy.generate_mipmaps()
	var mip_tex := ImageTexture.create_from_image(copy)
	_mip_tex_cache[rid_id] = mip_tex
	_mip_tex_cache[mip_tex.get_rid().get_id()] = mip_tex
	return mip_tex


static func harden_material_sharpness(mat: Material) -> void:
	if mat == null:
		return
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if sm.albedo_texture != null:
			sm.albedo_texture = ensure_texture_mipmaps(sm.albedo_texture)
		if sm.normal_texture != null:
			sm.normal_texture = ensure_texture_mipmaps(sm.normal_texture)
		if sm.roughness_texture != null:
			sm.roughness_texture = ensure_texture_mipmaps(sm.roughness_texture)
		if sm.metallic_texture != null:
			sm.metallic_texture = ensure_texture_mipmaps(sm.metallic_texture)
		if sm.ao_texture != null:
			sm.ao_texture = ensure_texture_mipmaps(sm.ao_texture)
		if sm.emission_texture != null:
			sm.emission_texture = ensure_texture_mipmaps(sm.emission_texture)


static func harden_node_materials(node: Node, disable_vis_range: bool = false) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.lod_bias = 4.0
		if disable_vis_range:
			mi.visibility_range_end = 0.0
			mi.visibility_range_end_margin = 0.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if mi.material_override != null:
			harden_material_sharpness(mi.material_override)
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var smat := mi.get_surface_override_material(s)
				if smat != null:
					harden_material_sharpness(smat)
				var mmat := mi.mesh.surface_get_material(s)
				if mmat != null:
					harden_material_sharpness(mmat)
	for ch in node.get_children():
		harden_node_materials(ch, disable_vis_range)


static func _load_tex(res_path: String, generate_mipmaps: bool = true) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			return ensure_texture_mipmaps(loaded as Texture2D) if generate_mipmaps else (loaded as Texture2D)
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
	# Zusaetzliche hochwertige PBR-Sets (Etappe 2): echter Alpenfels, sattes Bergwiesen-Moos & weisse Birkenrinde
	for m in maps:
		var af_path := "res://assets/textures/biome_grounds/ground_gebirge_fels_%s.jpg" % m
		if FileAccess.file_exists(ProjectSettings.globalize_path(af_path)) or ResourceLoader.exists(af_path):
			_tex_pbr["alpine_rock_%s" % m] = _load_tex(af_path, true)
		var bb_path := "res://assets/textures/pbr/bark_birch_%s.jpg" % m
		if FileAccess.file_exists(ProjectSettings.globalize_path(bb_path)) or ResourceLoader.exists(bb_path):
			_tex_pbr["bark_birch_%s" % m] = _load_tex(bb_path, true)
	var moss_path := "res://assets/textures/biome_grounds/ground_bergwiese_diff.jpg"
	if FileAccess.file_exists(ProjectSettings.globalize_path(moss_path)) or ResourceLoader.exists(moss_path):
		_tex_pbr["moss_diff"] = _load_tex(moss_path, true)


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
