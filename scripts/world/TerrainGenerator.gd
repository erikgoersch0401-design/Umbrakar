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
const BIOME_GLIMMER := 5
const BIOME_FUTURO := 6
const BIOME_CRYSTAL_SHORE := 7
const BIOME_ASH_FOREST := 8
const BIOME_BEECH_FOREST := 9
const BIOME_FIRE_CAVE := 10
const BIOME_SAND_MOUNTAIN := 11
const BIOME_DWARF_FOREST := 12
const BIOME_FAUST_CAVE := 13
const BIOME_ORVEX_CAVERN := 14
# Temperatur-Uebergangsbiome (v0.20.0):
const BIOME_FROST_TUNDRA := 15
const BIOME_ALPINE_MEADOW := 16
const BIOME_STEPPE := 17
const BIOME_ASH_BORDER := 18
const BIOME_OCEAN := 19

const VORGRATH_NEST_CHANCE_PERCENT := 5
const VORGRATH_NEST_EXCLUSION_CHUNKS := 70

# Biom-Groesse berechnet aus realer Sprint-Geschwindigkeit (PlayerController.SPRINT_SPEED = 9.8 m/s, Chunk = 16 m):
#   2 Min. (120 s) = 1.176 m -> 74 Chunks Minimum je Richtung (13 Chunks waeren nur ~21 s!)
#   6 Min. (360 s) = 3.528 m -> 221 Chunks Maximum je Richtung
const BIOME_MIN_SPRINT_SECONDS := 120.0
const BIOME_MAX_SPRINT_SECONDS := 360.0
const BIOME_MIN_CHUNKS := 74
const BIOME_MAX_CHUNKS := 221

# 15 intakte begehbare Oberflaechen-Biome (ohne Hoehlen-Ebenen, Gigant-Overlay & tiefes Meer) -> je 6,67 % Startchance
const SPAWN_BIOMES: Array[int] = [
	BIOME_SHORE, BIOME_PLAINS, BIOME_FOREST, BIOME_MOUNTAIN,
	BIOME_GLIMMER, BIOME_FUTURO, BIOME_CRYSTAL_SHORE, BIOME_ASH_FOREST,
	BIOME_BEECH_FOREST, BIOME_SAND_MOUNTAIN, BIOME_DWARF_FOREST,
	BIOME_FROST_TUNDRA, BIOME_ALPINE_MEADOW, BIOME_STEPPE, BIOME_ASH_BORDER
]

# 3 Biomgroessen (40 % + 40 % + 20 % = 100 %): Schnitt = 2,00 Doerfer pro Biom!
const MACRO_CELL_SIZE := 2360.0
const BIOME_SIZE_SMALL := 0
const BIOME_SIZE_MEDIUM := 1
const BIOME_SIZE_LARGE := 2

const BIOME_SIZE_TIERS := [
	{
		"id": 0,
		"name": "Klein",
		"share_percent": 40,
		"max_villages": 1,
		"min_village_sep_m": 0.0,
		"weight_r": 0.0,
		"target_chunks_min": 74,
		"target_chunks_max": 120,
	},
	{
		"id": 1,
		"name": "Mittel",
		"share_percent": 40,
		"max_villages": 2,
		"min_village_sep_m": 450.0,
		"weight_r": 1000.0,
		"target_chunks_min": 120,
		"target_chunks_max": 165,
	},
	{
		"id": 2,
		"name": "Gross",
		"share_percent": 20,
		"max_villages": 4,
		"min_village_sep_m": 550.0,
		"weight_r": 1420.0,
		"target_chunks_min": 165,
		"target_chunks_max": 221,
	},
]

const ICE_NONE := "none"
const ICE_THIN := "thin"   # -5..0 Grad C: gefroren, bricht unter Spieler ein
const ICE_SOLID := "solid" # < -5 Grad C (z.B. -6, -7 Grad): traegt Spieler sicher, kein Einbruch

var world_seed: WorldSeed
var gigant_mountain: GigantMountain
var start_biome: int = BIOME_PLAINS
var _large_parity_x: int = 0
var _large_parity_z: int = 0
var _macro_cell_cache: Dictionary = {}
var _macro_cache_mutex := Mutex.new()
var _continent_noise: FastNoiseLite
var _mountain_noise: FastNoiseLite
var _forest_noise: FastNoiseLite
var _detail_noise: FastNoiseLite
var _cave_noise: FastNoiseLite
var _cavern_noise: FastNoiseLite
var _biome_region_noise: FastNoiseLite
var _biome_variant_noise: FastNoiseLite
var _temp_noise: FastNoiseLite
var _moist_noise: FastNoiseLite
var _ridge_erosion_noise: FastNoiseLite
var _micro_relief_noise: FastNoiseLite
var _spawn_cache_valid: bool = false
var _cached_spawn_pos: Vector3 = Vector3.ZERO
var _hollow_entrance_wx: float = 24.0
var _hollow_entrance_wz: float = 16.0
var _hollow_chamber_y: float = 38.0


static func get_biome_name(biome_id: int) -> String:
	match biome_id:
		BIOME_SHORE: return "Naturstrand"
		BIOME_PLAINS: return "Wiesen & Hochland"
		BIOME_FOREST: return "Fichtenwald"
		BIOME_MOUNTAIN: return "Gebirge"
		BIOME_GIGANT: return "Gigant-Berg"
		BIOME_GLIMMER: return "Glimmer-Hain"
		BIOME_FUTURO: return "Futuro-Sektor"
		BIOME_CRYSTAL_SHORE: return "Glimmerstrand"
		BIOME_ASH_FOREST: return "Ascheforst"
		BIOME_BEECH_FOREST: return "Buchenwald"
		BIOME_FIRE_CAVE: return "Feuerhöhle"
		BIOME_SAND_MOUNTAIN: return "Sandgebirge"
		BIOME_DWARF_FOREST: return "Zwergenwald"
		BIOME_FAUST_CAVE: return "Faust-Höhle"
		BIOME_ORVEX_CAVERN: return "Orvex-Kaverne"
		BIOME_FROST_TUNDRA: return "Frosttundra"
		BIOME_ALPINE_MEADOW: return "Bergwiese"
		BIOME_STEPPE: return "Steppe & Savanne"
		BIOME_ASH_BORDER: return "Aschensaum"
		BIOME_OCEAN: return "Meer"
		_: return "Fichtenwald"


static func get_biome_temperature_class(biome_id: int) -> Dictionary:
	match biome_id:
		BIOME_GIGANT, BIOME_MOUNTAIN:
			return {"zone": "kalt", "temp_min_c": -12, "temp_max_c": 2}
		BIOME_FROST_TUNDRA:
			return {"zone": "kalt", "temp_min_c": -6, "temp_max_c": 6}
		BIOME_FOREST, BIOME_ALPINE_MEADOW, BIOME_DWARF_FOREST:
			return {"zone": "kuehl", "temp_min_c": 4, "temp_max_c": 15}
		BIOME_PLAINS, BIOME_BEECH_FOREST, BIOME_SHORE, BIOME_OCEAN:
			return {"zone": "gemaessigt", "temp_min_c": 10, "temp_max_c": 21}
		BIOME_STEPPE, BIOME_GLIMMER, BIOME_CRYSTAL_SHORE, BIOME_FUTURO:
			return {"zone": "warm", "temp_min_c": 20, "temp_max_c": 31}
		BIOME_SAND_MOUNTAIN, BIOME_ASH_BORDER:
			return {"zone": "heiss", "temp_min_c": 28, "temp_max_c": 40}
		BIOME_ASH_FOREST, BIOME_FIRE_CAVE:
			return {"zone": "heiss", "temp_min_c": 34, "temp_max_c": 48}
		_:
			return {"zone": "gemaessigt", "temp_min_c": 12, "temp_max_c": 22}


