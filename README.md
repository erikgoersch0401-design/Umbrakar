# Umbrakar: Hollow

**Open-World-Survival-Sandbox in Godot 4 Standard — prozedurale Welt im Code (kein Welteditor zuerst).**

- **Engine:** Godot `4.8-stable` Standard (GDScript, `Forward+`)
- **Farbcode:** Blauer Umbrakar-Stil
- **Strukturierter Langzeit-Plan:** [`docs/MASTERPLAN.md`](docs/MASTERPLAN.md)
- **Projektregeln:** [`GEMINI.md`](GEMINI.md)
- **Abschlussberichte (blauer Stil):** [`Umbrakar-Bericht-Hauptmenue-Streaming-v09-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Hauptmenue-Streaming-v09-2026-12-21.pdf) · [`Umbrakar-Bericht-Biome-Flugmodus-v08-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Biome-Flugmodus-v08-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-v06-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-v06-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-3-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Phase-3-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-2-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-2-2026-12-20.pdf) · [`Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf)
- **Grafik-Ziel-Referenzen (13 Mockups + Index + Ist-PNGs):** [`docs/grafik-referenzen/`](docs/grafik-referenzen/) · Google Drive: `Umbrakar/Grafik-Referenzen` (`v0.9.0` Hauptmenü & Futuro-Netz + `v0.8.0` Biom-PNGs `01..04` + `v0.7.0` `01..06`) & `Umbrakar/Referenzen/` (13 Ziel-Mockups, `v0.4/0.5/0.6`-Verlauf & Spielfigur-Vorlage)
- **Phase-3-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-3-Weltregeln.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-3-Weltregeln.pdf) · [`Phase-3-Gigant-Berg-Debug-Mockup.png`](docs/mockups/Phase-3-Gigant-Berg-Debug-Mockup.png) · [`Phase-3-Flut-Ebbe-Mockup.png`](docs/mockups/Phase-3-Flut-Ebbe-Mockup.png)
- **Phase-2-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-2-Weltkern.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-2-Weltkern.pdf) · [`Phase-2-Weltkern-Tag-Mockup.png`](docs/mockups/Phase-2-Weltkern-Tag-Mockup.png) · [`Phase-2-Weltkern-Nacht-Pause-Mockup.png`](docs/mockups/Phase-2-Weltkern-Nacht-Pause-Mockup.png)
- **Original-Plan & Hauptmenü-Mockup:** [`docs/Umbrakar-Prompt-Plan-20-Dezember.pdf`](docs/Umbrakar-Prompt-Plan-20-Dezember.pdf) · [`docs/Umbrakar-Hollow-Mockup.png`](docs/Umbrakar-Hollow-Mockup.png)

---

## Aktueller Stand (Ehrliche Übersicht — 21.12.2026, 05:34 Uhr MEZ)

| Phase | Bereich | Status | Hinweis |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Vorbereitung, Projekttrennung & Godot-4-Setup | **Erledigt & abgenommen** | Eigenes Projekt & Repo (`main`), Drive-Ordner `Umbrakar`, Godot `4.8-stable`, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl, Schwierigkeit & Persistenz | **Erledigt (abgelöst durch 3.10)** | Blau/Grau gemäß Mockup, `user://worlds.json` & `user://settings.json`, Win64-CI `50687670001` |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, 3D-Chunks, Delta-Speicherung) | **Erledigt & abgenommen** | Erik bestätigt: „passt welt lädt und übernimmt änderungen“. `v0.2.0` (`19d1dcf`), 101/101 Tests grün, Win64-CI `50693578774` |
| **Phase 3** | Weltregeln vertiefen & Performance (`v0.3.0`) | **Erledigt (abgelöst durch 3.5)** | Commit `d396aa7`, 126/126 Tests grün, CI `50698633221` |
| **Phase 3.5** | Hollow-Weltkern (`v0.4.0`) — weg vom Minecraft-Look | **Erledigt (erweitert durch 3.6)** | Commit `8a1a6df`, 139/139 Tests grün, Win64-CI `50704550909` |
| **Phase 3.6** | Grafik-Rework (`v0.5.0`) — Code-Noise, 9 Bäume, 9 Steine, Wetter | **Erledigt (abgelöst durch 3.7)** | Commit `9ef33e1`, 171/171 Tests grün, Win64-CI `50709927617` |
| **Phase 3.7** | Real-PBR & Alpha-Foliage (`v0.6.0`) — Poly Haven 1K CC0, 2-Surface-Bäume | **Erledigt (erweitert durch 3.8)** | Commit `3075626`, 180/180 Tests grün, Win64-CI `50714235534` |
| **Phase 3.8** | Bugfix, Höhlen & Grafik-Politur (`v0.7.0`) — Seed `344220139` | **Erledigt (erweitert durch 3.9)** | Commit `dd6fd89`, 187/187 Tests grün, 6 Ist-PNGs, CI `50720896817` |
| **Phase 3.9** | Biome, 14 Bäume, Verrottung, 320 Gesteine, Flugmodus & Kollisions-Fix (`v0.8.0`) | **Erledigt (erweitert durch 3.10)** | Commit `7c46bcd`, 291/291 Tests grün, 4 Biom-PNGs, Win64-CI `50726085085` |
| **Phase 3.10** | **Neues Hauptmenü, 12+-Chunk-Vorablader, Vorausschau-Streaming & Futuro-Netz (`v0.9.0`)** | **Fertig — bereit zum GPU-Test** | Commit **`33b732a`**, **311/311 Tests grün**, 2 neue Live-PNGs in Drive, Win64-CI **`50728666980`** **GRÜN**, `git pull` FF-Test grün, Bericht `Umbrakar-Bericht-Hauptmenue-Streaming-v09-2026-12-21.pdf` |
| **Phase 4–6** | Normale Mobs, 10-HP-Survival, unzerstörbarer Block, Events, Vorgrath | **Offen (Nest-Regel vorbereitet)** | Erst nach deinem Windows-Test zu `v0.9.0` und Vorab-Mockup für Phase 4 |
| **Zukunft** | Online/Multiplayer (`Spiel hosten` & 24/7-Server), RPG, Erdbeben, `Neon` | **Backlog** | Erst nach Vorgrath |

### Was läuft · Was nur Oberfläche ist · Was offen bleibt
- **Neu & verifiziert in `v0.9.0` (`Phase 3.10`):**
  - **Dunkles nordisches Hauptmenü nach Eriks Referenz:** Generierter Sturm-Küsten-/Lagerfeuer-Hintergrund (`assets/ui/main_menu_backdrop.png`), bandfreie `GradientTexture2D`-Vignetten, Live-Feuerflackern mit 28 aufsteigenden Glutfunken und Meeresnebel (`MainMenuBackground.gd`). Vollhöhen-Sidebar links mit kompaktem 4-Bögen-Wappen & `UMBRAKAR / HOLLOW`, schwebende Karte `WELT & SCHWIERIGKEIT` mit Gold-Akzenten (`NORMAL`, `WELT STARTEN`, `NEUE WELT ERSTELLEN`, `LÖSCHEN`), `MITWIRKENDE`-Dialog und ungekürzte untere Statusleiste (`Vorgrath: ca. 30.000 Leben`).
  - **12+-Chunk-Vorablader & Vorausschau-Streaming:** Paralleler **21-Chunk-Startkern** vor Frame 1 (`>= 12`), interaktiver Ladebildschirm (`WorldLoadingOverlay`) bis **37 Chunks** sowie gerichtetes Vorausschau-Streaming (`+2..+4` Chunks voraus in Bewegungs-/Blickrichtung — **nicht Begrenzung** des Ladebereichs!). `MAX_CONCURRENT_JOBS = 12`, `MAX_COMMITS_PER_FRAME = 6` (`10` im Preload), Sichtweiten `Mittel = 8 / Hoch = 12 / Ultra = 16`.
  - **Futuro-Sektor organisches Voronoi-Netz:** Eckige `fract(wp.x/z)`-Rasterlinien ersetzt durch ein verzerrtes 3×3-`voronoi_web()` ausschließlich auf flachem Boden (`hollow_terrain.gdshader`); `hex_l`-Drahtgitter in `hollow_rock.gdshader` entfernt; Pflanzen bleiben komplett frei von Netzlinien.
- **Weiterhin aktiv aus `v0.8.0`:**
  - **Kollisions-, Anti-Stuck- & UI-Fixes:** `ConcavePolygonShape3D.backface_collision = true` an allen 3 Terrain-Kollisionsstellen, 3-Punkt-Prüfung (`Füße / Brust / Kopf`), Rettung verschütteter Alt-Spielstände (`_ensure_safe_spawn_position()`), Startpunkt `>= 22 m` vom Hollow-Eingang in offener Luft, **`F4`** + Pause-Button, **ausgeblendete Inventarliste (`HotbarPanel.visible = false`)**.
  - **Flugmodus (`F2`) & Blaue Konsole (`F1`):** Kollisionsfreier 3D-Flug + `DevConsole` (`help`, `fly`, `speed`, `spawn`, `tp`, `biome`, `time`, `weather`, `rocks`, `trees`, `decay`, `chop`, `vorgrath`).
  - **10 Biome, 14 Baumarten + 6-Stufen-Verrottung, 8 Blumen, 320 Gesteine & Vorgrath-Nest-Locator:** Alles unverändert aktiv & durch 311/311 Tests abgedeckt.
- **Bewusst nur Oberfläche / Planung:** `SPIEL HOSTEN`, `SERVER BEITRETEN` (Zukunft nach Vorgrath) sowie aktiver Vorgrath-Bosskampf / normale Mobs / Live-Events (Phase 4–6).
- **Noch offen / ehrlich benannt:**
  - **Echter Windows-RTX-3080-Forward+-Test:** Die Linux-VM-Screenshots liefen unter CPU-`llvmpipe` (OpenGL-Fallback, `1.0 FPS` im 3D-Capture). Echte `Forward+`-FPS, Beleuchtung, Ladezeit des 37-Chunk-Vorabladers und Übergänge bitte lokal auf Windows prüfen.
  - **Steilhang-Feinschliff:** An sehr steilen Biom-Kanten stehen einzelne flache Felsplatten (`slab_flat`) minimal über.
  - **3D-Spielfigur (`Umbrakar_Spielfigur_Meshy_21-12-2026.glb`):** In Drive geprüft (`1,90 m`, T-Pose & PBR), aber noch Roh-Mesh (`112,3 MB` / `2,03 Mio.` Dreiecke, über GitHubs `100-MB`-Limit) ohne Skelett/Animationen (`Skins: 0`, `Animations: 0`). Vor Einbau erst Quad-Remesh (`~30–35k Faces`) + Humanoid-Auto-Rig.

---

## Starten auf Windows

### Option A: Direkt in Godot 4.8 Standard öffnen
1. **Godot 4.8 Standard** (nicht .NET/Mono) von [godotengine.org](https://godotengine.org) bzw. GitHub `godotengine/godot` (`4.8-stable`) herunterladen.
2. Im geklonten Ordner (mit `.git`) in der CMD **`git pull origin main`** ausführen.
3. Im Godot Project Manager `project.godot` öffnen und mit **F5** starten.

### Option B: Vorgefertigter Windows-64-Bit-Build (GitHub Actions)
- Unter **GitHub → Actions → Godot CI & Windows Export** steht nach dem grünen Lauf **`50728666980`** das Artifact `Umbrakar-Hollow-Win64` zum Herunterladen bereit (entpacken und `Umbrakar-Hollow.exe` starten).
- **Woran du den richtigen Build erkennst:** Sofort beim Start erscheint das **neue dunkle nordische Hauptmenü** (Sidebar links mit `UMBRAKAR / HOLLOW`, schwebende Karte `WELT & SCHWIERIGKEIT`, animiertes Lagerfeuer rechts) und unten rechts steht **`Umbrakar: Hollow · v0.9.0 · Phase 3.10 · Build 33b732a · Godot 4.8`**. Beim Start lädt der Vorablader erst 21/37 Chunks vor dem ersten Schritt.

---

## Automatisierte Tests (CLI)
```bash
godot4 --headless --path . --script res://tests/run_tests.gd
```
