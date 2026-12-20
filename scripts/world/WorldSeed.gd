class_name WorldSeed
extends RefCounted

## Plattformunabhaengiger deterministischer FNV-1a Hash & Sub-Seed-Ableitung.
## Gleicher Seed-String erzeugt auf Windows und Linux exakt dieselben Sub-Seeds.

var seed_string: String = ""
var master_hash: int = 0
var elevation_seed: int = 0
var mountain_seed: int = 0
var forest_seed: int = 0
var detail_seed: int = 0
var tree_seed: int = 0


func _init(raw_seed: String = "482917305") -> void:
	seed_string = raw_seed.strip_edges()
	if seed_string.is_empty():
		seed_string = "482917305"
	master_hash = fnv1a_32(seed_string)
	elevation_seed = _derive(101)
	mountain_seed = _derive(211)
	forest_seed = _derive(307)
	detail_seed = _derive(409)
	tree_seed = _derive(521)


static func fnv1a_32(text: String) -> int:
	var h: int = 2166136261
	var bytes := text.to_utf8_buffer()
	for b in bytes:
		h = ((h ^ int(b)) * 16777619) & 0xFFFFFFFF
	return h & 0x7FFFFFFF


static func hash_2d(x: int, z: int, seed_val: int) -> int:
	var h: int = (x * 374761393 + z * 668265263 + seed_val * 1442695041) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return (h ^ (h >> 16)) & 0x7FFFFFFF


func _derive(salt: int) -> int:
	return fnv1a_32("%s::%d" % [seed_string, salt])
