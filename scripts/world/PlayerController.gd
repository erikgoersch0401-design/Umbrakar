class_name PlayerController
extends CharacterBody3D

## First-Person-Spielersteuerung fuer Umbrakar: Hollow (v0.7.0).
## Smooth-Terrain-Interaktion via Physics-Raycast + sculpt_sphere (organisches Graben/Aufbauen),
## WASD Bewegung, Sprint (Shift), Sprung/Schwimmen (Space), Stirnlampe (L / Slot 3).
## Bugfixes v0.7.0:
## - Kein falsches Schwimmen in trockenen Hollow-Hoehlen unter Y=64!
## - Anti-Stuck-Befreiung nach move_and_slide & garantierte Chunk-Kollision unter dem Spieler
## - Flacher, oberflaechenausgerichteter Zielring (Torus) statt schwebender Cyan-Kugel
## - Dezente Erd-/Steinstaub-Partikel beim Graben/Aufschuetten

signal target_block_changed(block_name: String)
signal hotbar_changed(slot_index: int)
signal block_modified
signal tree_chopped(tree_info: Dictionary, fall_dir: Vector3)
signal fly_mode_changed(enabled: bool)
signal game_mode_changed(mode: int)
signal pause_requested
signal inventory_toggle_requested
signal health_changed(current_hp: float, max_hp: float)
signal stamina_changed(current_stamina: float, max_stamina: float)
signal player_damaged(amount: float, source_label: String)
signal player_died(cause: String)
signal status_message(msg: String)
signal items_collected(drops: Array)
signal world_drops_requested(drops: Array, world_pos: Vector3)
signal hands_changed(right_item_id: String, left_item_id: String)

enum GameMode {
	SURVIVAL = 0,
	CREATIVE = 1,
	SPECTATOR = 2,
}

const MAX_HP := 10.0
const AUTO_REGEN_ENABLED := true # Schwierigkeitsabhaengig (Umbrakar = aus, siehe DifficultyRules)
const MAX_STAMINA := 100.0
const INVULN_SECONDS := 0.45

const MOVE_SPEED := 6.0
const SPRINT_SPEED := 9.8
const CROUCH_SPEED_MULT := 0.55
const CLIMB_SPEED := 3.8
const ICE_ACCEL := 4.8
const ICE_DECEL := 1.65          # niedrige Reibung -> Spieler rutscht einige Meter weiter
const THIN_ICE_BREAK_TIME := 0.55 # -5..0 Grad C: knacken/reissen vor Einbruch
# Branchenstandard Videospiele: Godot 4.8 floor_max_angle = 45°, Unity slopeLimit = 45°, Unreal WalkableFloorAngle ≈ 44.77°
const MAX_WALKABLE_SLOPE_DEG := 45.0
const SLOPE_SLIDE_ACCEL := 26.0
const SLOPE_SLIDE_MAX_SPEED := 14.5

var is_on_ice: bool = false
var is_swimming: bool = false
var is_crouching: bool = false
var is_climbing: bool = false
var is_sitting: bool = false
var is_blocking: bool = false
var _seat_pos: Vector3 = Vector3.ZERO
var _seat_yaw_deg: float = 0.0
var _seat_label: String = ""
var ice_layer: String = TerrainGenerator.ICE_NONE
var thin_ice_cracking: bool = false
var ice_break_count: int = 0
var is_on_steep_slope: bool = false
var current_slope_deg: float = 0.0
var _steep_slope_normal: Vector3 = Vector3.UP
var _thin_ice_crack_timer: float = 0.0
var _broken_ice_cells: Dictionary = {}
var _ice_fx_nodes: Array[Node3D] = []
var _ice_shake_amp: float = 0.0
var _active_ladder: Dictionary = {}
const JUMP_VELOCITY := 7.8
const GRAVITY := 19.6
const MOUSE_SENSITIVITY := 0.0024
const REACH_DISTANCE := 7.5
const SCULPT_RADIUS := 1.7

var chunk_manager: ChunkManager = null
var inventory: PlayerInventory = null
var difficulty: String = "Normal"
var current_hp: float = MAX_HP
var _last_emitted_hp: float = MAX_HP
var stamina: float = MAX_STAMINA
var is_dead: bool = false
var death_cause: String = ""
var selected_slot: int = 0
var paused: bool = false
var mouse_captured_enabled: bool = true
var headlamp_enabled: bool = false
var fly_mode: bool = false
var game_mode: int = GameMode.SURVIVAL
var fly_speed: float = 24.0
var third_person: bool = true

var _invuln_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _lava_dmg_timer: float = 0.0
var _cold_dmg_timer: float = 0.0
var _crystal_rain_exposure: float = 0.0
var _crystal_rain_dmg_timer: float = 0.0
var current_underground_layer: String = "oberboden"
var active_hazard_warning: String = ""
var active_hazard_kind: String = "danger"
var _cold_stamina_mult: float = 1.0
var _fall_peak_y: float = -9999.0
var _was_airborne: bool = false
var _fp_tool_rig: EquippedToolRig = null
var _fp_tool_rig_left: EquippedToolRig = null

var _yaw: float = 0.0
var _pitch: float = -0.14
var _camera: Camera3D = null
const THIRD_PERSON_ARM_LENGTH := 4.2

var _camera_pivot: Node3D = null
var _spring_arm: SpringArm3D = null
var _cur_cam_dist: float = THIRD_PERSON_ARM_LENGTH
var _avatar: PlayerAvatar = null
var _fly_velocity: Vector3 = Vector3.ZERO
var _turn_bank: float = 0.0
var _target_fov: float = 72.0
var _col_shape: CollisionShape3D = null
var _selection_ring: MeshInstance3D = null
var _selection_ring_mat: StandardMaterial3D = null
var _sculpt_dust: CPUParticles3D = null
var _headlamp: SpotLight3D = null
var _last_target_name: String = ""
var _current_hit: Dictionary = {"hit": false}
var _current_element: Dictionary = {"found": false}
var _current_fauna: FaunaCreature = null
var _current_resident: VillageResident = null
var _target_ray_accum: float = 0.0
var _spoil_tick_accum: float = 0.0
var _target_ray_dirty: bool = true
var _cached_col_pos := Vector2i(999999, 999999)
var _cached_col_info: Dictionary = {}
var _prev_jump_phys: bool = false
var _prev_sprint_phys: bool = false
var _sprint_toggle_mode: bool = false
var _sprint_toggled_on: bool = false
var _mouse_sens_mult: float = 1.0
var _invert_y: bool = false
var _base_fov: float = 72.0
var _stuck_timer: float = 0.0
var _stuck_anchor_pos: Vector3 = Vector3.ZERO
var auto_unstuck_count: int = 0


func _ready() -> void:
	_ensure_input_actions()
	floor_max_angle = deg_to_rad(MAX_WALKABLE_SLOPE_DEG)
	floor_snap_length = 0.35
	floor_stop_on_slope = true
	floor_constant_speed = true
	floor_block_on_wall = false
	wall_min_slide_angle = 0.0
	safe_margin = 0.02
	max_slides = 6
	_camera = get_node_or_null("Camera3D") as Camera3D
	_col_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D
	_setup_camera_rig()
	_setup_avatar()
	_build_selection_ring()
	_build_sculpt_dust()
	_build_headlamp()
	apply_settings_from_store()
	set_third_person(third_person)
	_apply_look_rotation()


func apply_settings_from_store() -> void:
	var ss := get_node_or_null("/root/SettingsStore")
	if ss == null:
		return
	_mouse_sens_mult = clampf(float(ss.mouse_sensitivity), 0.20, 2.50)
	_invert_y = bool(ss.invert_y)
	_base_fov = clampf(float(ss.fov), 60.0, 105.0)
	_sprint_toggle_mode = bool(ss.sprint_toggle)
	if not _sprint_toggle_mode:
		_sprint_toggled_on = false
	_target_fov = _base_fov
	if _camera != null:
		_camera.fov = _base_fov


func _get_bound_key(action: String, fallback: Key) -> Key:
	var ss := get_node_or_null("/root/SettingsStore")
	if ss != null and ss.has_method("get_keybinding"):
		return int(ss.get_keybinding(action)) as Key
	return fallback


