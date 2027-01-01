class_name FaunaManager
extends Node3D

## Biom- und Dorf-Fauna-Manager fuer Umbrakar: Hollow (Phase 4.0 / v0.40.0).
## Spawnt alle 27 geriggten Tier-/Zwerg-/Insekten-Arten streng passend zu
## Klimazone, Biom und Dorf-Hoefen (aus FaunaCatalog / FAUNA_BIOME_MAPPING.json).

signal creature_attacked_player(damage: float, source_label: String, knockback_dir: Vector3)
signal creature_died(creature: FaunaCreature, drops: Array, world_pos: Vector3)
signal village_status_message(msg: String)

const CELL_SIZE := 48.0
const MAX_ACTIVE_CREATURES := 24
const MAX_ACTIVE_RESIDENTS := 32
const MAX_UNDERGROUND_MOBS := 12
const MAX_SPAWNS_PER_FRAME := 1
const MAX_QUEUE_LEN := 12
const SPAWN_MIN_DIST := 14.0
const SPAWN_MAX_DIST := 88.0
const DESPAWN_DIST := 116.0
const UPDATE_INTERVAL := 1.1

const UNDERGROUND_MOB_SPECS := {
	"fels_kriecher": {
		"label": "Fels-Kriecher", "species": "fels_kriecher", "behavior": "territorial",
		"max_hp": 5.5, "attack_damage": 1.1, "aggro_range": 13.0, "chase_persistence_range": 26.0,
		"move_speed": 2.2, "run_speed": 4.4, "size": Vector3(0.84, 0.72, 1.05),
		"drops": [{"id": "stein", "min": 1, "max": 2}, {"id": "kohle", "min": 1, "max": 1}],
	},
	"tiefenfels_schatten": {
		"label": "Tiefenfels-Jäger", "species": "tiefenfels_schatten", "behavior": "territorial",
		"max_hp": 7.5, "attack_damage": 1.5, "aggro_range": 16.0, "chase_persistence_range": 34.0,
		"move_speed": 2.5, "run_speed": 5.0, "size": Vector3(0.88, 0.96, 1.08),
		"drops": [{"id": "eisen", "min": 1, "max": 2}, {"id": "knochen", "min": 1, "max": 2}],
	},
	"bunker_wache": {
		"label": "Bunker-Wache", "species": "bunker_wache", "behavior": "territorial",
		"max_hp": 9.0, "attack_damage": 1.7, "aggro_range": 18.0, "chase_persistence_range": 42.0,
		"move_speed": 2.6, "run_speed": 5.3, "size": Vector3(0.85, 1.85, 0.55),
		"drops": [{"id": "eisen", "min": 2, "max": 3}, {"id": "silber", "min": 1, "max": 1}],
	},
	"kristall_hetzer": {
		"label": "Kristall-Hetzer", "species": "kristall_hetzer", "behavior": "territorial",
		"max_hp": 8.0, "attack_damage": 1.6, "aggro_range": 24.0, "chase_persistence_range": 65.0,
		"move_speed": 3.0, "run_speed": 5.8, "size": Vector3(0.86, 1.24, 1.15),
		"drops": [{"id": "kristall", "min": 1, "max": 2}, {"id": "silber", "min": 1, "max": 1}],
	},
}

var chunk_manager: ChunkManager = null
var player_ref: Node3D = null
var world_structures: WorldStructures = null

var _creatures: Array[FaunaCreature] = []
var _residents: Array[VillageResident] = []
var _ug_mobs: Array[FaunaCreature] = []
var _spawn_queue: Array[Dictionary] = []
var _spawned_cells: Dictionary = {} # cell_key -> true
var _spawned_villages: Dictionary = {} # village_idx -> true
var _spawned_pens: Dictionary = {} # pen_idx -> true
var _spawned_resident_keys: Dictionary = {} # plan_key -> true
var _spawned_ug_zones: Dictionary = {} # zone_key -> true
var _hostile_villages: Dictionary = {} # village_key -> true
var _missing_dispatched: Dictionary = {} # "vkey::name" -> true
var _roll_call_timer: float = 0.0
var _update_timer: float = 0.0
var _seed_int: int = 482917
var difficulty: String = "Normal"
var paused: bool = false
var _underground_mode: bool = false
var current_time_of_day: float = 7.0 / 24.0
var _last_schedule_hour: float = -1.0
var _social_tick_timer: float = 0.0
var _triggered_day_events: Dictionary = {} # event_id -> true (resets each day)
var _village_alarms: Dictionary = {} # village_key -> active physical alarm chain state (Step 5)
var alarm_event_log: Array[Dictionary] = []


func set_underground_mode(active: bool) -> void:
	if _underground_mode == active:
		return
	_underground_mode = active
	for c in _creatures:
		if is_instance_valid(c):
			c.visible = not active
			c.set_paused(paused or active)
	for r in _residents:
		if is_instance_valid(r):
			r.visible = not active
			r.set_paused(paused or active)


func is_underground_mode() -> bool:
	return _underground_mode


func set_difficulty(diff: String) -> void:
	difficulty = DifficultyRules.normalize(diff)
	for c in _creatures:
		if is_instance_valid(c) and not c.is_dead:
			c.set_difficulty(difficulty)
	for m in _ug_mobs:
		if is_instance_valid(m) and not m.is_dead:
			m.set_difficulty(difficulty)


func get_max_active_creatures() -> int:
	return DifficultyRules.get_max_active_creatures(difficulty)


func get_max_spawn_queue() -> int:
	return DifficultyRules.get_max_spawn_queue(difficulty)


func get_max_underground_mobs() -> int:
	return DifficultyRules.get_max_underground_mobs(difficulty)


func get_spawn_cell_size() -> float:
	return DifficultyRules.get_spawn_cell_size(difficulty)


func get_update_interval() -> float:
	return DifficultyRules.get_spawn_update_interval(difficulty)


func get_hostile_spawn_rate_multiplier() -> float:
	return DifficultyRules.get_hostile_spawn_rate_multiplier(difficulty)


func set_time_of_day(tod: float) -> void:
	var prev_h := _last_schedule_hour
	current_time_of_day = fposmod(tod, 1.0)
	var cur_h := fposmod(current_time_of_day * 24.0, 24.0)
	for r in _residents:
		if is_instance_valid(r) and not r.is_dead:
			r.set_time_of_day(current_time_of_day)
	if cur_h < 5.5 or (prev_h >= 0.0 and cur_h + 6.0 < prev_h):
		_triggered_day_events.clear()
	_check_village_schedule_milestones(cur_h)
	_last_schedule_hour = cur_h


