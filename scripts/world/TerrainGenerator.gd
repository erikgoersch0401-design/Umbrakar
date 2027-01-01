class_name TerrainGenerator
extends RefCounted

## Prozeduraler Weltgenerator im Code (kein Welteditor).
## Unveraenderliche FastNoiseLite-Instanzen -> 100 % thread-safe in WorkerThreadPool.

const CHUNK_SIZE := 16
const CHUNK_HEIGHT := 256
const WORLD_MIN_Y := -56
const WORLD_BEDROCK_Y := -52.0
const SEA_LEVEL := 64
const SECTOR_CAVE_SIZE := 128
const HOLLOW_SEAL_MIN_DEPTH := 79.0
const HOLLOW_SEAL_MAX_DEPTH := 86.0
const HOHLSTEIN_MAGMA_SEAM_TOP_DEPTH := 76.0
const HOHLSTEIN_MAGMA_SEAM_BOTTOM_DEPTH := 86.0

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

const MACRO_FAST_HALF := 6
const MACRO_FAST_DIM := MACRO_FAST_HALF * 2 + 1

var world_seed: WorldSeed
var gigant_mountain: GigantMountain
var start_biome: int = BIOME_PLAINS
var _large_parity_x: int = 0
var _large_parity_z: int = 0
var _macro_cell_cache: Dictionary = {}
var _macro_cache_mutex := Mutex.new()
# Lock-freier Flat-Cache fuer Makro-Zellen [-6..+6] (±14 km) -> 0 Dictionary-/Array-Allokationen im Worker!
var _mc_wx := PackedFloat64Array()
var _mc_wz := PackedFloat64Array()
var _mc_wr_sq := PackedFloat64Array()
var _mc_biome := PackedInt32Array()
var _mc_size_tier := PackedInt32Array()
var _mc_p_base := PackedFloat32Array()
var _mc_p_cont := PackedFloat32Array()
var _mc_p_hill := PackedFloat32Array()
var _mc_p_mount := PackedFloat32Array()
var _mc_p_dune := PackedFloat32Array()
var _mc_p_gigant := PackedFloat32Array()
var _mc_p_ocean := PackedFloat32Array()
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
var _hollow_entrance_pos_cached: Vector3 = Vector3.ZERO
var _hollow_entrance_pos_ready: bool = false
var _hollow_chamber_y: float = 38.0
var _showcase_cavities: Array[Dictionary] = []
var start_temperature_zone: String = "zufaellig"
var _abandoned_bunker_slot: Vector3 = Vector3.ZERO
var _active_bunker_slot: Vector3 = Vector3.ZERO
var _surface_shaft_pos: Vector3 = Vector3.ZERO
var _surface_bunker_entry_pos: Vector3 = Vector3.ZERO
var _surface_mine_tunnel_reg: Dictionary = {}
var _surface_mine_tunnels: Array[Dictionary] = []
const STARTER_SURFACE_SHAFT_CHANCE_PERCENT := 20
const STARTER_SURFACE_BUNKER_CHANCE_PERCENT := 20
var has_starter_surface_shaft: bool = false
var has_starter_surface_bunker: bool = false


static func should_spawn_starter_surface_shaft(seed_str: String) -> bool:
	return posmod(WorldSeed.fnv1a_32("%s::starter_surface_shaft_20pct" % seed_str), 100) < STARTER_SURFACE_SHAFT_CHANCE_PERCENT


static func should_spawn_starter_surface_bunker(seed_str: String) -> bool:
	return posmod(WorldSeed.fnv1a_32("%s::starter_surface_bunker_20pct" % seed_str), 100) < STARTER_SURFACE_BUNKER_CHANCE_PERCENT

const TERRAIN_PAD_CELL := 32.0
var _terrain_pads: Array[Dictionary] = []
var _terrain_pad_grid: Dictionary = {}
var _has_terrain_pads: bool = false
var _well_pits: Array[Dictionary] = []


func clear_terrain_pads() -> void:
	_terrain_pads.clear()
	_terrain_pad_grid.clear()
	_has_terrain_pads = false
	_well_pits.clear()


func register_well_pit(wx: float, wz: float, radius: float = 0.88, bottom_y: float = 60.0) -> void:
	_well_pits.append({
		"wx": wx,
		"wz": wz,
		"radius": maxf(0.55, radius),
		"blend": 0.36,
		"bottom_y": bottom_y,
	})
	_has_terrain_pads = true


func register_terrain_pad(
	wx: float,
	wz: float,
	half_x: float,
	half_z: float,
	yaw_deg: float,
	target_y: float,
	blend_margin: float = 5.5,
	front_extra_z: float = 2.8,
	land_only: bool = false
) -> void:
	var yr := deg_to_rad(yaw_deg)
	var pad := {
		"wx": wx,
		"wz": wz,
		"half_x": maxf(0.5, half_x),
		"half_z": maxf(0.5, half_z),
		"front_extra_z": maxf(0.0, front_extra_z),
		"cos_y": cos(yr),
		"sin_y": sin(yr),
		"target_y": target_y,
		"blend_margin": maxf(0.5, blend_margin),
		"land_only": land_only,
	}
	_terrain_pads.append(pad)
	_has_terrain_pads = true
	var max_z: float = maxf(float(pad["half_z"]), float(pad["half_z"]) + float(pad["front_extra_z"]))
	var p_hx: float = float(pad["half_x"])
	var outer_r: float = sqrt(p_hx * p_hx + max_z * max_z) + float(pad["blend_margin"])
	var min_cx := int(floor((wx - outer_r) / TERRAIN_PAD_CELL))
	var max_cx := int(floor((wx + outer_r) / TERRAIN_PAD_CELL))
	var min_cz := int(floor((wz - outer_r) / TERRAIN_PAD_CELL))
	var max_cz := int(floor((wz + outer_r) / TERRAIN_PAD_CELL))
	for cz in range(min_cz, max_cz + 1):
		for cx in range(min_cx, max_cx + 1):
			var key := Vector2i(cx, cz)
			if not _terrain_pad_grid.has(key):
				_terrain_pad_grid[key] = []
			(_terrain_pad_grid[key] as Array).append(pad)


func _apply_terrain_pads(wx: float, wz: float, h_float: float) -> float:
	var key := Vector2i(int(floor(wx / TERRAIN_PAD_CELL)), int(floor(wz / TERRAIN_PAD_CELL)))
	if not _terrain_pad_grid.has(key):
		return h_float
	var w_sum := 0.0
	var y_sum := 0.0
	var w_max := 0.0
	var pads: Array = _terrain_pad_grid[key]
	for p_var in pads:
		var pad: Dictionary = p_var
		var dx := wx - float(pad["wx"])
		var dz := wz - float(pad["wz"])
		var cy := float(pad["cos_y"])
		var sy := float(pad["sin_y"])
		var lx := dx * cy - dz * sy
		var lz := dx * sy + dz * cy
		var hx := float(pad["half_x"])
		var hz := float(pad["half_z"])
		var z_max := hz + float(pad["front_extra_z"])
		var ex := maxf(0.0, absf(lx) - hx)
		var ez := maxf(0.0, maxf(-hz - lz, lz - z_max))
		var dist := sqrt(ex * ex + ez * ez)
		var margin := float(pad["blend_margin"])
		if dist >= margin:
			continue
		var t := clampf(1.0 - dist / margin, 0.0, 1.0)
		var w := t * t * (3.0 - 2.0 * t)
		if bool(pad["land_only"]):
			var land_fade := clampf((h_float - (float(SEA_LEVEL) - 0.15)) / 0.85, 0.0, 1.0)
			var shore_cut := clampf((hz + 1.2 - lz) / 1.8, 0.0, 1.0)
			w *= land_fade * shore_cut
		if w <= 0.0001:
			continue
		w_sum += w
		y_sum += float(pad["target_y"]) * w
		w_max = maxf(w_max, w)
	var out_h := h_float
	if w_sum > 0.0001:
		var avg_target := y_sum / w_sum
		out_h = lerpf(h_float, avg_target, clampf(w_max, 0.0, 1.0))
	if not _well_pits.is_empty():
		for pit_v in _well_pits:
			var pit: Dictionary = pit_v
			var pdx := wx - float(pit["wx"])
			var pdz := wz - float(pit["wz"])
			var pr := float(pit["radius"])
			var pb := float(pit["blend"])
			var max_r := pr + pb
			var d_sq := pdx * pdx + pdz * pdz
			if d_sq >= max_r * max_r:
				continue
			var d := sqrt(d_sq)
			var pit_y := float(pit["bottom_y"])
			if d <= pr:
				out_h = minf(out_h, pit_y)
			else:
				var pt := clampf((d - pr) / maxf(0.05, pb), 0.0, 1.0)
				var pw := pt * pt * (3.0 - 2.0 * pt)
				out_h = minf(out_h, lerpf(pit_y, out_h, pw))
	return out_h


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


const TEMPERATURE_ZONE_IDS: Array[String] = ["zufaellig", "kalt", "kuehl", "gemaessigt", "warm", "heiss"]

const TEMPERATURE_ZONE_META := {
	"zufaellig": {
		"label": "Zufällig",
		"range_text": "Alle Klimazonen",
		"biomes": [],
	},
	"kalt": {
		"label": "Kalt",
		"range_text": "-12 bis +6 °C",
		"biomes": [BIOME_MOUNTAIN, BIOME_FROST_TUNDRA],
	},
	"kuehl": {
		"label": "Kühl",
		"range_text": "+4 bis +15 °C",
		"biomes": [BIOME_FOREST, BIOME_ALPINE_MEADOW, BIOME_DWARF_FOREST],
	},
	"gemaessigt": {
		"label": "Gemäßigt",
		"range_text": "+10 bis +21 °C",
		"biomes": [BIOME_PLAINS, BIOME_BEECH_FOREST, BIOME_SHORE],
	},
	"warm": {
		"label": "Warm",
		"range_text": "+20 bis +31 °C",
		"biomes": [BIOME_STEPPE, BIOME_GLIMMER, BIOME_CRYSTAL_SHORE, BIOME_FUTURO],
	},
	"heiss": {
		"label": "Heiß",
		"range_text": "+28 bis +48 °C",
		"biomes": [BIOME_SAND_MOUNTAIN, BIOME_ASH_BORDER, BIOME_ASH_FOREST],
	},
}


static func normalize_temperature_zone(zone: String) -> String:
	var z := zone.strip_edges().to_lower()
	z = z.replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("ß", "ss")
	if z in TEMPERATURE_ZONE_IDS:
		return z
	return "zufaellig"


static func get_temperature_zone_label(zone: String) -> String:
	var nz := normalize_temperature_zone(zone)
	return str(TEMPERATURE_ZONE_META.get(nz, TEMPERATURE_ZONE_META["zufaellig"]).get("label", "Zufällig"))


static func get_temperature_zone_range_text(zone: String) -> String:
	var nz := normalize_temperature_zone(zone)
	return str(TEMPERATURE_ZONE_META.get(nz, TEMPERATURE_ZONE_META["zufaellig"]).get("range_text", "Alle Klimazonen"))


static func get_spawn_biomes_for_temperature_zone(zone: String) -> Array[int]:
	var nz := normalize_temperature_zone(zone)
	if nz == "zufaellig":
		var all_b: Array[int] = []
		for b in SPAWN_BIOMES:
			all_b.append(int(b))
		return all_b
	var out: Array[int] = []
	var arr: Array = TEMPERATURE_ZONE_META[nz].get("biomes", [])
	for b in arr:
		out.append(int(b))
	if out.is_empty():
		for b in SPAWN_BIOMES:
			out.append(int(b))
	return out


func _init(seed_str: String = "482917305", p_temp_zone: String = "zufaellig") -> void:
	UndergroundLayerSystem.ensure_loaded()
	start_temperature_zone = normalize_temperature_zone(p_temp_zone)
	world_seed = WorldSeed.new(seed_str)
	gigant_mountain = GigantMountain.new(world_seed)

	_continent_noise = FastNoiseLite.new()
	_continent_noise.seed = world_seed.elevation_seed
	_continent_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_continent_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_continent_noise.fractal_octaves = 3
	_continent_noise.frequency = 0.0022

	_mountain_noise = FastNoiseLite.new()
	_mountain_noise.seed = world_seed.mountain_seed
	_mountain_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_mountain_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_mountain_noise.fractal_octaves = 4
	_mountain_noise.fractal_gain = 0.44
	_mountain_noise.frequency = 0.0026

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
	_detail_noise.frequency = 0.0150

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
	_ridge_erosion_noise.fractal_octaves = 3
	_ridge_erosion_noise.frequency = 0.0088

	_micro_relief_noise = FastNoiseLite.new()
	_micro_relief_noise.seed = WorldSeed.fnv1a_32("%s::micro_relief_v1" % seed_str)
	_micro_relief_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_micro_relief_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_micro_relief_noise.fractal_octaves = 2
	_micro_relief_noise.frequency = 0.0360

	var sb_hash := WorldSeed.fnv1a_32("%s::spawn_biome_uniform_v1" % seed_str)
	var allowed_spawn := get_spawn_biomes_for_temperature_zone(start_temperature_zone)
	start_biome = allowed_spawn[posmod(sb_hash, allowed_spawn.size())]
	_large_parity_x = (world_seed.master_hash >> 3) & 1
	_large_parity_z = (world_seed.master_hash >> 4) & 1
	_align_climate_offset_for_start_biome()
	_macro_cell_cache.clear()
	var mc_total := MACRO_FAST_DIM * MACRO_FAST_DIM
	_mc_wx.resize(mc_total)
	_mc_wz.resize(mc_total)
	_mc_wr_sq.resize(mc_total)
	_mc_biome.resize(mc_total)
	_mc_size_tier.resize(mc_total)
	_mc_p_base.resize(mc_total)
	_mc_p_cont.resize(mc_total)
	_mc_p_hill.resize(mc_total)
	_mc_p_mount.resize(mc_total)
	_mc_p_dune.resize(mc_total)
	_mc_p_gigant.resize(mc_total)
	_mc_p_ocean.resize(mc_total)
	for mc_z in range(-MACRO_FAST_HALF, MACRO_FAST_HALF + 1):
		for mc_x in range(-MACRO_FAST_HALF, MACRO_FAST_HALF + 1):
			var cell := _compute_macro_cell_by_grid(mc_x, mc_z)
			_macro_cell_cache[Vector2i(mc_x, mc_z)] = cell
			var idx := (mc_z + MACRO_FAST_HALF) * MACRO_FAST_DIM + (mc_x + MACRO_FAST_HALF)
			var wr := float(cell["weight_r"])
			var bid := int(cell["biome"])
			var pr := _get_biome_terrain_profile(bid)
			_mc_wx[idx] = float(cell["center_wx"])
			_mc_wz[idx] = float(cell["center_wz"])
			_mc_wr_sq[idx] = wr * wr
			_mc_biome[idx] = bid
			_mc_size_tier[idx] = int(cell["size_tier"])
			_mc_p_base[idx] = float(pr["base_bias"])
			_mc_p_cont[idx] = float(pr["cont_amp"])
			_mc_p_hill[idx] = float(pr["hill_amp"])
			_mc_p_mount[idx] = float(pr["mount_amp"])
			_mc_p_dune[idx] = float(pr["dune_amp"])
			_mc_p_gigant[idx] = float(pr["gigant_allow"])
			_mc_p_ocean[idx] = float(pr["ocean_w"])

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
	var ent_sy := int(get_column_info(int(round(_hollow_entrance_wx)), int(round(_hollow_entrance_wz)))["surface_y"])
	_hollow_entrance_pos_cached = Vector3(_hollow_entrance_wx, float(ent_sy), _hollow_entrance_wz)
	_hollow_entrance_pos_ready = true
	_build_showcase_cavities()


