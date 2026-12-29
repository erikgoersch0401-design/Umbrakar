class_name EquippedToolRig
extends Node3D

## Sichtbares ausgeruestetes 3D-Werkzeug / Waffe / Verbrauchsitem in 1st-Person (Viewmodel mit
## gegriffener Hand/Arm) und 3rd-Person (BoneAttachment3D an RightHand/LeftHand mit 30-Knochen-
## HandGripModifier). Unterstuetzt alle 12 Item-Kategorien (Fackel, Spitzhacke, Axt, Streitaxt,
## Schaufel, Schwert, Speer, Kriegshammer, Dolch, Schild, Bogen, Verbrauchsitems) fuer rechte
## und linke Hand inkl. ruhigem Slot-Uebergang, aktivem Schildblock & 3-Phasen-Schwung.

const FP_ARM_GRIP_PATH := "res://assets/models/tools/fp_arm_grip_right.glb"
const FP_ARM_OPEN_PATH := "res://assets/models/tools/fp_arm_open_right.glb"
const TP_FIST_WRAP_PATH := "res://assets/models/tools/tp_fist_wrap_right.glb"
const FP_ARM_GRIP_LEFT_PATH := "res://assets/models/tools/fp_arm_grip_left.glb"
const FP_ARM_OPEN_LEFT_PATH := "res://assets/models/tools/fp_arm_open_left.glb"
const TP_FIST_WRAP_LEFT_PATH := "res://assets/models/tools/tp_fist_wrap_left.glb"

const SHIELD_GRIP_LOCAL := Vector3(0.0, 0.0, -0.046)

var _current_item_id: String = "__uninitialized__"
var _current_category: String = "hand"
var _rig_pivot: Node3D = null
var _model_root: Node3D = null
var _consumable_root: Node3D = null
var _arm_root: Node3D = null
var _torch_light: OmniLight3D = null
var _is_viewmodel: bool = true
var _is_left_hand: bool = false
var _use_skeletal_fist: bool = false
var _swing_timer: float = 0.0
var _swing_duration: float = 0.34
var _base_pos := Vector3.ZERO
var _base_rot := Vector3.ZERO
var _base_basis := Basis.IDENTITY
var _fp_item_pos_offset := Vector3.ZERO
var _fp_item_rot_offset := Vector3.ZERO
var _fp_block_pos_offset := Vector3.ZERO
var _fp_block_rot_offset := Vector3.ZERO
var _is_blocking: bool = false
var _block_weight: float = 0.0
var _equip_blend: float = 1.0
var _bob_phase: float = 0.0
var _move_speed: float = 0.0
var _move_speed_smooth: float = 0.0
var _is_sprinting: bool = false
var _is_crouching: bool = false
var _is_grounded: bool = true
var _crouch_blend: float = 0.0
var _sprint_blend: float = 0.0
var _model_cache: Dictionary = {}

static var _consumable_mesh_cache: Dictionary = {}
static var _consumable_mat_cache: Dictionary = {}


static func resolve_item_category(item_id: String) -> String:
	if item_id.is_empty():
		return "hand"
	var tcat := ItemCatalog.get_tool_category(item_id)
	if tcat != "hand":
		return tcat
	if ItemCatalog.is_consumable(item_id):
		return "consumable"
	var low := item_id.to_lower()
	if low.contains("bogen") or low.contains("bow"):
		return "bow"
	return "hand"