static func get_ice_state_for_temp(temp_c: float) -> String:
	if temp_c < -5.0:
		return ICE_SOLID
	if temp_c < 0.0:
		return ICE_THIN
	return ICE_NONE


static func get_biome_catalog_key(biome_id: int, hash_val: int = 0) -> String:
	match biome_id:
		BIOME_SHORE, BIOME_OCEAN: return "strand"
		BIOME_PLAINS, BIOME_ALPINE_MEADOW: return "buchenwald" if (hash_val & 1) == 0 else "fichtenwald"
		BIOME_FOREST, BIOME_FROST_TUNDRA: return "fichtenwald"
		BIOME_MOUNTAIN: return "berg"
		BIOME_GIGANT: return "berg"
		BIOME_GLIMMER: return "glimmer"
		BIOME_FUTURO: return "futuro"
		BIOME_CRYSTAL_SHORE: return "kristallstrand"
		BIOME_ASH_FOREST, BIOME_ASH_BORDER: return "ascheforst"
		BIOME_BEECH_FOREST: return "buchenwald"
		BIOME_FIRE_CAVE: return "feuerhoehle"
		BIOME_SAND_MOUNTAIN, BIOME_STEPPE: return "sandgebirge"
		BIOME_DWARF_FOREST: return "zwergenwald"
		BIOME_FAUST_CAVE: return "berg"
		BIOME_ORVEX_CAVERN: return "glimmer"
		_: return "fichtenwald"


func _init(seed_str: String = "482917305") -> void:
	UndergroundLayerSystem.ensure_loaded()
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

	_cave_noise = FastNoiseLite.new()
	_cave_noise.seed = WorldSeed.fnv1a_32("%s::hollow_caves_v1" % seed_str)
	_cave_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_cave_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_cave_noise.fractal_octaves = 2
	_cave_noise.frequency = 0.0340

	_cavern_noise = FastNoiseLite.new()
	_cavern_noise.seed = WorldSeed.fnv1a_32("%s::hollow_caverns_v1" % seed_str)
	_cavern_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_cavern_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_cavern_noise.fractal_octaves = 2
	_cavern_noise.frequency = 0.0170

	_biome_region_noise = FastNoiseLite.new()
	_biome_region_noise.seed = WorldSeed.fnv1a_32("%s::biome_region_v1" % seed_str)
	_biome_region_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_biome_region_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_biome_region_noise.fractal_octaves = 2
	_biome_region_noise.frequency = 0.00028

	_biome_variant_noise = FastNoiseLite.new()
	_biome_variant_noise.seed = WorldSeed.fnv1a_32("%s::biome_variant_v1" % seed_str)
	_biome_variant_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_biome_variant_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_biome_variant_noise.fractal_octaves = 2
	_biome_variant_noise.frequency = 0.00038

	# Grosse, zusammenhaengende Klimazonen (74-221 Chunks = 2-6 Min. Sprinten bei 9.8 m/s)
	_temp_noise = FastNoiseLite.new()
	_temp_noise.seed = WorldSeed.fnv1a_32("%s::climate_temp_v1" % seed_str)
	_temp_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_temp_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_temp_noise.fractal_octaves = 2
	_temp_noise.frequency = 0.00021

	_moist_noise = FastNoiseLite.new()
	_moist_noise.seed = WorldSeed.fnv1a_32("%s::climate_moist_v1" % seed_str)
	_moist_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_moist_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_moist_noise.fractal_octaves = 2
	_moist_noise.frequency = 0.00026

	_ridge_erosion_noise = FastNoiseLite.new()
	_ridge_erosion_noise.seed = WorldSeed.fnv1a_32("%s::ridge_erosion_v1" % seed_str)
	_ridge_erosion_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridge_erosion_noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge_erosion_noise.fractal_octaves = 4
	_ridge_erosion_noise.frequency = 0.0155

	_micro_relief_noise = FastNoiseLite.new()
	_micro_relief_noise.seed = WorldSeed.fnv1a_32("%s::micro_relief_v1" % seed_str)
	_micro_relief_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_micro_relief_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_micro_relief_noise.fractal_octaves = 3
	_micro_relief_noise.frequency = 0.0620

	var sb_hash := WorldSeed.fnv1a_32("%s::spawn_biome_uniform_v1" % seed_str)
	start_biome = SPAWN_BIOMES[posmod(sb_hash, SPAWN_BIOMES.size())]
	_large_parity_x = (world_seed.master_hash >> 3) & 1
	_large_parity_z = (world_seed.master_hash >> 4) & 1
	_align_climate_offset_for_start_biome()
	_macro_cell_cache.clear()
	for mc_z in range(-4, 5):
		for mc_x in range(-4, 5):
			_macro_cell_cache[Vector2i(mc_x, mc_z)] = _compute_macro_cell_by_grid(mc_x, mc_z)

	var eh := WorldSeed.hash_2d(7, -11, world_seed.master_hash)
	var base_ang := float(eh % 360) * (PI / 180.0)
	var best_x := cos(base_ang) * 26.0
	var best_z := sin(base_ang) * 26.0
	var best_sy := -999
	var found_dry := false
	for rad_v in [26.0, 36.0, 48.0, 62.0, 78.0]:
		var rad: float = float(rad_v)
		for step_i in 24:
			var ang: float = base_ang + float(step_i) * (TAU / 24.0)
			var cx_e: float = cos(ang) * rad
			var cz_e: float = sin(ang) * rad
			var sy_e: int = int(get_column_info(int(round(cx_e)), int(round(cz_e)))["surface_y"])
			if sy_e > best_sy:
				best_sy = sy_e
				best_x = cx_e
				best_z = cz_e
			if sy_e >= SEA_LEVEL + 6:
				var ok_ring := true
				for off in [Vector2(7, 0), Vector2(-7, 0), Vector2(0, 7), Vector2(0, -7)]:
					var nsy := int(get_column_info(int(round(cx_e + off.x)), int(round(cz_e + off.y)))["surface_y"])
					if nsy < SEA_LEVEL + 4:
						ok_ring = false
						break
				if ok_ring:
					best_x = cx_e
					best_z = cz_e
					found_dry = true
					break
		if found_dry:
			break
	_hollow_entrance_wx = best_x
	_hollow_entrance_wz = best_z


func get_hollow_entrance_pos() -> Vector3:
	var sy := int(get_column_info(int(round(_hollow_entrance_wx)), int(round(_hollow_entrance_wz)))["surface_y"])
	return Vector3(_hollow_entrance_wx, float(sy), _hollow_entrance_wz)


