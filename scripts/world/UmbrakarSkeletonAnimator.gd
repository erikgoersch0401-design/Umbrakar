class_name UmbrakarSkeletonAnimator
extends SkeletonModifier3D

## Vollstaendig prozedurales Skelett-Animationssystem fuer Umbrakar: Hollow (Godot 4.8).
## Ignoriert SAEMTLICHE gebackenen Meshy-AI-Bewegungen vollstaendig und berechnet jede Pose
## direkt in sauberem Modellraum (+X=Links, +Y=Oben, +Z=Vorne) ueber echte 3D-Richtungsvektoren
## (_aim_limb) — keine verdrehten Euler-Winkel, keine T-Pose, kein aengstliches Umschauen!
## Identisch fuer Spieler (PlayerAvatar), maennliche & weibliche Dorfbewohner.

@export var anim_state: String = "Idle"
@export var speed_scale: float = 1.0
@export var phase_offset: float = 0.0
@export var look_yaw: float = 0.0
@export var look_pitch: float = 0.0
@export var sit_hip_drop: float = -0.34
@export var override_all_bones: bool = true

const BONE_NAMES := [
	"Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
	"RightShoulder", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase",
	"RightUpLeg", "RightLeg", "RightFoot", "RightToeBase",
]

const BONE_PARENT := {
	"Hips": "",
	"Spine": "Hips",
	"Spine1": "Spine",
	"Spine2": "Spine1",
	"Neck": "Spine2",
	"Head": "Neck",
	"LeftShoulder": "Spine2",
	"LeftArm": "LeftShoulder",
	"LeftForeArm": "LeftArm",
	"LeftHand": "LeftForeArm",
	"RightShoulder": "Spine2",
	"RightArm": "RightShoulder",
	"RightForeArm": "RightArm",
	"RightHand": "RightForeArm",
	"LeftUpLeg": "Hips",
	"LeftLeg": "LeftUpLeg",
	"LeftFoot": "LeftLeg",
	"LeftToeBase": "LeftFoot",
	"RightUpLeg": "Hips",
	"RightLeg": "RightUpLeg",
	"RightFoot": "RightLeg",
	"RightToeBase": "RightFoot",
}

var _init_skel_id: int = 0
var _idx: Dictionary = {}
var _g_rest_rot: Dictionary = {}
var _g_rest_dir: Dictionary = {}      # Rest-Knochenrichtung (+Y-Achse im Modellraum)
var _l_rest_pos: Dictionary = {}
var _hips_rest_pos: Vector3 = Vector3(0.0, 1.009, 0.0)

var _cur_rot: Dictionary = {}
var _cur_hips_offset: Vector3 = Vector3.ZERO
var _time: float = 0.0
var _ready_bones: bool = false


func _ensure_bones(sk: Skeleton3D) -> void:
	var sid := sk.get_instance_id()
	if _ready_bones and _init_skel_id == sid:
		return
	_init_skel_id = sid
	_idx.clear()
	_g_rest_rot.clear()
	_g_rest_dir.clear()
	_l_rest_pos.clear()
	_cur_rot.clear()
	for bn in BONE_NAMES:
		var found := -1
		for cand in ["mixamorig_" + bn, "mixamorig:" + bn, bn]:
			var bi := sk.find_bone(cand)
			if bi >= 0:
				found = bi
				break
		_idx[bn] = found
		if found >= 0:
			var gr := sk.get_bone_global_rest(found)
			_g_rest_rot[bn] = gr.basis.get_rotation_quaternion().normalized()
			_g_rest_dir[bn] = gr.basis.y.normalized()
			_l_rest_pos[bn] = sk.get_bone_rest(found).origin
		else:
			_g_rest_rot[bn] = Quaternion.IDENTITY
			_g_rest_dir[bn] = Vector3.UP
			_l_rest_pos[bn] = Vector3.ZERO
		_cur_rot[bn] = Quaternion.IDENTITY
	if _l_rest_pos.has("Hips"):
		_hips_rest_pos = _l_rest_pos["Hips"]
	_cur_hips_offset = Vector3.ZERO
	_ready_bones = true


