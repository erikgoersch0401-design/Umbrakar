# Umbrakar: Hollow — Strukturierter Masterplan

**Stand:** 21.12.2026, 14:32 Uhr (MEZ / Europe/Berlin) · **Farbcode:** Blauer Umbrakar-Stil · **Engine:** Godot 4.8 Standard (GDScript)  
**Grundprinzip:** Prozedurale Welt im Code (Seed + Noise + Threaded Chunks + Delta-Speicherung) — **kein Welteditor zuerst**.  
**Fokus (Erik, 20.12.2026):** **Singleplayer zuerst** — Online/Multiplayer folgt in Zukunft nach Vorgrath.

---

## 1. Leitprinzipien & Zielarchitektur

1. **Strikte Projekttrennung:** Eigenständiges Projekt, eigenes Repository (`erikgoersch0401-design/Umbrakar`), eigener Google-Drive-Ordner (`Umbrakar`).
2. **Code-first Weltgenerierung:** Die Regeln (Seed, Biome, Höhen, Wälder, Berge, Wasser, Sonder-Chunks, Gezeiten) liegen im Code. Gleicher Seed + gleiche Regeln = reproduzierbar identische Welt.
3. **Festgelegte Voxel-Architektur (Entscheidung #2, erweitert in v0.9.0–v0.14.0):** Blockgröße `1,0 m`; Chunks `16 × 256 × 16` (intern `16 × 16 × 16` Sub-Chunks für hohe Gigant-Berge & flüssiges `WorkerThreadPool`-Meshing). Performance-Stufen: `Mittel` = 8, `Hoch` = 12, `Ultra` = 16 Chunks + **21 parallele Start-Chunks (25 im Ladebildschirm)**, **Vorausschau-Streaming (`+2..+4` Chunks voraus)** & **Preset-skalierter Non-Deleting LRU-Cache (`220 / 400 / 600`)**.
4. **Delta-Speicherung:** Aus dem Seed generierte Chunks werden nicht voll abgespeichert; gespeichert werden nur Spieleränderungen (abgebaute/gesetzte Blöcke, platzierte Objekte, `world_objects.json`, **`terrain_deltas.json`**, Chunk-Bebauungsmarker für Vorgrath).
5. **Modulare Multi-Welt-Struktur:** Gemeinsamer Kern `Umbrakar`; jede Welt/jeder Teil ist ein eigenes Modul mit Untertitel, Biom-Profil und genau einem Superboss (Startteil: **`Hollow`** mit Superboss **Vorgrath**; spätere Teile z. B. **`Neon`**).
6. **Vorschau- & Ehrlichkeitspflicht:** Vor jedem großen Schritt erfolgt eine Vorschau / ein Mockup für Erik. Jede Phase endet mit einem real getesteten Stand und einer ehrlichen Abgrenzung (*Was läuft / Was nur Oberfläche ist / Was fehlt*). **Jeder Bericht in Git/Drive enthält echte Live-Test-Screenshots (`GEMINI.md`).**

---

## 2. Aktualisierter Phasenplan (Singleplayer-Fokus)

| Phase | Titel | Status | Vorab-Mockup | Kern-Abnahme |
| :--- | :--- | :--- | :--- | :--- |
| **Phase 0** | Fundament, Trennung & Godot-4-Setup | **Erledigt & abgenommen** | Hauptmenü-Mockup | Eigenes Repo + Drive, Godot 4.8 Standard, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl & Persistenz | **Erledigt (abgelöst durch 3.10/3.11)** | `docs/Umbrakar-Hollow-Mockup.png` | `user://worlds.json` & `user://settings.json`, Events-Schalter, 53/53 Tests, Win64-Build |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, Code) | **Erledigt & abgenommen** | `docs/mockups/Phase-2-Weltkern-Tag-Mockup.png` & `Nacht-Pause-Mockup.png` | Erik: „passt welt lädt und übernimmt änderungen“ (20.12.2026) · 101/101 Tests grün, Win64-CI `50693578774` (`19d1dcf`) |
| **Phase 3** | Weltregeln vertiefen & Performance | **Erledigt (abgelöst durch 3.5)** | `docs/mockups/Phase-3-Gigant-Berg-Debug-Mockup.png` & `Phase-3-Flut-Ebbe-Mockup.png` | `v0.3.0` (`d396aa7`) · 126/126 Tests grün, Win64-CI `50698633221` |
| **Phase 3.5** | Hollow-Weltkern (`v0.4.0`) — weg vom Minecraft-Look | **Erledigt (erweitert durch 3.6)** | `umbrakar_hollow_overworld_v2` / `cavern_v2` | `8a1a6df` · 139/139 Tests grün, Win64-CI `50704550909` |
| **Phase 3.6** | Grafik-Rework (`v0.5.0`) — Code-Noise, 9 Bäume, 9 Steine, Wetter | **Erledigt (abgelöst durch 3.7)** | 13 Ziel-Mockups in `docs/grafik-referenzen/` & Drive | `9ef33e1` · 171/171 Tests grün, Win64-CI `50709927617` |
| **Phase 3.7** | Real-PBR & Alpha-Foliage (`v0.6.0`) — Poly Haven 1K CC0, 2-Surface-Bäume | **Erledigt (erweitert durch 3.8)** | 13 Ziel-Mockups + `v0.4/0.5/0.6` Ist-PNGs in Drive | `3075626` · 180/180 Tests grün, Win64-CI `50714235534` |
| **Phase 3.8** | Bugfix, Höhlen & Grafik-Politur (`v0.7.0`) — Seed `344220139` | **Erledigt (erweitert durch 3.9)** | Referenzvideo `ref_video.mp4` + 6 `v0.7.0`-Ist-PNGs | `dd6fd89` · 187/187 Tests grün, Bericht `v07`, Win64-CI `50720896817` |
| **Phase 3.9** | Biome, 14 Bäume, Verrottung, 320 Gesteine, Flugmodus & Kollisions-Fix (`v0.8.0`) | **Erledigt (erweitert durch 3.10/3.11)** | 4 `v0.8.0`-Biom-PNGs in Drive `Grafik-Referenzen` | `7c46bcd` · 291/291 Tests grün, Bericht `v08`, Win64-CI `50726085085` |
| **Phase 3.10** | Neues Hauptmenü, 12+-Chunk-Vorablader, Vorausschau-Streaming & Futuro-Netz (`v0.9.0`) | **Erledigt (erweitert durch 3.11)** | Drive `menu_01.jpg` / `menu_video.mp4` + 2 `v0.9.0`-Ist-PNGs | `33b732a` · 311/311 Tests grün, Bericht `v09`, Win64-CI `50728666980` |
| **Phase 3.11** | 3D-Spielfigur, Feuerhöhle, Chunk-Cache & Einheitliches Menü (`v0.10.0`) | **Erledigt (erweitert durch 3.12)** | 4 `v0.10.0`-Ist-PNGs in Drive `Grafik-Referenzen` | `f9a99a5` · 337/337 Tests grün, Win64-CI `50733159228` GRÜN |
| **Phase 3.12** | Abschluss Phase 3 (`v0.11.0`, Etappe 0–7 + Stale-Cache-Fix `c9882d0`) | **Erledigt (erweitert durch 3.13)** | 8 `E1..E6` Live-PNGs in Drive `Grafik-Referenzen` | `f5af7ea` + `c9882d0` · 439/439 Tests grün, Win64-CI `50770895320` GRÜN |
| **Phase 3.13** | Ergänzung 11:24 Uhr: Blatt-Niveau, Abrundung, Forward+-Licht & Streaming (`v0.12.0`) | **Erledigt (erweitert durch 3.14)** | 3 `1124`-Live-PNGs in Drive `Grafik-Referenzen` / `Baum` / `Felsen` | `805608e` · 447/447 Tests grün, CI `50785837295` |
| **Phase 3.14** | Flüssiges Terraforming & 20 Gelände-Zielreferenzen (`v0.13.0`) | **Erledigt (erweitert durch 3.15)** | 20 Ziel- & 20 Ist-PNGs in `03_Bilderinnerungen/Gelaende` | `1559b75` · 457/457 Tests grün, CI `50796904355` |
| **Phase 3.15** | **Zielreferenzen Step-by-Step-Plan (`v0.14.0`)** | **Teilweise erledigt — bereit zum Windows-Test** | Kontaktbogen `1PG70Sy0guN9I-R65gS-jkhY7UtBjvcDh` + MP4 `1GZjIuuV6grWZdGgtzpxgStevwU_jff6c` | **`16c3114`** · **464/464 Tests grün**, CI **`50811529648`**, DrawCalls **`116` (−34,8 %)**, **15/20 bereit**, Bericht `Umbrakar-Bericht-Zielreferenzen-StepPlan-v014-2026-12-21.pdf` |
| **Phase 4** | Normale Mobs, Survival & unzerstörbarer Block | **Nächster Schritt** | **Pflicht vor Start:** 10-HP-HUD, Ressourcen & Mob-Vorschau | 10 Spieler-Leben ohne Auto-Regen (auch `Sanft`!), normale Mobs & Kampf, Ressourcen, unzerstörbarer Block blockt Spieler-Abbau |
| **Phase 5** | Unangekündigte Events & Mob-Bossfights *(vorgezogen)* | Geplant | **Pflicht vor Start:** Event-Atmosphäre & Boss-Konzept | Unangekündigte Events/Bossfights (Souls-Stil) aktiv; bei deaktiviertem Schalter in Einstellungen 100 % aus |
| **Phase 6** | Superboss Vorgrath (`Hollow`-Finale) *(vorgezogen)* | Geplant *(Nest-Regel vorbereitet)* | **Pflicht vor Start:** Vorgrath-Visual, Ausbruch & Nest | ~30.000 HP vs. 10 HP, keine Regeneration, ~40-Min-Graben, meidet bebaute Chunks, durchbricht unzerstörbaren Block, Jagd/Rückzug (je 100 Schaden)/Nest, steigende Aggression, biom-übergreifendes Nest (5 % / 70-Chunks-Sperrkreis) |
| **Zukunft / Später** | Online/Multiplayer & Post-Hollow | Backlog | Je Feature | **Multiplayer** (`Spiel hosten` lokal + 24/7-Server mit Einladungen), Erdbeben, optionale **RPG-Elemente** *(erst nach Vorgrath)*, weitere Welten (z. B. `Neon`), ggf. interner Struktur-Editor |

