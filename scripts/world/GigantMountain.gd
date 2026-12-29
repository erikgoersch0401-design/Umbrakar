class_name GigantMountain
extends RefCounted

## Seltener deterministischer Sonder-Chunk: Gigant-Berg (Phase 3.16).
## Regionen sind 32x32 Chunks (512x512 m).
## Breites, asymmetrisches alpines Massiv mit 5-6 ausgepraegten Graten,
## Schulter-Terrassen und Kar-Taelern (kein glatter Kegel!).

const REGION_CHUNKS := 32
const MIN_SPAWN_CHUNKS := 12
const MIN_RADIUS_BLOCKS := 155.0
const MAX_RADIUS_BLOCKS := 220.0
const MIN_PEAK_HEIGHT := 165
const MAX_PEAK_HEIGHT := 192
const SPAWN_CHANCE_PERCENT := 35

const CACHE_HALF := 8
const CACHE_DIM := CACHE_HALF * 2 + 1

var world_seed: WorldSeed
var _region_salt: int = 0
var _ridge_noise: FastNoiseLite
var _detail_noise: FastNoiseLite

# Lock-freier Flat-Cache fuer Regionen [-8..+8] (±4.096 m) -> 0 Dictionary-Allokationen im Worker!
var _rc_present := PackedByteArray()
var _rc_cx := PackedInt32Array()
var _rc_cz := PackedInt32Array()
var _rc_cwx := PackedFloat32Array()
var _rc_cwz := PackedFloat32Array()
var _rc_peak := PackedFloat32Array()
var _rc_radius := PackedFloat32Array()
var _rc_pad_r_sq := PackedFloat32Array()
var _rc_phase := PackedFloat32Array()
var _rc_sub_ox := PackedFloat32Array()
var _rc_sub_oz := PackedFloat32Array()
var _far_region_cache: Dictionary = {}
var _far_cache_mutex := Mutex.new()


func _init(p_world_seed: WorldSeed) -> void:
	world_seed = p_world_seed
	_region_salt = WorldSeed.fnv1a_32("%s::gigant_berg_v1" % world_seed.seed_string)
	_ridge_noise = FastNoiseLite.new()
	_ridge_noise.seed = _region_salt
	_ridge_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridge_noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge_noise.fractal_octaves = 4
	_ridge_noise.frequency = 0.011

	_detail_noise = FastNoiseLite.new()
	_detail_noise.seed = _region_salt ^ 0x47494741
	_detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_detail_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_detail_noise.fractal_octaves = 3
	_detail_noise.frequency = 0.024

	var total := CACHE_DIM * CACHE_DIM
	_rc_present.resize(total)
	_rc_present.fill(0)
	_rc_cx.resize(total)
	_rc_cz.resize(total)
	_rc_cwx.resize(total)
	_rc_cwz.resize(total)
	_rc_peak.resize(total)
	_rc_radius.resize(total)
	_rc_pad_r_sq.resize(total)
	_rc_phase.resize(total)
	_rc_sub_ox.resize(total)
	_rc_sub_oz.resize(total)
	for rz in range(-CACHE_HALF, CACHE_HALF + 1):
		for rx in range(-CACHE_HALF, CACHE_HALF + 1):
			var m := _compute_mountain_in_region(rx, rz)
			if m.is_empty():
				continue
			var idx := (rz + CACHE_HALF) * CACHE_DIM + (rx + CACHE_HALF)
			var mc: Vector2i = m["chunk"]
			var r := float(m["radius"])
			var ph := float(WorldSeed.hash_2d(mc.x, mc.y, _region_salt) % 360) * 0.01745
			_rc_present[idx] = 1
			_rc_cx[idx] = mc.x
			_rc_cz[idx] = mc.y
			_rc_cwx[idx] = float(m["center_wx"])
			_rc_cwz[idx] = float(m["center_wz"])
			_rc_peak[idx] = float(int(m["peak_y"]) - 64)
			_rc_radius[idx] = r
			_rc_pad_r_sq[idx] = (r + 36.0) * (r + 36.0)
			_rc_phase[idx] = ph
			_rc_sub_ox[idx] = cos(ph + 2.1) * (r * 0.44)
			_rc_sub_oz[idx] = sin(ph + 2.1) * (r * 0.44)


func _compute_mountain_in_region(rx: int, rz: int) -> Dictionary:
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


