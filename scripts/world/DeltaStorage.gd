class_name DeltaStorage
extends RefCounted

## Delta-Speicherung pro Welt unter user://worlds/<world_id>/.
## Speichert ausschliesslich Spieler-Aenderungen gegenueber dem prozeduralen Seed
## sowie den Bebauungs-Zaehler (Vorgrath-Vorbereitung fuer Phase 6).

const CHUNK_MAGIC := "UKD1"
const CHUNK_MAGIC_V2 := "UKD2"
const STATE_SCHEMA := 1
const FLAG_PLAYER_PLACED := 1

var world_id: String = ""
var base_dir: String = ""
var chunks_dir: String = ""

var _mutex := Mutex.new()
## key: Vector2i(cx, cz) -> { "built": int, "entries": Dictionary (local_idx -> {"block_id": int, "placed": bool}), "dirty": bool }
var _chunk_deltas: Dictionary = {}
var _total_delta_blocks: int = 0
var _modified_chunk_count: int = 0

var _chopped_trees: Dictionary = {}
var _tree_damage: Dictionary = {}
var _broken_rocks: Dictionary = {}
var _rock_damage: Dictionary = {}
var _terrain_damage: Dictionary = {}
var _picked_props: Dictionary = {}
var _fallen_trees: Array = []
var _containers: Dictionary = {}
var _objects_dirty: bool = false
## key: Vector2i(cx, cz) -> { "dirty": bool, "cells": Dictionary (lx + lz*16 -> float) }
var _height_deltas: Dictionary = {}
var _height_deltas_dirty: bool = false


func _init(p_world_id: String, custom_base_dir: String = "") -> void:
	world_id = p_world_id
	if custom_base_dir.is_empty():
		base_dir = "user://worlds/" + world_id
	else:
		base_dir = custom_base_dir
	chunks_dir = base_dir.path_join("chunks")
	ensure_dirs()
	load_all_chunk_deltas()
	load_world_objects()
	load_height_deltas()


func ensure_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(chunks_dir))


func _chunk_file_path(cx: int, cz: int) -> String:
	return chunks_dir.path_join("c_%d_%d.bin" % [cx, cz])


func _state_file_path() -> String:
	return base_dir.path_join("world_state.json")


func _objects_file_path() -> String:
	return base_dir.path_join("world_objects.json")


func _terrain_deltas_file_path() -> String:
	return base_dir.path_join("terrain_deltas.json")


func load_all_chunk_deltas() -> void:
	_mutex.lock()
	_chunk_deltas.clear()
	var abs_dir := ProjectSettings.globalize_path(chunks_dir)
	var dir := DirAccess.open(abs_dir)
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if not dir.current_is_dir() and fname.begins_with("c_") and fname.ends_with(".bin"):
				var stem := fname.trim_prefix("c_").trim_suffix(".bin")
				var parts := stem.split("_")
				if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
					var cx := parts[0].to_int()
					var cz := parts[1].to_int()
					var rec := _read_chunk_file(abs_dir.path_join(fname))
					if not rec.is_empty():
						_chunk_deltas[Vector2i(cx, cz)] = rec
			fname = dir.get_next()
		dir.list_dir_end()
	_recompute_totals_locked()
	_mutex.unlock()


func _read_chunk_file(abs_path: String) -> Dictionary:
	var file := FileAccess.open(abs_path, FileAccess.READ)
	if file == null:
		return {}
	if file.get_length() < 12:
		file.close()
		return {}
	var magic := file.get_buffer(4).get_string_from_ascii()
	if magic != CHUNK_MAGIC and magic != CHUNK_MAGIC_V2:
		file.close()
		return {}
	var is_v2 := (magic == CHUNK_MAGIC_V2)
	var entry_bytes := 6 if is_v2 else 4
	var built_blocks := int(file.get_32())
	var entry_count := int(file.get_32())
	var entries: Dictionary = {}
	for _i in entry_count:
		if file.get_position() + entry_bytes > file.get_length():
			break
		var l_idx: int
		if is_v2:
			var raw_u := int(file.get_32())
			l_idx = raw_u - 0x100000000 if raw_u >= 0x80000000 else raw_u
		else:
			l_idx = int(file.get_16())
		var block_id := int(file.get_8())
		var flags := int(file.get_8())
		entries[l_idx] = {
			"block_id": block_id,
			"placed": (flags & FLAG_PLAYER_PLACED) != 0
		}
	file.close()
	if entries.is_empty():
		return {}
	return {
		"built": built_blocks,
		"entries": entries,
		"dirty": false
	}


