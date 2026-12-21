extends SceneTree

## Feste Bildzeit-Spitzen-Messstrecke (Umbrakar: Hollow, Ergaenzung 11:24 Uhr).
## Seed 482917305: 20 Frames Gehen + 25 Frames Fliegen + 10 Frames 180-Grad-Drehung + Teleport + 15 Frames Settle.
## Misst: Avg FPS, Avg ms, p95 ms, p99 ms, Max ms, Loaded Chunks, DrawCalls, StaticMemMB.

const SEED_STR := "482917305"
const TEST_BASE := "user://test_p3_frametimes"


func _init() -> void:
	call_deferred("_run")


func _percentile(sorted_vals: Array[float], p: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx := clampi(int(ceil(p * float(sorted_vals.size()))) - 1, 0, sorted_vals.size() - 1)
	return sorted_vals[idx]


func _measure_segment(label: String, frames: int, step_fn: Callable, times_all: Array[float]) -> void:
	var seg_times: Array[float] = []
	for i in frames:
		var t0 := Time.get_ticks_usec()
		step_fn.call(i)
		await process_frame
		var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
		seg_times.append(dt_ms)
		times_all.append(dt_ms)
	seg_times.sort()
	var sum := 0.0
	for v in seg_times:
		sum += v
	var avg := sum / float(maxi(1, seg_times.size()))
	var p95 := _percentile(seg_times, 0.95)
	var p99 := _percentile(seg_times, 0.99)
	var mx := seg_times[seg_times.size() - 1] if not seg_times.is_empty() else 0.0
	print("[SEG] %-14s n=%2d | Avg=%.1fms p95=%.1fms p99=%.1fms Max=%.1fms" % [label, frames, avg, p95, p99, mx])


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var packed := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := packed.instantiate()
	world.set("_initialized", true)
	root.add_child(world)
	current_scene = world
	await process_frame

	var t_init := Time.get_ticks_msec()
	world.load_world({"id": "p3-ft", "name": "Hollow FT Test", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 10)
	var init_ms := Time.get_ticks_msec() - t_init
	if world.has_method("_finish_world_preload"):
		world._finish_world_preload()
	world.player.mouse_captured_enabled = false
	for _i in 6:
		await process_frame

	var now_utc := Time.get_datetime_string_from_system(true)
	print("=== UMBRAKAR FRAME-TIME BENCHMARK (Seed %s, %s UTC) ===" % [SEED_STR, now_utc])
	print("InitMs=%d LoadedStart=%d" % [init_ms, world.chunk_manager.get_loaded_chunk_count()])

	var times_all: Array[float] = []
	var start_pos: Vector3 = world.player.global_position

	# 1) Gehen (20 Frames)
	await _measure_segment("Gehen", 20, func(i: int):
		var p := start_pos + Vector3(float(i) * 0.45, 0.0, -float(i) * 0.55)
		world.player.global_position = p
		world.chunk_manager.update_player_position(p, Vector3(0.5, 0.0, -0.85).normalized())
	, times_all)

	# 2) Fliegen (25 Frames)
	world.player.set_fly_mode(true)
	var fly_start: Vector3 = world.player.global_position + Vector3(0.0, 26.0, 0.0)
	await _measure_segment("Fliegen", 25, func(i: int):
		var p := fly_start + Vector3(float(i) * 2.4, sin(float(i) * 0.25) * 1.5, -float(i) * 2.8)
		world.player.global_position = p
		world.chunk_manager.update_player_position(p, Vector3(0.65, 0.0, -0.76).normalized())
	, times_all)

	# 3) Schnelles 180-Grad-Umdrehen (10 Frames)
	var turn_pos: Vector3 = world.player.global_position
	await _measure_segment("180-Drehung", 10, func(i: int):
		var ang := float(i) * (PI / 9.0)
		var fwd := Vector3(sin(ang), 0.0, -cos(ang))
		world.player.set_spawn_state(turn_pos, ang, -0.18, 0)
		world.chunk_manager.update_player_position(turn_pos, fwd)
	, times_all)

	# 4) Weiter Teleport (180m entfernt) + 15 Frames Settle
	var tp_pos := start_pos + Vector3(190.0, 28.0, -140.0)
	world.chunk_manager.ensure_chunk_collision_sync(ChunkManager.world_to_chunk(tp_pos))
	world.player.global_position = tp_pos
	world.chunk_manager.update_player_position(tp_pos, Vector3(0.0, 0.0, -1.0))
	await _measure_segment("Teleport+15f", 15, func(_i: int):
		pass
	, times_all)

	times_all.sort()
	var total := 0.0
	for v in times_all:
		total += v
	var avg_ms := total / float(maxi(1, times_all.size()))
	var avg_fps := 1000.0 / maxf(0.001, avg_ms)
	var p95_ms := _percentile(times_all, 0.95)
	var p99_ms := _percentile(times_all, 0.99)
	var max_ms := times_all[times_all.size() - 1] if not times_all.is_empty() else 0.0
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var loaded: int = int(world.chunk_manager.get_loaded_chunk_count())
	var pending: int = int(world.chunk_manager.get_pending_count())

	print("[TOTAL] Frames=%d | AvgFPS=%.2f | Avg=%.1fms | p95=%.1fms | p99=%.1fms | Max=%.1fms | Loaded=%d Pending=%d | DrawCalls=%d | StaticMemMB=%.1f" % [
		times_all.size(), avg_fps, avg_ms, p95_ms, p99_ms, max_ms, loaded, pending, int(dc), mem_mb
	])
	print("=== ENDE FRAME-TIME BENCHMARK ===")
	world.chunk_manager.shutdown()
	quit(0)
