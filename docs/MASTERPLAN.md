# Umbrakar: Hollow — Strukturierter Masterplan

**Stand:** 21.12.2026, 04:26 Uhr (MEZ / Europe/Berlin) · **Farbcode:** Blauer Umbrakar-Stil · **Engine:** Godot 4.8 Standard (GDScript)  
**Grundprinzip:** Prozedurale Welt im Code (Seed + Noise + Threaded Chunks + Delta-Speicherung) — **kein Welteditor zuerst**.  
**Fokus (Erik, 20.12.2026):** **Singleplayer zuerst** — Online/Multiplayer folgt in Zukunft nach Vorgrath.

---

## 1. Leitprinzipien & Zielarchitektur

1. **Strikte Projekttrennung:** Eigenständiges Projekt, eigenes Repository (`erikgoersch0401-design/Umbrakar`), eigener Google-Drive-Ordner (`Umbrakar`).
2. **Code-first Weltgenerierung:** Die Regeln (Seed, Biome, Höhen, Wälder, Berge, Wasser, Sonder-Chunks, Gezeiten) liegen im Code. Gleicher Seed + gleiche Regeln = reproduzierbar identische Welt.
3. **Festgelegte Voxel-Architektur (Entscheidung #2):** Blockgröße `1,0 m`; Chunks `16 × 256 × 16` (intern `16 × 16 × 16` Sub-Chunks für hohe Gigant-Berge & flüssiges `WorkerThreadPool`-Meshing). Performance-Stufen: `Mittel` = 6, `Hoch` = 10, `Ultra` = 14 Chunks (seit Ruckel-Fix Phase 3.5).
4. **Delta-Speicherung:** Aus dem Seed generierte Chunks werden nicht voll abgespeichert; gespeichert werden nur Spieleränderungen (abgebaute/gesetzte Blöcke, platzierte Objekte, Chunk-Bebauungsmarker für Vorgrath).
5. **Modulare Multi-Welt-Struktur:** Gemeinsamer Kern `Umbrakar`; jede Welt/jeder Teil ist ein eigenes Modul mit Untertitel, Biom-Profil und genau einem Superboss (Startteil: **`Hollow`** mit Superboss **Vorgrath**; spätere Teile z. B. **`Neon`**).
6. **Vorschau- & Ehrlichkeitspflicht:** Vor jedem großen Schritt erfolgt eine Vorschau / ein Mockup für Erik. Jede Phase endet mit einem real getesteten Stand und einer ehrlichen Abgrenzung (*Was läuft / Was nur Oberfläche ist / Was fehlt*).

---

## 2. Aktualisierter Phasenplan (Singleplayer-Fokus)

| Phase | Titel | Status | Vorab-Mockup | Kern-Abnahme |
| :--- | :--- | :--- | :--- | :--- |
| **Phase 0** | Fundament, Trennung & Godot-4-Setup | **Erledigt & abgenommen** | Hauptmenü-Mockup | Eigenes Repo + Drive, Godot 4.8 Standard, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl & Persistenz | **Erledigt & abgenommen** | `docs/Umbrakar-Hollow-Mockup.png` | Blau/Grau-Menü, 4-Bögen-Logo, Welten-Liste persistent, Events-Schalter, 53/53 Tests, Win64-Build |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, Code) | **Erledigt & abgenommen** | `docs/mockups/Phase-2-Weltkern-Tag-Mockup.png` & `Nacht-Pause-Mockup.png` | Erik: „passt welt lädt und übernimmt änderungen“ (20.12.2026) · 101/101 Tests grün, Win64-CI `50693578774` (`19d1dcf`) |
| **Phase 3** | Weltregeln vertiefen & Performance | **Erledigt (abgelöst durch 3.5)** | `docs/mockups/Phase-3-Gigant-Berg-Debug-Mockup.png` & `Phase-3-Flut-Ebbe-Mockup.png` | `v0.3.0` (`d396aa7`) · 126/126 Tests grün, Win64-CI `50698633221` |
| **Phase 3.5** | Hollow-Weltkern (`v0.4.0`) — weg vom Minecraft-Look | **Erledigt (erweitert durch 3.6)** | `umbrakar_hollow_overworld_v2` / `cavern_v2` | `8a1a6df` · 139/139 Tests grün, Win64-CI `50704550909` |
| **Phase 3.6** | Grafik-Rework (`v0.5.0`) — Code-Noise, 9 Bäume, 9 Steine, Wetter | **Erledigt (abgelöst durch 3.7)** | 13 Ziel-Mockups in `docs/grafik-referenzen/` & Drive | `9ef33e1` · 171/171 Tests grün, Win64-CI `50709927617` |
| **Phase 3.7** | Real-PBR & Alpha-Foliage (`v0.6.0`) — Poly Haven 1K CC0, 2-Surface-Bäume | **Erledigt (erweitert durch 3.8)** | 13 Ziel-Mockups + `v0.4/0.5/0.6` Ist-PNGs in Drive | `3075626` · 180/180 Tests grün, Win64-CI `50714235534` |
| **Phase 3.8** | **Bugfix, Höhlen & Grafik-Politur (`v0.7.0`) — Video-Ist-Abgleich Seed `344220139`** | **Fertig — bereit zum GPU-Test** | Referenzvideo `ref_video.mp4` + 13 Ziel-Mockups + 6 neue `v0.7.0`-Ist-PNGs in Drive | **`dd6fd89`** · **187/187 Tests grün**, Bericht `Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf`, Win64-CI **`50720896817`** **GRÜN** |
| **Phase 4** | Normale Mobs, Survival & unzerstörbarer Block | **Nächster Schritt** | **Pflicht vor Start:** 10-HP-HUD, Ressourcen & Mob-Vorschau | 10 Spieler-Leben ohne Auto-Regen (auch `Sanft`!), normale Mobs & Kampf, Ressourcen, unzerstörbarer Block blockt Spieler-Abbau |
| **Phase 5** | Unangekündigte Events & Mob-Bossfights *(vorgezogen)* | Geplant | **Pflicht vor Start:** Event-Atmosphäre & Boss-Konzept | Unangekündigte Events/Bossfights (Souls-Stil) aktiv; bei deaktiviertem Schalter in Einstellungen 100 % aus |
| **Phase 6** | Superboss Vorgrath (`Hollow`-Finale) *(vorgezogen)* | Geplant | **Pflicht vor Start:** Vorgrath-Visual, Ausbruch & Nest | ~30.000 HP vs. 10 HP, keine Regeneration, ~40-Min-Graben, meidet bebaute Chunks, durchbricht unzerstörbaren Block, Jagd/Rückzug (je 100 Schaden)/Nest, steigende Aggression |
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

