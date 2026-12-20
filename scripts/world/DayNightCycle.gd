class_name DayNightCycle
extends Node

## Dynamischer 20-Minuten-Tag/Nacht-Zyklus (Sonne, Mond, Himmel, Nebel).
## Startzeit neuer Welten: Tag 1, 10:30 Uhr.

var time_of_day: float = 10.5 / 24.0
var day_count: int = 1
var paused: bool = false

var _sun_light: DirectionalLight3D = null
var _world_env: WorldEnvironment = null
var _sky_mat: ProceduralSkyMaterial = null
var _env: Environment = null


func setup(sun_light: DirectionalLight3D, world_env: WorldEnvironment) -> void:
	_sun_light = sun_light
	_world_env = world_env
	if _world_env != null and _world_env.environment != null:
		_env = _world_env.environment
		if _env.sky != null and _env.sky.sky_material is ProceduralSkyMaterial:
			_sky_mat = _env.sky.sky_material as ProceduralSkyMaterial
	_apply_lighting()


func set_time_state(tod: float, day: int) -> void:
	time_of_day = fposmod(tod, 1.0)
	day_count = maxi(1, day)
	_apply_lighting()


const DAY_CYCLE_SECONDS := 1200.0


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

	# Sonnenwinkel: 0.25 = 06:00 (Horizont), 0.50 = 12:00 (Zenit), 0.75 = 18:00 (Horizont)
	var sun_phase := (time_of_day - 0.25) * TAU
	var sun_height := sin(sun_phase)
	var day_factor := clampf((sun_height + 0.14) / 0.55, 0.0, 1.0)
	var dusk_factor := clampf(1.0 - absf(sun_height) / 0.28, 0.0, 1.0)

	# Lichtquelle rotieren (tagsueber Sonne, nachts sanftes Mondlicht)
	if sun_height >= -0.06:
		var pitch := -clampf(sun_height, 0.08, 1.0) * (PI * 0.42)
		var yaw := (time_of_day - 0.5) * PI * 0.95 + 0.45
		_sun_light.rotation = Vector3(pitch, yaw, 0.0)
		_sun_light.light_color = Color("#FFE6BF").lerp(Color("#FFF8EE"), clampf(sun_height * 1.8, 0.0, 1.0))
		_sun_light.light_energy = lerpf(0.45, 1.24, day_factor)
		_sun_light.shadow_enabled = true
	else:
		_sun_light.rotation = Vector3(-0.72, -0.65, 0.0)
		_sun_light.light_color = Color("#7FB2E8")
		_sun_light.light_energy = 0.36
		_sun_light.shadow_enabled = false

	# Himmel & Nebel (stets im klaren blauen Umbrakar-Spektrum)
	var day_sky_top := Color("#3D7EB8")
	var day_sky_hor := Color("#9CCBE8")
	var dusk_sky_hor := Color("#6E8FB8")
	var night_sky_top := Color("#08172B")
	var night_sky_hor := Color("#163252")

	var sky_top := night_sky_top.lerp(day_sky_top, day_factor)
	var sky_hor := night_sky_hor.lerp(day_sky_hor, day_factor).lerp(dusk_sky_hor, dusk_factor * 0.45)

	if _sky_mat != null:
		_sky_mat.sky_top_color = sky_top
		_sky_mat.sky_horizon_color = sky_hor
		_sky_mat.ground_horizon_color = sky_hor.darkened(0.28)
		_sky_mat.ground_bottom_color = Color("#071521").lerp(Color("#1A3548"), day_factor)

	_env.ambient_light_color = Color("#213D5E").lerp(Color("#9EC4E6"), day_factor)
	_env.ambient_light_energy = lerpf(0.46, 0.62, day_factor)
	_env.fog_light_color = sky_hor
	_env.fog_density = lerpf(0.0052, 0.0030, day_factor)
