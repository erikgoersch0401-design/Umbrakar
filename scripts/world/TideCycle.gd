class_name TideCycle
extends Node

## Flut & Ebbe (Phase 3): 24-Minuten-Zyklus (versetzt zum 20-Min-Tag/Nacht-Zyklus).
## Tidenhub: +-2 Bloecke um SEA_LEVEL = 64 (Ebbe Y=62, Normal Y=64, Flut Y=66).
## Laeuft ohne UI-Spam ueber den dynamischen Wasser-Layer in ChunkManager.

signal tide_changed(water_level: float, label: String)

const CYCLE_SECONDS := 1440.0
const SEA_LEVEL := 64.0
const AMPLITUDE := 2.0

## phase_normalized in [0, 1):
## 0.00 = Normal (auflaufend), 0.25 = Flut (Y=66), 0.50 = Normal (ablaufend), 0.75 = Ebbe (Y=62)
var phase_normalized: float = 0.0
var paused: bool = false
var time_scale: float = 1.0
var _last_emitted_level: float = -999.0


func _process(delta: float) -> void:
	if paused:
		return
	phase_normalized = fposmod(phase_normalized + (delta * time_scale / CYCLE_SECONDS), 1.0)
	_emit_if_changed()


func set_tide_phase(phase: float) -> void:
	phase_normalized = fposmod(phase, 1.0)
	_emit_if_changed(true)


func get_tide_offset() -> float:
	return sin(phase_normalized * TAU) * AMPLITUDE


func get_water_level() -> float:
	return SEA_LEVEL + get_tide_offset()


func get_tide_label() -> String:
	var offset := get_tide_offset()
	if offset >= 1.45:
		return "Flut"
	elif offset <= -1.45:
		return "Ebbe"
	var slope := cos(phase_normalized * TAU)
	return "Auflaufend" if slope >= 0.0 else "Ablaufend"


func _emit_if_changed(force: bool = false) -> void:
	var lvl := get_water_level()
	if force or absf(lvl - _last_emitted_level) >= 0.01:
		_last_emitted_level = lvl
		tide_changed.emit(lvl, get_tide_label())
