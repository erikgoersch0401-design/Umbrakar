class_name FaunaCreature
extends CharacterBody3D

## Lebendige Kreatur (Nutztiere, Wildtiere, Dorf-Zwerge, Insekten) fuer Phase 4.0.
## Laedt die geriggten Blender-GLBs aus assets/models/fauna/ mit eingebetteten
## AnimationPlayer-Clips, 3D-HP-Balken, KI-Zustandsmaschine, Treffer-Flash & Drops.

signal attacked_player(damage: float, source_label: String, knockback_dir: Vector3)
signal died(creature: FaunaCreature, drops: Array, world_pos: Vector3)
signal provoked(creature: FaunaCreature, herd_species: String)

enum AIState { IDLE, WANDER, ACTION, FLEE, CHASE, ATTACK, DEAD }

const FAUNA_COLLISION_LAYER := 4 # Layer 3 (nicht in SpringArm3D mask=1!)
const TERRAIN_COLLISION_MASK := 1

var creature_id: String = ""
var info: Dictionary = {}
var label: String = ""
var behavior: String = "passive"
var species: String = ""
var max_hp: float = 5.0
var current_hp: float = 5.0
var attack_damage: float = 0.0
var aggro_range: float = 0.0
var move_speed: float = 2.0
var run_speed: float = 4.2
var is_flying: bool = false
var is_dead: bool = false
var is_tamed: bool = false
var is_underground: bool = false
var chase_persistence_range: float = 0.0
var floor_y_hint: float = 0.0
var parent_creature: FaunaCreature = null
var spawn_origin := Vector3.ZERO
var spawn_cell_key: String = ""

var chunk_manager: ChunkManager = null
var player_ref: Node3D = null

var _state: int = AIState.IDLE
var _state_timer: float = 2.0
var _attack_cooldown: float = 0.0
var _hit_flash_timer: float = 0.0
var _knockback_vel := Vector3.ZERO
var _target_dir := Vector3.FORWARD
var _fly_alt: float = 2.0
var _aggro_active: bool = false
var _ug_anim_phase: float = 0.0
var _model_root: Node3D = null
var _anim_player: AnimationPlayer = null
var _mesh_instances: Array[MeshInstance3D] = []
var _hp_bar_root: Node3D = null
var _hp_fill_mi: MeshInstance3D = null
var _hp_fill_mat: ShaderMaterial = null
var _current_clip: String = ""
var _rng := RandomNumberGenerator.new()


func setup_underground(p_id: String, spec: Dictionary, p_pos: Vector3, p_chunk_manager: ChunkManager, p_player: Node3D = null, p_cell_key: String = "") -> bool:
	creature_id = p_id
	info = spec.duplicate(true)
	is_underground = true
	label = str(info.get("label", p_id))
	behavior = str(info.get("behavior", "territorial"))
	species = str(info.get("species", p_id))
	max_hp = float(info.get("max_hp", 6.0))
	current_hp = max_hp
	attack_damage = float(info.get("attack_damage", 1.2))
	aggro_range = float(info.get("aggro_range", 14.0))
	chase_persistence_range = float(info.get("chase_persistence_range", 30.0))
	move_speed = float(info.get("move_speed", 2.4))
	run_speed = float(info.get("run_speed", 4.6))
	is_flying = false
	floor_y_hint = p_pos.y
	chunk_manager = p_chunk_manager
	player_ref = p_player
	parent_creature = null
	spawn_cell_key = p_cell_key
	spawn_origin = p_pos
	_rng.seed = hash("ug_%s_%d_%d" % [p_id, int(round(p_pos.x * 10.0)), int(round(p_pos.z * 10.0))])
	name = "UndergroundMob_%s" % p_id
	collision_layer = FAUNA_COLLISION_LAYER
	collision_mask = TERRAIN_COLLISION_MASK
	set_meta("fauna_creature", self)
	global_position = p_pos
	_model_root = _build_underground_mesh(p_id)
	add_child(_model_root)
	var sz: Vector3 = info.get("size", Vector3(0.85, 1.2, 0.85))
	var col_s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(0.55, sz.x), maxf(0.65, sz.y), maxf(0.55, sz.z))
	col_s.shape = box
	col_s.position = Vector3(0.0, box.size.y * 0.5, 0.0)
	add_child(col_s)
	_build_hp_bar(maxf(0.95, sz.y + 0.35), clampf(sz.x * 1.15, 0.65, 1.35))
	_set_state(AIState.WANDER, _rng.randf_range(1.5, 3.5))
	rotation.y = _rng.randf_range(0.0, TAU)
	return true


