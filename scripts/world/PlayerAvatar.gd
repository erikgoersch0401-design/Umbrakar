class_name PlayerAvatar
extends Node3D

## Geriggte 3D-Spielfigur v3 (dorfbewohner_meshy_rig.glb: echte Meshy-AI-Vorlage mit 52 Mixamo-Knochen, v0.56.0).
## Spielt 17 eingebettete Ganzkoerper-Animationen ueber AnimationPlayer ab:
## Idle, Walk_Run, Run, Brustschwimmen, Hocke, Springen, Klettern, Abbauen, Axtschwung,
## Schwertschwung, Schwert_Kombo, Schaufeln, Schildblock, Bogen_Schiessen, Sitzen, Treffer, Tod.

const CHAR_GLB_PATH := "res://assets/models/npcs/dorfbewohner_meshy_rig.glb"
const FALLBACK_CHAR_GLB_PATH := "res://assets/characters/char_umbrakar_rig_v2.glb"
const TARGET_HEIGHT := 1.80

var _model_root: Node3D = null
var _skeleton: Skeleton3D = null
var _anim_player: AnimationPlayer = null
var _has_baked_anims: bool = false
var _current_anim: String = ""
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
var _is_sitting: bool = false
var _is_blocking: bool = false
var _is_bow_drawing: bool = false
var _combo_toggle: bool = false
var _hand_attach: BoneAttachment3D = null
var _tool_rig: EquippedToolRig = null
var _has_equipped_tool: bool = false
var _right_is_torch: bool = false
var _swing_timer: float = 0.0
var _swing_action: String = "chop"
var _hand_attach_left: BoneAttachment3D = null
var _tool_rig_left: EquippedToolRig = null
var _has_left_tool: bool = false
var _left_is_torch: bool = false
var _left_is_shield: bool = false
var _hand_grip_mod: HandGripModifier = null
var _swing_timer_left: float = 0.0
var _swing_duration: float = 0.42
var _cur_bone_euler: Dictionary = {}
var _head_attach: BoneAttachment3D = null
var _torso_attach: BoneAttachment3D = null
var _hips_attach: BoneAttachment3D = null
var _equipped_armor_id: String = ""
var _armor_nodes: Array[Node3D] = []
var _armor_scene_cache: Dictionary = {}


func _ready() -> void:
	_load_character()


