class_name WeatherSystem
extends Node3D

## Datengetriebenes Wettersystem fuer Umbrakar: Hollow (Phase 3, Etappe 4).
## Alle 9 PDF-Wetterarten in EINEM System (+ Schnee & Aschenregen):
##   Klar, Bewoelkt, Niesel, Regen, Gewitter, Nebel, Leichter Wind, Starker Wind, Tornado
## Sanfte 6,0 s Uebergaenge, biom-gewichtete Automatik, 3D-Blitzlichter, Wind-/Sandpartikel,
## Tornado-Trichter (Warnphase, Drehung, lokale Zugkraft — KEINE Bauzerstoerung!).

signal weather_changed(state_name: String)

const TRANSITION_DURATION := 6.0
const AUTO_CYCLE_INTERVAL := 180.0
const TORNADO_BUILDING_DESTRUCTION := false

const CORE_WEATHER_TYPES := [
	"Klar", "Bewölkt", "Niesel", "Regen", "Gewitter",
	"Nebel", "Leichter Wind", "Starker Wind", "Tornado"
]

const WEATHER_ORDER := [
	"Klar", "Bewölkt", "Niesel", "Regen", "Gewitter",
	"Nebel", "Leichter Wind", "Starker Wind", "Tornado",
	"Schnee", "Aschenregen"
]

