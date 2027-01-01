class_name ChunkManager
extends Node3D

## Verwaltet prozedurale Smooth-Surface-Nets-Chunks (Umbrakar: Hollow, v0.5.0).
## - MultiMeshInstance3D GPU-Instancing fuer alle 9 Baumarten, Bodenbewuchs & 9 Steinarten
## - Sanftes Ausblenden mit Distanz (visibility_range_fade_mode) gegen Aufpoppen
## - Leichte Baumstamm-Kollisionen im Spielerradius
## - Ruckel-Fix: MAX_COMMITS_PER_FRAME = 1 & vorkalkulierte Kollisionen

signal chunk_loaded(coord: Vector2i)
signal tree_undermined(tree_info: Dictionary, fall_dir: Vector3)

const OreCatalogRef := preload("res://scripts/world/OreCatalog.gd")
const CaveTreasureCatalogRef := preload("res://scripts/world/CaveTreasureCatalog.gd")
const HarvestDurabilityCatalogRef := preload("res://scripts/world/HarvestDurabilityCatalog.gd")
const UndergroundPoiBuilderRef := preload("res://scripts/world/UndergroundPoiBuilder.gd")

const CHUNK_SIZE := 16
const CHUNK_HEIGHT := 256
const COLLISION_RADIUS := 2
const PRECOMPUTE_COL_RADIUS := 2
const MAX_CONCURRENT_JOBS := 12
const MAX_COMMITS_PER_FRAME := 3
const OVERVIEW_COMMITS_PER_FRAME := 4
const PRELOAD_COMMITS_PER_FRAME := 20
const COMMIT_TIME_BUDGET_USEC := 2500
const OVERVIEW_COMMIT_TIME_BUDGET_USEC := 3000
const FAR_CHUNK_COMMIT_INTERVAL := 0.03
const NEAR_URGENT_RADIUS := 14
const LOD0_RADIUS := 2
const LOD1_RADIUS := 8
const MIN_INITIAL_SYNC_CHUNKS := 9
const INTERACTIVE_PRELOAD_CHUNKS := 100
const KEEP_VISIBLE_MARGIN := 2
const SHADOW_CAST_TREE_RADIUS := 5
const SHADOW_CAST_TERRAIN_RADIUS := 6
const MAX_CACHED_CHUNKS := 1600
const MAX_CACHED_CHUNKS_MITTEL := 900
const MAX_CACHED_CHUNKS_HOCH := 1600
const MAX_CACHED_CHUNKS_ULTRA := 2600
const UNDERGROUND_SURFACE_RADIUS := 1
const UNDERGROUND_CAVE_RADIUS := 6
const SURFACE_OVERVIEW_HEIGHT_ABOVE_GROUND := 8.0
const ROT_REFRESH_MIN_DOT := 0.62
const ROT_REFRESH_COOLDOWN_MS := 750
const SPRINT_LOOKAHEAD_SECONDS := 60.0    # 1 Minute sprintend (9.8 m/s -> 588 m -> 37 Chunks voraus!)
const FLY_LOOKAHEAD_SECONDS := 20.0       # 20 Sekunden fliegend (24 m/s -> 30 Chunks, Sprint-Flug bis 66 Chunks!)
const SPRINT_LOOKAHEAD_CHUNKS := 37
const MAX_FLY_LOOKAHEAD_CHUNKS := 66
const CORRIDOR_HALF_WIDTH_SPRINT := 5
const CORRIDOR_HALF_WIDTH_FLY := 4
const LOADED_MASK_SIZE := 128
const MASK_RECENTER_THRESHOLD := 16
const REGION_TIER1_CHUNKS := 4
const REGION_TIER2_CHUNKS := 6
const REGION_TIER2_ROCK_MAX_CHUNKS := 12
const REGION_REBUILD_DEBOUNCE_MS := 140
const MAX_LRU_EVICTIONS_PER_TICK := 36
const TIER1_KEEP_GROUND_TYPES := {
	"cactus_barrel": true,
	"cactus_saguaro": true,
	"cactus_prickly": true,
	"desert_bush": true,
	"dry_bush_desert": true,
	"tumbleweed": true,
	"dry_shrub": true,
	"reeds": true,
	"fern": true,
}
const TIER2_SKIP_TREE_CLUTTER := {
	"bush": true,
	"sapling": true,
	"stump": true,
	"fallen_log": true,
	"root_cluster": true,
	"spruce_stump_fresh": true,
}

enum StreamLayerMode {
	SURFACE_GROUND = 0,
	SURFACE_OVERVIEW = 1,
	UNDERGROUND = 2,
}

var generator: TerrainGenerator = null
var delta_storage: DeltaStorage = null
var target_render_distance: int = 20
var override_render_distance: int = -1
var water_level_offset: float = 0.0
var fluid_flow := FluidFlowSystem.new()
var _player_flying: bool = false
var _player_speed: float = 9.8
var paused: bool = false
var _refresh_needed_on_unpause: bool = false

var _fluid_root: Node3D = null
var _region_batch_root: Node3D = null
var _region_batches: Dictionary = {} # Vector3i(tier, rx, rz) -> Dictionary
var _dirty_region_batches: Dictionary = {} # Vector3i -> int (first dirty timestamp ms)
var _chunks: Dictionary = {}
var _visible_chunks: Dictionary = {} # Vector2i -> true (O(visible) iteration statt O(alle gecachten Chunks))
var _hidden_lru: Array[Vector2i] = []
var _hidden_lru_head: int = 0
var _queued_set: Dictionary = {}
var _pending_queue: Array[Vector2i] = []
var _pending_collision_queue: Array[Vector2i] = []
var _upgrade_queue: Array[Vector2i] = []
var _upgrade_queued_set: Dictionary = {}
var _deferred_remesh_queue: Array[Vector2i] = []
var _inflight_tasks: Array[int] = []
var _completed_results: Array[Dictionary] = []
var _results_mutex := Mutex.new()
var _last_player_chunk := Vector2i(999999, 999999)
var _player_underground: bool = false
var _underground_occluded: bool = false
var _stream_layer_mode: int = StreamLayerMode.SURFACE_GROUND
var _cached_min_radius_m: float = 16.0
var _min_radius_dirty: bool = true
var _last_min_radius_calc_ms: int = 0
var _look_dir_xz := Vector2(0.0, -1.0)
var _stream_dir_xz := Vector2.ZERO
var _last_refresh_dir := Vector2(0.0, -1.0)


func _get_active_stream_dir() -> Vector2:
	if _player_flying and _stream_dir_xz.length_squared() > 0.01:
		return _stream_dir_xz
	return _look_dir_xz
var _last_rot_refresh_ms: int = 0
var _access_tick: int = 0
var _evicted_count: int = 0
var _preload_target_count: int = 100
var _preload_complete: bool = false
var _load_phase: String = "Generieren"
var _far_commit_accum: float = 0.0
var _shutting_down: bool = false
var _initialized: bool = false
var _loaded_mask_tex: ImageTexture = null
var _loaded_mask_bytes := PackedByteArray()
var _loaded_mask_full_rebuild: bool = true
var _mask_origin_chunk := Vector2i(-64, -64)
var _mask_dirty: bool = true
var _active_stream_loaded: int = 0
var _active_stream_total: int = 1
var _visible_circle_loaded: int = 0
var _visible_circle_total: int = 1
var _last_frame_budget_usec: int = 0
var _avg_frame_budget_usec: float = 0.0
var _peak_frame_budget_usec: int = 0
var _shared_cyl_shapes: Dictionary = {}
var _terrain_crack_root: Node3D = null
var _terrain_crack_nodes: Dictionary = {}
static var _terrain_crack_textures: Dictionary = {}
static var _terrain_crack_quad_mesh: QuadMesh = null
static var _vorgrath_meshes_built: bool = false
static var _vorgrath_pedestal_mesh: ArrayMesh = null
static var _vorgrath_obelisk_mesh: ArrayMesh = null
static var _vorgrath_runes_mesh: ArrayMesh = null
static var _vorgrath_crystal_mesh: ArrayMesh = null


func set_paused(p: bool) -> void:
	paused = p
	if not p and _refresh_needed_on_unpause and _initialized and not _shutting_down:
		_refresh_needed_on_unpause = false
		_refresh_chunk_targets(_last_player_chunk)


func is_paused() -> bool:
	return paused


func is_mask_dirty() -> bool:
	if _mask_dirty or _loaded_mask_tex == null:
		return true
	var half := LOADED_MASK_SIZE / 2
	var mask_center := _mask_origin_chunk + Vector2i(half, half)
	return absi(_last_player_chunk.x - mask_center.x) >= MASK_RECENTER_THRESHOLD or absi(_last_player_chunk.y - mask_center.y) >= MASK_RECENTER_THRESHOLD


func set_underground_occlusion(active: bool) -> void:
	if _underground_occluded == active:
		return
	_underground_occluded = active
	if _region_batch_root != null and is_instance_valid(_region_batch_root):
		_region_batch_root.visible = not active
	for coord_v in _chunks.keys():
		var coord: Vector2i = coord_v
		_apply_underground_occlusion_to_chunk(coord, _chunks[coord])


func is_underground_occluded() -> bool:
	return _underground_occluded


func _apply_underground_occlusion_to_chunk(coord: Vector2i, rec: Dictionary) -> void:
	var n: Node3D = rec.get("node", null)
	if n == null or not is_instance_valid(n):
		return
	var logical_vis := bool(rec.get("is_visible", true))
	var wmi: MeshInstance3D = rec.get("water_mi", null)
	var smi: MeshInstance3D = rec.get("solid_mi", null) as MeshInstance3D
	if not _underground_occluded:
		n.visible = logical_vis
		if wmi != null and is_instance_valid(wmi):
			wmi.visible = true
		if smi != null and is_instance_valid(smi):
			var want_ts := _coord_in_range(coord, _last_player_chunk, SHADOW_CAST_TERRAIN_RADIUS)
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want_ts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for grp_k in ["tree_mmis", "ground_mmis", "rock_mmis"]:
			var g_dict: Dictionary = rec.get(grp_k, {})
			for m_v in g_dict.values():
				var mmi := m_v as MultiMeshInstance3D
				if mmi != null and is_instance_valid(mmi):
					mmi.visible = true
		return
	# Tiefer Untergrund aktiv: Nur nahe Chunks mit Hoehlen rendern, Oberflaechen-Wasser/Props & Terrain-Schatten aus!
	var keep_ug := logical_vis and bool(rec.get("has_underground", false)) and _coord_in_range(coord, _last_player_chunk, UNDERGROUND_CAVE_RADIUS + 1)
	n.visible = keep_ug
	if wmi != null and is_instance_valid(wmi):
		wmi.visible = false
	if smi != null and is_instance_valid(smi):
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for grp_k in ["tree_mmis", "ground_mmis", "rock_mmis"]:
		var g_dict: Dictionary = rec.get(grp_k, {})
		for m_v in g_dict.values():
			var mmi := m_v as MultiMeshInstance3D
			if mmi != null and is_instance_valid(mmi):
				mmi.visible = false


func _ready() -> void:
	_fluid_root = Node3D.new()
	_fluid_root.name = "FluidFlowRoot"
	add_child(_fluid_root)
	_terrain_crack_root = Node3D.new()
	_terrain_crack_root.name = "TerrainCrackRoot"
	add_child(_terrain_crack_root)
	_ensure_region_batch_root()
	var ss := get_node_or_null("/root/SettingsStore")
	if ss != null:
		ss.settings_changed.connect(_on_settings_changed)


func _ensure_region_batch_root() -> void:
	if _region_batch_root == null or not is_instance_valid(_region_batch_root):
		_region_batch_root = Node3D.new()
		_region_batch_root.name = "RegionPropBatches"
		_region_batch_root.visible = not _underground_occluded
		add_child(_region_batch_root)


func _exit_tree() -> void:
	shutdown()


func initialize_world(seed_str: String, p_delta_storage: DeltaStorage, spawn_pos: Vector3, custom_radius: int = -1, interactive_async: bool = false, existing_generator: TerrainGenerator = null, temperature_zone: String = "zufaellig") -> void:
	shutdown()
	_shutting_down = false
	paused = false
	_refresh_needed_on_unpause = false
	_access_tick = 1
	_evicted_count = 0
	HollowMaterials.ensure_initialized()
	HollowFoliage.prewarm_all_meshes()
	HollowRocks.prewarm_all_meshes()
	UndergroundLayerSystem.ensure_loaded()
	HollowMaterials.set_water_level(float(TerrainGenerator.SEA_LEVEL) + water_level_offset)
	generator = existing_generator if existing_generator != null else TerrainGenerator.new(seed_str, temperature_zone)
	delta_storage = p_delta_storage
	override_render_distance = custom_radius
	var ss := get_node_or_null("/root/SettingsStore")
	var default_dist := int(ss.render_distance_chunks) if ss != null else 20
	target_render_distance = custom_radius if custom_radius > 0 else default_dist
	_mask_dirty = true
	_loaded_mask_full_rebuild = true

	var start_chunk := world_to_chunk(spawn_pos)
	_last_player_chunk = start_chunk
	_player_underground = (spawn_pos.y < float(TerrainGenerator.SEA_LEVEL - 4))
	_underground_occluded = false
	if _region_batch_root != null and is_instance_valid(_region_batch_root):
		_region_batch_root.visible = true
	_min_radius_dirty = true
	_look_dir_xz = Vector2(0.0, -1.0)
	_stream_dir_xz = _look_dir_xz
	_last_refresh_dir = _stream_dir_xz
	_last_frame_budget_usec = 0
	_avg_frame_budget_usec = 0.0
	_peak_frame_budget_usec = 0

	var circle_total := _count_circle_chunks(target_render_distance)
	if interactive_async:
		# Interaktiver Start: Nur den Center-Chunk synchron bauen (sofort Boden, kein Freeze bei 5 %).
		# Die restlichen Chunks bis zur 12-Chunk-Regel streamen sofort parallel ueber WorkerThreadPool mit Live-Balken!
		_load_phase = "Generieren"
		var center_res := _generate_and_mesh_chunk(start_chunk, true, true)
		_load_phase = "Mesh"
		_commit_chunk_result(center_res)
		_preload_target_count = maxi(1, mini(INTERACTIVE_PRELOAD_CHUNKS, circle_total))
		_preload_complete = (_chunks.size() >= _preload_target_count and _is_safety_ring_loaded(start_chunk))
		_load_phase = "Bereit" if _preload_complete else "Generieren"
		_initialized = true
		_refresh_chunk_targets(start_chunk)
		var init_jobs := clampi(OS.get_processor_count(), 4, MAX_CONCURRENT_JOBS)
		while _inflight_tasks.size() < init_jobs and not _pending_queue.is_empty():
			var next_coord: Vector2i = _pending_queue.pop_front()
			_queued_set.erase(next_coord)
			if _chunks.has(next_coord):
				continue
			if not _is_within_streaming_area(next_coord, _last_player_chunk, 2):
				continue
			var need_col := _coord_in_range(next_coord, _last_player_chunk, PRECOMPUTE_COL_RADIUS)
			var want_ug := _wants_underground(next_coord, _last_player_chunk)
			var lod_lv := _desired_lod_level(next_coord, _last_player_chunk)
			var tid := WorkerThreadPool.add_task(_worker_build_chunk.bind(next_coord, need_col, want_ug, lod_lv))
			_inflight_tasks.append(tid)
		return

	# Synchroner 3x3-Sicherheitsring (9 Chunks, -57 % Blockierzeit vs. 21; Messung v0.16.0).
	# Weitere Chunks bis zur 12-Chunk-Regel streamen sofort parallel im Hintergrund.
	_load_phase = "Generieren"
	var initial_coords: Array[Vector2i] = []
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			initial_coords.append(Vector2i(start_chunk.x + dx, start_chunk.y + dz))

	var sync_results: Array[Dictionary] = []
	var sync_mutex := Mutex.new()
	var task_ids: Array[int] = []
	for c in initial_coords:
		var want_ug := _wants_underground(c, start_chunk)
		var tid := WorkerThreadPool.add_task(func() -> void:
			var res := _generate_and_mesh_chunk(c, true, want_ug)
			sync_mutex.lock()
			sync_results.append(res)
			sync_mutex.unlock()
		)
		task_ids.append(tid)
	for tid in task_ids:
		WorkerThreadPool.wait_for_task_completion(tid)
	_load_phase = "Mesh"
	for res in sync_results:
		_commit_chunk_result(res)

	_preload_target_count = maxi(initial_coords.size(), mini(INTERACTIVE_PRELOAD_CHUNKS, circle_total))
	_preload_complete = (_chunks.size() >= _preload_target_count)
	_load_phase = "Bereit" if _preload_complete else "Assets"

	_initialized = true
	_refresh_chunk_targets(start_chunk)


func shutdown() -> void:
	_shutting_down = true
	paused = false
	_refresh_needed_on_unpause = false
	_underground_occluded = false
	if _region_batch_root != null and is_instance_valid(_region_batch_root):
		_region_batch_root.visible = true
	for task_id in _inflight_tasks:
		WorkerThreadPool.wait_for_task_completion(task_id)
	_inflight_tasks.clear()
	HollowMaterials.shutdown_async_biome_maps()
	_results_mutex.lock()
	_completed_results.clear()
	_results_mutex.unlock()
	_pending_queue.clear()
	_pending_collision_queue.clear()
	_upgrade_queue.clear()
	_upgrade_queued_set.clear()
	_queued_set.clear()
	for rec in _chunks.values():
		var root_node: Node3D = rec.get("node", null)
		if root_node != null and is_instance_valid(root_node):
			root_node.queue_free()
	_chunks.clear()
	_visible_chunks.clear()
	_hidden_lru.clear()
	_hidden_lru_head = 0
	for reg_rec in _region_batches.values():
		var rnode: Node3D = reg_rec.get("node", null)
		if rnode != null and is_instance_valid(rnode):
			rnode.queue_free()
	_region_batches.clear()
	_dirty_region_batches.clear()
	if fluid_flow != null:
		fluid_flow.clear(_fluid_root)
	for c_rec in _terrain_crack_nodes.values():
		var c_node: Node3D = c_rec.get("node", null)
		if c_node != null and is_instance_valid(c_node):
			c_node.queue_free()
	_terrain_crack_nodes.clear()
	_evicted_count = 0
	_preload_complete = false
	_far_commit_accum = 0.0
	_min_radius_dirty = true
	_loaded_mask_full_rebuild = true
	_mask_dirty = true
	_visible_circle_loaded = 0
	_visible_circle_total = 1
	_last_frame_budget_usec = 0
	_avg_frame_budget_usec = 0.0
	_peak_frame_budget_usec = 0
	_initialized = false


func get_stream_layer_mode() -> int:
	return _stream_layer_mode


func get_stream_layer_mode_name() -> String:
	match _stream_layer_mode:
		StreamLayerMode.SURFACE_OVERVIEW:
			return "Oberfläche (Draufsicht)"
		StreamLayerMode.UNDERGROUND:
			return "Untergrund"
		_:
			return "Oberfläche"


func _classify_stream_layer_mode(player_pos: Vector3, is_flying: bool) -> int:
	var local_sy := float(TerrainGenerator.SEA_LEVEL)
	if generator != null:
		local_sy = generator.sample_surface_height_fast(player_pos.x, player_pos.z)
	if player_pos.y < float(TerrainGenerator.SEA_LEVEL - 4) and player_pos.y < local_sy - 4.0:
		return StreamLayerMode.UNDERGROUND
	var above_ground := player_pos.y - local_sy
	if (is_flying and above_ground >= SURFACE_OVERVIEW_HEIGHT_ABOVE_GROUND) or above_ground >= 14.0:
		return StreamLayerMode.SURFACE_OVERVIEW
	return StreamLayerMode.SURFACE_GROUND


func update_player_position(player_pos: Vector3, forward_dir: Vector3 = Vector3.ZERO, is_flying: bool = false, current_speed: float = 9.8, move_vel: Vector3 = Vector3.ZERO) -> void:
	if paused or not _initialized or _shutting_down:
		return
	var mode_changed := (is_flying != _player_flying)
	_player_flying = is_flying
	_player_speed = maxf(9.8, current_speed)
	var fwd_2d := Vector2(forward_dir.x, forward_dir.z)
	if fwd_2d.length_squared() > 0.01:
		_look_dir_xz = fwd_2d.normalized()
	var vel_2d := Vector2(move_vel.x, move_vel.z)
	if vel_2d.length_squared() > 36.0:
		var blended := _look_dir_xz.lerp(vel_2d.normalized(), 0.65)
		_stream_dir_xz = blended.normalized() if blended.length_squared() > 0.001 else _look_dir_xz
	else:
		_stream_dir_xz = _look_dir_xz
	var pc := world_to_chunk(player_pos)
	var new_layer_mode := _classify_stream_layer_mode(player_pos, is_flying)
	var layer_changed := (new_layer_mode != _stream_layer_mode)
	var now_ug := (new_layer_mode == StreamLayerMode.UNDERGROUND)
	if pc != _last_player_chunk or mode_changed or layer_changed:
		_last_player_chunk = pc
		_stream_layer_mode = new_layer_mode
		_player_underground = now_ug
		_min_radius_dirty = true
		_refresh_chunk_targets(pc)
		_update_collision_bubble(pc)
	elif _stream_dir_xz.dot(_last_refresh_dir) < ROT_REFRESH_MIN_DOT:
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_rot_refresh_ms >= ROT_REFRESH_COOLDOWN_MS:
			_last_rot_refresh_ms = now_ms
			_refresh_chunk_targets(pc)


