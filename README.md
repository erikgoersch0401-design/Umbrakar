# Umbrakar: Hollow

**Open-World-Survival-Sandbox in Godot 4 Standard — prozedurale Welt im Code (kein Welteditor zuerst).**

- **Engine:** Godot `4.8-stable` Standard (GDScript, `Forward+`)
- **Farbcode:** Blauer Umbrakar-Stil
- **Strukturierter Langzeit-Plan:** [`docs/MASTERPLAN.md`](docs/MASTERPLAN.md)
- **Projektregeln:** [`GEMINI.md`](GEMINI.md)
- **Abschlussberichte (blauer Stil):** [`Umbrakar-Bericht-Biome-Flugmodus-v08-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Biome-Flugmodus-v08-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-v06-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-v06-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-3-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Phase-3-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-2-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-2-2026-12-20.pdf) · [`Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf)
- **Grafik-Ziel-Referenzen (13 Mockups + Index + Ist-PNGs):** [`docs/grafik-referenzen/`](docs/grafik-referenzen/) · Google Drive: `Umbrakar/Grafik-Referenzen` (`v0.8.0` Biom-PNGs `01..04` + `v0.7.0` `01..06`) & `Umbrakar/Referenzen/` (13 Ziel-Mockups, `v0.4/0.5/0.6`-Verlauf & Spielfigur-Vorlage)
- **Phase-3-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-3-Weltregeln.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-3-Weltregeln.pdf) · [`Phase-3-Gigant-Berg-Debug-Mockup.png`](docs/mockups/Phase-3-Gigant-Berg-Debug-Mockup.png) · [`Phase-3-Flut-Ebbe-Mockup.png`](docs/mockups/Phase-3-Flut-Ebbe-Mockup.png)
- **Phase-2-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-2-Weltkern.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-2-Weltkern.pdf) · [`Phase-2-Weltkern-Tag-Mockup.png`](docs/mockups/Phase-2-Weltkern-Tag-Mockup.png) · [`Phase-2-Weltkern-Nacht-Pause-Mockup.png`](docs/mockups/Phase-2-Weltkern-Nacht-Pause-Mockup.png)
- **Original-Plan & Hauptmenü-Mockup:** [`docs/Umbrakar-Prompt-Plan-20-Dezember.pdf`](docs/Umbrakar-Prompt-Plan-20-Dezember.pdf) · [`docs/Umbrakar-Hollow-Mockup.png`](docs/Umbrakar-Hollow-Mockup.png)

---

## Aktueller Stand (Ehrliche Übersicht — 21.12.2026, 05:12 Uhr MEZ)