---

## 3. Detaillierte Arbeitspakete je Phase

### Phase 0 & 1 — Abgeschlossen & von Erik abgenommen (`passt`, 20.12.2026)
- Eigenes Projekt, Repo `erikgoersch0401-design/Umbrakar`, Google-Drive-Ordner `Umbrakar`.
- Godot `4.8-stable` Standard, Hauptmenü in Blau/Grau mit 4-Bögen-Logo, `user://worlds.json` & `user://settings.json`, Events-Schalter, 53/53 Headless-Tests grün, Windows-64-Bit-Build über GitHub Actions (`Umbrakar-Hollow-Win64`).

### Phase 2 — Prozeduraler Weltkern — Abgeschlossen & von Erik abgenommen (20.12.2026, `v0.2.0` / `19d1dcf`)
- **Abnahme:** Erik bestätigt auf Windows: „passt welt lädt und übernimmt änderungen“.
- **Abnahme-Bericht:** `docs/berichte/Umbrakar-Bericht-Phase-2-2026-12-20.pdf`
- **Vorab-Vorschau (von Erik freigegeben):** `docs/mockups/Phase-2-Weltkern-Tag-Mockup.png` & `Nacht-Pause-Mockup.png`
- **Real umgesetzte Module:** `BlockRegistry.gd`, `BlockAtlas.gd`, `WorldSeed.gd`, `TerrainGenerator.gd`, `DeltaStorage.gd`, `ChunkMesher.gd`, `ChunkManager.gd`, `DayNightCycle.gd`, `PlayerController.gd`, `WorldHUD.tscn`, `WorldPauseMenu.tscn`, `WorldScene.tscn`.

