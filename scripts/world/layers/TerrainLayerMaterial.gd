class_name TerrainLayerMaterial
extends RefCounted

## Wiederverwendbare Schicht-Definitionen & dehnbare PBR-Materialien
## fuer die drei Oberflaechen-Schichten: Erde, Wiese, Felsen.

const DEBUG_NORMAL := 0
const DEBUG_WEIGHTS := 1
const DEBUG_GAPS := 2
const DEBUG_SLOPE := 3
const DEBUG_COLLISION_ERR := 4
const DEBUG_CHUNK_SEAMS := 5

static var _shared_material: ShaderMaterial = null
static var _defs_cache: Dictionary = {}


static func get_layer_definitions() -> Dictionary:
	if not _defs_cache.is_empty():
		return _defs_cache
	_defs_cache = {
		TerrainLayerData.LAYER_EARTH: {
			"id": TerrainLayerData.LAYER_EARTH,
			"name_de": "Erde",
			"description_de": "Dunkler, feuchter Boden mit feinen Koernern und kleinen Steinen; an Ufern dunkler, an trockenen Boeschungen heller.",
			"mapping": "weltmassstab_dual_scale",
			"friction": 0.86,
			"slide_threshold_deg": 31.0,
			"footstep_sound": "step_earth",
			"footstep_particles": "dust_earth",
			"harvest_tool": "schaufel",
			"harvest_time_s": 0.75,
			"harvest_yield": "erde_brocken",
			"exposes_below": TerrainLayerData.LAYER_ROCK,
			"rain_darken": 0.34,
			"rain_puddles": true,
			"rain_runoff": false,
			"transition_feather": 0.18,
			"texture_diffuse": "res://assets/textures/pbr/earth_diff.jpg",
			"texture_normal": "res://assets/textures/pbr/earth_nor.jpg",
			"texture_roughness": "res://assets/textures/pbr/earth_rough.jpg",
		},
		TerrainLayerData.LAYER_MEADOW: {
			"id": TerrainLayerData.LAYER_MEADOW,
			"name_de": "Wiese",
			"description_de": "Gruene Grundflaeche mit Farbvariation; Grasdichte folgt der Schicht-Staerke und duennt an Raendern weich aus.",
			"mapping": "weltmassstab_dichte_maske",
			"friction": 0.90,
			"slide_threshold_deg": 33.0,
			"footstep_sound": "step_grass",
			"footstep_particles": "leaf_grass",
			"harvest_tool": "hacke",
			"harvest_time_s": 0.45,
			"harvest_yield": "grassode",
			"exposes_below": TerrainLayerData.LAYER_EARTH,
			"rain_darken": 0.24,
			"rain_puddles": true,
			"rain_runoff": false,
			"transition_feather": 0.22,
			"texture_diffuse": "res://assets/textures/pbr/grass_diff.jpg",
			"texture_normal": "res://assets/textures/pbr/grass_nor.jpg",
			"texture_roughness": "res://assets/textures/pbr/grass_rough.jpg",
		},
		TerrainLayerData.LAYER_ROCK: {
			"id": TerrainLayerData.LAYER_ROCK,
			"name_de": "Felsen",
			"description_de": "Graues Hauptgestein mit Rissen, Kanten und Schichtung; triplanares Mapping ohne Verschmieren an Steilwaenden.",
			"mapping": "triplanar_world",
			"friction": 0.68,
			"slide_threshold_deg": 28.0,
			"footstep_sound": "step_rock",
			"footstep_particles": "spark_stone",
			"harvest_tool": "spitzhacke",
			"harvest_time_s": 1.65,
			"harvest_yield": "feldstein",
			"exposes_below": "ebene_fels",
			"rain_darken": 0.28,
			"rain_puddles": false,
			"rain_runoff": true,
			"transition_feather": 0.14,
			"texture_diffuse": "res://assets/textures/pbr/rock_diff.jpg",
			"texture_normal": "res://assets/textures/pbr/rock_nor.jpg",
			"texture_roughness": "res://assets/textures/pbr/rock_rough.jpg",
		},
	}
	return _defs_cache


static func get_layer_def(layer_id: String) -> Dictionary:
	return get_layer_definitions().get(layer_id, {})