func _setup_camera_rig() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.name = "CameraPivot"
	_camera_pivot.position = Vector3(0.0, 1.76, 0.0)
	add_child(_camera_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "SpringArm3D"
	_spring_arm.spring_length = THIRD_PERSON_ARM_LENGTH
	_spring_arm.collision_mask = 1
	_spring_arm.margin = 0.18
	var arm_shape := SphereShape3D.new()
	arm_shape.radius = 0.30
	_spring_arm.shape = arm_shape
	_spring_arm.add_excluded_object(get_rid())
	_camera_pivot.add_child(_spring_arm)

	if _camera != null:
		if _camera.get_parent() != _spring_arm:
			remove_child(_camera)
			_spring_arm.add_child(_camera)
		_camera.position = Vector3.ZERO
		_camera.rotation = Vector3.ZERO
		_camera.fov = _target_fov
		_fp_tool_rig = EquippedToolRig.new()
		_fp_tool_rig.name = "FirstPersonToolRig"
		_fp_tool_rig.configure(true, false)
		_fp_tool_rig.visible = false
		_camera.add_child(_fp_tool_rig)
		_fp_tool_rig_left = EquippedToolRig.new()
		_fp_tool_rig_left.name = "FirstPersonLeftToolRig"
		_fp_tool_rig_left.configure(true, true)
		_fp_tool_rig_left.visible = false
		_camera.add_child(_fp_tool_rig_left)


func _setup_avatar() -> void:
	_avatar = PlayerAvatar.new()
	_avatar.name = "PlayerAvatar"
	add_child(_avatar)


func _update_fp_rig_visibility() -> void:
	if _fp_tool_rig != null:
		_fp_tool_rig.visible = (not third_person) and _fp_tool_rig.should_be_visible_in_fp()
	if _fp_tool_rig_left != null:
		_fp_tool_rig_left.visible = (not third_person) and _fp_tool_rig_left.should_be_visible_in_fp()


func set_third_person(enabled: bool) -> void:
	third_person = enabled
	_target_ray_dirty = true
	_cur_cam_dist = THIRD_PERSON_ARM_LENGTH if third_person else 0.0
	if _spring_arm != null:
		_spring_arm.spring_length = THIRD_PERSON_ARM_LENGTH if third_person else 0.0
	if _avatar != null:
		_avatar.set_first_person_hidden(not third_person)
	_update_fp_rig_visibility()
	if _camera != null and not third_person:
		_camera.position = Vector3.ZERO


func toggle_camera_mode() -> void:
	set_third_person(not third_person)


func is_on_ladder() -> bool:
	return not _active_ladder.is_empty()


func mount_ladder(ladder_info: Dictionary) -> void:
	if ladder_info.is_empty():
		return
	_active_ladder = ladder_info.duplicate()
	is_climbing = true
	fly_mode = false
	velocity = Vector3.ZERO
	_fly_velocity = Vector3.ZERO
	_was_airborne = false
	_fall_peak_y = -9999.0
	var min_ly := float(ladder_info.get("min_y", global_position.y))
	var max_ly := float(ladder_info.get("max_y", global_position.y))
	global_position.x = float(ladder_info.get("climb_x", global_position.x))
	global_position.z = float(ladder_info.get("climb_z", global_position.z))
	global_position.y = clampf(global_position.y, min_ly + 0.05, max_ly - 0.35)
	var face_yaw := atan2(-(float(ladder_info.get("rung_x", global_position.x + 1.0)) - global_position.x), -(float(ladder_info.get("climb_z", global_position.z)) - global_position.z))
	_yaw = face_yaw
	rotation.y = face_yaw
	if _avatar != null:
		_avatar.rotation.y = 0.0


func dismount_ladder(exit_top: bool = false) -> void:
	if _active_ladder.is_empty():
		return
	var max_ly := float(_active_ladder.get("max_y", global_position.y))
	if (exit_top or global_position.y >= max_ly - 1.2) and _active_ladder.has("exit_top_pos"):
		global_position = _active_ladder["exit_top_pos"] as Vector3
	elif not exit_top and _active_ladder.has("exit_bottom_pos"):
		var min_ly := float(_active_ladder.get("min_y", global_position.y))
		if global_position.y <= min_ly + 0.65:
			global_position = _active_ladder["exit_bottom_pos"] as Vector3
	_active_ladder.clear()
	is_climbing = false
	if _avatar != null:
		_avatar.rotation.y = 0.0
	velocity = Vector3.ZERO
	_was_airborne = false
	_fall_peak_y = -9999.0


func set_fly_mode(enabled: bool) -> void:
	if enabled and not _active_ladder.is_empty():
		_active_ladder.clear()
		is_climbing = false
		if _avatar != null:
			_avatar.rotation.y = 0.0
	fly_mode = enabled
	velocity = Vector3.ZERO
	_fly_velocity = Vector3.ZERO
	_stuck_timer = 0.0
	if not enabled:
		_target_fov = 72.0
		if chunk_manager != null and chunk_manager.generator != null:
			var gen := chunk_manager.generator
			if gen.sample_density(global_position.x, global_position.y + 0.8, global_position.z) > 0.3:
				var rescued := false
				for dy in range(1, 13):
					if gen.sample_density(global_position.x, global_position.y + float(dy) + 0.8, global_position.z) < -0.1:
						global_position.y += float(dy)
						rescued = true
						break
				if not rescued:
					for r_v in [2.0, 4.0, 6.0, 9.0, 12.0]:
						var r := float(r_v)
						for ang_i in 8:
							var ang := float(ang_i) * (TAU / 8.0)
							var tx := global_position.x + cos(ang) * r
							var tz := global_position.z + sin(ang) * r
							if gen.sample_density(tx, global_position.y + 0.8, tz) < -0.1:
								global_position.x = tx
								global_position.z = tz
								rescued = true
								break
						if rescued:
							break
				if not rescued:
					var sy := float(gen.get_column_info(int(floor(global_position.x)), int(floor(global_position.z)))["surface_y"])
					global_position.y = sy + 1.5
				status_message.emit("Aus massivem Gestein befreit.")
	if _col_shape != null:
		_col_shape.disabled = enabled
	fly_mode_changed.emit(fly_mode)


func set_game_mode(mode: int) -> void:
	var clamped := clampi(mode, GameMode.SURVIVAL, GameMode.SPECTATOR)
	game_mode = clamped
	match clamped:
		GameMode.CREATIVE:
			if inventory != null:
				inventory.set_infinite_mode(true)
			current_hp = MAX_HP
			stamina = MAX_STAMINA
			is_dead = false
			health_changed.emit(current_hp, MAX_HP)
			stamina_changed.emit(stamina, MAX_STAMINA)
			set_fly_mode(true)
		GameMode.SPECTATOR:
			if inventory != null:
				inventory.set_infinite_mode(false)
			set_fly_mode(true)
		_:
			if inventory != null:
				inventory.set_infinite_mode(false)
			set_fly_mode(false)
	game_mode_changed.emit(game_mode)


func is_creative_mode() -> bool:
	return game_mode == GameMode.CREATIVE


func is_spectator_mode() -> bool:
	return game_mode == GameMode.SPECTATOR


func get_game_mode_name() -> String:
	match game_mode:
		GameMode.CREATIVE:
			return "Kreativ"
		GameMode.SPECTATOR:
			return "Spectator"
		_:
			return "Survival"


func get_game_mode_badge() -> String:
	match game_mode:
		GameMode.CREATIVE:
			return "KREATIV"
		GameMode.SPECTATOR:
			return "SPECTATOR"
		_:
			return "FLUG" if fly_mode else ""


func toggle_fly_mode() -> void:
	if game_mode == GameMode.SPECTATOR:
		set_game_mode(GameMode.SURVIVAL)
	elif game_mode == GameMode.CREATIVE:
		set_fly_mode(not fly_mode)
	else:
		set_game_mode(GameMode.SPECTATOR)


func get_eye_position() -> Vector3:
	if _camera_pivot != null:
		return _camera_pivot.global_position
	if _camera != null:
		return _camera.global_position
	return global_position + Vector3(0.0, 1.56, 0.0)


func get_camera_origin() -> Vector3:
	if _camera != null and _camera.is_inside_tree():
		return _camera.global_position
	return get_eye_position()


func get_camera_forward() -> Vector3:
	if _camera != null and _camera.is_inside_tree():
		return (-_camera.global_transform.basis.z).normalized()
	if _camera_pivot != null and _camera_pivot.is_inside_tree():
		return (-_camera_pivot.global_transform.basis.z).normalized()
	return (-global_transform.basis.z).normalized()


func sit_on_seat(seat_pos: Vector3, seat_yaw_deg: float, label: String = "Bank") -> void:
	if not _active_ladder.is_empty():
		dismount_ladder(false)
	is_sitting = true
	is_crouching = false
	is_climbing = false
	fly_mode = false
	velocity = Vector3.ZERO
	_fly_velocity = Vector3.ZERO
	_was_airborne = false
	_fall_peak_y = -9999.0
	_seat_pos = seat_pos
	_seat_yaw_deg = seat_yaw_deg
	_seat_label = label
	# Fuesse ruhen auf dem Boden, Huefte sitzt auf der Sitzflaeche (seat_pos.y ~= Boden + 0.48 m)
	global_position = Vector3(seat_pos.x, seat_pos.y - 0.46, seat_pos.z)
	_yaw = deg_to_rad(seat_yaw_deg)
	rotation.y = _yaw
	if _avatar != null:
		_avatar.rotation.y = 0.0
		if _avatar.has_method("set_sitting"):
			_avatar.set_sitting(true)


func stand_up_from_seat() -> void:
	if not is_sitting:
		return
	is_sitting = false
	# Sicher vor der Bank absetzen (entlang Blickrichtung -Z in Seat-Koordinaten), nie im Kollider feststecken
	var fwd := Vector3(-sin(deg_to_rad(_seat_yaw_deg)), 0.0, -cos(deg_to_rad(_seat_yaw_deg)))
	global_position = Vector3(_seat_pos.x + fwd.x * 0.78, _seat_pos.y - 0.44, _seat_pos.z + fwd.z * 0.78)
	velocity = Vector3.ZERO
	if _avatar != null and _avatar.has_method("set_sitting"):
		_avatar.set_sitting(false)


func get_seat_label() -> String:
	return _seat_label


func get_aimed_collider() -> Object:
	var c: Variant = _current_hit.get("collider", null)
	if c is Object and is_instance_valid(c):
		return c as Object
	return null


func get_aimed_hit_pos() -> Vector3:
	return _current_hit.get("position", global_position) as Vector3


func get_last_target_label() -> String:
	return _last_target_name


func restore_stamina_after_sleep() -> void:
	stamina = MAX_STAMINA
	_cold_stamina_mult = 1.0


func _get_col_info_cached(ix: int, iz: int) -> Dictionary:
	var key := Vector2i(ix, iz)
	if key == _cached_col_pos and not _cached_col_info.is_empty():
		return _cached_col_info
	_cached_col_pos = key
	_cached_col_info = chunk_manager.generator.get_column_info(ix, iz)
	return _cached_col_info


func is_in_open_water() -> bool:
	if chunk_manager == null or chunk_manager.generator == null:
		return false
	var probe := Vector3(global_position.x, global_position.y + 0.35, global_position.z)
	var wp := Vector3i(int(floor(probe.x)), int(floor(probe.y)), int(floor(probe.z)))
	var water_lvl := float(TerrainGenerator.SEA_LEVEL) + 0.20 + chunk_manager.water_level_offset
	if chunk_manager.has_method("get_fluid_at") and chunk_manager.get_fluid_at(wp) == BlockRegistry.WATER:
		if wp.y < FluidFlowSystem.SURFACE_WATER_MIN_Y or probe.y <= water_lvl:
			return true
	# Lokalisierter Hoehlenteich (nur innerhalb des geplanten Teichbeckens!)
	if chunk_manager.generator.is_point_in_cave_water(probe):
		return true
	if global_position.y >= water_lvl - 0.15:
		return false
	var col_sy := int(_get_col_info_cached(int(floor(global_position.x)), int(floor(global_position.z)))["surface_y"])
	# Trockene unterirdische Hoehlen unter Y=64 haben normales Gehen & Schwerkraft (kein globales Meerwasser-Leck!)
	return float(col_sy) < water_lvl + 0.5 and global_position.y >= float(col_sy) - 2.2


func is_in_lava() -> bool:
	if chunk_manager == null or chunk_manager.generator == null:
		return false
	var wp := Vector3i(int(floor(global_position.x)), int(floor(global_position.y + 0.25)), int(floor(global_position.z)))
	if chunk_manager.has_method("get_fluid_at") and chunk_manager.get_fluid_at(wp) == BlockRegistry.LAVA:
		return true
	var linfo := chunk_manager.generator.get_hollow_lava_info_at(global_position + Vector3(0.0, 0.25, 0.0))
	return bool(linfo.get("in_lava", false))


## Feste Videospiel-Hangregel (Branchenstandard: 45°).
## Bei > 45° (und < 88° nicht-senkrechter Wand): Springen wird gesperrt, Bergauf-Bewegung entfernt
## und der Spieler rutscht immer hangabwaerts zurueck (kein Jump-Spam-Exploit!).
static func evaluate_slope_response(
	normal: Vector3,
	desired_h_vel: Vector3,
	cur_vel_y: float,
	wants_jump: bool,
	delta: float
) -> Dictionary:
	var n := normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var slope_deg := rad_to_deg(acos(clampf(n.y, -1.0, 1.0)))
	if slope_deg <= MAX_WALKABLE_SLOPE_DEG or slope_deg >= 88.0:
		return {
			"steep": false,
			"slope_deg": slope_deg,
			"h_vel": Vector3(desired_h_vel.x, 0.0, desired_h_vel.z),
			"vel_y": cur_vel_y,
			"can_jump": slope_deg <= MAX_WALKABLE_SLOPE_DEG,
		}
	# Steiler Hang (> 45°): Hangabwaerts-Richtung berechnen
	var down_h := Vector3(n.x, 0.0, n.z)
	if down_h.length_squared() > 0.0001:
		down_h = down_h.normalized()
	var hv := Vector3(desired_h_vel.x, 0.0, desired_h_vel.z)
	# Bergauf-Anteil vollstaendig streichen (auch mit Shift/Sprint kein Hochklettern)
	var uphill_dot := hv.dot(down_h)
	if uphill_dot < 0.0:
		hv -= down_h * uphill_dot
	# Hangabwaerts-Rutschbeschleunigung entlang der Flaechentangente
	var down_tangent := Vector3.DOWN - n * Vector3.DOWN.dot(n)
	if down_tangent.length_squared() > 0.0001:
		down_tangent = down_tangent.normalized()
	var steep_factor := clampf((slope_deg - MAX_WALKABLE_SLOPE_DEG) / 25.0, 0.35, 1.0)
	var slide_step := SLOPE_SLIDE_ACCEL * steep_factor * maxf(delta, 0.0)
	hv += Vector3(down_tangent.x, 0.0, down_tangent.z) * slide_step
	if hv.length() > SLOPE_SLIDE_MAX_SPEED:
		hv = hv.normalized() * SLOPE_SLIDE_MAX_SPEED
	# Kein Spring-Exploit: Aufwaertsimpuls auf > 45°-Hang wird blockiert und abwaerts gedrueckt
	var out_vy := minf(cur_vel_y, 0.0) if wants_jump else cur_vel_y
	out_vy = minf(out_vy, down_tangent.y * maxf(2.0, hv.length() * 0.65))
	return {
		"steep": true,
		"slope_deg": slope_deg,
		"h_vel": hv,
		"vel_y": out_vy,
		"can_jump": false,
	}


func set_paused(is_paused: bool) -> void:
	paused = is_paused
	if paused:
		_prev_jump_phys = false
		_stuck_timer = 0.0
	if DisplayServer.get_name() == "headless" or not mouse_captured_enabled:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED


func set_spawn_state(pos: Vector3, yaw: float, pitch: float, hotbar_slot: int) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	_fly_velocity = Vector3.ZERO
	_stuck_timer = 0.0
	_stuck_anchor_pos = pos
	_prev_jump_phys = false
	_yaw = yaw
	_pitch = clampf(pitch, -1.48, 1.48)
	_apply_look_rotation()
	set_hotbar_slot(hotbar_slot)


func get_yaw() -> float:
	return _yaw


func get_pitch() -> float:
	return _pitch


static func get_difficulty_damage_multiplier(diff: String) -> float:
	return DifficultyRules.get_damage_multiplier(diff)


static func get_difficulty_regen_seconds_per_hp(diff: String) -> float:
	return DifficultyRules.get_regen_seconds_per_hp(diff)


static func get_difficulty_regen_rate(diff: String) -> float:
	return DifficultyRules.get_regen_rate_per_second(diff)


static func is_auto_regen_enabled_for(diff: String) -> bool:
	return DifficultyRules.is_auto_regen_enabled(diff)


func _step_health_regen(delta: float) -> void:
	if is_dead or delta <= 0.0 or current_hp >= MAX_HP or is_in_lava():
		return
	var rate := DifficultyRules.get_regen_rate_per_second(difficulty)
	if rate <= 0.0:
		return
	current_hp = minf(MAX_HP, current_hp + rate * delta)
	if current_hp >= MAX_HP or absf(current_hp - _last_emitted_hp) >= 0.05:
		_last_emitted_hp = current_hp
		health_changed.emit(current_hp, MAX_HP)


func bind_inventory(inv: PlayerInventory) -> void:
	if inventory != null and inventory.inventory_changed.is_connected(sync_equipped_tool):
		inventory.inventory_changed.disconnect(sync_equipped_tool)
	inventory = inv
	if inventory != null:
		inventory.inventory_changed.connect(sync_equipped_tool)
	sync_equipped_tool()


func get_equipped_item_id() -> String:
	if inventory == null:
		return ""
	return inventory.get_slot_item_id(selected_slot)


func get_right_equipped_item_id() -> String:
	return get_equipped_item_id()


func get_left_equipped_item_id() -> String:
	if inventory == null:
		return ""
	return inventory.get_left_hand_item_id()


func has_torch_equipped() -> bool:
	return ItemCatalog.get_tool_category(get_right_equipped_item_id()) == "torch" or ItemCatalog.get_tool_category(get_left_equipped_item_id()) == "torch"


func can_dig_earth_any_hand() -> bool:
	return ItemCatalog.can_dig_earth(get_right_equipped_item_id()) or ItemCatalog.can_dig_earth(get_left_equipped_item_id())


func _hand_display_name(item_id: String) -> String:
	return "Frei" if item_id.is_empty() else ItemCatalog.get_item_name(item_id)


func swap_hands() -> bool:
	if inventory == null:
		return false
	var ok := inventory.swap_with_left_hand(selected_slot)
	_target_ray_dirty = true
	sync_equipped_tool()
	status_message.emit("Hände getauscht · L: %s | R: %s" % [_hand_display_name(get_left_equipped_item_id()), _hand_display_name(get_right_equipped_item_id())])
	return ok


func equip_slot_to_left_hand(slot_idx: int) -> bool:
	if inventory == null or slot_idx < 0 or slot_idx >= PlayerInventory.TOTAL_SLOTS:
		return false
	var ok := inventory.swap_with_left_hand(slot_idx)
	_target_ray_dirty = true
	sync_equipped_tool()
	status_message.emit("Linke Hand: %s" % _hand_display_name(get_left_equipped_item_id()))
	return ok


func sync_equipped_tool() -> void:
	var r_id := get_equipped_item_id()
	var l_id := get_left_equipped_item_id()
	if _fp_tool_rig != null:
		_fp_tool_rig.set_equipped_item(r_id)
	if _fp_tool_rig_left != null:
		_fp_tool_rig_left.set_equipped_item(l_id)
	_update_fp_rig_visibility()
	if _avatar != null:
		_avatar.set_equipped_items(r_id, l_id)
		var active_armor := inventory.get_active_armor_id() if inventory != null and inventory.has_method("get_active_armor_id") else ""
		if _avatar.has_method("set_equipped_armor"):
			_avatar.set_equipped_armor(active_armor)
		if inventory != null and inventory.has_method("get_equipped_clothing") and _avatar.has_method("set_equipped_clothing"):
			_avatar.set_equipped_clothing(inventory.get_equipped_clothing())
		_avatar.set_first_person_hidden(not third_person)
	hands_changed.emit(r_id, l_id)


func has_shield_equipped() -> bool:
	return ItemCatalog.is_shield(get_left_equipped_item_id()) or ItemCatalog.is_shield(get_right_equipped_item_id())


func get_equipped_shield_reduction() -> float:
	var l_id := get_left_equipped_item_id()
	var r_id := get_right_equipped_item_id()
	var best := maxf(ItemCatalog.get_shield_reduction(l_id), ItemCatalog.get_shield_reduction(r_id))
	if best <= 0.0:
		return 0.0
	# Aktives Blocken (rechte Maustaste mit Schild in linker oder rechter Hand) -> voller Schildschutz, sonst passiver Schutz (55 %)
	var actively_blocking := is_blocking or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	return best if actively_blocking else (best * 0.55)


func apply_damage(raw_amount: float, source_label: String = "", knockback: Vector3 = Vector3.ZERO) -> float:
	if is_dead or fly_mode or _invuln_timer > 0.0 or raw_amount <= 0.0:
		return 0.0
	var mult := get_difficulty_damage_multiplier(difficulty)
	var armor_red := inventory.get_armor_damage_reduction() if inventory != null and inventory.has_method("get_armor_damage_reduction") else 0.0
	var shield_red := get_equipped_shield_reduction()
	var total_red := clampf(1.0 - (1.0 - armor_red) * (1.0 - shield_red), 0.0, 0.85)
	var final_dmg := maxf(0.1, raw_amount * mult * (1.0 - total_red))
	current_hp = maxf(0.0, current_hp - final_dmg)
	_invuln_timer = INVULN_SECONDS
	if knockback.length_squared() > 0.001:
		var kb := knockback.normalized()
		velocity.x += kb.x * 5.2
		velocity.z += kb.z * 5.2
		velocity.y = maxf(velocity.y, 2.8)
	player_damaged.emit(final_dmg, source_label)
	_last_emitted_hp = current_hp
	health_changed.emit(current_hp, MAX_HP)
	if current_hp <= 0.0:
		is_dead = true
		death_cause = source_label if not source_label.is_empty() else "Unbekannte Gefahr"
		player_died.emit(death_cause)
	return final_dmg


func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var before := current_hp
	current_hp = minf(MAX_HP, current_hp + amount)
	var gained := current_hp - before
	if gained > 0.0:
		_last_emitted_hp = current_hp
		health_changed.emit(current_hp, MAX_HP)
	return gained


func restore_stamina(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var before := stamina
	stamina = minf(MAX_STAMINA, stamina + amount)
	var gained := stamina - before
	if gained > 0.0:
		stamina_changed.emit(stamina, MAX_STAMINA)
	return gained


func set_health_direct(val: float) -> void:
	current_hp = clampf(val, 0.0, MAX_HP)
	is_dead = (current_hp <= 0.0)
	_last_emitted_hp = current_hp
	health_changed.emit(current_hp, MAX_HP)


func respawn_at(pos: Vector3) -> void:
	is_dead = false
	death_cause = ""
	current_hp = MAX_HP
	stamina = MAX_STAMINA
	_invuln_timer = 1.0
	_was_airborne = false
	_fall_peak_y = pos.y
	global_position = pos
	velocity = Vector3.ZERO
	_fly_velocity = Vector3.ZERO
	_stuck_timer = 0.0
	_stuck_anchor_pos = pos
	_prev_jump_phys = false
	_last_emitted_hp = current_hp
	health_changed.emit(current_hp, MAX_HP)
	stamina_changed.emit(stamina, MAX_STAMINA)


func set_hotbar_slot(idx: int) -> void:
	selected_slot = posmod(idx, PlayerInventory.HOTBAR_SIZE)
	_target_ray_dirty = true
	sync_equipped_tool()
	hotbar_changed.emit(selected_slot)


func toggle_headlamp() -> void:
	headlamp_enabled = not headlamp_enabled
	if _headlamp != null:
		_headlamp.visible = headlamp_enabled


func _is_move_forward_pressed() -> bool:
	var kc := _get_bound_key("move_forward", KEY_W)
	return Input.is_action_pressed("move_forward") or Input.is_physical_key_pressed(kc) or Input.is_key_pressed(kc) or Input.is_physical_key_pressed(KEY_UP)


func _is_move_back_pressed() -> bool:
	var kc := _get_bound_key("move_back", KEY_S)
	return Input.is_action_pressed("move_back") or Input.is_physical_key_pressed(kc) or Input.is_key_pressed(kc) or Input.is_physical_key_pressed(KEY_DOWN)


func _is_move_left_pressed() -> bool:
	var kc := _get_bound_key("move_left", KEY_A)
	return Input.is_action_pressed("move_left") or Input.is_physical_key_pressed(kc) or Input.is_key_pressed(kc) or Input.is_physical_key_pressed(KEY_LEFT)


func _is_move_right_pressed() -> bool:
	var kc := _get_bound_key("move_right", KEY_D)
	return Input.is_action_pressed("move_right") or Input.is_physical_key_pressed(kc) or Input.is_key_pressed(kc) or Input.is_physical_key_pressed(KEY_RIGHT)


func _is_jump_pressed() -> bool:
	var kc := _get_bound_key("jump", KEY_SPACE)
	return Input.is_action_pressed("jump") or Input.is_physical_key_pressed(kc) or Input.is_key_pressed(kc)


func _is_sprint_pressed() -> bool:
	var kc := _get_bound_key("sprint", KEY_SHIFT)
	return Input.is_action_pressed("sprint") or Input.is_physical_key_pressed(kc) or Input.is_key_pressed(kc)


func _is_descend_pressed() -> bool:
	return Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C)


func _event_matches_key(ke: InputEventKey, target: Key) -> bool:
	return ke.keycode == target or ke.physical_keycode == target


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_menu") or (event is InputEventKey and event.pressed and not event.echo and _event_matches_key(event as InputEventKey, KEY_ESCAPE)):
		pause_requested.emit()
		get_viewport().set_input_as_handled()
		return

	if paused or is_dead:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := MOUSE_SENSITIVITY * _mouse_sens_mult
		var y_sign := -1.0 if _invert_y else 1.0
		_yaw -= event.relative.x * sens
		_pitch = clampf(_pitch - event.relative.y * sens * y_sign, -1.48, 1.48)
		_turn_bank = clampf(_turn_bank + event.relative.x * 0.008, -0.28, 0.28)
		_apply_look_rotation()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		var num_key := ke.keycode if (ke.keycode >= KEY_1 and ke.keycode <= KEY_8) else (ke.physical_keycode if (ke.physical_keycode >= KEY_1 and ke.physical_keycode <= KEY_8) else KEY_NONE)
		if num_key != KEY_NONE:
			var slot_idx := int(num_key - KEY_1)
			if ke.alt_pressed:
				equip_slot_to_left_hand(slot_idx)
			else:
				set_hotbar_slot(slot_idx)
			return
		if _event_matches_key(ke, _get_bound_key("swap_hands", KEY_F)):
			swap_hands()
			get_viewport().set_input_as_handled()
			return
		if _event_matches_key(ke, _get_bound_key("inventory", KEY_I)) or _event_matches_key(ke, KEY_TAB):
			inventory_toggle_requested.emit()
			get_viewport().set_input_as_handled()
			return
		if _event_matches_key(ke, KEY_L):
			toggle_headlamp()
			return
		if _event_matches_key(ke, _get_bound_key("camera_toggle", KEY_V)):
			toggle_camera_mode()
			return

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_hotbar_slot(selected_slot - 1)
			return
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_hotbar_slot(selected_slot + 1)
			return
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and mouse_captured_enabled and DisplayServer.get_name() != "headless":
				if get_viewport() != null:
					get_viewport().gui_release_focus()
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				get_viewport().set_input_as_handled()
				return
			_target_ray_dirty = true
			_try_primary_action()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_target_ray_dirty = true
			_try_secondary_action()


func _physics_process(delta: float) -> void:
	if paused or is_dead or chunk_manager == null or chunk_manager.generator == null:
		return
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)

	_target_ray_accum += delta
	var run_ray_now := _target_ray_dirty or (_target_ray_accum >= 0.065)

	var fwd_p := _is_move_forward_pressed()
	var back_p := _is_move_back_pressed()
	var left_p := _is_move_left_pressed()
	var right_p := _is_move_right_pressed()
	var jump_held := _is_jump_pressed()
	var jump_just := Input.is_action_just_pressed("jump") or (not _prev_jump_phys and jump_held)
	_prev_jump_phys = jump_held

	# Ausdauer und LP (je Schwierigkeit; Umbrakar = aus) regenerieren sich hier.
	_update_underground_hazards(delta)
	_step_health_regen(delta)
	if inventory != null:
		_spoil_tick_accum += delta
		if _spoil_tick_accum >= 2.0:
			var sp_dt := _spoil_tick_accum
			_spoil_tick_accum = 0.0
			var spoiled_msgs: Array[String] = inventory.tick_spoilage(sp_dt)
			if not spoiled_msgs.is_empty():
				status_message.emit(spoiled_msgs[0] if spoiled_msgs.size() == 1 else "%s (+%d weitere)" % [spoiled_msgs[0], spoiled_msgs.size() - 1])
	var sprint_held := _is_sprint_pressed()
	var moving_any := fwd_p or back_p or left_p or right_p
	if _sprint_toggle_mode:
		if sprint_held and not _prev_sprint_phys:
			_sprint_toggled_on = not _sprint_toggled_on
		if not moving_any or stamina <= 2.0:
			_sprint_toggled_on = false
	_prev_sprint_phys = sprint_held
	var sprinting := (_sprint_toggled_on if _sprint_toggle_mode else sprint_held) and stamina > 2.0
	var is_peaceful_diff := difficulty.to_lower() in ["sanft", "friedlich"]
	if not fly_mode:
		if is_peaceful_diff:
			if stamina < MAX_STAMINA:
				stamina = MAX_STAMINA
				stamina_changed.emit(stamina, MAX_STAMINA)
		elif sprinting and moving_any:
			stamina = maxf(0.0, stamina - 18.0 * _cold_stamina_mult * delta)
			stamina_changed.emit(stamina, MAX_STAMINA)
		elif stamina < MAX_STAMINA:
			stamina = minf(MAX_STAMINA, stamina + 14.0 * delta)
			stamina_changed.emit(stamina, MAX_STAMINA)
	# LMB gedrueckt halten baut dauerhaft weiter ab
	if not paused and not is_dead and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _attack_cooldown_timer <= 0.0:
		_target_ray_dirty = true
		_try_primary_action()
	if not fly_mode:
		if is_in_lava():
			_lava_dmg_timer += delta
			if _lava_dmg_timer >= 0.50:
				_lava_dmg_timer = 0.0
				apply_damage(1.5, "Lava")
		else:
			_lava_dmg_timer = 0.0
		# Fallschaden verfolgen (nur ausserhalb Wasser/Flugmodus/Leiter)
		if not is_on_floor() and not is_in_open_water() and not is_on_ice and _active_ladder.is_empty():
			if not _was_airborne:
				_was_airborne = true
				_fall_peak_y = global_position.y
			else:
				_fall_peak_y = maxf(_fall_peak_y, global_position.y)
		elif _was_airborne:
			var fall_dist := _fall_peak_y - global_position.y
			_was_airborne = false
			if fall_dist > 6.5 and not is_in_open_water() and not _is_standing_on_bounce_mushroom():
				var fdmg := clampf((fall_dist - 6.0) * 0.65, 0.5, 6.0)
				apply_damage(fdmg, "Sturz")

	if fly_mode:
		var fwd := -_camera_pivot.global_transform.basis.z if _camera_pivot != null else -transform.basis.z
		var right := _camera_pivot.global_transform.basis.x if _camera_pivot != null else transform.basis.x
		var dir := Vector3.ZERO
		if fwd_p:
			dir += fwd
		if back_p:
			dir -= fwd
		if right_p:
			dir += right
		if left_p:
			dir -= right
		if jump_held:
			dir.y += 1.0
		if _is_descend_pressed():
			dir.y -= 1.0
		if dir.length_squared() > 0.001:
			dir = dir.normalized()
		var fspd := fly_speed * (2.2 if sprinting else 1.0)
		var target_vel := dir * fspd
		var rate := 8.5 if dir.length_squared() > 0.001 else 6.0
		_fly_velocity = _fly_velocity.lerp(target_vel, 1.0 - exp(-rate * delta))
		global_position += _fly_velocity * delta
		velocity = _fly_velocity
		var spd_ratio := clampf(_fly_velocity.length() / maxf(1.0, fly_speed * 2.2), 0.0, 1.0)
		_target_fov = lerpf(_base_fov, minf(115.0, _base_fov + 8.0), spd_ratio)
		_update_avatar_and_camera(delta, _fly_velocity, false, true, sprinting, false)
		chunk_manager.update_player_position(global_position, _get_stream_forward_dir(dir), true, fspd, _fly_velocity)
		if run_ray_now:
			_target_ray_accum = 0.0
			_target_ray_dirty = false
			_update_target_ray()
		return

	if not _active_ladder.is_empty():
		var climb_dir := 0.0
		if fwd_p or jump_held:
			climb_dir += 1.0
		if back_p or _is_descend_pressed():
			climb_dir -= 1.0
		var climb_speed := 3.6
		var min_ly := float(_active_ladder.get("min_y", global_position.y))
		var max_ly := float(_active_ladder.get("max_y", global_position.y + 10.0))
		global_position.x = float(_active_ladder.get("climb_x", global_position.x))
		global_position.z = float(_active_ladder.get("climb_z", global_position.z))
		global_position.y = clampf(global_position.y + climb_dir * climb_speed * delta, min_ly, max_ly + 0.05)
		velocity = Vector3(0.0, climb_dir * climb_speed, 0.0)
		is_climbing = true
		_was_airborne = false
		_fall_peak_y = -9999.0
		if _avatar != null:
			var face_yaw := atan2(-(float(_active_ladder.get("rung_x", global_position.x + 1.0)) - global_position.x), 0.0)
			_avatar.rotation.y = wrapf(face_yaw - rotation.y, -PI, PI)
		if climb_dir > 0.0 and global_position.y >= max_ly - 0.02:
			dismount_ladder(true)
		elif climb_dir < 0.0 and global_position.y <= min_ly + 0.05:
			dismount_ladder(false)
		_update_avatar_and_camera(delta, velocity, false, false, false, false)
		chunk_manager.update_player_position(global_position, _get_stream_forward_dir(Vector3.ZERO), false, climb_speed)
		if run_ray_now:
			_target_ray_accum = 0.0
			_target_ray_dirty = false
			_update_target_ray()
		return

	if is_sitting:
		if fwd_p or back_p or left_p or right_p or jump_just:
			stand_up_from_seat()
		else:
			velocity = Vector3.ZERO
			_update_avatar_and_camera(delta, Vector3.ZERO, true, false, false, false)
			if run_ray_now:
				_target_ray_accum = 0.0
				_target_ray_dirty = false
				_update_target_ray()
			return

	chunk_manager.ensure_player_collision_ring(global_position, 2.5)

	var in_water := is_in_open_water()
	var pool_info := chunk_manager.generator.get_cave_water_info_at(global_position + Vector3(0.0, 0.35, 0.0))
	var in_cave_pool := bool(pool_info.get("submerged", false))
	var water_lvl := float(pool_info.get("pool_y", 40.5)) if in_cave_pool else (float(TerrainGenerator.SEA_LEVEL) + chunk_manager.water_level_offset)
	var col_info_here := _get_col_info_cached(int(floor(global_position.x)), int(floor(global_position.z)))
	var cur_ice_state := str(col_info_here.get("ice_state", TerrainGenerator.ICE_NONE))
	var cell_key := Vector2i(int(floor(global_position.x / 2.0)), int(floor(global_position.z / 2.0)))
	var over_open_water_col := float(col_info_here["surface_y"]) < water_lvl - 0.15 and not in_cave_pool and global_position.y >= float(col_info_here["surface_y"]) - 2.2
	var water_depth := float(pool_info.get("depth", 3.0)) if in_cave_pool else (water_lvl - float(col_info_here["surface_y"]))
	var on_kristall_ice := chunk_manager.generator.is_on_kristall_ice(global_position)
	var standing_on_ice := (
		(over_open_water_col
		and cur_ice_state != TerrainGenerator.ICE_NONE
		and not _broken_ice_cells.has(cell_key)
		and global_position.y >= water_lvl - 0.35
		and global_position.y <= water_lvl + 0.65)
		or on_kristall_ice
	)

	is_on_ice = standing_on_ice
	is_swimming = in_water and not standing_on_ice and water_depth >= 0.88
	ice_layer = TerrainGenerator.ICE_SOLID if on_kristall_ice else (cur_ice_state if standing_on_ice else TerrainGenerator.ICE_NONE)

	if standing_on_ice:
		in_water = false
		if not on_kristall_ice:
			if global_position.y < water_lvl:
				global_position.y = water_lvl
			if velocity.y < 0.0:
				velocity.y = 0.0
		elif not is_on_floor():
			velocity.y -= GRAVITY * delta
		if jump_just:
			velocity.y = JUMP_VELOCITY

		# Zwei Eis-Schichten:
		# - solid (< -5 Grad C & Kristalltiefe-Eis): traegt Spieler sicher, KEINE Einbruch-Animation
		# - thin (-5..0 Grad C): bricht unter dem Spieler ein inkl. Riss-/Einbruch-Animation
		if not on_kristall_ice and cur_ice_state == TerrainGenerator.ICE_THIN:
			thin_ice_cracking = true
			_thin_ice_crack_timer += delta
			_ice_shake_amp = clampf(_thin_ice_crack_timer / THIN_ICE_BREAK_TIME, 0.0, 1.0) * 0.09
			if _thin_ice_crack_timer >= THIN_ICE_BREAK_TIME:
				_broken_ice_cells[cell_key] = true
				ice_break_count += 1
				thin_ice_cracking = false
				_thin_ice_crack_timer = 0.0
				_ice_shake_amp = 0.16
				is_on_ice = false
				ice_layer = TerrainGenerator.ICE_NONE
				velocity.y = -2.4
				_spawn_ice_crack_fx(Vector3(global_position.x, water_lvl + 0.02, global_position.z))
		else:
			thin_ice_cracking = false
			_thin_ice_crack_timer = 0.0
			_ice_shake_amp = maxf(0.0, _ice_shake_amp - delta * 0.8)
	else:
		thin_ice_cracking = false
		_thin_ice_crack_timer = 0.0
		_ice_shake_amp = maxf(0.0, _ice_shake_amp - delta * 0.8)
		if is_swimming:
			# Echtes Schwimmen mit natuerlichem Auftrieb an der Wasseroberflaeche (kein Absinken zum Laufen am Grund!)
			if jump_held:
				velocity.y = 4.2
			elif _is_descend_pressed():
				velocity.y = -3.6
			else:
				var surface_swim_y := water_lvl - 1.00
				var buoy := clampf((surface_swim_y - global_position.y) * 4.5, -1.8, 2.8)
				velocity.y = lerpf(velocity.y, buoy, 1.0 - exp(-6.0 * delta))
		elif in_water:
			velocity.y -= GRAVITY * 0.22 * delta
			velocity.y = maxf(velocity.y, -2.6)
			if jump_held:
				velocity.y = 4.4
		else:
			if not is_on_floor():
				velocity.y -= GRAVITY * delta
			elif jump_just and not is_on_steep_slope:
				velocity.y = JUMP_VELOCITY * (1.45 if _is_standing_on_bounce_mushroom() else 1.0)
			elif not is_on_steep_slope and velocity.y < 0.0:
				velocity.y = 0.0

	var input_vec := Vector2.ZERO
	if fwd_p:
		input_vec.y -= 1.0
	if back_p:
		input_vec.y += 1.0
	if left_p:
		input_vec.x -= 1.0
	if right_p:
		input_vec.x += 1.0

	var move_dir := transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)
	move_dir.y = 0.0
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()

	var speed := SPRINT_SPEED if sprinting else MOVE_SPEED
	is_crouching = is_on_floor() and not in_water and not standing_on_ice and _is_descend_pressed()
	var climb_probe := _probe_climbable_wall(move_dir)
	var wants_climb := (not in_water) and (not standing_on_ice) and (stamina > 2.0 or is_creative_mode()) and (fwd_p and jump_held) and (is_on_wall() or bool(climb_probe["has_wall"]))
	is_climbing = wants_climb
	if is_climbing:
		is_crouching = false
		_was_airborne = false
		_fall_peak_y = -9999.0
		if not is_creative_mode():
			stamina = maxf(0.0, stamina - 8.5 * delta)
			stamina_changed.emit(stamina, MAX_STAMINA)
		if bool(climb_probe["can_mantle"]):
			# Sauber auf Dach, Mauerkrone oder Vorsprung hochziehen ohne durchzufallen!
			var m_pos: Vector3 = climb_probe["mantle_pos"] as Vector3
			global_position = m_pos + Vector3(0.0, 0.08, 0.0)
			velocity = Vector3(move_dir.x * 2.2, 0.8, move_dir.z * 2.2)
			is_climbing = false
		else:
			velocity.y = CLIMB_SPEED
	elif is_crouching:
		speed *= CROUCH_SPEED_MULT
	if in_water:
		speed *= 0.68
	if standing_on_ice:
		# Rutschiges Eis: niedrige Reibung, Spieler rutscht beim Stoppen einige Meter weiter
		var target_vx := move_dir.x * speed
		var target_vz := move_dir.z * speed
		var accel := ICE_ACCEL if move_dir.length_squared() > 0.01 else ICE_DECEL
		velocity.x = move_toward(velocity.x, target_vx, accel * delta)
		velocity.z = move_toward(velocity.z, target_vz, accel * delta)
	elif is_climbing:
		# Beim Klettern sanft gegen die Wand druecken, damit der Charakter sicher haelt
		var wall_n: Vector3 = climb_probe.get("wall_normal", Vector3.ZERO) as Vector3
		var climb_push := (-wall_n * 1.6) if wall_n.length_squared() > 0.01 else (move_dir * 1.4)
		velocity.x = climb_push.x
		velocity.z = climb_push.z
	else:
		velocity.x = move_dir.x * speed
		velocity.z = move_dir.z * speed

	if is_on_steep_slope and not in_water and not standing_on_ice and not is_climbing:
		var wants_jump := jump_held or jump_just
		var slope_res := evaluate_slope_response(
			_steep_slope_normal,
			Vector3(velocity.x, 0.0, velocity.z),
			velocity.y,
			wants_jump,
			delta
		)
		var shv: Vector3 = slope_res["h_vel"]
		velocity.x = shv.x
		velocity.z = shv.z
		velocity.y = float(slope_res["vel_y"])

	var ws_node := get_parent().get_node_or_null("WeatherSystem") if get_parent() != null else null
	if ws_node != null and ws_node.has_method("get_wind_push_vector"):
		var wp: Vector3 = ws_node.get_wind_push_vector(global_position)
		velocity.x += wp.x * 0.45
		velocity.z += wp.z * 0.45

	var _pre_move_vy := velocity.y
	move_and_slide()
	_tick_footstep_audio(delta, _pre_move_vy, in_water, sprinting)
	_update_steep_slope_contact()
	_anti_stuck_depenetrate()
	_check_movement_stuck_watchdog(delta, move_dir, in_water)

	# Absturz-Schutz unter tiefstem Weltboden (Kristalltiefe & Hollow bleiben voll erreichbar!)
	if global_position.y < float(TerrainGenerator.WORLD_MIN_Y) - 8.0:
		global_position = chunk_manager.generator.find_spawn_position()
		velocity = Vector3.ZERO

	_target_fov = minf(115.0, _base_fov + 4.0) if (sprinting and not is_crouching and move_dir.length_squared() > 0.01) else _base_fov
	_update_avatar_and_camera(delta, velocity, is_on_floor(), false, sprinting and not is_crouching, is_swimming)
	chunk_manager.update_player_position(global_position, _get_stream_forward_dir(move_dir), false, SPRINT_SPEED, velocity)
	if run_ray_now:
		_target_ray_accum = 0.0
		_target_ray_dirty = false
		_update_target_ray()