func _load_character() -> void:
	if _loaded:
		return
	var load_path := CHAR_GLB_PATH if ResourceLoader.exists(CHAR_GLB_PATH) else FALLBACK_CHAR_GLB_PATH
	if not ResourceLoader.exists(load_path):
		return
	var packed := load(load_path) as PackedScene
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
	if load_path == CHAR_GLB_PATH:
		# Meshy Dorfbewohner_Vorlage ist 1.90 m gross -> sauber auf 1.80 m Spielergroesse skalieren
		_model_root.scale = Vector3.ONE * (TARGET_HEIGHT / 1.90)

	if _anim_player != null:
		var anim_list := _anim_player.get_animation_list()
		_has_baked_anims = anim_list.size() >= 6
		for aname in anim_list:
			var an := _anim_player.get_animation(aname)
			if an != null and aname not in ["Springen", "Treffer", "Tod"]:
				an.loop_mode = Animation.LOOP_LINEAR

	if _skeleton != null:
		for i in _skeleton.get_bone_count():
			var bname := _skeleton.get_bone_name(i)
			_bone_idx[bname] = i
			_rest_rot[bname] = _skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
			_global_rest_rot[bname] = _skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
			_rest_pos[bname] = _skeleton.get_bone_rest(i).origin
		_hand_grip_mod = HandGripModifier.new()
		_hand_grip_mod.name = "HandGripModifier"
		_skeleton.add_child(_hand_grip_mod)
		var use_skel_fist := _hand_grip_mod.has_mixamo_fingers(_skeleton)
		var r_hand_bone := ""
		for cand in ["mixamorig_RightHand", "mixamorig:RightHand", "RightHand", "Hand_R", "Hand.R"]:
			if _bone_idx.has(cand):
				r_hand_bone = cand
				break
		if not r_hand_bone.is_empty():
			_hand_attach = BoneAttachment3D.new()
			_hand_attach.name = "RightHandAttachment"
			_hand_attach.bone_name = r_hand_bone
			_skeleton.add_child(_hand_attach)
			_tool_rig = EquippedToolRig.new()
			_tool_rig.name = "ThirdPersonToolRig"
			_tool_rig.set_use_skeletal_fist(use_skel_fist)
			_tool_rig.configure(false, false)
			_hand_attach.add_child(_tool_rig)
		var l_hand_bone := ""
		for cand in ["mixamorig_LeftHand", "mixamorig:LeftHand", "LeftHand", "Hand_L", "Hand.L"]:
			if _bone_idx.has(cand):
				l_hand_bone = cand
				break
		if not l_hand_bone.is_empty():
			_hand_attach_left = BoneAttachment3D.new()
			_hand_attach_left.name = "LeftHandAttachment"
			_hand_attach_left.bone_name = l_hand_bone
			_skeleton.add_child(_hand_attach_left)
			_tool_rig_left = EquippedToolRig.new()
			_tool_rig_left.name = "ThirdPersonLeftToolRig"
			_tool_rig_left.set_use_skeletal_fist(use_skel_fist)
			_tool_rig_left.configure(false, true)
			_hand_attach_left.add_child(_tool_rig_left)
		for cand in ["mixamorig_Head", "mixamorig:Head", "Head"]:
			if _bone_idx.has(cand):
				_head_attach = BoneAttachment3D.new()
				_head_attach.name = "HeadArmorAttachment"
				_head_attach.bone_name = cand
				_skeleton.add_child(_head_attach)
				break
		for cand in ["mixamorig_Spine1", "mixamorig:Spine1", "mixamorig_Spine2", "mixamorig:Spine2", "Spine1", "Spine2"]:
			if _bone_idx.has(cand):
				_torso_attach = BoneAttachment3D.new()
				_torso_attach.name = "TorsoArmorAttachment"
				_torso_attach.bone_name = cand
				_skeleton.add_child(_torso_attach)
				break
		for cand in ["mixamorig_Hips", "mixamorig:Hips", "Hips"]:
			if _bone_idx.has(cand):
				_hips_attach = BoneAttachment3D.new()
				_hips_attach.name = "HipsArmorAttachment"
				_hips_attach.bone_name = cand
				_skeleton.add_child(_hips_attach)
				break
	if _has_baked_anims:
		_play_baked_anim("Idle", 1.0, 0.0)
	else:
		_apply_relaxed_pose(0.0, 0.0, false, false, false, 0.0, 0.0, false, 1.0)
	set_first_person_hidden(_first_person_hidden)
	_loaded = true
	if not _equipped_armor_id.is_empty():
		var pending_a := _equipped_armor_id
		_equipped_armor_id = ""
		set_equipped_armor(pending_a)


func _sync_hand_grip_modifier(instant: bool = false) -> void:
	if _hand_grip_mod == null or not is_instance_valid(_hand_grip_mod):
		return
	var r_hold := _has_equipped_tool and (_tool_rig != null and _tool_rig.has_tool_model())
	var l_hold := _has_left_tool and (_tool_rig_left != null and _tool_rig_left.has_tool_model())
	var s_guard := l_hold and _left_is_shield and (not _is_sitting)
	_hand_grip_mod.is_blocking = _is_blocking
	if instant:
		_hand_grip_mod.set_instant_weights(r_hold, l_hold, s_guard)
	else:
		_hand_grip_mod.grip_right = r_hold
		_hand_grip_mod.grip_left = l_hold
		_hand_grip_mod.left_shield_guard = s_guard


func set_sitting(sitting: bool) -> void:
	_is_sitting = sitting
	if sitting and _has_baked_anims and _anim_player != null and _anim_player.has_animation("Sitzen"):
		current_motion_state = "sit"
		_play_baked_anim("Sitzen", 1.0, 0.14)
	_sync_hand_grip_modifier()


func set_blocking(blocking: bool) -> void:
	_is_blocking = blocking
	_sync_hand_grip_modifier()


func set_bow_drawing(drawing: bool) -> void:
	_is_bow_drawing = drawing


func get_available_animations() -> PackedStringArray:
	return _anim_player.get_animation_list() if _anim_player != null else PackedStringArray()


func get_current_animation_name() -> String:
	return _current_anim


func _play_baked_anim(anim_name: String, speed_scale: float = 1.0, blend: float = 0.16) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	if _current_anim != anim_name or not _anim_player.is_playing():
		_anim_player.play(anim_name, blend, speed_scale)
		_current_anim = anim_name
	else:
		_anim_player.speed_scale = speed_scale


