class_name PlayerAvatar
extends Node3D

## Geriggte 3D-Spielfigur (Umbrakar_Spielfigur_Meshy -> player_umbrakar.glb, v0.10.0).
## Laedt die optimierte 19-Knochen-Humanoid-GLB und animiert Idle, Laufen, Sprinten,
## Springen/Fallen und sanftes Gleiten im Flugmodus (F2) direkt ueber Skeleton3D!

const CHAR_GLB_PATH := "res://assets/characters/player_umbrakar.glb"
const TARGET_HEIGHT := 1.80

var _model_root: Node3D = null
var _skeleton: Skeleton3D = null
var _mesh_instances: Array[MeshInstance3D] = []
var _bone_idx: Dictionary = {}
var _rest_rot: Dictionary = {}
var _global_rest_rot: Dictionary = {}
var _rest_pos: Dictionary = {}
var _anim_phase: float = 0.0
var _facing_yaw: float = 0.0
var _first_person_hidden: bool = false
var _loaded: bool = false
var current_motion_state: String = "idle"
var _hand_attach: BoneAttachment3D = null
var _tool_rig: EquippedToolRig = null
var _has_equipped_tool: bool = false
var _right_is_torch: bool = false
var _swing_timer: float = 0.0
var _hand_attach_left: BoneAttachment3D = null
var _tool_rig_left: EquippedToolRig = null
var _has_left_tool: bool = false
var _left_is_torch: bool = false
var _swing_timer_left: float = 0.0
var _swing_duration: float = 0.34
var _cur_bone_euler: Dictionary = {}


func _ready() -> void:
	_load_character()


func _load_character() -> void:
	if _loaded:
		return
	if not ResourceLoader.exists(CHAR_GLB_PATH):
		return
	var packed := load(CHAR_GLB_PATH) as PackedScene
	if packed == null:
		return
	_model_root = packed.instantiate() as Node3D
	if _model_root == null:
		return
	_model_root.name = "CharacterModel"
	add_child(_model_root)
	_collect_nodes(_model_root)

	# Modell-Vorwaertsrichtung auf Godot -Z drehen (GLB aus Blender -Y zeigt nach +Z in Y-up!)
	_model_root.rotation.y = PI

	if _skeleton != null:
		for i in _skeleton.get_bone_count():
			var bname := _skeleton.get_bone_name(i)
			_bone_idx[bname] = i
			_rest_rot[bname] = _skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
			_global_rest_rot[bname] = _skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
			_rest_pos[bname] = _skeleton.get_bone_rest(i).origin
		if _bone_idx.has("Hand.R"):
			_hand_attach = BoneAttachment3D.new()
			_hand_attach.name = "RightHandAttachment"
			_hand_attach.bone_name = "Hand.R"
			_skeleton.add_child(_hand_attach)
			_tool_rig = EquippedToolRig.new()
			_tool_rig.name = "ThirdPersonToolRig"
			_tool_rig.configure(false, false)
			_hand_attach.add_child(_tool_rig)
		if _bone_idx.has("Hand.L"):
			_hand_attach_left = BoneAttachment3D.new()
			_hand_attach_left.name = "LeftHandAttachment"
			_hand_attach_left.bone_name = "Hand.L"
			_skeleton.add_child(_hand_attach_left)
			_tool_rig_left = EquippedToolRig.new()
			_tool_rig_left.name = "ThirdPersonLeftToolRig"
			_tool_rig_left.configure(false, true)
			_hand_attach_left.add_child(_tool_rig_left)
	_apply_relaxed_pose(0.0, 0.0, false, false, false, 0.0, 0.0, false, 1.0)
	set_first_person_hidden(_first_person_hidden)
	_loaded = true


func set_equipped_item(item_id: String) -> void:
	_has_equipped_tool = not ItemCatalog.get_model_path(item_id).is_empty()
	_right_is_torch = (ItemCatalog.get_tool_category(item_id) == "torch")
	if _tool_rig != null:
		_tool_rig.set_equipped_item(item_id)
		_tool_rig.visible = (not _first_person_hidden) and _tool_rig.has_tool_model()


