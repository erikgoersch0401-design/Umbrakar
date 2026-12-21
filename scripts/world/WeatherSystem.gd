class_name WeatherSystem
extends Node3D

## Datengetriebenes Wetter-Fundament fuer Umbrakar: Hollow (v0.5.0).
## Zustaende: Klar, Bewoelkt, Regen, Nebel, Gewitter, Schnee (in der Hoehe).
## Beeinflusst Windstaerke, Naesse, Nebeldichte, Sonnenlicht & Niederschlagspartikel.
## In den Einstellungen abschaltbar (SettingsStore.weather_enabled) und per F10 umschaltbar.

signal weather_changed(state_name: String)

const WEATHER_ORDER := ["Klar", "Bewölkt", "Regen", "Nebel", "Gewitter", "Schnee", "Aschenregen"]

const WEATHER_STATES := {
	"Klar": {
		"wind_strength": 0.25,
		"rain_wetness": 0.0,
		"fog_density_mult": 1.0,
		"sun_energy_mult": 1.0,
		"ambient_mult": 1.0,
		"sky_tint": Color(1.0, 1.0, 1.0),
		"precip": "none"
	},
	"Bewölkt": {
		"wind_strength": 0.45,
		"rain_wetness": 0.12,
		"fog_density_mult": 1.45,
		"sun_energy_mult": 0.62,
		"ambient_mult": 1.05,
		"sky_tint": Color(0.76, 0.80, 0.85),
		"precip": "none"
	},
	"Regen": {
		"wind_strength": 0.78,
		"rain_wetness": 0.85,
		"fog_density_mult": 2.15,
		"sun_energy_mult": 0.44,
		"ambient_mult": 0.92,
		"sky_tint": Color(0.56, 0.62, 0.70),
		"precip": "rain"
	},
	"Nebel": {
		"wind_strength": 0.18,
		"rain_wetness": 0.30,
		"fog_density_mult": 4.4,
		"sun_energy_mult": 0.52,
		"ambient_mult": 1.02,
		"sky_tint": Color(0.72, 0.78, 0.84),
		"precip": "none"
	},
	"Gewitter": {
		"wind_strength": 1.25,
		"rain_wetness": 1.0,
		"fog_density_mult": 2.8,
		"sun_energy_mult": 0.26,
		"ambient_mult": 0.78,
		"sky_tint": Color(0.38, 0.44, 0.54),
		"precip": "rain"
	},
	"Schnee": {
		"wind_strength": 0.55,
		"rain_wetness": 0.22,
		"fog_density_mult": 2.4,
		"sun_energy_mult": 0.70,
		"ambient_mult": 1.12,
		"sky_tint": Color(0.84, 0.89, 0.96),
		"precip": "snow"
	},
	"Aschenregen": {
		"wind_strength": 0.42,
		"rain_wetness": 0.08,
		"fog_density_mult": 2.6,
		"sun_energy_mult": 0.48,
		"ambient_mult": 0.82,
		"sky_tint": Color(0.68, 0.64, 0.62),
		"precip": "ash"
	}
}

var current_weather: String = "Klar"
var _rain_particles: CPUParticles3D = null
var _snow_particles: CPUParticles3D = null
var _ash_particles: CPUParticles3D = null
var _follow_target: Node3D = null


func _ready() -> void:
	_build_particles()
	apply_weather(current_weather)


func set_follow_target(node: Node3D) -> void:
	_follow_target = node


func _process(_delta: float) -> void:
	if _follow_target != null and is_instance_valid(_follow_target):
		global_position = _follow_target.global_position + Vector3(0.0, 14.0, 0.0)


func is_weather_enabled() -> bool:
	if not is_inside_tree():
		return true
	var ss := get_node_or_null("/root/SettingsStore")
	if ss != null and "weather_enabled" in ss:
		return bool(ss.weather_enabled)
	return true


func get_state_params(state_name: String = "") -> Dictionary:
	var key := state_name if not state_name.is_empty() else current_weather
	if not WEATHER_STATES.has(key):
		return WEATHER_STATES["Klar"]
	return WEATHER_STATES[key]


