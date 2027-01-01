class_name PlayerAvatar
extends Node3D

## Geriggte 3D-Spielfigur v3 (dorfbewohner_meshy_rig.glb: echte Meshy-AI-Vorlage mit 52 Mixamo-Knochen, v0.56.0).
## Spielt 17 eingebettete Ganzkoerper-Animationen ueber AnimationPlayer ab:
## Idle, Walk_Run, Run, Brustschwimmen, Hocke, Springen, Klettern, Abbauen, Axtschwung,
## Schwertschwung, Schwert_Kombo, Schaufeln, Schildblock, Bogen_Schiessen, Sitzen, Treffer, Tod.

const CHAR_GLB_PATH := "res://assets/models/npcs/dorfbewohner_meshy_rig.glb"
const FALLBACK_CHAR_GLB_PATH := "res://assets/characters/char_umbrakar_rig_v2.glb"
const SkelAnimRef := preload("res://scripts/world/UmbrakarSkeletonAnimator.gd")
const TARGET_HEIGHT := 1.80

var _model_root: Node3D = null
var _skeleton: Skeleton3D = null
var _skel_anim: SkeletonModifier3D = null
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
var _prev_motion_state: String = "idle"
var _airborne_time: float = 0.0
var _last_blend_time: float = 0.16
var _smooth_anim_speed: float = 1.0
var _is_sitting: bool = false
var _is_blocking: bool = false
var _is_bow_drawing: bool = false
var _combo_toggle: bool = false
var _hand_attach: BoneAttachment3D = null
var _tool_rig: EquippedToolRig = null
var _right_item_id: String = ""
var _has_equipped_tool: bool = false
var _right_is_torch: bool = false
var _right_is_shield: bool = false
var _swing_timer: float = 0.0
var _swing_action: String = "chop"
var _swing_force_restart: bool = false
var _hand_attach_left: BoneAttachment3D = null
var _tool_rig_left: EquippedToolRig = null
var _left_item_id: String = ""
var _has_left_tool: bool = false
var _left_is_torch: bool = false
var _left_is_shield: bool = false
var _hand_grip_mod: HandGripModifier = null
var _swing_timer_left: float = 0.0
var _swing_duration: float = 0.42
var _cur_bone_euler: Dictionary = {}
var _head_attach: BoneAttachment3D = null
var _torso_attach: BoneAttachment3D = null
var _spine2_attach: BoneAttachment3D = null
var _hips_attach: BoneAttachment3D = null
var _equipped_armor_id: String = ""
var _armor_nodes: Array[Node3D] = []
var _armor_scene_cache: Dictionary = {}
var _equipped_clothing: Dictionary = {"head": "", "torso": "", "cloak": "", "accessory": ""}
var _clothing_nodes: Dictionary = {}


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
		# Meshy-AI-Keyframes komplett ignorieren: nur UmbrakarSkeletonAnimator steuert das Skelett!
		_anim_player.stop()
		_anim_player.active = false

	if _skeleton != null:
		for i in _skeleton.get_bone_count():
			var bname := _skeleton.get_bone_name(i)
			_bone_idx[bname] = i
			_rest_rot[bname] = _skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
			_global_rest_rot[bname] = _skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
			_rest_pos[bname] = _skeleton.get_bone_rest(i).origin
		_skel_anim = SkelAnimRef.new()
		_skel_anim.name = "UmbrakarSkeletonAnimator"
		_skel_anim.set("sit_hip_drop", -0.34)
		_skeleton.add_child(_skel_anim)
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
		for cand in ["mixamorig_Spine2", "mixamorig:Spine2", "Spine2"]:
			if _bone_idx.has(cand):
				_spine2_attach = BoneAttachment3D.new()
				_spine2_attach.name = "Spine2ClothingAttachment"
				_spine2_attach.bone_name = cand
				_skeleton.add_child(_spine2_attach)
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
	var has_pending_cloth := false
	for k in _equipped_clothing.keys():
		if not str(_equipped_clothing[k]).is_empty():
			has_pending_cloth = true
			break
	if has_pending_cloth:
		var pending_c := _equipped_clothing.duplicate()
		_equipped_clothing = {"head": "", "torso": "", "cloak": "", "accessory": ""}
		set_equipped_clothing(pending_c)