func get_mountain_in_region(rx: int, rz: int) -> Dictionary:
	if rx >= -CACHE_HALF and rx <= CACHE_HALF and rz >= -CACHE_HALF and rz <= CACHE_HALF:
		var idx := (rz + CACHE_HALF) * CACHE_DIM + (rx + CACHE_HALF)
		if _rc_present[idx] == 0:
			return {}
		return {
			"region": Vector2i(rx, rz),
			"chunk": Vector2i(_rc_cx[idx], _rc_cz[idx]),
			"center_wx": _rc_cwx[idx],
			"center_wz": _rc_cwz[idx],
			"peak_y": int(round(_rc_peak[idx])) + 64,
			"radius": _rc_radius[idx],
		}
	var key := Vector2i(rx, rz)
	_far_cache_mutex.lock()
	if _far_region_cache.has(key):
		var cached: Dictionary = _far_region_cache[key]
		_far_cache_mutex.unlock()
		return cached
	_far_cache_mutex.unlock()
	var computed := _compute_mountain_in_region(rx, rz)
	_far_cache_mutex.lock()
	_far_region_cache[key] = computed
	_far_cache_mutex.unlock()
	return computed


func _eval_mountain_boost(wx_f: float, wz_f: float, cwx: float, cwz: float, r: float, peak_delta: float, base_phase: float, sub_ox: float, sub_oz: float) -> Vector2:
	var rel_x := wx_f - cwx
	var rel_z := wz_f - cwz
	var pad := r + 36.0
	var raw_d_sq := rel_x * rel_x + rel_z * rel_z
	if absf(rel_x) >= pad or absf(rel_z) >= pad or raw_d_sq >= pad * pad:
		return Vector2.ZERO
	# Organische Domain-Verzerrung entlang der Flanken, am Gipfel sanft zentriert (kein Gipfelkrater!)
	var warp_scale := lerpf(4.0, 22.0, clampf(raw_d_sq / (42.0 * 42.0), 0.0, 1.0))
	var wx_warp := rel_x + _detail_noise.get_noise_2d(wx_f * 0.50, wz_f * 0.50) * warp_scale
	var wz_warp := rel_z + _detail_noise.get_noise_2d(wx_f * 0.50 + 47.0, wz_f * 0.50 - 31.0) * warp_scale
	var d_sq := wx_warp * wx_warp + wz_warp * wz_warp
	if d_sq >= r * r:
		return Vector2.ZERO
	var d := sqrt(d_sq)
	var t := 1.0 - (d / r)
	var t_smooth := t * t * (3.0 - 2.0 * t)
	# Konkave alpine Flanke mit markanter Gipfel-Silhouette statt glattem Kegel/Kuppel (Ziel 01, Ziel_Berg 02-07)
	var t_alpine := lerpf(t_smooth, pow(t, 1.24), 0.54)
	var ang := atan2(wz_warp, wx_warp)
	var ang_det := _detail_noise.get_noise_2d(wx_f * 0.55, wz_f * 0.55)
	# 5 scharfe alpine Hauptgrate + eingekerbte Erosionsrinnen (Couloirs) zwischen den Graten
	var arete_raw := 0.5 + 0.5 * cos(ang * 5.0 + base_phase + ang_det * 1.25)
	var arete_sharp := pow(arete_raw, 1.60)
	var couloir_carve := pow(1.0 - arete_raw, 2.25) * sin(t * PI) * 0.095
	var ridge := clampf(_ridge_noise.get_noise_2d(wx_f, wz_f) * 0.5 + 0.5, 0.0, 1.0)
	var ridge_sharp := pow(ridge, 1.35)
	# Markante alpine Schulter-Terrassen & horizontale Felsbaender bei ~34 %, ~58 % und ~76 %
	var sh_a_d := (t - 0.34) / 0.11
	var sh_b_d := (t - 0.58) / 0.09
	var sh_c_d := (t - 0.76) / 0.075
	var shoulder_a := exp(-sh_a_d * sh_a_d) * 0.058
	var shoulder_b := exp(-sh_b_d * sh_b_d) * 0.050
	var shoulder_c := exp(-sh_c_d * sh_c_d) * 0.022 * smoothstep(0.92, 0.72, t)
	var peak_damp_t := clampf(d / 28.0, 0.0, 1.0)
	var peak_damp := peak_damp_t * peak_damp_t * (3.0 - 2.0 * peak_damp_t)
	var eff_arete := lerpf(1.0, arete_sharp, peak_damp)
	var strata_band := sin(t * 24.0 + ang_det * 2.4) * 0.012 * smoothstep(0.16, 0.40, t) * smoothstep(0.94, 0.74, t) * peak_damp
	# Sanfter Schutthalden-Fuss am Uebergang zum Nadelwald-Vorland
	var scree_apron := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.22, 0.46, t)) * 0.032
	var profile := t_alpine * (0.76 + 0.24 * eff_arete) - couloir_carve * peak_damp + (shoulder_a + shoulder_b + shoulder_c) * t + strata_band + scree_apron
	var crag := (ridge_sharp - 0.38) * 0.135 * pow(t, 0.62) * peak_damp
	# Scharfer alpiner Nebengipfel-Ruecken fuer asymmetrische Massiv-Silhouette
	var sub_dx := rel_x - sub_ox
	var sub_dz := rel_z - sub_oz
	var sub_d := sqrt(sub_dx * sub_dx + sub_dz * sub_dz) / (r * 0.56)
	var sub_t := clampf(1.0 - sub_d, 0.0, 1.0)
	var sub_smooth := sub_t * sub_t * (3.0 - 2.0 * sub_t)
	var sub_peak := lerpf(sub_smooth, pow(sub_t, 1.18), 0.45) * 0.64
	var eff := clampf(maxf(profile + crag, sub_peak), 0.0, 1.04)
	return Vector2(peak_delta * eff, 1.0 if t > 0.14 else 0.0)


