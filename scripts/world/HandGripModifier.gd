class_name HandGripModifier
extends SkeletonModifier3D

## Anatomischer Hand-, Finger- und Tragehaltungs-Modifier (Godot 4.8 SkeletonModifier3D).
## Laeuft streng NACH dem AnimationPlayer und VOR BoneAttachment3D / GPU-Skinning:
## - Kruemmt alle 15 rechten und/oder 15 linken Mixamo-Fingerknochen (Index, Middle,
##   Ring, Pinky + opponierter Daumen) profilabhaengig ("tight", "shaft", "bow", "pinch")
##   sauber um Griff, Schaft, Schildstange oder Verbrauchsitem.
## - Richtet Unterarm & Handgelenk beidseitig (rechts & links symmetrisch fuer [F]-Handtausch)
##   fuer Schilde ("shield"), Fackeln ("torch"), Waffen/Werkzeuge ("weapon"), Stangenwaffen
##   ("polearm"), Boegen ("bow") und Verbrauchsitems ("consumable") so aus, dass Klingen/Schaefte
##   natuerlich nach vorn-aussen zeigen (kein Durchstechen durch Brust/Bauch/Arm!).
## - Blendet Arm-Korrekturen waehrend Schwung, Klettern, Schwimmen, Sitzen oder aktivem
##   Schildblock weich aus, damit gebackene Animationen nie gegen den Modifier kaempfen.

var grip_right: bool = false
var grip_left: bool = false
var left_shield_guard: bool = false
var right_shield_guard: bool = false
var is_blocking: bool = false
var suppress_arm_poses: bool = false
var grip_strength_right: float = 1.0
var grip_strength_left: float = 1.0
var right_grip_profile: String = "tight"
var left_grip_profile: String = "tight"
var right_carry_mode: String = "none"
var left_carry_mode: String = "none"

var _right_weight: float = 0.0
var _left_weight: float = 0.0
var _left_arm_weight: float = 0.0
var _right_arm_weight: float = 0.0
var _shield_guard_weight: float = 0.0

var _bone_map: Dictionary = {}
var _rest_rot: Dictionary = {}
var _initialized_skeleton_id: int = 0
var _right_bone_idxs: PackedInt32Array = PackedInt32Array()
var _right_target_rots: Array[Quaternion] = []
var _left_bone_idxs: PackedInt32Array = PackedInt32Array()
var _left_target_rots: Array[Quaternion] = []

var _left_arm_idx: int = -1
var _left_fa_idx: int = -1
var _left_hand_idx: int = -1
var _right_arm_idx: int = -1
var _right_fa_idx: int = -1
var _right_hand_idx: int = -1

# Vorberechnete Ziel-Quaternionen pro Trage-Modus (L & R)
var _left_pose_tgts: Dictionary = {}
var _right_pose_tgts: Dictionary = {}

const FINGER_NAMES := ["Index", "Middle", "Ring", "Pinky"]
# Anatomische Finger-Beugung um lokale -X-Achse (auf Mixamo RightHand & LeftHand identisch in Richtung +Z-Handflaeche!)
const FINGER_CURL_DEG := {
	"Index":  [-70.0, -94.0, -62.0],
	"Middle": [-76.0, -98.0, -66.0],
	"Ring":   [-81.0, -100.0, -68.0],
	"Pinky":  [-85.0, -102.0, -70.0],
}

# Profil-Staerke fuer verschiedene Griff-Durchmesser (0..1 slerp auf volle Faust)
const GRIP_PROFILE_MULT := {
	"tight": 1.00,      # Schwert, Dolch, Schild-Griffstange
	"shaft": 0.91,      # Fackel, Spitzhacke, Axt, Schaufel, Speer, Kriegshammer, Knueppel
	"bow": 0.86,        # Bogengriff
	"pinch": 0.56,      # Verbrauchsitems (Beeren, Trank, Verband, Fleisch)
}

