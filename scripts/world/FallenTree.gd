class_name FallenTree
extends Node3D

## Umstuerzender Baum (The-Forest-Stil) mit 6-stufigem Verrottungszyklus pro Baumtyp (v0.8.0).
## Scharnier-Rotation 0° -> 88° in Fallrichtung + Staubpartikel + automatische Verrottung 0..5 -> queue_free().

signal decay_stage_changed(tree_node: Node, species: String, stage: int, label: String)
signal fully_rotted(tree_node: Node, species: String)

var species: String = "spruce"
var decay_stage: int = 0
var elapsed_in_stage: float = 0.0
var is_fully_decayed: bool = false
var _fall_progress: float = 0.0
var _falling: bool = true
var _rolling: bool = false
var _roll_dir := Vector3.ZERO
var _roll_speed: float = 0.0
var _roll_angle: float = 0.0
var _generator_ref: TerrainGenerator = null
var _target_fall_angle_deg: float = 86.0
var _base_scale := Vector3.ONE
var _base_mesh: Mesh = null
var _pivot: Node3D = null
var _log_mi: MeshInstance3D = null
var _stump_mi: MeshInstance3D = null
var _collider_body: StaticBody3D = null
var _bark_mat_copy: BaseMaterial3D = null
var _leaf_mat_copy: ShaderMaterial = null
var _leaf_std_mat_copy: BaseMaterial3D = null
var _dust: CPUParticles3D = null
var _using_glb_stump: bool = false
var _active_log_key: String = ""


