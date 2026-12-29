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
var player_ref: Node3D = null
var villager_friendly: bool = false
var pen_enabled: bool = false
var pen_center: Vector3 = Vector3.ZERO
var pen_yaw_deg: float = 0.0
var pen_half_x: float = 3.0
var pen_half_z: float = 2.9
var pen_gate_door: BuildingDoor = null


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
			_set_state(AIState.IDLE, 2.0)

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
var _vocal_timer: float = 6.0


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
		mi.lod_bias = 1.0
		mi.visibility_range_end = 96.0
		mi.visibility_range_end_margin = 16.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_mesh_instances.append(mi)
	for ch in node.get_children():
		_collect_model_nodes(ch)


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
			_play_clip("guard" if is_guard_post and anims.has("guard") else "idle", 1.0)
		AIState.WANDER:
			_play_clip("move", 1.0)
		AIState.ACTION:
			_play_clip("action", 1.0)
		AIState.FLEE:
			_play_clip("run" if anims.has("run") else "move", 1.25 if anims.has("run") else 1.65)
		AIState.CHASE:
			_play_clip("run" if anims.has("run") else "move", 1.15 if anims.has("run") else 1.45)
		AIState.ATTACK:
			var atk_role := "combo" if (anims.has("combo") and _rng.randf() < 0.35) else "action"
			_play_clip(atk_role, 1.18)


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
					_play_clip("move", 1.0)
				else:
					rotation.y = lerp_angle(rotation.y, guard_facing_yaw, minf(1.0, delta * 5.0))
					if _state_timer <= 0.0:
						_state_timer = 3.5
						_play_clip("guard" if _rng.randf() < 0.72 else "alert", 1.0)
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
			if peaceful_now or player_ref == null or not is_instance_valid(player_ref):
				_aggro_active = false
				_set_state(AIState.IDLE, 1.5)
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
		if _anim_player == null and _model_root != null and step_h.length_squared() > 0.08:
			_ug_anim_phase += delta * (9.0 if _state == AIState.CHASE else 5.5)
			_model_root.position.y = absf(sin(_ug_anim_phase)) * 0.08
	else:
		var dx_step := step_h.x * delta
		var dz_step := step_h.z * delta
		var step_vec := Vector3(dx_step, 0.0, dz_step)
		if not is_flying and step_vec.length_squared() > 0.00001:
			if _is_surface_path_blocked(global_position, step_vec):
				# Sanft von Wand/Zaun/Gebaeude wegdrehen statt hindurchzulaufen!
				_target_dir = (-step_vec.normalized()).rotated(Vector3.UP, _rng.randf_range(-0.9, 0.9))
				step_vec = Vector3.ZERO
				step_h = Vector3.ZERO
		global_position.x += step_vec.x
		global_position.z += step_vec.z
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
			# Landtiere nicht ins tiefe Wasser laufen lassen (umkehren zum Ufer)
			if ground_y < float(TerrainGenerator.SEA_LEVEL) + 0.22:
				_target_dir = -_target_dir
				if _target_dir.length_squared() < 0.01:
					_target_dir = Vector3(1.0, 0.0, 0.0)
			var target_gy := maxf(ground_y, float(TerrainGenerator.SEA_LEVEL) + 0.12)
			if absf(global_position.y - target_gy) > 0.22:
				global_position.y = target_gy
			else:
				global_position.y = lerpf(global_position.y, target_gy, minf(1.0, delta * 20.0))


func _is_surface_path_blocked(from_pos: Vector3, step_vec: Vector3) -> bool:
	if not is_inside_tree() or get_world_3d() == null:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var dir := step_vec.normalized()
	var probe_dist := clampf(step_vec.length() + 0.62, 0.68, 1.40)
	var exclude_rids: Array[RID] = [get_rid()]
	for h_off in [0.42, 0.88]:
		var ray_from := from_pos + Vector3(0.0, float(h_off), 0.0)
		var ray_to := ray_from + dir * probe_dist
		var q := PhysicsRayQueryParameters3D.create(ray_from, ray_to)
		q.collision_mask = 1
		q.exclude = exclude_rids
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var nrm: Vector3 = hit.get("normal", Vector3.UP)
			var col: Variant = hit.get("collider", null)
			var is_struct: bool = (col is Node and (col as Node).has_meta("village_structure"))
			if is_struct or absf(nrm.y) < 0.62:
				return true
	return false
