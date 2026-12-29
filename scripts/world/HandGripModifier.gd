class_name HandGripModifier
extends SkeletonModifier3D

## Anatomischer Hand- und Finger-Griff-Modifier (Godot 4.8 SkeletonModifier3D).
## Laeuft streng NACH dem AnimationPlayer und VOR BoneAttachment3D / GPU-Skinning:
## - Kruemmt alle 15 rechten und/oder 15 linken Mixamo-Fingerknochen (Index, Middle,
##   Ring, Pinky + opponierter Daumen) sauber um den Waffen-, Werkzeug- oder Schildgriff.
## - Hebt bei gehaltenem Schild optional den linken Unterarm sanft in eine natuerliche
##   Bereitschafts-Haltung (Schild vor dem Unterarm statt am Knie haengend).

var grip_right: bool = false
var grip_left: bool = false
var left_shield_guard: bool = false
var is_blocking: bool = false
var grip_strength_right: float = 1.0
var grip_strength_left: float = 1.0

var _right_weight: float = 0.0
var _left_weight: float = 0.0
var _shield_guard_weight: float = 0.0

var _bone_map: Dictionary = {}
var _rest_rot: Dictionary = {}
var _initialized_skeleton_id: int = 0
var _right_bone_idxs: PackedInt32Array = PackedInt32Array()
var _right_target_rots: Array[Quaternion] = []
var _left_bone_idxs: PackedInt32Array = PackedInt32Array()
var _left_target_rots: Array[Quaternion] = []
var _guard_arm_idx: int = -1
var _guard_fa_idx: int = -1
var _guard_hand_idx: int = -1
var _guard_arm_tgt: Quaternion = Quaternion.IDENTITY
var _guard_fa_tgt: Quaternion = Quaternion.IDENTITY
var _guard_hand_tgt: Quaternion = Quaternion.IDENTITY

const FINGER_NAMES := ["Index", "Middle", "Ring", "Pinky"]
# Anatomische Finger-Beugung um lokale -X-Achse (auf Mixamo RightHand & LeftHand identisch in Richtung +Z-Handflaeche!)
const FINGER_CURL_DEG := {
	"Index":  [-70.0, -94.0, -62.0],
	"Middle": [-76.0, -98.0, -66.0],
	"Ring":   [-81.0, -100.0, -68.0],
	"Pinky":  [-85.0, -102.0, -70.0],
}

# Natuerliche Schild-Bereitschaftshaltung fuer linken Arm (sanfte Zwischenpose zwischen Idle und Schildblock)
const LEFT_ARM_GUARD_DEG := Vector3(14.0, 32.0, 56.0)
const LEFT_FOREARM_GUARD_DEG := Vector3(-22.0, 44.0, 48.0)
const LEFT_HAND_GUARD_DEG := Vector3(2.0, 6.0, -4.0)


func _ensure_cache(sk: Skeleton3D) -> void:
	if sk == null:
		return
	var sid := sk.get_instance_id()
	if sid == _initialized_skeleton_id and not _bone_map.is_empty():
		return
	_initialized_skeleton_id = sid
	_bone_map.clear()
	_rest_rot.clear()
	_right_bone_idxs.clear()
	_right_target_rots.clear()
	_left_bone_idxs.clear()
	_left_target_rots.clear()
	for i in sk.get_bone_count():
		var bname := sk.get_bone_name(i)
		_bone_map[bname] = i
		_rest_rot[i] = sk.get_bone_rest(i).basis.get_rotation_quaternion()

	_guard_arm_idx = _find_bone_idx("LeftArm")
	_guard_fa_idx = _find_bone_idx("LeftForeArm")
	_guard_hand_idx = _find_bone_idx("LeftHand")
	if _guard_arm_idx >= 0 and _rest_rot.has(_guard_arm_idx):
		_guard_arm_tgt = (_rest_rot[_guard_arm_idx] as Quaternion) * Quaternion.from_euler(LEFT_ARM_GUARD_DEG * (PI / 180.0))
	if _guard_fa_idx >= 0 and _rest_rot.has(_guard_fa_idx):
		_guard_fa_tgt = (_rest_rot[_guard_fa_idx] as Quaternion) * Quaternion.from_euler(LEFT_FOREARM_GUARD_DEG * (PI / 180.0))
	if _guard_hand_idx >= 0 and _rest_rot.has(_guard_hand_idx):
		_guard_hand_tgt = (_rest_rot[_guard_hand_idx] as Quaternion) * Quaternion.from_euler(LEFT_HAND_GUARD_DEG * (PI / 180.0))

	_build_hand_cache("Right", _right_bone_idxs, _right_target_rots)
	_build_hand_cache("Left", _left_bone_idxs, _left_target_rots)


