extends Node3D

## Hauptszene der prozeduralen 3D-Welt (Umbrakar: Hollow, Phase 3).
## Verbindet ChunkManager, DayNightCycle, TideCycle, PlayerController,
## DeltaStorage, WorldHUD, DebugOverlay (F3) & PauseMenu.

const AUTOSAVE_INTERVAL := 60.0

var world_data: Dictionary = {}
var delta_storage: DeltaStorage = null
var _autosave_timer: float = 0.0
var _hud_timer: float = 0.0
var _is_paused: bool = false
var _initialized: bool = false
var _distant_ocean: MeshInstance3D = null

@onready var chunk_manager: ChunkManager = $ChunkManager
@onready var day_night: DayNightCycle = $DayNightCycle
@onready var tide_cycle: TideCycle = $TideCycle
@onready var weather_system: WeatherSystem = $WeatherSystem
@onready var sun_moon_light: DirectionalLight3D = $SunMoonLight
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var player: PlayerController = $PlayerController
@onready var world_hud: Control = %WorldHUD
@onready var debug_overlay: Control = %DebugOverlay
@onready var pause_menu: Control = %WorldPauseMenu
@onready var settings_dialog: Control = %SettingsDialog


func _ready() -> void:
	_setup_distant_ocean()
	day_night.setup(sun_moon_light, world_env)
	tide_cycle.tide_changed.connect(_on_tide_changed)
	weather_system.weather_changed.connect(_on_weather_changed)
	weather_system.set_follow_target(player)
	player.chunk_manager = chunk_manager
	player.target_block_changed.connect(world_hud.set_target_block)
	player.hotbar_changed.connect(world_hud.set_active_slot)
	player.pause_requested.connect(_toggle_pause)
	player.block_modified.connect(_on_block_modified)

	pause_menu.resume_requested.connect(_resume_game)
	pause_menu.save_requested.connect(_on_save_clicked)
	pause_menu.settings_requested.connect(func(): settings_dialog.open_dialog())
	pause_menu.save_and_quit_requested.connect(_save_and_return_to_menu)

	var ss := get_node_or_null("/root/SettingsStore")
	if ss != null:
		ss.settings_changed.connect(_apply_performance_tuning)

	if not _initialized:
		var selected := WorldStore.get_selected_world()
		if selected.is_empty():
			WorldStore.load_worlds()
			selected = WorldStore.get_selected_world()
		load_world(selected)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F3:
			debug_overlay.toggle_overlay()
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F6:
			tide_cycle.set_tide_phase(0.75) # Ebbe Y=62
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F7:
			tide_cycle.set_tide_phase(0.0) # Normal Y=64
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F8:
			tide_cycle.set_tide_phase(0.25) # Flut Y=66
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F9:
			tide_cycle.time_scale = 20.0 if tide_cycle.time_scale < 2.0 else 1.0
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F10:
			weather_system.cycle_weather()
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()


func load_world(p_world_data: Dictionary, custom_base_dir: String = "", custom_render_radius: int = -1) -> void:
	world_data = p_world_data.duplicate(true)
	var world_id := str(world_data.get("id", "hollow-initial-world"))
	var world_seed := str(world_data.get("seed", "482917305"))
	var world_name := str(world_data.get("name", "Hollow - Erste Welt"))

	delta_storage = DeltaStorage.new(world_id, custom_base_dir)
	var state := delta_storage.load_world_state()

	var spawn_pos: Vector3
	var yaw := 0.25
	var pitch := -0.14
	var hotbar_slot := 0
	var tod := 10.5 / 24.0
	var day_num := 1
	var tide_phase := 0.0

	var temp_gen := TerrainGenerator.new(world_seed)
	if not state.is_empty():
		var pp = state.get("player_position", [])
		if typeof(pp) == TYPE_ARRAY and pp.size() == 3:
			spawn_pos = Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
		else:
			spawn_pos = temp_gen.find_spawn_position()
		yaw = float(state.get("player_yaw", 0.25))
		pitch = float(state.get("player_pitch", -0.14))
		hotbar_slot = int(state.get("selected_hotbar_slot", 0))
		tod = float(state.get("time_of_day", 10.5 / 24.0))
		day_num = int(state.get("day_count", 1))
		tide_phase = float(state.get("tide_phase", 0.0))
	else:
		spawn_pos = temp_gen.find_spawn_position()

	chunk_manager.initialize_world(world_seed, delta_storage, spawn_pos, custom_render_radius)
	day_night.set_time_state(tod, day_num)
	tide_cycle.set_tide_phase(tide_phase)
	player.set_spawn_state(spawn_pos, yaw, pitch, hotbar_slot)
	world_hud.set_world_header(world_name, world_seed)
	_apply_performance_tuning()
	_refresh_hud_meta()

	_initialized = true
	_is_paused = false
	day_night.paused = false
	tide_cycle.paused = false
	player.set_paused(false)
	world_hud.visible = true
	pause_menu.close_menu()