# --- Audio-Integration (v0.60.0): Schritte ueber Erde/Gras/Stein/Sand/Holz/Wasser & Abbau-SFX ---
var _footstep_dist_accum: float = 0.0
var _was_on_floor_audio: bool = true


func _detect_footstep_surface(in_water: bool) -> String:
	if in_water:
		return "water"
	var slide_cnt := get_slide_collision_count()
	for i in slide_cnt:
		var col := get_slide_collision(i)
		if col == null or col.get_normal().y < 0.65:
			continue
		var obj := col.get_collider()
		if obj is Object:
			var o := obj as Object
			if o.has_meta("structure_label") or o.has_meta("module_label"):
				var lbl := str(o.get_meta("structure_label", o.get_meta("module_label", ""))).to_lower()
				if lbl.contains("holz") or lbl.contains("steg") or lbl.contains("bruecke") or lbl.contains("brücke") or lbl.contains("bank") or lbl.contains("boden"):
					return "wood"
				return "stone"
	if chunk_manager != null and chunk_manager.generator != null:
		var gen := chunk_manager.generator
		if gen.has_method("get_biome_at"):
			var bid := int(gen.get_biome_at(global_position.x, global_position.z))
			if bid == TerrainGenerator.BIOME_SHORE or bid == TerrainGenerator.BIOME_CRYSTAL_SHORE or bid == TerrainGenerator.BIOME_SAND_MOUNTAIN:
				return "sand"
			elif bid == TerrainGenerator.BIOME_MOUNTAIN or bid == TerrainGenerator.BIOME_GIGANT or bid == TerrainGenerator.BIOME_FIRE_CAVE or bid == TerrainGenerator.BIOME_FAUST_CAVE or bid == TerrainGenerator.BIOME_ORVEX_CAVERN:
				return "stone"
		if global_position.y <= float(TerrainGenerator.SEA_LEVEL) + 1.6:
			return "sand"
		if global_position.y >= 118.0:
			return "stone"
	return "earth"