## Zentrale, deterministische Griff- & Ausrichtungs-Tabelle fuer alle 12 Kategorien (R & L, 3rd & 1st Person).
static func get_grip_profile(item_id: String, is_viewmodel: bool, is_left_hand: bool) -> Dictionary:
	var cat := resolve_item_category(item_id)
	var side := -1.0 if is_left_hand else 1.0
	var is_wood_spear := (item_id == "holzspeer")
	var is_tool_axe := (item_id == "steinaxt" or item_id == "eisenaxt")

	var prof := {
		"category": cat,
		"pos": Vector3.ZERO,
		"rot_deg": Vector3.ZERO,
		"scale": 1.0,
		"grip_profile": "tight",
		"carry_mode": "weapon",
		"fp_arm_scale": Vector3.ONE,
		"fp_pos_off": Vector3.ZERO,
		"fp_rot_off": Vector3.ZERO,
		"fp_block_pos": Vector3(0.0, 0.0, 0.0),
		"fp_block_rot": Vector3(0.0, 0.0, 0.0),
	}

	match cat:
		"torch":
			prof["grip_profile"] = "shaft"
			prof["carry_mode"] = "torch"
			if is_viewmodel:
				prof["pos"] = Vector3(0.0, -0.02, 0.0)
				prof["scale"] = 0.96
				prof["fp_pos_off"] = Vector3(0.02 * side, -0.03, -0.02)
				prof["fp_rot_off"] = Vector3(-0.08, 0.0, -0.06 * side)
			else:
				prof["pos"] = Vector3(0.0, 0.04, 0.0)
				prof["scale"] = 0.96
		"pickaxe":
			prof["grip_profile"] = "shaft"
			prof["carry_mode"] = "weapon"
			if is_viewmodel:
				prof["pos"] = Vector3(0.0, 0.04, 0.0)
				prof["scale"] = 0.94
				prof["fp_pos_off"] = Vector3(0.01 * side, -0.02, -0.02)
				prof["fp_rot_off"] = Vector3(-0.06, 0.0, -0.04 * side)
			else:
				# Schaftende klar aus Unterarm/Handgelenk herausgeschoben; Spitzhacken-Kopf liegt entlang +/-Z
				prof["pos"] = Vector3(0.0, 0.08, 0.0)
				prof["scale"] = 0.96
		"axe":
			prof["grip_profile"] = "shaft"
			prof["carry_mode"] = "weapon"
			prof["fp_arm_scale"] = Vector3(0.94, 0.98, 0.94)
			if is_viewmodel:
				# Im Viewmodel zeigt -Z nach vorn -> Axt-/Streitaxt-Schneide (im GLB auf -Z) zeigt sauber nach vorn!
				prof["pos"] = Vector3(0.0, 0.02 if is_tool_axe else 0.00, 0.0)
				prof["scale"] = 0.94
				prof["fp_pos_off"] = Vector3(0.01 * side, -0.02, -0.01)
				prof["fp_rot_off"] = Vector3(-0.05, 0.0, -0.04 * side)
			else:
				# 3rd-Person: +Z_tool zeigt ueber die Knoechel nach vorn -> 180°-Y-Drehung bringt die -Z-Schneide strikt nach vorn!
				prof["pos"] = Vector3(0.0, 0.06 if is_tool_axe else 0.02, 0.0)
				prof["rot_deg"] = Vector3(0.0, 180.0, 0.0)
				prof["scale"] = 0.96
		"shovel":
			prof["grip_profile"] = "shaft"
			prof["carry_mode"] = "weapon"
			if is_viewmodel:
				prof["pos"] = Vector3(0.0, 0.06, 0.0)
				prof["scale"] = 0.90
				prof["fp_pos_off"] = Vector3(0.02 * side, -0.03, -0.02)
				prof["fp_rot_off"] = Vector3(-0.08, 0.0, -0.04 * side)
			else:
				# Schaufelblatt quer, langes Griffende (-0.43 m) nach vorn versetzt -> kein Arm-Clipping
				prof["pos"] = Vector3(0.0, 0.10, 0.0)
				prof["scale"] = 0.94
		"sword":
			prof["grip_profile"] = "tight"
			prof["carry_mode"] = "weapon"
			prof["fp_arm_scale"] = Vector3(0.92, 0.97, 0.92)
			if is_viewmodel:
				prof["pos"] = Vector3(0.0, 0.012, 0.0)
				prof["scale"] = 0.96
				prof["fp_pos_off"] = Vector3(0.01 * side, -0.01, -0.01)
			else:
				# Parierstange buendig direkt an Zeigefinger & Daumen ohne Griff-Luecke
				prof["pos"] = Vector3(0.0, -0.026, 0.0)
				prof["scale"] = 1.00
		"dagger":
			prof["grip_profile"] = "tight"
			prof["carry_mode"] = "weapon"
			prof["fp_arm_scale"] = Vector3(0.90, 0.96, 0.90)
			if is_viewmodel:
				prof["pos"] = Vector3(0.0, 0.018, 0.0)
				prof["scale"] = 1.00
				prof["fp_pos_off"] = Vector3(-0.01 * side, -0.01, 0.02)
				prof["fp_rot_off"] = Vector3(-0.10, 0.08 * side, 0.0)
			else:
				prof["pos"] = Vector3(0.0, -0.018, 0.0)
				prof["scale"] = 1.00
		"warhammer":
			prof["grip_profile"] = "shaft"
			prof["carry_mode"] = "weapon"
			prof["fp_arm_scale"] = Vector3(0.93, 0.98, 0.93)
			if is_viewmodel:
				prof["pos"] = Vector3(0.0, 0.02, 0.0)
				prof["scale"] = 0.92
				prof["fp_pos_off"] = Vector3(0.02 * side, -0.03, -0.02)
				prof["fp_rot_off"] = Vector3(-0.06, 0.0, -0.04 * side)
			else:
				prof["pos"] = Vector3(0.0, 0.03, 0.0)
				prof["scale"] = 0.96
		"spear":
			prof["grip_profile"] = "shaft"
			prof["carry_mode"] = "polearm"
			prof["fp_arm_scale"] = Vector3(0.92, 0.97, 0.92)
			if is_viewmodel:
				prof["pos"] = Vector3(0.0, 0.14 if is_wood_spear else 0.05, 0.0)
				prof["scale"] = 0.88
				prof["fp_pos_off"] = Vector3(0.03 * side, -0.05, -0.04)
				prof["fp_rot_off"] = Vector3(-0.22, -0.06 * side, -0.06 * side)
			else:
				# Schwerpunkt nach vorn verschoben + leichte Auswaerts-Neigung gegen Brust-/Schulter-Durchstich
				prof["pos"] = Vector3(0.0, 0.18 if is_wood_spear else 0.06, 0.0)
				prof["rot_deg"] = Vector3(0.0, 0.0, 6.0 if is_left_hand else -6.0)
				prof["scale"] = 0.95
		"club":
			prof["grip_profile"] = "shaft"
			prof["carry_mode"] = "weapon"
			if is_viewmodel:
				prof["pos"] = Vector3(0.0, 0.04, 0.0)
				prof["scale"] = 0.95
			else:
				prof["pos"] = Vector3(0.0, 0.06, 0.0)
				prof["scale"] = 0.95
		"shield":
			prof["grip_profile"] = "tight"
			prof["carry_mode"] = "shield"
			prof["fp_arm_scale"] = Vector3(0.92, 0.97, 0.92)
			if is_viewmodel:
				# 1st-Person: Schild ruht sauber am aeusseren Bildrand (kein Hotbar-Ueberlapp),
				# und schwenkt bei RMB-Blocken geschmeidig schuetzend vor das Sichtfeld!
				prof["scale"] = 0.68
				prof["rot_deg"] = Vector3(-4.0, 112.0 if is_left_hand else -112.0, 6.0 if is_left_hand else -6.0)
				prof["fp_pos_off"] = Vector3(0.04 * side, -0.01, -0.04)
				prof["fp_rot_off"] = Vector3(0.04, -0.10 * side, 0.06 * side)
				prof["fp_block_pos"] = Vector3(-0.18 * side, 0.12, 0.08)
				prof["fp_block_rot"] = Vector3(0.06, 0.42 * side, -0.14 * side)
			else:
				prof["scale"] = 0.94
		"bow":
			prof["grip_profile"] = "bow"
			prof["carry_mode"] = "bow"
			prof["fp_arm_scale"] = Vector3(0.94, 0.98, 0.94)
			if is_viewmodel:
				prof["pos"] = Vector3(0.0, 0.0, -0.02)
				prof["scale"] = 0.92
				prof["fp_pos_off"] = Vector3(-0.02 * side, 0.02, -0.04)
				prof["fp_rot_off"] = Vector3(0.0, 0.10 * side, 0.12 * side)
			else:
				prof["pos"] = Vector3(0.0, 0.0, 0.02)
				prof["scale"] = 0.96
		"consumable":
			prof["grip_profile"] = "pinch"
			prof["carry_mode"] = "consumable"
			if is_viewmodel:
				prof["pos"] = Vector3(0.0, 0.03, -0.02)
				prof["scale"] = 0.92
				prof["fp_pos_off"] = Vector3(-0.02 * side, -0.02, 0.02)
				prof["fp_rot_off"] = Vector3(-0.12, 0.08 * side, 0.0)
			else:
				prof["pos"] = Vector3(0.0, 0.02, 0.02)
				prof["scale"] = 0.92
		_:
			prof["grip_profile"] = "tight"
			prof["carry_mode"] = "none"

	return prof


