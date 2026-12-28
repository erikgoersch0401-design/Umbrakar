class_name VillageResident
extends CharacterBody3D

## Animierter, interaktiver Dorf- und Hafenbewohner (v0.54.2).
## Laedt bewohner_dorf.glb, patrouilliert ruhig zwischen Marktplatz-, Gebaeude-
## und Weg-Punkten, handelt an Marktstaenden und im Magierturm, holt bei leerem
## Vorrat Wasser am interaktiven Dorfbrunnen und schlaeft in der Daemmerung
## (18:00-06:00 Uhr) im eigenen Bett. Dorfwachen bleiben nachts wach.
## Zwerge spawnen niemals in Doerfern (nur im Zwergenwald als Waldzwerg-Mob).

const VILLAGER_GLB := "res://assets/models/npcs/dorfbewohner_meshy_rig.glb"
const FALLBACK_VILLAGER_GLB := "res://assets/models/npcs/bewohner_dorf.glb"

const ROLE_CONFIG := {
	"haendler": {
		"title": "Markthändler",
		"tunic": Color(0.84, 0.68, 0.44),
		"accent": Color(0.18, 0.42, 0.68),
		"hair": Color(0.36, 0.24, 0.14),
		"skin": Color(0.92, 0.76, 0.64),
		"speed": 1.45,
		"dialogue": "Markthändler: „Frische Vorräte, Werkzeuge und Quellwasser! Sprich mich am Stand mit [E] zum Handeln an.“",
		"dialogues": [
			"Markthändler: „Frische Vorräte, Werkzeuge und Quellwasser! Sprich mich am Stand mit [E] zum Handeln an.“",
			"Markthändler: „Wenn mein Wasser zur Neige geht, gehe ich kurz zum Dorfbrunnen und schöpfe neues.“",
		],
	},
	"schmied": {
		"title": "Dorfschmied",
		"tunic": Color(0.36, 0.30, 0.28),
		"accent": Color(0.68, 0.24, 0.14),
		"hair": Color(0.18, 0.14, 0.12),
		"skin": Color(0.84, 0.64, 0.50),
		"speed": 1.35,
		"dialogue": "Dorfschmied: „Ein ordentliches Schwert schützt dich im Untergrund. Mit [I] kannst du Werkzeuge craften!“",
		"dialogues": [
			"Dorfschmied: „Ein ordentliches Schwert schützt dich im Untergrund. Mit [I] kannst du Werkzeuge craften!“",
			"Dorfschmied: „Eisenerz findest du in den tieferen Schichten — schmiede dir rechtzeitig eine Eisenaxt.“",
		],
	},
	"hueter": {
		"title": "Tempelhüter",
		"tunic": Color(0.90, 0.88, 0.82),
		"accent": Color(0.24, 0.46, 0.74),
		"hair": Color(0.68, 0.64, 0.58),
		"skin": Color(0.94, 0.80, 0.68),
		"speed": 1.25,
		"dialogue": "Tempelhüter: „Der Bund der Zwei Bögen wacht über dieses Dorf. Die Wege führen zu jedem Haus und zum Brunnen.“",
		"dialogues": [
			"Tempelhüter: „Der Bund der Zwei Bögen wacht über dieses Dorf. Die Wege führen zu jedem Haus und zum Brunnen.“",
			"Tempelhüter: „Das Wasser im Dorfbrunnen kommt tief aus der Quelle — schöpf dir dort ruhig welches mit [E].“",
		],
	},
	"bauer": {
		"title": "Dorfbewohner",
		"tunic": Color(0.42, 0.54, 0.34),
		"accent": Color(0.76, 0.56, 0.26),
		"hair": Color(0.48, 0.34, 0.18),
		"skin": Color(0.90, 0.74, 0.62),
		"speed": 1.45,
		"dialogue": "Dorfbewohner: „Endlich gepflasterte Wege und Laternen — nachts wirkt der Marktplatz richtig gemütlich!“",
		"dialogues": [
			"Dorfbewohner: „Endlich gepflasterte Wege und Laternen — nachts wirkt der Marktplatz richtig gemütlich!“",
			"Dorfbewohner: „Sobald es dämmert, legen wir uns in unsere Betten — nur die Turmwache bleibt wach.“",
		],
	},
	"fischer": {
		"title": "Hafenfischer",
		"tunic": Color(0.24, 0.44, 0.54),
		"accent": Color(0.82, 0.68, 0.38),
		"hair": Color(0.28, 0.20, 0.14),
		"skin": Color(0.82, 0.63, 0.48),
		"speed": 1.30,
		"dialogue": "Hafenfischer: „Die Treppe führt bei Ebbe und Flut bis ans Boot. Steig mit [E] ein und erkunde die Küste!“",
		"dialogues": [
			"Hafenfischer: „Die Treppe führt bei Ebbe und Flut bis ans Boot. Steig mit [E] ein und erkunde die Küste!“",
			"Hafenfischer: „An den Hafen-Kisten und Fässern kannst du dir Seile und Proviant für die Fahrt mitnehmen.“",
		],
	},
	"handwerker": {
		"title": "Dorfhandwerker",
		"tunic": Color(0.56, 0.42, 0.28),
		"accent": Color(0.28, 0.48, 0.64),
		"hair": Color(0.40, 0.28, 0.18),
		"skin": Color(0.88, 0.72, 0.58),
		"speed": 1.35,
		"dialogue": "Dorfhandwerker: „Jedes Haus im Dorf ist aus einzelnen Modulen gebaut — schau dich gern in Ruhe um!“",
		"dialogues": [
			"Dorfhandwerker: „Jedes Haus im Dorf ist aus einzelnen Modulen gebaut — schau dich gern in Ruhe um!“",
			"Dorfhandwerker: „Man sagt, tief im Zwergenwald leben eigenwillige Waldzwerge — in unseren Dörfern sind sie jedenfalls nicht.“",
		],
	},
	"metzger": {
		"title": "Dorfmetzger",
		"tunic": Color(0.88, 0.84, 0.78),
		"accent": Color(0.66, 0.18, 0.18),
		"hair": Color(0.28, 0.18, 0.12),
		"skin": Color(0.88, 0.70, 0.56),
		"speed": 1.28,
		"dialogue": "Dorfmetzger: „Frisch zerlegtes Fleisch für deine Reisen! Am Hackblock bin ich fast den ganzen Tag zugange.“",
		"dialogues": [
			"Dorfmetzger: „Frisch zerlegtes Fleisch für deine Reisen! Am Hackblock bin ich fast den ganzen Tag zugange.“",
			"Dorfmetzger: „Im Pökelfass hinten hält sich der Proviant auch für lange Touren in die Tiefe.“",
		],
	},
	"wache": {
		"title": "Dorfwache",
		"tunic": Color(0.26, 0.30, 0.36),
		"accent": Color(0.68, 0.18, 0.16),
		"hair": Color(0.22, 0.18, 0.14),
		"skin": Color(0.86, 0.68, 0.54),
		"speed": 1.15,
		"dialogue": "Dorfwache: „Von hier oben auf dem Wachturm überblicke ich das ganze Dorf — auch nachts, wenn alle schlafen.“",
		"dialogues": [
			"Dorfwache: „Von hier oben auf dem Wachturm überblicke ich das ganze Dorf — auch nachts, wenn alle schlafen.“",
			"Dorfwache: „Die Wendeltreppe führt direkt bis zur Brüstung — alles ruhig an den Dorfgrenzen.“",
		],
	},
	"mueller": {
		"title": "Dorfmüller",
		"tunic": Color(0.86, 0.82, 0.72),
		"accent": Color(0.58, 0.44, 0.28),
		"hair": Color(0.54, 0.42, 0.28),
		"skin": Color(0.92, 0.76, 0.62),
		"speed": 1.30,
		"dialogue": "Dorfmüller: „Der Wind dreht die Flügel stetig — gutes Korn für das ganze Dorf!“",
		"dialogues": [
			"Dorfmüller: „Der Wind dreht die Flügel stetig — gutes Korn für das ganze Dorf!“",
			"Dorfmüller: „Rund um die Windmühle haben wir genug Platz für den neuen Marktplatz gelassen.“",
		],
	},
	"zauberer": {
		"title": "Dorfzauberer",
		"tunic": Color(0.18, 0.28, 0.56),
		"accent": Color(0.76, 0.82, 0.92),
		"hair": Color(0.78, 0.80, 0.84),
		"skin": Color(0.90, 0.76, 0.64),
		"speed": 1.28,
		"dialogue": "Dorfzauberer: „Jeder gute Zaubertrank verlangt klares Quellwasser! Wenn mein Krug leer ist, gehe ich zum Dorfbrunnen.“",
		"dialogues": [
			"Dorfzauberer: „Jeder gute Zaubertrank verlangt klares Quellwasser! Wenn mein Krug leer ist, gehe ich zum Dorfbrunnen.“",
			"Dorfzauberer: „Meine Kollegin die Dorfhexe und ich teilen uns den Magierturm — wir wirken dieselbe Wasseralchemie.“",
		],
	},
	"hexe": {
		"title": "Dorfhexe",
		"tunic": Color(0.32, 0.18, 0.44),
		"accent": Color(0.20, 0.66, 0.54),
		"hair": Color(0.46, 0.20, 0.14),
		"skin": Color(0.92, 0.78, 0.66),
		"speed": 1.30,
		"dialogue": "Dorfhexe: „Ohne frisches Wasser aus dem Dorfbrunnen gelingt kein Kräuter-Sud und kein Kristall-Elixier.“",
		"dialogues": [
			"Dorfhexe: „Ohne frisches Wasser aus dem Dorfbrunnen gelingt kein Kräuter-Sud und kein Kristall-Elixier.“",
			"Dorfhexe: „Bring mir Quellwasser, Beeren oder Pilze — ich tausche gern fertige Tränke mit dir.“",
		],
	},
}