## Kontinuierliches 3D-Dichtefeld fuer Smooth Surface Nets (< 0 Luft, >= 0 Fels/Boden).
## Enthaelt echte 3D-Hollow-Hoehlen, Ueberhaenge und einen garantierten trockenen Einsturz-Schacht nahe dem Spawn.
func sample_density_with_surface(wx: float, wy: float, wz: float, surface_y: float) -> float:
	if wy <= 5.0:
		return 10.0
	if wy >= float(CHUNK_HEIGHT - 2):
		return -10.0

	var d := surface_y - wy

	# Garantiertes Hollow-Grottenportal (horizontal begehbar in Fels-/Hangflanke mit Ueberhang) + darunterliegende Halle
	var ex := wx - _hollow_entrance_wx
	var ez := wz - _hollow_entrance_wz
	var e_dist_sq := ex * ex + ez * ez
	var allow_entrance := surface_y >= float(SEA_LEVEL + 3)
	if e_dist_sq < 32.0 * 32.0:
		# Horizontaler gewoelbter Grotten-Eingang (Breite ~7 m, Hoehe ~5.5 m) mit begehbarer Rampe in die Halle
		if allow_entrance and wy >= _hollow_chamber_y - 3.0 and wy <= surface_y + 2.0:
			var t_desc := clampf((surface_y - wy) / maxf(1.0, surface_y - _hollow_chamber_y), 0.0, 1.0)
			var tunnel_cx := _hollow_entrance_wx - t_desc * 12.0
			var tunnel_cz := _hollow_entrance_wz - t_desc * 4.0
			var portal_y := lerpf(surface_y - 2.2, _hollow_chamber_y + 1.5, t_desc)
			var dx_p := (wx - tunnel_cx) / 4.2
			var dz_p := (wz - tunnel_cz) / 3.8
			var dy_p := (wy - portal_y) / 3.4
			var arch_d := sqrt(dx_p * dx_p * 0.55 + dz_p * dz_p + maxf(0.0, dy_p) * dy_p * 1.15)
			if wx <= _hollow_entrance_wx + 6.5 and arch_d < 1.15:
				var g_noise := _cave_noise.get_noise_3d(wx * 1.3, wy * 1.3, wz * 1.3) * 0.16
				d = minf(d, (arch_d - 1.0 + g_noise) * 3.6)
			# Vorplatz / Rampe direkt vor dem Grotten-Portal leicht abflachen
			var fore_dx := wx - (_hollow_entrance_wx + 5.0)
			var fore_dz := wz - _hollow_entrance_wz
			var fore_r := sqrt(fore_dx * fore_dx + fore_dz * fore_dz)
			if fore_r < 8.5 and wy > surface_y - 3.5:
				var ramp_y := surface_y - (1.0 - fore_r / 8.5) * 2.4
				d = minf(d, ramp_y - wy)
		# Grosse Hollow-Halle unter dem Grotten-Eingang (mit sicherer Decke unter Seen/Meer!)
		if wy < float(SEA_LEVEL - 5) or allow_entrance:
			var ch_x := wx - (_hollow_entrance_wx - 10.0)
			var ch_z := wz - (_hollow_entrance_wz - 3.0)
			var chamber_y_diff := (wy - _hollow_chamber_y) * 1.35
			var chamber_d := sqrt(ch_x * ch_x + ch_z * ch_z + chamber_y_diff * chamber_y_diff)
			if chamber_d < 24.0 and wy <= minf(surface_y - 7.0, float(SEA_LEVEL - 4) if not allow_entrance else surface_y):
				var c_carve := chamber_d - 18.0 + _cave_noise.get_noise_3d(wx * 1.1, wy * 1.2, wz * 1.1) * 3.8
				d = minf(d, c_carve)

	# Geschichteter 4-Zonen-Untergrund ("halbe Loesung"):
	#   1) Bedrock (Y <= 7): komplett massiv
	#   2) Feuerhoehle (Y = 8..25): grosse vulkanische Hallen & Lavagaenge mit flachem Basaltboden
	#   3) Massive Fels-Trennschicht (Y = 26..33): 8 m komplett gefuellte Gesteinsschicht!
	#   4) Obere Hollow-Hoehlen (Y = 34..min(surface_y-10, 54)): sicher unter massiver Oberkruste & Seeboden

	# Schicht 4: Tiefe Feuerhoehle (Y = 8..25) — nie naeher als 10 m an der Oberflaeche!
	if wy > 7.5 and wy < 25.5 and wy < surface_y - 10.0:
		var fc_floor_fade := clampf((wy - 7.5) / 3.0, 0.0, 1.0)
		var fc_ceil_fade := clampf((25.5 - wy) / 3.5, 0.0, 1.0)
		var fc_mask := fc_floor_fade * fc_ceil_fade
		var fc_cavern := _cavern_noise.get_noise_3d(wx * 0.92 + 73.0, wy * 1.15, wz * 0.92 - 41.0)
		var fc_tunnel := absf(_cave_noise.get_noise_3d(wx * 0.85 - 29.0, wy * 0.95, wz * 0.85 + 63.0))
		if fc_cavern > 0.14 and fc_mask > 0.05:
			d = minf(d, -((fc_cavern - 0.14) * 18.0 * fc_mask))
		if fc_tunnel < 0.115 and fc_mask > 0.05:
			d = minf(d, -((0.115 - fc_tunnel) * 32.0 * fc_mask))
		# Flacher vulkanischer Magma-/Basaltboden bei Y ~ 10.5..11.5 in offenen Kammern
		if wy < 11.2 and d < 0.0:
			d = maxf(d, (11.2 - wy) * 2.2)

	# Schicht 3: Komplett massiv gefuellte Fels-Trennschicht (Y = 26..33)
	if wy >= 26.0 and wy <= 33.0:
		if e_dist_sq > 24.0 * 24.0 and not _is_orvex_pocket(wx, wz):
			d = maxf(d, 4.8)

	# Orvex-Kaverne: gewaltige gewoelbte Tiefenhallen mit Saeulen (nie naeher als 10 m an der Oberflaeche!)
	if wy > 13.5 and wy < 42.5 and wy < surface_y - 10.0 and _is_orvex_pocket(wx, wz):
		var o_floor := clampf((wy - 13.5) / 4.0, 0.0, 1.0)
		var o_ceil := clampf((42.5 - wy) / 6.0, 0.0, 1.0)
		var o_mask := o_floor * o_ceil
		var o_cav := _cavern_noise.get_noise_3d(wx * 0.65 - 117.0, wy * 0.85, wz * 0.65 + 89.0)
		if o_cav > -0.10 and o_mask > 0.08:
			d = minf(d, -((o_cav + 0.10) * 16.0 * o_mask))
		if wy < 16.5 and d < 0.0:
			d = maxf(d, (16.5 - wy) * 2.4)

	# Schicht 2: Obere Hollow- / Faust-Hoehlen (erst ab Schicht "fels", >= 10 m unter Oberboden -> KEINE Hoehlen in Erdschicht!)
	var max_cave_y := minf(surface_y - 10.0, 54.0)
	if surface_y <= float(SEA_LEVEL + 3):
		max_cave_y = minf(max_cave_y, float(SEA_LEVEL - 6))
	if wy > 33.5 and wy < max_cave_y and UndergroundLayerSystem.is_cave_allowed(wy, surface_y):
		if e_dist_sq > 14.0 * 14.0 or wy < surface_y - 12.0:
			var depth_fade := clampf((max_cave_y - wy) / 6.0, 0.0, 1.0)
			var floor_fade := clampf((wy - 33.5) / 4.5, 0.0, 1.0)
			var cavern_val := _cavern_noise.get_noise_3d(wx, wy * 1.35, wz)
			var worm_val := absf(_cave_noise.get_noise_3d(wx, wy, wz))
			var mask := depth_fade * floor_fade
			if cavern_val > 0.28 and mask > 0.05:
				d = minf(d, -((cavern_val - 0.28) * 14.0 * mask))
			if worm_val < 0.085 and mask > 0.05:
				d = minf(d, -((0.085 - worm_val) * 34.0 * mask))

	return d


func get_surface_height_smooth(wx: float, wz: float) -> float:
	var ix := int(floor(wx))
	var iz := int(floor(wz))
	var tx := wx - float(ix)
	var tz := wz - float(iz)
	var h00 := float(get_column_info(ix, iz).get("surface_y_f", float(SEA_LEVEL)))
	var h10 := float(get_column_info(ix + 1, iz).get("surface_y_f", float(SEA_LEVEL)))
	var h01 := float(get_column_info(ix, iz + 1).get("surface_y_f", float(SEA_LEVEL)))
	var h11 := float(get_column_info(ix + 1, iz + 1).get("surface_y_f", float(SEA_LEVEL)))
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func sample_density(wx: float, wy: float, wz: float) -> float:
	var sy := get_surface_height_smooth(wx, wz)
	return sample_density_with_surface(wx, wy, wz, sy)