func _sync_hand_grip_modifier(instant: bool = false, suppress_arms: bool = false) -> void:
	if _hand_grip_mod == null or not is_instance_valid(_hand_grip_mod):
		return
	var r_hold := _tool_rig != null and _tool_rig.has_held_visual()
	var l_hold := _tool_rig_left != null and _tool_rig_left.has_held_visual()
	var r_prof := EquippedToolRig.get_grip_profile(_right_item_id, false, false)
	var l_prof := EquippedToolRig.get_grip_profile(_left_item_id, false, true)
	var r_grip_p := str(r_prof.get("grip_profile", "tight"))
	var l_grip_p := str(l_prof.get("grip_profile", "tight"))
	var r_carry := str(r_prof.get("carry_mode", "none")) if (r_hold and not _is_sitting) else "none"
	var l_carry := str(l_prof.get("carry_mode", "none")) if (l_hold and not _is_sitting) else "none"
	_hand_grip_mod.is_blocking = _is_blocking
	_hand_grip_mod.suppress_arm_poses = suppress_arms or _is_sitting or _is_blocking or _is_bow_drawing
	_hand_grip_mod.set_hand_state(r_hold, l_hold, r_grip_p, l_grip_p, r_carry, l_carry, instant)
	if instant and _skeleton != null and is_instance_valid(_skeleton):
		_hand_grip_mod._process_modification()
		_skeleton.force_update_all_bone_transforms()


func set_sitting(sitting: bool) -> void:
	_is_sitting = sitting
	if sitting and _has_baked_anims and _anim_player != null and _anim_player.has_animation("Sitzen"):
		_prev_motion_state = current_motion_state
		current_motion_state = "sit"
		_play_baked_anim("Sitzen", 1.0, 0.18)
	_sync_hand_grip_modifier()


func set_blocking(blocking: bool) -> void:
	if _is_blocking == blocking:
		return
	_is_blocking = blocking
	_sync_hand_grip_modifier()


func is_blocking_pose() -> bool:
	return _is_blocking


func set_bow_drawing(drawing: bool) -> void:
	if _is_bow_drawing == drawing:
		return
	_is_bow_drawing = drawing
	_sync_hand_grip_modifier()


func get_available_animations() -> PackedStringArray:
	return _anim_player.get_animation_list() if _anim_player != null else PackedStringArray()


func get_current_animation_name() -> String:
	return _current_anim


func get_last_blend_time() -> float:
	return _last_blend_time


static func get_transition_blend_time(from_state: String, to_state: String) -> float:
	if from_state == to_state:
		return 0.14
	if to_state in ["attack", "harvest", "shovel", "bow"]:
		return 0.08
	if to_state == "block":
		return 0.10
	if from_state in ["attack", "harvest", "shovel", "block", "bow"]:
		return 0.18
	if to_state == "air":
		return 0.11
	if from_state == "air":
		return 0.14
	if to_state in ["swim", "swim_idle", "climb", "sit"] or from_state in ["swim", "swim_idle", "climb", "sit"]:
		return 0.20
	if (from_state == "idle" and to_state == "walk") or (from_state == "walk" and to_state == "idle"):
		return 0.18
	if (from_state == "walk" and to_state == "sprint") or (from_state == "sprint" and to_state == "walk"):
		return 0.16
	return 0.16