func _check_village_schedule_milestones(cur_h: float) -> void:
	if _residents.is_empty():
		return
	# 1) 06:00 Laternenmeisterin schaltet jede Laterne einzeln AN (STRIKT Eriks Regel!)
	if cur_h >= 6.0 and cur_h < 6.85 and not _triggered_day_events.has("lantern_on"):
		var fired := false
		for r in _residents:
			if is_instance_valid(r) and not r.is_dead and r.role_id == "laternenmeisterin":
				if r.trigger_lantern_round(true):
					fired = true
		if fired:
			_triggered_day_events["lantern_on"] = true
	# 2) 07:00 Markthaendler bauen Waren am Marktstand auf (Tragen-Animation)
	if cur_h >= 7.0 and cur_h < 7.85 and not _triggered_day_events.has("market_buildup"):
		var fired_m := false
		for r in _residents:
			if is_instance_valid(r) and not r.is_dead and r.role_id == "haendler":
				if r.trigger_market_buildup():
					fired_m = true
		if fired_m:
			_triggered_day_events["market_buildup"] = true
	# 3) 12:00-13:30 Mittagspause zu zweit auf Dorfbaenken mit 3D-Sprechblasen & Gruppengespraechen
	if cur_h >= 12.0 and cur_h < 13.5 and not _triggered_day_events.has("midday_pause"):
		if _schedule_midday_bench_pairs() > 0:
			_triggered_day_events["midday_pause"] = true
	# 4) 18:00 Markthaendler raeumen Waren ab
	if cur_h >= 18.0 and cur_h < 18.45 and not _triggered_day_events.has("market_packup"):
		var fired_p := false
		for r in _residents:
			if is_instance_valid(r) and not r.is_dead and r.role_id == "haendler":
				if r.trigger_market_packup():
					fired_p = true
		if fired_p:
			_triggered_day_events["market_packup"] = true
	# 5) 18:30 Laternenmeisterin schaltet jede Laterne einzeln AUS (STRIKT Eriks Regel!)
	if cur_h >= 18.5 and cur_h < 18.95 and not _triggered_day_events.has("lantern_off"):
		var fired_off := false
		for r in _residents:
			if is_instance_valid(r) and not r.is_dead and r.role_id == "laternenmeisterin":
				if r.trigger_lantern_round(false):
					fired_off = true
		if fired_off:
			_triggered_day_events["lantern_off"] = true


func _schedule_midday_bench_pairs() -> int:
	if world_structures == null or _residents.is_empty():
		return 0
	var paired_count := 0
	# Benches nach bench_group buendeln (je 2 Sitze pro Dorfbank!)
	var groups: Dictionary = {}
	for seat in world_structures.interactive_seats:
		if str(seat.get("occupied_by", "")) != "":
			continue
		if str(seat.get("seat_type", "bench")) != "bench":
			continue
		var bg := str(seat.get("bench_group", ""))
		if bg.is_empty():
			var sid := str(seat.get("seat_id", ""))
			bg = sid.split("_seat_")[0] if sid.contains("_seat_") else sid
		if not groups.has(bg):
			groups[bg] = []
		(groups[bg] as Array).append(seat)

	var used_res: Dictionary = {}
	var topic_idx := 0
	for bg in groups.keys():
		var pair_seats: Array = groups[bg] as Array
		if pair_seats.size() < 2:
			continue
		var s0: Dictionary = pair_seats[0]
		var s1: Dictionary = pair_seats[1]
		var bench_pos: Vector3 = s0.get("pos", Vector3.ZERO) as Vector3
		var bench_vk := str(s0.get("village_key", ""))
		var candidates: Array[VillageResident] = []
		for r in _residents:
			if not is_instance_valid(r) or r.is_dead or r.is_sleeping or r.is_hostile_to_player:
				continue
			if used_res.has(r) or r.role_id == "wache" or r.is_sitting or r._walking_to_seat:
				continue
			if r.is_lantern_round_active() or r.is_market_busy() or r.is_fetching_water:
				continue
			if not bench_vk.is_empty() and r.village_key != bench_vk:
				continue
			if r.global_position.distance_to(bench_pos) <= 42.0:
				candidates.append(r)
		if candidates.size() < 2:
			continue
		var r0 := candidates[0]
		var r1 := candidates[1]
		var lines := NpcClothingCatalog.get_group_topic(topic_idx)
		topic_idx += 1
		var p0: Vector3 = s0.get("pos", bench_pos) as Vector3
		var p1: Vector3 = s1.get("pos", bench_pos) as Vector3
		var lines_b: Array[String] = []
		if lines.size() >= 2:
			for li in range(1, lines.size()):
				lines_b.append(lines[li])
			lines_b.append(lines[0])
		else:
			lines_b = lines.duplicate()
		if r0.assign_paired_bench_seat(s0, p1, lines, 18.0) and r1.assign_paired_bench_seat(s1, p0, lines_b, 18.0):
			used_res[r0] = true
			used_res[r1] = true
			paired_count += 1
	return paired_count


func _step_village_social(delta: float) -> void:
	_social_tick_timer += delta
	if _social_tick_timer < 0.5:
		return
	_social_tick_timer = 0.0
	if _residents.is_empty() or _underground_mode:
		return
	var cur_h := fposmod(current_time_of_day * 24.0, 24.0)
	if cur_h < 6.0 or cur_h >= 19.0:
		return
	# Begruessungen an Spieler (25s Cooldown in VillageResident.greet_target) & zwischen Passanten
	var has_player := (player_ref != null and is_instance_valid(player_ref))
	var ppos := player_ref.global_position if has_player else Vector3(1e9, 0.0, 1e9)
	for i in _residents.size():
		var r := _residents[i]
		if not is_instance_valid(r) or r.is_dead or r.is_sleeping or r.is_hostile_to_player:
			continue
		if not r.can_greet() or r.is_sitting or r.is_in_group_talk or r.is_lantern_round_active() or r.is_market_busy():
			continue
		if has_player and r.global_position.distance_squared_to(ppos) <= 23.04: # <= 4.8 m
			r.greet_target(ppos, NpcClothingCatalog.get_greeting_line(cur_h, r.role_id, i))
			continue
		for j in range(i + 1, _residents.size()):
			var other := _residents[j]
			if not is_instance_valid(other) or other.is_dead or other.is_sleeping or other.is_hostile_to_player:
				continue
			if r.global_position.distance_squared_to(other.global_position) <= 12.96: # <= 3.6 m
				r.greet_target(other.global_position, NpcClothingCatalog.get_greeting_line(cur_h, r.role_id, i + j))
				if other.can_greet() and not other.is_sitting and not other.is_in_group_talk:
					other.greet_target(r.global_position, NpcClothingCatalog.get_greeting_line(cur_h, other.role_id, j + 1))
				break


func set_paused(p: bool) -> void:
	paused = p
	for c in _creatures:
		if is_instance_valid(c):
			c.set_paused(p or _underground_mode)
	for r in _residents:
		if is_instance_valid(r):
			r.set_paused(p or _underground_mode)
	for m in _ug_mobs:
		if is_instance_valid(m):
			m.set_paused(p)


func is_paused() -> bool:
	return paused


func setup(p_chunk_manager: ChunkManager, p_player: Node3D, p_structures: WorldStructures, world_seed: String) -> void:
	clear_all()
	paused = false
	chunk_manager = p_chunk_manager
	player_ref = p_player
	world_structures = p_structures
	if p_player != null and "difficulty" in p_player:
		difficulty = DifficultyRules.normalize(str(p_player.difficulty))
	_seed_int = absi(world_seed.hash())
	_update_timer = 0.0
	if chunk_manager != null and chunk_manager.generator != null and player_ref != null:
		populate_around(player_ref.global_position)


func clear_all() -> void:
	for c in _creatures:
		if is_instance_valid(c):
			c.queue_free()
	_creatures.clear()
	for r in _residents:
		if is_instance_valid(r):
			r.queue_free()
	_residents.clear()
	for m in _ug_mobs:
		if is_instance_valid(m):
			m.queue_free()
	_ug_mobs.clear()
	_spawn_queue.clear()
	_spawned_cells.clear()
	_spawned_villages.clear()
	_spawned_pens.clear()
	_spawned_resident_keys.clear()
	_spawned_ug_zones.clear()
	_last_schedule_hour = -1.0
	_social_tick_timer = 0.0
	_triggered_day_events.clear()
	_village_alarms.clear()
	alarm_event_log.clear()


