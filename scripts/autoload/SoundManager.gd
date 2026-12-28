extends Node

## Zentrales Audio-System fuer Umbrakar: Hollow (v0.60.0).
## Spielt mehrstufige WAV-Geraeusche fuer:
## - Schritte ueber Erde, Gras, Stein, Sand, Holz und Wasser (inkl. Landung)
## - Tierlaute (alle Nutz- & Wildtiere, 3D-raeumlich, Tonhoehe nach Geschlecht/Jungtier)
## - Elemente abbauen (Erde, Holz, Stein, Erz, Kristall, Pflanzen, blockiert)
## Respektiert den Audio-Bus "SFX" (Fallback: "Master").

const FOOTSTEP_PATHS := {
	"earth": [
		"res://assets/audio/footsteps/step_earth_01.wav",
		"res://assets/audio/footsteps/step_earth_02.wav",
		"res://assets/audio/footsteps/step_earth_03.wav",
		"res://assets/audio/footsteps/step_earth_04.wav",
	],
	"grass": [
		"res://assets/audio/footsteps/step_grass_01.wav",
		"res://assets/audio/footsteps/step_grass_02.wav",
		"res://assets/audio/footsteps/step_grass_03.wav",
		"res://assets/audio/footsteps/step_grass_04.wav",
	],
	"stone": [
		"res://assets/audio/footsteps/step_stone_01.wav",
		"res://assets/audio/footsteps/step_stone_02.wav",
		"res://assets/audio/footsteps/step_stone_03.wav",
		"res://assets/audio/footsteps/step_stone_04.wav",
	],
	"sand": [
		"res://assets/audio/footsteps/step_sand_01.wav",
		"res://assets/audio/footsteps/step_sand_02.wav",
		"res://assets/audio/footsteps/step_sand_03.wav",
		"res://assets/audio/footsteps/step_sand_04.wav",
	],
	"wood": [
		"res://assets/audio/footsteps/step_wood_01.wav",
		"res://assets/audio/footsteps/step_wood_02.wav",
		"res://assets/audio/footsteps/step_wood_03.wav",
		"res://assets/audio/footsteps/step_wood_04.wav",
	],
	"water": [
		"res://assets/audio/footsteps/step_water_01.wav",
		"res://assets/audio/footsteps/step_water_02.wav",
		"res://assets/audio/footsteps/step_water_03.wav",
		"res://assets/audio/footsteps/step_water_04.wav",
	],
}

const ANIMAL_PATHS := {
	"schwein": [
		"res://assets/audio/animals/animal_pig_01.wav",
		"res://assets/audio/animals/animal_pig_02.wav",
		"res://assets/audio/animals/animal_pig_03.wav",
	],
	"kuh": [
		"res://assets/audio/animals/animal_cow_01.wav",
		"res://assets/audio/animals/animal_cow_02.wav",
		"res://assets/audio/animals/animal_cow_03.wav",
	],
	"schaf": [
		"res://assets/audio/animals/animal_sheep_01.wav",
		"res://assets/audio/animals/animal_sheep_02.wav",
		"res://assets/audio/animals/animal_sheep_03.wav",
	],
	"huhn": [
		"res://assets/audio/animals/animal_chicken_01.wav",
		"res://assets/audio/animals/animal_chicken_02.wav",
		"res://assets/audio/animals/animal_chicken_03.wav",
	],
	"hahn": ["res://assets/audio/animals/animal_rooster_01.wav"],
	"kueken": [
		"res://assets/audio/animals/animal_chick_01.wav",
		"res://assets/audio/animals/animal_chick_02.wav",
	],
	"baer": [
		"res://assets/audio/animals/animal_bear_01.wav",
		"res://assets/audio/animals/animal_bear_02.wav",
	],
	"eisbaer": [
		"res://assets/audio/animals/animal_bear_01.wav",
		"res://assets/audio/animals/animal_bear_02.wav",
	],
	"panda": [
		"res://assets/audio/animals/animal_bear_01.wav",
		"res://assets/audio/animals/animal_bear_02.wav",
	],
	"zwergbaer": [
		"res://assets/audio/animals/animal_bear_01.wav",
		"res://assets/audio/animals/animal_bear_02.wav",
	],
	"husky": [
		"res://assets/audio/animals/animal_dog_01.wav",
		"res://assets/audio/animals/animal_dog_02.wav",
	],
	"polarfuchs": [
		"res://assets/audio/animals/animal_dog_01.wav",
		"res://assets/audio/animals/animal_dog_02.wav",
	],
	"schlange": [
		"res://assets/audio/animals/animal_snake_01.wav",
		"res://assets/audio/animals/animal_snake_02.wav",
	],
	"papagei": [
		"res://assets/audio/animals/animal_parrot_01.wav",
		"res://assets/audio/animals/animal_parrot_02.wav",
	],
	"hase": [
		"res://assets/audio/animals/animal_rabbit_01.wav",
		"res://assets/audio/animals/animal_rabbit_02.wav",
	],
	"zwerghase": [
		"res://assets/audio/animals/animal_rabbit_01.wav",
		"res://assets/audio/animals/animal_rabbit_02.wav",
	],
	"fliege": ["res://assets/audio/animals/animal_insect_01.wav"],
	"schmetterling": ["res://assets/audio/animals/animal_insect_01.wav"],
}