func _tick_footstep_audio(delta: float, pre_move_vy: float, in_water: bool, sprinting: bool) -> void:
	var sm := get_node_or_null("/root/SoundManager") if is_inside_tree() else null
	if sm == null or not sm.has_method("play_footstep"):
		_was_on_floor_audio = is_on_floor()
		return
	var grounded := is_on_floor()
	if grounded and not _was_on_floor_audio and pre_move_vy < -3.0:
		sm.play_footstep(_detect_footstep_surface(in_water), false, false, true)
		_footstep_dist_accum = 0.0
	_was_on_floor_audio = grounded
	if not grounded and not in_water:
		return
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed <= 0.45:
		return
	_footstep_dist_accum += horiz_speed * delta
	var stride := 1.55 if sprinting else (2.15 if is_crouching else 1.85)
	if _footstep_dist_accum >= stride:
		_footstep_dist_accum = fmod(_footstep_dist_accum, stride)
		sm.play_footstep(_detect_footstep_surface(in_water), sprinting, is_crouching, false)


func _play_harvest_sfx(material: String, is_break: bool, pos: Vector3) -> void:
	var sm := get_node_or_null("/root/SoundManager") if is_inside_tree() else null
	if sm != null and sm.has_method("play_harvest_sound"):
		sm.play_harvest_sound(material, is_break, pos)


func _update_avatar_and_camera(delta: float, cur_vel: Vector3, grounded: bool, flying: bool, sprinting: bool, swimming: bool = false) -> void:
	_turn_bank = lerpf(_turn_bank, 0.0, 1.0 - exp(-8.0 * delta))
	if _camera_pivot != null:
		var target_cam_y := 1.24 if (is_crouching and not flying and not swimming) else (1.28 if is_sitting else 1.76)
		_camera_pivot.position.y = lerpf(_camera_pivot.position.y, target_cam_y, 1.0 - exp(-10.0 * delta))
	if _camera != null:
		_camera.fov = lerpf(_camera.fov, _target_fov, 1.0 - exp(-7.0 * delta))
		if _ice_shake_amp > 0.001:
			_camera.h_offset = randf_range(-_ice_shake_amp, _ice_shake_amp)
			_camera.v_offset = randf_range(-_ice_shake_amp, _ice_shake_amp)
		else:
			_camera.h_offset = 0.0
			_camera.v_offset = 0.0
	var want_block := (
		not paused
		and not is_dead
		and not flying
		and not swimming
		and not is_climbing
		and not is_sitting
		and has_shield_equipped()
		and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	)
	is_blocking = want_block

	if _avatar != null:
		var h_vel := Vector3(cur_vel.x, 0.0, cur_vel.z)
		if _fp_tool_rig != null:
			_fp_tool_rig.set_motion_context(h_vel.length(), sprinting, is_crouching, grounded)
			_fp_tool_rig.set_blocking(is_blocking and ItemCatalog.is_shield(get_right_equipped_item_id()))
		if _fp_tool_rig_left != null:
			_fp_tool_rig_left.set_motion_context(h_vel.length(), sprinting, is_crouching, grounded)
			_fp_tool_rig_left.set_blocking(is_blocking and ItemCatalog.is_shield(get_left_equipped_item_id()))
		_avatar.set_blocking(is_blocking)
		var cur_move_in := Vector2.ZERO
		if Input.is_action_pressed("move_forward"):
			cur_move_in.y -= 1.0
		if Input.is_action_pressed("move_back"):
			cur_move_in.y += 1.0
		if Input.is_action_pressed("move_left"):
			cur_move_in.x -= 1.0
		if Input.is_action_pressed("move_right"):
			cur_move_in.x += 1.0
		_avatar.update_motion(delta, h_vel, cur_vel.y, grounded, flying, sprinting, _pitch, _turn_bank, swimming, is_crouching, is_climbing, cur_move_in)
		if third_person and _camera != null and _camera_pivot != null:
			var desired_d := THIRD_PERSON_ARM_LENGTH
			if _spring_arm != null and is_inside_tree():
				var hit_len := _spring_arm.get_hit_length()
				if hit_len > 0.001:
					desired_d = minf(desired_d, hit_len)
			if chunk_manager != null and chunk_manager.generator != null and not is_in_real_cavity(global_position):
				var back_dir := _camera_pivot.global_transform.basis.z.normalized()
				var piv := _camera_pivot.global_position
				for si in range(1, 5):
					var frac := float(si) * 0.25
					var test_d := frac * THIRD_PERSON_ARM_LENGTH
					if test_d > desired_d:
						break
					var sp := piv + back_dir * test_d
					var surf_y := chunk_manager.get_surface_height_world(sp.x, sp.z)
					if sp.y < surf_y + 0.34:
						desired_d = minf(desired_d, maxf(0.0, (frac - 0.12) * THIRD_PERSON_ARM_LENGTH))
						break
			if desired_d < _cur_cam_dist:
				_cur_cam_dist = desired_d
			else:
				_cur_cam_dist = lerpf(_cur_cam_dist, desired_d, 1.0 - exp(-5.0 * maxf(delta, 0.001)))
			_camera.position = Vector3(0.0, 0.0, _cur_cam_dist)
			_avatar.set_first_person_hidden(_cur_cam_dist < 0.75)
		elif _camera != null:
			_cur_cam_dist = 0.0
			_camera.position = Vector3.ZERO


func _probe_climbable_wall(move_dir: Vector3) -> Dictionary:
	var res := {"has_wall": false, "can_mantle": false, "mantle_pos": Vector3.ZERO, "wall_normal": Vector3.ZERO}
	if not is_inside_tree():
		return res
	var world := get_world_3d()
	if world == null or world.direct_space_state == null:
		return res
	var fwd := move_dir
	if fwd.length_squared() < 0.01:
		fwd = -global_transform.basis.z
		fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		return res
	fwd = fwd.normalized()
	var space := world.direct_space_state
	var excl := [get_rid()]
	# 1) Pruefe Knie- & Brust-Raycast auf feste Wand, Mauer, Zaun oder Hauswand (Layer 1)
	var hit_low := Dictionary()
	var hit_mid := Dictionary()
	for h_i in 2:
		var y_off := 0.55 if h_i == 0 else 1.20
		var orig := global_position + Vector3(0.0, y_off, 0.0)
		var q := PhysicsRayQueryParameters3D.create(orig, orig + fwd * 0.88, 1, excl)
		var h := space.intersect_ray(q)
		if h_i == 0:
			hit_low = h
		else:
			hit_mid = h
	var wall_hit: Dictionary = hit_mid if not hit_mid.is_empty() else hit_low
	if wall_hit.is_empty():
		return res
	var wn: Vector3 = wall_hit.get("normal", Vector3.ZERO) as Vector3
	# Nur steile Waende/Kanten (> 45 Grad), keine flachen Boeden
	if wn.y > 0.65:
		return res
	res["has_wall"] = true
	res["wall_normal"] = Vector3(wn.x, 0.0, wn.z).normalized()
	# 2) Pruefe ueber Kopfkante (y+1.82), ob die Wand/Mauer endet und oben ein begehbares Dach / Mauerkrone liegt
	var top_orig := global_position + Vector3(0.0, 1.82, 0.0)
	var q_top := PhysicsRayQueryParameters3D.create(top_orig, top_orig + fwd * 0.95, 1, excl)
	var hit_top := space.intersect_ray(q_top)
	if hit_top.is_empty():
		var land_start := global_position + fwd * 0.72 + Vector3(0.0, 2.25, 0.0)
		var land_end := global_position + fwd * 0.72 + Vector3(0.0, 0.25, 0.0)
		var q_down := PhysicsRayQueryParameters3D.create(land_start, land_end, 1, excl)
		var hit_down := space.intersect_ray(q_down)
		if not hit_down.is_empty():
			var dn: Vector3 = hit_down.get("normal", Vector3.ZERO) as Vector3
			var dp: Vector3 = hit_down.get("position", Vector3.ZERO) as Vector3
			if dn.y >= 0.42 and dp.y > global_position.y + 0.30 and dp.y <= global_position.y + 1.95:
				res["can_mantle"] = true
				res["mantle_pos"] = dp
	return res


func _spawn_ice_crack_fx(pos: Vector3) -> void:
	var host := get_parent()
	if host == null:
		return
	var fx := Node3D.new()
	fx.name = "IceCrackFX"
	fx.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.76, 0.91, 0.99, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.14
	for i in 6:
		var ang := float(i) * (TAU / 6.0)
		var shard := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.45, 0.07, 0.35)
		shard.mesh = bm
		shard.material_override = mat
		shard.position = Vector3(cos(ang) * 0.55, -0.02, sin(ang) * 0.55)
		shard.rotation = Vector3(randf_range(-0.4, 0.4), ang, randf_range(-0.4, 0.4))
		fx.add_child(shard)
	host.add_child(fx)
	var tw := host.create_tween()
	tw.tween_property(fx, "position:y", pos.y - 1.6, 0.55)
	tw.tween_callback(fx.queue_free)


func _get_stream_forward_dir(move_dir: Vector3 = Vector3.ZERO) -> Vector3:
	var mh := Vector3(move_dir.x, 0.0, move_dir.z)
	if mh.length_squared() > 0.01:
		return mh.normalized()
	var cam_fwd := -_camera_pivot.global_transform.basis.z if _camera_pivot != null else -transform.basis.z
	cam_fwd.y = 0.0
	if cam_fwd.length_squared() > 0.01:
		return cam_fwd.normalized()
	return Vector3(0.0, 0.0, -1.0)