### Phase 3 — Weltregeln vertiefen & Performance — Fertig (`v0.3.0` / `d396aa7`, CI `50698633221`)
- **Abnahme-Bericht:** `docs/berichte/Umbrakar-Bericht-Phase-3-2026-12-21.pdf`
- **Module:** `GigantMountain.gd` (Gipfel `Y=215..238`), `TideCycle.gd` (`24 Min`, `±2 Blöcke`, `Y=62..66`), `DebugOverlay.gd` (`F3`, `Kein Editor`).

### Phase 3.5 bis 3.11 — Organische Hollow-Welt, Real-PBR, Biome, Hauptmenü, 3D-Figur & Feuerhöhle (`v0.4.0` → `v0.10.0`)
- **Phase 3.5 (`v0.4.0` / `8a1a6df`):** Surface Nets ohne Block-Look, 3D-Hollow-Höhlen, `Ultra = 14 Chunks` Ruckel-Fix.
- **Phase 3.6 (`v0.5.0` / `9ef33e1`):** 13 Ziel-Mockups + Index, 9 Baum-/Buscharten, 9 Steinarten, `WeatherSystem.gd` (`F10`, 6 Zustände), `GrafikGalerie.tscn`.
- **Phase 3.7 (`v0.6.0` / `3075626`):** 9 CC0-1K-PBR-Textursets von Poly Haven (`6,26 MB`), 9 Alpha-Cutout-Vegetationskarten, 2-Surface-Bäume, unterteilte Bruch-Steine, `DistantOcean`, SSAO/Glow.
- **Phase 3.8 (`v0.7.0` / `dd6fd89`, CI `50720896817` GRÜN, 21.12.2026):** 7 Video-Bugfixes (`ref_video.mp4`, Seed `344220139`), Wolken-Himmel (`hollow_sky.gdshader`), Unterwasser-Nebel, 187/187 Tests, 6 Ist-PNGs, Bericht `Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf`.
- **Phase 3.9 (`v0.8.0` / `7c46bcd`, CI `50726085085` GRÜN, 21.12.2026):** 10 Biome (inkl. `Glimmer-Hain`, `Futuro-Sektor`, `Kristallstrand`, `Ascheforst`), 14 benannte Baumarten + 6-Stufen-Verrottung, 8 Blumen, 320 Biom-Gesteine, Flugmodus (`F2`), Konsole (`F1`), `backface_collision = true`, `F4`-Rettung, Vorgrath-Nest-Locator (5 %, 70-Chunks-Sperrkreis), 291/291 Tests.
- **Phase 3.10 (`v0.9.0` / `33b732a`, CI `50728666980` GRÜN, 21.12.2026):** Dunkles nordisches Hauptmenü (`MainMenu.tscn` + `MainMenuBackground.gd` mit Lagerfeuer/Funken), 21/37-Chunk-Vorablader, Vorausschau-Streaming (`+2..+4` Chunks voraus), organisches `voronoi_web()` im Futuro-Sektor, 311/311 Tests.
- **Phase 3.11 (`v0.10.0` / `f9a99a5`, CI `50733159228` GRÜN, 21.12.2026):**
  - **Abnahme-Bericht:** `docs/berichte/Umbrakar-Bericht-Charakter-Feuerhoehle-v010-2026-12-21.pdf` (Drive `Umbrakar`) + 4 neue Live-PNGs in Drive `Umbrakar/Grafik-Referenzen` (`01_Spielfigur-3rdPerson`, `02_Feuerhoehle`, `03_Einheitliche-Menues`, `04_Gefaellter-Baum-Hang`).
  - **Dauerhaft integrierte 3D-Spielfigur (`assets/characters/player_umbrakar.glb`):** Eriks Meshy-Modell per Blender auf **`1,9 MB` / `26.000` Tris / `1024×1024` PBR / `19` Knochen** optimiert (100 % Vertex-Abdeckung). `PlayerAvatar.gd` animiert Idle/Gehen/Sprint/Sprung/Flug mit modellraum-korrigierter Armsenkung (keine T-Pose!). Third-Person-Standard + **`V`** / Konsole `cam`.
  - **Geschichteter Untergrund & neue `Feuerhöhle`:** Bedrock `Y ≤ 7`, **Feuerhöhle `Y = 8..25`** (Basalt, organisch verzerrte Magma-Risse, pulsierender Lava-Boden, `OmniLight3D`, warmes Ambient/Fog), **massive 8-m-Fels-Trennschicht `Y = 26..33`**, obere Hollow-Höhlen `Y = 34..min(sy-8, 54)`. **`360` Gesteine (`9 × 40` inkl. `feuerhoehle`)**, Konsole `biome feuerhoehle`.
  - **Non-Deleting LRU Chunk-Cache:** `ChunkManager.gd` blendet entfernte Chunks nur aus (`node.visible = false`), statt sie zu löschen (`MAX_CACHED_CHUNKS = 900`, `KEEP_VISIBLE_MARGIN = 6`, `evicted = 0` im Test).
  - **Eingabe-/Preload-Fix & sanftes Fliegen:** `F1..F10` / `V` in `_input()`, Preload-Failsafe `4,0 s`, `JETZT STARTEN`-Button, `gui_release_focus()`, Frame-Budget `4500 µs`; exponentielle Flugglättung + FOV `72° → 80°`.
  - **Einheitliches Design in allen Menüs & HUD:** `CreateWorldDialog`, `SettingsDialog`, `ModePreviewDialog`, `WorldPauseMenu`, `WorldHUD`, `DevConsole`, `DebugOverlay`, `WorldLoadingOverlay` im Petrol-/Gold-Stil (`#0B121A` / `#C99E54`).
  - **Gefällte Bäume am Hang:** `FallenTree.gd` tastet bei `3,5..10 m` ab (`54°..102°`), kein Boden-Clipping am Berg.
  - **Verifiziert:** **337/337 Headless-Tests grün**, `git pull origin main` FF-Test grün, CI **`50733159228`** grün (`Headless Tests` 35s & `Windows 64-Bit Export` 1m43s).
  - **Offen (ehrlich):** Echter Windows-RTX-3080-Forward+-Test, Feinschliff Distance-Skinning am Ellenbogen / eigene Blender-Clips, Steilhang-Felsplatten.

