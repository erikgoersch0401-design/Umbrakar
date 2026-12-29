class_name BuildingDoor
extends Node3D

## Interaktive Gebaeude-Tuer (mit E-Taste oeffnen/schliessen, v0.47.0).
## Unterstuetzt einfluegelige Holztueren (Bauer, Schmied, Zauberer, Iglu, Fischerhuette)
## sowie zweifluegelige Fluegeltueren (Kirche / Heiligtum).
## Beim Oeffnen werden alle Tuer-Collider sofort deaktiviert, damit der Spieler
## niemals im Tuerschwenkbereich haengen bleibt.

signal state_changed(opened: bool)

var door_label: String = "Tür"
var is_open: bool = false
var double_leaf: bool = false
var open_angle_deg: float = 98.0
var front_only: bool = false
var max_front_dist: float = 2.8
var max_side_offset: float = 1.45

var _cur_angle_deg: float = 0.0
var _target_angle_deg: float = 0.0
var _door_width: float = 1.2
var _door_height: float = 2.1
var _is_metal: bool = false
var _pivot_left: Node3D = null
var _pivot_right: Node3D = null
var _col_shapes: Array[CollisionShape3D] = []


static var _door_pbr_cache: Dictionary = {}


static func _get_door_pbr(key: String, diff_p: String, nor_p: String, rough_p: String, tint: Color, metal: float, rough_v: float, tri_scale: float = 0.65) -> StandardMaterial3D:
	if _door_pbr_cache.has(key):
		return _door_pbr_cache[key]
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(diff_p):
		m.albedo_texture = ResourceLoader.load(diff_p) as Texture2D
	m.albedo_color = tint
	if ResourceLoader.exists(nor_p):
		m.normal_enabled = true
		m.normal_texture = ResourceLoader.load(nor_p) as Texture2D
	if ResourceLoader.exists(rough_p):
		m.roughness_texture = ResourceLoader.load(rough_p) as Texture2D
	m.metallic = metal
	m.roughness = rough_v
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * tri_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_door_pbr_cache[key] = m
	return m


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
	_door_height = maxf(1.05, height)
	double_leaf = p_double_leaf
	open_angle_deg = p_open_angle_deg
	is_open = false
	_cur_angle_deg = 0.0
	_target_angle_deg = 0.0

	var is_metal := bool(style.get("is_metal", false))
	_is_metal = is_metal
	var base_wood: Color = style.get("hut_wood", Color(0.72, 0.56, 0.42))
	var style_key := str(style.get("key", "default")) + ("_m" if is_metal else "_w")
	var wood_mat: StandardMaterial3D
	var brace_mat: StandardMaterial3D
	if is_metal:
		var metal_tint: Color = style.get("wood", Color(0.55, 0.59, 0.64)).lerp(Color.WHITE, 0.42)
		wood_mat = _get_door_pbr("panel_" + style_key,
			"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_diff.jpg",
			"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_nor.jpg",
			"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_rough.png",
			metal_tint, 0.72, 0.48, 0.75)
		brace_mat = _get_door_pbr("brace_" + style_key,
			"res://assets/models/structures/schiene_gerade_iron_rail_rust_diff.jpg",
			"res://assets/models/structures/schiene_gerade_iron_rail_rust_nor.jpg",
			"res://assets/models/structures/schiene_gerade_iron_rail_rust_rough.png",
			Color(0.78, 0.74, 0.70), 0.60, 0.58, 0.90)
	else:
		var plank_tint := base_wood.lerp(Color.WHITE, 0.46)
		wood_mat = _get_door_pbr("panel_" + style_key,
			"res://assets/models/buildings/haus_schmied_wood_planks_floor_diff.jpg",
			"res://assets/models/buildings/haus_schmied_wood_planks_floor_nor.jpg",
			"res://assets/models/buildings/haus_schmied_wood_planks_floor_rough.png",
			plank_tint, 0.0, 0.88, 0.85)
		brace_mat = _get_door_pbr("brace_" + style_key,
			"res://assets/models/structures/schacht_eingang_timber_oak_beam_diff.jpg",
			"res://assets/models/structures/schacht_eingang_timber_oak_beam_nor.jpg",
			"res://assets/models/structures/schacht_eingang_timber_oak_beam_rough.png",
			plank_tint.darkened(0.22), 0.0, 0.90, 0.85)

	var iron_mat := _get_door_pbr("iron_hinge",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_diff.jpg",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_nor.jpg",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_rough.png",
		Color(0.62, 0.64, 0.68), 0.76, 0.46, 1.1)

	var handle_mat := _get_door_pbr("brass_handle",
		"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_diff.jpg",
		"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_nor.jpg",
		"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_rough.png",
		Color(0.95, 0.84, 0.56), 0.85, 0.34, 1.5)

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
	ModularBuildingSystem.make_breakable_part(
		self,
		sb,
		door_label,
		6 if _is_metal else 3,
		"eisen" if _is_metal else "holzbretter",
		2
	)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(leaf_w, leaf_h, thick + 0.02)
	cs.shape = bs
	sb.add_child(cs)
	pivot.add_child(sb)
	_col_shapes.append(cs)