func _update_steep_slope_contact() -> void:
	is_on_steep_slope = false
	current_slope_deg = 0.0
	_steep_slope_normal = Vector3.UP
	var best_deg := 0.0
	var best_normal := Vector3.UP
	var col_count := get_slide_collision_count()
	for i in col_count:
		var col := get_slide_collision(i)
		if col == null:
			continue
		var n := col.get_normal().normalized()
		if n.y <= 0.03:
			continue
		var deg := rad_to_deg(acos(clampf(n.y, -1.0, 1.0)))
		if deg > MAX_WALKABLE_SLOPE_DEG and deg < 88.0 and deg > best_deg:
			best_deg = deg
			best_normal = n
	if best_deg > MAX_WALKABLE_SLOPE_DEG:
		is_on_steep_slope = true
		current_slope_deg = best_deg
		_steep_slope_normal = best_normal
	elif is_on_floor():
		var fn := get_floor_normal().normalized()
		current_slope_deg = rad_to_deg(acos(clampf(fn.y, -1.0, 1.0)))


func is_in_real_cavity(pos: Vector3) -> bool:
	if chunk_manager == null or chunk_manager.generator == null:
		return false
	if chunk_manager.has_carved_voxel_near(pos):
		return true
	var surf_y := chunk_manager.get_surface_height_world(pos.x, pos.z)
	if pos.y < surf_y - 1.5:
		var d_low := chunk_manager.sample_density_world(pos + Vector3(0.0, 0.35, 0.0))
		var d_high := chunk_manager.sample_density_world(pos + Vector3(0.0, 1.35, 0.0))
		if d_low < -0.15 and d_high < -0.15:
			return true
	return false


func _anti_stuck_depenetrate() -> void:
	if chunk_manager == null or chunk_manager.generator == null or fly_mode or is_swimming or is_on_ice:
		return
	var d_feet := chunk_manager.sample_density_world(global_position + Vector3(0.0, 0.25, 0.0))
	var d_chest := chunk_manager.sample_density_world(global_position + Vector3(0.0, 0.95, 0.0))
	var d_head := chunk_manager.sample_density_world(global_position + Vector3(0.0, 1.55, 0.0))
	# 1) Flaches Einbuggen an schraegen Haengen sanft direkt auf die Oberflaeche heben (nie in echten Hoehlen!)
	if not is_in_real_cavity(global_position) and d_feet > 0.08 and d_head <= 0.10:
		var ground_y := chunk_manager.get_surface_height_world(global_position.x, global_position.z)
		var lift := ground_y + 0.02 - global_position.y
		if lift > 0.01 and lift <= 0.95:
			var target_chest := chunk_manager.sample_density_world(Vector3(global_position.x, ground_y + 0.97, global_position.z))
			var target_head := chunk_manager.sample_density_world(Vector3(global_position.x, ground_y + 1.57, global_position.z))
			if target_chest <= 0.15 and target_head <= 0.05:
				global_position.y = ground_y + 0.02
				velocity.y = maxf(0.0, velocity.y)
				return
	# 1b) Auch in gegrabenen Kratern/Hoehlen Fuesse aus Kanten/Dreiecksnaehten befreien, solange der Kopf frei ist!
	if d_feet > 0.18 and d_head <= 0.05:
		var lifted := false
		for _s in 4:
			var next_head := chunk_manager.sample_density_world(global_position + Vector3(0.0, 1.71, 0.0))
			if next_head > 0.05:
				break
			global_position.y += 0.16
			lifted = true
			if chunk_manager.sample_density_world(global_position + Vector3(0.0, 0.25, 0.0)) <= 0.12:
				break
		if lifted:
			velocity.y = maxf(0.0, velocity.y)
			return
	# 2) Tiefes Verschuetten im massiven Fels schrittweise nach oben retten
	if d_feet > 0.55 and d_chest > 0.50 and d_head > 0.35:
		var escaped := false
		for _step in 24:
			global_position.y += 0.45
			var f_ok := chunk_manager.sample_density_world(global_position + Vector3(0.0, 0.25, 0.0)) <= 0.15
			var h_ok := chunk_manager.sample_density_world(global_position + Vector3(0.0, 1.55, 0.0)) <= 0.0
			if f_ok and h_ok:
				velocity = Vector3.ZERO
				escaped = true
				break
		if not escaped:
			global_position = chunk_manager.generator.find_spawn_position()
			velocity = Vector3.ZERO


func _check_movement_stuck_watchdog(delta: float, move_dir: Vector3, in_water: bool) -> void:
	if chunk_manager == null or fly_mode or is_on_steep_slope or is_swimming or in_water or move_dir.length_squared() <= 0.25:
		_stuck_timer = 0.0
		return
	if _stuck_timer <= 0.0:
		_stuck_anchor_pos = global_position
	var h_moved := Vector2(global_position.x - _stuck_anchor_pos.x, global_position.z - _stuck_anchor_pos.z).length()
	if h_moved > 0.12:
		_stuck_timer = 0.0
		_stuck_anchor_pos = global_position
		return
	if get_slide_collision_count() <= 0:
		_stuck_timer = 0.0
		return
	var md := move_dir.normalized()
	var chest_ahead := chunk_manager.sample_density_world(global_position + md * 0.55 + Vector3(0.0, 0.85, 0.0))
	var head_ahead := chunk_manager.sample_density_world(global_position + md * 0.55 + Vector3(0.0, 1.55, 0.0))
	var overhead := chunk_manager.sample_density_world(global_position + Vector3(0.0, 1.85, 0.0))
	if chest_ahead <= 0.05 and head_ahead <= 0.05 and overhead <= 0.05:
		_stuck_timer += delta
		if _stuck_timer >= 0.35:
			global_position.y += 0.36
			global_position += md * 0.18
			velocity.y = maxf(velocity.y, 1.2)
			auto_unstuck_count += 1
			_stuck_timer = 0.0
			_stuck_anchor_pos = global_position
	else:
		_stuck_timer = 0.0


func _set_ring_color(col: Color) -> void:
	if _selection_ring_mat != null:
		_selection_ring_mat.albedo_color = col


func _update_target_ray() -> void:
	if _camera == null or chunk_manager == null:
		return
	var space := get_world_3d().direct_space_state if get_world_3d() != null else null
	if space == null:
		return
	var origin := _camera.global_position
	var ray_dir := -_camera.global_transform.basis.z
	var end := origin + ray_dir * REACH_DISTANCE
	var query := PhysicsRayQueryParameters3D.create(origin, end)
	query.collision_mask = 1 | FaunaCreature.FAUNA_COLLISION_LAYER
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)

	_current_fauna = null
	_current_resident = null
	_current_element = {"found": false}

	var terrain_dist := REACH_DISTANCE
	var collider = null
	var hp := Vector3.ZERO
	var hn := Vector3.UP
	if not hit.is_empty():
		hp = hit["position"]
		hn = (hit["normal"] as Vector3).normalized()
		collider = hit.get("collider", null)
		terrain_dist = origin.distance_to(hp)
		_current_hit = {"hit": true, "position": hp, "normal": hn, "collider": collider}
	else:
		_current_hit = {"hit": false}

	var target_lbl := ""
	var eq_id := get_equipped_item_id()

	# 1) Fauna / Gegner (hoechste Prioritaet beim Zielen)
	if collider is Object and (collider as Object).has_meta("fauna_creature"):
		var fc = (collider as Object).get_meta("fauna_creature")
		if fc is FaunaCreature and is_instance_valid(fc) and not (fc as FaunaCreature).is_dead:
			_current_fauna = fc as FaunaCreature
			target_lbl = _current_fauna.get_target_hud_text()
			_set_ring_color(Color(0.95, 0.28, 0.24, 0.85))
			if _selection_ring != null:
				_selection_ring.visible = true
				_selection_ring.global_position = _current_fauna.global_position + Vector3(0.0, 0.14, 0.0)
				_selection_ring.global_transform.basis = Basis.IDENTITY
			if target_lbl != _last_target_name:
				_last_target_name = target_lbl
				target_block_changed.emit(target_lbl)
			return

	# 1b) Dorfbewohner (ansprechbar mit [E], angreifbar mit LMB)
	if collider is Object and (collider as Object).has_meta("village_resident"):
		var vr = (collider as Object).get_meta("village_resident")
		if vr is VillageResident and is_instance_valid(vr) and not (vr as VillageResident).is_dead:
			_current_resident = vr as VillageResident
			target_lbl = _current_resident.get_target_hud_text()
			_set_ring_color(Color(0.32, 0.78, 0.94, 0.82))
			if _selection_ring != null:
				_selection_ring.visible = true
				_selection_ring.global_position = _current_resident.global_position + Vector3(0.0, 0.14, 0.0)
				_selection_ring.global_transform.basis = Basis.IDENTITY
			if target_lbl != _last_target_name:
				_last_target_name = target_lbl
				target_block_changed.emit(target_lbl)
			return

	# 2) Liegender gefaellter Stamm
	if collider is Object and (collider as Object).has_meta("fallen_tree"):
		var ft = (collider as Object).get_meta("fallen_tree")
		if ft != null and is_instance_valid(ft) and ft.has_method("get_status_text"):
			target_lbl = "%s · LMB Holz hacken" % str(ft.get_status_text())
			_set_ring_color(Color(0.88, 0.68, 0.30, 0.85))
	# 3) Unzerstoerbarer Vorgrath-Runen-Monolith (Vorgrath-Vorbereitung)
	elif collider is Object and (collider as Object).has_meta("unbreakable_block"):
		target_lbl = "[Versiegelt] Vorgrath-Monolith · Nur ein Superboss kann ihn brechen"
		_set_ring_color(Color(0.24, 0.58, 1.0, 0.94))
	# 3b) Frisch gefaellter Baumstumpf (abbaubar!)
	elif collider is Object and (collider as Object).has_meta("harvestable_stump"):
		target_lbl = "[Stumpf] Baumstumpf · LMB Abbauen"
		_set_ring_color(Color(0.88, 0.68, 0.30, 0.85))
	# 3b1) Sitzbank / Dorfbank / Stuhl / Kirchenbank (Step 5: IMMER Vorrang vor "Geschuetzt (Gebaeude)"!)
	elif collider is Object and (collider as Object).has_meta("interactable_seat"):
		var s_lbl := str((collider as Object).get_meta("seat_label", (collider as Object).get_meta("structure_label", "Dorfbank")))
		target_lbl = "[E] %s · Hinsetzen" % s_lbl
		_set_ring_color(Color("#2E86DE"))
	# 3b2) Oeffenbare Markt-/Hafen-Kisten, Faesser, Truhen & Doppeltuer-Schraenke (v0.52.6 + Step 5)
	elif collider is Object and (collider as Object).has_meta("interactable_container"):
		var c_entry: Dictionary = (collider as Object).get_meta("container_entry", {})
		var clbl := str(c_entry.get("label", (collider as Object).get_meta("structure_label", "Behälter")))
		var ctype := str(c_entry.get("container_type", "schrank" if (collider as Object).has_meta("is_cabinet") else "truhe"))
		if ctype == "schrank" or bool((collider as Object).get_meta("is_cabinet", false)):
			var cab_open := bool(c_entry.get("is_open", false))
			if cab_open:
				target_lbl = "[Schrank] %s · [E] Schließen · [F] Inhalt" % clbl
			else:
				target_lbl = "[Schrank] %s · [E] Öffnen" % clbl
			_set_ring_color(Color("#2E86DE"))
		else:
			var cslots := int(c_entry.get("slot_count", 15))
			target_lbl = "[Behälter] %s (%d Slots) · [E] Öffnen" % [clbl, cslots]
			_set_ring_color(Color(0.95, 0.76, 0.28, 0.90))
	# 3b2b) Interaktives Bett / Etagenbett (Step 5: sauberer Fadenkreuz-Fokus ohne Schrank zu ueberlagern)
	elif collider is Object and (collider as Object).has_meta("interactable_bed"):
		var b_lbl := str((collider as Object).get_meta("bed_label", "Holzbett"))
		target_lbl = "[Bett] %s · [E] Schlafen" % b_lbl
		_set_ring_color(Color("#2E86DE"))
	# 3b3) Interaktiver Dorfbrunnen (v0.54.2)
	elif collider is Object and (collider as Object).has_meta("interactable_well"):
		target_lbl = "[Brunnen] Dorfbrunnen · [E] Quellwasser schöpfen"
		_set_ring_color(Color(0.24, 0.74, 0.98, 0.92))
	# 3c) Einzelnes abbaubares Gebaeudebauteil (Modulares Bausystem v0.50.0)
	elif collider is Object and (collider as Object).has_meta("modular_building_part"):
		var mlbl := str((collider as Object).get_meta("module_label", "Bauteil"))
		var pnode = (collider as Object).get_meta("modular_part_node", null)
		var mp_prog := ""
		if pnode is Node3D and is_instance_valid(pnode) and (pnode.has_meta("module_hp") or pnode.has_meta("hp")):
			var p_max := int(pnode.get_meta("module_max_hp", pnode.get_meta("max_hp", 3)))
			var p_cur := int(pnode.get_meta("module_hp", pnode.get_meta("hp", p_max)))
			var p_done := clampi(p_max - p_cur, 0, p_max)
			if p_done > 0:
				mp_prog = " (%d/%d)" % [p_done, p_max]
				var hud_mp := get_parent().get_node_or_null("UILayer/WorldHUD") if get_parent() != null else null
				if hud_mp != null and hud_mp.has_method("show_harvest_progress"):
					hud_mp.show_harvest_progress(mlbl, p_done, p_max, "Abbau", 0.35)
		target_lbl = "[Bauteil] %s%s · LMB Abbauen" % [mlbl, mp_prog]
		_set_ring_color(Color("#2E86DE"))
	# 3d) Schmelzofen & Lagerfeuer (Fleisch braten, v0.62.0)
	elif collider is Object and (collider as Object).has_meta("smelting_furnace"):
		target_lbl = "[Schmelzofen] Schmiedeofen · [E] Rohes Fleisch braten"
		_set_ring_color(Color(1.0, 0.56, 0.20, 0.92))
	elif collider is Object and (collider as Object).has_meta("cooking_station"):
		target_lbl = "[Lagerfeuer] Feuerstelle · [E] Rohes Fleisch braten"
		_set_ring_color(Color(1.0, 0.62, 0.24, 0.92))
	# 4) Geschuetzte Dorfstruktur / Gebaeude / Steg / Tuer
	elif collider is Object and (collider as Object).has_meta("village_structure"):
		var slbl := str((collider as Object).get_meta("structure_label", "Gebäude"))
		target_lbl = "%s · Geschützt (Gebäude)" % slbl
		_set_ring_color(Color(0.88, 0.72, 0.35, 0.75))
	# 5) Stehender Baumstamm
	elif collider is Object and (collider as Object).has_meta("tree_colliders"):
		var tinfo := chunk_manager.get_nearest_tree_info(hp, 2.4)
		if bool(tinfo.get("ok", false)):
			var sp := str(tinfo["species"])
			var t_key := str(tinfo.get("obj_key", ""))
			var t_saved := chunk_manager.delta_storage.get_tree_damage(t_key) if (chunk_manager.delta_storage != null and not t_key.is_empty()) else 0
			var t_act := resolve_hand_for_action("mine" if sp == "futuro_pylon" else "chop")
			var t_want := "pickaxe" if sp == "futuro_pylon" else "axe"
			var t_tier := str(t_act["tier"]) if str(t_act["tool_cat"]) == t_want else "hand"
			var t_max := HarvestDurabilityCatalog.get_tree_hits(sp, t_tier)
			var t_prog := (" (%d/%d)" % [t_saved, t_max]) if t_saved > 0 else ""
			if t_saved > 0:
				var hud_t := get_parent().get_node_or_null("UILayer/WorldHUD") if get_parent() != null else null
				if hud_t != null and hud_t.has_method("show_harvest_progress"):
					hud_t.show_harvest_progress(str(HollowFoliage.TREE_LABELS.get(sp, sp)), t_saved, t_max, "Abbau" if sp == "futuro_pylon" else "Kerbe", 0.35)
			if sp == "futuro_pylon":
				target_lbl = "[Pylon] %s%s · LMB Abbauen" % [str(HollowFoliage.TREE_LABELS.get(sp, "Futuro-Pylon")), t_prog]
				_set_ring_color(Color(0.32, 0.88, 1.0, 0.88))
			else:
				target_lbl = "[Baum] %s%s · LMB Fällen" % [str(HollowFoliage.TREE_LABELS.get(sp, "Baum")), t_prog]
				_set_ring_color(Color(0.88, 0.68, 0.30, 0.85))
		else:
			target_lbl = "[Baum] Baumstamm · LMB Fällen"
			_set_ring_color(Color(0.88, 0.68, 0.30, 0.85))
	else:
		# 6) Individuelles Element (Erz, Kristall, Schatz, POI, Stein, Busch, Baum/Stumpf/Pylon, Blume, Pilz, Treibholz, Schilf)
		var elem := chunk_manager.pick_element_along_ray(origin, ray_dir, REACH_DISTANCE, terrain_dist)
		if bool(elem.get("found", false)):
			_current_element = elem
			var etype := str(elem["element_type"])
			var ekind := str(elem.get("kind", ""))
			var e_rec: Dictionary = elem.get("record", {})
			var e_key := str(e_rec.get("obj_key", ""))
			var e_prog := ""
			var e_saved := 0
			var e_max := 0
			if chunk_manager.delta_storage != null and not e_key.is_empty():
				if etype == "rock" or etype == "ore" or etype == "crystal":
					e_saved = chunk_manager.delta_storage.get_rock_damage(e_key)
					if e_saved > 0:
						var rk_act := resolve_hand_for_action("mine")
						var rk_tier := str(rk_act["tier"]) if str(rk_act["tool_cat"]) == "pickaxe" else "hand"
						e_max = HarvestDurabilityCatalog.get_rock_hits("rock" if etype == "rock" else ("kristall" if etype == "crystal" else ekind), rk_tier)
				elif etype == "tree":
					e_saved = chunk_manager.delta_storage.get_tree_damage(e_key)
					if e_saved > 0:
						var tr_act := resolve_hand_for_action("mine" if ekind == "futuro_pylon" else "chop")
						var tr_tier := str(tr_act["tier"]) if str(tr_act["tool_cat"]) == ("pickaxe" if ekind == "futuro_pylon" else "axe") else "hand"
						e_max = HarvestDurabilityCatalog.get_tree_hits(ekind, tr_tier)
			if e_saved > 0 and e_max > 0:
				e_prog = " (%d/%d)" % [e_saved, e_max]
				var hud_el := get_parent().get_node_or_null("UILayer/WorldHUD") if get_parent() != null else null
				if hud_el != null and hud_el.has_method("show_harvest_progress"):
					hud_el.show_harvest_progress(str(elem["label"]), e_saved, e_max, "Kerbe" if etype == "tree" else "Abbau", 0.35)
			match etype:
				"ore":
					target_lbl = "[Erz] %s%s · LMB Abbauen" % [str(elem["label"]), e_prog]
					_set_ring_color(Color(0.95, 0.78, 0.32, 0.88))
				"crystal":
					target_lbl = "[Kristall] %s%s · LMB Abbauen" % [str(elem["label"]), e_prog]
					_set_ring_color(Color(0.32, 0.88, 1.0, 0.88))
				"treasure":
					target_lbl = "[Schatz] %s · LMB Aufheben" % str(elem["label"])
					_set_ring_color(Color(1.0, 0.82, 0.25, 0.92))
				"poi":
					target_lbl = "[Objekt] %s · LMB Abbauen" % str(elem["label"])
					_set_ring_color(Color(0.98, 0.62, 0.24, 0.88))
				"rock":
					target_lbl = "[Fels] %s%s · LMB Abbauen" % [str(elem["label"]), e_prog]
					_set_ring_color(Color(0.92, 0.72, 0.36, 0.85))
				"bush":
					target_lbl = "[Busch] %s · LMB Ernten" % str(elem["label"])
					_set_ring_color(Color(0.42, 0.86, 0.48, 0.85))
				"tree":
					if ekind == "futuro_pylon":
						target_lbl = "[Pylon] %s%s · LMB Abbauen" % [str(elem["label"]), e_prog]
						_set_ring_color(Color(0.32, 0.88, 1.0, 0.88))
					elif ekind == "stump" or ekind == "fallen_log" or ekind == "root_cluster":
						target_lbl = "[Holz] %s%s · LMB Abbauen" % [str(elem["label"]), e_prog]
						_set_ring_color(Color(0.88, 0.68, 0.30, 0.85))
					else:
						target_lbl = "[Baum] %s%s · LMB Fällen" % [str(elem["label"]), e_prog]
						_set_ring_color(Color(0.88, 0.68, 0.30, 0.85))
				_:
					target_lbl = "[Pflanze] %s · LMB Pflücken" % str(elem["label"])
					_set_ring_color(Color(0.42, 0.92, 0.62, 0.85))
			if _selection_ring != null:
				_selection_ring.visible = true
				_selection_ring.global_position = (elem["world_pos"] as Vector3) + Vector3(0.0, 0.16, 0.0)
				_selection_ring.global_transform.basis = Basis.IDENTITY
			if target_lbl != _last_target_name:
				_last_target_name = target_lbl
				target_block_changed.emit(target_lbl)
			return

	if not hit.is_empty():
		if _selection_ring != null:
			if target_lbl.begins_with("[E]") or target_lbl.contains("Geschützt"):
				_selection_ring.visible = false
			else:
				_selection_ring.visible = true
				_selection_ring.global_position = hp + hn * 0.06
				var ref_up := Vector3.UP if absf(hn.y) < 0.92 else Vector3.RIGHT
				var right := ref_up.cross(hn).normalized()
				var fwd := hn.cross(right).normalized()
				_selection_ring.global_transform.basis = Basis(right, hn, fwd)

		if target_lbl.is_empty():
			var d_act := resolve_hand_for_action("dig")
			var d_tier := str(d_act["tier"]) if bool(d_act["can_perform"]) else "hand"
			var td_center := hp - hn * 0.35
			var td_prog_str := ""
			if chunk_manager.has_method("get_terrain_damage_progress"):
				var tp: Dictionary = chunk_manager.get_terrain_damage_progress(td_center, d_tier)
				var tp_hits := int(tp.get("hits", 0))
				var tp_max := int(tp.get("max_hits", 1))
				if tp_hits > 0:
					td_prog_str = " (%d/%d)" % [tp_hits, tp_max]
					if chunk_manager.has_method("ensure_terrain_crack_visual"):
						chunk_manager.ensure_terrain_crack_visual(str(tp.get("key", "")), hp, hn, int(tp.get("crack_stage", 1)))
					var hud_td := get_parent().get_node_or_null("UILayer/WorldHUD") if get_parent() != null else null
					if hud_td != null and hud_td.has_method("show_harvest_progress"):
						hud_td.show_harvest_progress(str(tp.get("layer_label", "Boden")), tp_hits, tp_max, "Graben", 0.35)
			_set_ring_color(Color(0.28, 0.68, 0.96, 0.72) if (fly_mode or bool(d_act["can_perform"])) else Color(0.55, 0.72, 0.85, 0.56))
			var dig_verb := "LMB Graben" if (fly_mode or bool(d_act["can_perform"])) else "LMB Graben (Hand, langsamer)"
			if hp.y < 56.0:
				target_lbl = "[Fels/Tiefe] Gestein%s · %s" % [td_prog_str, dig_verb]
			elif chunk_manager.generator != null:
				var b_id := int(chunk_manager.generator.get_column_info(int(floor(hp.x)), int(floor(hp.z)))["biome"])
				var b_name := TerrainGenerator.get_biome_name(b_id)
				target_lbl = "[Boden] %s%s · %s" % [b_name, td_prog_str, dig_verb]
			else:
				target_lbl = "[Boden] Erde / Gestein%s · %s" % [td_prog_str, dig_verb]
	else:
		if _selection_ring != null:
			_selection_ring.visible = false

	if target_lbl != _last_target_name:
		_last_target_name = target_lbl
		target_block_changed.emit(target_lbl)


