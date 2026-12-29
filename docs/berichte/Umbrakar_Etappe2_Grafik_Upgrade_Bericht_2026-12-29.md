# Umbrakar: Hollow — Abschlussbericht Etappe 2 (Grafik-Upgrade nach Ziel-Referenzen)

**Datum:** 29.12.2026  
**Projekt:** `erikgoersch0401-design/Umbrakar` (`Umbrakar: Hollow`, Godot `4.8-stable` Standard, GDScript, Forward+, Jolt Physics)  
**Basis-Stand:** `origin/main` (`c1f3c99`, Etappe 1A + 1B)  
**Test-Seed:** `482917305` (Preset `Hoch`, Sichtweite `r=20`)  
**Headless-Testsuite (`tests/run_tests.gd`):** **1.764 bestanden, 0 fehlgeschlagen** (`1.749` Bestandstests + `15` neue Etappe-2-Assertions)  
**PDF-Bericht (Google Drive `Umbrakar`):** `Umbrakar-Bericht-Etappe2-Grafik-Upgrade-2026-12-29.pdf` (Drive-ID: `15vPHEk-a_6UE6WBty4LKEg93Sbj9vxLl`)  
**Live-Screenshots (Google Drive):** Ordner `Umbrakar/Grafik_Upgrade_Etappe2_2026-12-29` (Drive-ID: `17nq93wdOjPGyF73_b7q9BnQQzo9MAh0m`)

---

## 1. Zielsetzung & Stil-Leitbild (Etappe 2 von 4)

Ziel von Etappe 2 war die visuelle Aufwertung von Gelände, Wasser, Wäldern, Bodenbewuchs, Felsen, Tag-/Abendlicht und Wetter in Richtung der 13 Ziel-Referenzen (`docs/grafik-referenzen/Umbrakar_Grafik_Ziel_01..13`) und der 7 Berg-Referenzen (`docs/gelaende-referenzen/ziel-berge/Ziel_Berg_01..07`) — mit **Material-Klarheit (Satisfactory)** und **dichter Waldstimmung (The Forest)**, strikt **ohne Block-/Voxel-Look** und bei **vollem Erhalt aller 60-FPS-, Draw-Call-, Shader- und Streaming-Budgets** aus Etappe 1/1B.

---

## 2. Umgesetzte Grafik-Upgrades (4 Teilziele)

### 2.1 Berge, Hänge & Boden-Übergänge (Ziel 01, 07, 08, 12 & Ziel_Berg 01–07)
- **[`GigantMountain.gd`](../../scripts/world/GigantMountain.gd) & [`TerrainGenerator.gd`](../../scripts/world/TerrainGenerator.gd):** Geschärfte alpine Grat-Silhouetten mit Erosionsrinnen und weich gewellten Felsschichten ohne Gipfelkrater bei exakter Bit-Identität zwischen `get_column_info()` und `sample_surface_fast_v4()` (`max_diff = 0,0000 m`). Stabilisierte 56-m-Makro-Gefällerichtung in `sample_river_flow_fast()` für fließende Gewässer.
- **[`DistantTerrain.gd`](../../scripts/world/DistantTerrain.gd):** Kodierung lokaler Relief-Konkavität (Erosionsrinnen vs. Grat-Kämme) in `COLOR.g` für den Fern-Terrain- und Horizont-Shader.
- **[`hollow_terrain.gdshader`](../../shaders/hollow_terrain.gdshader):** Hält strikt `10` Texture-Sampler (`+0`), trennt steile alpine Felsflanken (`alpine_steep`) mit horizontalen Felsbändern und ausgefranster Rinnen-/Simsen-Schneegrenze, rendert eine 3-schichtige Hang-Erde (dunkler Humusrand + Rasen-Überhang -> warmer Ocker-Lehm -> feuchter Fuß) inklusive moosiger Alpenrasen-Terrassen auf unteren Berg-Ausläufern (`< 96 m`) sowie den 3-Zonen-Strandübergang (glänzend-nasser Spülsaum -> trockener Windrippel-Sand -> Erdgürtel -> Gras) und gerichtetes Abend-Alpenglühen + blaue Talschatten.
- **[`hollow_horizon.gdshader`](../../shaders/hollow_horizon.gdshader):** Bleibt `0 discard` und `<= 2` Sampler-Fetches, übernimmt identische alpine Felsbänder, Schneegrenze, gerichtetes Alpenglühen (`u_sun_dir`) und blaue Luftperspektive für den nahtlosen Übergang zu Ring A.