static func local_index(lx: int, y: int, lz: int) -> int:
	return lx + (lz << 4) + (y << 8)


func get_column_info(wx: int, wz: int) -> Dictionary:
	# Sanftes Domain-Warping -> asymmetrische, natuerliche Landformen statt runder Kuppeln
	var warp_x := _detail_noise.get_noise_2d(float(wx) * 0.55 + 31.0, float(wz) * 0.55 - 19.0) * 14.0
	var warp_z := _detail_noise.get_noise_2d(float(wx) * 0.55 - 23.0, float(wz) * 0.55 + 43.0) * 14.0
	var cont := _continent_noise.get_noise_2d(float(wx) + warp_x, float(wz) + warp_z)
	var m_raw := _mountain_noise.get_noise_2d(float(wx) + warp_x * 0.6, float(wz) + warp_z * 0.6)
	var ridged := 1.0 - absf(m_raw)
	var mount_mask := clampf((cont + 0.16) * 1.35, 0.0, 1.0)
	var mount_t := clampf((ridged - 0.30) / 0.70, 0.0, 1.0)
	var mount_boost := pow(mount_t, 1.18) * 48.0 * mount_mask
	var detail := _detail_noise.get_noise_2d(float(wx), float(wz)) * 2.8
	var erosion := _ridge_erosion_noise.get_noise_2d(float(wx), float(wz))
	var gully := (1.0 - absf(erosion))
	var micro := _micro_relief_noise.get_noise_2d(float(wx), float(wz)) * 1.15

	var gigant_info := gigant_mountain.sample_column(wx, wz)
	var gigant_boost := float(gigant_info["boost"])
	var is_gigant := bool(gigant_info["is_gigant"])

	var reg := _biome_region_noise.get_noise_2d(float(wx), float(wz))
	var var_n := _biome_variant_noise.get_noise_2d(float(wx), float(wz))
	var dist_sq := float(wx * wx + wz * wz)
	var outside_spawn := dist_sq >= 55.0 * 55.0

	# Sandgebirge: weiche windgeformte Duenen-Kaemme (keine steilen V-Knicke!)
	var spawn_fade_e := clampf((sqrt(dist_sq) - 42.0) / 26.0, 0.0, 1.0)
	var sand_m_blend := (
		clampf((reg + 0.31) / 0.09, 0.0, 1.0)
		* clampf((-reg - 0.08) / 0.09, 0.0, 1.0)
		* clampf((var_n - 0.02) / 0.14, 0.0, 1.0)
		* spawn_fade_e
	)
	var sand_m_zone := sand_m_blend > 0.30
	var dune_boost := 0.0
	if sand_m_blend > 0.001:
		var dune_phase := float(wx) * 0.036 + float(wz) * 0.020 + _detail_noise.get_noise_2d(float(wx) * 0.45, float(wz) * 0.45) * 1.9
		var ridge_wave := clampf(0.5 + 0.44 * cos(dune_phase) + 0.12 * sin(2.0 * dune_phase), 0.0, 1.0)
		var smooth_sb := sand_m_blend * sand_m_blend * (3.0 - 2.0 * sand_m_blend)
		var shore_damp_t := clampf((cont + 0.04) / 0.24, 0.0, 1.0)
		var shore_damp := shore_damp_t * shore_damp_t * (3.0 - 2.0 * shore_damp_t)
		dune_boost = (pow(ridge_wave, 1.15) * 11.0 + maxf(0.0, ridged - 0.34) * 6.5) * smooth_sb * shore_damp

	var base_elev := maxf(maxf(mount_boost, gigant_boost), dune_boost)
	var h_float := float(SEA_LEVEL) + cont * 12.5 + base_elev + detail + micro + 3.0
	# Breite Schulter-Ruecken, sanfte Erosionsrinnen und geschichtete Fels-Terrassen (Zielreferenz 20-32 Grad!)
	var slope_weight := clampf((base_elev - 4.0) / 26.0, 0.0, 1.0)
	h_float += (gully - 0.46) * 3.2 * (0.25 + slope_weight * 0.75)
	h_float += sin(h_float * 0.24 + erosion * 1.1) * 0.85 * slope_weight

	# Flussbett-/Tal-Erosion mit weicher C1-Smoothstep-Huellkurve (keine senkrechten 7-8m-Kanten an Y=60/90 oder Gigant-Rand!)
	var r_fade := clampf((sqrt(dist_sq) - 52.0) / 38.0, 0.0, 1.0)
	var r_lo_t := clampf((h_float - float(SEA_LEVEL - 8)) / 10.0, 0.0, 1.0)
	var r_lo := r_lo_t * r_lo_t * (3.0 - 2.0 * r_lo_t)
	var r_hi_t := clampf((float(SEA_LEVEL + 30) - h_float) / 14.0, 0.0, 1.0)
	var r_hi := r_hi_t * r_hi_t * (3.0 - 2.0 * r_hi_t)
	var r_gig := clampf(1.0 - gigant_boost / 14.0, 0.0, 1.0)
	var r_env := r_fade * r_lo * r_hi * r_gig
	if r_env > 0.001:
		var river_band := absf(_biome_region_noise.get_noise_2d(float(wx) * 1.45 - 97.0, float(wz) * 1.45 + 63.0))
		if river_band < 0.092:
			var r_t := 1.0 - river_band / 0.092
			var r_carve := r_t * r_t * (3.0 - 2.0 * r_t)
			h_float -= r_carve * 6.5 * r_env

	# Weiches Auslaufen der Uferlinie ins Wasser (keine abrupte 1m-Kante)
	var shore_d := h_float - float(SEA_LEVEL)
	if absf(shore_d) < 4.2:
		var s_t := 1.0 - absf(shore_d) / 4.2
		var s_smooth := s_t * s_t * (3.0 - 2.0 * s_t)
		h_float = lerpf(h_float, float(SEA_LEVEL) + shore_d * 0.68, s_smooth * 0.48)

	var surface_y_f := clampf(h_float, 24.0, 240.0)
	var surface_y := clampi(int(round(surface_y_f)), 24, 240)

	var is_mountain := is_gigant or surface_y >= SEA_LEVEL + 26 or mount_boost > 18.0
	var forest_val := _forest_noise.get_noise_2d(float(wx), float(wz))

	var temp := _temp_noise.get_noise_2d(float(wx), float(wz))
	var moist := _moist_noise.get_noise_2d(float(wx), float(wz))
	var macro_info := get_macro_cell_info(float(wx), float(wz))
	var macro_biome := int(macro_info["biome"])
	var biome := macro_biome
	if is_gigant and (macro_biome == BIOME_MOUNTAIN or macro_biome == BIOME_FROST_TUNDRA):
		biome = BIOME_GIGANT

	if biome == BIOME_OCEAN:
		# Tiefes, sanft welliges Meeresbett unterhalb von SEA_LEVEL (echtes Meer-Biom!)
		var seabed := float(SEA_LEVEL) - 10.0 + _detail_noise.get_noise_2d(float(wx) * 0.55, float(wz) * 0.55) * 4.5
		surface_y_f = clampf(minf(surface_y_f, seabed), 24.0, float(SEA_LEVEL) - 3.0)
		surface_y = clampi(int(round(surface_y_f)), 24, SEA_LEVEL - 3)
		is_mountain = false

	var has_tree := false
	var tree_height := 0
	var allows_trees := (
		biome == BIOME_FOREST
		or biome == BIOME_BEECH_FOREST
		or biome == BIOME_DWARF_FOREST
		or biome == BIOME_GLIMMER
		or biome == BIOME_ASH_FOREST
		or biome == BIOME_ASH_BORDER
		or biome == BIOME_FUTURO
	)
	if allows_trees and surface_y >= SEA_LEVEL + 3 and surface_y <= SEA_LEVEL + 28:
		var lx := posmod(wx, CHUNK_SIZE)
		var lz := posmod(wz, CHUNK_SIZE)
		if lx >= 2 and lx <= 13 and lz >= 2 and lz <= 13:
			var th := WorldSeed.hash_2d(wx, wz, world_seed.tree_seed)
			var chance_mod := 13 if forest_val > 0.14 else 17
			if biome == BIOME_FUTURO:
				chance_mod = 29
			elif biome == BIOME_DWARF_FOREST:
				chance_mod = 11
			elif biome == BIOME_GLIMMER or biome == BIOME_ASH_FOREST:
				chance_mod = 15
			if (th % chance_mod) == 0 and (lx % 3 == 0 or lz % 3 == 0):
				has_tree = true
				tree_height = 4 if biome == BIOME_DWARF_FOREST else (5 + (th % 3))

	var tc_band := get_biome_temperature_class(biome)
	var t_min := float(tc_band["temp_min_c"])
	var t_max := float(tc_band["temp_max_c"])
	var t_norm := clampf(temp * 0.5 + 0.5, 0.0, 1.0)
	var temperature_c := lerpf(t_min, t_max, t_norm)
	var ice_state := get_ice_state_for_temp(temperature_c)

	return {
		"surface_y": surface_y,
		"surface_y_f": surface_y_f,
		"biome": biome,
		"biome_size_tier": int(macro_info["size_tier"]),
		"biome_size_name": str(macro_info["size_name"]),
		"is_mountain": is_mountain,
		"is_gigant": is_gigant,
		"has_tree": has_tree,
		"tree_height": tree_height,
		"temperature_c": temperature_c,
		"ice_state": ice_state
	}