func _build_hand_cache(side: String, out_idxs: PackedInt32Array, out_rots: Array[Quaternion]) -> void:
	var z_sign := -1.0 if side == "Right" else 1.0
	for fname in FINGER_NAMES:
		var degs: Array = FINGER_CURL_DEG[fname]
		for j in 3:
			var bidx := _find_bone_idx("%sHand%s%d" % [side, fname, j + 1])
			if bidx < 0 or not _rest_rot.has(bidx):
				continue
			var rest_q: Quaternion = _rest_rot[bidx]
			out_idxs.append(bidx)
			out_rots.append(rest_q * Quaternion(Vector3.RIGHT, deg_to_rad(float(degs[j]))))
	var thumb_eulers := [
		Vector3(deg_to_rad(-34.0), deg_to_rad(0.0), deg_to_rad(50.0 * z_sign)),
		Vector3(deg_to_rad(-30.0), deg_to_rad(0.0), deg_to_rad(36.0 * z_sign)),
		Vector3(deg_to_rad(-16.0), deg_to_rad(0.0), deg_to_rad(24.0 * z_sign)),
	]
	for j in 3:
		var tidx := _find_bone_idx("%sHandThumb%d" % [side, j + 1])
		if tidx < 0 or not _rest_rot.has(tidx):
			continue
		var rest_q: Quaternion = _rest_rot[tidx]
		out_idxs.append(tidx)
		out_rots.append(rest_q * Quaternion.from_euler(thumb_eulers[j]))


func has_mixamo_fingers(sk: Skeleton3D = null) -> bool:
	var target := sk if sk != null else get_skeleton()
	if target == null:
		return false
	_ensure_cache(target)
	return _find_bone_idx("RightHandIndex1") >= 0 and _find_bone_idx("LeftHandIndex1") >= 0


func _find_bone_idx(suffix: String) -> int:
	for prefix: String in ["mixamorig_", "mixamorig:", ""]:
		var key: String = prefix + suffix
		if _bone_map.has(key):
			return int(_bone_map[key])
	return -1


func _process(delta: float) -> void:
	if not active:
		return
	var tr := grip_strength_right if grip_right else 0.0
	var tl := grip_strength_left if grip_left else 0.0
	var ts := 1.0 if (left_shield_guard and not is_blocking) else 0.0
	if _right_weight == tr and _left_weight == tl and _shield_guard_weight == ts:
		return
	var rate := 1.0 - exp(-18.0 * maxf(delta, 0.001))
	_right_weight = lerpf(_right_weight, tr, rate)
	_left_weight = lerpf(_left_weight, tl, rate)
	_shield_guard_weight = lerpf(_shield_guard_weight, ts, rate)
	if absf(_right_weight - tr) < 0.005:
		_right_weight = tr
	if absf(_left_weight - tl) < 0.005:
		_left_weight = tl
	if absf(_shield_guard_weight - ts) < 0.005:
		_shield_guard_weight = ts


func set_instant_weights(right_on: bool, left_on: bool, shield_guard_on: bool = false) -> void:
	grip_right = right_on
	grip_left = left_on
	left_shield_guard = shield_guard_on
	_right_weight = grip_strength_right if right_on else 0.0
	_left_weight = grip_strength_left if left_on else 0.0
	_shield_guard_weight = 1.0 if (shield_guard_on and not is_blocking) else 0.0


func _process_modification() -> void:
	if _shield_guard_weight <= 0.01 and _right_weight <= 0.01 and _left_weight <= 0.01:
		return
	var sk := get_skeleton()
	if sk == null:
		return
	_ensure_cache(sk)
	if _shield_guard_weight > 0.01:
		_apply_left_shield_guard_arm(sk, _shield_guard_weight)
	if _right_weight > 0.01:
		_apply_cached_hand(sk, _right_bone_idxs, _right_target_rots, _right_weight)
	if _left_weight > 0.01:
		_apply_cached_hand(sk, _left_bone_idxs, _left_target_rots, _left_weight)


func _apply_left_shield_guard_arm(sk: Skeleton3D, w: float) -> void:
	var blend_w := clampf(w * 0.62, 0.0, 0.72)
	if _guard_arm_idx >= 0:
		var cur_q := sk.get_bone_pose_rotation(_guard_arm_idx)
		sk.set_bone_pose_rotation(_guard_arm_idx, cur_q.slerp(_guard_arm_tgt, blend_w))
	if _guard_fa_idx >= 0:
		var cur_q := sk.get_bone_pose_rotation(_guard_fa_idx)
		sk.set_bone_pose_rotation(_guard_fa_idx, cur_q.slerp(_guard_fa_tgt, blend_w))
	if _guard_hand_idx >= 0:
		var cur_q := sk.get_bone_pose_rotation(_guard_hand_idx)
		sk.set_bone_pose_rotation(_guard_hand_idx, cur_q.slerp(_guard_hand_tgt, blend_w * 0.65))


func _apply_cached_hand(sk: Skeleton3D, idxs: PackedInt32Array, rots: Array[Quaternion], w: float) -> void:
	var ww := clampf(w, 0.0, 1.0)
	var cnt := idxs.size()
	for i in cnt:
		var bidx := idxs[i]
		var cur_q := sk.get_bone_pose_rotation(bidx)
		sk.set_bone_pose_rotation(bidx, cur_q.slerp(rots[i], ww))

