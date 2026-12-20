# Umbrakar: Hollow

**Open-World-Survival-Sandbox in Godot 4 Standard — prozedurale Welt im Code (kein Welteditor zuerst).**

- **Engine:** Godot `4.8-stable` Standard (GDScript, `Forward+`)
- **Farbcode:** Blauer Umbrakar-Stil
- **Strukturierter Langzeit-Plan:** [`docs/MASTERPLAN.md`](docs/MASTERPLAN.md)
- **Projektregeln:** [`GEMINI.md`](GEMINI.md)
- **Abschlussbericht (blauer Stil):** [`docs/berichte/Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf)
- **Original-Plan & Mockup:** [`docs/Umbrakar-Prompt-Plan-20-Dezember.pdf`](docs/Umbrakar-Prompt-Plan-20-Dezember.pdf) · [`docs/Umbrakar-Hollow-Mockup.png`](docs/Umbrakar-Hollow-Mockup.png)

---

## Aktueller Stand (Ehrliche Übersicht — 20.12.2026, 23:20 Uhr MEZ)

| Phase | Bereich | Status | Hinweis |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Vorbereitung, Projekttrennung & Godot-4-Setup | **Erledigt (verifiziert)** | Eigenes Projekt & Repo (`main`), Drive-Ordner `Umbrakar`, Godot `4.8-stable`, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl, Schwierigkeit & Persistenz | **Erledigt (verifiziert)** | Blau/Grau gemäß Mockup, 4-Bögen-Logo, `user://worlds.json` & `user://settings.json`, **53/53 Tests grün**, **4/4 Screenshots geprüft**, CI Run `50687670001` (`Umbrakar-Hollow-Win64`, 35,7 MiB ZIP, Basis-Commit `a0123ed`) |
| **Phase 2** | Prozeduraler Weltkern (3D-Chunks, Bauen, Delta-Speicherung) | **Offen** | Startet nach Eriks Abnahme, Antwort auf die 5 offenen Entscheidungen & Vorab-Mockup |
| **Phase 3–7** | Gigant-Berg, Flut/Ebbe, Mobs, Multiplayer, Events, Vorgrath | **Offen** | Siehe [`docs/MASTERPLAN.md`](docs/MASTERPLAN.md) |

### Was läuft · Was nur Oberfläche ist · Was fehlt
- **Läuft:** Hauptmenü in Blau/Grau mit 4-Bögen-Logo, Welten anlegen (Name, eigener oder zufälliger Seed, Schwierigkeit, Zeitstempel), Welten auswählen, Schwierigkeit umschalten, Welten löschen, deterministisches Seed-Vorschaubild, persistente Speicherung (`user://worlds.json` & `user://settings.json`), Einstellungen-Overlay inkl. abschaltbare Events/Mob-Bossfights ohne Ankündigung, sauberes Beenden.
- **Bewusst nur Oberfläche:** `Spiel hosten` (Phase 5), `Server` (Phase 5), Starten einer 3D-Welt über `Einzelspieler` (zeigt aktuell die gespeicherten Weltdaten und den ehrlichen Hinweis auf Phase 2), Performance-Voreinstellung in den Einstellungen (wird gespeichert, greift erst ab dem 3D-Weltkern in Phase 2/3).
- **Fehlt noch:** Die gesamte 3D-Welt (Chunks, Terrain, Bauen/Abbauen, Delta-Speicherung, Tag/Nacht), Gigant-Berg, Flut/Ebbe, normale Mobs & Survival, Multiplayer, Events und Superboss Vorgrath.

---

## Starten auf Windows

### Option A: Direkt in Godot 4.8 Standard öffnen
1. **Godot 4.8 Standard** (nicht .NET/Mono) von [godotengine.org](https://godotengine.org) bzw. GitHub `godotengine/godot` (`4.8-stable`) herunterladen.
2. Dieses Repository klonen oder als ZIP herunterladen.
3. Im Godot Project Manager auf **Importieren** klicken und `project.godot` auswählen.
4. Mit **F5** starten.

### Option B: Vorgefertigter Windows-64-Bit-Build (GitHub Actions)
- Unter **GitHub → Actions → Godot CI & Windows Export** steht nach jedem grünen Lauf das Artifact `Umbrakar-Hollow-Win64` zum Herunterladen bereit (entpacken und `Umbrakar-Hollow.exe` starten).

---

## Automatisierte Tests (CLI)
```bash
godot4 --headless --path . --script res://tests/run_tests.gd
```
