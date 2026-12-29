# Umbrakar: Hollow — Abschlussbericht Etappe 1B (60-FPS- & Schnellflug-Härtung)

**Datum:** 29.12.2026  
**Projekt:** `erikgoersch0401-design/Umbrakar` (`Umbrakar: Hollow`, Godot `4.8-stable` Standard, GDScript, Forward+, Jolt Physics)  
**Test-Seed:** `482917305` (Preset `Hoch`, Sichtweite `r=20`)  
**Headless-Testsuite (`tests/run_tests.gd`):** **1.749 bestanden, 0 fehlgeschlagen**  
**PDF-Bericht (Google Drive `Umbrakar`):** `Umbrakar-Bericht-Etappe1B-60FPS-Optimierung-2026-12-29.pdf` (Drive-ID: `1DYqDorSu5-ale7xup5RatmHJbqQVKNPs`)

---

## 1. Ausgangslage (Eriks Live-Test auf RTX 3080 nach Etappe 1A `c2a5f50`)

Nach dem ersten Live-Test auf Eriks NVIDIA RTX 3080 (Preset `Hoch`) zeigten sich in fünf Szenarien spürbare FPS-Einbrüche:
- **Hochland (Gehen/Sprinten):** `55–60 FPS` (knapp am Limit)
- **Wüste (`Sandgebirge`):** Einbruch Richtung `~30 FPS`
- **Dörfer:** Einbruch auf `~20 FPS`
- **Unter der Erde (Höhlen):** Einbruch auf `15–20 FPS`
- **Schnellflug (`24–52,8 m/s`):** Einbruch Richtung `~15 FPS` + unübersichtliches Nachladen

Das forensische 5-Szenen-Audit (`audit_5_scenes.gd`, Seed `482917305`, `r=20`) legte die genauen Flaschenhälse offen:
1. **4.621–5.779 Szenen-Draw-Calls** (entspricht **14.778–19.852 Forward+-Pass-Draws** bei 4× PSSM) und **5,95–8,72 Mio. Dreiecke** pro Szene.
2. **Ungebatchte Einzel-`BoxMesh`es** in Dörfern, Gebäuden, Türen (`BuildingDoor`), Innenmöbeln (`InteriorFurniture`), Oberbunkern und Schachtköpfen.
3. **Fehlende Mesh-LODs in Regional-Batches:** GLB-Fichten mit `9.092` Dreiecken und Wüsten-Kakteen/-Büsche mit `1.068–2.512` Dreiecken wurden bis zum Horizont in voller Detailstufe gerendert; `PRECOMPUTE_COL_RADIUS = 4` zwang `81–93` Chunks in volles LOD 0.
4. **Volles Oberflächen-Rendering tief unter der Erde:** Im Untergrund wurden `DistantTerrain`, Sonne, `RegionPropBatches`, Oberflächendörfer und Oberflächenfauna weiter gerendert; Höhlenwasser löste volle Framebuffer-Kopien aus; `SmoothChunkMesher` nahm Dictionary-/String-Lookups pro Voxel vor (`249–467 ms/Chunk`).
5. **Schnellflug-Spikes & fehlende LOD-0-Demotion:** `TerrainGenerator.get_hollow_entrance_pos()` berechnete `get_column_info()` bei jedem Aufruf neu (~40 ms pro Chunk-Wechsel), `hidden_candidates.sort_custom()` lief über alle gecachten Chunks (`PEAK = 139,60 ms`), und verlassene LOD-0-Chunks wurden nie in Regional-Batches zurückgeführt.

---

## 2. Umgesetzte Architektur-Optimierungen (Etappe 1B)