func set_left_equipped_item(item_id: String) -> void:
	_has_left_tool = not ItemCatalog.get_model_path(item_id).is_empty()
	_left_is_torch = (ItemCatalog.get_tool_category(item_id) == "torch")
	if _tool_rig_left != null:
		_tool_rig_left.set_equipped_item(item_id)
		_tool_rig_left.visible = (not _first_person_hidden) and _tool_rig_left.has_tool_model()


func set_equipped_items(right_id: String, left_id: String) -> void:
	set_equipped_item(right_id)
	set_left_equipped_item(left_id)


func trigger_swing(hand: String = "right") -> void:
	if hand == "left":
		_swing_timer_left = _swing_duration
		if _tool_rig_left != null:
			_tool_rig_left.trigger_swing()
	else:
		_swing_timer = _swing_duration
		if _tool_rig != null:
			_tool_rig.trigger_swing()


func _collect_nodes(node: Node) -> void:
	if node is Skeleton3D and _skeleton == null:
		_skeleton = node as Skeleton3D
	if node is MeshInstance3D:
		_mesh_instances.append(node as MeshInstance3D)
	for ch in node.get_children():
		_collect_nodes(ch)


func is_loaded() -> bool:
	return _loaded


func get_bone_count() -> int:
	return _skeleton.get_bone_count() if _skeleton != null else 0


func set_first_person_hidden(hidden: bool) -> void:
	_first_person_hidden = hidden
	for mi in _mesh_instances:
		if mi != null and is_instance_valid(mi):
			mi.visible = not hidden
	if _tool_rig != null:
		_tool_rig.visible = (not hidden) and _tool_rig.has_tool_model()
	if _tool_rig_left != null:
		_tool_rig_left.visible = (not hidden) and _tool_rig_left.has_tool_model()


func update_motion(
	delta: float,
	horizontal_vel: Vector3,
	vertical_vel: float,
	is_grounded: bool,
	is_flying: bool,
	is_sprinting: bool,
	look_pitch: float,
	turn_bank: float,
	is_swimming: bool = false
) -> void:
	if not _loaded:
		return
	var h_speed := Vector2(horizontal_vel.x, horizontal_vel.z).length()
	if is_swimming:
		_anim_phase += delta * (5.8 if h_speed > 0.35 else 3.2)
	elif is_flying:
		_anim_phase += delta * (3.2 + h_speed * 0.06)
	elif h_speed > 0.25:
		_anim_phase += delta * clampf(h_speed * 1.45, 4.0, 14.5)
	else:
		_anim_phase += delta * 1.7

	# Sanfte Modell-Neigung beim Laufen/Sprinten/Fliegen/Schwimmen
	# Wegen _model_root.rotation.y = PI (YXZ): POSITIVES rotation.x kippt nach VORNE (Bauchlage beim Schwimmen)!
	var target_pitch := 0.0
	var target_roll := clampf(turn_bank, -0.28, 0.28)
	var target_y_off := 0.0
	if is_swimming:
		target_pitch = 1.30 if h_speed > 0.35 else 0.18
		target_y_off = 0.80 if h_speed > 0.35 else 0.0
	elif is_flying:
		var spd_t := clampf(h_speed / 24.0, 0.0, 1.0)
		target_pitch = lerpf(-0.08, -0.46, spd_t) + clampf(vertical_vel * 0.015, -0.22, 0.22)
	elif h_speed > 0.3:
		target_pitch = -0.14 if is_sprinting else -0.06
	if _model_root != null:
		var k := 1.0 - exp(-9.0 * delta)
		_model_root.rotation.x = lerpf(_model_root.rotation.x, target_pitch, k)
		_model_root.rotation.z = lerpf(_model_root.rotation.z, target_roll, k)
		_model_root.position.y = lerpf(_model_root.position.y, target_y_off, k)

	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - delta)
	if _swing_timer_left > 0.0:
		_swing_timer_left = maxf(0.0, _swing_timer_left - delta)
	var blend_k := 1.0 - exp(-18.0 * clampf(delta, 0.001, 0.1))
	_apply_relaxed_pose(h_speed, _anim_phase, is_grounded, is_flying, is_sprinting, look_pitch, turn_bank, is_swimming, blend_k)


