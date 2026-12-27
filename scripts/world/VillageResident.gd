class_name VillageResident
extends CharacterBody3D

## Animierter, interaktiver Dorf- und Hafenbewohner (v0.52.6).
## Laedt bewohner_dorf.glb, patrouilliert ruhig zwischen Marktplatz-, Gebaeude-
## und Weg-Punkten und spricht erst auf [E] (kein automatisches Winken bei Naehe).
## Zwerge spawnen niemals in Doerfern (nur im Zwergenwald als Waldzwerg-Mob).

const VILLAGER_GLB := "res://assets/models/npcs/bewohner_dorf.glb"

const ROLE_CONFIG := {
	"haendler": {
		"title": "Markthändler",
		"tunic": Color(0.84, 0.68, 0.44),
		"accent": Color(0.18, 0.42, 0.68),
		"hair": Color(0.36, 0.24, 0.14),
		"skin": Color(0.92, 0.76, 0.64),
		"speed": 1.35,
		"dialogue": "Markthändler: „Frische Vorräte, Seile und Eisenwaren! Schau ruhig in die Kisten und Fässer an den Ständen.“",
		"dialogues": [
			"Markthändler: „Frische Vorräte, Seile und Eisenwaren! Schau ruhig in die Kisten und Fässer an den Ständen.“",
			"Markthändler: „Gute Ware aus der Umgebung — bedien dich mit [E] an den Vorratskisten, wenn du etwas brauchst.“",
		],
	},
	"schmied": {
		"title": "Dorfschmied",
		"tunic": Color(0.36, 0.30, 0.28),
		"accent": Color(0.68, 0.24, 0.14),
		"hair": Color(0.18, 0.14, 0.12),
		"skin": Color(0.84, 0.64, 0.50),
		"speed": 1.20,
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
		"speed": 1.15,
		"dialogue": "Tempelhüter: „Der Bund der Zwei Bögen wacht über dieses Dorf. Die Wege führen zu jedem Haus und zum Brunnen.“",
		"dialogues": [
			"Tempelhüter: „Der Bund der Zwei Bögen wacht über dieses Dorf. Die Wege führen zu jedem Haus und zum Brunnen.“",
			"Tempelhüter: „Das Wasser im Dorfbrunnen kommt tief aus der Quelle — ruhe dich hier ruhig kurz aus.“",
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
			"Dorfbewohner: „Hast du die Vorräte neben den Marktständen schon geöffnet? Darin liegt oft nützliches Material.“",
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
		"speed": 1.28,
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
		"speed": 1.18,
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
		"speed": 1.10,
		"dialogue": "Dorfwache: „Von hier oben auf dem Wachturm überblicke ich das ganze Dorf und das Umland.“",
		"dialogues": [
			"Dorfwache: „Von hier oben auf dem Wachturm überblicke ich das ganze Dorf und das Umland.“",
			"Dorfwache: „Die Wendeltreppe führt direkt bis zur Brüstung — alles ruhig an den Dorfgrenzen.“",
		],
	},
	"mueller": {
		"title": "Dorfmüller",
		"tunic": Color(0.86, 0.82, 0.72),
		"accent": Color(0.58, 0.44, 0.28),
		"hair": Color(0.54, 0.42, 0.28),
		"skin": Color(0.92, 0.76, 0.62),
		"speed": 1.25,
		"dialogue": "Dorfmüller: „Der Wind dreht die Flügel stetig — gutes Korn für das ganze Dorf!“",
		"dialogues": [
			"Dorfmüller: „Der Wind dreht die Flügel stetig — gutes Korn für das ganze Dorf!“",
			"Dorfmüller: „Rund um die Windmühle haben wir genug Platz für den neuen Marktplatz gelassen.“",
		],
	},
}

var role_id: String = "bauer"
var display_name: String = "Dorfbewohner"
var village_key: String = ""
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
var has_workstation: bool = false
var is_working: bool = false
var work_cycles_completed: int = 0

var _chunk_manager: ChunkManager = null
var _player_ref: Node3D = null
var _model_root: Node3D = null
var _anim_player: AnimationPlayer = null
var _col_shape: CollisionShape3D = null
var _work_prop: Node3D = null
var _guard_gear: Node3D = null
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
var _stroll_steps_left: int = 0


static var _scene_cache: Dictionary = {}


func set_paused(p: bool) -> void:
	paused = p
	if _anim_player != null:
		if p:
			_anim_player.pause()
		elif not _current_anim.is_empty() and not is_dead:
			_anim_player.play()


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
	p_work_action: String = ""
) -> bool:
	var mapped_role := "handwerker" if p_role_id == "zwerg" else p_role_id
	var cfg: Dictionary = ROLE_CONFIG.get(mapped_role, ROLE_CONFIG["bauer"])
	role_id = mapped_role if ROLE_CONFIG.has(mapped_role) else "bauer"
	is_dwarf = false
	is_dead = false
	paused = false
	max_hp = 10.0
	hp = 10.0
	village_key = p_village_key
	display_name = p_name if (not p_name.is_empty() and p_role_id != "zwerg") else str(cfg.get("title", "Dorfbewohner"))
	work_pos = p_work_pos
	work_look_pos = p_work_look_pos
	work_action = p_work_action
	has_workstation = (not work_action.is_empty() and work_pos != Vector3.ZERO)
	is_working = has_workstation
	work_cycles_completed = 0
	_work_timer = 9.0 if has_workstation else 0.0
	_work_anim_phase = 0.0
	_returning_to_work = false
	_stroll_steps_left = 0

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

	var sc := _load_glb_scene(VILLAGER_GLB)
	if sc == null:
		return false
	_model_root = sc.instantiate() as Node3D
	if _model_root == null:
		return false
	_model_root.name = "Model"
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
		var helm := MeshInstance3D.new()
		var hc := CylinderMesh.new()
		hc.top_radius = 0.14
		hc.bottom_radius = 0.18
		hc.height = 0.18
		hc.radial_segments = 12
		helm.mesh = hc
		helm.position = Vector3(0.0, 1.62, 0.0)
		helm.material_override = iron_mat
		gear.add_child(helm)
		var crest := MeshInstance3D.new()
		var cr := BoxMesh.new()
		cr.size = Vector3(0.04, 0.10, 0.22)
		crest.mesh = cr
		crest.position = Vector3(0.0, 1.74, 0.0)
		crest.material_override = accent_mat
		gear.add_child(crest)
		var spear_shaft := MeshInstance3D.new()
		var ss := CylinderMesh.new()
		ss.top_radius = 0.026
		ss.bottom_radius = 0.028
		ss.height = 2.05
		ss.radial_segments = 8
		spear_shaft.mesh = ss
		spear_shaft.position = Vector3(0.38, 1.05, 0.16)
		spear_shaft.material_override = wood_mat
		gear.add_child(spear_shaft)
		var tip := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 0.004
		tc.bottom_radius = 0.05
		tc.height = 0.28
		tc.radial_segments = 6
		tip.mesh = tc
		tip.position = Vector3(0.38, 2.20, 0.16)
		tip.material_override = iron_mat
		gear.add_child(tip)
		model.add_child(gear)
		_guard_gear = gear