### Phase 4 — Normale Mobs, Survival & unzerstörbarer Block
- Exakt `10` Spieler-Leben, keine automatische Regeneration **(auch auf `Sanft`!)**; Schaden, Tod, Respawn, Ressourcen & grundlegendes Inventar.
- Normale Mobs mit biom- und tageszeitabhängigem Spawning.
- Unzerstörbarer Block (`hardness = INF` für Spieler, `breakable_by_supermob = true`) mit seltenen Ressourcen dahinter.

### Phase 5 — Unangekündigte Live-Events & Mob-Bossfights *(Singleplayer)*
- Event-Director im Souls-Stil ohne Ankündigung/Countdown.
- Strikt gekoppelt an `SettingsStore.events_without_warning` (bei `false` 100 % abgeschaltet).

### Phase 6 — Superboss Vorgrath (`Hollow`-Finale, *Singleplayer*)
- Ein Superboss pro Welt: Riesenwurm **Vorgrath** (~`30.000` Leben vs. `10` Spieler-Leben, **keine Regeneration**).
- ~`40` Minuten Grab-Timer Richtung Spieler; liest `DeltaStorage` und **meidet bebaute Chunks**; bricht an unbebauter Fläche aus; durchbricht den **unzerstörbaren Block** (dahinter seltene Ressourcen).
- Kampfphasen: **Jagd**, **Rückzug (nach je `100` Schaden)** und **Nest**; zeitlich **steigende Aggression**.
- **Biom-übergreifender Sonder-Ort „Vorgraths Nest“ (Eriks Erweiterung, 21.12.2026):** Kann in mehreren Biomen spawnen; `5 %` Chance je `70×70`-Chunk-Sektor, strikter **Sperrkreis von `70 Chunks` (`1.120 m`)** ohne zweites Nest. Read-only Locator bereits in `v0.8.0`; aktiver Bosskampf folgt erst nach normalen Mobs & Vorab-Mockup.

