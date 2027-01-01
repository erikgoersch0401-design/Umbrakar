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
const BirdWingModifierRef := preload("res://scripts/world/BirdWingModifier.gd")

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
var is_guard_post: bool = false
var guard_post_id: String = ""
var guard_facing_yaw: float = 0.0
var chase_persistence_range: float = 0.0
var floor_y_hint: float = 0.0
var parent_creature: FaunaCreature = null
var spawn_origin := Vector3.ZERO
var spawn_cell_key: String = ""

var difficulty: String = "Normal"
var base_aggro_range: float = 0.0
var chunk_manager: ChunkManager = null
var world_structures: WorldStructures = null
var player_ref: Node3D = null
var villager_friendly: bool = false
var pen_enabled: bool = false
var pen_center: Vector3 = Vector3.ZERO
var pen_yaw_deg: float = 0.0
var pen_half_x: float = 3.0
var pen_half_z: float = 2.9
var pen_gate_door: BuildingDoor = null


func set_world_structures(ws: WorldStructures) -> void:
	world_structures = ws


func configure_pen(center: Vector3, yaw_deg: float, half_x: float, half_z: float, gate: BuildingDoor = null) -> void:
	pen_enabled = true
	villager_friendly = true
	pen_center = center
	pen_yaw_deg = yaw_deg
	pen_half_x = maxf(1.2, half_x)
	pen_half_z = maxf(1.2, half_z)
	pen_gate_door = gate
	spawn_origin = center
	behavior = "passive"
	move_speed = minf(move_speed, 1.35)


func _get_effective_difficulty() -> String:
	if player_ref != null and is_instance_valid(player_ref) and "difficulty" in player_ref:
		return DifficultyRules.normalize(str(player_ref.difficulty))
	return DifficultyRules.normalize(difficulty)


func _is_peaceful_mode() -> bool:
	return not DifficultyRules.are_mobs_hostile(_get_effective_difficulty())


func set_difficulty(diff: String) -> void:
	difficulty = DifficultyRules.normalize(diff)
	aggro_range = base_aggro_range * DifficultyRules.get_aggro_range_multiplier(difficulty)
	if not DifficultyRules.are_mobs_hostile(difficulty):
		_aggro_active = false
		if _state == AIState.CHASE or _state == AIState.ATTACK:
			_set_state(AIState.WANDER if is_flying else AIState.IDLE, 2.0)

var _state: int = AIState.IDLE
var _state_timer: float = 2.0
var _attack_cooldown: float = 0.0
var _hit_flash_timer: float = 0.0
var _knockback_vel := Vector3.ZERO
var _target_dir := Vector3.FORWARD
var _fly_alt: float = 2.0
var _fly_alt_boost: float = 0.0
var _fly_bank_rad: float = 0.0
var _fly_pitch_rad: float = 0.0
var _wing_mod: SkeletonModifier3D = null
var _building_avoidance_count: int = 0
var _aggro_active: bool = false
var _ug_anim_phase: float = 0.0
var _model_root: Node3D = null
var _skeleton: Skeleton3D = null
var _anim_player: AnimationPlayer = null
var _mesh_instances: Array[MeshInstance3D] = []
var _hp_bar_root: Node3D = null
var _hp_fill_mi: MeshInstance3D = null
var _hp_fill_mat: ShaderMaterial = null
var _current_clip: String = ""
var _rng := RandomNumberGenerator.new()
var _vocal_timer: float = 6.0

# Etappe 3: O(1) Bodenhaftung am Hang, Schritt-Synchronisation & natuerliche Kopfbewegung
var _body_half_len: float = 0.45
var _body_half_wid: float = 0.28
var _body_height: float = 0.90
var _stride_ref_speed: float = 2.0
var _cur_move_speed: float = 0.0
var _slope_up_cur: Vector3 = Vector3.UP
var _slope_pitch_rad: float = 0.0
var _slope_roll_rad: float = 0.0
var _turn_rate_signed: float = 0.0
var _head_bone_idx: int = -1
var _neck_bone_idx: int = -1
var _gaze_timer: float = 1.8
var _gaze_yaw_target: float = 0.0
var _gaze_pitch_target: float = 0.0
var _gaze_yaw_cur: float = 0.0
var _gaze_pitch_cur: float = 0.0
var _steer_side_pref: float = 1.0
var _ground_sample_accum: float = 0.0
var _ground_cache_valid: bool = false
var _ground_last_x: float = 1e9
var _ground_last_z: float = 1e9
var _ground_last_yaw: float = 1e9
var _cached_h_c: float = 64.0
var _cached_target_gy: float = 64.0
var _cached_raw_pitch: float = 0.0
var _cached_raw_roll: float = 0.0
var _obs_check_accum: float = 0.0
var _obs_blocked_timer: float = 0.0
var _water_check_accum: float = 0.0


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
	base_aggro_range = aggro_range
	chase_persistence_range = float(info.get("chase_persistence_range", 30.0))
	move_speed = float(info.get("move_speed", 2.4))
	run_speed = float(info.get("run_speed", 4.6))
	is_flying = false
	is_guard_post = bool(info.get("is_guard_post", false))
	guard_post_id = str(info.get("guard_post_id", ""))
	guard_facing_yaw = float(info.get("guard_facing_yaw", 0.0))
	floor_y_hint = p_pos.y
	chunk_manager = p_chunk_manager
	player_ref = p_player
	parent_creature = null
	spawn_cell_key = p_cell_key
	spawn_origin = p_pos
	set_difficulty(_get_effective_difficulty())
	_rng.seed = hash("ug_%s_%d_%d" % [p_id, int(round(p_pos.x * 10.0)), int(round(p_pos.z * 10.0))])
	name = "UndergroundMob_%s" % (guard_post_id if not guard_post_id.is_empty() else p_id)
	collision_layer = FAUNA_COLLISION_LAYER
	collision_mask = TERRAIN_COLLISION_MASK
	set_meta("fauna_creature", self)
	global_position = p_pos
	_model_root = _build_underground_mesh(p_id)
	add_child(_model_root)
	_collect_model_nodes(_model_root)
	_prepare_animations()
	var sz: Vector3 = info.get("size", Vector3(0.85, 1.2, 0.85))
	var col_s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(0.55, sz.x), maxf(0.65, sz.y), maxf(0.55, sz.z))
	col_s.shape = box
	col_s.position = Vector3(0.0, box.size.y * 0.5, 0.0)
	add_child(col_s)
	_build_hp_bar(maxf(0.95, sz.y + 0.35), clampf(sz.x * 1.15, 0.65, 1.35))
	if is_guard_post:
		rotation.y = guard_facing_yaw
		_set_state(AIState.IDLE, 4.0)
	else:
		_set_state(AIState.WANDER, _rng.randf_range(1.5, 3.5))
		rotation.y = _rng.randf_range(0.0, TAU)
	return true


func force_aggro_player() -> void:
	if is_dead or _is_peaceful_mode():
		return
	_aggro_active = true
	_set_state(AIState.CHASE, 12.0)


static var _ug_mat_cache: Dictionary = {}
static var _ug_glb_cache: Dictionary = {}


static func _get_ug_pbr_mat(key: String, diff_p: String, nor_p: String, rough_p: String, tint: Color, rough_v: float, metal_v: float, tri_scale: float = 1.0, em_col: Color = Color.BLACK, em_e: float = 0.0) -> StandardMaterial3D:
	if _ug_mat_cache.has(key):
		return _ug_mat_cache[key]
	var m := StandardMaterial3D.new()
	if not diff_p.is_empty() and ResourceLoader.exists(diff_p):
		m.albedo_texture = ResourceLoader.load(diff_p) as Texture2D
	m.albedo_color = tint
	if not nor_p.is_empty() and ResourceLoader.exists(nor_p):
		m.normal_enabled = true
		m.normal_texture = ResourceLoader.load(nor_p) as Texture2D
	if not rough_p.is_empty() and ResourceLoader.exists(rough_p):
		m.roughness_texture = ResourceLoader.load(rough_p) as Texture2D
	m.roughness = rough_v
	m.metallic = metal_v
	if tint.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if em_e > 0.01:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = em_e
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * tri_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_ug_mat_cache[key] = m
	return m