func _build_showcase_cavities() -> void:
	_showcase_cavities.clear()
	# 1) Garantierter Fels-Hoehlenteich direkt an der Eingangs-Grotte (ohne globales Wasserblatt!)
	var fp_cx := _hollow_entrance_wx - 28.0
	var fp_cz := _hollow_entrance_wz - 8.0
	var fpool_sy := float(get_column_info(int(round(fp_cx)), int(round(fp_cz)))["surface_y"])
	var fp_pool_y := clampf(fpool_sy - 24.0, 40.5, maxf(40.5, fpool_sy - 18.0))
	_showcase_cavities.append({
		"id": "fels_showcase_pool",
		"kind": "cave_water_pool",
		"layer_id": "fels",
		"center": Vector3(fp_cx, fp_pool_y + 0.7, fp_cz),
		"rx": 11.5, "ry": 6.2, "rz": 11.5,
		"min_y": fp_pool_y - 4.3, "max_y": fp_pool_y + 8.1,
		"floor_y": fp_pool_y - 3.3, "ceil_y": fp_pool_y + 7.5,
		"pool_y": fp_pool_y,
		"diggable_rim": true,
		"showcase": true,
	})
	# Begehbarer Verbindungsgang von der Eingangs-Grotte zum Fels-Hoehlenteich
	_showcase_cavities.append({
		"id": "fels_showcase_pool_tunnel",
		"kind": "tunnel",
		"layer_id": "fels",
		"p0": Vector3(_hollow_entrance_wx - 11.0, 39.5, _hollow_entrance_wz - 3.5),
		"p1": Vector3(fp_cx + 8.5, fp_pool_y + 1.0, fp_cz + 2.0),
		"radius": 3.4,
		"min_y": minf(38.0, fp_pool_y - 3.0), "max_y": maxf(47.0, fp_pool_y + 6.0),
		"floor_y": 39.2,
		"diggable_rim": true,
		"showcase": true,
	})

	# 2) Verlassener 4-Raum-Bunker in Fels (deterministischer Slot)
	var ab_x := _hollow_entrance_wx + 92.0
	var ab_z := _hollow_entrance_wz + 68.0
	for i in 12:
		var ang := float(i) * (TAU / 12.0) + 0.35
		var tx := cos(ang) * 112.0
		var tz := sin(ang) * 112.0
		var tsy := float(get_column_info(int(round(tx)), int(round(tz)))["surface_y"])
		if tsy >= float(SEA_LEVEL + 4):
			ab_x = tx
			ab_z = tz
			break
	var ab_sy := float(get_column_info(int(round(ab_x)), int(round(ab_z)))["surface_y"])
	var ab_y := clampf(ab_sy - 20.0, 38.0, maxf(40.0, minf(52.0, ab_sy - 13.0)))
	_abandoned_bunker_slot = Vector3(roundf(ab_x), roundf(ab_y), roundf(ab_z))
	_showcase_cavities.append({
		"id": "bunker_verlassen_showcase",
		"kind": "bunker_box",
		"bunker_kind": "bunker_verlassen",
		"layer_id": "fels",
		"center": _abandoned_bunker_slot + Vector3(0.0, 2.0, -3.0),
		"box_min": _abandoned_bunker_slot + Vector3(-8.4, -0.3, -12.6),
		"box_max": _abandoned_bunker_slot + Vector3(8.4, 4.4, 5.6),
		"rx": 9.0, "ry": 3.0, "rz": 10.0,
		"min_y": _abandoned_bunker_slot.y - 0.5, "max_y": _abandoned_bunker_slot.y + 4.8,
		"floor_y": _abandoned_bunker_slot.y,
		"diggable_rim": false,
		"showcase": true,
	})

	# 3) Aktiver geschuetzter Tiefenfels-Bunker (immer sauber in Tiefenfels 34..60 m Tiefe & unter Y=26..33 Trennschicht!)
	var ak_x := -138.0
	var ak_z := -116.0
	var ak_found := false
	for rad_v in [135.0, 165.0, 195.0, 230.0]:
		var rad := float(rad_v)
		for i in 24:
			var ang := float(i) * (TAU / 24.0) + 1.15
			var tx := cos(ang) * rad
			var tz := sin(ang) * rad
			var tsy := float(get_column_info(int(round(tx)), int(round(tz)))["surface_y"])
			if tsy >= 63.0 and tsy <= 75.0:
				ak_x = tx
				ak_z = tz
				ak_found = true
				break
		if ak_found:
			break
	var ak_sy := float(get_column_info(int(round(ak_x)), int(round(ak_z)))["surface_y"])
	var ak_y := clampf(ak_sy - 46.0, 16.0, 19.5)
	_active_bunker_slot = Vector3(roundf(ak_x), roundf(ak_y), roundf(ak_z))
	_showcase_cavities.append({
		"id": "bunker_aktiv_showcase",
		"kind": "bunker_box",
		"bunker_kind": "bunker_aktiv",
		"layer_id": "tiefenfels",
		"center": _active_bunker_slot + Vector3(2.5, 2.0, -1.5),
		"box_min": _active_bunker_slot + Vector3(-4.65, -0.3, -11.15),
		"box_max": _active_bunker_slot + Vector3(10.15, 4.05, 8.55),
		"rx": 9.5, "ry": 3.0, "rz": 11.5,
		"min_y": _active_bunker_slot.y - 0.5, "max_y": _active_bunker_slot.y + 4.4,
		"floor_y": _active_bunker_slot.y,
		"diggable_rim": false,
		"showcase": true,
	})

	# 4) Lokalisierter Tiefenfels-Hoehlenteich
	var tp_c := Vector3(_hollow_entrance_wx + 172.0, 19.6, _hollow_entrance_wz - 124.0)
	_showcase_cavities.append({
		"id": "tiefenfels_showcase_pool",
		"kind": "cave_water_pool",
		"layer_id": "tiefenfels",
		"center": tp_c,
		"rx": 11.5, "ry": 5.2, "rz": 11.5,
		"min_y": 15.0, "max_y": 25.4,
		"floor_y": 15.8, "ceil_y": 25.0,
		"pool_y": 19.6,
		"diggable_rim": true,
		"showcase": true,
	})

	# 5) Oberboden-Zugaenge mit 20-%-Wahrscheinlichkeit in der Startregion (sonst trocken weit draussen!)
	has_starter_surface_shaft = should_spawn_starter_surface_shaft(world_seed.seed_string)
	has_starter_surface_bunker = should_spawn_starter_surface_bunker(world_seed.seed_string)
	var tp_c_est := Vector2(_hollow_entrance_wx + 172.0, _hollow_entrance_wz - 124.0)
	var fire_c_est := Vector2(156.0, 12.0)

	var dry_search := func(
		avoid_pt: Vector2,
		min_avoid_dist: float,
		fallback_off: Vector2,
		radii_list: Array,
		angle_steps: int,
		check_shaft_constraints: bool
	) -> Vector2:
		var best_pt := Vector2(_hollow_entrance_wx + fallback_off.x, _hollow_entrance_wz + fallback_off.y)
		var best_score := 999999.0
		var best_fb_pt := best_pt
		var best_fb_y := -9999.0
		var min_dry_y := float(SEA_LEVEL) + 3.0
		var ab_2 := Vector2(_abandoned_bunker_slot.x, _abandoned_bunker_slot.z)
		var ak_2 := Vector2(_active_bunker_slot.x, _active_bunker_slot.z)
		var ent_2 := Vector2(_hollow_entrance_wx, _hollow_entrance_wz)
		var fp_start := Vector2(fp_cx + 2.0, fp_cz + 8.0)
		var is_distant := float(radii_list[0]) >= 100.0
		for rad_v in radii_list:
			var rad := float(rad_v)
			for ai in angle_steps:
				var ang := float(ai) * (TAU / float(angle_steps)) + 0.3
				var tx := _hollow_entrance_wx + cos(ang) * rad
				var tz := _hollow_entrance_wz + sin(ang) * rad
				var p2 := Vector2(tx, tz)
				if min_avoid_dist > 0.0 and p2.distance_to(avoid_pt) < min_avoid_dist:
					continue
				if is_distant:
					if p2.distance_to(fire_c_est) < 44.0 or p2.distance_to(ab_2) < 28.0 or p2.distance_to(ak_2) < 28.0 or p2.distance_to(ent_2) < 80.0 or p2.distance_to(tp_c_est) < 28.0:
						continue
				if check_shaft_constraints:
					var d_tp := (tp_c_est - p2).normalized()
					var d_ak := (ak_2 - p2).normalized()
					if (d_tp.x > 0.72 and absf(d_tp.y) < 0.48) or (d_ak.x > 0.72 and absf(d_ak.y) < 0.48):
						continue
				var c_sy := float(get_column_info(int(round(tx)), int(round(tz)))["surface_y"])
				var min_c := c_sy
				var max_c := c_sy
				for dx_c in [-3.5, 3.5]:
					for dz_c in [-3.5, 3.5]:
						var cy_c := float(get_column_info(int(round(tx + float(dx_c))), int(round(tz + float(dz_c))))["surface_y"])
						min_c = minf(min_c, cy_c)
						max_c = maxf(max_c, cy_c)
				if min_c < min_dry_y:
					continue
				if check_shaft_constraints:
					if max_c > 82.0:
						continue
					var gal_ok := true
					for gx_c in [8.0, 14.0, 19.6]:
						if float(get_column_info(int(round(tx + float(gx_c))), int(round(tz)))["surface_y"]) > 90.0:
							gal_ok = false
							break
					if not gal_ok:
						continue
					if get_cave_type_at(tx, c_sy - 44.0, tz) != "tiefenfels":
						continue
				var path_ok := true
				if is_distant and check_shaft_constraints:
					for tt in [0.15, 0.5, 0.85]:
						var mid_fp := fp_start.lerp(p2, float(tt))
						if float(get_column_info(int(round(mid_fp.x)), int(round(mid_fp.y)))["surface_y"]) < 54.0:
							path_ok = false
							break
				if min_c > best_fb_y:
					best_fb_y = min_c
					best_fb_pt = p2
				if path_ok and (max_c - min_c) <= (5.5 if is_distant else 3.8):
					var sc := (max_c - min_c) * 4.0 + rad * 0.25
					if sc < best_score:
						best_score = sc
						best_pt = p2
			if best_score < 999999.0:
				return best_pt
		if best_fb_y >= min_dry_y:
			return best_fb_pt
		return best_pt

	var starter_radii := [16.0, 20.0, 22.0, 26.0, 29.0]
	var distant_radii := [190.0, 220.0, 255.0, 295.0, 335.0]
	var sh_pt: Vector2 = dry_search.call(
		Vector2.ZERO,
		0.0,
		Vector2(-16.0, 20.0) if has_starter_surface_shaft else Vector2(-210.0, 120.0),
		starter_radii if has_starter_surface_shaft else distant_radii,
		16 if has_starter_surface_shaft else 24,
		not has_starter_surface_shaft
	)
	var sh_wx := sh_pt.x
	var sh_wz := sh_pt.y
	var sh_sy := float(get_column_info(int(round(sh_wx)), int(round(sh_wz)))["surface_y"])
	_surface_shaft_pos = Vector3(roundf(sh_wx), sh_sy, roundf(sh_wz))
	_showcase_cavities.append({
		"id": "shaft_showcase_mine",
		"kind": "shaft",
		"shaft_kind": "schacht_mine",
		"layer_id": "fels",
		"center": Vector3(roundf(sh_wx), (sh_sy + 18.0) * 0.5, roundf(sh_wz)),
		"rx": 4.2, "ry": maxf(18.0, (sh_sy - 18.0) * 0.5 + 1.5), "rz": 4.2,
		"radius": 3.4,
		"min_y": 18.0, "max_y": sh_sy + 2.0,
		"floor_y": 18.5,
		"surface_entry": true,
		"pierce_separator": true,
		"diggable_rim": true,
		"showcase": true,
	})
	_showcase_cavities.append({
		"id": "shaft_bottom_rail_gallery",
		"kind": "tunnel",
		"layer_id": "tiefenfels",
		"p0": Vector3(roundf(sh_wx) + 2.4, 19.6, roundf(sh_wz)),
		"p1": Vector3(roundf(sh_wx) + 19.6, 19.6, roundf(sh_wz)),
		"radius": 2.95,
		"min_y": 18.0, "max_y": 23.4,
		"floor_y": 18.42,
		"flat_floor": true,
		"diggable_rim": true,
		"showcase": true,
	})

	# Oberboden-Zugang 3: Oberbunker + geschlossene Beton-Treppenwende bis Y=43.0 (20 % in Startregion, sonst weit draussen!)
	var be_pt: Vector2 = dry_search.call(
		Vector2(sh_wx, sh_wz),
		12.0 if has_starter_surface_bunker else 28.0,
		Vector2(16.0, 22.0) if has_starter_surface_bunker else Vector2(215.0, 145.0),
		starter_radii if has_starter_surface_bunker else distant_radii,
		16 if has_starter_surface_bunker else 24,
		false
	)
	var be_wx := be_pt.x
	var be_wz := be_pt.y
	var be_sy := float(get_column_info(int(round(be_wx)), int(round(be_wz)))["surface_y"])
	_surface_bunker_entry_pos = Vector3(roundf(be_wx), be_sy, roundf(be_wz))
	# Rechteckiger Treppenschacht strikt INNERHALB der Beton-Aussenwaende von Surface_Bunkertuer (0.75 m hinter Innenwand, 0.15-0.20 m innerhalb Aussenwand -> kein Fels innen, kein Erdloch aussen!)
	_showcase_cavities.append({
		"id": "bunker_surface_stair",
		"kind": "bunker_box",
		"bunker_kind": "bunker_stairwell",
		"layer_id": "erdschicht",
		"center": Vector3(roundf(be_wx), (be_sy + 43.0) * 0.5, roundf(be_wz) - 0.05),
		"box_min": Vector3(roundf(be_wx) - 4.15, 42.2, roundf(be_wz) - 3.60),
		"box_max": Vector3(roundf(be_wx) + 4.15, be_sy + 3.2, roundf(be_wz) + 3.45),
		"rx": 4.2, "ry": maxf(6.0, (be_sy - 42.2) * 0.5), "rz": 3.6,
		"min_y": 42.2, "max_y": be_sy + 3.4,
		"floor_y": 43.0,
		"surface_entry": true,
		"diggable_rim": false,
		"showcase": true,
	})
	# Flacher unterer Ausgangsstollen hinter der Treppenwende (-Z) -> Verlassener Bunker (Vorderwand Z=+4.8)
	var be_exit_p0 := Vector3(roundf(be_wx) - 0.80, 44.5, roundf(be_wz) - 3.1)
	var be_exit_p1 := Vector3(roundf(be_wx) - 0.80, 44.5, roundf(be_wz) - 8.2)
	_showcase_cavities.append({
		"id": "bunker_stair_bottom_exit",
		"kind": "tunnel",
		"layer_id": "fels",
		"p0": be_exit_p0,
		"p1": be_exit_p1,
		"radius": 2.65,
		"min_y": 42.2, "max_y": 47.8,
		"floor_y": 43.0,
		"flat_floor": true,
		"diggable_rim": false,
		"showcase": true,
	})
	_showcase_cavities.append({
		"id": "bunker_entry_to_abandoned",
		"kind": "tunnel",
		"layer_id": "fels",
		"p0": be_exit_p1,
		"p1": _abandoned_bunker_slot + Vector3(0.0, 1.8, 5.2),
		"radius": 3.2,
		"min_y": minf(38.0, _abandoned_bunker_slot.y - 0.5),
		"max_y": maxf(49.0, _abandoned_bunker_slot.y + 6.5),
		"floor_y": 43.0,
		"diggable_rim": true,
		"showcase": true,
	})
	# Fels-Verbindung: Fels-Hoehlenteich <-> Schachtkopf (Zwischenebene Y=38.5) <-> Verlassener Bunker
	_showcase_cavities.append({
		"id": "fels_pool_to_shaft",
		"kind": "tunnel",
		"layer_id": "fels",
		"p0": Vector3(fp_cx + 2.0, 38.5, fp_cz + 8.0),
		"p1": Vector3(roundf(sh_wx), 38.5, roundf(sh_wz)),
		"radius": 3.2,
		"min_y": 35.0, "max_y": 44.5,
		"floor_y": 37.0,
		"diggable_rim": true,
		"showcase": true,
	})
	_showcase_cavities.append({
		"id": "shaft_to_abandoned_bunker",
		"kind": "tunnel",
		"layer_id": "fels",
		"p0": Vector3(roundf(sh_wx), 43.5, roundf(sh_wz)),
		"p1": _abandoned_bunker_slot + Vector3(0.0, 1.8, 5.4),
		"radius": 3.2,
		"min_y": minf(38.5, _abandoned_bunker_slot.y - 0.5),
		"max_y": maxf(49.0, _abandoned_bunker_slot.y + 6.5),
		"floor_y": 42.0,
		"diggable_rim": true,
		"showcase": true,
	})

	# 6) Garantierte Feuerhoehlen-Kammer (Kompatibilitaet v0.10: Y=11..24, abseits Hauptroute!)
	_showcase_cavities.append({
		"id": "fire_showcase_chamber",
		"kind": "fire_pocket",
		"layer_id": "tiefenfels",
		"center": Vector3(156.0, 16.5, 12.0),
		"rx": 20.0, "ry": 7.5, "rz": 20.0,
		"min_y": 10.2, "max_y": 24.4,
		"floor_y": 11.2, "ceil_y": 23.8,
		"diggable_rim": false,
		"showcase": true,
	})

	# 7) Garantierte Kristalltiefe-Kammer (mit Eisflaeche, Kristalltropfen-Regen & Fels-Deckung, strikt ueber Hollow-Siegel!)
	var kr_x := 180.0
	var kr_z := 140.0
	var kr_found := false
	for kr_rad_v in [175.0, 195.0, 215.0, 235.0]:
		var kr_rad := float(kr_rad_v)
		for ki in 16:
			var kang := float(ki) * (TAU / 16.0) + 0.65
			var ktx := cos(kang) * kr_rad
			var ktz := sin(kang) * kr_rad
			var ktsy := float(get_column_info(int(round(ktx)), int(round(ktz)))["surface_y"])
			if ktsy >= 64.0 and ktsy <= 80.0:
				kr_x = ktx
				kr_z = ktz
				kr_found = true
				break
		if kr_found:
			break
	var kr_sy := float(get_column_info(int(round(kr_x)), int(round(kr_z)))["surface_y"])
	var kr_cy := clampf(kr_sy - 69.0, WORLD_BEDROCK_Y + 22.0, 14.0)
	var kr_floor := kr_cy - 4.4
	_showcase_cavities.append({
		"id": "kristall_showcase_chamber",
		"kind": "kristall_chamber",
		"layer_id": "kristalltiefe",
		"center": Vector3(kr_x, kr_cy, kr_z),
		"rx": 24.0, "ry": 7.8, "rz": 22.0,
		"min_y": kr_cy - 5.2, "max_y": kr_cy + 7.6,
		"floor_y": kr_floor, "ceil_y": kr_cy + 7.0,
		"ice_center": Vector3(kr_x - 7.5, kr_cy - 4.35, kr_z - 2.0),
		"ice_radius": 6.8,
		"drip_center": Vector3(kr_x + 4.5, kr_cy, kr_z + 1.5),
		"drip_radius": 4.8,
		"shelter_offset": Vector3(14.5, 0.0, 0.0),
		"diggable_rim": true,
		"showcase": true,
	})

	# Durchgaengige Tiefenfels-Verbindungen (alle unter Y=26..33 Trennschicht!):
	# Schacht-Basis -> Tiefenfels-Teich -> Aktiver Bunker (Haupteingang + Nebeneingang) -> Kristall-Stollen & -Schacht -> Kristalltiefe
	var tf_hub := Vector3(roundf(sh_wx), 19.2, roundf(sh_wz))
	_showcase_cavities.append({
		"id": "shaft_to_tiefenfels_pool",
		"kind": "tunnel",
		"layer_id": "tiefenfels",
		"p0": tf_hub,
		"p1": Vector3(tp_c.x - 2.0, 20.0, tp_c.z - 8.0),
		"radius": 3.4,
		"min_y": 15.0, "max_y": 24.5,
		"floor_y": 18.0,
		"diggable_rim": true,
		"showcase": true,
	})
	_showcase_cavities.append({
		"id": "shaft_to_active_bunker",
		"kind": "tunnel",
		"layer_id": "tiefenfels",
		"p0": tf_hub,
		"p1": _active_bunker_slot + Vector3(0.0, 1.8, 9.2),
		"radius": 3.2,
		"min_y": minf(14.5, _active_bunker_slot.y - 0.5),
		"max_y": maxf(24.0, _active_bunker_slot.y + 5.2),
		"floor_y": _active_bunker_slot.y,
		"diggable_rim": true,
		"showcase": true,
	})
	# Hinweis v0.54.1: Kein Nebentunnel hinter dem Sicherheitsschalter mehr — Zugang zum aktiven Bunker nur noch ueber den Haupteingang (vorbei an Waechter 1)!
	# Kristall-Stollen vom Tiefenfels zum Kristall-Schacht -> Kristalltiefe-Kammer
	var kr_shaft_top := Vector3(kr_x - 16.0, 18.8, kr_z - 12.0)
	_showcase_cavities.append({
		"id": "tiefenfels_to_kristall_shaft",
		"kind": "tunnel",
		"layer_id": "tiefenfels",
		"p0": _active_bunker_slot + Vector3(0.0, 1.8, 10.8),
		"p1": kr_shaft_top,
		"radius": 3.4,
		"min_y": 14.0, "max_y": 24.0,
		"floor_y": 17.5,
		"diggable_rim": true,
		"showcase": true,
	})
	_showcase_cavities.append({
		"id": "shaft_kristall",
		"kind": "shaft",
		"shaft_kind": "schacht_natur",
		"layer_id": "kristalltiefe",
		"center": Vector3(kr_shaft_top.x, (19.5 + kr_floor) * 0.5, kr_shaft_top.z),
		"rx": 4.2, "ry": maxf(8.0, (20.5 - kr_floor) * 0.5 + 1.0), "rz": 4.2,
		"radius": 3.4,
		"min_y": kr_floor + 0.2, "max_y": 20.8,
		"floor_y": kr_floor + 0.5,
		"diggable_rim": true,
		"showcase": true,
	})
	_showcase_cavities.append({
		"id": "kristall_shaft_to_chamber",
		"kind": "tunnel",
		"layer_id": "kristalltiefe",
		"p0": Vector3(kr_shaft_top.x, kr_floor + 2.0, kr_shaft_top.z),
		"p1": Vector3(kr_x, kr_floor + 2.2, kr_z),
		"radius": 3.5,
		"min_y": kr_floor - 0.5, "max_y": kr_floor + 6.5,
		"floor_y": kr_floor,
		"diggable_rim": true,
		"showcase": true,
	})

	# 8) Drei seltene Hollow-POIs (strikt unterhalb der Hollow-Tiefenbarriere!)
	var lg_sy := float(get_column_info(210, -170)["surface_y"])
	var lg_floor := minf(lg_sy - 102.0, -38.0)
	lg_floor = maxf(lg_floor, WORLD_BEDROCK_Y + 8.0)
	_showcase_cavities.append({
		"id": "hollow_showcase_lavagraben",
		"kind": "hollow_poi",
		"poi_kind": "lava_graben",
		"layer_id": "hollow",
		"center": Vector3(210.0, lg_floor + 5.5, -170.0),
		"rx": 24.0, "ry": 9.5, "rz": 16.0,
		"min_y": lg_floor - 4.2, "max_y": lg_floor + 14.5,
		"floor_y": lg_floor, "ceil_y": lg_floor + 13.8,
		"trench_half_w": 3.2,
		"trench_bottom": lg_floor - 3.4,
		"lava_y": lg_floor - 0.75,
		"bridge_half_w": 2.4,
		"diggable_rim": false,
		"showcase": true,
	})

	var fw_sy := float(get_column_info(-210, 175)["surface_y"])
	var fw_floor := clampf(fw_sy - 104.0, WORLD_BEDROCK_Y + 9.0, -39.0)
	_showcase_cavities.append({
		"id": "hollow_showcase_feuerwald",
		"kind": "hollow_poi",
		"poi_kind": "hollow_feuer_wald",
		"layer_id": "hollow",
		"center": Vector3(-210.0, fw_floor + 6.5, 175.0),
		"rx": 22.0, "ry": 9.5, "rz": 20.0,
		"min_y": fw_floor - 1.2, "max_y": fw_floor + 16.2,
		"floor_y": fw_floor, "ceil_y": fw_floor + 15.6,
		"diggable_rim": false,
		"showcase": true,
	})

	var fp_sy := float(get_column_info(-200, -180)["surface_y"])
	var fp_floor := clampf(fp_sy - 106.0, WORLD_BEDROCK_Y + 8.0, -42.0)
	_showcase_cavities.append({
		"id": "hollow_showcase_feuerpilze",
		"kind": "hollow_poi",
		"poi_kind": "feuerpilze_plattform",
		"layer_id": "hollow",
		"center": Vector3(-200.0, fp_floor + 7.5, -180.0),
		"rx": 20.0, "ry": 10.5, "rz": 18.0,
		"min_y": fp_floor - 1.2, "max_y": fp_floor + 18.0,
		"floor_y": fp_floor, "ceil_y": fp_floor + 17.4,
		"diggable_rim": false,
		"showcase": true,
	})

	# Verbundene Hollow-Basalt-Tunnel zwischen allen 3 Hollow-POIs (Zugang bleibt von oben versiegelt!)
	_showcase_cavities.append({
		"id": "hollow_tunnel_lava_to_pilze",
		"kind": "tunnel",
		"layer_id": "hollow",
		"p0": Vector3(190.0, lg_floor + 2.6, -170.0),
		"p1": Vector3(-184.0, fp_floor + 2.6, -180.0),
		"radius": 3.8,
		"min_y": minf(lg_floor, fp_floor) - 1.0,
		"max_y": maxf(lg_floor, fp_floor) + 8.0,
		"floor_y": minf(lg_floor, fp_floor),
		"diggable_rim": false,
		"showcase": true,
	})
	_showcase_cavities.append({
		"id": "hollow_tunnel_pilze_to_wald",
		"kind": "tunnel",
		"layer_id": "hollow",
		"p0": Vector3(-200.0, fp_floor + 2.6, -162.0),
		"p1": Vector3(-210.0, fw_floor + 2.6, 155.0),
		"radius": 3.8,
		"min_y": minf(fp_floor, fw_floor) - 1.0,
		"max_y": maxf(fp_floor, fw_floor) + 8.0,
		"floor_y": minf(fp_floor, fw_floor),
		"diggable_rim": false,
		"showcase": true,
	})