func force_aggro_player() -> void:
	if is_dead:
		return
	_aggro_active = true
	_set_state(AIState.CHASE, 12.0)


func _build_underground_mesh(mob_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "UGMesh"
	var body_col := Color(0.24, 0.24, 0.26)
	var accent_col := Color(0.95, 0.62, 0.20)
	var accent_em := 1.4
	match mob_id:
		"bunker_wache":
			body_col = Color(0.20, 0.24, 0.28)
			accent_col = Color(1.0, 0.16, 0.12)
			accent_em = 2.6
		"kristall_hetzer":
			body_col = Color(0.22, 0.30, 0.44)
			accent_col = Color(0.26, 0.90, 1.0)
			accent_em = 2.2
		"tiefenfels_schatten":
			body_col = Color(0.14, 0.16, 0.22)
			accent_col = Color(0.58, 0.72, 1.0)
			accent_em = 1.8
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = body_col
	bmat.roughness = 0.68
	bmat.metallic = 0.55 if mob_id == "bunker_wache" else 0.12
	var amat := StandardMaterial3D.new()
	amat.albedo_color = accent_col
	amat.emission_enabled = true
	amat.emission = accent_col
	amat.emission_energy_multiplier = accent_em

	var add_part := func(sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.material_override = mat
		mi.position = pos
		mi.rotation_degrees = rot_deg
		root.add_child(mi)
		_mesh_instances.append(mi)

	if mob_id == "bunker_wache":
		add_part.call(Vector3(0.22, 0.78, 0.22), Vector3(-0.18, 0.39, 0.0), bmat)
		add_part.call(Vector3(0.22, 0.78, 0.22), Vector3(0.18, 0.39, 0.0), bmat)
		add_part.call(Vector3(0.62, 0.72, 0.36), Vector3(0.0, 1.12, 0.0), bmat)
		add_part.call(Vector3(0.42, 0.38, 0.40), Vector3(0.0, 1.66, 0.0), bmat)
		add_part.call(Vector3(0.36, 0.10, 0.08), Vector3(0.0, 1.68, -0.21), amat)
		add_part.call(Vector3(0.16, 0.58, 0.16), Vector3(-0.40, 1.10, 0.0), bmat)
		add_part.call(Vector3(0.16, 0.58, 0.16), Vector3(0.40, 1.10, 0.0), bmat)
	elif mob_id == "kristall_hetzer":
		add_part.call(Vector3(0.68, 0.44, 1.05), Vector3(0.0, 0.58, 0.0), bmat)
		for lx in [-0.30, 0.30]:
			for lz in [-0.34, 0.34]:
				add_part.call(Vector3(0.14, 0.50, 0.14), Vector3(lx, 0.25, lz), bmat)
		add_part.call(Vector3(0.18, 0.62, 0.18), Vector3(-0.14, 0.98, 0.12), amat, Vector3(14.0, 0.0, -18.0))
		add_part.call(Vector3(0.18, 0.54, 0.18), Vector3(0.16, 0.94, -0.18), amat, Vector3(-12.0, 0.0, 16.0))
		add_part.call(Vector3(0.34, 0.12, 0.10), Vector3(0.0, 0.64, -0.54), amat)
	else:
		add_part.call(Vector3(0.76, 0.42, 0.98), Vector3(0.0, 0.44, 0.0), bmat)
		for lx in [-0.38, 0.38]:
			for lz in [-0.32, 0.32]:
				add_part.call(Vector3(0.14, 0.36, 0.14), Vector3(lx, 0.18, lz), bmat)
		add_part.call(Vector3(0.14, 0.10, 0.08), Vector3(-0.16, 0.52, -0.50), amat)
		add_part.call(Vector3(0.14, 0.10, 0.08), Vector3(0.16, 0.52, -0.50), amat)
		if mob_id == "tiefenfels_schatten":
			add_part.call(Vector3(0.16, 0.42, 0.16), Vector3(0.0, 0.80, 0.05), amat, Vector3(-14.0, 0.0, 0.0))
	return root


func setup(p_id: String, p_pos: Vector3, p_chunk_manager: ChunkManager, p_player: Node3D = null, p_parent: FaunaCreature = null, p_cell_key: String = "") -> bool:
	creature_id = p_id
	info = FaunaCatalog.get_info(p_id)
	if info.is_empty():
		return false
	label = str(info.get("label", p_id))
	behavior = str(info.get("behavior", "passive"))
	species = str(info.get("species", p_id))
	max_hp = float(info.get("max_hp", 5.0))
	current_hp = max_hp
	attack_damage = float(info.get("attack_damage", 0.0))
	aggro_range = float(info.get("aggro_range", 0.0))
	move_speed = float(info.get("move_speed", 2.0))
	run_speed = float(info.get("run_speed", 4.2))
	is_flying = bool(info.get("flying", false))
	chunk_manager = p_chunk_manager
	player_ref = p_player
	parent_creature = p_parent
	spawn_cell_key = p_cell_key
	spawn_origin = p_pos
	_rng.seed = hash("%s_%d_%d" % [p_id, int(round(p_pos.x * 10.0)), int(round(p_pos.z * 10.0))])
	_fly_alt = _rng.randf_range(1.4, 3.8) if is_flying else 0.0

	name = "Fauna_%s" % p_id
	collision_layer = FAUNA_COLLISION_LAYER
	collision_mask = TERRAIN_COLLISION_MASK
	set_meta("fauna_creature", self)

	global_position = p_pos
	_model_root = FaunaCatalog.instantiate_model(p_id)
	if _model_root == null:
		return false
	# glTF +Z -> Godot -Z (identisch zu PlayerAvatar.gd & FAUNA_BIOME_MAPPING.json)
	_model_root.rotation.y = PI
	add_child(_model_root)
	_collect_model_nodes(_model_root)
	_prepare_animations()

	# Treffer-/Kollisions-Box (mindestens 0.45 m fuer gute Spielbarkeit bei Insekten/Kueken)
	var sz: Vector3 = info.get("size", Vector3(0.7, 1.0, 1.0))
	var col_s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(0.48, sz.x * 0.95), maxf(0.48, sz.y), maxf(0.48, sz.z * 0.95))
	col_s.shape = box
	col_s.position = Vector3(0.0, box.size.y * 0.5, 0.0)
	add_child(col_s)

	_build_hp_bar(maxf(0.65, sz.y + 0.35), clampf(sz.x * 1.1, 0.55, 1.35))
	_set_state(AIState.WANDER if is_flying else AIState.IDLE, _rng.randf_range(1.2, 4.0))
	rotation.y = _rng.randf_range(0.0, TAU)
	return true


var _lod_accum: float = 0.0
var _lod_shadow_on: bool = true


func _collect_model_nodes(node: Node) -> void:
	if node is AnimationPlayer and _anim_player == null:
		_anim_player = node as AnimationPlayer
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.visibility_range_end = 96.0
		mi.visibility_range_end_margin = 16.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_mesh_instances.append(mi)
	for ch in node.get_children():
		_collect_model_nodes(ch)


func _prepare_animations() -> void:
	if _anim_player == null:
		return
	var loop_names := ["idle", "walk", "fly", "slither", "crawl", "eat", "peck", "hover"]
	for anim_name in _anim_player.get_animation_list():
		var anim := _anim_player.get_animation(anim_name)
		if anim == null:
			continue
		var low := str(anim_name).to_lower()
		for ln in loop_names:
			if low.contains(ln):
				anim.loop_mode = Animation.LOOP_LINEAR
				break


func _play_clip(role: String, speed_scale: float = 1.0) -> void:
	if _anim_player == null:
		return
	var anims: Dictionary = info.get("anims", {})
	var target := str(anims.get(role, ""))
	if target.is_empty() or not _anim_player.has_animation(target):
		var all := _anim_player.get_animation_list()
		if all.is_empty():
			return
		target = str(all[0])
	if _current_clip != target:
		_current_clip = target
		_anim_player.play(target, 0.18, speed_scale)
	else:
		_anim_player.speed_scale = speed_scale


func get_animation_names() -> PackedStringArray:
	if _anim_player == null:
		return PackedStringArray()
	return _anim_player.get_animation_list()


func _build_hp_bar(y_off: float, width: float) -> void:
	_hp_bar_root = Node3D.new()
	_hp_bar_root.name = "HPBar"
	_hp_bar_root.position = Vector3(0.0, y_off, 0.0)
	_hp_bar_root.visible = false
	add_child(_hp_bar_root)

	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;

uniform float ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fill_color : source_color = vec4(0.88, 0.24, 0.22, 0.98);
uniform vec4 bg_color : source_color = vec4(0.04, 0.06, 0.09, 0.92);
uniform vec4 border_color : source_color = vec4(0.79, 0.62, 0.33, 0.85);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz), 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz), 0.0),
		vec4(normalize(INV_VIEW_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	float bx = 0.022;
	float by = 0.14;
	if (UV.x < bx || UV.x > (1.0 - bx) || UV.y < by || UV.y > (1.0 - by)) {
		ALBEDO = border_color.rgb;
		ALPHA = border_color.a;
	} else {
		float ix = (UV.x - bx) / (1.0 - 2.0 * bx);
		if (ix <= ratio) {
			ALBEDO = fill_color.rgb;
			ALPHA = fill_color.a;
		} else {
			ALBEDO = bg_color.rgb;
			ALPHA = bg_color.a;
		}
	}
}
"""
	_hp_fill_mat = ShaderMaterial.new()
	_hp_fill_mat.shader = shader
	_hp_fill_mat.render_priority = 12
	_hp_fill_mat.set_shader_parameter("ratio", 1.0)
	_hp_fill_mat.set_shader_parameter("fill_color", Color(0.88, 0.24, 0.22, 0.98))

	_hp_fill_mi = MeshInstance3D.new()
	var bar_q := QuadMesh.new()
	bar_q.size = Vector2(width, 0.12)
	bar_q.material = _hp_fill_mat
	_hp_fill_mi.mesh = bar_q
	_hp_fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_root.add_child(_hp_fill_mi)


func _update_hp_bar() -> void:
	if _hp_bar_root == null or _hp_fill_mi == null or _hp_fill_mat == null:
		return
	var ratio := clampf(current_hp / maxf(0.1, max_hp), 0.0, 1.0)
	_hp_bar_root.visible = (not is_dead) and (ratio < 0.999)
	_hp_fill_mat.set_shader_parameter("ratio", ratio)
	var col := Color(0.28, 0.84, 0.42, 0.98) if ratio > 0.55 else (Color(0.95, 0.72, 0.20, 0.98) if ratio > 0.28 else Color(0.92, 0.22, 0.20, 0.98))
	_hp_fill_mat.set_shader_parameter("fill_color", col)


func set_hit_flash(active: bool) -> void:
	for mi in _mesh_instances:
		if mi != null and is_instance_valid(mi):
			if active:
				var fm := StandardMaterial3D.new()
				fm.albedo_color = Color(1.0, 0.25, 0.22)
				fm.emission_enabled = true
				fm.emission = Color(1.0, 0.20, 0.14)
				fm.emission_energy_multiplier = 1.6
				mi.material_overlay = fm
			else:
				mi.material_overlay = null


func alert_herd(attacker_pos: Vector3) -> void:
	if is_dead or behavior != "herd_defensive":
		return
	_aggro_active = true
	var away := global_position - attacker_pos
	away.y = 0.0
	if away.length_squared() > 0.01:
		_target_dir = -away.normalized()
	_set_state(AIState.CHASE, 8.0)


func is_hostile_behavior() -> bool:
	return behavior == "territorial" or behavior == "ambush"


func is_interactable_npc() -> bool:
	return (behavior == "friendly_npc" or behavior == "tameable_pack") and not is_dead


func get_target_hud_text() -> String:
	if is_dead:
		return ""
	if behavior == "friendly_npc":
		return "%s (Freundlich) · [E] Sprechen" % label
	if behavior == "tameable_pack":
		if is_tamed:
			return "%s (Begleiter) · %.0f/%.0f LP · [E] Streicheln" % [label, current_hp, max_hp]
		return "%s · %.0f/%.0f LP · [E] Füttern · LMB Angreifen" % [label, current_hp, max_hp]
	if is_hostile_behavior() or _aggro_active:
		return "%s (Wehrhaft) · %.1f/%.0f LP · LMB Angreifen" % [label, current_hp, max_hp]
	return "%s · %.1f/%.0f LP · LMB Angreifen" % [label, current_hp, max_hp]


func take_damage(amount: float, attacker_pos: Vector3, _source_name: String = "") -> Dictionary:
	if is_dead:
		return {"ok": false, "killed": false, "drops": []}
	if behavior == "friendly_npc":
		return {"ok": false, "killed": false, "protected": true, "drops": [], "message": "%s ist freundlich und gehört zum Dorf." % label}
	var dmg := maxf(0.1, amount)
	current_hp = maxf(0.0, current_hp - dmg)
	_hit_flash_timer = 0.16
	set_hit_flash(true)
	_update_hp_bar()

	var kb := global_position - attacker_pos
	kb.y = 0.0
	if kb.length_squared() < 0.001:
		kb = Vector3.FORWARD
	kb = kb.normalized()
	_knockback_vel = kb * (4.5 if not is_flying else 2.5)

	if current_hp <= 0.0:
		is_dead = true
		_state = AIState.DEAD
		collision_layer = 0
		if _hp_bar_root != null:
			_hp_bar_root.visible = false
		var rolled_drops := _roll_drops()
		died.emit(self, rolled_drops, global_position)
		if is_inside_tree():
			var tw := create_tween()
			tw.tween_property(self, "rotation:z", PI * 0.48, 0.28)
			tw.tween_interval(0.35)
			tw.tween_callback(queue_free)
		return {"ok": true, "killed": true, "hp": 0.0, "max_hp": max_hp, "drops": rolled_drops, "label": label}

	# Reaktion auf Schaden
	if behavior == "herd_defensive" or behavior == "territorial" or behavior == "ambush":
		_aggro_active = true
		_set_state(AIState.CHASE, 8.0)
		if behavior == "herd_defensive":
			provoked.emit(self, species)
	else:
		_target_dir = kb
		_set_state(AIState.FLEE, 4.5)
	return {"ok": true, "killed": false, "hp": current_hp, "max_hp": max_hp, "drops": [], "label": label}


func _roll_drops() -> Array:
	var out: Array = []
	var defs: Array = info.get("drops", [])
	for d in defs:
		var qty := _rng.randi_range(int(d.get("min", 1)), int(d.get("max", 1)))
		if qty > 0:
			out.append({"id": str(d["id"]), "count": qty})
	return out


func _set_state(new_state: int, duration: float) -> void:
	_state = new_state
	_state_timer = duration
	match new_state:
		AIState.IDLE:
			_play_clip("idle", 1.0)
		AIState.WANDER:
			_play_clip("move", 1.0)
		AIState.ACTION:
			_play_clip("action", 1.0)
		AIState.FLEE:
			_play_clip("move", 1.65)
		AIState.CHASE:
			_play_clip("move", 1.45)
		AIState.ATTACK:
			_play_clip("action", 1.25)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var player_dist := 9999.0
	var to_player := Vector3.ZERO
	if player_ref != null and is_instance_valid(player_ref):
		to_player = player_ref.global_position - global_position
		to_player.y = 0.0
		player_dist = to_player.length()

	# Distance-LOD & Schatten-Hysterese (schuetzt CPU/GPU bei bis zu 24 Tieren)
	if _lod_shadow_on and player_dist > 38.0:
		_lod_shadow_on = false
		for mi in _mesh_instances:
			if mi != null and is_instance_valid(mi):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif not _lod_shadow_on and player_dist < 34.0:
		_lod_shadow_on = true
		for mi in _mesh_instances:
			if mi != null and is_instance_valid(mi):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	var step_dt := delta
	if player_dist > 62.0 and not _aggro_active:
		if _anim_player != null and _anim_player.active:
			_anim_player.active = false
		_lod_accum += delta
		if _lod_accum < 0.20:
			return
		step_dt = _lod_accum
		_lod_accum = 0.0
	elif player_dist > 24.0 and not _aggro_active:
		if _anim_player != null and not _anim_player.active:
			_anim_player.active = true
		_lod_accum += delta
		if _lod_accum < 0.066:
			return
		step_dt = _lod_accum
		_lod_accum = 0.0
	else:
		if _anim_player != null and not _anim_player.active:
			_anim_player.active = true
		_lod_accum = 0.0

	delta = step_dt
	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0:
			set_hit_flash(false)
	if _attack_cooldown > 0.0:
		_attack_cooldown -= delta

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 16.0 * delta)
	_state_timer -= delta

	# Zustaende bewerten
	var drop_aggro_dist := maxf(chase_persistence_range, maxf(aggro_range * 1.9, 18.0))
	if is_hostile_behavior() and attack_damage > 0.0 and player_dist <= aggro_range:
		_aggro_active = true
		if _state != AIState.CHASE and _state != AIState.ATTACK:
			_set_state(AIState.CHASE, 5.0)
	elif _aggro_active and player_dist > drop_aggro_dist:
		_aggro_active = false
		_set_state(AIState.IDLE, 2.0)

	if behavior == "shy_flee" and player_dist < 6.5 and _state != AIState.FLEE:
		_target_dir = (-to_player).normalized() if player_dist > 0.05 else Vector3.FORWARD
		_set_state(AIState.FLEE, 3.2)

	if behavior == "friendly_npc" and player_dist < 5.5 and _state != AIState.ACTION:
		_set_state(AIState.ACTION, 2.4)
		if player_dist > 0.2:
			rotation.y = atan2(-to_player.x, -to_player.z)

	var desired_h := Vector3.ZERO
	match _state:
		AIState.IDLE, AIState.ACTION:
			if _state_timer <= 0.0:
				var pick := _rng.randf()
				if pick < 0.55 or (parent_creature != null and is_instance_valid(parent_creature)):
					var ang := _rng.randf_range(0.0, TAU)
					_target_dir = Vector3(sin(ang), 0.0, cos(ang))
					_set_state(AIState.WANDER, _rng.randf_range(2.2, 5.0))
				elif pick < 0.80:
					_set_state(AIState.ACTION, _rng.randf_range(2.0, 4.0))
				else:
					_set_state(AIState.IDLE, _rng.randf_range(2.0, 4.5))
		AIState.WANDER:
			if is_tamed and player_ref != null and is_instance_valid(player_ref) and player_dist > 4.2:
				_target_dir = to_player.normalized()
				desired_h = _target_dir * (move_speed * 1.45 if player_dist > 7.5 else move_speed)
			elif parent_creature != null and is_instance_valid(parent_creature):
				var to_par := parent_creature.global_position - global_position
				to_par.y = 0.0
				if to_par.length() > 3.2:
					_target_dir = to_par.normalized()
					desired_h = _target_dir * (move_speed * 1.2)
				else:
					desired_h = _target_dir * (move_speed * 0.5)
			else:
				var from_home := global_position - spawn_origin
				from_home.y = 0.0
				if from_home.length() > 16.0:
					_target_dir = (-from_home).normalized()
				desired_h = _target_dir * move_speed
			if _state_timer <= 0.0:
				if is_flying:
					var ang2 := _rng.randf_range(0.0, TAU)
					_target_dir = Vector3(sin(ang2), 0.0, cos(ang2))
					_fly_alt = _rng.randf_range(1.4, 3.8)
					_set_state(AIState.WANDER, _rng.randf_range(2.5, 5.5))
				else:
					_set_state(AIState.IDLE, _rng.randf_range(1.8, 3.8))
		AIState.FLEE:
			if player_dist > 0.05 and player_dist < 14.0:
				_target_dir = (-to_player).normalized()
			desired_h = _target_dir * run_speed
			if _state_timer <= 0.0:
				_set_state(AIState.IDLE, 2.0)
		AIState.CHASE:
			if player_ref == null or not is_instance_valid(player_ref):
				_set_state(AIState.IDLE, 1.5)
			elif player_dist <= 2.35 and attack_damage > 0.0:
				_target_dir = to_player.normalized() if player_dist > 0.05 else Vector3.FORWARD
				_set_state(AIState.ATTACK, 0.55)
				if _attack_cooldown <= 0.0:
					_attack_cooldown = 1.35
					attacked_player.emit(attack_damage, label, _target_dir)
			else:
				_target_dir = to_player.normalized() if player_dist > 0.05 else Vector3.FORWARD
				desired_h = _target_dir * run_speed
		AIState.ATTACK:
			if _state_timer <= 0.0:
				_set_state(AIState.CHASE if _aggro_active else AIState.IDLE, 2.0)

	# Wasser-Vermeidung nur fuer Oberflaechen-Landtiere; Wand-Check fuer Unterwelt-Mobs
	if is_underground and chunk_manager != null and chunk_manager.generator != null and desired_h.length_squared() > 0.01:
		var look_p := global_position + desired_h.normalized() * 0.95 + Vector3(0.0, 0.9, 0.0)
		if chunk_manager.generator.sample_density(look_p.x, look_p.y, look_p.z) >= 0.25:
			_target_dir = -_target_dir
			desired_h = _target_dir * move_speed * 0.4
	elif not is_flying and chunk_manager != null and desired_h.length_squared() > 0.01:
		var look_x := global_position.x + desired_h.x * 0.85
		var look_z := global_position.z + desired_h.z * 0.85
		var look_sy := chunk_manager.get_surface_height_world(look_x, look_z)
		if look_sy < float(TerrainGenerator.SEA_LEVEL) + 0.35:
			_target_dir = -_target_dir
			desired_h = _target_dir * move_speed * 0.5

	var step_h := desired_h + _knockback_vel
	if is_underground:
		velocity.x = step_h.x
		velocity.z = step_h.z
		velocity.y = maxf(velocity.y - 16.0 * delta, -12.0)
		if is_on_floor():
			velocity.y = 0.0
		if is_inside_tree():
			move_and_slide()
		else:
			global_position.x += step_h.x * delta
			global_position.z += step_h.z * delta
		# Sicherheits-Bodenlimit verhindert Durchfallen unter die Kammer-Sohle
		if global_position.y < floor_y_hint - 2.5:
			global_position.y = floor_y_hint
			velocity.y = 0.0
		if _model_root != null and step_h.length_squared() > 0.08:
			_ug_anim_phase += delta * (9.0 if _state == AIState.CHASE else 5.5)
			_model_root.position.y = absf(sin(_ug_anim_phase)) * 0.08
	else:
		global_position.x += step_h.x * delta
		global_position.z += step_h.z * delta

	if step_h.length_squared() > 0.08:
		var target_yaw := atan2(-step_h.x, -step_h.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 7.5))

	# Saubere Bodenhaftung / Flughoehe ohne Clipping (nur Oberflaeche!)
	if not is_underground and chunk_manager != null:
		var ground_y := chunk_manager.get_surface_height_world(global_position.x, global_position.z)
		if is_flying:
			var target_y := maxf(ground_y, float(TerrainGenerator.SEA_LEVEL)) + _fly_alt + sin(float(Time.get_ticks_msec()) * 0.004) * 0.25
			global_position.y = lerpf(global_position.y, target_y, minf(1.0, delta * 4.0))
		else:
			var target_gy := maxf(ground_y, float(TerrainGenerator.SEA_LEVEL) + 0.15)
			global_position.y = lerpf(global_position.y, target_gy, minf(1.0, delta * 14.0))