static func _load_ug_glb(path: String) -> Node3D:
	if not _ug_glb_cache.has(path):
		if not ResourceLoader.exists(path):
			return null
		_ug_glb_cache[path] = ResourceLoader.load(path)
	var res = _ug_glb_cache[path]
	if not (res is PackedScene):
		return null
	return (res as PackedScene).instantiate() as Node3D


static func _override_rig_material(node: Node, body_mat: Material, eye_mat: Material = null) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var base := mi.get_active_material(s)
				var mn := base.resource_name.to_lower() if base != null else ""
				if eye_mat != null and (mn.contains("eye") or mn.contains("pupil")):
					mi.set_surface_override_material(s, eye_mat)
				else:
					mi.set_surface_override_material(s, body_mat)
	for ch in node.get_children():
		_override_rig_material(ch, body_mat, eye_mat)


static func _apply_armored_guard_pbr(node: Node, steel_dark: Material, steel_trim: Material, brass_mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var base := mi.get_active_material(0)
			var mn := base.resource_name.to_lower() if base != null else ""
			if mn.contains("armorsteeldark"):
				mi.material_override = steel_dark
			elif mn.contains("armorsteeltrim") or mn.contains("weaponsteelblade"):
				mi.material_override = steel_trim
			elif mn.contains("armorbrass"):
				mi.material_override = brass_mat
	for ch in node.get_children():
		_apply_armored_guard_pbr(ch, steel_dark, steel_trim, brass_mat)


func _build_underground_mesh(mob_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "UGMesh"

	if mob_id == "kristall_hetzer":
		var rig := _load_ug_glb("res://assets/models/fauna/02_wildtiere_zwerge/polarfuchs.glb")
		if rig == null:
			rig = _load_ug_glb("res://assets/models/fauna/02_wildtiere_zwerge/husky.glb")
		if rig != null:
			rig.scale = Vector3(1.22, 1.18, 1.22)
			rig.rotation.y = PI
			var body_m := _get_ug_pbr_mat(
				"kh_body_ice",
				"res://assets/textures/pbr/basalt_diff.jpg",
				"res://assets/textures/pbr/eis_gletscher_nor.jpg",
				"res://assets/textures/pbr/eis_gletscher_rough.jpg",
				Color(0.58, 0.76, 0.96), 0.30, 0.16, 1.8, Color(0.14, 0.28, 0.46), 0.22
			)
			var eye_m := _get_ug_pbr_mat("kh_eye", "", "", "", Color(0.42, 0.90, 1.0), 0.12, 0.0, 1.0, Color(0.32, 0.86, 1.0), 1.45)
			_override_rig_material(rig, body_m, eye_m)
			var base_info := FaunaCatalog.get_info("polarfuchs")
			if not base_info.is_empty() and base_info.has("anims"):
				info["anims"] = (base_info["anims"] as Dictionary).duplicate()
			root.add_child(rig)
			# Echte 3D-Kristallstacheln am Ruecken statt Neon-Balken!
			var shard_m := _get_ug_pbr_mat(
				"kh_shard",
				"res://assets/textures/pbr/eis_gletscher_diff.jpg",
				"res://assets/textures/pbr/eis_gletscher_nor.jpg",
				"res://assets/textures/pbr/eis_gletscher_rough.jpg",
				Color(0.46, 0.84, 1.0, 0.90), 0.16, 0.12, 1.2, Color(0.22, 0.72, 0.95), 0.45
			)
			var sp_specs := [
				{"pos": Vector3(0.0, 0.56, -0.10), "rot": Vector3(-16.0, 22.0, 8.0), "sc": 0.16},
				{"pos": Vector3(0.07, 0.52, 0.14), "rot": Vector3(18.0, 125.0, -14.0), "sc": 0.13},
				{"pos": Vector3(-0.07, 0.50, 0.28), "rot": Vector3(24.0, -64.0, 12.0), "sc": 0.11},
			]
			for s_spec in sp_specs:
				var shard := _load_ug_glb("res://assets/models/rocks/eis_kristall_formation.glb")
				if shard != null:
					shard.position = s_spec["pos"]
					shard.rotation_degrees = s_spec["rot"]
					shard.scale = Vector3.ONE * float(s_spec["sc"])
					_override_rig_material(shard, shard_m)
					root.add_child(shard)
			return root

	if mob_id == "fels_kriecher":
		var ant := _load_ug_glb("res://assets/models/fauna/03_insekten/insekt_ameise.glb")
		if ant != null:
			ant.scale = Vector3.ONE * 2.8
			ant.rotation.y = PI
			var body_m := _get_ug_pbr_mat(
				"fk_basalt",
				"res://assets/textures/pbr/basalt_diff.jpg",
				"res://assets/textures/pbr/basalt_nor.jpg",
				"res://assets/textures/pbr/basalt_rough.jpg",
				Color(0.56, 0.52, 0.48), 0.78, 0.10, 2.2
			)
			var eye_m := _get_ug_pbr_mat("fk_eye", "", "", "", Color(0.95, 0.62, 0.20), 0.2, 0.0, 1.0, Color(0.95, 0.55, 0.14), 1.3)
			_override_rig_material(ant, body_m, eye_m)
			var base_info := FaunaCatalog.get_info("insekt_ameise")
			if not base_info.is_empty() and base_info.has("anims"):
				info["anims"] = (base_info["anims"] as Dictionary).duplicate()
			root.add_child(ant)
			return root

	if mob_id == "tiefenfels_schatten":
		var wolf := _load_ug_glb("res://assets/models/fauna/02_wildtiere_zwerge/husky.glb")
		if wolf != null:
			wolf.scale = Vector3(1.12, 1.12, 1.12)
			wolf.rotation.y = PI
			var body_m := _get_ug_pbr_mat(
				"ts_obsidian",
				"res://assets/textures/pbr/basalt_diff.jpg",
				"res://assets/textures/pbr/basalt_nor.jpg",
				"res://assets/textures/pbr/basalt_rough.jpg",
				Color(0.24, 0.26, 0.36), 0.46, 0.18, 1.6
			)
			var eye_m := _get_ug_pbr_mat("ts_eye", "", "", "", Color(0.56, 0.78, 1.0), 0.12, 0.0, 1.0, Color(0.46, 0.70, 1.0), 1.6)
			_override_rig_material(wolf, body_m, eye_m)
			var base_info := FaunaCatalog.get_info("husky")
			if not base_info.is_empty() and base_info.has("anims"):
				info["anims"] = (base_info["anims"] as Dictionary).duplicate()
			root.add_child(wolf)
			return root

	# v0.54.0: bunker_wache nutzt geriggtes Vollruestungs-GLB auf Dorfbewohner-Proportionen (inkl. 15 Dark-Souls/Ganzkoerper-Animationen!)
	if mob_id == "bunker_wache":
		var guard_rig := _load_ug_glb("res://assets/models/npcs/bunker_wache_armored.glb")
		if guard_rig != null:
			guard_rig.scale = Vector3(1.04, 1.04, 1.04)
			guard_rig.rotation.y = PI
			var armor_steel_dark := _get_ug_pbr_mat(
				"bw_armored_steel_dark",
				"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_diff.jpg",
				"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_nor.jpg",
				"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_rough.png",
				Color(0.56, 0.64, 0.74), 0.34, 0.82, 2.2
			)
			var armor_steel_trim := _get_ug_pbr_mat(
				"bw_armored_steel_trim",
				"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_diff.jpg",
				"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_nor.jpg",
				"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_rough.png",
				Color(0.84, 0.89, 0.96), 0.26, 0.90, 2.4
			)
			var armor_brass := _get_ug_pbr_mat(
				"bw_armored_brass",
				"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_diff.jpg",
				"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_nor.jpg",
				"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_rough.png",
				Color(0.95, 0.80, 0.48), 0.30, 0.88, 2.2
			)
			_apply_armored_guard_pbr(guard_rig, armor_steel_dark, armor_steel_trim, armor_brass)
			info["anims"] = {
				"idle": "Schildblock",
				"guard": "Schildblock",
				"alert": "Idle",
				"move": "Walk_Run",
				"run": "Run",
				"action": "Schwertschwung",
				"combo": "Schwert_Kombo",
				"axe": "Axtschwung",
				"bow": "Bogen_Schiessen",
				"shovel": "Schaufeln",
				"jump": "Springen",
				"climb": "Klettern",
				"swim": "Brustschwimmen",
				"crouch": "Hocke",
				"hit": "Treffer",
				"death": "Tod",
			}
			root.add_child(guard_rig)
			return root

	# Fallback falls bunker_wache_armored.glb nicht vorhanden ist: skulpturierte PBR-Waechterfigur
	var steel_m := _get_ug_pbr_mat(
		"bw_steel",
		"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_diff.jpg",
		"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_nor.jpg",
		"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_rough.png",
		Color(0.92, 0.95, 0.98), 0.36, 0.58, 1.1
	)
	var rust_m := _get_ug_pbr_mat(
		"bw_rust",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_diff.jpg",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_nor.jpg",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_rough.png",
		Color(0.68, 0.62, 0.58), 0.58, 0.68, 1.2
	)
	var brass_m := _get_ug_pbr_mat(
		"bw_brass",
		"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_diff.jpg",
		"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_nor.jpg",
		"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_rough.png",
		Color(0.95, 0.82, 0.52), 0.34, 0.86, 1.4
	)
	var visor_m := _get_ug_pbr_mat("bw_visor_dark", "", "", "", Color(0.05, 0.06, 0.08), 0.08, 0.90)
	var strip_m := _get_ug_pbr_mat("bw_scanner", "", "", "", Color(1.0, 0.24, 0.14), 0.12, 0.0, 1.0, Color(1.0, 0.20, 0.10), 2.1)

	var add_m := func(mesh_res: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh_res
		mi.material_override = mat
		mi.position = pos
		mi.rotation_degrees = rot_deg
		root.add_child(mi)

	# Schwere Beine: Stiefel, Schienbeine, Kniegelenke, Oberschenkel
	for side_v in [-1.0, 1.0]:
		var s := float(side_v)
		var boot := CylinderMesh.new()
		boot.top_radius = 0.10
		boot.bottom_radius = 0.13
		boot.height = 0.18
		add_m.call(boot, Vector3(s * 0.19, 0.09, -0.02), rust_m)
		var shin := CylinderMesh.new()
		shin.top_radius = 0.105
		shin.bottom_radius = 0.09
		shin.height = 0.36
		add_m.call(shin, Vector3(s * 0.19, 0.34, 0.0), steel_m)
		var knee := SphereMesh.new()
		knee.radius = 0.10
		knee.height = 0.20
		add_m.call(knee, Vector3(s * 0.19, 0.54, -0.03), brass_m)
		var thigh := CapsuleMesh.new()
		thigh.radius = 0.105
		thigh.height = 0.38
		add_m.call(thigh, Vector3(s * 0.19, 0.72, 0.0), rust_m)

	# Becken & geformte Brustpanzerung
	var pelvis := CylinderMesh.new()
	pelvis.top_radius = 0.24
	pelvis.bottom_radius = 0.21
	pelvis.height = 0.22
	add_m.call(pelvis, Vector3(0.0, 0.90, 0.0), rust_m)
	var torso := CapsuleMesh.new()
	torso.radius = 0.28
	torso.height = 0.78
	add_m.call(torso, Vector3(0.0, 1.24, 0.0), steel_m, Vector3(0.0, 0.0, 90.0))
	var chest := CylinderMesh.new()
	chest.top_radius = 0.31
	chest.bottom_radius = 0.24
	chest.height = 0.46
	chest.radial_segments = 10
	add_m.call(chest, Vector3(0.0, 1.22, -0.04), steel_m)
	# Ruecken-Reaktor mit Messing-Auspuffrohren
	var pack := CapsuleMesh.new()
	pack.radius = 0.15
	pack.height = 0.46
	add_m.call(pack, Vector3(0.0, 1.26, 0.26), rust_m)
	for ex_s in [-0.10, 0.10]:
		var stack := CylinderMesh.new()
		stack.top_radius = 0.04
		stack.bottom_radius = 0.05
		stack.height = 0.36
		add_m.call(stack, Vector3(float(ex_s), 1.56, 0.29), brass_m)

	# Schulterpanzer, Arme, Gelenke & Elektroschlagstock rechts
	for side_v in [-1.0, 1.0]:
		var s := float(side_v)
		var pauldron := SphereMesh.new()
		pauldron.radius = 0.17
		pauldron.height = 0.28
		add_m.call(pauldron, Vector3(s * 0.37, 1.38, 0.0), steel_m)
		var upper_arm := CapsuleMesh.new()
		upper_arm.radius = 0.075
		upper_arm.height = 0.32
		add_m.call(upper_arm, Vector3(s * 0.41, 1.18, 0.0), rust_m)
		var elbow := SphereMesh.new()
		elbow.radius = 0.075
		elbow.height = 0.15
		add_m.call(elbow, Vector3(s * 0.41, 1.01, -0.02), brass_m)
		var forearm := CylinderMesh.new()
		forearm.top_radius = 0.072
		forearm.bottom_radius = 0.062
		forearm.height = 0.32
		add_m.call(forearm, Vector3(s * 0.41, 0.86, -0.10), steel_m, Vector3(32.0, 0.0, 0.0))
	var baton := CylinderMesh.new()
	baton.top_radius = 0.028
	baton.bottom_radius = 0.036
	baton.height = 0.62
	add_m.call(baton, Vector3(0.41, 0.78, -0.34), brass_m, Vector3(72.0, 0.0, 0.0))
	var baton_tip := SphereMesh.new()
	baton_tip.radius = 0.044
	baton_tip.height = 0.088
	add_m.call(baton_tip, Vector3(0.41, 0.88, -0.63), strip_m)

	# Gewölbter Panzerhelm + Halsring + dunkles Visier + schmaler Scanner-Streifen
	var collar := CylinderMesh.new()
	collar.top_radius = 0.19
	collar.bottom_radius = 0.23
	collar.height = 0.10
	add_m.call(collar, Vector3(0.0, 1.50, 0.0), brass_m)
	var helmet := SphereMesh.new()
	helmet.radius = 0.20
	helmet.height = 0.36
	add_m.call(helmet, Vector3(0.0, 1.66, 0.0), steel_m)
	var visor := CylinderMesh.new()
	visor.top_radius = 0.175
	visor.bottom_radius = 0.175
	visor.height = 0.12
	visor.radial_segments = 12
	add_m.call(visor, Vector3(0.0, 1.66, -0.05), visor_m)
	var scan := BoxMesh.new()
	scan.size = Vector3(0.14, 0.024, 0.03)
	add_m.call(scan, Vector3(0.0, 1.66, -0.218), strip_m)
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
	base_aggro_range = aggro_range
	move_speed = float(info.get("move_speed", 2.0))
	run_speed = float(info.get("run_speed", 4.2))
	is_flying = bool(info.get("flying", false))
	chunk_manager = p_chunk_manager
	player_ref = p_player
	parent_creature = p_parent
	spawn_cell_key = p_cell_key
	spawn_origin = p_pos
	set_difficulty(_get_effective_difficulty())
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
	_body_half_len = clampf(sz.z * 0.36, 0.14, 0.92)
	_body_half_wid = clampf(sz.x * 0.40, 0.12, 0.54)
	_body_height = maxf(0.18, sz.y)
	_stride_ref_speed = maxf(0.65, move_speed)
	_steer_side_pref = 1.0 if (_rng.randi() % 2 == 0) else -1.0
	_gaze_timer = _rng.randf_range(1.2, 3.4)
	_cache_head_bones()
	_mount_wing_modifier()

	var col_s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(0.48, sz.x * 0.95), maxf(0.48, sz.y), maxf(0.48, sz.z * 0.95))
	col_s.shape = box
	col_s.position = Vector3(0.0, box.size.y * 0.5, 0.0)
	add_child(col_s)

	_build_hp_bar(maxf(0.65, sz.y + 0.35), clampf(sz.x * 1.1, 0.55, 1.35))
	_set_state(AIState.WANDER if is_flying else AIState.IDLE, _rng.randf_range(1.2, 4.0))
	rotation.y = _rng.randf_range(0.0, TAU)
	if is_flying:
		_target_dir = Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))
	if not is_flying and chunk_manager != null:
		align_to_terrain_now(true)
	return true