func _process(delta: float) -> void:
	if paused or not _initialized or _shutting_down:
		return

	var t_frame_start := Time.get_ticks_usec()
	_far_commit_accum = minf(_far_commit_accum + delta, 1.0)

	var remaining_tasks: Array[int] = []
	for tid in _inflight_tasks:
		if WorkerThreadPool.is_task_completed(tid):
			WorkerThreadPool.wait_for_task_completion(tid)
		else:
			remaining_tasks.append(tid)
	_inflight_tasks = remaining_tasks

	var commit_budget_usec := OVERVIEW_COMMIT_TIME_BUDGET_USEC if _stream_layer_mode == StreamLayerMode.SURFACE_OVERVIEW else COMMIT_TIME_BUDGET_USEC

	# 1) Max 1 verzoegerter Nachbar-Remesh pro Frame nach Graben (im gemeinsamen Main-Thread-Budget!)
	if not _deferred_remesh_queue.is_empty():
		var d_key: Vector2i = _deferred_remesh_queue.pop_front()
		if _chunks.has(d_key):
			_remesh_loaded_chunk(d_key, _coord_in_range(d_key, _last_player_chunk, PRECOMPUTE_COL_RADIUS))

	# 2) Max 1 verzoegerte Kollisions-Form pro Frame bauen (nur wenn noch Budget < 1.2 ms verbraucht!)
	var built_collision_this_frame := false
	if not _pending_collision_queue.is_empty() and (Time.get_ticks_usec() - t_frame_start) < 1200:
		_load_phase = "Kollision"
		var c_coord: Vector2i = _pending_collision_queue.pop_front()
		if _chunks.has(c_coord):
			var c_rec: Dictionary = _chunks[c_coord]
			var c_faces: PackedVector3Array = c_rec.get("col_faces", PackedVector3Array())
			var c_shape_node: CollisionShape3D = c_rec.get("col_shape", null)
			if c_shape_node != null and is_instance_valid(c_shape_node) and (c_shape_node.shape == null or bool(c_rec.get("col_dirty", false))) and not c_faces.is_empty() and _coord_in_range(c_coord, _last_player_chunk, COLLISION_RADIUS):
				var d_shape := ConcavePolygonShape3D.new()
				d_shape.backface_collision = true
				d_shape.set_faces(c_faces)
				c_shape_node.shape = d_shape
				c_rec["has_collision"] = true
				c_rec["col_dirty"] = false
				_attach_tree_colliders_if_missing(c_coord)
				_attach_prop_colliders_if_missing(c_coord)
				built_collision_this_frame = true

	# 3) Fertige Worker-Chunks im strikten <= 2.5-3.0 ms Main-Thread-Budget committen (Flugrichtungs-Kegel zuerst!)
	var visible_commit_r := maxi(NEAR_URGENT_RADIUS, target_render_distance)
	var vis_commit_sq := float(visible_commit_r * visible_commit_r + 2)
	var max_commits := PRELOAD_COMMITS_PER_FRAME if not _preload_complete else (2 if built_collision_this_frame else (OVERVIEW_COMMITS_PER_FRAME if _stream_layer_mode == StreamLayerMode.SURFACE_OVERVIEW else MAX_COMMITS_PER_FRAME))
	var sd := _get_active_stream_dir()
	var s_rx := -sd.y
	var s_rz := sd.x
	var committed := 0
	while committed < max_commits:
		var elapsed_now := Time.get_ticks_usec() - t_frame_start
		if _preload_complete and committed >= 1 and elapsed_now >= commit_budget_usec:
			break
		if _preload_complete and committed == 0 and built_collision_this_frame and elapsed_now >= commit_budget_usec:
			break
		var item: Dictionary = {}
		_results_mutex.lock()
		if not _completed_results.is_empty():
			var best_idx := 0
			var best_score := 999999999.0
			for ci in _completed_results.size():
				var cc: Vector2i = _completed_results[ci]["coord"]
				var ddx := float(cc.x - _last_player_chunk.x)
				var ddz := float(cc.y - _last_player_chunk.y)
				var d2 := ddx * ddx + ddz * ddz
				var sc_c: float
				if d2 <= 9.0:
					sc_c = d2
				elif d2 <= vis_commit_sq:
					var ahead := ddx * sd.x + ddz * sd.y
					var lat := absf(ddx * s_rx + ddz * s_rz)
					if ahead >= -1.0 and lat <= maxf(5.0, ahead * 1.15):
						sc_c = 10.0 + d2 * 0.42
					elif ahead >= -2.0:
						sc_c = 10.0 + d2 * 1.10
					else:
						sc_c = 10.0 + d2 * 2.20
				else:
					sc_c = 100000.0 + d2
				if _player_underground and bool(_completed_results[ci].get("has_underground", false)) and d2 <= float(UNDERGROUND_CAVE_RADIUS * UNDERGROUND_CAVE_RADIUS + 4):
					sc_c *= 0.25
				if sc_c < best_score:
					best_score = sc_c
					best_idx = ci
			var best_coord: Vector2i = _completed_results[best_idx]["coord"]
			var bdx := float(best_coord.x - _last_player_chunk.x)
			var bdz := float(best_coord.y - _last_player_chunk.y)
			var is_visible_urgent := (bdx * bdx + bdz * bdz) <= vis_commit_sq
			if _preload_complete and not is_visible_urgent:
				if committed >= 1 or _far_commit_accum < FAR_CHUNK_COMMIT_INTERVAL:
					_results_mutex.unlock()
					break
				item = _completed_results[best_idx]
				_completed_results.remove_at(best_idx)
				_far_commit_accum = 0.0
			else:
				item = _completed_results[best_idx]
				_completed_results.remove_at(best_idx)
		_results_mutex.unlock()
		if item.is_empty():
			break
		_load_phase = "Assets"
		# Non-Deleting Cache: fertige Chunks werden NIE verworfen, ggf. warm unsichtbar gecacht!
		_commit_chunk_result(item)
		committed += 1

	# 4) Dirty Regional-MultiMesh-Batches (LOD 1 = 4x4, LOD 2 = 6x6) im selben Frame-Budget aktualisieren
	if not _dirty_region_batches.is_empty():
		var max_reg_flushes := 12 if not _preload_complete else 2
		_flush_dirty_region_batches(t_frame_start, commit_budget_usec, max_reg_flushes)

	var vis_urgent := (not _preload_complete) or _player_underground or (_stream_layer_mode == StreamLayerMode.SURFACE_OVERVIEW)
	if not vis_urgent and not _pending_queue.is_empty():
		var f_c := _pending_queue[0]
		var fdx := float(f_c.x - _last_player_chunk.x)
		var fdz := float(f_c.y - _last_player_chunk.y)
		vis_urgent = (fdx * fdx + fdz * fdz) <= vis_commit_sq
	var cpu_threads := OS.get_processor_count()
	var max_jobs := clampi(cpu_threads, 4, MAX_CONCURRENT_JOBS if vis_urgent else 8)

	# Im Untergrund-Flug haben Hoehlen-Upgrades oberste Prioritaet (keine schwebenden Kristalle im schwarzen Nichts!)
	if _player_underground and not _upgrade_queue.is_empty():
		while _inflight_tasks.size() < max_jobs and not _upgrade_queue.is_empty():
			var up_ug: Vector2i = _upgrade_queue.pop_front()
			_upgrade_queued_set.erase(up_ug)
			if _chunks.has(up_ug):
				var need_col_ug := _coord_in_range(up_ug, _last_player_chunk, PRECOMPUTE_COL_RADIUS)
				var want_ug_ug := _wants_underground(up_ug, _last_player_chunk)
				var lod_ug := _desired_lod_level(up_ug, _last_player_chunk)
				var tid_ug := WorkerThreadPool.add_task(_worker_build_chunk.bind(up_ug, need_col_ug, want_ug_ug, lod_ug))
				_inflight_tasks.append(tid_ug)

	# Neue Oberwelt-Chunks in Flugrichtung ZUERST (verhindert Aushungern des Horizonts durch _upgrade_queue!)
	var is_overview_now := (_stream_layer_mode == StreamLayerMode.SURFACE_OVERVIEW)
	while _inflight_tasks.size() < max_jobs and not _pending_queue.is_empty():
		var next_coord: Vector2i = _pending_queue.pop_front()
		_queued_set.erase(next_coord)
		if _chunks.has(next_coord):
			continue
		if not _is_within_streaming_area(next_coord, _last_player_chunk, 2):
			continue
		_load_phase = "Generieren"
		var need_col := false if is_overview_now else _coord_in_range(next_coord, _last_player_chunk, PRECOMPUTE_COL_RADIUS)
		var want_ug := _wants_underground(next_coord, _last_player_chunk)
		var lod_lv := _desired_lod_level(next_coord, _last_player_chunk)
		var tid := WorkerThreadPool.add_task(_worker_build_chunk.bind(next_coord, need_col, want_ug, lod_lv))
		_inflight_tasks.append(tid)

	# LOD-/Untergrund-/Kollisions-Upgrades mit bis zu 2 freien Workern nachziehen, wenn der Horizont frei ist
	var up_launched := 0
	while _inflight_tasks.size() < max_jobs and not _upgrade_queue.is_empty() and up_launched < 2:
		var up_coord: Vector2i = _upgrade_queue.pop_front()
		_upgrade_queued_set.erase(up_coord)
		if _chunks.has(up_coord):
			var need_col_u := false if is_overview_now else _coord_in_range(up_coord, _last_player_chunk, PRECOMPUTE_COL_RADIUS)
			var want_ug_u := _wants_underground(up_coord, _last_player_chunk)
			var lod_u := _desired_lod_level(up_coord, _last_player_chunk)
			var tid_u := WorkerThreadPool.add_task(_worker_build_chunk.bind(up_coord, need_col_u, want_ug_u, lod_u))
			_inflight_tasks.append(tid_u)
			up_launched += 1

	if not _preload_complete and ((_chunks.size() >= _preload_target_count and _is_safety_ring_loaded(_last_player_chunk)) or get_pending_count() == 0):
		_preload_complete = true
		_load_phase = "Bereit"
	elif _preload_complete and _inflight_tasks.is_empty() and _pending_collision_queue.is_empty():
		_load_phase = "Bereit"

	_last_frame_budget_usec = Time.get_ticks_usec() - t_frame_start
	if _avg_frame_budget_usec <= 0.0:
		_avg_frame_budget_usec = float(_last_frame_budget_usec)
	else:
		_avg_frame_budget_usec = lerpf(_avg_frame_budget_usec, float(_last_frame_budget_usec), 0.12)
	if _last_frame_budget_usec > _peak_frame_budget_usec:
		_peak_frame_budget_usec = _last_frame_budget_usec


func _worker_build_chunk(coord: Vector2i, need_col: bool, include_ug: bool = true, lod_level: int = 0) -> void:
	if _shutting_down:
		return
	var res := _generate_and_mesh_chunk(coord, need_col, include_ug, lod_level)
	_results_mutex.lock()
	if not _shutting_down:
		_completed_results.append(res)
	_results_mutex.unlock()


func _generate_and_mesh_chunk(coord: Vector2i, need_col: bool, include_ug: bool = true, lod_level: int = 0) -> Dictionary:
	var sf_cols: Dictionary = fluid_flow.get_surface_water_columns_copy(coord) if fluid_flow != null else {}
	var mesh_data := SmoothChunkMesher.build_smooth_chunk(
		coord.x, coord.y, generator, delta_storage, need_col, include_ug, sf_cols, lod_level
	)
	return {
		"coord": coord,
		"mesh_data": mesh_data,
		"has_col_data": need_col,
		"has_underground": bool(mesh_data.get("has_underground", include_ug)),
		"lod_level": int(mesh_data.get("lod_level", lod_level))
	}