static func _mq(rx_deg: float, ry_deg: float, rz_deg: float) -> Quaternion:
	var qx := Quaternion(Vector3.RIGHT, deg_to_rad(rx_deg))
	var qy := Quaternion(Vector3.UP, deg_to_rad(ry_deg))
	var qz := Quaternion(Vector3.BACK, deg_to_rad(rz_deg))
	return (qy * qx * qz).normalized()


## Dreht einen Knochen kuerzesten Weges so, dass seine Laengsachse exakt in `target_dir` zeigt
## (+X=Links, +Y=Oben, +Z=Vorne im Modellraum). Unmoeglich, den Arm versehentlich falsch herum zu heben!
func _aim(bn: String, target_dir: Vector3, twist_deg: float = 0.0) -> Quaternion:
	var from_d: Vector3 = _g_rest_dir.get(bn, Vector3.UP)
	var to_d := target_dir.normalized()
	if to_d.length_squared() < 0.001:
		return Quaternion.IDENTITY
	var q := Quaternion(from_d, to_d)
	if absf(twist_deg) > 0.01:
		q = Quaternion(to_d, deg_to_rad(twist_deg)) * q
	return q.normalized()


func set_pose_immediate(new_state: String) -> void:
	anim_state = new_state
	var sk := get_skeleton()
	if sk == null:
		return
	_ensure_bones(sk)
	var pose := _compute_target_pose(anim_state, _time + phase_offset)
	var rots: Dictionary = pose["rots"]
	for bn in BONE_NAMES:
		_cur_rot[bn] = rots.get(bn, Quaternion.IDENTITY)
	_cur_hips_offset = pose.get("hips_offset", Vector3.ZERO)