### 2.1 Lazy Static Visual Batching (Dörfer, Gebäude, Türen, Interieurs, Bunker)
- **[`ModularBuildingSystem.gd`](../../scripts/world/ModularBuildingSystem.gd):** `bake_static_visual_batches()` & `unbake_static_visual_batches()` mit Material-Signatur-Deduplizierung (Vertex-Color-Baking für prozedurale `StandardMaterial3D`s), `> 2.500`-Vertex-GLB-Schutz und Singleton-Fastpath. Beim Abbau über `damage_module_part()` löst sich der Batch automatisch und nahtlos auf.
- **[`BuildingDoor.gd`](../../scripts/world/BuildingDoor.gd):** `bake_visual_batches()` fasst die 11–22 Einzelteile pro schwenkbarem Türflügel (`PivotLeft`/`PivotRight`) ohne Schatten-Duplikate zusammen (volle Tür-Animation erhalten).
- **[`BuildingInteriors.gd`](../../scripts/world/BuildingInteriors.gd):** `TowerSpiralStair`-Schattenleck geschlossen.
- **[`WorldStructures.gd`](../../scripts/world/WorldStructures.gd):** **Lazy On-Visibility-Batching** in `update_visibility()` (0 ms Lade-Overhead für 28 ferne, unsichtbare Dörfer beim Weltstart), Interieur-Culling von `95 m` auf `44 m` geschärft, 3D-Untergrund-Bunker-Trennung (`set_underground_mode()`).
- **[`VillageResident.gd`](../../scripts/world/VillageResident.gd) & [`HandGripModifier.gd`](../../scripts/world/HandGripModifier.gd) & [`FaunaCreature.gd`](../../scripts/world/FaunaCreature.gd):** `lod_bias = 1.0` schaltet eingebaute Meshopt-LODs frei, Schatten nur noch vom Hauptkörper (Accessoires ohne Schatten-Duplikat -> `-87,4 %` Bewohner-Schatten-Draws), Finger-Bone-Cache ohne String-/Dict-Lookups pro Frame, Finger-Modifier ab `> 18 m` aus.

### 2.2 Foliage-, Wüsten-, Felsen-LODs & Shader-Optimierung
- **[`HollowFoliage.gd`](../../scripts/world/HollowFoliage.gd):** Extrahierte Meshopt-LODs aus den 5 Wüstenflora-GLBs (`cactus_barrel` `2.512 -> 150`, `cactus_saguaro` `1.068 -> 246`, `cactus_prickly` `2.212 -> 342`, `dry_bush_desert` `1.764 -> 188`, `tumbleweed` `1.344 -> 168`) sowie leichte Koniferen-LODs (`spruce` `9.092 -> 156`, `fir`/`cedar`/`larch`/`glass_tree`/`ancient_gnarled` `~156 Tris`).
- **[`HollowRocks.gd`](../../scripts/world/HollowRocks.gd):** Subdiv-1-Fels-Archetypen (`320 -> 80 Tris`) für Regional-Batches.
- **[`hollow_terrain.gdshader`](../../shaders/hollow_terrain.gdshader):** Günstigere Planartriplanar-Schwelle (`0.72`), frühes Detail-Ausblenden (`far_tex > 55 m`, `skip_normals > 70 m`, `skip_rough > 50 m`), `voronoi_web()` nur `< 38 m`, Strand-Glitzern `< 48 m`.
- **[`hollow_water_distant.gdshader`](../../shaders/hollow_water_distant.gdshader) & [`HollowMaterials.gd`](../../scripts/world/HollowMaterials.gd):** Höhlen- (`u_emissive_boost = 0.42`) und Regional-Wasser nutzen den leichten Wasser-Shader komplett ohne Screen-Texture-/Framebuffer-Kopie.

### 2.3 Untergrund-Okklusion & ~15× schnelleres Höhlen-Meshing
- **[`WorldScene.gd`](../../scripts/world/WorldScene.gd):** Tiefen-Okklusion (`_deep_underground_occluded`) blendet unter der Erde `DistantTerrain`, `sun_moon_light`, Oberflächen-Region-Batches, Oberflächendörfer und Oberflächenfauna aus. Preset `Hoch` nutzt `SHADOW_PARALLEL_2_SPLITS` bei voller **160 m** Schatten-Distanz und weichem `0.72`-Fade (halbiert alle Schatten-Pass-Draws ohne Distanzverlust). `get_perf_snapshot()` läuft nur bei offenem F3-Overlay.
- **[`UndergroundPoiBuilder.gd`](../../scripts/world/UndergroundPoiBuilder.gd):** Schatten auf Untergrund-POIs deaktiviert, Schacht-Holz gebatcht, Kristall-Materialien auf opakes Clearcoat+Rim-PBR umgestellt (kein Transparenz-Overdraw).
- **[`TerrainGenerator.gd`](../../scripts/world/TerrainGenerator.gd) & [`SmoothChunkMesher.gd`](../../scripts/world/SmoothChunkMesher.gd):** Gepackte Flat-Arrays (`pack_regions_for_fast_sdf` / `sample_density_packed`) ohne Dictionary-/String-Lookups im 17×17×64-Voxel-Loop sowie einmalig gecachte `get_hollow_entrance_pos()`.

