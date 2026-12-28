extends Node

## Zentrale Konstanten fuer Umbrakar: Hollow (Phase 3.17).
## Der Untertitel gilt pro Welt/Teil (zuerst "Hollow", spaeter z. B. "Neon").

const GAME_TITLE := "Umbrakar"
const WORLD_SUBTITLE := "Hollow"
const FULL_TITLE := "Umbrakar: Hollow"
const BUILD_VERSION := "v0.58.0"
const BUILD_PHASE := "Phase 6.2 · Weibliche Standardvorlage (Hexe), Berufs-Outfits & Hand/Rueckentrage, tiefer Brunnen, Klettern/Dach, Sitzen, Buergermeister & 50-Chunk-Wachensuche"
const ENGINE_LABEL := "Godot 4.8"
const BUILD_INFO_PATH := "res://build_info.json"


func get_build_banner() -> String:
	var ver := BUILD_VERSION
	var phase := BUILD_PHASE
	var commit := "local"
	if FileAccess.file_exists(BUILD_INFO_PATH):
		var file := FileAccess.open(BUILD_INFO_PATH, FileAccess.READ)
		if file != null:
			var parsed = JSON.parse_string(file.get_as_text())
			file.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				ver = str(parsed.get("version", ver))
				phase = str(parsed.get("phase", phase))
				commit = str(parsed.get("commit", commit))
	return "%s  ·  %s  ·  %s  ·  Build %s  ·  %s" % [FULL_TITLE, ver, phase, commit, ENGINE_LABEL]

const PLAYER_MAX_HEALTH := 10
const BOSS_NAME := "Vorgrath"
const BOSS_MAX_HEALTH := 30000
const HEALTH_REGEN_ENABLED := true # Schwierigkeitsabhaengig (Umbrakar = aus, siehe DifficultyRules)

## Festgelegte Weltkern-Konstanten (Erik, 20.12.2026)
const BLOCK_SIZE := 1.0
const CHUNK_SIZE := 16
const CHUNK_HEIGHT := 256
const SUBCHUNK_SIZE := 16
const SUBCHUNK_COUNT := 16
const SEA_LEVEL := 64
const TIDE_CYCLE_SECONDS := 1440.0
const TIDE_AMPLITUDE_BLOCKS := 2
const DAY_CYCLE_SECONDS := 1200.0

const DIFFICULTIES := ["Sanft", "Normal", "Hart", "Umbrakar"]

const DIFFICULTY_DESCRIPTIONS := {
	"Sanft": "Friedlich: Alle Mobs sind da, greifen aber nicht an · Regeneration: 1 LP / 10 Sek.",
	"Normal": "Standard: Mobs greifen an (1,0× Schaden, normale Spawns) · Regeneration: 1 LP / 20 Sek.",
	"Hart": "Schwer: Mobs machen 1,75× Schaden & spawnen häufiger (1,6×) · Regeneration: 1 LP / 60 Sek.",
	"Umbrakar": "Gnadenlos: Keine Auto-Regeneration (nur Heilitems) · 2,5× Schaden & höchste Spawnrate (2,2×)."
}


func is_health_regen_enabled(diff: String = "Normal") -> bool:
	return DifficultyRules.is_auto_regen_enabled(diff)


func get_difficulty_profile(diff: String = "Normal") -> Dictionary:
	return DifficultyRules.get_profile(diff)

const PERFORMANCE_PRESETS := ["Mittel", "Hoch", "Ultra"]

const PERFORMANCE_CHUNK_RADIUS := {
	"Mittel": 14,
	"Hoch": 20,
	"Ultra": 28
}

const COLOR_NAVY := Color("#0B2545")
const COLOR_PANEL_BG := Color(0.055, 0.145, 0.235, 0.88)
const COLOR_PANEL_BORDER := Color("#4D7596")
const COLOR_BUTTON_BLUE := Color("#1D4E75")
const COLOR_BUTTON_BLUE_HOVER := Color("#256291")
const COLOR_BUTTON_SELECTED := Color("#1E6082")
const COLOR_BUTTON_SELECTED_BORDER := Color("#63C5EA")
const COLOR_BUTTON_SLATE := Color("#283C4F")
const COLOR_BUTTON_SLATE_HOVER := Color("#344D64")
const COLOR_ICE_WHITE := Color("#E6F4FF")
const COLOR_TEXT_DARK := Color("#0B2239")
const COLOR_TEXT_MUTED := Color("#A8C5DE")
const COLOR_ARC_GREEN := Color("#2BD478")
const COLOR_ARC_BLUE := Color("#339AF0")
const COLOR_ARC_BLACK := Color("#05070A")
const COLOR_ARC_GRAY := Color("#8B98A5")

# Sicherer Schalter (Plan 22.12.2026, 18:20 Uhr): Alter Weg bleibt unveraendert aktiv,
# bis Erik das neue 3-Schichten-Fundament (Erde, Wiese, Felsen) & die Biome einzeln abnimmt.
var use_layer_terrain: bool = false
