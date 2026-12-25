class_name FaunaManager
extends Node3D

## Biom- und Dorf-Fauna-Manager fuer Umbrakar: Hollow (Phase 4.0 / v0.40.0).
## Spawnt alle 27 geriggten Tier-/Zwerg-/Insekten-Arten streng passend zu
## Klimazone, Biom und Dorf-Hoefen (aus FaunaCatalog / FAUNA_BIOME_MAPPING.json).

signal creature_attacked_player(damage: float, source_label: String, knockback_dir: Vector3)
signal creature_died(creature: FaunaCreature, drops: Array, world_pos: Vector3)

const CELL_SIZE := 48.0
const MAX_ACTIVE_CREATURES := 24
const MAX_SPAWNS_PER_FRAME := 1
const MAX_QUEUE_LEN := 12
const SPAWN_MIN_DIST := 14.0
const SPAWN_MAX_DIST := 88.0
const DESPAWN_DIST := 116.0
const UPDATE_INTERVAL := 1.1

var chunk_manager: ChunkManager = null
var player_ref: Node3D = null
var world_structures: WorldStructures = null

var _creatures: Array[FaunaCreature] = []
var _spawn_queue: Array[Dictionary] = []
var _spawned_cells: Dictionary = {} # cell_key -> true
var _spawned_villages: Dictionary = {} # village_idx -> true
var _update_timer: float = 0.0
var _seed_int: int = 482917


func setup(p_chunk_manager: ChunkManager, p_player: Node3D, p_structures: WorldStructures, world_seed: String) -> void:
	clear_all()
	chunk_manager = p_chunk_manager
	player_ref = p_player
	world_structures = p_structures
	_seed_int = absi(world_seed.hash())
	_update_timer = 0.0
	if chunk_manager != null and chunk_manager.generator != null and player_ref != null:
		populate_around(player_ref.global_position)


func clear_all() -> void:
	for c in _creatures:
		if is_instance_valid(c):
			c.queue_free()
	_creatures.clear()
	_spawn_queue.clear()
	_spawned_cells.clear()
	_spawned_villages.clear()


func get_active_count() -> int:
	_prune_invalid()
	return _creatures.size()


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


func _enqueue_spawn(creature_id: String, world_pos: Vector3, parent_ref: FaunaCreature = null, cell_key: String = "") -> void:
	if _spawn_queue.size() >= MAX_QUEUE_LEN or (_creatures.size() + _spawn_queue.size()) >= MAX_ACTIVE_CREATURES:
		return
	_spawn_queue.append({
		"id": creature_id,
		"pos": world_pos,
		"parent": parent_ref,
		"cell_key": cell_key
	})


func _process(delta: float) -> void:
	if chunk_manager == null or chunk_manager.generator == null or player_ref == null or not is_instance_valid(player_ref):
		return
	# Verzoegertes Spawnen: GLB asynchron vorladen, dann max. 1 Tier pro Frame (kein Ruckel-Burst!)
	if not _spawn_queue.is_empty() and _creatures.size() < MAX_ACTIVE_CREATURES:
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
	if _update_timer < UPDATE_INTERVAL:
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


func spawn_creature(creature_id: String, world_pos: Vector3, parent_ref: FaunaCreature = null, cell_key: String = "") -> FaunaCreature:
	var c := FaunaCreature.new()
	add_child(c)
	if not c.setup(creature_id, world_pos, chunk_manager, player_ref, parent_ref, cell_key):
		c.queue_free()
		return null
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


func _alert_nearby_herd(source: FaunaCreature, herd_sp: String, attacker_pos: Vector3) -> void:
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