### Phase 3.5 bis 3.8 — Organische Hollow-Welt, Real-PBR & Video-Bugfix (`v0.4.0` → `v0.7.0`)
- **Phase 3.5 (`v0.4.0` / `8a1a6df`):** Surface Nets ohne Block-Look, 3D-Hollow-Höhlen, `Ultra = 14 Chunks` Ruckel-Fix.
- **Phase 3.6 (`v0.5.0` / `9ef33e1`):** 13 Ziel-Mockups + Index, 9 Baum-/Buscharten, 9 Steinarten, `WeatherSystem.gd` (`F10`, 6 Zustände), `GrafikGalerie.tscn`.
- **Phase 3.7 (`v0.6.0` / `3075626`):** 9 CC0-1K-PBR-Textursets von Poly Haven (`6,26 MB`), 9 Alpha-Cutout-Vegetationskarten, 2-Surface-Bäume, unterteilte Bruch-Steine, `DistantOcean`, SSAO/Glow.
- **Phase 3.8 (`v0.7.0` / `dd6fd89`, CI `50720896817` GRÜN, 21.12.2026):**
  - **Abnahme-Bericht:** `docs/berichte/Umbrakar-Bericht-Grafik-Welt-v07-2026-12-21.pdf` (Drive `Umbrakar`) + 6 neue Ist-PNGs in Drive `Umbrakar/Grafik-Referenzen`.
  - **7 behobene Video-Ursachen (`ref_video.mp4`, Seed `344220139`):** (1) Hollow-Eingang sucht Trockenland (`Y=81.0`) + solide Seeboden-Decke; (2) kein falsches Schwimmen in trockenen Höhlen (`is_in_open_water()`), Anti-Stuck-Depenetration, 52°-Slope-Snap, `ensure_chunk_collision_sync()`; (3) geschlossene Höhlenwände (`cull_disabled`, Newell-Quad-Normale, Nachbar-Delta-Überlappung); (4) `DistantOcean` `!FRONT_FACING` discard, `3200×3200` / `96×96`, `sorting_offset = -200`, `+0.16` m, weiche 18-m-Blende; (5) Wasser-Zell-Skip > `SEA_LEVEL + 2.2`, Wasser-UVs/Tangenten, **matter Unterwasser-Seeboden** (keine grellen Sonnen-Stufenreflexe mehr); (6) überarbeitete Weiden, Tannen-Setzling, Felsen-Mikronormal, Schilf/Gras-Höhenregeln, Ziel-Torus + Staubpartikel; (7) schnelleres Chunk-Streaming (`MAX_COMMITS_PER_FRAME = 3`, `MAX_CONCURRENT_JOBS = 6`, distanzsortierte Queue, `COLLISION_RADIUS = 3`).
  - **Neu:** Prozeduraler Wolken-Himmel (`shaders/hollow_sky.gdshader`) und echter Unterwasser-Nebel (`DayNightCycle.set_underwater`).
  - **Verifiziert:** **187/187 Headless-Tests grün**, `git pull origin main` FF-Test grün, CI **`50720896817`** grün (`Headless Tests` & `Windows 64-Bit Export`).
  - **Spielfigur-Status (geprüft in Drive `Umbrakar/Referenzen/03_Bilderinnerungen/Spielfigur/`):** `Umbrakar_Spielfigur_Meshy_21-12-2026.glb` ist eine saubere `.glb` in T-Pose (`1,90 m`, 3 PBR-Texturen), aber noch Roh-Mesh (`112,3 MB` / `2,03 Mio.` Dreiecke) und ohne Skelett/Animationen (`Skins: 0`, `Animations: 0`). Einbindung erst nach Quad-Remesh (`25.000–40.000 Faces`) + Humanoid-Rigging & Kern-Clips.

