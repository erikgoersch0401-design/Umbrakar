class_name BirdWingModifier
extends SkeletonModifier3D

## Prozeduraler periodischer Fluegelschlag-Modifier fuer Voegel (Papagei) und
## Fluginsekten in Godot 4.8. Laeuft nach AnimationPlayer im SkeletonModifier3D-Pass
## und erzeugt realistischen Wechsel aus aktivem Fluegelschlag und kurzem Gleitflug
## statt starrem Drohnen-Schweben.

var flap_enabled: bool = true
var flap_freq_hz: float = 5.6
var max_inner_deg: float = 44.0
var max_outer_deg: float = 24.0
var phase_offset: float = 0.0
var glide_cycle_sec: float = 2.9
var active_flap_ratio: float = 0.72
var climb_boost: float = 0.0 # > 0 beim Hochziehen ueber Gebaeude -> durchgehendes Schlagen!

var _time_acc: float = 0.0
var _flap_phase: float = 0.0
var _cur_inner_deg: float = 0.0
var _cur_outer_deg: float = 0.0
var _is_gliding: bool = false
var _bones_cached: bool = false
var _wing_l_inner: int = -1
var _wing_l_outer: int = -1
var _wing_r_inner: int = -1
var _wing_r_outer: int = -1
var _tail_idx: int = -1


func _cache_bones(skel: Skeleton3D) -> void:
	_bones_cached = true
	_wing_l_inner = -1
	_wing_l_outer = -1
	_wing_r_inner = -1
	_wing_r_outer = -1
	_tail_idx = -1
	if skel == null:
		return
	for i in skel.get_bone_count():
		var bn := skel.get_bone_name(i)
		var low := bn.to_lower()
		if low == "wing_l_inner" or low == "wing_l":
			_wing_l_inner = i
		elif low == "wing_l_outer":
			_wing_l_outer = i
		elif low == "wing_r_inner" or low == "wing_r":
			_wing_r_inner = i
		elif low == "wing_r_outer":
			_wing_r_outer = i
		elif low == "tail":
			_tail_idx = i


func has_wing_bones() -> bool:
	var skel := get_skeleton()
	if skel != null and not _bones_cached:
		_cache_bones(skel)
	return _wing_l_inner >= 0 and _wing_r_inner >= 0


func step_flap_simulation(dt: float, speed_factor: float = 1.0) -> void:
	if not flap_enabled or dt <= 0.0:
		return
	_time_acc += dt
	var cycle_t := fposmod(_time_acc + phase_offset, glide_cycle_sec) / maxf(0.1, glide_cycle_sec)
	# Beim Steigflug ueber Haeuser/Kirchturm immer aktiv kraeftig schlagen!
	_is_gliding = (climb_boost <= 0.08) and (cycle_t > active_flap_ratio)
	var eff_freq := flap_freq_hz * clampf(speed_factor, 0.85, 1.45) * (1.22 if climb_boost > 0.08 else 1.0)
	var target_inner := 7.0
	var target_outer := -4.0
	if not _is_gliding:
		_flap_phase = fposmod(_flap_phase + dt * TAU * eff_freq, TAU * 64.0)
		var s_in := sin(_flap_phase)
		var s_out := sin(_flap_phase - 0.58)
		target_inner = s_in * max_inner_deg
		target_outer = s_out * max_outer_deg
	var blend_k := 1.0 - exp(-24.0 * dt)
	_cur_inner_deg = lerpf(_cur_inner_deg, target_inner, blend_k)
	_cur_outer_deg = lerpf(_cur_outer_deg, target_outer, blend_k)


func get_current_flap_angle_deg() -> float:
	return _cur_inner_deg


func is_gliding() -> bool:
	return _is_gliding


func get_vertical_beat_bob() -> float:
	if _is_gliding:
		return 0.0
	return -sin(_flap_phase) * 0.065


func _process_modification() -> void:
	var skel := get_skeleton()
	if skel == null or not flap_enabled:
		return
	if not _bones_cached:
		_cache_bones(skel)
	if _wing_l_inner < 0 and _wing_r_inner < 0:
		return
	# Exakte lokale Fluegelschlag-Achse aus papagei.glb & insekt_schmetterling.glb:
	# Links = +Y, Rechts = -Y (verifiziert ueber glTF-Rest-/Fly-Quaternionen!)
	var inner_rad := deg_to_rad(_cur_inner_deg)
	var outer_rad := deg_to_rad(_cur_outer_deg)
	if _wing_l_inner >= 0:
		var rest_li := skel.get_bone_rest(_wing_l_inner).basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(_wing_l_inner, rest_li * Quaternion(Vector3.UP, inner_rad))
	if _wing_l_outer >= 0:
		var rest_lo := skel.get_bone_rest(_wing_l_outer).basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(_wing_l_outer, rest_lo * Quaternion(Vector3.UP, outer_rad))
	if _wing_r_inner >= 0:
		var rest_ri := skel.get_bone_rest(_wing_r_inner).basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(_wing_r_inner, rest_ri * Quaternion(Vector3.UP, -inner_rad))
	if _wing_r_outer >= 0:
		var rest_ro := skel.get_bone_rest(_wing_r_outer).basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(_wing_r_outer, rest_ro * Quaternion(Vector3.UP, -outer_rad))
	if _tail_idx >= 0:
		var rest_t := skel.get_bone_rest(_tail_idx).basis.get_rotation_quaternion()
		var tail_pitch := deg_to_rad(-_cur_inner_deg * 0.14)
		skel.set_bone_pose_rotation(_tail_idx, rest_t * Quaternion(Vector3.RIGHT, tail_pitch))