func _apply_role_tints(root: Node, cfg: Dictionary, biome_style: Dictionary) -> void:
	var wall_tint: Color = biome_style.get("wall_tint", Color.WHITE)
	var b_mix := Color.WHITE.lerp(wall_tint, 0.16)
	var tunic_c: Color = (cfg.get("tunic", Color(0.75, 0.68, 0.56)) as Color) * b_mix
	var accent_c: Color = (cfg.get("accent", Color(0.62, 0.28, 0.20)) as Color)
	var hair_c: Color = (cfg.get("hair", Color(0.36, 0.24, 0.14)) as Color)
	var skin_c: Color = (cfg.get("skin", Color(0.88, 0.72, 0.58)) as Color)
	# Sanfte Hautton- & Kleider-Variation pro Instanz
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
		# Fallback fuer abweichende Import-Namen (z. B. mit Suffix)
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


func get_target_hud_text() -> String:
	if is_dead:
		return ""
	return "%s · [E] Sprechen" % display_name


func get_dialogue_text() -> String:
	return dialogue_text


func interact_talk(player_pos: Vector3) -> String:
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
	return (not is_dead) and is_working


func take_damage(amount: float, _attacker_pos: Vector3 = Vector3.ZERO, _weapon_label: String = "") -> Dictionary:
	if is_dead:
		return {"hit": false, "killed": false, "drops": [], "label": display_name, "hp": 0.0, "max_hp": max_hp}
	hp = maxf(0.0, hp - maxf(0.1, amount))
	if hp <= 0.0:
		is_dead = true
		is_working = false
		_work_timer = 0.0
		_returning_to_work = false
		velocity = Vector3.ZERO
		if _col_shape != null and is_instance_valid(_col_shape):
			_col_shape.disabled = true
		if _anim_player != null:
			_anim_player.stop()
		if _model_root != null and is_instance_valid(_model_root):
			_model_root.rotation_degrees.z = 90.0
			_model_root.position.y = 0.18
		var drop_id := "rohes_fleisch" if role_id == "metzger" else ("eisen" if role_id == "schmied" else "holzbretter")
		return {
			"hit": true,
			"killed": true,
			"label": display_name,
			"hp": 0.0,
			"max_hp": max_hp,
			"drops": [{"id": drop_id, "count": 2}],
		}
	return {"hit": true, "killed": false, "label": display_name, "hp": hp, "max_hp": max_hp, "drops": []}


