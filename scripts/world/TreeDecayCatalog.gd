class_name TreeDecayCatalog
extends RefCounted

## 6-stufiger Verrottungszyklus pro Baumtyp (v0.8.0) fuer gefaellte, liegengelassene Baeume.
## Stufe 0 = frisch umgefallen -> Stufe 5 = komplett verrottet (danach vollstaendige Aufloesung).
## Ueber die Konsole mit "decay <faktor>" (z. B. decay 60) im Zeitraffer testbar.

const STAGE_COUNT := 6

static var decay_time_scale: float = 1.0

const DEFAULT_STAGE_LABELS := [
	"Frisch gefällt",
	"Angewelkt",
	"Erste Verrottung",
	"Bemoost & morsch",
	"Stark verfallen",
	"Komplett verrottet"
]

const GLASS_STAGE_LABELS := [
	"Frisch gebrochen",
	"Matt angelaufen",
	"Erste Haarrisse",
	"Schimmer-Zersplitterung",
	"Glimmer-Brösel",
	"Glimmerstaub"
]

const ASH_STAGE_LABELS := [
	"Frisch umgestürzt",
	"Abkühlend",
	"Erster Aschebruch",
	"Rissige Kohle",
	"Asche-Zerfall",
	"Verwehte Asche"
]

const STAGE_DURATIONS_SEC := {
	"birch": 75.0,
	"willow": 82.0,
	"linden": 88.0,
	"alder": 90.0,
	"dead_tree": 70.0,
	"sapling": 55.0,
	"bush": 50.0,
	"spruce": 118.0,
	"fir": 122.0,
	"pine": 115.0,
	"beech": 130.0,
	"maple": 125.0,
	"ash_tree": 128.0,
	"chestnut": 135.0,
	"oak": 185.0,
	"cedar": 195.0,
	"larch": 175.0,
	"glass_tree": 160.0,
	"charred_tree": 145.0,
	"futuro_pylon": 240.0,
	"crystal_spire_shore": 210.0
}


static func get_stage_count() -> int:
	return STAGE_COUNT


static func get_stage_duration(species: String) -> float:
	return float(STAGE_DURATIONS_SEC.get(species, 120.0))


static func get_stage_label(species: String, stage: int) -> String:
	var s := clampi(stage, 0, STAGE_COUNT - 1)
	if species == "glass_tree" or species == "crystal_spire_shore":
		return GLASS_STAGE_LABELS[s]
	if species == "charred_tree":
		return ASH_STAGE_LABELS[s]
	return DEFAULT_STAGE_LABELS[s]


static func get_stage_info(species: String, stage: int) -> Dictionary:
	var s := clampi(stage, 0, STAGE_COUNT - 1)
	var t := float(s) / float(STAGE_COUNT - 1) # 0.0 .. 1.0
	var label := get_stage_label(species, s)

	var bark_tint := Color(1.0, 1.0, 1.0).lerp(Color(0.28, 0.24, 0.18), t)
	var foliage_tint := Color(1.0, 1.0, 1.0).lerp(Color(0.45, 0.34, 0.20), clampf(t * 1.6, 0.0, 1.0))
	var show_foliage := s <= 2
	var sink_y := lerpf(0.0, -0.38, t)
	var flatten_y := lerpf(1.0, 0.42, t)
	var len_scale := lerpf(1.0, 0.80, t)

	if species == "glass_tree" or species == "crystal_spire_shore":
		bark_tint = Color(0.88, 0.98, 1.0).lerp(Color(0.32, 0.48, 0.56), t)
		foliage_tint = Color(0.60, 0.95, 1.0).lerp(Color(0.24, 0.42, 0.50), t)
		show_foliage = s <= 3
		flatten_y = lerpf(1.0, 0.32, t)
	elif species == "charred_tree":
		bark_tint = Color(0.24, 0.22, 0.22).lerp(Color(0.46, 0.45, 0.44), t)
		foliage_tint = bark_tint
		show_foliage = false
		flatten_y = lerpf(1.0, 0.28, t)
	elif species == "dead_tree":
		bark_tint = Color(0.68, 0.65, 0.60).lerp(Color(0.24, 0.20, 0.16), t)
		show_foliage = false

	return {
		"stage": s,
		"stage_number": s + 1,
		"stage_count": STAGE_COUNT,
		"label": label,
		"bark_tint": bark_tint,
		"foliage_tint": foliage_tint,
		"show_foliage": show_foliage,
		"sink_y": sink_y,
		"flatten_y": flatten_y,
		"len_scale": len_scale,
		"duration_sec": get_stage_duration(species),
		"fully_decayed": false
	}
