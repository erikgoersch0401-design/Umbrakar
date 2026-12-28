class_name EquippedToolRig
extends Node3D

## Sichtbares ausgeruestetes 3D-Werkzeug / Waffe in 1st-Person (Viewmodel mit gegriffener Hand/Arm)
## und 3rd-Person (BoneAttachment3D an Hand.R / Hand.L des PlayerAvatar mit gegriffener Faust).
## Inkl. 3-Phasen-Schwung-Animation, Geh-Wiegen & warmem Fackellicht.

const FP_ARM_GRIP_PATH := "res://assets/models/tools/fp_arm_grip_right.glb"
const FP_ARM_OPEN_PATH := "res://assets/models/tools/fp_arm_open_right.glb"
const TP_FIST_WRAP_PATH := "res://assets/models/tools/tp_fist_wrap_right.glb"
const FP_ARM_GRIP_LEFT_PATH := "res://assets/models/tools/fp_arm_grip_left.glb"
const FP_ARM_OPEN_LEFT_PATH := "res://assets/models/tools/fp_arm_open_left.glb"
const TP_FIST_WRAP_LEFT_PATH := "res://assets/models/tools/tp_fist_wrap_left.glb"

const SHIELD_GRIP_LOCAL := Vector3(0.0, 0.0, -0.046)

var _current_item_id: String = "__uninitialized__"
var _rig_pivot: Node3D = null
var _model_root: Node3D = null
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
var _bob_phase: float = 0.0
var _move_speed: float = 0.0
var _model_cache: Dictionary = {}


func _ensure_pivot() -> void:
	if _rig_pivot == null or not is_instance_valid(_rig_pivot):
		_rig_pivot = Node3D.new()
		_rig_pivot.name = "RigPivot"
		add_child(_rig_pivot)


func set_use_skeletal_fist(enabled: bool) -> void:
	_use_skeletal_fist = enabled


func configure(is_viewmodel: bool, is_left_hand: bool = false) -> void:
	_ensure_pivot()
	_is_viewmodel = is_viewmodel
	_is_left_hand = is_left_hand
	if _is_viewmodel:
		if _is_left_hand:
			_base_pos = Vector3(-0.36, -0.26, -0.58)
			_base_rot = Vector3(0.14, -0.26, 0.08)
		else:
			_base_pos = Vector3(0.36, -0.26, -0.58)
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
	if _arm_root != null and is_instance_valid(_arm_root):
		_arm_root.queue_free()
	_arm_root = null
	if _torch_light != null and is_instance_valid(_torch_light):
		_torch_light.queue_free()
	_torch_light = null


func set_equipped_item(item_id: String) -> void:
	_ensure_pivot()
	if _current_item_id == item_id:
		return
	_current_item_id = item_id
	_clear_children_refs()

	var mpath := ItemCatalog.get_model_path(item_id)
	var has_tool := (not mpath.is_empty()) and ResourceLoader.exists(mpath)

	if has_tool:
		var tcat := ItemCatalog.get_tool_category(item_id)
		var packed := _load_cached_scene(mpath)
		if packed != null:
			_model_root = packed.instantiate() as Node3D
			if _model_root != null:
				if tcat == "torch":
					_model_root.position = Vector3(0.0, -0.02, 0.0)
				elif tcat == "shield":
					if _is_viewmodel:
						# 1st-Person: Hinteren Ledergriff (SHIELD_GRIP_LOCAL) EXAKT auf (0,0,0) in die geschlossene Faust sperren!
						var s_fp := 0.72
						var rot_fp := Vector3(
							deg_to_rad(-4.0),
							deg_to_rad(132.0 if _is_left_hand else -132.0),
							deg_to_rad(4.0 if _is_left_hand else -4.0)
						)
						var b_fp := Basis.from_euler(rot_fp)
						_model_root.basis = b_fp
						_model_root.scale = Vector3.ONE * s_fp
						_model_root.position = -(b_fp * (SHIELD_GRIP_LOCAL * s_fp))
					else:
						# 3rd-Person: Schild aufrecht (Spitze nach unten, Oberkante oben, Wappen nach aussen),
						# Griffstange (SHIELD_GRIP_LOCAL) exakt im geschlossenen Faustkanal (0,0,0)!
						var s_tp := 0.94
						var b_tp := (
							Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.BACK, deg_to_rad(-90.0))
							if _is_left_hand else
							Basis(Vector3.UP, deg_to_rad(-90.0)) * Basis(Vector3.BACK, deg_to_rad(90.0))
						)
						_model_root.basis = b_tp
						_model_root.scale = Vector3.ONE * s_tp
						_model_root.position = -(b_tp * (SHIELD_GRIP_LOCAL * s_tp))
				elif tcat in ["sword", "dagger"]:
					# Parierstange buendig direkt an Zeigefinger & Daumen ohne Griff-Luecke
					_model_root.position = Vector3(0.0, 0.012 if _is_viewmodel else -0.026, 0.0)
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
						if tcat in ["sword", "dagger", "shield", "axe", "warhammer", "spear"]:
							# Finger in 1st-Person enger um die schlanken Ledergriffe schliessen (kein Luftspalt!)
							_arm_root.scale = Vector3(0.92, 0.97, 0.92)
						_set_visual_layer_recursive(_arm_root, 2, true)
					_rig_pivot.add_child(_arm_root)
		visible = _model_root != null
	else:
		# Unbewaffnet / Verbrauchsgut:
		# Rechts in 1st-Person immer offene Hand zeigen; links nur wenn belegt (z. B. Beeren/Verband).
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
	return (_arm_root != null and is_instance_valid(_arm_root)) or (_use_skeletal_fist and has_tool_model())