func get_active_count() -> int:
	_prune_invalid()
	return _creatures.size()


func get_active_resident_count() -> int:
	_prune_invalid()
	return _residents.size()


func get_active_residents() -> Array[VillageResident]:
	_prune_invalid()
	return _residents.duplicate()


func get_underground_mob_count() -> int:
	_prune_invalid()
	return _ug_mobs.size()


func get_active_creatures() -> Array[FaunaCreature]:
	_prune_invalid()
	return _creatures.duplicate()


func get_queued_spawn_count() -> int:
	return _spawn_queue.size()


func _prune_invalid() -> void:
	var alive: Array[FaunaCreature] = []
	for c in _creatures:
		if is_instance_valid(c) and not c.is_dead:
			alive.append(c)
	_creatures = alive
	var alive_r: Array[VillageResident] = []
	for r in _residents:
		if is_instance_valid(r) and not r.is_dead:
			alive_r.append(r)
	_residents = alive_r
	var alive_ug: Array[FaunaCreature] = []
	for m in _ug_mobs:
		if is_instance_valid(m) and not m.is_dead:
			alive_ug.append(m)
	_ug_mobs = alive_ug


func _enqueue_spawn(creature_id: String, world_pos: Vector3, parent_ref: FaunaCreature = null, cell_key: String = "") -> void:
	if _spawn_queue.size() >= get_max_spawn_queue() or (_creatures.size() + _spawn_queue.size()) >= get_max_active_creatures():
		return
	_spawn_queue.append({
		"id": creature_id,
		"pos": world_pos,
		"parent": parent_ref,
		"cell_key": cell_key
	})


func _process(delta: float) -> void:
	if paused:
		return
	if chunk_manager == null or chunk_manager.generator == null or player_ref == null or not is_instance_valid(player_ref):
		return
	# Verzoegertes Spawnen: GLB asynchron vorladen, dann max. 1 Tier pro Frame (kein Ruckel-Burst!)
	var max_active := get_max_active_creatures()
	if not _underground_mode and not _spawn_queue.is_empty() and _creatures.size() < max_active:
		var spawned_this_frame := 0
		while spawned_this_frame < MAX_SPAWNS_PER_FRAME and not _spawn_queue.is_empty():
			var req: Dictionary = _spawn_queue[0]
			var prep := FaunaCatalog.try_prepare_model_async(str(req["id"]))
			if prep == 0:
				break
			_spawn_queue.pop_front()
			if prep < 0:
				continue
			var p_ref: FaunaCreature = req["parent"] as FaunaCreature
			if p_ref != null and not is_instance_valid(p_ref):
				p_ref = null
			spawn_creature(str(req["id"]), req["pos"] as Vector3, p_ref, str(req["cell_key"]))
			spawned_this_frame += 1
	_update_timer += delta
	_roll_call_timer += delta
	if _roll_call_timer >= 4.0:
		_roll_call_timer = 0.0
		run_mayor_roll_call()
	_step_village_social(delta)
	if _update_timer < get_update_interval():
		return
	_update_timer = 0.0
	_despawn_far(player_ref.global_position)
	populate_around(player_ref.global_position)


func _despawn_far(player_pos: Vector3) -> void:
	var kept: Array[FaunaCreature] = []
	for c in _creatures:
		if not is_instance_valid(c) or c.is_dead:
			continue
		if not c.is_tamed and c.global_position.distance_to(player_pos) > DESPAWN_DIST:
			if not c.spawn_cell_key.is_empty():
				_spawned_cells.erase(c.spawn_cell_key)
			c.queue_free()
		else:
			kept.append(c)
	_creatures = kept
	var kept_r: Array[VillageResident] = []
	for r in _residents:
		if not is_instance_valid(r) or r.is_dead:
			continue
		var keep_alert_npc := (
			r.is_complaining
			or not r.mayor_alarm_state.is_empty()
			or not r.builder_state.is_empty()
			or (r.role_id == "wache" and r.guard_state != "patrol" and not r.guard_state.is_empty())
		)
		if not keep_alert_npc and r.global_position.distance_to(player_pos) > DESPAWN_DIST + 20.0:
			if r.has_meta("plan_key"):
				_spawned_resident_keys.erase(str(r.get_meta("plan_key")))
			r.queue_free()
		else:
			kept_r.append(r)
	_residents = kept_r
	var kept_ug: Array[FaunaCreature] = []
	for m in _ug_mobs:
		if not is_instance_valid(m) or m.is_dead:
			continue
		if m.global_position.distance_to(player_pos) > DESPAWN_DIST:
			if not m.spawn_cell_key.is_empty():
				_spawned_ug_zones.erase(m.spawn_cell_key)
			m.queue_free()
		else:
			kept_ug.append(m)
	_ug_mobs = kept_ug


func spawn_village_resident(plan: Dictionary) -> VillageResident:
	_prune_invalid()
	if _residents.size() >= MAX_ACTIVE_RESIDENTS:
		return null
	var pkey := str(plan.get("plan_key", ""))
	if not pkey.is_empty() and _spawned_resident_keys.has(pkey):
		return null
	if bool(plan.get("is_dwarf", false)) or str(plan.get("role_id", "")) == "zwerg":
		return null
	var vr := VillageResident.new()
	add_child(vr)
	var style: Dictionary = plan.get("style", {})
	var extra := {
		"gender": str(plan.get("gender", "male")),
		"village_center": plan.get("village_center", plan.get("home_pos", Vector3.ZERO)) as Vector3,
		"home_building_id": str(plan.get("home_building_id", "")),
		"bed_id": str(plan.get("bed_id", "")),
		"is_ground_guard": bool(plan.get("is_ground_guard", false)),
		"merchant_profile": str(plan.get("merchant_profile", "")),
		"bed_pos": plan.get("bed_pos", Vector3.ZERO) as Vector3,
		"bed_yaw_deg": float(plan.get("bed_yaw_deg", 0.0)),
		"bed_door_front": plan.get("bed_door_front", Vector3.ZERO) as Vector3,
		"station_door_front": plan.get("station_door_front", Vector3.ZERO) as Vector3,
		"well_pos": plan.get("well_pos", Vector3.ZERO) as Vector3,
		"well_stand_pos": plan.get("well_stand_pos", Vector3.ZERO) as Vector3,
		"well_radius": float(plan.get("well_radius", 1.65)),
		"initial_water": int(plan.get("initial_water", 0)),
		"stagger_idx": int(plan.get("stagger_idx", 0)),
		"time_of_day": current_time_of_day,
		"world_structures": world_structures,
		"fauna_manager": self,
	}
	var ok := vr.setup(
		str(plan.get("role_id", "bauer")),
		str(plan.get("display_name", "")),
		plan.get("home_pos", Vector3.ZERO) as Vector3,
		plan.get("waypoints", []),
		bool(plan.get("is_dwarf", false)),
		style,
		chunk_manager,
		player_ref,
		str(plan.get("village_key", "")),
		str(plan.get("dialogue", "")),
		plan.get("work_pos", Vector3.ZERO) as Vector3,
		plan.get("work_look_pos", Vector3.ZERO) as Vector3,
		str(plan.get("work_action", "")),
		extra
	)
	if not ok:
		vr.queue_free()
		return null
	vr.attacked_player.connect(func(dmg: float, src: String, kb: Vector3) -> void:
		creature_attacked_player.emit(dmg, src, kb)
	)
	vr.village_alert_message.connect(func(msg: String) -> void:
		village_status_message.emit(msg)
	)
	var vk := str(plan.get("village_key", ""))
	if world_structures != null:
		if vr.role_id == "laternenmeisterin":
			var v_lanterns := world_structures.get_lanterns_for_village(vk)
			if not v_lanterns.is_empty():
				vr.set_lantern_route(v_lanterns)
		elif vr.role_id == "haendler":
			var v_stalls := world_structures.get_market_stalls_for_village(vk)
			if not v_stalls.is_empty():
				var want_sid := str(plan.get("market_stall_id", ""))
				var chosen_st: Dictionary = {}
				if not want_sid.is_empty():
					for st in v_stalls:
						if str(st.get("stall_id", "")) == want_sid:
							chosen_st = st
							break
				if chosen_st.is_empty():
					chosen_st = v_stalls[int(plan.get("stagger_idx", 0)) % v_stalls.size()]
				vr.set_market_stall(chosen_st)
	if _hostile_villages.has(vk):
		vr.set_village_hostile(true)
	if not pkey.is_empty():
		vr.set_meta("plan_key", pkey)
		_spawned_resident_keys[pkey] = true
	_residents.append(vr)
	return vr