const HARVEST_PATHS := {
	"earth_hit": [
		"res://assets/audio/harvest/harvest_earth_hit_01.wav",
		"res://assets/audio/harvest/harvest_earth_hit_02.wav",
		"res://assets/audio/harvest/harvest_earth_hit_03.wav",
	],
	"earth_break": [
		"res://assets/audio/harvest/harvest_earth_break_01.wav",
		"res://assets/audio/harvest/harvest_earth_break_02.wav",
	],
	"wood_hit": [
		"res://assets/audio/harvest/harvest_wood_hit_01.wav",
		"res://assets/audio/harvest/harvest_wood_hit_02.wav",
		"res://assets/audio/harvest/harvest_wood_hit_03.wav",
	],
	"wood_break": [
		"res://assets/audio/harvest/harvest_wood_break_01.wav",
		"res://assets/audio/harvest/harvest_wood_break_02.wav",
	],
	"stone_hit": [
		"res://assets/audio/harvest/harvest_stone_hit_01.wav",
		"res://assets/audio/harvest/harvest_stone_hit_02.wav",
		"res://assets/audio/harvest/harvest_stone_hit_03.wav",
	],
	"stone_break": [
		"res://assets/audio/harvest/harvest_stone_break_01.wav",
		"res://assets/audio/harvest/harvest_stone_break_02.wav",
	],
	"ore_hit": [
		"res://assets/audio/harvest/harvest_ore_hit_01.wav",
		"res://assets/audio/harvest/harvest_ore_hit_02.wav",
		"res://assets/audio/harvest/harvest_ore_hit_03.wav",
	],
	"ore_break": [
		"res://assets/audio/harvest/harvest_ore_break_01.wav",
		"res://assets/audio/harvest/harvest_ore_break_02.wav",
	],
	"crystal_hit": [
		"res://assets/audio/harvest/harvest_crystal_hit_01.wav",
		"res://assets/audio/harvest/harvest_crystal_hit_02.wav",
		"res://assets/audio/harvest/harvest_crystal_hit_03.wav",
	],
	"crystal_break": [
		"res://assets/audio/harvest/harvest_crystal_break_01.wav",
		"res://assets/audio/harvest/harvest_crystal_break_02.wav",
	],
	"plant_hit": [
		"res://assets/audio/harvest/harvest_plant_pick_01.wav",
		"res://assets/audio/harvest/harvest_plant_pick_02.wav",
		"res://assets/audio/harvest/harvest_plant_pick_03.wav",
	],
	"plant_break": [
		"res://assets/audio/harvest/harvest_plant_pick_01.wav",
		"res://assets/audio/harvest/harvest_plant_pick_02.wav",
		"res://assets/audio/harvest/harvest_plant_pick_03.wav",
	],
	"blocked_hit": ["res://assets/audio/harvest/harvest_blocked_01.wav"],
}

var _stream_cache: Dictionary = {}
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _idx_2d: int = 0
var _idx_3d: int = 0
var _rng := RandomNumberGenerator.new()
var _play_counts: Dictionary = {"footstep": 0, "animal": 0, "harvest": 0}
var _last_played: Dictionary = {}


func _ready() -> void:
	_rng.randomize()
	var bus := _get_sfx_bus()
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.name = "SfxVoice2D_%d" % i
		p.bus = bus
		add_child(p)
		_pool_2d.append(p)
	for j in 16:
		var p3 := AudioStreamPlayer3D.new()
		p3.name = "SfxVoice3D_%d" % j
		p3.bus = bus
		p3.max_distance = 30.0
		p3.unit_size = 5.5
		p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p3)
		_pool_3d.append(p3)


func _get_sfx_bus() -> StringName:
	var idx := AudioServer.get_bus_index("SFX")
	return &"SFX" if idx >= 0 else &"Master"


func _load_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	if not ResourceLoader.exists(path):
		return null
	var st := ResourceLoader.load(path) as AudioStream
	if st != null:
		_stream_cache[path] = st
	return st


func _pick_path(list: Array) -> String:
	if list.is_empty():
		return ""
	return str(list[_rng.randi_range(0, list.size() - 1)])


func _play_2d(path: String, vol_db: float, pitch: float) -> bool:
	var st := _load_stream(path)
	if st == null or _pool_2d.is_empty():
		return false
	var p := _pool_2d[_idx_2d % _pool_2d.size()]
	_idx_2d = (_idx_2d + 1) % _pool_2d.size()
	p.bus = _get_sfx_bus()
	p.stream = st
	p.volume_db = vol_db
	p.pitch_scale = clampf(pitch, 0.45, 2.2)
	p.play()
	return true