func _mount_wing_modifier() -> void:
	_wing_mod = null
	if not is_flying or _skeleton == null:
		return
	var wm: SkeletonModifier3D = BirdWingModifierRef.new()
	wm.name = "BirdWingModifier"
	wm.set("phase_offset", _rng.randf_range(0.0, 2.8))
	if creature_id == "papagei":
		wm.set("flap_freq_hz", 5.4)
		wm.set("max_inner_deg", 45.0)
		wm.set("max_outer_deg", 25.0)
		wm.set("glide_cycle_sec", 3.0)
		wm.set("active_flap_ratio", 0.72)
	else:
		wm.set("flap_freq_hz", 8.2)
		wm.set("max_inner_deg", 48.0)
		wm.set("max_outer_deg", 20.0)
		wm.set("glide_cycle_sec", 2.4)
		wm.set("active_flap_ratio", 0.85)
	_skeleton.add_child(wm)
	if bool(wm.call("has_wing_bones")):
		_wing_mod = wm
	else:
		wm.queue_free()


func get_wing_flap_angle_deg() -> float:
	if _wing_mod != null and is_instance_valid(_wing_mod):
		return float(_wing_mod.call("get_current_flap_angle_deg"))
	return 0.0


func is_wing_flapping_active() -> bool:
	return _wing_mod != null and is_instance_valid(_wing_mod) and bool(_wing_mod.get("flap_enabled")) and bool(_wing_mod.call("has_wing_bones"))


