class_name DayNightCycle
extends Node

## Dynamischer 35-Minuten-Tag/Nacht-Zyklus (2.100 s Echtzeit; Sonne, Mond, Himmel, Nebel).
## Zulaessige Spielstart-Zeiten: 07:00, 15:00 und 19:00 Uhr (Standard: Tag 1, 07:00 Uhr).

const ALLOWED_START_HOURS: Array[int] = [7, 15, 19]
const SKY_TEX_PATHS := {
	"u_cloud_fair_tex": "res://assets/textures/sky/clouds_fair.png",
	"u_cloud_normal_tex": "res://assets/textures/sky/clouds_normal.png",
	"u_cloud_storm_tex": "res://assets/textures/sky/clouds_storm.png",
	"u_sun_tex": "res://assets/textures/sky/sun_disc.png",
	"u_moon_tex": "res://assets/textures/sky/moon_full.png",
	"u_star_tex": "res://assets/textures/sky/starfield_night.png"
}

var time_of_day: float = 7.0 / 24.0
var day_count: int = 1
var paused: bool = false
var weather_sun_mult: float = 1.0
var weather_fog_mult: float = 1.0
var weather_ambient_mult: float = 1.0
var weather_sky_tint: Color = Color(1.0, 1.0, 1.0)
var base_fog_density: float = 0.00052
var is_underwater: bool = false
var underwater_depth: float = 0.0
var is_fire_cave: bool = false

var cloud_fair_weight: float = 1.0
var cloud_normal_weight: float = 0.0
var cloud_storm_weight: float = 0.0
var cloud_density_override: float = 0.30
var cloud_speed: float = 0.55
var lightning_flash_sky: float = 0.0
var last_star_intensity: float = 0.0
var last_moon_dir := Vector3(-0.3, 0.5, 0.7)

var _sun_light: DirectionalLight3D = null
var _world_env: WorldEnvironment = null
var _sky_mat: ProceduralSkyMaterial = null
var _sky_shader_mat: ShaderMaterial = null
var _env: Environment = null


static func apply_sky_textures(smat: ShaderMaterial) -> void:
	if smat == null:
		return
	for param_name in SKY_TEX_PATHS.keys():
		var path: String = SKY_TEX_PATHS[param_name]
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex != null:
				smat.set_shader_parameter(param_name, tex)


func setup(sun_light: DirectionalLight3D, world_env: WorldEnvironment) -> void:
	_sun_light = sun_light
	_world_env = world_env
	if _world_env != null and _world_env.environment != null:
		_env = _world_env.environment
		if _env.sky != null:
			if _env.sky.sky_material is ShaderMaterial:
				_sky_shader_mat = _env.sky.sky_material as ShaderMaterial
				apply_sky_textures(_sky_shader_mat)
			elif _env.sky.sky_material is ProceduralSkyMaterial:
				_sky_mat = _env.sky.sky_material as ProceduralSkyMaterial
	_apply_lighting()


func set_weather_modifiers(sun_mult: float, fog_mult: float, amb_mult: float, sky_tint: Color) -> void:
	weather_sun_mult = sun_mult
	weather_fog_mult = fog_mult
	weather_ambient_mult = amb_mult
	weather_sky_tint = sky_tint
	_apply_lighting()


func set_sky_weather_profile(fair_w: float, normal_w: float, storm_w: float, density: float, speed: float, lightning: float = 0.0) -> void:
	cloud_fair_weight = maxf(0.0, fair_w)
	cloud_normal_weight = maxf(0.0, normal_w)
	cloud_storm_weight = maxf(0.0, storm_w)
	cloud_density_override = clampf(density, 0.0, 1.0)
	cloud_speed = maxf(0.15, speed)
	lightning_flash_sky = clampf(lightning, 0.0, 1.5)
	_apply_lighting()


func set_sky_anim_time(t: float) -> void:
	if _sky_shader_mat != null:
		_sky_shader_mat.set_shader_parameter("u_anim_time", t)


func set_underwater(active: bool, depth: float = 0.0) -> void:
	if is_underwater == active and absf(underwater_depth - depth) < 0.25:
		return
	is_underwater = active
	underwater_depth = maxf(0.0, depth)
	_apply_lighting()


var _underground_layer_id: String = "oberboden"
var _is_underground_cave: bool = false


func set_fire_cave(active: bool) -> void:
	if is_fire_cave == active and _underground_layer_id == ("hollow" if active else "oberboden"):
		return
	is_fire_cave = active
	_is_underground_cave = active
	_underground_layer_id = "hollow" if active else "oberboden"
	_apply_lighting()