func _play_3d(path: String, world_pos: Vector3, vol_db: float, pitch: float) -> bool:
	var st := _load_stream(path)
	if st == null or _pool_3d.is_empty():
		return false
	var p := _pool_3d[_idx_3d % _pool_3d.size()]
	_idx_3d = (_idx_3d + 1) % _pool_3d.size()
	p.bus = _get_sfx_bus()
	p.stream = st
	p.volume_db = vol_db
	p.pitch_scale = clampf(pitch, 0.45, 2.2)
	p.global_position = world_pos
	p.play()
	return true


func play_footstep(surface: String = "earth", is_sprinting: bool = false, is_crouching: bool = false, is_landing: bool = false) -> String:
	var key := surface.to_lower()
	if not FOOTSTEP_PATHS.has(key):
		key = "earth"
	var path := _pick_path(FOOTSTEP_PATHS[key] as Array)
	if path == "":
		return ""
	var vol := -6.5
	var pitch := _rng.randf_range(0.93, 1.07)
	if is_landing:
		vol = -2.5
		pitch *= 0.86
	elif is_sprinting:
		vol = -3.8
		pitch *= 1.06
	elif is_crouching:
		vol = -13.0
		pitch *= 0.90
	_play_2d(path, vol, pitch)
	_play_counts["footstep"] = int(_play_counts.get("footstep", 0)) + 1
	_last_played = {"category": "footstep", "key": key, "path": path, "pitch": pitch, "vol_db": vol}
	return path


func play_animal_sound(species: String, variant: String = "", world_pos: Vector3 = Vector3.ZERO, action: String = "idle") -> String:
	var sp := species.to_lower()
	var vr := variant.to_lower()
	var key := sp
	if sp == "huhn":
		if vr == "maennlich":
			key = "hahn"
		elif vr == "kind":
			key = "kueken"
	if not ANIMAL_PATHS.has(key):
		return ""
	var path := _pick_path(ANIMAL_PATHS[key] as Array)
	if path == "":
		return ""
	var pitch := _rng.randf_range(0.94, 1.06)
	if vr == "kind" and key != "kueken":
		pitch *= 1.42
	elif vr == "maennlich" and key != "hahn":
		pitch *= 0.82
	elif sp == "zwergbaer" or sp == "zwerghase":
		pitch *= 1.24
	var vol := -4.0
	if action == "hurt":
		vol = -1.5
		pitch *= 1.18
	elif action == "attack":
		vol = -1.0
		pitch *= 0.90
	if world_pos != Vector3.ZERO:
		_play_3d(path, world_pos, vol, pitch)
	else:
		_play_2d(path, vol, pitch)
	_play_counts["animal"] = int(_play_counts.get("animal", 0)) + 1
	_last_played = {"category": "animal", "key": key, "species": sp, "variant": vr, "action": action, "path": path, "pitch": pitch}
	return path


func play_harvest_sound(material: String, is_break: bool = false, world_pos: Vector3 = Vector3.ZERO) -> String:
	var mat := material.to_lower()
	var suffix := "_break" if is_break else "_hit"
	var dict_key := mat + suffix
	if not HARVEST_PATHS.has(dict_key):
		dict_key = mat + "_hit"
	if not HARVEST_PATHS.has(dict_key):
		dict_key = "stone_hit"
	var path := _pick_path(HARVEST_PATHS[dict_key] as Array)
	if path == "":
		return ""
	var vol := -2.0 if is_break else -5.0
	var pitch := _rng.randf_range(0.93, 1.08)
	if world_pos != Vector3.ZERO:
		_play_3d(path, world_pos, vol, pitch)
	else:
		_play_2d(path, vol, pitch)
	_play_counts["harvest"] = int(_play_counts.get("harvest", 0)) + 1
	_last_played = {"category": "harvest", "key": dict_key, "material": mat, "is_break": is_break, "path": path, "pitch": pitch}
	return path


func get_category_play_count(category: String) -> int:
	return int(_play_counts.get(category, 0))


func get_last_played() -> Dictionary:
	return _last_played.duplicate()


func reset_telemetry() -> void:
	_play_counts = {"footstep": 0, "animal": 0, "harvest": 0}
	_last_played.clear()


func get_registered_sound_paths() -> Array[String]:
	var seen: Dictionary = {}
	var out: Array[String] = []
	for d in [FOOTSTEP_PATHS, ANIMAL_PATHS, HARVEST_PATHS]:
		for k in d.keys():
			for p in (d[k] as Array):
				var ps := str(p)
				if not seen.has(ps):
					seen[ps] = true
					out.append(ps)
	out.sort()
	return out