const WEATHER_STATES := {
	"Klar": {
		"wind_strength": 0.22,
		"rain_wetness": 0.0,
		"fog_density_mult": 1.0,
		"sun_energy_mult": 1.05,
		"ambient_mult": 1.02,
		"sky_tint": Color(1.0, 0.99, 0.96),
		"precip": "none",
		"wind_push": 0.0,
		"cloud_fair": 1.0,
		"cloud_normal": 0.0,
		"cloud_storm": 0.0,
		"cloud_density": 0.30
	},
	"Bewölkt": {
		"wind_strength": 0.45,
		"rain_wetness": 0.12,
		"fog_density_mult": 1.45,
		"sun_energy_mult": 0.62,
		"ambient_mult": 1.05,
		"sky_tint": Color(0.76, 0.80, 0.85),
		"precip": "none",
		"wind_push": 0.0,
		"cloud_fair": 0.10,
		"cloud_normal": 0.90,
		"cloud_storm": 0.0,
		"cloud_density": 0.72
	},
	"Niesel": {
		"wind_strength": 0.52,
		"rain_wetness": 0.48,
		"fog_density_mult": 1.85,
		"sun_energy_mult": 0.56,
		"ambient_mult": 0.96,
		"sky_tint": Color(0.66, 0.72, 0.79),
		"precip": "drizzle",
		"wind_push": 0.25,
		"cloud_fair": 0.0,
		"cloud_normal": 0.80,
		"cloud_storm": 0.20,
		"cloud_density": 0.80
	},
	"Regen": {
		"wind_strength": 0.78,
		"rain_wetness": 0.88,
		"fog_density_mult": 1.78,
		"sun_energy_mult": 0.42,
		"ambient_mult": 0.86,
		"sky_tint": Color(0.56, 0.64, 0.74),
		"precip": "rain",
		"wind_push": 0.55,
		"cloud_fair": 0.0,
		"cloud_normal": 0.30,
		"cloud_storm": 0.70,
		"cloud_density": 0.88
	},
	"Gewitter": {
		"wind_strength": 1.32,
		"rain_wetness": 1.0,
		"fog_density_mult": 2.25,
		"sun_energy_mult": 0.24,
		"ambient_mult": 0.74,
		"sky_tint": Color(0.36, 0.44, 0.56),
		"precip": "rain",
		"wind_push": 1.4,
		"cloud_fair": 0.0,
		"cloud_normal": 0.05,
		"cloud_storm": 0.95,
		"cloud_density": 0.96
	},
	"Nebel": {
		"wind_strength": 0.18,
		"rain_wetness": 0.35,
		"fog_density_mult": 2.95,
		"sun_energy_mult": 0.56,
		"ambient_mult": 0.96,
		"sky_tint": Color(0.70, 0.77, 0.85),
		"precip": "none",
		"wind_push": 0.0,
		"cloud_fair": 0.0,
		"cloud_normal": 0.85,
		"cloud_storm": 0.15,
		"cloud_density": 0.76
	},
	"Leichter Wind": {
		"wind_strength": 0.88,
		"rain_wetness": 0.0,
		"fog_density_mult": 1.15,
		"sun_energy_mult": 0.92,
		"ambient_mult": 1.0,
		"sky_tint": Color(0.90, 0.94, 0.98),
		"precip": "wind_leaves",
		"wind_push": 0.85,
		"cloud_fair": 0.70,
		"cloud_normal": 0.30,
		"cloud_storm": 0.0,
		"cloud_density": 0.44
	},
	"Starker Wind": {
		"wind_strength": 1.65,
		"rain_wetness": 0.05,
		"fog_density_mult": 1.95,
		"sun_energy_mult": 0.72,
		"ambient_mult": 0.94,
		"sky_tint": Color(0.74, 0.78, 0.82),
		"precip": "wind_sand",
		"wind_push": 2.6,
		"cloud_fair": 0.0,
		"cloud_normal": 0.70,
		"cloud_storm": 0.30,
		"cloud_density": 0.78
	},
	"Tornado": {
		"wind_strength": 2.25,
		"rain_wetness": 0.42,
		"fog_density_mult": 3.1,
		"sun_energy_mult": 0.30,
		"ambient_mult": 0.72,
		"sky_tint": Color(0.42, 0.46, 0.50),
		"precip": "wind_sand",
		"wind_push": 4.2,
		"cloud_fair": 0.0,
		"cloud_normal": 0.10,
		"cloud_storm": 0.90,
		"cloud_density": 0.95
	},
	"Schnee": {
		"wind_strength": 0.55,
		"rain_wetness": 0.22,
		"fog_density_mult": 2.4,
		"sun_energy_mult": 0.70,
		"ambient_mult": 1.12,
		"sky_tint": Color(0.84, 0.89, 0.96),
		"precip": "snow",
		"wind_push": 0.35,
		"cloud_fair": 0.0,
		"cloud_normal": 0.82,
		"cloud_storm": 0.18,
		"cloud_density": 0.82
	},
	"Aschenregen": {
		"wind_strength": 0.42,
		"rain_wetness": 0.08,
		"fog_density_mult": 2.6,
		"sun_energy_mult": 0.48,
		"ambient_mult": 0.82,
		"sky_tint": Color(0.68, 0.64, 0.62),
		"precip": "ash",
		"wind_push": 0.25,
		"cloud_fair": 0.0,
		"cloud_normal": 0.15,
		"cloud_storm": 0.85,
		"cloud_density": 0.92
	}
}

var current_weather: String = "Klar"
var target_weather: String = "Klar"
var auto_weather_enabled: bool = false
var tornado_phase: String = "off" # off, warning, active
var tornado_warning_timer: float = 0.0
var wind_direction := Vector3(0.84, 0.0, 0.54).normalized()

var _rain_particles: CPUParticles3D = null
var _drizzle_particles: CPUParticles3D = null
var _snow_particles: CPUParticles3D = null
var _ash_particles: CPUParticles3D = null
var _wind_particles: CPUParticles3D = null
var _lightning_bolt: MeshInstance3D = null
var _lightning_light: OmniLight3D = null
var _tornado_root: Node3D = null
var _tornado_offset := Vector3(26.0, 0.0, -34.0)
var _tornado_spin: float = 0.0
var _lightning_timer: float = 0.0
var _lightning_flash: float = 0.0
var _transition_t: float = 1.0
var _auto_timer: float = 0.0
var _blend_params: Dictionary = {}
var _from_params: Dictionary = {}
var _follow_target: Node3D = null
var paused: bool = false


func set_paused(p: bool) -> void:
	paused = p


func is_paused() -> bool:
	return paused


