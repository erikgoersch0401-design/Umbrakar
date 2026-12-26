class_name UndergroundLayerSystem
extends RefCounted

## Datengetriebenes 6-Ebenen-System fuer die Unterwelt von Umbrakar: Hollow (Phase 3, Teil 2).
## Laedt alle Tiefen, Materialien, Gefahren, Erz- und Spawn-Tabellen aus res://data/underground_layers.json.
## Ebenen: oberboden -> erdschicht (KEINE Hoehlen!) -> fels -> tiefenfels -> kristalltiefe -> hollow.

const CONFIG_PATH := "res://data/underground_layers.json"

static var _load_mutex := Mutex.new()
static var _cache: Dictionary = {}
static var _cave_ranges := PackedFloat32Array()
static var _loaded: bool = false


static func ensure_loaded() -> Dictionary:
	if _loaded:
		return _cache
	_load_mutex.lock()
	if _loaded:
		_load_mutex.unlock()
		return _cache
	var loaded_dict: Dictionary = {}
	if FileAccess.file_exists(CONFIG_PATH):
		var f := FileAccess.open(CONFIG_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				loaded_dict = parsed
	if loaded_dict.is_empty():
		loaded_dict = {
			"transition_zone_m": 3.5,
			"hollow_dig_access_enabled": false,
			"layers": [
				{"id": "oberboden", "name": "Oberboden", "depth_from_m": 0.0, "depth_to_m": 2.0, "caves_allowed": false},
				{"id": "erdschicht", "name": "Erdschicht", "depth_from_m": 2.0, "depth_to_m": 10.0, "caves_allowed": false},
				{"id": "fels", "name": "Fels", "depth_from_m": 10.0, "depth_to_m": 34.0, "caves_allowed": true},
				{"id": "tiefenfels", "name": "Tiefenfels", "depth_from_m": 34.0, "depth_to_m": 60.0, "caves_allowed": true},
				{"id": "kristalltiefe", "name": "Kristalltiefe", "depth_from_m": 60.0, "depth_to_m": 84.0, "caves_allowed": true},
				{"id": "hollow", "name": "Hollow", "depth_from_m": 84.0, "depth_to_m": 160.0, "caves_allowed": true}
			],
			"ore_table": [],
			"hazards": {},
			"mob_spawn_table": [],
			"vorgorth_spawn_rule": {"requires_nest": true, "spawn_chance_per_chunk": 0.0004, "exclusion_radius_chunks": 70},
			"hollow_special_pois": {}
		}
	var ranges := PackedFloat32Array()
	var layers_arr = loaded_dict.get("layers", [])
	if typeof(layers_arr) == TYPE_ARRAY:
		for entry in layers_arr:
			if typeof(entry) == TYPE_DICTIONARY and bool(entry.get("caves_allowed", false)):
				ranges.append(float(entry.get("depth_from_m", 10.0)))
				ranges.append(float(entry.get("depth_to_m", 999.0)))
	if ranges.is_empty():
		ranges.append(10.0)
		ranges.append(999.0)
	_cache = loaded_dict
	_cave_ranges = ranges
	_loaded = true
	_load_mutex.unlock()
	return _cache


static func reload_config() -> void:
	_load_mutex.lock()
	_loaded = false
	_cache.clear()
	_cave_ranges = PackedFloat32Array()
	_load_mutex.unlock()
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
## Lock-free & ohne Dictionary-Allokationen nach Initialisierung.
static func is_cave_allowed(wy: float, surface_y: float) -> bool:
	if not _loaded:
		ensure_loaded()
	var depth := maxf(0.0, surface_y - wy)
	var ranges := _cave_ranges
	var count := ranges.size()
	var i := 0
	while i + 1 < count:
		if depth >= ranges[i] and depth < ranges[i + 1]:
			return true
		i += 2
	return false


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


static func get_all_layer_ids() -> Array[String]:
	var out: Array[String] = []
	for entry in get_all_layers():
		out.append(str(entry.get("id", "")))
	return out


static func get_hollow_poi_rules() -> Dictionary:
	return ensure_loaded().get("hollow_special_pois", {}) as Dictionary


static func get_kristalltiefe_hazards() -> Dictionary:
	var h: Dictionary = ensure_loaded().get("hazards", {})
	return {
		"cold": h.get("cold", {}),
		"crystal_rain": h.get("crystal_rain", {})
	}


static func get_layer_visual_profile(layer_id: String) -> Dictionary:
	match layer_id:
		"erdschicht":
			return {
				"display_name": "Erdschicht",
				"ambient_color": Color(0.24, 0.18, 0.13),
				"ambient_energy": 0.42,
				"fog_color": Color(0.11, 0.08, 0.06),
				"fog_density": 0.008,
				"sun_energy_mult": 0.12,
				"shader_depth_t": 0.08
			}
		"fels":
			return {
				"display_name": "Fels",
				"ambient_color": Color(0.32, 0.36, 0.42),
				"ambient_energy": 0.62,
				"fog_color": Color(0.08, 0.10, 0.13),
				"fog_density": 0.011,
				"sun_energy_mult": 0.0,
				"shader_depth_t": 0.28
			}
		"tiefenfels":
			return {
				"display_name": "Tiefenfels",
				"ambient_color": Color(0.20, 0.24, 0.30),
				"ambient_energy": 0.46,
				"fog_color": Color(0.045, 0.055, 0.075),
				"fog_density": 0.014,
				"sun_energy_mult": 0.0,
				"shader_depth_t": 0.52
			}
		"kristalltiefe":
			return {
				"display_name": "Kristalltiefe",
				"ambient_color": Color(0.32, 0.56, 0.78),
				"ambient_energy": 1.05,
				"fog_color": Color(0.08, 0.16, 0.26),
				"fog_density": 0.0075,
				"sun_energy_mult": 0.0,
				"shader_depth_t": 0.74
			}
		"hollow":
			return {
				"display_name": "Hollow",
				"ambient_color": Color(0.46, 0.20, 0.12),
				"ambient_energy": 0.74,
				"fog_color": Color(0.11, 0.04, 0.025),
				"fog_density": 0.0085,
				"sun_energy_mult": 0.0,
				"shader_depth_t": 0.94
			}
		_:
			return {
				"display_name": "Oberboden",
				"ambient_color": Color(0.60, 0.68, 0.78),
				"ambient_energy": 1.0,
				"fog_color": Color(0.62, 0.74, 0.86),
				"fog_density": 0.00052,
				"sun_energy_mult": 1.0,
				"shader_depth_t": 0.0
			}


## Stetige Tiefenkurve [0..1] fuer weiche 3.5-m-Shader-Uebergaenge zwischen allen 6 Ebenen.
static func get_normalized_depth_t(wy: float, surface_y: float) -> float:
	var depth := maxf(0.0, surface_y - wy)
	if depth <= 10.0:
		return clampf((depth / 10.0) * 0.14, 0.0, 0.14)
	if depth <= 34.0:
		return lerpf(0.14, 0.40, (depth - 10.0) / 24.0)
	if depth <= 60.0:
		return lerpf(0.40, 0.66, (depth - 34.0) / 26.0)
	if depth <= 84.0:
		return lerpf(0.66, 0.85, (depth - 60.0) / 24.0)
	return clampf(lerpf(0.85, 1.0, (depth - 84.0) / 31.0), 0.85, 1.0)


static func evaluate_cold_hazard(layer_id: String, has_torch: bool, in_shelter: bool) -> Dictionary:
	var cold: Dictionary = ensure_loaded().get("hazards", {}).get("cold", {})
	var target_layer := str(cold.get("layer", "kristalltiefe"))
	if layer_id != target_layer:
		return {
			"active": false,
			"protected": false,
			"dps": 0.0,
			"stamina_mult": 1.0,
			"warning": ""
		}
	var is_prot := has_torch or in_shelter
	var dps := 0.0 if is_prot else float(cold.get("hp_loss_per_sec_exposed", 0.35))
	var s_mult := 1.0 if is_prot else float(cold.get("stamina_drain_multiplier", 1.6))
	var warn := "" if is_prot else "Kälte in der Kristalltiefe! Fackel oder Schutz suchen (-0.35 LP/s)."
	return {
		"active": not is_prot,
		"protected": is_prot,
		"dps": dps,
		"stamina_mult": s_mult,
		"warning": warn
	}


static func evaluate_crystal_rain_hazard(in_drip_zone: bool, has_overhead_cover: bool, exposure_sec: float) -> Dictionary:
	if not in_drip_zone:
		return {
			"active": false,
			"covered": false,
			"warning_only": false,
			"dps": 0.0,
			"warning": ""
		}
	if has_overhead_cover:
		return {
			"active": false,
			"covered": true,
			"warning_only": false,
			"dps": 0.0,
			"warning": ""
		}
	var cr: Dictionary = ensure_loaded().get("hazards", {}).get("crystal_rain", {})
	var grace := float(cr.get("grace_warning_sec", 1.5))
	var raw_dps := float(cr.get("hp_loss_per_sec_under_drip", 1.25))
	if exposure_sec < grace:
		return {
			"active": true,
			"covered": false,
			"warning_only": true,
			"dps": 0.0,
			"warning": "WARNUNG: Kristalltropfen-Regen! Sofort unter Felsdecke fliehen (%.1f s)." % maxf(0.0, grace - exposure_sec)
		}
	return {
		"active": true,
		"covered": false,
		"warning_only": false,
		"dps": raw_dps,
		"warning": "GEFAHR: Kristalltropfen treffen dich (-%.2f LP/s)! Deckung suchen." % raw_dps
	}


static func evaluate_lava_hazard(dist_to_lava: float, in_lava: bool) -> Dictionary:
	var lv: Dictionary = ensure_loaded().get("hazards", {}).get("lava", {})
	var warn_dist := float(lv.get("heat_warn_distance_m", 6.0))
	var contact_dps := float(lv.get("hp_loss_per_sec_contact", 3.0))
	if in_lava:
		return {
			"active": true,
			"near": true,
			"dps": contact_dps,
			"warning": "GEFAHR: Lava-Kontakt! Sofort auf Basalt-Steg springen (-%.1f LP/s)." % contact_dps
		}
	if dist_to_lava <= warn_dist:
		return {
			"active": false,
			"near": true,
			"dps": 0.0,
			"warning": "Extreme Hitze: Lava-Graben in der Nähe (%.1f m)." % dist_to_lava
		}
	return {
		"active": false,
		"near": false,
		"dps": 0.0,
		"warning": ""
	}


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


static func get_sector_underground_features(sx: int, sz: int, seed_hash: int) -> Dictionary:
	return {
		"hollow_poi": get_hollow_poi_in_sector(sx, sz, seed_hash),
		"fels_bunker": get_bunker_rule_at(sx * 8, sz * 8, "fels", seed_hash),
		"tiefenfels_bunker": get_bunker_rule_at(sx * 8, sz * 8, "tiefenfels", seed_hash)
	}