func _set_bone_rot(bname: String, euler_rad: Vector3, blend_k: float = 1.0) -> void:
	if _skeleton == null or not _bone_idx.has(bname):
		return
	var cur: Vector3 = _cur_bone_euler.get(bname, euler_rad)
	var smoothed := cur.lerp(euler_rad, clampf(blend_k, 0.0, 1.0)) if blend_k < 0.999 else euler_rad
	_cur_bone_euler[bname] = smoothed
	var idx: int = int(_bone_idx[bname])
	var rest_q: Quaternion = _rest_rot[bname]
	var g_rest: Quaternion = _global_rest_rot[bname]
	# Modellraum-Rotation sauber in den lokalen Knochenraum uebertragen!
	var local_delta := g_rest.inverse() * Quaternion.from_euler(smoothed) * g_rest
	_skeleton.set_bone_pose_rotation(idx, rest_q * local_delta)


func _set_bone_pos_offset(bname: String, offset: Vector3) -> void:
	if _skeleton == null or not _bone_idx.has(bname):
		return
	var idx: int = int(_bone_idx[bname])
	var rest_p: Vector3 = _rest_pos[bname]
	_skeleton.set_bone_pose_position(idx, rest_p + offset)


func _apply_relaxed_pose(
	h_speed: float,
	phase: float,
	is_grounded: bool,
	is_flying: bool,
	is_sprinting: bool,
	look_pitch: float,
	turn_bank: float,
	is_swimming: bool = false,
	blend_k: float = 1.0
) -> void:
	if _skeleton == null:
		return

	var breath := sin(phase) * 0.024
	var move_blend := clampf(h_speed / 6.0, 0.0, 1.0)
	var swing := sin(phase) * (0.68 if is_sprinting else 0.46) * move_blend
	var bob := absf(cos(phase)) * (0.048 if is_sprinting else 0.026) * move_blend

	# Im Skelett-Modellraum: Forward = +Z, Up = +Y, Left (+X), Right (-X).
	# UpperArm.L (+X) senkt sich mit NEGATIVER Z-Rotation (-1.30 rad ~ 74.5°)!
	# UpperArm.R (-X) senkt sich mit POSITIVER Z-Rotation (+1.30 rad ~ 74.5°)!
	var arm_drop := 1.30
	if is_swimming:
		if h_speed > 0.35:
			current_motion_state = "swim"
			# Kraul-/Freistil-Schwimmbewegung in horizontaler Bauchlage
			var stroke := sin(phase)
			var pull := cos(phase)
			var kick := sin(phase * 2.2)
			var roll := stroke * 0.16
			_set_bone_pos_offset("Hips", Vector3(0.0, 0.04 * absf(cos(phase)), 0.0))
			_set_bone_rot("Spine", Vector3(-0.06, roll * 0.5, roll), blend_k)
			_set_bone_rot("Chest", Vector3(-0.05, roll, 0.0), blend_k)
			_set_bone_rot("Head", Vector3(clampf(-look_pitch * 0.25 - 0.88, -1.15, -0.45), -roll * 0.5, 0.0), blend_k)
			# L/R entgegengesetzte Kraul-Armzuege: Z = stroke * 1.18 bringt L ueber Kopf (+1.18) waehrend R an der Huefte liegt (+1.18)
			_set_bone_rot("UpperArm.L", Vector3(pull * 0.45, 0.0, stroke * 1.18), blend_k)
			_set_bone_rot("UpperArm.R", Vector3(-pull * 0.45, 0.0, stroke * 1.18), blend_k)
			_set_bone_rot("LowerArm.L", Vector3(0.25 + maxf(0.0, -stroke) * 0.45, 0.0, 0.08), blend_k)
			_set_bone_rot("LowerArm.R", Vector3(0.25 + maxf(0.0, stroke) * 0.45, 0.0, -0.08), blend_k)
			_set_bone_rot("UpperLeg.L", Vector3(kick * 0.36, 0.0, 0.03), blend_k)
			_set_bone_rot("UpperLeg.R", Vector3(-kick * 0.36, 0.0, -0.03), blend_k)
			_set_bone_rot("LowerLeg.L", Vector3(0.15 + maxf(0.0, kick) * 0.35, 0.0, 0.0), blend_k)
			_set_bone_rot("LowerLeg.R", Vector3(0.15 + maxf(0.0, -kick) * 0.35, 0.0, 0.0), blend_k)
			_set_bone_rot("Foot.L", Vector3(0.35, 0.0, 0.0), blend_k)
			_set_bone_rot("Foot.R", Vector3(0.35, 0.0, 0.0), blend_k)
		else:
			current_motion_state = "swim_idle"
			# Wassertreten an der Oberflaeche (sanftes Auf/Ab + Armkreisen + Scherenbeinschlag)
			var tread := sin(phase)
			var tread_c := cos(phase)
			_set_bone_pos_offset("Hips", Vector3(0.0, tread * 0.06, 0.0))
			_set_bone_rot("Spine", Vector3(0.06, 0.0, 0.0), blend_k)
			_set_bone_rot("Chest", Vector3(0.04 + tread * 0.03, 0.0, 0.0), blend_k)
			_set_bone_rot("Head", Vector3(clampf(-look_pitch * 0.25 + 0.12, -0.30, 0.45), 0.0, 0.0), blend_k)
			_set_bone_rot("UpperArm.L", Vector3(-0.28 + tread_c * 0.24, 0.0, -(0.68 + tread * 0.28)), blend_k)
			_set_bone_rot("UpperArm.R", Vector3(-0.28 - tread_c * 0.24, 0.0, (0.68 - tread * 0.28)), blend_k)
			_set_bone_rot("LowerArm.L", Vector3(-0.42, 0.0, 0.12), blend_k)
			_set_bone_rot("LowerArm.R", Vector3(-0.42, 0.0, -0.12), blend_k)
			_set_bone_rot("UpperLeg.L", Vector3(tread * 0.34, 0.0, 0.06), blend_k)
			_set_bone_rot("UpperLeg.R", Vector3(-tread * 0.34, 0.0, -0.06), blend_k)
			_set_bone_rot("LowerLeg.L", Vector3(0.32 + maxf(0.0, tread) * 0.34, 0.0, 0.0), blend_k)
			_set_bone_rot("LowerLeg.R", Vector3(0.32 + maxf(0.0, -tread) * 0.34, 0.0, 0.0), blend_k)
			_set_bone_rot("Foot.L", Vector3(-0.18, 0.0, 0.0), blend_k)
			_set_bone_rot("Foot.R", Vector3(-0.18, 0.0, 0.0), blend_k)
		return

	if is_flying:
		current_motion_state = "fly"
		var hover_sway := sin(phase * 0.85) * 0.05
		_set_bone_pos_offset("Hips", Vector3(0.0, hover_sway * 0.5, 0.0))
		_set_bone_rot("Spine", Vector3(0.06, 0.0, -turn_bank * 0.25), blend_k)
		_set_bone_rot("Chest", Vector3(0.05, 0.0, 0.0), blend_k)
		_set_bone_rot("Head", Vector3(clampf(-look_pitch * 0.30 - 0.10, -0.45, 0.45), 0.0, 0.0), blend_k)
		if _left_is_torch:
			_set_bone_rot("UpperArm.L", Vector3(-0.62, 0.08, -(arm_drop - 0.28 + hover_sway * 0.5)), blend_k)
			_set_bone_rot("LowerArm.L", Vector3(-0.68, 0.0, -0.06), blend_k)
		else:
			_set_bone_rot("UpperArm.L", Vector3(0.28, 0.0, -(arm_drop - 0.28 + hover_sway)), blend_k)
			_set_bone_rot("LowerArm.L", Vector3(-0.22, 0.0, 0.08), blend_k)
		if _right_is_torch:
			_set_bone_rot("UpperArm.R", Vector3(-0.62, -0.08, (arm_drop - 0.28 + hover_sway * 0.5)), blend_k)
			_set_bone_rot("LowerArm.R", Vector3(-0.68, 0.0, 0.06), blend_k)
		else:
			_set_bone_rot("UpperArm.R", Vector3(0.28, 0.0, (arm_drop - 0.28 + hover_sway)), blend_k)
			_set_bone_rot("LowerArm.R", Vector3(-0.22, 0.0, -0.08), blend_k)
		_set_bone_rot("UpperLeg.L", Vector3(0.18 + hover_sway, 0.0, 0.04), blend_k)
		_set_bone_rot("UpperLeg.R", Vector3(0.08 - hover_sway, 0.0, -0.04), blend_k)
		_set_bone_rot("LowerLeg.L", Vector3(0.28, 0.0, 0.0), blend_k)
		_set_bone_rot("LowerLeg.R", Vector3(0.16, 0.0, 0.0), blend_k)
		return

	# Unabhaengige 3-Phasen-Schwung-Offsets fuer rechte & linke Hand
	var sw_chest_y := 0.0
	var sw_spine_y := 0.0
	var sw_r_arm_x := 0.0
	var sw_r_arm_y := 0.0
	var sw_r_arm_z := 0.0
	var sw_r_fore_x := 0.0
	var sw_r_hand_x := 0.0
	var sw_l_arm_x := 0.0
	var sw_l_arm_y := 0.0
	var sw_l_arm_z := 0.0
	var sw_l_fore_x := 0.0
	var sw_l_hand_x := 0.0
	if _swing_timer > 0.0:
		var sr := _eval_swing_curve(_swing_timer)
		sw_spine_y += float(sr["spine_y"])
		sw_chest_y += float(sr["chest_y"])
		sw_r_arm_x += float(sr["arm_x"])
		sw_r_arm_y += float(sr["arm_y"])
		sw_r_arm_z += float(sr["arm_z"])
		sw_r_fore_x += float(sr["fore_x"])
		sw_r_hand_x += float(sr["hand_x"])
		if _swing_timer_left <= 0.0:
			sw_l_arm_x += float(sr["off_x"])
	if _swing_timer_left > 0.0:
		var sl := _eval_swing_curve(_swing_timer_left)
		sw_spine_y -= float(sl["spine_y"])
		sw_chest_y -= float(sl["chest_y"])
		sw_l_arm_x += float(sl["arm_x"])
		sw_l_arm_y -= float(sl["arm_y"])
		sw_l_arm_z -= float(sl["arm_z"])
		sw_l_fore_x += float(sl["fore_x"])
		sw_l_hand_x += float(sl["hand_x"])
		if _swing_timer <= 0.0:
			sw_r_arm_x += float(sl["off_x"])

	if not is_grounded:
		current_motion_state = "air"
		_set_bone_pos_offset("Hips", Vector3(0.0, 0.02, 0.0))
		_set_bone_rot("Spine", Vector3(0.05, sw_spine_y, 0.0), blend_k)
		_set_bone_rot("Chest", Vector3(0.04, sw_chest_y, 0.0), blend_k)
		if _left_is_torch:
			_set_bone_rot("UpperArm.L", Vector3(-0.68 + sw_l_arm_x, 0.10 + sw_l_arm_y, -(arm_drop - 0.24) + sw_l_arm_z), blend_k)
			_set_bone_rot("LowerArm.L", Vector3(-0.72 + sw_l_fore_x, 0.0, -0.06), blend_k)
			_set_bone_rot("Hand.L", Vector3(0.08 + sw_l_hand_x, 0.0, 0.0), blend_k)
		elif _has_left_tool:
			_set_bone_rot("UpperArm.L", Vector3(-0.52 + sw_l_arm_x, 0.08 + sw_l_arm_y, -(arm_drop - 0.24) + sw_l_arm_z), blend_k)
			_set_bone_rot("LowerArm.L", Vector3(-0.82 + sw_l_fore_x, 0.0, -0.06), blend_k)
			_set_bone_rot("Hand.L", Vector3(sw_l_hand_x, 0.0, 0.0), blend_k)
		else:
			_set_bone_rot("UpperArm.L", Vector3(-0.18 + sw_l_arm_x, sw_l_arm_y, -(arm_drop - 0.38) + sw_l_arm_z), blend_k)
			_set_bone_rot("LowerArm.L", Vector3(-0.35 + sw_l_fore_x, 0.0, 0.06), blend_k)
			_set_bone_rot("Hand.L", Vector3(sw_l_hand_x, 0.0, 0.0), blend_k)
		if _right_is_torch:
			_set_bone_rot("UpperArm.R", Vector3(-0.68 + sw_r_arm_x, -0.10 + sw_r_arm_y, (arm_drop - 0.24) + sw_r_arm_z), blend_k)
			_set_bone_rot("LowerArm.R", Vector3(-0.72 + sw_r_fore_x, 0.0, 0.06), blend_k)
			_set_bone_rot("Hand.R", Vector3(0.08 + sw_r_hand_x, 0.0, 0.0), blend_k)
		elif _has_equipped_tool:
			_set_bone_rot("UpperArm.R", Vector3(-0.52 + sw_r_arm_x, sw_r_arm_y, (arm_drop - 0.24) + sw_r_arm_z), blend_k)
			_set_bone_rot("LowerArm.R", Vector3(-0.82 + sw_r_fore_x, 0.0, -0.06), blend_k)
			_set_bone_rot("Hand.R", Vector3(sw_r_hand_x, 0.0, 0.0), blend_k)
		else:
			_set_bone_rot("UpperArm.R", Vector3(-0.18 + sw_r_arm_x, sw_r_arm_y, (arm_drop - 0.38) + sw_r_arm_z), blend_k)
			_set_bone_rot("LowerArm.R", Vector3(-0.35 + sw_r_fore_x, 0.0, -0.06), blend_k)
			_set_bone_rot("Hand.R", Vector3(sw_r_hand_x, 0.0, 0.0), blend_k)
		_set_bone_rot("UpperLeg.L", Vector3(-0.34, 0.0, 0.03), blend_k)
		_set_bone_rot("UpperLeg.R", Vector3(0.22, 0.0, -0.03), blend_k)
		_set_bone_rot("LowerLeg.L", Vector3(0.58, 0.0, 0.0), blend_k)
		_set_bone_rot("LowerLeg.R", Vector3(0.32, 0.0, 0.0), blend_k)
		return

	if h_speed > 0.3:
		current_motion_state = "sprint" if is_sprinting else "walk"
	else:
		current_motion_state = "idle"

	# Idle / Walk / Sprint — unabhaengige Fackel-/Werkzeug-/Waffen-Tragehaltung links & rechts
	_set_bone_pos_offset("Hips", Vector3(0.0, bob + breath * 0.12, 0.0))
	_set_bone_rot("Spine", Vector3(0.03 * move_blend + breath * 0.4, -swing * 0.10 + sw_spine_y, 0.0), blend_k)
	_set_bone_rot("Chest", Vector3(0.02 + breath * 0.5, swing * 0.12 + sw_chest_y, 0.0), blend_k)
	_set_bone_rot("Head", Vector3(clampf(-look_pitch * 0.30, -0.35, 0.35) - breath * 0.2, 0.0, 0.0), blend_k)

	var l_bob := -swing * 0.22
	if _left_is_torch:
		_set_bone_rot("UpperArm.L", Vector3(-0.68 + l_bob + sw_l_arm_x, 0.10 + sw_l_arm_y, -(arm_drop - 0.24 + breath * 0.25) + sw_l_arm_z), blend_k)
		_set_bone_rot("LowerArm.L", Vector3(-0.72 + sw_l_fore_x, 0.0, -0.06), blend_k)
		_set_bone_rot("Hand.L", Vector3(0.08 + sw_l_hand_x, 0.0, 0.0), blend_k)
	elif _has_left_tool:
		_set_bone_rot("UpperArm.L", Vector3(-0.48 + l_bob + sw_l_arm_x, 0.08 + sw_l_arm_y, -(arm_drop - 0.18 + breath * 0.25) + sw_l_arm_z), blend_k)
		_set_bone_rot("LowerArm.L", Vector3(-0.88 - maxf(0.0, -swing) * 0.14 + sw_l_fore_x, 0.0, -0.06), blend_k)
		_set_bone_rot("Hand.L", Vector3(0.08 + sw_l_hand_x, 0.0, 0.0), blend_k)
	else:
		_set_bone_rot("UpperArm.L", Vector3(-swing * 0.65 - 0.06 + sw_l_arm_x, sw_l_arm_y, -(arm_drop + breath * 0.35) + sw_l_arm_z), blend_k)
		_set_bone_rot("LowerArm.L", Vector3(-0.20 - maxf(0.0, -swing) * 0.35 + sw_l_fore_x, 0.0, -0.08), blend_k)
		_set_bone_rot("Hand.L", Vector3(sw_l_hand_x, 0.0, 0.0), blend_k)

	var r_bob := swing * 0.22
	if _right_is_torch:
		_set_bone_rot("UpperArm.R", Vector3(-0.68 + r_bob + sw_r_arm_x, -0.10 + sw_r_arm_y, (arm_drop - 0.24 + breath * 0.25) + sw_r_arm_z), blend_k)
		_set_bone_rot("LowerArm.R", Vector3(-0.72 + sw_r_fore_x, 0.0, 0.06), blend_k)
		_set_bone_rot("Hand.R", Vector3(0.08 + sw_r_hand_x, 0.0, 0.0), blend_k)
	elif _has_equipped_tool:
		_set_bone_rot("UpperArm.R", Vector3(-0.48 + r_bob + sw_r_arm_x, -0.08 + sw_r_arm_y, (arm_drop - 0.18 + breath * 0.25) + sw_r_arm_z), blend_k)
		_set_bone_rot("LowerArm.R", Vector3(-0.88 - maxf(0.0, swing) * 0.14 + sw_r_fore_x, 0.0, 0.06), blend_k)
		_set_bone_rot("Hand.R", Vector3(0.08 + sw_r_hand_x, 0.0, 0.0), blend_k)
	else:
		_set_bone_rot("UpperArm.R", Vector3(swing * 0.65 - 0.06 + sw_r_arm_x, sw_r_arm_y, (arm_drop + breath * 0.35) + sw_r_arm_z), blend_k)
		_set_bone_rot("LowerArm.R", Vector3(-0.20 - maxf(0.0, swing) * 0.35 + sw_r_fore_x, 0.0, 0.08), blend_k)
		_set_bone_rot("Hand.R", Vector3(sw_r_hand_x, 0.0, 0.0), blend_k)

	var leg_l_bend := maxf(0.0, -swing) * 0.80 + 0.03
	var leg_r_bend := maxf(0.0, swing) * 0.80 + 0.03
	_set_bone_rot("UpperLeg.L", Vector3(swing, 0.0, 0.02), blend_k)
	_set_bone_rot("UpperLeg.R", Vector3(-swing, 0.0, -0.02), blend_k)
	_set_bone_rot("LowerLeg.L", Vector3(leg_l_bend, 0.0, 0.0), blend_k)
	_set_bone_rot("LowerLeg.R", Vector3(leg_r_bend, 0.0, 0.0), blend_k)
	_set_bone_rot("Foot.L", Vector3(-leg_l_bend * 0.30, 0.0, 0.0), blend_k)
	_set_bone_rot("Foot.R", Vector3(-leg_r_bend * 0.30, 0.0, 0.0), blend_k)