func get_building_avoidance_count() -> int:
	return _building_avoidance_count


var _lod_accum: float = 0.0
var _lod_shadow_on: bool = true


func _collect_model_nodes(node: Node) -> void:
	if node is Skeleton3D and _skeleton == null:
		_skeleton = node as Skeleton3D
	if node is AnimationPlayer and _anim_player == null:
		_anim_player = node as AnimationPlayer
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.lod_bias = 1.0
		mi.visibility_range_end = 96.0
		mi.visibility_range_end_margin = 16.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_mesh_instances.append(mi)
	for ch in node.get_children():
		_collect_model_nodes(ch)


func _cache_head_bones() -> void:
	_head_bone_idx = -1
	_neck_bone_idx = -1
	if _skeleton == null:
		return
	for i in _skeleton.get_bone_count():
		var bn := _skeleton.get_bone_name(i).to_lower()
		if _head_bone_idx < 0 and (bn == "head" or bn.ends_with("_head") or bn.ends_with(":head")):
			_head_bone_idx = i
		elif _neck_bone_idx < 0 and (bn == "neck" or bn.ends_with("_neck") or bn.ends_with(":neck")):
			_neck_bone_idx = i


func _prepare_animations() -> void:
	if _anim_player == null:
		return
	var loop_names := ["idle", "walk", "run", "fly", "slither", "crawl", "eat", "peck", "hover", "schildblock", "brustschwimmen", "klettern", "hocke"]
	for anim_name in _anim_player.get_animation_list():
		var anim := _anim_player.get_animation(anim_name)
		if anim == null:
			continue
		var low := str(anim_name).to_lower()
		for ln in loop_names:
			if low.contains(ln):
				anim.loop_mode = Animation.LOOP_LINEAR
				break


func play_named_animation(clip_name: String, speed_scale: float = 1.0) -> bool:
	if _anim_player == null or not _anim_player.has_animation(clip_name):
		return false
	_current_clip = clip_name
	_anim_player.play(clip_name, 0.14, speed_scale)
	return true


func _play_clip(role: String, speed_scale: float = 1.0, blend: float = 0.20) -> void:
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
		_anim_player.play(target, blend, speed_scale)
	else:
		_anim_player.speed_scale = speed_scale


func get_animation_names() -> PackedStringArray:
	if _anim_player == null:
		return PackedStringArray()
	return _anim_player.get_animation_list()


func get_slope_pitch_deg() -> float:
	return rad_to_deg(_slope_pitch_rad)


func get_slope_roll_deg() -> float:
	return rad_to_deg(_slope_roll_rad)


func get_current_move_speed() -> float:
	return _cur_move_speed


func get_current_anim_speed_scale() -> float:
	return _anim_player.speed_scale if _anim_player != null else 0.0


## Richtet ein Oberflaechen-Landtier sofort O(1) an der realen Hang-Geometrie aus
## (inkl. Kuppen-Ausgleich gegen schwebende Vorder-/Hinterhufe).
func align_to_terrain_now(preserve_elevated_y: bool = false) -> void:
	if is_underground or is_flying or chunk_manager == null or _model_root == null:
		return
	_update_land_grounding(1.0, true, preserve_elevated_y)