func get_start_biome() -> int:
	return start_biome


static func get_spawn_biome_probability() -> float:
	return 1.0 / float(SPAWN_BIOMES.size())


static func get_size_tier_info(tier: int) -> Dictionary:
	return BIOME_SIZE_TIERS[clampi(tier, 0, BIOME_SIZE_TIERS.size() - 1)]


func _get_climate_target_for_biome(bid: int) -> Dictionary:
	match bid:
		BIOME_MOUNTAIN, BIOME_FROST_TUNDRA:
			return {"t_min": -0.60, "t_max": -0.25, "m_min": -1.0, "m_max": 1.0}
		BIOME_DWARF_FOREST:
			return {"t_min": -0.20, "t_max": -0.04, "m_min": 0.16, "m_max": 0.60}
		BIOME_FOREST, BIOME_ALPINE_MEADOW:
			return {"t_min": -0.20, "t_max": -0.04, "m_min": -0.50, "m_max": 0.10}
		BIOME_PLAINS, BIOME_BEECH_FOREST, BIOME_SHORE:
			return {"t_min": 0.00, "t_max": 0.16, "m_min": -1.0, "m_max": 1.0}
		BIOME_GLIMMER, BIOME_CRYSTAL_SHORE:
			return {"t_min": 0.20, "t_max": 0.32, "m_min": 0.15, "m_max": 0.60}
		BIOME_FUTURO:
			return {"t_min": 0.20, "t_max": 0.32, "m_min": -0.50, "m_max": -0.08}
		BIOME_STEPPE:
			return {"t_min": 0.20, "t_max": 0.32, "m_min": -0.20, "m_max": 0.10}
		BIOME_SAND_MOUNTAIN:
			return {"t_min": 0.36, "t_max": 0.65, "m_min": -0.50, "m_max": 0.02}
		BIOME_ASH_FOREST, BIOME_ASH_BORDER:
			return {"t_min": 0.36, "t_max": 0.65, "m_min": 0.05, "m_max": 0.50}
		_:
			return {"t_min": 0.00, "t_max": 0.16, "m_min": -1.0, "m_max": 1.0}


func _align_climate_offset_for_start_biome() -> void:
	var band := _get_climate_target_for_biome(start_biome)
	var t_min := float(band["t_min"])
	var t_max := float(band["t_max"])
	var m_min := float(band["m_min"])
	var m_max := float(band["m_max"])
	var t_mid := (t_min + t_max) * 0.5
	var m_mid := (m_min + m_max) * 0.5
	var h0 := WorldSeed.hash_2d(13, 29, world_seed.master_hash ^ 0x636C696D)
	var base_ox := float(posmod(h0, 4000)) - 2000.0
	var base_oz := float(posmod(h0 >> 12, 4000)) - 2000.0
	var best_ox := 0.0
	var best_oz := 0.0
	var best_err := INF
	for iz in range(12):
		for ix in range(12):
			var ox := base_ox + float(ix) * 900.0
			var oz := base_oz + float(iz) * 900.0
			var tv := _temp_noise.get_noise_2d(ox, oz)
			var mv := _moist_noise.get_noise_2d(ox, oz)
			if tv >= t_min and tv <= t_max and mv >= m_min and mv <= m_max:
				_temp_noise.offset = Vector3(ox, oz, 0.0)
				_moist_noise.offset = Vector3(ox, oz, 0.0)
				return
			var err := absf(tv - t_mid) + (0.0 if (mv >= m_min and mv <= m_max) else absf(mv - m_mid))
			if err < best_err:
				best_err = err
				best_ox = ox
				best_oz = oz
	_temp_noise.offset = Vector3(best_ox, best_oz, 0.0)
	_moist_noise.offset = Vector3(best_ox, best_oz, 0.0)


func _get_cell_size_tier(cx_i: int, cz_i: int) -> int:
	var h := WorldSeed.hash_2d(cx_i, cz_i, world_seed.master_hash ^ 0x73697A65)
	if ((cx_i + _large_parity_x) & 1) == 0 and ((cz_i + _large_parity_z) & 1) == 0:
		return BIOME_SIZE_LARGE if posmod(h, 100) < 80 else BIOME_SIZE_MEDIUM
	return BIOME_SIZE_SMALL if posmod(h, 75) < 40 else BIOME_SIZE_MEDIUM


func _get_cell_biome_from_climate(cx_i: int, cz_i: int, cw_x: float, cw_z: float) -> int:
	var c_temp := _temp_noise.get_noise_2d(cw_x, cw_z)
	var c_moist := _moist_noise.get_noise_2d(cw_x, cw_z)
	var ch := WorldSeed.hash_2d(cx_i, cz_i, world_seed.master_hash ^ 0x243F6A88)
	var pick := ch % 3
	var c_cont := _continent_noise.get_noise_2d(cw_x, cw_z)
	if c_temp < -0.22:
		return BIOME_MOUNTAIN if pick == 0 else BIOME_FROST_TUNDRA
	if c_temp < -0.02:
		if c_moist > 0.14:
			return BIOME_DWARF_FOREST
		return BIOME_FOREST if pick != 2 else BIOME_ALPINE_MEADOW
	if c_temp < 0.18:
		if c_cont < -0.26:
			return BIOME_OCEAN
		if c_cont < -0.16:
			return BIOME_SHORE
		return BIOME_BEECH_FOREST if (c_moist >= 0.0 and pick != 0) else BIOME_PLAINS
	if c_temp < 0.34:
		if c_cont < -0.26:
			return BIOME_OCEAN
		if c_moist > 0.12:
			return BIOME_CRYSTAL_SHORE if (c_cont < -0.08 or pick == 0) else BIOME_GLIMMER
		if pick == 0 and c_moist < -0.05:
			return BIOME_FUTURO
		if c_cont < -0.16:
			return BIOME_SHORE
		return BIOME_STEPPE
	# Heisse Zone: Sandgebirge oder Ascheforst/Aschensaum
	if c_moist < 0.04:
		return BIOME_SAND_MOUNTAIN if pick != 0 else BIOME_ASH_BORDER
	return BIOME_ASH_FOREST if pick != 0 else BIOME_ASH_BORDER