func get_chunk_deltas_copy(cx: int, cz: int) -> Dictionary:
	_mutex.lock()
	var key := Vector2i(cx, cz)
	var out: Dictionary = {}
	if _chunk_deltas.has(key):
		var entries: Dictionary = _chunk_deltas[key]["entries"]
		for k in entries.keys():
			out[k] = entries[k]["block_id"]
	_mutex.unlock()
	return out


func has_chunk_deltas(cx: int, cz: int) -> bool:
	_mutex.lock()
	var result := _chunk_deltas.has(Vector2i(cx, cz))
	_mutex.unlock()
	return result


func get_block_delta(cx: int, cz: int, l_idx: int) -> int:
	_mutex.lock()
	var key := Vector2i(cx, cz)
	var result := -1
	if _chunk_deltas.has(key):
		var entries: Dictionary = _chunk_deltas[key]["entries"]
		if entries.has(l_idx):
			result = int(entries[l_idx]["block_id"])
	_mutex.unlock()
	return result


func set_block_delta(cx: int, cz: int, l_idx: int, block_id: int, base_block_id: int, player_placed: bool) -> void:
	_mutex.lock()
	var key := Vector2i(cx, cz)
	if block_id == base_block_id:
		if _chunk_deltas.has(key):
			var entries: Dictionary = _chunk_deltas[key]["entries"]
			if entries.has(l_idx):
				entries.erase(l_idx)
				_recount_built_locked(_chunk_deltas[key])
				_chunk_deltas[key]["dirty"] = true
	else:
		if not _chunk_deltas.has(key):
			_chunk_deltas[key] = {"built": 0, "entries": {}, "dirty": true}
		var rec: Dictionary = _chunk_deltas[key]
		rec["entries"][l_idx] = {
			"block_id": block_id,
			"placed": player_placed and block_id != BlockRegistry.AIR
		}
		_recount_built_locked(rec)
		rec["dirty"] = true
	_recompute_totals_locked()
	_mutex.unlock()


func _recount_built_locked(rec: Dictionary) -> void:
	var built := 0
	var entries: Dictionary = rec["entries"]
	for e in entries.values():
		if bool(e.get("placed", false)):
			built += 1
	rec["built"] = built


func _recompute_totals_locked() -> void:
	var total := 0
	var chunks := 0
	for rec in _chunk_deltas.values():
		var cnt: int = rec["entries"].size()
		if cnt > 0:
			total += cnt
			chunks += 1
	_total_delta_blocks = total
	_modified_chunk_count = chunks


func apply_deltas_to_voxels(cx: int, cz: int, voxels: PackedByteArray) -> int:
	var max_y := -1
	_mutex.lock()
	var key := Vector2i(cx, cz)
	if _chunk_deltas.has(key):
		var entries: Dictionary = _chunk_deltas[key]["entries"]
		for l_idx in entries.keys():
			var idx := int(l_idx)
			if idx >= 0 and idx < voxels.size():
				var bid := int(entries[l_idx]["block_id"])
				voxels[idx] = bid
				if bid != BlockRegistry.AIR:
					var y := idx >> 8
					if y > max_y:
						max_y = y
	_mutex.unlock()
	return max_y


func save_dirty_chunks() -> bool:
	ensure_dirs()
	var ok := true
	_mutex.lock()
	var to_remove: Array[Vector2i] = []
	for key in _chunk_deltas.keys():
		var rec: Dictionary = _chunk_deltas[key]
		if not bool(rec.get("dirty", false)):
			continue
		var entries: Dictionary = rec["entries"]
		var abs_path := ProjectSettings.globalize_path(_chunk_file_path(key.x, key.y))
		if entries.is_empty():
			if FileAccess.file_exists(abs_path):
				DirAccess.remove_absolute(abs_path)
			to_remove.append(key)
			continue
		var file := FileAccess.open(abs_path, FileAccess.WRITE)
		if file == null:
			push_error("DeltaStorage: Kann Chunk-Delta nicht schreiben: " + abs_path)
			ok = false
			continue
		file.store_buffer(CHUNK_MAGIC_V2.to_ascii_buffer())
		file.store_32(int(rec.get("built", 0)))
		file.store_32(entries.size())
		for l_idx in entries.keys():
			var e: Dictionary = entries[l_idx]
			var flags := FLAG_PLAYER_PLACED if bool(e.get("placed", false)) else 0
			file.store_32(int(l_idx))
			file.store_8(int(e.get("block_id", 0)))
			file.store_8(flags)
		file.close()
		rec["dirty"] = false
	for k in to_remove:
		_chunk_deltas.erase(k)
	_recompute_totals_locked()
	_mutex.unlock()
	var ok_obj := save_world_objects()
	var ok_ht := save_height_deltas()
	return ok and ok_obj and ok_ht