func spawn_residents_near(center_pos: Vector3, max_dist: float = 110.0) -> int:
	if world_structures == null:
		return 0
	_prune_invalid()
	var spawned := 0
	for plan in world_structures.village_resident_plans:
		if _residents.size() >= MAX_ACTIVE_RESIDENTS:
			break
		var hp: Vector3 = plan.get("home_pos", Vector3.ZERO) as Vector3
		if Vector2(hp.x - center_pos.x, hp.z - center_pos.z).length() > max_dist:
			continue
		if spawn_village_resident(plan) != null:
			spawned += 1
	return spawned


func find_nearest_resident(pos: Vector3, max_dist: float = 4.6) -> VillageResident:
	var best: VillageResident = null
	var best_d := max_dist
	for r in _residents:
		if is_instance_valid(r) and r.is_interactable_npc():
			var d := r.global_position.distance_to(pos)
			if d <= best_d:
				best_d = d
				best = r
	return best


func get_village_mayor(village_key: String) -> VillageResident:
	for r in _residents:
		if is_instance_valid(r) and not r.is_dead and r.village_key == village_key and r.role_id == "buergermeister":
			return r
	return null


func get_village_guards(village_key: String) -> Array[VillageResident]:
	var out: Array[VillageResident] = []
	for r in _residents:
		if is_instance_valid(r) and not r.is_dead and r.village_key == village_key and r.role_id == "wache":
			out.append(r)
	return out


func get_village_builder(village_key: String) -> VillageResident:
	for r in _residents:
		if is_instance_valid(r) and not r.is_dead and r.village_key == village_key and r.role_id == "baumeister":
			return r
	return null


func get_village_alarm_state(village_key: String) -> Dictionary:
	if _village_alarms.has(village_key):
		return (_village_alarms[village_key] as Dictionary).duplicate(true)
	return {}


func is_village_hostile(village_key: String) -> bool:
	return _hostile_villages.has(village_key)


func trigger_village_hostility(village_key: String, reason: String = "Dorfwache eliminiert") -> void:
	if village_key.is_empty():
		return
	_hostile_villages[village_key] = true
	for r in _residents:
		if is_instance_valid(r) and not r.is_dead and r.village_key == village_key:
			r.set_village_hostile(true)
	village_status_message.emit("ALARM: Das gesamte Dorf ist dir ab sofort feindlich gesinnt! (%s)" % reason)


func _record_alarm_event(event_type: String, village_key: String, details: Dictionary = {}) -> void:
	var entry := details.duplicate(true)
	entry["event"] = event_type
	entry["village_key"] = village_key
	entry["time_msec"] = Time.get_ticks_msec()
	alarm_event_log.append(entry)


func on_village_property_damaged(world_pos: Vector3, part_label: String, building_id: String = "", repair_id: String = "") -> void:
	_prune_invalid()
	var best_res: VillageResident = null
	var best_score := 36.0
	for r in _residents:
		if not is_instance_valid(r) or r.is_dead or r.role_id in ["buergermeister", "wache", "baumeister"]:
			continue
		var d_bed := r.bed_pos.distance_to(world_pos) if r.has_bed else 999.0
		var d_work := r.work_pos.distance_to(world_pos) if r.has_workstation else 999.0
		var d_cur := r.global_position.distance_to(world_pos)
		var score := minf(d_bed, minf(d_work, d_cur))
		if not building_id.is_empty() and r.home_building_id == building_id:
			score *= 0.45
		if score < best_score:
			best_score = score
			best_res = r
	if best_res == null:
		return
	var vkey := best_res.village_key
	# Falls eine Wache dieses Dorf gerade wegen eines Schadens prueft -> 1-Tag-Ruhezaehler zuruecksetzen!
	for g in get_village_guards(vkey):
		if g.guard_state == "inspect_damage":
			g.reset_inspect_quiet_timer(world_pos)
	var mayor := get_village_mayor(vkey)
	var reason := "Beschädigt/abgebaut: %s" % part_label
	var alarm_data := {
		"village_key": vkey,
		"stage": "resident_reporting",
		"damage_pos": world_pos,
		"part_label": part_label,
		"building_id": building_id,
		"repair_id": repair_id,
		"reason": reason,
		"reporter_name": best_res.display_name,
		"guard_notified": false,
		"all_clear_reported": false,
		"builder_commissioned": false,
		"repaired": false,
		"quiet_ingame_days": 0.0,
		"inspect_rounds": 0,
	}
	_village_alarms[vkey] = alarm_data
	_record_alarm_event("property_damaged", vkey, {"reporter": best_res.display_name, "part_label": part_label, "repair_id": repair_id})
	if mayor != null:
		# Phase 1: Betroffener Bewohner rennt physisch zum Buergermeister (Wache weiss noch NICHTS!)
		best_res.report_property_complaint(reason, mayor, alarm_data)
		village_status_message.emit("%s bemerkt den Schaden (%s) und rennt zum Bürgermeister!" % [best_res.display_name, part_label])


func on_mayor_received_complaint(village_key: String, mayor: VillageResident, reporter: VillageResident, reason: String, meta: Dictionary = {}) -> void:
	# KEINE Funk-Alarmierung! Der Buergermeister laeuft selbst physisch zur Wache und alarmiert sie vor Ort.
	var guards := get_village_guards(village_key)
	var chosen_guard: VillageResident = null
	for g in guards:
		if g.guard_state == "patrol" and g.is_ground_guard:
			chosen_guard = g
			break
	if chosen_guard == null:
		for g in guards:
			if g.guard_state == "patrol":
				chosen_guard = g
				break
	if chosen_guard == null and not guards.is_empty():
		for g in guards:
			if g.guard_state != "hostile_combat":
				chosen_guard = g
				break
	var alarm_data: Dictionary = (_village_alarms.get(village_key, {}) as Dictionary).duplicate(true)
	for k in meta.keys():
		alarm_data[k] = meta[k]
	alarm_data["village_key"] = village_key
	alarm_data["reason"] = reason
	if not alarm_data.has("damage_pos") or (alarm_data["damage_pos"] as Vector3) == Vector3.ZERO:
		alarm_data["damage_pos"] = reporter.global_position if (reporter != null and is_instance_valid(reporter)) else (mayor.global_position if mayor != null else Vector3.ZERO)
	alarm_data["reporter_name"] = reporter.display_name if (reporter != null and is_instance_valid(reporter)) else str(alarm_data.get("reporter_name", "Dorfbewohner"))
	alarm_data["stage"] = "mayor_alerting_guard"
	alarm_data["guard_notified"] = false
	_village_alarms[village_key] = alarm_data
	if mayor != null and is_instance_valid(mayor) and chosen_guard != null:
		mayor.begin_physical_alert_to_guard(chosen_guard, alarm_data)
		_record_alarm_event("mayor_walking_to_guard", village_key, {"guard": chosen_guard.display_name, "reason": reason})
		village_status_message.emit("Bürgermeister macht sich auf den Weg, um %s persönlich zu alarmieren." % chosen_guard.display_name)


