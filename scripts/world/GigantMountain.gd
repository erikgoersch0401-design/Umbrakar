class_name GigantMountain
extends RefCounted

## Seltener deterministischer Sonder-Chunk: Gigant-Berg (Phase 3.16).
## Regionen sind 32x32 Chunks (512x512 m).
## Breites, asymmetrisches alpines Massiv mit 5-6 ausgepraegten Graten,
## Schulter-Terrassen und Kar-Taelern (kein glatter Kegel!).

const REGION_CHUNKS := 32
const MIN_SPAWN_CHUNKS := 12
const MIN_RADIUS_BLOCKS := 88.0
const MAX_RADIUS_BLOCKS := 128.0
const MIN_PEAK_HEIGHT := 215
const MAX_PEAK_HEIGHT := 238
const SPAWN_CHANCE_PERCENT := 35

var world_seed: WorldSeed
var _region_salt: int = 0
var _ridge_noise: FastNoiseLite
var _detail_noise: FastNoiseLite


func _init(p_world_seed: WorldSeed) -> void:
	world_seed = p_world_seed
	_region_salt = WorldSeed.fnv1a_32("%s::gigant_berg_v1" % world_seed.seed_string)
	_ridge_noise = FastNoiseLite.new()
	_ridge_noise.seed = _region_salt
	_ridge_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridge_noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge_noise.fractal_octaves = 4
	_ridge_noise.frequency = 0.016

	_detail_noise = FastNoiseLite.new()
	_detail_noise.seed = _region_salt ^ 0x47494741
	_detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_detail_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_detail_noise.fractal_octaves = 3
	_detail_noise.frequency = 0.032


func get_mountain_in_region(rx: int, rz: int) -> Dictionary:
	var h := WorldSeed.hash_2d(rx, rz, _region_salt)
	var force_landmark := (rx == 0 and rz == 0)
	if not force_landmark and (h % 100) >= SPAWN_CHANCE_PERCENT:
		return {}

	var h2 := WorldSeed.hash_2d(rx + 17, rz - 29, _region_salt)
	var h3 := WorldSeed.hash_2d(rx - 41, rz + 13, _region_salt)

	var local_cx := int(posmod(h, REGION_CHUNKS))
	var local_cz := int(posmod(h2, REGION_CHUNKS))
	var cx := rx * REGION_CHUNKS + local_cx
	var cz := rz * REGION_CHUNKS + local_cz

	if Vector2(float(cx), float(cz)).length() < float(MIN_SPAWN_CHUNKS):
		var push_x := 1 if cx >= 0 else -1
		var push_z := 1 if cz >= 0 else -1
		cx = push_x * (MIN_SPAWN_CHUNKS + int(h % 5))
		cz = push_z * (MIN_SPAWN_CHUNKS - 2 + int(h2 % 6))

	var peak_y := MIN_PEAK_HEIGHT + int(h3 % (MAX_PEAK_HEIGHT - MIN_PEAK_HEIGHT + 1))
	var radius := lerpf(MIN_RADIUS_BLOCKS, MAX_RADIUS_BLOCKS, float(h2 & 0xFF) / 255.0)
	var center_wx := float(cx * 16 + 8)
	var center_wz := float(cz * 16 + 8)

	return {
		"region": Vector2i(rx, rz),
		"chunk": Vector2i(cx, cz),
		"center_wx": center_wx,
		"center_wz": center_wz,
		"peak_y": peak_y,
		"radius": radius
	}


func sample_column(wx: int, wz: int) -> Dictionary:
	var rx := int(floor(float(wx) / float(REGION_CHUNKS * 16)))
	var rz := int(floor(float(wz) / float(REGION_CHUNKS * 16)))
	var best_boost := 0.0
	var is_gigant := false
	var chunk_coord := Vector2i.ZERO

	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var m := get_mountain_in_region(rx + dx, rz + dz)
			if m.is_empty():
				continue
			var rel_x := float(wx) - float(m["center_wx"])
			var rel_z := float(wz) - float(m["center_wz"])
			# Leichte Domain-Verzerrung fuer asymmetrisches Massiv statt rundem Kegel
			var wx_warp := rel_x + _detail_noise.get_noise_2d(float(wx) * 0.65, float(wz) * 0.65) * 18.0
			var wz_warp := rel_z + _detail_noise.get_noise_2d(float(wx) * 0.65 + 47.0, float(wz) * 0.65 - 31.0) * 18.0
			var d := Vector2(wx_warp, wz_warp).length()
			var r := float(m["radius"])
			if d >= r:
				continue
			var t := 1.0 - (d / r)
			var ang := atan2(wz_warp, wx_warp)
			var base_phase := float(WorldSeed.hash_2d(int(m["chunk"].x), int(m["chunk"].y), _region_salt) % 360) * 0.01745
			# 5 ausgepraegte Stern-Grate mit Kar-Taelern dazwischen
			var arete := 0.5 + 0.5 * cos(ang * 5.0 + base_phase + _detail_noise.get_noise_2d(float(wx) * 0.8, float(wz) * 0.8) * 1.4)
			var arete_sharp := pow(arete, 1.35)
			var ridge := clampf(_ridge_noise.get_noise_2d(float(wx), float(wz)) * 0.5 + 0.5, 0.0, 1.0)
			# Schulter-Terrassen bei ~45 % und ~72 % der Hoehe
			var shoulder_a := exp(-pow((t - 0.45) / 0.10, 2.0)) * 0.055
			var shoulder_b := exp(-pow((t - 0.72) / 0.08, 2.0)) * 0.04
			var profile := pow(t, 1.28) * (0.76 + 0.34 * arete_sharp) + (shoulder_a + shoulder_b) * t
			var crag := (ridge - 0.42) * 0.28 * pow(t, 0.75)
			# Seitlicher Nebengipfel fuer echtes Bergmassiv-Profil
			var sub_dx := rel_x - cos(base_phase + 2.1) * (r * 0.38)
			var sub_dz := rel_z - sin(base_phase + 2.1) * (r * 0.38)
			var sub_d := Vector2(sub_dx, sub_dz).length() / (r * 0.48)
			var sub_peak := pow(clampf(1.0 - sub_d, 0.0, 1.0), 1.45) * 0.56
			var eff := clampf(maxf(profile + crag, sub_peak), 0.0, 1.08)
			var target_boost := float(int(m["peak_y"]) - 64) * eff
			if target_boost > best_boost:
				best_boost = target_boost
				is_gigant = t > 0.16
				chunk_coord = m["chunk"]

	return {
		"boost": best_boost,
		"is_gigant": is_gigant,
		"chunk": chunk_coord
	}


func find_nearest(from_chunk: Vector2i, search_regions: int = 2) -> Dictionary:
	var brx := int(floor(float(from_chunk.x) / float(REGION_CHUNKS)))
	var brz := int(floor(float(from_chunk.y) / float(REGION_CHUNKS)))
	var best: Dictionary = {}
	var best_dist := 1e30
	for dz in range(-search_regions, search_regions + 1):
		for dx in range(-search_regions, search_regions + 1):
			var m := get_mountain_in_region(brx + dx, brz + dz)
			if m.is_empty():
				continue
			var mc: Vector2i = m["chunk"]
			var dist_blocks := Vector2(float(mc.x - from_chunk.x) * 16.0, float(mc.y - from_chunk.y) * 16.0).length()
			if dist_blocks < best_dist:
				best_dist = dist_blocks
				best = m.duplicate(true)
				best["distance_m"] = int(round(dist_blocks))
	return best