func save_world_state(state: Dictionary) -> bool:
	ensure_dirs()
	var payload := state.duplicate(true)
	payload["schema_version"] = STATE_SCHEMA
	payload["world_id"] = world_id
	payload["total_delta_blocks"] = get_total_delta_blocks()
	payload["modified_chunk_count"] = get_modified_chunk_count()
	payload["saved_at"] = Time.get_datetime_string_from_system(false, true)
	var abs_path := ProjectSettings.globalize_path(_state_file_path())
	var file := FileAccess.open(abs_path, FileAccess.WRITE)
	if file == null:
		push_error("DeltaStorage: Kann world_state.json nicht schreiben: " + abs_path)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_world_state() -> Dictionary:
	var abs_path := ProjectSettings.globalize_path(_state_file_path())
	if not FileAccess.file_exists(abs_path):
		return {}
	var file := FileAccess.open(abs_path, FileAccess.READ)
	if file == null:
		return {}
	var raw := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


func get_total_delta_blocks() -> int:
	_mutex.lock()
	var v := _total_delta_blocks
	_mutex.unlock()
	return v


func get_modified_chunk_count() -> int:
	_mutex.lock()
	var v := _modified_chunk_count
	_mutex.unlock()
	return v


func get_chunk_built_count(cx: int, cz: int) -> int:
	_mutex.lock()
	var key := Vector2i(cx, cz)
	var v := int(_chunk_deltas[key]["built"]) if _chunk_deltas.has(key) else 0
	_mutex.unlock()
	return v


static func object_key(world_pos: Vector3) -> String:
	return "%d_%d_%d" % [int(round(world_pos.x * 2.0)), int(round(world_pos.y * 2.0)), int(round(world_pos.z * 2.0))]


func load_world_objects() -> void:
	_mutex.lock()
	_chopped_trees.clear()
	_tree_damage.clear()
	_broken_rocks.clear()
	_rock_damage.clear()
	_terrain_damage.clear()
	_picked_props.clear()
	_fallen_trees.clear()
	_objects_dirty = false
	var abs_path := ProjectSettings.globalize_path(_objects_file_path())
	if FileAccess.file_exists(abs_path):
		var file := FileAccess.open(abs_path, FileAccess.READ)
		if file != null:
			var parsed = JSON.parse_string(file.get_as_text())
			file.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				var ct = parsed.get("chopped_trees", [])
				if typeof(ct) == TYPE_ARRAY:
					for k in ct:
						_chopped_trees[str(k)] = true
				var td = parsed.get("tree_damage", {})
				if typeof(td) == TYPE_DICTIONARY:
					for k in td.keys():
						_tree_damage[str(k)] = int(td[k])
				var br = parsed.get("broken_rocks", [])
				if typeof(br) == TYPE_ARRAY:
					for k in br:
						_broken_rocks[str(k)] = true
				var rd = parsed.get("rock_damage", {})
				if typeof(rd) == TYPE_DICTIONARY:
					for k in rd.keys():
						_rock_damage[str(k)] = int(rd[k])
				var trd = parsed.get("terrain_damage", {})
				if typeof(trd) == TYPE_DICTIONARY:
					for k in trd.keys():
						_terrain_damage[str(k)] = int(trd[k])
				var pp = parsed.get("picked_props", [])
				if typeof(pp) == TYPE_ARRAY:
					for k in pp:
						_picked_props[str(k)] = true
				var ft = parsed.get("fallen_trees", [])
				if typeof(ft) == TYPE_ARRAY:
					_fallen_trees = ft.duplicate(true)
				var cnts = parsed.get("containers", {})
				if typeof(cnts) == TYPE_DICTIONARY:
					_containers = cnts.duplicate(true)
	_mutex.unlock()