### Phase 4 — Normale Mobs, Survival & unzerstörbarer Block
- Exakt `10` Spieler-Leben, keine automatische Regeneration **(auch auf `Sanft`!)**; Schaden, Tod, Respawn, Ressourcen & grundlegendes Inventar.
- Normale Mobs mit biom- und tageszeitabhängigem Spawning.
- Unzerstörbarer Block (`hardness = INF` für Spieler, `breakable_by_supermob = true`) mit seltenen Ressourcen dahinter.

### Phase 5 — Unangekündigte Live-Events & Mob-Bossfights *(Singleplayer)*
- Event-Director im Souls-Stil ohne Ankündigung/Countdown.
- Strikt gekoppelt an `SettingsStore.events_without_warning` (bei `false` 100 % abgeschaltet).

### Phase 6 — Superboss Vorgrath (`Hollow`-Finale, *Singleplayer*)
- Ein Superboss pro Welt (~30.000 Leben vs. 10 Spieler-Leben, keine Regeneration).
- ~40 Minuten Grab-Timer Richtung Spieler; liest `DeltaStorage` und meidet bebaute Chunks; bricht an unbebauter Fläche aus; zerstört den unzerstörbaren Block.
- Phasen: Jagd, Rückzug (nach je `100` Schaden), Nest; zeitlich steigende Aggression.

### Zukunft / Später (nach Vorgrath)
- **Online / Multiplayer:** Zuerst `Spiel hosten` (lokal via `ENetMultiplayerPeer`), später dedizierter 24/7-Server mit Einladungscode.
- **Erdbeben**, **optionale RPG-Elemente** *(erst nach Vorgrath)*, weitere Welten/Teile mit eigenem Untertitel & Superboss (z. B. `Umbrakar: Neon`), ggf. kleiner interner Struktur-Editor.

---

## 4. Alle 5 Entscheidungen — Vollständig festgelegt (20.12.2026)

| # | Thema | Status | Festgelegtes Ergebnis |
| :--- | :--- | :--- | :--- |
| **1** | **Schwierigkeitsstufen** (`Sanft`, `Normal`, `Hart`, `Umbrakar`) | **Festgelegt (Erik: „passt alles“)** | **10 Leben ohne Regeneration auf allen Stufen (auch `Sanft`).** Schadens-/Spawn-Multiplikatoren 0,5× / 1,0× / 1,5× / 2,0× (ab Phase 4). |
| **2** | **Block-/Chunk-Größe & Sichtweite** | **Festgelegt** | `1,0 m` Blöcke, `16 × 256 × 16` (`16³` Sub-Chunks), Stufen `Mittel` 6 / `Hoch` 10 / `Ultra` 14 Chunks (seit Ruckel-Fix Phase 3.5). |
| **3** | **Flut & Ebbe (Zyklus & Warnzeichen)** | **Festgelegt (Erik: „passt alles“)** | `24 Min` Zyklus (versetzt zum `20 Min` Tag/Nacht-Zyklus), Hub `±2 Blöcke` (`Y=62..66`), natürliche Warnzeichen (nasser Uferrand, Schaumkante, Rauschen). |
| **4** | **Online / Server** | **Festgelegt** | Zuerst reiner **Singleplayer** bis einschließlich Vorgrath. Online (`Spiel hosten` & 24/7-Server) erst danach in Zukunft. |
| **5** | **RPG-Elemente** | **Festgelegt** | Bewusst zurückgestellt bis nach Superboss Vorgrath, damit der Sandbox-Survival-Kern sauber rund läuft. |
