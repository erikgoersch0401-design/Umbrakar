class_name EquippedToolRig
extends Node3D

## Sichtbares ausgeruestetes 3D-Werkzeug / Waffe in 1st-Person (Viewmodel mit gegriffener Hand/Arm)
## und 3rd-Person (BoneAttachment3D an Hand.R des PlayerAvatar mit gegriffener Faust).
## Inkl. 3-Phasen-Schwung-Animation, Geh-Wiegen & warmem Fackellicht.

const FP_ARM_GRIP_PATH := "res://assets/models/tools/fp_arm_grip_right.glb"
const FP_ARM_OPEN_PATH := "res://assets/models/tools/fp_arm_open_right.glb"
const TP_FIST_WRAP_PATH := "res://assets/models/tools/tp_fist_wrap_right.glb"

var _current_item_id: String = "__uninitialized__"
var _rig_pivot: Node3D = null
var _model_root: Node3D = null
var _arm_root: Node3D = null
var _torch_light: OmniLight3D = null
var _is_viewmodel: bool = true
var _swing_timer: float = 0.0
var _swing_duration: float = 0.34
var _base_pos := Vector3.ZERO
var _base_rot := Vector3.ZERO
var _base_basis := Basis.IDENTITY
var _bob_phase: float = 0.0
var _move_speed: float = 0.0
var _model_cache: Dictionary = {}


func _ensure_pivot() -> void:
	if _rig_pivot == null or not is_instance_valid(_rig_pivot):
		_rig_pivot = Node3D.new()
		_rig_pivot.name = "RigPivot"
		add_child(_rig_pivot)


func configure(is_viewmodel: bool) -> void:
	_ensure_pivot()
	_is_viewmodel = is_viewmodel
	if _is_viewmodel:
		_base_pos = Vector3(0.36, -0.26, -0.58)
		_base_rot = Vector3(0.14, 0.26, -0.08)
		_base_basis = Basis.from_euler(_base_rot)
		position = _base_pos
		basis = _base_basis
		_rig_pivot.scale = Vector3.ONE * 0.62
	else:
		# Exakte Hand.R-Basis:
		#   +X_tool (Knoechel) -> +Z_bone (Handruecken aussen)
		#   +Y_tool (Klinge)   -> -X_bone (nach oben/vorne aus der Daumenseite)
		#   +Z_tool (Handgel.) -> -Y_bone (zurueck zum Unterarm)
		_base_pos = Vector3(0.0, 0.048, -0.004)
		_base_basis = Basis(Vector3(0.0, 0.0, 1.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0))
		_base_rot = _base_basis.get_euler()
		position = _base_pos
		basis = _base_basis
		_rig_pivot.scale = Vector3.ONE * 0.84


func _load_cached_scene(path: String) -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	if not _model_cache.has(path):
		_model_cache[path] = ResourceLoader.load(path)
	return _model_cache[path] as PackedScene


func _clear_children_refs() -> void:
	if _model_root != null and is_instance_valid(_model_root):
		_model_root.queue_free()
	_model_root = null
	if _arm_root != null and is_instance_valid(_arm_root):
		_arm_root.queue_free()
	_arm_root = null
	if _torch_light != null and is_instance_valid(_torch_light):
		_torch_light.queue_free()
	_torch_light = null