## Errechnet die exakte 3rd-Person Schild-Basis (inkl. Auswaertskippung gegen Unterarm-Clipping)
## und garantiert, dass SHIELD_GRIP_LOCAL exakt auf (0, 0, 0) im Faustkanal sitzt!
static func compute_shield_transform(is_viewmodel: bool, is_left_hand: bool) -> Transform3D:
	if is_viewmodel:
		var prof := get_grip_profile("eisenschild", true, is_left_hand)
		var s_fp := float(prof["scale"])
		var rot_deg: Vector3 = prof["rot_deg"] as Vector3
		var b_fp := Basis.from_euler(rot_deg * (PI / 180.0)).orthonormalized()
		var p_fp := -(b_fp * (SHIELD_GRIP_LOCAL * s_fp))
		return Transform3D(b_fp.scaled(Vector3.ONE * s_fp), p_fp)
	else:
		var s_tp := 0.94
		var b_core := (
			Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.BACK, deg_to_rad(-90.0))
			if is_left_hand else
			Basis(Vector3.UP, deg_to_rad(-90.0)) * Basis(Vector3.BACK, deg_to_rad(90.0))
		)
		# Dezente 12°-Auswaertskippung um die Schild-Griffachse: Oberkante bleibt klar ausserhalb des Unterarms!
		var b_cant := Basis(Vector3.RIGHT, deg_to_rad(-12.0 if is_left_hand else 12.0))
		var b_tp := (b_cant * b_core).orthonormalized()
		var p_tp := -(b_tp * (SHIELD_GRIP_LOCAL * s_tp))
		return Transform3D(b_tp.scaled(Vector3.ONE * s_tp), p_tp)


func _ensure_pivot() -> void:
	if _rig_pivot == null or not is_instance_valid(_rig_pivot):
		_rig_pivot = Node3D.new()
		_rig_pivot.name = "RigPivot"
		add_child(_rig_pivot)


func set_use_skeletal_fist(enabled: bool) -> void:
	_use_skeletal_fist = enabled


func set_blocking(blocking: bool) -> void:
	_is_blocking = blocking and (_current_category == "shield")


func set_motion_context(speed: float, sprinting: bool = false, crouching: bool = false, grounded: bool = true) -> void:
	_move_speed = maxf(0.0, speed)
	_is_sprinting = sprinting
	_is_crouching = crouching
	_is_grounded = grounded