func _compute_macro_cell_by_grid(cx_i: int, cz_i: int) -> Dictionary:
	var px := float(cx_i)
	var pz := float(cz_i)
	if not (cx_i == 0 and cz_i == 0):
		var h1 := WorldSeed.hash_2d(cx_i, cz_i, world_seed.master_hash ^ 0x517CC1B7)
		var h2 := WorldSeed.hash_2d(cx_i + 17, cz_i - 31, world_seed.master_hash ^ 0x9E3779B9)
		px += (float(h1 & 0x3FF) / 1023.0 - 0.5) * 0.08
		pz += (float(h2 & 0x3FF) / 1023.0 - 0.5) * 0.08
	var cw_x := px * MACRO_CELL_SIZE
	var cw_z := pz * MACRO_CELL_SIZE
	var size_tier := _get_cell_size_tier(cx_i, cz_i)
	var t_info: Dictionary = BIOME_SIZE_TIERS[size_tier]
	var bid := start_biome if (cx_i == 0 and cz_i == 0) else _get_cell_biome_from_climate(cx_i, cz_i, cw_x, cw_z)
	return {
		"cell_x": cx_i,
		"cell_z": cz_i,
		"center_wx": cw_x,
		"center_wz": cw_z,
		"biome": bid,
		"size_tier": size_tier,
		"size_name": str(t_info["name"]),
		"size_share_percent": int(t_info["share_percent"]),
		"max_villages": int(t_info["max_villages"]),
		"min_village_sep_m": float(t_info["min_village_sep_m"]),
		"weight_r": float(t_info["weight_r"]),
	}


func get_macro_cell_by_grid(cx_i: int, cz_i: int) -> Dictionary:
	var key := Vector2i(cx_i, cz_i)
	if _macro_cell_cache.has(key):
		return _macro_cell_cache[key]
	var computed := _compute_macro_cell_by_grid(cx_i, cz_i)
	_macro_cache_mutex.lock()
	_macro_cell_cache[key] = computed
	_macro_cache_mutex.unlock()
	return computed


## Deterministische Power-Voronoi-Makro-Biomkarte (v0.29.0):
## 3 Groessenstufen (40 % Klein / 1 Dorf, 40 % Mittel / 2 Doerfer, 20 % Gross / 4 Doerfer = 100 %).
## Verschobenes Schachbrett verhindert benachbarte Gross-Zellen; Durchquerung bleibt innerhalb 74..221 Chunks.
func get_macro_cell_info(wx: float, wz: float) -> Dictionary:
	var ix := int(floor(wx / MACRO_CELL_SIZE + 0.5))
	var iz := int(floor(wz / MACRO_CELL_SIZE + 0.5))
	var best_score := INF
	var second_score := INF
	var best_cell: Dictionary = {}
	var second_biome := start_biome
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var cell := get_macro_cell_by_grid(ix + dx, iz + dz)
			var ddx := wx - float(cell["center_wx"])
			var ddz := wz - float(cell["center_wz"])
			var d2_m := ddx * ddx + ddz * ddz
			var wr := float(cell["weight_r"])
			var score := d2_m - wr * wr
			if score < best_score:
				second_score = best_score
				if not best_cell.is_empty():
					second_biome = int(best_cell["biome"])
				best_score = score
				best_cell = cell
			elif score < second_score:
				second_score = score
				second_biome = int(cell["biome"])
	var border_t := clampf((second_score - best_score) / (2.0 * MACRO_CELL_SIZE * 48.0), 0.0, 1.0)
	var out := best_cell.duplicate()
	out["second_biome"] = second_biome
	out["border_t"] = border_t
	return out


func _get_macro_biome(wx: int, wz: int, _temp: float, _moist: float, _reg: float, _var_n: float) -> int:
	return int(get_macro_cell_info(float(wx), float(wz))["biome"])


## Sub-Zonen innerhalb der Biome (Lichtung, Dickicht, Geröll, Moos/Sumpf, Felsabsatz).
func get_subzone_type(wx: int, wz: int) -> String:
	var n := _detail_noise.get_noise_2d(float(wx) * 0.45, float(wz) * 0.45)
	var v := _forest_noise.get_noise_2d(float(wx) * 0.8 + 41.0, float(wz) * 0.8 - 27.0)
	if n > 0.34:
		return "rock_ledge"
	if n < -0.32:
		return "bog"
	if v > 0.25:
		return "thicket"
	if v < -0.25:
		return "clearing"
	return "scree"


func _accumulate_biome_weight(out: Dictionary, bid: int, w: float) -> void:
	if w <= 0.0:
		return
	match bid:
		BIOME_GLIMMER:
			out["glimmer"] = clampf(float(out["glimmer"]) + w, 0.0, 1.0)
		BIOME_CRYSTAL_SHORE:
			out["crystal_shore"] = clampf(float(out["crystal_shore"]) + w, 0.0, 1.0)
			out["glimmer"] = clampf(float(out["glimmer"]) + w, 0.0, 1.0)
		BIOME_FUTURO:
			out["futuro"] = clampf(float(out["futuro"]) + w, 0.0, 1.0)
		BIOME_ASH_FOREST, BIOME_ASH_BORDER:
			out["ash_forest"] = clampf(float(out["ash_forest"]) + w, 0.0, 1.0)
		BIOME_SAND_MOUNTAIN, BIOME_STEPPE:
			out["sand_mountain"] = clampf(float(out["sand_mountain"]) + w, 0.0, 1.0)
		BIOME_DWARF_FOREST:
			out["dwarf_forest"] = clampf(float(out["dwarf_forest"]) + w, 0.0, 1.0)


## Weiche 0..1 Biom-Uebergangsgewichte fuer den Terrain-Shader (direkt aus Makro-Zelle & Grenz-Uebergang).
func get_biome_weights(wx: float, wz: float) -> Dictionary:
	var out := {
		"glimmer": 0.0,
		"futuro": 0.0,
		"crystal_shore": 0.0,
		"ash_forest": 0.0,
		"sand_mountain": 0.0,
		"dwarf_forest": 0.0,
	}
	var mc := get_macro_cell_info(wx, wz)
	var b1 := int(mc["biome"])
	var b2 := int(mc["second_biome"])
	var bt := float(mc["border_t"])
	var w1 := 0.5 + 0.5 * bt
	var w2 := 0.5 - 0.5 * bt
	_accumulate_biome_weight(out, b1, w1)
	if b2 != b1 and w2 > 0.001:
		_accumulate_biome_weight(out, b2, w2)
	return out


