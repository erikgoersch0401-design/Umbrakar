# Umbrakar: Hollow — Abschlussbericht Etappe 1 (Nahtloses Streaming & 60-FPS-Härtung)

- **Projekt:** Umbrakar (`erikgoersch0401-design/Umbrakar`), erster Teil **Umbrakar: Hollow**
- **Engine:** Godot `4.8-stable` Standard (GDScript, Forward+, Jolt Physics — kein Engine-Wechsel)
- **Datum:** 28.12.2026
- **Referenz-Seed:** `482917305` (Preset `Hoch`, `1280×720`, Sichtweite `r=20` / `r=14` Screenshots)
- **Drive-Ordner:** `Umbrakar` (`1ms173yBWhNoyR754zGJuRJNPu7vNN61I`) · PDF-Bericht `Umbrakar-Bericht-Etappe1-Streaming-60FPS-2026-12-28.pdf` (`1Te7ZGei9FgdMOhsuL6LdVYHraZDYoqK6`) · Screenshot-Unterordner `Streaming_60FPS_Etappe1_2026-12-28` (`13D82MZUv59EbBkM9Iob7Ut5Lg-dpjNnK`)

---

## 1. Ehrliche Status-Einordnung (Was läuft · Was nur Oberfläche ist · Was noch fehlt)

### Was läuft & in der VM reproduzierbar verifiziert ist
- **Terrain- & Gigant-Beschleunigung (Zero-Allocation, lock-free):**
  - `GigantMountain.gd`: Lock-freies flaches Regions-Cache-Grid (`[-8..+8]`, `±4.096 m`), Bounding-Radius-Frühabbruch und Zero-Alloc `sample_column_boost()`.
  - `TerrainGenerator.gd`: Lock-freies flaches Makro-Biom-Cache-Grid (`[-6..+6]`, `±14 km`), exakter Softmax-Single-Cell-Fast-Path, Zero-Alloc `sample_surface_fast_v4()` / `sample_surface_height_fast()` (bitidentisch zu `get_column_info()`, `max_diff = 0.0000`, `biome_mismatch = 0`, Checksumme `chk = 269870` unverändert), Zero-Cavity-Fast-Path in `sample_density_with_regions()`.
- **Asynchrone Biomkarten ohne Main-Thread-Freeze (`HollowMaterials.gd`):**
  - Live-Bewegungs-Updates laufen vollständig asynchron im `WorkerThreadPool` (`poll_async_biome_maps()` in `WorldScene._process()`, sauberes `shutdown_async_biome_maps()`). Main-Thread-Kosten bei 120-m-Bewegung von `125,86 ms` auf **`0,10 ms`** gesenkt (**1.258× schneller**). Far-Biomkarte deckt nun `5.120 m` ab (`BIOME_MAP_FAR_CELL_M = 80.0`).
- **Multi-Ring-LOD, 3D-Surface-Nets-Optimierung & Regional-MultiMesh-Batcher (`SmoothChunkMesher.gd` & `ChunkManager.gd`):**
  - Zero-Alloc Biom-Packing (`_pack_biome_from_v4`), Single-Pass LOD 1/2 (`2,41 ms` / `1,34 ms` pro Chunk), tiefere LOD-Skirts (`2,0 m` / `3,6 m`), entrollte 8-Ecken-Surface-Nets-Schleife.
  - 3-Ring-Regional-Batching: LOD 0 (`r <= 5`) bleibt pro Chunk direkt interaktiv; LOD 1 (`r = 6..10`) bündelt Bäume/Felsen/Boden in `2×2`-Chunk-Regionen (`32×32 m`); LOD 2 (`r > 10`) bündelt Bäume/Felsen in `4×4`-Regionen (`64×64 m`, ohne unsichtbare Boden-MMIs).
  - Strikte gemeinsame Main-Thread-Budgetgrenze (`<= 2,5 ms` Laufen / `<= 3,0 ms` Flug), Flugrichtungs- & Geschwindigkeits-Priorisierung (`_stream_dir_xz`), skalierte Worker-Parallelität (`clampi(cpu_threads, 4, 12)`), inkrementelle Loaded-Chunk-Maske (`128×128`), kein Dauer-Stau durch „Umgebung wird geladen…“ (`HUD_Active = 0/60` im Steady-State-Schnellflug).