func setup(p_species: String, p_world_pos: Vector3, p_scale: Vector3, p_yaw: float, p_fall_dir: Vector3, instant_fallen: bool = false, p_generator: TerrainGenerator = null) -> void:
	species = p_species
	_base_scale = p_scale
	_generator_ref = p_generator
	var base_y := p_world_pos.y
	if p_generator != null:
		var base_sy := float(p_generator.get_column_info(int(floor(p_world_pos.x)), int(floor(p_world_pos.z)))["surface_y"])
		base_y = maxf(base_y, base_sy - 0.10)
	global_position = Vector3(p_world_pos.x, base_y, p_world_pos.z)

	var dir := Vector3(p_fall_dir.x, 0.0, p_fall_dir.z)
	if dir.length_squared() < 0.001:
		dir = Vector3(1.0, 0.0, 0.0)
	dir = dir.normalized()
	rotation.y = atan2(dir.x, dir.z)

	# Kurzer Baumstumpf buendig auf dem Boden (bei Fichte echtes 3D-GLB ohne material_override)
	_stump_mi = MeshInstance3D.new()
	if species == "spruce" and HollowFoliage.has_glb_tree_asset("spruce_stump_fresh"):
		_stump_mi.mesh = HollowFoliage.get_tree_mesh("spruce_stump_fresh")
		_stump_mi.position = Vector3.ZERO
		_stump_mi.scale = Vector3(p_scale.x, p_scale.y, p_scale.z)
		_using_glb_stump = true
	else:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.28 * p_scale.x
		cyl.bottom_radius = 0.36 * p_scale.x
		cyl.height = 0.72
		cyl.radial_segments = 8
		_stump_mi.mesh = cyl
		_stump_mi.position = Vector3(0.0, 0.36, 0.0)
		if species == "glass_tree":
			_stump_mi.material_override = HollowMaterials.get_cached_standard_material("glass_trunk", Color(0.28, 0.86, 0.96), 0.12, 0.15, Color(0.18, 0.85, 1.0), 0.95, 0.78)
		elif species == "crystal_spire_shore":
			_stump_mi.material_override = HollowMaterials.get_cached_standard_material("crystal_shore_base", Color(0.92, 0.94, 0.92), 0.25, 0.05)
		elif species == "charred_tree":
			_stump_mi.material_override = HollowMaterials.get_cached_standard_material("charred_bark", Color(0.09, 0.08, 0.09), 0.96, 0.0)
		else:
			_stump_mi.material_override = HollowMaterials.get_bark_material(species == "birch" or species == "beech" or species == "willow" or species == "linden" or species == "ash_tree")
	add_child(_stump_mi)

	# Scharnier-Knoten exakt oben auf dem Stumpf -> kein Eintauchen beim Kippen
	_pivot = Node3D.new()
	_pivot.name = "FallPivot"
	_pivot.position = Vector3(0.0, 0.72, 0.0)
	add_child(_pivot)

	# Gelaende-Profil entlang Fallrichtung abtasten, damit der Stamm exakt AUF dem Hang aufliegt
	_target_fall_angle_deg = 88.0
	var dust_y := 0.35
	if p_generator != null:
		var pivot_wy := base_y + 0.72
		var best_deg := 102.0
		var sample_dists := [3.5, 5.0, 6.5, 8.0, 10.0]
		for d_val in sample_dists:
			var dist := float(d_val)
			var sx := global_position.x + dir.x * dist
			var sz := global_position.z + dir.z * dist
			var sy_at_d := float(p_generator.get_column_info(int(floor(sx)), int(floor(sz)))["surface_y"])
			var target_top_y := sy_at_d + 0.30 * clampf(p_scale.x, 0.85, 1.35)
			var dy := target_top_y - pivot_wy
			var deg := rad_to_deg(atan2(dist, dy))
			if deg < best_deg:
				best_deg = deg
				dust_y = maxf(0.25, sy_at_d - base_y + 0.20)
		_target_fall_angle_deg = clampf(best_deg, 54.0, 102.0)

	_log_mi = MeshInstance3D.new()
	if species == "spruce" and HollowFoliage.has_glb_tree_asset("spruce_felled_fresh"):
		_base_mesh = HollowFoliage.get_tree_mesh("spruce_felled_fresh")
		_active_log_key = "spruce_felled_fresh"
	else:
		_base_mesh = HollowFoliage.get_tree_mesh(species)
		_active_log_key = species
	_log_mi.mesh = _base_mesh
	_log_mi.scale = p_scale
	_log_mi.rotation.y = p_yaw
	_clone_materials_for_decay()
	_pivot.add_child(_log_mi)

	# Leichte Kollisions-Kapsel fuer Raycast-Inspektion (Zeigt Verrottungsstufe im HUD!)
	_collider_body = StaticBody3D.new()
	_collider_body.set_meta("fallen_tree", self)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.44
	cap.height = 5.4 * clampf(p_scale.y, 0.7, 1.4)
	cs.shape = cap
	cs.position = Vector3(0.0, cap.height * 0.5, 0.0)
	_collider_body.add_child(cs)
	_pivot.add_child(_collider_body)

	# Aufprall-Staubpartikel
	_dust = CPUParticles3D.new()
	_dust.one_shot = true
	_dust.emitting = false
	_dust.amount = 20
	_dust.lifetime = 0.75
	_dust.explosiveness = 0.85
	_dust.position = Vector3(0.0, dust_y, 3.6)
	_dust.spread = 70.0
	_dust.direction = Vector3.UP
	_dust.initial_velocity_min = 1.6
	_dust.initial_velocity_max = 3.8
	var pm := SphereMesh.new()
	pm.radius = 0.09
	pm.height = 0.18
	_dust.mesh = pm
	add_child(_dust)

	if instant_fallen:
		_fall_progress = 1.0
		_falling = false
		_pivot.rotation.x = deg_to_rad(_target_fall_angle_deg)
	else:
		_fall_progress = 0.0
		_falling = true
		_pivot.rotation.x = 0.0

	_apply_decay_visuals()