func _make_hand_result(hand: String, item_id: String, can_perform: bool) -> Dictionary:
	return {
		"hand": hand,
		"item_id": item_id,
		"tool_cat": ItemCatalog.get_tool_category(item_id),
		"tier": ItemCatalog.get_harvest_tier(item_id),
		"can_perform": can_perform,
	}


func _tier_rank(tier: String) -> int:
	if tier == "eisen":
		return 3
	if tier == "stein":
		return 2
	return 1


func _score_specialized_tool(cat: String, tier: String, target_cat: String) -> int:
	if cat == target_cat:
		return 2 + _tier_rank(tier)
	if cat != "torch" and cat != "hand":
		return 1
	return 0


func _score_dig_tool(cat: String, tier: String) -> int:
	if cat == "shovel":
		return 3 + _tier_rank(tier) # eisen=6, stein=5
	if cat == "pickaxe":
		return 1 + _tier_rank(tier) # eisen=4, stein=3
	return 0


func resolve_hand_for_action(action: String) -> Dictionary:
	var r_id := get_right_equipped_item_id()
	var l_id := get_left_equipped_item_id()
	var r_cat := ItemCatalog.get_tool_category(r_id)
	var l_cat := ItemCatalog.get_tool_category(l_id)
	var r_tier := ItemCatalog.get_harvest_tier(r_id)
	var l_tier := ItemCatalog.get_harvest_tier(l_id)

	match action:
		"combat":
			var r_dmg := ItemCatalog.get_attack_damage(r_id)
			var l_dmg := ItemCatalog.get_attack_damage(l_id)
			if l_dmg > r_dmg or (is_equal_approx(l_dmg, r_dmg) and r_cat == "torch" and l_cat != "torch" and not l_id.is_empty()):
				return _make_hand_result("left", l_id, true)
			return _make_hand_result("right", r_id, true)
		"mine":
			var r_s := _score_specialized_tool(r_cat, r_tier, "pickaxe")
			var l_s := _score_specialized_tool(l_cat, l_tier, "pickaxe")
			if l_s > r_s:
				return _make_hand_result("left", l_id, true)
			return _make_hand_result("right", r_id, true)
		"chop":
			var r_s := _score_specialized_tool(r_cat, r_tier, "axe")
			var l_s := _score_specialized_tool(l_cat, l_tier, "axe")
			if l_s > r_s:
				return _make_hand_result("left", l_id, true)
			return _make_hand_result("right", r_id, true)
		"dig":
			var r_d := _score_dig_tool(r_cat, r_tier)
			var l_d := _score_dig_tool(l_cat, l_tier)
			var best := maxi(r_d, l_d)
			if l_d > r_d:
				return _make_hand_result("left", l_id, best > 0)
			return _make_hand_result("right", r_id, best > 0)
		"pick":
			var r_t := _tier_rank(r_tier)
			var l_t := _tier_rank(l_tier)
			if l_t > r_t or (l_t == r_t and r_cat == "torch" and l_cat != "torch" and not l_id.is_empty()):
				return _make_hand_result("left", l_id, true)
			return _make_hand_result("right", r_id, true)
		_:
			var r_busy_non_tool := r_id.is_empty() or r_cat == "torch"
			var l_has_active_tool := (not l_id.is_empty()) and l_cat != "torch" and (ItemCatalog.is_tool_item(l_id) or ItemCatalog.is_weapon(l_id))
			if r_busy_non_tool and l_has_active_tool:
				return _make_hand_result("left", l_id, true)
			return _make_hand_result("right", r_id, true)


func trigger_swing_visuals(hand: String = "right", action_kind: String = "chop") -> void:
	var eff_kind := action_kind
	if eff_kind == "chop":
		var eq_id := get_left_equipped_item_id() if hand == "left" else get_right_equipped_item_id()
		var eq_cat := ItemCatalog.get_tool_category(eq_id)
		if eq_cat in ["sword", "axe", "shovel", "bow"]:
			eff_kind = eq_cat
		elif eq_cat == "warhammer":
			eff_kind = "axe"
		elif eq_cat in ["dagger", "spear"]:
			eff_kind = "sword"
	if hand == "left":
		if _fp_tool_rig_left != null:
			_fp_tool_rig_left.trigger_swing()
		if _avatar != null:
			_avatar.trigger_swing("left", eff_kind)
	else:
		if _fp_tool_rig != null:
			_fp_tool_rig.trigger_swing()
		if _avatar != null:
			_avatar.trigger_swing("right", eff_kind)


func _grant_drops(drops: Array, world_pos: Vector3 = Vector3.INF) -> void:
	if drops.is_empty():
		return
	# Wenn WorldScene physische 3D-Drops verwaltet, Gegenstaende als echte geformte 3D-GLBs droppen!
	if world_pos != Vector3.INF and world_drops_requested.get_connections().size() > 0:
		world_drops_requested.emit(drops, world_pos)
		items_collected.emit(drops)
		return
	if inventory != null:
		var labels: Array[String] = []
		for d in drops:
			var iid := str(d.get("id", ""))
			var cnt := int(d.get("count", 0))
			if cnt > 0 and ItemCatalog.has_item(iid):
				var added := inventory.add_item(iid, cnt)
				if added > 0:
					labels.append("+%d %s" % [added, ItemCatalog.get_item_name(iid)])
		if not labels.is_empty():
			status_message.emit(", ".join(labels))
	items_collected.emit(drops)


func _spawn_dust_at(pos: Vector3) -> void:
	if _sculpt_dust != null:
		_sculpt_dust.global_position = pos
		_sculpt_dust.restart()
		_sculpt_dust.emitting = true