func on_guard_alerted_by_mayor(village_key: String, guard: VillageResident, alarm_data: Dictionary) -> void:
	var rec: Dictionary = (_village_alarms.get(village_key, alarm_data) as Dictionary).duplicate(true)
	rec["stage"] = "guard_inspecting"
	rec["guard_notified"] = true
	rec["guard_name"] = guard.display_name if (guard != null and is_instance_valid(guard)) else "Dorfwache"
	rec["quiet_ingame_days"] = 0.0
	rec["inspect_rounds"] = 0
	_village_alarms[village_key] = rec
	_record_alarm_event("guard_alerted_physically", village_key, {"guard": str(rec["guard_name"])})
	village_status_message.emit("%s wurde persönlich alarmiert und rückt zur Kontrolle am beschädigten Haus aus!" % str(rec["guard_name"]))


func on_guard_reported_all_clear(village_key: String, mayor: VillageResident, guard: VillageResident, alarm_data: Dictionary) -> void:
	var rec: Dictionary = (_village_alarms.get(village_key, alarm_data) as Dictionary).duplicate(true)
	rec["stage"] = "mayor_commissioning_baumeister"
	rec["all_clear_reported"] = true
	rec["quiet_ingame_days"] = maxf(1.0, float(rec.get("quiet_ingame_days", 1.0)))
	_village_alarms[village_key] = rec
	_record_alarm_event("guard_all_clear", village_key, {"guard": guard.display_name if guard != null else "Dorfwache"})
	var builder := get_village_builder(village_key)
	if mayor != null and is_instance_valid(mayor) and builder != null:
		mayor.begin_physical_commission_builder(builder, rec)
		village_status_message.emit("Entwarnung nach 1 ruhigen Tag! Bürgermeister beauftragt jetzt %s mit der Reparatur." % builder.display_name)
	elif builder != null:
		builder.assign_repair_job(rec, mayor)


func on_baumeister_commissioned(village_key: String, builder: VillageResident, alarm_data: Dictionary) -> void:
	var rec: Dictionary = (_village_alarms.get(village_key, alarm_data) as Dictionary).duplicate(true)
	rec["stage"] = "baumeister_dispatched"
	rec["builder_commissioned"] = true
	rec["builder_name"] = builder.display_name if builder != null else "Dorfbaumeister"
	_village_alarms[village_key] = rec
	_record_alarm_event("baumeister_commissioned", village_key, {"builder": str(rec["builder_name"])})


func on_baumeister_started_repair(village_key: String, builder: VillageResident, alarm_data: Dictionary) -> void:
	var rec: Dictionary = (_village_alarms.get(village_key, alarm_data) as Dictionary).duplicate(true)
	rec["stage"] = "baumeister_repairing"
	_village_alarms[village_key] = rec
	_record_alarm_event("baumeister_started_repair", village_key, {"builder": builder.display_name if builder != null else "Dorfbaumeister"})


func on_baumeister_repair_completed(village_key: String, builder: VillageResident, alarm_data: Dictionary, repaired_ok: bool) -> void:
	var rec: Dictionary = (_village_alarms.get(village_key, alarm_data) as Dictionary).duplicate(true)
	rec["stage"] = "resolved"
	rec["repaired"] = repaired_ok
	_village_alarms[village_key] = rec
	_record_alarm_event("baumeister_repair_completed", village_key, {"builder": builder.display_name if builder != null else "Dorfbaumeister", "repaired": repaired_ok})
	village_status_message.emit("%s hat das beschädigte Haus wieder instand gesetzt!" % (builder.display_name if builder != null else "Dorfbaumeister"))


func step_village_alarms(_delta: float, ingame_day_delta: float) -> void:
	if ingame_day_delta <= 0.0:
		return
	for r in _residents:
		if not is_instance_valid(r) or r.is_dead:
			continue
		if r.role_id == "wache" and r.guard_state == "inspect_damage":
			r.inspect_quiet_days += ingame_day_delta
			if _village_alarms.has(r.village_key):
				var rec: Dictionary = _village_alarms[r.village_key]
				rec["quiet_ingame_days"] = r.inspect_quiet_days
				rec["inspect_rounds"] = r.inspect_rounds_completed
				_village_alarms[r.village_key] = rec


func advance_village_alarm_time(ingame_days: float, target_village_key: String = "") -> void:
	if ingame_days <= 0.0:
		return
	for r in _residents:
		if not is_instance_valid(r) or r.is_dead:
			continue
		if not target_village_key.is_empty() and r.village_key != target_village_key:
			continue
		if r.role_id == "wache" and r.guard_state == "inspect_damage":
			r.inspect_quiet_days += ingame_days
			if _village_alarms.has(r.village_key):
				var rec: Dictionary = _village_alarms[r.village_key]
				rec["quiet_ingame_days"] = r.inspect_quiet_days
				rec["inspect_rounds"] = r.inspect_rounds_completed
				_village_alarms[r.village_key] = rec


func on_resident_killed(resident: VillageResident, _killer: Node3D = null) -> void:
	if resident == null:
		return
	var vkey := resident.village_key
	if resident.role_id == "wache":
		trigger_village_hostility(vkey, "%s wurde getötet" % resident.display_name)
		return
	# Vermisster/getoeteter Bewohner oder fehlende Arbeitsgruppe -> Buergermeister schickt Wache auf 50-Chunk-Suche!
	var mayor := get_village_mayor(vkey)
	var guards := get_village_guards(vkey)
	var dispatch_guard: VillageResident = null
	for g in guards:
		if g.is_ground_guard and g.guard_state == "patrol":
			dispatch_guard = g
			break
	if dispatch_guard == null and not guards.is_empty():
		dispatch_guard = guards[0]
	var m_key := "%s::%s" % [vkey, resident.display_name]
	_missing_dispatched[m_key] = true
	if mayor != null:
		mayor.receive_complaint(resident, "Bewohner / Arbeitsgruppe '%s' fehlt!" % resident.display_name)
	if dispatch_guard != null:
		dispatch_guard.dispatch_missing_search(resident.display_name, resident.role_id, resident.village_center, null, VillageResident.MISSING_SEARCH_MAX_CHUNKS)