- **Zwei-Ring-Horizont & alpine Luftperspektive nach Bild 01 & 12 (`DistantTerrain.gd`, `hollow_horizon.gdshader`, `hollow_terrain.gdshader`, `DayNightCycle.gd`):**
  - Ring A (`0..1.152 m`, `113×113`, `12.769 Vertices`) + Ring B Far-Horizon (`840..2.380 m`, `97×97`, `9.797 Vertices`, `hollow_horizon.gdshader` ohne `discard;`, volles Early-Z, nur 2 Texture-Fetches/Fragment, `-45 m` Außen-Schürze).
  - Waldkronen-Färbung (`canopy_cov` in `COLOR.b`) und blaue alpine Luftperspektive (`fog_aerial_perspective = 0.68`, `fog_height = 54.0`, abgestimmte Horizon-Haze-Uniforms) lassen ferne Berge und Wälder weich mit dem Himmel verschmelzen; `Camera3D.far = 2600.0`, `DistantOcean = 4800×4800 m`.
- **60-FPS-Härtung (Dorf, Lichter, Shader, NPCs, Presets & Telemetrie):**
  - `hollow_water_distant.gdshader` ohne `hint_screen_texture`/`hint_depth_texture`; `hollow_foliage_card.gdshader` nutzt Alpha-Scissor statt `depth_prepass_alpha`; `hollow_rock.gdshader` skaliert Textur-Fetches über Kameradistanz (`15 -> 3` Fetches ab `> 110 m`).
  - `BuildingInteriors.gd`: alle Innenmöbel ohne Sonnenschattenwurf (`SHADOW_CASTING_SETTING_OFF`), `FurnaceLight` mit Distance-Fade; `WorldStructures.gd`: separates Interieur-Culling bei `95 m` (Fassaden bleiben bis `640 m+` sichtbar), gecachter Tag/Nacht-Lampenzustand, **0 ungedimmte Welt-OmniLights** (`CampfireLight`, `BoatLantern`, Bunker-Beacon, Monolith & Höhlenlichter alle mit Distance-Fade; gedrosselte Kristall-/Feuerhöhlenlichter).
  - `VillageResident.gd`: schneller Chunk-Höhen-Lookup + Distanz-LOD (Schatten aus `> 36 m`, Animation aus `> 60 m`, Physik-Tickrate `15 Hz` ab `28 m` / `5 Hz` ab `60 m`, bei Kampf/Wache-Alarm deaktiviert).
  - `WorldScene.gd`: **160 m Schattenreichweite auf Preset `Hoch` beibehalten** (`Ultra = 220 m`, `Mittel = 110 m`) mit weichem `directional_shadow_fade_start = 0.72` und PSSM-Splits `0.08 / 0.22 / 0.48`, `Hoch`-SSR `16` Steps / SSIL-Radius `3.0`, 10-Hz-HUD-Interaktionsscan, `/perf`-Konsolenbefehl & Live-Telemetrie in `F3` (`DebugOverlay.gd`).
- **Regressionstests & CI:** `tests/run_tests.gd` besteht vollständig (**1.719 bestanden, 0 fehlgeschlagen**), inkl. 16 neuer Etappe-1-Assertions.

### Was nur Oberfläche / Diagnose ist
- `F3`-Overlay (`DebugOverlay.gd`) und `/perf`-Befehl (`WorldScene.gd`) sind reine Diagnose- und Telemetrie-Oberflächen ohne Eingriff in die Spielmechanik.
- Die Live-Screenshots wurden in der Linux-VM über `xvfb-run` mit dem **OpenGL3-Software-Renderer (`Mesa llvmpipe`)** gerendert — dadurch sind Geometrie, Zwei-Ring-Horizont, Luftperspektive, Schatten, Dorf, `F3`-Overlay und Höhlenwände real aus Godot 4.8 sichtbar, aber Forward+-spezifische GPU-Effekte (`SSIL`, `SSR`, `Volumetric Fog`) sowie reale GPU-FPS lassen sich erst auf Eriks RTX 3080 messen.

### Was noch offen ist (GPU-Verifikation auf Eriks PC, RTX 3080, Windows, Forward+)
- Reale GPU-Frametimes, **>= 60 FPS / 1%-Low** und Forward+-Draw-Calls auf der **NVIDIA RTX 3080** in allen 5 Szenarien (Oberfläche, Schnellflug `52,8 m/s`, Tiefen/Höhlen, Dorf, Kampf/Fauna) unter Windows mit dem automatisch gebauten `latest`-Release.
- Subjektive Sichtprüfung auf der RTX 3080, ob der Übergang zwischen LOD 0/1/2-Wäldern, Ring A/B-Bergen und dem `160 m`-Schatten-Fade (`0.72`) im schnellen Flug vollständig nahtlos wirkt.
- Etappen 2–4 der Roadmap sind noch nicht Bestandteil dieser Etappe.

---

## 2. Verifizierte VM-Benchmarks: Vorher vs. Nachher (Seed `482917305`)

Messskript: `tests/bench_streaming_etappe1.gd` (Godot `4.8-stable` Linux `--headless`, 4 vCPUs).

### 2.1 CPU-Micro-Benchmarks