func _try_primary_action() -> void:
	if is_dead or paused:
		return
	if _attack_cooldown_timer > 0.0:
		return
	_update_target_ray()

	# 1) Kampf gegen Fauna-Kreatur (waehlt staerkste Hand egal ob links oder rechts!)
	if _current_fauna != null and is_instance_valid(_current_fauna) and not _current_fauna.is_dead:
		var c_act := resolve_hand_for_action("combat")
		var c_id := str(c_act["item_id"])
		var max_r := ItemCatalog.get_attack_range(c_id) + 1.2
		if global_position.distance_to(_current_fauna.global_position) <= max_r:
			_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(c_id)
			trigger_swing_visuals(str(c_act["hand"]), "chop")
			var dmg := ItemCatalog.get_attack_damage(c_id)
			var res := _current_fauna.take_damage(dmg, global_position, ItemCatalog.get_item_name(c_id))
			_spawn_dust_at(_current_fauna.global_position + Vector3(0.0, 0.7, 0.0))
			stamina = maxf(0.0, stamina - 6.0)
			stamina_changed.emit(stamina, MAX_STAMINA)
			if bool(res.get("protected", false)):
				status_message.emit(str(res.get("message", "Dieses Wesen ist freundlich.")))
			elif bool(res.get("killed", false)):
				status_message.emit("%s besiegt!" % str(res.get("label", "Tier")))
				_grant_drops(res.get("drops", []), _current_fauna.global_position + Vector3(0.0, 0.6, 0.0))
			else:
				status_message.emit("Treffer %.1f auf %s (%.1f/%.0f LP)" % [dmg, str(res.get("label", "Tier")), float(res.get("hp", 0.0)), float(res.get("max_hp", 1.0))])
			_update_target_ray()
			return

	# 1b) Kampf gegen Dorfbewohner (z. B. Schmied / Metzger / Wache)
	if _current_resident != null and is_instance_valid(_current_resident) and not _current_resident.is_dead:
		var r_act := resolve_hand_for_action("combat")
		var r_id := str(r_act["item_id"])
		var r_max := ItemCatalog.get_attack_range(r_id) + 1.2
		if global_position.distance_to(_current_resident.global_position) <= r_max:
			_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(r_id)
			trigger_swing_visuals(str(r_act["hand"]), "chop")
			var r_dmg := ItemCatalog.get_attack_damage(r_id)
			var r_res := _current_resident.take_damage(r_dmg, global_position, ItemCatalog.get_item_name(r_id))
			_spawn_dust_at(_current_resident.global_position + Vector3(0.0, 0.9, 0.0))
			stamina = maxf(0.0, stamina - 6.0)
			stamina_changed.emit(stamina, MAX_STAMINA)
			if bool(r_res.get("killed", false)):
				status_message.emit("%s getötet — kehrt nicht mehr zur Arbeit zurück." % str(r_res.get("label", "Bewohner")))
				_grant_drops(r_res.get("drops", []), _current_resident.global_position + Vector3(0.0, 0.6, 0.0))
				var fm_k := get_parent().get_node_or_null("FaunaManager") if get_parent() != null else null
				if fm_k != null and fm_k.has_method("on_resident_killed"):
					fm_k.on_resident_killed(_current_resident, self)
			else:
				status_message.emit("Treffer %.1f auf %s (%.1f/%.0f LP)" % [r_dmg, str(r_res.get("label", "Bewohner")), float(r_res.get("hp", 0.0)), float(r_res.get("max_hp", 1.0))])
			_update_target_ray()
			return

	var collider = _current_hit.get("collider", null)
	var hp: Vector3 = _current_hit.get("position", global_position)
	var hn: Vector3 = _current_hit.get("normal", Vector3.UP)

	# 2) Unzerstoerbarer Vorgrath-Monolith (nicht abbaubar fuer Spieler!)
	if collider is Object and (collider as Object).has_meta("unbreakable_block"):
		_play_harvest_sfx("blocked", false, hp)
		status_message.emit("Unzerstörbarer Vorgrath-Monolith — nur ein Superboss kann dieses Siegel brechen.")
		return

	# 2a) Modulares Gebaeude-Bauteil -> EINZELN ABBAUBAR & droppt echte 3D-Gegenstaende!
	if collider is Object and (collider as Object).has_meta("modular_building_part"):
		var part_node = (collider as Object).get_meta("modular_part_node", null)
		if part_node is Node3D and is_instance_valid(part_node):
			var mb_act := resolve_hand_for_action("mine")
			_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(mb_act["item_id"]))
			trigger_swing_visuals(str(mb_act["hand"]), "chop")
			_spawn_dust_at(hp + hn * 0.14)
			var dmg_pts := 2 if str(mb_act["tier"]) == "eisen" else 1
			var m_res := ModularBuildingSystem.damage_module_part(part_node as Node3D, dmg_pts)
			if bool(m_res.get("hit", false)):
				var hud_m := get_parent().get_node_or_null("UILayer/WorldHUD") if get_parent() != null else null
				var mb_lbl := str(m_res.get("label", "")).to_lower()
				var mb_mat := "wood" if (mb_lbl.contains("holz") or mb_lbl.contains("tür") or mb_lbl.contains("tuer") or mb_lbl.contains("brett")) else "stone"
				_play_harvest_sfx(mb_mat, bool(m_res.get("broken", false)), hp)
				if bool(m_res.get("broken", false)):
					var repair_id := ""
					var ws_b := get_parent().get_node_or_null("WorldStructures") as WorldStructures if get_parent() != null else null
					if ws_b != null and ws_b.has_method("capture_part_for_repair"):
						repair_id = ws_b.capture_part_for_repair(part_node as Node3D, m_res)
					status_message.emit("Bauteil abgebaut: %s (3D-Drop erzeugt)" % str(m_res["label"]))
					var drop_p: Vector3 = m_res.get("drop_pos", hp + Vector3(0.0, 0.5, 0.0)) as Vector3
					_grant_drops(m_res.get("drops", []), drop_p)
					var fm_b := get_parent().get_node_or_null("FaunaManager") if get_parent() != null else null
					if fm_b != null and fm_b.has_method("on_village_property_damaged"):
						fm_b.on_village_property_damaged(drop_p, str(m_res["label"]), str((part_node as Node).get_meta("building_id", "")), repair_id)
				elif hud_m != null and hud_m.has_method("show_harvest_progress"):
					var max_h := int(m_res.get("max_hp", 3))
					var done_h := max_h - int(m_res.get("hp", 1))
					hud_m.show_harvest_progress(str(m_res["label"]), done_h, max_h, "Abbau")
			_update_target_ray()
			return

	# 2b) Dorfgebaeude / Strukturen sind geschuetzt (kein Loch hinter Waenden graben!)
	if collider is Object and (collider as Object).has_meta("village_structure"):
		_play_harvest_sfx("blocked", false, hp)
		status_message.emit("Gebäude sind geschützt und können nicht abgebaut werden.")
		return

	# 2c) Frisch gefaellter Baumstumpf (mehrstufig abbaubar!)
	if collider is Object and (collider as Object).has_meta("harvestable_stump"):
		var s_col := collider as Object
		var ch_st := resolve_hand_for_action("chop")
		var st_tier := str(ch_st["tier"]) if str(ch_st["tool_cat"]) == "axe" else "hand"
		var max_st := HarvestDurabilityCatalog.get_tree_hits("stump", st_tier)
		var cur_st := int(s_col.get_meta("stump_hits", 0)) + 1
		s_col.set_meta("stump_hits", cur_st)
		_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(ch_st["item_id"]))
		trigger_swing_visuals(str(ch_st["hand"]), "chop")
		_spawn_dust_at(hp + hn * 0.12)
		_play_harvest_sfx("wood", cur_st >= max_st, hp)
		var hud_st := get_parent().get_node_or_null("UILayer/WorldHUD") if get_parent() != null else null
		if hud_st != null and hud_st.has_method("show_harvest_progress"):
			hud_st.show_harvest_progress("Baumstumpf", cur_st, max_st, "Kerbe")
		if cur_st >= max_st:
			var sn = s_col.get_meta("stump_node", null)
			if sn != null and is_instance_valid(sn):
				(sn as Node).queue_free()
			_grant_drops([{"id": "holz", "count": 2}], hp + Vector3(0.0, 0.45, 0.0))
		_update_target_ray()
		return

	# 3) Liegender gefaellter Stamm
	if collider is Object and (collider as Object).has_meta("fallen_tree"):
		var ft = (collider as Object).get_meta("fallen_tree")
		if ft != null and is_instance_valid(ft) and ft.has_method("take_chop_hit"):
			var chop_f := resolve_hand_for_action("chop")
			_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(chop_f["item_id"]))
			trigger_swing_visuals(str(chop_f["hand"]), "chop")
			var f_res: Dictionary = ft.take_chop_hit()
			_spawn_dust_at(hp + hn * 0.12)
			_play_harvest_sfx("wood", bool(f_res.get("harvested", false)), hp)
			var hud_f := get_parent().get_node_or_null("UILayer/WorldHUD") if get_parent() != null else null
			if hud_f != null and hud_f.has_method("show_harvest_progress"):
				hud_f.show_harvest_progress("Liegender Stamm", int(f_res["hits"]), int(f_res["max_hits"]), "Schnitt")
			if bool(f_res.get("harvested", false)):
				_grant_drops(f_res.get("drops", []), hp + Vector3(0.0, 0.45, 0.0))
			return

	# 4) Individuelles Element abbauen/pfluecken (OHNE Erdloch!)
	if bool(_current_element.get("found", false)):
		var etype := str(_current_element["element_type"])
		var cc: Vector2i = _current_element["chunk_coord"]
		var rec: Dictionary = _current_element["record"]
		var el_wp: Vector3 = _current_element["world_pos"]
		_spawn_dust_at(el_wp + Vector3(0.0, 0.25, 0.0))
		var hud_e := get_parent().get_node_or_null("UILayer/WorldHUD") if get_parent() != null else null
		if etype == "rock":
			var m_act := resolve_hand_for_action("mine")
			_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(m_act["item_id"]))
			trigger_swing_visuals(str(m_act["hand"]), "chop")
			var r_tier := str(m_act["tier"]) if str(m_act["tool_cat"]) == "pickaxe" else "hand"
			var r_res := chunk_manager.hit_rock_record(cc, rec, r_tier)
			_play_harvest_sfx("stone", bool(r_res.get("broken", false)), el_wp)
			if hud_e != null and hud_e.has_method("show_harvest_progress"):
				hud_e.show_harvest_progress(str(r_res["label"]), int(r_res["hits"]), int(r_res["max_hits"]), "Riss")
			if bool(r_res.get("broken", false)):
				_grant_drops(r_res.get("drops", []), el_wp + Vector3(0.0, 0.45, 0.0))
		elif etype == "ore" or etype == "crystal" or etype == "treasure":
			var o_act := resolve_hand_for_action("mine")
			_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(o_act["item_id"]))
			trigger_swing_visuals(str(o_act["hand"]), "chop")
			var o_tier := str(o_act["tier"]) if str(o_act["tool_cat"]) == "pickaxe" else "hand"
			var o_res := chunk_manager.hit_ore_or_crystal(cc, rec, etype, o_tier)
			_play_harvest_sfx("ore" if etype == "ore" else "crystal", bool(o_res.get("broken", false)), el_wp)
			if hud_e != null and hud_e.has_method("show_harvest_progress"):
				hud_e.show_harvest_progress(str(o_res["label"]), int(o_res["hits"]), int(o_res["max_hits"]), "Abbau")
			if bool(o_res.get("broken", false)):
				_grant_drops(o_res.get("drops", []), el_wp + Vector3(0.0, 0.45, 0.0))
		elif etype == "poi":
			var h_type := str(_current_element.get("harvest_type", "rock"))
			var poi_act := resolve_hand_for_action("chop" if h_type == "tree" else "mine")
			_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(poi_act["item_id"]))
			trigger_swing_visuals(str(poi_act["hand"]), "chop")
			var want_cat := "axe" if h_type == "tree" else "pickaxe"
			var poi_tier := str(poi_act["tier"]) if str(poi_act["tool_cat"]) == want_cat else "hand"
			var poi_res := chunk_manager.hit_poi_element(cc, rec, poi_tier)
			_play_harvest_sfx("wood" if h_type == "tree" else "stone", bool(poi_res.get("broken", false)), el_wp)
			if hud_e != null and hud_e.has_method("show_harvest_progress"):
				hud_e.show_harvest_progress(str(poi_res["label"]), int(poi_res["hits"]), int(poi_res["max_hits"]), "Abbau")
			if bool(poi_res.get("broken", false)):
				_grant_drops(poi_res.get("drops", []), el_wp + Vector3(0.0, 0.45, 0.0))
		elif etype == "tree":
			var t_sp := str(_current_element.get("kind", ""))
			var is_pylon := (t_sp == "futuro_pylon")
			var t_act := resolve_hand_for_action("mine" if is_pylon else "chop")
			var want_tcat := "pickaxe" if is_pylon else "axe"
			var t_tier := str(t_act["tier"]) if str(t_act["tool_cat"]) == want_tcat else "hand"
			var tr_res := chunk_manager.hit_tree_record(cc, rec, t_tier)
			if bool(tr_res.get("hit", false)):
				_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(t_act["item_id"]))
				trigger_swing_visuals(str(t_act["hand"]), "chop")
				var t_sfx_mat := "crystal" if t_sp == "glass_tree" else ("ore" if is_pylon else "wood")
				_play_harvest_sfx(t_sfx_mat, bool(tr_res.get("felled", false)), el_wp)
				if hud_e != null and hud_e.has_method("show_harvest_progress"):
					hud_e.show_harvest_progress(str(tr_res["label"]), int(tr_res["hits"]), int(tr_res["max_hits"]), "Abbau" if is_pylon else "Kerbe")
				if bool(tr_res.get("felled", false)):
					var fall_dir_e := -_camera.global_transform.basis.z if _camera != null else Vector3.FORWARD
					fall_dir_e.y = 0.0
					if fall_dir_e.length_squared() < 0.001:
						fall_dir_e = Vector3.FORWARD
					tree_chopped.emit(tr_res, fall_dir_e.normalized())
					var te_drops: Array = [{"id": "holz", "count": 3}]
					if is_pylon:
						te_drops = [{"id": "eisen", "count": 2}, {"id": "kristall", "count": 1}]
					elif t_sp == "stump" or t_sp == "fallen_log" or t_sp == "root_cluster":
						te_drops = [{"id": "holz", "count": 2}]
					elif t_sp == "glass_tree":
						te_drops = [{"id": "glas_splitter", "count": 3}, {"id": "kristall", "count": 1}]
					elif t_sp == "charred_tree" or t_sp == "burned_tree":
						te_drops = [{"id": "holz", "count": 1}, {"id": "kohle", "count": 1}, {"id": "asche", "count": 2}]
					elif absi(str(tr_res.get("obj_key", "")).hash()) % 2 == 0:
						te_drops.append({"id": "harz", "count": 1})
					_grant_drops(te_drops, el_wp + Vector3(0.0, 0.55, 0.0))
		else:
			var p_act := resolve_hand_for_action("pick")
			_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(p_act["item_id"]))
			trigger_swing_visuals(str(p_act["hand"]), "chop")
			var g_res := chunk_manager.pick_ground_element(cc, rec, str(p_act["tier"]))
			_play_harvest_sfx("plant", bool(g_res.get("picked", false)), el_wp)
			if hud_e != null and hud_e.has_method("show_harvest_progress") and int(g_res["max_hits"]) > 1:
				hud_e.show_harvest_progress(str(g_res["label"]), int(g_res["hits"]), int(g_res["max_hits"]), "Schnitt")
			if bool(g_res.get("picked", false)):
				_grant_drops(g_res.get("drops", []), el_wp + Vector3(0.0, 0.35, 0.0))
		_update_target_ray()
		return

	# 5) Stehenden Baum faellen (Collider-Fallback)
	if bool(_current_hit.get("hit", false)):
		var hit_tree_col := (collider is Object and (collider as Object).has_meta("tree_colliders"))
		var tree_radius := 2.8 if hit_tree_col else 2.2
		var tinfo := chunk_manager.get_nearest_tree_info(hp, tree_radius) if chunk_manager != null else {}
		if hit_tree_col or bool(tinfo.get("ok", false)):
			var fb_sp := str(tinfo.get("species", ""))
			var fb_pylon := (fb_sp == "futuro_pylon")
			var ch_act := resolve_hand_for_action("mine" if fb_pylon else "chop")
			var tree_tier := str(ch_act["tier"]) if str(ch_act["tool_cat"]) == ("pickaxe" if fb_pylon else "axe") else "hand"
			var hit_res := chunk_manager.hit_tree_at(hp, tree_tier, tree_radius)
			if bool(hit_res.get("hit", false)):
				_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(ch_act["item_id"]))
				trigger_swing_visuals(str(ch_act["hand"]), "chop")
				_spawn_dust_at(hp + hn * 0.12)
				var fb_mat := "crystal" if fb_sp == "glass_tree" else ("ore" if fb_pylon else "wood")
				_play_harvest_sfx(fb_mat, bool(hit_res.get("felled", false)), hp)
				var hud_node := get_parent().get_node_or_null("UILayer/WorldHUD") if get_parent() != null else null
				if hud_node != null and hud_node.has_method("show_harvest_progress"):
					hud_node.show_harvest_progress(str(hit_res["label"]), int(hit_res["hits"]), int(hit_res["max_hits"]), "Abbau" if fb_pylon else "Kerbe")
				if bool(hit_res.get("felled", false)):
					var fall_dir := -_camera.global_transform.basis.z if _camera != null else Vector3.FORWARD
					fall_dir.y = 0.0
					if fall_dir.length_squared() < 0.001:
						fall_dir = Vector3.FORWARD
					tree_chopped.emit(hit_res, fall_dir.normalized())
					var t_drops: Array = [{"id": "holz", "count": 3}]
					var h_sp := str(hit_res.get("species", ""))
					if h_sp == "futuro_pylon":
						t_drops = [{"id": "eisen", "count": 2}, {"id": "kristall", "count": 1}]
					elif h_sp == "stump" or h_sp == "fallen_log" or h_sp == "root_cluster":
						t_drops = [{"id": "holz", "count": 2}]
					elif h_sp == "glass_tree":
						t_drops = [{"id": "glas_splitter", "count": 3}, {"id": "kristall", "count": 1}]
					elif h_sp == "charred_tree" or h_sp == "burned_tree":
						t_drops = [{"id": "holz", "count": 1}, {"id": "kohle", "count": 1}, {"id": "asche", "count": 2}]
					elif absi(str(hit_res.get("obj_key", "")).hash()) % 2 == 0:
						t_drops.append({"id": "harz", "count": 1})
					_grant_drops(t_drops, hp + Vector3(0.0, 0.55, 0.0))
				_update_target_ray()
				return

	# 6) Erde / Terrain graben (Minecraft-Prinzip: immer abbaubar, mit passendem Werkzeug schneller, Fortschritt bleibt!)
	if bool(_current_hit.get("hit", false)):
		var dig_act := resolve_hand_for_action("dig")
		var eff_tier := str(dig_act["tier"]) if bool(dig_act["can_perform"]) else "hand"
		_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(dig_act["item_id"])) if bool(dig_act["can_perform"]) else 0.42
		var dig_anim := "shovel" if str(dig_act["tool_cat"]) == "shovel" else "chop"
		trigger_swing_visuals(str(dig_act["hand"]), dig_anim)
		if fly_mode:
			_play_harvest_sfx("earth", true, hp)
			_try_sculpt(true)
			return
		var center := hp - hn * 0.35
		if chunk_manager != null and chunk_manager.has_method("hit_terrain_at"):
			var t_res: Dictionary = chunk_manager.hit_terrain_at(center, eff_tier, hp, hn)
			if not bool(t_res.get("allowed", false)):
				_play_harvest_sfx("blocked", false, hp)
				status_message.emit(str(t_res.get("reason", "Unzerstörbares Gestein.")))
				return
			_spawn_dust_at(hp + hn * 0.12)
			_play_harvest_sfx("earth", bool(t_res.get("broken", false)), hp)
			var hud_d := get_parent().get_node_or_null("UILayer/WorldHUD") if get_parent() != null else null
			if hud_d != null and hud_d.has_method("show_harvest_progress"):
				hud_d.show_harvest_progress(str(t_res.get("layer_label", "Boden")), int(t_res.get("hits", 1)), int(t_res.get("max_hits", 1)), "Graben")
			if bool(t_res.get("broken", false)):
				_try_sculpt(true)
			else:
				_update_target_ray()
		else:
			_play_harvest_sfx("earth", true, hp)
			_try_sculpt(true)
		return

	# 7) Luftschlag (mit aktiver Nicht-Fackel-Hand falls rechts leer/Fackel)
	var sw_act := resolve_hand_for_action("swing")
	_attack_cooldown_timer = ItemCatalog.get_attack_cooldown(str(sw_act["item_id"]))
	trigger_swing_visuals(str(sw_act["hand"]))