func _ready() -> void:
	_blend_params = WEATHER_STATES["Klar"].duplicate(true)
	_from_params = WEATHER_STATES["Klar"].duplicate(true)
	_build_particles()
	_build_lightning_fx()
	_build_tornado_funnel()
	apply_weather(current_weather, true)


func set_follow_target(node: Node3D) -> void:
	_follow_target = node


func _process(delta: float) -> void:
	if paused:
		return
	if _follow_target != null and is_instance_valid(_follow_target):
		global_position = _follow_target.global_position + Vector3(0.0, 14.0, 0.0)

	# Sanfte 6,0-s-Interpolation zwischen Wetterzustaenden
	if _transition_t < 1.0:
		_transition_t = minf(1.0, _transition_t + delta / TRANSITION_DURATION)
		var tgt: Dictionary = WEATHER_STATES.get(target_weather, WEATHER_STATES["Klar"])
		_blend_params["wind_strength"] = lerpf(float(_from_params["wind_strength"]), float(tgt["wind_strength"]), _transition_t)
		_blend_params["rain_wetness"] = lerpf(float(_from_params["rain_wetness"]), float(tgt["rain_wetness"]), _transition_t)
		_blend_params["fog_density_mult"] = lerpf(float(_from_params["fog_density_mult"]), float(tgt["fog_density_mult"]), _transition_t)
		_blend_params["sun_energy_mult"] = lerpf(float(_from_params["sun_energy_mult"]), float(tgt["sun_energy_mult"]), _transition_t)
		_blend_params["ambient_mult"] = lerpf(float(_from_params["ambient_mult"]), float(tgt["ambient_mult"]), _transition_t)
		_blend_params["wind_push"] = lerpf(float(_from_params.get("wind_push", 0.0)), float(tgt.get("wind_push", 0.0)), _transition_t)
		_blend_params["sky_tint"] = (_from_params["sky_tint"] as Color).lerp(tgt["sky_tint"] as Color, _transition_t)
		_blend_params["cloud_fair"] = lerpf(float(_from_params.get("cloud_fair", 1.0)), float(tgt.get("cloud_fair", 1.0)), _transition_t)
		_blend_params["cloud_normal"] = lerpf(float(_from_params.get("cloud_normal", 0.0)), float(tgt.get("cloud_normal", 0.0)), _transition_t)
		_blend_params["cloud_storm"] = lerpf(float(_from_params.get("cloud_storm", 0.0)), float(tgt.get("cloud_storm", 0.0)), _transition_t)
		_blend_params["cloud_density"] = lerpf(float(_from_params.get("cloud_density", 0.30)), float(tgt.get("cloud_density", 0.30)), _transition_t)
		HollowMaterials.set_global_weather_params(float(_blend_params["wind_strength"]), float(_blend_params["rain_wetness"]))

	# Gewitter-3D-Blitzlicht
	if current_weather == "Gewitter" and is_weather_enabled():
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(2.8, 6.5)
			trigger_lightning_flash()
	if _lightning_flash > 0.0:
		_lightning_flash = maxf(0.0, _lightning_flash - delta * 4.2)
		if _lightning_bolt != null:
			_lightning_bolt.visible = _lightning_flash > 0.08
		if _lightning_light != null:
			_lightning_light.light_energy = _lightning_flash * 14.0
			_lightning_light.visible = _lightning_flash > 0.02

	# Tornado-Warnphase & rotierender Trichter (KEINE Bauzerstoerung!)
	if current_weather == "Tornado" and is_weather_enabled():
		if tornado_phase == "warning":
			tornado_warning_timer -= delta
			if tornado_warning_timer <= 0.0:
				tornado_phase = "active"
		_tornado_spin += delta * 2.8
		if _tornado_root != null:
			_tornado_root.visible = true
			_tornado_root.position = Vector3(_tornado_offset.x, -16.0, _tornado_offset.z)
			_tornado_root.rotation.y = _tornado_spin
			var pulse := 1.0 + sin(_tornado_spin * 1.4) * 0.06
			_tornado_root.scale = Vector3(pulse, 1.0, pulse)
	else:
		if _tornado_root != null:
			_tornado_root.visible = false
		tornado_phase = "off"

	# Optionales biom-gewichtetes Auto-Wetter
	if auto_weather_enabled and is_weather_enabled():
		_auto_timer += delta
		if _auto_timer >= AUTO_CYCLE_INTERVAL:
			_auto_timer = 0.0
			transition_to_weather(pick_biome_weighted_weather(TerrainGenerator.BIOME_FOREST))