func configure(is_viewmodel: bool, is_left_hand: bool = false) -> void:
	_ensure_pivot()
	_is_viewmodel = is_viewmodel
	_is_left_hand = is_left_hand
	if _is_viewmodel:
		if _is_left_hand:
			_base_pos = Vector3(-0.36, -0.25, -0.58)
			_base_rot = Vector3(0.14, -0.26, 0.08)
		else:
			_base_pos = Vector3(0.36, -0.25, -0.58)
			_base_rot = Vector3(0.14, 0.26, -0.08)
		_base_basis = Basis.from_euler(_base_rot)
		position = _base_pos
		basis = _base_basis
		_rig_pivot.scale = Vector3.ONE * 0.62
	else:
		if _is_left_hand:
			# Exakte Mixamo LeftHand-Handflaechen-Mitte (Finger kruemmen um -X nach +Z):
			# +Y_tool (Schaft/Klinge/Schild-Oberkante) laeuft exakt durch den Faustkanal (Kleinfinger +X -> Daumen -X),
			# +Z_tool (Schneide/Parierstange) zeigt nach vorn ueber die Knoechel (+Y_hand),
			# +X_tool zeigt nach aussen ueber den Handruecken (-Z_hand -> Schild-Vorderseite!).
			_base_pos = Vector3(0.002, 0.094, 0.025)
			var y_col := Vector3(-0.985, 0.170, 0.020).normalized()
			var z_col := Vector3(0.170, 0.985, 0.000).normalized()
			var x_col := y_col.cross(z_col).normalized()
			z_col = x_col.cross(y_col).normalized()
			_base_basis = Basis(x_col, y_col, z_col).orthonormalized()
		else:
			# Exakte Mixamo RightHand-Handflaechen-Mitte (Finger kruemmen um -X nach +Z):
			# +Y_tool (Schwertklinge/Axt/Hammer) tritt exakt an Daumen/Zeigefinger (+X_hand) aus,
			# +Z_tool (Schneide/Parierstange) zeigt exakt nach vorn ueber die Knoechel (+Y_hand),
			# +X_tool zeigt zur Handflaeche (+Z_hand), -X_tool nach aussen ueber den Handruecken (-Z_hand).
			_base_pos = Vector3(-0.002, 0.098, 0.025)
			var y_col := Vector3(0.985, 0.170, 0.020).normalized()
			var z_col := Vector3(-0.170, 0.985, 0.000).normalized()
			var x_col := y_col.cross(z_col).normalized()
			z_col = x_col.cross(y_col).normalized()
			_base_basis = Basis(x_col, y_col, z_col).orthonormalized()
		_base_rot = _base_basis.get_euler()
		position = _base_pos
		basis = _base_basis
		_rig_pivot.scale = Vector3.ONE * 0.92


func _load_cached_scene(path: String) -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	if not _model_cache.has(path):
		_model_cache[path] = ResourceLoader.load(path)
	return _model_cache[path] as PackedScene


func _clear_children_refs() -> void:
	if _model_root != null and is_instance_valid(_model_root):
		_model_root.queue_free()
	_model_root = null
	if _consumable_root != null and is_instance_valid(_consumable_root):
		_consumable_root.queue_free()
	_consumable_root = null
	if _arm_root != null and is_instance_valid(_arm_root):
		_arm_root.queue_free()
	_arm_root = null
	if _torch_light != null and is_instance_valid(_torch_light):
		_torch_light.queue_free()
	_torch_light = null


static func _get_consumable_mat(key: String, col: Color, rough: float = 0.72, metal: float = 0.0, em_col: Color = Color.BLACK, em_e: float = 0.0) -> StandardMaterial3D:
	if _consumable_mat_cache.has(key):
		return _consumable_mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if em_e > 0.01:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = em_e
	_consumable_mat_cache[key] = m
	return m