func run_mayor_roll_call(target_village_key: String = "") -> Array[Dictionary]:
	var dispatched: Array[Dictionary] = []
	var mayors: Array[VillageResident] = []
	for r in _residents:
		if is_instance_valid(r) and not r.is_dead and r.role_id == "buergermeister":
			if target_village_key.is_empty() or r.village_key == target_village_key:
				mayors.append(r)
	for mayor in mayors:
		var vk := mayor.village_key
		if _hostile_villages.has(vk):
			continue
		var guards := get_village_guards(vk)
		var avail_guard: VillageResident = null
		for g in guards:
			if g.guard_state == "patrol":
				avail_guard = g
				if g.is_ground_guard:
					break
		if avail_guard == null:
			continue
		# Pruefe, ob ein lebender Dorfbewohner weit vom Dorf abgekommen ist (> 45 m, innerhalb 50 Chunks)
		for r in _residents:
			if not is_instance_valid(r) or r.is_dead or r.village_key != vk or r.role_id in ["buergermeister", "wache"]:
				continue
			var d_vc := r.global_position.distance_to(mayor.village_center)
			var m_key := "%s::stray::%s" % [vk, r.display_name]
			if d_vc > 45.0 and d_vc <= VillageResident.MISSING_SEARCH_MAX_DIST_M and not _missing_dispatched.has(m_key):
				_missing_dispatched[m_key] = true
				avail_guard.dispatch_missing_search(r.display_name, r.role_id, mayor.village_center, r, VillageResident.MISSING_SEARCH_MAX_CHUNKS)
				dispatched.append({"village_key": vk, "guard": avail_guard, "missing": r.display_name, "alive": true})
				break
	return dispatched


func spawn_creature(creature_id: String, world_pos: Vector3, parent_ref: FaunaCreature = null, cell_key: String = "") -> FaunaCreature:
	if creature_id == "zwerg_dorf" and chunk_manager != null and chunk_manager.generator != null:
		var z_biome := int(chunk_manager.generator.get_column_info(int(floor(world_pos.x)), int(floor(world_pos.z)))["biome"])
		if z_biome != TerrainGenerator.BIOME_DWARF_FOREST:
			return null
	var c := FaunaCreature.new()
	add_child(c)
	if not c.setup(creature_id, world_pos, chunk_manager, player_ref, parent_ref, cell_key):
		c.queue_free()
		return null
	if world_structures != null and c.has_method("set_world_structures"):
		c.set_world_structures(world_structures)
	c.set_difficulty(difficulty)
	c.attacked_player.connect(func(dmg: float, src: String, kb: Vector3) -> void:
		creature_attacked_player.emit(dmg, src, kb)
	)
	c.died.connect(func(cr: FaunaCreature, drops: Array, wp: Vector3) -> void:
		creature_died.emit(cr, drops, wp)
	)
	c.provoked.connect(func(cr: FaunaCreature, herd_sp: String) -> void:
		_alert_nearby_herd(cr, herd_sp, player_ref.global_position if player_ref != null else cr.global_position)
	)
	_creatures.append(c)
	return c


func spawn_underground_mob(mob_id: String, world_pos: Vector3, zone_key: String = "") -> FaunaCreature:
	if not UNDERGROUND_MOB_SPECS.has(mob_id):
		return null
	_prune_invalid()
	if _ug_mobs.size() >= get_max_underground_mobs():
		return null
	var m := FaunaCreature.new()
	add_child(m)
	var spec: Dictionary = UNDERGROUND_MOB_SPECS[mob_id]
	if not m.setup_underground(mob_id, spec, world_pos, chunk_manager, player_ref, zone_key):
		m.queue_free()
		return null
	m.set_difficulty(difficulty)
	m.attacked_player.connect(func(dmg: float, src: String, kb: Vector3) -> void:
		creature_attacked_player.emit(dmg, src, kb)
	)
	m.died.connect(func(cr: FaunaCreature, drops: Array, wp: Vector3) -> void:
		creature_died.emit(cr, drops, wp)
	)
	_ug_mobs.append(m)
	return m


func spawn_bunker_guard_post(post_id: String, label_text: String, world_pos: Vector3, facing_yaw: float, zone_key: String = "bunker_guard_posts") -> FaunaCreature:
	_prune_invalid()
	for existing in _ug_mobs:
		if is_instance_valid(existing) and not existing.is_dead and existing.creature_id == "bunker_wache" and existing.guard_post_id == post_id:
			return existing
	if _ug_mobs.size() >= get_max_underground_mobs():
		return null
	var m := FaunaCreature.new()
	add_child(m)
	var spec: Dictionary = (UNDERGROUND_MOB_SPECS["bunker_wache"] as Dictionary).duplicate(true)
	spec["label"] = label_text
	spec["is_guard_post"] = true
	spec["guard_post_id"] = post_id
	spec["guard_facing_yaw"] = facing_yaw
	spec["aggro_range"] = 9.5
	if not m.setup_underground("bunker_wache", spec, world_pos, chunk_manager, player_ref, zone_key):
		m.queue_free()
		return null
	m.set_difficulty(difficulty)
	m.attacked_player.connect(func(dmg: float, src: String, kb: Vector3) -> void:
		creature_attacked_player.emit(dmg, src, kb)
	)
	m.died.connect(func(cr: FaunaCreature, drops: Array, wp: Vector3) -> void:
		creature_died.emit(cr, drops, wp)
	)
	_ug_mobs.append(m)
	return m


func ensure_bunker_guards_spawned(bunker_slot: Vector3 = Vector3.ZERO) -> Array[FaunaCreature]:
	_prune_invalid()
	var posts: Array = []
	if world_structures != null and world_structures.has_method("get_active_bunker_guard_posts"):
		posts = world_structures.get_active_bunker_guard_posts()
	if posts.is_empty():
		var slot := bunker_slot
		if slot == Vector3.ZERO and chunk_manager != null and chunk_manager.generator != null:
			slot = chunk_manager.generator.get_active_bunker_slot()
		if slot == Vector3.ZERO:
			return []
		posts = [
			{"id": "guard_entry",  "label": "Bunker-Wache (Eingang)",  "pos": slot + Vector3(0.0, 0.05, 6.8), "yaw": PI},
			{"id": "guard_switch", "label": "Bunker-Wache (Schalter)", "pos": slot + Vector3(6.8, 0.05, 3.2), "yaw": PI * 0.5},
			{"id": "guard_vault",  "label": "Bunker-Wache (Tresor)",   "pos": slot + Vector3(0.0, 0.05, 1.8), "yaw": PI},
		]
	var out: Array[FaunaCreature] = []
	for p in posts:
		var g := spawn_bunker_guard_post(str(p["id"]), str(p.get("label", "Bunker-Wache")), p["pos"] as Vector3, float(p.get("yaw", PI)), "bunker_guard_posts")
		if g != null:
			out.append(g)
	return out


func alert_bunker_guards(vault_pos: Vector3) -> Array[FaunaCreature]:
	_prune_invalid()
	var guards: Array[FaunaCreature] = []
	# Zuerst sicherstellen, dass alle 3 festen Bunker-Wachen gespawnt sind (Eingang, Schalter, Tresor)
	if not _spawned_ug_zones.has("bunker_guard_posts"):
		_spawned_ug_zones["bunker_guard_posts"] = true
		var slot := vault_pos - Vector3(0.0, 1.2, 0.2)
		if chunk_manager != null and chunk_manager.generator != null:
			var gs := chunk_manager.generator.get_active_bunker_slot()
			if gs != Vector3.ZERO:
				slot = gs
		ensure_bunker_guards_spawned(slot)
	if not DifficultyRules.are_mobs_hostile(difficulty):
		return guards
	for m in _ug_mobs:
		if is_instance_valid(m) and not m.is_dead and m.creature_id == "bunker_wache":
			if m.global_position.distance_to(vault_pos) <= 32.0:
				m.force_aggro_player()
				guards.append(m)
	return guards


func _alert_nearby_herd(source: FaunaCreature, herd_sp: String, attacker_pos: Vector3) -> void:
	if not DifficultyRules.are_mobs_hostile(difficulty):
		return
	for c in _creatures:
		if is_instance_valid(c) and not c.is_dead and c != source and c.species == herd_sp:
			if c.global_position.distance_to(source.global_position) <= 18.0:
				c.alert_herd(attacker_pos)