func populate_around(center_pos: Vector3) -> void:
	_prune_invalid()
	_populate_nearby_villages(center_pos)
	if (_creatures.size() + _spawn_queue.size()) >= MAX_ACTIVE_CREATURES or _spawn_queue.size() >= MAX_QUEUE_LEN:
		return
	var cx0 := int(floor(center_pos.x / CELL_SIZE))
	var cz0 := int(floor(center_pos.z / CELL_SIZE))
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if (_creatures.size() + _spawn_queue.size()) >= MAX_ACTIVE_CREATURES or _spawn_queue.size() >= MAX_QUEUE_LEN:
				return
			var cell_x := cx0 + dx
			var cell_z := cz0 + dz
			var ckey := "%d_%d" % [cell_x, cell_z]
			if _spawned_cells.has(ckey):
				continue
			var h := WorldSeed.hash_2d(cell_x + 17, cell_z - 29, _seed_int)
			var wx := (float(cell_x) + 0.18 + float(h % 64) / 100.0) * CELL_SIZE
			var wz := (float(cell_z) + 0.18 + float((h >> 6) % 64) / 100.0) * CELL_SIZE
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
			var pick_id := candidates[h % candidates.size()]
			var c_info := FaunaCatalog.get_info(pick_id)
			var sp := str(c_info.get("species", ""))
			var bundle := FaunaCatalog.get_herd_bundle_for_species(sp)
			if not bundle.is_empty() and (h % 3) != 0:
				_spawn_herd_bundle(bundle, wx, wz, ckey)
			else:
				var hmin := int(c_info.get("herd_min", 1))
				var hmax := mini(3, int(c_info.get("herd_max", 2)))
				var cnt := hmin if hmax <= hmin else (hmin + (h % (hmax - hmin + 1)))
				cnt = mini(cnt, MAX_ACTIVE_CREATURES - (_creatures.size() + _spawn_queue.size()))
				for i in cnt:
					var ang := float(i) * (TAU / maxf(1.0, float(cnt))) + float(h % 10) * 0.2
					var rad := 0.0 if i == 0 else randf_range(1.6, 3.8)
					var sx := wx + cos(ang) * rad
					var sz := wz + sin(ang) * rad
					var s_y := chunk_manager.get_surface_height_world(sx, sz)
					if s_y < float(TerrainGenerator.SEA_LEVEL) + 0.6:
						continue
					_enqueue_spawn(pick_id, Vector3(sx, s_y, sz), null, ckey)


func _spawn_herd_bundle(bundle: Dictionary, wx: float, wz: float, ckey: String) -> void:
	var leader_id := str(bundle.get("leader", ""))
	var female_id := str(bundle.get("female", ""))
	var young_id := str(bundle.get("young", ""))
	var sy0 := chunk_manager.get_surface_height_world(wx, wz)
	if not leader_id.is_empty():
		_enqueue_spawn(leader_id, Vector3(wx, sy0, wz), null, ckey)
	if not female_id.is_empty():
		var fx := wx + 2.4
		var fz := wz + 1.1
		_enqueue_spawn(female_id, Vector3(fx, chunk_manager.get_surface_height_world(fx, fz), fz), null, ckey)
	if not young_id.is_empty():
		var yx := wx + 1.6
		var yz := wz + 2.5
		_enqueue_spawn(young_id, Vector3(yx, chunk_manager.get_surface_height_world(yx, yz), yz), null, ckey)


func _populate_nearby_villages(center_pos: Vector3) -> void:
	if world_structures == null or chunk_manager == null:
		return
	for idx in world_structures.village_centers.size():
		if _spawned_villages.has(idx) or (_creatures.size() + _spawn_queue.size()) >= MAX_ACTIVE_CREATURES:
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
			if (_creatures.size() + _spawn_queue.size()) >= MAX_ACTIVE_CREATURES:
				break
			var cid := village_pool[i % village_pool.size()]
			var ang := float(i) * (TAU / float(spawn_n)) + 0.4
			var sx := vc2.x + cos(ang) * 14.0
			var sz := vc2.y + sin(ang) * 14.0
			var sy := chunk_manager.get_surface_height_world(sx, sz)
			if sy >= float(TerrainGenerator.SEA_LEVEL) + 0.5:
				_enqueue_spawn(cid, Vector3(sx, sy, sz), null, vkey)
		# Dorfzwerg im Zwergenwald/Gebirge oder Starter-Dorf als Begleiter-NPC
		if not FaunaCatalog.get_info("zwerg_dorf").is_empty():
			var zx := vc2.x + 2.5
			var zz := vc2.y + 4.5
			_enqueue_spawn("zwerg_dorf", Vector3(zx, chunk_manager.get_surface_height_world(zx, zz), zz), null, vkey)
