class_name EquippedToolRig
extends Node3D

## Sichtbares ausgeruestetes 3D-Werkzeug / Waffe in 1st-Person (Viewmodel an Kamera)
## und 3rd-Person (BoneAttachment3D an Hand.R des PlayerAvatar).
## Inkl. Schwung-Animation & warmem Fackellicht.

var _current_item_id: String = ""
var _model_root: Node3D = null
var _torch_light: OmniLight3D = null
var _is_viewmodel: bool = true
var _swing_timer: float = 0.0
var _swing_duration: float = 0.28
var _base_pos := Vector3.ZERO
var _base_rot := Vector3.ZERO
var _bob_phase: float = 0.0
var _model_cache: Dictionary = {}


func configure(is_viewmodel: bool) -> void:
	_is_viewmodel = is_viewmodel
	if _is_viewmodel:
		_base_pos = Vector3(0.45, -0.40, -0.68)
		_base_rot = Vector3(0.16, 0.26, -0.10)
		position = _base_pos
		rotation = _base_rot
	else:
		_base_pos = Vector3(0.0, 0.03, 0.0)
		_base_rot = Vector3(1.48, 0.0, 0.0)
		position = _base_pos
		rotation = _base_rot


func set_equipped_item(item_id: String) -> void:
	if _current_item_id == item_id:
		return
	_current_item_id = item_id
	if _model_root != null and is_instance_valid(_model_root):
		_model_root.queue_free()
		_model_root = null
	if _torch_light != null and is_instance_valid(_torch_light):
		_torch_light.queue_free()
		_torch_light = null
	var mpath := ItemCatalog.get_model_path(item_id)
	if mpath.is_empty() or not ResourceLoader.exists(mpath):
		visible = false
		return
	if not _model_cache.has(mpath):
		_model_cache[mpath] = ResourceLoader.load(mpath)
	var packed := _model_cache[mpath] as PackedScene
	if packed == null:
		visible = false
		return
	_model_root = packed.instantiate() as Node3D
	if _model_root == null:
		visible = false
		return
	if _is_viewmodel:
		_model_root.scale = Vector3.ONE * 0.56
	else:
		_model_root.scale = Vector3.ONE * 0.92
	add_child(_model_root)
	if ItemCatalog.get_tool_category(item_id) == "torch":
		_torch_light = OmniLight3D.new()
		_torch_light.position = Vector3(0.0, 0.62, 0.0)
		_torch_light.light_color = Color(1.0, 0.66, 0.28)
		_torch_light.light_energy = 2.8
		_torch_light.omni_range = 15.0
		_torch_light.shadow_enabled = false
		_model_root.add_child(_torch_light)
	visible = true


func get_equipped_item() -> String:
	return _current_item_id


func trigger_swing() -> void:
	_swing_timer = _swing_duration


func _process(delta: float) -> void:
	if not visible:
		return
	_bob_phase += delta * 2.1
	var bob_y := sin(_bob_phase) * (0.012 if _is_viewmodel else 0.0)
	if _torch_light != null and is_instance_valid(_torch_light):
		_torch_light.light_energy = 2.6 + sin(_bob_phase * 5.2) * 0.35 + cos(_bob_phase * 8.7) * 0.18
	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - delta)
		var t := 1.0 - (_swing_timer / _swing_duration)
		var curve := sin(t * PI)
		if _is_viewmodel:
			position = _base_pos + Vector3(-curve * 0.16, bob_y - curve * 0.08, -curve * 0.14)
			rotation = _base_rot + Vector3(-curve * 0.98, curve * 0.26, curve * 0.22)
		else:
			rotation = _base_rot + Vector3(-curve * 0.95, 0.0, 0.0)
	else:
		if _is_viewmodel:
			position = _base_pos + Vector3(0.0, bob_y, 0.0)
			rotation = _base_rot
		else:
			position = _base_pos
			rotation = _base_rot