func _play_baked_anim(anim_name: String, speed_scale: float = 1.0, blend: float = 0.16, force_restart: bool = false, delta: float = 0.016) -> void:
	if _skel_anim != null and is_instance_valid(_skel_anim):
		if _current_anim != anim_name or force_restart:
			_last_blend_time = blend
			_smooth_anim_speed = speed_scale
			_skel_anim.set("anim_state", anim_name)
			_skel_anim.set("speed_scale", speed_scale)
			if force_restart and _skel_anim.has_method("set_pose_immediate"):
				_skel_anim.call("set_pose_immediate", anim_name)
			_current_anim = anim_name
		else:
			var k := 1.0 - exp(-12.0 * clampf(delta, 0.001, 0.1))
			_smooth_anim_speed = lerpf(_smooth_anim_speed, speed_scale, k)
			_skel_anim.set("speed_scale", _smooth_anim_speed)
		return
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	if _current_anim != anim_name or force_restart:
		_last_blend_time = blend
		_smooth_anim_speed = speed_scale
		_current_anim = anim_name


func set_equipped_item(item_id: String) -> void:
	var changed := (_right_item_id != item_id)
	_right_item_id = item_id
	var rcat := EquippedToolRig.resolve_item_category(item_id)
	_has_equipped_tool = (not ItemCatalog.get_model_path(item_id).is_empty()) or (rcat == "consumable")
	_right_is_torch = (rcat == "torch")
	_right_is_shield = (rcat == "shield")
	if changed and _swing_timer > 0.0:
		# Beim Slot-Wechsel / [F]-Handtausch alten Werkzeug-Schwung sauber beenden (keine verkrampfte Mischpose!)
		_swing_timer = 0.0
	if _tool_rig != null:
		_tool_rig.set_equipped_item(item_id)
		_tool_rig.visible = (not _first_person_hidden) and _tool_rig.has_held_visual()
	_sync_hand_grip_modifier(true)


func set_left_equipped_item(item_id: String) -> void:
	var changed := (_left_item_id != item_id)
	_left_item_id = item_id
	var lcat := EquippedToolRig.resolve_item_category(item_id)
	_has_left_tool = (not ItemCatalog.get_model_path(item_id).is_empty()) or (lcat == "consumable")
	_left_is_torch = (lcat == "torch")
	_left_is_shield = (lcat == "shield")
	if changed and _swing_timer_left > 0.0:
		_swing_timer_left = 0.0
	if _tool_rig_left != null:
		_tool_rig_left.set_equipped_item(item_id)
		_tool_rig_left.visible = (not _first_person_hidden) and _tool_rig_left.has_held_visual()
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
	_refresh_clothing_armor_compatibility()


func get_equipped_clothing() -> Dictionary:
	return _equipped_clothing.duplicate()


func has_visible_clothing() -> bool:
	if _first_person_hidden:
		return false
	if not str(_equipped_clothing.get("torso", "")).is_empty():
		return true
	for k in _clothing_nodes.keys():
		var nd := _clothing_nodes[k] as Node3D
		if nd != null and is_instance_valid(nd) and nd.visible:
			return true
	return false


func get_equipped_clothing_count() -> int:
	var cnt := 0
	if not str(_equipped_clothing.get("torso", "")).is_empty():
		cnt += 1
	for k in _clothing_nodes.keys():
		var nd := _clothing_nodes[k] as Node3D
		if nd != null and is_instance_valid(nd):
			cnt += 1
	return cnt


func _find_player_body_mesh() -> MeshInstance3D:
	if _model_root == null or not is_instance_valid(_model_root):
		return null
	var stk: Array[Node] = [_model_root]
	while not stk.is_empty():
		var nd: Node = stk.pop_back()
		if nd is MeshInstance3D and nd.name == "Mesh_0":
			return nd as MeshInstance3D
		for ch in nd.get_children():
			stk.append(ch)
	return null


func _apply_skinned_torso_clothing(torso_item_id: String) -> bool:
	var body_mi := _find_player_body_mesh()
	if body_mi == null:
		return false
	if torso_item_id.is_empty():
		body_mi.material_override = null
		return false
	var base_mat: Material = body_mi.mesh.surface_get_material(0) if (body_mi.mesh != null and body_mi.mesh.get_surface_count() > 0) else null
	var cmat := NpcClothingCatalog.get_player_torso_material(torso_item_id, base_mat)
	if cmat == null:
		body_mi.material_override = null
		return false
	body_mi.material_override = cmat
	return true