# Tragehaltungs-Definitionen fuer LINKEN Arm (Euler in Grad relativ zur Rest-Pose;
# rechter Arm wird sauber ueber Y/Z-Vorzeichen gespiegelt -> volle [F]-Handtausch-Symmetrie!).
# Format: { "arm": Vector3, "fa": Vector3, "hand": Vector3, "w_arm": float, "w_fa": float, "w_hand": float }
const LEFT_CARRY_MODES := {
	"shield": {
		# Aufrechte Schild-Bereitschaft klar AUSSEN vor dem Unterarm (ohne Unterarm-Clipping!)
		"arm": Vector3(12.0, 26.0, 52.0),
		"fa": Vector3(-24.0, 38.0, 44.0),
		"hand": Vector3(4.0, 10.0, -8.0),
		"w_arm": 0.58,
		"w_fa": 0.64,
		"w_hand": 0.48,
	},
	"torch": {
		# Natuerlich gesenkter Ellbogen (y~1.27), Hand vor der Brust, Fackel ~90% aufrecht nach vorn-aussen
		"arm": Vector3(12.0, 22.0, 54.0),
		"fa": Vector3(35.0, -60.0, 35.0),
		"hand": Vector3(0.0, -45.0, 30.0),
		"w_arm": 0.48,
		"w_fa": 0.72,
		"w_hand": 0.65,
	},
	"weapon": {
		# Entspannte Bereitschaftshaltung: Ellbogen tief am Koerper, Klinge/Werkzeug nach vorn-oben-aussen
		"arm": Vector3(12.0, 22.0, 54.0),
		"fa": Vector3(35.0, -60.0, 15.0),
		"hand": Vector3(0.0, -45.0, 0.0),
		"w_arm": 0.48,
		"w_fa": 0.72,
		"w_hand": 0.65,
	},
	"polearm": {
		# Speer/Streitaxt/Kriegshammer: Ellbogen entspannt tief, langer Schaft aufrecht-vorn-aussen frei vom Torso
		"arm": Vector3(12.0, 32.0, 54.0),
		"fa": Vector3(35.0, -60.0, 35.0),
		"hand": Vector3(0.0, -45.0, 30.0),
		"w_arm": 0.48,
		"w_fa": 0.72,
		"w_hand": 0.65,
	},
	"bow": {
		# Aufrechte Bogen-Tragehaltung mit entspanntem Ellbogen (vorbereitet fuer kuenftige Boegen)
		"arm": Vector3(12.0, 26.0, 54.0),
		"fa": Vector3(35.0, -60.0, 30.0),
		"hand": Vector3(0.0, -45.0, 20.0),
		"w_arm": 0.48,
		"w_fa": 0.72,
		"w_hand": 0.65,
	},
	"consumable": {
		# Ruhige Vorhalte-Pose fuer Trank, Verband, Beeren oder Fleisch mit entspanntem Oberarm
		"arm": Vector3(12.0, 24.0, 54.0),
		"fa": Vector3(30.0, -55.0, 32.0),
		"hand": Vector3(0.0, -35.0, 22.0),
		"w_arm": 0.46,
		"w_fa": 0.68,
		"w_hand": 0.60,
	},
}


static func get_profile_curl_multiplier(profile: String) -> float:
	return float(GRIP_PROFILE_MULT.get(profile, 1.0))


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
	_left_pose_tgts.clear()
	_right_pose_tgts.clear()

	for i in sk.get_bone_count():
		var bname := sk.get_bone_name(i)
		_bone_map[bname] = i
		_rest_rot[i] = sk.get_bone_rest(i).basis.get_rotation_quaternion()

	_left_arm_idx = _find_bone_idx("LeftArm")
	_left_fa_idx = _find_bone_idx("LeftForeArm")
	_left_hand_idx = _find_bone_idx("LeftHand")
	_right_arm_idx = _find_bone_idx("RightArm")
	_right_fa_idx = _find_bone_idx("RightForeArm")
	_right_hand_idx = _find_bone_idx("RightHand")

	var deg2rad := PI / 180.0
	for mode_key in LEFT_CARRY_MODES.keys():
		var cfg: Dictionary = LEFT_CARRY_MODES[mode_key]
		var l_arm_d: Vector3 = cfg["arm"] as Vector3
		var l_fa_d: Vector3 = cfg["fa"] as Vector3
		var l_hand_d: Vector3 = cfg["hand"] as Vector3
		# Spiegelung L -> R im Mixamo-Knochenraum: X bleibt identisch (Flexion/Extension), Y und Z spiegeln das Vorzeichen!
		var r_arm_d := Vector3(l_arm_d.x, -l_arm_d.y, -l_arm_d.z)
		var r_fa_d := Vector3(l_fa_d.x, -l_fa_d.y, -l_fa_d.z)
		var r_hand_d := Vector3(l_hand_d.x, -l_hand_d.y, -l_hand_d.z)

		var l_entry := {
			"w_arm": float(cfg["w_arm"]),
			"w_fa": float(cfg["w_fa"]),
			"w_hand": float(cfg["w_hand"]),
			"arm": (_rest_rot[_left_arm_idx] as Quaternion) * Quaternion.from_euler(l_arm_d * deg2rad) if _left_arm_idx >= 0 and _rest_rot.has(_left_arm_idx) else Quaternion.IDENTITY,
			"fa": (_rest_rot[_left_fa_idx] as Quaternion) * Quaternion.from_euler(l_fa_d * deg2rad) if _left_fa_idx >= 0 and _rest_rot.has(_left_fa_idx) else Quaternion.IDENTITY,
			"hand": (_rest_rot[_left_hand_idx] as Quaternion) * Quaternion.from_euler(l_hand_d * deg2rad) if _left_hand_idx >= 0 and _rest_rot.has(_left_hand_idx) else Quaternion.IDENTITY,
		}
		var r_entry := {
			"w_arm": float(cfg["w_arm"]),
			"w_fa": float(cfg["w_fa"]),
			"w_hand": float(cfg["w_hand"]),
			"arm": (_rest_rot[_right_arm_idx] as Quaternion) * Quaternion.from_euler(r_arm_d * deg2rad) if _right_arm_idx >= 0 and _rest_rot.has(_right_arm_idx) else Quaternion.IDENTITY,
			"fa": (_rest_rot[_right_fa_idx] as Quaternion) * Quaternion.from_euler(r_fa_d * deg2rad) if _right_fa_idx >= 0 and _rest_rot.has(_right_fa_idx) else Quaternion.IDENTITY,
			"hand": (_rest_rot[_right_hand_idx] as Quaternion) * Quaternion.from_euler(r_hand_d * deg2rad) if _right_hand_idx >= 0 and _rest_rot.has(_right_hand_idx) else Quaternion.IDENTITY,
		}
		_left_pose_tgts[mode_key] = l_entry
		_right_pose_tgts[mode_key] = r_entry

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


