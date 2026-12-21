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

## Aktueller Stand (Ehrliche Übersicht — 21.12.2026, 01:08 Uhr MEZ)

| Phase | Bereich | Status | Hinweis |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Vorbereitung, Projekttrennung & Godot-4-Setup | **Erledigt & abgenommen** | Eigenes Projekt & Repo (`main`), Drive-Ordner `Umbrakar`, Godot `4.8-stable`, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl, Schwierigkeit & Persistenz | **Erledigt & abgenommen** | Blau/Grau gemäß Mockup, 4-Bögen-Logo, `user://worlds.json` & `user://settings.json`, Win64-CI `50687670001` |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, 3D-Chunks, Delta-Speicherung) | **Erledigt & abgenommen** | Erik bestätigt: „passt welt lädt und übernimmt änderungen“. `v0.2.0` (`19d1dcf`), 101/101 Tests grün, Win64-CI `50693578774` |
| **Phase 3** | Weltregeln vertiefen & Performance (`v0.3.0`) | **Fertig — bereit zum Test** | Commit `d396aa7`, **126/126 Tests grün** (inkl. E2E & Phase 3), 3 echte 3D-Screenshots geprüft, Win64-CI `50698633221` (`Umbrakar-Hollow-Win64`, 35,8 MiB ZIP) |
| **Phase 4–6** | Normale Mobs, 10-HP-Survival, unzerstörbarer Block, Events, Vorgrath | **Offen** | Nächster Schritt: Vorab-Mockup / Vorschau für Phase 4 |
| **Zukunft** | Online/Multiplayer (`Spiel hosten` & 24/7-Server), RPG, Erdbeben, `Neon` | **Backlog** | Erst nach Vorgrath |

### Was läuft · Was nur Oberfläche ist · Was fehlt
- **Läuft (verifiziert):** Hauptmenü in Blau/Grau mit 4-Bögen-Logo; Welten anlegen (Name, eigener/zufälliger Seed, Schwierigkeit, Datum), auswählen, löschen; persistente Einstellungen inkl. Events-Schalter & Sichtweite (`Mittel` 8 / `Hoch` 16 / `Ultra` 24); **komplette prozedurale 3D-Welt per `Einzelspieler`** (deterministischer FNV-1a-Seed, `FastNoiseLite`-Ebenen/Wälder/Berge/Wasser `Y=64`, prozeduraler Textur-Atlas inkl. **Kies**, asynchrone `WorkerThreadPool`-Chunks, First-Person-Steuerung, Schwimmen, Raycast-Abbau/Platzierung, 6-Slot-Hotbar, 20-Min-Tag/Nacht-Zyklus, binäre Delta-Speicherung inkl. `tide_phase` & Vorgrath-Bebauungszähler, Pause-Menü & 60-s-Autosave); **Phase 3 neu:** deterministischer **Gigant-Berg** Sonder-Chunk (`Y=215..238`, Mindestabstand zum Spawn), **Flut & Ebbe** (`24-Min-Zyklus`, `±2 Blöcke`, `Y=62..66` ohne Chunk-Remeshing, nasser dunkler Uferrand & Schaumkante), Read-only **`F3` Debug-Overlay** (`Kein Editor`, 16×16-Biom-Minimap, Gigant-Berg-Koordinaten, Pegel, Chunk-Zähler) und dynamisches Nebel-Tuning gekoppelt an die Sichtweite.
- **Bewusst nur Oberfläche:** `Spiel hosten` und `Server` (Zukunft / Online erst nach Vorgrath).
- **Fehlt noch (ab Phase 4):** Normale Mobs & Kampf, 10-HP-Survival (ohne Regeneration auf allen Stufen inkl. `Sanft`), unzerstörbarer Block, unangekündigte Events/Bossfights und Superboss Vorgrath.

---

## Starten auf Windows

### Option A: Direkt in Godot 4.8 Standard öffnen
1. **Godot 4.8 Standard** (nicht .NET/Mono) von [godotengine.org](https://godotengine.org) bzw. GitHub `godotengine/godot` (`4.8-stable`) herunterladen.
2. Dieses Repository klonen (bzw. bei bereits vorhandenem Ordner **unbedingt zuerst `git pull`** ausführen, damit du nicht auf einem älteren Stand bist!).
3. Im Godot Project Manager auf **Importieren** klicken und `project.godot` auswählen.
4. Mit **F5** starten.

### Option B: Vorgefertigter Windows-64-Bit-Build (GitHub Actions)
- Unter **GitHub → Actions → Godot CI & Windows Export** steht nach jedem grünen Lauf das Artifact `Umbrakar-Hollow-Win64` zum Herunterladen bereit (entpacken und `Umbrakar-Hollow.exe` starten).
- **Woran du den richtigen Build erkennst:** Oben rechts im Hauptmenü steht **`Umbrakar: Hollow · v0.3.0 · Phase 3 · Weltregeln · Build d396aa7 · Godot 4.8`**, unter `Einzelspieler` steht **`3D-Welt generieren & starten`**, im Spiel öffnet **`F3`** das Debug-Overlay (`Kein Editor`), und bei `Spiel hosten` / `Server` steht **`Zukunft`**.

---

## Automatisierte Tests (CLI)
```bash
godot4 --headless --path . --script res://tests/run_tests.gd
```