## Deterministische Spiralsuche zum naechsten Biom (fuer Konsole 'biome <name>' & Tests).
func find_nearest_biome(origin_wx: float, origin_wz: float, target_biome: int, max_radius: int = 12000) -> Dictionary:
	var ox := int(round(origin_wx))
	var oz := int(round(origin_wz))
	var max_r_sq := float(max_radius) * float(max_radius)

	var o_info := get_column_info(ox, oz)
	if int(o_info["biome"]) == target_biome:
		var o_sy := int(o_info["surface_y"])
		if (target_biome != BIOME_SHORE and target_biome != BIOME_CRYSTAL_SHORE) or o_sy >= SEA_LEVEL - 1:
			return {"found": true, "pos": Vector3(float(ox) + 0.5, float(o_sy) + 1.4, float(oz) + 0.5), "biome": target_biome}

	var is_macro_biome := (
		target_biome != BIOME_SHORE
		and target_biome != BIOME_CRYSTAL_SHORE
		and target_biome != BIOME_GIGANT
		and target_biome != BIOME_FAUST_CAVE
		and target_biome != BIOME_ORVEX_CAVERN
		and target_biome != BIOME_FIRE_CAVE
	)
	if is_macro_biome:
		var base_ix := int(floor(origin_wx / MACRO_CELL_SIZE + 0.5))
		var base_iz := int(floor(origin_wz / MACRO_CELL_SIZE + 0.5))
		var grid_r := mini(7, int(ceil(float(max_radius) / MACRO_CELL_SIZE)) + 1)
		var cell_hits: Array = []
		for dz in range(-grid_r, grid_r + 1):
			for dx in range(-grid_r, grid_r + 1):
				var cell := get_macro_cell_by_grid(base_ix + dx, base_iz + dz)
				if int(cell["biome"]) == target_biome:
					var cwx := float(cell["center_wx"])
					var cwz := float(cell["center_wz"])
					var ddx := cwx - origin_wx
					var ddz := cwz - origin_wz
					cell_hits.append([ddx * ddx + ddz * ddz, cwx, cwz])
		cell_hits.sort_custom(func(a: Array, b: Array) -> bool:
			return float(a[0]) < float(b[0])
		)
		for entry in cell_hits:
			var cwx: float = float(entry[1])
			var cwz: float = float(entry[2])
			var probes: Array[Vector2] = [Vector2(cwx, cwz)]
			for k in 8:
				var ang := float(k) * (TAU / 8.0)
				probes.append(Vector2(cwx + cos(ang) * 180.0, cwz + sin(ang) * 180.0))
			for pr in probes:
				var ddx_p := pr.x - origin_wx
				var ddz_p := pr.y - origin_wz
				if ddx_p * ddx_p + ddz_p * ddz_p > max_r_sq:
					continue
				var px := int(round(pr.x))
				var pz := int(round(pr.y))
				var p_info := get_column_info(px, pz)
				if int(p_info["biome"]) == target_biome:
					var p_sy := int(p_info["surface_y"])
					return {"found": true, "pos": Vector3(float(px) + 0.5, float(p_sy) + 1.4, float(pz) + 0.5), "biome": target_biome}

	var r := 0
	while r <= max_radius:
		var step := 16 if r <= 640 else (64 if r <= 2400 else 256)
		var steps_on_side := maxi(1, int(floor(float(r * 2) / float(step))))
		for i in range(steps_on_side + 1):
			var candidates: Array[Vector2i] = []
			if r == 0:
				candidates.append(Vector2i(ox, oz))
			else:
				var off := -r + i * step
				candidates.append(Vector2i(ox + off, oz - r))
				candidates.append(Vector2i(ox + off, oz + r))
				candidates.append(Vector2i(ox - r, oz + off))
				candidates.append(Vector2i(ox + r, oz + off))
			for p in candidates:
				var info := get_column_info(p.x, p.y)
				if int(info["biome"]) == target_biome:
					var sy := int(info["surface_y"])
					# Bevorzuge trockene oder ufernahe Stellen
					if target_biome == BIOME_SHORE or target_biome == BIOME_CRYSTAL_SHORE:
						if sy >= SEA_LEVEL - 1:
							return {"found": true, "pos": Vector3(float(p.x) + 0.5, float(sy) + 1.4, float(p.y) + 0.5), "biome": target_biome}
					else:
						return {"found": true, "pos": Vector3(float(p.x) + 0.5, float(sy) + 1.4, float(p.y) + 0.5), "biome": target_biome}
			if r == 0:
				break
		r += step
	return {"found": false, "pos": Vector3.ZERO, "biome": target_biome}


## Findet deterministisch eine begehbare Feuerhoehlen-Kammer (Y=12..21 Luft, solider Basaltboden darunter).
func find_fire_cave_chamber(origin_wx: float, origin_wz: float, max_radius: int = 900) -> Dictionary:
	var ox := int(round(origin_wx))
	var oz := int(round(origin_wz))
	var step := 12
	for r in range(0, max_radius + 1, step):
		var sides := maxi(1, int(floor(float(r * 2) / float(step))))
		for i in range(sides + 1):
			var cands: Array[Vector2i] = []
			if r == 0:
				cands.append(Vector2i(ox, oz))
			else:
				var off := -r + i * step
				cands.append(Vector2i(ox + off, oz - r))
				cands.append(Vector2i(ox + off, oz + r))
				cands.append(Vector2i(ox - r, oz + off))
				cands.append(Vector2i(ox + r, oz + off))
			for p in cands:
				var sy := float(get_column_info(p.x, p.y)["surface_y"])
				if sy < float(SEA_LEVEL - 4):
					continue
				for y_t in range(12, 18):
					var wy := float(y_t)
					var d_floor := sample_density_with_surface(float(p.x) + 0.5, wy - 1.2, float(p.y) + 0.5, sy)
					var d_body := sample_density_with_surface(float(p.x) + 0.5, wy + 0.5, float(p.y) + 0.5, sy)
					var d_head := sample_density_with_surface(float(p.x) + 0.5, wy + 2.2, float(p.y) + 0.5, sy)
					var d_high := sample_density_with_surface(float(p.x) + 0.5, wy + 4.8, float(p.y) + 0.5, sy)
					if d_floor >= 0.0 and d_body < -0.5 and d_head < -0.5 and d_high < -0.2:
						return {"found": true, "pos": Vector3(float(p.x) + 0.5, wy + 0.6, float(p.y) + 0.5), "biome": BIOME_FIRE_CAVE}
	return {"found": false, "pos": Vector3(origin_wx, 14.0, origin_wz), "biome": BIOME_FIRE_CAVE}


## Deterministische Tiefen-Taschen fuer Orvex-Kavernen (ausserhalb des Spawn-Trennschicht-Bereichs).
func _is_orvex_pocket(wx: float, wz: float) -> bool:
	var dist_sq := wx * wx + wz * wz
	if dist_sq < 180.0 * 180.0:
		return false
	var r := _biome_region_noise.get_noise_2d(wx * 1.15 + 211.0, wz * 1.15 - 173.0)
	return r > 0.22


func get_cave_type_at(wx: float, wy: float, wz: float) -> String:
	if wy >= 13.5 and wy <= 42.5 and _is_orvex_pocket(wx, wz):
		return "orvex"
	if wy < 26.5:
		return "feuerhoehle"
	if wy >= 33.5 and wy <= 55.0:
		return "faust"
	return ""


func find_faust_cave(origin_wx: float, origin_wz: float, max_radius: int = 600) -> Dictionary:
	var ox := int(round(origin_wx))
	var oz := int(round(origin_wz))
	var step := 12
	for r in range(0, max_radius + 1, step):
		var sides := maxi(1, int(floor(float(r * 2) / float(step))))
		for i in range(sides + 1):
			var cands: Array[Vector2i] = []
			if r == 0:
				cands.append(Vector2i(ox, oz))
			else:
				var off := -r + i * step
				cands.append(Vector2i(ox + off, oz - r))
				cands.append(Vector2i(ox + off, oz + r))
				cands.append(Vector2i(ox - r, oz + off))
				cands.append(Vector2i(ox + r, oz + off))
			for p in cands:
				if _is_orvex_pocket(float(p.x), float(p.y)):
					continue
				var sy := float(get_column_info(p.x, p.y)["surface_y"])
				if sy < float(SEA_LEVEL + 4):
					continue
				for y_t in range(36, 48):
					var wy := float(y_t)
					var d_floor := sample_density_with_surface(float(p.x) + 0.5, wy - 1.2, float(p.y) + 0.5, sy)
					var d_body := sample_density_with_surface(float(p.x) + 0.5, wy + 0.5, float(p.y) + 0.5, sy)
					var d_head := sample_density_with_surface(float(p.x) + 0.5, wy + 2.2, float(p.y) + 0.5, sy)
					if d_floor >= 0.0 and d_body < -0.45 and d_head < -0.45:
						return {"found": true, "pos": Vector3(float(p.x) + 0.5, wy + 0.6, float(p.y) + 0.5), "biome": BIOME_FAUST_CAVE}
	return {"found": false, "pos": get_hollow_entrance_pos() + Vector3(0.0, -34.0, 0.0), "biome": BIOME_FAUST_CAVE}