func _compute_target_pose(state: String, t: float) -> Dictionary:
	var rots: Dictionary = {}
	for bn in BONE_NAMES:
		rots[bn] = Quaternion.IDENTITY
	var hips_offset := Vector3.ZERO

	var breath := sin(t * 1.65) * 1.4
	var sway := sin(t * 0.9) * 0.8
	var ly := rad_to_deg(clampf(look_yaw, -0.45, 0.45))
	var lp := rad_to_deg(clampf(look_pitch, -0.35, 0.35))

	# Standard: Ruhige aufrechte Wirbelsaeule & Kopf geradeaus (kein aengstliches Umschauen!)
	rots["Spine"] = _mq(1.0 + breath * 0.3, 0.0, sway * 0.3)
	rots["Spine1"] = _mq(breath * 0.7, 0.0, 0.0)
	rots["Spine2"] = _mq(breath * 0.6, 0.0, 0.0)
	rots["Neck"] = _mq(-breath * 0.2 + lp * 0.35, ly * 0.4, 0.0)
	rots["Head"] = _mq(-breath * 0.15 + lp * 0.65, ly * 0.6, 0.0)

	# Standard: Locker haengende Arme eng am Koerper (natuerliche leichte Ellbogenbeuge nach vorn)
	rots["LeftShoulder"] = Quaternion.IDENTITY
	rots["RightShoulder"] = Quaternion.IDENTITY
	rots["LeftArm"] = _aim("LeftArm", Vector3(0.14, -0.98, 0.05))
	rots["RightArm"] = _aim("RightArm", Vector3(-0.14, -0.98, 0.05))
	rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(0.06, -0.94, 0.32))
	rots["RightForeArm"] = _aim("RightForeArm", Vector3(-0.06, -0.94, 0.32))
	rots["LeftHand"] = _aim("LeftHand", Vector3(0.02, -0.94, 0.32))
	rots["RightHand"] = _aim("RightHand", Vector3(-0.02, -0.94, 0.32))

	# Standard: Natuerlicher, stabiler Stand
	rots["LeftUpLeg"] = _aim("LeftUpLeg", Vector3(0.05, -0.99, 0.02))
	rots["RightUpLeg"] = _aim("RightUpLeg", Vector3(-0.05, -0.99, 0.02))
	rots["LeftLeg"] = _aim("LeftLeg", Vector3(0.03, -0.99, -0.05))
	rots["RightLeg"] = _aim("RightLeg", Vector3(-0.03, -0.99, -0.05))

	match state:
		"Idle":
			hips_offset.y = sin(t * 1.65) * 0.008
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.15, -0.98, 0.06 + breath * 0.01))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.15, -0.98, 0.06 + breath * 0.01))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(0.04, -0.95, 0.30))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(-0.04, -0.95, 0.30))

		"Walk_Run", "Walk":
			var ph := t * 4.9
			var s := sin(ph)
			var c := cos(ph)
			var leg_l := s * 30.0
			var leg_r := -s * 30.0
			var knee_l := maxf(0.0, -c) * 34.0 + 4.0
			var knee_r := maxf(0.0, c) * 34.0 + 4.0
			var foot_l := -leg_l * 0.35 + maxf(0.0, c) * 8.0
			var foot_r := -leg_r * 0.35 + maxf(0.0, -c) * 8.0
			hips_offset.y = absf(s) * 0.03 - 0.014
			rots["Hips"] = _mq(3.0, -s * 4.5, s * 1.6)
			rots["Spine"] = _mq(3.5, s * 4.0, -s * 1.0)
			rots["Spine1"] = _mq(2.0, s * 3.5, 0.0)
			rots["Spine2"] = _mq(1.5, s * 3.0, 0.0)
			rots["Neck"] = _mq(-2.0 + lp * 0.3, ly * 0.4 - s * 2.0, 0.0)
			rots["Head"] = _mq(-1.5 + lp * 0.6, ly * 0.6 - s * 2.0, 0.0)
			rots["LeftUpLeg"] = _mq(leg_l, 1.5, -1.0)
			rots["RightUpLeg"] = _mq(leg_r, -1.5, 1.0)
			rots["LeftLeg"] = _mq(leg_l + knee_l, 0.0, 0.0)
			rots["RightLeg"] = _mq(leg_r + knee_r, 0.0, 0.0)
			rots["LeftFoot"] = _mq(foot_l, 0.0, 0.0)
			rots["RightFoot"] = _mq(foot_r, 0.0, 0.0)
			# Sauberer Gegenschwung der Arme nahe am Koerper
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.14, -0.92, -s * 0.48))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.14, -0.92, s * 0.48))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(0.06, -0.78, -s * 0.46 + 0.36))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(-0.06, -0.78, s * 0.46 + 0.36))
			rots["LeftHand"] = rots["LeftForeArm"]
			rots["RightHand"] = rots["RightForeArm"]

		"Run":
			var ph := t * 7.8
			var s := sin(ph)
			var c := cos(ph)
			var leg_l := s * 46.0 - 6.0
			var leg_r := -s * 46.0 - 6.0
			var knee_l := maxf(0.0, -c) * 60.0 + 8.0
			var knee_r := maxf(0.0, c) * 60.0 + 8.0
			hips_offset.y = absf(s) * 0.052 - 0.028
			rots["Hips"] = _mq(10.0, -s * 6.5, s * 2.2)
			rots["Spine"] = _mq(12.0, s * 5.5, -s * 1.4)
			rots["Spine1"] = _mq(8.0, s * 4.5, 0.0)
			rots["Spine2"] = _mq(5.0, s * 4.0, 0.0)
			rots["Neck"] = _mq(-6.0 + lp * 0.3, ly * 0.4, 0.0)
			rots["Head"] = _mq(-5.0 + lp * 0.6, ly * 0.6, 0.0)
			rots["LeftUpLeg"] = _mq(leg_l, 1.5, -1.0)
			rots["RightUpLeg"] = _mq(leg_r, -1.5, 1.0)
			rots["LeftLeg"] = _mq(leg_l + knee_l, 0.0, 0.0)
			rots["RightLeg"] = _mq(leg_r + knee_r, 0.0, 0.0)
			# Kraftvoll angewinkelte Sprint-Arme dicht am Oberkoerper
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.16, -0.78, -s * 0.65))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.16, -0.78, s * 0.65))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(-0.08, 0.25 - s * 0.28, 0.94))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(0.08, 0.25 + s * 0.28, 0.94))
			rots["LeftHand"] = rots["LeftForeArm"]
			rots["RightHand"] = rots["RightForeArm"]

		"Sitzen", "Sit":
			# Exakt kalibrierte, natuerliche Sitzhaltung:
			# Ruecken leicht vor der Lehne (+0.05 z), Oberschenkel waagerecht nach vorn,
			# Unterschenkel senkrecht nach unten, Fuesse flach auf dem Boden,
			# Haende entspannt auf den Oberschenkeln / im Schoss!
			hips_offset = Vector3(0.0, sit_hip_drop, 0.05)
			rots["Hips"] = _mq(-2.0, 0.0, 0.0)
			rots["Spine"] = _mq(2.0 + breath * 0.3, 0.0, 0.0)
			rots["Spine1"] = _mq(2.0 + breath * 0.5, 0.0, 0.0)
			rots["Spine2"] = _mq(1.0 + breath * 0.4, 0.0, 0.0)
			rots["Neck"] = _mq(1.0 + lp * 0.3, ly * 0.4, 0.0)
			rots["Head"] = _mq(1.0 + lp * 0.6, ly * 0.6, 0.0)
			rots["LeftUpLeg"] = _mq(-86.0, 5.0, -3.0)
			rots["RightUpLeg"] = _mq(-86.0, -5.0, 3.0)
			rots["LeftLeg"] = _mq(4.0, 3.0, 0.0)
			rots["RightLeg"] = _mq(4.0, -3.0, 0.0)
			rots["LeftFoot"] = _mq(0.0, 3.0, 0.0)
			rots["RightFoot"] = _mq(0.0, -3.0, 0.0)
			# Arme locker abwaerts & Unterarme entspannt auf den Oberschenkeln!
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.14, -0.92, 0.34))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.14, -0.92, 0.34))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(-0.24, -0.26, 0.93))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(0.24, -0.26, 0.93))
			rots["LeftHand"] = _aim("LeftHand", Vector3(-0.20, -0.32, 0.92))
			rots["RightHand"] = _aim("RightHand", Vector3(0.20, -0.32, 0.92))

		"Gruessen", "Wave", "Greet":
			var w := sin(t * 6.0) * 0.28
			rots["Spine1"] = _mq(breath * 0.5, -4.0, 0.0)
			rots["Spine2"] = _mq(breath * 0.4, -4.0, 0.0)
			rots["RightArm"] = _aim("RightArm", Vector3(-0.62, 0.52, 0.42))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(-0.18 + w, 0.94, 0.20))
			rots["RightHand"] = _aim("RightHand", Vector3(-0.12 + w * 1.15, 0.96, 0.16))
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.14, -0.98, 0.06))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(0.05, -0.94, 0.32))

		"Reden", "Talk":
			var g1 := sin(t * 2.4) * 0.14
			var g2 := cos(t * 2.0) * 0.10
			rots["RightArm"] = _aim("RightArm", Vector3(-0.18, -0.84, 0.50))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(0.24, -0.10 + g1, 0.96))
			rots["RightHand"] = _aim("RightHand", Vector3(0.20, -0.05 + g1, 0.96))
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.18, -0.88, 0.42))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(-0.20, -0.22 + g2, 0.94))
			rots["LeftHand"] = rots["LeftForeArm"]

		"Hocke", "Crouch":
			hips_offset = Vector3(0.0, -0.34, 0.0)
			rots["Hips"] = _mq(14.0, 0.0, 0.0)
			rots["Spine"] = _mq(18.0 + breath * 0.4, 0.0, 0.0)
			rots["Spine1"] = _mq(12.0, 0.0, 0.0)
			rots["Spine2"] = _mq(6.0, 0.0, 0.0)
			rots["Neck"] = _mq(-14.0 + lp * 0.3, ly * 0.4, 0.0)
			rots["Head"] = _mq(-12.0 + lp * 0.6, ly * 0.6, 0.0)
			rots["LeftUpLeg"] = _mq(-66.0, 8.0, -4.0)
			rots["RightUpLeg"] = _mq(-66.0, -8.0, 4.0)
			rots["LeftLeg"] = _mq(18.0, 4.0, 0.0)
			rots["RightLeg"] = _mq(18.0, -4.0, 0.0)
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.18, -0.78, 0.58))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.18, -0.78, 0.58))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(-0.14, -0.25, 0.95))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(0.14, -0.25, 0.95))
			rots["LeftHand"] = rots["LeftForeArm"]
			rots["RightHand"] = rots["RightForeArm"]

		"Springen", "Jump":
			hips_offset = Vector3(0.0, 0.08, 0.0)
			rots["Spine"] = _mq(8.0, 0.0, 0.0)
			rots["LeftUpLeg"] = _mq(-34.0, 2.0, -3.0)
			rots["RightUpLeg"] = _mq(-16.0, -2.0, 3.0)
			rots["LeftLeg"] = _mq(26.0, 0.0, 0.0)
			rots["RightLeg"] = _mq(16.0, 0.0, 0.0)
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.42, -0.58, 0.58))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.42, -0.58, 0.58))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(0.18, 0.35, 0.92))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(-0.18, 0.35, 0.92))
			rots["LeftHand"] = rots["LeftForeArm"]
			rots["RightHand"] = rots["RightForeArm"]

		"Brustschwimmen":
			var ph := t * 3.4
			var s := sin(ph)
			var c := cos(ph)
			rots["Hips"] = _mq(78.0, 0.0, 0.0)
			rots["Spine"] = _mq(72.0, 0.0, 0.0)
			rots["Spine1"] = _mq(66.0, 0.0, 0.0)
			rots["Spine2"] = _mq(60.0, 0.0, 0.0)
			rots["Neck"] = _mq(18.0, 0.0, 0.0)
			rots["Head"] = _mq(4.0, 0.0, 0.0)
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.35 + c * 0.45, -0.10, 0.85 - s * 0.25))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.35 - c * 0.45, -0.10, 0.85 - s * 0.25))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(0.15 + c * 0.35, -0.08, 0.92))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(-0.15 - c * 0.35, -0.08, 0.92))
			rots["LeftHand"] = rots["LeftForeArm"]
			rots["RightHand"] = rots["RightForeArm"]
			rots["LeftUpLeg"] = _mq(72.0 + s * 18.0, 0.0, -6.0)
			rots["RightUpLeg"] = _mq(72.0 - s * 18.0, 0.0, 6.0)
			rots["LeftLeg"] = _mq(86.0 + c * 18.0, 0.0, 0.0)
			rots["RightLeg"] = _mq(86.0 - c * 18.0, 0.0, 0.0)

		"Klettern":
			var ph := t * 4.5
			var s := sin(ph)
			rots["Spine"] = _mq(8.0, 0.0, s * 2.5)
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.18, 0.62 - s * 0.32, 0.72))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.18, 0.62 + s * 0.32, 0.72))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(0.06, 0.94, 0.32))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(-0.06, 0.94, 0.32))
			rots["LeftHand"] = rots["LeftForeArm"]
			rots["RightHand"] = rots["RightForeArm"]
			rots["LeftUpLeg"] = _mq(-38.0 + s * 24.0, 0.0, -2.0)
			rots["RightUpLeg"] = _mq(-38.0 - s * 24.0, 0.0, 2.0)
			rots["LeftLeg"] = _mq(14.0 + s * 18.0, 0.0, 0.0)
			rots["RightLeg"] = _mq(14.0 - s * 18.0, 0.0, 0.0)

		"Abbauen", "Axtschwung", "Schwertschwung", "Schwert_Kombo", "Schaufeln", "Work", "Attack":
			var ph := t * 6.8
			var swing := sin(ph) # -1 oben (Ausholen), +1 vorne/unten (Schlag)
			var twist := swing * 12.0
			rots["Spine"] = _mq(6.0 + swing * 6.0, -twist * 0.5, 0.0)
			rots["Spine1"] = _mq(4.0 + swing * 5.0, -twist * 0.7, 0.0)
			rots["Spine2"] = _mq(2.0 + swing * 4.0, -twist, 0.0)
			rots["RightArm"] = _aim("RightArm", Vector3(-0.22, 0.25 - swing * 0.78, 0.85))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(0.10, 0.55 - swing * 0.72, 0.76))
			rots["RightHand"] = rots["RightForeArm"]
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.18, -0.88, 0.38))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(-0.14, -0.58, 0.80))

		"Schildblock", "Guard":
			hips_offset.y = -0.06
			rots["Spine"] = _mq(6.0, 12.0, 0.0)
			rots["Spine1"] = _mq(4.0, 10.0, 0.0)
			rots["LeftUpLeg"] = _mq(-16.0, 4.0, -3.0)
			rots["RightUpLeg"] = _mq(12.0, -4.0, 3.0)
			rots["LeftLeg"] = _mq(10.0, 0.0, 0.0)
			rots["RightLeg"] = _mq(22.0, 0.0, 0.0)
			# Linker Schildarm schuetzend vor die Brust!
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.16, -0.45, 0.88))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(-0.82, 0.16, 0.54))
			rots["LeftHand"] = rots["LeftForeArm"]
			# Rechter Waffenarm kampfbereit eng am Koerper
			rots["RightArm"] = _aim("RightArm", Vector3(-0.24, -0.76, 0.58))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(0.14, -0.10, 0.98))
			rots["RightHand"] = rots["RightForeArm"]

		"Bogen_Schiessen":
			rots["Spine"] = _mq(2.0, 24.0, 0.0)
			rots["Spine1"] = _mq(1.0, 20.0, 0.0)
			rots["Spine2"] = _mq(0.0, 16.0, 0.0)
			rots["Neck"] = _mq(0.0, -24.0, 0.0)
			rots["Head"] = _mq(0.0, -32.0, 0.0)
			# Linker Bogenarm gerade nach vorn (+Z)
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.04, 0.06, 0.99))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(0.02, 0.06, 0.99))
			rots["LeftHand"] = rots["LeftForeArm"]
			# Rechter Zugarm zieht Sehne an die Wange
			rots["RightArm"] = _aim("RightArm", Vector3(-0.86, 0.14, -0.35))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(0.62, 0.06, 0.78))
			rots["RightHand"] = rots["RightForeArm"]

		"Tragen", "Carry":
			var ph := t * 4.5
			var s := sin(ph)
			rots["Spine"] = _mq(-4.0, 0.0, 0.0)
			# Beide Arme sauber nach vorn-unten, Unterarme waagerecht fuer die Holzkiste
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.16, -0.68, 0.71))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.16, -0.68, 0.71))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(-0.10, 0.06, 0.99))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(0.10, 0.06, 0.99))
			rots["LeftHand"] = rots["LeftForeArm"]
			rots["RightHand"] = rots["RightForeArm"]
			rots["LeftUpLeg"] = _mq(s * 22.0, 1.5, -1.0)
			rots["RightUpLeg"] = _mq(-s * 22.0, -1.5, 1.0)
			rots["LeftLeg"] = _mq(s * 22.0 + maxf(0.0, -cos(ph)) * 24.0, 0.0, 0.0)
			rots["RightLeg"] = _mq(-s * 22.0 + maxf(0.0, cos(ph)) * 24.0, 0.0, 0.0)

		"Laterne_Bedienen", "Lantern":
			rots["RightArm"] = _aim("RightArm", Vector3(-0.14, -0.10, 0.98))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(0.04, 0.72, 0.69))
			rots["RightHand"] = rots["RightForeArm"]
			rots["Head"] = _mq(-12.0, 0.0, 0.0)

		"Treffer":
			rots["Spine"] = _mq(-18.0, 6.0, 0.0)
			rots["Spine1"] = _mq(-14.0, 6.0, 0.0)
			rots["Head"] = _mq(-14.0, 8.0, 0.0)
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.45, -0.78, 0.40))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.45, -0.78, 0.40))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(0.20, -0.25, 0.94))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(-0.20, -0.25, 0.94))

		"Tod":
			hips_offset = Vector3(0.0, -0.88, 0.0)
			rots["Hips"] = _mq(-88.0, 0.0, 0.0)
			rots["Spine"] = _mq(-88.0, 0.0, 0.0)
			rots["Spine1"] = _mq(-88.0, 0.0, 0.0)
			rots["Spine2"] = _mq(-88.0, 0.0, 0.0)
			rots["Neck"] = _mq(-88.0, 8.0, 0.0)
			rots["Head"] = _mq(-88.0, 12.0, 0.0)
			rots["LeftUpLeg"] = _mq(-88.0, 0.0, -8.0)
			rots["RightUpLeg"] = _mq(-88.0, 0.0, 6.0)
			rots["LeftLeg"] = _mq(-88.0, 0.0, 0.0)
			rots["RightLeg"] = _mq(-88.0, 0.0, 0.0)
			rots["LeftArm"] = _aim("LeftArm", Vector3(0.55, 0.02, -0.82))
			rots["RightArm"] = _aim("RightArm", Vector3(-0.55, 0.02, -0.82))
			rots["LeftForeArm"] = _aim("LeftForeArm", Vector3(0.45, 0.02, -0.88))
			rots["RightForeArm"] = _aim("RightForeArm", Vector3(-0.45, 0.02, -0.88))

	return {"rots": rots, "hips_offset": hips_offset}


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	_ensure_bones(sk)

	var dt := get_process_delta_time()
	if dt <= 0.0 or dt > 0.25:
		dt = 0.016
	_time += dt * maxf(0.1, speed_scale)

	var target := _compute_target_pose(anim_state, _time + phase_offset)
	var tgt_rots: Dictionary = target["rots"]
	var tgt_hips_off: Vector3 = target.get("hips_offset", Vector3.ZERO)

	var blend_w := clampf(dt * 10.5, 0.08, 1.0)
	_cur_hips_offset = _cur_hips_offset.lerp(tgt_hips_off, blend_w)

	var global_pose: Dictionary = {}
	for bn in BONE_NAMES:
		var bi: int = int(_idx.get(bn, -1))
		if bi < 0:
			continue
		var tgt_q: Quaternion = tgt_rots.get(bn, Quaternion.IDENTITY)
		var sm_q: Quaternion = (_cur_rot.get(bn, Quaternion.IDENTITY) as Quaternion).slerp(tgt_q, blend_w)
		_cur_rot[bn] = sm_q

		var g_des: Quaternion = (sm_q * (_g_rest_rot[bn] as Quaternion)).normalized()
		global_pose[bn] = g_des

		var p_name: String = str(BONE_PARENT.get(bn, ""))
		var local_q: Quaternion
		if p_name.is_empty():
			local_q = g_des
		else:
			var p_g: Quaternion = global_pose.get(p_name, Quaternion.IDENTITY) as Quaternion
			local_q = (p_g.inverse() * g_des).normalized()

		sk.set_bone_pose_rotation(bi, local_q)
		if bn == "Hips":
			sk.set_bone_pose_position(bi, _hips_rest_pos + _cur_hips_offset)