func get_surface_shaft_pos() -> Vector3:
	return _surface_shaft_pos


func get_surface_bunker_entry_pos() -> Vector3:
	return _surface_bunker_entry_pos


func register_surface_mine_tunnel(portal_pos: Vector3, inward_dir: Vector3) -> void:
	var dir_n := Vector3(inward_dir.x, 0.0, inward_dir.z)
	if dir_n.length_squared() < 0.001:
		dir_n = Vector3.FORWARD
	dir_n = dir_n.normalized()
	var entry_seg := {
		"id": "surface_mine_gallery_entry",
		"kind": "tunnel",
		"layer_id": "fels",
		"p0": portal_pos + dir_n * 0.6 + Vector3(0.0, 1.4, 0.0),
		"p1": portal_pos + dir_n * 8.2 + Vector3(0.0, 1.4, 0.0),
		"radius": 2.05,
		"flat_floor": true,
		"floor_y": portal_pos.y - 0.55,
		"min_y": portal_pos.y - 1.10,
		"max_y": portal_pos.y + 3.6,
		"surface_entry": true,
		"diggable_rim": true,
		"showcase": true,
	}
	var deep_seg := {
		"id": "surface_mine_gallery",
		"kind": "tunnel",
		"layer_id": "fels",
		"p0": portal_pos + dir_n * 7.8 + Vector3(0.0, 1.95, 0.0),
		"p1": portal_pos + dir_n * 30.0 + Vector3(0.0, -4.5, 0.0),
		"radius": 2.35,
		"min_y": portal_pos.y - 8.5,
		"max_y": portal_pos.y + 4.8,
		"floor_y": portal_pos.y - 6.5,
		"surface_entry": true,
		"diggable_rim": true,
		"showcase": true,
	}
	_surface_mine_tunnel_reg = entry_seg
	_surface_mine_tunnels = [entry_seg, deep_seg]


func get_abandoned_bunker_slot() -> Vector3:
	return _abandoned_bunker_slot


func get_active_bunker_slot() -> Vector3:
	return _active_bunker_slot


func get_hollow_entrance_pos() -> Vector3:
	if _hollow_entrance_pos_ready:
		return _hollow_entrance_pos_cached
	var sy := int(get_column_info(int(round(_hollow_entrance_wx)), int(round(_hollow_entrance_wz)))["surface_y"])
	return Vector3(_hollow_entrance_wx, float(sy), _hollow_entrance_wz)