func find_nearest_interactable_npc(pos: Vector3, max_dist: float = 4.5) -> FaunaCreature:
	var best: FaunaCreature = null
	var best_d := max_dist
	for c in _creatures:
		if is_instance_valid(c) and c.is_interactable_npc():
			var d := c.global_position.distance_to(pos)
			if d <= best_d:
				best_d = d
				best = c
	return best


func _populate_underground_around(center_pos: Vector3) -> void:
	var max_ug := get_max_underground_mobs()
	if chunk_manager == null or chunk_manager.generator == null or _ug_mobs.size() >= max_ug:
		return
	var gen := chunk_manager.generator
	var sy := float(gen.get_column_info(int(floor(center_pos.x)), int(floor(center_pos.z)))["surface_y"])
	if center_pos.y > sy - 9.0:
		return
	# v0.54.0: 3 feste Bunker-Wachen dauerhaft im aktiven Tiefenfels-Bunker spawnen (Eingang, Schalter, Tresor)
	var b_slot := gen.get_active_bunker_slot()
	if b_slot != Vector3.ZERO and not _spawned_ug_zones.has("bunker_guard_posts") and b_slot.distance_to(center_pos) <= 68.0:
		_spawned_ug_zones["bunker_guard_posts"] = true
		ensure_bunker_guards_spawned(b_slot)
	var pack_scale := DifficultyRules.get_ug_pack_scale(difficulty)
	var layer_id := UndergroundLayerSystem.get_layer_id_at(center_pos.y, sy)
	if layer_id == "kristalltiefe":
		var k_key := "ug_kristall_pack"
		if not _spawned_ug_zones.has(k_key):
			var kr := gen.find_crystal_depths_chamber(center_pos.x, center_pos.z, false)
			if bool(kr.get("found", false)):
				var kc: Vector3 = kr["center"]
				var kfl := float(kr["floor_y"])
				if kc.distance_to(center_pos) <= 78.0:
					_spawned_ug_zones[k_key] = true
					var k_count := clampi(int(round(4.0 * pack_scale)), 4, 8)
					for i in k_count:
						var ang := float(i) * (TAU / float(k_count)) + 0.5
						var mp := Vector3(kc.x + cos(ang) * 7.5, kfl + 0.1, kc.z + sin(ang) * 6.5)
						spawn_underground_mob("kristall_hetzer", mp, k_key)
	elif layer_id == "tiefenfels":
		var t_cell := 28.0 if pack_scale >= 1.9 else (34.0 if pack_scale >= 1.4 else 40.0)
		var t_key := "ug_tf_%d_%d" % [int(floor(center_pos.x / t_cell)), int(floor(center_pos.z / t_cell))]
		if not _spawned_ug_zones.has(t_key):
			_spawned_ug_zones[t_key] = true
			var t_cnt := 3 if pack_scale >= 1.9 else (2 if pack_scale >= 1.4 else 1)
			for ti in t_cnt:
				var off_t := Vector3(8.5 + float(ti) * 2.6, 0.0, -5.0 + float(ti % 2) * 3.0)
				spawn_underground_mob("tiefenfels_schatten", center_pos + off_t, t_key)
	elif layer_id == "fels":
		var f_cell := 32.0 if pack_scale >= 1.9 else (40.0 if pack_scale >= 1.4 else 48.0)
		var f_key := "ug_fels_%d_%d" % [int(floor(center_pos.x / f_cell)), int(floor(center_pos.z / f_cell))]
		if not _spawned_ug_zones.has(f_key):
			_spawned_ug_zones[f_key] = true
			var f_cnt := 3 if pack_scale >= 1.9 else (2 if pack_scale >= 1.4 else 1)
			for fi in f_cnt:
				var off_f := Vector3(-7.0 - float(fi) * 2.4, 0.0, 6.0 - float(fi % 2) * 2.8)
				spawn_underground_mob("fels_kriecher", center_pos + off_f, f_key)


func populate_around(center_pos: Vector3) -> void:
	_prune_invalid()
	_populate_underground_around(center_pos)
	_populate_nearby_villages(center_pos)
	var max_c := get_max_active_creatures()
	var max_q := get_max_spawn_queue()
	if (_creatures.size() + _spawn_queue.size()) >= max_c or _spawn_queue.size() >= max_q:
		return
	var cell_sz := get_spawn_cell_size()
	var scan_r := 2 if cell_sz >= 44.0 else 3
	var hostile_bias := DifficultyRules.get_hostile_pick_bias(difficulty)
	var extra_h := DifficultyRules.get_hostile_extra_per_cell(difficulty)
	var cx0 := int(floor(center_pos.x / cell_sz))
	var cz0 := int(floor(center_pos.z / cell_sz))
	var cell_offsets: Array[Vector2i] = []
	for dz in range(-scan_r, scan_r + 1):
		for dx in range(-scan_r, scan_r + 1):
			cell_offsets.append(Vector2i(dx, dz))
	cell_offsets.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a.x * a.x + a.y * a.y) < (b.x * b.x + b.y * b.y)
	)
	for off in cell_offsets:
		if (_creatures.size() + _spawn_queue.size()) >= max_c or _spawn_queue.size() >= max_q:
			return
		var cell_x := cx0 + off.x
		var cell_z := cz0 + off.y
		var ckey := "%d_%d" % [cell_x, cell_z]
		if _spawned_cells.has(ckey):
			continue
		var h := WorldSeed.hash_2d(cell_x + 17, cell_z - 29, _seed_int)
		var wx := (float(cell_x) + 0.18 + float(h % 64) / 100.0) * cell_sz
		var wz := (float(cell_z) + 0.18 + float((h >> 6) % 64) / 100.0) * cell_sz
		var d2 := Vector2(wx - center_pos.x, wz - center_pos.z).length()
		if d2 < SPAWN_MIN_DIST or d2 > SPAWN_MAX_DIST:
			continue
		_spawned_cells[ckey] = true
		var info := chunk_manager.generator.get_column_info(int(floor(wx)), int(floor(wz)))
		var sy := float(info.get("surface_y_f", float(info["surface_y"])))
		if sy < float(TerrainGenerator.SEA_LEVEL) + 0.8:
			continue
		var biome_id := int(info["biome"])
		var candidates := FaunaCatalog.get_species_for_biome(biome_id)
		if candidates.is_empty():
			continue
		var hostile_candidates := FaunaCatalog.get_hostile_species_for_biome(biome_id)
		# Zusaetzliche gegnerische Spawns auf Hart & Umbrakar zuerst einreihen (strikt biom-gueltig)
		if not hostile_candidates.is_empty() and extra_h > 0:
			var add_n := 0
			if extra_h == 1:
				add_n = 1 if ((h >> 16) % 100) < 65 else 0
			else:
				add_n = 1 + (1 if ((h >> 16) % 100) < 60 else 0)
			for ei in add_n:
				if (_creatures.size() + _spawn_queue.size()) >= max_c or _spawn_queue.size() >= max_q:
					break
				var h_id := hostile_candidates[(h + ei * 7) % hostile_candidates.size()]
				var ang_e := float(ei) * 2.1 + float(h % 12) * 0.45
				var ex := wx + cos(ang_e) * (3.2 + float(ei) * 1.4)
				var ez := wz + sin(ang_e) * (3.2 + float(ei) * 1.4)
				var esy := chunk_manager.get_surface_height_world(ex, ez)
				if esy >= float(TerrainGenerator.SEA_LEVEL) + 0.6:
					_enqueue_spawn(h_id, Vector3(ex, esy, ez), null, ckey)
		if (_creatures.size() + _spawn_queue.size()) >= max_c or _spawn_queue.size() >= max_q:
			return
		var pick_id := candidates[h % candidates.size()]
		if not hostile_candidates.is_empty() and (float((h >> 12) % 100) / 100.0) < hostile_bias:
			pick_id = hostile_candidates[(h >> 5) % hostile_candidates.size()]
		var c_info := FaunaCatalog.get_info(pick_id)
		var sp := str(c_info.get("species", ""))
		var bundle := FaunaCatalog.get_herd_bundle_for_species(sp)
		if not bundle.is_empty() and (h % 3) != 0:
			_spawn_herd_bundle(bundle, wx, wz, ckey)
		else:
			var hmin := int(c_info.get("herd_min", 1))
			var hmax := mini(3, int(c_info.get("herd_max", 2)))
			var cnt := hmin if hmax <= hmin else (hmin + (h % (hmax - hmin + 1)))
			cnt = mini(cnt, max_c - (_creatures.size() + _spawn_queue.size()))
			for i in cnt:
				var ang := float(i) * (TAU / maxf(1.0, float(cnt))) + float(h % 10) * 0.2
				var rad := 0.0 if i == 0 else randf_range(1.6, 3.8)
				var sx := wx + cos(ang) * rad
				var sz := wz + sin(ang) * rad
				var s_y := chunk_manager.get_surface_height_world(sx, sz)
				if s_y < float(TerrainGenerator.SEA_LEVEL) + 0.6:
					continue
				_enqueue_spawn(pick_id, Vector3(sx, s_y, sz), null, ckey)


