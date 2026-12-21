extends SceneTree

## Ehrliche Messung der 12-Chunk-Regel (Etappe 3, v0.16.0).
## Misst echte Chunk-Groesse, Vertices, Dreiecke, Assets, Generierungszeit (Mittel & Worst-Case)
## sowie die Varianten 9 (3x3), 12 (Eriks Regel), 16 (4x4), 21 (aktuell), 25 (5x5) und LOD-Ring.

const SEED_STR := "482917305"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== UMBRAKAR CHUNK-VARIANTEN BENCHMARK (Seed %s, %s UTC) ===" % [SEED_STR, Time.get_datetime_string_from_system(true)])
	var gen := TerrainGenerator.new(SEED_STR)
	var ds := DeltaStorage.new("user://test_chunk_bench")
	var spawn: Vector3 = gen.find_spawn_position()
	var sc := ChunkManager.world_to_chunk(spawn)

	# 25 Chunks (5x5 um den Spawn) einzeln vermessen
	var coords: Array[Vector2i] = []
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			coords.append(Vector2i(sc.x + dx, sc.y + dz))
	# Nach Distanz sortieren (echter Lade-Ring!)
	coords.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := (a.x - sc.x) * (a.x - sc.x) + (a.y - sc.y) * (a.y - sc.y)
		var db := (b.x - sc.x) * (b.x - sc.x) + (b.y - sc.y) * (b.y - sc.y)
		return da < db
	)

	var per_chunk: Array[Dictionary] = []
	var sum_ms := 0.0
	var max_ms := 0.0
	var sum_verts := 0
	var sum_tris := 0
	var sum_assets := 0

	for c in coords:
		var t0 := Time.get_ticks_usec()
		var data := SmoothChunkMesher.build_smooth_chunk(c.x, c.y, gen, ds, true)
		var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
		var sa: Array = data.get("solid_arrays", [])
		var wa: Array = data.get("water_arrays", [])
		var verts := 0
		var tris := 0
		if not sa.is_empty():
			verts += (sa[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			tris += (sa[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		if not wa.is_empty():
			verts += (wa[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			tris += (wa[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var assets := 0
		for v in (data.get("trees_by_species", {}) as Dictionary).values():
			assets += (v as Array).size()
		for v in (data.get("ground_by_type", {}) as Dictionary).values():
			assets += (v as Array).size()
		for v in (data.get("rocks_instanced", {}) as Dictionary).values():
			assets += (v as Array).size()
		var col_tris := (data.get("collision_faces", PackedVector3Array()) as PackedVector3Array).size() / 3

		sum_ms += dt_ms
		max_ms = maxf(max_ms, dt_ms)
		sum_verts += verts
		sum_tris += tris
		sum_assets += assets
		per_chunk.append({
			"coord": c,
			"ms": dt_ms,
			"verts": verts,
			"tris": tris,
			"col_tris": col_tris,
			"assets": assets
		})

	var n := float(per_chunk.size())
	print("CHUNK-GROESSE: 16 x 256 x 16 m (256 m2 Grundflaeche, Block 1.0 m)")
	print("PER-CHUNK (n=25): AvgGenMesh=%.1f ms | WorstGenMesh=%.1f ms | AvgVerts=%.0f | AvgTris=%.0f | AvgAssets=%.1f" % [
		sum_ms / n, max_ms, float(sum_verts) / n, float(sum_tris) / n, float(sum_assets) / n
	])

	var base_mem_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	print("STATIC-MEM-BASE: %.1f MB" % base_mem_mb)

	for variant in [
		{"name": "9_Chunks_3x3", "count": 9, "lod_far": false},
		{"name": "12_Chunks_EriksRegel", "count": 12, "lod_far": false},
		{"name": "16_Chunks_4x4", "count": 16, "lod_far": false},
		{"name": "21_Chunks_Aktuell", "count": 21, "lod_far": false},
		{"name": "25_Chunks_5x5", "count": 25, "lod_far": false},
		{"name": "LOD_Ring_9nah_16fern", "count": 25, "lod_far": true}
	]:
		var cnt: int = int(variant["count"])
		var lod_far: bool = bool(variant["lod_far"])
		var seq_ms := 0.0
		var v_tris := 0
		var v_assets := 0
		var v_draw_calls_est := 0
		for i in cnt:
			var rec: Dictionary = per_chunk[i]
			seq_ms += float(rec["ms"])
			v_tris += int(rec["tris"])
			if lod_far and i >= 9:
				# Ferner LOD-Ring: keine Bodenstreu-MultiMeshes, reduzierte Asset-DrawCalls
				v_assets += int(round(float(rec["assets"]) * 0.25))
				v_draw_calls_est += 3
			else:
				v_assets += int(rec["assets"])
				v_draw_calls_est += 12
		# Paralleler Thread-Pool-Schaetzfaktor (4 Worker auf Mittelklasse-CPU, 1.5 ms Commit/Chunk)
		var par_ms_vm := (seq_ms / 2.6) + float(cnt) * 1.5
		var est_ram_mb := base_mem_mb + float(v_tris) * 0.00018 + float(v_assets) * 0.00012
		print("[VAR] %-22s | chunks=%2d | seq_gen=%6.0f ms | par_est_vm=%5.0f ms | tris=%6d | assets=%5d | est_dc=%3d | est_ram=%.1f MB" % [
			str(variant["name"]), cnt, seq_ms, par_ms_vm, v_tris, v_assets, v_draw_calls_est, est_ram_mb
		])

	print("=== ENDE CHUNK-VARIANTEN BENCHMARK ===")
	quit()