const WIZARD_RECIPES: Array[Dictionary] = [
	{"id": "kraeuter_sud", "name": "Kräuter-Sud", "water_cost": 1, "herbs": "2× Heilkräuter + 1× Pilz"},
	{"id": "ausdauertrank", "name": "Ausdauertrank", "water_cost": 1, "herbs": "3× Waldbeeren + 2× Wildblume"},
	{"id": "heiltrank", "name": "Heiltrank", "water_cost": 1, "herbs": "2× Heilkräuter + 3× Beeren"},
	{"id": "kristall_elixier", "name": "Kristall-Elixier", "water_cost": 2, "herbs": "2× Heilkräuter + 1× Kristall"},
]

const MERCHANT_OFFER_TEMPLATES := {
	"markt_a": [
		{"give_id": "wasser", "give_qty": 1, "cost_id": "holz", "cost_qty": 2, "stock": 2, "max_stock": 4, "is_water": true},
		{"give_id": "heilverband", "give_qty": 1, "cost_id": "fasern", "cost_qty": 4, "stock": 3, "max_stock": 3},
		{"give_id": "fackel", "give_qty": 2, "cost_id": "kohle", "cost_qty": 2, "stock": 4, "max_stock": 4},
		{"give_id": "beeren", "give_qty": 3, "cost_id": "holz", "cost_qty": 2, "stock": 4, "max_stock": 4},
		{"give_id": "eisen", "give_qty": 2, "cost_id": "stein", "cost_qty": 5, "stock": 3, "max_stock": 3},
	],
	"markt_b": [
		{"give_id": "wasser", "give_qty": 1, "cost_id": "stein", "cost_qty": 2, "stock": 2, "max_stock": 4, "is_water": true},
		{"give_id": "gebratenes_fleisch", "give_qty": 1, "cost_id": "holz", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "heilkraeuter", "give_qty": 2, "cost_id": "fasern", "cost_qty": 3, "stock": 4, "max_stock": 4},
		{"give_id": "steinschwert", "give_qty": 1, "cost_id": "stein", "cost_qty": 4, "stock": 2, "max_stock": 2},
		{"give_id": "leder", "give_qty": 2, "cost_id": "holzbretter", "cost_qty": 3, "stock": 3, "max_stock": 3},
	],
	"zauberer": [
		{"give_id": "kraeuter_sud", "give_qty": 1, "cost_id": "wasser", "cost_qty": 1, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "ausdauertrank", "give_qty": 1, "cost_id": "beeren", "cost_qty": 3, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "heiltrank", "give_qty": 1, "cost_id": "heilkraeuter", "cost_qty": 2, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "kristall_elixier", "give_qty": 1, "cost_id": "kristall", "cost_qty": 1, "stock": 1, "max_stock": 2, "is_potion": true},
		{"give_id": "wasser", "give_qty": 1, "cost_id": "blume", "cost_qty": 2, "stock": 2, "max_stock": 4, "is_water": true},
	],
	"hexe": [
		{"give_id": "kraeuter_sud", "give_qty": 1, "cost_id": "pilz", "cost_qty": 2, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "ausdauertrank", "give_qty": 1, "cost_id": "wasser", "cost_qty": 1, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "heiltrank", "give_qty": 1, "cost_id": "beeren", "cost_qty": 4, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "kristall_elixier", "give_qty": 1, "cost_id": "wasser", "cost_qty": 2, "stock": 1, "max_stock": 2, "is_potion": true},
		{"give_id": "heilkraeuter", "give_qty": 2, "cost_id": "fasern", "cost_qty": 3, "stock": 3, "max_stock": 3},
	],
}

var role_id: String = "bauer"
var display_name: String = "Dorfbewohner"
var gender: String = "male"
var village_key: String = ""
var merchant_profile: String = ""
var trade_offers: Array[Dictionary] = []
var water_reserve: int = 0
var max_water_reserve: int = 4
var potions_brewed_count: int = 0
var well_refills_completed: int = 0
var trades_completed: int = 0
var is_fetching_water: bool = false
var is_sleeping: bool = false
var is_dwarf: bool = false
var is_dead: bool = false
var paused: bool = false
var max_hp: float = 10.0
var hp: float = 10.0
var waypoints: Array[Vector3] = []
var dialogue_text: String = ""
var work_pos: Vector3 = Vector3.ZERO
var work_look_pos: Vector3 = Vector3.ZERO
var work_action: String = ""
var station_door_front: Vector3 = Vector3.ZERO
var has_workstation: bool = false
var is_working: bool = false
var work_cycles_completed: int = 0
var has_bed: bool = false
var bed_pos: Vector3 = Vector3.ZERO
var bed_yaw_deg: float = 0.0
var bed_door_front: Vector3 = Vector3.ZERO
var well_pos: Vector3 = Vector3.ZERO
var well_stand_pos: Vector3 = Vector3.ZERO