| Messung | Vorher (Baseline) | Nachher (Etappe 1) | Faktor / Änderung |
|---|---:|---:|---:|
| `get_surface_height_smooth` (4.000 Samples, `chk=269870`) | `1.031,84 ms` (`257,96 µs`) | `217,89 ms` (`54,47 µs`) | **4,74× schneller** (Checksumme exakt gleich) |
| `sample_surface_height_fast` (4.000 Samples, `chk=269870`) | nicht vorhanden | **`54,07 ms` (`13,52 µs`)** | **19,1× schneller** als Baseline |
| `SmoothChunkMesher` LOD 0 (`x6`) | `51,67 ms/Chunk` | `19,31 ms/Chunk` | **2,68× schneller** |
| `SmoothChunkMesher` LOD 1 (`x6`) | `35,28 ms/Chunk` | **`2,41 ms/Chunk`** | **14,6× schneller** |
| `SmoothChunkMesher` LOD 2 (`x6`) | `15,66 ms/Chunk` | **`1,34 ms/Chunk`** | **11,7× schneller** |
| `DistantTerrain` Ring A (`12.769 Vertices`) | `1.160,19 ms` | **`222,80 ms`** | **5,21× schneller** |
| `DistantTerrain` Ring B Far-Horizon (`9.797 Vertices`, `2.380 m`) | nicht vorhanden | **`128,57 ms`** (async) | Neuer 2. Horizont-Ring |
| `HollowMaterials.update_biome_maps` (Sync) | `134,15 ms` | `52,56 ms` | **2,55× schneller** |
| `HollowMaterials.update_biome_maps` (Live-Bewegung `120 m`) | `125,86 ms` (Freeze!) | **`0,10 ms`** (async) | **1.258× schneller** (Freeze eliminiert) |

### 2.2 Live-Szenarien (Headless-VM, Seed `482917305`, Preset `Hoch`, `r=20`)

| Szenario | Metrik | Vorher (Baseline) | Nachher (Etappe 1) |
|---|---|---:|---:|
| **Init (`load_world`)** | Ladezeit | `45.176 ms` | `38.139 ms` (**-15,6 %**) |
| **SCEN 1: Oberfläche (Sprint `9,8 m/s`)** | Frame-Time avg / p95 / max | `7,23 / 12,71 / 16,62 ms` | `6,64 / 12,68 / 17,32 ms` |
| **SCEN 1: Oberfläche** | Commit-Budget avg / p95 / max | ungemessen | **`0,21 / 0,87 / 3,22 ms`** |
| **SCEN 2: Schnellflug (`52,8 m/s`, Cold-Burst)** | Frame-Time avg / p95 / **max** | `9,34 / 17,77 / 152,57 ms` | **`6,91 / 13,76 / 18,32 ms`** (**-88 % Peak!**) |
| **SCEN 2: Schnellflug** | `HUD_Active` („Umgebung wird geladen…“) | `80/80` (Dauer-Stau) | **`0/80`** |
| **SCEN 2b: Steady-State-Schnellflug (60-Hz-Takt, 257 Chunks)** | `FrontHit` (48 m voraus) / `HUD_Active` / Batches / Commit avg | — | **`60/60` (100 %)** · **`0/60`** · **`41 Batches`** · **`1,45 ms`** |
| **SCEN 3: Tiefen/Höhlen (`UNDERGROUND`)** | Frame-Time avg / p95 / **max** | `12,11 / 23,44 / 144,20 ms` | **`7,24 / 9,52 / 23,67 ms`** (**-84 % Peak!**) |
| **SCEN 4: Dorf (`WorldStructures` + 15 NPCs)** | `WS_Mesh` (`20 m / 130 m / 360 m`) | `996 / 996 / 996` | **`996 / 553 / 471`** (**-44 % ab 130 m**) |
| **SCEN 4: Dorf** | `WS_Shad` (`20 m / 130 m`) | `977 / 977` | **`500 / 452`** (**-49 % Schattenwerfer!**) |
| **SCEN 4: Dorf** | `WS_Omni` (`NoFade`) | `29 (NoFade=1)` | **`29 (NoFade=0)`** (100 % Distance-Fade) |
| **SCEN 4: Dorf** | NPC-Physik (15 Bewohner) avg / max | `0,15 / 0,29 ms` | `0,15 / 0,22 ms` |
| **SCEN 5: Kampf/Fauna** | Fauna-Physik avg (11 Tiere) | `0,16 ms` (5 Tiere) | `0,24 ms` (11 Tiere) |

*Hinweis zu `NoFade=1` in der Gesamt-Szenenprüfung:* Die einzige aktive `OmniLight3D` ohne Distance-Fade ist die gehaltene Spieler-Fackel (`PlayerController/.../tool_fackel`), was beabsichtigt ist. **Alle Welt-, Dorf-, Höhlen-, Boot- und Struktur-Lichter haben `distance_fade_enabled = true`.**