func _clear_clothing_nodes() -> void:
	for k in _clothing_nodes.keys():
		var nd := _clothing_nodes[k] as Node3D
		if nd != null and is_instance_valid(nd):
			nd.queue_free()
	_clothing_nodes.clear()
	_apply_skinned_torso_clothing("")


func _get_clothing_bone_parent(bone_key: String) -> Node3D:
	match bone_key:
		"head":
			return _head_attach if _head_attach != null else _model_root
		"spine1":
			return _torso_attach if _torso_attach != null else _model_root
		"spine2":
			if _spine2_attach != null:
				return _spine2_attach
			return _torso_attach if _torso_attach != null else _model_root
		"hips":
			return _hips_attach if _hips_attach != null else _model_root
		_:
			return _torso_attach if _torso_attach != null else _model_root


func _disable_clothing_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in node.get_children():
		_disable_clothing_shadows(ch)


func _refresh_clothing_armor_compatibility() -> void:
	var has_head_cloth := not str(_equipped_clothing.get("head", "")).is_empty()
	var has_torso_cloth := not str(_equipped_clothing.get("torso", "")).is_empty()
	var armor_chest_vis := (not _equipped_armor_id.is_empty()) and (not has_torso_cloth)
	for an in _armor_nodes:
		if an == null or not is_instance_valid(an):
			continue
		var suppress := false
		if an.name == "PlayerArmor_helm" and has_head_cloth:
			suppress = true
		elif an.name == "PlayerArmor_brustpanzer" and has_torso_cloth:
			suppress = true
		an.visible = (not _first_person_hidden) and (not suppress)
	for slot_name in _clothing_nodes.keys():
		var cn := _clothing_nodes[slot_name] as Node3D
		if cn == null or not is_instance_valid(cn):
			continue
		cn.visible = not _first_person_hidden
		var ppath := str(cn.get_meta("part_path", ""))
		if not ppath.is_empty() and str(slot_name) in ["cloak", "accessory"]:
			var spec := NpcClothingCatalog.get_part_mount_spec(ppath, false, armor_chest_vis)
			cn.position = spec["pos"] as Vector3


func set_equipped_clothing(clothing_map: Dictionary) -> void:
	var norm := {"head": "", "torso": "", "cloak": "", "accessory": ""}
	for slot_name in norm.keys():
		var cid := str(clothing_map.get(slot_name, ""))
		if not cid.is_empty() and ItemCatalog.is_clothing(cid) and ItemCatalog.get_clothing_slot(cid) == slot_name:
			norm[slot_name] = cid
	var same := true
	for slot_name in norm.keys():
		if str(_equipped_clothing.get(slot_name, "")) != str(norm[slot_name]):
			same = false
			break
	if same and (not _loaded or _clothing_nodes.size() > 0 or not str(norm["torso"]).is_empty() or (norm["head"] == "" and norm["torso"] == "" and norm["cloak"] == "" and norm["accessory"] == "")):
		_refresh_clothing_armor_compatibility()
		return
	_equipped_clothing = norm
	_clear_clothing_nodes()
	if not _loaded or _model_root == null:
		return
	var armor_chest_vis := (not _equipped_armor_id.is_empty()) and str(_equipped_clothing.get("torso", "")).is_empty()
	# Torso-Kleidung direkt geskinnt & clipping-frei auf Mesh_0 (mit Fallback auf 3D-GLB falls Textur fehlt)
	var torso_cid := str(_equipped_clothing.get("torso", ""))
	var torso_skinned := false
	if not torso_cid.is_empty():
		torso_skinned = _apply_skinned_torso_clothing(torso_cid)
	for slot_name in ["head", "torso", "cloak", "accessory"]:
		if slot_name == "torso" and torso_skinned:
			continue
		var cid := str(_equipped_clothing.get(slot_name, ""))
		if cid.is_empty():
			continue
		var ppath := ItemCatalog.get_model_path(cid)
		if ppath.is_empty():
			continue
		var inst := NpcClothingCatalog.load_part_instance(ppath)
		if inst == null:
			continue
		var spec := NpcClothingCatalog.get_part_mount_spec(ppath, false, armor_chest_vis and slot_name in ["cloak", "accessory"])
		var parent_n := _get_clothing_bone_parent(str(spec.get("bone", "spine1")))
		if parent_n == null:
			inst.queue_free()
			continue
		inst.name = "PlayerClothing_%s" % slot_name
		inst.set_meta("clothing_slot", slot_name)
		inst.set_meta("item_id", cid)
		inst.set_meta("part_path", ppath)
		inst.position = spec["pos"] as Vector3
		inst.rotation_degrees = spec["rot"] as Vector3
		inst.scale = spec["scale"] as Vector3
		inst.visible = not _first_person_hidden
		_disable_clothing_shadows(inst)
		HollowMaterials.harden_node_materials(inst, true)
		parent_n.add_child(inst)
		_clothing_nodes[slot_name] = inst
	_refresh_clothing_armor_compatibility()


