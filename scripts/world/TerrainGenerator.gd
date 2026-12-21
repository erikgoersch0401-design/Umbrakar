class_name TerrainGenerator
extends RefCounted

## Prozeduraler Weltgenerator im Code (kein Welteditor).
## Unveraenderliche FastNoiseLite-Instanzen -> 100 % thread-safe in WorkerThreadPool.

const CHUNK_SIZE := 16
const CHUNK_HEIGHT := 256
const SEA_LEVEL := 64

const BIOME_SHORE := 0
const BIOME_PLAINS := 1
const BIOME_FOREST := 2
const BIOME_MOUNTAIN := 3
const BIOME_GIGANT := 4

var world_seed: WorldSeed
var gigant_mountain: GigantMountain
var _continent_noise: FastNoiseLite
var _mountain_noise: FastNoiseLite
var _forest_noise: FastNoiseLite
var _detail_noise: FastNoiseLite


func _init(seed_str: String = "482917305") -> void:
	world_seed = WorldSeed.new(seed_str)
	gigant_mountain = GigantMountain.new(world_seed)

	_continent_noise = FastNoiseLite.new()
	_continent_noise.seed = world_seed.elevation_seed
	_continent_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_continent_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_continent_noise.fractal_octaves = 3
	_continent_noise.frequency = 0.0042

	_mountain_noise = FastNoiseLite.new()
	_mountain_noise.seed = world_seed.mountain_seed
	_mountain_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_mountain_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_mountain_noise.fractal_octaves = 4
	_mountain_noise.frequency = 0.0068

	_forest_noise = FastNoiseLite.new()
	_forest_noise.seed = world_seed.forest_seed
	_forest_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_forest_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_forest_noise.fractal_octaves = 2
	_forest_noise.frequency = 0.0110

	_detail_noise = FastNoiseLite.new()
	_detail_noise.seed = world_seed.detail_seed
	_detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_detail_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_detail_noise.fractal_octaves = 2
	_detail_noise.frequency = 0.0320


static func local_index(lx: int, y: int, lz: int) -> int:
	return lx + (lz << 4) + (y << 8)


func get_column_info(wx: int, wz: int) -> Dictionary:
	var cont := _continent_noise.get_noise_2d(float(wx), float(wz))
	var m_raw := _mountain_noise.get_noise_2d(float(wx), float(wz))
	var ridged := 1.0 - absf(m_raw)
	var mount_mask := clampf((cont + 0.08) * 1.45, 0.0, 1.0)
	var mount_boost := pow(clampf((ridged - 0.42) / 0.58, 0.0, 1.0), 1.65) * 68.0 * mount_mask
	var detail := _detail_noise.get_noise_2d(float(wx), float(wz)) * 3.8

	var gigant_info := gigant_mountain.sample_column(wx, wz)
	var gigant_boost := float(gigant_info["boost"])
	var is_gigant := bool(gigant_info["is_gigant"])

	var h_float := float(SEA_LEVEL) + cont * 17.5 + maxf(mount_boost, gigant_boost) + detail + 3.0
	var surface_y := clampi(int(round(h_float)), 24, 240)

	var is_mountain := is_gigant or surface_y >= SEA_LEVEL + 26 or mount_boost > 18.0
	var forest_val := _forest_noise.get_noise_2d(float(wx), float(wz))

	var biome := BIOME_PLAINS
	if is_gigant:
		biome = BIOME_GIGANT
	elif surface_y <= SEA_LEVEL + 2:
		biome = BIOME_SHORE
	elif is_mountain:
		biome = BIOME_MOUNTAIN
	elif forest_val > -0.04:
		biome = BIOME_FOREST

	var has_tree := false
	var tree_height := 0
	if biome == BIOME_FOREST and surface_y >= SEA_LEVEL + 3 and surface_y <= SEA_LEVEL + 28:
		var lx := posmod(wx, CHUNK_SIZE)
		var lz := posmod(wz, CHUNK_SIZE)
		if lx >= 2 and lx <= 13 and lz >= 2 and lz <= 13:
			var th := WorldSeed.hash_2d(wx, wz, world_seed.tree_seed)
			var chance_mod := 13 if forest_val > 0.14 else 17
			if (th % chance_mod) == 0 and (lx % 3 == 0 or lz % 3 == 0):
				has_tree = true
				tree_height = 5 + (th % 3)

	return {
		"surface_y": surface_y,
		"biome": biome,
		"is_mountain": is_mountain,
		"is_gigant": is_gigant,
		"has_tree": has_tree,
		"tree_height": tree_height
	}


func _shore_block_for(wx: int, wz: int) -> int:
	var n := _detail_noise.get_noise_2d(float(wx) * 1.8, float(wz) * 1.8)
	return BlockRegistry.GRAVEL if n > 0.24 else BlockRegistry.SAND


func get_base_block(wx: int, y: int, wz: int) -> int:
	if y < 0 or y >= CHUNK_HEIGHT:
		return BlockRegistry.AIR
	if y == 0:
		return BlockRegistry.BEDROCK
	var info := get_column_info(wx, wz)
	var sy := int(info["surface_y"])
	if y > sy:
		if y <= SEA_LEVEL:
			return BlockRegistry.WATER
		return BlockRegistry.AIR
	if y == sy:
		if sy <= SEA_LEVEL + 2:
			return _shore_block_for(wx, wz)
		if sy >= 114:
			return BlockRegistry.SNOW
		if sy >= SEA_LEVEL + 26 or bool(info["is_gigant"]):
			return BlockRegistry.STONE
		return BlockRegistry.GRASS
	if y >= sy - 3:
		if sy <= SEA_LEVEL + 2:
			return _shore_block_for(wx, wz)
		if sy >= SEA_LEVEL + 26 or bool(info["is_gigant"]):
			return BlockRegistry.STONE
		return BlockRegistry.DIRT
	return BlockRegistry.STONE