func get_sky_cloud_params() -> Dictionary:
	var src: Dictionary = _blend_params if not _blend_params.is_empty() else WEATHER_STATES.get(current_weather, WEATHER_STATES["Klar"])
	return {
		"cloud_fair": float(src.get("cloud_fair", 1.0)),
		"cloud_normal": float(src.get("cloud_normal", 0.0)),
		"cloud_storm": float(src.get("cloud_storm", 0.0)),
		"cloud_density": float(src.get("cloud_density", 0.30)),
		"wind_strength": float(src.get("wind_strength", 0.22)),
		"lightning_flash": _lightning_flash
	}


func trigger_lightning_flash(offset_xz: Vector2 = Vector2(18.0, -32.0)) -> void:
	_lightning_flash = 1.0
	if _lightning_bolt != null:
		_lightning_bolt.position = Vector3(offset_xz.x, 12.0, offset_xz.y)
		_lightning_bolt.visible = true
	if _lightning_light != null:
		_lightning_light.position = Vector3(offset_xz.x, 18.0, offset_xz.y)
		_lightning_light.light_energy = 14.0
		_lightning_light.visible = true


func is_weather_enabled() -> bool:
	if not is_inside_tree():
		return true
	var ss := get_node_or_null("/root/SettingsStore")
	if ss != null and "weather_enabled" in ss:
		return bool(ss.weather_enabled)
	return true


func get_state_params(state_name: String = "") -> Dictionary:
	if state_name.is_empty() and not _blend_params.is_empty():
		return _blend_params
	var key := state_name if not state_name.is_empty() else current_weather
	if not WEATHER_STATES.has(key):
		return WEATHER_STATES["Klar"]
	return WEATHER_STATES[key]


func get_transition_progress() -> float:
	return _transition_t


func is_tornado_active() -> bool:
	return current_weather == "Tornado" and tornado_phase != "off" and is_weather_enabled()


func get_tornado_world_pos() -> Vector3:
	return global_position + Vector3(_tornado_offset.x, -14.0, _tornado_offset.z)


func has_building_destruction() -> bool:
	return TORNADO_BUILDING_DESTRUCTION


func get_wind_push_vector(player_pos: Vector3) -> Vector3:
	if not is_weather_enabled():
		return Vector3.ZERO
	var push := float(_blend_params.get("wind_push", 0.0))
	var v := wind_direction * push
	if is_tornado_active():
		var tpos := get_tornado_world_pos()
		var to_center := Vector3(tpos.x - player_pos.x, 0.0, tpos.z - player_pos.z)
		var dist := to_center.length()
		if dist > 1.5 and dist < 48.0:
			var pull_strength := clampf((48.0 - dist) / 48.0, 0.0, 1.0) * 5.2
			v += to_center.normalized() * pull_strength
	return v


func get_weather_summary() -> String:
	if current_weather == "Tornado" and tornado_phase == "warning":
		return "Tornado (Warnung)"
	if _transition_t < 0.99:
		return "%s (%d%%)" % [current_weather, int(round(_transition_t * 100.0))]
	return current_weather


func pick_biome_weighted_weather(biome_id: int) -> String:
	var pool: Array[String]
	match biome_id:
		TerrainGenerator.BIOME_SAND_MOUNTAIN:
			pool = ["Klar", "Klar", "Leichter Wind", "Starker Wind", "Starker Wind", "Tornado"]
		TerrainGenerator.BIOME_ASH_FOREST:
			pool = ["Aschenregen", "Aschenregen", "Bewölkt", "Nebel", "Starker Wind"]
		TerrainGenerator.BIOME_DWARF_FOREST:
			pool = ["Nebel", "Nebel", "Niesel", "Regen", "Bewölkt", "Leichter Wind"]
		TerrainGenerator.BIOME_MOUNTAIN, TerrainGenerator.BIOME_GIGANT:
			pool = ["Klar", "Bewölkt", "Leichter Wind", "Starker Wind", "Schnee", "Gewitter"]
		_:
			pool = ["Klar", "Klar", "Bewölkt", "Niesel", "Regen", "Nebel", "Gewitter", "Leichter Wind", "Starker Wind"]
	return pool[randi() % pool.size()]