func _commit_chunk_result(res: Dictionary) -> void:
	HollowMaterials.ensure_initialized()
	var coord: Vector2i = res["coord"]
	var mesh_data: Dictionary = res["mesh_data"]

	var node: Node3D
	var solid_mi: MeshInstance3D
	var water_mi: MeshInstance3D
	var cave_water_mi: MeshInstance3D
	var col_body: StaticBody3D
	var col_shape: CollisionShape3D
	var props_root: Node3D

	if _chunks.has(coord):
		var old_rec: Dictionary = _chunks[coord]
		node = old_rec["node"]
		solid_mi = old_rec["solid_mi"]
		water_mi = old_rec["water_mi"]
		cave_water_mi = old_rec.get("cave_water_mi", null)
		if cave_water_mi == null or not is_instance_valid(cave_water_mi):
			cave_water_mi = MeshInstance3D.new()
			cave_water_mi.name = "CaveWater"
			cave_water_mi.material_override = HollowMaterials.get_cave_water_material()
			cave_water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(cave_water_mi)
		col_body = old_rec["col_body"]
		col_shape = old_rec["col_shape"]
		props_root = old_rec["props_root"]
		for ch in props_root.get_children():
			ch.queue_free()
	else:
		var chunk_node_name := "Chunk_%d_%d" % [coord.x, coord.y]
		var stale_node := get_node_or_null(chunk_node_name)
		if stale_node != null:
			stale_node.queue_free()
		node = Node3D.new()
		node.name = chunk_node_name
		node.position = Vector3(float(coord.x * CHUNK_SIZE), 0.0, float(coord.y * CHUNK_SIZE))
		add_child(node)

		solid_mi = MeshInstance3D.new()
		solid_mi.material_override = HollowMaterials.get_terrain_material()
		node.add_child(solid_mi)

		water_mi = MeshInstance3D.new()
		water_mi.material_override = HollowMaterials.get_water_material()
		water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(water_mi)

		cave_water_mi = MeshInstance3D.new()
		cave_water_mi.name = "CaveWater"
		cave_water_mi.material_override = HollowMaterials.get_cave_water_material()
		cave_water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(cave_water_mi)

		col_body = StaticBody3D.new()
		col_shape = CollisionShape3D.new()
		col_body.add_child(col_shape)
		node.add_child(col_body)

		props_root = Node3D.new()
		props_root.name = "Props"
		node.add_child(props_root)

	var solid_arrays: Array = mesh_data["solid_arrays"]
	var water_arrays: Array = mesh_data["water_arrays"]
	var chunk_lod := int(res.get("lod_level", mesh_data.get("lod_level", 0)))
	var has_ug_flag := bool(res.get("has_underground", true))
	var use_region_batch := (chunk_lod >= 1)

	if use_region_batch:
		solid_mi.mesh = null
		water_mi.mesh = null
	else:
		if not solid_arrays.is_empty():
			var s_mesh := ArrayMesh.new()
			s_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, solid_arrays)
			solid_mi.mesh = s_mesh
		else:
			solid_mi.mesh = null

		if not water_arrays.is_empty():
			var w_mesh := ArrayMesh.new()
			w_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, water_arrays)
			water_mi.mesh = w_mesh
		else:
			water_mi.mesh = null
		water_mi.position.y = water_level_offset

	var cave_water_arrays: Array = mesh_data.get("cave_water_arrays", [])
	if not cave_water_arrays.is_empty():
		var cw_mesh := ArrayMesh.new()
		cw_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cave_water_arrays)
		cave_water_mi.mesh = cw_mesh
	else:
		cave_water_mi.mesh = null
	cave_water_mi.position.y = 0.0

	var col_faces: PackedVector3Array = mesh_data["collision_faces"]
	var want_col := (_stream_layer_mode != StreamLayerMode.SURFACE_OVERVIEW) and _coord_in_range(coord, _last_player_chunk, COLLISION_RADIUS)
	var has_col_now := false
	var col_dirty := false
	if want_col and not col_faces.is_empty():
		if not _initialized or _coord_in_range(coord, _last_player_chunk, 1):
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(col_faces)
			col_shape.shape = shape
			has_col_now = true
		else:
			# Bestehende Kollision bei Upgrade behalten, bis _pending_collision_queue aktualisiert (kein 1-Frame-Loch!)
			has_col_now = (col_shape.shape != null)
			col_dirty = true
			if not (coord in _pending_collision_queue):
				_pending_collision_queue.append(coord)
	else:
		col_shape.shape = null

	solid_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _coord_in_range(coord, _last_player_chunk, SHADOW_CAST_TERRAIN_RADIUS) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if _chunks.has(coord):
		var prev_rec: Dictionary = _chunks[coord]
		if prev_rec.has("region_batch_key"):
			_remove_chunk_from_region_batch(coord, prev_rec["region_batch_key"])

	# MultiMesh GPU-Instancing: Ring 0 (LOD 0) pro Chunk fuer volle Interaktion (Faellen/Abbau/Pfluecken);
	# Ring 1 (LOD 1 -> 2x2-Region) & Ring 2 (LOD 2 -> 6x6-Region) gebuendelt inkl. Terrain & Wasser -> bis zu -90 % Draw-Calls!
	var vr := get_prop_visibility_ranges()
	var cast_tree_shadow := _coord_in_range(coord, _last_player_chunk, SHADOW_CAST_TREE_RADIUS)
	var tree_mmis: Dictionary = {}
	var ground_mmis: Dictionary = {}
	var rock_mmis: Dictionary = {}
	var trees_dict: Dictionary = mesh_data.get("trees_by_species", {})
	var g_dict: Dictionary = mesh_data.get("ground_by_type", {})
	var ri_dict: Dictionary = mesh_data.get("rocks_instanced", {})
	# Auch fuer LOD-0-Chunks Rohdaten behalten, damit spaetere LOD-0->Region-Demotion ohne Worker-Rebuild klappt!
	var raw_trees: Dictionary = trees_dict
	var raw_ground: Dictionary = g_dict if chunk_lod <= 1 else {}
	var raw_rocks: Dictionary = ri_dict if (chunk_lod <= 1 or _coord_in_range(coord, _last_player_chunk, REGION_TIER2_ROCK_MAX_CHUNKS)) else {}
	var solid_vc := (solid_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if (solid_arrays.size() > Mesh.ARRAY_VERTEX and solid_arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array) else 0
	var raw_solid_arrays: Array = solid_arrays if (use_region_batch or solid_vc <= 16000) else []
	var raw_water_arrays: Array = water_arrays if (use_region_batch or solid_vc <= 16000) else []

	var use_prop_region_batch := use_region_batch or (_stream_layer_mode == StreamLayerMode.SURFACE_OVERVIEW) or (not _coord_in_range(coord, _last_player_chunk, LOD0_RADIUS))
	if not use_prop_region_batch:
		for sp in trees_dict.keys():
			var tr_list: Array = trees_dict[sp]
			if tr_list.is_empty():
				continue
			var tmmi := _spawn_multimesh(props_root, HollowFoliage.get_tree_mesh(sp), tr_list, cast_tree_shadow, float(vr["tree_end"]), float(vr["tree_margin"]))
			tmmi.set_meta("prop_group", "tree")
			tree_mmis[sp] = tmmi

		for kind in g_dict.keys():
			var g_list: Array = g_dict[kind]
			if g_list.is_empty():
				continue
			var gmmi := _spawn_multimesh(props_root, HollowFoliage.get_ground_mesh(kind), g_list, false, float(vr["ground_end"]), float(vr["ground_margin"]))
			gmmi.set_meta("prop_group", "ground")
			ground_mmis[kind] = gmmi

		for shape_key in ri_dict.keys():
			var entries: Array = ri_dict[shape_key]
			if entries.is_empty():
				continue
			var rmmi := _spawn_rock_multimesh(props_root, HollowRocks.get_archetype_mesh(shape_key), entries, false, float(vr["rock_end"]), float(vr["rock_margin"]))
			rmmi.set_meta("prop_group", "rock")
			rock_mmis[shape_key] = rmmi

	# Legacy Hollow-Hoehlensteine (Nachtglanz / Glutader)
	var legacy_rock_mmis: Dictionary = {}
	var r_dict: Dictionary = mesh_data.get("rocks_by_type", {})
	for rt in r_dict.keys():
		var r_list: Array = r_dict[rt]
		if r_list.is_empty():
			continue
		var lrmmi := _spawn_multimesh(props_root, HollowRocks.get_rock_mesh(rt), r_list, false, float(vr["rock_end"]), float(vr["rock_margin"]))
		lrmmi.set_meta("prop_group", "rock")
		legacy_rock_mmis[rt] = lrmmi

	# Leichte Baumstamm-Kollisionen im nahen Spielerradius (in eigenem StaticBody3D!)
	var tree_collider_shapes: Array[CollisionShape3D] = []
	var t_cols: Array = mesh_data.get("tree_colliders", [])
	if want_col and not t_cols.is_empty():
		var tree_body := StaticBody3D.new()
		tree_body.name = "TreeColliders"
		tree_body.set_meta("tree_colliders", true)
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.28
		cyl.height = 4.2
		for tc_pos in t_cols:
			var cs := CollisionShape3D.new()
			cs.shape = cyl
			cs.position = tc_pos
			tree_body.add_child(cs)
			tree_collider_shapes.append(cs)
		props_root.add_child(tree_body)

	# Leuchtende blaue Hollow-Kristalle in Hoehlen (max. 1 OmniLight pro 2x2-Chunk-Cluster -> stabiles Lichtbudget!)
	var crystal_mmi: MultiMeshInstance3D = null
	var crystals: Array = mesh_data.get("crystals", [])
	if not crystals.is_empty():
		var c_trs: Array = []
		var allow_crystal_light := ((coord.x & 1) == 0 and (coord.y & 1) == 0)
		for i in crystals.size():
			var p: Vector3 = crystals[i]
			var yaw := fposmod(p.x * 3.1 + p.z * 7.3, TAU)
			c_trs.append(Transform3D(Basis(Vector3.UP, yaw), p))
			if i == 0 and allow_crystal_light:
				var light := OmniLight3D.new()
				light.position = p + Vector3(0.0, 1.1, 0.0)
				light.light_color = Color("#46BFFF")
				light.light_energy = 2.6
				light.omni_range = 15.0
				light.shadow_enabled = false
				light.distance_fade_enabled = true
				light.distance_fade_begin = 38.0
				light.distance_fade_length = 10.0
				props_root.add_child(light)
		var cmmi := _spawn_multimesh(props_root, HollowProps.get_crystal_mesh(), c_trs, false, float(vr["crystal_end"]), float(vr["crystal_margin"]))
		cmmi.set_meta("prop_group", "crystal")
		crystal_mmi = cmmi

	# Warme Lava-/Glut-Lichter in der Feuerhoehle (Y=8..25, max. 1 pro Schachbrett-Chunk gegen Omni-Stau!)
	var fc_lights: Array = mesh_data.get("fire_cave_lights", [])
	if not fc_lights.is_empty() and ((coord.x + coord.y) & 1) == 0:
		var lp: Vector3 = fc_lights[0]
		var fl := OmniLight3D.new()
		fl.position = lp
		fl.light_color = Color(1.0, 0.42, 0.14)
		fl.light_energy = 2.6
		fl.omni_range = 22.0
		fl.shadow_enabled = false
		fl.distance_fade_enabled = true
		fl.distance_fade_begin = 42.0
		fl.distance_fade_length = 12.0
		props_root.add_child(fl)

	# Erzadern (7 Erze) & Hoehlenschaetze (6 Welt-Assets) in Faust / Orvex (ohne Sonnen-Schattenwurf!)
	var ore_records: Array[Dictionary] = []
	var ore_nodes: Array = mesh_data.get("ore_nodes", [])
	for o_rec in ore_nodes:
		var omi := MeshInstance3D.new()
		var oid := str(o_rec["ore_id"])
		omi.mesh = OreCatalogRef.build_ore_vein_mesh(oid)
		omi.position = o_rec["pos"]
		omi.rotation.y = float(o_rec["yaw"])
		omi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		omi.visibility_range_end = 56.0
		props_root.add_child(omi)
		ore_records.append({
			"obj_key": str(o_rec.get("obj_key", DeltaStorage.object_key(o_rec.get("world_pos", o_rec["pos"])))),
			"ore_id": oid,
			"label": str(OreCatalogRef.get_ore_info(oid).get("name", oid)) + "-Erz",
			"world_pos": o_rec.get("world_pos", node.position + (o_rec["pos"] as Vector3)),
			"col_radius": float(o_rec.get("col_radius", 0.52)),
			"col_height": float(o_rec.get("col_height", 1.10)),
			"col_center": o_rec.get("col_center", o_rec["pos"]),
			"mesh_node": omi,
			"broken": false
		})

	var treasure_records: Array[Dictionary] = []
	var treasure_nodes: Array = mesh_data.get("treasure_nodes", [])
	for t_rec in treasure_nodes:
		var tmi := MeshInstance3D.new()
		var tid := str(t_rec["treasure_id"])
		tmi.mesh = CaveTreasureCatalogRef.build_treasure_mesh(tid)
		tmi.position = t_rec["pos"]
		tmi.rotation.y = float(t_rec["yaw"])
		tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tmi.visibility_range_end = 56.0
		props_root.add_child(tmi)
		treasure_records.append({
			"obj_key": str(t_rec.get("obj_key", DeltaStorage.object_key(t_rec.get("world_pos", t_rec["pos"])))),
			"treasure_id": tid,
			"label": str(CaveTreasureCatalogRef.get_treasure_info(tid).get("name", tid)),
			"world_pos": t_rec.get("world_pos", node.position + (t_rec["pos"] as Vector3)),
			"mesh_node": tmi,
			"picked": false
		})

	# Unzerstoerbare Bloecke (Phase 4 / Vorgrath-Vorbereitung: gemeisselter Obsidian-Runen-Monolith)
	var unbreakable_positions: Array[Vector3] = []
	var ub_nodes: Array = mesh_data.get("unbreakable_nodes", [])
	if not ub_nodes.is_empty():
		var ub_col_shape := BoxShape3D.new()
		ub_col_shape.size = Vector3(2.2, 3.2, 2.2)
		for ub in ub_nodes:
			var lp: Vector3 = ub["local_pos"]
			var wp: Vector3 = ub["world_pos"]
			unbreakable_positions.append(wp)
			var monolith := build_vorgrath_monolith_node()
			monolith.position = lp
			props_root.add_child(monolith)
			var ub_body := StaticBody3D.new()
			ub_body.position = lp + Vector3(0.0, 1.25, 0.0)
			ub_body.collision_layer = 1
			ub_body.set_meta("unbreakable_block", true)
			ub_body.set_meta("vorgrath_monolith", true)
			ub_body.set_meta("reward_ore", str(ub.get("reward_ore", "umbrakit")))
			var ucs := CollisionShape3D.new()
			ucs.shape = ub_col_shape
			ub_body.add_child(ucs)
			props_root.add_child(ub_body)

	# 3D-POIs fuer alle 6 Unterwelt-Ebenen (Schaechte, Hoehlenteich-Akzente, Kristallregen, Hollow-Orte)
	var poi_records: Array[Dictionary] = []
	var ug_regs: Array = mesh_data.get("underground_regions", [])
	if not ug_regs.is_empty():
		var typed_regs: Array[Dictionary] = []
		for r in ug_regs:
			typed_regs.append(r as Dictionary)
		poi_records = UndergroundPoiBuilderRef.populate_chunk_underground_pois(props_root, coord.x, coord.y, typed_regs, delta_storage)
	# Hohlstein-/Unterwelt-Grenzschicht: identische Magmaschicht-Geometrie/-Material wie untere Magma-Ebene (ab 64 m gecullt -> 0 Draw-Calls an der Oberflaeche!)
	if generator != null:
		UndergroundPoiBuilderRef.build_hohlstein_magma_boundary_layer(props_root, coord.x, coord.y, generator)

	var is_vis := _is_within_streaming_area(coord, _last_player_chunk, KEEP_VISIBLE_MARGIN)
	node.visible = is_vis
	if not is_vis:
		col_shape.shape = null

	var t_recs: Array = mesh_data.get("tree_records", [])
	var new_rec := {
		"node": node,
		"solid_mi": solid_mi,
		"water_mi": water_mi,
		"cave_water_mi": cave_water_mi,
		"col_body": col_body,
		"col_shape": col_shape,
		"props_root": props_root,
		"col_faces": col_faces,
		"heights": mesh_data.get("heights", PackedFloat32Array()),
		"has_collision": is_vis and has_col_now,
		"col_dirty": is_vis and col_dirty,
		"has_underground": has_ug_flag,
		"is_visible": is_vis,
		"last_used_tick": _access_tick,
		"tree_mmis": tree_mmis,
		"ground_mmis": ground_mmis,
		"rock_mmis": rock_mmis,
		"legacy_rock_mmis": legacy_rock_mmis,
		"crystal_mmi": crystal_mmi,
		"raw_trees": raw_trees,
		"raw_ground": raw_ground,
		"raw_rocks": raw_rocks,
		"raw_solid_arrays": raw_solid_arrays,
		"raw_water_arrays": raw_water_arrays,
		"region_mesh_ready": not use_region_batch,
		"tree_collider_positions": t_cols,
		"tree_collider_shapes": tree_collider_shapes,
		"prop_collider_by_key": {},
		"tree_records": t_recs,
		"bush_records": mesh_data.get("bush_records", []),
		"rock_records": mesh_data.get("rock_records", []),
		"ground_records": mesh_data.get("ground_records", []),
		"crystal_records": mesh_data.get("crystal_records", []),
		"ore_records": ore_records,
		"treasure_records": treasure_records,
		"poi_records": poi_records,
		"unbreakable_positions": unbreakable_positions,
		"lod_level": chunk_lod
	}
	_chunks[coord] = new_rec
	if is_vis:
		_visible_chunks[coord] = true
	else:
		_visible_chunks.erase(coord)
		_hidden_lru.append(coord)
	if use_prop_region_batch:
		var rkey := _region_key_for_chunk(coord, maxi(1, chunk_lod))
		new_rec["region_batch_key"] = rkey
		_register_chunk_in_region_batch(coord, rkey)
	if not use_region_batch:
		_mark_chunk_in_mask(coord, is_vis)
	if _underground_occluded:
		_apply_underground_occlusion_to_chunk(coord, new_rec)
	if want_col and is_vis:
		_attach_prop_colliders_if_missing(coord)
	_upgrade_queued_set.erase(coord)
	_min_radius_dirty = true
	chunk_loaded.emit(coord)


static func _region_key_for_chunk(coord: Vector2i, lod_level: int) -> Vector3i:
	var tier := 1 if lod_level <= 1 else 2
	var cell := REGION_TIER1_CHUNKS if tier == 1 else REGION_TIER2_CHUNKS
	return Vector3i(tier, int(floor(float(coord.x) / float(cell))), int(floor(float(coord.y) / float(cell))))


func _mark_region_dirty(rkey: Vector3i, immediate: bool = false) -> void:
	if immediate:
		_dirty_region_batches[rkey] = 0
	elif not _dirty_region_batches.has(rkey):
		_dirty_region_batches[rkey] = Time.get_ticks_msec()


func _register_chunk_in_region_batch(coord: Vector2i, rkey: Vector3i) -> void:
	if not _region_batches.has(rkey):
		_ensure_region_batch_root()
		var rnode := Node3D.new()
		rnode.name = "RegT%d_%d_%d" % [rkey.x, rkey.y, rkey.z]
		_region_batch_root.add_child(rnode)
		var r_solid := MeshInstance3D.new()
		r_solid.name = "RegionTerrain"
		r_solid.material_override = HollowMaterials.get_terrain_material()
		r_solid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _region_casts_terrain_shadow(rkey) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rnode.add_child(r_solid)
		var r_water := MeshInstance3D.new()
		r_water.name = "RegionWater"
		r_water.material_override = HollowMaterials.get_region_water_material()
		r_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r_water.position.y = water_level_offset
		rnode.add_child(r_water)
		_region_batches[rkey] = {
			"node": rnode,
			"solid_mi": r_solid,
			"water_mi": r_water,
			"chunks": {},
			"tree_mmis": {},
			"ground_mmis": {},
			"rock_mmis": {},
		}
	var reg: Dictionary = _region_batches[rkey]
	var cset: Dictionary = reg["chunks"]
	cset[coord] = true
	var cell := REGION_TIER1_CHUNKS if rkey.x == 1 else REGION_TIER2_CHUNKS
	var is_full := cset.size() >= cell * cell
	_mark_region_dirty(rkey, is_full or not _preload_complete)


func _remove_chunk_from_region_batch(coord: Vector2i, rkey: Vector3i) -> void:
	if not _region_batches.has(rkey):
		return
	var reg: Dictionary = _region_batches[rkey]
	var cset: Dictionary = reg["chunks"]
	if cset.has(coord):
		cset.erase(coord)
		_mark_region_dirty(rkey, true)


func _demote_chunk_to_region_batch(coord: Vector2i, rec: Dictionary, target_lod: int, demote_terrain: bool = true) -> void:
	var cur_lod := int(rec.get("lod_level", 0))
	if demote_terrain and cur_lod >= target_lod:
		return
	if not demote_terrain and rec.has("region_batch_key"):
		return
	if cur_lod == 0:
		var props_root: Node3D = rec.get("props_root", null)
		if props_root != null and is_instance_valid(props_root):
			for grp_k in ["tree_mmis", "ground_mmis", "rock_mmis"]:
				var g_dict: Dictionary = rec.get(grp_k, {})
				for m_v in g_dict.values():
					if m_v is Node and is_instance_valid(m_v):
						(m_v as Node).queue_free()
				g_dict.clear()
		if demote_terrain:
			var has_raw_terrain := not (rec.get("raw_solid_arrays", []) as Array).is_empty()
			if has_raw_terrain:
				var s_mi: MeshInstance3D = rec.get("solid_mi", null) as MeshInstance3D
				if s_mi != null and is_instance_valid(s_mi):
					s_mi.mesh = null
				var w_mi: MeshInstance3D = rec.get("water_mi", null) as MeshInstance3D
				if w_mi != null and is_instance_valid(w_mi):
					w_mi.mesh = null
				rec["region_mesh_ready"] = false
	elif rec.has("region_batch_key"):
		_remove_chunk_from_region_batch(coord, rec["region_batch_key"])
	if demote_terrain:
		rec["lod_level"] = target_lod
	var rkey := _region_key_for_chunk(coord, maxi(1, target_lod))
	rec["region_batch_key"] = rkey
	_register_chunk_in_region_batch(coord, rkey)
	_mark_region_dirty(rkey, false)


func _region_casts_tree_shadow(rkey: Vector3i) -> bool:
	if rkey.x != 1:
		return false
	var half_r := REGION_TIER1_CHUNKS / 2
	var center_cx := rkey.y * REGION_TIER1_CHUNKS + half_r
	var center_cz := rkey.z * REGION_TIER1_CHUNKS + half_r
	return absi(center_cx - _last_player_chunk.x) <= SHADOW_CAST_TREE_RADIUS + half_r and absi(center_cz - _last_player_chunk.y) <= SHADOW_CAST_TREE_RADIUS + half_r


func _region_casts_terrain_shadow(rkey: Vector3i) -> bool:
	if rkey.x != 1:
		return false
	var half_r := REGION_TIER1_CHUNKS / 2
	var center_cx := rkey.y * REGION_TIER1_CHUNKS + half_r
	var center_cz := rkey.z * REGION_TIER1_CHUNKS + half_r
	return absi(center_cx - _last_player_chunk.x) <= SHADOW_CAST_TERRAIN_RADIUS + half_r and absi(center_cz - _last_player_chunk.y) <= SHADOW_CAST_TERRAIN_RADIUS + half_r


func _flush_dirty_region_batches(t_frame_start: int, budget_usec: int, max_flushes: int = 3) -> void:
	var flushed := 0
	var now_ms := Time.get_ticks_msec()
	var queue_idle := _pending_queue.is_empty() and _inflight_tasks.is_empty()
	var keys := _dirty_region_batches.keys()
	for rk_v in keys:
		if flushed >= max_flushes:
			break
		if _preload_complete and flushed >= 1 and (Time.get_ticks_usec() - t_frame_start) >= budget_usec:
			break
		var rkey: Vector3i = rk_v
		var dirty_ts := int(_dirty_region_batches.get(rkey, 0))
		if _preload_complete and not queue_idle and dirty_ts > 0:
			var debounce_ms := 60 if rkey.x == 1 else REGION_REBUILD_DEBOUNCE_MS
			if (now_ms - dirty_ts) < debounce_ms:
				continue
		_dirty_region_batches.erase(rkey)
		_rebuild_region_batch(rkey)
		flushed += 1


static func _merge_region_terrain_arrays(pairs: Array) -> ArrayMesh:
	var total_v := 0
	var total_i := 0
	for p in pairs:
		var arrs: Array = p[0]
		if arrs.size() <= Mesh.ARRAY_INDEX:
			continue
		var v_a: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var i_a: PackedInt32Array = arrs[Mesh.ARRAY_INDEX]
		if v_a.is_empty() or i_a.is_empty():
			continue
		total_v += v_a.size()
		total_i += i_a.size()
	if total_v == 0 or total_i == 0:
		return null

	var out_v := PackedVector3Array(); out_v.resize(total_v)
	var out_n := PackedVector3Array(); out_n.resize(total_v)
	var out_uv := PackedVector2Array(); out_uv.resize(total_v)
	var out_uv2 := PackedVector2Array(); out_uv2.resize(total_v)
	var out_c := PackedColorArray(); out_c.resize(total_v)
	var out_idx := PackedInt32Array(); out_idx.resize(total_i)

	var v_off := 0
	var i_off := 0
	for p in pairs:
		var arrs: Array = p[0]
		if arrs.size() <= Mesh.ARRAY_INDEX:
			continue
		var v_a: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var i_a: PackedInt32Array = arrs[Mesh.ARRAY_INDEX]
		var vc := v_a.size()
		var ic := i_a.size()
		if vc == 0 or ic == 0:
			continue
		var woff: Vector3 = p[1]
		var n_a: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
		var uv_a: PackedVector2Array = arrs[Mesh.ARRAY_TEX_UV]
		var uv2_a: PackedVector2Array = arrs[Mesh.ARRAY_TEX_UV2]
		var c_a: PackedColorArray = arrs[Mesh.ARRAY_COLOR]
		for vi in vc:
			var d := v_off + vi
			out_v[d] = v_a[vi] + woff
			out_n[d] = n_a[vi]
			out_uv[d] = uv_a[vi]
			out_uv2[d] = uv2_a[vi]
			out_c[d] = c_a[vi]
		for ki in ic:
			out_idx[i_off + ki] = v_off + i_a[ki]
		v_off += vc
		i_off += ic

	var out_arrs := []
	out_arrs.resize(Mesh.ARRAY_MAX)
	out_arrs[Mesh.ARRAY_VERTEX] = out_v
	out_arrs[Mesh.ARRAY_NORMAL] = out_n
	out_arrs[Mesh.ARRAY_TEX_UV] = out_uv
	out_arrs[Mesh.ARRAY_TEX_UV2] = out_uv2
	out_arrs[Mesh.ARRAY_COLOR] = out_c
	out_arrs[Mesh.ARRAY_INDEX] = out_idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out_arrs)
	return am


static func _merge_region_water_arrays(pairs: Array) -> ArrayMesh:
	var total_v := 0
	var total_i := 0
	for p in pairs:
		var arrs: Array = p[0]
		if arrs.size() <= Mesh.ARRAY_INDEX:
			continue
		var v_a: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var i_a: PackedInt32Array = arrs[Mesh.ARRAY_INDEX]
		if v_a.is_empty() or i_a.is_empty():
			continue
		total_v += v_a.size()
		total_i += i_a.size()
	if total_v == 0 or total_i == 0:
		return null

	var out_v := PackedVector3Array(); out_v.resize(total_v)
	var out_n := PackedVector3Array(); out_n.resize(total_v)
	var out_t := PackedFloat32Array(); out_t.resize(total_v * 4)
	var out_uv := PackedVector2Array(); out_uv.resize(total_v)
	var out_c := PackedColorArray(); out_c.resize(total_v)
	var out_idx := PackedInt32Array(); out_idx.resize(total_i)

	var v_off := 0
	var i_off := 0
	for p in pairs:
		var arrs: Array = p[0]
		if arrs.size() <= Mesh.ARRAY_INDEX:
			continue
		var v_a: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var i_a: PackedInt32Array = arrs[Mesh.ARRAY_INDEX]
		var vc := v_a.size()
		var ic := i_a.size()
		if vc == 0 or ic == 0:
			continue
		var woff: Vector3 = p[1]
		var n_a: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
		var t_a: PackedFloat32Array = arrs[Mesh.ARRAY_TANGENT]
		var uv_a: PackedVector2Array = arrs[Mesh.ARRAY_TEX_UV]
		var c_a: PackedColorArray = arrs[Mesh.ARRAY_COLOR]
		var has_t := t_a.size() == vc * 4
		for vi in vc:
			var d := v_off + vi
			out_v[d] = v_a[vi] + woff
			out_n[d] = n_a[vi]
			out_uv[d] = uv_a[vi]
			out_c[d] = c_a[vi]
			var d4 := d * 4
			if has_t:
				var s4 := vi * 4
				out_t[d4] = t_a[s4]
				out_t[d4 + 1] = t_a[s4 + 1]
				out_t[d4 + 2] = t_a[s4 + 2]
				out_t[d4 + 3] = t_a[s4 + 3]
			else:
				out_t[d4] = 1.0
				out_t[d4 + 1] = 0.0
				out_t[d4 + 2] = 0.0
				out_t[d4 + 3] = 1.0
		for ki in ic:
			out_idx[i_off + ki] = v_off + i_a[ki]
		v_off += vc
		i_off += ic

	var out_arrs := []
	out_arrs.resize(Mesh.ARRAY_MAX)
	out_arrs[Mesh.ARRAY_VERTEX] = out_v
	out_arrs[Mesh.ARRAY_NORMAL] = out_n
	out_arrs[Mesh.ARRAY_TANGENT] = out_t
	out_arrs[Mesh.ARRAY_TEX_UV] = out_uv
	out_arrs[Mesh.ARRAY_COLOR] = out_c
	out_arrs[Mesh.ARRAY_INDEX] = out_idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out_arrs)
	return am


func _rebuild_region_batch(rkey: Vector3i) -> void:
	if not _region_batches.has(rkey):
		return
	var reg: Dictionary = _region_batches[rkey]
	var rnode: Node3D = reg.get("node", null)
	if rnode == null or not is_instance_valid(rnode):
		_region_batches.erase(rkey)
		return
	var cset: Dictionary = reg["chunks"]
	var merged_trees: Dictionary = {}
	var merged_ground: Dictionary = {}
	var merged_rocks: Dictionary = {}
	var terrain_pairs: Array = []
	var water_pairs: Array = []
	var visible_coords: Array[Vector2i] = []
	var stale_coords: Array[Vector2i] = []
	var vis_chunks := 0
	var is_tier2 := (rkey.x >= 2)

	for coord_v in cset.keys():
		var coord: Vector2i = coord_v
		if not _chunks.has(coord):
			stale_coords.append(coord)
			continue
		var crec: Dictionary = _chunks[coord]
		if crec.get("region_batch_key", Vector3i.ZERO) != rkey:
			stale_coords.append(coord)
			continue
		if not bool(crec.get("is_visible", true)):
			if bool(crec.get("region_mesh_ready", false)):
				crec["region_mesh_ready"] = false
				_mark_chunk_in_mask(coord, false)
			continue
		vis_chunks += 1
		visible_coords.append(coord)
		var world_off := Vector3(float(coord.x * CHUNK_SIZE), 0.0, float(coord.y * CHUNK_SIZE))

		var cs_mi: MeshInstance3D = crec.get("solid_mi", null) as MeshInstance3D
		if cs_mi == null or not is_instance_valid(cs_mi) or cs_mi.mesh == null:
			var rsa: Array = crec.get("raw_solid_arrays", [])
			if not rsa.is_empty():
				terrain_pairs.append([rsa, world_off])
		var cw_mi: MeshInstance3D = crec.get("water_mi", null) as MeshInstance3D
		if cw_mi == null or not is_instance_valid(cw_mi) or cw_mi.mesh == null:
			var rwa: Array = crec.get("raw_water_arrays", [])
			if not rwa.is_empty():
				water_pairs.append([rwa, world_off])

		var rt: Dictionary = crec.get("raw_trees", {})
		for sp in rt.keys():
			if is_tier2 and TIER2_SKIP_TREE_CLUTTER.has(sp):
				continue
			var dst_t: Array = merged_trees.get(sp, [])
			if not merged_trees.has(sp):
				merged_trees[sp] = dst_t
			for tr_v in (rt[sp] as Array):
				var tr: Transform3D = tr_v
				dst_t.append(Transform3D(tr.basis, tr.origin + world_off))

		if not is_tier2:
			var rg: Dictionary = crec.get("raw_ground", {})
			for kind in rg.keys():
				if not TIER1_KEEP_GROUND_TYPES.has(kind):
					continue
				var dst_g: Array = merged_ground.get(kind, [])
				if not merged_ground.has(kind):
					merged_ground[kind] = dst_g
				for tr_v in (rg[kind] as Array):
					var tr: Transform3D = tr_v
					dst_g.append(Transform3D(tr.basis, tr.origin + world_off))

		if not is_tier2 or _coord_in_range(coord, _last_player_chunk, REGION_TIER2_ROCK_MAX_CHUNKS):
			var rr: Dictionary = crec.get("raw_rocks", {})
			for sk in rr.keys():
				var dst_r: Array = merged_rocks.get(sk, [])
				if not merged_rocks.has(sk):
					merged_rocks[sk] = dst_r
				for e_v in (rr[sk] as Array):
					var e: Dictionary = e_v
					var tr: Transform3D = e["transform"]
					dst_r.append({
						"transform": Transform3D(tr.basis, tr.origin + world_off),
						"color": e["color"],
						"custom": e["custom"],
					})

	for sc in stale_coords:
		cset.erase(sc)
	if cset.is_empty():
		rnode.queue_free()
		_region_batches.erase(rkey)
		return

	var r_solid: MeshInstance3D = reg.get("solid_mi", null) as MeshInstance3D
	if r_solid != null and is_instance_valid(r_solid):
		r_solid.mesh = _merge_region_terrain_arrays(terrain_pairs) if not terrain_pairs.is_empty() else null
		r_solid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _region_casts_terrain_shadow(rkey) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var r_water: MeshInstance3D = reg.get("water_mi", null) as MeshInstance3D
	if r_water != null and is_instance_valid(r_water):
		r_water.mesh = _merge_region_water_arrays(water_pairs) if not water_pairs.is_empty() else null
		r_water.position.y = water_level_offset

	var vr := get_prop_visibility_ranges()
	var cast_ts := _region_casts_tree_shadow(rkey)
	_sync_region_tr_group(rnode, reg["tree_mmis"], merged_trees, "tree", cast_ts, float(vr["tree_end"]), float(vr["tree_margin"]), rkey.x)
	_sync_region_tr_group(rnode, reg["ground_mmis"], merged_ground, "ground", false, float(vr["ground_end"]), float(vr["ground_margin"]), rkey.x)
	_sync_region_rock_group(rnode, reg["rock_mmis"], merged_rocks, float(vr["rock_end"]), float(vr["rock_margin"]))
	rnode.visible = (vis_chunks > 0)

	# Regions-atomare Maskierung fuer DistantTerrain: erst als geladen markieren, wenn das Regions-Terrain real sichtbar ist!
	for vc in visible_coords:
		var crec_v: Dictionary = _chunks[vc]
		crec_v["region_mesh_ready"] = true
		_mark_chunk_in_mask(vc, true)