func cycle_weather() -> String:
	var idx := WEATHER_ORDER.find(current_weather)
	var next_idx := (idx + 1) % WEATHER_ORDER.size()
	apply_weather(WEATHER_ORDER[next_idx])
	return current_weather


func apply_weather(state_name: String) -> void:
	if not is_weather_enabled():
		current_weather = "Klar"
	elif WEATHER_STATES.has(state_name):
		current_weather = state_name
	else:
		current_weather = "Klar"

	var p: Dictionary = WEATHER_STATES[current_weather]
	HollowMaterials.set_global_weather_params(float(p["wind_strength"]), float(p["rain_wetness"]))

	var precip: String = str(p["precip"])
	if _rain_particles != null:
		_rain_particles.emitting = (precip == "rain")
	if _snow_particles != null:
		_snow_particles.emitting = (precip == "snow")
	if _ash_particles != null:
		_ash_particles.emitting = (precip == "ash")
	weather_changed.emit(current_weather)


func _build_particles() -> void:
	# Dezente Regen-Straehnen (CPUParticles3D -> funktioniert in Forward+ UND OpenGL3!)
	_rain_particles = CPUParticles3D.new()
	_rain_particles.amount = 180
	_rain_particles.lifetime = 0.85
	_rain_particles.emitting = false
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(22.0, 2.0, 22.0)
	_rain_particles.direction = Vector3(0.18, -1.0, 0.08).normalized()
	_rain_particles.spread = 4.0
	_rain_particles.initial_velocity_min = 24.0
	_rain_particles.initial_velocity_max = 30.0
	var r_mesh := BoxMesh.new()
	r_mesh.size = Vector3(0.03, 0.85, 0.03)
	var r_mat := StandardMaterial3D.new()
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.albedo_color = Color(0.75, 0.86, 0.96, 0.42)
	r_mesh.material = r_mat
	_rain_particles.mesh = r_mesh
	add_child(_rain_particles)

	# Sanfter Schneefall fuer hohe Lagen / Schnee-Wetter
	_snow_particles = CPUParticles3D.new()
	_snow_particles.amount = 120
	_snow_particles.lifetime = 3.2
	_snow_particles.emitting = false
	_snow_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow_particles.emission_box_extents = Vector3(22.0, 2.0, 22.0)
	_snow_particles.direction = Vector3(0.22, -1.0, 0.14).normalized()
	_snow_particles.spread = 18.0
	_snow_particles.initial_velocity_min = 3.5
	_snow_particles.initial_velocity_max = 5.5
	var s_mesh := SphereMesh.new()
	s_mesh.radius = 0.055
	s_mesh.height = 0.11
	s_mesh.radial_segments = 6
	s_mesh.rings = 4
	var s_mat := StandardMaterial3D.new()
	s_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.72)
	s_mesh.material = s_mat
	_snow_particles.mesh = s_mesh
	add_child(_snow_particles)

	# Schwebende graue Ascheflocken (Aschenregen / Ascheforst)
	_ash_particles = CPUParticles3D.new()
	_ash_particles.amount = 140
	_ash_particles.lifetime = 3.8
	_ash_particles.emitting = false
	_ash_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_ash_particles.emission_box_extents = Vector3(22.0, 2.0, 22.0)
	_ash_particles.direction = Vector3(0.35, -0.78, 0.18).normalized()
	_ash_particles.spread = 28.0
	_ash_particles.initial_velocity_min = 2.0
	_ash_particles.initial_velocity_max = 4.2
	var a_mesh := BoxMesh.new()
	a_mesh.size = Vector3(0.08, 0.03, 0.08)
	var a_mat := StandardMaterial3D.new()
	a_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	a_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	a_mat.albedo_color = Color(0.56, 0.54, 0.52, 0.78)
	a_mesh.material = a_mat
	_ash_particles.mesh = a_mesh
	add_child(_ash_particles)