func generate_chunk_voxels(cx: int, cz: int) -> Dictionary:
	var voxels := PackedByteArray()
	voxels.resize(CHUNK_SIZE * CHUNK_SIZE * CHUNK_HEIGHT)

	var base_wx := cx * CHUNK_SIZE
	var base_wz := cz * CHUNK_SIZE
	var min_surface_y := CHUNK_HEIGHT
	var max_non_air_y := SEA_LEVEL
	var tree_sites: Array[Vector3i] = []

	for lz in CHUNK_SIZE:
		for lx in CHUNK_SIZE:
			var wx := base_wx + lx
			var wz := base_wz + lz
			var info := get_column_info(wx, wz)
			var sy := int(info["surface_y"])
			if sy < min_surface_y:
				min_surface_y = sy
			if sy > max_non_air_y:
				max_non_air_y = sy

			var top_block := BlockRegistry.GRASS
			var filler_block := BlockRegistry.DIRT
			if sy <= SEA_LEVEL + 2:
				var sb := _shore_block_for(wx, wz)
				top_block = sb
				filler_block = sb
			elif sy >= 114:
				top_block = BlockRegistry.SNOW
				filler_block = BlockRegistry.STONE
			elif sy >= SEA_LEVEL + 26 or bool(info["is_gigant"]):
				top_block = BlockRegistry.STONE
				filler_block = BlockRegistry.STONE

			voxels[local_index(lx, 0, lz)] = BlockRegistry.BEDROCK
			var dirt_start := maxi(1, sy - 3)
			for y in range(1, dirt_start):
				voxels[local_index(lx, y, lz)] = BlockRegistry.STONE
			for y in range(dirt_start, sy):
				voxels[local_index(lx, y, lz)] = filler_block
			voxels[local_index(lx, sy, lz)] = top_block

			if sy < SEA_LEVEL:
				for y in range(sy + 1, SEA_LEVEL + 1):
					voxels[local_index(lx, y, lz)] = BlockRegistry.WATER

			if bool(info["has_tree"]) and top_block == BlockRegistry.GRASS:
				tree_sites.append(Vector3i(lx, sy + 1, lz))

	# Deterministische Nadelbaeume (bleiben sauber innerhalb des Chunks)
	for site in tree_sites:
		var wx := base_wx + site.x
		var wz := base_wz + site.z
		var h_val := 5 + (WorldSeed.hash_2d(wx, wz, world_seed.tree_seed) % 3)
		_place_pine_tree(voxels, site.x, site.y, site.z, h_val)
		var top_y := site.y + h_val + 1
		if top_y > max_non_air_y:
			max_non_air_y = top_y

	return {
		"voxels": voxels,
		"min_surface_y": min_surface_y,
		"max_non_air_y": mini(CHUNK_HEIGHT - 1, max_non_air_y)
	}


func _place_pine_tree(voxels: PackedByteArray, lx: int, base_y: int, lz: int, height: int) -> void:
	for dy in height:
		var y := base_y + dy
		if y >= CHUNK_HEIGHT - 2:
			break
		voxels[local_index(lx, y, lz)] = BlockRegistry.WOOD

	var crown_start := base_y + maxi(2, height - 3)
	for layer in range(4):
		var y := crown_start + layer
		if y >= CHUNK_HEIGHT - 1:
			break
		var radius := 2 if layer < 2 else (1 if layer == 2 else 0)
		for dz in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if radius == 2 and absi(dx) == 2 and absi(dz) == 2:
					continue
				var tx := lx + dx
				var tz := lz + dz
				if tx < 0 or tx >= CHUNK_SIZE or tz < 0 or tz >= CHUNK_SIZE:
					continue
				var idx := local_index(tx, y, tz)
				if voxels[idx] == BlockRegistry.AIR:
					voxels[idx] = BlockRegistry.LEAVES

	var tip_y := crown_start + 4
	if tip_y < CHUNK_HEIGHT:
		var tip_idx := local_index(lx, tip_y, lz)
		if voxels[tip_idx] == BlockRegistry.AIR:
			voxels[tip_idx] = BlockRegistry.LEAVES


## Sucht spiralförmig einen trockenen, moeglichst offenen & flachen Grasplatz mit Ausblick.
func find_spawn_position() -> Vector3:
	var best_pos := Vector3.ZERO
	var best_score := 999999
	for radius in range(0, 96, 3):
		for dz in range(-radius, radius + 1, 3):
			for dx in range(-radius, radius + 1, 3):
				if radius > 0 and absi(dx) != radius and absi(dz) != radius:
					continue
				var info := get_column_info(dx, dz)
				var sy := int(info["surface_y"])
				if sy < SEA_LEVEL + 2 or sy > SEA_LEVEL + 16 or bool(info["has_tree"]):
					continue
				if get_base_block(dx, sy, dz) != BlockRegistry.GRASS:
					continue
				var max_diff := 0
				for ndz in [-3, 0, 3]:
					for ndx in [-3, 0, 3]:
						if ndx == 0 and ndz == 0:
							continue
						var ny := int(get_column_info(dx + ndx, dz + ndz)["surface_y"])
						max_diff = maxi(max_diff, absi(ny - sy))
				if max_diff < best_score:
					best_score = max_diff
					best_pos = Vector3(float(dx) + 0.5, float(sy) + 1.05, float(dz) + 0.5)
					if best_score <= 1:
						return best_pos
	if best_score < 999999:
		return best_pos
	var fallback := get_column_info(0, 0)
	var fsy := maxi(SEA_LEVEL + 2, int(fallback["surface_y"]))
	return Vector3(0.5, float(fsy) + 1.05, 0.5)