func _resolve_effective_mode(explicit_mode: String, shield_flag: bool) -> String:
	if shield_flag:
		return "shield"
	if LEFT_CARRY_MODES.has(explicit_mode):
		return explicit_mode
	return "none"


func _process(delta: float) -> void:
	if not active:
		return
	var tr := (grip_strength_right * get_profile_curl_multiplier(right_grip_profile)) if grip_right else 0.0
	var tl := (grip_strength_left * get_profile_curl_multiplier(left_grip_profile)) if grip_left else 0.0
	var eff_l_mode := _resolve_effective_mode(left_carry_mode, left_shield_guard)
	var eff_r_mode := _resolve_effective_mode(right_carry_mode, right_shield_guard)
	var allow_arms := (not suppress_arm_poses) and (not is_blocking)
	var tl_arm := 1.0 if (allow_arms and eff_l_mode != "none") else 0.0
	var tr_arm := 1.0 if (allow_arms and eff_r_mode != "none") else 0.0
	var ts := 1.0 if (allow_arms and eff_l_mode == "shield") else 0.0

	if _right_weight == tr and _left_weight == tl and _left_arm_weight == tl_arm and _right_arm_weight == tr_arm and _shield_guard_weight == ts:
		return
	var rate := 1.0 - exp(-18.0 * maxf(delta, 0.001))
	var arm_rate := 1.0 - exp(-14.0 * maxf(delta, 0.001))
	_right_weight = lerpf(_right_weight, tr, rate)
	_left_weight = lerpf(_left_weight, tl, rate)
	_left_arm_weight = lerpf(_left_arm_weight, tl_arm, arm_rate)
	_right_arm_weight = lerpf(_right_arm_weight, tr_arm, arm_rate)
	_shield_guard_weight = lerpf(_shield_guard_weight, ts, arm_rate)
	if absf(_right_weight - tr) < 0.005:
		_right_weight = tr
	if absf(_left_weight - tl) < 0.005:
		_left_weight = tl
	if absf(_left_arm_weight - tl_arm) < 0.005:
		_left_arm_weight = tl_arm
	if absf(_right_arm_weight - tr_arm) < 0.005:
		_right_arm_weight = tr_arm
	if absf(_shield_guard_weight - ts) < 0.005:
		_shield_guard_weight = ts


