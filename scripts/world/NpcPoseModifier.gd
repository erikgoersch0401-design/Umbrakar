class_name NpcPoseModifier
extends SkeletonModifier3D

## Prozeduraler Skelett-Modifier fuer ruhige, natuerliche Dorfbewohner-Posen (Godot 4.8).
## Laeuft streng NACH dem AnimationPlayer und VOR HandGripModifier / BoneAttachment3D.
## Steuert bewusst NUR Wirbelsaeule (Spine1/Spine2), Hals (Neck) und Kopf (Head),
## damit die gebackenen Mixamo-Arm- und Bein-Animationen (Idle, Walk_Run, Gruessen,
## Sitzen) unveraendert sauber und ohne T-Pose / falsche Armwinkel bleiben!
## - "calm_idle": Ueberschreibt die nervoese Links-/Rechts-Kopfanimation der Meshy-Vorlage
##   vollstaendig mit ruhigem Blick nach vorn und sanfter Atmung.
## - "calm_walk": Laesst den Gehzyklus unangetastet, haelt Hals & Kopf ruhig nach vorn.
## - "greet": Behaelt den freundlichen Wink-Arm bei und haelt Kopf/Hals ruhig nach vorn.
## - "sit": Behaelt die gebackene Sitzen-Pose (Huefte, Beine, Arme) unangetastet und
##   stabilisiert Kopf/Hals ruhig mit sanfter Atmung.
## - "passthrough": Gibt die gebackene Animation unveraendert durch (Arbeit, Kampf, Tragen, Schlaf).

@export var pose_mode: String = "calm_idle"
@export var phase_offset: float = 0.0
@export var look_yaw: float = 0.0

var _init_skel_id: int = 0
var _time: float = 0.0

var _spine1_idx: int = -1
var _spine2_idx: int = -1
var _neck_idx: int = -1
var _head_idx: int = -1

var _rest_rot: Dictionary = {}
var _bones_ready: bool = false


func _resolve_bone(sk: Skeleton3D, base_name: String) -> int:
	for cand in ["mixamorig_" + base_name, "mixamorig:" + base_name, base_name]:
		var idx := sk.find_bone(cand)
		if idx >= 0:
			_rest_rot[idx] = sk.get_bone_rest(idx).basis.get_rotation_quaternion()
			return idx
	return -1


func _ensure_bones(sk: Skeleton3D) -> void:
	var sid := sk.get_instance_id()
	if _bones_ready and _init_skel_id == sid:
		return
	_init_skel_id = sid
	_rest_rot.clear()
	_spine1_idx = _resolve_bone(sk, "Spine1")
	_spine2_idx = _resolve_bone(sk, "Spine2")
	_neck_idx = _resolve_bone(sk, "Neck")
	_head_idx = _resolve_bone(sk, "Head")
	_bones_ready = true


func _blend_to_rest_euler(sk: Skeleton3D, idx: int, euler_deg: Vector3, weight: float) -> void:
	if idx < 0 or not _rest_rot.has(idx):
		return
	var rest_q: Quaternion = _rest_rot[idx]
	var delta_q := Quaternion.from_euler(Vector3(
		deg_to_rad(euler_deg.x),
		deg_to_rad(euler_deg.y),
		deg_to_rad(euler_deg.z)
	))
	var target_q := rest_q * delta_q
	var cur_q := sk.get_bone_pose_rotation(idx)
	sk.set_bone_pose_rotation(idx, cur_q.slerp(target_q, clampf(weight, 0.0, 1.0)))


func _process_modification() -> void:
	if pose_mode == "passthrough" or pose_mode == "":
		return
	var sk := get_skeleton()
	if sk == null:
		return
	_ensure_bones(sk)
	var dt := get_process_delta_time()
	if dt <= 0.0 or dt > 0.25:
		dt = 0.016
	_time += dt

	var breath := sin(_time * 1.7 + phase_offset) * 1.4
	var clamped_yaw_deg := rad_to_deg(clampf(look_yaw, -0.35, 0.35))

	match pose_mode:
		"calm_idle":
			# Ruhige Atmung auf Spine1/Spine2; Hals & Kopf ruhig nach vorn (kein aengstliches Umschauen!)
			_blend_to_rest_euler(sk, _spine1_idx, Vector3(breath, 0.0, 0.0), 0.55)
			_blend_to_rest_euler(sk, _spine2_idx, Vector3(breath * 0.7, 0.0, 0.0), 0.55)
			_blend_to_rest_euler(sk, _neck_idx, Vector3(-breath * 0.35, clamped_yaw_deg * 0.4, 0.0), 0.96)
			_blend_to_rest_euler(sk, _head_idx, Vector3(-breath * 0.25, clamped_yaw_deg * 0.6, 0.0), 0.96)
		"calm_walk":
			# Gehzyklus der Beine & Arme bleibt 100% erhalten; nur Hals & Kopf ruhig nach vorn stabilisieren
			var walk_bob := sin(_time * 6.0 + phase_offset) * 0.9
			_blend_to_rest_euler(sk, _neck_idx, Vector3(walk_bob * 0.4, clamped_yaw_deg * 0.35, 0.0), 0.92)
			_blend_to_rest_euler(sk, _head_idx, Vector3(walk_bob * 0.45, clamped_yaw_deg * 0.55, 0.0), 0.92)
		"greet":
			# Wink-Arme bleiben erhalten; Kopf/Hals ruhig und freundlich nach vorn gerichtet
			_blend_to_rest_euler(sk, _spine1_idx, Vector3(breath * 0.7, 0.0, 0.0), 0.40)
			_blend_to_rest_euler(sk, _neck_idx, Vector3(0.0, clamped_yaw_deg * 0.4, 0.0), 0.92)
			_blend_to_rest_euler(sk, _head_idx, Vector3(-1.2, clamped_yaw_deg * 0.6, 0.0), 0.94)
		"sit":
			# Gebackene Sitzen-Animation (Beine, Huefte, Arme) bleibt 100% erhalten; nur ruhiger Kopf/Hals & Atmung
			_blend_to_rest_euler(sk, _spine1_idx, Vector3(breath * 0.8, 0.0, 0.0), 0.35)
			_blend_to_rest_euler(sk, _spine2_idx, Vector3(breath * 0.5, 0.0, 0.0), 0.35)
			_blend_to_rest_euler(sk, _neck_idx, Vector3(1.5, clamped_yaw_deg * 0.4, 0.0), 0.94)
			_blend_to_rest_euler(sk, _head_idx, Vector3(1.5, clamped_yaw_deg * 0.6, 0.0), 0.94)
