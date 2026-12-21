# Umbrakar: Hollow

**Open-World-Survival-Sandbox in Godot 4 Standard — prozedurale Welt im Code (kein Welteditor zuerst).**

- **Engine:** Godot `4.8-stable` Standard (GDScript, `Forward+`)
- **Farbcode:** Blauer Umbrakar-Stil
- **Strukturierter Langzeit-Plan:** [`docs/MASTERPLAN.md`](docs/MASTERPLAN.md)
- **Projektregeln:** [`GEMINI.md`](GEMINI.md)
- **Abschlussberichte (blauer Stil):** [`Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-v06-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-v06-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-3-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Phase-3-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-2-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-2-2026-12-20.pdf) · [`Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf)
- **Grafik-Ziel-Referenzen (13 Mockups + Index + Ist-PNGs):** [`docs/grafik-referenzen/`](docs/grafik-referenzen/) · Google Drive: `Umbrakar/Grafik-Referenzen` (`v0.7.0` Ist-Aufnahmen `01..06`) & `Umbrakar/Referenzen/` (13 Ziel-Mockups, `v0.4/0.5/0.6`-Verlauf & Spielfigur-Vorlage)
- **Phase-3-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-3-Weltregeln.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-3-Weltregeln.pdf) · [`Phase-3-Gigant-Berg-Debug-Mockup.png`](docs/mockups/Phase-3-Gigant-Berg-Debug-Mockup.png) · [`Phase-3-Flut-Ebbe-Mockup.png`](docs/mockups/Phase-3-Flut-Ebbe-Mockup.png)
- **Phase-2-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-2-Weltkern.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-2-Weltkern.pdf) · [`Phase-2-Weltkern-Tag-Mockup.png`](docs/mockups/Phase-2-Weltkern-Tag-Mockup.png) · [`Phase-2-Weltkern-Nacht-Pause-Mockup.png`](docs/mockups/Phase-2-Weltkern-Nacht-Pause-Mockup.png)
- **Original-Plan & Hauptmenü-Mockup:** [`docs/Umbrakar-Prompt-Plan-20-Dezember.pdf`](docs/Umbrakar-Prompt-Plan-20-Dezember.pdf) · [`docs/Umbrakar-Hollow-Mockup.png`](docs/Umbrakar-Hollow-Mockup.png)

---

## Aktueller Stand (Ehrliche Übersicht — 21.12.2026, 04:26 Uhr MEZ)

| Phase | Bereich | Status | Hinweis |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Vorbereitung, Projekttrennung & Godot-4-Setup | **Erledigt & abgenommen** | Eigenes Projekt & Repo (`main`), Drive-Ordner `Umbrakar`, Godot `4.8-stable`, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl, Schwierigkeit & Persistenz | **Erledigt & abgenommen** | Blau/Grau gemäß Mockup, 4-Bögen-Logo, `user://worlds.json` & `user://settings.json`, Win64-CI `50687670001` |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, 3D-Chunks, Delta-Speicherung) | **Erledigt & abgenommen** | Erik bestätigt: „passt welt lädt und übernimmt änderungen“. `v0.2.0` (`19d1dcf`), 101/101 Tests grün, Win64-CI `50693578774` |
| **Phase 3** | Weltregeln vertiefen & Performance (`v0.3.0`) | **Erledigt (abgelöst durch 3.5)** | Commit `d396aa7`, 126/126 Tests grün, CI `50698633221` |
| **Phase 3.5** | Hollow-Weltkern (`v0.4.0`) — weg vom Minecraft-Look | **Erledigt (erweitert durch 3.6)** | Commit `8a1a6df`, 139/139 Tests grün, Win64-CI `50704550909` |
| **Phase 3.6** | Grafik-Rework (`v0.5.0`) — Code-Noise, 9 Bäume, 9 Steine, Wetter | **Erledigt (abgelöst durch 3.7)** | Commit `9ef33e1`, 171/171 Tests grün, Win64-CI `50709927617` |
| **Phase 3.7** | Real-PBR & Alpha-Foliage (`v0.6.0`) — Poly Haven 1K CC0, 2-Surface-Bäume | **Erledigt (erweitert durch 3.8)** | Commit `3075626`, 180/180 Tests grün, Win64-CI `50714235534` |
| **Phase 3.8** | **Bugfix, Höhlen & Grafik-Politur (`v0.7.0`) — Video-Ist-Abgleich Seed `344220139`** | **Fertig — bereit zum GPU-Test** | Commit **`dd6fd89`**, **187/187 Tests grün**, 6 neue Ist-PNGs in Drive, Win64-CI **`50720896817`** **GRÜN**, `git pull` FF-Test grün, Bericht `Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf` |
| **Phase 4–6** | Normale Mobs, 10-HP-Survival, unzerstörbarer Block, Events, Vorgrath | **Offen** | Nächster Schritt: nach deinem RTX-3080-Test zu `v0.7.0` erst Vorab-Mockup für Phase 4 |
| **Zukunft** | Online/Multiplayer (`Spiel hosten` & 24/7-Server), RPG, Erdbeben, `Neon` | **Backlog** | Erst nach Vorgrath |