func _sync_region_tr_group(parent: Node3D, mmi_map: Dictionary, data_map: Dictionary, grp: String, cast_shadow: bool, fade_end: float, fade_margin: float, lod_tier: int = 1) -> void:
	for old_k in mmi_map.keys():
		if not data_map.has(old_k) or (data_map[old_k] as Array).is_empty():
			var old_m: Node = mmi_map[old_k]
			if old_m != null and is_instance_valid(old_m):
				old_m.queue_free()
			mmi_map.erase(old_k)
	var shadow_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in data_map.keys():
		var tr_list: Array = data_map[k]
		if tr_list.is_empty():
			continue
		var mmi: MultiMeshInstance3D = mmi_map.get(k, null)
		if mmi == null or not is_instance_valid(mmi) or mmi.multimesh == null:
			var mesh := HollowFoliage.get_tree_mesh_lod(k, lod_tier) if grp == "tree" else HollowFoliage.get_ground_mesh_lod(k, lod_tier)
			mmi = _spawn_multimesh(parent, mesh, tr_list, cast_shadow, fade_end, fade_margin)
			mmi.set_meta("prop_group", grp)
			mmi_map[k] = mmi
		else:
			var mm := mmi.multimesh
			mm.instance_count = tr_list.size()
			for i in tr_list.size():
				mm.set_instance_transform(i, tr_list[i])
			mmi.cast_shadow = shadow_mode
			mmi.visibility_range_end = fade_end
			mmi.visibility_range_end_margin = fade_margin


func _sync_region_rock_group(parent: Node3D, mmi_map: Dictionary, data_map: Dictionary, fade_end: float, fade_margin: float) -> void:
	for old_k in mmi_map.keys():
		if not data_map.has(old_k) or (data_map[old_k] as Array).is_empty():
			var old_m: Node = mmi_map[old_k]
			if old_m != null and is_instance_valid(old_m):
				old_m.queue_free()
			mmi_map.erase(old_k)
	for sk in data_map.keys():
		var entries: Array = data_map[sk]
		if entries.is_empty():
			continue
		var mmi: MultiMeshInstance3D = mmi_map.get(sk, null)
		if mmi == null or not is_instance_valid(mmi) or mmi.multimesh == null:
			mmi = _spawn_rock_multimesh(parent, HollowRocks.get_archetype_mesh_lod(sk), entries, false, fade_end, fade_margin)
			mmi.set_meta("prop_group", "rock")
			mmi_map[sk] = mmi
		else:
			var mm := mmi.multimesh
			mm.instance_count = entries.size()
			for i in entries.size():
				var e: Dictionary = entries[i]
				mm.set_instance_transform(i, e["transform"])
				mm.set_instance_color(i, e["color"])
				mm.set_instance_custom_data(i, e["custom"])
			mmi.visibility_range_end = fade_end
			mmi.visibility_range_end_margin = fade_margin


func get_region_batch_count() -> int:
	return _region_batches.size()


func get_last_frame_budget_usec() -> int:
	return _last_frame_budget_usec


func get_perf_telemetry() -> Dictionary:
	return {
		"last_budget_usec": _last_frame_budget_usec,
		"avg_budget_usec": _avg_frame_budget_usec,
		"peak_budget_usec": _peak_frame_budget_usec,
		"region_batches": _region_batches.size(),
		"dirty_regions": _dirty_region_batches.size(),
		"loaded_chunks": _chunks.size(),
		"visible_chunks": get_visible_chunk_count(),
		"pending_chunks": get_pending_count(),
		"inflight_jobs": _inflight_tasks.size(),
	}


func _spawn_multimesh(parent: Node3D, mesh: Mesh, transforms: Array, cast_shadow: bool, fade_end: float, fade_margin: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not cast_shadow:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.lod_bias = 2.0
	mmi.visibility_range_end = fade_end
	mmi.visibility_range_end_margin = fade_margin
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mmi)
	return mmi


func _spawn_rock_multimesh(parent: Node3D, mesh: Mesh, entries: Array, cast_shadow: bool, fade_end: float, fade_margin: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = entries.size()
	for i in entries.size():
		var e: Dictionary = entries[i]
		mm.set_instance_transform(i, e["transform"])
		mm.set_instance_color(i, e["color"])
		mm.set_instance_custom_data(i, e["custom"])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not cast_shadow:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.lod_bias = 2.0
	mmi.visibility_range_end = fade_end
	mmi.visibility_range_end_margin = fade_margin
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mmi)
	return mmi


func get_prop_visibility_ranges() -> Dictionary:
	var full_end := maxf(352.0, float(target_render_distance + KEEP_VISIBLE_MARGIN) * float(CHUNK_SIZE) + 32.0)
	return {
		"tree_end": full_end,
		"tree_margin": 48.0,
		"rock_end": minf(full_end, 240.0),
		"rock_margin": 40.0,
		"ground_end": minf(full_end, 128.0),
		"ground_margin": 28.0,
		"crystal_end": minf(full_end, 160.0),
		"crystal_margin": 28.0
	}


func _apply_prop_visibility_to_loaded_chunks() -> void:
	var vr := get_prop_visibility_ranges()
	for rec in _chunks.values():
		var pr: Node3D = rec.get("props_root", null)
		if pr == null or not is_instance_valid(pr):
			continue
		for ch in pr.get_children():
			if ch is MultiMeshInstance3D and ch.has_meta("prop_group"):
				var grp := str(ch.get_meta("prop_group"))
				var mmi := ch as MultiMeshInstance3D
				mmi.lod_bias = 2.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				match grp:
					"tree":
						mmi.visibility_range_end = float(vr["tree_end"])
						mmi.visibility_range_end_margin = float(vr["tree_margin"])
					"rock":
						mmi.visibility_range_end = float(vr["rock_end"])
						mmi.visibility_range_end_margin = float(vr["rock_margin"])
					"ground":
						mmi.visibility_range_end = float(vr["ground_end"])
						mmi.visibility_range_end_margin = float(vr["ground_margin"])
					"crystal":
						mmi.visibility_range_end = float(vr["crystal_end"])
						mmi.visibility_range_end_margin = float(vr["crystal_margin"])
	for reg in _region_batches.values():
		var rn: Node3D = reg.get("node", null)
		if rn == null or not is_instance_valid(rn):
			continue
		for ch in rn.get_children():
			if ch is MultiMeshInstance3D and ch.has_meta("prop_group"):
				var grp := str(ch.get_meta("prop_group"))
				var mmi := ch as MultiMeshInstance3D
				mmi.lod_bias = 2.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				match grp:
					"tree":
						mmi.visibility_range_end = float(vr["tree_end"])
						mmi.visibility_range_end_margin = float(vr["tree_margin"])
					"rock":
						mmi.visibility_range_end = float(vr["rock_end"])
						mmi.visibility_range_end_margin = float(vr["rock_margin"])
					"ground":
						mmi.visibility_range_end = float(vr["ground_end"])
						mmi.visibility_range_end_margin = float(vr["ground_margin"])


func set_render_distance_override(chunks: int) -> void:
	var clamped := clampi(chunks, 8, 48)
	override_render_distance = clamped
	target_render_distance = clamped
	_apply_prop_visibility_to_loaded_chunks()
	_loaded_mask_full_rebuild = true
	_mask_dirty = true
	if _initialized:
		_refresh_chunk_targets(_last_player_chunk)


func _mark_chunk_in_mask(coord: Vector2i, vis: bool) -> void:
	if _loaded_mask_full_rebuild or _loaded_mask_tex == null or _loaded_mask_bytes.size() != LOADED_MASK_SIZE * LOADED_MASK_SIZE:
		_loaded_mask_full_rebuild = true
		_mask_dirty = true
		return
	var mx := int(coord.x) - _mask_origin_chunk.x
	var mz := int(coord.y) - _mask_origin_chunk.y
	if mx >= 0 and mx < LOADED_MASK_SIZE and mz >= 0 and mz < LOADED_MASK_SIZE:
		var val := 255 if vis else 0
		var idx := mz * LOADED_MASK_SIZE + mx
		if _loaded_mask_bytes[idx] != val:
			_loaded_mask_bytes[idx] = val
			_mask_dirty = true


func sync_loaded_mask_texture() -> Dictionary:
	var half := LOADED_MASK_SIZE / 2
	var mask_center := _mask_origin_chunk + Vector2i(half, half)
	var need_recenter := (_loaded_mask_tex == null) \
		or absi(_last_player_chunk.x - mask_center.x) >= MASK_RECENTER_THRESHOLD \
		or absi(_last_player_chunk.y - mask_center.y) >= MASK_RECENTER_THRESHOLD
	if need_recenter:
		_mask_origin_chunk = _last_player_chunk - Vector2i(half, half)
		_loaded_mask_full_rebuild = true
		_mask_dirty = true
	if _mask_dirty or _loaded_mask_tex == null:
		if _loaded_mask_full_rebuild or _loaded_mask_bytes.size() != LOADED_MASK_SIZE * LOADED_MASK_SIZE:
			_loaded_mask_bytes.resize(LOADED_MASK_SIZE * LOADED_MASK_SIZE)
			_loaded_mask_bytes.fill(0)
			for coord in _chunks:
				var rec: Dictionary = _chunks[coord]
				if not bool(rec.get("is_visible", true)):
					continue
				if rec.has("region_batch_key") and not bool(rec.get("region_mesh_ready", false)):
					continue
				var mx := int(coord.x) - _mask_origin_chunk.x
				var mz := int(coord.y) - _mask_origin_chunk.y
				if mx >= 0 and mx < LOADED_MASK_SIZE and mz >= 0 and mz < LOADED_MASK_SIZE:
					_loaded_mask_bytes[mz * LOADED_MASK_SIZE + mx] = 255
			_loaded_mask_full_rebuild = false
		var img := Image.create_from_data(LOADED_MASK_SIZE, LOADED_MASK_SIZE, false, Image.FORMAT_R8, _loaded_mask_bytes)
		if _loaded_mask_tex == null:
			_loaded_mask_tex = ImageTexture.create_from_image(img)
		else:
			_loaded_mask_tex.update(img)
		_mask_dirty = false
	return {
		"texture": _loaded_mask_tex,
		"origin": Vector2(float(_mask_origin_chunk.x), float(_mask_origin_chunk.y)),
		"size": float(LOADED_MASK_SIZE)
	}


static func compute_lookahead_chunks(is_flying: bool, speed_mps: float) -> int:
	if is_flying:
		var spd := maxf(24.0, speed_mps)
		return mini(MAX_FLY_LOOKAHEAD_CHUNKS, maxi(30, int(ceil((spd * FLY_LOOKAHEAD_SECONDS) / float(CHUNK_SIZE)))))
	return maxi(SPRINT_LOOKAHEAD_CHUNKS, int(ceil((maxf(9.8, speed_mps) * SPRINT_LOOKAHEAD_SECONDS) / float(CHUNK_SIZE))))


static func score_chunk_priority(rel: Vector2, fwd: Vector2) -> float:
	var d2 := rel.length_squared()
	if d2 <= 16.0:
		return d2
	var f_norm := fwd.normalized() if fwd.length_squared() > 0.0001 else Vector2(0.0, -1.0)
	var right_v := Vector2(-f_norm.y, f_norm.x)
	var ahead := rel.dot(f_norm)
	var lat := absf(rel.dot(right_v))
	var dist := sqrt(d2)
	var in_fov := (ahead >= -1.0) and (lat <= maxf(5.0, ahead * 1.15))
	var mult := 0.65 if in_fov else (1.35 if ahead >= -2.0 else 2.60)
	return 20.0 + dist * 10.0 * mult + lat * 0.8


func _get_look_ahead_distance() -> int:
	var raw_la := compute_lookahead_chunks(_player_flying, _player_speed)
	var cap := target_render_distance + (6 if _player_flying else 5)
	return mini(raw_la, cap)


func _get_corridor_half_width() -> float:
	if _player_flying:
		return clampf(float(target_render_distance) * 0.45, 6.0, 10.0)
	return clampf(float(target_render_distance) * 0.45, 5.0, 9.0)


func _is_within_streaming_area(c: Vector2i, center: Vector2i, extra_margin: int = 0) -> bool:
	var r := target_render_distance + extra_margin
	var r_sq := float(r * r + 2)
	var dx := float(c.x - center.x)
	var dz := float(c.y - center.y)
	if dx * dx + dz * dz <= r_sq:
		return true
	var look_ahead := float(_get_look_ahead_distance() + extra_margin)
	var fwd := _get_active_stream_dir()
	var proj := dx * fwd.x + dz * fwd.y
	if proj < 0.0 or proj > look_ahead:
		return false
	var perp := absf(dx * (-fwd.y) + dz * fwd.x)
	var half_w := _get_corridor_half_width() + float(extra_margin)
	return perp <= half_w


func _refresh_chunk_targets(center: Vector2i) -> void:
	_last_refresh_dir = _get_active_stream_dir()
	_access_tick += 1

	# Non-Deleting Chunk-Cache (O(visible) statt O(alle gecachten Chunks)):
	# 1) Nur aktuell sichtbare Chunks auf Verlassen pruefen -> beim Wegfliegen O(1) in _hidden_lru einreihen!
	var keep_360_r := target_render_distance + KEEP_VISIBLE_MARGIN
	var keep_360_sq := float(keep_360_r * keep_360_r + 2)
	var max_stream_r := maxi(keep_360_r, _get_look_ahead_distance() + KEEP_VISIBLE_MARGIN) + 2
	var max_stream_sq := float(max_stream_r * max_stream_r)
	var cx_f := float(center.x)
	var cz_f := float(center.y)
	for coord in _visible_chunks.keys():
		if not _chunks.has(coord):
			_visible_chunks.erase(coord)
			continue
		var rec: Dictionary = _chunks[coord]
		var ddx_v := float(coord.x) - cx_f
		var ddz_v := float(coord.y) - cz_f
		var d2_v := ddx_v * ddx_v + ddz_v * ddz_v
		var should_vis: bool
		if d2_v <= keep_360_sq:
			should_vis = true
		elif d2_v > max_stream_sq:
			should_vis = false
		else:
			should_vis = _is_within_streaming_area(coord, center, KEEP_VISIBLE_MARGIN)
		if should_vis:
			rec["last_used_tick"] = _access_tick
			if _underground_occluded:
				_apply_underground_occlusion_to_chunk(coord, rec)
			elif not rec.has("region_batch_key"):
				var s_mi: MeshInstance3D = rec.get("solid_mi", null) as MeshInstance3D
				if s_mi != null and is_instance_valid(s_mi):
					var want_ts := _coord_in_range(coord, center, SHADOW_CAST_TERRAIN_RADIUS)
					var s_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want_ts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					if s_mi.cast_shadow != s_mode:
						s_mi.cast_shadow = s_mode
				var t_dict: Dictionary = rec.get("tree_mmis", {})
				if not t_dict.is_empty():
					var want_trs := _coord_in_range(coord, center, SHADOW_CAST_TREE_RADIUS)
					var tr_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want_trs else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					for tm_v in t_dict.values():
						var tm := tm_v as MultiMeshInstance3D
						if tm != null and is_instance_valid(tm) and tm.cast_shadow != tr_mode:
							tm.cast_shadow = tr_mode
		else:
			rec["is_visible"] = false
			_visible_chunks.erase(coord)
			_hidden_lru.append(coord)
			var n_hide: Node3D = rec.get("node", null)
			if n_hide != null and is_instance_valid(n_hide):
				n_hide.visible = false
			var col_s: CollisionShape3D = rec.get("col_shape", null)
			if col_s != null:
				col_s.shape = null
			rec["has_collision"] = false
			_mark_chunk_in_mask(coord, false)
			if rec.has("region_batch_key"):
				rec["region_mesh_ready"] = false
				_mark_region_dirty(rec["region_batch_key"], true)

	# Schatten-Flags fuer Tier-1-Regions-Batches (Terrain + Baeume) nachfuehren
	for rkey_v in _region_batches.keys():
		var rkey: Vector3i = rkey_v
		if rkey.x != 1:
			continue
		var reg: Dictionary = _region_batches[rkey]
		var r_solid: MeshInstance3D = reg.get("solid_mi", null) as MeshInstance3D
		if r_solid != null and is_instance_valid(r_solid):
			var want_rt_shad := (not _underground_occluded) and _region_casts_terrain_shadow(rkey)
			var rt_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want_rt_shad else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if r_solid.cast_shadow != rt_mode:
				r_solid.cast_shadow = rt_mode
		var want_r_shad := (not _underground_occluded) and _region_casts_tree_shadow(rkey)
		var r_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want_r_shad else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rt_mmis: Dictionary = reg.get("tree_mmis", {})
		for tm_v in rt_mmis.values():
			var tm := tm_v as MultiMeshInstance3D
			if tm != null and is_instance_valid(tm) and tm.cast_shadow != r_mode:
				tm.cast_shadow = r_mode

	# O(1)-amortisierte FIFO-LRU-Eviction ohne Vollscan ueber _chunks -> keine Flug-Spikes mehr!
	var cache_cap := get_max_cached_chunks()
	if _chunks.size() > cache_cap and _hidden_lru_head < _hidden_lru.size():
		var evict_limit := mini(MAX_LRU_EVICTIONS_PER_TICK, _chunks.size() - cache_cap)
		var evicted_now := 0
		var lru_len := _hidden_lru.size()
		while _hidden_lru_head < lru_len and evicted_now < evict_limit:
			var ev_coord := _hidden_lru[_hidden_lru_head]
			_hidden_lru_head += 1
			if not _chunks.has(ev_coord):
				continue
			var ev_rec: Dictionary = _chunks[ev_coord]
			if bool(ev_rec.get("is_visible", false)):
				continue
			if ev_rec.has("region_batch_key"):
				_remove_chunk_from_region_batch(ev_coord, ev_rec["region_batch_key"])
			var ev_node: Node3D = ev_rec.get("node", null)
			if ev_node != null and is_instance_valid(ev_node):
				ev_node.queue_free()
			_chunks.erase(ev_coord)
			_evicted_count += 1
			evicted_now += 1
		if _hidden_lru_head >= _hidden_lru.size():
			_hidden_lru.clear()
			_hidden_lru_head = 0
		elif _hidden_lru_head >= 256:
			_hidden_lru = _hidden_lru.slice(_hidden_lru_head)
			_hidden_lru_head = 0
		if evicted_now > 0:
			_loaded_mask_full_rebuild = true
			_mask_dirty = true

	var pruned: Array[Vector2i] = []
	for q_c in _pending_queue:
		if _is_within_streaming_area(q_c, center, 0) and not _chunks.has(q_c):
			pruned.append(q_c)
		else:
			_queued_set.erase(q_c)
	_pending_queue = pruned

	var r_i := target_render_distance
	var r_sq_f := float(r_i * r_i + 2)
	var look_ahead_f := float(_get_look_ahead_distance())
	var fwd := _get_active_stream_dir()
	var fx := fwd.x
	var fz := fwd.y
	var corr_hw := _get_corridor_half_width()
	var rx := -fz
	var rz := fx
	var min_dx := -r_i
	var max_dx := r_i
	var min_dz := -r_i
	var max_dz := r_i
	for pt in [
		Vector2(rx * corr_hw, rz * corr_hw),
		Vector2(-rx * corr_hw, -rz * corr_hw),
		Vector2(fx * look_ahead_f + rx * corr_hw, fz * look_ahead_f + rz * corr_hw),
		Vector2(fx * look_ahead_f - rx * corr_hw, fz * look_ahead_f - rz * corr_hw),
	]:
		min_dx = mini(min_dx, int(floor(pt.x)) - 1)
		max_dx = maxi(max_dx, int(ceil(pt.x)) + 1)
		min_dz = mini(min_dz, int(floor(pt.y)) - 1)
		max_dz = maxi(max_dz, int(ceil(pt.y)) + 1)
	var cx0 := center.x
	var cz0 := center.y
	var desired_total := 0
	var desired_loaded := 0
	var vis_total := 0
	var vis_loaded := 0
	for dz in range(min_dz, max_dz + 1):
		var dfz := float(dz)
		var dz2 := dfz * dfz
		var proj_z := dfz * fz
		var perp_z := dfz * fx
		var wz_c := cz0 + dz
		for dx in range(min_dx, max_dx + 1):
			var dfx := float(dx)
			var inside := (dfx * dfx + dz2 <= r_sq_f)
			if not inside:
				var proj := dfx * fx + proj_z
				if proj < 0.0 or proj > look_ahead_f:
					continue
				var perp := absf(dfx * rx + perp_z)
				if perp > corr_hw:
					continue
			desired_total += 1
			if inside:
				vis_total += 1
			var c := Vector2i(cx0 + dx, wz_c)
			if _chunks.has(c):
				var crec: Dictionary = _chunks[c]
				crec["last_used_tick"] = _access_tick
				if not bool(crec.get("is_visible", true)):
					crec["is_visible"] = true
					_visible_chunks[c] = true
					if _underground_occluded:
						_apply_underground_occlusion_to_chunk(c, crec)
					else:
						var n_reshow: Node3D = crec.get("node", null)
						if n_reshow != null and is_instance_valid(n_reshow):
							n_reshow.visible = true
					if crec.has("region_batch_key"):
						crec["region_mesh_ready"] = false
						_mark_region_dirty(crec["region_batch_key"], true)
					else:
						_mark_chunk_in_mask(c, true)
				desired_loaded += 1
				if inside:
					vis_loaded += 1
				continue
			if _queued_set.has(c):
				continue
			_queued_set[c] = true
			_pending_queue.append(c)
	_active_stream_total = maxi(1, desired_total)
	_active_stream_loaded = desired_loaded
	_visible_circle_total = maxi(1, vis_total)
	_visible_circle_loaded = vis_loaded

	# O(N) 40-Bucket Radial+FOV-Sortierung statt O(N log N) GDScript-Lambda-Sort -> eliminiert ~45 ms Flug-Spike!
	var q_size := _pending_queue.size()
	if q_size > 1:
		var fwd_norm := fwd.normalized() if fwd.length_squared() > 0.0001 else Vector2(0.0, -1.0)
		var fnx := fwd_norm.x
		var fnz := fwd_norm.y
		var f_rx := -fnz
		var f_rz := fnx
		const BUCKET_COUNT := 40
		var buckets: Array = []
		buckets.resize(BUCKET_COUNT)
		for bi in BUCKET_COUNT:
			buckets[bi] = []
		for i in q_size:
			var qc: Vector2i = _pending_queue[i]
			var rvx := float(qc.x - cx0)
			var rvz := float(qc.y - cz0)
			var d2 := rvx * rvx + rvz * rvz
			var b_idx := 0
			if d2 <= 4.0:
				b_idx = 0
			elif d2 <= 16.0:
				b_idx = 1
			else:
				var ahead := rvx * fnx + rvz * fnz
				var lat := absf(rvx * f_rx + rvz * f_rz)
				var dist := sqrt(d2)
				var in_fov := (ahead >= -1.0) and (lat <= maxf(5.0, ahead * 1.15))
				var mult := 0.65 if in_fov else (1.25 if ahead >= -2.0 else 2.10)
				var eff := dist * mult + lat * 0.08
				if d2 <= r_sq_f:
					b_idx = clampi(2 + int(eff * 0.55), 2, 29)
				else:
					b_idx = clampi(30 + int(eff * 0.25), 30, 39)
			(buckets[b_idx] as Array).append(qc)
		var out_i := 0
		for bi in BUCKET_COUNT:
			var b_arr: Array = buckets[bi]
			for qc_b in b_arr:
				_pending_queue[out_i] = qc_b
				out_i += 1