### 2.4 Nahtloses O(visible)-Streaming & Schnellflug-Härtung
- **[`ChunkManager.gd`](../../scripts/world/ChunkManager.gd):**
  - `LOD0_RADIUS = COLLISION_RADIUS = PRECOMPUTE_COL_RADIUS = 2` (`25` statt `81` Nah-Chunks); `SURFACE_OVERVIEW` erzeugt `0` LOD-0-Chunks und `0` Luft-Kollisionen.
  - Regional-Batches (`4×4` Tier 1, `6×6` Tier 2) bündeln Terrain, leichtes Regional-Wasser & LOD-Props inkl. Mikro-Clutter-Filter abseits LOD 0 und **regions-atomarer `DistantTerrain`-Maskierung** (kein Patchwork-Pop-in im Flug).
  - Aktive LOD-0->Region- und Tier-1->Tier-2-Demotion verlassener Chunks.
  - `_visible_chunks` + O(1)-FIFO-`_hidden_lru` + O(N)-40-Bucket-Queue-Sortierung ohne `sort_custom()`.

---

## 3. Verifizierte VM-Benchmarks: Vorher (`c2a5f50`) vs. Etappe 1B

Gemessen mit `audit_5_scenes.gd` (Godot `4.8-stable` Linux `--headless`, Seed `482917305`, `r=20`, Preset `Hoch`, 360°-Szenenbaum ohne Frustum-Culling) sowie echten `RenderingServer`-Live-Draws aus `tests/capture_etappe1b_screenshots.gd`:

| Szenario (`r=20`) | Draws Vorher (`c2a5f50`) | Draws Etappe 1B | Forward+ Pass Vorher (`4xPSSM`) | Forward+ Pass Etappe 1B (`2xPSSM Hoch`) | Dreiecke Vorher -> 1B | Live-F3 Draws (`RenderingServer`) |
|---|---:|---:|---:|---:|---:|---:|
| **1. Hochland (Spawn)** | 5.779 | **1.127 (-80,5 %)** | 19.366 | **2.890 (6,7×)** | 7,00 M -> **1,35 M** | **847** |
| **2. Dorf (`Village_Naturstrand_2`)** | 4.636 | **1.057 (-77,2 %)** | 15.216 | **2.752 (5,5×)** | 7,88 M -> **1,66 M** | **1.068** (vs. `3.803` in 1A) |
| **3. Wüste (`Sandgebirge`)** | 4.621 | **1.036 (-77,6 %)** | 14.778 | **2.612 (5,7×)** | 8,72 M -> **1,85 M** | **632** |
| **4. Untergrund (`Y=22`, Sonne aus)** | 5.720 | **196 (-96,6 %)** | 19.852 | **392 real (50,6×)** | 6,40 M -> **103 K** | **202** |
| **5. Schnellflug (`313 m @ 52,8 m/s`)** | 5.272 | **663 (-87,4 %)** | 17.300 | **1.748 (9,9×)** | 5,95 M -> **679 K** | **482** |

| CPU- & Detail-Kennzahl (VM, Seed `482917305`) | Vorher (Etappe 1A) | Nachher (Etappe 1B) | Verbesserung |
|---|---:|---:|---:|
| Schnellflug `update_player_position` (avg / Peak) | 13,38 ms / 139,60 ms | **1,56 ms / 17,07 ms** | **8,6× avg / 8,2× Peak** |
| Schnellflug `ChunkManager._process` (avg) | — | **2,47 ms** | Im `<= 2,5–3,0 ms` Budget |
| Untergrund-Chunk-Meshing (normale Höhlen-Chunks) | 249–467 ms | **20,2–20,6 ms** | **~15× schneller** |
| Dorf `InteriorFurniture`-Draws / `VillageResident`-Shadow-Draws | 519 / 119 | **67 / 15** | **-87,1 % / -87,4 %** |
| Fichte / Fasskaktus / Fels-Archetyp (Region-LOD Tris) | 9.092 / 2.512 / 320 | **156 / 150 / 80** | **-98,3 % / -94,0 % / -75 %** |