func _update_land_grounding(delta: float, instant: bool = false, preserve_elevated_y: bool = false) -> void:
	if chunk_manager == null:
		return
	var gx := global_position.x
	var gz := global_position.z
	_ground_sample_accum += delta
	var moved_sq := (gx - _ground_last_x) * (gx - _ground_last_x) + (gz - _ground_last_z) * (gz - _ground_last_z)
	var turned := absf(wrapf(rotation.y - _ground_last_yaw, -PI, PI))
	var need_sample := instant or (not _ground_cache_valid) or (moved_sq >= 0.048 and _ground_sample_accum >= 0.085) or (turned >= 0.08 and _ground_sample_accum >= 0.12)

	if need_sample:
		_ground_sample_accum = 0.0
		_ground_cache_valid = true
		_ground_last_x = gx
		_ground_last_z = gz
		_ground_last_yaw = rotation.y
		var sy := sin(rotation.y)
		var cy := cos(rotation.y)
		# Godot Vorwaerts = -Z: fwd = (-sin(y), 0, -cos(y)), right = (cos(y), 0, -sin(y))
		var fx := -sy
		var fz := -cy
		var rx := cy
		var rz := -sy

		var h_c := chunk_manager.get_surface_height_world(gx, gz)
		var h_f := chunk_manager.get_surface_height_world(gx + fx * _body_half_len, gz + fz * _body_half_len)
		var h_b := chunk_manager.get_surface_height_world(gx - fx * _body_half_len, gz - fz * _body_half_len)
		var h_r := chunk_manager.get_surface_height_world(gx + rx * _body_half_wid, gz + rz * _body_half_wid)
		var h_l := chunk_manager.get_surface_height_world(gx - rx * _body_half_wid, gz - rz * _body_half_wid)

		# Kuppen-/Hang-Ausgleich: auf konvexen Kuppen liegen die Hufe etwas tiefer als der Bauchmittelpunkt ->
		# leicht absenken (max. 0.16 m), damit weder Vorder- noch Hinterhufe schweben!
		var chord_fb := 0.5 * (h_f + h_b)
		var chord_lr := 0.5 * (h_l + h_r)
		var foot_y := maxf(h_c - 0.16, minf(h_c, minf(chord_fb, chord_lr)))
		_cached_h_c = h_c
		_cached_target_gy = maxf(foot_y, float(TerrainGenerator.SEA_LEVEL) + 0.14)

		# Wasserscheu-Notanker: falls das Tier ins flache Wasser gedraengt wurde, sofort landwaerts lenken!
		if h_c < float(TerrainGenerator.SEA_LEVEL) + 0.28:
			var up_x := (h_r - h_l) * rx + (h_f - h_b) * fx
			var up_z := (h_r - h_l) * rz + (h_f - h_b) * fz
			var up_v := Vector3(up_x, 0.0, up_z)
			if up_v.length_squared() > 0.0004:
				_target_dir = up_v.normalized()
			else:
				_target_dir = -_target_dir
				if _target_dir.length_squared() < 0.01:
					_target_dir = Vector3(1.0, 0.0, 0.0)

		var max_p := deg_to_rad(32.0)
		var max_r := deg_to_rad(22.0)
		_cached_raw_pitch = clampf(atan2(h_f - h_b, maxf(0.24, 2.0 * _body_half_len)), -max_p, max_p)
		_cached_raw_roll = clampf(atan2(h_r - h_l, maxf(0.20, 2.0 * _body_half_wid)), -max_r, max_r)

	var target_gy := _cached_target_gy
	if not (preserve_elevated_y and global_position.y > _cached_h_c + 0.65):
		if instant or absf(global_position.y - target_gy) > 0.26:
			global_position.y = target_gy
		elif absf(global_position.y - target_gy) > 0.002:
			global_position.y = lerpf(global_position.y, target_gy, 1.0 - exp(-22.0 * delta))

	if _model_root == null:
		return
	var max_r_b := deg_to_rad(22.0)
	var turn_roll := clampf(_turn_rate_signed * 0.045 * clampf(_cur_move_speed / maxf(1.0, move_speed), 0.0, 1.5), -0.085, 0.085)
	var tgt_roll := clampf(_cached_raw_roll + turn_roll, -max_r_b, max_r_b)
	if (not instant) and absf(_slope_pitch_rad - _cached_raw_pitch) < 0.003 and absf(_slope_roll_rad - tgt_roll) < 0.003:
		return

	var k_rot := 1.0 if instant else (1.0 - exp(-10.0 * delta))
	_slope_pitch_rad = lerpf(_slope_pitch_rad, _cached_raw_pitch, k_rot)
	_slope_roll_rad = lerpf(_slope_roll_rad, tgt_roll, k_rot)

	# Exakte orthonormale Modell-Basis im lokalen Tierraum (glTF +Z zeigt entlang -Z = t_fwd!):
	var t_fwd := Vector3(0.0, sin(_slope_pitch_rad), -cos(_slope_pitch_rad)).normalized()
	var t_right := Vector3(cos(_slope_roll_rad), sin(_slope_roll_rad), 0.0).normalized()
	var t_up := t_right.cross(t_fwd).normalized()
	var m_x := t_up.cross(t_fwd).normalized()
	_model_root.basis = Basis(m_x, t_up, t_fwd).orthonormalized()


func _update_head_gaze(delta: float, player_dist: float, to_player: Vector3) -> void:
	if _skeleton == null or _head_bone_idx < 0 or _state == AIState.ATTACK or _state == AIState.DEAD:
		return
	var tgt_yaw := 0.0
	var tgt_pitch := 0.0
	if _state == AIState.CHASE and player_dist > 0.4:
		var ang_to_p := atan2(-to_player.x, -to_player.z)
		tgt_yaw = clampf(wrapf(ang_to_p - rotation.y, -PI, PI), -0.45, 0.45)
		tgt_pitch = -0.06
	elif _cur_move_speed > 0.35:
		# Beim Laufen/Abbiegen natuerlich leicht in die Kurve blicken
		tgt_yaw = clampf(_turn_rate_signed * 0.22, -0.36, 0.36)
		tgt_pitch = clampf(_slope_pitch_rad * 0.25, -0.18, 0.18)
	else:
		# Im Stand ruhig umsehen (oder neugierig kurz zum nahen Spieler blicken)
		_gaze_timer -= delta
		if _gaze_timer <= 0.0:
			_gaze_timer = _rng.randf_range(2.2, 4.8)
			if player_dist < 8.5 and _rng.randf() < 0.55:
				var ang_p := atan2(-to_player.x, -to_player.z)
				_gaze_yaw_target = clampf(wrapf(ang_p - rotation.y, -PI, PI), -0.48, 0.48)
				_gaze_pitch_target = _rng.randf_range(-0.10, 0.10)
			else:
				_gaze_yaw_target = _rng.randf_range(-0.42, 0.42)
				_gaze_pitch_target = _rng.randf_range(-0.14, 0.12)
		tgt_yaw = _gaze_yaw_target
		tgt_pitch = _gaze_pitch_target

	var gk := 1.0 - exp(-5.5 * delta)
	_gaze_yaw_cur = lerpf(_gaze_yaw_cur, tgt_yaw, gk)
	_gaze_pitch_cur = lerpf(_gaze_pitch_cur, tgt_pitch, gk)
	if absf(_gaze_yaw_cur) < 0.004 and absf(_gaze_pitch_cur) < 0.004:
		return
	var q_head := Quaternion.from_euler(Vector3(_gaze_pitch_cur * 0.70, _gaze_yaw_cur * 0.70, 0.0))
	var cur_h := _skeleton.get_bone_pose_rotation(_head_bone_idx)
	_skeleton.set_bone_pose_rotation(_head_bone_idx, cur_h * q_head)
	if _neck_bone_idx >= 0:
		var q_neck := Quaternion.from_euler(Vector3(_gaze_pitch_cur * 0.30, _gaze_yaw_cur * 0.30, 0.0))
		var cur_n := _skeleton.get_bone_pose_rotation(_neck_bone_idx)
		_skeleton.set_bone_pose_rotation(_neck_bone_idx, cur_n * q_neck)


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
	if is_dead or behavior != "herd_defensive" or _is_peaceful_mode():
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
	if is_hostile_behavior() and _is_peaceful_mode():
		return "%s (Friedlich) · %.1f/%.0f LP · LMB Angreifen" % [label, current_hp, max_hp]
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
	var sm_d := get_node_or_null("/root/SoundManager") if is_inside_tree() else null
	if sm_d != null and sm_d.has_method("play_animal_sound"):
		sm_d.play_animal_sound(species, str(info.get("variant", "")), global_position, "hurt")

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
		if _anim_player != null and info.has("anims") and (info["anims"] as Dictionary).has("death"):
			_play_clip("death", 1.1)
		var rolled_drops := _roll_drops()
		died.emit(self, rolled_drops, global_position)
		if is_inside_tree():
			var tw := create_tween()
			if _anim_player == null or not info.has("anims") or not (info["anims"] as Dictionary).has("death"):
				tw.tween_property(self, "rotation:z", PI * 0.48, 0.28)
			else:
				tw.tween_interval(0.55)
			tw.tween_interval(0.35)
			tw.tween_callback(queue_free)
		return {"ok": true, "killed": true, "hp": 0.0, "max_hp": max_hp, "drops": rolled_drops, "label": label}

	# Reaktion auf Schaden (auf Sanft friedlich: immer Flucht statt Gegenangriff!)
	if not _is_peaceful_mode() and (behavior == "herd_defensive" or behavior == "territorial" or behavior == "ambush"):
		_aggro_active = true
		_set_state(AIState.CHASE, 8.0)
		if behavior == "herd_defensive":
			provoked.emit(self, species)
	else:
		_aggro_active = false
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
	var anims: Dictionary = info.get("anims", {})
	match new_state:
		AIState.IDLE:
			_play_clip("guard" if is_guard_post and anims.has("guard") else "idle", 1.0, 0.22)
		AIState.WANDER:
			_play_clip("move", clampf(maxf(_cur_move_speed, move_speed * 0.65) / _stride_ref_speed, 0.65, 1.35), 0.18)
		AIState.ACTION:
			_play_clip("action", 1.0, 0.20)
		AIState.FLEE:
			var f_spd := clampf(run_speed / _stride_ref_speed, 1.15, 2.05)
			_play_clip("run" if anims.has("run") else "move", 1.20 if anims.has("run") else f_spd, 0.12)
		AIState.CHASE:
			var c_spd := clampf(run_speed / _stride_ref_speed, 1.10, 1.95)
			_play_clip("run" if anims.has("run") else "move", 1.15 if anims.has("run") else c_spd, 0.12)
		AIState.ATTACK:
			var atk_role := "combo" if (anims.has("combo") and _rng.randf() < 0.35) else "action"
			_play_clip(atk_role, 1.18, 0.10)