### 2.2 Wasser & Ufer (Ziel 02, 03, 07)
- **[`SmoothChunkMesher.gd`](../../scripts/world/SmoothChunkMesher.gd):** Übergibt die normierte Flussströmung (`sample_river_flow_fast`) im Wasser-Mesh über `COLOR.gba`.
- **[`hollow_water.gdshader`](../../shaders/hollow_water.gdshader):** Beer-Lambert-Tiefenverlauf von transparentem Flachwasser-Türkis (sichtbarer Sand-/Kieselgrund) bis Tiefen-Schieferblau, zwei gegeneinander laufende ruhige Wellenmuster über direkte View-Space-Normalen (`wave_n_w`), nahtlose 2-Phasen-Valve-Flow-Map (`fp0`/`fp1`) ohne Dreieckskanten-Zickzack, ruhiger Fresnel, gerichtetes Sonnenglitzern und organischer Ufer-/Stromschnellenschaum ohne Moiré-Flimmern.
- **[`hollow_water_distant.gdshader`](../../shaders/hollow_water_distant.gdshader):** Bleibt komplett frei von `hint_screen_texture` / `hint_depth_texture`, nutzt aber die physikalische Sichtstrahl-Tiefe `optical_depth = v_depth / view_cos` und identische View-Space-Wellennormalen (`wave_n_w`), wodurch die frühere Rechteck-Kante zwischen LOD-0-Wasser und `RegionWater`/`DistantOcean` vollständig verschwindet.

### 2.3 Wälder, Bodenbewuchs & Felsen inkl. Kollisions-Sync (Ziel 04, 05, 06, 09, 10)
- **[`tools/generate_foliage_and_sky_textures.py`](../../tools/generate_foliage_and_sky_textures.py) & `assets/textures/foliage/*.png`:** Alle 9 botanischen 512×512-Laub-/Nadel-/Farn-/Blumen-Sprites mit behobenem RGBA-Alpha-Compositing und BFS-Alpha-Farbdilatation (keine dunklen Mip-Säume) neu erzeugt; neue 1024-px-Birkenrinden-PBR-Maps (`assets/textures/pbr/bark_birch_diff/nor/rough.jpg`) und Schönwetter-Wolken (`assets/textures/sky/clouds_fair.png`) sauber in Godot 4.8 importiert.
- **[`HollowFoliage.gd`](../../scripts/world/HollowFoliage.gd), [`HollowProps.gd`](../../scripts/world/HollowProps.gd), [`HollowMaterials.gd`](../../scripts/world/HollowMaterials.gd):** Baumstämme mit sichtbarem Wurzelanlauf und Brettwurzeln, typisierte Rindenmaterialien (Birke, Kiefer, Totholz), eingebundene Weidenäste, 2-stufige gefächerte Farne, Wildblumen und weiche Moospolster.
- **[`hollow_foliage_card.gdshader`](../../shaders/hollow_foliage_card.gdshader) & [`hollow_foliage.gdshader`](../../shaders/hollow_foliage.gdshader):** Alpha-Scissor strikt erhalten (`0 depth_prepass_alpha`), ergänzt um sonnengekoppeltes Abend-Gegenlicht (`u_sun_dir`, `u_dusk_factor`, `BACKLIGHT`).
- **[`HollowRocks.gd`](../../scripts/world/HollowRocks.gd), [`BiomeRockCatalog.gd`](../../scripts/world/BiomeRockCatalog.gd), [`hollow_rock.gdshader`](../../shaders/hollow_rock.gdshader):** Kantig gebrochene Felsen mit planaren Bruchflächen, Sockel-Geröll, gefasten Basaltsäulen, Schieferplatten und runden Flusskieseln, Bodeneinbettung/Kontaktschatten (`v_local_y`) und organischem Nordwest-Wetterseiten-Moos (ohne `hex_l`). **Alle 12 `ARCHETYPE_COLLIDER_BOUNDS` wurden exakt an die real gemessenen Mesh-AABBs synchronisiert (`max_err = 0,005 m`), bei unverändertem LOD-1 (`380 -> 80 Tris`).**