func cycle_weather() -> String:
	var idx := WEATHER_ORDER.find(current_weather)
	var next_idx := (idx + 1) % WEATHER_ORDER.size()
	apply_weather(WEATHER_ORDER[next_idx], true)
	return current_weather


func transition_to_weather(state_name: String) -> void:
	apply_weather(state_name, false)


func apply_weather(state_name: String, instant: bool = true) -> void:
	var resolved := "Klar"
	if is_weather_enabled() and WEATHER_STATES.has(state_name):
		resolved = state_name

	_from_params = _blend_params.duplicate(true) if not _blend_params.is_empty() else WEATHER_STATES[current_weather].duplicate(true)
	current_weather = resolved
	target_weather = resolved
	var p: Dictionary = WEATHER_STATES[current_weather]

	if instant:
		_blend_params = p.duplicate(true)
		_transition_t = 1.0
		HollowMaterials.set_global_weather_params(float(p["wind_strength"]), float(p["rain_wetness"]))
	else:
		_transition_t = 0.0

	if current_weather == "Tornado":
		tornado_phase = "active" if instant else "warning"
		tornado_warning_timer = 0.0 if instant else 4.0
		if _tornado_root != null:
			_tornado_root.visible = is_weather_enabled()
	else:
		tornado_phase = "off"
		if _tornado_root != null:
			_tornado_root.visible = false

	var precip: String = str(p["precip"])
	if _rain_particles != null:
		_rain_particles.emitting = (precip == "rain")
	if _drizzle_particles != null:
		_drizzle_particles.emitting = (precip == "drizzle")
	if _snow_particles != null:
		_snow_particles.emitting = (precip == "snow")
	if _ash_particles != null:
		_ash_particles.emitting = (precip == "ash")
	if _wind_particles != null:
		_wind_particles.emitting = (precip == "wind_leaves" or precip == "wind_sand")
	if current_weather != "Gewitter" and _lightning_bolt != null:
		_lightning_bolt.visible = false
	if current_weather != "Gewitter" and _lightning_light != null:
		_lightning_light.visible = false

	weather_changed.emit(current_weather)


