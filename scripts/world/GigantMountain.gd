class_name GigantMountain
extends RefCounted

## Seltener deterministischer Sonder-Chunk: Gigant-Berg (Phase 3).
## Regionen sind 32x32 Chunks (512x512 m). Pro Region mit niedriger Wahrscheinlichkeit
## genau ein Gigant-Berg mit Mindestabstand zum Spawnpunkt (Chunk 0,0).
## 100 % thread-safe, rein im Code aus dem WorldSeed abgeleitet.

const REGION_CHUNKS := 32
const MIN_SPAWN_CHUNKS := 12
const MIN_RADIUS_BLOCKS := 44.0
const MAX_RADIUS_BLOCKS := 64.0
const MIN_PEAK_HEIGHT := 215
const MAX_PEAK_HEIGHT := 238
const SPAWN_CHANCE_PERCENT := 35

var world_seed: WorldSeed
var _region_salt: int = 0
var _ridge_noise: FastNoiseLite


func _init(p_world_seed: WorldSeed) -> void:
	world_seed = p_world_seed
	_region_salt = WorldSeed.fnv1a_32("%s::gigant_berg_v1" % world_seed.seed_string)
	_ridge_noise = FastNoiseLite.new()
	_ridge_noise.seed = _region_salt
	_ridge_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridge_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_ridge_noise.fractal_octaves = 4
	_ridge_noise.frequency = 0.018


## Gibt {} zurueck, wenn die Region keinen Gigant-Berg enthaelt.
func get_mountain_in_region(rx: int, rz: int) -> Dictionary:
	var h := WorldSeed.hash_2d(rx, rz, _region_salt)
	# In der zentralen Region (0,0) garantiert ein Exemplar ausserhalb des Mindestabstands,
	# damit jede Welt einen imposanten Gigant-Berg als Landmarke besitzt;
	# alle weiteren Regionen folgen streng der niedrigen Zufalls-Wahrscheinlichkeit.
	var force_landmark := (rx == 0 and rz == 0)
	if not force_landmark and (h % 100) >= SPAWN_CHANCE_PERCENT:
		return {}

	var h2 := WorldSeed.hash_2d(rx + 17, rz - 29, _region_salt)
	var h3 := WorldSeed.hash_2d(rx - 41, rz + 13, _region_salt)

	var local_cx := int(posmod(h, REGION_CHUNKS))
	var local_cz := int(posmod(h2, REGION_CHUNKS))
	var cx := rx * REGION_CHUNKS + local_cx
	var cz := rz * REGION_CHUNKS + local_cz

	# Mindestabstand zum Spawnpunkt (0,0) erzwingen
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


## Berechnet die zusaetzliche Gigant-Berg-Hoehe und ob der Punkt zum Sonder-Chunk gehoert.
func sample_column(wx: int, wz: int) -> Dictionary:
	var rx := int(floor(float(wx) / float(REGION_CHUNKS * 16)))
	var rz := int(floor(float(wz) / float(REGION_CHUNKS * 16)))
	var best_boost := 0.0
	var is_gigant := false
	var chunk_coord := Vector2i.ZERO

	# Nachbarregionen pruefen, damit ein Berg nahe der Regionsgrenze nicht abgeschnitten wird
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var m := get_mountain_in_region(rx + dx, rz + dz)
			if m.is_empty():
				continue
			var d := Vector2(float(wx) - float(m["center_wx"]), float(wz) - float(m["center_wz"])).length()
			var r := float(m["radius"])
			if d >= r:
				continue
			var t := 1.0 - (d / r)
			var profile := pow(t, 1.55)
			var ridge := 0.84 + 0.24 * (1.0 - absf(_ridge_noise.get_noise_2d(float(wx), float(wz))))
			var target_boost := float(int(m["peak_y"]) - 64) * profile * ridge
			if target_boost > best_boost:
				best_boost = target_boost
				is_gigant = t > 0.14
				chunk_coord = m["chunk"]

	return {
		"boost": best_boost,
		"is_gigant": is_gigant,
		"chunk": chunk_coord
	}


## Findet den naechsten Gigant-Berg rund um einen Chunk (fuer Debug-Overlay F3).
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