var _world_structures: WorldStructures = null
var _chunk_manager: ChunkManager = null
var _player_ref: Node3D = null
var _model_root: Node3D = null
var _anim_player: AnimationPlayer = null
var _col_shape: CollisionShape3D = null
var _work_prop: Node3D = null
var _guard_gear: Node3D = null
var _role_gear: Node3D = null
var _water_bucket_prop: Node3D = null
var _current_anim: String = ""
var _wp_idx: int = 0
var _pause_timer: float = 0.0
var _move_speed: float = 1.35
var _target_yaw: float = 0.0
var _is_waving: bool = false
var _talk_timer: float = 0.0
var _talk_look_pos: Vector3 = Vector3.ZERO
var _dialogue_idx: int = 0
var _dialogues: Array[String] = []
var _rng_phase: float = 0.0
var _work_timer: float = 0.0
var _work_anim_phase: float = 0.0
var _returning_to_work: bool = false
var _returning_via_door: bool = false
var _leaving_station: bool = false
var _stroll_steps_left: int = 0
var _trading_paused: bool = false
var _pending_water_refill: bool = false
var _fetch_stage: int = 0
var _fetch_timer: float = 0.0
var _recipe_idx: int = 0
var _current_time_of_day: float = 7.0 / 24.0
var _sleep_via_door: bool = false
var _wake_leaving_bed: bool = false
var _base_work_duration: float = 9.0

static var _scene_cache: Dictionary = {}


static func is_village_sleep_time(time_of_day: float) -> bool:
	var h := fposmod(time_of_day * 24.0, 24.0)
	return h >= 18.0 or h < 6.0


func set_paused(p: bool) -> void:
	paused = p
	if _anim_player != null:
		if p:
			_anim_player.pause()
		elif not _current_anim.is_empty() and not is_dead:
			_anim_player.play()


func set_trading_paused(p: bool) -> void:
	_trading_paused = p
	if p and _player_ref != null and is_instance_valid(_player_ref):
		_talk_look_pos = _player_ref.global_position
		_play_anim("Idle")


func set_time_of_day(tod: float) -> void:
	var was_sleep := is_village_sleep_time(_current_time_of_day)
	_current_time_of_day = fposmod(tod, 1.0)
	var now_sleep := is_village_sleep_time(_current_time_of_day)
	if is_dead or role_id == "wache" or not has_bed:
		return
	if now_sleep and not was_sleep:
		is_working = false
		is_fetching_water = false
		_leaving_station = false
		_returning_to_work = false
		_returning_via_door = false
		_wake_leaving_bed = false
		_sleep_via_door = (bed_door_front != Vector3.ZERO)
		if _water_bucket_prop != null:
			_water_bucket_prop.visible = false
	elif not now_sleep and was_sleep and is_sleeping:
		_exit_sleep_pose()


