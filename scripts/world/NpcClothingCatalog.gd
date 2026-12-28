class_name NpcClothingCatalog
extends RefCounted

## Laedt und verwaltet separate, austauschbare Kleidungsteile (Etappe 2) aus data/npc_outfits.json
## sowie den datengetriebenen 11-NPC-Kader + Tagesablauf aus data/village_npcs.json.

const OUTFITS_PATH := "res://data/npc_outfits.json"
const VILLAGE_NPCS_PATH := "res://data/village_npcs.json"

static var _outfits_cache: Dictionary = {}
static var _npcs_cache: Dictionary = {}
static var _scene_cache: Dictionary = {}


static func ensure_loaded() -> void:
	if _outfits_cache.is_empty():
		var txt := FileAccess.get_file_as_string(OUTFITS_PATH)
		var parsed = JSON.parse_string(txt)
		if typeof(parsed) == TYPE_DICTIONARY:
			_outfits_cache = parsed.get("outfits", {})
	if _npcs_cache.is_empty():
		var txt2 := FileAccess.get_file_as_string(VILLAGE_NPCS_PATH)
		var parsed2 = JSON.parse_string(txt2)
		if typeof(parsed2) == TYPE_DICTIONARY:
			_npcs_cache = parsed2


static func get_outfit_ids() -> Array[String]:
	ensure_loaded()
	var out: Array[String] = []
	for k in _outfits_cache.keys():
		out.append(str(k))
	return out


static func get_outfit(outfit_id: String) -> Dictionary:
	ensure_loaded()
	if _outfits_cache.has(outfit_id):
		return (_outfits_cache[outfit_id] as Dictionary).duplicate(true)
	return (_outfits_cache.get("bauer", {}) as Dictionary).duplicate(true)


static func get_all_clothing_part_paths() -> Array[String]:
	ensure_loaded()
	var seen := {}
	var out: Array[String] = []
	for oid in _outfits_cache.keys():
		var d: Dictionary = _outfits_cache[oid]
		for slot in ["oberteil", "kopfbedeckung", "accessoire", "werkzeug", "werkzeug_zweit"]:
			var p := str(d.get(slot, ""))
			if not p.is_empty() and not seen.has(p):
				seen[p] = true
				out.append(p)
	out.sort()
	return out


static func load_part_instance(res_path: String) -> Node3D:
	if res_path.is_empty() or not ResourceLoader.exists(res_path):
		return null
	if not _scene_cache.has(res_path):
		_scene_cache[res_path] = ResourceLoader.load(res_path)
	var ps := _scene_cache[res_path] as PackedScene
	if ps == null:
		return null
	return ps.instantiate() as Node3D


static func get_schedule_table() -> Array:
	ensure_loaded()
	var raw = _npcs_cache.get("schedule_table", [])
	return (raw as Array).duplicate(true) if raw is Array else []


static func get_villager_roster() -> Array:
	ensure_loaded()
	var raw = _npcs_cache.get("villagers", [])
	return (raw as Array).duplicate(true) if raw is Array else []
