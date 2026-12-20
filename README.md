# Umbrakar: Hollow

**Open-World-Survival-Sandbox in Godot 4 Standard — prozedurale Welt im Code (kein Welteditor zuerst).**

- **Engine:** Godot `4.8-stable` Standard (GDScript, `Forward+`)
- **Farbcode:** Blauer Umbrakar-Stil
- **Strukturierter Langzeit-Plan:** [`docs/MASTERPLAN.md`](docs/MASTERPLAN.md)
- **Projektregeln:** [`GEMINI.md`](GEMINI.md)
- **Abschlussberichte (blauer Stil):** [`Umbrakar-Bericht-Phase-2-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-2-2026-12-20.pdf) · [`Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf)
- **Phase-2-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-2-Weltkern.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-2-Weltkern.pdf) · [`Phase-2-Weltkern-Tag-Mockup.png`](docs/mockups/Phase-2-Weltkern-Tag-Mockup.png) · [`Phase-2-Weltkern-Nacht-Pause-Mockup.png`](docs/mockups/Phase-2-Weltkern-Nacht-Pause-Mockup.png)
- **Original-Plan & Hauptmenü-Mockup:** [`docs/Umbrakar-Prompt-Plan-20-Dezember.pdf`](docs/Umbrakar-Prompt-Plan-20-Dezember.pdf) · [`docs/Umbrakar-Hollow-Mockup.png`](docs/Umbrakar-Hollow-Mockup.png)

---

## Aktueller Stand (Ehrliche Übersicht — 20.12.2026, 23:49 Uhr MEZ)

| Phase | Bereich | Status | Hinweis |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Vorbereitung, Projekttrennung & Godot-4-Setup | **Erledigt & abgenommen** | Eigenes Projekt & Repo (`main`), Drive-Ordner `Umbrakar`, Godot `4.8-stable`, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl, Schwierigkeit & Persistenz | **Erledigt & abgenommen** | Blau/Grau gemäß Mockup, 4-Bögen-Logo, `user://worlds.json` & `user://settings.json`, Win64-CI `50687670001` |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, 3D-Chunks, Delta-Speicherung) | **Erledigt (verifiziert)** | `1,0 m` Blöcke, `16×256×16` (`16³` Sub-Chunks), `WorkerThreadPool`, `DeltaStorage` (`UKD1`), Tag/Nacht, HUD, Pause-Menü, **92/92 Tests grün**, **4/4 echte 3D-Screenshots geprüft**, Win64-CI `50690731783` (`Umbrakar-Hollow-Win64`, 35,8 MiB ZIP, Basis-Commit `7ba435d`) |
| **Phase 3–6** | Gigant-Berg, Flut/Ebbe (`24 Min`, `±2 Blöcke`), Mobs, Events, Vorgrath | **Offen** | Siehe [`docs/MASTERPLAN.md`](docs/MASTERPLAN.md) (alle 5 Grund-Entscheidungen festgelegt) |
| **Zukunft** | Online/Multiplayer (`Spiel hosten` & 24/7-Server), RPG, Erdbeben, `Neon` | **Backlog** | Erst nach Vorgrath |

### Was läuft · Was nur Oberfläche ist · Was fehlt
- **Läuft (verifiziert):** Hauptmenü in Blau/Grau mit 4-Bögen-Logo; Welten anlegen (Name, eigener/zufälliger Seed, Schwierigkeit, Datum), auswählen, löschen; persistente Einstellungen inkl. Events-Schalter & Sichtweite (`Mittel` 8 / `Hoch` 16 / `Ultra` 24); **komplette prozedurale 3D-Welt per `Einzelspieler`** (deterministischer FNV-1a-Seed, `FastNoiseLite`-Ebenen/Wälder/Berge/Wasser `Y=64`, prozeduraler Textur-Atlas, asynchrone `WorkerThreadPool`-Chunks, First-Person-Steuerung, Schwimmen, Raycast-Abbau/Platzierung, 6-Slot-Hotbar, 20-Min-Tag/Nacht-Zyklus, binäre Delta-Speicherung inkl. Vorgrath-Bebauungszähler, Pause-Menü & 60-s-Autosave).
- **Bewusst nur Oberfläche:** `Spiel hosten` und `Server` (Zukunft / Online erst nach Vorgrath).
- **Fehlt noch (ab Phase 3):** Gigant-Berg Sonder-Chunk, Flut & Ebbe (`24 Min`, `±2 Blöcke`), Biom-Feinschliff, normale Mobs & 10-HP-Survival, unzerstörbarer Block, unangekündigte Events/Bossfights und Superboss Vorgrath.

---

## Starten auf Windows

### Option A: Direkt in Godot 4.8 Standard öffnen
1. **Godot 4.8 Standard** (nicht .NET/Mono) von [godotengine.org](https://godotengine.org) bzw. GitHub `godotengine/godot` (`4.8-stable`) herunterladen.
2. Dieses Repository klonen (bzw. bei bereits vorhandenem Ordner **unbedingt zuerst `git pull`** ausführen, damit du nicht auf dem alten Phase-1-Stand bist!).
3. Im Godot Project Manager auf **Importieren** klicken und `project.godot` auswählen.
4. Mit **F5** starten.

### Option B: Vorgefertigter Windows-64-Bit-Build (GitHub Actions)
- Unter **GitHub → Actions → Godot CI & Windows Export** steht nach jedem grünen Lauf das Artifact `Umbrakar-Hollow-Win64` zum Herunterladen bereit (entpacken und `Umbrakar-Hollow.exe` starten).
- **Woran du den richtigen Build erkennst:** Oben rechts im Hauptmenü steht **`Umbrakar: Hollow · v0.2.0 · Phase 2 · 3D-Weltkern · Build <SHA> · Godot 4.8`**, unter `Einzelspieler` steht **`3D-Welt generieren & starten`**, und bei `Spiel hosten` / `Server` steht **`Zukunft`**.

---

## Automatisierte Tests (CLI)
```bash
godot4 --headless --path . --script res://tests/run_tests.gd
```