## Deterministische, 100 % thread-sichere geplante Unterwelt-Regionen fuer einen 128x128-m-Sektor.
## Ueberall ausserhalb dieser geplanten Kammern/Teiche/Schaechte/Bunker/POIs ist der Untergrund MASSIV GEFUELLT!
func get_sector_cavities(sx: int, sz: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var base_x := float(sx * SECTOR_CAVE_SIZE)
	var base_z := float(sz * SECTOR_CAVE_SIZE)
	var h := WorldSeed.hash_2d(sx, sz, world_seed.master_hash ^ 0x43415645)

	# 1) Faust-Hoehle in Fels (Y = 36..51, NIE in Erdschicht!)
	var fx := base_x + 28.0 + float(posmod(h, 72))
	var fz := base_z + 28.0 + float(posmod(h >> 7, 72))
	var f_dist_sq := fx * fx + fz * fz
	if f_dist_sq > 96.0 * 96.0:
		var f_sy := float(get_column_info(int(round(fx)), int(round(fz)))["surface_y"])
		if f_sy >= float(SEA_LEVEL + 4):
			var f_ceil := minf(f_sy - 11.0, 51.0)
			if f_ceil >= 44.0:
				var frx := 17.0 + float(posmod(h >> 13, 8))
				var frz := 15.0 + float(posmod(h >> 17, 7))
				out.append({
					"id": "faust_%d_%d" % [sx, sz],
					"kind": "faust_pocket",
					"layer_id": "fels",
					"center": Vector3(fx, 41.5, fz),
					"rx": frx, "ry": 6.2, "rz": frz,
					"min_y": 35.8, "max_y": f_ceil,
					"floor_y": 37.5, "ceil_y": f_ceil,
					"diggable_rim": true,
				})

	# 2) Lokalisierter Hoehlenteich (~45 % der Sektoren, Fels oder Tiefenfels — KEINE globale Wasserflaeche!)
	var hp := WorldSeed.hash_2d(sx, sz, world_seed.master_hash ^ 0x504F4F4C)
	if posmod(hp, 100) < 45:
		var px := base_x + 24.0 + float(posmod(hp >> 8, 80))
		var pz := base_z + 24.0 + float(posmod(hp >> 16, 80))
		if px * px + pz * pz > 150.0 * 150.0:
			var p_layer := "fels" if posmod(hp >> 22, 2) == 0 else "tiefenfels"
			var p_sy := float(get_column_info(int(round(px)), int(round(pz)))["surface_y"])
			var ok_pool := (p_sy >= float(SEA_LEVEL - 2)) if p_layer == "tiefenfels" else (p_sy >= float(SEA_LEVEL + 5))
			if ok_pool:
				var py := 40.5 if p_layer == "fels" else 19.6
				var p_floor := 37.2 if p_layer == "fels" else 15.8
				var p_ceil := minf(p_sy - 11.5, 48.2) if p_layer == "fels" else 25.0
				var pr := 8.5 + float(posmod(hp >> 24, 4))
				out.append({
					"id": "pool_%s_%d_%d" % [p_layer, sx, sz],
					"kind": "cave_water_pool",
					"layer_id": p_layer,
					"center": Vector3(px, py, pz),
					"rx": pr, "ry": (p_ceil - p_floor) * 0.55, "rz": pr,
					"min_y": p_floor - 1.0, "max_y": p_ceil + 0.8,
					"floor_y": p_floor, "ceil_y": p_ceil,
					"pool_y": py,
					"diggable_rim": true,
				})

	# 3) Schacht (nur ausserhalb r > 145 m, verbindet Fels <-> Tiefenfels)
	var hs := WorldSeed.hash_2d(sx, sz, world_seed.master_hash ^ 0x53484146)
	if posmod(hs, 100) < 28:
		var shx := base_x + 32.0 + float(posmod(hs >> 8, 64))
		var shz := base_z + 32.0 + float(posmod(hs >> 15, 64))
		if shx * shx + shz * shz > 145.0 * 145.0:
			var sh_kinds := ["schacht_natur", "schacht_mine", "schacht_eingestuerzt"]
			var sh_k: String = str(sh_kinds[posmod(hs >> 21, sh_kinds.size())])
			out.append({
				"id": "shaft_%d_%d" % [sx, sz],
				"kind": "shaft",
				"shaft_kind": sh_k,
				"layer_id": "fels",
				"center": Vector3(shx, 32.0, shz),
				"rx": 4.2, "ry": 15.0, "rz": 4.2,
				"radius": 3.6,
				"min_y": 18.0, "max_y": 46.5,
				"floor_y": 18.5,
				"diggable_rim": true,
			})

	# 4) Begrenzte Feuerhoehlen-Tasche (Tiefenfels, r > 140 m)
	var hf := WorldSeed.hash_2d(sx, sz, world_seed.master_hash ^ 0x46495245)
	if posmod(hf, 100) < 30:
		var fcx := base_x + 32.0 + float(posmod(hf >> 8, 64))
		var fcz := base_z + 32.0 + float(posmod(hf >> 14, 64))
		if fcx * fcx + fcz * fcz > 140.0 * 140.0:
			out.append({
				"id": "fire_%d_%d" % [sx, sz],
				"kind": "fire_pocket",
				"layer_id": "tiefenfels",
				"center": Vector3(fcx, 16.5, fcz),
				"rx": 18.0, "ry": 7.0, "rz": 18.0,
				"min_y": 10.4, "max_y": 24.4,
				"floor_y": 11.2, "ceil_y": 23.8,
				"diggable_rim": false,
			})

	# 5) Orvex-Kaverne (nur innerhalb _is_orvex_pocket, r >= 180 m)
	var ox := base_x + 64.0
	var oz := base_z + 64.0
	if ox * ox + oz * oz >= 185.0 * 185.0 and _is_orvex_pocket(ox, oz):
		out.append({
			"id": "orvex_%d_%d" % [sx, sz],
			"kind": "orvex_pocket",
			"layer_id": "tiefenfels",
			"center": Vector3(ox, 25.0, oz),
			"rx": 28.0, "ry": 13.0, "rz": 28.0,
			"min_y": 15.0, "max_y": 38.5,
			"floor_y": 16.5, "ceil_y": 37.5,
			"diggable_rim": true,
		})

	# 6) Kristalltiefe-Kammer (1 pro Sektor ausserhalb r < 140 m -> echte begehbare Kristallebene!)
	var hk := WorldSeed.hash_2d(sx, sz, world_seed.master_hash ^ 0x4B524953)
	if posmod(hk, 100) < 55:
		var kx := base_x + 30.0 + float(posmod(hk >> 8, 68))
		var kz := base_z + 30.0 + float(posmod(hk >> 15, 68))
		if kx * kx + kz * kz > 140.0 * 140.0:
			var k_sy := float(get_column_info(int(round(kx)), int(round(kz)))["surface_y"])
			var k_cy := clampf(k_sy - 69.0, WORLD_BEDROCK_Y + 22.0, 14.0)
			if k_sy - (k_cy - 4.4) < HOLLOW_SEAL_MIN_DEPTH - 1.5:
				out.append({
					"id": "kristall_%d_%d" % [sx, sz],
					"kind": "kristall_chamber",
					"layer_id": "kristalltiefe",
					"center": Vector3(kx, k_cy, kz),
					"rx": 22.0, "ry": 7.5, "rz": 20.0,
					"min_y": k_cy - 5.0, "max_y": k_cy + 7.2,
					"floor_y": k_cy - 4.4, "ceil_y": k_cy + 6.8,
					"ice_center": Vector3(kx - 7.0, k_cy - 4.35, kz - 1.5),
					"ice_radius": 6.2,
					"drip_center": Vector3(kx + 4.2, k_cy, kz + 1.2),
					"drip_radius": 4.6,
					"shelter_offset": Vector3(13.0, 0.0, 0.0),
					"diggable_rim": true,
				})

	# 7) Seltene Hollow-Sonderorte (aus UndergroundLayerSystem Tabelle, strikt unter Hollow-Siegel!)
	var h_poi := UndergroundLayerSystem.get_hollow_poi_in_sector(sx, sz, world_seed.master_hash)
	if not h_poi.is_empty():
		var hpx := base_x + 32.0 + float(posmod(h >> 11, 64))
		var hpz := base_z + 32.0 + float(posmod(h >> 19, 64))
		if hpx * hpx + hpz * hpz > 240.0 * 240.0:
			var h_sy := float(get_column_info(int(round(hpx)), int(round(hpz)))["surface_y"])
			var h_fl := clampf(h_sy - 104.0, WORLD_BEDROCK_Y + 9.0, -38.5)
			if h_poi == "lava_graben":
				out.append({
					"id": "hollow_lava_%d_%d" % [sx, sz],
					"kind": "hollow_poi",
					"poi_kind": "lava_graben",
					"layer_id": "hollow",
					"center": Vector3(hpx, h_fl + 5.5, hpz),
					"rx": 24.0, "ry": 9.5, "rz": 16.0,
					"min_y": h_fl - 4.2, "max_y": h_fl + 14.5,
					"floor_y": h_fl, "ceil_y": h_fl + 13.8,
					"trench_half_w": 3.2,
					"trench_bottom": h_fl - 3.4,
					"lava_y": h_fl - 0.75,
					"bridge_half_w": 2.4,
					"diggable_rim": false,
				})
			elif h_poi == "hollow_feuer_wald":
				out.append({
					"id": "hollow_wald_%d_%d" % [sx, sz],
					"kind": "hollow_poi",
					"poi_kind": "hollow_feuer_wald",
					"layer_id": "hollow",
					"center": Vector3(hpx, h_fl + 6.5, hpz),
					"rx": 22.0, "ry": 9.5, "rz": 20.0,
					"min_y": h_fl - 1.2, "max_y": h_fl + 16.2,
					"floor_y": h_fl, "ceil_y": h_fl + 15.6,
					"diggable_rim": false,
				})
			elif h_poi == "feuerpilze_plattform":
				out.append({
					"id": "hollow_pilze_%d_%d" % [sx, sz],
					"kind": "hollow_poi",
					"poi_kind": "feuerpilze_plattform",
					"layer_id": "hollow",
					"center": Vector3(hpx, h_fl + 7.5, hpz),
					"rx": 20.0, "ry": 10.5, "rz": 18.0,
					"min_y": h_fl - 1.2, "max_y": h_fl + 18.0,
					"floor_y": h_fl, "ceil_y": h_fl + 17.4,
					"diggable_rim": false,
				})
	return out


func _region_intersects_xz_box(reg: Dictionary, x0: float, z0: float, x1: float, z1: float, margin: float = 2.0) -> bool:
	var kind := str(reg.get("kind", ""))
	if kind == "tunnel":
		var p0: Vector3 = reg["p0"]
		var p1: Vector3 = reg["p1"]
		var r := float(reg.get("radius", 3.2)) + margin
		return maxf(p0.x, p1.x) + r >= x0 and minf(p0.x, p1.x) - r <= x1 and maxf(p0.z, p1.z) + r >= z0 and minf(p0.z, p1.z) - r <= z1
	if kind == "bunker_box":
		var bmin: Vector3 = reg["box_min"]
		var bmax: Vector3 = reg["box_max"]
		return bmax.x + margin >= x0 and bmin.x - margin <= x1 and bmax.z + margin >= z0 and bmin.z - margin <= z1
	var c: Vector3 = reg["center"]
	var rx := float(reg.get("rx", 10.0)) + margin
	var rz := float(reg.get("rz", 10.0)) + margin
	return c.x + rx >= x0 and c.x - rx <= x1 and c.z + rz >= z0 and c.z - rz <= z1


func get_planned_underground_regions_in_chunk(cx: int, cz: int) -> Array[Dictionary]:
	var x0 := float(cx * CHUNK_SIZE) - 2.0
	var z0 := float(cz * CHUNK_SIZE) - 2.0
	var x1 := x0 + float(CHUNK_SIZE) + 4.0
	var z1 := z0 + float(CHUNK_SIZE) + 4.0
	var out: Array[Dictionary] = []

	# Garantierte Eingangs-Grotte + Halle
	var ec_min_x := _hollow_entrance_wx - 28.0
	var ec_max_x := _hollow_entrance_wx + 12.0
	var ec_min_z := _hollow_entrance_wz - 22.0
	var ec_max_z := _hollow_entrance_wz + 22.0
	if ec_max_x >= x0 and ec_min_x <= x1 and ec_max_z >= z0 and ec_min_z <= z1:
		out.append({
			"id": "hollow_entrance_gallery",
			"kind": "entrance_gallery",
			"layer_id": "fels",
			"center": Vector3(_hollow_entrance_wx - 10.0, _hollow_chamber_y, _hollow_entrance_wz - 3.0),
			"rx": 22.0, "ry": 14.0, "rz": 22.0,
			"min_y": _hollow_chamber_y - 4.5, "max_y": float(CHUNK_HEIGHT - 4),
			"floor_y": _hollow_chamber_y - 2.0,
			"diggable_rim": true,
		})

	for reg in _showcase_cavities:
		if _region_intersects_xz_box(reg, x0, z0, x1, z1, 3.0):
			out.append(reg)

	for m_reg in _surface_mine_tunnels:
		if _region_intersects_xz_box(m_reg, x0, z0, x1, z1, 3.0):
			out.append(m_reg)

	var sx0 := int(floor(x0 / float(SECTOR_CAVE_SIZE)))
	var sx1 := int(floor(x1 / float(SECTOR_CAVE_SIZE)))
	var sz0 := int(floor(z0 / float(SECTOR_CAVE_SIZE)))
	var sz1 := int(floor(z1 / float(SECTOR_CAVE_SIZE)))
	for sz in range(sz0, sz1 + 1):
		for sx in range(sx0, sx1 + 1):
			for reg in get_sector_cavities(sx, sz):
				if _region_intersects_xz_box(reg, x0, z0, x1, z1, 3.0):
					out.append(reg)
	return out


func chunk_has_planned_underground_regions(cx: int, cz: int) -> bool:
	return not get_planned_underground_regions_in_chunk(cx, cz).is_empty()


func chunk_has_surface_entry_region(cx: int, cz: int) -> bool:
	var regs := get_planned_underground_regions_in_chunk(cx, cz)
	for reg in regs:
		if bool(reg.get("surface_entry", false)):
			return true
	return false


func _eval_single_cavity_sdf(reg: Dictionary, wx: float, wy: float, wz: float, surface_y: float) -> float:
	var min_y := float(reg.get("min_y", WORLD_BEDROCK_Y + 4.0))
	var max_y := float(reg.get("max_y", 52.0))
	if wy < min_y - 2.5 or wy > max_y + 2.5:
		return 999.0
	var kind := str(reg.get("kind", ""))
	if kind == "bunker_box":
		var bmin: Vector3 = reg["box_min"]
		var bmax: Vector3 = reg["box_max"]
		if wx < bmin.x - 1.5 or wx > bmax.x + 1.5 or wz < bmin.z - 1.5 or wz > bmax.z + 1.5:
			return 999.0
		var qx := maxf(bmin.x - wx, wx - bmax.x)
		var qy := maxf(bmin.y - wy, wy - bmax.y)
		var qz := maxf(bmin.z - wz, wz - bmax.z)
		return maxf(qx, maxf(qy, qz))
	if kind == "tunnel":
		var p0: Vector3 = reg["p0"]
		var p1: Vector3 = reg["p1"]
		var rad := float(reg.get("radius", 3.2))
		var seg := p1 - p0
		var seg_len_sq := maxf(0.001, seg.length_squared())
		var t := clampf((Vector3(wx, wy, wz) - p0).dot(seg) / seg_len_sq, 0.0, 1.0)
		var cp := p0 + seg * t
		var dx := wx - cp.x
		var dy := (wy - cp.y) * 1.15
		var dz := wz - cp.z
		if bool(reg.get("flat_floor", false)):
			var f_y := float(reg.get("floor_y", min_y))
			var horiz := sqrt(dx * dx + dz * dz)
			if horiz > rad + 2.5:
				return 999.0
			var hr := clampf(horiz / maxf(1.0, rad), 0.0, 1.0)
			var ceil_y := f_y + rad * 1.45 - (hr * hr) * (rad * 0.45)
			var wall_n := _cave_noise.get_noise_3d(wx * 0.85, wy * 0.85, wz * 0.85) * 0.18
			return maxf(maxf(horiz - rad + wall_n, wy - ceil_y + wall_n), f_y - wy)
		var dist := sqrt(dx * dx + dy * dy + dz * dz)
		if dist > rad + 2.5:
			return 999.0
		return dist - rad + _cave_noise.get_noise_3d(wx * 1.2, wy * 1.2, wz * 1.2) * 0.45
	if kind == "shaft":
		var sc: Vector3 = reg["center"]
		if bool(reg.get("surface_entry", false)):
			var bx := absf(wx - sc.x) - 3.22
			var bz := absf(wz - sc.z) - 3.22
			if bx > 2.5 or bz > 2.5:
				return 999.0
			var box_sd := maxf(bx, bz) + _cave_noise.get_noise_3d(wx * 0.9, wy * 0.7, wz * 0.9) * 0.12
			var y_fade_s := maxf(min_y - wy, wy - max_y)
			return maxf(box_sd, y_fade_s)
		var sr := float(reg.get("radius", 3.6))
		var dxz := Vector2(wx - sc.x, wz - sc.z).length()
		if dxz > sr + 2.5:
			return 999.0
		var y_fade := maxf(min_y - wy, wy - max_y)
		var r_sd := dxz - sr + _cave_noise.get_noise_3d(wx * 1.1, wy * 0.9, wz * 1.1) * 0.35
		return maxf(r_sd, y_fade)

	var c: Vector3 = reg["center"]
	var rx := float(reg.get("rx", 16.0))
	var ry := float(reg.get("ry", 7.0))
	var rz := float(reg.get("rz", 16.0))
	var dx := wx - c.x
	var dz := wz - c.z
	if absf(dx) > rx + 3.0 or absf(dz) > rz + 3.0:
		return 999.0
	var floor_y := float(reg.get("floor_y", c.y - ry * 0.5))
	var ceil_y := float(reg.get("ceil_y", c.y + ry * 0.8))
	var nx := dx / maxf(1.0, rx)
	var nz := dz / maxf(1.0, rz)
	var h_norm := sqrt(nx * nx + nz * nz)
	var wall_n := _cave_noise.get_noise_3d(wx * 0.9, wy * 1.1, wz * 0.9) * 0.14
	var eff_h := h_norm + wall_n
	if eff_h > 1.20:
		return 999.0
	var dome_ceil := lerpf(ceil_y, floor_y + 1.2, clampf(eff_h * eff_h * 0.82, 0.0, 1.0))
	var dome_floor := floor_y + _detail_noise.get_noise_2d(wx * 1.4, wz * 1.4) * 0.35

	if kind == "cave_water_pool":
		var pool_y := float(reg.get("pool_y", floor_y + 3.2))
		# Klar abgegrenztes Teichbecken mit sichtbarer Uferkante & Felsboden unter Wasserspiegel
		if eff_h < 0.78:
			var basin_t := clampf((0.78 - eff_h) / 0.25, 0.0, 1.0)
			dome_floor = lerpf(pool_y + 0.35, floor_y, basin_t)
		else:
			dome_floor = pool_y + 0.35 + (eff_h - 0.78) * 2.2
	elif kind == "hollow_poi" and str(reg.get("poi_kind", "")) == "lava_graben":
		var tr_hw := float(reg.get("trench_half_w", 3.2))
		var br_hw := float(reg.get("bridge_half_w", 2.4))
		var tr_bot := float(reg.get("trench_bottom", floor_y - 3.4))
		if absf(dz) < tr_hw and absf(dx) > br_hw and eff_h < 0.88:
			var tr_t := clampf((tr_hw - absf(dz)) / 1.1, 0.0, 1.0)
			dome_floor = lerpf(floor_y, tr_bot, tr_t)
		else:
			dome_floor = floor_y
	elif kind == "kristall_chamber":
		var sh_off: Vector3 = reg.get("shelter_offset", Vector3(13.0, 0.0, 0.0))
		var sd := Vector2(wx - (c.x + sh_off.x), wz - (c.z + sh_off.z)).length()
		if sd < 5.5:
			dome_ceil = minf(dome_ceil, floor_y + 3.3)
		dome_floor = floor_y
	elif kind == "fire_pocket" or kind == "orvex_pocket":
		dome_floor = floor_y
		if wy < surface_y - 10.0 and kind == "orvex_pocket":
			# Orvex-Saeulen innen fuer charakteristische Hallenwirkung
			var p_n := _detail_noise.get_noise_2d(wx * 2.4 + 41.0, wz * 2.4 - 37.0)
			if p_n > 0.56 and eff_h < 0.65:
				return 3.5

	var sd_r := (eff_h - 1.0) * minf(rx, rz)
	var sd_top := wy - dome_ceil
	var sd_bot := dome_floor - wy
	return maxf(sd_r, maxf(sd_top, sd_bot))


## Schnelle Density-Abfrage fuer Worker-Threads mit vorab gesammelten Chunk-Regionen (identisches Ergebnis).
func sample_density_with_regions(wx: float, wy: float, wz: float, surface_y: float, regions: Array[Dictionary]) -> float:
	if wy <= WORLD_BEDROCK_Y:
		return 12.0
	if wy >= float(CHUNK_HEIGHT - 2):
		return -10.0

	var d := surface_y - wy
	var ex := wx - _hollow_entrance_wx
	var ez := wz - _hollow_entrance_wz
	var e_dist_sq := ex * ex + ez * ez
	if e_dist_sq >= 1024.0 and regions.is_empty():
		var depth_f := maxf(0.0, d)
		if wy >= 26.0 and wy <= 33.0:
			d = maxf(d, 4.8)
		if depth_f >= HOLLOW_SEAL_MIN_DEPTH and depth_f <= HOLLOW_SEAL_MAX_DEPTH and not UndergroundLayerSystem.is_hollow_dig_access_enabled():
			d = maxf(d, 6.0)
		if depth_f >= 2.0 and depth_f <= 10.0:
			d = maxf(d, depth_f)
		return d

	var depth := maxf(0.0, d)
	var seal_hollow := not UndergroundLayerSystem.is_hollow_dig_access_enabled()
	var in_hollow_seal := seal_hollow and depth >= HOLLOW_SEAL_MIN_DEPTH and depth <= HOLLOW_SEAL_MAX_DEPTH

	# Garantiertes Hollow-Grottenportal (horizontal begehbar in Fels-/Hangflanke mit Ueberhang)
	var allow_entrance := surface_y >= float(SEA_LEVEL + 3)
	if e_dist_sq < 32.0 * 32.0:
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
			var fore_dx := wx - (_hollow_entrance_wx + 5.0)
			var fore_dz := wz - _hollow_entrance_wz
			var fore_r := sqrt(fore_dx * fore_dx + fore_dz * fore_dz)
			if fore_r < 8.5 and wy > surface_y - 3.5:
				var ramp_y := surface_y - (1.0 - fore_r / 8.5) * 2.4
				d = minf(d, ramp_y - wy)
		if wy < float(SEA_LEVEL - 5) or allow_entrance:
			var ch_x := wx - (_hollow_entrance_wx - 10.0)
			var ch_z := wz - (_hollow_entrance_wz - 3.0)
			var chamber_y_diff := (wy - _hollow_chamber_y) * 1.35
			var chamber_d := sqrt(ch_x * ch_x + ch_z * ch_z + chamber_y_diff * chamber_y_diff)
			if chamber_d < 22.0 and wy <= minf(surface_y - 10.5 if e_dist_sq > 14.0 * 14.0 else surface_y - 7.0, float(SEA_LEVEL - 4) if not allow_entrance else surface_y):
				var c_carve := chamber_d - 16.5 + _cave_noise.get_noise_3d(wx * 1.1, wy * 1.2, wz * 1.1) * 3.2
				if wy < _hollow_chamber_y - 2.0 and c_carve < 0.0:
					c_carve = maxf(c_carve, (_hollow_chamber_y - 2.0 - wy) * 2.4)
				d = minf(d, c_carve)

	var in_shaft := false
	var in_bunker := false
	var in_surface_entry := false
	var in_pierce := false
	for reg in regions:
		var r_kind := str(reg.get("kind", ""))
		if r_kind == "entrance_gallery":
			continue
		var is_surf_entry := bool(reg.get("surface_entry", false))
		if not is_surf_entry and (wy > surface_y - 10.0 or in_hollow_seal):
			continue
		var sd := _eval_single_cavity_sdf(reg, wx, wy, wz, surface_y)
		if sd < d:
			d = sd
		if sd < 0.0:
			if r_kind == "shaft":
				in_shaft = true
			elif r_kind == "bunker_box":
				in_bunker = true
			if is_surf_entry:
				in_surface_entry = true
			if bool(reg.get("pierce_separator", false)):
				in_pierce = true

	if wy >= 26.0 and wy <= 33.0:
		if e_dist_sq > 24.0 * 24.0 and not _is_orvex_pocket(wx, wz) and not in_shaft and not in_bunker and not in_pierce:
			d = maxf(d, 4.8)

	if in_hollow_seal:
		d = maxf(d, 6.0)

	if depth >= 2.0 and depth <= 10.0 and e_dist_sq > 22.0 * 22.0 and not in_surface_entry:
		d = maxf(d, depth)

	return d


# Vorgepackte Cavity-Typen fuer schnelles Voxel-Sampling ohne Dictionary-Lookups im Worker-Thread
const _PK_DOME := 0
const _PK_BUNKER_BOX := 1
const _PK_TUNNEL := 2
const _PK_SHAFT := 3
const _PK_POOL := 4
const _PK_LAVA_GRABEN := 5
const _PK_KRISTALL := 6
const _PK_ORVEX := 7


## Packt Chunk-Region-Dictionaries EINMAL pro Chunk in kompakte Flat-Arrays, sodass die innere
## 17x17x64-Voxel-Schleife keine String-Vergleiche und Dictionary-Lookups mehr ausfuehrt.
func pack_regions_for_fast_sdf(regions: Array[Dictionary]) -> Array:
	var packed: Array = []
	for reg in regions:
		var kind := str(reg.get("kind", ""))
		if kind == "entrance_gallery":
			continue
		var min_y := float(reg.get("min_y", WORLD_BEDROCK_Y + 4.0))
		var max_y := float(reg.get("max_y", 52.0))
		var is_surf_entry := bool(reg.get("surface_entry", false))
		var is_pierce := bool(reg.get("pierce_separator", false))
		if kind == "bunker_box":
			var bmin: Vector3 = reg["box_min"]
			var bmax: Vector3 = reg["box_max"]
			# [0]=type, [1]=min_y, [2]=max_y, [3]=is_surf, [4]=is_pierce, [5..10]=bmin/bmax
			packed.append([_PK_BUNKER_BOX, min_y, max_y, is_surf_entry, is_pierce, bmin.x, bmin.y, bmin.z, bmax.x, bmax.y, bmax.z])
		elif kind == "tunnel":
			var p0: Vector3 = reg["p0"]
			var p1: Vector3 = reg["p1"]
			var rad := float(reg.get("radius", 3.2))
			var seg := p1 - p0
			var inv_seg_len_sq := 1.0 / maxf(0.001, seg.length_squared())
			var flat_floor := bool(reg.get("flat_floor", false))
			var f_y := float(reg.get("floor_y", min_y))
			packed.append([_PK_TUNNEL, min_y, max_y, is_surf_entry, is_pierce, p0.x, p0.y, p0.z, seg.x, seg.y, seg.z, inv_seg_len_sq, rad, flat_floor, f_y, 1.0 / maxf(1.0, rad)])
		elif kind == "shaft":
			var sc: Vector3 = reg["center"]
			var sr := float(reg.get("radius", 3.6))
			packed.append([_PK_SHAFT, min_y, max_y, is_surf_entry, is_pierce, sc.x, sc.z, sr])
		else:
			var c: Vector3 = reg["center"]
			var rx := float(reg.get("rx", 16.0))
			var ry := float(reg.get("ry", 7.0))
			var rz := float(reg.get("rz", 16.0))
			var floor_y := float(reg.get("floor_y", c.y - ry * 0.5))
			var ceil_y := float(reg.get("ceil_y", c.y + ry * 0.8))
			var inv_rx := 1.0 / maxf(1.0, rx)
			var inv_rz := 1.0 / maxf(1.0, rz)
			var min_r := minf(rx, rz)
			var pk_t := _PK_DOME
			var ex0 := 0.0
			var ex1 := 0.0
			var ex2 := 0.0
			if kind == "cave_water_pool":
				pk_t = _PK_POOL
				ex0 = float(reg.get("pool_y", floor_y + 3.2))
			elif kind == "hollow_poi" and str(reg.get("poi_kind", "")) == "lava_graben":
				pk_t = _PK_LAVA_GRABEN
				ex0 = float(reg.get("trench_half_w", 3.2))
				ex1 = float(reg.get("bridge_half_w", 2.4))
				ex2 = float(reg.get("trench_bottom", floor_y - 3.4))
			elif kind == "kristall_chamber":
				pk_t = _PK_KRISTALL
				var sh_off: Vector3 = reg.get("shelter_offset", Vector3(13.0, 0.0, 0.0))
				ex0 = c.x + sh_off.x
				ex1 = c.z + sh_off.z
			elif kind == "orvex_pocket":
				pk_t = _PK_ORVEX
			packed.append([pk_t, min_y, max_y, is_surf_entry, is_pierce, c.x, c.z, rx, rz, inv_rx, inv_rz, min_r, floor_y, ceil_y, ex0, ex1, ex2])
	return packed


## Zero-Dictionary Density-Sampling fuer Worker-Threads (mathematisch identisch zu sample_density_with_regions).
func sample_density_packed(wx: float, wy: float, wz: float, surface_y: float, packed: Array, seal_hollow: bool, is_orvex_col: bool) -> float:
	if wy <= WORLD_BEDROCK_Y:
		return 12.0
	if wy >= float(CHUNK_HEIGHT - 2):
		return -10.0

	var d := surface_y - wy
	var ex := wx - _hollow_entrance_wx
	var ez := wz - _hollow_entrance_wz
	var e_dist_sq := ex * ex + ez * ez
	if e_dist_sq >= 1024.0 and packed.is_empty():
		var depth_f := maxf(0.0, d)
		if wy >= 26.0 and wy <= 33.0:
			d = maxf(d, 4.8)
		if seal_hollow and depth_f >= HOLLOW_SEAL_MIN_DEPTH and depth_f <= HOLLOW_SEAL_MAX_DEPTH:
			d = maxf(d, 6.0)
		if depth_f >= 2.0 and depth_f <= 10.0:
			d = maxf(d, depth_f)
		return d

	var depth := maxf(0.0, d)
	var in_hollow_seal := seal_hollow and depth >= HOLLOW_SEAL_MIN_DEPTH and depth <= HOLLOW_SEAL_MAX_DEPTH

	var allow_entrance := surface_y >= float(SEA_LEVEL + 3)
	if e_dist_sq < 1024.0:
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
			var fore_dx := wx - (_hollow_entrance_wx + 5.0)
			var fore_dz := wz - _hollow_entrance_wz
			var fore_r := sqrt(fore_dx * fore_dx + fore_dz * fore_dz)
			if fore_r < 8.5 and wy > surface_y - 3.5:
				var ramp_y := surface_y - (1.0 - fore_r / 8.5) * 2.4
				d = minf(d, ramp_y - wy)
		if wy < float(SEA_LEVEL - 5) or allow_entrance:
			var ch_x := wx - (_hollow_entrance_wx - 10.0)
			var ch_z := wz - (_hollow_entrance_wz - 3.0)
			var chamber_y_diff := (wy - _hollow_chamber_y) * 1.35
			var chamber_d := sqrt(ch_x * ch_x + ch_z * ch_z + chamber_y_diff * chamber_y_diff)
			if chamber_d < 22.0 and wy <= minf(surface_y - 10.5 if e_dist_sq > 196.0 else surface_y - 7.0, float(SEA_LEVEL - 4) if not allow_entrance else surface_y):
				var c_carve := chamber_d - 16.5 + _cave_noise.get_noise_3d(wx * 1.1, wy * 1.2, wz * 1.1) * 3.2
				if wy < _hollow_chamber_y - 2.0 and c_carve < 0.0:
					c_carve = maxf(c_carve, (_hollow_chamber_y - 2.0 - wy) * 2.4)
				d = minf(d, c_carve)

	var in_shaft := false
	var in_bunker := false
	var in_surface_entry := false
	var in_pierce := false
	var p_cnt := packed.size()
	for pi in p_cnt:
		var p: Array = packed[pi]
		var min_y: float = p[1]
		var max_y: float = p[2]
		if wy < min_y - 2.5 or wy > max_y + 2.5:
			continue
		var is_surf_entry: bool = p[3]
		if not is_surf_entry and (wy > surface_y - 10.0 or in_hollow_seal):
			continue
		var pk_t: int = p[0]
		var sd := 999.0
		if pk_t == _PK_BUNKER_BOX:
			var bmin_x: float = p[5]; var bmax_x: float = p[8]
			var bmin_z: float = p[7]; var bmax_z: float = p[10]
			if wx >= bmin_x - 1.5 and wx <= bmax_x + 1.5 and wz >= bmin_z - 1.5 and wz <= bmax_z + 1.5:
				var qx := maxf(bmin_x - wx, wx - bmax_x)
				var qy := maxf(float(p[6]) - wy, wy - float(p[9]))
				var qz := maxf(bmin_z - wz, wz - bmax_z)
				sd = maxf(qx, maxf(qy, qz))
		elif pk_t == _PK_TUNNEL:
			var p0x: float = p[5]; var p0y: float = p[6]; var p0z: float = p[7]
			var sx: float = p[8]; var sy_s: float = p[9]; var sz_s: float = p[10]
			var t := clampf(((wx - p0x) * sx + (wy - p0y) * sy_s + (wz - p0z) * sz_s) * float(p[11]), 0.0, 1.0)
			var dx := wx - (p0x + sx * t)
			var dy := (wy - (p0y + sy_s * t)) * 1.15
			var dz := wz - (p0z + sz_s * t)
			var rad: float = p[12]
			if bool(p[13]): # flat_floor
				var horiz := sqrt(dx * dx + dz * dz)
				if horiz <= rad + 2.5:
					var f_y: float = p[14]
					var hr := clampf(horiz * float(p[15]), 0.0, 1.0)
					var ceil_y := f_y + rad * 1.45 - (hr * hr) * (rad * 0.45)
					var wall_n := _cave_noise.get_noise_3d(wx * 0.85, wy * 0.85, wz * 0.85) * 0.18
					sd = maxf(maxf(horiz - rad + wall_n, wy - ceil_y + wall_n), f_y - wy)
			else:
				var dist := sqrt(dx * dx + dy * dy + dz * dz)
				if dist <= rad + 2.5:
					sd = dist - rad + _cave_noise.get_noise_3d(wx * 1.2, wy * 1.2, wz * 1.2) * 0.45
		elif pk_t == _PK_SHAFT:
			var scx: float = p[5]; var scz: float = p[6]
			if is_surf_entry:
				var bx := absf(wx - scx) - 3.22
				var bz := absf(wz - scz) - 3.22
				if bx <= 2.5 and bz <= 2.5:
					var box_sd := maxf(bx, bz) + _cave_noise.get_noise_3d(wx * 0.9, wy * 0.7, wz * 0.9) * 0.12
					sd = maxf(box_sd, maxf(min_y - wy, wy - max_y))
			else:
				var sr: float = p[7]
				var sdx := wx - scx
				var sdz := wz - scz
				var dxz := sqrt(sdx * sdx + sdz * sdz)
				if dxz <= sr + 2.5:
					var r_sd := dxz - sr + _cave_noise.get_noise_3d(wx * 1.1, wy * 0.9, wz * 1.1) * 0.35
					sd = maxf(r_sd, maxf(min_y - wy, wy - max_y))
		else:
			var cx_c: float = p[5]; var cz_c: float = p[6]
			var dx := wx - cx_c
			var dz := wz - cz_c
			var rx: float = p[7]; var rz: float = p[8]
			if absf(dx) <= rx + 3.0 and absf(dz) <= rz + 3.0:
				var nx := dx * float(p[9])
				var nz := dz * float(p[10])
				var h_norm := sqrt(nx * nx + nz * nz)
				var wall_n := _cave_noise.get_noise_3d(wx * 0.9, wy * 1.1, wz * 0.9) * 0.14
				var eff_h := h_norm + wall_n
				if eff_h <= 1.20:
					var floor_y: float = p[12]
					var ceil_y: float = p[13]
					var dome_ceil := lerpf(ceil_y, floor_y + 1.2, clampf(eff_h * eff_h * 0.82, 0.0, 1.0))
					var dome_floor := floor_y + _detail_noise.get_noise_2d(wx * 1.4, wz * 1.4) * 0.35
					var force_pillar := false
					if pk_t == _PK_POOL:
						var pool_y: float = p[14]
						if eff_h < 0.78:
							dome_floor = lerpf(pool_y + 0.35, floor_y, clampf((0.78 - eff_h) / 0.25, 0.0, 1.0))
						else:
							dome_floor = pool_y + 0.35 + (eff_h - 0.78) * 2.2
					elif pk_t == _PK_LAVA_GRABEN:
						var tr_hw: float = p[14]; var br_hw: float = p[15]; var tr_bot: float = p[16]
						if absf(dz) < tr_hw and absf(dx) > br_hw and eff_h < 0.88:
							dome_floor = lerpf(floor_y, tr_bot, clampf((tr_hw - absf(dz)) / 1.1, 0.0, 1.0))
						else:
							dome_floor = floor_y
					elif pk_t == _PK_KRISTALL:
						var sdx_k := wx - float(p[14])
						var sdz_k := wz - float(p[15])
						if sdx_k * sdx_k + sdz_k * sdz_k < 30.25:
							dome_ceil = minf(dome_ceil, floor_y + 3.3)
						dome_floor = floor_y
					elif pk_t == _PK_ORVEX:
						dome_floor = floor_y
						if wy < surface_y - 10.0 and eff_h < 0.65:
							if _detail_noise.get_noise_2d(wx * 2.4 + 41.0, wz * 2.4 - 37.0) > 0.56:
								sd = 3.5
								force_pillar = true
					if not force_pillar:
						var sd_r := (eff_h - 1.0) * float(p[11])
						sd = maxf(sd_r, maxf(wy - dome_ceil, dome_floor - wy))

		if sd < d:
			d = sd
		if sd < 0.0:
			if pk_t == _PK_SHAFT:
				in_shaft = true
			elif pk_t == _PK_BUNKER_BOX:
				in_bunker = true
			if is_surf_entry:
				in_surface_entry = true
			if bool(p[4]):
				in_pierce = true

	if wy >= 26.0 and wy <= 33.0:
		if e_dist_sq > 576.0 and not is_orvex_col and not in_shaft and not in_bunker and not in_pierce:
			d = maxf(d, 4.8)

	if in_hollow_seal:
		d = maxf(d, 6.0)

	if depth >= 2.0 and depth <= 10.0 and e_dist_sq > 484.0 and not in_surface_entry:
		d = maxf(d, depth)

	return d


func sample_density_with_surface(wx: float, wy: float, wz: float, surface_y: float) -> float:
	if wy <= WORLD_BEDROCK_Y:
		return 12.0
	if wy >= float(CHUNK_HEIGHT - 2):
		return -10.0
	var cx := int(floor(wx / float(CHUNK_SIZE)))
	var cz := int(floor(wz / float(CHUNK_SIZE)))
	var regions := get_planned_underground_regions_in_chunk(cx, cz)
	return sample_density_with_regions(wx, wy, wz, surface_y, regions)


## Zero-Allocation Fast-Path fuer Surface-Hoehe + Biom + Uebergang:
## Gibt Vector4(surface_y_f, float(biome), float(second_biome), border_t) zurueck.
## Mathematisch identisch zu get_column_info(), aber ohne Dictionary-/Array-Allokationen und Mutex-Locks.
func sample_surface_fast_v4(wx_f: float, wz_f: float) -> Vector4:
	var ix := int(floor(wx_f / MACRO_CELL_SIZE + 0.5))
	var iz := int(floor(wz_f / MACRO_CELL_SIZE + 0.5))
	var macro_biome := start_biome
	var second_biome := start_biome
	var border_t := 1.0
	var p_base_bias := 3.8
	var p_cont_amp := 8.5
	var p_hill_amp := 7.0
	var p_mount_amp := 6.0
	var p_dune_amp := 0.0
	var p_gigant_allow := 0.0
	var p_ocean_w := 0.0

	if ix >= -(MACRO_FAST_HALF - 1) and ix <= (MACRO_FAST_HALF - 1) and iz >= -(MACRO_FAST_HALF - 1) and iz <= (MACRO_FAST_HALF - 1):
		var best_score := INF
		var second_score := INF
		var best_cidx := -1
		for dz in range(-1, 2):
			var row_off := (iz + dz + MACRO_FAST_HALF) * MACRO_FAST_DIM
			for dx in range(-1, 2):
				var cidx := row_off + (ix + dx + MACRO_FAST_HALF)
				var ddx := wx_f - _mc_wx[cidx]
				var ddz := wz_f - _mc_wz[cidx]
				var score := ddx * ddx + ddz * ddz - _mc_wr_sq[cidx]
				if score < best_score:
					second_score = best_score
					if best_cidx >= 0:
						second_biome = _mc_biome[best_cidx]
					best_score = score
					best_cidx = cidx
				elif score < second_score:
					second_score = score
					second_biome = _mc_biome[cidx]
		macro_biome = _mc_biome[best_cidx]
		border_t = clampf((second_score - best_score) / (2.0 * MACRO_CELL_SIZE * 48.0), 0.0, 1.0)
		var inv_blend_k := 3.8 / (2.0 * MACRO_CELL_SIZE * 145.0)
		if (second_score - best_score) * inv_blend_k > 28.0:
			p_base_bias = _mc_p_base[best_cidx]
			p_cont_amp = _mc_p_cont[best_cidx]
			p_hill_amp = _mc_p_hill[best_cidx]
			p_mount_amp = _mc_p_mount[best_cidx]
			p_dune_amp = _mc_p_dune[best_cidx]
			p_gigant_allow = _mc_p_gigant[best_cidx]
			p_ocean_w = _mc_p_ocean[best_cidx]
		else:
			var w_sum := 0.0
			var pb := 0.0
			var pc := 0.0
			var ph := 0.0
			var pm := 0.0
			var pd := 0.0
			var pg := 0.0
			var po := 0.0
			for dz in range(-1, 2):
				var row_off := (iz + dz + MACRO_FAST_HALF) * MACRO_FAST_DIM
				for dx in range(-1, 2):
					var cidx := row_off + (ix + dx + MACRO_FAST_HALF)
					var ddx := wx_f - _mc_wx[cidx]
					var ddz := wz_f - _mc_wz[cidx]
					var score := ddx * ddx + ddz * ddz - _mc_wr_sq[cidx]
					var delta_s := (score - best_score) * inv_blend_k
					if delta_s > 28.0:
						continue
					var wi := exp(-clampf(delta_s, 0.0, 28.0))
					if wi < 0.0001:
						continue
					pb += _mc_p_base[cidx] * wi
					pc += _mc_p_cont[cidx] * wi
					ph += _mc_p_hill[cidx] * wi
					pm += _mc_p_mount[cidx] * wi
					pd += _mc_p_dune[cidx] * wi
					pg += _mc_p_gigant[cidx] * wi
					po += _mc_p_ocean[cidx] * wi
					w_sum += wi
			var inv_w := 1.0 / maxf(w_sum, 0.0001)
			p_base_bias = pb * inv_w
			p_cont_amp = pc * inv_w
			p_hill_amp = ph * inv_w
			p_mount_amp = pm * inv_w
			p_dune_amp = pd * inv_w
			p_gigant_allow = pg * inv_w
			p_ocean_w = po * inv_w
	else:
		var mp := _sample_macro_and_profile(wx_f, wz_f)
		var macro_info: Dictionary = mp["macro"]
		macro_biome = int(macro_info["biome"])
		second_biome = int(macro_info["second_biome"])
		border_t = float(macro_info["border_t"])
		p_base_bias = float(mp["base_bias"])
		p_cont_amp = float(mp["cont_amp"])
		p_hill_amp = float(mp["hill_amp"])
		p_mount_amp = float(mp["mount_amp"])
		p_dune_amp = float(mp["dune_amp"])
		p_gigant_allow = float(mp["gigant_allow"])
		p_ocean_w = float(mp["ocean_w"])

	var warp_x := _detail_noise.get_noise_2d(wx_f * 0.45 + 31.0, wz_f * 0.45 - 19.0) * 18.0
	var warp_z := _detail_noise.get_noise_2d(wx_f * 0.45 - 23.0, wz_f * 0.45 + 43.0) * 18.0
	var cont := _continent_noise.get_noise_2d(wx_f + warp_x, wz_f + warp_z)
	var m_raw := _mountain_noise.get_noise_2d(wx_f + warp_x * 0.65, wz_f + warp_z * 0.65)
	var ridged := 1.0 - absf(m_raw)
	var hill_n := _mountain_noise.get_noise_2d(wx_f * 0.65 + 73.0, wz_f * 0.65 - 59.0)

	var mount_mask := smoothstep(-0.18, 0.42, cont)
	var mount_t := clampf((ridged - 0.34) / 0.66, 0.0, 1.0)
	var mount_boost := (mount_t * mount_t * (3.0 - 2.0 * mount_t)) * p_mount_amp * mount_mask
	var hill_boost := (hill_n * 0.5 + 0.5) * p_hill_amp * smoothstep(-0.28, 0.25, cont)

	var detail := _detail_noise.get_noise_2d(wx_f, wz_f) * 1.85
	var micro := _micro_relief_noise.get_noise_2d(wx_f, wz_f) * 0.48

	var gigant_boost := 0.0
	var is_gigant := false
	if p_gigant_allow > 0.0001:
		var g_res := gigant_mountain.sample_column_boost(wx_f, wz_f)
		gigant_boost = g_res.x * p_gigant_allow
		is_gigant = (g_res.y > 0.5) and p_gigant_allow > 0.35

	var dune_boost := 0.0
	if p_dune_amp > 0.01:
		var phase1 := wx_f * 0.022 + wz_f * 0.014 + warp_x * 0.11
		var w1 := clampf(0.5 + 0.42 * cos(phase1) + 0.14 * sin(2.0 * phase1), 0.0, 1.0)
		var phase2 := wx_f * -0.012 + wz_f * 0.032 + warp_z * 0.09
		var w2 := 0.5 + 0.5 * cos(phase2)
		var shore_damp := smoothstep(-0.08, 0.24, cont)
		dune_boost = (pow(w1, 1.20) * 0.72 + w2 * 0.28) * p_dune_amp * shore_damp

	var hill_atten := 1.0 - clampf(p_dune_amp / 14.0, 0.0, 0.55)
	var base_elev := maxf(maxf(mount_boost, gigant_boost), dune_boost) + hill_boost * hill_atten
	var h_float := float(SEA_LEVEL) + p_base_bias + cont * p_cont_amp + base_elev + detail + micro

	var slope_weight := clampf((mount_boost + gigant_boost - 6.0) / 30.0, 0.0, 1.0)
	if slope_weight > 0.001:
		var erosion := _ridge_erosion_noise.get_noise_2d(wx_f, wz_f)
		var gully := 1.0 - absf(erosion)
		var sharp_gully := gully * gully
		h_float += (gully * 0.55 + sharp_gully * 0.45 - 0.44) * 3.4 * slope_weight
		var strata_phase := h_float * 0.19 + erosion * 3.4
		h_float += (sin(strata_phase) * 0.75 + sin(strata_phase * 2.0) * 0.25) * 0.36 * slope_weight * slope_weight

	var dist_sq := wx_f * wx_f + wz_f * wz_f
	if dist_sq > 52.0 * 52.0:
		var r_fade := clampf((sqrt(dist_sq) - 52.0) / 38.0, 0.0, 1.0)
		var r_lo_t := clampf((h_float - float(SEA_LEVEL - 8)) / 10.0, 0.0, 1.0)
		var r_lo := r_lo_t * r_lo_t * (3.0 - 2.0 * r_lo_t)
		var r_hi_t := clampf((float(SEA_LEVEL + 30) - h_float) / 14.0, 0.0, 1.0)
		var r_hi := r_hi_t * r_hi_t * (3.0 - 2.0 * r_hi_t)
		var r_gig := clampf(1.0 - gigant_boost / 14.0, 0.0, 1.0)
		var r_env := r_fade * r_lo * r_hi * r_gig
		if r_env > 0.001:
			var river_band := absf(_biome_region_noise.get_noise_2d(wx_f * 1.45 - 97.0, wz_f * 1.45 + 63.0))
			if river_band < 0.092:
				var r_t := 1.0 - river_band / 0.092
				var r_carve := r_t * r_t * (3.0 - 2.0 * r_t)
				h_float -= r_carve * 7.6 * r_env

	var shore_d := h_float - float(SEA_LEVEL)
	if absf(shore_d) < 3.4:
		var s_t := 1.0 - absf(shore_d) / 3.4
		var s_smooth := s_t * s_t * (3.0 - 2.0 * s_t)
		h_float = lerpf(h_float, float(SEA_LEVEL) + shore_d * 0.78, s_smooth * 0.24)

	var seabed := float(SEA_LEVEL) - 10.0
	if p_ocean_w > 0.001 or macro_biome == BIOME_OCEAN:
		seabed += _detail_noise.get_noise_2d(wx_f * 0.55, wz_f * 0.55) * 4.5
		if p_ocean_w > 0.001:
			h_float = lerpf(h_float, minf(h_float, seabed), smoothstep(0.0, 0.78, p_ocean_w))

	if _has_terrain_pads:
		h_float = _apply_terrain_pads(wx_f, wz_f, h_float)

	var surface_y_f := clampf(h_float, 24.0, 240.0)
	var biome := macro_biome
	if is_gigant and (macro_biome == BIOME_MOUNTAIN or macro_biome == BIOME_FROST_TUNDRA):
		biome = BIOME_GIGANT

	if biome == BIOME_OCEAN:
		surface_y_f = clampf(minf(surface_y_f, seabed), 24.0, float(SEA_LEVEL) - 3.0)

	return Vector4(surface_y_f, float(biome), float(second_biome), border_t)


func sample_surface_height_fast(wx: float, wz: float) -> float:
	return sample_surface_fast_v4(wx, wz).x


## Zero-Allocation Flussstroemungs-Vektor fuer Wasser-Meshes (Etappe 2, Ziel 03):
## Gibt Vector3(flow_dir_x, flow_dir_z, flow_strength) zurueck; Vector3.ZERO ausserhalb von Fluesse/Baechen.
func sample_river_flow_fast(wx_f: float, wz_f: float) -> Vector3:
	if (wx_f * wx_f + wz_f * wz_f) <= 48.0 * 48.0:
		return Vector3.ZERO
	var f0 := _biome_region_noise.get_noise_2d(wx_f * 1.45 - 97.0, wz_f * 1.45 + 63.0)
	var ab := absf(f0)
	if ab >= 0.125:
		return Vector3.ZERO
	var eps := 3.0
	var fx := _biome_region_noise.get_noise_2d((wx_f + eps) * 1.45 - 97.0, wz_f * 1.45 + 63.0) - f0
	var fz := _biome_region_noise.get_noise_2d(wx_f * 1.45 - 97.0, (wz_f + eps) * 1.45 + 63.0) - f0
	# Tangente senkrecht zum Flussband-Gradienten zeigt exakt entlang des Flusslaufs
	var tx := -fz
	var tz := fx
	var t_len := sqrt(tx * tx + tz * tz)
	if t_len < 0.00001:
		return Vector3.ZERO
	tx /= t_len
	tz /= t_len
	# Konsistente Flussrichtung talwaerts ueber weiten 56-m-Makrogradienten (kein 180-Grad-Flip an lokalen Bodenwellen)
	var c_fwd := _continent_noise.get_noise_2d(wx_f + tx * 56.0, wz_f + tz * 56.0)
	var c_bwd := _continent_noise.get_noise_2d(wx_f - tx * 56.0, wz_f - tz * 56.0)
	var dc := c_fwd - c_bwd
	if dc > 0.002 or (absf(dc) <= 0.002 and (tx * 0.73 + tz * 0.68) < 0.0):
		tx = -tx
		tz = -tz
	var t := clampf(1.0 - ab / 0.125, 0.0, 1.0)
	var strength := t * t * (3.0 - 2.0 * t)
	return Vector3(tx, tz, strength)


func get_surface_height_smooth(wx: float, wz: float) -> float:
	var ix := int(floor(wx))
	var iz := int(floor(wz))
	var tx := wx - float(ix)
	var tz := wz - float(iz)
	var h00 := sample_surface_height_fast(float(ix), float(iz))
	if tx == 0.0 and tz == 0.0:
		return h00
	if tz == 0.0:
		return lerpf(h00, sample_surface_height_fast(float(ix + 1), float(iz)), tx)
	if tx == 0.0:
		return lerpf(h00, sample_surface_height_fast(float(ix), float(iz + 1)), tz)
	var h10 := sample_surface_height_fast(float(ix + 1), float(iz))
	var h01 := sample_surface_height_fast(float(ix), float(iz + 1))
	var h11 := sample_surface_height_fast(float(ix + 1), float(iz + 1))
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func sample_density(wx: float, wy: float, wz: float) -> float:
	var sy := get_surface_height_smooth(wx, wz)
	return sample_density_with_surface(wx, wy, wz, sy)


static func local_index(lx: int, y: int, lz: int) -> int:
	return lx + (lz << 4) + (y << 8)


func get_column_info(wx: int, wz: int) -> Dictionary:
	var wx_f := float(wx)
	var wz_f := float(wz)
	var ix := int(floor(wx_f / MACRO_CELL_SIZE + 0.5))
	var iz := int(floor(wz_f / MACRO_CELL_SIZE + 0.5))
	var macro_biome := start_biome
	var size_tier := BIOME_SIZE_MEDIUM
	var p_base_bias := 3.8
	var p_cont_amp := 8.5
	var p_hill_amp := 7.0
	var p_mount_amp := 6.0
	var p_dune_amp := 0.0
	var p_gigant_allow := 0.0
	var p_ocean_w := 0.0

	if ix >= -(MACRO_FAST_HALF - 1) and ix <= (MACRO_FAST_HALF - 1) and iz >= -(MACRO_FAST_HALF - 1) and iz <= (MACRO_FAST_HALF - 1):
		var best_score := INF
		var second_score := INF
		var best_cidx := -1
		for dz in range(-1, 2):
			var row_off := (iz + dz + MACRO_FAST_HALF) * MACRO_FAST_DIM
			for dx in range(-1, 2):
				var cidx := row_off + (ix + dx + MACRO_FAST_HALF)
				var ddx := wx_f - _mc_wx[cidx]
				var ddz := wz_f - _mc_wz[cidx]
				var score := ddx * ddx + ddz * ddz - _mc_wr_sq[cidx]
				if score < best_score:
					second_score = best_score
					best_score = score
					best_cidx = cidx
				elif score < second_score:
					second_score = score
		macro_biome = _mc_biome[best_cidx]
		size_tier = _mc_size_tier[best_cidx]
		var inv_blend_k := 3.8 / (2.0 * MACRO_CELL_SIZE * 145.0)
		if (second_score - best_score) * inv_blend_k > 28.0:
			p_base_bias = _mc_p_base[best_cidx]
			p_cont_amp = _mc_p_cont[best_cidx]
			p_hill_amp = _mc_p_hill[best_cidx]
			p_mount_amp = _mc_p_mount[best_cidx]
			p_dune_amp = _mc_p_dune[best_cidx]
			p_gigant_allow = _mc_p_gigant[best_cidx]
			p_ocean_w = _mc_p_ocean[best_cidx]
		else:
			var w_sum := 0.0
			var pb := 0.0
			var pc := 0.0
			var ph := 0.0
			var pm := 0.0
			var pd := 0.0
			var pg := 0.0
			var po := 0.0
			for dz in range(-1, 2):
				var row_off := (iz + dz + MACRO_FAST_HALF) * MACRO_FAST_DIM
				for dx in range(-1, 2):
					var cidx := row_off + (ix + dx + MACRO_FAST_HALF)
					var ddx := wx_f - _mc_wx[cidx]
					var ddz := wz_f - _mc_wz[cidx]
					var score := ddx * ddx + ddz * ddz - _mc_wr_sq[cidx]
					var delta_s := (score - best_score) * inv_blend_k
					if delta_s > 28.0:
						continue
					var wi := exp(-clampf(delta_s, 0.0, 28.0))
					if wi < 0.0001:
						continue
					pb += _mc_p_base[cidx] * wi
					pc += _mc_p_cont[cidx] * wi
					ph += _mc_p_hill[cidx] * wi
					pm += _mc_p_mount[cidx] * wi
					pd += _mc_p_dune[cidx] * wi
					pg += _mc_p_gigant[cidx] * wi
					po += _mc_p_ocean[cidx] * wi
					w_sum += wi
			var inv_w := 1.0 / maxf(w_sum, 0.0001)
			p_base_bias = pb * inv_w
			p_cont_amp = pc * inv_w
			p_hill_amp = ph * inv_w
			p_mount_amp = pm * inv_w
			p_dune_amp = pd * inv_w
			p_gigant_allow = pg * inv_w
			p_ocean_w = po * inv_w
	else:
		var mp := _sample_macro_and_profile(wx_f, wz_f)
		var macro_info: Dictionary = mp["macro"]
		macro_biome = int(macro_info["biome"])
		size_tier = int(macro_info["size_tier"])
		p_base_bias = float(mp["base_bias"])
		p_cont_amp = float(mp["cont_amp"])
		p_hill_amp = float(mp["hill_amp"])
		p_mount_amp = float(mp["mount_amp"])
		p_dune_amp = float(mp["dune_amp"])
		p_gigant_allow = float(mp["gigant_allow"])
		p_ocean_w = float(mp["ocean_w"])

	# Sanftes Domain-Warping -> weite, geschwungene Landformen statt runder Tonkegel
	var warp_x := _detail_noise.get_noise_2d(wx_f * 0.45 + 31.0, wz_f * 0.45 - 19.0) * 18.0
	var warp_z := _detail_noise.get_noise_2d(wx_f * 0.45 - 23.0, wz_f * 0.45 + 43.0) * 18.0
	var cont := _continent_noise.get_noise_2d(wx_f + warp_x, wz_f + warp_z)
	var m_raw := _mountain_noise.get_noise_2d(wx_f + warp_x * 0.65, wz_f + warp_z * 0.65)
	var ridged := 1.0 - absf(m_raw)
	var hill_n := _mountain_noise.get_noise_2d(wx_f * 0.65 + 73.0, wz_f * 0.65 - 59.0)

	var mount_mask := smoothstep(-0.18, 0.42, cont)
	var mount_t := clampf((ridged - 0.34) / 0.66, 0.0, 1.0)
	var mount_boost := (mount_t * mount_t * (3.0 - 2.0 * mount_t)) * p_mount_amp * mount_mask
	var hill_boost := (hill_n * 0.5 + 0.5) * p_hill_amp * smoothstep(-0.28, 0.25, cont)

	var detail := _detail_noise.get_noise_2d(wx_f, wz_f) * 1.85
	var micro := _micro_relief_noise.get_noise_2d(wx_f, wz_f) * 0.48

	var gigant_boost := 0.0
	var is_gigant := false
	if p_gigant_allow > 0.0001:
		var g_res := gigant_mountain.sample_column_boost(wx_f, wz_f)
		gigant_boost = g_res.x * p_gigant_allow
		is_gigant = (g_res.y > 0.5) and p_gigant_allow > 0.35

	var dist_sq := wx_f * wx_f + wz_f * wz_f

	# Sandgebirge: weitlaeufige, windgeformte Erg-Duenen mit sanftem Querschwell (keine spitzen Kegel!)
	var dune_boost := 0.0
	if p_dune_amp > 0.01:
		var phase1 := wx_f * 0.022 + wz_f * 0.014 + warp_x * 0.11
		var w1 := clampf(0.5 + 0.42 * cos(phase1) + 0.14 * sin(2.0 * phase1), 0.0, 1.0)
		var phase2 := wx_f * -0.012 + wz_f * 0.032 + warp_z * 0.09
		var w2 := 0.5 + 0.5 * cos(phase2)
		var shore_damp := smoothstep(-0.08, 0.24, cont)
		dune_boost = (pow(w1, 1.20) * 0.72 + w2 * 0.28) * p_dune_amp * shore_damp

	var hill_atten := 1.0 - clampf(p_dune_amp / 14.0, 0.0, 0.55)
	var base_elev := maxf(maxf(mount_boost, gigant_boost), dune_boost) + hill_boost * hill_atten
	var h_float := float(SEA_LEVEL) + p_base_bias + cont * p_cont_amp + base_elev + detail + micro

	# Erosionsrinnen und alpine Felsband-Stufen NUR an echten Berghängen (Wueste bleibt geschwungen!)
	var slope_weight := clampf((mount_boost + gigant_boost - 6.0) / 30.0, 0.0, 1.0)
	if slope_weight > 0.001:
		var erosion := _ridge_erosion_noise.get_noise_2d(wx_f, wz_f)
		var gully := 1.0 - absf(erosion)
		var sharp_gully := gully * gully
		h_float += (gully * 0.55 + sharp_gully * 0.45 - 0.44) * 3.4 * slope_weight
		var strata_phase := h_float * 0.19 + erosion * 3.4
		h_float += (sin(strata_phase) * 0.75 + sin(strata_phase * 2.0) * 0.25) * 0.36 * slope_weight * slope_weight

	# Flussbett-/Tal-Erosion mit weicher C1-Smoothstep-Huellkurve
	if dist_sq > 52.0 * 52.0:
		var r_fade := clampf((sqrt(dist_sq) - 52.0) / 38.0, 0.0, 1.0)
		var r_lo_t := clampf((h_float - float(SEA_LEVEL - 8)) / 10.0, 0.0, 1.0)
		var r_lo := r_lo_t * r_lo_t * (3.0 - 2.0 * r_lo_t)
		var r_hi_t := clampf((float(SEA_LEVEL + 30) - h_float) / 14.0, 0.0, 1.0)
		var r_hi := r_hi_t * r_hi_t * (3.0 - 2.0 * r_hi_t)
		var r_gig := clampf(1.0 - gigant_boost / 14.0, 0.0, 1.0)
		var r_env := r_fade * r_lo * r_hi * r_gig
		if r_env > 0.001:
			var river_band := absf(_biome_region_noise.get_noise_2d(wx_f * 1.45 - 97.0, wz_f * 1.45 + 63.0))
			if river_band < 0.092:
				var r_t := 1.0 - river_band / 0.092
				var r_carve := r_t * r_t * (3.0 - 2.0 * r_t)
				h_float -= r_carve * 7.6 * r_env

	# Weiches Auslaufen der Uferlinie ins Wasser (sanft, aber nicht zu flach fuer Anleger)
	var shore_d := h_float - float(SEA_LEVEL)
	if absf(shore_d) < 3.4:
		var s_t := 1.0 - absf(shore_d) / 3.4
		var s_smooth := s_t * s_t * (3.0 - 2.0 * s_t)
		h_float = lerpf(h_float, float(SEA_LEVEL) + shore_d * 0.78, s_smooth * 0.24)

	# Sanfter Meeresboden-Uebergang an Kuesten zu BIOME_OCEAN
	var seabed := float(SEA_LEVEL) - 10.0
	if p_ocean_w > 0.001 or macro_biome == BIOME_OCEAN:
		seabed += _detail_noise.get_noise_2d(wx_f * 0.55, wz_f * 0.55) * 4.5
		if p_ocean_w > 0.001:
			h_float = lerpf(h_float, minf(h_float, seabed), smoothstep(0.0, 0.78, p_ocean_w))

	if _has_terrain_pads:
		h_float = _apply_terrain_pads(wx_f, wz_f, h_float)

	var surface_y_f := clampf(h_float, 24.0, 240.0)
	var surface_y := clampi(int(round(surface_y_f)), 24, 240)

	var is_mountain := is_gigant or surface_y >= SEA_LEVEL + 26 or mount_boost > 18.0
	var forest_val := _forest_noise.get_noise_2d(wx_f, wz_f)

	var temp := _temp_noise.get_noise_2d(wx_f, wz_f)
	var biome := macro_biome
	if is_gigant and (macro_biome == BIOME_MOUNTAIN or macro_biome == BIOME_FROST_TUNDRA):
		biome = BIOME_GIGANT

	if biome == BIOME_OCEAN:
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
		"biome_size_tier": size_tier,
		"biome_size_name": str(BIOME_SIZE_TIERS[clampi(size_tier, 0, BIOME_SIZE_TIERS.size() - 1)]["name"]),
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


static func _get_biome_terrain_profile(bid: int) -> Dictionary:
	match bid:
		BIOME_SAND_MOUNTAIN:
			return {"base_bias": 5.0, "cont_amp": 8.5, "hill_amp": 5.0, "mount_amp": 4.5, "dune_amp": 14.5, "gigant_allow": 0.0, "ocean_w": 0.0}
		BIOME_PLAINS, BIOME_STEPPE, BIOME_SHORE, BIOME_CRYSTAL_SHORE, BIOME_ASH_BORDER:
			return {"base_bias": 3.2, "cont_amp": 8.0, "hill_amp": 5.5, "mount_amp": 3.5, "dune_amp": 0.0, "gigant_allow": 0.0, "ocean_w": 0.0}
		BIOME_FOREST, BIOME_BEECH_FOREST, BIOME_DWARF_FOREST, BIOME_GLIMMER, BIOME_ASH_FOREST, BIOME_FUTURO:
			return {"base_bias": 4.2, "cont_amp": 9.5, "hill_amp": 9.5, "mount_amp": 9.0, "dune_amp": 0.0, "gigant_allow": 0.0, "ocean_w": 0.0}
		BIOME_ALPINE_MEADOW, BIOME_FROST_TUNDRA:
			return {"base_bias": 7.5, "cont_amp": 11.0, "hill_amp": 12.5, "mount_amp": 24.0, "dune_amp": 0.0, "gigant_allow": 0.65, "ocean_w": 0.0}
		BIOME_MOUNTAIN, BIOME_GIGANT:
			return {"base_bias": 11.0, "cont_amp": 13.0, "hill_amp": 15.0, "mount_amp": 44.0, "dune_amp": 0.0, "gigant_allow": 1.0, "ocean_w": 0.0}
		BIOME_OCEAN:
			return {"base_bias": -10.0, "cont_amp": 4.0, "hill_amp": 2.0, "mount_amp": 0.0, "dune_amp": 0.0, "gigant_allow": 0.0, "ocean_w": 1.0}
		_:
			return {"base_bias": 3.8, "cont_amp": 8.5, "hill_amp": 7.0, "mount_amp": 6.0, "dune_amp": 0.0, "gigant_allow": 0.0, "ocean_w": 0.0}


## Deterministische Power-Voronoi-Makro-Biomkarte (v0.29.0) + weiches C-infinity Gelaendeprofil (v0.49.0):
## Ein einziger 3x3-Durchlauf liefert Zellinfo UND glatt gewichtete Topografie-Parameter ohne Stufen/Kliffs.
func _sample_macro_and_profile(wx: float, wz: float) -> Dictionary:
	var ix := int(floor(wx / MACRO_CELL_SIZE + 0.5))
	var iz := int(floor(wz / MACRO_CELL_SIZE + 0.5))
	var best_score := INF
	var second_score := INF
	var best_cell: Dictionary = {}
	var second_biome := start_biome
	var scores := PackedFloat64Array()
	scores.resize(9)
	var biomes := PackedInt32Array()
	biomes.resize(9)
	var idx := 0
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var cell := get_macro_cell_by_grid(ix + dx, iz + dz)
			var ddx := wx - float(cell["center_wx"])
			var ddz := wz - float(cell["center_wz"])
			var d2_m := ddx * ddx + ddz * ddz
			var wr := float(cell["weight_r"])
			var score := d2_m - wr * wr
			scores[idx] = score
			biomes[idx] = int(cell["biome"])
			if score < best_score:
				second_score = best_score
				if not best_cell.is_empty():
					second_biome = int(best_cell["biome"])
				best_score = score
				best_cell = cell
			elif score < second_score:
				second_score = score
				second_biome = int(cell["biome"])
			idx += 1

	var inv_blend_scale := 1.0 / (2.0 * MACRO_CELL_SIZE * 145.0)
	var w_sum := 0.0
	var p_base := 0.0
	var p_cont := 0.0
	var p_hill := 0.0
	var p_mount := 0.0
	var p_dune := 0.0
	var p_gigant := 0.0
	var p_ocean := 0.0
	for i in 9:
		var delta_s := (float(scores[i]) - best_score) * inv_blend_scale * 3.8
		if delta_s > 28.0:
			continue
		var wi := exp(-clampf(delta_s, 0.0, 28.0))
		if wi < 0.0001:
			continue
		var pr := _get_biome_terrain_profile(biomes[i])
		p_base += float(pr["base_bias"]) * wi
		p_cont += float(pr["cont_amp"]) * wi
		p_hill += float(pr["hill_amp"]) * wi
		p_mount += float(pr["mount_amp"]) * wi
		p_dune += float(pr["dune_amp"]) * wi
		p_gigant += float(pr["gigant_allow"]) * wi
		p_ocean += float(pr["ocean_w"]) * wi
		w_sum += wi
	var inv_w := 1.0 / maxf(w_sum, 0.0001)
	var border_t := clampf((second_score - best_score) / (2.0 * MACRO_CELL_SIZE * 48.0), 0.0, 1.0)
	var macro_out := best_cell.duplicate()
	macro_out["second_biome"] = second_biome
	macro_out["border_t"] = border_t
	return {
		"macro": macro_out,
		"base_bias": p_base * inv_w,
		"cont_amp": p_cont * inv_w,
		"hill_amp": p_hill * inv_w,
		"mount_amp": p_mount * inv_w,
		"dune_amp": p_dune * inv_w,
		"gigant_allow": p_gigant * inv_w,
		"ocean_w": p_ocean * inv_w,
	}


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


## Zero-Allocation Makro-Biom-Abfrage fuer Biome-Maps & Worker-Mesher:
## Gibt Vector4(float(b1), float(b2), border_t, is_gigant_flag) zurueck.
func sample_macro_biome_fast_v4(wx: float, wz: float) -> Vector4:
	var ix := int(floor(wx / MACRO_CELL_SIZE + 0.5))
	var iz := int(floor(wz / MACRO_CELL_SIZE + 0.5))
	if ix >= -(MACRO_FAST_HALF - 1) and ix <= (MACRO_FAST_HALF - 1) and iz >= -(MACRO_FAST_HALF - 1) and iz <= (MACRO_FAST_HALF - 1):
		var best_score := INF
		var second_score := INF
		var best_biome := start_biome
		var second_biome := start_biome
		var has_best := false
		for dz in range(-1, 2):
			var row_off := (iz + dz + MACRO_FAST_HALF) * MACRO_FAST_DIM
			for dx in range(-1, 2):
				var cidx := row_off + (ix + dx + MACRO_FAST_HALF)
				var ddx := wx - _mc_wx[cidx]
				var ddz := wz - _mc_wz[cidx]
				var score := ddx * ddx + ddz * ddz - _mc_wr_sq[cidx]
				if score < best_score:
					second_score = best_score
					if has_best:
						second_biome = best_biome
					best_score = score
					best_biome = _mc_biome[cidx]
					has_best = true
				elif score < second_score:
					second_score = score
					second_biome = _mc_biome[cidx]
		var border_t := clampf((second_score - best_score) / (2.0 * MACRO_CELL_SIZE * 48.0), 0.0, 1.0)
		return Vector4(float(best_biome), float(second_biome), border_t, 1.0 if best_biome == BIOME_GIGANT else 0.0)
	var mc := get_macro_cell_info(wx, wz)
	var b1 := int(mc["biome"])
	return Vector4(float(b1), float(int(mc["second_biome"])), float(mc["border_t"]), 1.0 if b1 == BIOME_GIGANT else 0.0)


func _get_macro_biome(wx: int, wz: int, _temp: float, _moist: float, _reg: float, _var_n: float) -> int:
	return int(sample_macro_biome_fast_v4(float(wx), float(wz)).x)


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
	var mv := sample_macro_biome_fast_v4(wx, wz)
	var b1 := int(mv.x)
	var b2 := int(mv.y)
	var bt := mv.z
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
	var best_found := false
	var best_pos := Vector3(origin_wx, 14.0, origin_wz)
	var best_d2 := 1e18
	for reg in _showcase_cavities:
		if str(reg.get("kind", "")) == "fire_pocket":
			var c: Vector3 = reg["center"]
			var fl := float(reg.get("floor_y", 11.2))
			var cand := Vector3(c.x, fl + 1.8, c.z)
			var d2 := (cand.x - origin_wx) * (cand.x - origin_wx) + (cand.z - origin_wz) * (cand.z - origin_wz)
			if d2 <= float(max_radius * max_radius) and d2 < best_d2:
				best_d2 = d2
				best_pos = cand
				best_found = true
	var sx0 := int(floor((origin_wx - float(max_radius)) / float(SECTOR_CAVE_SIZE)))
	var sx1 := int(floor((origin_wx + float(max_radius)) / float(SECTOR_CAVE_SIZE)))
	var sz0 := int(floor((origin_wz - float(max_radius)) / float(SECTOR_CAVE_SIZE)))
	var sz1 := int(floor((origin_wz + float(max_radius)) / float(SECTOR_CAVE_SIZE)))
	for sz in range(sz0, sz1 + 1):
		for sx in range(sx0, sx1 + 1):
			for reg in get_sector_cavities(sx, sz):
				if str(reg.get("kind", "")) != "fire_pocket":
					continue
				var c: Vector3 = reg["center"]
				var fl := float(reg.get("floor_y", 11.2))
				var cand := Vector3(c.x, fl + 1.8, c.z)
				var d2 := (cand.x - origin_wx) * (cand.x - origin_wx) + (cand.z - origin_wz) * (cand.z - origin_wz)
				if d2 <= float(max_radius * max_radius) and d2 < best_d2:
					best_d2 = d2
					best_pos = cand
					best_found = true
	return {"found": best_found, "pos": best_pos, "biome": BIOME_FIRE_CAVE}


## Deterministische Tiefen-Taschen fuer Orvex-Kavernen (ausserhalb des Spawn-Trennschicht-Bereichs).
func _is_orvex_pocket(wx: float, wz: float) -> bool:
	var dist_sq := wx * wx + wz * wz
	if dist_sq < 180.0 * 180.0:
		return false
	var r := _biome_region_noise.get_noise_2d(wx * 1.15 + 211.0, wz * 1.15 - 173.0)
	return r > 0.22


func get_cave_type_at(wx: float, wy: float, wz: float) -> String:
	var sy := float(get_column_info(int(floor(wx)), int(floor(wz)))["surface_y"])
	var layer := UndergroundLayerSystem.get_layer_id_at(wy, sy)
	if layer == "hollow":
		return "hollow"
	if layer == "kristalltiefe":
		return "kristalltiefe"
	if wy >= 13.5 and wy <= 42.5 and _is_orvex_pocket(wx, wz):
		return "orvex"
	if wy < 26.5 or layer == "tiefenfels":
		var cx := int(floor(wx / float(CHUNK_SIZE)))
		var cz := int(floor(wz / float(CHUNK_SIZE)))
		for reg in get_planned_underground_regions_in_chunk(cx, cz):
			if str(reg.get("kind", "")) == "fire_pocket":
				if _eval_single_cavity_sdf(reg, wx, wy, wz, sy) <= 2.2:
					return "feuerhoehle"
		return "tiefenfels"
	if wy >= 33.5 and wy <= 55.0:
		return "faust"
	return ""


func find_faust_cave(origin_wx: float, origin_wz: float, max_radius: int = 600) -> Dictionary:
	var sx0 := int(floor((origin_wx - float(max_radius)) / float(SECTOR_CAVE_SIZE)))
	var sx1 := int(floor((origin_wx + float(max_radius)) / float(SECTOR_CAVE_SIZE)))
	var sz0 := int(floor((origin_wz - float(max_radius)) / float(SECTOR_CAVE_SIZE)))
	var sz1 := int(floor((origin_wz + float(max_radius)) / float(SECTOR_CAVE_SIZE)))
	var best_found := false
	var best_pos := Vector3(_hollow_entrance_wx - 10.0, _hollow_chamber_y + 0.5, _hollow_entrance_wz - 3.0)
	var best_d2 := (best_pos.x - origin_wx) * (best_pos.x - origin_wx) + (best_pos.z - origin_wz) * (best_pos.z - origin_wz)
	if best_d2 <= float(max_radius * max_radius):
		best_found = true
	for sz in range(sz0, sz1 + 1):
		for sx in range(sx0, sx1 + 1):
			for reg in get_sector_cavities(sx, sz):
				if str(reg.get("kind", "")) != "faust_pocket":
					continue
				var c: Vector3 = reg["center"]
				var fl := float(reg.get("floor_y", 38.0))
				var cand := Vector3(c.x, fl + 1.4, c.z)
				var d2 := (cand.x - origin_wx) * (cand.x - origin_wx) + (cand.z - origin_wz) * (cand.z - origin_wz)
				if d2 <= float(max_radius * max_radius) and (not best_found or d2 < best_d2):
					best_d2 = d2
					best_pos = cand
					best_found = true
	return {"found": best_found, "pos": best_pos, "biome": BIOME_FAUST_CAVE}


func find_orvex_cavern(origin_wx: float, origin_wz: float, max_radius: int = 900) -> Dictionary:
	var search_r := maxi(max_radius, 1800)
	var sx0 := int(floor((origin_wx - float(search_r)) / float(SECTOR_CAVE_SIZE)))
	var sx1 := int(floor((origin_wx + float(search_r)) / float(SECTOR_CAVE_SIZE)))
	var sz0 := int(floor((origin_wz - float(search_r)) / float(SECTOR_CAVE_SIZE)))
	var sz1 := int(floor((origin_wz + float(search_r)) / float(SECTOR_CAVE_SIZE)))
	var best_found := false
	var best_pos := Vector3(origin_wx + 240.0, 18.5, origin_wz + 240.0)
	var best_d2 := 1e18
	for sz in range(sz0, sz1 + 1):
		for sx in range(sx0, sx1 + 1):
			for reg in get_sector_cavities(sx, sz):
				if str(reg.get("kind", "")) != "orvex_pocket":
					continue
				var c: Vector3 = reg["center"]
				var fl := float(reg.get("floor_y", 16.5))
				var cand := Vector3(c.x, fl + 1.5, c.z)
				var d2 := (cand.x - origin_wx) * (cand.x - origin_wx) + (cand.z - origin_wz) * (cand.z - origin_wz)
				if d2 < best_d2:
					best_d2 = d2
					best_pos = cand
					best_found = true
	return {"found": best_found, "pos": best_pos, "biome": BIOME_ORVEX_CAVERN}


## Liefert alle lokalisierten Hoehlenteich-Becken, die Chunk (cx, cz) schneiden (KEINE globale Ebene!).
func get_cave_water_pools_in_chunk(cx: int, cz: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for reg in get_planned_underground_regions_in_chunk(cx, cz):
		if str(reg.get("kind", "")) == "cave_water_pool":
			out.append(reg)
	return out


func get_cave_water_info_at(world_pos: Vector3) -> Dictionary:
	var cx := int(floor(world_pos.x / float(CHUNK_SIZE)))
	var cz := int(floor(world_pos.z / float(CHUNK_SIZE)))
	for reg in get_planned_underground_regions_in_chunk(cx, cz):
		if str(reg.get("kind", "")) != "cave_water_pool":
			continue
		var c: Vector3 = reg["center"]
		var rx := float(reg.get("rx", 10.0)) * 0.80
		var rz := float(reg.get("rz", 10.0)) * 0.80
		var pool_y := float(reg.get("pool_y", 40.5))
		var floor_y := float(reg.get("floor_y", 37.2))
		var nx := (world_pos.x - c.x) / maxf(1.0, rx)
		var nz := (world_pos.z - c.z) / maxf(1.0, rz)
		if nx * nx + nz * nz <= 1.0 and world_pos.y >= floor_y - 0.8 and world_pos.y <= pool_y + 1.8:
			var sub := world_pos.y < pool_y - 0.08
			return {
				"in_pool": true,
				"submerged": sub,
				"pool_y": pool_y,
				"floor_y": floor_y,
				"depth": maxf(0.0, pool_y - floor_y),
				"pool_id": str(reg.get("id", "")),
				"layer_id": str(reg.get("layer_id", "fels")),
			}
	return {"in_pool": false, "submerged": false, "pool_y": 0.0, "floor_y": 0.0, "depth": 0.0, "pool_id": "", "layer_id": ""}


func is_point_in_cave_water(world_pos: Vector3) -> bool:
	return bool(get_cave_water_info_at(world_pos).get("submerged", false))


func get_crystal_rain_info_at(world_pos: Vector3) -> Dictionary:
	var cx := int(floor(world_pos.x / float(CHUNK_SIZE)))
	var cz := int(floor(world_pos.z / float(CHUNK_SIZE)))
	for reg in get_planned_underground_regions_in_chunk(cx, cz):
		if str(reg.get("kind", "")) != "kristall_chamber":
			continue
		var min_y := float(reg.get("min_y", -12.0))
		var max_y := float(reg.get("max_y", 10.0))
		if world_pos.y < min_y or world_pos.y > max_y:
			continue
		var dc: Vector3 = reg["drip_center"]
		var dr := float(reg.get("drip_radius", 4.6))
		if Vector2(world_pos.x - dc.x, world_pos.z - dc.z).length() <= dr:
			return {"in_drip_zone": true, "zone_center": dc, "radius": dr, "chamber_id": str(reg.get("id", ""))}
	return {"in_drip_zone": false, "zone_center": Vector3.ZERO, "radius": 0.0, "chamber_id": ""}


func is_on_kristall_ice(world_pos: Vector3) -> bool:
	var cx := int(floor(world_pos.x / float(CHUNK_SIZE)))
	var cz := int(floor(world_pos.z / float(CHUNK_SIZE)))
	for reg in get_planned_underground_regions_in_chunk(cx, cz):
		if str(reg.get("kind", "")) != "kristall_chamber":
			continue
		var ic: Vector3 = reg["ice_center"]
		var ir := float(reg.get("ice_radius", 6.2))
		if absf(world_pos.y - ic.y) <= 1.25 and Vector2(world_pos.x - ic.x, world_pos.z - ic.z).length() <= ir:
			return true
	return false


func get_hollow_lava_info_at(world_pos: Vector3) -> Dictionary:
	var cx := int(floor(world_pos.x / float(CHUNK_SIZE)))
	var cz := int(floor(world_pos.z / float(CHUNK_SIZE)))
	var best_dist := 999.0
	var lava_y_hit := -999.0
	var in_lava := false
	for reg in get_planned_underground_regions_in_chunk(cx, cz):
		if str(reg.get("kind", "")) != "hollow_poi" or str(reg.get("poi_kind", "")) != "lava_graben":
			continue
		var c: Vector3 = reg["center"]
		var rx := float(reg.get("rx", 24.0))
		var tr_hw := float(reg.get("trench_half_w", 3.2))
		var br_hw := float(reg.get("bridge_half_w", 2.4))
		var ly := float(reg.get("lava_y", -38.8))
		var fl := float(reg.get("floor_y", -38.0))
		if world_pos.y < fl - 5.0 or world_pos.y > fl + 10.0:
			continue
		var dx := world_pos.x - c.x
		var dz := world_pos.z - c.z
		var dist_x := maxf(0.0, absf(dx) - rx * 0.85)
		var dist_z := maxf(0.0, absf(dz) - tr_hw)
		var on_bridge := absf(dx) <= br_hw
		var dist_y := absf(world_pos.y - ly)
		var d_eff := sqrt(dist_x * dist_x + dist_z * dist_z + dist_y * dist_y * 0.35)
		if on_bridge and world_pos.y >= fl - 0.3:
			d_eff = maxf(d_eff, 1.4)
		if d_eff < best_dist:
			best_dist = d_eff
			lava_y_hit = ly
		if absf(dx) < rx * 0.85 and not on_bridge and absf(dz) < tr_hw - 0.25 and world_pos.y <= ly + 0.45 and world_pos.y >= fl - 4.0:
			in_lava = true
			best_dist = 0.0
			lava_y_hit = ly
	return {"near_lava": best_dist <= 6.0, "in_lava": in_lava, "dist_to_lava": best_dist, "lava_y": lava_y_hit}


## Hohlstein-/Unterwelt-Grenzschicht-Magma (Step 5):
## Direkt ueber und entlang der versiegelten Tiefengrenze (HOLLOW_SEAL_MIN_DEPTH = 79 m)
## liegt die abbaubare Magma-Grenzschicht (76..86 m Tiefe). Wird hier ein Block abgebaut,
## erkennt FluidFlowSystem die Grenzschicht und laesst Magma gedeckelt in die Oeffnung laufen.
func get_hohlstein_magma_boundary_info_at(world_pos: Vector3) -> Dictionary:
	var sy := float(get_column_info(int(floor(world_pos.x)), int(floor(world_pos.z)))["surface_y"])
	var depth := maxf(0.0, sy - world_pos.y)
	var seam_y := sy - HOLLOW_SEAL_MIN_DEPTH
	var in_boundary := (depth >= HOHLSTEIN_MAGMA_SEAM_TOP_DEPTH and depth <= HOHLSTEIN_MAGMA_SEAM_BOTTOM_DEPTH)
	var in_sheet := absf(world_pos.y - seam_y) <= 1.25
	return {
		"in_boundary": in_boundary,
		"in_sheet": in_sheet,
		"depth": depth,
		"seam_y": seam_y,
		"surface_y": sy,
	}


## Schutzregel fuer massiven Untergrund (v0.43.0):
## Minecraft-Prinzip (v0.52.0): Keine harte -10-m-Felsgrenze mehr — es darf bis zum Weltboden bzw. zur
## versiegelten Hollow-Tiefenbarriere durchgegraben werden. Tieferes Gestein braucht mit einfachem Werkzeug nur mehr Treffer!
func can_carve_at(wx: float, wy: float, wz: float) -> Dictionary:
	if wy <= WORLD_BEDROCK_Y + 3.0:
		return {"allowed": false, "reason": "Unzerstörbares Urgestein (Weltboden)."}
	var sy := float(get_column_info(int(floor(wx)), int(floor(wz)))["surface_y"])
	var depth := maxf(0.0, sy - wy)
	if depth >= HOLLOW_SEAL_MIN_DEPTH and not UndergroundLayerSystem.is_hollow_dig_access_enabled():
		return {"allowed": false, "reason": "Versiegelte Tiefenbarriere — der direkte Zugang zur Hollow ist noch verschlossen."}
	return {"allowed": true, "reason": ""}


func get_dig_hits_required(wx: float, wy: float, wz: float, tool_tier: String = "stein") -> Dictionary:
	var sy := float(get_column_info(int(floor(wx)), int(floor(wz)))["surface_y"])
	var depth := maxf(0.0, sy - wy)
	var tier := tool_tier.to_lower()
	var table: Dictionary
	var layer_lbl := "Erdschicht"
	if depth <= 9.5:
		layer_lbl = "Erdschicht"
		table = {"hand": 3, "holz": 2, "stein": 1, "eisen": 1, "kristall": 1, "diamant": 1}
	elif depth <= 35.0:
		layer_lbl = "Fels"
		table = {"hand": 10, "holz": 7, "stein": 4, "eisen": 2, "kristall": 1, "diamant": 1}
	elif depth <= 60.0:
		layer_lbl = "Tiefenfels"
		table = {"hand": 14, "holz": 10, "stein": 6, "eisen": 3, "kristall": 2, "diamant": 1}
	else:
		layer_lbl = "Kristalltiefe"
		table = {"hand": 18, "holz": 12, "stein": 8, "eisen": 4, "kristall": 2, "diamant": 2}
	return {"hits": maxi(1, int(table.get(tier, 4))), "layer_label": layer_lbl}


func find_cave_water_pool(origin_wx: float, origin_wz: float, preferred_layer: String = "") -> Dictionary:
	var best_found := false
	var best_pos := Vector3.ZERO
	var best_layer := ""
	var best_pool_y := 40.5
	var best_d2 := 1e18
	for reg in _showcase_cavities:
		if str(reg.get("kind", "")) != "cave_water_pool":
			continue
		var lid := str(reg.get("layer_id", "fels"))
		if not preferred_layer.is_empty() and lid != preferred_layer:
			continue
		var c: Vector3 = reg["center"]
		var py := float(reg.get("pool_y", 40.5))
		var rx := float(reg.get("rx", 10.0))
		# Am trockenen Uferrand direkt mit Blick auf den Teich absetzen
		var cand := Vector3(c.x + rx * 0.72, py + 1.4, c.z)
		var d2 := (cand.x - origin_wx) * (cand.x - origin_wx) + (cand.z - origin_wz) * (cand.z - origin_wz)
		if d2 < best_d2:
			best_d2 = d2
			best_pos = cand
			best_layer = lid
			best_pool_y = py
			best_found = true
	return {"found": best_found, "pos": best_pos, "layer_id": best_layer, "pool_y": best_pool_y}


func find_shaft(origin_wx: float, origin_wz: float) -> Dictionary:
	for reg in _showcase_cavities:
		if str(reg.get("kind", "")) == "shaft":
			var c: Vector3 = reg["center"]
			return {"found": true, "pos": Vector3(c.x, float(reg.get("max_y", 45.0)) - 2.0, c.z), "shaft_kind": str(reg.get("shaft_kind", "schacht_mine"))}
	return {"found": false, "pos": Vector3(origin_wx, 40.0, origin_wz), "shaft_kind": ""}


func find_crystal_depths_chamber(_origin_wx: float, _origin_wz: float, want_drip_zone: bool = false) -> Dictionary:
	for reg in _showcase_cavities:
		if str(reg.get("kind", "")) == "kristall_chamber":
			var c: Vector3 = reg["center"]
			var fl := float(reg.get("floor_y", -4.4))
			var pos := Vector3(c.x - 1.5, fl + 1.2, c.z + 5.0)
			if want_drip_zone:
				var dc: Vector3 = reg["drip_center"]
				pos = Vector3(dc.x, fl + 1.2, dc.z)
			return {"found": true, "pos": pos, "center": c, "floor_y": fl, "drip_center": reg["drip_center"], "ice_center": reg["ice_center"]}
	return {"found": false, "pos": Vector3.ZERO}


func find_hollow_poi(poi_kind: String = "any", _origin_wx: float = 0.0, _origin_wz: float = 0.0) -> Dictionary:
	for reg in _showcase_cavities:
		if str(reg.get("kind", "")) != "hollow_poi":
			continue
		var pk := str(reg.get("poi_kind", ""))
		if poi_kind != "any" and pk != poi_kind:
			continue
		var c: Vector3 = reg["center"]
		var fl := float(reg.get("floor_y", -38.0))
		var pos := Vector3(c.x, fl + 1.4, c.z + 6.0)
		if pk == "lava_graben":
			pos = Vector3(c.x, fl + 1.2, c.z + 7.5)
		elif pk == "hollow_feuer_wald":
			pos = Vector3(c.x, fl + 1.2, c.z + 8.0)
		elif pk == "feuerpilze_plattform":
			pos = Vector3(c.x - 5.0, fl + 1.2, c.z + 6.5)
		return {"found": true, "pos": pos, "poi_kind": pk, "floor_y": fl, "ceil_y": float(reg.get("ceil_y", fl + 15.0)), "center": c}
	return {"found": false, "pos": Vector3.ZERO, "poi_kind": ""}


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
				var tree_near := false
				for tdz in range(-1, 2):
					for tdx in range(-1, 2):
						if tdx == 0 and tdz == 0:
							continue
						if bool(get_column_info(dx + tdx, dz + tdz)["has_tree"]):
							tree_near = true
							break
					if tree_near:
						break
				if tree_near:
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