static func _count_circle_chunks(r: int) -> int:
	var count := 0
	var r_sq := r * r + 2
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dz * dz <= r_sq:
				count += 1
	return count


func _is_safety_ring_loaded(center: Vector2i) -> bool:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := Vector2i(center.x + dx, center.y + dz)
			if _is_within_streaming_area(c, center, 0) and not _chunks.has(c):
				return false
	return true


func is_safety_ring_loaded() -> bool:
	return _is_safety_ring_loaded(_last_player_chunk)


func is_preload_complete() -> bool:
	return _preload_complete


func get_loading_phase() -> String:
	if _preload_complete and _inflight_tasks.is_empty() and _pending_collision_queue.is_empty():
		return "Bereit"
	return _load_phase


func get_preload_status() -> Dictionary:
	return {
		"loaded": _chunks.size(),
		"target": _preload_target_count,
		"done": _preload_complete,
		"phase": get_loading_phase()
	}


func get_max_cached_chunks() -> int:
	var ss := get_node_or_null("/root/SettingsStore")
	var preset := str(ss.performance_preset) if ss != null else "Hoch"
	var base_cap := MAX_CACHED_CHUNKS_HOCH
	match preset:
		"Mittel":
			base_cap = MAX_CACHED_CHUNKS_MITTEL
		"Ultra":
			base_cap = MAX_CACHED_CHUNKS_ULTRA
	var min_needed := _count_circle_chunks(target_render_distance + KEEP_VISIBLE_MARGIN) + 360
	return maxi(base_cap, min_needed)


func _get_visible_circle_counts() -> Vector2i:
	var r := target_render_distance
	var r_sq := float(r * r + 2)
	var cx0 := _last_player_chunk.x
	var cz0 := _last_player_chunk.y
	var total := 0
	var loaded := 0
	for dz in range(-r, r + 1):
		var dz2 := float(dz * dz)
		var wz := cz0 + dz
		for dx in range(-r, r + 1):
			if float(dx * dx) + dz2 <= r_sq:
				total += 1
				if _chunks.has(Vector2i(cx0 + dx, wz)):
					loaded += 1
	return Vector2i(loaded, maxi(1, total))


func _get_core_pending_count() -> int:
	var core_r := 2 if _stream_layer_mode == StreamLayerMode.SURFACE_OVERVIEW else mini(3, target_render_distance)
	var r_sq := float(core_r * core_r + 1)
	var cx0 := _last_player_chunk.x
	var cz0 := _last_player_chunk.y
	var missing := 0
	for dz in range(-core_r, core_r + 1):
		var dz2 := float(dz * dz)
		var wz := cz0 + dz
		for dx in range(-core_r, core_r + 1):
			if float(dx * dx) + dz2 <= r_sq:
				if not _chunks.has(Vector2i(cx0 + dx, wz)):
					missing += 1
	return missing


func get_streaming_progress() -> Dictionary:
	if not _initialized or get_pending_count() <= 0:
		return {
			"active": false,
			"loaded": _visible_circle_total,
			"pending": 0,
			"total": _visible_circle_total,
			"percent": 100.0
		}
	var vis := _get_visible_circle_counts()
	var vis_loaded := vis.x
	var vis_total := vis.y
	_visible_circle_loaded = vis_loaded
	_visible_circle_total = vis_total
	var vis_pending := maxi(0, vis_total - vis_loaded)
	if vis_pending <= 0:
		return {
			"active": false,
			"loaded": vis_total,
			"pending": 0,
			"total": vis_total,
			"percent": 100.0
		}
	var core_missing := _get_core_pending_count()
	# Kein permanenter 'Umgebung wird geladen...'-Stau im Laufen/Flug: Horizon Ring A+B deckt die Ferne nahtlos ab!
	# Banner nur bei echter Boden-Luecke am Spieler oder unmittelbar nach Teleport (vis_loaded < 12 im Flug).
	var hud_active := false
	if _stream_layer_mode == StreamLayerMode.SURFACE_OVERVIEW:
		hud_active = (vis_loaded < 12)
	else:
		hud_active = (not _is_safety_ring_loaded(_last_player_chunk)) or (core_missing > 6)
	var pct := clampf(float(vis_loaded) / float(maxi(1, vis_total)) * 100.0, 0.0, 99.0)
	return {
		"active": hud_active,
		"loaded": vis_loaded,
		"pending": vis_pending,
		"total": vis_total,
		"percent": pct
	}


func get_local_area_progress(center: Vector2i, radius: int = 1) -> Dictionary:
	var total := 0
	var loaded := 0
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			total += 1
			if _chunks.has(Vector2i(center.x + dx, center.y + dz)):
				loaded += 1
	var pct := clampf(float(loaded) / float(maxi(1, total)) * 100.0, 0.0, 100.0)
	return {"loaded": loaded, "total": total, "percent": pct}


func get_visible_chunk_count() -> int:
	return _visible_chunks.size()


func get_cached_hidden_chunk_count() -> int:
	return maxi(0, _chunks.size() - _visible_chunks.size())


func get_evicted_chunk_count() -> int:
	return _evicted_count


func get_pending_queue_snapshot() -> Array[Vector2i]:
	return _pending_queue.duplicate()


func _desired_lod_level(coord: Vector2i, center: Vector2i) -> int:
	var lod0_r := -1 if _stream_layer_mode == StreamLayerMode.SURFACE_OVERVIEW else LOD0_RADIUS
	if lod0_r >= 0 and _coord_in_range(coord, center, lod0_r):
		return 0
	if _wants_underground(coord, center):
		return 0
	if delta_storage != null and delta_storage.has_chunk_deltas(coord.x, coord.y):
		return 0
	if _coord_in_range(coord, center, LOD1_RADIUS):
		return 1
	return 2


func _wants_underground(coord: Vector2i, center: Vector2i) -> bool:
	# In Draufsicht von oben (SURFACE_OVERVIEW) keine unsichtbaren Untergrund-Hoehlen berechnen ->
	# volle CPU-Leistung fuer gleichzeitiges Laden aller Oberflaechen-Elemente!
	if _stream_layer_mode == StreamLayerMode.SURFACE_OVERVIEW:
		if delta_storage != null and delta_storage.has_chunk_deltas(coord.x, coord.y):
			return true
		if generator != null:
			var ent_ov := generator.get_hollow_entrance_pos()
			if _coord_in_range(coord, world_to_chunk(ent_ov), 2):
				return true
		return false
	var ug_r := UNDERGROUND_CAVE_RADIUS if _player_underground else UNDERGROUND_SURFACE_RADIUS
	if _coord_in_range(coord, center, ug_r):
		return true
	if _player_underground:
		# Vorausschauender Hoehlen-Kegel beim Fliegen unter der Erde (keine schwebenden Kristalle im Nichts!)
		var dx := float(coord.x - center.x)
		var dz := float(coord.y - center.y)
		var fwd := _look_dir_xz
		var proj := dx * fwd.x + dz * fwd.y
		var perp := absf(dx * (-fwd.y) + dz * fwd.x)
		if proj >= -1.0 and proj <= 14.0 and perp <= 5.5:
			return true
	if delta_storage != null and delta_storage.has_chunk_deltas(coord.x, coord.y):
		return true
	if generator != null:
		var ent := generator.get_hollow_entrance_pos()
		var ec := world_to_chunk(ent)
		if _coord_in_range(coord, ec, 2):
			return true
		if _coord_in_range(coord, center, 3) and generator.chunk_has_surface_entry_region(coord.x, coord.y):
			return true
	return false


func _enqueue_chunk_upgrade(coord: Vector2i) -> void:
	if not _chunks.has(coord) or _upgrade_queued_set.has(coord):
		return
	_upgrade_queued_set[coord] = true
	_upgrade_queue.append(coord)


func _update_collision_bubble(center: Vector2i) -> void:
	var added_upgrade := false
	var is_overview := (_stream_layer_mode == StreamLayerMode.SURFACE_OVERVIEW)
	var demote0_r := -1 if is_overview else (LOD0_RADIUS + 2)
	var demote1_r := LOD1_RADIUS + 2
	for coord in _visible_chunks:
		var rec: Dictionary = _chunks.get(coord, {})
		if rec.is_empty():
			continue
		var in_col := (not is_overview) and _coord_in_range(coord, center, COLLISION_RADIUS)
		var want_col := in_col
		var want_ug := _wants_underground(coord, center)
		var desired_lod: int
		if (not is_overview) and _coord_in_range(coord, center, LOD0_RADIUS):
			desired_lod = 0
		elif want_ug:
			desired_lod = 0
		elif delta_storage != null and delta_storage.has_chunk_deltas(coord.x, coord.y):
			desired_lod = 0
		elif _coord_in_range(coord, center, LOD1_RADIUS):
			desired_lod = 1
		else:
			desired_lod = 2
		var has_col := bool(rec.get("has_collision", false))
		var has_ug := bool(rec.get("has_underground", true))
		var cur_lod := int(rec.get("lod_level", 0))
		var col_shape: CollisionShape3D = rec["col_shape"]
		var outside_demote0 := (demote0_r < 0) or (not _coord_in_range(coord, center, demote0_r))
		# Verlassene LOD-0/1-Chunks sauber in Regional-Batches demoten -> verhindert Draw-Call-Leak beim Laufen & Fliegen!
		if cur_lod == 0 and outside_demote0:
			var has_d := delta_storage != null and delta_storage.has_chunk_deltas(coord.x, coord.y)
			if not has_d:
				if desired_lod >= 1 and not want_ug:
					_demote_chunk_to_region_batch(coord, rec, desired_lod, true)
					cur_lod = desired_lod
				elif not rec.has("region_batch_key"):
					var prop_lod := 1 if _coord_in_range(coord, center, LOD1_RADIUS) else 2
					_demote_chunk_to_region_batch(coord, rec, prop_lod, false)
		elif cur_lod == 1 and desired_lod >= 2 and not _coord_in_range(coord, center, demote1_r):
			_demote_chunk_to_region_batch(coord, rec, 2, true)
			cur_lod = 2
		var need_interactive_props := (not is_overview) and rec.has("region_batch_key") and _coord_in_range(coord, center, LOD0_RADIUS)
		var want_lod_up := (not is_overview) and ((cur_lod > desired_lod) or need_interactive_props)
		if (want_ug and not has_ug) or want_lod_up:
			_enqueue_chunk_upgrade(coord)
			added_upgrade = true
		if want_col and not has_col:
			var faces: PackedVector3Array = rec.get("col_faces", PackedVector3Array())
			if not faces.is_empty():
				if coord == center:
					var shape := ConcavePolygonShape3D.new()
					shape.backface_collision = true
					shape.set_faces(faces)
					col_shape.shape = shape
					rec["has_collision"] = true
					rec["col_dirty"] = false
					_attach_tree_colliders_if_missing(coord)
					_attach_prop_colliders_if_missing(coord)
				else:
					rec["col_dirty"] = true
					if not (coord in _pending_collision_queue):
						if _coord_in_range(coord, center, 1):
							_pending_collision_queue.push_front(coord)
						else:
							_pending_collision_queue.append(coord)
			else:
				# NIE synchron auf dem Main-Thread remeshen -> asynchron im WorkerThreadPool nachladen!
				_enqueue_chunk_upgrade(coord)
				added_upgrade = true
		elif not want_col and has_col:
			col_shape.shape = null
			rec["has_collision"] = false
			rec["col_dirty"] = false
			_detach_prop_colliders(rec)
	if added_upgrade and _upgrade_queue.size() > 1:
		const UP_BUCKETS := 12
		var u_buckets: Array = []
		u_buckets.resize(UP_BUCKETS)
		for bi in UP_BUCKETS:
			u_buckets[bi] = []
		for qc in _upgrade_queue:
			var dist_c := maxi(absi(qc.x - center.x), absi(qc.y - center.y))
			(u_buckets[clampi(dist_c, 0, UP_BUCKETS - 1)] as Array).append(qc)
		var uo := 0
		for bi in UP_BUCKETS:
			for qc_u in (u_buckets[bi] as Array):
				_upgrade_queue[uo] = qc_u
				uo += 1


func _get_shared_cylinder_shape(radius: float, height: float) -> CylinderShape3D:
	var qr := int(round(clampf(radius, 0.20, 3.0) * 20.0))
	var qh := int(round(clampf(height, 0.40, 5.0) * 10.0))
	var key := (qr << 12) | qh
	if _shared_cyl_shapes.has(key):
		return _shared_cyl_shapes[key]
	var cyl := CylinderShape3D.new()
	cyl.radius = float(qr) / 20.0
	cyl.height = float(qh) / 10.0
	_shared_cyl_shapes[key] = cyl
	return cyl


func _detach_prop_colliders(rec: Dictionary) -> void:
	var props_root: Node3D = rec.get("props_root", null)
	if props_root != null and is_instance_valid(props_root):
		for node_name in ["RockColliders", "BushColliders"]:
			var old_b := props_root.get_node_or_null(node_name)
			if old_b != null:
				props_root.remove_child(old_b)
				old_b.queue_free()
	var by_key: Dictionary = rec.get("prop_collider_by_key", {})
	by_key.clear()
	rec["prop_collider_by_key"] = by_key


func _disable_prop_collider(chunk_rec: Dictionary, obj_key: String) -> void:
	if chunk_rec.is_empty() or obj_key.is_empty():
		return
	var by_key: Dictionary = chunk_rec.get("prop_collider_by_key", {})
	if not by_key.has(obj_key):
		return
	var cs = by_key[obj_key]
	if cs != null and is_instance_valid(cs) and cs is CollisionShape3D:
		(cs as CollisionShape3D).disabled = true


func _attach_prop_colliders_if_missing(coord: Vector2i) -> void:
	if not _chunks.has(coord):
		return
	var rec: Dictionary = _chunks[coord]
	var props_root: Node3D = rec.get("props_root", null)
	if props_root == null or not is_instance_valid(props_root):
		return
	var by_key: Dictionary = rec.get("prop_collider_by_key", {})

	if props_root.get_node_or_null("RockColliders") == null:
		var rock_body := StaticBody3D.new()
		rock_body.name = "RockColliders"
		rock_body.collision_layer = 1
		rock_body.set_meta("rock_colliders", true)
		var r_added := 0
		for rk in (rec.get("rock_records", []) as Array):
			var rd: Dictionary = rk
			if bool(rd.get("broken", false)):
				continue
			var cr := float(rd.get("col_radius", 0.0))
			var ch := float(rd.get("col_height", 0.0))
			if cr <= 0.01 or ch <= 0.01:
				continue
			var cs := CollisionShape3D.new()
			cs.shape = _get_shared_cylinder_shape(cr, ch)
			cs.position = rd.get("col_center", Vector3.ZERO)
			rock_body.add_child(cs)
			var rk_key := str(rd.get("obj_key", ""))
			if not rk_key.is_empty():
				by_key[rk_key] = cs
			r_added += 1
		for cry in (rec.get("crystal_records", []) as Array):
			var cd: Dictionary = cry
			if bool(cd.get("broken", false)):
				continue
			var ccr := float(cd.get("col_radius", 0.0))
			var cch := float(cd.get("col_height", 0.0))
			if ccr <= 0.01 or cch <= 0.01:
				continue
			var ccs := CollisionShape3D.new()
			ccs.shape = _get_shared_cylinder_shape(ccr, cch)
			ccs.position = cd.get("col_center", Vector3.ZERO)
			rock_body.add_child(ccs)
			var cry_key := str(cd.get("obj_key", ""))
			if not cry_key.is_empty():
				by_key[cry_key] = ccs
			r_added += 1
		for ore in (rec.get("ore_records", []) as Array):
			var od: Dictionary = ore
			if bool(od.get("broken", false)):
				continue
			var ocr := float(od.get("col_radius", 0.0))
			var och := float(od.get("col_height", 0.0))
			if ocr <= 0.01 or och <= 0.01:
				continue
			var ocs := CollisionShape3D.new()
			ocs.shape = _get_shared_cylinder_shape(ocr, och)
			ocs.position = od.get("col_center", Vector3.ZERO)
			rock_body.add_child(ocs)
			var ore_key := str(od.get("obj_key", ""))
			if not ore_key.is_empty():
				by_key[ore_key] = ocs
			r_added += 1
		if r_added > 0:
			props_root.add_child(rock_body)
		else:
			rock_body.free()

	if props_root.get_node_or_null("BushColliders") == null:
		var bush_body := StaticBody3D.new()
		bush_body.name = "BushColliders"
		bush_body.collision_layer = 1
		bush_body.set_meta("bush_colliders", true)
		var b_added := 0
		for br in (rec.get("bush_records", []) as Array):
			var bd: Dictionary = br
			if bool(bd.get("picked", false)) or bool(bd.get("broken", false)):
				continue
			var bcr := float(bd.get("col_radius", 0.0))
			var bch := float(bd.get("col_height", 0.0))
			if bcr <= 0.01 or bch <= 0.01:
				continue
			var bcs := CollisionShape3D.new()
			bcs.shape = _get_shared_cylinder_shape(bcr, bch)
			bcs.position = bd.get("col_center", Vector3.ZERO)
			bush_body.add_child(bcs)
			var br_key := str(bd.get("obj_key", ""))
			if not br_key.is_empty():
				by_key[br_key] = bcs
			b_added += 1
		for gr in (rec.get("ground_records", []) as Array):
			var gd: Dictionary = gr
			if bool(gd.get("picked", false)):
				continue
			var gcr := float(gd.get("col_radius", 0.0))
			var gch := float(gd.get("col_height", 0.0))
			if gcr <= 0.01 or gch <= 0.01:
				continue
			var gcs := CollisionShape3D.new()
			gcs.shape = _get_shared_cylinder_shape(gcr, gch)
			gcs.position = gd.get("col_center", Vector3.ZERO)
			bush_body.add_child(gcs)
			var gr_key := str(gd.get("obj_key", ""))
			if not gr_key.is_empty():
				by_key[gr_key] = gcs
			b_added += 1
		if b_added > 0:
			props_root.add_child(bush_body)
		else:
			bush_body.free()

	rec["prop_collider_by_key"] = by_key


func _attach_tree_colliders_if_missing(coord: Vector2i) -> void:
	if not _chunks.has(coord):
		return
	var rec: Dictionary = _chunks[coord]
	var existing: Array = rec.get("tree_collider_shapes", [])
	if not existing.is_empty():
		return
	var t_cols: Array = rec.get("tree_collider_positions", [])
	var props_root: Node3D = rec.get("props_root", null)
	if t_cols.is_empty() or props_root == null or not is_instance_valid(props_root):
		return
	if props_root.get_node_or_null("TreeColliders") != null:
		return
	var tree_body := StaticBody3D.new()
	tree_body.name = "TreeColliders"
	tree_body.set_meta("tree_colliders", true)
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.28
	cyl.height = 4.2
	var chopped_idx: Dictionary = {}
	for tr_var in (rec.get("tree_records", []) as Array):
		var tr_d: Dictionary = tr_var
		if bool(tr_d.get("chopped", false)):
			chopped_idx[int(tr_d.get("collider_idx", -1))] = true
	var shapes: Array[CollisionShape3D] = []
	for i in t_cols.size():
		var cs := CollisionShape3D.new()
		cs.shape = cyl
		cs.position = t_cols[i]
		if chopped_idx.has(i):
			cs.disabled = true
		tree_body.add_child(cs)
		shapes.append(cs)
	props_root.add_child(tree_body)
	rec["tree_collider_shapes"] = shapes


func _remesh_loaded_chunk(coord: Vector2i, need_col: bool) -> void:
	if not _chunks.has(coord):
		return
	var res := _generate_and_mesh_chunk(coord, need_col)
	_commit_chunk_result(res)