### 2.4 Tag-/Abendlicht & Wetter (Ziel 11, 12, 13)
- **[`hollow_sky.gdshader`](../../shaders/hollow_sky.gdshader):** 3-Band-Alpenhimmel (6 Sampler unverändert) mit warm-goldener Sonnenseite, kühlem kobaltblauem Gegenhimmel in der Dämmerung und sonnen- vs. schattenseitig modellierten Kumuluswolken.
- **[`DayNightCycle.gd`](../../scripts/world/DayNightCycle.gd):** Richtet `_sun_light.basis` exakt an `sky_sun_dir` aus, propagiert `u_sun_dir` über `HollowMaterials` in alle Welt-Shader, blendet Sterne strikt erst nach Sonnenuntergang (`sun_height < 0,02`) ein, vertieft kühle blaue Talschatten in der Dämmerung und bündelt Talnebel über `fog_height_density` (`0,0198`) bei gedeckeltem Fernnebel (`<= 0,0056`).
- **[`WeatherSystem.gd`](../../scripts/world/WeatherSystem.gd) & [`WorldScene.gd`](../../scripts/world/WorldScene.gd):** Feine schräge, windausgerichtete Regen-Strähnen (`BoxMesh(0.011, 1.05, 0.011)`) mit `SHADOW_CASTING_SETTING_OFF` auf allen Wetter-Partikeln sowie kontrastreiche Regen-/Nebel-/Gewitter-Presets ohne graue Suppe.

---

## 3. Vorher/Nachher-Benchmark: Etappe 1B (`c1f3c99`) vs. Etappe 2

Gemessen mit dem unveränderten Benchmark [`tests/bench_streaming_etappe1.gd`](../../tests/bench_streaming_etappe1.gd) (Godot `4.8-stable` Linux `--headless`, Seed `482917305`, Preset `Hoch`, `r=20`):

| Messgröße (`bench_streaming_etappe1.gd`) | Vorher (`c1f3c99`) | Nachher (Etappe 2) | Bewertung |
|---|---:|---:|---|
| `SmoothChunkMesher` LOD 0 / LOD 1 / LOD 2 | 24,30 / 4,04 / 2,20 ms | **19,93 / 2,56 / 1,40 ms** | Schneller (keine Regression) |
| `DistantTerrain` Ring A (12.769 V) / Ring B (9.797 V) | 274,11 / 175,09 ms | **224,21 / 126,77 ms** | Schneller (keine Regression) |
| `HollowMaterials.update_biome_maps` sync / live (120 m) | 91,48 / 0,11 ms | **57,73 / 0,12 ms** | Im Async-Budget (`< 5 ms`) |
| `InitMs` (Weltstart, `LoadedStart=10`) | 49.788 ms | **38.880 ms** | Schneller |
| Szenario 1 (Sprint): `FT avg/p95` · `Commit avg/p95` | 6,46 / 13,23 · 0,20 / 1,33 ms | **6,75 / 11,95 · 0,25 / 1,43 ms** | Im `<= 2,5 ms` Commit-Budget |
| Szenario 1 (Sprint): `Mesh / MMI / Inst / Shad / Omni` | 161 / 165 / 1289 / 165 / 5 | **161 / 165 / 1289 / 165 / 5** | **`+0` Draws / `+0` Shadow-Caster** |
| Szenario 2 (Schnellflug 52,8 m/s): `FT avg/p95` · `Commit avg` | 6,67 / 13,03 · 0,27 ms | **6,62 / 11,90 · 0,31 ms** | `HUD_Active=0/80` |
| Szenario 2b (Steady-Flug 60 Hz): `FT avg` · `Commit avg/p95` | 8,61 · 0,67 / 4,24 ms | **8,36 · 0,55 / 4,05 ms** | `FrontHit=60/60` |
| Szenario 3 (Untergrund): `Commit avg / max` · `Mesh/Shad` | 0,28 / 4,75 ms · 13 / 13 | **0,31 / 3,37 ms · 13 / 13** | Tiefen-Okklusion unverändert aktiv |
| Szenario 4 (Dorf): `NPC-Phys avg/max` · `WS_Mesh / Omni` | 0,23 / 0,61 ms · 271 / 28(0) | **0,19 / 0,37 ms · 271 / 28(0)** | **`+0` Draws**, `NoFade=0` |
| Szenario 5 (Fauna): `Fauna-Phys avg` · `FaunaShad` · `RAM` | 0,08 ms · 0 · 2579,2 MB | **0,11 ms · 0 · 2600,3 MB** | `+21,1 MB` (neue 512/1024-px-Maps) |
| Headless-Testsuite `tests/run_tests.gd` | 1.749 / 1.749 PASS | **1.764 / 1.764 PASS (0 Fail)** | `15` neue Etappe-2-Assertions grün |

