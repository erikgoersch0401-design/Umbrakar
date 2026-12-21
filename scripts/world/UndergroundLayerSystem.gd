class_name UndergroundLayerSystem
extends RefCounted

## Datengetriebenes 6-Ebenen-System fuer die Unterwelt von Umbrakar: Hollow (Phase 3, Teil 2).
## Laedt alle Tiefen, Materialien, Gefahren, Erz- und Spawn-Tabellen aus res://data/underground_layers.json.
## Ebenen: oberboden -> erdschicht (KEINE Hoehlen!) -> fels -> tiefenfels -> kristalltiefe -> hollow.

const CONFIG_PATH := "res://data/underground_layers.json"

static var _cache: Dictionary = {}
static var _loaded: bool = false


static func ensure_loaded() -> Dictionary:
	if _loaded and not _cache.is_empty():
		return _cache
	if FileAccess.file_exists(CONFIG_PATH):
		var f := FileAccess.open(CONFIG_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				_cache = parsed
				_loaded = true
				return _cache
	_cache = {
		"transition_zone_m": 3.5,
		"hollow_dig_access_enabled": false,
		"layers": [],
		"ore_table": [],
		"hazards": {},
		"mob_spawn_table": [],
		"vorgorth_spawn_rule": {"requires_nest": true, "spawn_chance_per_chunk": 0.0004, "exclusion_radius_chunks": 70},
		"hollow_special_pois": {}
	}
	_loaded = true
	return _cache


static func reload_config() -> void:
	_loaded = false
	_cache.clear()
	ensure_loaded()


static func get_all_layers() -> Array:
	return ensure_loaded().get("layers", []) as Array


static func get_layer_by_id(layer_id: String) -> Dictionary:
	for entry in get_all_layers():
		if str(entry.get("id", "")) == layer_id:
			return entry as Dictionary
	return {}


static func get_depth_below_surface(wy: float, surface_y: float) -> float:
	return maxf(0.0, surface_y - wy)


static func get_layer_at_depth(depth_m: float) -> Dictionary:
	var layers := get_all_layers()
	for entry in layers:
		var d0 := float(entry.get("depth_from_m", 0.0))
		var d1 := float(entry.get("depth_to_m", 999.0))
		if depth_m >= d0 and depth_m < d1:
			return entry as Dictionary
	if not layers.is_empty():
		return layers[layers.size() - 1] as Dictionary
	return {"id": "oberboden", "name": "Oberboden", "caves_allowed": false}


static func get_layer_at(wy: float, surface_y: float) -> Dictionary:
	return get_layer_at_depth(get_depth_below_surface(wy, surface_y))


static func get_layer_id_at(wy: float, surface_y: float) -> String:
	return str(get_layer_at(wy, surface_y).get("id", "oberboden"))


## Feste Regel aus Phase 3 Teil 2: In der Erdschicht (2..10 m unter Oberboden) sind KEINE Hoehlen erlaubt.
static func is_cave_allowed(wy: float, surface_y: float) -> bool:
	var layer := get_layer_at(wy, surface_y)
	return bool(layer.get("caves_allowed", false))


static func get_transition_info(wy: float, surface_y: float) -> Dictionary:
	var depth := get_depth_below_surface(wy, surface_y)
	var cfg := ensure_loaded()
	var tz := maxf(0.5, float(cfg.get("transition_zone_m", 3.5)))
	var cur := get_layer_at_depth(depth)
	var d1 := float(cur.get("depth_to_m", 999.0))
	var dist_to_next := d1 - depth
	var blend := 0.0
	var next_id := str(cur.get("id", "oberboden"))
	if dist_to_next < tz:
		blend = clampf(1.0 - dist_to_next / tz, 0.0, 1.0)
		var next_layer := get_layer_at_depth(d1 + 0.1)
		next_id = str(next_layer.get("id", next_id))
	return {
		"depth_m": depth,
		"layer_id": str(cur.get("id", "oberboden")),
		"layer_name": str(cur.get("name", "Oberboden")),
		"next_layer_id": next_id,
		"transition_blend": blend
	}


static func get_cold_damage_per_sec(layer_id: String, is_sheltered: bool = false) -> float:
	if is_sheltered:
		return 0.0
	var cold: Dictionary = ensure_loaded().get("hazards", {}).get("cold", {})
	if str(cold.get("layer", "kristalltiefe")) != layer_id:
		return 0.0
	return float(cold.get("hp_loss_per_sec_exposed", 0.35))


static func get_crystal_rain_damage_per_sec(under_drip: bool, has_cover: bool) -> float:
	if not under_drip or has_cover:
		return 0.0
	var cr: Dictionary = ensure_loaded().get("hazards", {}).get("crystal_rain", {})
	return float(cr.get("hp_loss_per_sec_under_drip", 1.25))


static func get_lava_damage_per_sec(in_lava: bool) -> float:
	if not in_lava:
		return 0.0
	var lv: Dictionary = ensure_loaded().get("hazards", {}).get("lava", {})
	return float(lv.get("hp_loss_per_sec_contact", 3.0))


static func is_hollow_dig_access_enabled() -> bool:
	return bool(ensure_loaded().get("hollow_dig_access_enabled", false))


static func get_vorgorth_spawn_rule() -> Dictionary:
	return ensure_loaded().get("vorgorth_spawn_rule", {}) as Dictionary


## Deterministische, seltene Sonder-Orte in der Hollow (immer nur wenige je 8x8-Chunk-Gebiet!).
static func get_hollow_poi_in_sector(sx: int, sz: int, seed_hash: int) -> String:
	var h := WorldSeed.hash_2d(sx, sz, seed_hash ^ 0x484F4C4C)
	var roll := float(posmod(h, 1000)) / 1000.0
	var pois: Dictionary = ensure_loaded().get("hollow_special_pois", {})
	var c_lava := float(pois.get("lava_graben", {}).get("chance_per_sector_8x8", 0.18))
	var c_fire := float(pois.get("hollow_feuer_wald", {}).get("chance_per_sector_8x8", 0.12))
	var c_mush := float(pois.get("feuerpilze_plattform", {}).get("chance_per_sector_8x8", 0.15))
	if roll < c_lava:
		return "lava_graben"
	if roll < c_lava + c_fire:
		return "hollow_feuer_wald"
	if roll < c_lava + c_fire + c_mush:
		return "feuerpilze_plattform"
	return ""


## Bestimmt deterministisch Bunker-/Schacht-Ortstyp in Fels (verlassen) oder Tiefenfels (aktiv & geschuetzt).
static func get_bunker_rule_at(cx: int, cz: int, layer_id: String, seed_hash: int) -> Dictionary:
	var h := WorldSeed.hash_2d(cx, cz, seed_hash ^ 0x42554E4B)
	if layer_id == "fels":
		if posmod(h, 100) >= 8:
			return {}
		var shaft_types := ["schacht_natur", "schacht_mine", "schacht_eingestuerzt", "bunker_verlassen"]
		var kind: String = str(shaft_types[posmod(h >> 8, shaft_types.size())])
		return {
			"kind": kind,
			"layer": "fels",
			"active": false,
			"locked": false,
			"alarm_enabled": false,
			"rooms": ["Eingang", "Lager", "Schlafbereich", "Technik"] if kind == "bunker_verlassen" else []
		}
	elif layer_id == "tiefenfels":
		if posmod(h, 100) >= 6:
			return {}
		var purposes := ["Forschung", "Lager", "Kommando", "Zuflucht"]
		var purpose: String = str(purposes[posmod(h >> 8, purposes.size())])
		var access_opts := ["Schluessel", "Code", "Nebeneingang", "Strom abschalten"]
		return {
			"kind": "bunker_aktiv_" + purpose.to_lower(),
			"purpose": purpose,
			"layer": "tiefenfels",
			"active": true,
			"locked": true,
			"requires_access": str(access_opts[posmod(h >> 12, access_opts.size())]),
			"alarm_enabled": true,
			"guard_rule": "Vorbereitet fuer Phase 4 (Wachen/Kameras bei Alarm)"
		}
	return {}