func has_chunk_collision(cx: int, cz: int) -> bool:
	var c := Vector2i(cx, cz)
	if not _chunks.has(c):
		return false
	var rec: Dictionary = _chunks[c]
	if not bool(rec.get("has_collision", false)):
		return false
	var cs: CollisionShape3D = rec.get("col_shape", null) as CollisionShape3D
	return cs != null and is_instance_valid(cs) and cs.shape != null


func ensure_player_collision_ring(world_pos: Vector3, margin_m: float = 2.5) -> void:
	if not _initialized or generator == null:
		return
	var min_cx := int(floor((world_pos.x - margin_m) / float(CHUNK_SIZE)))
	var max_cx := int(floor((world_pos.x + margin_m) / float(CHUNK_SIZE)))
	var min_cz := int(floor((world_pos.z - margin_m) / float(CHUNK_SIZE)))
	var max_cz := int(floor((world_pos.z + margin_m) / float(CHUNK_SIZE)))
	for cz in range(min_cz, max_cz + 1):
		for cx in range(min_cx, max_cx + 1):
			if not has_chunk_collision(cx, cz):
				ensure_chunk_collision_sync(Vector2i(cx, cz))


func ensure_chunk_collision_sync(coord: Vector2i) -> void:
	if not _initialized or generator == null:
		return
	if not _chunks.has(coord):
		var res := _generate_and_mesh_chunk(coord, true)
		_commit_chunk_result(res)
		_attach_prop_colliders_if_missing(coord)
	else:
		var rec: Dictionary = _chunks[coord]
		var cs: CollisionShape3D = rec.get("col_shape", null) as CollisionShape3D
		if int(rec.get("lod_level", 0)) > 0:
			_remesh_loaded_chunk(coord, true)
			_attach_prop_colliders_if_missing(coord)
		elif not bool(rec.get("has_collision", false)) or cs == null or cs.shape == null:
			var faces: PackedVector3Array = rec.get("col_faces", PackedVector3Array())
			if not faces.is_empty() and cs != null:
				var shape := ConcavePolygonShape3D.new()
				shape.backface_collision = true
				shape.set_faces(faces)
				cs.shape = shape
				rec["has_collision"] = true
				rec["col_dirty"] = false
				_attach_tree_colliders_if_missing(coord)
				_attach_prop_colliders_if_missing(coord)
			else:
				_remesh_loaded_chunk(coord, true)
				_attach_prop_colliders_if_missing(coord)
		else:
			_attach_tree_colliders_if_missing(coord)
			_attach_prop_colliders_if_missing(coord)


func _find_nearest_tree_record(world_pos: Vector3, max_dist: float = 2.4) -> Dictionary:
	var cc := world_to_chunk(world_pos)
	var best_dist_sq := max_dist * max_dist
	var best_hit: Dictionary = {}
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := Vector2i(cc.x + dx, cc.y + dz)
			if not _chunks.has(c):
				continue
			var chunk_rec: Dictionary = _chunks[c]
			var recs: Array = chunk_rec.get("tree_records", [])
			for r in recs:
				if bool(r.get("chopped", false)):
					continue
				var wp: Vector3 = r["world_pos"]
				if absf(world_pos.y - wp.y) > 7.5:
					continue
				var ddx := world_pos.x - wp.x
				var ddz := world_pos.z - wp.z
				var d2 := ddx * ddx + ddz * ddz
				if d2 <= best_dist_sq:
					best_dist_sq = d2
					best_hit = {"chunk_rec": chunk_rec, "record": r}
	return best_hit


func get_nearest_tree_info(world_pos: Vector3, max_dist: float = 2.4) -> Dictionary:
	var hit := _find_nearest_tree_record(world_pos, max_dist)
	if hit.is_empty():
		return {"ok": false}
	var r: Dictionary = hit["record"]
	return {"ok": true, "species": str(r["species"]), "world_pos": r["world_pos"], "scale": r["scale"], "yaw": float(r["yaw"])}


func try_chop_tree_at(world_pos: Vector3, max_dist: float = 2.4) -> Dictionary:
	var hit := _find_nearest_tree_record(world_pos, max_dist)
	if hit.is_empty():
		return {"ok": false}
	var chunk_rec: Dictionary = hit["chunk_rec"]
	var r: Dictionary = hit["record"]
	r["chopped"] = true
	var obj_key := str(r.get("obj_key", DeltaStorage.object_key(r["world_pos"])))
	if delta_storage != null:
		delta_storage.mark_tree_chopped(obj_key)
	var sp := str(r["species"])
	var sp_idx := int(r["species_idx"])
	var tree_mmis: Dictionary = chunk_rec.get("tree_mmis", {})
	if tree_mmis.has(sp):
		var mmi: MultiMeshInstance3D = tree_mmis[sp]
		if mmi != null and is_instance_valid(mmi) and mmi.multimesh != null and sp_idx >= 0 and sp_idx < mmi.multimesh.instance_count:
			mmi.multimesh.set_instance_transform(sp_idx, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -500.0, 0.0)))
	var col_shapes: Array = chunk_rec.get("tree_collider_shapes", [])
	var c_idx := int(r["collider_idx"])
	if c_idx >= 0 and c_idx < col_shapes.size():
		var cs: CollisionShape3D = col_shapes[c_idx]
		if cs != null and is_instance_valid(cs):
			cs.disabled = true
	return {
		"ok": true,
		"world_pos": r["world_pos"],
		"species": sp,
		"scale": r["scale"],
		"yaw": float(r["yaw"])
	}


## Mehrstufiges Faellen einer spezifischen Baum-Instanz (inkl. Stumpf, Totholz, Wurzel, Futuro-Pylon).
func hit_tree_record(coord: Vector2i, r: Dictionary, tool_tier: String = "stein") -> Dictionary:
	var chunk_rec: Dictionary = _chunks.get(coord, {})
	if chunk_rec.is_empty() or r.is_empty():
		return {"ok": false, "hit": false, "felled": false}
	var sp := str(r["species"])
	var obj_key := str(r.get("obj_key", DeltaStorage.object_key(r["world_pos"])))
	var max_hits: int = HarvestDurabilityCatalogRef.get_rock_hits("futuro_pylon", tool_tier) if sp == "futuro_pylon" else HarvestDurabilityCatalogRef.get_tree_hits(sp, tool_tier)
	var cur_hits := (delta_storage.get_tree_damage(obj_key) if delta_storage != null else int(r.get("hits", 0))) + 1
	r["hits"] = cur_hits
	var label := str(HollowFoliage.TREE_LABELS.get(sp, sp))
	if cur_hits < max_hits:
		if delta_storage != null:
			delta_storage.set_tree_damage(obj_key, cur_hits)
		return {
			"ok": true,
			"hit": true,
			"felled": false,
			"hits": cur_hits,
			"max_hits": max_hits,
			"crack_stage": HarvestDurabilityCatalogRef.get_crack_stage(cur_hits, max_hits),
			"species": sp,
			"label": label,
			"obj_key": obj_key,
			"world_pos": r["world_pos"],
			"scale": r["scale"],
			"yaw": float(r["yaw"])
		}
	r["chopped"] = true
	if delta_storage != null:
		delta_storage.mark_tree_chopped(obj_key)
	var sp_idx := int(r["species_idx"])
	var tree_mmis: Dictionary = chunk_rec.get("tree_mmis", {})
	if tree_mmis.has(sp):
		var mmi: MultiMeshInstance3D = tree_mmis[sp]
		if mmi != null and is_instance_valid(mmi) and mmi.multimesh != null and sp_idx >= 0 and sp_idx < mmi.multimesh.instance_count:
			mmi.multimesh.set_instance_transform(sp_idx, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -500.0, 0.0)))
	var col_shapes: Array = chunk_rec.get("tree_collider_shapes", [])
	var c_idx := int(r["collider_idx"])
	if c_idx >= 0 and c_idx < col_shapes.size():
		var cs: CollisionShape3D = col_shapes[c_idx]
		if cs != null and is_instance_valid(cs):
			cs.disabled = true
	return {
		"ok": true,
		"hit": true,
		"felled": true,
		"hits": cur_hits,
		"max_hits": max_hits,
		"crack_stage": 3,
		"species": sp,
		"label": label,
		"obj_key": obj_key,
		"world_pos": r["world_pos"],
		"scale": r["scale"],
		"yaw": float(r["yaw"])
	}


## Mehrstufiges Faellen: KEIN Baum faellt nach 1 Treffer! Persistiert Kerben & Fortschritt in DeltaStorage.
func hit_tree_at(world_pos: Vector3, tool_tier: String = "stein", max_dist: float = 3.2) -> Dictionary:
	var hit := _find_nearest_tree_record(world_pos, max_dist)
	if hit.is_empty():
		return {"ok": false, "hit": false, "felled": false}
	var chunk_rec: Dictionary = hit["chunk_rec"]
	var r: Dictionary = hit["record"]
	var wp: Vector3 = r["world_pos"]
	var coord := world_to_chunk(wp)
	if not _chunks.has(coord):
		for k in _chunks.keys():
			if _chunks[k] == chunk_rec:
				coord = k
				break
	return hit_tree_record(coord, r, tool_tier)


## Mehrstufiger Fels-/Erzabbau mit Rissstufen 1..3 und Persistenz in DeltaStorage.
func hit_rock_at(obj_key: String, kind_id: String = "rock", tool_tier: String = "stein") -> Dictionary:
	var max_hits: int = HarvestDurabilityCatalogRef.get_rock_hits(kind_id, tool_tier)
	var cur_hits := (delta_storage.get_rock_damage(obj_key) if delta_storage != null else 0) + 1
	var stage: int = HarvestDurabilityCatalogRef.get_crack_stage(cur_hits, max_hits)
	if cur_hits < max_hits:
		if delta_storage != null:
			delta_storage.set_rock_damage(obj_key, cur_hits)
		return {"ok": true, "broken": false, "hits": cur_hits, "max_hits": max_hits, "crack_stage": stage}
	if delta_storage != null:
		delta_storage.mark_rock_broken(obj_key)
	return {"ok": true, "broken": true, "hits": cur_hits, "max_hits": max_hits, "crack_stage": 3}


func is_near_unbreakable_block(world_pos: Vector3, margin: float = 1.65) -> bool:
	var cc := world_to_chunk(world_pos)
	var m_sq := margin * margin
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var rec: Dictionary = _chunks.get(Vector2i(cc.x + dx, cc.y + dz), {})
			if rec.is_empty():
				continue
			for up in (rec.get("unbreakable_positions", []) as Array):
				if (up as Vector3).distance_squared_to(world_pos) <= m_sq:
					return true
	return false


static func _ray_point_hit_dist(ray_origin: Vector3, ray_dir: Vector3, point: Vector3, hit_radius: float, max_dist: float) -> float:
	var to_p := point - ray_origin
	var proj := to_p.dot(ray_dir)
	if proj < 0.0 or proj > max_dist:
		return -1.0
	var closest := ray_origin + ray_dir * proj
	if closest.distance_squared_to(point) <= hit_radius * hit_radius:
		return proj
	return -1.0


static func _ray_segment_hit_dist(ray_origin: Vector3, ray_dir: Vector3, seg_a: Vector3, seg_b: Vector3, hit_radius: float, max_dist: float) -> float:
	var v := seg_b - seg_a
	var w0 := ray_origin - seg_a
	var a := ray_dir.dot(ray_dir)
	var b := ray_dir.dot(v)
	var c := v.dot(v)
	var d := ray_dir.dot(w0)
	var e := v.dot(w0)
	var denom := a * c - b * b
	var s := 0.0
	if denom >= 0.00001:
		s = clampf((a * e - b * d) / denom, 0.0, 1.0)
	var t := clampf((b * s - d) / maxf(a, 0.00001), 0.0, max_dist)
	if c >= 0.00001:
		s = clampf((b * t + e) / c, 0.0, 1.0)
	var p_ray := ray_origin + ray_dir * t
	var p_seg := seg_a + v * s
	if p_ray.distance_squared_to(p_seg) <= hit_radius * hit_radius:
		return t
	return -1.0


## Trennung Erde/Boden vs. einzelne abbaubare Elemente (alle 8 Kategorien, ohne Dorfgebaeude):
## Erze, Kristalle, Schaetze, Unterwelt-POIs, Steine/Felsen, Buesche/Setzlinge,
## Baeume/Stuempfe/Totholz/Wurzeln/Futuro-Pylone sowie Bodenpflanzen inkl. Schilf.
func pick_element_along_ray(ray_origin: Vector3, ray_dir: Vector3, max_dist: float, terrain_dist: float) -> Dictionary:
	var rdir := ray_dir.normalized() if ray_dir.length_squared() > 0.0001 else Vector3.FORWARD
	var limit := minf(max_dist, terrain_dist + 0.65)
	var cc := world_to_chunk(ray_origin + rdir * minf(limit * 0.5, 4.0))
	var best := {"found": false}
	var best_score := 999999.0

	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var coord := Vector2i(cc.x + dx, cc.y + dz)
			if not _chunks.has(coord):
				continue
			var chunk_rec: Dictionary = _chunks[coord]

			# 1) Erzadern
			for o in (chunk_rec.get("ore_records", []) as Array):
				if bool(o.get("broken", false)):
					continue
				var wp: Vector3 = o["world_pos"]
				var d := _ray_point_hit_dist(ray_origin, rdir, wp + Vector3(0.0, 0.48, 0.0), 0.95, limit)
				if d >= 0.0:
					var score := d + 0.0
					if score < best_score:
						best_score = score
						best = {"found": true, "element_type": "ore", "label": str(o["label"]), "kind": str(o["ore_id"]), "obj_key": str(o["obj_key"]), "world_pos": wp, "chunk_coord": coord, "record": o}

			# 2) Hoehlen-Kristalle
			for cr in (chunk_rec.get("crystal_records", []) as Array):
				if bool(cr.get("broken", false)):
					continue
				var wp_c: Vector3 = cr["world_pos"]
				var dc := _ray_point_hit_dist(ray_origin, rdir, wp_c + Vector3(0.0, 0.48, 0.0), 0.90, limit)
				if dc >= 0.0:
					var score_c := dc + 0.05
					if score_c < best_score:
						best_score = score_c
						best = {"found": true, "element_type": "crystal", "label": str(cr["label"]), "kind": "kristall", "obj_key": str(cr["obj_key"]), "world_pos": wp_c, "chunk_coord": coord, "record": cr}

			# 3) Hoehlen-Schaetze
			for tr in (chunk_rec.get("treasure_records", []) as Array):
				if bool(tr.get("picked", false)):
					continue
				var wp_t: Vector3 = tr["world_pos"]
				var dt := _ray_point_hit_dist(ray_origin, rdir, wp_t, 0.78, limit)
				if dt >= 0.0:
					var score_t := dt + 0.02
					if score_t < best_score:
						best_score = score_t
						best = {"found": true, "element_type": "treasure", "label": str(tr["label"]), "kind": str(tr["treasure_id"]), "obj_key": str(tr["obj_key"]), "world_pos": wp_t, "chunk_coord": coord, "record": tr}

			# 4) Unterwelt-POIs (Teich-/Kammerkristalle, Schacht-Geroell, Feuerbaeume, Feuerpilze, Aschehuegel, Vorgorth-Rippen)
			for pr in (chunk_rec.get("poi_records", []) as Array):
				if bool(pr.get("broken", false)):
					continue
				var wp_p: Vector3 = pr["world_pos"]
				var ph := maxf(0.8, float(pr.get("height", 1.8)))
				var prad := maxf(0.60, float(pr.get("radius", 0.85)))
				var dp := _ray_segment_hit_dist(ray_origin, rdir, wp_p, wp_p + Vector3(0.0, ph, 0.0), prad, limit + 0.35)
				if dp >= 0.0:
					var score_p := dp + 0.22
					if score_p < best_score:
						best_score = score_p
						best = {"found": true, "element_type": "poi", "label": str(pr["label"]), "kind": str(pr["kind"]), "harvest_type": str(pr.get("harvest_type", "rock")), "obj_key": str(pr["obj_key"]), "world_pos": wp_p, "chunk_coord": coord, "record": pr}

			# 5) Einzelne Steine / Felsen (vertikales Kapselsegment gegen hohe Felsen)
			for rk in (chunk_rec.get("rock_records", []) as Array):
				if bool(rk.get("broken", false)):
					continue
				var wp_r: Vector3 = rk["world_pos"]
				var rad_r := maxf(0.58, float(rk.get("radius", 0.75)))
				var rh := maxf(0.65, float(rk.get("height", 1.1)))
				var dr := _ray_segment_hit_dist(ray_origin, rdir, wp_r, wp_r + Vector3(0.0, rh * 0.75, 0.0), rad_r, limit + 0.2)
				if dr >= 0.0:
					var score_r := dr + 0.35
					if score_r < best_score:
						best_score = score_r
						best = {"found": true, "element_type": "rock", "label": str(rk["name"]), "kind": str(rk.get("shape_key", "rock")), "obj_key": str(rk["obj_key"]), "world_pos": wp_r, "chunk_coord": coord, "record": rk}

			# 6) Buesche, Setzlinge & Strand-Kristallsaeulen
			for br in (chunk_rec.get("bush_records", []) as Array):
				if bool(br.get("picked", false)):
					continue
				var wp_b: Vector3 = br["world_pos"]
				var b_kind := str(br["kind"])
				var bh := 2.4 if b_kind == "crystal_spire_shore" else 1.25
				var db := _ray_segment_hit_dist(ray_origin, rdir, wp_b, wp_b + Vector3(0.0, bh, 0.0), 0.72, limit + 0.25)
				if db >= 0.0:
					var etype := "crystal" if b_kind == "crystal_spire_shore" else "bush"
					var score_b := db + (0.25 if etype == "crystal" else 0.65)
					if score_b < best_score:
						best_score = score_b
						best = {"found": true, "element_type": etype, "label": str(br["label"]), "kind": b_kind, "obj_key": str(br["obj_key"]), "world_pos": wp_b, "chunk_coord": coord, "record": br}

			# 7) Stehende Baeume, Stuempfe, Totholz, Wurzeln & Futuro-Pylone (Kapselsegment!)
			for trk in (chunk_rec.get("tree_records", []) as Array):
				if bool(trk.get("chopped", false)):
					continue
				var wp_tr: Vector3 = trk["world_pos"]
				var sp_tr := str(trk.get("species", "spruce"))
				var th := maxf(1.25, float(trk.get("height", 4.2)))
				var t_rad := 0.52 if (sp_tr == "stump" or sp_tr == "fallen_log" or sp_tr == "root_cluster") else 0.65
				var dtr := _ray_segment_hit_dist(ray_origin, rdir, wp_tr + Vector3(0.0, 0.45, 0.0), wp_tr + Vector3(0.0, 0.55 + th, 0.0), t_rad, limit + 0.35)
				if dtr >= 0.0:
					var score_tr := dtr + 0.42
					if score_tr < best_score:
						best_score = score_tr
						best = {"found": true, "element_type": "tree", "label": str(HollowFoliage.TREE_LABELS.get(sp_tr, sp_tr)), "kind": sp_tr, "obj_key": str(trk["obj_key"]), "world_pos": wp_tr, "chunk_coord": coord, "record": trk}

			# 8) Boden-Elemente (Blumen, Pilze, Treibholz, Schilf, Farn, Glas-Lotus, Asche, Gras)
			for gr in (chunk_rec.get("ground_records", []) as Array):
				if bool(gr.get("picked", false)):
					continue
				var wp_g: Vector3 = gr["world_pos"]
				var g_kind := str(gr["kind"])
				var dg := -1.0
				if g_kind == "reeds":
					dg = _ray_segment_hit_dist(ray_origin, rdir, wp_g, wp_g + Vector3(0.0, 1.35, 0.0), 0.55, limit + 0.25)
				else:
					dg = _ray_point_hit_dist(ray_origin, rdir, wp_g + Vector3(0.0, 0.20, 0.0), 0.56, limit + 0.25)
				if dg >= 0.0:
					var prio := float(gr.get("priority", 5))
					var score_g := dg + 0.8 + prio * 0.14
					if score_g < best_score:
						best_score = score_g
						best = {"found": true, "element_type": "ground", "label": str(gr["label"]), "kind": g_kind, "obj_key": str(gr["obj_key"]), "world_pos": wp_g, "chunk_coord": coord, "record": gr}
	return best


func hit_poi_element(coord: Vector2i, record: Dictionary, tool_tier: String = "stein") -> Dictionary:
	var obj_key := str(record.get("obj_key", ""))
	var kind := str(record.get("kind", "rock"))
	var htype := str(record.get("harvest_type", "rock"))
	var max_hits := HarvestDurabilityCatalogRef.get_tree_hits(kind, tool_tier) if htype == "tree" else HarvestDurabilityCatalogRef.get_rock_hits(kind, tool_tier)
	var cur_hits := (delta_storage.get_rock_damage(obj_key) if delta_storage != null else int(record.get("hits", 0))) + 1
	record["hits"] = cur_hits
	var stage := HarvestDurabilityCatalogRef.get_crack_stage(cur_hits, max_hits)
	if cur_hits < max_hits:
		if delta_storage != null:
			delta_storage.set_rock_damage(obj_key, cur_hits)
		return {
			"ok": true, "broken": false, "hits": cur_hits, "max_hits": max_hits,
			"crack_stage": stage, "label": str(record.get("label", kind)), "drops": []
		}
	record["broken"] = true
	if delta_storage != null:
		delta_storage.mark_rock_broken(obj_key)
	for mn in (record.get("mesh_nodes", []) as Array):
		if mn != null and is_instance_valid(mn):
			(mn as Node).queue_free()
	var col_n = record.get("col_node", null)
	if col_n != null and is_instance_valid(col_n):
		(col_n as Node).queue_free()
	return {
		"ok": true, "broken": true, "hits": cur_hits, "max_hits": max_hits,
		"crack_stage": 3, "label": str(record.get("label", kind)), "drops": record.get("drops", []),
		"chunk_coord": coord
	}


func _hide_mmi_instance(mmi: MultiMeshInstance3D, idx: int) -> void:
	if mmi != null and is_instance_valid(mmi) and mmi.multimesh != null and idx >= 0 and idx < mmi.multimesh.instance_count:
		mmi.multimesh.set_instance_transform(idx, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -500.0, 0.0)))


