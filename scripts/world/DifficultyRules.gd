class_name DifficultyRules
extends RefCounted

## Zentrale Schwierigkeitsgrad-Regeln fuer Umbrakar: Hollow (v0.54.5).
## Einzige Wahrheitsquelle fuer Friedlich-Modus, LP-Regeneration, Schaden & Gegner-Spawnrate.

const ORDER: Array[String] = ["Sanft", "Normal", "Hart", "Umbrakar"]

const PROFILES: Dictionary = {
	"Sanft": {
		"mobs_hostile": false,
		"damage_multiplier": 0.5,
		"regen_seconds_per_hp": 10.0,
		"hostile_spawn_rate_mult": 1.0,
		"max_active_creatures": 24,
		"max_spawn_queue": 12,
		"max_underground_mobs": 12,
		"spawn_cell_size": 48.0,
		"spawn_update_interval": 1.1,
		"hostile_pick_bias": 0.0,
		"hostile_extra_per_cell": 0,
		"ug_pack_scale": 1.0,
		"aggro_range_mult": 0.0,
		"short_regen_label": "Regeneration: 1 LP / 10 Sek. (Friedlich)",
		"description": "Friedlich: Alle Mobs sind da, greifen aber nicht an · Regeneration: 1 LP / 10 Sek.",
	},
	"Normal": {
		"mobs_hostile": true,
		"damage_multiplier": 1.0,
		"regen_seconds_per_hp": 20.0,
		"hostile_spawn_rate_mult": 1.0,
		"max_active_creatures": 24,
		"max_spawn_queue": 12,
		"max_underground_mobs": 12,
		"spawn_cell_size": 48.0,
		"spawn_update_interval": 1.1,
		"hostile_pick_bias": 0.0,
		"hostile_extra_per_cell": 0,
		"ug_pack_scale": 1.0,
		"aggro_range_mult": 1.0,
		"short_regen_label": "Regeneration: 1 LP / 20 Sek.",
		"description": "Standard: Mobs greifen an (1,0× Schaden, normale Spawns) · Regeneration: 1 LP / 20 Sek.",
	},
	"Hart": {
		"mobs_hostile": true,
		"damage_multiplier": 1.75,
		"regen_seconds_per_hp": 60.0,
		"hostile_spawn_rate_mult": 1.6,
		"max_active_creatures": 34,
		"max_spawn_queue": 16,
		"max_underground_mobs": 18,
		"spawn_cell_size": 40.0,
		"spawn_update_interval": 0.85,
		"hostile_pick_bias": 0.45,
		"hostile_extra_per_cell": 1,
		"ug_pack_scale": 1.5,
		"aggro_range_mult": 1.15,
		"short_regen_label": "Regeneration: 1 LP / 60 Sek.",
		"description": "Schwer: Mobs machen 1,75× Schaden & spawnen häufiger (1,6×) · Regeneration: 1 LP / 60 Sek.",
	},
	"Umbrakar": {
		"mobs_hostile": true,
		"damage_multiplier": 2.5,
		"regen_seconds_per_hp": 0.0,
		"hostile_spawn_rate_mult": 2.2,
		"max_active_creatures": 44,
		"max_spawn_queue": 20,
		"max_underground_mobs": 24,
		"spawn_cell_size": 34.0,
		"spawn_update_interval": 0.65,
		"hostile_pick_bias": 0.70,
		"hostile_extra_per_cell": 2,
		"ug_pack_scale": 2.0,
		"aggro_range_mult": 1.30,
		"short_regen_label": "Keine Auto-Regeneration (nur Heilitems)",
		"description": "Gnadenlos: Keine Auto-Regeneration (nur Heilitems) · 2,5× Schaden & höchste Spawnrate (2,2×).",
	},
}


static func normalize(diff: String) -> String:
	var low := diff.strip_edges().to_lower()
	match low:
		"sanft", "friedlich":
			return "Sanft"
		"normal":
			return "Normal"
		"hart", "hard":
			return "Hart"
		"umbrakar", "umbracker":
			return "Umbrakar"
		_:
			return "Normal"


static func get_profile(diff: String) -> Dictionary:
	return PROFILES.get(normalize(diff), PROFILES["Normal"])


static func are_mobs_hostile(diff: String) -> bool:
	return bool(get_profile(diff).get("mobs_hostile", true))


static func get_damage_multiplier(diff: String) -> float:
	return float(get_profile(diff).get("damage_multiplier", 1.0))


static func get_regen_seconds_per_hp(diff: String) -> float:
	return float(get_profile(diff).get("regen_seconds_per_hp", 0.0))


static func get_regen_rate_per_second(diff: String) -> float:
	var secs := get_regen_seconds_per_hp(diff)
	if secs <= 0.0:
		return 0.0
	return 1.0 / secs


static func is_auto_regen_enabled(diff: String) -> bool:
	return get_regen_seconds_per_hp(diff) > 0.0


static func get_hostile_spawn_rate_multiplier(diff: String) -> float:
	return float(get_profile(diff).get("hostile_spawn_rate_mult", 1.0))


static func get_max_active_creatures(diff: String) -> int:
	return int(get_profile(diff).get("max_active_creatures", 24))


static func get_max_spawn_queue(diff: String) -> int:
	return int(get_profile(diff).get("max_spawn_queue", 12))


static func get_max_underground_mobs(diff: String) -> int:
	return int(get_profile(diff).get("max_underground_mobs", 12))


static func get_spawn_cell_size(diff: String) -> float:
	return float(get_profile(diff).get("spawn_cell_size", 48.0))


static func get_spawn_update_interval(diff: String) -> float:
	return float(get_profile(diff).get("spawn_update_interval", 1.1))


static func get_hostile_pick_bias(diff: String) -> float:
	return float(get_profile(diff).get("hostile_pick_bias", 0.0))


static func get_hostile_extra_per_cell(diff: String) -> int:
	return int(get_profile(diff).get("hostile_extra_per_cell", 0))


static func get_ug_pack_scale(diff: String) -> float:
	return float(get_profile(diff).get("ug_pack_scale", 1.0))


static func get_aggro_range_multiplier(diff: String) -> float:
	return float(get_profile(diff).get("aggro_range_mult", 1.0))


static func get_description(diff: String) -> String:
	return str(get_profile(diff).get("description", ""))


static func get_short_regen_label(diff: String) -> String:
	return str(get_profile(diff).get("short_regen_label", ""))