func save_current_world() -> bool:
	if not _initialized or delta_storage == null:
		return false
	var ok_chunks := delta_storage.save_dirty_chunks()
	var pos := player.global_position
	var ok_state := delta_storage.save_world_state({
		"seed": str(world_data.get("seed", "482917305")),
		"player_position": [pos.x, pos.y, pos.z],
		"player_yaw": player.get_yaw(),
		"player_pitch": player.get_pitch(),
		"selected_hotbar_slot": player.selected_slot,
		"time_of_day": day_night.time_of_day,
		"day_count": day_night.day_count,
		"tide_phase": tide_cycle.phase_normalized
	})
	WorldStore.update_world_play_stats(
		str(world_data.get("id", "")),
		delta_storage.get_modified_chunk_count()
	)
	return ok_chunks and ok_state


func _process(delta: float) -> void:
	if not _initialized:
		return
	_update_distant_ocean()
	_update_underwater_mood()
	_update_compass_bar()
	_hud_timer += delta
	if _hud_timer >= 0.25:
		_hud_timer = 0.0
		_refresh_hud_meta()

	if not _is_paused:
		_autosave_timer += delta
		if _autosave_timer >= AUTOSAVE_INTERVAL:
			_autosave_timer = 0.0
			save_current_world()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_current_world()


func _setup_distant_ocean() -> void:
	_distant_ocean = MeshInstance3D.new()
	_distant_ocean.name = "DistantOcean"
	var plane := PlaneMesh.new()
	plane.size = Vector2(3200.0, 3200.0)
	plane.subdivide_width = 96
	plane.subdivide_depth = 96
	_distant_ocean.mesh = plane
	_distant_ocean.material_override = HollowMaterials.get_distant_water_material()
	_distant_ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_distant_ocean.sorting_offset = -200.0
	_distant_ocean.position = Vector3(0.0, float(TerrainGenerator.SEA_LEVEL) + 0.16, 0.0)
	add_child(_distant_ocean)


func _update_distant_ocean() -> void:
	if _distant_ocean == null or player == null:
		return
	var px := floorf(player.global_position.x / 16.0) * 16.0
	var pz := floorf(player.global_position.z / 16.0) * 16.0
	var wy := float(TerrainGenerator.SEA_LEVEL) + tide_cycle.get_tide_offset() + 0.16
	_distant_ocean.position = Vector3(px, wy, pz)
	var mat := _distant_ocean.material_override as ShaderMaterial
	if mat != null and chunk_manager != null:
		mat.set_shader_parameter("u_ocean_center", Vector2(player.global_position.x, player.global_position.z))
		var inner_r := maxf(24.0, chunk_manager.get_loaded_min_radius_meters() - 6.0)
		mat.set_shader_parameter("u_ocean_inner_radius", inner_r)


func _update_underwater_mood() -> void:
	if day_night == null or player == null or chunk_manager == null or chunk_manager.generator == null:
		return
	var water_lvl := float(TerrainGenerator.SEA_LEVEL) + tide_cycle.get_tide_offset()
	var eye := player.get_eye_position()
	var col_sy := int(chunk_manager.generator.get_column_info(int(floor(eye.x)), int(floor(eye.z)))["surface_y"])
	var submerged := (eye.y < water_lvl - 0.05) and (float(col_sy) < water_lvl + 0.2)
	day_night.set_underwater(submerged, maxf(0.0, water_lvl - eye.y))


func _on_tide_changed(_water_level: float, _label: String) -> void:
	if chunk_manager != null:
		chunk_manager.set_water_level_offset(tide_cycle.get_tide_offset())
	_update_distant_ocean()