static func get_ground_drop_items(kind: String) -> Array:
	match kind:
		"daisy", "rose", "bluebell", "dandelion", "lavender", "poppy", "wildflower":
			return [{"id": "blume", "count": 1}, {"id": "heilkraeuter", "count": 1}]
		"dead_rose":
			return [{"id": "blume", "count": 1}, {"id": "fasern", "count": 1}]
		"crystal_blossom", "glass_lotus":
			return [{"id": "glas_splitter", "count": 2}, {"id": "kristall", "count": 1}]
		"mushroom_cluster":
			return [{"id": "pilz", "count": 2}]
		"ash_mound":
			return [{"id": "asche", "count": 2}]
		"driftwood", "twigs":
			return [{"id": "stock", "count": 2}]
		"bush":
			return [{"id": "beeren", "count": 2}, {"id": "fasern", "count": 2}, {"id": "stock", "count": 1}]
		"sapling":
			return [{"id": "stock", "count": 2}, {"id": "fasern", "count": 1}]
		"cactus_saguaro", "cactus_barrel", "cactus_prickly":
			return [{"id": "kaktusfrucht", "count": 2}, {"id": "fasern", "count": 1}]
		"dry_bush_desert", "tumbleweed":
			return [{"id": "stock", "count": 2}, {"id": "fasern", "count": 2}]
		"reeds", "fern", "moss_patch", "fallen_leaves", "dry_shrub", "grass_tuft":
			return [{"id": "fasern", "count": 1}]
		_:
			return [{"id": "fasern", "count": 1}]


## Baut GENAU diesen einen Stein/Fels ab (OHNE Erdloch!), nutzt HarvestDurabilityCatalog (>= 2 Treffer!).
func hit_rock_record(coord: Vector2i, record: Dictionary, tool_tier: String = "stein") -> Dictionary:
	var obj_key := str(record.get("obj_key", ""))
	var kind := str(record.get("shape_key", "rock"))
	var res := hit_rock_at(obj_key, "rock", tool_tier)
	res["label"] = str(record.get("name", "Fels"))
	res["drops"] = []
	if bool(res.get("broken", false)):
		record["broken"] = true
		var chunk_rec: Dictionary = _chunks.get(coord, {})
		if not chunk_rec.is_empty():
			_disable_prop_collider(chunk_rec, obj_key)
			var idx := int(record.get("inst_idx", -1))
			if bool(record.get("legacy", false)):
				var lmmis: Dictionary = chunk_rec.get("legacy_rock_mmis", {})
				if lmmis.has(kind):
					_hide_mmi_instance(lmmis[kind], idx)
			else:
				var rmmis: Dictionary = chunk_rec.get("rock_mmis", {})
				if rmmis.has(kind):
					_hide_mmi_instance(rmmis[kind], idx)
		var drops: Array = [{"id": "stein", "count": 2}]
		if absi(obj_key.hash()) % 3 == 0:
			drops.append({"id": "feuerstein", "count": 1})
		res["drops"] = drops
	return res


## Baut GENAU eine Erzader / Kristall / Hoehlenschatz ab (OHNE Erdloch!).
func hit_ore_or_crystal(coord: Vector2i, record: Dictionary, element_type: String, tool_tier: String = "stein") -> Dictionary:
	var obj_key := str(record.get("obj_key", ""))
	var chunk_rec: Dictionary = _chunks.get(coord, {})
	if element_type == "treasure":
		record["picked"] = true
		if delta_storage != null:
			delta_storage.mark_prop_picked(obj_key)
		var tnode: Node = record.get("mesh_node", null)
		if tnode != null and is_instance_valid(tnode):
			tnode.queue_free()
		return {
			"ok": true, "broken": true, "hits": 1, "max_hits": 1,
			"label": str(record.get("label", "Schatz")),
			"drops": [{"id": "gold", "count": 2}, {"id": "kristall", "count": 1}]
		}

	var kind_id := str(record.get("ore_id", record.get("kind", "kristall")))
	if kind_id == "crystal_spire_shore":
		kind_id = "kristall"
	var res := hit_rock_at(obj_key, kind_id, tool_tier)
	res["label"] = str(record.get("label", kind_id))
	res["drops"] = []
	if bool(res.get("broken", false)):
		record["broken"] = true
		record["picked"] = true
		_disable_prop_collider(chunk_rec, obj_key)
		if element_type == "ore":
			var onode: Node = record.get("mesh_node", null)
			if onode != null and is_instance_valid(onode):
				onode.queue_free()
		else:
			if not chunk_rec.is_empty():
				if str(record.get("mmi_group", "")) == "tree":
					var tmmis: Dictionary = chunk_rec.get("tree_mmis", {})
					if tmmis.has("crystal_spire_shore"):
						_hide_mmi_instance(tmmis["crystal_spire_shore"], int(record.get("inst_idx", -1)))
				else:
					var c_mmi: MultiMeshInstance3D = chunk_rec.get("crystal_mmi", null)
					_hide_mmi_instance(c_mmi, int(record.get("inst_idx", -1)))
		var drop_id := kind_id if ItemCatalog.has_item(kind_id) else "kristall"
		res["drops"] = [{"id": drop_id, "count": 2}]
	return res


## Pflueckt / erntet GENAU eine Blume, Pilz, Treibholz, Glas-Lotus, Busch oder Setzling (OHNE Erdloch!).
func pick_ground_element(coord: Vector2i, record: Dictionary, tool_tier: String = "hand") -> Dictionary:
	var obj_key := str(record.get("obj_key", ""))
	var kind := str(record.get("kind", "grass_tuft"))
	var lbl := str(record.get("label", kind))
	var chunk_rec: Dictionary = _chunks.get(coord, {})
	if kind == "bush" or kind == "sapling":
		var max_h: int = HarvestDurabilityCatalogRef.get_tree_hits(kind, tool_tier)
		var cur_h := (delta_storage.get_tree_damage(obj_key) if delta_storage != null else int(record.get("hits", 0))) + 1
		record["hits"] = cur_h
		if cur_h < max_h:
			if delta_storage != null:
				delta_storage.set_tree_damage(obj_key, cur_h)
			return {"ok": true, "picked": false, "hits": cur_h, "max_hits": max_h, "label": lbl, "drops": []}
	record["picked"] = true
	if delta_storage != null:
		delta_storage.mark_prop_picked(obj_key)
	_disable_prop_collider(chunk_rec, obj_key)
	if not chunk_rec.is_empty():
		var idx := int(record.get("inst_idx", -1))
		if str(record.get("mmi_group", "ground")) == "tree":
			var tmmis: Dictionary = chunk_rec.get("tree_mmis", {})
			if tmmis.has(kind):
				_hide_mmi_instance(tmmis[kind], idx)
		else:
			var gmmis: Dictionary = chunk_rec.get("ground_mmis", {})
			if gmmis.has(kind):
				_hide_mmi_instance(gmmis[kind], idx)
	return {"ok": true, "picked": true, "hits": 1, "max_hits": 1, "label": lbl, "drops": get_ground_drop_items(kind)}


func get_loaded_min_radius_meters() -> float:
	if not _initialized:
		return float(target_render_distance) * float(CHUNK_SIZE)
	if not _min_radius_dirty:
		return _cached_min_radius_m
	var now_ms := Time.get_ticks_msec()
	if _last_min_radius_calc_ms > 0 and (now_ms - _last_min_radius_calc_ms) < 200:
		return _cached_min_radius_m
	_last_min_radius_calc_ms = now_ms
	var max_full_ring := 0
	for r in range(1, target_render_distance + 1):
		var ring_ok := true
		var r_sq := r * r
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > r_sq or d2 <= (r - 1) * (r - 1):
					continue
				if not _chunks.has(Vector2i(_last_player_chunk.x + dx, _last_player_chunk.y + dz)):
					ring_ok = false
					break
			if not ring_ok:
				break
		if ring_ok:
			max_full_ring = r
		else:
			break
	_cached_min_radius_m = maxf(float(CHUNK_SIZE), float(max_full_ring) * float(CHUNK_SIZE))
	_min_radius_dirty = false
	return _cached_min_radius_m


func get_surface_height_world(wx: float, wz: float) -> float:
	if generator == null:
		return float(TerrainGenerator.SEA_LEVEL)
	var ix := int(floor(wx))
	var iz := int(floor(wz))
	var tx := wx - float(ix)
	var tz := wz - float(iz)
	var cx := int(floor(float(ix) / float(CHUNK_SIZE)))
	var cz := int(floor(float(iz) / float(CHUNK_SIZE)))
	var rec: Dictionary = _chunks.get(Vector2i(cx, cz), {})
	if not rec.is_empty():
		var h_arr: PackedFloat32Array = rec.get("heights", PackedFloat32Array())
		if h_arr.size() == 324:
			var lx := posmod(ix, CHUNK_SIZE)
			var lz := posmod(iz, CHUNK_SIZE)
			var row0 := (lz + 1) * 18 + (lx + 1)
			var h00_f := h_arr[row0]
			var h10_f := h_arr[row0 + 1]
			var h01_f := h_arr[row0 + 18]
			var h11_f := h_arr[row0 + 19]
			var h_fast := lerpf(lerpf(h00_f, h10_f, tx), lerpf(h01_f, h11_f, tx), tz)
			return clampf(h_fast, 12.0, 244.0)
	var h00 := generator.sample_surface_height_fast(float(ix), float(iz))
	var h10 := generator.sample_surface_height_fast(float(ix + 1), float(iz))
	var h01 := generator.sample_surface_height_fast(float(ix), float(iz + 1))
	var h11 := generator.sample_surface_height_fast(float(ix + 1), float(iz + 1))
	if delta_storage != null:
		h00 += delta_storage.get_height_delta(ix, iz)
		h10 += delta_storage.get_height_delta(ix + 1, iz)
		h01 += delta_storage.get_height_delta(ix, iz + 1)
		h11 += delta_storage.get_height_delta(ix + 1, iz + 1)
	var h := lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)
	return clampf(h, 12.0, 244.0)


func has_carved_voxel_near(world_pos: Vector3) -> bool:
	if delta_storage == null:
		return false
	var bx := int(floor(world_pos.x))
	var by := int(floor(world_pos.y))
	var bz := int(floor(world_pos.z))
	for dy in range(-1, 2):
		var wy := by + dy
		if wy < TerrainGenerator.WORLD_MIN_Y or wy >= CHUNK_HEIGHT:
			continue
		for dz in range(-1, 2):
			var wz := bz + dz
			var cz := int(floor(float(wz) / float(CHUNK_SIZE)))
			var lz := posmod(wz, CHUNK_SIZE)
			for dx in range(-1, 2):
				var wx := bx + dx
				var cx := int(floor(float(wx) / float(CHUNK_SIZE)))
				if not delta_storage.has_chunk_deltas(cx, cz):
					continue
				var lx := posmod(wx, CHUNK_SIZE)
				var l_idx := TerrainGenerator.local_index(lx, wy, lz)
				if delta_storage.get_block_delta(cx, cz, l_idx) == BlockRegistry.AIR:
					return true
	return false


func sample_density_world(world_pos: Vector3) -> float:
	if generator == null:
		return -1.0
	var wx := int(floor(world_pos.x))
	var wy := int(floor(world_pos.y))
	var wz := int(floor(world_pos.z))
	if wy <= int(TerrainGenerator.WORLD_BEDROCK_Y):
		return 10.0
	if wy >= CHUNK_HEIGHT - 2:
		return -10.0
	if delta_storage != null:
		var cx := int(floor(float(wx) / float(CHUNK_SIZE)))
		var cz := int(floor(float(wz) / float(CHUNK_SIZE)))
		var lx := posmod(wx, CHUNK_SIZE)
		var lz := posmod(wz, CHUNK_SIZE)
		var l_idx := TerrainGenerator.local_index(lx, wy, lz)
		var d := delta_storage.get_block_delta(cx, cz, l_idx)
		if d >= 0:
			return -2.2 if d == BlockRegistry.AIR else 2.2
	var sy := get_surface_height_world(world_pos.x, world_pos.z)
	return generator.sample_density_with_surface(world_pos.x, world_pos.y, world_pos.z, sy)


func _on_settings_changed() -> void:
	if override_render_distance > 0:
		return
	var ss := get_node_or_null("/root/SettingsStore")
	if ss == null:
		return
	var next_r := int(ss.render_distance_chunks)
	if next_r != target_render_distance:
		target_render_distance = next_r
		_apply_prop_visibility_to_loaded_chunks()
		_mask_dirty = true
		if _initialized:
			if paused:
				_refresh_needed_on_unpause = true
			else:
				_refresh_chunk_targets(_last_player_chunk)


func set_water_level_offset(offset: float) -> void:
	water_level_offset = offset
	HollowMaterials.set_water_level(float(TerrainGenerator.SEA_LEVEL) + offset)
	for rec in _chunks.values():
		var wmi: MeshInstance3D = rec.get("water_mi", null)
		if wmi != null and is_instance_valid(wmi):
			wmi.position.y = offset
	for reg in _region_batches.values():
		var rwmi: MeshInstance3D = reg.get("water_mi", null) as MeshInstance3D
		if rwmi != null and is_instance_valid(rwmi):
			rwmi.position.y = offset


static func world_to_chunk(pos: Vector3) -> Vector2i:
	return Vector2i(int(floor(pos.x / float(CHUNK_SIZE))), int(floor(pos.z / float(CHUNK_SIZE))))


func is_chunk_ready(cx: int, cz: int) -> bool:
	return _chunks.has(Vector2i(cx, cz))


func get_loaded_chunk_count() -> int:
	return _chunks.size()


func get_pending_count() -> int:
	return _pending_queue.size() + _inflight_tasks.size()


func get_block_world(wx: int, wy: int, wz: int) -> int:
	if wy <= int(TerrainGenerator.WORLD_BEDROCK_Y):
		return BlockRegistry.BEDROCK
	if wy >= CHUNK_HEIGHT:
		return BlockRegistry.AIR
	var cx := int(floor(float(wx) / float(CHUNK_SIZE)))
	var cz := int(floor(float(wz) / float(CHUNK_SIZE)))
	var lx := posmod(wx, CHUNK_SIZE)
	var lz := posmod(wz, CHUNK_SIZE)
	var l_idx := TerrainGenerator.local_index(lx, wy, lz)
	if delta_storage != null:
		var d := delta_storage.get_block_delta(cx, cz, l_idx)
		if d >= 0:
			return d
	if generator != null:
		var dens := generator.sample_density(float(wx), float(wy), float(wz))
		return BlockRegistry.STONE if dens >= 0.0 else BlockRegistry.AIR
	return BlockRegistry.AIR


func check_carve_permission(world_pos: Vector3) -> Dictionary:
	if generator == null:
		return {"allowed": false, "reason": "Weltgenerator nicht bereit."}
	if is_near_unbreakable_block(world_pos, 1.85):
		return {"allowed": false, "reason": "Unzerstörbarer Vorgrath-Monolith — nur ein Superboss kann dieses Siegel brechen."}
	return generator.can_carve_at(world_pos.x, world_pos.y, world_pos.z)


static func terrain_damage_key(world_pos: Vector3) -> String:
	return "td_%d_%d_%d" % [
		int(floor(world_pos.x / 1.5)),
		int(floor(world_pos.y / 1.5)),
		int(floor(world_pos.z / 1.5)),
	]


func get_terrain_damage_progress(world_pos: Vector3, tool_tier: String = "stein") -> Dictionary:
	if generator == null:
		return {"allowed": false, "reason": "Weltgenerator nicht bereit.", "hits": 0, "max_hits": 1, "layer_label": "Erdschicht", "crack_stage": 0}
	var req := generator.get_dig_hits_required(world_pos.x, world_pos.y, world_pos.z, tool_tier)
	var max_hits := int(req.get("hits", 1))
	var layer_lbl := str(req.get("layer_label", "Erdschicht"))
	var key := terrain_damage_key(world_pos)
	var saved_hits := delta_storage.get_terrain_damage(key) if delta_storage != null else 0
	var stage: int = HarvestDurabilityCatalogRef.get_crack_stage(saved_hits, max_hits)
	return {
		"allowed": true,
		"reason": "",
		"hits": saved_hits,
		"max_hits": max_hits,
		"layer_label": layer_lbl,
		"key": key,
		"crack_stage": stage,
	}


func hit_terrain_at(world_pos: Vector3, tool_tier: String = "stein", surface_pos: Vector3 = Vector3.INF, surface_normal: Vector3 = Vector3.UP) -> Dictionary:
	var perm := check_carve_permission(world_pos)
	if not bool(perm.get("allowed", false)):
		return {"allowed": false, "reason": str(perm.get("reason", "")), "broken": false, "hits": 0, "max_hits": 1, "layer_label": "Gestein", "crack_stage": 0}
	var req := generator.get_dig_hits_required(world_pos.x, world_pos.y, world_pos.z, tool_tier)
	var max_hits := int(req.get("hits", 1))
	var layer_lbl := str(req.get("layer_label", "Erdschicht"))
	var key := terrain_damage_key(world_pos)
	var cur_hits := (delta_storage.get_terrain_damage(key) if delta_storage != null else 0) + 1
	var eff_pos := world_pos if not surface_pos.is_finite() else surface_pos
	var eff_n := surface_normal.normalized() if surface_normal.length_squared() > 0.001 else Vector3.UP
	if cur_hits >= max_hits:
		if delta_storage != null:
			delta_storage.set_terrain_damage(key, 0)
		clear_terrain_crack_visual(key)
		return {"allowed": true, "reason": "", "broken": true, "hits": max_hits, "max_hits": max_hits, "layer_label": layer_lbl, "crack_stage": 3}
	if delta_storage != null:
		delta_storage.set_terrain_damage(key, cur_hits)
	var stage: int = HarvestDurabilityCatalogRef.get_crack_stage(cur_hits, max_hits)
	set_terrain_crack_visual(key, eff_pos, eff_n, stage)
	return {"allowed": true, "reason": "", "broken": false, "hits": cur_hits, "max_hits": max_hits, "layer_label": layer_lbl, "crack_stage": stage}