func set_underground_layer(layer_id: String, in_cave: bool) -> void:
	var eff_id := layer_id if in_cave else "oberboden"
	var eff_fire := (eff_id == "hollow")
	if _underground_layer_id == eff_id and _is_underground_cave == in_cave and is_fire_cave == eff_fire:
		return
	_underground_layer_id = eff_id
	_is_underground_cave = in_cave
	is_fire_cave = eff_fire
	_apply_lighting()


func get_underground_layer_id() -> String:
	return _underground_layer_id


func set_time_state(tod: float, day: int) -> void:
	time_of_day = fposmod(tod, 1.0)
	day_count = maxi(1, day)
	_apply_lighting()


const DAY_CYCLE_SECONDS := 2100.0 # 35 Minuten Echtzeit = 2.100 Sekunden (87,5 s je Ingame-Stunde)


static func is_allowed_start_hour(hour: int) -> bool:
	return hour in ALLOWED_START_HOURS


static func snap_to_allowed_start_hour(hour: float) -> int:
	var h := fposmod(hour, 24.0)
	var best_h := ALLOWED_START_HOURS[0]
	var best_diff := INF
	for cand in ALLOWED_START_HOURS:
		var d := absf(h - float(cand))
		if d < best_diff:
			best_diff = d
			best_h = cand
	return best_h


var _light_accum: float = 0.0

func _process(delta: float) -> void:
	if paused:
		return
	time_of_day += delta / DAY_CYCLE_SECONDS
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		day_count += 1
	_light_accum += delta
	if _light_accum >= 0.10:
		_light_accum = 0.0
		_apply_lighting()


func get_time_string() -> String:
	var total_minutes := int(floor(time_of_day * 1440.0)) % 1440
	var hh := total_minutes / 60
	var mm := total_minutes % 60
	return "%02d:%02d" % [hh, mm]


func get_period_label() -> String:
	if time_of_day >= 0.25 and time_of_day < 0.78:
		return "Tag"
	elif time_of_day >= 0.20 and time_of_day < 0.25:
		return "Morgen"
	elif time_of_day >= 0.78 and time_of_day < 0.85:
		return "Abend"
	else:
		return "Nacht"