| Phase | Bereich | Status | Hinweis |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Vorbereitung, Projekttrennung & Godot-4-Setup | **Erledigt & abgenommen** | Eigenes Projekt & Repo (`main`), Drive-Ordner `Umbrakar`, Godot `4.8-stable`, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl, Schwierigkeit & Persistenz | **Erledigt & abgenommen** | Blau/Grau gemäß Mockup, 4-Bögen-Logo, `user://worlds.json` & `user://settings.json`, Win64-CI `50687670001` |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, 3D-Chunks, Delta-Speicherung) | **Erledigt & abgenommen** | Erik bestätigt: „passt welt lädt und übernimmt änderungen“. `v0.2.0` (`19d1dcf`), 101/101 Tests grün, Win64-CI `50693578774` |
| **Phase 3** | Weltregeln vertiefen & Performance (`v0.3.0`) | **Erledigt (abgelöst durch 3.5)** | Commit `d396aa7`, 126/126 Tests grün, CI `50698633221` |
| **Phase 3.5** | Hollow-Weltkern (`v0.4.0`) — weg vom Minecraft-Look | **Erledigt (erweitert durch 3.6)** | Commit `8a1a6df`, 139/139 Tests grün, Win64-CI `50704550909` |
| **Phase 3.6** | Grafik-Rework (`v0.5.0`) — Code-Noise, 9 Bäume, 9 Steine, Wetter | **Erledigt (abgelöst durch 3.7)** | Commit `9ef33e1`, 171/171 Tests grün, Win64-CI `50709927617` |
| **Phase 3.7** | Real-PBR & Alpha-Foliage (`v0.6.0`) — Poly Haven 1K CC0, 2-Surface-Bäume | **Erledigt (erweitert durch 3.8)** | Commit `3075626`, 180/180 Tests grün, Win64-CI `50714235534` |
| **Phase 3.8** | Bugfix, Höhlen & Grafik-Politur (`v0.7.0`) — Seed `344220139` | **Erledigt (erweitert durch 3.9)** | Commit `dd6fd89`, 187/187 Tests grün, 6 Ist-PNGs, CI `50720896817` |
| **Phase 3.9** | **Biome, 14 Bäume, Verrottung, 320 Gesteine, Flugmodus & Kollisions-Fix (`v0.8.0`)** | **Fertig — bereit zum GPU-Test** | Commit **`7c46bcd`**, **291/291 Tests grün**, 4 neue Biom-PNGs in Drive, Win64-CI **`50726085085`** **GRÜN**, `git pull` FF-Test grün, Bericht `Umbrakar-Bericht-Biome-Flugmodus-v08-2026-12-21.pdf` |
| **Phase 4–6** | Normale Mobs, 10-HP-Survival, unzerstörbarer Block, Events, Vorgrath | **Offen (Nest-Regel vorbereitet)** | Erst nach deinem Windows-Test zu `v0.8.0` und Vorab-Mockup für Phase 4 |
| **Zukunft** | Online/Multiplayer (`Spiel hosten` & 24/7-Server), RPG, Erdbeben, `Neon` | **Backlog** | Erst nach Vorgrath |

### Was läuft · Was nur Oberfläche ist · Was offen bleibt
- **Läuft (verifiziert in `v0.8.0`):**
  - **Kollisions-, Anti-Stuck- & UI-Fixes:** `ConcavePolygonShape3D.backface_collision = true` an allen 3 Terrain-Kollisionsstellen (kein Fallen mehr durch konkave Höhlenwände), strenge 3-Punkt-Prüfung (`Füße / Brust / Kopf`) gegen falsches Teleportieren beim Krabbeln, automatische Rettung verschütteter Alt-Spielstände beim Laden (`_ensure_safe_spawn_position()`), Startpunkt garantiert `>= 22 m` vom Hollow-Eingang in offener Luft, **`F4`** + Pause-Button „Zur Oberfläche / Startpunkt (F4)“ sowie **ausgeblendete Inventarliste (`HotbarPanel.visible = false`)**.
  - **Flugmodus & Blaue Konsole:** **`F2`** kollisionsfreier 3D-Flug (`WASD`, `Space`, `Strg/C`, `Shift` `2,4×`), **`F1`** `DevConsole` (`help`, `fly`, `speed`, `spawn`, `tp`, `biome`, `time`, `weather`, `rocks`, `trees`, `decay`, `chop`, `vorgrath`).
  - **10 Biome (inkl. 4 spiel-exklusiv):** Naturstrand, Wiesen & Hochland, **Fichtenwald**, **Buchenwald**, Gebirge, Gigant-Berg, **Glimmer-Hain** (ausschließlich leuchtende Glaspflanzen & `glass_lotus`), **Futuro-Sektor** (scharfkantige Graphit-Monolithen & Cyan-Raster), **Kristallstrand** (heller VIP-Quarzsand, Strand-Kristalle & `crystal_blossom`), **Ascheforst** (nur verkohlte Bäume, Aschehaufen, Glutrisse, seltene tote Rosen + neues Wetter **`Aschenregen`**).
  - **14 benannte Baumarten + Umsturz & 6-Stufen-Verrottung:** Fichte, Tanne, Kiefer, Lärche, Zeder, **Buche**, Eiche, Birke, Ahorn, Esche, Erle, Weide, Linde, Kastanie (+ `dead_tree`, `sapling`, `bush` & 4 Biom-Strukturen = 21 gesamt); `LMB` auf Stamm oder `chop` löst Scharnier-Umsturz (`0° → 88°`) + 6 Verrottungsstufen je Baumtyp aus (Zeitraffer: `decay <faktor>`).
  - **8 benannte Blumen & 320 Biom-Gesteine:** Gänseblümchen, Rose, Abgestorbene Rose, Glockenblume, Löwenzahn, Lavendel, Mohnblume, Kristallblüte; **8 × 40 = 320** eindeutig benannte Gesteine GPU-instanziert über 10 Archetypen (`use_colors` + `use_custom_data`, weiße Vertex-Farben, abgestimmte Biom-Paletten).
  - **Vorgraths Nest (Read-only Vorbereitung für Phase 6):** Deterministische O(1)-Regel `TerrainGenerator.is_vorgrath_nest_chunk(cx, cz)` — biom-übergreifender Sonder-Ort, `5 %` Chance je `70×70`-Chunk-Sektor, strikter Sperrkreis `>= 70 Chunks (1.120 m)` (im 13×13-Sektor-Test: 8 Nester, min. Abstand `98` Chunks).
