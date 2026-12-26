class_name BuildingDoor
extends Node3D

## Interaktive Gebaeude-Tuer (mit E-Taste oeffnen/schliessen, v0.47.0).
## Unterstuetzt einfluegelige Holztueren (Bauer, Schmied, Zauberer, Iglu, Fischerhuette)
## sowie zweifluegelige Fluegeltueren (Kirche / Heiligtum).
## Beim Oeffnen werden alle Tuer-Collider sofort deaktiviert, damit der Spieler
## niemals im Tuerschwenkbereich haengen bleibt.

var door_label: String = "Tür"
var is_open: bool = false
var double_leaf: bool = false
var open_angle_deg: float = 98.0

var _cur_angle_deg: float = 0.0
var _target_angle_deg: float = 0.0
var _door_width: float = 1.2
var _door_height: float = 2.1
var _pivot_left: Node3D = null
var _pivot_right: Node3D = null
var _col_shapes: Array[CollisionShape3D] = []


func setup(
	p_label: String,
	width: float,
	height: float,
	p_double_leaf: bool = false,
	p_open_angle_deg: float = 98.0,
	style: Dictionary = {}
) -> void:
	for ch in get_children():
		ch.queue_free()
	_col_shapes.clear()
	_pivot_left = null
	_pivot_right = null

	door_label = p_label
	_door_width = maxf(0.75, width)
	_door_height = maxf(1.60, height)
	double_leaf = p_double_leaf
	open_angle_deg = p_open_angle_deg
	is_open = false
	_cur_angle_deg = 0.0
	_target_angle_deg = 0.0

	var base_wood: Color = style.get("hut_wood", Color(0.32, 0.21, 0.13))
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = base_wood.darkened(0.14)
	wood_mat.roughness = 0.88

	var brace_mat := StandardMaterial3D.new()
	brace_mat.albedo_color = base_wood.darkened(0.30)
	brace_mat.roughness = 0.90

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.18, 0.20, 0.23)
	iron_mat.metallic = 0.78
	iron_mat.roughness = 0.42

	var handle_mat := StandardMaterial3D.new()
	handle_mat.albedo_color = Color(0.78, 0.62, 0.30)
	handle_mat.metallic = 0.85
	handle_mat.roughness = 0.32

	if double_leaf:
		var leaf_w := _door_width * 0.5 - 0.015
		_pivot_left = Node3D.new()
		_pivot_left.name = "PivotLeft"
		_pivot_left.position = Vector3(-_door_width * 0.5, 0.0, 0.0)
		add_child(_pivot_left)
		_build_leaf(_pivot_left, leaf_w, _door_height, 1.0, wood_mat, brace_mat, iron_mat, handle_mat)

		_pivot_right = Node3D.new()
		_pivot_right.name = "PivotRight"
		_pivot_right.position = Vector3(_door_width * 0.5, 0.0, 0.0)
		add_child(_pivot_right)
		_build_leaf(_pivot_right, leaf_w, _door_height, -1.0, wood_mat, brace_mat, iron_mat, handle_mat)
	else:
		_pivot_left = Node3D.new()
		_pivot_left.name = "PivotLeft"
		_pivot_left.position = Vector3(-_door_width * 0.5, 0.0, 0.0)
		add_child(_pivot_left)
		_build_leaf(_pivot_left, _door_width - 0.02, _door_height, 1.0, wood_mat, brace_mat, iron_mat, handle_mat)


func _build_leaf(
	pivot: Node3D,
	leaf_w: float,
	leaf_h: float,
	dir_sign: float,
	wood_mat: Material,
	brace_mat: Material,
	iron_mat: Material,
	handle_mat: Material
) -> void:
	var thick := 0.09
	var cx := dir_sign * (leaf_w * 0.5)
	var cy := leaf_h * 0.5

	# Haupt-Holzblatt
	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(leaf_w, leaf_h, thick)
	panel.mesh = pm
	panel.material_override = wood_mat
	panel.position = Vector3(cx, cy, 0.0)
	pivot.add_child(panel)

	# Senkrechte Bohlen-Fugen (optische Tiefe)
	var plank_cnt := maxi(2, int(round(leaf_w / 0.24)))
	for i in range(1, plank_cnt):
		var px := dir_sign * (leaf_w * (float(i) / float(plank_cnt)))
		var seam := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.018, leaf_h - 0.06, thick + 0.012)
		seam.mesh = sm
		seam.material_override = brace_mat
		seam.position = Vector3(px, cy, 0.0)
		pivot.add_child(seam)

	# Obere & untere Querstreben + Scharnierbaender
	for ry in [leaf_h * 0.20, leaf_h * 0.80]:
		var brace := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(leaf_w - 0.06, 0.11, thick + 0.025)
		brace.mesh = bm
		brace.material_override = brace_mat
		brace.position = Vector3(cx, ry, 0.0)
		pivot.add_child(brace)

		var hinge := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(minf(0.32, leaf_w * 0.42), 0.055, thick + 0.04)
		hinge.mesh = hm
		hinge.material_override = iron_mat
		hinge.position = Vector3(dir_sign * minf(0.18, leaf_w * 0.22), ry, 0.0)
		pivot.add_child(hinge)

	# Tuergriff / Klinke innen & aussen
	var hx := dir_sign * maxf(0.14, leaf_w - 0.14)
	var hy := minf(1.02, leaf_h * 0.49)
	for hz_s in [-1.0, 1.0]:
		var knob := MeshInstance3D.new()
		var km := BoxMesh.new()
		km.size = Vector3(0.11, 0.045, 0.06)
		knob.mesh = km
		knob.material_override = handle_mat
		knob.position = Vector3(hx, hy, hz_s * (thick * 0.5 + 0.035))
		pivot.add_child(knob)

	# Kollisionskoerper (bei geoeffneter Tuer sofort disabled!)
	var sb := StaticBody3D.new()
	sb.name = "DoorCollider"
	sb.position = Vector3(cx, cy, 0.0)
	sb.collision_layer = 1
	sb.set_meta("village_structure", true)
	sb.set_meta("structure_label", door_label)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(leaf_w, leaf_h, thick + 0.02)
	cs.shape = bs
	sb.add_child(cs)
	pivot.add_child(sb)
	_col_shapes.append(cs)


func toggle() -> bool:
	is_open = not is_open
	_target_angle_deg = open_angle_deg if is_open else 0.0
	for cs in _col_shapes:
		if cs != null and is_instance_valid(cs):
			cs.disabled = is_open
	return is_open


func set_open_immediate(opened: bool) -> void:
	is_open = opened
	_target_angle_deg = open_angle_deg if is_open else 0.0
	_cur_angle_deg = _target_angle_deg
	_apply_rotation()
	for cs in _col_shapes:
		if cs != null and is_instance_valid(cs):
			cs.disabled = is_open


func step_animation(delta: float) -> void:
	if is_equal_approx(_cur_angle_deg, _target_angle_deg):
		return
	_cur_angle_deg = move_toward(_cur_angle_deg, _target_angle_deg, 260.0 * delta)
	_apply_rotation()


func _apply_rotation() -> void:
	if _pivot_left != null and is_instance_valid(_pivot_left):
		_pivot_left.rotation_degrees.y = _cur_angle_deg
	if _pivot_right != null and is_instance_valid(_pivot_right):
		_pivot_right.rotation_degrees.y = -_cur_angle_deg


func get_interact_world_pos() -> Vector3:
	if is_inside_tree():
		return to_global(Vector3(0.0, _door_height * 0.5, 0.0))
	return global_position + Vector3(0.0, _door_height * 0.5, 0.0)