func _build_consumable_prop(item_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "ConsumableProp_%s" % item_id
	var low := item_id.to_lower()

	var add_part := func(mesh_key: String, mesh_res: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
		if not _consumable_mesh_cache.has(mesh_key):
			_consumable_mesh_cache[mesh_key] = mesh_res
		var mi := MeshInstance3D.new()
		mi.mesh = _consumable_mesh_cache[mesh_key] as Mesh
		mi.material_override = mat
		mi.position = pos
		mi.rotation_degrees = rot_deg
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)

	if low.contains("trank") or low.contains("elixier") or low.contains("sud") or low == "wasser":
		var liq_col := Color(0.24, 0.72, 0.96)
		var em_col := Color(0.14, 0.45, 0.75)
		var em_e := 0.25
		if low.contains("heiltrank"):
			liq_col = Color(0.88, 0.18, 0.22); em_col = Color(0.75, 0.14, 0.18); em_e = 0.35
		elif low.contains("ausdauer"):
			liq_col = Color(0.22, 0.82, 0.46); em_col = Color(0.14, 0.62, 0.34); em_e = 0.30
		elif low.contains("kraeuter"):
			liq_col = Color(0.56, 0.78, 0.24); em_col = Color(0.32, 0.50, 0.12); em_e = 0.22
		elif low.contains("kristall"):
			liq_col = Color(0.36, 0.86, 1.00); em_col = Color(0.26, 0.76, 1.00); em_e = 0.55
		var body_m := SphereMesh.new(); body_m.radius = 0.056; body_m.height = 0.125; body_m.radial_segments = 10; body_m.rings = 6
		var neck_m := CylinderMesh.new(); neck_m.top_radius = 0.022; neck_m.bottom_radius = 0.026; neck_m.height = 0.055; neck_m.radial_segments = 8
		var cork_m := CylinderMesh.new(); cork_m.top_radius = 0.019; cork_m.bottom_radius = 0.016; cork_m.height = 0.026; cork_m.radial_segments = 8
		add_part.call("flask_body", body_m, _get_consumable_mat("liq_" + low, liq_col, 0.22, 0.05, em_col, em_e), Vector3(0.0, 0.02, 0.0))
		add_part.call("flask_neck", neck_m, _get_consumable_mat("glass_neck", Color(0.76, 0.88, 0.96), 0.18, 0.05), Vector3(0.0, 0.095, 0.0))
		add_part.call("flask_cork", cork_m, _get_consumable_mat("cork", Color(0.58, 0.40, 0.24), 0.90), Vector3(0.0, 0.128, 0.0))
	elif low.contains("verband"):
		var roll_m := CylinderMesh.new(); roll_m.top_radius = 0.044; roll_m.bottom_radius = 0.044; roll_m.height = 0.105; roll_m.radial_segments = 10
		var cross_m := BoxMesh.new(); cross_m.size = Vector3(0.018, 0.052, 0.092)
		add_part.call("band_roll", roll_m, _get_consumable_mat("linen", Color(0.92, 0.90, 0.84), 0.88), Vector3(0.0, 0.02, 0.0))
		add_part.call("band_red", cross_m, _get_consumable_mat("med_red", Color(0.84, 0.18, 0.18), 0.65), Vector3(0.0, 0.02, 0.0))
	elif low.contains("fleisch") or low.contains("gefluegel"):
		var cooked := low.contains("gebraten") or low.contains("poekel") or low.contains("raeucher")
		var meat_col := Color(0.52, 0.27, 0.15) if cooked else Color(0.76, 0.28, 0.26)
		var cut_m := BoxMesh.new(); cut_m.size = Vector3(0.085, 0.048, 0.115)
		var bone_m := CylinderMesh.new(); bone_m.top_radius = 0.014; bone_m.bottom_radius = 0.014; bone_m.height = 0.145; bone_m.radial_segments = 8
		add_part.call("meat_cut", cut_m, _get_consumable_mat("meat_" + ("c" if cooked else "r"), meat_col, 0.68), Vector3(0.0, 0.02, 0.0), Vector3(12.0, 18.0, 0.0))
		add_part.call("meat_bone", bone_m, _get_consumable_mat("bone", Color(0.90, 0.86, 0.76), 0.80), Vector3(0.0, 0.02, 0.0), Vector3(90.0, 0.0, 0.0))
	elif low.contains("pilz"):
		var stem_m := CylinderMesh.new(); stem_m.top_radius = 0.016; stem_m.bottom_radius = 0.022; stem_m.height = 0.075; stem_m.radial_segments = 8
		var cap_m := SphereMesh.new(); cap_m.radius = 0.052; cap_m.height = 0.055; cap_m.radial_segments = 10; cap_m.rings = 5
		add_part.call("mush_stem", stem_m, _get_consumable_mat("mush_s", Color(0.88, 0.82, 0.70), 0.85), Vector3(0.0, 0.01, 0.0))
		add_part.call("mush_cap", cap_m, _get_consumable_mat("mush_c", Color(0.62, 0.34, 0.20), 0.74), Vector3(0.0, 0.055, 0.0))
	elif low.contains("kraeuter"):
		var bundle_m := CylinderMesh.new(); bundle_m.top_radius = 0.036; bundle_m.bottom_radius = 0.022; bundle_m.height = 0.135; bundle_m.radial_segments = 8
		add_part.call("herb_b", bundle_m, _get_consumable_mat("herb_g", Color(0.24, 0.62, 0.28), 0.82), Vector3(0.0, 0.03, 0.0), Vector3(8.0, 0.0, 0.0))
	else:
		# Beeren / Kaktusfrucht: kleine Fruchttraube in der Hand
		var b_col := Color(0.86, 0.28, 0.42) if low.contains("kaktus") else Color(0.68, 0.12, 0.26)
		var berry_m := SphereMesh.new(); berry_m.radius = 0.026; berry_m.height = 0.052; berry_m.radial_segments = 8; berry_m.rings = 5
		var b_mat := _get_consumable_mat("berry_" + low, b_col, 0.38)
		add_part.call("berry_s", berry_m, b_mat, Vector3(0.0, 0.03, 0.0))
		add_part.call("berry_s", berry_m, b_mat, Vector3(0.024, 0.018, 0.014))
		add_part.call("berry_s", berry_m, b_mat, Vector3(-0.022, 0.020, -0.012))
	return root


func set_equipped_item(item_id: String) -> void:
	_ensure_pivot()
	if _current_item_id == item_id:
		return
	var was_init := (_current_item_id != "__uninitialized__")
	_current_item_id = item_id
	_current_category = resolve_item_category(item_id)
	_is_blocking = _is_blocking and (_current_category == "shield")
	if not _is_blocking:
		_block_weight = 0.0
	if _is_viewmodel and was_init:
		_equip_blend = 0.0
	else:
		_equip_blend = 1.0
	_swing_timer = 0.0
	_clear_children_refs()

	var prof := get_grip_profile(item_id, _is_viewmodel, _is_left_hand)
	_fp_item_pos_offset = prof["fp_pos_off"] as Vector3
	_fp_item_rot_offset = prof["fp_rot_off"] as Vector3
	_fp_block_pos_offset = prof["fp_block_pos"] as Vector3
	_fp_block_rot_offset = prof["fp_block_rot"] as Vector3

	var mpath := ItemCatalog.get_model_path(item_id)
	var has_tool := (not mpath.is_empty()) and ResourceLoader.exists(mpath)
	var is_cons := (not has_tool) and (_current_category == "consumable")

	if has_tool:
		var tcat := _current_category
		var packed := _load_cached_scene(mpath)
		if packed != null:
			_model_root = packed.instantiate() as Node3D
			if _model_root != null:
				if tcat == "shield":
					var sh_xf := compute_shield_transform(_is_viewmodel, _is_left_hand)
					_model_root.transform = sh_xf
				else:
					var rot_deg: Vector3 = prof["rot_deg"] as Vector3
					var sc := float(prof["scale"])
					_model_root.position = prof["pos"] as Vector3
					_model_root.basis = Basis.from_euler(rot_deg * (PI / 180.0)).orthonormalized()
					_model_root.scale = Vector3.ONE * sc
				_enhance_tool_pbr_materials(_model_root)
				if _is_viewmodel:
					_set_visual_layer_recursive(_model_root, 2, true)
				_rig_pivot.add_child(_model_root)
				if tcat == "torch":
					_torch_light = OmniLight3D.new()
					_torch_light.position = Vector3(0.0, 0.65, -0.45)
					_torch_light.light_color = Color(1.0, 0.62, 0.22)
					_torch_light.light_energy = 1.65
					_torch_light.omni_range = 16.0
					_torch_light.omni_attenuation = 1.40
					_torch_light.light_cull_mask = 0xFFFFFFFD # Layer 2 (1st-Person Viewmodels) aussparen -> kein Gelb-Ausbrennen!
					_torch_light.shadow_enabled = false
					_model_root.add_child(_torch_light)
					if _is_viewmodel:
						var vm_fill := OmniLight3D.new()
						vm_fill.name = "TorchViewmodelFill"
						vm_fill.position = Vector3(0.0, 0.45, 0.0)
						vm_fill.light_color = Color(1.0, 0.62, 0.28)
						vm_fill.light_energy = 0.14
						vm_fill.omni_range = 0.95
						vm_fill.omni_attenuation = 2.0
						vm_fill.light_cull_mask = 2 # NUR Layer 2 Viewmodels -> dezentes warmes Fackel-Streiflicht bei Nacht/Schatten
						vm_fill.shadow_enabled = false
						_model_root.add_child(vm_fill)

		# In 3rd-Person auf Mixamo-Skeletten schliessen die echten 30 Fingerknochen (HandGripModifier)
		# direkt um den Griff -> KEINE doppelte aufgeklebte TP_FIST_WRAP-Attrappe!
		var spawn_hand_mesh := _is_viewmodel or (not _use_skeletal_fist)
		if spawn_hand_mesh:
			var hand_path := ""
			if _is_viewmodel:
				hand_path = FP_ARM_GRIP_LEFT_PATH if _is_left_hand else FP_ARM_GRIP_PATH
			else:
				hand_path = TP_FIST_WRAP_LEFT_PATH if _is_left_hand else TP_FIST_WRAP_PATH
			var hand_packed := _load_cached_scene(hand_path)
			if hand_packed != null:
				_arm_root = hand_packed.instantiate() as Node3D
				if _arm_root != null:
					if _is_viewmodel:
						_arm_root.scale = prof["fp_arm_scale"] as Vector3
						_set_visual_layer_recursive(_arm_root, 2, true)
					_rig_pivot.add_child(_arm_root)
		visible = _model_root != null
	elif is_cons:
		# Verbrauchsitem: leichtgewichtiges schattenloses 3D-Prop in 3rd- & 1st-Person
		_consumable_root = _build_consumable_prop(item_id)
		if _consumable_root != null:
			_consumable_root.position = prof["pos"] as Vector3
			_consumable_root.scale = Vector3.ONE * float(prof["scale"])
			if _is_viewmodel:
				_set_visual_layer_recursive(_consumable_root, 2, true)
			_rig_pivot.add_child(_consumable_root)
		if _is_viewmodel:
			var open_path_c := FP_ARM_OPEN_LEFT_PATH if _is_left_hand else FP_ARM_OPEN_PATH
			var open_packed_c := _load_cached_scene(open_path_c)
			if open_packed_c != null:
				_arm_root = open_packed_c.instantiate() as Node3D
				if _arm_root != null:
					_set_visual_layer_recursive(_arm_root, 2, true)
					_rig_pivot.add_child(_arm_root)
		visible = (_consumable_root != null) or (_arm_root != null)
	else:
		# Unbewaffnet / Rohstoff:
		# Rechts in 1st-Person immer offene Hand zeigen; links nur wenn belegt.
		if _is_viewmodel:
			if _is_left_hand and item_id.is_empty():
				visible = false
				return
			var open_path := FP_ARM_OPEN_LEFT_PATH if _is_left_hand else FP_ARM_OPEN_PATH
			var open_packed := _load_cached_scene(open_path)
			if open_packed != null:
				_arm_root = open_packed.instantiate() as Node3D
				if _arm_root != null:
					_set_visual_layer_recursive(_arm_root, 2, true)
					_rig_pivot.add_child(_arm_root)
			visible = _arm_root != null
		else:
			visible = false


func _set_visual_layer_recursive(node: Node, layer_mask: int, no_shadow: bool = false) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.layers = layer_mask
		if no_shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in node.get_children():
		_set_visual_layer_recursive(ch, layer_mask, no_shadow)


func _enhance_tool_pbr_materials(root_node: Node) -> void:
	if root_node == null:
		return
	HollowMaterials.ensure_initialized()
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				for s in mi.mesh.get_surface_count():
					var base_mat := mi.get_active_material(s)
					if base_mat is StandardMaterial3D:
						var dup := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
						var mname := dup.resource_name.to_lower()
						dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
						# Neue v0.66.0 Waffen-GLBs tragen bereits eigene gebackene PBR-Maps -> nicht ueberschreiben!
						if dup.albedo_texture != null or mname.begins_with("pbr_"):
							mi.set_surface_override_material(s, dup)
							continue
						if mname.contains("flame"):
							dup.albedo_color = Color(1.0, 0.44, 0.06)
							dup.emission_enabled = true
							dup.emission = Color(1.0, 0.40, 0.04)
							dup.emission_energy_multiplier = 1.25
							dup.roughness = 0.25
						elif mname.contains("ember"):
							dup.albedo_color = Color(0.68, 0.16, 0.03)
							dup.emission_enabled = true
							dup.emission = Color(0.95, 0.26, 0.03)
							dup.emission_energy_multiplier = 0.95
							dup.roughness = 0.72
						elif mname.contains("wood"):
							dup.albedo_texture = HollowMaterials._tex_pbr.get("bark_dark_diff", null)
							dup.normal_enabled = true
							dup.normal_texture = HollowMaterials._tex_pbr.get("bark_dark_nor", null)
							dup.normal_scale = 1.15
							dup.roughness_texture = HollowMaterials._tex_pbr.get("bark_dark_rough", null)
							dup.roughness = 0.88
							dup.metallic = 0.0
							dup.albedo_color = Color(0.72, 0.56, 0.42) if mname.contains("dark") else Color(0.86, 0.70, 0.54)
							dup.uv1_triplanar = true
							dup.uv1_scale = Vector3(2.8, 2.8, 2.8)
						elif mname.contains("stone"):
							dup.albedo_texture = HollowMaterials._tex_pbr.get("rock_diff", null)
							dup.normal_enabled = true
							dup.normal_texture = HollowMaterials._tex_pbr.get("rock_nor", null)
							dup.normal_scale = 1.35
							dup.roughness_texture = HollowMaterials._tex_pbr.get("rock_rough", null)
							dup.roughness = 0.84
							dup.metallic = 0.04
							dup.albedo_color = Color(0.78, 0.80, 0.82)
							dup.uv1_triplanar = true
							dup.uv1_scale = Vector3(3.2, 3.2, 3.2)
						elif mname.contains("iron") or mname.contains("gold"):
							dup.normal_enabled = true
							dup.normal_texture = HollowMaterials._tex_pbr.get("rock_nor", null)
							dup.normal_scale = 0.40
							dup.roughness_texture = HollowMaterials._tex_pbr.get("rock_rough", null)
							dup.metallic = 0.90 if mname.contains("gold") else 0.86
							dup.roughness = 0.34 if mname.contains("gold") else (0.44 if mname.contains("dark") else 0.36)
							dup.uv1_triplanar = true
							dup.uv1_scale = Vector3(2.6, 2.6, 2.6)
						elif mname.contains("leather") or mname.contains("rope"):
							dup.albedo_texture = HollowMaterials._tex_pbr.get("earth_diff", null)
							dup.normal_enabled = true
							dup.normal_texture = HollowMaterials._tex_pbr.get("earth_nor", null)
							dup.normal_scale = 0.90
							dup.roughness = 0.90
							dup.metallic = 0.0
							dup.albedo_color = Color(0.62, 0.48, 0.32) if mname.contains("rope") else Color(0.50, 0.34, 0.22)
							dup.uv1_triplanar = true
							dup.uv1_scale = Vector3(3.8, 3.8, 3.8)
						mi.set_surface_override_material(s, dup)
		for ch in cur.get_children():
			stack.append(ch)


func has_enhanced_pbr_materials() -> bool:
	if _model_root == null or not is_instance_valid(_model_root):
		return false
	var stack: Array[Node] = [_model_root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				for s in mi.mesh.get_surface_count():
					var mat := mi.get_surface_override_material(s)
					if mat is StandardMaterial3D:
						var sm := mat as StandardMaterial3D
						if sm.normal_enabled or sm.uv1_triplanar or (sm.emission_enabled and sm.emission_energy_multiplier <= 2.5):
							return true
		for ch in cur.get_children():
			stack.append(ch)
	return false


func has_gripping_hand() -> bool:
	return (_arm_root != null and is_instance_valid(_arm_root)) or (_use_skeletal_fist and has_held_visual())


func has_tool_model() -> bool:
	return _model_root != null and is_instance_valid(_model_root)


func has_consumable_model() -> bool:
	return _consumable_root != null and is_instance_valid(_consumable_root)


func has_held_visual() -> bool:
	return has_tool_model() or has_consumable_model()


func should_be_visible_in_fp() -> bool:
	return has_held_visual() or has_gripping_hand()


func has_torch_light() -> bool:
	return _torch_light != null and is_instance_valid(_torch_light)


func get_equipped_item() -> String:
	return _current_item_id if _current_item_id != "__uninitialized__" else ""


func get_current_category() -> String:
	return _current_category


func set_move_speed(speed: float) -> void:
	_move_speed = maxf(0.0, speed)


func trigger_swing() -> void:
	_swing_timer = _swing_duration


func _process(delta: float) -> void:
	if not visible:
		return
	var dt := clampf(delta, 0.001, 0.08)
	var side_sign := -1.0 if _is_left_hand else 1.0
	var smooth_k := 1.0 - exp(-12.0 * dt)
	_move_speed_smooth = lerpf(_move_speed_smooth, _move_speed, smooth_k)
	var move_factor := clampf(_move_speed_smooth / 6.0, 0.0, 1.0)
	_bob_phase = fmod(_bob_phase + dt * (2.0 + move_factor * 6.2), TAU * 8.0)

	if _torch_light != null and is_instance_valid(_torch_light):
		_torch_light.light_energy = 1.50 + sin(_bob_phase * 3.1) * 0.22 + cos(_bob_phase * 5.3) * 0.12

	if not _is_viewmodel:
		if _swing_timer > 0.0:
			_swing_timer = maxf(0.0, _swing_timer - dt)
			var t_tp := 1.0 - (_swing_timer / _swing_duration)
			# In 3rd-Person treibt PlayerAvatar den vollen Armschwung; hier nur dezentes Handgelenk-Nachgeben
			position = _base_pos
			var wrist_pitch := sin(t_tp * PI) * -0.26
			basis = (_base_basis * Basis.from_euler(Vector3(wrist_pitch, 0.0, 0.0))).orthonormalized()
		else:
			position = _base_pos
			basis = _base_basis
		return

	# --- 1st-Person Viewmodel: geschmeidige Uebergaenge ohne Zucken oder Clipping ---
	if _equip_blend < 1.0:
		_equip_blend = minf(1.0, _equip_blend + dt / 0.14)
	var eq_eased := smoothstep(0.0, 1.0, _equip_blend)
	var equip_y_off := (1.0 - eq_eased) * -0.095
	var equip_pitch_off := (1.0 - eq_eased) * -0.22

	var target_blk := 1.0 if _is_blocking else 0.0
	_block_weight = lerpf(_block_weight, target_blk, 1.0 - exp(-15.0 * dt))
	if absf(_block_weight - target_blk) < 0.004:
		_block_weight = target_blk

	var target_crouch := 1.0 if _is_crouching else 0.0
	var target_sprint := 1.0 if (_is_sprinting and move_factor > 0.35 and not _is_blocking and _swing_timer <= 0.0) else 0.0
	_crouch_blend = lerpf(_crouch_blend, target_crouch, 1.0 - exp(-10.0 * dt))
	_sprint_blend = lerpf(_sprint_blend, target_sprint, 1.0 - exp(-9.0 * dt))

	var bob_damp := 1.0 - _block_weight * 0.72
	var bob_x := cos(_bob_phase * 0.5) * (0.009 * move_factor) * side_sign * bob_damp
	var bob_y := sin(_bob_phase) * (0.006 + 0.011 * move_factor) * bob_damp
	var air_y := -0.018 if not _is_grounded else 0.0

	var ctx_pos := _fp_item_pos_offset + _fp_block_pos_offset * _block_weight
	ctx_pos.y += equip_y_off + air_y - _crouch_blend * 0.022 - _sprint_blend * 0.018
	ctx_pos.x += _sprint_blend * (-0.014 * side_sign)
	var ctx_rot := _fp_item_rot_offset + _fp_block_rot_offset * _block_weight
	ctx_rot.x += equip_pitch_off - _sprint_blend * 0.10
	ctx_rot.z += _sprint_blend * (0.08 * side_sign)

	var sw_pos := Vector3.ZERO
	var sw_rot := Vector3.ZERO
	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - dt)
		var t := 1.0 - (_swing_timer / _swing_duration)
		if _current_category == "spear":
			# Speer-Stoss nach vorn statt Seitwaertshieb
			if t < 0.25:
				var u := smoothstep(0.0, 1.0, t / 0.25)
				sw_pos = Vector3(0.02 * u, -0.02 * u, 0.10 * u)
				sw_rot = Vector3(0.10 * u, 0.0, 0.0)
			elif t < 0.55:
				var u := smoothstep(0.0, 1.0, (t - 0.25) / 0.30)
				sw_pos = Vector3(0.02, -0.02, 0.10).lerp(Vector3(-0.08, 0.02, -0.22), u)
				sw_rot = Vector3(0.10, 0.0, 0.0).lerp(Vector3(-0.18, 0.08, 0.0), u)
			else:
				var u := smoothstep(0.0, 1.0, (t - 0.55) / 0.45)
				sw_pos = Vector3(-0.08, 0.02, -0.22).lerp(Vector3.ZERO, u)
				sw_rot = Vector3(-0.18, 0.08, 0.0).lerp(Vector3.ZERO, u)
		else:
			# 3-Phasen-Schwungkurve: 0..0.20 Ausholen -> 0.20..0.55 diagonaler Hieb -> 0.55..1.0 Rueckfuehrung
			if t < 0.20:
				var u := smoothstep(0.0, 1.0, t / 0.20)
				sw_pos = Vector3(0.05 * u, 0.07 * u, 0.05 * u)
				sw_rot = Vector3(0.30 * u, -0.20 * u, 0.24 * u)
			elif t < 0.55:
				var u := smoothstep(0.0, 1.0, (t - 0.20) / 0.35)
				sw_pos = Vector3(0.05, 0.07, 0.05).lerp(Vector3(-0.20, -0.09, -0.15), u)
				sw_rot = Vector3(0.30, -0.20, 0.24).lerp(Vector3(-0.98, 0.34, 0.38), u)
			else:
				var u := smoothstep(0.0, 1.0, (t - 0.55) / 0.45)
				sw_pos = Vector3(-0.20, -0.09, -0.15).lerp(Vector3.ZERO, u)
				sw_rot = Vector3(-0.98, 0.34, 0.38).lerp(Vector3.ZERO, u)
		if _is_left_hand:
			sw_pos.x = -sw_pos.x
			sw_rot.y = -sw_rot.y
			sw_rot.z = -sw_rot.z

	position = _base_pos + Vector3(bob_x, bob_y, 0.0) + ctx_pos + sw_pos
	basis = (_base_basis * Basis.from_euler(ctx_rot + sw_rot)).orthonormalized()