func bake_visual_batches() -> void:
	if _pivot_left != null and is_instance_valid(_pivot_left):
		ModularBuildingSystem.bake_static_visual_batches(_pivot_left, [], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	if _pivot_right != null and is_instance_valid(_pivot_right):
		ModularBuildingSystem.bake_static_visual_batches(_pivot_right, [], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func toggle() -> bool:
	is_open = not is_open
	_target_angle_deg = open_angle_deg if is_open else 0.0
	for cs in _col_shapes:
		if cs != null and is_instance_valid(cs):
			cs.disabled = is_open
	state_changed.emit(is_open)
	return is_open


func set_open_immediate(opened: bool) -> void:
	is_open = opened
	_target_angle_deg = open_angle_deg if is_open else 0.0
	_cur_angle_deg = _target_angle_deg
	_apply_rotation()
	for cs in _col_shapes:
		if cs != null and is_instance_valid(cs):
			cs.disabled = is_open
	state_changed.emit(is_open)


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


func can_interact_from(
	world_pos: Vector3,
	max_dist: float = 3.6,
	cam_origin: Vector3 = Vector3.ZERO,
	cam_forward: Vector3 = Vector3.ZERO
) -> bool:
	var ipos := get_interact_world_pos()
	if ipos.distance_to(world_pos) > max_dist:
		return false
	if front_only:
		var lp := to_local(world_pos) if is_inside_tree() else (world_pos - position)
		if not (lp.z >= -0.05 and lp.z <= max_front_dist and absf(lp.x) <= max_side_offset and lp.y >= -0.8 and lp.y <= _door_height + 0.8):
			return false
	# Blickrichtungs-Pruefung (v0.56.0): Tuer nur ansprechbar, wenn Fadenkreuz direkt auf die Tuer zeigt!
	if cam_forward.length_squared() > 0.01:
		var c_dir := cam_forward.normalized()
		var origin := cam_origin if cam_origin != Vector3.ZERO else (world_pos + Vector3(0.0, 1.55, 0.0))
		# Pruefe 3 Punkte entlang der Tuerhoehe (unten, mitte, oben), damit man sowohl oben als auch unten anvisieren kann
		var best_dot := -1.0
		var best_target := ipos
		for frac in [0.28, 0.52, 0.78]:
			var tp := to_global(Vector3(0.0, _door_height * float(frac), 0.0)) if is_inside_tree() else (global_position + Vector3(0.0, _door_height * float(frac), 0.0))
			var to_tp := tp - origin
			var d_tp := to_tp.length()
			if d_tp > 0.05:
				var dt := c_dir.dot(to_tp / d_tp)
				if dt > best_dot:
					best_dot = dt
					best_target = tp
		# Strenger Blickkegel (~31 Grad): beim Blick auf Bett, Fenster, Schrank oder Altar wird KEINE Tuer mehr angeboten!
		if best_dot < 0.855:
			return false
		# Sichtlinien-Check: keine fremde Wand oder Moebelstueck darf zwischen Kamera und Tuer stehen
		if is_inside_tree() and get_world_3d() != null:
			var space := get_world_3d().direct_space_state
			if space != null:
				var q := PhysicsRayQueryParameters3D.create(origin, best_target)
				q.collision_mask = 1
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					var h_col: Variant = hit.get("collider", null)
					var is_self_door: bool = (h_col is Node and (h_col == self or is_ancestor_of(h_col as Node)))
					if not is_self_door:
						var h_pos: Vector3 = hit.get("position", best_target)
						if origin.distance_to(h_pos) + 0.42 < origin.distance_to(best_target):
							return false
	return true


func get_interact_world_pos() -> Vector3:
	if is_inside_tree():
		return to_global(Vector3(0.0, _door_height * 0.5, 0.0))
	return global_position + Vector3(0.0, _door_height * 0.5, 0.0)