---

## 4. Echte Live-Test-Screenshots aus Godot 4.8 (1280×720, Seed `482917305`)

Alle 9 Live-Screenshots stammen unverfälscht aus dem laufenden Spiel ([`tests/capture_etappe2_screenshots.gd`](../../tests/capture_etappe2_screenshots.gd), `xvfb-run`, OpenGL3 / `Mesa llvmpipe`, Preset `Hoch`), wurden einzeln per Bild-Inspektion geprüft und liegen im Git-Repo unter `docs/berichte/screenshots/etappe2_grafik/` sowie im Google-Drive-Ordner **`Umbrakar/Grafik_Upgrade_Etappe2_2026-12-29`** (`17nq93wdOjPGyF73_b7q9BnQQzo9MAh0m`):

| Nr. | Dateiname | Ziel-Referenz | Google-Drive-ID | Live-Telemetrie (`/perf`) & Sichtprüfung |
|---|---|---|---|---|
| 1 | `e2_01_gigant_berg_tag.png` | Ziel 01 · Ziel_Berg 01–07 | `171P89mONwop9vLP1MsrNSzk9kq_jdv6A` | `Draws=100 · Commit avg=2,32 ms` — Zerklüfteter 196,4-m-Gigant-Berg, Erosionsrinnen, dunkle Felsschichten, ausgefranste Schneegrenze, olivgrüne Vorland-Hänge, Kumuluswolken |
| 2 | `e2_02_wasser_see_ufer.png` | Ziel 02 · Ziel 07 | `1d6MpoMftmLBjAe4V7RgJgqZgD3ul1dfd` | `Draws=551 · Commit avg=2,65 ms` — Nahtloses Flachwasser-Türkis -> Tiefen-Schieferblau ohne LOD-0-Kante, glänzend-nasser Spülsaum, Trauerweide mit Wurzeln, Farne & Wildblumen |
| 3 | `e2_03_fluss_ufer_schaum.png` | Ziel 03 | `1_DZWSumnJ-HcoI-RMcYI_sUpkPURNoq4` | `Draws=240 · Commit avg=3,64 ms` — Lesbare Flussströmung per 2-Phasen-Flow-Map ohne Zickzack-Nähte, klares sandiges Flachwasser, organischer Uferschaum ohne Moiré-Flimmern |
| 4 | `e2_04_wald_nadel_laub_boden.png` | Ziel 04 · 05 · 06 | `1u4bA_stIC753Rdp15TXFns6T5AtKJbVy` | `Draws=795 · Commit avg=3,30 ms` — Scharfe 512-px-Laub-/Nadel-Silhouetten ohne dunkle Alpha-Säume, Wurzelanlauf, 2-Stufen-Farne, Wildblumen & Waldboden-Lichtspiel |
| 5 | `e2_05_hang_erde_felsen.png` | Ziel 08 · Ziel 09 | `1JUh1DEmEYxJ4ho5D1fcS4fPVQkMaE925` | `Draws=106 · Commit avg=3,00 ms` — Sonnenbeschienene Bergfuß-Böschung (`ny=0,72`): Alpenmoos/-gras, dunkler Humusrand, warmer Ocker-Lehm, dunkler Steilfels & bemooste Grat-Steine |
| 6 | `e2_06_steinarten_galerie.png` | Ziel 10 | `1ehQz4mvVcdbn5A5baX27hGchBltahbkV` | `Draws=862 · Commit avg=3,99 ms` — Alle 9 realen `HollowRocks.ROCK_TYPES` im Live-Sonnenlicht mit Bruchflächen, Wetterseiten-Moos, Bodeneinbettung & exakter Kollision (`<= 5 mm`) |
| 7 | `e2_07_regen_talnebel.png` | Ziel 11 | `18uVWKkOTqdOJFMJ-pgJ9SbBQJmDDA_jO` | `Draws=760 · Commit avg=4,58 ms` — Feine schräge Regen-Strähnen ohne Schatten-Draws, nasse glänzende Oberflächen, dunkler Gewitterhimmel & kontrastreicher Talnebel |
| 8 | `e2_08_gesamtlandschaft_tag.png` | Ziel 12 | `1sl71XLq_HBxUsGZkWH_xrqC83s-TgPph` | `Draws=81 · Commit avg=3,83 ms` — Alpines Gesamtpanorama (11:00 Uhr), klare blaue Luftperspektive über Ring A + B, scharf abgesetzter Gigant-Berg |
| 9 | `e2_09_gesamtlandschaft_abend.png` | Ziel 13 | `18qlbV2p849-PwSBEpWFOdN_KFlZyXquP` | `Draws=92 · Commit avg=4,11 ms` — Identisches Panorama (17:21 Uhr): tiefstehende goldene Sonne (0 verfrühte Sterne), roségoldenes Alpenglühen & kühle kobaltblaue Talschatten |