---

## 4. Echte Live-Test-Screenshots aus Godot 4.8 (1280×720, Seed `482917305`)

Alle 5 Screenshots stammen unverfälscht aus dem laufenden Spiel (`tests/capture_etappe1b_screenshots.gd` unter `xvfb-run`) und liegen im Git-Repository unter `docs/berichte/screenshots/etappe1b_60fps/` sowie im Google-Drive-Ordner **`Umbrakar/Streaming_60FPS_Etappe1B_2026-12-29`** (`1aQMCG4YdNw1qX8vp-fXJk68QgLdUkytL`):

| Nr. | Dateiname | Google-Drive-ID | Verifizierte Live-Telemetrie & Sichtprüfung |
|---|---|---|---|
| 1 | `e1b_01_hochland_tag_f3.png` | `1DpKOEYorWw0-HB5MfRlSz1dT0EsfgOso` | Hochland/Buchenwald, `Draws: 847`, `Commit: 5,25 ms`, `Batches: 9`, `Horizont: A+B` |
| 2 | `e1b_02_wueste_sandgebirge_f3.png` | `14kt8zgDXKCIOWECSZ8Vf3-haZhwl0jQ-` | Wüste/Sandgebirge mit Meshopt-LOD-Kakteen, `Draws: 632`, `Batches: 14`, `Horizont: A+B` |
| 3 | `e1b_03_dorf_gebatcht_f3.png` | `1K64zzFHRTF2GWsuD4M07PdxKSf32RAff` | Dorf mit Lazy-Visual-Batching, `Draws: 1.068` (vs. `3.803` in 1A = **-71,9 %**), fehlerfreie Häuser/Dächer/Türen/Bewohner |
| 4 | `e1b_04_schnellflug_horizont_f3.png` | `1TqJ_yK4J1_ulboMDeU35xTbeokE7Lk78` | Aktiver Schnellflug (`52,8 m/s`, Draufsicht), `Draws: 482`, `Commit: 5,84 ms`, `0` Ladebanner, glatter Horizont ohne Löcher |
| 5 | `e1b_05_untergrund_kristalltiefe_f3.png` | `17_Z9iRJS3k2CyQ-FGiwxCYu-Pf4YOYcm` | Kristalltiefe (`-69 m`), `Draws: 202`, `ug_occl=true`, `sun_vis=false`, opake Clearcoat-Kristalle, leichtes Höhlenwasser |

---

## 5. Ehrliche Trennung: Verifiziert (VM) vs. Offen (Eriks RTX 3080)

- **Was läuft & in der VM verifiziert ist:**
  - Alle **1.749 Tests** in `tests/run_tests.gd` (inkl. 8 neuer Etappe-1B-Regressionstests) bestanden mit **0 Fehlern**.
  - Szenen-Draws um **77 % bis 97 %** gesenkt, geschätzte Forward+-Pass-Draws um **5,5× bis 50×** reduziert, reale Live-`RenderingServer`-Draws im Dorf von `3.803` auf `1.068` gesenkt (`-71,9 %`).
  - Schnellflug-Chunk-Wechsel-Spitze um **8,2×** gesenkt, Untergrund-Meshing um **~15×** beschleunigt, alle 5 Live-Screenshots ohne visuelle Defekte verifiziert.
- **Was nur Oberfläche / Diagnose ist:**
  - Die 5 Live-Screenshots laufen in der Cloud-VM über `Mesa llvmpipe` (Software-OpenGL3); reale Forward+-GPU-FPS können dort nicht gemessen werden.
- **Was noch offen ist (GPU-Test auf Eriks PC):**
  - Verifikation der realen Forward+-GPU-FPS (`>= 60 FPS` / 1%-Low) unter Windows mit dem frischen `latest`-Release auf Eriks **NVIDIA RTX 3080** in allen 5 Szenarien (Hochland, Wüste, Dorf, Schnellflug, Untergrund).
  - Visuelle Endabnahme des sauberen Nachladens im Schnellflug und des 2-Split-Schattenbildes auf Eriks Monitor.