func _process(delta: float) -> void:
	if is_fully_decayed:
		return
	if _falling:
		_fall_progress = minf(1.0, _fall_progress + delta / 1.35)
		var eased := _fall_progress * _fall_progress
		var angle_deg := eased * _target_fall_angle_deg
		if _fall_progress >= 0.999:
			_falling = false
			if _dust != null:
				_dust.emitting = true
			if _generator_ref != null:
				var rd := MapElementSupportSystem.compute_downhill_roll_dir(global_position, Vector3(sin(rotation.y), 0.0, cos(rotation.y)), _generator_ref)
				var slope := float(rd["slope"])
				if slope > 0.08:
					_rolling = true
					_roll_dir = rd["dir"]
					_roll_speed = clampf(slope * 4.5, 0.8, 4.2)
		_pivot.rotation.x = deg_to_rad(angle_deg)
	elif _rolling:
		var next_pos := global_position + _roll_dir * _roll_speed * delta
		if _generator_ref != null:
			var next_sy := float(_generator_ref.get_column_info(int(floor(next_pos.x)), int(floor(next_pos.z)))["surface_y"])
			var cur_sy := float(_generator_ref.get_column_info(int(floor(global_position.x)), int(floor(global_position.z)))["surface_y"])
			if next_sy > cur_sy + 0.35:
				_roll_speed = 0.0
			else:
				global_position = Vector3(next_pos.x, maxf(next_sy - 0.10, next_pos.y - 4.0 * delta), next_pos.z)
				_roll_angle += _roll_speed * delta * 1.4
				if _log_mi != null:
					_log_mi.rotation.z = _roll_angle
		_roll_speed = maxf(0.0, _roll_speed - delta * 1.65)
		if _roll_speed <= 0.08:
			_rolling = false
	else:
		advance_decay(delta * TreeDecayCatalog.decay_time_scale)


func advance_decay(seconds: float) -> void:
	if is_fully_decayed or seconds <= 0.0:
		return
	elapsed_in_stage += seconds
	var dur := TreeDecayCatalog.get_stage_duration(species)
	while elapsed_in_stage >= dur and not is_fully_decayed:
		elapsed_in_stage -= dur
		if decay_stage < TreeDecayCatalog.STAGE_COUNT - 1:
			decay_stage += 1
			_apply_decay_visuals()
			decay_stage_changed.emit(self, species, decay_stage, get_stage_label())
		else:
			is_fully_decayed = true
			fully_rotted.emit(self, species)
			queue_free()
			return


func get_stage_label() -> String:
	return TreeDecayCatalog.get_stage_label(species, decay_stage)


func get_status_text() -> String:
	var sp_name := str(HollowFoliage.TREE_LABELS.get(species, species))
	return "%s · Verrottung %d/%d (%s)" % [sp_name, decay_stage + 1, TreeDecayCatalog.STAGE_COUNT, get_stage_label()]


func get_pivot_angle_deg() -> float:
	return rad_to_deg(_pivot.rotation.x) if _pivot != null else 0.0


func get_target_fall_angle_deg() -> float:
	return _target_fall_angle_deg


func _clone_materials_for_decay() -> void:
	if _base_mesh == null or _log_mi == null:
		return
	if _base_mesh.get_surface_count() >= 1:
		var m0 := _base_mesh.surface_get_material(0)
		if m0 is BaseMaterial3D:
			_bark_mat_copy = (m0 as BaseMaterial3D).duplicate() as BaseMaterial3D
			_log_mi.set_surface_override_material(0, _bark_mat_copy)
	if _base_mesh.get_surface_count() >= 2:
		var m1 := _base_mesh.surface_get_material(1)
		if m1 is ShaderMaterial:
			_leaf_mat_copy = (m1 as ShaderMaterial).duplicate() as ShaderMaterial
			_log_mi.set_surface_override_material(1, _leaf_mat_copy)
		elif m1 is BaseMaterial3D:
			_leaf_std_mat_copy = (m1 as BaseMaterial3D).duplicate() as BaseMaterial3D
			_log_mi.set_surface_override_material(1, _leaf_std_mat_copy)