func _apply_lighting() -> void:
	if _sun_light == null or _env == null:
		return

	var sun_phase := (time_of_day - 0.25) * TAU
	var sun_height := sin(sun_phase)
	var day_factor := clampf((sun_height + 0.12) / 0.50, 0.0, 1.0)
	var dusk_factor := clampf(1.0 - absf(sun_height) / 0.26, 0.0, 1.0)

	if sun_height >= -0.08:
		var pitch := -clampf(sun_height, 0.08, 1.0) * (PI * 0.40)
		var yaw := (time_of_day - 0.5) * PI * 0.95 + 0.52
		_sun_light.rotation = Vector3(pitch, yaw, 0.0)
		var warm_col := Color("#FF9D52").lerp(Color("#FFF5E4"), clampf(sun_height * 2.0, 0.0, 1.0))
		_sun_light.light_color = warm_col
		_sun_light.light_energy = lerpf(0.62, 1.48, day_factor) * weather_sun_mult
		_sun_light.shadow_enabled = true
	else:
		_sun_light.rotation = Vector3(-0.72, -0.65, 0.0)
		_sun_light.light_color = Color("#7FB2E8")
		_sun_light.light_energy = 0.30 * weather_sun_mult
		_sun_light.shadow_enabled = false

	# Satte, natuerliche Tages- und warm-goldene Abendstimmung (nicht ausgewaschen!)
	var day_sky_top := Color("#134B96")
	var day_sky_hor := Color("#6DA5D1")
	var dusk_sky_top := Color("#213560")
	var dusk_sky_hor := Color("#D88952")
	var night_sky_top := Color("#071426")
	var night_sky_hor := Color("#132A48")

	var sky_top := night_sky_top.lerp(day_sky_top, day_factor).lerp(dusk_sky_top, dusk_factor * 0.55) * weather_sky_tint
	var sky_hor := night_sky_hor.lerp(day_sky_hor, day_factor).lerp(dusk_sky_hor, dusk_factor * 0.68) * weather_sky_tint
	var ground_hor := sky_hor.darkened(0.06)
	var ground_bot := Color("#06131E").lerp(Color("#1A303D"), day_factor)

	if _sky_shader_mat != null:
		var sky_sun_dir := Vector3(cos(sun_phase) * 0.85, sin(sun_phase), -0.52).normalized()
		var sky_moon_dir := Vector3(-cos(sun_phase) * 0.85, -sin(sun_phase), 0.42).normalized()
		var star_intensity := clampf(1.0 - day_factor * 1.45, 0.0, 1.0) * clampf(1.0 - cloud_storm_weight * 0.82 - cloud_normal_weight * 0.42, 0.08, 1.0)
		last_star_intensity = star_intensity
		last_moon_dir = sky_moon_dir
		_sky_shader_mat.set_shader_parameter("u_sky_top", sky_top)
		_sky_shader_mat.set_shader_parameter("u_sky_horizon", sky_hor)
		_sky_shader_mat.set_shader_parameter("u_ground_horizon", ground_hor)
		_sky_shader_mat.set_shader_parameter("u_ground_bottom", ground_bot)
		_sky_shader_mat.set_shader_parameter("u_sun_dir", sky_sun_dir)
		_sky_shader_mat.set_shader_parameter("u_moon_dir", sky_moon_dir)
		_sky_shader_mat.set_shader_parameter("u_cloud_density", cloud_density_override)
		_sky_shader_mat.set_shader_parameter("u_cloud_color", Color("#F2F6FA").lerp(Color("#FFD5AC"), dusk_factor * 0.55) * weather_sky_tint)
		_sky_shader_mat.set_shader_parameter("u_day_factor", day_factor)
		_sky_shader_mat.set_shader_parameter("u_dusk_factor", dusk_factor)
		_sky_shader_mat.set_shader_parameter("u_fair_weight", cloud_fair_weight)
		_sky_shader_mat.set_shader_parameter("u_normal_weight", cloud_normal_weight)
		_sky_shader_mat.set_shader_parameter("u_storm_weight", cloud_storm_weight)
		_sky_shader_mat.set_shader_parameter("u_cloud_speed", cloud_speed)
		_sky_shader_mat.set_shader_parameter("u_star_intensity", star_intensity)
		_sky_shader_mat.set_shader_parameter("u_sky_time_angle", time_of_day * TAU)
		_sky_shader_mat.set_shader_parameter("u_lightning_flash", lightning_flash_sky)
	elif _sky_mat != null:
		_sky_mat.sky_top_color = sky_top
		_sky_mat.sky_horizon_color = sky_hor
		_sky_mat.ground_horizon_color = ground_hor
		_sky_mat.ground_bottom_color = ground_bot

	if is_underwater:
		var uw_t := clampf(underwater_depth / 10.0, 0.0, 1.0)
		var uw_col := Color("#0E5D85").lerp(Color("#052842"), uw_t)
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color("#2480A8").lerp(Color("#0D3B56"), uw_t)
		_env.ambient_light_energy = 0.72
		_env.fog_light_color = uw_col
		_env.fog_density = lerpf(0.046, 0.092, uw_t)
		_env.fog_aerial_perspective = 0.0
		_env.fog_height_density = 0.0
		_env.fog_sky_affect = 0.96
	elif _is_underground_cave or is_fire_cave:
		var prof := UndergroundLayerSystem.get_layer_visual_profile(_underground_layer_id if _is_underground_cave else "hollow")
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = prof.get("ambient_color", Color(0.28, 0.32, 0.38))
		_env.ambient_light_energy = float(prof.get("ambient_energy", 0.58))
		_env.fog_light_color = prof.get("fog_color", Color(0.06, 0.08, 0.11))
		_env.fog_density = float(prof.get("fog_density", 0.011))
		_env.fog_aerial_perspective = 0.0
		_env.fog_height_density = 0.0
		_env.fog_sky_affect = 0.98
		_sun_light.light_energy *= float(prof.get("sun_energy_mult", 0.0))
		_sun_light.shadow_enabled = false
	else:
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_env.ambient_light_sky_contribution = 0.85
		_env.ambient_light_color = Color("#1F3654").lerp(Color("#93B2CE"), day_factor).lerp(Color("#CC9B70"), dusk_factor * 0.30)
		_env.ambient_light_energy = lerpf(0.20, 0.36, day_factor) * weather_ambient_mult
		_env.fog_light_color = sky_hor
		_env.fog_density = clampf(lerpf(base_fog_density * 1.18, base_fog_density * 0.78, day_factor) * weather_fog_mult, 0.00028, 0.018)
		_env.fog_aerial_perspective = 0.68
		_env.fog_sun_scatter = 0.28
		_env.fog_height = 54.0
		_env.fog_height_density = clampf(0.0065 * weather_fog_mult, 0.0, 0.05)
		_env.fog_sky_affect = 0.12
		_env.volumetric_fog_albedo = sky_hor.lerp(Color(0.95, 0.90, 0.84), dusk_factor * 0.45)
	var aerial_col := Color("#162840").lerp(Color("#6F99C4"), day_factor).lerp(Color("#C98A5E"), dusk_factor * 0.58) * weather_sky_tint
	HollowMaterials.set_atmosphere_params(sky_hor, aerial_col, dusk_factor)
	HollowMaterials.set_water_sky_reflect(sky_hor.lerp(sky_top, 0.45))