static func _draw_crack_segment(img: Image, p0: Vector2, p1: Vector2, half_width: float, dark_col: Color, rim_col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seg := p1 - p0
	var length := seg.length()
	if length < 0.5:
		return
	var steps := maxi(2, int(ceil(length * 1.4)))
	var perp := Vector2(-seg.y, seg.x) / length
	var ri := int(ceil(half_width + 2.0))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var jitter := sin(t * TAU * 2.5 + p0.x * 0.13) * (half_width * 0.45)
		var pt := p0.lerp(p1, t) + perp * jitter
		var cx := int(round(pt.x))
		var cy := int(round(pt.y))
		var cur_hw := half_width * (1.0 - t * 0.35)
		for oy in range(-ri, ri + 1):
			var py := cy + oy
			if py < 0 or py >= h:
				continue
			for ox in range(-ri, ri + 1):
				var px := cx + ox
				if px < 0 or px >= w:
					continue
				var d := sqrt(float(ox * ox + oy * oy))
				if d <= cur_hw:
					var old_c := img.get_pixel(px, py)
					var a := clampf(dark_col.a * (1.0 - (d / maxf(cur_hw, 0.01)) * 0.22), 0.0, 1.0)
					if a > old_c.a:
						img.set_pixel(px, py, Color(dark_col.r, dark_col.g, dark_col.b, a))
				elif d <= cur_hw + 1.8:
					var old_r := img.get_pixel(px, py)
					var ra := clampf(rim_col.a * (1.0 - (d - cur_hw) / 1.8), 0.0, 1.0)
					if ra > old_r.a * 0.9 and old_r.a < 0.45:
						img.set_pixel(px, py, Color(rim_col.r, rim_col.g, rim_col.b, maxf(old_r.a, ra)))


static func get_terrain_crack_texture(stage: int) -> ImageTexture:
	var s := clampi(stage, 1, 3)
	if _terrain_crack_textures.has(s):
		return _terrain_crack_textures[s] as ImageTexture
	const SZ := 256
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := Vector2(128.0, 128.0)
	var dark_col := Color(0.04, 0.04, 0.06, 0.86 if s == 1 else (0.93 if s == 2 else 0.98))
	var rim_col := Color(0.82, 0.88, 0.95, 0.48 if s == 1 else (0.62 if s == 2 else 0.78))
	# Impact core shadow (grows per crack stage)
	var core_r := 11.0 + float(s) * 8.5
	for py in range(int(center.y - core_r - 3), int(center.y + core_r + 4)):
		for px in range(int(center.x - core_r - 3), int(center.x + core_r + 4)):
			var d := Vector2(float(px), float(py)).distance_to(center)
			if d <= core_r:
				var fall := clampf(1.0 - d / core_r, 0.0, 1.0)
				img.set_pixel(px, py, Color(0.05, 0.04, 0.05, fall * (0.45 + float(s) * 0.14)))
	var num_rays := 5 if s == 1 else (9 if s == 2 else 13)
	var base_len := 52.0 if s == 1 else (82.0 if s == 2 else 112.0)
	var base_w := 2.4 if s == 1 else (3.3 if s == 2 else 4.3)
	var ring_pts: Array[Vector2] = []
	for i in range(num_rays):
		var ang := TAU * float(i) / float(num_rays) + sin(float(i) * 3.17 + float(s)) * 0.24
		var ray_len := base_len * (0.76 + 0.28 * absf(sin(float(i) * 2.13 + float(s) * 1.3)))
		var mid_t := 0.48 + 0.12 * cos(float(i) * 1.9)
		var mid_ang := ang + sin(float(i) * 4.3 + float(s)) * 0.22
		var p_mid := center + Vector2(cos(mid_ang), sin(mid_ang)) * (ray_len * mid_t)
		var p_end := center + Vector2(cos(ang), sin(ang)) * ray_len
		_draw_crack_segment(img, center, p_mid, base_w, dark_col, rim_col)
		_draw_crack_segment(img, p_mid, p_end, base_w * 0.72, dark_col, rim_col)
		ring_pts.append(p_mid)
		if s >= 2:
			var b_ang := mid_ang + (0.58 if (i % 2 == 0) else -0.62)
			var p_branch := p_mid + Vector2(cos(b_ang), sin(b_ang)) * (ray_len * (0.36 if s == 2 else 0.48))
			_draw_crack_segment(img, p_mid, p_branch, base_w * 0.62, dark_col, rim_col)
	# Cross-fracture spiderweb ring on stage 2 & 3
	if s >= 2 and ring_pts.size() >= 4:
		var stride := 2 if s == 2 else 1
		for i in range(0, ring_pts.size(), stride):
			var p_a := ring_pts[i]
			var p_b := ring_pts[(i + 1) % ring_pts.size()]
			_draw_crack_segment(img, p_a, p_b, base_w * (0.48 if s == 2 else 0.65), dark_col, rim_col)
	var tex := ImageTexture.create_from_image(img)
	_terrain_crack_textures[s] = tex
	return tex


func set_terrain_crack_visual(key: String, world_pos: Vector3, surface_normal: Vector3, stage: int) -> void:
	var s := clampi(stage, 0, 3)
	if s <= 0:
		clear_terrain_crack_visual(key)
		return
	if _terrain_crack_root == null or not is_instance_valid(_terrain_crack_root):
		_terrain_crack_root = Node3D.new()
		_terrain_crack_root.name = "TerrainCrackRoot"
		add_child(_terrain_crack_root)
	var n := surface_normal.normalized() if surface_normal.length_squared() > 0.001 else Vector3.UP
	var ref_up := Vector3.UP if absf(n.y) < 0.92 else Vector3.RIGHT
	var right := ref_up.cross(n).normalized()
	var fwd := n.cross(right).normalized()
	var orient := Basis(right, n, fwd)
	var sz := 1.25 + float(s) * 0.30
	var tex := get_terrain_crack_texture(s)
	var holder: Node3D = null
	if _terrain_crack_nodes.has(key):
		var rec: Dictionary = _terrain_crack_nodes[key]
		var existing: Node3D = rec.get("node", null)
		if existing != null and is_instance_valid(existing):
			holder = existing
	if holder == null:
		holder = Node3D.new()
		holder.name = "Crack_%s" % key
		var decal := Decal.new()
		decal.name = "CrackDecal"
		decal.albedo_mix = 1.0
		decal.upper_fade = 0.25
		decal.lower_fade = 0.25
		decal.normal_fade = 0.45
		holder.add_child(decal)
		# Subtle surface-aligned fracture web overlay so cracks pop clearly at every camera angle
		if _terrain_crack_quad_mesh == null:
			_terrain_crack_quad_mesh = QuadMesh.new()
			_terrain_crack_quad_mesh.size = Vector2(1.0, 1.0)
			_terrain_crack_quad_mesh.orientation = PlaneMesh.FACE_Y
		var overlay := MeshInstance3D.new()
		overlay.name = "CrackOverlay"
		overlay.mesh = _terrain_crack_quad_mesh
		overlay.position = Vector3(0.0, 0.04, 0.0)
		overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var smat := StandardMaterial3D.new()
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		smat.render_priority = 2
		smat.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
		overlay.material_override = smat
		holder.add_child(overlay)
		_terrain_crack_root.add_child(holder)
	holder.global_transform = Transform3D(orient, world_pos)
	var dec: Decal = holder.get_node_or_null("CrackDecal") as Decal
	if dec != null:
		dec.size = Vector3(sz, 1.35, sz)
		dec.texture_albedo = tex
	var ov: MeshInstance3D = holder.get_node_or_null("CrackOverlay") as MeshInstance3D
	if ov != null:
		ov.scale = Vector3(sz * 0.92, 1.0, sz * 0.92)
		var ov_mat := ov.material_override as StandardMaterial3D
		if ov_mat != null:
			ov_mat.albedo_texture = tex
	_terrain_crack_nodes[key] = {
		"node": holder,
		"stage": s,
		"world_pos": world_pos,
		"normal": n,
	}


func ensure_terrain_crack_visual(key: String, world_pos: Vector3, surface_normal: Vector3, stage: int) -> void:
	var s := clampi(stage, 0, 3)
	if s <= 0:
		return
	if _terrain_crack_nodes.has(key):
		var rec: Dictionary = _terrain_crack_nodes[key]
		if int(rec.get("stage", 0)) == s and rec.get("node", null) != null and is_instance_valid(rec["node"]):
			return
	set_terrain_crack_visual(key, world_pos, surface_normal, s)


func clear_terrain_crack_visual(key: String) -> void:
	if not _terrain_crack_nodes.has(key):
		return
	var rec: Dictionary = _terrain_crack_nodes[key]
	var n: Node3D = rec.get("node", null)
	if n != null and is_instance_valid(n):
		n.queue_free()
	_terrain_crack_nodes.erase(key)


func clear_terrain_cracks_near(world_pos: Vector3, radius: float = 2.6) -> void:
	var r_sq := radius * radius
	var to_remove: Array[String] = []
	for k in _terrain_crack_nodes.keys():
		var rec: Dictionary = _terrain_crack_nodes[k]
		var wp: Vector3 = rec.get("world_pos", Vector3.ZERO)
		if wp.distance_squared_to(world_pos) <= r_sq:
			to_remove.append(str(k))
	for k in to_remove:
		clear_terrain_crack_visual(k)


func get_active_terrain_crack_count() -> int:
	return _terrain_crack_nodes.size()


func get_terrain_crack_stage(key: String) -> int:
	if not _terrain_crack_nodes.has(key):
		return 0
	return int((_terrain_crack_nodes[key] as Dictionary).get("stage", 0))


static func _add_octa_prism(st: SurfaceTool, y0: float, y1: float, r0: float, r1: float, sides: int = 8) -> void:
	for i in range(sides):
		var a0 := TAU * float(i) / float(sides) + PI / float(sides)
		var a1 := TAU * float((i + 1) % sides) / float(sides) + PI / float(sides)
		var b0 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
		var b1 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
		var t0 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
		var t1 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
		st.add_vertex(b0); st.add_vertex(b1); st.add_vertex(t1)
		st.add_vertex(b0); st.add_vertex(t1); st.add_vertex(t0)
	var top_c := Vector3(0.0, y1, 0.0)
	var bot_c := Vector3(0.0, y0, 0.0)
	for i in range(sides):
		var a0 := TAU * float(i) / float(sides) + PI / float(sides)
		var a1 := TAU * float((i + 1) % sides) / float(sides) + PI / float(sides)
		var t0 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
		var t1 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
		st.add_vertex(top_c); st.add_vertex(t0); st.add_vertex(t1)
		var b0 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
		var b1 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
		st.add_vertex(bot_c); st.add_vertex(b1); st.add_vertex(b0)


static func _ensure_vorgrath_monolith_meshes() -> void:
	if _vorgrath_meshes_built:
		return
	_vorgrath_meshes_built = true
	# 1) Stepped dark basalt pedestal (2 chamfered octagonal tiers)
	var st_ped := SurfaceTool.new()
	st_ped.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_octa_prism(st_ped, -0.45, 0.12, 1.24, 1.12, 8)
	_add_octa_prism(st_ped, 0.12, 0.44, 0.98, 0.86, 8)
	st_ped.index()
	st_ped.generate_normals()
	_vorgrath_pedestal_mesh = st_ped.commit()

	# 2) Tapered carved obsidian obelisk + sharp pyramid cap
	var st_ob := SurfaceTool.new()
	st_ob.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_octa_prism(st_ob, 0.38, 2.58, 0.74, 0.44, 8)
	_add_octa_prism(st_ob, 2.58, 3.06, 0.44, 0.03, 8)
	st_ob.index()
	st_ob.generate_normals()
	_vorgrath_obelisk_mesh = st_ob.commit()

	# 3) Recessed/embossed Umbrakar-Blue glowing rune rings + 4 vertical seal pillars
	var st_run := SurfaceTool.new()
	st_run.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band_cfg in [[0.86, 0.95, 0.695], [1.46, 1.56, 0.615], [2.06, 2.15, 0.535]]:
		_add_octa_prism(st_run, float(band_cfg[0]), float(band_cfg[1]), float(band_cfg[2]), float(band_cfg[2]) - 0.012, 8)
	for ci in range(4):
		var ang := TAU * float(ci) / 4.0
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-dir.z, 0.0, dir.x) * 0.055
		var p_b0 := dir * 0.725 + Vector3(0.0, 0.50, 0.0) - side
		var p_b1 := dir * 0.725 + Vector3(0.0, 0.50, 0.0) + side
		var p_t0 := dir * 0.468 + Vector3(0.0, 2.46, 0.0) - side * 0.75
		var p_t1 := dir * 0.468 + Vector3(0.0, 2.46, 0.0) + side * 0.75
		st_run.add_vertex(p_b0); st_run.add_vertex(p_b1); st_run.add_vertex(p_t1)
		st_run.add_vertex(p_b0); st_run.add_vertex(p_t1); st_run.add_vertex(p_t0)
	st_run.index()
	st_run.generate_normals()
	_vorgrath_runes_mesh = st_run.commit()

	# 4) Hovering arcane Vorgrath Seal Crystal above apex
	var st_cr := SurfaceTool.new()
	st_cr.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_octa_prism(st_cr, 3.18, 3.44, 0.01, 0.22, 6)
	_add_octa_prism(st_cr, 3.44, 3.74, 0.22, 0.01, 6)
	st_cr.index()
	st_cr.generate_normals()
	_vorgrath_crystal_mesh = st_cr.commit()


static func build_vorgrath_monolith_node() -> Node3D:
	_ensure_vorgrath_monolith_meshes()
	var root := Node3D.new()
	root.name = "VorgrathRunenMonolith"
	root.set_meta("vorgrath_monolith", true)

	var mat_ped := HollowMaterials.get_cached_standard_material(
		"vorgrath_monolith_pedestal", Color(0.09, 0.11, 0.15), 0.84, 0.18
	)
	var mat_ob := HollowMaterials.get_cached_standard_material(
		"vorgrath_monolith_obsidian", Color(0.05, 0.07, 0.11), 0.24, 0.48, Color(0.08, 0.16, 0.30), 0.18
	)
	var mat_runes := HollowMaterials.get_cached_standard_material(
		"vorgrath_monolith_runes", Color(0.18, 0.56, 0.96), 0.18, 0.35, Color(0.18, 0.58, 1.0), 2.45
	)
	var mat_crys := HollowMaterials.get_cached_standard_material(
		"vorgrath_monolith_crystal", Color(0.42, 0.32, 0.96), 0.12, 0.25, Color(0.36, 0.44, 1.0), 2.85
	)

	var ped_mi := MeshInstance3D.new()
	ped_mi.name = "Pedestal"
	ped_mi.mesh = _vorgrath_pedestal_mesh
	ped_mi.material_override = mat_ped
	root.add_child(ped_mi)

	var ob_mi := MeshInstance3D.new()
	ob_mi.name = "ObsidianObelisk"
	ob_mi.mesh = _vorgrath_obelisk_mesh
	ob_mi.material_override = mat_ob
	root.add_child(ob_mi)

	var run_mi := MeshInstance3D.new()
	run_mi.name = "RuneSeals"
	run_mi.mesh = _vorgrath_runes_mesh
	run_mi.material_override = mat_runes
	root.add_child(run_mi)

	var cr_mi := MeshInstance3D.new()
	cr_mi.name = "SealCrystal"
	cr_mi.mesh = _vorgrath_crystal_mesh
	cr_mi.material_override = mat_crys
	root.add_child(cr_mi)

	var glow := OmniLight3D.new()
	glow.name = "MonolithGlow"
	glow.position = Vector3(0.0, 2.35, 0.0)
	glow.light_color = Color(0.24, 0.60, 1.0)
	glow.light_energy = 1.25
	glow.omni_range = 8.0
	glow.shadow_enabled = false
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 36.0
	glow.distance_fade_length = 10.0
	root.add_child(glow)
	return root


func sculpt_sphere(world_pos: Vector3, radius: float = 1.8, carve: bool = true, sync_all: bool = false) -> bool:
	if generator == null:
		return false
	if carve:
		clear_terrain_cracks_near(world_pos, radius + 1.25)
	var min_x := int(floor(world_pos.x - radius))
	var max_x := int(ceil(world_pos.x + radius))
	var min_y := maxi(int(TerrainGenerator.WORLD_BEDROCK_Y) + 3, int(floor(world_pos.y - radius)))
	var max_y := mini(CHUNK_HEIGHT - 4, int(ceil(world_pos.y + radius)))
	var min_z := int(floor(world_pos.z - radius))
	var max_z := int(ceil(world_pos.z + radius))

	var touched_chunks: Dictionary = {}
	var carved_positions: Array[Vector3i] = []
	var filled_positions: Array[Vector3i] = []
	var r_sq := radius * radius
	var target_id := BlockRegistry.AIR if carve else BlockRegistry.STONE

	for y in range(min_y, max_y + 1):
		for z in range(min_z, max_z + 1):
			for x in range(min_x, max_x + 1):
				var dx := float(x) - world_pos.x
				var dy := float(y) - world_pos.y
				var dz := float(z) - world_pos.z
				if dx * dx + dy * dy + dz * dz > r_sq:
					continue
				if carve:
					if is_near_unbreakable_block(Vector3(float(x), float(y), float(z)), 1.45):
						continue
					var perm := generator.can_carve_at(float(x), float(y), float(z))
					if not bool(perm.get("allowed", false)):
						continue
				var cx := int(floor(float(x) / float(CHUNK_SIZE)))
				var cz := int(floor(float(z) / float(CHUNK_SIZE)))
				var key := Vector2i(cx, cz)
				if not _chunks.has(key):
					continue
				var lx := posmod(x, CHUNK_SIZE)
				var lz := posmod(z, CHUNK_SIZE)
				var l_idx := TerrainGenerator.local_index(lx, y, lz)
				if delta_storage != null:
					var base_id := BlockRegistry.STONE if generator.sample_density(float(x), float(y), float(z)) >= 0.0 else BlockRegistry.AIR
					delta_storage.set_block_delta(cx, cz, l_idx, target_id, base_id, not carve)
				if carve:
					carved_positions.append(Vector3i(x, y, z))
				else:
					filled_positions.append(Vector3i(x, y, z))
				touched_chunks[key] = true
				if lx == 0:
					touched_chunks[Vector2i(cx - 1, cz)] = true
				elif lx == CHUNK_SIZE - 1:
					touched_chunks[Vector2i(cx + 1, cz)] = true
				if lz == 0:
					touched_chunks[Vector2i(cx, cz - 1)] = true
				elif lz == CHUNK_SIZE - 1:
					touched_chunks[Vector2i(cx, cz + 1)] = true

	if touched_chunks.is_empty():
		return false

	var is_solid_cb := func(p: Vector3i) -> bool:
		var bid := get_block_world(p.x, p.y, p.z)
		return BlockRegistry.is_solid(bid)

	# Fluid-Status VOR dem Remesh aktualisieren, damit SmoothChunkMesher das glatte Wasser in einem Pass baut
	var host := _fluid_root if _fluid_root != null else self
	if fluid_flow != null:
		if carve and not carved_positions.is_empty():
			var live_water_y := float(TerrainGenerator.SEA_LEVEL) + 0.35 - SmoothChunkMesher.WATER_DROP + water_level_offset
			var fluid_chunks := fluid_flow.on_terrain_carved(carved_positions, generator, is_solid_cb, live_water_y)
			for fc in fluid_chunks:
				touched_chunks[fc] = true
				touched_chunks[Vector2i(fc.x - 1, fc.y)] = true
				touched_chunks[Vector2i(fc.x, fc.y - 1)] = true
				fluid_flow.rebuild_chunk_mesh(fc, host)
		elif not carve and not filled_positions.is_empty():
			var cleared_chunks := fluid_flow.remove_cells(filled_positions)
			for cc in cleared_chunks:
				touched_chunks[cc] = true
				fluid_flow.rebuild_chunk_mesh(cc, host)

	var primary_key := world_to_chunk(world_pos)
	for key in touched_chunks.keys():
		if _chunks.has(key):
			if sync_all or key == primary_key:
				_remesh_loaded_chunk(key, _coord_in_range(key, _last_player_chunk, PRECOMPUTE_COL_RADIUS))
			elif not _deferred_remesh_queue.has(key):
				_deferred_remesh_queue.append(key)

	if carve and not carved_positions.is_empty():
		_check_undermined_trees_near(world_pos, radius + 2.5, is_solid_cb)
	return true


func _check_undermined_trees_near(world_pos: Vector3, search_radius: float, is_solid_cb: Callable) -> void:
	var r_sq := search_radius * search_radius
	var min_c := world_to_chunk(world_pos - Vector3(search_radius, 0.0, search_radius))
	var max_c := world_to_chunk(world_pos + Vector3(search_radius, 0.0, search_radius))
	for cz in range(min_c.y, max_c.y + 1):
		for cx in range(min_c.x, max_c.x + 1):
			var rec: Dictionary = _chunks.get(Vector2i(cx, cz), {})
			if rec.is_empty():
				continue
			var records: Array = rec.get("tree_records", [])
			for t in records:
				if bool(t.get("chopped", false)):
					continue
				var tpos: Vector3 = t.get("world_pos", Vector3.ZERO)
				var dx := tpos.x - world_pos.x
				var dz := tpos.z - world_pos.z
				if dx * dx + dz * dz > r_sq:
					continue
				var sup := MapElementSupportSystem.evaluate_ground_support(tpos, 0.9, is_solid_cb)
				if not bool(sup["supported"]):
					t["chopped"] = true
					var obj_key := str(t.get("obj_key", DeltaStorage.object_key(tpos)))
					if delta_storage != null:
						delta_storage.mark_tree_chopped(obj_key)
					var sp := str(t.get("species", "spruce"))
					var sp_idx := int(t.get("species_idx", -1))
					var tree_mmis: Dictionary = rec.get("tree_mmis", {})
					if tree_mmis.has(sp):
						var mmi: MultiMeshInstance3D = tree_mmis[sp]
						if mmi != null and is_instance_valid(mmi) and mmi.multimesh != null and sp_idx >= 0 and sp_idx < mmi.multimesh.instance_count:
							mmi.multimesh.set_instance_transform(sp_idx, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -500.0, 0.0)))
					var col_shapes: Array = rec.get("tree_collider_shapes", [])
					var c_idx := int(t.get("collider_idx", -1))
					if c_idx >= 0 and c_idx < col_shapes.size():
						var cs: CollisionShape3D = col_shapes[c_idx]
						if cs != null and is_instance_valid(cs):
							cs.disabled = true
					var tip_dir: Vector3 = sup["tip_direction"]
					tree_undermined.emit({
						"ok": true,
						"felled": true,
						"undermined": true,
						"species": sp,
						"label": str(HollowFoliage.TREE_LABELS.get(sp, sp)),
						"obj_key": obj_key,
						"world_pos": tpos,
						"scale": t.get("scale", Vector3.ONE),
						"yaw": float(t.get("yaw", 0.0)),
					}, tip_dir)


func get_fluid_at(world_pos: Vector3i) -> int:
	if fluid_flow == null:
		return BlockRegistry.AIR
	return fluid_flow.get_fluid_at(world_pos)


## Fluessiger interner Terraforming-Pinsel (raise / lower / smooth) mit nahtlosem Chunk-Rand-Update (inkl. diagonal).
func apply_terraform_brush(world_pos: Vector3, mode: String = "raise", radius: float = 4.5, strength: float = 1.2) -> Dictionary:
	if generator == null or delta_storage == null:
		return {"ok": false, "cells": 0, "chunks": 0}
	var m := mode.to_lower()
	if m != "raise" and m != "lower" and m != "smooth":
		return {"ok": false, "cells": 0, "chunks": 0}
	var r := clampf(radius, 1.0, 16.0)
	var min_x := int(floor(world_pos.x - r))
	var max_x := int(ceil(world_pos.x + r))
	var min_z := int(floor(world_pos.z - r))
	var max_z := int(ceil(world_pos.z + r))
	var touched_chunks: Dictionary = {}
	var smooth_targets: Dictionary = {}
	var modified_cells := 0

	if m == "smooth":
		var blend := clampf(strength, 0.05, 1.0)
		for wz in range(min_z, max_z + 1):
			for wx in range(min_x, max_x + 1):
				var dx := float(wx) - world_pos.x
				var dz := float(wz) - world_pos.z
				var dist := sqrt(dx * dx + dz * dz)
				if dist > r:
					continue
				var t := 1.0 - dist / r
				var weight := t * t * (3.0 - 2.0 * t) * blend
				var sum_h := 0.0
				for oz in range(-1, 2):
					for ox in range(-1, 2):
						var ni := generator.get_column_info(wx + ox, wz + oz)
						sum_h += float(ni.get("surface_y_f", float(ni["surface_y"]))) + delta_storage.get_height_delta(wx + ox, wz + oz)
				var avg_h := sum_h / 9.0
				var ci := generator.get_column_info(wx, wz)
				var base_h := float(ci.get("surface_y_f", float(ci["surface_y"])))
				var cur_h := base_h + delta_storage.get_height_delta(wx, wz)
				var new_h := lerpf(cur_h, avg_h, weight)
				smooth_targets[Vector2i(wx, wz)] = new_h - base_h

	for wz in range(min_z, max_z + 1):
		for wx in range(min_x, max_x + 1):
			var dx := float(wx) - world_pos.x
			var dz := float(wz) - world_pos.z
			var dist := sqrt(dx * dx + dz * dz)
			if dist > r:
				continue
			if m == "smooth":
				var pk := Vector2i(wx, wz)
				if smooth_targets.has(pk):
					delta_storage.set_height_delta(wx, wz, float(smooth_targets[pk]))
					modified_cells += 1
			else:
				var t := 1.0 - dist / r
				var falloff := t * t * (3.0 - 2.0 * t)
				var signed_str := strength if m == "raise" else -strength
				delta_storage.add_height_delta(wx, wz, signed_str * falloff)
				modified_cells += 1

			var cx := int(floor(float(wx) / float(CHUNK_SIZE)))
			var cz := int(floor(float(wz) / float(CHUNK_SIZE)))
			var lx := posmod(wx, CHUNK_SIZE)
			var lz := posmod(wz, CHUNK_SIZE)
			var ox_list := [0]
			var oz_list := [0]
			if lx <= 1: ox_list.append(-1)
			elif lx >= CHUNK_SIZE - 2: ox_list.append(1)
			if lz <= 1: oz_list.append(-1)
			elif lz >= CHUNK_SIZE - 2: oz_list.append(1)
			for oz in oz_list:
				for ox in ox_list:
					touched_chunks[Vector2i(cx + ox, cz + oz)] = true

	var remeshed := 0
	for key in touched_chunks.keys():
		if _chunks.has(key):
			_remesh_loaded_chunk(key, _coord_in_range(key, _last_player_chunk, PRECOMPUTE_COL_RADIUS))
			remeshed += 1
	return {"ok": modified_cells > 0, "cells": modified_cells, "chunks": remeshed, "mode": m}


func _coord_in_range(c: Vector2i, center: Vector2i, radius: int) -> bool:
	return absi(c.x - center.x) <= radius and absi(c.y - center.y) <= radius