### Eingebettete Live-Screenshots

![1. Gigant-Berg bei klarem Tageslicht](screenshots/etappe2_grafik/e2_01_gigant_berg_tag.png)
![2. Klares See-/Küstenufer & Spülsaum](screenshots/etappe2_grafik/e2_02_wasser_see_ufer.png)
![3. Fließender Fluss, Strömung & Uferschaum](screenshots/etappe2_grafik/e2_03_fluss_ufer_schaum.png)
![4. Dichter Nadel-/Laubwald & Bodenbewuchs](screenshots/etappe2_grafik/e2_04_wald_nadel_laub_boden.png)
![5. Geschichteter Hang (Humus/Lehm) & Felsen](screenshots/etappe2_grafik/e2_05_hang_erde_felsen.png)
![6. Alle 9 echten Steinarten im Live-Sonnenlicht](screenshots/etappe2_grafik/e2_06_steinarten_galerie.png)
![7. Regen, schräge Regen-Strähnen & kontrastreicher Talnebel](screenshots/etappe2_grafik/e2_07_regen_talnebel.png)
![8. Alpines Gesamtpanorama am Tag (11:00 Uhr)](screenshots/etappe2_grafik/e2_08_gesamtlandschaft_tag.png)
![9. Identisches Panorama im Abendlicht (17:21 Uhr)](screenshots/etappe2_grafik/e2_09_gesamtlandschaft_abend.png)

---

## 5. Ehrliche Trennung: Verifiziert (CPU/OpenGL3-VM) vs. Offen (Eriks RTX 3080)

- **Was läuft & in der Cloud-VM (CPU / OpenGL3) verifiziert ist:**
  - Alle **1.764 Tests** in [`tests/run_tests.gd`](../../tests/run_tests.gd) (`1.749` Bestandstests + `15` neue Etappe-2-Assertions) mit **0 Fehlern** und **0 Script-Errors** bestanden (in zwei nahtlosen Durchläufen `1.485 + 279` wegen des 10-Minuten-Befehlslimits der Cloud-VM; GitHub Actions führt das unveränderte Gesamtscript im Windows-Release-Build am Stück aus).
  - Null Budget-Regression in [`tests/bench_streaming_etappe1.gd`](../../tests/bench_streaming_etappe1.gd): `+0` zusätzliche Draw-Calls/Instanzen/Schattenwerfer, schnellere Chunk-/DistantTerrain-Builds, unverändertes `<= 2,5/3,0 ms` Commit-Budget und strikte Shader-Limits (`10` Terrain-Sampler, `0 discard` im Horizont, `0` Screen/Depth-Fetches im Fernwasser, Alpha-Scissor für Laubkarten).
  - Alle 12 `HollowRocks`-Kollisions-Bounds auf `<= 0,005 m` exakt mit den realen Mesh-AABBs abgeglichen; alle 9 Live-Test-Screenshots visuell geprüft und in Git + Google Drive dokumentiert.
- **Was nur Oberfläche / VM-Diagnose ist:**
  - Die 9 Live-Screenshots wurden in der Linux-VM über `Mesa llvmpipe` (Software-OpenGL3) gerendert. Forward+-exklusive Post-Effekte (**SSIL**, **SSR**, **Volumetric Fog**) sind dort deaktiviert, und echte GPU-FPS lassen sich in der VM nicht messen.
- **Was noch offen ist (abschließende Forward+-/GPU-Endabnahme auf Eriks NVIDIA RTX 3080):**
  - Verifikation der realen Forward+-GPU-FPS (`>= 60 FPS` / 1%-Low) unter Windows mit dem automatisch aktualisierten `latest`-Release auf Eriks **RTX 3080** in Tag-, Abend-, Regen-, Wald-, Wasser-, Hang- und Schnellflug-Szenen.
  - Visuelle Endabnahme der Forward+-Effekte (SSIL-Waldschatten, SSR-Wasserspiegelungen, Volumetric Fog im Regen/Talnebel, ACES-Tonemapping/Bloom beim Sonnenuntergang) am echten Monitor.