func has_tool_model() -> bool:
	return _model_root != null and is_instance_valid(_model_root)


func should_be_visible_in_fp() -> bool:
	return has_tool_model() or has_gripping_hand()


func has_torch_light() -> bool:
	return _torch_light != null and is_instance_valid(_torch_light)


func get_equipped_item() -> String:
	return _current_item_id if _current_item_id != "__uninitialized__" else ""


func set_move_speed(speed: float) -> void:
	_move_speed = maxf(0.0, speed)


func trigger_swing() -> void:
	_swing_timer = _swing_duration


func _process(delta: float) -> void:
	if not visible:
		return
	var side_sign := -1.0 if _is_left_hand else 1.0
	var move_factor := clampf(_move_speed / 6.0, 0.0, 1.0)
	_bob_phase += delta * (2.0 + move_factor * 6.5)
	var bob_x := (cos(_bob_phase * 0.5) * (0.010 * move_factor) * side_sign) if _is_viewmodel else 0.0
	var bob_y := (sin(_bob_phase) * (0.008 + 0.012 * move_factor)) if _is_viewmodel else 0.0
	if _torch_light != null and is_instance_valid(_torch_light):
		_torch_light.light_energy = 1.50 + sin(_bob_phase * 3.1) * 0.22 + cos(_bob_phase * 5.3) * 0.12

	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - delta)
		var t := 1.0 - (_swing_timer / _swing_duration)
		# 3-Phasen-Schwungkurve: 0..0.20 Ausholen -> 0.20..0.55 diagonaler Hieb -> 0.55..1.0 Rueckfuehrung
		var pos_off := Vector3.ZERO
		var rot_off := Vector3.ZERO
		if t < 0.20:
			var u := smoothstep(0.0, 1.0, t / 0.20)
			pos_off = Vector3(0.05 * u, 0.07 * u, 0.05 * u)
			rot_off = Vector3(0.32 * u, -0.22 * u, 0.26 * u)
		elif t < 0.55:
			var u := smoothstep(0.0, 1.0, (t - 0.20) / 0.35)
			pos_off = Vector3(0.05, 0.07, 0.05).lerp(Vector3(-0.22, -0.10, -0.16), u)
			rot_off = Vector3(0.32, -0.22, 0.26).lerp(Vector3(-1.05, 0.38, 0.42), u)
		else:
			var u := smoothstep(0.0, 1.0, (t - 0.55) / 0.45)
			pos_off = Vector3(-0.22, -0.10, -0.16).lerp(Vector3.ZERO, u)
			rot_off = Vector3(-1.05, 0.38, 0.42).lerp(Vector3.ZERO, u)
		if _is_viewmodel:
			if _is_left_hand:
				pos_off.x = -pos_off.x
				rot_off.y = -rot_off.y
				rot_off.z = -rot_off.z
			position = _base_pos + Vector3(bob_x, bob_y, 0.0) + pos_off
			basis = _base_basis * Basis.from_euler(rot_off)
		else:
			# In 3rd-Person treibt PlayerAvatar den vollen Armschwung; hier nur leichtes Handgelenk-Kippen
			position = _base_pos
			var wrist_pitch := sin(t * PI) * -0.35
			basis = _base_basis * Basis.from_euler(Vector3(wrist_pitch, 0.0, 0.0))
	else:
		if _is_viewmodel:
			position = _base_pos + Vector3(bob_x, bob_y, 0.0)
			basis = _base_basis
		else:
			position = _base_pos
			basis = _base_basis

