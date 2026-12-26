extends Node

## Persistente Welten-Verwaltung unter user://worlds.json.
## Speichert Name, Seed, Schwierigkeit, Untertitel und Zeitstempel je Welt.

signal worlds_changed
signal selected_world_changed(world: Dictionary)

const DEFAULT_PATH := "user://worlds.json"
const SCHEMA_VERSION := 1
const FIRST_WORLD_NAME := "Hollow - Erste Welt"
const FIRST_WORLD_SEED := "482917305"

var storage_path: String = DEFAULT_PATH
var worlds: Array[Dictionary] = []
var selected_world_id: String = ""


func _ready() -> void:
	load_worlds()


func load_worlds() -> void:
	worlds.clear()
	selected_world_id = ""
	if not FileAccess.file_exists(storage_path):
		_seed_initial_world()
		save_worlds()
		worlds_changed.emit()
		_emit_selected()
		return
	var file := FileAccess.open(storage_path, FileAccess.READ)
	if file == null:
		return
	var raw := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		_seed_initial_world()
		save_worlds()
		worlds_changed.emit()
		_emit_selected()
		return
	var raw_worlds = parsed.get("worlds", [])
	if typeof(raw_worlds) == TYPE_ARRAY:
		for entry in raw_worlds:
			if typeof(entry) == TYPE_DICTIONARY:
				worlds.append(_sanitize_world(entry))
	selected_world_id = str(parsed.get("selected_world_id", ""))
	if worlds.size() > 0 and _find_index(selected_world_id) < 0:
		selected_world_id = str(worlds[0]["id"])
	worlds_changed.emit()
	_emit_selected()


func save_worlds() -> bool:
	var payload := {
		"schema_version": SCHEMA_VERSION,
		"selected_world_id": selected_world_id,
		"worlds": worlds
	}
	var file := FileAccess.open(storage_path, FileAccess.WRITE)
	if file == null:
		push_error("WorldStore: Konnte Welten-Liste nicht schreiben: " + storage_path)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func get_worlds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for w in worlds:
		result.append(w.duplicate(true))
	return result


func get_selected_world() -> Dictionary:
	var idx := _find_index(selected_world_id)
	if idx < 0:
		return {}
	return worlds[idx].duplicate(true)


func select_world(world_id: String) -> bool:
	var idx := _find_index(world_id)
	if idx < 0:
		return false
	if selected_world_id != world_id:
		selected_world_id = world_id
		save_worlds()
	_emit_selected()
	worlds_changed.emit()
	return true


func create_world(world_name: String, seed_input: String = "", difficulty: String = "Normal", temperature_zone: String = "zufaellig") -> Dictionary:
	var trimmed_name := world_name.strip_edges()
	if trimmed_name.is_empty():
		return {"ok": false, "error": "Bitte einen Weltnamen eingeben."}
	if trimmed_name.length() > 48:
		return {"ok": false, "error": "Der Weltname darf höchstens 48 Zeichen lang sein."}
	var valid_difficulty := difficulty if difficulty in GameConfig.DIFFICULTIES else "Normal"
	var valid_temp_zone := TerrainGenerator.normalize_temperature_zone(temperature_zone)
	var final_seed := normalize_seed(seed_input)
	if final_seed.is_empty():
		final_seed = generate_random_seed()
	var dt := Time.get_datetime_dict_from_system()
	var iso_now := _format_iso(dt)
	var display_now := _format_display(dt)
	var world_id := _generate_world_id(trimmed_name, final_seed)
	var new_world := {
		"id": world_id,
		"name": trimmed_name,
		"subtitle": GameConfig.WORLD_SUBTITLE,
		"seed": final_seed,
		"difficulty": valid_difficulty,
		"temperature_zone": valid_temp_zone,
		"created_at": iso_now,
		"created_at_display": display_now,
		"last_played_at": iso_now,
		"delta_chunks": 0
	}
	worlds.push_front(new_world)
	selected_world_id = world_id
	if not save_worlds():
		worlds.pop_front()
		return {"ok": false, "error": "Die Welt konnte nicht gespeichert werden."}
	worlds_changed.emit()
	_emit_selected()
	return {"ok": true, "world": new_world.duplicate(true)}


func update_world_difficulty(world_id: String, difficulty: String) -> bool:
	if not (difficulty in GameConfig.DIFFICULTIES):
		return false
	var idx := _find_index(world_id)
	if idx < 0:
		return false
	worlds[idx]["difficulty"] = difficulty
	save_worlds()
	worlds_changed.emit()
	if selected_world_id == world_id:
		_emit_selected()
	return true


func update_world_play_stats(world_id: String, delta_chunks: int) -> void:
	var idx := _find_index(world_id)
	if idx < 0:
		return
	var dt := Time.get_datetime_dict_from_system()
	worlds[idx]["last_played_at"] = _format_iso(dt)
	worlds[idx]["delta_chunks"] = maxi(0, delta_chunks)
	save_worlds()
	worlds_changed.emit()