static func get_layered_terrain_material(force_new: bool = false) -> ShaderMaterial:
	if _shared_material != null and not force_new:
		return _shared_material
	var mat := ShaderMaterial.new()
	var sh := load("res://shaders/layered_terrain.gdshader") as Shader
	if sh != null:
		mat.shader = sh
	mat.set_shader_parameter("tex_grass", _safe_tex("res://assets/textures/pbr/grass_diff.jpg"))
	mat.set_shader_parameter("tex_grass_nor", _safe_tex("res://assets/textures/pbr/grass_nor.jpg"))
	mat.set_shader_parameter("tex_earth", _safe_tex("res://assets/textures/pbr/earth_diff.jpg"))
	mat.set_shader_parameter("tex_earth_nor", _safe_tex("res://assets/textures/pbr/earth_nor.jpg"))
	mat.set_shader_parameter("tex_rock", _safe_tex("res://assets/textures/pbr/rock_diff.jpg"))
	mat.set_shader_parameter("tex_rock_nor", _safe_tex("res://assets/textures/pbr/rock_nor.jpg"))
	mat.set_shader_parameter("u_debug_mode", DEBUG_NORMAL)
	mat.set_shader_parameter("u_rain_wetness", 0.0)
	mat.set_shader_parameter("u_water_level", TerrainLayerData.DEFAULT_WATER_LEVEL)
	mat.set_shader_parameter("u_meadow_color_deep", Color("#4E6E2F"))
	mat.set_shader_parameter("u_meadow_color_sun", Color("#7B8F45"))
	mat.set_shader_parameter("u_earth_color", Color("#5B4732"))
	mat.set_shader_parameter("u_rock_color", Color("#7C807E"))
	if not force_new:
		_shared_material = mat
	return mat


static func apply_profile_colors(mat: ShaderMaterial, palette: Dictionary) -> void:
	if mat == null:
		return
	if palette.has("grass_deep"):
		mat.set_shader_parameter("u_meadow_color_deep", Color(str(palette["grass_deep"])))
	if palette.has("grass_sun"):
		mat.set_shader_parameter("u_meadow_color_sun", Color(str(palette["grass_sun"])))
	if palette.has("earth"):
		mat.set_shader_parameter("u_earth_color", Color(str(palette["earth"])))
	if palette.has("rock"):
		mat.set_shader_parameter("u_rock_color", Color(str(palette["rock"])))


static func apply_profile_materials(mat: ShaderMaterial, profile: Dictionary) -> void:
	if mat == null:
		return
	apply_profile_colors(mat, profile.get("palette", {}))
	var textures: Dictionary = profile.get("textures", {})
	var tex_grass := str(textures.get("top_diff", "res://assets/textures/pbr/grass_diff.jpg"))
	var tex_grass_nor := str(textures.get("top_nor", "res://assets/textures/pbr/grass_nor.jpg"))
	var tex_earth := str(textures.get("mid_diff", "res://assets/textures/pbr/earth_diff.jpg"))
	var tex_earth_nor := str(textures.get("mid_nor", "res://assets/textures/pbr/earth_nor.jpg"))
	var tex_rock := str(textures.get("base_diff", "res://assets/textures/pbr/rock_diff.jpg"))
	var tex_rock_nor := str(textures.get("base_nor", "res://assets/textures/pbr/rock_nor.jpg"))
	var tg := _safe_tex(tex_grass); if tg != null: mat.set_shader_parameter("tex_grass", tg)
	var tgn := _safe_tex(tex_grass_nor); if tgn != null: mat.set_shader_parameter("tex_grass_nor", tgn)
	var te := _safe_tex(tex_earth); if te != null: mat.set_shader_parameter("tex_earth", te)
	var ten := _safe_tex(tex_earth_nor); if ten != null: mat.set_shader_parameter("tex_earth_nor", ten)
	var tr := _safe_tex(tex_rock); if tr != null: mat.set_shader_parameter("tex_rock", tr)
	var trn := _safe_tex(tex_rock_nor); if trn != null: mat.set_shader_parameter("tex_rock_nor", trn)


static func get_debug_mode_label(mode: int) -> String:
	match mode:
		DEBUG_NORMAL:
			return "Normal (PBR-Schichten)"
		DEBUG_WEIGHTS:
			return "Schicht-Gewichte (R=Fels, G=Wiese, B=Erde)"
		DEBUG_GAPS:
			return "Hohlraeume / Stapelfehler (Rot=Fehler)"
		DEBUG_SLOPE:
			return "Hangneigung (Gruen=Laufen, Gelb=Rutschen, Rot=Klettern)"
		DEBUG_COLLISION_ERR:
			return "Kollisions-Abweichung (Blau=0,00 m)"
		DEBUG_CHUNK_SEAMS:
			return "Chunk-Naehte (16 m Raster)"
		_:
			return "Unbekannt"


static func _safe_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		return load(res_path) as Texture2D
	return null
