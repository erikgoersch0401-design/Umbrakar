# Umbrakar: Hollow

**Open-World-Survival-Sandbox in Godot 4 Standard — prozedurale Welt im Code (kein Welteditor zuerst).**

- **Engine:** Godot `4.8-stable` Standard (GDScript, `Forward+`)
- **Farbcode:** Blauer Umbrakar-Stil
- **Strukturierter Langzeit-Plan:** [`docs/MASTERPLAN.md`](docs/MASTERPLAN.md)
- **Projektregeln:** [`GEMINI.md`](GEMINI.md)
- **Abschlussberichte (blauer Stil):** [`Umbrakar-Bericht-Charakter-Feuerhoehle-v010-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Charakter-Feuerhoehle-v010-2026-12-21.pdf) · [`Umbrakar-Bericht-Hauptmenue-Streaming-v09-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Hauptmenue-Streaming-v09-2026-12-21.pdf) · [`Umbrakar-Bericht-Biome-Flugmodus-v08-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Biome-Flugmodus-v08-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-v06-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-v06-2026-12-21.pdf) · [`Umbrakar-Bericht-Grafik-Welt-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Grafik-Welt-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-3-2026-12-21.pdf`](docs/berichte/Umbrakar-Bericht-Phase-3-2026-12-21.pdf) · [`Umbrakar-Bericht-Phase-2-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-2-2026-12-20.pdf) · [`Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf`](docs/berichte/Umbrakar-Bericht-Phase-0-1-2026-12-20.pdf)
- **Grafik-Ziel-Referenzen (13 Mockups + Index + Ist-PNGs):** [`docs/grafik-referenzen/`](docs/grafik-referenzen/) · Google Drive: `Umbrakar/Grafik-Referenzen` (`v0.10.0` Spielfigur/Feuerhöhle/Menüs/Baum + `v0.9.0` Hauptmenü & Futuro-Netz + `v0.8.0` Biom-PNGs `01..04` + `v0.7.0` `01..06`) & `Umbrakar/Referenzen/` (13 Ziel-Mockups, `v0.4/0.5/0.6`-Verlauf & Spielfigur-Vorlage)
- **Phase-3-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-3-Weltregeln.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-3-Weltregeln.pdf) · [`Phase-3-Gigant-Berg-Debug-Mockup.png`](docs/mockups/Phase-3-Gigant-Berg-Debug-Mockup.png) · [`Phase-3-Flut-Ebbe-Mockup.png`](docs/mockups/Phase-3-Flut-Ebbe-Mockup.png)
- **Phase-2-Vorschau (Mockup vor Code-Start):** [`Umbrakar-Vorschau-Phase-2-Weltkern.pdf`](docs/mockups/Umbrakar-Vorschau-Phase-2-Weltkern.pdf) · [`Phase-2-Weltkern-Tag-Mockup.png`](docs/mockups/Phase-2-Weltkern-Tag-Mockup.png) · [`Phase-2-Weltkern-Nacht-Pause-Mockup.png`](docs/mockups/Phase-2-Weltkern-Nacht-Pause-Mockup.png)
- **Original-Plan & Hauptmenü-Mockup:** [`docs/Umbrakar-Prompt-Plan-20-Dezember.pdf`](docs/Umbrakar-Prompt-Plan-20-Dezember.pdf) · [`docs/Umbrakar-Hollow-Mockup.png`](docs/Umbrakar-Hollow-Mockup.png)

---

## Aktueller Stand (Ehrliche Übersicht — 21.12.2026, 06:56 Uhr MEZ)

> **Aktives Goal (in Arbeit):** Großes Goal — Phase 3 abschließen (`Etappe 0`–**`Etappe 6`** erledigt: **editierbare Haltbarkeits-Tabelle** (`37` Einträge, `Hand`/`Stein`/`Eisen`, alle `>= 2`), mehrstufiger Abbau mit Kerbe/Stumpf/HUD-Fortschritt (`Fichte · Kerbe 3 / 7`), **439/439 Tests grün**, Live-PNG `Umbrakar_Phase3_E6_Abbau-Kerbe-Risse.png`; weiter mit **`Etappe 7` — `v0.11.0`, Nachher-Metriken, CI & Abschlussbericht-PDF**).