func save_world_objects(force: bool = false) -> bool:
	_mutex.lock()
	if not _objects_dirty and not force:
		_mutex.unlock()
		return true
	var payload := {
		"schema_version": 1,
		"chopped_trees": _chopped_trees.keys(),
		"tree_damage": _tree_damage.duplicate(),
		"broken_rocks": _broken_rocks.keys(),
		"rock_damage": _rock_damage.duplicate(),
		"terrain_damage": _terrain_damage.duplicate(),
		"picked_props": _picked_props.keys(),
		"fallen_trees": _fallen_trees.duplicate(true),
		"containers": _containers.duplicate(true)
	}
	_objects_dirty = false
	_mutex.unlock()
	ensure_dirs()
	var abs_path := ProjectSettings.globalize_path(_objects_file_path())
	var file := FileAccess.open(abs_path, FileAccess.WRITE)
	if file == null:
		push_error("DeltaStorage: Kann world_objects.json nicht schreiben: " + abs_path)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func has_container_state(container_id: String) -> bool:
	_mutex.lock()
	var ok := _containers.has(container_id)
	_mutex.unlock()
	return ok


func get_container_slots(container_id: String) -> Array:
	_mutex.lock()
	var raw = _containers.get(container_id, [])
	var res: Array = (raw as Array).duplicate(true) if raw is Array else []
	_mutex.unlock()
	return res


func set_container_slots(container_id: String, slots: Array) -> void:
	if container_id.is_empty():
		return
	_mutex.lock()
	_containers[container_id] = slots.duplicate(true)
	_objects_dirty = true
	_mutex.unlock()


func mark_tree_chopped(key: String) -> void:
	_mutex.lock()
	_chopped_trees[key] = true
	_tree_damage.erase(key)
	_objects_dirty = true
	_mutex.unlock()


func is_tree_chopped(key: String) -> bool:
	_mutex.lock()
	var res := _chopped_trees.has(key)
	_mutex.unlock()
	return res


func set_tree_damage(key: String, hits: int) -> void:
	_mutex.lock()
	if hits <= 0:
		_tree_damage.erase(key)
	else:
		_tree_damage[key] = hits
	_objects_dirty = true
	_mutex.unlock()


func get_tree_damage(key: String) -> int:
	_mutex.lock()
	var res := int(_tree_damage.get(key, 0))
	_mutex.unlock()
	return res


func mark_rock_broken(key: String) -> void:
	_mutex.lock()
	_broken_rocks[key] = true
	_rock_damage.erase(key)
	_objects_dirty = true
	_mutex.unlock()


func is_rock_broken(key: String) -> bool:
	_mutex.lock()
	var res := _broken_rocks.has(key)
	_mutex.unlock()
	return res


func set_rock_damage(key: String, hits: int) -> void:
	_mutex.lock()
	if hits <= 0:
		_rock_damage.erase(key)
	else:
		_rock_damage[key] = hits
	_objects_dirty = true
	_mutex.unlock()


func get_rock_damage(key: String) -> int:
	_mutex.lock()
	var res := int(_rock_damage.get(key, 0))
	_mutex.unlock()
	return res


func set_terrain_damage(key: String, hits: int) -> void:
	_mutex.lock()
	if hits <= 0:
		_terrain_damage.erase(key)
	else:
		_terrain_damage[key] = hits
	_objects_dirty = true
	_mutex.unlock()


func get_terrain_damage(key: String) -> int:
	_mutex.lock()
	var res := int(_terrain_damage.get(key, 0))
	_mutex.unlock()
	return res


func mark_prop_picked(key: String) -> void:
	_mutex.lock()
	_picked_props[key] = true
	_objects_dirty = true
	_mutex.unlock()


func is_prop_picked(key: String) -> bool:
	_mutex.lock()
	var res := _picked_props.has(key)
	_mutex.unlock()
	return res


func save_fallen_trees(list: Array) -> void:
	_mutex.lock()
	_fallen_trees = list.duplicate(true)
	_objects_dirty = true
	_mutex.unlock()


func get_fallen_trees() -> Array:
	_mutex.lock()
	var out := _fallen_trees.duplicate(true)
	_mutex.unlock()
	return out


func get_object_stats() -> Dictionary:
	_mutex.lock()
	var d := {
		"chopped_trees": _chopped_trees.size(),
		"tree_damage": _tree_damage.size(),
		"broken_rocks": _broken_rocks.size(),
		"rock_damage": _rock_damage.size(),
		"terrain_damage": _terrain_damage.size(),
		"picked_props": _picked_props.size(),
		"fallen_trees": _fallen_trees.size()
	}
	_mutex.unlock()
	return d