static func _load_glb_scene(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		return null
	var sc := ResourceLoader.load(path) as PackedScene
	if sc != null:
		_scene_cache[path] = sc
	return sc


static func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for ch in root.get_children():
		var found := _find_anim_player(ch)
		if found != null:
			return found
	return null


func setup(
	p_role_id: String,
	p_name: String,
	p_home_pos: Vector3,
	p_waypoints: Array,
	_p_is_dwarf: bool,
	p_biome_style: Dictionary,
	p_chunk_manager: ChunkManager,
	p_player: Node3D,
	p_village_key: String = "",
	p_custom_dialogue: String = "",
	p_work_pos: Vector3 = Vector3.ZERO,
	p_work_look_pos: Vector3 = Vector3.ZERO,
	p_work_action: String = "",
	p_extra: Dictionary = {}
) -> bool:
	var mapped_role := "handwerker" if p_role_id == "zwerg" else p_role_id
	var cfg: Dictionary = ROLE_CONFIG.get(mapped_role, ROLE_CONFIG["bauer"])
	role_id = mapped_role if ROLE_CONFIG.has(mapped_role) else "bauer"
	is_dwarf = false
	is_dead = false
	paused = false
	_trading_paused = false
	max_hp = 10.0
	hp = 10.0
	village_key = p_village_key
	display_name = p_name if (not p_name.is_empty() and p_role_id != "zwerg") else str(cfg.get("title", "Dorfbewohner"))
	gender = str(p_extra.get("gender", "female" if role_id == "hexe" else "male"))
	merchant_profile = str(p_extra.get("merchant_profile", ""))
	work_pos = p_work_pos
	work_look_pos = p_work_look_pos
	work_action = p_work_action
	station_door_front = p_extra.get("station_door_front", Vector3.ZERO) as Vector3
	has_workstation = (not work_action.is_empty() and work_pos != Vector3.ZERO)
	is_working = has_workstation
	work_cycles_completed = 0
	var stagger := int(p_extra.get("stagger_idx", 0))
	_base_work_duration = 9.0 if role_id in ["schmied", "metzger"] else (11.0 if role_id == "haendler" else 8.5)
	_work_timer = _base_work_duration if not has_workstation else (maxf(5.5, _base_work_duration - float(stagger % 2) * 4.0) if role_id == "haendler" else _base_work_duration)
	_work_anim_phase = 0.0
	_returning_to_work = false
	_returning_via_door = false
	_leaving_station = false
	_stroll_steps_left = 0
	_pending_water_refill = false
	is_fetching_water = false
	_fetch_stage = 0
	_fetch_timer = 0.0
	_recipe_idx = stagger % WIZARD_RECIPES.size()
	potions_brewed_count = 0
	well_refills_completed = 0
	trades_completed = 0

	bed_pos = p_extra.get("bed_pos", Vector3.ZERO) as Vector3
	bed_yaw_deg = float(p_extra.get("bed_yaw_deg", 0.0))
	bed_door_front = p_extra.get("bed_door_front", Vector3.ZERO) as Vector3
	has_bed = (bed_pos != Vector3.ZERO and role_id != "wache")
	well_pos = p_extra.get("well_pos", Vector3.ZERO) as Vector3
	well_stand_pos = p_extra.get("well_stand_pos", Vector3.ZERO) as Vector3
	var ws_obj = p_extra.get("world_structures", null)
	_world_structures = ws_obj as WorldStructures if ws_obj is WorldStructures else null
	_current_time_of_day = fposmod(float(p_extra.get("time_of_day", 7.0 / 24.0)), 1.0)
	is_sleeping = false
	_sleep_via_door = false
	_wake_leaving_bed = false

	trade_offers.clear()
	if not merchant_profile.is_empty() and MERCHANT_OFFER_TEMPLATES.has(merchant_profile):
		var tmpl: Array = MERCHANT_OFFER_TEMPLATES[merchant_profile]
		for off_d in tmpl:
			trade_offers.append((off_d as Dictionary).duplicate(true))

	max_water_reserve = 4
	if is_magic_caster():
		water_reserve = clampi(int(p_extra.get("initial_water", 2 if gender == "male" else 1)), 0, max_water_reserve)
	else:
		water_reserve = 0

	_dialogues.clear()
	if not p_custom_dialogue.is_empty():
		dialogue_text = p_custom_dialogue
		_dialogues.append(p_custom_dialogue)
	else:
		var dl_arr: Array = cfg.get("dialogues", [])
		for dl in dl_arr:
			_dialogues.append(str(dl))
		dialogue_text = _dialogues[0] if not _dialogues.is_empty() else str(cfg.get("dialogue", ""))
	_dialogue_idx = 0
	_talk_timer = 0.0
	_is_waving = false
	_move_speed = float(cfg.get("speed", 1.35))
	_chunk_manager = p_chunk_manager
	_player_ref = p_player
	_rng_phase = float(posmod(display_name.hash() ^ int(p_home_pos.x * 13.0), 1000)) * 0.001

	name = "Resident_%s_%s" % [role_id, village_key.replace(" ", "_")]
	collision_layer = FaunaCreature.FAUNA_COLLISION_LAYER
	collision_mask = 1
	set_meta("village_resident", self)

	_col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.72
	_col_shape.shape = cap
	_col_shape.position = Vector3(0.0, cap.height * 0.5, 0.0)
	add_child(_col_shape)

	var use_glb := VILLAGER_GLB if ResourceLoader.exists(VILLAGER_GLB) else FALLBACK_VILLAGER_GLB
	var sc := _load_glb_scene(use_glb)
	if sc == null:
		return false
	_model_root = sc.instantiate() as Node3D
	if _model_root == null:
		return false
	_model_root.name = "Model"
	if use_glb == VILLAGER_GLB:
		_model_root.scale = Vector3.ONE * 0.94
	add_child(_model_root)
	_apply_role_tints(_model_root, cfg, p_biome_style)
	_attach_role_props(_model_root)
	HollowMaterials.harden_node_materials(_model_root, true)

	_anim_player = _find_anim_player(_model_root)
	_play_anim("Idle", true)

	waypoints.clear()
	for wp in p_waypoints:
		if wp is Vector3:
			waypoints.append(wp as Vector3)
	if waypoints.is_empty():
		waypoints.append(p_home_pos)

	var start_pos := work_pos if has_workstation else p_home_pos
	var start_y := start_pos.y if (has_workstation or role_id == "wache") else _sample_ground_y(start_pos.x, start_pos.z, start_pos.y)
	global_position = Vector3(start_pos.x, start_y, start_pos.z)
	if has_workstation and work_look_pos != Vector3.ZERO:
		var look_d := work_look_pos - global_position
		if Vector2(look_d.x, look_d.z).length_squared() > 0.01:
			_target_yaw = atan2(look_d.x, look_d.z)
			rotation.y = _target_yaw
	elif waypoints.size() > 1:
		var nxt := waypoints[1] - global_position
		_target_yaw = atan2(nxt.x, nxt.z)
		rotation.y = _target_yaw
	_pause_timer = 0.0 if has_workstation else (1.2 + _rng_phase * 2.8)
	_wp_idx = 0

	if is_village_sleep_time(_current_time_of_day) and has_bed:
		_enter_sleep_immediately()
	return true


func _attach_role_props(model: Node3D) -> void:
	if model == null:
		return
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.68, 0.72, 0.76)
	iron_mat.metallic = 0.82
	iron_mat.roughness = 0.36
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.46, 0.30, 0.18)
	wood_mat.roughness = 0.86
	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = Color(0.70, 0.18, 0.16)
	accent_mat.roughness = 0.84
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.24, 0.76, 0.98)
	water_mat.roughness = 0.18
	water_mat.emission_enabled = true
	water_mat.emission = Color(0.16, 0.62, 0.92)
	water_mat.emission_energy_multiplier = 0.6

	# Versteckter Wassereimer fuer Brunnen-Gaenge (nur waehrend is_fetching_water sichtbar)
	var b_grp := Node3D.new()
	b_grp.name = "WaterBucketProp"
	b_grp.position = Vector3(-0.34, 0.88, 0.22)
	b_grp.visible = false
	var b_body := MeshInstance3D.new()
	var bcm := CylinderMesh.new()
	bcm.top_radius = 0.14
	bcm.bottom_radius = 0.11
	bcm.height = 0.24
	bcm.radial_segments = 10
	b_body.mesh = bcm
	b_body.material_override = wood_mat
	b_grp.add_child(b_body)
	var b_water := MeshInstance3D.new()
	var bwm := CylinderMesh.new()
	bwm.top_radius = 0.12
	bwm.bottom_radius = 0.12
	bwm.height = 0.03
	bwm.radial_segments = 10
	b_water.mesh = bwm
	b_water.position = Vector3(0.0, 0.10, 0.0)
	b_water.material_override = water_mat
	b_grp.add_child(b_water)
	model.add_child(b_grp)
	_water_bucket_prop = b_grp

	var skel := _find_skeleton(model)
	var head_attach: BoneAttachment3D = null
	if skel != null:
		for cand_h in ["mixamorig_Head", "mixamorig:Head", "Head"]:
			if skel.find_bone(cand_h) >= 0:
				head_attach = BoneAttachment3D.new()
				head_attach.name = "HeadAttachment"
				head_attach.bone_name = cand_h
				skel.add_child(head_attach)
				break

	if role_id == "schmied":
		var h_pivot := Node3D.new()
		h_pivot.name = "SmithHammerProp"
		h_pivot.position = Vector3(0.32, 1.05, 0.24)
		var shaft := MeshInstance3D.new()
		var s_bm := BoxMesh.new()
		s_bm.size = Vector3(0.055, 0.055, 0.44)
		shaft.mesh = s_bm
		shaft.position = Vector3(0.0, 0.0, 0.20)
		shaft.material_override = wood_mat
		h_pivot.add_child(shaft)
		var head := MeshInstance3D.new()
		var hd_bm := BoxMesh.new()
		hd_bm.size = Vector3(0.11, 0.18, 0.12)
		head.mesh = hd_bm
		head.position = Vector3(0.0, 0.0, 0.40)
		head.material_override = iron_mat
		h_pivot.add_child(head)
		model.add_child(h_pivot)
		_work_prop = h_pivot
	elif role_id == "metzger":
		var c_pivot := Node3D.new()
		c_pivot.name = "ButcherCleaverProp"
		c_pivot.position = Vector3(0.32, 1.04, 0.24)
		var handle := MeshInstance3D.new()
		var h_bm := BoxMesh.new()
		h_bm.size = Vector3(0.045, 0.045, 0.18)
		handle.mesh = h_bm
		handle.position = Vector3(0.0, 0.0, 0.08)
		handle.material_override = wood_mat
		c_pivot.add_child(handle)
		var blade := MeshInstance3D.new()
		var b_bm := BoxMesh.new()
		b_bm.size = Vector3(0.025, 0.14, 0.26)
		blade.mesh = b_bm
		blade.position = Vector3(0.0, 0.02, 0.26)
		blade.material_override = iron_mat
		c_pivot.add_child(blade)
		model.add_child(c_pivot)
		_work_prop = c_pivot
	elif role_id == "wache":
		var gear := Node3D.new()
		gear.name = "GuardGear"
		var helm_root: Node3D = Node3D.new()
		helm_root.name = "GuardHelm"
		var helm := MeshInstance3D.new()
		var hc := CylinderMesh.new()
		hc.top_radius = 0.125
		hc.bottom_radius = 0.155
		hc.height = 0.15
		hc.radial_segments = 12
		helm.mesh = hc
		helm.position = Vector3(0.0, 0.16 if head_attach != null else 1.78, 0.0)
		helm.material_override = iron_mat
		helm_root.add_child(helm)
		var crest := MeshInstance3D.new()
		var cr := BoxMesh.new()
		cr.size = Vector3(0.038, 0.09, 0.20)
		crest.mesh = cr
		crest.position = Vector3(0.0, 0.26 if head_attach != null else 1.88, 0.0)
		crest.material_override = accent_mat
		helm_root.add_child(crest)
		if head_attach != null:
			head_attach.add_child(helm_root)
		else:
			gear.add_child(helm_root)
		var spear_shaft := MeshInstance3D.new()
		var ss := CylinderMesh.new()
		ss.top_radius = 0.026
		ss.bottom_radius = 0.028
		ss.height = 2.05
		ss.radial_segments = 8
		spear_shaft.mesh = ss
		spear_shaft.position = Vector3(0.42, 1.05, 0.16)
		spear_shaft.material_override = wood_mat
		gear.add_child(spear_shaft)
		var tip := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 0.004
		tc.bottom_radius = 0.05
		tc.height = 0.28
		tc.radial_segments = 6
		tip.mesh = tc
		tip.position = Vector3(0.42, 2.20, 0.16)
		tip.material_override = iron_mat
		gear.add_child(tip)
		model.add_child(gear)
		_guard_gear = gear
	elif role_id == "zauberer":
		# Maennlicher Dorfzauberer: spitzer blauer Magierhut auf Kopfknochen, Silberbart, Arkanstab
		var zg := Node3D.new()
		zg.name = "WizardGear"
		var robe_blue := StandardMaterial3D.new()
		robe_blue.albedo_color = Color(0.16, 0.28, 0.62)
		robe_blue.roughness = 0.85
		var band_gold := StandardMaterial3D.new()
		band_gold.albedo_color = Color(0.84, 0.72, 0.36)
		band_gold.metallic = 0.55
		band_gold.roughness = 0.42
		var beard_mat := StandardMaterial3D.new()
		beard_mat.albedo_color = Color(0.84, 0.85, 0.88)
		beard_mat.roughness = 0.90
		var orb_cyan := StandardMaterial3D.new()
		orb_cyan.albedo_color = Color(0.28, 0.88, 1.0)
		orb_cyan.emission_enabled = true
		orb_cyan.emission = Color(0.22, 0.82, 1.0)
		orb_cyan.emission_energy_multiplier = 2.0
		var hy := 0.18 if head_attach != null else 1.80
		var brim := MeshInstance3D.new()
		var br_m := CylinderMesh.new()
		br_m.top_radius = 0.31; br_m.bottom_radius = 0.33; br_m.height = 0.035; br_m.radial_segments = 16
		brim.mesh = br_m; brim.position = Vector3(0.0, hy, 0.0); brim.material_override = robe_blue
		zg.add_child(brim)
		var band := MeshInstance3D.new()
		var bd_m := CylinderMesh.new()
		bd_m.top_radius = 0.155; bd_m.bottom_radius = 0.17; bd_m.height = 0.055; bd_m.radial_segments = 14
		band.mesh = bd_m; band.position = Vector3(0.0, hy + 0.045, 0.0); band.material_override = band_gold
		zg.add_child(band)
		var cone := MeshInstance3D.new()
		var cn_m := CylinderMesh.new()
		cn_m.top_radius = 0.02; cn_m.bottom_radius = 0.155; cn_m.height = 0.46; cn_m.radial_segments = 14
		cone.mesh = cn_m; cone.position = Vector3(0.0, hy + 0.26, -0.02); cone.rotation_degrees.x = -8.0; cone.material_override = robe_blue
		zg.add_child(cone)
		var beard := MeshInstance3D.new()
		beard.name = "WizardBeard"
		var b_m := CylinderMesh.new()
		b_m.top_radius = 0.085; b_m.bottom_radius = 0.025; b_m.height = 0.24; b_m.radial_segments = 10
		beard.mesh = b_m; beard.position = Vector3(0.0, (-0.12 if head_attach != null else 1.44), 0.11); beard.material_override = beard_mat
		zg.add_child(beard)
		if head_attach != null:
			head_attach.add_child(zg)
		else:
			model.add_child(zg)
		_role_gear = zg
		var staff := Node3D.new()
		staff.name = "ArcaneStaffProp"
		staff.position = Vector3(0.42, 1.00, 0.18)
		var s_shaft := MeshInstance3D.new()
		var ssm := CylinderMesh.new()
		ssm.top_radius = 0.026; ssm.bottom_radius = 0.030; ssm.height = 1.92; ssm.radial_segments = 8
		s_shaft.mesh = ssm; s_shaft.position = Vector3(0.0, 0.0, 0.0); s_shaft.material_override = wood_mat
		staff.add_child(s_shaft)
		var orb := MeshInstance3D.new()
		var om := SphereMesh.new()
		om.radius = 0.09; om.height = 0.18
		orb.mesh = om; orb.position = Vector3(0.0, 1.00, 0.0); orb.material_override = orb_cyan
		staff.add_child(orb)
		model.add_child(staff)
		_work_prop = staff
	elif role_id == "hexe":
		# Weibliche Dorfhexe: violetter Hexenhut auf Kopfknochen, Seitenzöpfe (kein Bart!), Smaragdstab
		var wg := Node3D.new()
		wg.name = "WitchGear"
		var robe_purp := StandardMaterial3D.new()
		robe_purp.albedo_color = Color(0.28, 0.14, 0.42)
		robe_purp.roughness = 0.85
		var band_teal := StandardMaterial3D.new()
		band_teal.albedo_color = Color(0.18, 0.72, 0.56)
		band_teal.roughness = 0.55
		var hair_mat := StandardMaterial3D.new()
		hair_mat.albedo_color = Color(0.46, 0.20, 0.14)
		hair_mat.roughness = 0.86
		var orb_em := StandardMaterial3D.new()
		orb_em.albedo_color = Color(0.26, 0.92, 0.52)
		orb_em.emission_enabled = true
		orb_em.emission = Color(0.20, 0.86, 0.46)
		orb_em.emission_energy_multiplier = 2.0
		var why := 0.18 if head_attach != null else 1.80
		var wbrim := MeshInstance3D.new()
		var wbr_m := CylinderMesh.new()
		wbr_m.top_radius = 0.34; wbr_m.bottom_radius = 0.36; wbr_m.height = 0.035; wbr_m.radial_segments = 16
		wbrim.mesh = wbr_m; wbrim.position = Vector3(0.0, why, 0.0); wbrim.material_override = robe_purp
		wg.add_child(wbrim)
		var wband := MeshInstance3D.new()
		var wbd_m := CylinderMesh.new()
		wbd_m.top_radius = 0.155; wbd_m.bottom_radius = 0.17; wbd_m.height = 0.055; wbd_m.radial_segments = 14
		wband.mesh = wbd_m; wband.position = Vector3(0.0, why + 0.045, 0.0); wband.material_override = band_teal
		wg.add_child(wband)
		var wcone := MeshInstance3D.new()
		var wcn_m := CylinderMesh.new()
		wcn_m.top_radius = 0.02; wcn_m.bottom_radius = 0.155; wcn_m.height = 0.52; wcn_m.radial_segments = 14
		wcone.mesh = wcn_m; wcone.position = Vector3(0.0, why + 0.28, -0.04); wcone.rotation_degrees.x = -14.0; wcone.material_override = robe_purp
		wg.add_child(wcone)
		for sx in [-0.14, 0.14]:
			var braid := MeshInstance3D.new()
			braid.name = "WitchBraid"
			var brm := CylinderMesh.new()
			brm.top_radius = 0.040; brm.bottom_radius = 0.030; brm.height = 0.36; brm.radial_segments = 8
			braid.mesh = brm; braid.position = Vector3(float(sx), (-0.06 if head_attach != null else 1.50), 0.02); braid.material_override = hair_mat
			wg.add_child(braid)
		if head_attach != null:
			head_attach.add_child(wg)
		else:
			model.add_child(wg)
		_role_gear = wg
		var wstaff := Node3D.new()
		wstaff.name = "WitchStaffProp"
		wstaff.position = Vector3(0.42, 1.00, 0.18)
		var ws_shaft := MeshInstance3D.new()
		var wssm := CylinderMesh.new()
		wssm.top_radius = 0.024; wssm.bottom_radius = 0.028; wssm.height = 1.88; wssm.radial_segments = 8
		ws_shaft.mesh = wssm; ws_shaft.material_override = wood_mat
		wstaff.add_child(ws_shaft)
		var worb := MeshInstance3D.new()
		var wom := SphereMesh.new()
		wom.radius = 0.085; wom.height = 0.17
		worb.mesh = wom; worb.position = Vector3(0.0, 0.98, 0.0); worb.material_override = orb_em
		wstaff.add_child(worb)
		model.add_child(wstaff)
		_work_prop = wstaff