| Phase | Bereich | Status | Hinweis |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Vorbereitung, Projekttrennung & Godot-4-Setup | **Erledigt & abgenommen** | Eigenes Projekt & Repo (`main`), Drive-Ordner `Umbrakar`, Godot `4.8-stable`, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl, Schwierigkeit & Persistenz | **Erledigt (abgelöst durch 3.10/3.11)** | `user://worlds.json` & `user://settings.json`, Win64-CI `50687670001` |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, 3D-Chunks, Delta-Speicherung) | **Erledigt & abgenommen** | Erik bestätigt: „passt welt lädt und übernimmt änderungen“. `v0.2.0` (`19d1dcf`), 101/101 Tests grün, Win64-CI `50693578774` |
| **Phase 3** | Weltregeln vertiefen & Performance (`v0.3.0`) | **Erledigt (abgelöst durch 3.5)** | Commit `d396aa7`, 126/126 Tests grün, CI `50698633221` |
| **Phase 3.5** | Hollow-Weltkern (`v0.4.0`) — weg vom Minecraft-Look | **Erledigt (erweitert durch 3.6)** | Commit `8a1a6df`, 139/139 Tests grün, Win64-CI `50704550909` |
| **Phase 3.6** | Grafik-Rework (`v0.5.0`) — Code-Noise, 9 Bäume, 9 Steine, Wetter | **Erledigt (abgelöst durch 3.7)** | Commit `9ef33e1`, 171/171 Tests grün, Win64-CI `50709927617` |
| **Phase 3.7** | Real-PBR & Alpha-Foliage (`v0.6.0`) — Poly Haven 1K CC0, 2-Surface-Bäume | **Erledigt (erweitert durch 3.8)** | Commit `3075626`, 180/180 Tests grün, Win64-CI `50714235534` |
| **Phase 3.8** | Bugfix, Höhlen & Grafik-Politur (`v0.7.0`) — Seed `344220139` | **Erledigt (erweitert durch 3.9)** | Commit `dd6fd89`, 187/187 Tests grün, 6 Ist-PNGs, CI `50720896817` |
| **Phase 3.9** | Biome, 14 Bäume, Verrottung, 320 Gesteine, Flugmodus & Kollisions-Fix (`v0.8.0`) | **Erledigt (erweitert durch 3.10/3.11)** | Commit `7c46bcd`, 291/291 Tests grün, 4 Biom-PNGs, Win64-CI `50726085085` |
| **Phase 3.10** | Neues Hauptmenü, 12+-Chunk-Vorablader, Vorausschau-Streaming & Futuro-Netz (`v0.9.0`) | **Erledigt (erweitert durch 3.11)** | Commit `33b732a`, 311/311 Tests grün, 2 Live-PNGs, Win64-CI `50728666980` |
| **Phase 3.11** | **3D-Spielfigur, Feuerhöhle, Chunk-Cache & Einheitliches Menü (`v0.10.0`)** | **Fertig — bereit zum GPU-Test** | Commit **`f9a99a5`**, **337/337 Tests grün**, 4 neue Live-PNGs in Drive, Win64-CI **`50733159228`** **GRÜN**, `git pull` FF-Test grün, Bericht `Umbrakar-Bericht-Charakter-Feuerhoehle-v010-2026-12-21.pdf` |
| **Phase 4–6** | Normale Mobs, 10-HP-Survival, unzerstörbarer Block, Events, Vorgrath | **Offen (Nest-Regel vorbereitet)** | Erst nach deinem Windows-Test zu `v0.10.0` und Vorab-Mockup für Phase 4 |
| **Zukunft** | Online/Multiplayer (`Spiel hosten` & 24/7-Server), RPG, Erdbeben, `Neon` | **Backlog** | Erst nach Vorgrath |

