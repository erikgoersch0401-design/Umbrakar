class_name PlayerController
extends CharacterBody3D

## First-Person-Spielersteuerung fuer Umbrakar: Hollow (Phase 2).
## WASD Bewegung, Maus umsehen, Space Springen/Schwimmen, LMB Abbauen, RMB Platzieren, 1-6 Hotbar.

signal target_block_changed(block_name: String)
signal hotbar_changed(slot_index: int)
signal block_modified
signal pause_requested

const MOVE_SPEED := 5.6
const SPRINT_SPEED := 8.8
const JUMP_VELOCITY := 7.6
const GRAVITY := 19.6
const MOUSE_SENSITIVITY := 0.0024
const REACH_DISTANCE := 6.5

var chunk_manager: ChunkManager = null
var selected_slot: int = 0
var paused: bool = false
var mouse_captured_enabled: bool = true

var _yaw: float = 0.0
var _pitch: float = -0.14
var _camera: Camera3D = null
var _selection_box: MeshInstance3D = null
var _last_target_name: String = ""
var _current_hit: Dictionary = {"hit": false}


func _ready() -> void:
	_ensure_input_actions()
	_camera = get_node_or_null("Camera3D") as Camera3D
	_build_selection_box()
	_apply_look_rotation()


func set_paused(is_paused: bool) -> void:
	paused = is_paused
	if DisplayServer.get_name() == "headless" or not mouse_captured_enabled:
		return
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func set_spawn_state(pos: Vector3, yaw: float, pitch: float, hotbar_slot: int) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	_yaw = yaw
	_pitch = clampf(pitch, -1.48, 1.48)
	_apply_look_rotation()
	set_hotbar_slot(hotbar_slot)


func get_yaw() -> float:
	return _yaw


func get_pitch() -> float:
	return _pitch


func set_hotbar_slot(idx: int) -> void:
	var clamped := posmod(idx, BlockRegistry.HOTBAR_BLOCKS.size())
	selected_slot = clamped
	hotbar_changed.emit(selected_slot)


func get_selected_block_id() -> int:
	return BlockRegistry.HOTBAR_BLOCKS[selected_slot]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_menu"):
		pause_requested.emit()
		get_viewport().set_input_as_handled()
		return

	if paused:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * MOUSE_SENSITIVITY
		_pitch = clampf(_pitch - event.relative.y * MOUSE_SENSITIVITY, -1.48, 1.48)
		_apply_look_rotation()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_6:
			set_hotbar_slot(int(event.keycode - KEY_1))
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
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				return
			_try_mine_block()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_try_place_block()


func _physics_process(delta: float) -> void:
	if paused or chunk_manager == null:
		return

	# Gravitation pausieren, falls Chunk noch streamt
	var my_chunk := ChunkManager.world_to_chunk(global_position)
	if not chunk_manager.is_chunk_ready(my_chunk.x, my_chunk.y):
		velocity = Vector3.ZERO
		return

	var feet_block := chunk_manager.get_block_world(int(floor(global_position.x)), int(floor(global_position.y + 0.3)), int(floor(global_position.z)))
	var in_water := (feet_block == BlockRegistry.WATER)

	if in_water:
		velocity.y -= GRAVITY * 0.25 * delta
		velocity.y = maxf(velocity.y, -3.0)
		if Input.is_action_pressed("jump"):
			velocity.y = 4.2
	else:
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		elif Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_VELOCITY

	var input_vec := Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		input_vec.y -= 1.0
	if Input.is_action_pressed("move_back"):
		input_vec.y += 1.0
	if Input.is_action_pressed("move_left"):
		input_vec.x -= 1.0
	if Input.is_action_pressed("move_right"):
		input_vec.x += 1.0

	var move_dir := (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y))
	move_dir.y = 0.0
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()

	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else MOVE_SPEED
	if in_water:
		speed *= 0.62
	velocity.x = move_dir.x * speed
	velocity.z = move_dir.z * speed

	move_and_slide()

	# Absturz-Schutz unter Weltboden
	if global_position.y < -10.0:
		global_position = chunk_manager.generator.find_spawn_position()
		velocity = Vector3.ZERO

	chunk_manager.update_player_position(global_position)
	_update_target_ray()