func set_instant_weights(right_on: bool, left_on: bool, shield_guard_on: bool = false) -> void:
	grip_right = right_on
	grip_left = left_on
	left_shield_guard = shield_guard_on
	if shield_guard_on and left_carry_mode == "none":
		left_carry_mode = "shield"
	elif not shield_guard_on and left_carry_mode == "shield":
		left_carry_mode = "none"
	var eff_l_mode := _resolve_effective_mode(left_carry_mode, left_shield_guard)
	var eff_r_mode := _resolve_effective_mode(right_carry_mode, right_shield_guard)
	var allow_arms := (not suppress_arm_poses) and (not is_blocking)
	_right_weight = (grip_strength_right * get_profile_curl_multiplier(right_grip_profile)) if right_on else 0.0
	_left_weight = (grip_strength_left * get_profile_curl_multiplier(left_grip_profile)) if left_on else 0.0
	_left_arm_weight = 1.0 if (allow_arms and eff_l_mode != "none") else 0.0
	_right_arm_weight = 1.0 if (allow_arms and eff_r_mode != "none") else 0.0
	_shield_guard_weight = 1.0 if (allow_arms and eff_l_mode == "shield") else 0.0


func set_hand_state(
	right_on: bool,
	left_on: bool,
	r_profile: String = "tight",
	l_profile: String = "tight",
	r_carry: String = "none",
	l_carry: String = "none",
	instant: bool = false
) -> void:
	right_grip_profile = r_profile
	left_grip_profile = l_profile
	right_carry_mode = r_carry
	left_carry_mode = l_carry
	right_shield_guard = (r_carry == "shield")
	left_shield_guard = (l_carry == "shield")
	if instant:
		set_instant_weights(right_on, left_on, left_shield_guard)
	else:
		grip_right = right_on
		grip_left = left_on


func _process_modification() -> void:
	if _left_arm_weight <= 0.01 and _right_arm_weight <= 0.01 and _right_weight <= 0.01 and _left_weight <= 0.01:
		return
	var sk := get_skeleton()
	if sk == null:
		return
	_ensure_cache(sk)
	var eff_l_mode := _resolve_effective_mode(left_carry_mode, left_shield_guard)
	var eff_r_mode := _resolve_effective_mode(right_carry_mode, right_shield_guard)
	if _left_arm_weight > 0.01 and _left_pose_tgts.has(eff_l_mode):
		_apply_arm_carry_pose(sk, _left_arm_idx, _left_fa_idx, _left_hand_idx, _left_pose_tgts[eff_l_mode] as Dictionary, _left_arm_weight)
	if _right_arm_weight > 0.01 and _right_pose_tgts.has(eff_r_mode):
		_apply_arm_carry_pose(sk, _right_arm_idx, _right_fa_idx, _right_hand_idx, _right_pose_tgts[eff_r_mode] as Dictionary, _right_arm_weight)
	if _right_weight > 0.01:
		_apply_cached_hand(sk, _right_bone_idxs, _right_target_rots, _right_weight)
	if _left_weight > 0.01:
		_apply_cached_hand(sk, _left_bone_idxs, _left_target_rots, _left_weight)


func _apply_arm_carry_pose(sk: Skeleton3D, arm_idx: int, fa_idx: int, hand_idx: int, entry: Dictionary, w: float) -> void:
	var ww := clampf(w, 0.0, 1.0)
	if arm_idx >= 0:
		var wa := clampf(ww * float(entry["w_arm"]), 0.0, 0.86)
		if wa > 0.005:
			var cur_q := sk.get_bone_pose_rotation(arm_idx)
			sk.set_bone_pose_rotation(arm_idx, cur_q.slerp(entry["arm"] as Quaternion, wa))
	if fa_idx >= 0:
		var wf := clampf(ww * float(entry["w_fa"]), 0.0, 0.90)
		if wf > 0.005:
			var cur_q := sk.get_bone_pose_rotation(fa_idx)
			sk.set_bone_pose_rotation(fa_idx, cur_q.slerp(entry["fa"] as Quaternion, wf))
	if hand_idx >= 0:
		var wh := clampf(ww * float(entry["w_hand"]), 0.0, 0.76)
		if wh > 0.005:
			var cur_q := sk.get_bone_pose_rotation(hand_idx)
			sk.set_bone_pose_rotation(hand_idx, cur_q.slerp(entry["hand"] as Quaternion, wh))


func _apply_cached_hand(sk: Skeleton3D, idxs: PackedInt32Array, rots: Array[Quaternion], w: float) -> void:
	var ww := clampf(w, 0.0, 1.0)
	var cnt := idxs.size()
	for i in cnt:
		var bidx := idxs[i]
		var cur_q := sk.get_bone_pose_rotation(bidx)
		sk.set_bone_pose_rotation(bidx, cur_q.slerp(rots[i], ww))