### Was läuft · Was nur Oberfläche ist · Was offen bleibt
- **Chunk-Größe:** Ein Chunk ist exakt **`16 × 16 m`** breit/lang und **`256 m`** hoch (Blockgröße `1,0 m`, 16 Sub-Chunks à `16 × 16 × 16`).
- **Neu & verifiziert in `v0.10.0` (`Phase 3.11`):**
  - **Dauerhaft integrierte 3D-Spielfigur (`assets/characters/player_umbrakar.glb`):** Eriks Meshy-Modell per Blender von `112,3 MB` / `2,03 Mio.` Dreiecken auf **`1,9 MB` (`26.000` Tris, `1024×1024` PBR, `19 Knochen`, 100 % Vertex-Abdeckung)** optimiert. `PlayerAvatar.gd` senkt beide Arme im Modellraum entspannt aus der T-Pose und animiert Idle, Gehen, Sprint, Sprung und Flug. **Standard: Third-Person**, **`V`** (oder Konsole `cam`) wechselt 3rd/1st-Person.
  - **Geschichteter Untergrund & neue `Feuerhöhle`:** 4-Zonen-Aufbau — Bedrock `Y ≤ 7`, **Feuerhöhle `Y = 8..25`** (Basalt, organisch verzerrte Magma-Risse, pulsierender Lava-Boden, `OmniLight3D`-Glutlichter, warmes Ambient/Fog), **massive 8-m-Fels-Trennschicht `Y = 26..33`**, obere Hollow-Höhlen `Y = 34..min(sy-8, 54)`. **+40 Vulkangesteine (`360 = 9 × 40` gesamt)**, erreichbar per `F1` → `biome feuerhoehle`.
  - **Non-Deleting Chunk-Cache (kein Löschen beim Bewegen):** Entfernte Chunks werden nur unsichtbar gestellt (`node.visible = false` + Kollision frei) und bleiben warm im RAM (`MAX_CACHED_CHUNKS = 900`, `KEEP_VISIBLE_MARGIN = 6`). Fertige Worker-Ergebnisse werden nie verworfen.
  - **Eingabe-/Preload-Fix (`F2`/Bewegung sofort nutzbar) & sanftes Fliegen:** `F1..F10` und `V` in `_input()` verlagert; Preload-Failsafe-Timeout `4,0 s`, Button **`JETZT STARTEN`**, `gui_release_focus()`, Frame-Budget `4500 µs`. Exponentielle Flugbeschleunigung + sanfter FOV-Übergang (`72° → 80°`).
  - **Einheitliches dunkel-nordisches Design in allen Menüs & HUD:** `CreateWorldDialog`, `SettingsDialog`, `ModePreviewDialog`, `WorldPauseMenu`, `WorldHUD` (inkl. `V Kamera` & goldener Kompass), `DevConsole`, `DebugOverlay` und `WorldLoadingOverlay` im Petrol-/Gold-Stil (`#0B121A` / `#C99E54`, `3–4 px` Ecken).
  - **Gefällte Bäume ohne Boden-Clipping:** `FallenTree.gd` tastet den Hang bei `3,5..10 m` ab (`54°..102°`), sodass Stämme sauber **auf** Hängen aufliegen.
- **Weiterhin aktiv aus `v0.9.0` / `v0.8.0`:** Dunkles Hauptmenü mit Lagerfeuer, 12+-Chunk-Vorablader & Vorausschau-Streaming, Futuro-Voronoi-Bodennetz, 10 Oberflächen-Biome, 14 echte Baumarten + 6-Stufen-Verrottung, 8 Blumen, `backface_collision = true`, `F4`-Rettung, ausgeblendete Inventarliste (`HotbarPanel.visible = false`), Vorgrath-Nest-Locator (5 %, 70-Chunks-Sperrkreis).
- **Bewusst nur Oberfläche / Planung:** `SPIEL HOSTEN`, `SERVER BEITRETEN` (Zukunft nach Vorgrath) sowie aktiver Vorgrath-Bosskampf / normale Mobs / Live-Events (Phase 4–6).
- **Noch offen / ehrlich benannt:**
  - **Echter Windows-RTX-3080-Forward+-Test:** Linux-Screenshots liefen per CPU-`llvmpipe` (OpenGL-Fallback). Echte `Forward+`-FPS, Beleuchtung, Ladezeit, Fluggefühl und Tastenreaktion (`WASD`/`F2`/`V`) bitte lokal auf Windows prüfen.
  - **Feinschliff Charakter-Skinning & Animation:** Durch Distance-Skinning (weil `ARMATURE_AUTO` 0 % lieferte) gibt es am angewinkelten Ellenbogen noch leichte Kantigkeit; eigene Blender-Animationen / manuelles Weight-Painting bleiben späterer Feinschliff.
  - **Steilhang-Feinschliff:** An extrem steilen Klippen stehen einzelne flache Felsplatten (`slab_flat`) minimal über.

---

## Starten auf Windows

### Option A: Direkt in Godot 4.8 Standard öffnen
1. **Godot 4.8 Standard** (nicht .NET/Mono) von [godotengine.org](https://godotengine.org) bzw. GitHub `godotengine/godot` (`4.8-stable`) herunterladen.
2. Im geklonten Ordner (mit `.git`) in der CMD **`git pull origin main`** ausführen.
3. Im Godot Project Manager `project.godot` öffnen und mit **F5** starten.

### Option B: Vorgefertigter Windows-64-Bit-Build (GitHub Actions)
- Unter **GitHub → Actions → Godot CI & Windows Export** steht nach dem grünen Lauf **`50733159228`** das Artifact `Umbrakar-Hollow-Win64` zum Herunterladen bereit (entpacken und `Umbrakar-Hollow.exe` starten).
- **Woran du den richtigen Build erkennst:** Unten rechts im Hauptmenü steht **`Umbrakar: Hollow · v0.10.0 · Phase 3.11 · Build f9a99a5 · Godot 4.8`**. Im Spiel startest du sofort in **Third-Person mit deiner echten 3D-Spielfigur** (`V` wechselt Kamera, `F2` sanftes Fliegen, `F1` → `biome feuerhoehle` für die Feuerhöhle, alle Dialoge einheitlich dunkel-nordisch).

---

## Automatisierte Tests (CLI)
```bash
godot4 --headless --path . --script res://tests/run_tests.gd
```