var paused: bool = false
var _anim_was_active_before_pause: bool = true


func set_paused(p: bool) -> void:
	if paused == p:
		return
	paused = p
	if _anim_player != null:
		if p:
			_anim_was_active_before_pause = _anim_player.active
			_anim_player.active = false
		else:
			_anim_player.active = _anim_was_active_before_pause


func _is_dir_dry_and_walkable(dir: Vector3, cur_h: float) -> bool:
	if chunk_manager == null:
		return true
	var sea_limit := float(TerrainGenerator.SEA_LEVEL) + 0.42
	for probe_d in [0.95, 2.05]:
		var px := global_position.x + dir.x * float(probe_d)
		var pz := global_position.z + dir.z * float(probe_d)
		var sy := chunk_manager.get_surface_height_world(px, pz)
		if sy < sea_limit:
			return false
		# Steile Klippe (> 38°, tan > 0.78) fuer Landtiere meiden
		if absf(sy - cur_h) / float(probe_d) > 0.78:
			return false
	return true


func _steer_away_from_water_or_cliff(desired_dir: Vector3, cur_h: float) -> Vector3:
	if _is_dir_dry_and_walkable(desired_dir, cur_h):
		return desired_dir
	var s := _steer_side_pref
	for deg_v in [55.0 * s, -55.0 * s, 110.0 * s, -110.0 * s, 165.0 * s, 180.0]:
		var cand := desired_dir.rotated(Vector3.UP, deg_to_rad(float(deg_v)))
		if _is_dir_dry_and_walkable(cand, cur_h):
			return cand
	return -desired_dir