func _eval_swing_curve(timer: float) -> Dictionary:
	var t := 1.0 - (timer / _swing_duration)
	if t < 0.20:
		var u := smoothstep(0.0, 1.0, t / 0.20)
		return {
			"spine_y": -0.14 * u, "chest_y": -0.24 * u,
			"arm_x": -1.05 * u, "arm_y": -0.26 * u, "arm_z": -0.35 * u,
			"fore_x": -0.55 * u, "hand_x": 0.22 * u, "off_x": 0.18 * u,
		}
	elif t < 0.55:
		var u := smoothstep(0.0, 1.0, (t - 0.20) / 0.35)
		return {
			"spine_y": lerpf(-0.14, 0.20, u), "chest_y": lerpf(-0.24, 0.34, u),
			"arm_x": lerpf(-1.05, 0.18, u), "arm_y": lerpf(-0.26, 0.32, u), "arm_z": lerpf(-0.35, -0.08, u),
			"fore_x": lerpf(-0.55, 0.10, u), "hand_x": lerpf(0.22, -0.42, u), "off_x": lerpf(0.18, -0.22, u),
		}
	else:
		var u := smoothstep(0.0, 1.0, (t - 0.55) / 0.45)
		return {
			"spine_y": lerpf(0.20, 0.0, u), "chest_y": lerpf(0.34, 0.0, u),
			"arm_x": lerpf(0.18, 0.0, u), "arm_y": lerpf(0.32, 0.0, u), "arm_z": lerpf(-0.08, 0.0, u),
			"fore_x": lerpf(0.10, 0.0, u), "hand_x": lerpf(-0.42, 0.0, u), "off_x": lerpf(-0.22, 0.0, u),
		}