func trigger_swing(hand: String = "right", action_kind: String = "chop") -> void:
	var prev_action := _swing_action
	var was_swinging := (_swing_timer > 0.0 or _swing_timer_left > 0.0)
	_swing_action = action_kind
	if action_kind in ["sword", "attack", "dagger", "spear"]:
		_combo_toggle = not _combo_toggle
		_swing_force_restart = true
	elif action_kind != prev_action or not was_swinging:
		_swing_force_restart = (action_kind in ["shovel", "bow"])
	else:
		# Dauer-Abbauen (LMB gedrueckt halten): laufende Abbauen-/Axtschwung-Schleife fliesst ohne harten Reset weiter!
		_swing_force_restart = false
	var dur := 0.85 if action_kind == "shovel" else (0.72 if action_kind in ["sword", "axe", "warhammer", "spear", "bow"] else (0.44 if action_kind == "dagger" else 0.58))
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
	_refresh_clothing_armor_compatibility()
	if _tool_rig != null:
		_tool_rig.visible = (not hidden) and _tool_rig.has_held_visual()
	if _tool_rig_left != null:
		_tool_rig_left.visible = (not hidden) and _tool_rig_left.has_held_visual()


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
	var dt := clampf(delta, 0.001, 0.1)
	var h_speed := Vector2(horizontal_vel.x, horizontal_vel.z).length()
	if is_grounded or is_swimming or is_climbing or is_flying or _is_sitting:
		_airborne_time = 0.0
	else:
		_airborne_time += dt

	if is_swimming:
		_anim_phase += dt * (5.8 if h_speed > 0.35 else 2.0)
	elif is_flying:
		_anim_phase += dt * (3.2 + h_speed * 0.06)
	elif h_speed > 0.25:
		_anim_phase += dt * clampf(h_speed * 1.45, 4.0, 14.5)
	else:
		_anim_phase += dt * 1.7

	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - dt)
	if _swing_timer_left > 0.0:
		_swing_timer_left = maxf(0.0, _swing_timer_left - dt)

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
		var k := 1.0 - exp(-9.0 * dt)
		_model_root.rotation.x = lerpf(_model_root.rotation.x, target_pitch, k)
		_model_root.rotation.y = lerp_angle(_model_root.rotation.y, target_model_yaw, k)
		_model_root.rotation.z = lerpf(_model_root.rotation.z, target_roll, k)
		_model_root.position.y = lerpf(_model_root.position.y, target_y_off, k)

	if _has_baked_anims:
		var swinging := (_swing_timer > 0.0 or _swing_timer_left > 0.0)
		var suppress_arms := swinging or is_climbing or is_swimming or _is_sitting or _is_blocking or _is_bow_drawing
		_sync_hand_grip_modifier(false, suppress_arms)

		var next_state := "idle"
		var next_clip := "Idle"
		var next_speed := 1.0
		var force_restart := false

		if _is_sitting and _anim_player != null and _anim_player.has_animation("Sitzen"):
			next_state = "sit"
			next_clip = "Sitzen"
		elif is_swimming:
			if h_speed > 0.35:
				next_state = "swim"
				next_clip = "Brustschwimmen"
				next_speed = clampf(0.95 + h_speed * 0.08, 0.95, 1.35)
			else:
				next_state = "swim_idle"
				next_clip = "Idle"
				next_speed = 0.55
		elif is_climbing:
			next_state = "climb"
			next_clip = "Klettern"
			next_speed = 1.15 if absf(vertical_vel) > 0.2 else 0.15
		elif swinging:
			force_restart = _swing_force_restart
			_swing_force_restart = false
			if _swing_action == "shovel":
				next_state = "shovel"
				next_clip = "Schaufeln"
				next_speed = 1.50
			elif _swing_action in ["sword", "attack", "dagger", "spear"] and _anim_player != null and _anim_player.has_animation("Schwertschwung"):
				next_state = "attack"
				next_clip = "Schwert_Kombo" if (_combo_toggle and _anim_player.has_animation("Schwert_Kombo")) else "Schwertschwung"
				next_speed = 1.55 if _swing_action == "dagger" else 1.35
			elif _swing_action in ["axe", "warhammer"] and _anim_player != null and _anim_player.has_animation("Axtschwung"):
				next_state = "harvest"
				next_clip = "Axtschwung"
				next_speed = 1.25 if _swing_action == "warhammer" else 1.38
			elif _swing_action == "bow" and _anim_player != null and _anim_player.has_animation("Bogen_Schiessen"):
				next_state = "bow"
				next_clip = "Bogen_Schiessen"
				next_speed = 1.25
			else:
				next_state = "harvest"
				next_clip = "Abbauen"
				next_speed = 1.45
		elif _is_blocking and _anim_player != null and _anim_player.has_animation("Schildblock"):
			next_state = "block"
			next_clip = "Schildblock"
			next_speed = 0.85 if h_speed < 0.3 else 1.05
		elif _is_bow_drawing and _anim_player != null and _anim_player.has_animation("Bogen_Schiessen"):
			next_state = "bow"
			next_clip = "Bogen_Schiessen"
			next_speed = 0.85
		elif is_flying:
			next_state = "fly"
			next_clip = "Idle"
			next_speed = 0.75
		elif (not is_grounded) and (vertical_vel > 1.2 or _airborne_time > 0.12):
			next_state = "air"
			next_clip = "Springen"
			# Bei langem Fall sanft verlangsamen, statt am Clip-Ende hart einzufrieren
			next_speed = 0.25 if _airborne_time > 0.85 else 1.0
		elif is_crouching:
			next_state = "crouch"
			next_clip = "Hocke"
			next_speed = clampf(h_speed / 2.8, 0.85, 1.35) if h_speed > 0.25 else 0.30
		elif h_speed > 0.3:
			if is_sprinting and _anim_player != null and _anim_player.has_animation("Run"):
				next_state = "sprint"
				next_clip = "Run"
				next_speed = clampf(h_speed / 7.2, 0.88, 1.42)
			else:
				next_state = "walk"
				next_clip = "Walk_Run"
				next_speed = clampf(h_speed / 5.0, 0.75, 1.48)
		else:
			next_state = "idle"
			next_clip = "Idle"
			next_speed = 1.0

		var blend_t := get_transition_blend_time(current_motion_state, next_state)
		if next_state != current_motion_state:
			_prev_motion_state = current_motion_state
			current_motion_state = next_state
		_play_baked_anim(next_clip, next_speed, blend_t, force_restart, dt)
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
