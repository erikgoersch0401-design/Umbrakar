class_name DayNightCycle
extends Node

## Dynamischer 35-Minuten-Tag/Nacht-Zyklus (2.100 s Echtzeit; Sonne, Mond, Himmel, Nebel).
## Zulaessige Spielstart-Zeiten: 07:00, 15:00 und 19:00 Uhr (Standard: Tag 1, 07:00 Uhr).

const ALLOWED_START_HOURS: Array[int] = [7, 15, 19]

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

var _sun_light: DirectionalLight3D = null
var _world_env: WorldEnvironment = null
var _sky_mat: ProceduralSkyMaterial = null
var _sky_shader_mat: ShaderMaterial = null
var _env: Environment = null


func setup(sun_light: DirectionalLight3D, world_env: WorldEnvironment) -> void:
	_sun_light = sun_light
	_world_env = world_env
	if _world_env != null and _world_env.environment != null:
		_env = _world_env.environment
		if _env.sky != null:
			if _env.sky.sky_material is ShaderMaterial:
				_sky_shader_mat = _env.sky.sky_material as ShaderMaterial
			elif _env.sky.sky_material is ProceduralSkyMaterial:
				_sky_mat = _env.sky.sky_material as ProceduralSkyMaterial
	_apply_lighting()


func set_weather_modifiers(sun_mult: float, fog_mult: float, amb_mult: float, sky_tint: Color) -> void:
	weather_sun_mult = sun_mult
	weather_fog_mult = fog_mult
	weather_ambient_mult = amb_mult
	weather_sky_tint = sky_tint
	_apply_lighting()


func set_underwater(active: bool, depth: float = 0.0) -> void:
	if is_underwater == active and absf(underwater_depth - depth) < 0.25:
		return
	is_underwater = active
	underwater_depth = maxf(0.0, depth)
	_apply_lighting()


func set_fire_cave(active: bool) -> void:
	if is_fire_cave == active:
		return
	is_fire_cave = active
	_apply_lighting()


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


func _process(delta: float) -> void:
	if paused:
		return
	time_of_day += delta / DAY_CYCLE_SECONDS
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		day_count += 1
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
		_sun_light.light_energy = lerpf(0.55, 1.42, day_factor) * weather_sun_mult
		_sun_light.shadow_enabled = true
	else:
		_sun_light.rotation = Vector3(-0.72, -0.65, 0.0)
		_sun_light.light_color = Color("#7FB2E8")
		_sun_light.light_energy = 0.30 * weather_sun_mult
		_sun_light.shadow_enabled = false

	# Satte, natuerliche Tages- und warm-goldene Abendstimmung (nicht ausgewaschen!)
	var day_sky_top := Color("#1B589E")
	var day_sky_hor := Color("#7FAECF")
	var dusk_sky_top := Color("#213560")
	var dusk_sky_hor := Color("#D88952")
	var night_sky_top := Color("#071426")
	var night_sky_hor := Color("#132A48")

	var sky_top := night_sky_top.lerp(day_sky_top, day_factor).lerp(dusk_sky_top, dusk_factor * 0.55) * weather_sky_tint
	var sky_hor := night_sky_hor.lerp(day_sky_hor, day_factor).lerp(dusk_sky_hor, dusk_factor * 0.68) * weather_sky_tint
	var ground_hor := sky_hor.darkened(0.06)
	var ground_bot := Color("#06131E").lerp(Color("#1A303D"), day_factor)

	if _sky_shader_mat != null:
		_sky_shader_mat.set_shader_parameter("u_sky_top", sky_top)
		_sky_shader_mat.set_shader_parameter("u_sky_horizon", sky_hor)
		_sky_shader_mat.set_shader_parameter("u_ground_horizon", ground_hor)
		_sky_shader_mat.set_shader_parameter("u_ground_bottom", ground_bot)
		_sky_shader_mat.set_shader_parameter("u_sun_dir", -_sun_light.global_transform.basis.z.normalized() if _sun_light.is_inside_tree() else Vector3(0.3, 0.6, -0.7).normalized())
		_sky_shader_mat.set_shader_parameter("u_cloud_density", clampf(lerpf(0.38, 0.78, 1.0 - weather_sun_mult), 0.34, 0.85))
		_sky_shader_mat.set_shader_parameter("u_cloud_color", Color("#F2F6FA").lerp(Color("#FFD5AC"), dusk_factor * 0.55) * weather_sky_tint)
		_sky_shader_mat.set_shader_parameter("u_day_factor", day_factor)
	elif _sky_mat != null:
		_sky_mat.sky_top_color = sky_top
		_sky_mat.sky_horizon_color = sky_hor
		_sky_mat.ground_horizon_color = ground_hor
		_sky_mat.ground_bottom_color = ground_bot

	if is_underwater:
		var uw_t := clampf(underwater_depth / 10.0, 0.0, 1.0)
		var uw_col := Color("#0D4F62").lerp(Color("#05222F"), uw_t)
		_env.ambient_light_color = Color("#1F6B82").lerp(Color("#0B2F3E"), uw_t)
		_env.ambient_light_energy = 0.58
		_env.fog_light_color = uw_col
		_env.fog_density = lerpf(0.062, 0.115, uw_t)
		_env.fog_height_density = 0.0
		_env.fog_sky_affect = 0.94
	elif is_fire_cave:
		_env.ambient_light_color = Color("#9E4D2D")
		_env.ambient_light_energy = 0.86
		_env.fog_light_color = Color("#42180C")
		_env.fog_density = 0.018
		_env.fog_height_density = 0.0
		_env.fog_sky_affect = 0.92
	else:
		_env.ambient_light_color = Color("#1F3654").lerp(Color("#93B2CE"), day_factor).lerp(Color("#CC9B70"), dusk_factor * 0.30)
		_env.ambient_light_energy = lerpf(0.22, 0.30, day_factor) * weather_ambient_mult
		_env.fog_light_color = sky_hor
		_env.fog_density = clampf(lerpf(base_fog_density * 1.4, base_fog_density, day_factor) * weather_fog_mult, 0.00045, 0.020)
		_env.fog_height = 46.0
		_env.fog_height_density = clampf(0.0085 * weather_fog_mult, 0.0, 0.06)
		_env.fog_sky_affect = 0.12