func set_equipped_item(item_id: String) -> void:
	_has_equipped_tool = not ItemCatalog.get_model_path(item_id).is_empty()
	_right_is_torch = (ItemCatalog.get_tool_category(item_id) == "torch")
	if _tool_rig != null:
		_tool_rig.set_equipped_item(item_id)
		_tool_rig.visible = (not _first_person_hidden) and _tool_rig.has_tool_model()
	_sync_hand_grip_modifier(true)


func set_left_equipped_item(item_id: String) -> void:
	_has_left_tool = not ItemCatalog.get_model_path(item_id).is_empty()
	var lcat := ItemCatalog.get_tool_category(item_id)
	_left_is_torch = (lcat == "torch")
	_left_is_shield = (lcat == "shield")
	if _tool_rig_left != null:
		_tool_rig_left.set_equipped_item(item_id)
		_tool_rig_left.visible = (not _first_person_hidden) and _tool_rig_left.has_tool_model()
	_sync_hand_grip_modifier(true)


func set_equipped_items(right_id: String, left_id: String) -> void:
	set_equipped_item(right_id)
	set_left_equipped_item(left_id)


func get_equipped_armor_id() -> String:
	return _equipped_armor_id


func has_visible_armor() -> bool:
	return not _armor_nodes.is_empty()


func _clear_armor_nodes() -> void:
	for an in _armor_nodes:
		if an != null and is_instance_valid(an):
			an.queue_free()
	_armor_nodes.clear()


func _load_armor_scene(res_path: String) -> PackedScene:
	if res_path.is_empty() or not ResourceLoader.exists(res_path):
		return null
	if not _armor_scene_cache.has(res_path):
		_armor_scene_cache[res_path] = ResourceLoader.load(res_path)
	return _armor_scene_cache[res_path] as PackedScene


func set_equipped_armor(armor_item_id: String) -> void:
	var norm_id := armor_item_id if ItemCatalog.is_armor(armor_item_id) else ""
	if _equipped_armor_id == norm_id and (norm_id.is_empty() or not _armor_nodes.is_empty()):
		return
	_equipped_armor_id = norm_id
	_clear_armor_nodes()
	if not _loaded or norm_id.is_empty() or _model_root == null:
		return

	var mount_plan := [
		{
			"part": "helm",
			"parent": _head_attach if _head_attach != null else _model_root,
			"pos": Vector3(0.0, 0.135, 0.008) if _head_attach != null else Vector3(0.0, 1.76, 0.0),
			"scale": Vector3(1.12, 1.10, 1.14),
		},
		{
			"part": "brustpanzer",
			"parent": _torso_attach if _torso_attach != null else _model_root,
			"pos": Vector3(0.0, -0.025, 0.028) if _torso_attach != null else Vector3(0.0, 1.24, 0.0),
			"scale": Vector3(1.24, 1.16, 1.40),
		},
		{
			"part": "beinschutz",
			"parent": _hips_attach if _hips_attach != null else _model_root,
			"pos": Vector3(0.0, -0.04, 0.018) if _hips_attach != null else Vector3(0.0, 0.943, 0.0),
			"scale": Vector3(1.38, 1.08, 1.34),
		},
		{
			"part": "stiefel",
			"parent": _model_root,
			"pos": Vector3(0.0, 0.0, 0.012),
			"scale": Vector3(1.30, 1.05, 1.24),
		},
	]
	for entry in mount_plan:
		var ppath := ItemCatalog.get_armor_part_path(norm_id, str(entry["part"]))
		var ps := _load_armor_scene(ppath)
		if ps == null:
			continue
		var inst := ps.instantiate() as Node3D
		if inst == null:
			continue
		inst.name = "PlayerArmor_%s" % str(entry["part"])
		inst.position = entry["pos"] as Vector3
		inst.scale = entry["scale"] as Vector3
		inst.visible = not _first_person_hidden
		var parent_n: Node3D = entry["parent"] as Node3D
		parent_n.add_child(inst)
		_armor_nodes.append(inst)


func trigger_swing(hand: String = "right", action_kind: String = "chop") -> void:
	_swing_action = action_kind
	if action_kind in ["sword", "attack", "dagger", "spear"]:
		_combo_toggle = not _combo_toggle
	var dur := 0.85 if action_kind == "shovel" else (0.72 if action_kind in ["sword", "axe", "warhammer", "spear", "bow"] else (0.44 if action_kind == "dagger" else 0.56))
	_swing_duration = dur
	if hand == "left":
		_swing_timer_left = dur
		if _tool_rig_left != null:
			_tool_rig_left.trigger_swing()
	else:
		_swing_timer = dur
		if _tool_rig != null:
			_tool_rig.trigger_swing()