func _apply_decay_visuals() -> void:
	var info := TreeDecayCatalog.get_stage_info(species, decay_stage)
	var b_tint: Color = info["bark_tint"]
	var f_tint: Color = info["foliage_tint"]
	var show_fol: bool = bool(info["show_foliage"])
	var sink_y: float = float(info["sink_y"])
	var flat_y: float = float(info["flatten_y"])
	var len_sc: float = float(info["len_scale"])
	var decay_frac := float(decay_stage) / float(maxi(1, TreeDecayCatalog.STAGE_COUNT - 1))

	if species == "spruce" and _log_mi != null:
		var want_stump := "spruce_stump_fresh" if decay_stage <= 1 else "stump"
		if _using_glb_stump and _stump_mi != null and HollowFoliage.has_glb_tree_asset(want_stump):
			var st_mesh := HollowFoliage.get_tree_mesh(want_stump)
			if _stump_mi.mesh != st_mesh:
				_stump_mi.mesh = st_mesh

		var want_log := "spruce_felled_fresh" if decay_stage <= 1 else ("spruce_felled_rotten" if decay_stage <= 3 else "fallen_log")
		if HollowFoliage.has_glb_tree_asset(want_log) and _active_log_key != want_log:
			_active_log_key = want_log
			_base_mesh = HollowFoliage.get_tree_mesh(want_log)
			_log_mi.mesh = _base_mesh
			for s_i in _log_mi.get_surface_override_material_count():
				_log_mi.set_surface_override_material(s_i, null)
			_bark_mat_copy = null
			_leaf_mat_copy = null
			_leaf_std_mat_copy = null
			_clone_materials_for_decay()
		if _active_log_key == "fallen_log":
			_log_mi.rotation = Vector3(0.0, 0.0, PI * 0.5)
			_log_mi.position = Vector3(0.0, 3.0 * _base_scale.y, 0.0)
		else:
			_log_mi.rotation = Vector3.ZERO
			_log_mi.position = Vector3.ZERO

	if _pivot != null:
		_pivot.position.y = 0.55 + sink_y
	if _log_mi != null:
		if _active_log_key == "fallen_log":
			_log_mi.scale = Vector3(_base_scale.x * len_sc, _base_scale.y * flat_y, _base_scale.z * flat_y)
		else:
			_log_mi.scale = Vector3(_base_scale.x * flat_y, _base_scale.y * len_sc, _base_scale.z * flat_y)
	if _bark_mat_copy != null:
		_bark_mat_copy.albedo_color = b_tint
		if _bark_mat_copy.emission_enabled:
			_bark_mat_copy.emission_energy_multiplier = lerpf(0.95, 0.08, decay_frac)
	if _leaf_mat_copy != null:
		_leaf_mat_copy.set_shader_parameter("u_tint", Vector3(f_tint.r, f_tint.g, f_tint.b))
		_leaf_mat_copy.set_shader_parameter("u_alpha_cut", 0.40 if show_fol else 1.2)
	if _leaf_std_mat_copy != null:
		var a_val := _leaf_std_mat_copy.albedo_color.a
		_leaf_std_mat_copy.albedo_color = Color(f_tint.r, f_tint.g, f_tint.b, a_val)
		if _leaf_std_mat_copy.emission_enabled:
			_leaf_std_mat_copy.emission_energy_multiplier = lerpf(1.1, 0.05, decay_frac)
	if _stump_mi != null:
		if _using_glb_stump:
			_stump_mi.scale = Vector3(_base_scale.x, _base_scale.y * lerpf(1.0, 0.45, decay_frac), _base_scale.z)
		else:
			_stump_mi.scale = Vector3(1.0, lerpf(1.0, 0.30, decay_frac), 1.0)


var _log_chop_hits: int = 0

func take_chop_hit() -> Dictionary:
	_log_chop_hits += 1
	if _log_chop_hits < 3:
		return {"ok": true, "harvested": false, "hits": _log_chop_hits, "max_hits": 3, "drops": []}
	is_fully_decayed = true
	queue_free()
	return {"ok": true, "harvested": true, "hits": 3, "max_hits": 3, "drops": [{"id": "holz", "count": 2}, {"id": "stock", "count": 2}]}