func find_orvex_cavern(origin_wx: float, origin_wz: float, max_radius: int = 900) -> Dictionary:
	var ox := int(round(origin_wx))
	var oz := int(round(origin_wz))
	var step := 20
	for r in range(80, max_radius + 1, step):
		var sides := maxi(1, int(floor(float(r * 2) / float(step))))
		for i in range(sides + 1):
			var off := -r + i * step
			for p in [Vector2i(ox + off, oz - r), Vector2i(ox + off, oz + r), Vector2i(ox - r, oz + off), Vector2i(ox + r, oz + off)]:
				if not _is_orvex_pocket(float(p.x), float(p.y)):
					continue
				var sy := float(get_column_info(p.x, p.y)["surface_y"])
				for y_t in range(18, 34):
					var wy := float(y_t)
					var d_floor := sample_density_with_surface(float(p.x) + 0.5, wy - 1.4, float(p.y) + 0.5, sy)
					var d_body := sample_density_with_surface(float(p.x) + 0.5, wy + 0.6, float(p.y) + 0.5, sy)
					var d_head := sample_density_with_surface(float(p.x) + 0.5, wy + 3.2, float(p.y) + 0.5, sy)
					if d_floor >= 0.0 and d_body < -0.5 and d_head < -0.5:
						return {"found": true, "pos": Vector3(float(p.x) + 0.5, wy + 0.6, float(p.y) + 0.5), "biome": BIOME_ORVEX_CAVERN}
	return {"found": false, "pos": Vector3(origin_wx + 120.0, 22.0, origin_wz + 120.0), "biome": BIOME_ORVEX_CAVERN}


## Deterministische O(1)-Regel fuer den biom-uebergreifenden Sonder-Ort "Vorgraths Nest" (Phase 6 Vorbereitung).
## 5 % Chance je 70x70-Chunk-Sektor, strikter Sperrkreis von >= 70 Chunks (1.120 m) zwischen allen Nestern.
func _get_vorgrath_sector_candidate(sx: int, sz: int) -> Dictionary:
	var h := WorldSeed.hash_2d(sx, sz, world_seed.master_hash ^ 0x564F5247)
	var ox := posmod(h, VORGRATH_NEST_EXCLUSION_CHUNKS)
	var oz := posmod(h >> 8, VORGRATH_NEST_EXCLUSION_CHUNKS)
	var raw_active := posmod(h >> 16, 100) < VORGRATH_NEST_CHANCE_PERCENT
	var prio := WorldSeed.hash_2d(sx * 31 + 7, sz * 17 - 13, world_seed.master_hash ^ 0x4E455354)
	return {
		"sx": sx,
		"sz": sz,
		"cx": sx * VORGRATH_NEST_EXCLUSION_CHUNKS + ox,
		"cz": sz * VORGRATH_NEST_EXCLUSION_CHUNKS + oz,
		"active": raw_active,
		"prio": prio
	}


func is_vorgrath_nest_chunk(cx: int, cz: int) -> bool:
	var s := VORGRATH_NEST_EXCLUSION_CHUNKS
	var sx := int(floor(float(cx) / float(s)))
	var sz := int(floor(float(cz) / float(s)))
	var cand := _get_vorgrath_sector_candidate(sx, sz)
	if not bool(cand["active"]):
		return false
	if int(cand["cx"]) != cx or int(cand["cz"]) != cz:
		return false
	var my_prio := int(cand["prio"])
	var ex_sq := s * s
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dz == 0:
				continue
			var nb := _get_vorgrath_sector_candidate(sx + dx, sz + dz)
			if not bool(nb["active"]):
				continue
			var dcx := int(nb["cx"]) - cx
			var dcz := int(nb["cz"]) - cz
			if dcx * dcx + dcz * dcz < ex_sq:
				var nb_prio := int(nb["prio"])
				if nb_prio > my_prio or (nb_prio == my_prio and (sx + dx < sx or (sx + dx == sx and sz + dz < sz))):
					return false
	return true


func find_nearest_vorgrath_nest(origin_cx: int, origin_cz: int, max_sectors: int = 8) -> Dictionary:
	var s := VORGRATH_NEST_EXCLUSION_CHUNKS
	var osx := int(floor(float(origin_cx) / float(s)))
	var osz := int(floor(float(origin_cz) / float(s)))
	var best_dist_sq := 999999999
	var best_chunk := Vector2i.ZERO
	var found := false
	for dz in range(-max_sectors, max_sectors + 1):
		for dx in range(-max_sectors, max_sectors + 1):
			var cand := _get_vorgrath_sector_candidate(osx + dx, osz + dz)
			if not bool(cand["active"]):
				continue
			var ncx := int(cand["cx"])
			var ncz := int(cand["cz"])
			if not is_vorgrath_nest_chunk(ncx, ncz):
				continue
			var dist_sq := (ncx - origin_cx) * (ncx - origin_cx) + (ncz - origin_cz) * (ncz - origin_cz)
			if dist_sq < best_dist_sq:
				best_dist_sq = dist_sq
				best_chunk = Vector2i(ncx, ncz)
				found = true
	return {
		"found": found,
		"chunk": best_chunk,
		"distance_chunks": sqrt(float(best_dist_sq)) if found else -1.0,
		"biome": get_biome_name(int(get_column_info(best_chunk.x * CHUNK_SIZE + 8, best_chunk.y * CHUNK_SIZE + 8)["biome"])) if found else ""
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


## Sucht spiralförmig einen trockenen, offenen & flachen Platz >= 22 m vom Hollow-Eingang entfernt (in allen 15 Startbiomen).
func find_spawn_position() -> Vector3:
	var best_pos := Vector3.ZERO
	var best_score := 999999
	for radius in range(0, 120, 3):
		for dz in range(-radius, radius + 1, 3):
			for dx in range(-radius, radius + 1, 3):
				if radius > 0 and absi(dx) != radius and absi(dz) != radius:
					continue
				var ex := float(dx) + 0.5 - _hollow_entrance_wx
				var ez := float(dz) + 0.5 - _hollow_entrance_wz
				if (ex * ex + ez * ez) < 22.0 * 22.0:
					continue
				var info := get_column_info(dx, dz)
				var sy := int(info["surface_y"])
				if sy < SEA_LEVEL + 1 or sy > SEA_LEVEL + 64 or bool(info["has_tree"]):
					continue
				var top_blk := get_base_block(dx, sy, dz)
				if top_blk == BlockRegistry.WATER or top_blk == BlockRegistry.AIR:
					continue
				if sample_density_with_surface(float(dx) + 0.5, float(sy) + 1.2, float(dz) + 0.5, float(sy)) >= -0.2:
					continue
				if sample_density_with_surface(float(dx) + 0.5, float(sy) + 2.2, float(dz) + 0.5, float(sy)) >= -0.2:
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
	var fwx := int(round(_hollow_entrance_wx + 30.0))
	var fwz := int(round(_hollow_entrance_wz + 30.0))
	var fallback := get_column_info(fwx, fwz)
	var fsy := maxi(SEA_LEVEL + 2, int(fallback["surface_y"]))
	return Vector3(float(fwx) + 0.5, float(fsy) + 1.2, float(fwz) + 0.5)
