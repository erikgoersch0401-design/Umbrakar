# Umbrakar: Hollow

**Open-World-Survival-Sandbox in Godot 4 Standard — prozedurale Welt im Code (kein Welteditor zuerst).**

- **Engine:** Godot `4.8-stable` Standard (GDScript, `Forward+`)
- **Farbcode:** Blauer Umbrakar-Stil
- **Strukturierter Langzeit-Plan:** [`docs/MASTERPLAN.md`](docs/MASTERPLAN.md)
- **Projektregeln:** [`GEMINI.md`](GEMINI.md)
- **Abschlussberichte (blauer Stil):** [`Umbrakar-Bericht-Phase-3-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Phase-3-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-2-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-2-2026-12-20.pdf) · [`Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf)
- **Phase-3-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-3-Weltregeln.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-3-Weltregeln.pdf) · [`Phase-3-Gigant-Berg-Debug-Mockup.png`](docs/mockups/Phase-3-Gigant-Berg-Debug-Mockup.png) · [`Phase-3-Flut-Ebbe-Mockup.png`](docs/mockups/Phase-3-Flut-Ebbe-Mockup.png)
- **Phase-2-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-2-Weltkern.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-2-Weltkern.pdf) · [`Phase-2-Weltkern-Tag-Mockup.png`](docs/mockups/Phase-2-Weltkern-Tag-Mockup.png) · [`Phase-2-Weltkern-Nacht-Pause-Mockup.png`](docs/mockups/Phase-2-Weltkern-Nacht-Pause-Mockup.png)
- **Original-Plan & Hauptmenü-Mockup:** [`docs/Umbrakar-Prompt-Plan-20-Dezember.pdf`](docs/Umbrakar-Prompt-Plan-20-Dezember.pdf) · [`docs/Umbrakar-Hollow-Mockup.png`](docs/Umbrakar-Hollow-Mockup.png)

---

## Aktueller Stand (Ehrliche Übersicht — 21.12.2026, 02:02 Uhr MEZ)

| Phase | Bereich | Status | Hinweis |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Vorbereitung, Projekttrennung & Godot-4-Setup | **Erledigt & abgenommen** | Eigenes Projekt & Repo (`main`), Drive-Ordner `Umbrakar`, Godot `4.8-stable`, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl, Schwierigkeit & Persistenz | **Erledigt & abgenommen** | Blau/Grau gemäß Mockup, 4-Bögen-Logo, `user://worlds.json` & `user://settings.json`, Win64-CI `50687670001` |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, 3D-Chunks, Delta-Speicherung) | **Erledigt & abgenommen** | Erik bestätigt: „passt welt lädt und übernimmt änderungen“. `v0.2.0` (`19d1dcf`), 101/101 Tests grün, Win64-CI `50693578774` |
| **Phase 3** | Weltregeln vertiefen & Performance (`v0.3.0`) | **Erledigt (abgelöst durch 3.5)** | Commit `d396aa7`, 126/126 Tests grün, CI `50698633221` — Playtest-Feedback direkt in Phase 3.5 umgesetzt |
| **Phase 3.5** | **Hollow-Weltkern (`v0.4.0`) — weg vom Minecraft-Look** | **Fertig — bereit zum Test** | Commit `8a1a6df`, **139/139 Tests grün** (inkl. E2E), 3 echte 3D-Screenshots geprüft, Win64-CI `50704550909`, `git pull` real getestet |
| **Phase 4–6** | Normale Mobs, 10-HP-Survival, unzerstörbarer Block, Events, Vorgrath | **Offen** | Nächster Schritt: nach deinem Feedback zu `v0.4.0` erst Vorab-Mockup für Phase 4 |
| **Zukunft** | Online/Multiplayer (`Spiel hosten` & 24/7-Server), RPG, Erdbeben, `Neon` | **Backlog** | Erst nach Vorgrath |

### Was läuft · Was nur Oberfläche ist · Was fehlt
- **Läuft (verifiziert):** Hauptmenü in Blau/Grau mit 4-Bögen-Logo; persistente Welten & Einstellungen; **komplett neuer Smooth-Surface-Nets-Weltkern (`v0.4.0`):** organisches Terrain mit **Triplanar-PBR-Shader** (Moos, dunkler Schiefer, Kies, nasses Flut-Ufer, Schnee — **keine Minecraft-Würfel mehr!**), echte **3D-Nadelbäume, Schiefer-Felsen & leuchtende blaue `Hollow`-Kristalle** (`MultiMeshInstance3D`), **3D-`Hollow`-Höhlen & Einsturz-Schacht nahe am Spawn**, glattes **Graben/Aufbauen überall** (`LMB`/`RMB` via `sculpt_sphere` + `DeltaStorage`), **Stirnlampe** (`L` / Slot `3`), **Ruckel-Fix** (`MAX_COMMITS_PER_FRAME = 1`, vorkalkulierte Kollision, `Mittel` 6 / `Hoch` 10 / `Ultra` 14), **Top-Kompass-Leiste** mit Marker zum **Gigant-Berg** & **Hollow-Eingang**, **Flut & Ebbe Test-Tasten** (`F6` Ebbe / `F7` Normal / `F8` Flut / `F9` `1×/20×`), Read-only `F3` Debug-Overlay (`Kein Editor`).
- **Bewusst nur Oberfläche:** `Spiel hosten` und `Server` (Zukunft / Online erst nach Vorgrath).
- **Noch offen / Politur:** Feinschliff an Höhlenwänden, Felsen & Forward+-Schatten nach deinem GPU-Test auf Windows; danach Phase 4 (normale Mobs, 10-HP-Survival ohne Regeneration auf allen Stufen inkl. `Sanft`, unzerstörbarer Block).

---

## Starten auf Windows

### Option A: Direkt in Godot 4.8 Standard öffnen
1. **Godot 4.8 Standard** (nicht .NET/Mono) von [godotengine.org](https://godotengine.org) bzw. GitHub `godotengine/godot` (`4.8-stable`) herunterladen.
2. Dieses Repository klonen (bzw. bei bereits vorhandenem Ordner **unbedingt zuerst `git pull origin main`** ausführen!).
3. Im Godot Project Manager auf **Importieren** klicken und `project.godot` auswählen.
4. Mit **F5** starten.

### Option B: Vorgefertigter Windows-64-Bit-Build (GitHub Actions)
- Unter **GitHub → Actions → Godot CI & Windows Export** steht nach jedem grünen Lauf das Artifact `Umbrakar-Hollow-Win64` zum Herunterladen bereit (entpacken und `Umbrakar-Hollow.exe` starten).
- **Woran du den richtigen Build erkennst:** Oben rechts im Hauptmenü steht **`Umbrakar: Hollow · v0.4.0 · Phase 3.5 · Hollow-Weltkern · Build 8a1a6df · Godot 4.8`**, oben im Spiel läuft der **Kompass** mit dem **`Berg`-Marker**, und **`F6–F9`** testen Flut & Ebbe direkt.

---

## Automatisierte Tests (CLI)
```bash
godot4 --headless --path . --script res://tests/run_tests.gd
```