func _build_particles() -> void:
	# Feine schraege, windausgerichtete Regen-Straehnen ohne Schatten-Draw-Call-Last (Ziel 11)
	_rain_particles = CPUParticles3D.new()
	_rain_particles.amount = 280
	_rain_particles.lifetime = 0.72
	_rain_particles.emitting = false
	_rain_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain_particles.particle_flag_align_y = true
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(24.0, 2.5, 24.0)
	_rain_particles.direction = Vector3(0.24, -1.0, 0.10).normalized()
	_rain_particles.spread = 3.5
	_rain_particles.initial_velocity_min = 26.0
	_rain_particles.initial_velocity_max = 33.0
	var r_mesh := BoxMesh.new()
	r_mesh.size = Vector3(0.011, 1.05, 0.011)
	var r_mat := StandardMaterial3D.new()
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.albedo_color = Color(0.76, 0.85, 0.94, 0.30)
	r_mesh.material = r_mat
	_rain_particles.mesh = r_mesh
	add_child(_rain_particles)

	# Feiner Nieselregen
	_drizzle_particles = CPUParticles3D.new()
	_drizzle_particles.amount = 110
	_drizzle_particles.lifetime = 1.15
	_drizzle_particles.emitting = false
	_drizzle_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drizzle_particles.particle_flag_align_y = true
	_drizzle_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drizzle_particles.emission_box_extents = Vector3(20.0, 2.0, 20.0)
	_drizzle_particles.direction = Vector3(0.14, -1.0, 0.07).normalized()
	_drizzle_particles.spread = 6.0
	_drizzle_particles.initial_velocity_min = 13.0
	_drizzle_particles.initial_velocity_max = 17.0
	var d_mesh := BoxMesh.new()
	d_mesh.size = Vector3(0.014, 0.55, 0.014)
	var d_mat := StandardMaterial3D.new()
	d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	d_mat.albedo_color = Color(0.80, 0.89, 0.96, 0.30)
	d_mesh.material = d_mat
	_drizzle_particles.mesh = d_mesh
	add_child(_drizzle_particles)

	# Schneefall
	_snow_particles = CPUParticles3D.new()
	_snow_particles.amount = 120
	_snow_particles.lifetime = 3.2
	_snow_particles.emitting = false
	_snow_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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

	# Ascheflocken (Aschenregen / Ascheforst)
	_ash_particles = CPUParticles3D.new()
	_ash_particles.amount = 140
	_ash_particles.lifetime = 3.8
	_ash_particles.emitting = false
	_ash_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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

	# Wind-Blaetter / Sand-Boen (Leichter Wind / Starker Wind / Tornado)
	_wind_particles = CPUParticles3D.new()
	_wind_particles.amount = 110
	_wind_particles.lifetime = 2.2
	_wind_particles.emitting = false
	_wind_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wind_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wind_particles.emission_box_extents = Vector3(24.0, 10.0, 24.0)
	_wind_particles.direction = Vector3(0.92, -0.14, 0.36).normalized()
	_wind_particles.spread = 16.0
	_wind_particles.initial_velocity_min = 10.0
	_wind_particles.initial_velocity_max = 18.0
	var w_mesh := BoxMesh.new()
	w_mesh.size = Vector3(0.22, 0.04, 0.10)
	var w_mat := StandardMaterial3D.new()
	w_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	w_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	w_mat.albedo_color = Color(0.76, 0.70, 0.56, 0.62)
	w_mesh.material = w_mat
	_wind_particles.mesh = w_mesh
	add_child(_wind_particles)


func _build_lightning_fx() -> void:
	_lightning_bolt = MeshInstance3D.new()
	_lightning_bolt.name = "LightningBolt"
	_lightning_bolt.visible = false
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.25
	cyl.bottom_radius = 0.08
	cyl.height = 56.0
	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(0.88, 0.96, 1.0)
	lmat.emission_enabled = true
	lmat.emission = Color(0.72, 0.90, 1.0)
	lmat.emission_energy_multiplier = 4.0
	cyl.material = lmat
	_lightning_bolt.mesh = cyl
	add_child(_lightning_bolt)

	_lightning_light = OmniLight3D.new()
	_lightning_light.name = "LightningFlashLight"
	_lightning_light.visible = false
	_lightning_light.light_color = Color(0.78, 0.90, 1.0)
	_lightning_light.omni_range = 95.0
	_lightning_light.light_energy = 0.0
	add_child(_lightning_light)


func _build_tornado_funnel() -> void:
	_tornado_root = Node3D.new()
	_tornado_root.name = "TornadoFunnel"
	_tornado_root.visible = false
	var t_mat := StandardMaterial3D.new()
	t_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	t_mat.albedo_color = Color(0.36, 0.41, 0.46, 0.52)
	t_mat.roughness = 0.95
	t_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	for i in 10:
		var frac := float(i) / 9.0
		var ring := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.radial_segments = 16
		cyl.top_radius = lerpf(1.9, 13.5, pow(frac, 1.35))
		cyl.bottom_radius = lerpf(1.3, 11.2, pow(frac, 1.35))
		cyl.height = 5.4
		cyl.cap_top = false
		cyl.cap_bottom = false
		ring.mesh = cyl
		ring.material_override = t_mat
		ring.position = Vector3(sin(frac * 3.8) * 1.4, float(i) * 4.6, cos(frac * 3.4) * 1.4)
		_tornado_root.add_child(ring)

	add_child(_tornado_root)