func _try_secondary_action() -> void:
	if is_dead or paused:
		return
	var r_id := get_right_equipped_item_id()
	var l_id := get_left_equipped_item_id()
	if not r_id.is_empty() and ItemCatalog.is_consumable(r_id) and inventory != null:
		var r_need_hp := ItemCatalog.get_heal_amount(r_id) > 0.0 and current_hp < MAX_HP
		var r_need_st := ItemCatalog.get_stamina_amount(r_id) > 0.0 and stamina < MAX_STAMINA
		if not r_need_hp and not r_need_st:
			status_message.emit("Du hast bereits volle 10/10 LP und volle Ausdauer." if ItemCatalog.get_stamina_amount(r_id) > 0.0 else "Du hast bereits volle 10/10 LP.")
			return
		var c_res := inventory.consume_slot(selected_slot)
		if bool(c_res.get("ok", false)):
			trigger_swing_visuals("right")
			var gained := heal(float(c_res.get("heal", 0.0)))
			var st_gained := restore_stamina(float(c_res.get("stamina", 0.0)))
			var c_parts: Array[String] = []
			if gained > 0.0:
				c_parts.append("+%.1f LP" % gained)
			if st_gained > 0.0:
				c_parts.append("+%d Ausdauer" % int(round(st_gained)))
			status_message.emit("%s genutzt (%s)" % [str(c_res.get("name", "")), " · ".join(c_parts) if not c_parts.is_empty() else "erfrischt"])
			return
	elif not l_id.is_empty() and ItemCatalog.is_consumable(l_id) and inventory != null:
		var l_need_hp := ItemCatalog.get_heal_amount(l_id) > 0.0 and current_hp < MAX_HP
		var l_need_st := ItemCatalog.get_stamina_amount(l_id) > 0.0 and stamina < MAX_STAMINA
		if not l_need_hp and not l_need_st:
			status_message.emit("Du hast bereits volle 10/10 LP und volle Ausdauer." if ItemCatalog.get_stamina_amount(l_id) > 0.0 else "Du hast bereits volle 10/10 LP.")
			return
		var cl_res := inventory.consume_left_hand()
		if bool(cl_res.get("ok", false)):
			trigger_swing_visuals("left")
			var gained_l := heal(float(cl_res.get("heal", 0.0)))
			var st_gained_l := restore_stamina(float(cl_res.get("stamina", 0.0)))
			var cl_parts: Array[String] = []
			if gained_l > 0.0:
				cl_parts.append("+%.1f LP" % gained_l)
			if st_gained_l > 0.0:
				cl_parts.append("+%d Ausdauer" % int(round(st_gained_l)))
			status_message.emit("%s genutzt (%s)" % [str(cl_res.get("name", "")), " · ".join(cl_parts) if not cl_parts.is_empty() else "erfrischt"])
			return
	if has_shield_equipped():
		return
	if not fly_mode and inventory != null:
		if inventory.has_item("erde", 1):
			if _try_sculpt(false):
				inventory.remove_item("erde", 1)
		elif inventory.has_item("stein", 1):
			if _try_sculpt(false):
				inventory.remove_item("stein", 1)
		else:
			status_message.emit("Keine Erde oder Stein zum Aufschütten im Inventar.")
		return
	_try_sculpt(false)


func _try_sculpt(carve: bool) -> bool:
	_update_target_ray()
	if not bool(_current_hit.get("hit", false)):
		return false
	var hp: Vector3 = _current_hit["position"]
	var hn: Vector3 = _current_hit["normal"]
	var center := hp - hn * 0.35 if carve else hp + hn * 0.85
	if not carve and center.distance_to(global_position + Vector3(0.0, 0.9, 0.0)) < SCULPT_RADIUS + 0.65:
		return false
	if carve:
		if chunk_manager.has_method("check_carve_permission"):
			var perm: Dictionary = chunk_manager.check_carve_permission(center)
			if not bool(perm.get("allowed", false)):
				status_message.emit(str(perm.get("reason", "Unzerstörbares Gestein.")))
				return false
		elif chunk_manager.is_near_unbreakable_block(center, 1.85):
			status_message.emit("Unzerstörbar — nur ein Superboss kann diesen Block durchbrechen.")
			return false
	if chunk_manager.sculpt_sphere(center, SCULPT_RADIUS, carve):
		_spawn_dust_at(hp + hn * 0.12)
		if carve and not fly_mode and inventory != null:
			var earth_item := "erde"
			if chunk_manager.generator != null:
				var col_b := int(chunk_manager.generator.get_column_info(int(floor(hp.x)), int(floor(hp.z)))["biome"])
				if col_b == TerrainGenerator.BIOME_SHORE or col_b == TerrainGenerator.BIOME_SAND_MOUNTAIN or col_b == TerrainGenerator.BIOME_CRYSTAL_SHORE:
					earth_item = "sand"
				elif hp.y < 54.0 or col_b == TerrainGenerator.BIOME_MOUNTAIN or col_b == TerrainGenerator.BIOME_GIGANT:
					earth_item = "stein"
			inventory.add_item(earth_item, 1)
		block_modified.emit()
		_update_target_ray()
		return true
	return false


func _is_standing_on_bounce_mushroom() -> bool:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		if col != null and col.get_normal().y > 0.55:
			var collider := col.get_collider()
			if collider != null and bool(collider.get_meta("fire_mushroom_bounce", false)):
				return true
	return false


func _has_overhead_rock_cover() -> bool:
	if chunk_manager == null or chunk_manager.generator == null:
		return false
	var sy := float(_get_col_info_cached(int(floor(global_position.x)), int(floor(global_position.z)))["surface_y"])
	for h_off in [2.1, 2.8, 3.6, 4.4]:
		if chunk_manager.generator.sample_density_with_surface(global_position.x, global_position.y + h_off, global_position.z, sy) >= 0.0:
			return true
	return false


func _update_underground_hazards(delta: float) -> void:
	active_hazard_warning = ""
	active_hazard_kind = "danger"
	_cold_stamina_mult = 1.0
	if chunk_manager == null or chunk_manager.generator == null:
		return
	var sy := float(_get_col_info_cached(int(floor(global_position.x)), int(floor(global_position.z)))["surface_y"])
	current_underground_layer = UndergroundLayerSystem.get_layer_id_at(global_position.y, sy)

	# 1) Kristalltiefe-Kaelte (0.35 LP/s + 1.6x Ausdauer, blockiert durch Fackel oder Schutzdecke)
	var cold_eval := UndergroundLayerSystem.evaluate_cold_hazard(current_underground_layer, has_torch_equipped(), false)
	if bool(cold_eval.get("active", false)):
		_cold_stamina_mult = float(cold_eval.get("stamina_mult", 1.6))
		active_hazard_warning = str(cold_eval.get("warning", ""))
		active_hazard_kind = "cold"
		_cold_dmg_timer += delta
		if _cold_dmg_timer >= 2.0:
			_cold_dmg_timer = 0.0
			if not fly_mode:
				apply_damage(float(cold_eval.get("dps", 0.35)) * 2.0, "Kälte (Kristalltiefe)")
	else:
		_cold_dmg_timer = 0.0

	# 2) Kristalltropfen-Regen (1.5 s Warnfrist, 1.25 LP/s, 100 % geschuetzt unter Felsdecke!)
	var drip := chunk_manager.generator.get_crystal_rain_info_at(global_position + Vector3(0.0, 0.8, 0.0))
	if bool(drip.get("in_drip_zone", false)):
		var covered := _has_overhead_rock_cover()
		if not covered:
			_crystal_rain_exposure += delta
		else:
			_crystal_rain_exposure = 0.0
		var cr_eval := UndergroundLayerSystem.evaluate_crystal_rain_hazard(true, covered, _crystal_rain_exposure)
		if bool(cr_eval.get("active", false)):
			active_hazard_warning = str(cr_eval.get("warning", ""))
			active_hazard_kind = "crystal"
			if not bool(cr_eval.get("warning_only", false)):
				_crystal_rain_dmg_timer += delta
				if _crystal_rain_dmg_timer >= 1.0:
					_crystal_rain_dmg_timer = 0.0
					if not fly_mode:
						apply_damage(float(cr_eval.get("dps", 1.25)), "Kristalltropfen-Regen")
			else:
				_crystal_rain_dmg_timer = 0.0
		else:
			_crystal_rain_dmg_timer = 0.0
	else:
		_crystal_rain_exposure = 0.0
		_crystal_rain_dmg_timer = 0.0

	# 3) Hollow Lava-Graben Hitzewarnung (<= 6 m)
	if current_underground_layer == "hollow":
		var linfo := chunk_manager.generator.get_hollow_lava_info_at(global_position)
		var l_eval := UndergroundLayerSystem.evaluate_lava_hazard(float(linfo.get("dist_to_lava", 999.0)), bool(linfo.get("in_lava", false)))
		if bool(l_eval.get("near", false)) or bool(l_eval.get("active", false)):
			active_hazard_warning = str(l_eval.get("warning", ""))
			active_hazard_kind = "heat"


func _apply_look_rotation() -> void:
	rotation.y = _yaw
	if _camera_pivot != null:
		_camera_pivot.rotation.x = _pitch
	if _camera != null:
		_camera.rotation.x = 0.0


func _build_selection_ring() -> void:
	_selection_ring = MeshInstance3D.new()
	_selection_ring.top_level = true
	_selection_ring.visible = false
	_selection_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus := TorusMesh.new()
	torus.inner_radius = 0.52
	torus.outer_radius = 0.60
	torus.rings = 24
	torus.ring_segments = 8
	_selection_ring_mat = StandardMaterial3D.new()
	_selection_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_selection_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_selection_ring_mat.albedo_color = Color(0.28, 0.68, 0.96, 0.72)
	torus.material = _selection_ring_mat
	_selection_ring.mesh = torus
	add_child(_selection_ring)


func _build_sculpt_dust() -> void:
	_sculpt_dust = CPUParticles3D.new()
	_sculpt_dust.top_level = true
	_sculpt_dust.one_shot = true
	_sculpt_dust.emitting = false
	_sculpt_dust.amount = 22
	_sculpt_dust.lifetime = 0.45
	_sculpt_dust.explosiveness = 0.88
	_sculpt_dust.direction = Vector3(0.0, 1.0, 0.0)
	_sculpt_dust.spread = 72.0
	_sculpt_dust.initial_velocity_min = 1.6
	_sculpt_dust.initial_velocity_max = 4.2
	_sculpt_dust.gravity = Vector3(0.0, -9.8, 0.0)
	_sculpt_dust.scale_amount_min = 0.06
	_sculpt_dust.scale_amount_max = 0.14
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.0, 1.0, 1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.36, 0.30, 0.88)
	mat.roughness = 0.95
	mesh.material = mat
	_sculpt_dust.mesh = mesh
	add_child(_sculpt_dust)


func _build_headlamp() -> void:
	if _camera == null:
		return
	_headlamp = SpotLight3D.new()
	_headlamp.visible = false
	_headlamp.position = Vector3(0.18, -0.1, -0.15)
	_headlamp.light_color = Color("#DDEEFF")
	_headlamp.light_energy = 1.65
	_headlamp.spot_range = 32.0
	_headlamp.spot_angle = 48.0
	_headlamp.spot_attenuation = 1.25
	_headlamp.shadow_enabled = false
	_camera.add_child(_headlamp)


func _ensure_input_actions() -> void:
	var mappings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"pause_menu": [KEY_ESCAPE]
	}
	for action in mappings.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var existing := InputMap.action_get_events(action)
		for kc in mappings[action]:
			var has_phys := false
			var has_log := false
			for ex in existing:
				if ex is InputEventKey:
					var exk := ex as InputEventKey
					if exk.physical_keycode == kc:
						has_phys = true
					if exk.keycode == kc:
						has_log = true
			if not has_phys:
				var ev_phys := InputEventKey.new()
				ev_phys.physical_keycode = kc
				InputMap.action_add_event(action, ev_phys)
			if not has_log:
				var ev_log := InputEventKey.new()
				ev_log.keycode = kc
				InputMap.action_add_event(action, ev_log)


func try_cook_at_aimed_station() -> String:
	var col = _current_hit.get("collider", null)
	if not (col is Object) or not (col as Object).has_meta("cooking_station"):
		return ""
	var station_lbl := "Schmelzofen" if (col as Object).has_meta("smelting_furnace") else "Lagerfeuer"
	if inventory == null:
		return ""
	var res: Dictionary = inventory.cook_raw_meat_at_fire()
	if not bool(res.get("ok", false)):
		return "%s: %s" % [station_lbl, str(res.get("message", "Kein rohes Fleisch im Inventar."))]
	if is_inside_tree():
		var sm := get_node_or_null("/root/SoundManager")
		if sm != null and sm.has_method("play_harvest_hit"):
			sm.play_harvest_hit("holz")
	var msg := "%s: %s" % [station_lbl, str(res.get("message", "Fleisch gebraten."))]
	status_message.emit(msg)
	return msg