## Zero-Allocation Fast-Path fuer TerrainGenerator: gibt Vector2(boost, is_gigant_flag) zurueck.
func sample_column_boost(wx_f: float, wz_f: float) -> Vector2:
	var rx := int(floor(wx_f / float(REGION_CHUNKS * 16)))
	var rz := int(floor(wz_f / float(REGION_CHUNKS * 16)))
	var best_boost := 0.0
	var is_gigant := 0.0
	var fast_ok := (rx >= -(CACHE_HALF - 1) and rx <= (CACHE_HALF - 1) and rz >= -(CACHE_HALF - 1) and rz <= (CACHE_HALF - 1))
	if fast_ok:
		for dz in range(-1, 2):
			var row_off := (rz + dz + CACHE_HALF) * CACHE_DIM
			for dx in range(-1, 2):
				var idx := row_off + (rx + dx + CACHE_HALF)
				if _rc_present[idx] == 0:
					continue
				var rel_x := wx_f - _rc_cwx[idx]
				var rel_z := wz_f - _rc_cwz[idx]
				if (rel_x * rel_x + rel_z * rel_z) >= _rc_pad_r_sq[idx]:
					continue
				var res := _eval_mountain_boost(wx_f, wz_f, _rc_cwx[idx], _rc_cwz[idx], _rc_radius[idx], _rc_peak[idx], _rc_phase[idx], _rc_sub_ox[idx], _rc_sub_oz[idx])
				if res.x > best_boost:
					best_boost = res.x
					is_gigant = res.y
		return Vector2(best_boost, is_gigant)

	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var m := get_mountain_in_region(rx + dx, rz + dz)
			if m.is_empty():
				continue
			var r := float(m["radius"])
			var mc: Vector2i = m["chunk"]
			var ph := float(WorldSeed.hash_2d(mc.x, mc.y, _region_salt) % 360) * 0.01745
			var res := _eval_mountain_boost(wx_f, wz_f, float(m["center_wx"]), float(m["center_wz"]), r, float(int(m["peak_y"]) - 64), ph, cos(ph + 2.1) * (r * 0.44), sin(ph + 2.1) * (r * 0.44))
			if res.x > best_boost:
				best_boost = res.x
				is_gigant = res.y
	return Vector2(best_boost, is_gigant)


func sample_column(wx: int, wz: int) -> Dictionary:
	var wx_f := float(wx)
	var wz_f := float(wz)
	var rx := int(floor(wx_f / float(REGION_CHUNKS * 16)))
	var rz := int(floor(wz_f / float(REGION_CHUNKS * 16)))
	var best_boost := 0.0
	var is_gigant := false
	var chunk_coord := Vector2i.ZERO
	var fast_ok := (rx >= -(CACHE_HALF - 1) and rx <= (CACHE_HALF - 1) and rz >= -(CACHE_HALF - 1) and rz <= (CACHE_HALF - 1))

	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if fast_ok:
				var idx := (rz + dz + CACHE_HALF) * CACHE_DIM + (rx + dx + CACHE_HALF)
				if _rc_present[idx] == 0:
					continue
				var rel_x := wx_f - _rc_cwx[idx]
				var rel_z := wz_f - _rc_cwz[idx]
				if (rel_x * rel_x + rel_z * rel_z) >= _rc_pad_r_sq[idx]:
					continue
				var res := _eval_mountain_boost(wx_f, wz_f, _rc_cwx[idx], _rc_cwz[idx], _rc_radius[idx], _rc_peak[idx], _rc_phase[idx], _rc_sub_ox[idx], _rc_sub_oz[idx])
				if res.x > best_boost:
					best_boost = res.x
					is_gigant = res.y > 0.5
					chunk_coord = Vector2i(_rc_cx[idx], _rc_cz[idx])
			else:
				var m := get_mountain_in_region(rx + dx, rz + dz)
				if m.is_empty():
					continue
				var r := float(m["radius"])
				var mc: Vector2i = m["chunk"]
				var ph := float(WorldSeed.hash_2d(mc.x, mc.y, _region_salt) % 360) * 0.01745
				var res := _eval_mountain_boost(wx_f, wz_f, float(m["center_wx"]), float(m["center_wz"]), r, float(int(m["peak_y"]) - 64), ph, cos(ph + 2.1) * (r * 0.44), sin(ph + 2.1) * (r * 0.44))
				if res.x > best_boost:
					best_boost = res.x
					is_gigant = res.y > 0.5
					chunk_coord = mc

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