func _collect_nodes(node: Node) -> void:
	if node is Skeleton3D and _skeleton == null:
		_skeleton = node as Skeleton3D
	if node is AnimationPlayer and _anim_player == null:
		_anim_player = node as AnimationPlayer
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
	for an in _armor_nodes:
		if an != null and is_instance_valid(an):
			an.visible = not hidden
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
	is_swimming: bool = false,
	is_crouching: bool = false,
	is_climbing: bool = false,
	move_input: Vector2 = Vector2.ZERO
) -> void:
	if not _loaded:
		return
	var h_speed := Vector2(horizontal_vel.x, horizontal_vel.z).length()
	if is_swimming:
		_anim_phase += delta * (5.8 if h_speed > 0.35 else 2.0)
	elif is_flying:
		_anim_phase += delta * (3.2 + h_speed * 0.06)
	elif h_speed > 0.25:
		_anim_phase += delta * clampf(h_speed * 1.45, 4.0, 14.5)
	else:
		_anim_phase += delta * 1.7

	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - delta)
	if _swing_timer_left > 0.0:
		_swing_timer_left = maxf(0.0, _swing_timer_left - delta)

	# Sanfte Modell-Neigung (bei v2/v3-Rig steckt die horizontale Schwimmlage bereits im Brustschwimmen-Clip!)
	var target_pitch := 0.0
	var target_roll := clampf(turn_bank, -0.24, 0.24)
	var target_y_off := 0.0
	var target_model_yaw := PI
	if _is_sitting:
		target_pitch = 0.0
		target_roll = 0.0
		target_y_off = 0.0
	elif is_swimming:
		if not _has_baked_anims:
			target_pitch = 1.30 if h_speed > 0.35 else 0.18
			target_y_off = 0.80 if h_speed > 0.35 else 0.0
		else:
			if h_speed > 0.35:
				target_y_off = 0.28
				if move_input.length_squared() > 0.01:
					target_model_yaw = PI + atan2(-move_input.x, -move_input.y)
			else:
				target_y_off = 0.05
	elif is_flying:
		var spd_t := clampf(h_speed / 24.0, 0.0, 1.0)
		target_pitch = lerpf(-0.08, -0.42, spd_t) + clampf(vertical_vel * 0.015, -0.20, 0.20)
	elif h_speed > 0.3 and not is_crouching and not is_climbing:
		target_pitch = -0.10 if is_sprinting else -0.04
	if _model_root != null:
		var k := 1.0 - exp(-9.0 * delta)
		_model_root.rotation.x = lerpf(_model_root.rotation.x, target_pitch, k)
		_model_root.rotation.y = lerp_angle(_model_root.rotation.y, target_model_yaw, k)
		_model_root.rotation.z = lerpf(_model_root.rotation.z, target_roll, k)
		_model_root.position.y = lerpf(_model_root.position.y, target_y_off, k)

	if _has_baked_anims:
		var swinging := (_swing_timer > 0.0 or _swing_timer_left > 0.0)
		if _is_sitting and _anim_player != null and _anim_player.has_animation("Sitzen"):
			current_motion_state = "sit"
			_play_baked_anim("Sitzen", 1.0, 0.14)
		elif is_swimming:
			if h_speed > 0.35:
				current_motion_state = "swim"
				_play_baked_anim("Brustschwimmen", 1.15)
			else:
				current_motion_state = "swim_idle"
				_play_baked_anim("Idle", 0.55)
		elif is_climbing:
			current_motion_state = "climb"
			_play_baked_anim("Klettern", 1.15 if absf(vertical_vel) > 0.2 else 0.25)
		elif swinging:
			if _swing_action == "shovel":
				current_motion_state = "shovel"
				_play_baked_anim("Schaufeln", 1.55, 0.10)
			elif _swing_action in ["sword", "attack"] and _anim_player != null and _anim_player.has_animation("Schwertschwung"):
				current_motion_state = "attack"
				var sw_clip := "Schwert_Kombo" if (_combo_toggle and _anim_player.has_animation("Schwert_Kombo")) else "Schwertschwung"
				_play_baked_anim(sw_clip, 1.35, 0.08)
			elif _swing_action == "axe" and _anim_player != null and _anim_player.has_animation("Axtschwung"):
				current_motion_state = "harvest"
				_play_baked_anim("Axtschwung", 1.35, 0.08)
			elif _swing_action == "bow" and _anim_player != null and _anim_player.has_animation("Bogen_Schiessen"):
				current_motion_state = "bow"
				_play_baked_anim("Bogen_Schiessen", 1.25, 0.10)
			else:
				current_motion_state = "harvest"
				_play_baked_anim("Abbauen", 1.45, 0.10)
		elif _is_blocking and _anim_player != null and _anim_player.has_animation("Schildblock"):
			current_motion_state = "block"
			_play_baked_anim("Schildblock", 1.0, 0.10)
		elif _is_bow_drawing and _anim_player != null and _anim_player.has_animation("Bogen_Schiessen"):
			current_motion_state = "bow"
			_play_baked_anim("Bogen_Schiessen", 1.0, 0.12)
		elif is_flying:
			current_motion_state = "fly"
			_play_baked_anim("Idle", 0.75)
		elif not is_grounded:
			current_motion_state = "air"
			_play_baked_anim("Springen", 1.0, 0.12)
		elif is_crouching:
			current_motion_state = "crouch"
			_play_baked_anim("Hocke", 1.15 if h_speed > 0.25 else 0.35)
		elif h_speed > 0.3:
			current_motion_state = "sprint" if is_sprinting else "walk"
			if is_sprinting and _anim_player != null and _anim_player.has_animation("Run"):
				_play_baked_anim("Run", clampf(h_speed / 7.2, 0.85, 1.45), 0.14)
			else:
				_play_baked_anim("Walk_Run", clampf(h_speed / 5.0, 0.75, 1.50), 0.14)
		else:
			current_motion_state = "idle"
			_play_baked_anim("Idle", 1.0, 0.16)
		return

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
			_set_bone_rot("UpperArm.L", Vector3(-0.34 + sw_l_arm_x, 0.06 + sw_l_arm_y, -(arm_drop - 0.06) + sw_l_arm_z), blend_k)
			_set_bone_rot("LowerArm.L", Vector3(-0.52 + sw_l_fore_x, 0.0, -0.04), blend_k)
			_set_bone_rot("Hand.L", Vector3(0.06 + sw_l_hand_x, 0.0, 0.0), blend_k)
		elif _has_left_tool:
			_set_bone_rot("UpperArm.L", Vector3(-0.22 + sw_l_arm_x, 0.04 + sw_l_arm_y, -(arm_drop - 0.05) + sw_l_arm_z), blend_k)
			_set_bone_rot("LowerArm.L", Vector3(-0.46 + sw_l_fore_x, 0.0, -0.04), blend_k)
			_set_bone_rot("Hand.L", Vector3(sw_l_hand_x, 0.0, 0.0), blend_k)
		else:
			_set_bone_rot("UpperArm.L", Vector3(-0.14 + sw_l_arm_x, sw_l_arm_y, -(arm_drop - 0.14) + sw_l_arm_z), blend_k)
			_set_bone_rot("LowerArm.L", Vector3(-0.28 + sw_l_fore_x, 0.0, 0.04), blend_k)
			_set_bone_rot("Hand.L", Vector3(sw_l_hand_x, 0.0, 0.0), blend_k)
		if _right_is_torch:
			_set_bone_rot("UpperArm.R", Vector3(-0.34 + sw_r_arm_x, -0.06 + sw_r_arm_y, (arm_drop - 0.06) + sw_r_arm_z), blend_k)
			_set_bone_rot("LowerArm.R", Vector3(-0.52 + sw_r_fore_x, 0.0, 0.04), blend_k)
			_set_bone_rot("Hand.R", Vector3(0.06 + sw_r_hand_x, 0.0, 0.0), blend_k)
		elif _has_equipped_tool:
			_set_bone_rot("UpperArm.R", Vector3(-0.22 + sw_r_arm_x, -0.04 + sw_r_arm_y, (arm_drop - 0.05) + sw_r_arm_z), blend_k)
			_set_bone_rot("LowerArm.R", Vector3(-0.46 + sw_r_fore_x, 0.0, 0.04), blend_k)
			_set_bone_rot("Hand.R", Vector3(sw_r_hand_x, 0.0, 0.0), blend_k)
		else:
			_set_bone_rot("UpperArm.R", Vector3(-0.14 + sw_r_arm_x, sw_r_arm_y, (arm_drop - 0.14) + sw_r_arm_z), blend_k)
			_set_bone_rot("LowerArm.R", Vector3(-0.28 + sw_r_fore_x, 0.0, -0.04), blend_k)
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

	# Idle / Walk / Sprint — natuerliche, angelegte Fackel-/Werkzeug-/Waffen-Tragehaltung links & rechts
	_set_bone_pos_offset("Hips", Vector3(0.0, bob + breath * 0.12, 0.0))
	_set_bone_rot("Spine", Vector3(0.03 * move_blend + breath * 0.4, -swing * 0.10 + sw_spine_y, 0.0), blend_k)
	_set_bone_rot("Chest", Vector3(0.02 + breath * 0.5, swing * 0.12 + sw_chest_y, 0.0), blend_k)
	_set_bone_rot("Head", Vector3(clampf(-look_pitch * 0.30, -0.35, 0.35) - breath * 0.2, 0.0, 0.0), blend_k)

	var l_bob := -swing * 0.16
	if _left_is_torch:
		_set_bone_rot("UpperArm.L", Vector3(-0.34 + l_bob + sw_l_arm_x, 0.06 + sw_l_arm_y, -(arm_drop - 0.06 + breath * 0.22) + sw_l_arm_z), blend_k)
		_set_bone_rot("LowerArm.L", Vector3(-0.52 + sw_l_fore_x, 0.0, -0.04), blend_k)
		_set_bone_rot("Hand.L", Vector3(0.06 + sw_l_hand_x, 0.0, 0.0), blend_k)
	elif _has_left_tool:
		_set_bone_rot("UpperArm.L", Vector3(-0.22 + l_bob + sw_l_arm_x, 0.04 + sw_l_arm_y, -(arm_drop - 0.05 + breath * 0.22) + sw_l_arm_z), blend_k)
		_set_bone_rot("LowerArm.L", Vector3(-0.46 - maxf(0.0, -swing) * 0.10 + sw_l_fore_x, 0.0, -0.04), blend_k)
		_set_bone_rot("Hand.L", Vector3(0.04 + sw_l_hand_x, 0.0, 0.0), blend_k)
	else:
		_set_bone_rot("UpperArm.L", Vector3(-swing * 0.65 - 0.06 + sw_l_arm_x, sw_l_arm_y, -(arm_drop + breath * 0.35) + sw_l_arm_z), blend_k)
		_set_bone_rot("LowerArm.L", Vector3(-0.20 - maxf(0.0, -swing) * 0.35 + sw_l_fore_x, 0.0, -0.06), blend_k)
		_set_bone_rot("Hand.L", Vector3(sw_l_hand_x, 0.0, 0.0), blend_k)

	var r_bob := swing * 0.16
	if _right_is_torch:
		_set_bone_rot("UpperArm.R", Vector3(-0.34 + r_bob + sw_r_arm_x, -0.06 + sw_r_arm_y, (arm_drop - 0.06 + breath * 0.22) + sw_r_arm_z), blend_k)
		_set_bone_rot("LowerArm.R", Vector3(-0.52 + sw_r_fore_x, 0.0, 0.04), blend_k)
		_set_bone_rot("Hand.R", Vector3(0.06 + sw_r_hand_x, 0.0, 0.0), blend_k)
	elif _has_equipped_tool:
		_set_bone_rot("UpperArm.R", Vector3(-0.22 + r_bob + sw_r_arm_x, -0.04 + sw_r_arm_y, (arm_drop - 0.05 + breath * 0.22) + sw_r_arm_z), blend_k)
		_set_bone_rot("LowerArm.R", Vector3(-0.46 - maxf(0.0, swing) * 0.10 + sw_r_fore_x, 0.0, 0.04), blend_k)
		_set_bone_rot("Hand.R", Vector3(0.04 + sw_r_hand_x, 0.0, 0.0), blend_k)
	else:
		_set_bone_rot("UpperArm.R", Vector3(swing * 0.65 - 0.06 + sw_r_arm_x, sw_r_arm_y, (arm_drop + breath * 0.35) + sw_r_arm_z), blend_k)
		_set_bone_rot("LowerArm.R", Vector3(-0.20 - maxf(0.0, swing) * 0.35 + sw_r_fore_x, 0.0, 0.06), blend_k)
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