func get_height_delta(wx: int, wz: int) -> float:
	var cx := int(floor(float(wx) / 16.0))
	var cz := int(floor(float(wz) / 16.0))
	var lx := posmod(wx, 16)
	var lz := posmod(wz, 16)
	var cell_key := lx + lz * 16
	var out := 0.0
	_mutex.lock()
	var key := Vector2i(cx, cz)
	if _height_deltas.has(key):
		var cells: Dictionary = _height_deltas[key]["cells"]
		if cells.has(cell_key):
			out = float(cells[cell_key])
	_mutex.unlock()
	return out


func set_height_delta(wx: int, wz: int, value: float) -> void:
	var cx := int(floor(float(wx) / 16.0))
	var cz := int(floor(float(wz) / 16.0))
	var lx := posmod(wx, 16)
	var lz := posmod(wz, 16)
	var cell_key := lx + lz * 16
	var clamped := clampf(value, -28.0, 28.0)
	_mutex.lock()
	var key := Vector2i(cx, cz)
	if absf(clamped) < 0.005:
		if _height_deltas.has(key):
			(_height_deltas[key]["cells"] as Dictionary).erase(cell_key)
			_height_deltas[key]["dirty"] = true
			if (_height_deltas[key]["cells"] as Dictionary).is_empty():
				_height_deltas.erase(key)
			_height_deltas_dirty = true
	else:
		if not _height_deltas.has(key):
			_height_deltas[key] = {"dirty": true, "cells": {}}
		(_height_deltas[key]["cells"] as Dictionary)[cell_key] = clamped
		_height_deltas[key]["dirty"] = true
		_height_deltas_dirty = true
	_mutex.unlock()


func add_height_delta(wx: int, wz: int, delta: float) -> void:
	var cur := get_height_delta(wx, wz)
	set_height_delta(wx, wz, cur + delta)


func get_modified_height_cell_count() -> int:
	var cnt := 0
	_mutex.lock()
	for rec in _height_deltas.values():
		cnt += (rec["cells"] as Dictionary).size()
	_mutex.unlock()
	return cnt


func clear_height_deltas() -> void:
	_mutex.lock()
	_height_deltas.clear()
	_height_deltas_dirty = true
	_mutex.unlock()


func load_height_deltas() -> void:
	_mutex.lock()
	_height_deltas.clear()
	_height_deltas_dirty = false
	var abs_path := ProjectSettings.globalize_path(_terrain_deltas_file_path())
	if FileAccess.file_exists(abs_path):
		var file := FileAccess.open(abs_path, FileAccess.READ)
		if file != null:
			var parsed = JSON.parse_string(file.get_as_text())
			file.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				var chunks_d = parsed.get("chunks", {})
				if typeof(chunks_d) == TYPE_DICTIONARY:
					for ck in chunks_d.keys():
						var parts := str(ck).split(",")
						if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
							var cvec := Vector2i(parts[0].to_int(), parts[1].to_int())
							var src_cells = chunks_d[ck]
							if typeof(src_cells) == TYPE_DICTIONARY:
								var dst_cells: Dictionary = {}
								for cell_k in src_cells.keys():
									dst_cells[int(cell_k)] = float(src_cells[cell_k])
								if not dst_cells.is_empty():
									_height_deltas[cvec] = {"dirty": false, "cells": dst_cells}
	_mutex.unlock()


func save_height_deltas(force: bool = false) -> bool:
	_mutex.lock()
	if not _height_deltas_dirty and not force:
		_mutex.unlock()
		return true
	var out_chunks: Dictionary = {}
	for key in _height_deltas.keys():
		var cells: Dictionary = _height_deltas[key]["cells"]
		if cells.is_empty():
			continue
		var c_out: Dictionary = {}
		for ck in cells.keys():
			c_out[str(ck)] = snappedf(float(cells[ck]), 0.001)
		out_chunks["%d,%d" % [key.x, key.y]] = c_out
		_height_deltas[key]["dirty"] = false
	_height_deltas_dirty = false
	_mutex.unlock()
	ensure_dirs()
	var abs_path := ProjectSettings.globalize_path(_terrain_deltas_file_path())
	var file := FileAccess.open(abs_path, FileAccess.WRITE)
	if file == null:
		push_error("DeltaStorage: Kann terrain_deltas.json nicht schreiben: " + abs_path)
		return false
	file.store_string(JSON.stringify({"schema_version": 1, "chunks": out_chunks}, "\t"))
	file.close()
	return true