func _physics_process(delta: float) -> void:
	if paused or is_dead:
		return
	var player_dist := 9999.0
	var to_player := Vector3.ZERO
	if player_ref != null and is_instance_valid(player_ref):
		to_player = player_ref.global_position - global_position
		to_player.y = 0.0
		player_dist = to_player.length()

	# Distance-LOD & Schatten-Hysterese (schuetzt CPU/GPU bei bis zu 24 Tieren)
	if _lod_shadow_on and player_dist > 26.0:
		_lod_shadow_on = false
		for mi in _mesh_instances:
			if mi != null and is_instance_valid(mi):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif not _lod_shadow_on and player_dist < 22.0:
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

	# Zustaende bewerten (auf Sanft friedlich: kein Aggro und kein Angriff)
	var eff_diff := _get_effective_difficulty()
	var eff_aggro := base_aggro_range * DifficultyRules.get_aggro_range_multiplier(eff_diff)
	aggro_range = eff_aggro
	var peaceful_now := not DifficultyRules.are_mobs_hostile(eff_diff)
	var drop_aggro_dist := maxf(chase_persistence_range, maxf(eff_aggro * 1.9, 18.0))
	if peaceful_now:
		if _aggro_active or _state == AIState.CHASE or _state == AIState.ATTACK:
			_aggro_active = false
			_set_state(AIState.IDLE, 2.0)
	elif is_hostile_behavior() and attack_damage > 0.0 and player_dist <= eff_aggro:
		_aggro_active = true
		if _state != AIState.CHASE and _state != AIState.ATTACK:
			_set_state(AIState.CHASE, 5.0)
	elif _aggro_active and player_dist > drop_aggro_dist:
		_aggro_active = false
		_set_state(AIState.IDLE, 2.0)

	if behavior == "shy_flee" and player_dist < 6.5 and _state != AIState.FLEE:
		_target_dir = (-to_player).normalized() if player_dist > 0.05 else Vector3.FORWARD
		_set_state(AIState.FLEE, 3.2)

	var desired_h := Vector3.ZERO
	match _state:
		AIState.IDLE, AIState.ACTION:
			if is_guard_post and not _aggro_active:
				# Fester Wachposten: Schildblock-/Wachhaltung am Posten halten, zurueckkehren falls verschoben
				var back_home := spawn_origin - global_position
				back_home.y = 0.0
				if back_home.length() > 1.2:
					_target_dir = back_home.normalized()
					desired_h = _target_dir * (move_speed * 0.85)
					_play_clip("move", 1.0, 0.16)
				else:
					rotation.y = lerp_angle(rotation.y, guard_facing_yaw, minf(1.0, delta * 5.0))
					if _state_timer <= 0.0:
						_state_timer = 3.5
						_play_clip("guard" if _rng.randf() < 0.72 else "alert", 1.0, 0.22)
			elif is_flying:
				var ang_f := _rng.randf_range(0.0, TAU)
				_target_dir = Vector3(sin(ang_f), 0.0, cos(ang_f))
				_set_state(AIState.WANDER, _rng.randf_range(2.5, 5.5))
			elif _state_timer <= 0.0:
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
					desired_h = _target_dir * (move_speed * 0.55)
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
					_fly_alt = _rng.randf_range(2.2, 4.8)
					_set_state(AIState.WANDER, _rng.randf_range(2.5, 5.5))
				else:
					_set_state(AIState.IDLE, _rng.randf_range(1.8, 3.8))
		AIState.FLEE:
			if player_dist > 0.05 and player_dist < 14.0:
				_target_dir = (-to_player).normalized()
			desired_h = _target_dir * run_speed
			if _state_timer <= 0.0:
				_set_state(AIState.WANDER if is_flying else AIState.IDLE, 2.5 if is_flying else 2.0)
		AIState.CHASE:
			if peaceful_now or player_ref == null or not is_instance_valid(player_ref):
				_aggro_active = false
				_set_state(AIState.WANDER if is_flying else AIState.IDLE, 1.5)
			elif player_dist <= 2.35 and attack_damage > 0.0:
				_target_dir = to_player.normalized() if player_dist > 0.05 else Vector3.FORWARD
				_set_state(AIState.ATTACK, 0.55)
				if _attack_cooldown <= 0.0 and not _is_peaceful_mode():
					_attack_cooldown = 1.35
					attacked_player.emit(attack_damage, label, _target_dir)
			else:
				_target_dir = to_player.normalized() if player_dist > 0.05 else Vector3.FORWARD
				desired_h = _target_dir * run_speed
		AIState.ATTACK:
			# Waehrend Angriff sauber zum Spieler gedreht bleiben
			if player_ref != null and is_instance_valid(player_ref) and player_dist > 0.05:
				var atk_yaw := atan2(-to_player.x, -to_player.z)
				rotation.y = lerp_angle(rotation.y, atk_yaw, minf(1.0, delta * 9.0))
			if _state_timer <= 0.0:
				_set_state(AIState.CHASE if _aggro_active else (AIState.WANDER if is_flying else AIState.IDLE), 2.0)

	# Wasser- & Steilhang-Vermeidung fuer Oberflaechen-Landtiere; Wand-Check fuer Unterwelt-Mobs; Gebaeude-Ausweichen fuer Voegel!
	if is_underground and chunk_manager != null and chunk_manager.generator != null and desired_h.length_squared() > 0.01:
		var look_p := global_position + desired_h.normalized() * 0.95 + Vector3(0.0, 0.9, 0.0)
		if chunk_manager.generator.sample_density(look_p.x, look_p.y, look_p.z) >= 0.25:
			_target_dir = -_target_dir
			desired_h = _target_dir * move_speed * 0.4
	elif is_flying and desired_h.length_squared() > 0.01:
		desired_h = _avoid_buildings_in_flight(desired_h, delta)
	elif not is_flying and chunk_manager != null and desired_h.length_squared() > 0.01:
		_water_check_accum += delta
		if _water_check_accum >= 0.12:
			_water_check_accum = 0.0
			var d_len := desired_h.length()
			var d_dir := desired_h / d_len
			var cur_h := _cached_h_c if _ground_cache_valid else chunk_manager.get_surface_height_world(global_position.x, global_position.z)
			var safe_dir := _steer_away_from_water_or_cliff(d_dir, cur_h)
			if safe_dir != d_dir:
				_target_dir = safe_dir
				desired_h = safe_dir * minf(d_len, move_speed * 0.95)

	# Sanftes Beschleunigen/Abbremsen verhindert abruptes Rutschen
	var target_spd := desired_h.length()
	var ramp_rate := 8.0 if target_spd > _cur_move_speed else 10.5
	_cur_move_speed = move_toward(_cur_move_speed, target_spd, ramp_rate * delta)
	var smoothed_h := (desired_h.normalized() * _cur_move_speed) if (target_spd > 0.01 and _cur_move_speed > 0.01) else Vector3.ZERO
	var step_h := smoothed_h + _knockback_vel
	var actual_h_speed := 0.0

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
		actual_h_speed = Vector2(velocity.x, velocity.z).length()
		# Sicherheits-Bodenlimit verhindert Durchfallen unter die Kammer-Sohle
		if global_position.y < floor_y_hint - 2.5:
			global_position.y = floor_y_hint
			velocity.y = 0.0
		if _anim_player == null and _model_root != null and step_h.length_squared() > 0.08:
			_ug_anim_phase += delta * (9.0 if _state == AIState.CHASE else 5.5)
			_model_root.position.y = absf(sin(_ug_anim_phase)) * 0.08
	else:
		var step_vec := Vector3(step_h.x * delta, 0.0, step_h.z * delta)
		if _obs_blocked_timer > 0.0:
			_obs_blocked_timer = maxf(0.0, _obs_blocked_timer - delta)
		if not is_flying and step_vec.length_squared() > 0.00001 and player_dist < 42.0:
			_obs_check_accum += delta
			if _obs_check_accum >= 0.12:
				_obs_check_accum = 0.0
				if _is_surface_path_blocked(global_position, step_vec):
					# Sanft seitwaerts von Felsen/Zaun/Gebaeude wegdrehen (O(1) ohne Ray-Burst!)
					var base_d := step_vec.normalized()
					_target_dir = base_d.rotated(Vector3.UP, deg_to_rad(75.0 * _steer_side_pref))
					_steer_side_pref = -_steer_side_pref if _rng.randf() < 0.25 else _steer_side_pref
					_obs_blocked_timer = 0.12
					step_vec = Vector3.ZERO
					step_h = Vector3.ZERO
					_cur_move_speed = 0.0
		var pre_x := global_position.x
		var pre_z := global_position.z
		global_position.x += step_vec.x
		global_position.z += step_vec.z
		if is_flying:
			_clamp_outside_buildings_in_flight()
		if pen_enabled:
			var inv_b := Basis(Vector3.UP, -deg_to_rad(pen_yaw_deg))
			var fwd_b := Basis(Vector3.UP, deg_to_rad(pen_yaw_deg))
			var loc := inv_b * (global_position - pen_center)
			var clamped := false
			if absf(loc.x) > pen_half_x - 0.35:
				loc.x = clampf(loc.x, -(pen_half_x - 0.35), pen_half_x - 0.35)
				clamped = true
			if absf(loc.z) > pen_half_z - 0.35:
				loc.z = clampf(loc.z, -(pen_half_z - 0.35), pen_half_z - 0.35)
				clamped = true
			if clamped:
				var w_clamped := pen_center + fwd_b * Vector3(loc.x, 0.0, loc.z)
				global_position.x = w_clamped.x
				global_position.z = w_clamped.z
				_target_dir = (pen_center - global_position)
				_target_dir.y = 0.0
				if _target_dir.length_squared() > 0.01:
					_target_dir = _target_dir.normalized()
		actual_h_speed = Vector2(global_position.x - pre_x, global_position.z - pre_z).length() / maxf(delta, 0.001)

	# Natuerliche Drehgeschwindigkeit + Kurvendreh-Signal fuer Kopf & Lehnen
	var prev_yaw := rotation.y
	if step_h.length_squared() > 0.08:
		var target_yaw := atan2(-step_h.x, -step_h.z)
		var turn_k := 1.0 - exp(-7.5 * delta)
		rotation.y = lerp_angle(rotation.y, target_yaw, turn_k)
	var yaw_diff := wrapf(rotation.y - prev_yaw, -PI, PI)
	_turn_rate_signed = lerpf(_turn_rate_signed, clampf(yaw_diff / maxf(delta, 0.001), -4.0, 4.0), 1.0 - exp(-10.0 * delta))

	# Schritt-Synchronisation: Lauf-/Flug-Animation immer proportional zur realen Geschwindigkeit
	if _anim_player != null and _state in [AIState.WANDER, AIState.FLEE, AIState.CHASE]:
		var anims: Dictionary = info.get("anims", {})
		if actual_h_speed < 0.16 and not is_flying:
			_play_clip("idle", 1.0, 0.22)
		else:
			var want_run := (_state == AIState.FLEE or _state == AIState.CHASE) and anims.has("run")
			var role_k := "run" if want_run else "move"
			var ref_s := maxf(0.65, run_speed if want_run else _stride_ref_speed)
			var sync_scale := clampf(maxf(actual_h_speed, move_speed * 0.85 if is_flying else 0.0) / ref_s, 0.75 if is_flying else 0.55, 2.15)
			_play_clip(role_k, sync_scale, 0.16)

	# Saubere Bodenhaftung / Hang-Ausrichtung / Flughoehe + Fluegelschlag ohne Clipping (nur Oberflaeche!)
	if not is_underground:
		if is_flying:
			var prev_y := global_position.y
			var beat_bob := 0.0
			if _wing_mod != null and is_instance_valid(_wing_mod):
				_wing_mod.set("climb_boost", _fly_alt_boost)
				_wing_mod.call("step_flap_simulation", delta, clampf(maxf(actual_h_speed, move_speed) / maxf(0.8, move_speed), 0.9, 1.35))
				beat_bob = float(_wing_mod.call("get_vertical_beat_bob"))
			var ground_y := chunk_manager.get_surface_height_world(global_position.x, global_position.z) if chunk_manager != null else float(TerrainGenerator.SEA_LEVEL)
			var target_y := maxf(ground_y, float(TerrainGenerator.SEA_LEVEL)) + _fly_alt + _fly_alt_boost + beat_bob
			global_position.y = lerpf(global_position.y, target_y, minf(1.0, delta * 4.5))
			_clamp_outside_buildings_in_flight()
			_fly_alt_boost = maxf(0.0, _fly_alt_boost - delta * 1.4)
			var climb_rate := (global_position.y - prev_y) / maxf(delta, 0.001)
			_update_flight_body_pose(delta, climb_rate)
		elif chunk_manager != null:
			_update_land_grounding(delta, false)

	# Natuerliche Kopf-/Halsbewegung (streng LOD-gegatet < 18 m -> 0.00 ms fuer ferne Tiere!)
	if not is_underground and player_dist < 18.0:
		_update_head_gaze(delta, player_dist, to_player)