func set_equipped_item(item_id: String) -> void:
	_ensure_pivot()
	if _current_item_id == item_id:
		return
	_current_item_id = item_id
	_clear_children_refs()

	var mpath := ItemCatalog.get_model_path(item_id)
	var has_tool := (not mpath.is_empty()) and ResourceLoader.exists(mpath)

	if has_tool:
		var packed := _load_cached_scene(mpath)
		if packed != null:
			_model_root = packed.instantiate() as Node3D
			if _model_root != null:
				# Fackel minimal tiefer in den Griff schieben, damit Flamme klar ueber Daumen steht
				if ItemCatalog.get_tool_category(item_id) == "torch":
					_model_root.position = Vector3(0.0, -0.02, 0.0)
				_rig_pivot.add_child(_model_root)
				if ItemCatalog.get_tool_category(item_id) == "torch":
					_torch_light = OmniLight3D.new()
					_torch_light.position = Vector3(0.0, 0.62, 0.0)
					_torch_light.light_color = Color(1.0, 0.66, 0.28)
					_torch_light.light_energy = 2.8
					_torch_light.omni_range = 15.0
					_torch_light.shadow_enabled = false
					_model_root.add_child(_torch_light)

		var hand_path := FP_ARM_GRIP_PATH if _is_viewmodel else TP_FIST_WRAP_PATH
		var hand_packed := _load_cached_scene(hand_path)
		if hand_packed != null:
			_arm_root = hand_packed.instantiate() as Node3D
			if _arm_root != null:
				_rig_pivot.add_child(_arm_root)
		visible = _model_root != null
	else:
		# Unbewaffnet / Verbrauchsgut: in 1st-Person entspannte rechte Hand zeigen
		if _is_viewmodel:
			var open_packed := _load_cached_scene(FP_ARM_OPEN_PATH)
			if open_packed != null:
				_arm_root = open_packed.instantiate() as Node3D
				if _arm_root != null:
					_rig_pivot.add_child(_arm_root)
			visible = _arm_root != null
		else:
			visible = false


func has_gripping_hand() -> bool:
	return _arm_root != null and is_instance_valid(_arm_root)


func has_tool_model() -> bool:
	return _model_root != null and is_instance_valid(_model_root)


func get_equipped_item() -> String:
	return _current_item_id if _current_item_id != "__uninitialized__" else ""


func set_move_speed(speed: float) -> void:
	_move_speed = maxf(0.0, speed)


func trigger_swing() -> void:
	_swing_timer = _swing_duration


func _process(delta: float) -> void:
	if not visible:
		return
	var move_factor := clampf(_move_speed / 6.0, 0.0, 1.0)
	_bob_phase += delta * (2.0 + move_factor * 6.5)
	var bob_x := cos(_bob_phase * 0.5) * (0.010 * move_factor) if _is_viewmodel else 0.0
	var bob_y := (sin(_bob_phase) * (0.008 + 0.012 * move_factor)) if _is_viewmodel else 0.0
	if _torch_light != null and is_instance_valid(_torch_light):
		_torch_light.light_energy = 2.6 + sin(_bob_phase * 3.1) * 0.35 + cos(_bob_phase * 5.3) * 0.18

	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - delta)
		var t := 1.0 - (_swing_timer / _swing_duration)
		# 3-Phasen-Schwungkurve: 0..0.20 Ausholen -> 0.20..0.55 diagonaler Hieb -> 0.55..1.0 Rueckfuehrung
		var pos_off := Vector3.ZERO
		var rot_off := Vector3.ZERO
		if t < 0.20:
			var u := smoothstep(0.0, 1.0, t / 0.20)
			pos_off = Vector3(0.05 * u, 0.07 * u, 0.05 * u)
			rot_off = Vector3(0.32 * u, -0.22 * u, 0.26 * u)
		elif t < 0.55:
			var u := smoothstep(0.0, 1.0, (t - 0.20) / 0.35)
			pos_off = Vector3(0.05, 0.07, 0.05).lerp(Vector3(-0.22, -0.10, -0.16), u)
			rot_off = Vector3(0.32, -0.22, 0.26).lerp(Vector3(-1.05, 0.38, 0.42), u)
		else:
			var u := smoothstep(0.0, 1.0, (t - 0.55) / 0.45)
			pos_off = Vector3(-0.22, -0.10, -0.16).lerp(Vector3.ZERO, u)
			rot_off = Vector3(-1.05, 0.38, 0.42).lerp(Vector3.ZERO, u)
		if _is_viewmodel:
			position = _base_pos + Vector3(bob_x, bob_y, 0.0) + pos_off
			basis = _base_basis * Basis.from_euler(rot_off)
		else:
			# In 3rd-Person treibt PlayerAvatar den vollen Armschwung; hier nur leichtes Handgelenk-Kippen
			position = _base_pos
			var wrist_pitch := sin(t * PI) * -0.35
			basis = _base_basis * Basis.from_euler(Vector3(wrist_pitch, 0.0, 0.0))
	else:
		if _is_viewmodel:
			position = _base_pos + Vector3(bob_x, bob_y, 0.0)
			basis = _base_basis
		else:
			position = _base_pos
			basis = _base_basis