func delete_world(world_id: String) -> bool:
	var idx := _find_index(world_id)
	if idx < 0:
		return false
	worlds.remove_at(idx)
	if storage_path == DEFAULT_PATH:
		_remove_dir_recursive(ProjectSettings.globalize_path("user://worlds/" + world_id))
	if selected_world_id == world_id:
		if worlds.size() > 0:
			selected_world_id = str(worlds[0]["id"])
		else:
			selected_world_id = ""
	save_worlds()
	worlds_changed.emit()
	_emit_selected()
	return true


func _remove_dir_recursive(abs_path: String) -> void:
	if abs_path.is_empty() or not DirAccess.dir_exists_absolute(abs_path):
		return
	var dir := DirAccess.open(abs_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var child_path := abs_path.path_join(entry)
			if dir.current_is_dir():
				_remove_dir_recursive(child_path)
			else:
				DirAccess.remove_absolute(child_path)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(abs_path)


func normalize_seed(raw: String) -> String:
	return raw.strip_edges().substr(0, 32)


func generate_random_seed() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var n := rng.randi_range(100000000, 999999999)
	return str(n)


func _seed_initial_world() -> void:
	var dt := Time.get_datetime_dict_from_system()
	var world := {
		"id": "hollow-initial-world",
		"name": FIRST_WORLD_NAME,
		"subtitle": GameConfig.WORLD_SUBTITLE,
		"seed": FIRST_WORLD_SEED,
		"difficulty": "Normal",
		"temperature_zone": "zufaellig",
		"created_at": _format_iso(dt),
		"created_at_display": _format_display(dt),
		"last_played_at": _format_iso(dt),
		"delta_chunks": 0
	}
	worlds.append(world)
	selected_world_id = world["id"]


func _sanitize_world(raw: Dictionary) -> Dictionary:
	var dt := Time.get_datetime_dict_from_system()
	var diff := str(raw.get("difficulty", "Normal"))
	if not (diff in GameConfig.DIFFICULTIES):
		diff = "Normal"
	var temp_zone := TerrainGenerator.normalize_temperature_zone(str(raw.get("temperature_zone", "zufaellig")))
	var created_iso := str(raw.get("created_at", _format_iso(dt)))
	var created_disp := str(raw.get("created_at_display", _format_display(dt)))
	var w_seed := normalize_seed(str(raw.get("seed", "")))
	if w_seed.is_empty():
		w_seed = FIRST_WORLD_SEED
	var w_name := str(raw.get("name", FIRST_WORLD_NAME)).strip_edges()
	if w_name.is_empty():
		w_name = FIRST_WORLD_NAME
	var w_id := str(raw.get("id", "")).strip_edges()
	if w_id.is_empty():
		w_id = _generate_world_id(w_name, w_seed)
	return {
		"id": w_id,
		"name": w_name,
		"subtitle": str(raw.get("subtitle", GameConfig.WORLD_SUBTITLE)),
		"seed": w_seed,
		"difficulty": diff,
		"temperature_zone": temp_zone,
		"created_at": created_iso,
		"created_at_display": created_disp,
		"last_played_at": str(raw.get("last_played_at", created_iso)),
		"delta_chunks": int(raw.get("delta_chunks", 0))
	}


func _generate_world_id(world_name: String, world_seed: String) -> String:
	var slug := world_name.to_lower()
	var clean := ""
	for i in slug.length():
		var c := slug[i]
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			clean += c
		elif clean.length() > 0 and clean[clean.length() - 1] != "-":
			clean += "-"
	clean = clean.strip_edges().trim_suffix("-")
	if clean.is_empty():
		clean = "welt"
	var stamp := str(Time.get_unix_time_from_system()).replace(".", "")
	var suffix := str(abs((world_seed + stamp).hash()) % 100000)
	var candidate := "%s-%s-%s" % [clean.substr(0, 18), stamp.substr(max(0, stamp.length() - 6)), suffix]
	while _find_index(candidate) >= 0:
		candidate += "x"
	return candidate


func _find_index(world_id: String) -> int:
	if world_id.is_empty():
		return -1
	for i in worlds.size():
		if str(worlds[i].get("id", "")) == world_id:
			return i
	return -1


func _emit_selected() -> void:
	selected_world_changed.emit(get_selected_world())


func _format_iso(dt: Dictionary) -> String:
	return "%04d-%02d-%02dT%02d:%02d:%02d" % [
		int(dt.get("year", 2026)),
		int(dt.get("month", 12)),
		int(dt.get("day", 20)),
		int(dt.get("hour", 12)),
		int(dt.get("minute", 0)),
		int(dt.get("second", 0))
	]


func _format_display(dt: Dictionary) -> String:
	return "%02d.%02d.%04d %02d:%02d" % [
		int(dt.get("day", 20)),
		int(dt.get("month", 12)),
		int(dt.get("year", 2026)),
		int(dt.get("hour", 12)),
		int(dt.get("minute", 0))
	]
