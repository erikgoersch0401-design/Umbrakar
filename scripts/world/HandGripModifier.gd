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
	for i in sk.get_bone_count():
		var bname := sk.get_bone_name(i)
		_bone_map[bname] = i
		_rest_rot[i] = sk.get_bone_rest(i).basis.get_rotation_quaternion()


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
	var rate := 1.0 - exp(-18.0 * maxf(delta, 0.001))
	var tr := grip_strength_right if grip_right else 0.0
	var tl := grip_strength_left if grip_left else 0.0
	var ts := 1.0 if (left_shield_guard and not is_blocking) else 0.0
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
	var sk := get_skeleton()
	if sk == null:
		return
	_ensure_cache(sk)
	if _shield_guard_weight > 0.01:
		_apply_left_shield_guard_arm(sk, _shield_guard_weight)
	if _right_weight > 0.01:
		_apply_hand_fist(sk, "Right", _right_weight)
	if _left_weight > 0.01:
		_apply_hand_fist(sk, "Left", _left_weight)


func _apply_left_shield_guard_arm(sk: Skeleton3D, w: float) -> void:
	var arm_idx := _find_bone_idx("LeftArm")
	var fa_idx := _find_bone_idx("LeftForeArm")
	var h_idx := _find_bone_idx("LeftHand")
	var blend_w := clampf(w * 0.62, 0.0, 0.72)
	if arm_idx >= 0 and _rest_rot.has(arm_idx):
		var cur_q := sk.get_bone_pose_rotation(arm_idx)
		var rest_q: Quaternion = _rest_rot[arm_idx]
		var tgt_q := rest_q * Quaternion.from_euler(LEFT_ARM_GUARD_DEG * (PI / 180.0))
		sk.set_bone_pose_rotation(arm_idx, cur_q.slerp(tgt_q, blend_w))
	if fa_idx >= 0 and _rest_rot.has(fa_idx):
		var cur_q := sk.get_bone_pose_rotation(fa_idx)
		var rest_q: Quaternion = _rest_rot[fa_idx]
		var tgt_q := rest_q * Quaternion.from_euler(LEFT_FOREARM_GUARD_DEG * (PI / 180.0))
		sk.set_bone_pose_rotation(fa_idx, cur_q.slerp(tgt_q, blend_w))
	if h_idx >= 0 and _rest_rot.has(h_idx):
		var cur_q := sk.get_bone_pose_rotation(h_idx)
		var rest_q: Quaternion = _rest_rot[h_idx]
		var tgt_q := rest_q * Quaternion.from_euler(LEFT_HAND_GUARD_DEG * (PI / 180.0))
		sk.set_bone_pose_rotation(h_idx, cur_q.slerp(tgt_q, blend_w * 0.65))


func _apply_hand_fist(sk: Skeleton3D, side: String, w: float) -> void:
	var ww := clampf(w, 0.0, 1.0)
	var z_sign := -1.0 if side == "Right" else 1.0

	# 4 Finger (Zeige-, Mittel-, Ring-, Kleinfinger) eng um den Griff schliessen
	for fname in FINGER_NAMES:
		var degs: Array = FINGER_CURL_DEG[fname]
		for j in 3:
			var bidx := _find_bone_idx("%sHand%s%d" % [side, fname, j + 1])
			if bidx < 0 or not _rest_rot.has(bidx):
				continue
			var rest_q: Quaternion = _rest_rot[bidx]
			var cur_q := sk.get_bone_pose_rotation(bidx)
			var curl_q := rest_q * Quaternion(Vector3.RIGHT, deg_to_rad(float(degs[j])))
			sk.set_bone_pose_rotation(bidx, cur_q.slerp(curl_q, ww))

	# Daumen opponiert ueber Griff & Zeigefinger-Ruecken schliessen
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
		var cur_q := sk.get_bone_pose_rotation(tidx)
		var tgt_q := rest_q * Quaternion.from_euler(thumb_eulers[j])
		sk.set_bone_pose_rotation(tidx, cur_q.slerp(tgt_q, ww))