func _is_safe_land_spawn(wx: float, wz: float) -> Dictionary:
	var sy := chunk_manager.get_surface_height_world(wx, wz)
	if sy < float(TerrainGenerator.SEA_LEVEL) + 0.65:
		return {"ok": false, "y": sy}
	# Steile Klippen (> 36°) meiden, damit Tiere satt auf begehbarem Gelaende spawnen
	var hx := chunk_manager.get_surface_height_world(wx + 1.0, wz)
	var hz := chunk_manager.get_surface_height_world(wx, wz + 1.0)
	var slope_tan := sqrt((hx - sy) * (hx - sy) + (hz - sy) * (hz - sy))
	if slope_tan > 0.72:
		return {"ok": false, "y": sy}
	return {"ok": true, "y": sy}


func _find_nearby_dry_spawn(wx: float, wz: float, rad: float, seed_off: float) -> Dictionary:
	for k in 6:
		var ang := seed_off + float(k) * (TAU / 6.0)
		var tx := wx + cos(ang) * rad
		var tz := wz + sin(ang) * rad
		var res := _is_safe_land_spawn(tx, tz)
		if bool(res["ok"]):
			return {"ok": true, "pos": Vector3(tx, float(res["y"]), tz)}
	return {"ok": false, "pos": Vector3.ZERO}


func _spawn_herd_bundle(bundle: Dictionary, wx: float, wz: float, ckey: String) -> void:
	var leader_id := str(bundle.get("leader", ""))
	var female_id := str(bundle.get("female", ""))
	var young_id := str(bundle.get("young", ""))
	var lead_chk := _is_safe_land_spawn(wx, wz)
	if not bool(lead_chk["ok"]):
		return
	var sy0 := float(lead_chk["y"])
	if not leader_id.is_empty():
		_enqueue_spawn(leader_id, Vector3(wx, sy0, wz), null, ckey)
	if not female_id.is_empty():
		var f_sp := _find_nearby_dry_spawn(wx, wz, 2.6, 0.43)
		if bool(f_sp["ok"]):
			_enqueue_spawn(female_id, f_sp["pos"] as Vector3, null, ckey)
	if not young_id.is_empty():
		var y_sp := _find_nearby_dry_spawn(wx, wz, 2.9, 1.02)
		if bool(y_sp["ok"]):
			_enqueue_spawn(young_id, y_sp["pos"] as Vector3, null, ckey)


func _populate_nearby_villages(center_pos: Vector3) -> void:
	if world_structures == null or chunk_manager == null:
		return
	var max_c := get_max_active_creatures()
	spawn_residents_near(center_pos, 105.0)
	spawn_farmhouse_pen_animals_near(center_pos, 130.0)
	for idx in world_structures.village_centers.size():
		if _spawned_villages.has(idx) or (_creatures.size() + _spawn_queue.size()) >= max_c:
			continue
		var vc2: Vector2 = world_structures.village_centers[idx]
		if vc2.distance_to(Vector2(center_pos.x, center_pos.z)) > SPAWN_MAX_DIST:
			continue
		_spawned_villages[idx] = true
		var col := chunk_manager.generator.get_column_info(int(floor(vc2.x)), int(floor(vc2.y)))
		var bid := int(col["biome"])
		var village_pool := FaunaCatalog.get_village_species_for_biome(bid)
		var vkey := "village_%d" % idx
		var spawn_n := mini(4, maxi(2, village_pool.size()))
		for i in spawn_n:
			if (_creatures.size() + _spawn_queue.size()) >= max_c:
				break
			var cid := village_pool[i % village_pool.size()]
			var ang := float(i) * (TAU / float(spawn_n)) + 0.4
			var sx := vc2.x + cos(ang) * 14.0
			var sz := vc2.y + sin(ang) * 14.0
			var sy := chunk_manager.get_surface_height_world(sx, sz)
			if sy >= float(TerrainGenerator.SEA_LEVEL) + 0.5:
				_enqueue_spawn(cid, Vector3(sx, sy, sz), null, vkey)


func spawn_farmhouse_pen_animals_near(center_pos: Vector3, max_dist: float = 130.0) -> int:
	if world_structures == null or chunk_manager == null:
		return 0
	var pens: Array[Dictionary] = world_structures.get_farmhouse_pens()
	var spawned_now := 0
	# Zwei friedliche, dorfbewohner-freundliche Nutztier-Arten pro Bauernhaus-Gehege (v0.56.0)
	var species_sets := [
		["schwein_sau", "schwein_ferkel", "schaf_weiblich", "schaf_lamm"],
		["schaf_weiblich", "schaf_lamm", "huhn_henne", "huhn_kueken"],
		["schwein_sau", "schwein_ferkel", "huhn_henne", "huhn_hahn"],
	]
	for pi in pens.size():
		if _spawned_pens.has(pi):
			continue
		var pen: Dictionary = pens[pi]
		var pc: Vector3 = pen.get("center", Vector3.ZERO) as Vector3
		if Vector2(pc.x - center_pos.x, pc.z - center_pos.z).length() > max_dist:
			continue
		_spawned_pens[pi] = true
		var pts: Array = pen.get("spawn_points", [])
		var chosen: Array = species_sets[pi % species_sets.size()]
		var pyaw := float(pen.get("yaw_deg", 0.0))
		var hx := float(pen.get("half_x", 3.0))
		var hz := float(pen.get("half_z", 2.9))
		var gate: BuildingDoor = pen.get("gate_door", null) as BuildingDoor
		for si in mini(pts.size(), chosen.size()):
			var cid := str(chosen[si])
			if FaunaCatalog.get_info(cid).is_empty():
				continue
			var sp: Vector3 = pts[si] as Vector3
			var c := spawn_creature(cid, sp, null, "farmhouse_pen_%d" % pi)
			if c != null:
				c.configure_pen(pc, pyaw, hx, hz, gate)
				spawned_now += 1
	return spawned_now