func _move_toward_point(target: Vector3, delta: float) -> bool:
	var to_t := target - global_position
	var flat_d := Vector2(to_t.x, to_t.z).length()
	if flat_d <= 0.45:
		return true
	var dir_xz := Vector2(to_t.x, to_t.z) / maxf(flat_d, 0.001)
	var step_dist := minf(flat_d, _move_speed * delta)
	var next_x := global_position.x + dir_xz.x * step_dist
	var next_z := global_position.z + dir_xz.y * step_dist
	# Fuer Hafen-Steg- & Wachturm-Wegpunkte deren Deckhoehe nutzen, sonst Terrain glatt abtasten
	var gy_next := _chunk_manager.generator.get_surface_height_smooth(next_x, next_z) if (_chunk_manager != null and _chunk_manager.generator != null) else target.y
	var is_elevated_wp := (role_id == "wache" or target.y > gy_next + 0.55 or global_position.y > gy_next + 0.55)
	var next_y := lerpf(global_position.y, target.y, minf(1.0, step_dist / maxf(flat_d, 0.05))) if is_elevated_wp else _sample_ground_y(next_x, next_z, target.y)
	global_position = Vector3(next_x, next_y, next_z)
	_target_yaw = atan2(dir_xz.x, dir_xz.y)
	rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 6.0))
	_play_anim("Walk")
	return false


func _physics_process(delta: float) -> void:
	if paused or is_dead:
		return
	# Ruhige Bewohner: kein automatisches Winken bei Spielernaehe!
	# Nur nach ausdruecklichem Gespraech [E] kurz zuwenden und zuhoeren (Idle).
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
	if has_workstation:
		if is_working:
			_work_timer -= delta
			_work_anim_phase += delta * (7.5 if work_action == "smith" else 6.0)
			if work_look_pos != Vector3.ZERO:
				var to_w := work_look_pos - global_position
				if Vector2(to_w.x, to_w.z).length_squared() > 0.01:
					_target_yaw = atan2(to_w.x, to_w.z)
					rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 6.0))
			if _work_prop != null and is_instance_valid(_work_prop):
				_work_prop.rotation.x = sin(_work_anim_phase) * 0.72
			_play_anim("Idle")
			if _work_timer <= 0.0:
				is_working = false
				work_cycles_completed += 1
				if _work_prop != null and is_instance_valid(_work_prop):
					_work_prop.rotation.x = 0.15
				_stroll_steps_left = maxi(1, waypoints.size())
				_returning_to_work = false
				_pause_timer = 0.6
			return
		if _returning_to_work:
			if _move_toward_point(work_pos, delta):
				global_position = work_pos
				is_working = true
				_work_timer = 9.0
				_returning_to_work = false
				_play_anim("Idle")
			return

	if waypoints.size() <= 1:
		_play_anim("Idle")
		return

	if _pause_timer > 0.0:
		_pause_timer -= delta
		_play_anim("Idle")
		return

	if _move_toward_point(waypoints[_wp_idx], delta):
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		if has_workstation:
			_stroll_steps_left -= 1
			if _stroll_steps_left <= 0:
				_returning_to_work = true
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