static func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for ch in root.get_children():
		var found := _find_skeleton(ch)
		if found != null:
			return found
	return null


func _apply_role_tints(root: Node, cfg: Dictionary, biome_style: Dictionary) -> void:
	var wall_tint: Color = biome_style.get("wall_tint", Color.WHITE)
	var b_mix := Color.WHITE.lerp(wall_tint, 0.16)
	var tunic_c: Color = (cfg.get("tunic", Color(0.75, 0.68, 0.56)) as Color) * b_mix
	var accent_c: Color = (cfg.get("accent", Color(0.62, 0.28, 0.20)) as Color)
	var hair_c: Color = (cfg.get("hair", Color(0.36, 0.24, 0.14)) as Color)
	var skin_c: Color = (cfg.get("skin", Color(0.88, 0.72, 0.58)) as Color)
	var v_shift := (_rng_phase - 0.5) * 0.10
	tunic_c = Color(clampf(tunic_c.r + v_shift, 0.15, 0.98), clampf(tunic_c.g + v_shift * 0.6, 0.15, 0.98), clampf(tunic_c.b - v_shift * 0.4, 0.15, 0.98))
	_tint_node_mats(root, tunic_c, accent_c, hair_c, skin_c)


func _tint_node_mats(node: Node, tunic_c: Color, accent_c: Color, hair_c: Color, skin_c: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var base := mi.get_active_material(s)
				if base is StandardMaterial3D:
					var mn := (base as StandardMaterial3D).resource_name.to_lower()
					var dup: StandardMaterial3D = null
					if mn.contains("villager_tunic"):
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = tunic_c
					elif mn.contains("villager_accent"):
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = accent_c
					elif mn.contains("villager_hair"):
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = hair_c
					elif mn.contains("villager_skin"):
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = skin_c
					elif (base as StandardMaterial3D).albedo_texture != null and role_id != "bauer":
						# Sanfte Berufs-Faerbung ueber die echte Meshy-PBR-Textur (erhaelt alle Texturdetails!)
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = Color.WHITE.lerp(tunic_c, 0.30)
					if dup != null:
						mi.set_surface_override_material(s, dup)
	for ch in node.get_children():
		_tint_node_mats(ch, tunic_c, accent_c, hair_c, skin_c)


func _sample_ground_y(wx: float, wz: float, fallback_y: float) -> float:
	if _chunk_manager != null and _chunk_manager.generator != null:
		var gy := _chunk_manager.generator.get_surface_height_smooth(wx, wz)
		if fallback_y > gy + 0.55:
			return fallback_y
		if gy >= float(TerrainGenerator.SEA_LEVEL) - 0.15:
			return gy
		if fallback_y >= float(TerrainGenerator.SEA_LEVEL) + 0.2:
			return fallback_y
	return fallback_y


func _play_anim(anim_name: String, force: bool = false) -> void:
	if _anim_player == null:
		return
	if not force and _current_anim == anim_name:
		return
	var target := anim_name
	if not _anim_player.has_animation(target):
		var alias_map := {
			"Walk": "Walk_Run",
			"Work": "Axtschwung",
			"Guard": "Schildblock",
			"Sit": "Sitzen",
			"Wave": "Idle",
		}
		if alias_map.has(anim_name) and _anim_player.has_animation(str(alias_map[anim_name])):
			target = str(alias_map[anim_name])
		else:
			var found := ""
			for a_name in _anim_player.get_animation_list():
				if str(a_name).to_lower().begins_with(anim_name.to_lower()):
					found = str(a_name)
					break
			if found.is_empty():
				return
			target = found
	var anim_res := _anim_player.get_animation(target)
	if anim_res != null:
		anim_res.loop_mode = Animation.LOOP_LINEAR
	_anim_player.play(target, 0.22)
	_current_anim = anim_name


func get_current_anim_name() -> String:
	return _current_anim


func is_interactable_npc() -> bool:
	return not is_dead


func is_magic_caster() -> bool:
	return role_id == "zauberer" or role_id == "hexe"


func get_magic_profession() -> String:
	return "zauberer" if is_magic_caster() else ""


func is_trader() -> bool:
	return (not is_dead) and (not trade_offers.is_empty())


func is_at_workstation() -> bool:
	if not has_workstation:
		return false
	return is_working or global_position.distance_to(work_pos) <= 2.4


func get_water_offer_index() -> int:
	for i in trade_offers.size():
		if bool(trade_offers[i].get("is_water", false)):
			return i
	return -1


func get_water_stock() -> int:
	if is_magic_caster():
		return water_reserve
	var wi := get_water_offer_index()
	if wi >= 0:
		return int(trade_offers[wi].get("stock", 0))
	return 0


func get_max_water_stock() -> int:
	if is_magic_caster():
		return max_water_reserve
	var wi := get_water_offer_index()
	if wi >= 0:
		return int(trade_offers[wi].get("max_stock", 4))
	return 0


func next_recipe_water_cost() -> int:
	var rec: Dictionary = WIZARD_RECIPES[_recipe_idx % WIZARD_RECIPES.size()]
	return int(rec.get("water_cost", 1))


func needs_water_refill() -> bool:
	if well_stand_pos == Vector3.ZERO or is_dead or is_sleeping:
		return false
	if role_id == "haendler":
		var wi := get_water_offer_index()
		return wi >= 0 and int(trade_offers[wi].get("stock", 0)) <= 0
	if is_magic_caster():
		return water_reserve < next_recipe_water_cost()
	return false


func can_trade_now() -> Dictionary:
	if is_dead:
		return {"ok": false, "reason": ""}
	if is_sleeping:
		return {"ok": false, "reason": "%s (schläft): „Es ist schon Dämmerung — komm morgen früh ab 06:00 Uhr wieder vorbei.“" % display_name}
	if is_fetching_water:
		return {"ok": false, "reason": "%s: „Mein Wasservorrat ist leer — ich hole gerade frisches Wasser am Dorfbrunnen!“" % display_name}
	if role_id == "haendler" and not is_at_workstation():
		_returning_to_work = true
		_returning_via_door = false
		_pause_timer = 0.0
		return {"ok": false, "reason": "%s: „Ich mache gerade eine kurze Runde — komm gleich mit zu meinem Marktstand, dort können wir handeln!“" % display_name}
	return {"ok": true, "reason": ""}


func execute_trade(offer_idx: int, inv: PlayerInventory) -> Dictionary:
	var chk := can_trade_now()
	if not bool(chk.get("ok", false)):
		return {"ok": false, "message": str(chk.get("reason", "Handel derzeit nicht möglich.")), "water_depleted": false}
	if inv == null or offer_idx < 0 or offer_idx >= trade_offers.size():
		return {"ok": false, "message": "Ungültiges Angebot.", "water_depleted": false}
	var off: Dictionary = trade_offers[offer_idx]
	var stock := int(off.get("stock", 0))
	if stock <= 0:
		return {"ok": false, "message": "Dieser Posten ist derzeit ausverkauft.", "water_depleted": false}
	var give_id := str(off["give_id"])
	var give_qty := int(off["give_qty"])
	var cost_id := str(off["cost_id"])
	var cost_qty := int(off["cost_qty"])
	if not inv.has_item(cost_id, cost_qty):
		return {"ok": false, "message": "Es fehlen %d× %s." % [cost_qty, ItemCatalog.get_item_name(cost_id)], "water_depleted": false}
	inv.remove_item(cost_id, cost_qty)
	var added := inv.add_item(give_id, give_qty)
	if added <= 0:
		inv.add_item(cost_id, cost_qty)
		return {"ok": false, "message": "Dein Inventar ist voll.", "water_depleted": false}
	off["stock"] = stock - 1
	trades_completed += 1
	if is_magic_caster() and cost_id == "wasser":
		water_reserve = mini(max_water_reserve, water_reserve + cost_qty)
	var water_depleted := false
	if bool(off.get("is_water", false)) and int(off["stock"]) <= 0:
		_pending_water_refill = true
		water_depleted = true
	var msg := "Getauscht: +%d× %s gegen %d× %s." % [added, ItemCatalog.get_item_name(give_id), cost_qty, ItemCatalog.get_item_name(cost_id)]
	if water_depleted:
		msg += " (Wasservorrat leer — holt gleich am Dorfbrunnen nach!)"
	return {"ok": true, "message": msg, "water_depleted": water_depleted, "give_id": give_id, "give_qty": added}


func _start_fetch_water() -> void:
	if is_fetching_water or is_dead or is_sleeping or well_stand_pos == Vector3.ZERO:
		return
	is_fetching_water = true
	is_working = false
	_leaving_station = false
	_returning_to_work = false
	_returning_via_door = false
	_wake_leaving_bed = false
	if _work_prop != null and is_instance_valid(_work_prop):
		_work_prop.rotation.x = 0.0
	if station_door_front != Vector3.ZERO and has_workstation and global_position.distance_to(work_pos) <= 3.0 and global_position.distance_to(station_door_front) > 0.85:
		_fetch_stage = 0
	else:
		_fetch_stage = 1
	if _water_bucket_prop != null and is_instance_valid(_water_bucket_prop):
		_water_bucket_prop.visible = true


func trigger_pending_water_refill_if_needed() -> bool:
	if (_pending_water_refill or needs_water_refill()) and not is_fetching_water and not is_sleeping and not is_dead and not _trading_paused:
		_start_fetch_water()
		return is_fetching_water
	return false


func get_target_hud_text() -> String:
	if is_dead:
		return ""
	if is_sleeping:
		return "%s (schläft) · [E] Ansprechen" % display_name
	if is_fetching_water:
		return "%s (holt Wasser am Brunnen) · [E] Sprechen" % display_name
	if is_trader():
		if is_magic_caster():
			return "%s · [E] Alchemie & Handeln" % display_name
		return "%s · [E] Handeln" % display_name
	return "%s · [E] Sprechen" % display_name


func get_dialogue_text() -> String:
	return dialogue_text


func interact_talk(player_pos: Vector3) -> String:
	if is_sleeping:
		return "%s (schläft): „Es ist schon Dämmerung — komm morgen früh ab 06:00 Uhr wieder vorbei.“" % display_name
	_talk_timer = 4.5
	_talk_look_pos = player_pos
	_is_waving = false
	_play_anim("Idle")
	if _dialogues.is_empty():
		return dialogue_text
	var line := _dialogues[_dialogue_idx % _dialogues.size()]
	dialogue_text = line
	_dialogue_idx = (_dialogue_idx + 1) % _dialogues.size()
	return line


func is_working_at_station() -> bool:
	return (not is_dead) and (not is_sleeping) and (not is_fetching_water) and is_working


func take_damage(amount: float, _attacker_pos: Vector3 = Vector3.ZERO, _weapon_label: String = "") -> Dictionary:
	if is_dead:
		return {"hit": false, "killed": false, "drops": [], "label": display_name, "hp": 0.0, "max_hp": max_hp}
	hp = maxf(0.0, hp - maxf(0.1, amount))
	if hp <= 0.0:
		is_dead = true
		is_working = false
		is_sleeping = false
		is_fetching_water = false
		_trading_paused = false
		_work_timer = 0.0
		_returning_to_work = false
		velocity = Vector3.ZERO
		if _col_shape != null and is_instance_valid(_col_shape):
			_col_shape.disabled = true
		if _anim_player != null:
			_anim_player.speed_scale = 1.0
			_anim_player.stop()
		if _water_bucket_prop != null and is_instance_valid(_water_bucket_prop):
			_water_bucket_prop.visible = false
		if _model_root != null and is_instance_valid(_model_root):
			_model_root.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			_model_root.position = Vector3(0.0, 0.18, 0.0)
		var drop_id := "rohes_fleisch" if role_id == "metzger" else ("eisen" if role_id == "schmied" else ("wasser" if is_magic_caster() else "holzbretter"))
		return {
			"hit": true,
			"killed": true,
			"label": display_name,
			"hp": 0.0,
			"max_hp": max_hp,
			"drops": [{"id": drop_id, "count": 2}],
		}
	return {"hit": true, "killed": false, "label": display_name, "hp": hp, "max_hp": max_hp, "drops": []}


func _enter_sleep_immediately() -> void:
	is_sleeping = true
	is_working = false
	is_fetching_water = false
	_leaving_station = false
	_returning_to_work = false
	_returning_via_door = false
	_sleep_via_door = false
	_wake_leaving_bed = false
	global_position = bed_pos
	rotation.y = deg_to_rad(bed_yaw_deg)
	if _water_bucket_prop != null and is_instance_valid(_water_bucket_prop):
		_water_bucket_prop.visible = false
	if _work_prop != null and is_instance_valid(_work_prop):
		_work_prop.visible = false
	if _model_root != null and is_instance_valid(_model_root):
		_model_root.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		_model_root.position = Vector3(0.0, 0.14, 0.78)
	if _anim_player != null:
		_anim_player.speed_scale = 0.35
	_play_anim("Idle", true)


func _exit_sleep_pose() -> void:
	is_sleeping = false
	_wake_leaving_bed = (bed_door_front != Vector3.ZERO)
	if _model_root != null and is_instance_valid(_model_root):
		_model_root.rotation_degrees = Vector3.ZERO
		_model_root.position = Vector3.ZERO
	if _work_prop != null and is_instance_valid(_work_prop):
		_work_prop.visible = true
	if _anim_player != null:
		_anim_player.speed_scale = 1.0
	_play_anim("Idle", true)
	if has_workstation:
		_returning_to_work = true
		_returning_via_door = (station_door_front != Vector3.ZERO)


func _move_toward_point(target: Vector3, delta: float, force_elevated: bool = false) -> bool:
	var to_t := target - global_position
	var flat_d := Vector2(to_t.x, to_t.z).length()
	if flat_d <= 0.45:
		return true
	var dir_xz := Vector2(to_t.x, to_t.z) / maxf(flat_d, 0.001)
	var step_dist := minf(flat_d, _move_speed * delta)
	var next_x := global_position.x + dir_xz.x * step_dist
	var next_z := global_position.z + dir_xz.y * step_dist
	var gy_next := _chunk_manager.generator.get_surface_height_smooth(next_x, next_z) if (_chunk_manager != null and _chunk_manager.generator != null) else target.y
	var is_elevated_wp := force_elevated or (role_id == "wache" or target.y > gy_next + 0.45 or global_position.y > gy_next + 0.45)
	var next_y := lerpf(global_position.y, target.y, minf(1.0, step_dist / maxf(flat_d, 0.05))) if is_elevated_wp else _sample_ground_y(next_x, next_z, target.y)
	global_position = Vector3(next_x, next_y, next_z)
	_target_yaw = atan2(dir_xz.x, dir_xz.y)
	rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 6.0))
	_play_anim("Walk")
	return false