func _on_weather_changed(state_name: String) -> void:
	if weather_system == null or day_night == null:
		return
	var p: Dictionary = weather_system.get_state_params(state_name)
	day_night.set_weather_modifiers(
		float(p["sun_energy_mult"]),
		float(p["fog_density_mult"]),
		float(p["ambient_mult"]),
		p["sky_tint"]
	)


func _apply_performance_tuning() -> void:
	if world_env == null or world_env.environment == null:
		return
	var r := chunk_manager.target_render_distance
	day_night.base_fog_density = clampf(1.0 / maxf(52.0, float(r) * 18.0), 0.0018, 0.0044)
	if weather_system != null:
		_on_weather_changed(weather_system.current_weather)


func _update_compass_bar() -> void:
	if chunk_manager.generator == null or world_hud == null:
		return
	var ppos := player.global_position
	var pc := ChunkManager.world_to_chunk(ppos)
	var nearest := chunk_manager.generator.gigant_mountain.find_nearest(pc, 2)
	var has_g := not nearest.is_empty()
	var g_bearing := 0.0
	var g_dist := 0
	if has_g:
		var gc: Vector2i = nearest["chunk"]
		var m_wx := float(nearest.get("center_wx", float(gc.x * 16 + 8)))
		var m_wz := float(nearest.get("center_wz", float(gc.y * 16 + 8)))
		var gdx := m_wx - ppos.x
		var gdz := m_wz - ppos.z
		g_bearing = atan2(gdx, -gdz)
		g_dist = int(round(sqrt(gdx * gdx + gdz * gdz)))
	var hpos := chunk_manager.generator.get_hollow_entrance_pos()
	var hdx := hpos.x - ppos.x
	var hdz := hpos.z - ppos.z
	var h_bearing := atan2(hdx, -hdz)
	var h_dist := int(round(sqrt(hdx * hdx + hdz * hdz)))
	world_hud.update_compass(player.get_yaw(), has_g, g_bearing, g_dist, h_bearing, h_dist)


func _refresh_hud_meta() -> void:
	var c := ChunkManager.world_to_chunk(player.global_position)
	var ss := get_node_or_null("/root/SettingsStore")
	var preset_lbl := str(ss.performance_preset) if ss != null else "Hoch"
	if chunk_manager.override_render_distance > 0:
		preset_lbl = "Sichtweite"
	world_hud.update_meta(
		day_night.day_count,
		day_night.get_time_string(),
		day_night.get_period_label(),
		c,
		int(floor(player.global_position.y)),
		preset_lbl,
		chunk_manager.target_render_distance
	)
	var w_lbl := weather_system.current_weather if weather_system != null else "Klar"
	debug_overlay.update_state(
		chunk_manager.generator,
		c,
		tide_cycle.get_water_level(),
		tide_cycle.get_tide_label(),
		chunk_manager.get_loaded_chunk_count(),
		chunk_manager.get_pending_count(),
		preset_lbl,
		chunk_manager.target_render_distance,
		player.global_position,
		tide_cycle.time_scale,
		w_lbl
	)
	_update_compass_bar()


func _on_block_modified() -> void:
	_refresh_hud_meta()


func _toggle_pause() -> void:
	if settings_dialog.visible:
		settings_dialog.close_dialog()
		return
	if _is_paused:
		_resume_game()
	else:
		_open_pause()


func _open_pause() -> void:
	_is_paused = true
	day_night.paused = true
	tide_cycle.paused = true
	player.set_paused(true)
	world_hud.visible = false
	pause_menu.open_menu(
		str(world_data.get("seed", "482917305")),
		delta_storage.get_total_delta_blocks() if delta_storage != null else 0,
		delta_storage.get_modified_chunk_count() if delta_storage != null else 0
	)


func _resume_game() -> void:
	_is_paused = false
	settings_dialog.close_dialog()
	pause_menu.close_menu()
	world_hud.visible = true
	day_night.paused = false
	tide_cycle.paused = false
	player.set_paused(false)


func _on_save_clicked() -> void:
	save_current_world()
	pause_menu.show_saved_feedback(
		delta_storage.get_total_delta_blocks(),
		delta_storage.get_modified_chunk_count()
	)


func _save_and_return_to_menu() -> void:
	save_current_world()
	chunk_manager.shutdown()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