### Zukunft / Später (nach Vorgrath)
- **Online / Multiplayer:** Zuerst `Spiel hosten` (lokal via `ENetMultiplayerPeer`), später dedizierter 24/7-Server mit Einladungscode.
- **Erdbeben**, **optionale RPG-Elemente** *(erst nach Vorgrath)*, weitere Welten/Teile mit eigenem Untertitel & Superboss (z. B. `Umbrakar: Neon`), ggf. kleiner interner Struktur-Editor.

---

## 4. Alle 5 Entscheidungen — Vollständig festgelegt (20.12.2026)

| # | Thema | Status | Festgelegtes Ergebnis |
| :--- | :--- | :--- | :--- |
| **1** | **Schwierigkeitsstufen** (`Sanft`, `Normal`, `Hart`, `Umbrakar`) | **Festgelegt (Erik: „passt alles“)** | **10 Leben ohne Regeneration auf allen Stufen (auch `Sanft`).** Schadens-/Spawn-Multiplikatoren 0,5× / 1,0× / 1,5× / 2,0× (ab Phase 4). |
| **2** | **Block-/Chunk-Größe & Sichtweite** | **Festgelegt (erweitert v0.9.0)** | `1,0 m` Blöcke, `16 × 256 × 16` (`16³` Sub-Chunks), Stufen `Mittel` 8 / `Hoch` 12 / `Ultra` 16 Chunks, 21/37 Vorablader & Vorausschau-Streaming. |
| **3** | **Flut & Ebbe (Zyklus & Warnzeichen)** | **Festgelegt (Erik: „passt alles“)** | `24 Min` Zyklus (versetzt zum `20 Min` Tag/Nacht-Zyklus), Hub `±2 Blöcke` (`Y=62..66`), natürliche Warnzeichen (nasser Uferrand, Schaumkante, Rauschen). |
| **4** | **Online / Server** | **Festgelegt** | Zuerst reiner **Singleplayer** bis einschließlich Vorgrath. Online (`Spiel hosten` & 24/7-Server) erst danach in Zukunft. |
| **5** | **RPG-Elemente** | **Festgelegt** | Bewusst zurückgestellt bis nach Superboss Vorgrath, damit der Sandbox-Survival-Kern sauber rund läuft. |