### Was läuft · Was nur Oberfläche ist · Was offen bleibt
- **Läuft (verifiziert in `v0.7.0`):** Hauptmenü in Blau/Grau mit 4-Bögen-Logo; persistente Welten & Einstellungen inkl. Wetter-Schalter; **9 CC0-1K-PBR-Textursets** (`6,26 MB`), **9 Alpha-Cutout-Vegetationskarten**, **2-Surface-Bäume** (überarbeitete Weiden & Tannen-Setzling), **9 Bruch-Steine mit Mikro-Normal-Detail**; **alle 7 Probleme aus dem Referenzvideo (`ref_video.mp4`, Seed `344220139`) behoben:** trockener Hollow-Eingang (`Y=81.0`) & solide Seeboden-Decke, kein Feststecken / kein falsches Schwimmen in trockenen Höhlen (`is_in_open_water()`, Anti-Stuck-Depenetration, 52°-Slope-Snap), geschlossene Höhlenwände (`cull_disabled`, Newell-Quad-Normale, Nachbar-Delta-Überlappung), kein blaues `DistantOcean`-Achteck-Loch von unten (`!FRONT_FACING` discard, `3200×3200` / `96×96`, `sorting_offset = -200`, weiche 18-m-Blende), keine Wasser-Flächen in trockenen Hängen, **matter Unterwasser-Seeboden** (keine grellen Sonnen-Stufenreflexe mehr) + Wasser-UVs/Tangenten, **prozeduraler Wolken-Himmel (`hollow_sky.gdshader`)**, **echter Unterwasser-Nebel**, priorisiertes Chunk-Streaming (`MAX_COMMITS_PER_FRAME = 3`), Ziel-Torus + Staubpartikel, `F10` Wetter (6 Zustände), `F6–F9` Flut/Ebbe, Read-only `F3` Debug-Overlay (`Kein Editor`).
- **Bewusst nur Oberfläche:** `Spiel hosten` und `Server` (Zukunft / Online erst nach Vorgrath).
- **Noch offen / ehrlich benannt:**
  - **Echter Windows-RTX-3080-Forward+-Test:** Performance (`FPS`, `DrawCalls`), Wolken, Unterwasser-Nebel, Höhlen und Übergang an der äußeren Chunk-Grenze (`Sichtweite 6`) auf echter GPU prüfen.
  - **Kleine Grafik-Feinheiten:** In `01_See-und-Berg.png` ist am äußeren Rand der geladenen Wasser-Chunks noch ein leichter Farbübergang zum fernen `DistantOcean` sichtbar; in `05_Hoehle-Innen.png` blitzen in einer stark konkaven Falte wenige winzige Mikro-Pixel auf; Regen-Pfützen/Matsch-Decals und Gewitter-Donner sind noch Planung.
  - **3D-Spielfigur (`Umbrakar_Spielfigur_Meshy_21-12-2026.glb`):** Bereits in Drive geprüft (starke T-Pose & PBR-Texturen, `1,90 m`), aber noch Roh-Mesh (`112,3 MB` / `2,03 Mio.` Dreiecke, über GitHubs `100-MB`-Limit) und ohne Skelett/Animationen (`Skins: 0`, `Animations: 0`). Vor der Einbindung in Godot erst Quad-Remesh (`25.000–40.000 Faces`) + Humanoid-Auto-Rigging & Kern-Clips (`Idle`, `Walk`, `Run`, `Jump`).

---

## Starten auf Windows

### Option A: Direkt in Godot 4.8 Standard öffnen
1. **Godot 4.8 Standard** (nicht .NET/Mono) von [godotengine.org](https://godotengine.org) bzw. GitHub `godotengine/godot` (`4.8-stable`) herunterladen.
2. Im geklonten Ordner (mit `.git`) in der CMD **`git pull origin main`** ausführen.
3. Im Godot Project Manager `project.godot` öffnen und mit **F5** starten.

### Option B: Vorgefertigter Windows-64-Bit-Build (GitHub Actions)
- Unter **GitHub → Actions → Godot CI & Windows Export** steht nach dem grünen Lauf **`50720896817`** das Artifact `Umbrakar-Hollow-Win64` zum Herunterladen bereit (entpacken und `Umbrakar-Hollow.exe` starten).
- **Woran du den richtigen Build erkennst:** Oben rechts steht **`Umbrakar: Hollow · v0.7.0`** (im Hauptmenü inkl. **`Phase 3.8 · Bugfix, Höhlen & Grafik-Politur`** und Commit-SHA `dd6fd89`), unten im Hinweisband steht **`F10 Wetter`**.

---

## Automatisierte Tests (CLI)
```bash
godot4 --headless --path . --script res://tests/run_tests.gd
```