- **Bewusst nur Oberfläche / Planung:** `Spiel hosten`, `Server` (Zukunft nach Vorgrath) sowie aktiver Vorgrath-Bosskampf / normale Mobs / Live-Events (Phase 4–6).
- **Noch offen / ehrlich benannt:**
  - **Echter Windows-RTX-3080-Forward+-Test:** Die 4 Biom-Screenshots wurden unter CPU-`llvmpipe` (OpenGL-Fallback) gerendert. Echte `Forward+`-FPS (insbesondere `Futuro-Sektor`), Beleuchtung und Steilhang-Übergänge bitte lokal auf der RTX 3080 prüfen.
  - **Steilhang-Feinschliff:** An sehr steilen Biom-Kanten stehen einzelne flache Felsplatten (`slab_flat`) leicht über.
  - **3D-Spielfigur (`Umbrakar_Spielfigur_Meshy_21-12-2026.glb`):** In Drive geprüft (`1,90 m`, starke T-Pose & PBR), aber noch Roh-Mesh (`112,3 MB` / `2,03 Mio.` Dreiecke, über GitHubs `100-MB`-Limit) ohne Skelett/Animationen (`Skins: 0`, `Animations: 0`). Vor Einbau erst Quad-Remesh (`~30–35k Faces`) + Humanoid-Auto-Rig (Meshy/Mixamo/AccuRIG).

---

## Starten auf Windows

### Option A: Direkt in Godot 4.8 Standard öffnen
1. **Godot 4.8 Standard** (nicht .NET/Mono) von [godotengine.org](https://godotengine.org) bzw. GitHub `godotengine/godot` (`4.8-stable`) herunterladen.
2. Im geklonten Ordner (mit `.git`) in der CMD **`git pull origin main`** ausführen.
3. Im Godot Project Manager `project.godot` öffnen und mit **F5** starten.

### Option B: Vorgefertigter Windows-64-Bit-Build (GitHub Actions)
- Unter **GitHub → Actions → Godot CI & Windows Export** steht nach dem grünen Lauf **`50726085085`** das Artifact `Umbrakar-Hollow-Win64` zum Herunterladen bereit (entpacken und `Umbrakar-Hollow.exe` starten).
- **Woran du den richtigen Build erkennst:** Oben rechts steht **`Umbrakar: Hollow · v0.8.0`** (im Hauptmenü inkl. **`Phase 3.9 · Biome, 14 Bäume, Verrottung, 320 Gesteine & Flugmodus`** und Commit-SHA `7c46bcd`). Unten ist **keine Inventarliste** mehr sichtbar; stattdessen stehen **`F1 Konsole · F2 Flug · F4 Befreien`**.

---

## Automatisierte Tests (CLI)
```bash
godot4 --headless --path . --script res://tests/run_tests.gd
```
