# Umbrakar: Hollow

**Open-World-Survival-Sandbox in Godot 4 Standard — prozedurale Welt im Code (kein Welteditor zuerst).**

- **Engine:** Godot `4.8-stable` Standard (GDScript, `Forward+`)
- **Farbcode:** Blauer Umbrakar-Stil
- **Strukturierter Langzeit-Plan:** [`docs/MASTERPLAN.md`](docs/MASTERPLAN.md)
- **Projektregeln:** [`GEMINI.md`](GEMINI.md)
- **Abschlussberichte (blauer Stil):** [`Umbrakar-Bericht-Grafik-Welt-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-3-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Phase-3-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-2-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-2-2026-12-20.pdf) · [`Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf)
- **Grafik-Ziel-Referenzen (13 Mockups + Index + 8 Ist-PNGs):** [`docs/grafik-referenzen/`](docs/grafik-referenzen/) · Google Drive: `Umbrakar/Grafik-Referenzen`
- **Phase-3-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-3-Weltregeln.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-3-Weltregeln.pdf) · [`Phase-3-Gigant-Berg-Debug-Mockup.png`](docs/mockups/Phase-3-Gigant-Berg-Debug-Mockup.png) · [`Phase-3-Flut-Ebbe-Mockup.png`](docs/mockups/Phase-3-Flut-Ebbe-Mockup.png)
- **Phase-2-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-2-Weltkern.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-2-Weltkern.pdf) · [`Phase-2-Weltkern-Tag-Mockup.png`](docs/mockups/Phase-2-Weltkern-Tag-Mockup.png) · [`Phase-2-Weltkern-Nacht-Pause-Mockup.png`](docs/mockups/Phase-2-Weltkern-Nacht-Pause-Mockup.png)
- **Original-Plan & Hauptmenü-Mockup:** [`docs/Umbrakar-Prompt-Plan-20-Dezember.pdf`](docs/Umbrakar-Prompt-Plan-20-Dezember.pdf) · [`docs/Umbrakar-Hollow-Mockup.png`](docs/Umbrakar-Hollow-Mockup.png)

---

## Aktueller Stand (Ehrliche Übersicht — 21.12.2026, 02:52 Uhr MEZ)

| Phase | Bereich | Status | Hinweis |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Vorbereitung, Projekttrennung & Godot-4-Setup | **Erledigt & abgenommen** | Eigenes Projekt & Repo (`main`), Drive-Ordner `Umbrakar`, Godot `4.8-stable`, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl, Schwierigkeit & Persistenz | **Erledigt & abgenommen** | Blau/Grau gemäß Mockup, 4-Bögen-Logo, `user://worlds.json` & `user://settings.json`, Win64-CI `50687670001` |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, 3D-Chunks, Delta-Speicherung) | **Erledigt & abgenommen** | Erik bestätigt: „passt welt lädt und übernimmt änderungen“. `v0.2.0` (`19d1dcf`), 101/101 Tests grün, Win64-CI `50693578774` |
| **Phase 3** | Weltregeln vertiefen & Performance (`v0.3.0`) | **Erledigt (abgelöst durch 3.5)** | Commit `d396aa7`, 126/126 Tests grün, CI `50698633221` — Playtest-Feedback direkt in Phase 3.5 umgesetzt |
| **Phase 3.5** | Hollow-Weltkern (`v0.4.0`) — weg vom Minecraft-Look | **Erledigt (erweitert durch 3.6)** | Commit `8a1a6df`, 139/139 Tests grün, Win64-CI `50704550909`, `git pull` real getestet |
| **Phase 3.6** | **Grafik-Rework (`v0.5.0`) — PBR, 9 Bäume, 9 Steine, Wetter, Galerie** | **Fertig — bereit zum GPU-Test** | Commit `9ef33e1`, **171/171 Tests grün**, 13 Ziel-Mockups + 8 Vorher/Nachher-PNGs in Drive, Win64-CI `50709927617` **GRÜN**, `git pull` FF-Test grün |
| **Phase 4–6** | Normale Mobs, 10-HP-Survival, unzerstörbarer Block, Events, Vorgrath | **Offen** | Nächster Schritt: nach deinem Windows-GPU-Test zu `v0.5.0` erst Vorab-Mockup für Phase 4 |
| **Zukunft** | Online/Multiplayer (`Spiel hosten` & 24/7-Server), RPG, Erdbeben, `Neon` | **Backlog** | Erst nach Vorgrath |

### Was läuft · Was nur Oberfläche ist · Was fehlt
- **Läuft (verifiziert):** Hauptmenü in Blau/Grau mit 4-Bögen-Logo; persistente Welten & Einstellungen inkl. **Wetter-Schalter**; **komplett neu aufgebaute Weltgrafik (`v0.5.0`):** `HollowMaterials.gd` (Torus-Noise + Mipmaps), **Triplanar-PBR-Shader** (`hollow_terrain.gdshader`), **Tiefenwasser mit Dual-Normal & Uferschaum** (`hollow_water.gdshader`), **Wind-Laub-Shader** (`hollow_foliage.gdshader`), **9 Baum-/Buscharten & 5 Bodenbewuchs-Typen** (`HollowFoliage.gd`), **9 Steinarten inkl. grauem `Felsen` + 2 Hollow-Steinen** (`HollowRocks.gd`), **Wetter-Fundament** (`WeatherSystem.gd`, 6 Zustände, `F10`), interne **`GrafikGalerie.tscn`**, **3D-`Hollow`-Höhlen**, glattes Graben/Aufbauen (`LMB`/`RMB`), Stirnlampe (`L`), Top-Kompass (`Berg` + `Hollow`), `F6–F9` Flut/Ebbe, Read-only `F3` Debug-Overlay (`Kein Editor`).
- **Bewusst nur Oberfläche:** `Spiel hosten` und `Server` (Zukunft / Online erst nach Vorgrath).
- **Noch offen / Politur:** Ferne Ozean-Ebene jenseits des Chunk-Radius (Kante bei `Sichtweite 6` noch sichtbar), rauerer Schliff für einzelne `Flusskiesel`/`Felsen`, automatischer Wetter-Zyklus, sowie dein echter Windows-Forward+-GPU-Test.

---

## Starten auf Windows

### Option A: Direkt in Godot 4.8 Standard öffnen
1. **Godot 4.8 Standard** (nicht .NET/Mono) von [godotengine.org](https://godotengine.org) bzw. GitHub `godotengine/godot` (`4.8-stable`) herunterladen.
2. Dieses Repository klonen (bzw. bei bereits vorhandenem Ordner mit `.git` **unbedingt zuerst `git pull origin main`** ausführen!).
3. Im Godot Project Manager auf **Importieren** klicken und `project.godot` auswählen.
4. Mit **F5** starten.

### Option B: Vorgefertigter Windows-64-Bit-Build (GitHub Actions)
- Unter **GitHub → Actions → Godot CI & Windows Export** steht nach jedem grünen Lauf das Artifact `Umbrakar-Hollow-Win64` zum Herunterladen bereit (entpacken und `Umbrakar-Hollow.exe` starten).
- **Woran du den richtigen Build erkennst:** Oben rechts steht **`v0.5.0 · Phase 3.6 · Grafik-Rework`** (im Hauptmenü inkl. Commit-SHA), unten im Hinweisband steht **`F10 Wetter`**, und `F10` schaltet alle 6 Wetterzustände durch.

---

## Automatisierte Tests (CLI)
```bash
godot4 --headless --path . --script res://tests/run_tests.gd
```