---

## 3. Echte Live-Test-Screenshots aus Godot 4.8 (`1280×720`, Seed `482917305`)

Alle 5 Aufnahmen stammen direkt aus dem laufenden Spiel (`tests/capture_etappe1_screenshots.gd`, Godot `4.8-stable`, `Mesa llvmpipe` OpenGL3 via `xvfb-run`).

| # | Dateiname (Repo `docs/berichte/screenshots/etappe1_streaming/`) | Google-Drive-ID (`Umbrakar/Streaming_60FPS_Etappe1_2026-12-28`) | Verifizierter Inhalt |
|---|---|---|---|
| 1 | `e1_01_gigant_horizont_tag.png` | `1tepk_SV6qn-IdMZXbjBkbvOhzMOF1B0P` | Gigant-Berg (`Y=190,1`, Kompass `Berg 424m`) mit Zwei-Ring-Horizont (`A+B` bis `2.380 m`) und blauer alpiner Luftperspektive, ohne Ladebanner |
| 2 | `e1_02_schnellflug_horizont.png` | `1YOjoohIFiR2v5-nFA48By0NdBg0Zs0_M` | Aktiver Schnellflug (`52,8 m/s`, `Vis=113`, `Batches=18`, `Horizon=A+B`), `HUD_StreamActive=false` (kein Lade-Stau) |
| 3 | `e1_03_wald_ufer_uebergang.png` | `11b1QFIbc4hORaXFm1YmDjOhJDhT8D6On` | Nahbereich LOD 0 Fichtenwald/Bodenbewuchs + nahtloser Übergang in LOD 1/2 Regional-Batches & waldgetönten Horizont |
| 4 | `e1_04_dorf_f3_telemetrie.png` | `1saBIPDtoJc8Yyoe1sfQjafCnbKQf7lbC` | Dorf-Übersicht mit `160 m`-Schatten, Bucht, schneebedeckter Bergkette am Horizont (`A+B`) & blauem `F3`-Overlay (`Commit: 4.13 ms · Batches: 19 · Horizont: A+B`) |
| 5 | `e1_05_hoehle_tiefen.png` | `1aoc9pvlxTvlPkNe-hrwnhSMUxIGgQiOC` | Untergrund-Ebene `Kristalltiefe (-69 m)` mit geformten 3D-Höhlenwänden, Kristallteich, Kristallregen & gedimmten Kristalllichtern |

![Gigant-Berg und Zwei-Ring-Horizont](screenshots/etappe1_streaming/e1_01_gigant_horizont_tag.png)
![Aktiver Schnellflug ohne Lade-Stau](screenshots/etappe1_streaming/e1_02_schnellflug_horizont.png)
![Wald und Ufer Uebergang](screenshots/etappe1_streaming/e1_03_wald_ufer_uebergang.png)
![Dorf mit 160m Schatten und F3 Telemetrie](screenshots/etappe1_streaming/e1_04_dorf_f3_telemetrie.png)
![Untergrund Kristalltiefe](screenshots/etappe1_streaming/e1_05_hoehle_tiefen.png)

---

## 4. Checkliste für Eriks 5-Minuten-GPU-Test (RTX 3080, Windows, Forward+)

Sobald das neue Windows-`latest`-Release über GitHub Actions bereitsteht:

1. **Welt öffnen** (Seed `482917305`, Preset `Hoch`, Sichtweite `20` Chunks) und **`F3`** öffnen.
2. **Oberfläche & Wald (Laufen/Sprint):** 30 Sekunden laufen, im Chat **`/perf`** eingeben — Zielwerte prüfen: `>= 60 FPS`, `1%-Low >= 50 FPS`, `Commit avg <= 2,5 ms`, `Horizont=A+B`, kein Ladebanner.
3. **Schnellflug (`F2` / `/fliegen an` + Sprint):** 30 Sekunden geradeaus über Wälder und Richtung Gigant-Berg fliegen — prüfen: keine kahlen/aufploppenden Berge, kein „Umgebung wird geladen…“-Stau, `Batches > 0`, `>= 60 FPS`.
4. **Dorf (`/ort dorf` oder Startdorf):** einmal durch den Dorfplatz und in `130 m` Entfernung vorbeifliegen — prüfen: `160 m`-Schatten ohne sichtbare harte Kante vor dem Spieler, `>= 60 FPS`.
5. **Tiefen/Höhlen (`/ebene kristalltiefe` oder `/ebene orvex`):** 20 Sekunden durch die Höhle fliegen — prüfen: keine Licht-Ruckler, `>= 60 FPS`.
6. Bei Bedarf `/perf`-Zeile kurz in den Chat kopieren, damit wir für Etappe 2 exakt nachschärfen können.