func _refill_water_from_well() -> void:
	if role_id == "haendler":
		var wi := get_water_offer_index()
		if wi >= 0:
			trade_offers[wi]["stock"] = int(trade_offers[wi].get("max_stock", 4))
	elif is_magic_caster():
		water_reserve = max_water_reserve
		var wi2 := get_water_offer_index()
		if wi2 >= 0:
			trade_offers[wi2]["stock"] = int(trade_offers[wi2].get("max_stock", 4))
	well_refills_completed += 1
	_pending_water_refill = false


func _brew_one_potion() -> void:
	var rec: Dictionary = WIZARD_RECIPES[_recipe_idx % WIZARD_RECIPES.size()]
	var w_cost := int(rec.get("water_cost", 1))
	if water_reserve < w_cost:
		return
	water_reserve = maxi(0, water_reserve - w_cost)
	potions_brewed_count += 1
	var pot_id := str(rec.get("id", ""))
	for off in trade_offers:
		if str(off.get("give_id", "")) == pot_id:
			var max_s := int(off.get("max_stock", 3))
			off["stock"] = mini(max_s, int(off.get("stock", 0)) + 1)
			break
	_recipe_idx = (_recipe_idx + 1) % WIZARD_RECIPES.size()


func _physics_process(delta: float) -> void:
	if paused or is_dead:
		return

	# 1) Waehrend geoeffnetem Handelsfenster ruhig zum Spieler schauen
	if _trading_paused:
		if _player_ref != null and is_instance_valid(_player_ref):
			var to_tp := _player_ref.global_position - global_position
			if Vector2(to_tp.x, to_tp.z).length_squared() > 0.04:
				_target_yaw = atan2(to_tp.x, to_tp.z)
				rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 6.0))
		_play_anim("Idle")
		return

	# 2) Daemmerung/Nacht (18:00-06:00): Dorf schlaeft in den Betten (Dorfwache bleibt wach!)
	if is_village_sleep_time(_current_time_of_day) and has_bed:
		if is_sleeping:
			global_position = bed_pos
			rotation.y = deg_to_rad(bed_yaw_deg)
			if _model_root != null and is_instance_valid(_model_root):
				_model_root.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
				_model_root.position = Vector3(0.0, 0.14, 0.78)
			_play_anim("Idle")
			return
		if _sleep_via_door and bed_door_front != Vector3.ZERO:
			if _move_toward_point(bed_door_front, delta, true):
				_sleep_via_door = false
			return
		if _move_toward_point(bed_pos, delta, true):
			_enter_sleep_immediately()
		return

	# 3) Morgen (06:00-18:00): Aus dem Bett aufstehen und geordnet aus der Tuer treten
	if is_sleeping:
		_exit_sleep_pose()
	if _wake_leaving_bed and bed_door_front != Vector3.ZERO:
		if _move_toward_point(bed_door_front, delta, true):
			_wake_leaving_bed = false
		return

	# 4) Ruhiges Gespraech nach [E]
	if _talk_timer > 0.0:
		_talk_timer -= delta
		if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.global_position.distance_to(global_position) > 6.5:
			_talk_timer = 0.0
		else:
			var to_p := _talk_look_pos - global_position
			if Vector2(to_p.x, to_p.z).length_squared() > 0.04:
				_target_yaw = atan2(to_p.x, to_p.z)
				rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 5.0))
			_is_waving = false
			_play_anim("Idle")
			velocity = Vector3.ZERO
			return

	_is_waving = false

	# 5) Wasser am Dorfbrunnen nachholen (Haendler / Zauberer / Hexe)
	if is_fetching_water or needs_water_refill():
		if not is_fetching_water:
			_start_fetch_water()
		if _fetch_stage == 0:
			if station_door_front != Vector3.ZERO and _move_toward_point(station_door_front, delta, true):
				_fetch_stage = 1
			return
		elif _fetch_stage == 1:
			if _move_toward_point(well_stand_pos, delta, false):
				_fetch_stage = 2
				_fetch_timer = 2.4
				if well_pos != Vector3.ZERO:
					var tw := well_pos - global_position
					if Vector2(tw.x, tw.z).length_squared() > 0.01:
						_target_yaw = atan2(tw.x, tw.z)
						rotation.y = _target_yaw
				if _world_structures != null and is_instance_valid(_world_structures):
					var we := _world_structures.get_well_for_village(village_key)
					if not we.is_empty():
						_world_structures.trigger_well_draw_animation(we, display_name)
			return
		elif _fetch_stage == 2:
			_fetch_timer -= delta
			_play_anim("Idle")
			if _fetch_timer <= 0.0:
				_refill_water_from_well()
				_fetch_stage = 3
				_returning_via_door = (station_door_front != Vector3.ZERO and has_workstation)
			return
		elif _fetch_stage == 3:
			if _returning_via_door and station_door_front != Vector3.ZERO:
				if _move_toward_point(station_door_front, delta, false):
					_returning_via_door = false
				return
			if has_workstation:
				if _move_toward_point(work_pos, delta, true):
					global_position = work_pos
					is_fetching_water = false
					is_working = true
					_work_timer = _base_work_duration
					if _water_bucket_prop != null and is_instance_valid(_water_bucket_prop):
						_water_bucket_prop.visible = false
					_play_anim("Idle")
			else:
				is_fetching_water = false
				if _water_bucket_prop != null and is_instance_valid(_water_bucket_prop):
					_water_bucket_prop.visible = false
			return

	# 6) Berufs-Arbeitsplatz + Dorfrundgang (Schmied, Metzger, Haendler, Zauberer, Hexe)
	if has_workstation:
		if is_working:
			_work_timer -= delta
			_work_anim_phase += delta * (7.5 if work_action == "smith" else (3.6 if work_action == "brew" else (2.0 if work_action == "trade" else 6.0)))
			if work_look_pos != Vector3.ZERO:
				var to_w := work_look_pos - global_position
				if Vector2(to_w.x, to_w.z).length_squared() > 0.01:
					_target_yaw = atan2(to_w.x, to_w.z)
					rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 6.0))
			if _work_prop != null and is_instance_valid(_work_prop):
				if work_action == "brew":
					_work_prop.rotation.x = sin(_work_anim_phase) * 0.28
				else:
					_work_prop.rotation.x = sin(_work_anim_phase) * 0.72
			if work_action in ["smith", "butcher"]:
				_play_anim("Work")
			else:
				_play_anim("Idle")
			if _work_timer <= 0.0:
				if work_action == "brew":
					_brew_one_potion()
					if needs_water_refill():
						_start_fetch_water()
						return
				is_working = false
				work_cycles_completed += 1
				if _work_prop != null and is_instance_valid(_work_prop):
					_work_prop.rotation.x = 0.15
				_stroll_steps_left = maxi(1, waypoints.size())
				_leaving_station = (station_door_front != Vector3.ZERO)
				_returning_to_work = false
				_pause_timer = 0.4
			return
		if _leaving_station and station_door_front != Vector3.ZERO:
			if _move_toward_point(station_door_front, delta, true):
				_leaving_station = false
			return
		if _returning_to_work:
			if _returning_via_door and station_door_front != Vector3.ZERO:
				if _move_toward_point(station_door_front, delta, false):
					_returning_via_door = false
				return
			if _move_toward_point(work_pos, delta, true):
				global_position = work_pos
				is_working = true
				_work_timer = _base_work_duration
				_returning_to_work = false
				_play_anim("Idle")
			return

	# 7) Ruhige Dorf- oder Wachturm-Patrouille
	if waypoints.size() <= 1:
		_play_anim("Idle")
		return

	if _pause_timer > 0.0:
		_pause_timer -= delta
		_play_anim("Idle")
		return

	if _move_toward_point(waypoints[_wp_idx], delta, false):
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		if has_workstation:
			_stroll_steps_left -= 1
			if _stroll_steps_left <= 0:
				_returning_to_work = true
				_returning_via_door = (station_door_front != Vector3.ZERO)
				_pause_timer = 0.4
				return
		_pause_timer = 1.8 + fmod(absf(sin(float(_wp_idx) * 2.13 + _rng_phase * 9.7)) * 1.7, 1.7)
		_play_anim("Idle")


func force_wave_for_preview() -> void:
	_is_waving = true
	_play_anim("Wave", true)


func force_walk_for_preview() -> void:
	_is_waving = false
	_play_anim("Walk", true)
