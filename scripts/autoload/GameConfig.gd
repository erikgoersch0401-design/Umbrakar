extends Node

## Zentrale Konstanten fuer Umbrakar: Hollow (Phase 1).
## Der Untertitel gilt pro Welt/Teil (zuerst "Hollow", spaeter z. B. "Neon").

const GAME_TITLE := "Umbrakar"
const WORLD_SUBTITLE := "Hollow"
const FULL_TITLE := "Umbrakar: Hollow"
const BUILD_PHASE := "Phase 1 · Hauptmenü"
const ENGINE_LABEL := "Godot 4.8"

const PLAYER_MAX_HEALTH := 10
const BOSS_NAME := "Vorgrath"
const BOSS_MAX_HEALTH := 30000
const HEALTH_REGEN_ENABLED := false

const DIFFICULTIES := ["Sanft", "Normal", "Hart", "Umbrakar"]

const DIFFICULTY_DESCRIPTIONS := {
	"Sanft": "Vorschlag: geringerer Mob-Schaden, mehr Ressourcen (Feinwerte ab Phase 4).",
	"Normal": "Standard-Balance: 10 Leben, keine Regeneration, normale Spawns.",
	"Hart": "Vorschlag: höherer Mob-Schaden, häufigere Spawns, stärkere Aggression.",
	"Umbrakar": "Vorschlag: maximale Gefahr, knappe Ressourcen, höchste Aggression."
}

const PERFORMANCE_PRESETS := ["Mittel", "Hoch", "Ultra"]

const PERFORMANCE_CHUNK_RADIUS := {
	"Mittel": 8,
	"Hoch": 16,
	"Ultra": 24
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