func _update_target_ray() -> void:
	if _camera == null or chunk_manager == null:
		return
	var origin := _camera.global_position
	var dir := -_camera.global_transform.basis.z
	_current_hit = chunk_manager.raycast_voxel(origin, dir, REACH_DISTANCE)
	if bool(_current_hit.get("hit", false)):
		var bp: Vector3i = _current_hit["block_pos"]
		var bid := int(_current_hit["block_id"])
		_selection_box.visible = true
		_selection_box.global_position = Vector3(float(bp.x) + 0.5, float(bp.y) + 0.5, float(bp.z) + 0.5)
		var bname := BlockRegistry.get_block_name(bid)
		if bname != _last_target_name:
			_last_target_name = bname
			target_block_changed.emit(bname)
	else:
		_selection_box.visible = false
		if not _last_target_name.is_empty():
			_last_target_name = ""
			target_block_changed.emit("")


func _try_mine_block() -> void:
	_update_target_ray()
	if not bool(_current_hit.get("hit", false)):
		return
	var bp: Vector3i = _current_hit["block_pos"]
	var bid := int(_current_hit["block_id"])
	if not BlockRegistry.is_breakable(bid):
		return
	if chunk_manager.set_block_world(bp.x, bp.y, bp.z, BlockRegistry.AIR, false):
		block_modified.emit()
		_update_target_ray()


func _try_place_block() -> void:
	_update_target_ray()
	if not bool(_current_hit.get("hit", false)):
		return
	var bp: Vector3i = _current_hit["block_pos"]
	var n: Vector3i = _current_hit["normal"]
	var place_pos := bp + n
	if place_pos.y <= 0 or place_pos.y >= TerrainGenerator.CHUNK_HEIGHT:
		return
	# Verhindern, dass sich der Spieler selbst einmauert
	var block_aabb := AABB(Vector3(place_pos.x, place_pos.y, place_pos.z), Vector3.ONE)
	var player_aabb := AABB(global_position + Vector3(-0.32, 0.02, -0.32), Vector3(0.64, 1.66, 0.64))
	if block_aabb.intersects(player_aabb):
		return
	var existing := chunk_manager.get_block_world(place_pos.x, place_pos.y, place_pos.z)
	if existing != BlockRegistry.AIR and existing != BlockRegistry.WATER:
		return
	if chunk_manager.set_block_world(place_pos.x, place_pos.y, place_pos.z, get_selected_block_id(), true):
		block_modified.emit()
		_update_target_ray()


func _apply_look_rotation() -> void:
	rotation.y = _yaw
	if _camera != null:
		_camera.rotation.x = _pitch


func _build_selection_box() -> void:
	_selection_box = MeshInstance3D.new()
	_selection_box.top_level = true
	_selection_box.visible = false
	_selection_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var st := ImmediateMesh.new()
	var s := 0.506
	var pts := [
		Vector3(-s, -s, -s), Vector3(s, -s, -s),
		Vector3(s, -s, -s), Vector3(s, -s, s),
		Vector3(s, -s, s), Vector3(-s, -s, s),
		Vector3(-s, -s, s), Vector3(-s, -s, -s),
		Vector3(-s, s, -s), Vector3(s, s, -s),
		Vector3(s, s, -s), Vector3(s, s, s),
		Vector3(s, s, s), Vector3(-s, s, s),
		Vector3(-s, s, s), Vector3(-s, s, -s),
		Vector3(-s, -s, -s), Vector3(-s, s, -s),
		Vector3(s, -s, -s), Vector3(s, s, -s),
		Vector3(s, -s, s), Vector3(s, s, s),
		Vector3(-s, -s, s), Vector3(-s, s, s)
	]
	st.surface_begin(Mesh.PRIMITIVE_LINES)
	for p in pts:
		st.surface_add_vertex(p)
	st.surface_end()

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#63C5EA")
	_selection_box.mesh = st
	_selection_box.material_override = mat
	add_child(_selection_box)


func _ensure_input_actions() -> void:
	var key_map := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"pause_menu": [KEY_ESCAPE]
	}
	for action in key_map.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for kc in key_map[action]:
			var exists := false
			for ev in InputMap.action_get_events(action):
				if ev is InputEventKey and ev.keycode == kc:
					exists = true
					break
			if not exists:
				var kev := InputEventKey.new()
				kev.keycode = kc
				InputMap.action_add_event(action, kev)