func _update_flight_body_pose(delta: float, climb_rate: float) -> void:
	if _model_root == null:
		return
	var tgt_bank := clampf(-_turn_rate_signed * 0.24, -0.46, 0.46)
	var tgt_pitch := clampf(climb_rate * 0.09, -0.28, 0.34)
	var k := 1.0 - exp(-9.0 * delta)
	_fly_bank_rad = lerpf(_fly_bank_rad, tgt_bank, k)
	_fly_pitch_rad = lerpf(_fly_pitch_rad, tgt_pitch, k)
	# Basis startet bei glTF +Z -> Godot -Z (rotation.y = PI), darueber Kurven-Neigung & Steig-Pitch
	_model_root.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -_fly_pitch_rad) * Basis(Vector3.BACK, _fly_bank_rad)


func _avoid_buildings_in_flight(desired_h: Vector3, delta: float) -> Vector3:
	var spd := desired_h.length()
	if spd < 0.05:
		return desired_h
	var dir := desired_h / spd
	var look_pos := global_position + dir * 4.2
	var steered := false
	if world_structures != null and is_instance_valid(world_structures) and world_structures.has_method("get_building_aabbs_near"):
		var aabbs: Array[AABB] = world_structures.get_building_aabbs_near(global_position, 24.0)
		for ab in aabbs:
			var pad := 1.55
			var min_x := ab.position.x - pad
			var max_x := ab.end.x + pad
			var min_z := ab.position.z - pad
			var max_z := ab.end.z + pad
			var roof_clear_y := ab.end.y + 1.9
			var look_in_xz := (look_pos.x >= min_x and look_pos.x <= max_x and look_pos.z >= min_z and look_pos.z <= max_z)
			var mid_pos := global_position + dir * 2.1
			var mid_in_xz := (mid_pos.x >= min_x and mid_pos.x <= max_x and mid_pos.z >= min_z and mid_pos.z <= max_z)
			if (look_in_xz or mid_in_xz) and global_position.y < roof_clear_y:
				var cen := ab.get_center()
				var from_c := Vector3(global_position.x - cen.x, 0.0, global_position.z - cen.z)
				if from_c.length_squared() < 0.01:
					from_c = Vector3(-dir.z, 0.0, dir.x)
				var radial := from_c.normalized()
				var tang_a := Vector3(-radial.z, 0.0, radial.x)
				var tang_b := Vector3(radial.z, 0.0, -radial.x)
				var best_t := tang_a if tang_a.dot(dir) >= tang_b.dot(dir) else tang_b
				var new_dir := (best_t * 0.78 + radial * 0.55).normalized()
				_target_dir = new_dir
				dir = new_dir
				var ground_y := chunk_manager.get_surface_height_world(global_position.x, global_position.z) if chunk_manager != null else float(TerrainGenerator.SEA_LEVEL)
				var needed_boost := maxf(0.0, (roof_clear_y + 0.8) - (maxf(ground_y, float(TerrainGenerator.SEA_LEVEL)) + _fly_alt))
				_fly_alt_boost = maxf(_fly_alt_boost, minf(needed_boost, 16.0))
				_building_avoidance_count += 1
				steered = true
				break
	# Zusaetzlicher kurzer Physik-Vorausschau-Strahl fuer nicht-registrierte Waende/Baeume/Kirchturmspitzen
	if not steered and is_inside_tree() and get_world_3d() != null and get_world_3d().direct_space_state != null:
		_obs_check_accum += delta
		if _obs_check_accum >= 0.14:
			_obs_check_accum = 0.0
			var space := get_world_3d().direct_space_state
			var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 0.25, 0.0), global_position + Vector3(0.0, 0.25, 0.0) + dir * 3.2, 1, [get_rid()])
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var hn: Vector3 = hit.get("normal", Vector3.UP) as Vector3
				var hn_flat := Vector3(hn.x, 0.0, hn.z)
				if hn_flat.length_squared() > 0.04:
					hn_flat = hn_flat.normalized()
					var ta := Vector3(-hn_flat.z, 0.0, hn_flat.x)
					var tb := Vector3(hn_flat.z, 0.0, -hn_flat.x)
					var bt := ta if ta.dot(dir) >= tb.dot(dir) else tb
					_target_dir = (bt * 0.72 + hn_flat * 0.55).normalized()
					dir = _target_dir
					_fly_alt_boost = maxf(_fly_alt_boost, 2.8)
					_building_avoidance_count += 1
	return dir * spd


func _clamp_outside_buildings_in_flight() -> void:
	if world_structures == null or not is_instance_valid(world_structures) or not world_structures.has_method("get_building_aabbs_near"):
		return
	var aabbs: Array[AABB] = world_structures.get_building_aabbs_near(global_position, 18.0)
	for ab in aabbs:
		var pad := 0.85
		var min_x := ab.position.x - pad
		var max_x := ab.end.x + pad
		var min_z := ab.position.z - pad
		var max_z := ab.end.z + pad
		var max_y := ab.end.y + 0.95
		if global_position.x > min_x and global_position.x < max_x and global_position.z > min_z and global_position.z < max_z and global_position.y < max_y and global_position.y >= ab.position.y - 0.5:
			_building_avoidance_count += 1
			if global_position.y >= ab.end.y - 1.6:
				global_position.y = ab.end.y + 1.35
				_fly_alt_boost = maxf(_fly_alt_boost, 3.5)
			else:
				var dx_l := global_position.x - min_x
				var dx_r := max_x - global_position.x
				var dz_l := global_position.z - min_z
				var dz_r := max_z - global_position.z
				var min_pen := minf(minf(dx_l, dx_r), minf(dz_l, dz_r))
				if min_pen == dx_l:
					global_position.x = min_x - 0.20
					_target_dir = Vector3(-1.0, 0.0, _target_dir.z * 0.4).normalized()
				elif min_pen == dx_r:
					global_position.x = max_x + 0.20
					_target_dir = Vector3(1.0, 0.0, _target_dir.z * 0.4).normalized()
				elif min_pen == dz_l:
					global_position.z = min_z - 0.20
					_target_dir = Vector3(_target_dir.x * 0.4, 0.0, -1.0).normalized()
				else:
					global_position.z = max_z + 0.20
					_target_dir = Vector3(_target_dir.x * 0.4, 0.0, 1.0).normalized()
				_fly_alt_boost = maxf(_fly_alt_boost, 3.0)


func _is_surface_path_blocked(from_pos: Vector3, step_vec: Vector3) -> bool:
	if not is_inside_tree() or get_world_3d() == null:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var dir := step_vec.normalized()
	var probe_dist := clampf(step_vec.length() + _body_half_len + 0.35, 0.58, 1.55)
	var exclude_rids: Array[RID] = [get_rid()]
	var h_low := clampf(_body_height * 0.30, 0.14, 0.42)
	var h_mid := clampf(_body_height * 0.62, 0.28, 0.88)
	# Maximal 2 schnelle Strahlen pro Pruefung (Mitte niedrig + Mitte/Schulter mittel) -> garantiert <= 0.30 ms/Tick!
	var side_vec := Vector3(-dir.z, 0.0, dir.x)
	var shoulder_off := (side_vec * (_body_half_wid * 0.55 * _steer_side_pref)) if _body_half_wid >= 0.34 else Vector3.ZERO
	var probes := [
		Vector3(0.0, h_low, 0.0),
		shoulder_off + Vector3(0.0, h_mid, 0.0),
	]
	for p_off in probes:
		var ray_from := from_pos + (p_off as Vector3)
		var ray_to := ray_from + dir * probe_dist
		var q := PhysicsRayQueryParameters3D.create(ray_from, ray_to)
		q.collision_mask = 1
		q.exclude = exclude_rids
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var nrm: Vector3 = hit.get("normal", Vector3.UP)
			var col: Variant = hit.get("collider", null)
			var is_struct: bool = (col is Node and ((col as Node).has_meta("village_structure") or (col as Node).has_meta("modular_building_part") or (col as Node).has_meta("tree_colliders")))
			if is_struct or absf(nrm.y) < 0.62:
				return true
	return false
