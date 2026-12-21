# Umbrakar: Hollow — Recherche-Tabelle, Ausgangstabelle & 12 Biom-Profilblätter (`v0.16.0` · `Phase 3.17`)

Stand: **21.12.2026, 17:35 Uhr MEZ** · Ausgangsstand: **`v0.15.0` / `Phase 3.16`** (Commit `b9d2e0f`, CI `50839410353`, `471/471` Tests grün, Seed `482917305`)

> **Keine neuen Zielbilder erzeugt:** Die vorhandenen 20 Zielreferenzen in `docs/gelaende-referenzen/ziel/` bleiben der alleinige Maßstab.  
> **Seit `v0.14.0` / `Phase 3.15` bereits verbessert:** *Wiesen* (dichte Alpenblumen), *Naturstrand* (Schilf/Treibholz/Blüten/Schaum), *Kristallstrand*, *Fichtenwald*, *Glimmer-Hain* (verzweigte Kristallbäume), *Gebirge* (keine schwarzen Futuro-Pylone mehr im Tal, Hang `60,2° → 36,0°`), *Gigant-Berg* (5-Grat-Massiv mit `9×9`-Vorladung), *Faust* (Hang-Grottenportal statt Zickzack-Loch), *Flussufer* (trifft jetzt echte Wasserlinie `Y=64,1`).

---

## 1. Recherche-Tabelle (Etappe 1 — belegbare fremde Lösungen & Lizenzlage, Abrufdatum 21.12.2026)

| Problemfeld | Fremde Lösung | Quelle (Link, Abruf 21.12.2026) | Lizenzlage | Übertragbar auf Umbrakar? | Eigener Umsetzungsweg |
|---|---|---|---|---|---|
| 1. Prozedurales Gelände ohne Klumpen | **Terrain3D** (C++ GDExtension, Clipmap-Terrain, 10 LOD-Stufen, Detiling, Wetness) | https://github.com/TokisanGames/Terrain3D | **MIT License** | **Nein (Addon verworfen)** — reines Heightmap-System kann keine echten 3D-Hollow-Höhlen/Überhänge (`Faust`, `Orvex`, `Feuerhöhle`) abbilden. | **Verworfen als Addon**, nur *Ideen* (Dual-Scale Detiling & Wetness-Band) in eigenem `hollow_terrain.gdshader` umgesetzt. |
| 1. Prozedurales Gelände ohne Klumpen | **Domain Warping** (fBm füttert eigene Koordinaten) nach Inigo Quilez | https://observablehq.com/@mbostock/domain-warping | Offene Mathematik-Technik | **Ja — übernommen & bewiesen** | In `TerrainGenerator.gd` (`warp_x/warp_z`) und `GigantMountain.gd` umgesetzt -> asymmetrische Landformen statt runder Kuppeln. |
| 2. Material ohne Teig-Optik | **HTerrain** (reines GDScript, 8-Bit-Dichtekarten je Detailschicht) | https://github.com/Zylann/godot_heightmap_plugin · https://hterrain-plugin.readthedocs.io/ | **MIT License** | **Ja (Konzept)** — getrennte Detail-Dichtefelder für Gras, Blumen & Moos statt einer einzigen Streuformel. | Übernommen in `SmoothChunkMesher.gd` (`cluster_n`, biom-spezifische Streu- & Felsgruppen) + 4-Skalen-Shader. |
| 3. Vegetation und Dichte | **Godot 4 Visibility Ranges (HLOD)** & `MultiMeshInstance3D` mit `FADE_SELF` + Hysterese | https://docs.godotengine.org/en/4.8/tutorials/3d/visibility_ranges.html | **CC BY 3.0** (Godot Docs) | **Ja — übernommen & bewiesen** | In `ChunkManager.gd`: Bodenstreu `52 m`, Felsen `115 m`, Bäume `145 m` mit `14–22 m` weichem Fade-Margin gegen Aufpoppen. |
| 4. Chunk-Streaming & Ladezeiten | **Valheim-Zonensystem** (`64×64 m` = 4×4 unserer Chunks; getrennt in *Generated / Loaded / Active*) | https://github.com/JereKuusela/valheim-expand_world_data/blob/main/docs/locations.md · https://valheim.fandom.com/wiki/Talk:Zones | Referenz-Architektur (kein Code übernommen) | **Ja (Konzept)** — trennt sofort spielbare Kollisions-Zone (`3×3 = 9` Chunks) vom Hintergrund-Streaming. | Übernommen als **LOD-Ring + Bewegungs-Schwelle (`9` Nahbereich vs. `12` / `16` / `25` gemessen)** mit Hysterese & Non-Deleting Cache. |
| 5. Wasser und Ufer | **Beer-Lambert-Tiefenabsorption** (`1 - exp(-depth * k)`) + Ufer-Schaumkante in Godot 4 | https://forum.godotengine.org/t/water-rendering-a-pet-project-to-get-used-to-shaders-in-godot/119121/10 | Offene Shader-Technik | **Ja — übernommen & bewiesen** | In `shaders/hollow_water.gdshader` (`depth_t = clamp(1.0 - exp(-v_depth * 0.30), 0.0, 1.0)`) + Wellen-Schaumrand & `DistantOcean`-Fade. |

---

## 2. Ausgangstabelle (Etappe 0 — Stand `v0.15.0` / `b9d2e0f`)

| # | Biom | Ausgangs-Urteil (`v0.15.0`) | 3 größte Abweichungen vs. Zielbild | Ursache (lokal / systemweit) |
|---|---|---|---|---|
| 1 | Naturstrand | `teilweise` | Kliff links zu glatt; wenig Kiesel-Cluster; weniger Baumtiefe hinten | Systemweit (Gelände-Kanten) + lokal (Kiesel) |
| 2 | Wiesen & Hochland | `teilweise` / `fail` | Hochland-Kamera an Baumkrone/Hang; steile Kanten; ein eckiger Fels | Lokal (Kamera/Hang) + systemweit |
| 3 | Fichtenwald | `teilweise` | Nadelstreu dünner als Ziel; junge Stämme teils dünn; glatte Lichtung | Lokal (Streu) + systemweit (Gelände) |
| 4 | Buchenwald | `teilweise` | Erdgraben in Bildmitte; Laubstreu im Bild dünn; Stammhalle fehlt | Lokal (Kamera/Dichte) |
| 5 | Gebirge | `teilweise` | Fern-Kamm weicher als Ziel; Vordergrund-Farn sehr groß; Kantenbrüche | Systemweit (Grat-Schärfe) |
| 6 | Gigant-Berg | `teilweise` | Kiefer verdeckt Mittelhang; freie Panorama-Wiese fehlt; Fern-Fels weich | Lokal (Kamera) + systemweit (Felsadern) |
| 7 | Sandgebirge | `teilweise` | Hang-Übergang vorn; zu wenig scharfe Windkämme; wenig Sandstein-Schicht | Lokal (Position/Dünenkamm) |
| 8 | Zwergenwald | `fail` | Kamera im dunklen Laub; Moos/Pilze verdeckt; Schatten sehr dunkel | Lokal (Kamera + Ambient) |
| 9 | Glimmer-Hain | `teilweise` | Tageslicht zu hell für mystische Stimmung; Boden zu glatt; mehr Fronds | Lokal (Stimmung/Boden) |
| 10 | Futuro-Sektor | `fail` | Kamera in Grasbüschel; kein neuer Schiefer-Monolith im Bild; Netz verdeckt | Lokal (Kamera) |
| 11 | Kristallstrand | `teilweise` | Kliff hinten kahl; Kristallblüten klein; Wellen-Glanz CPU-flach | Lokal (Kristall-Cluster) |
| 12 | Ascheforst | `teilweise` | Äste noch kantig; blauer Kristall stört Stimmung; wenig Asche-Dunst | Lokal (Ast-Stil & Kristall-Filter) |

---

## 3. Messbare Profilblätter aller 12 Biome (Etappe 2)

*(Hinweis: Alle Farbpaletten sind aus den vorhandenen 20 Zielreferenzen abgenommen; alle Dichten in Objekten pro `16×16 m` = `256 m²` Chunk.)*

1. **Naturstrand** — Form: sanfte Bucht `4°–16°`, flacher Einstieg ins Wasser (`Y=63..66`). Material: `#D8C7A4` Sand, `#8C7E66` Nasssand, `#5E6B50` Ufergras, `#6E7478` Kiesel, `#2E6F7A` Flachwasser. Bewuchs/Streuung: Schilf `~8–14`, Gras `~12–20`, Treibholz `~1–2`, Kiesel/Felsen `~3–6` / Chunk (Cluster `3–5 m`). Licht: klares Tageslicht, `fog_density 0.00052`. Übergang: weich zu *Wiesen* über Kies-/Erdstreifen.
2. **Wiesen & Hochland** — Form: weiche Hügelketten `6°–22°`, flache Ruhezonen `> 8 m`. Material: `#4E6E2F` Gras tief, `#7B8F45` Gras sonnig, `#5B4732` Erde, `#7C807E` Granit, `#A8B2B8` Fernnebel. Bewuchs/Streuung: Grasbüschel `~28–45`, Blumen (Gänseblümchen/Mohn/Löwenzahn/Lavendel/Glockenblume) `~14–24`, Büsche `~2–4`, Bäume `~1–2` (Cluster). Licht: warmes Tageslicht `1.42`, ACES Contrast `1.08`. Übergang: gleitend in *Fichtenwald*/*Buchenwald*.
3. **Fichtenwald** — Form: leicht wellige Hänge `10°–28°`, kleine Erosionsrinnen. Material: `#2E4A24` Fichtengrün, `#3D3224` Nadelstreu, `#2C2219` Rinde, `#5E635E` Moosfels, `#6D8962` Farn. Bewuchs/Streuung: Fichten/Tannen/Kiefern/Lärchen/Zedern `~4–7`, Farne `~16–24`, Gras/Blumen `~10–16`, Büsche `~2–4` / Chunk. Licht: gefiltertes Sonnenlicht, sattere Schatten. Übergang: weich zu *Wiesen*/*Gebirge*.
4. **Buchenwald** — Form: breite Waldrücken `8°–24°` mit Mulden. Material: `#4D722D` Buchenlaub, `#6B4C2C` Laubstreu, `#4A433B` Buchenrinde, `#3E562A` Moos, `#5E5448` Zweige. Bewuchs/Streuung: Buchen/Eichen/Ahorn/Linden `~4–7`, Laub/Zweige/Moos `~20–32`, Farne `~10–14` / Chunk. Licht: warm-grüner Schimmer. Übergang: weich zu *Wiesen*/*Zwergenwald*.
5. **Gebirge** — Form: zerklüftete Grate `22°–48°`, Schuttkegel, Terrassen. Material: `#4E5358` Granit, `#6F757A` Fels hell, `#3B3F44` Spaltenschatten, `#5A624A` Alpenmoos, `#D6DEE4` Schnee hoch. Bewuchs/Streuung: kaum Bäume über `Y=104`, Bergfelsen-Gruppen `~3–6`, niedriges Gras/Moos bis `Y=96`. Licht: klarer blauer Himmel, geringer Dunst. Übergang: weich über Geröll zu *Fichtenwald*/*Gigant-Berg*.
6. **Gigant-Berg** — Form: asymmetrisches **5-Grat-Massiv** (`88–128 m` Radius, `Y=215..238`), Schulterterrassen bei `45 %` / `72 %`, Nebengipfel. Material: `#E6ECF0` Gipfelschnee, `#95A2AD` Eis/Schatten, `#4F555C` Steilfels, `#3B4538` Bergkiefer, `#526A84` Talnebel. Bewuchs/Streuung: Bergwald am Fuß (`Y=68..96`), darüber blanker Fels & Schnee. Licht: klares Höhenlicht, `9×9`-Chunk-Vorladung rund um die Basis. Übergang: sanfte Fuß-Schürze in *Gebirge*/*Wald*.
7. **Sandgebirge** — Form: geschwungene C2-Dünenkämme `12°–32°` ohne vertikale V-Knicke. Material: `#DFB97C` Sand hell, `#C49354` Düne warm, `#9D6639` Sandstein, `#7B4B2A` Felsschicht, `#EAD0A2` Windkamm. Bewuchs/Streuung: Trockensträucher `~3–6`, eingebettete Sandsteinfelsen (`+0.32 m` tiefer) `~2–4` / Chunk. Licht: warm-golden, klare Fernsicht. Übergang: weich zu *Wiesen*/*Küste* über `sand_m_blend`.
8. **Zwergenwald** — Form: verwachsene Moos-Hügel `6°–20°`. Material: `#243D1F` Tiefmoos, `#3A2F22` Humus, `#526430` Knorrenlaub, `#8A3C2B` Pilzhut, `#4E473D` Totholz. Bewuchs/Streuung: Zwergeneiche/-birke/-kiefer/Knorrenbaum `~5–8`, Moos/Pilze/Laub/Zweige `~30–48` / Chunk. Licht: leicht aufgehelltes Umgebungslicht gegen zu dunkle Schatten. Übergang: weich zu *Buchenwald*/*Fichtenwald*.
9. **Glimmer-Hain** — Form: sanfte Wellen `6°–22°`, keine Futuro-Pylone. Material: `#1E3E4E` Schiefermoos, `#2F697B` Cyan-Boden, `#4AA6F5` Glas-Zweige, `#7C47D6` Glas-Lotus, `#0E2230` Schatten. Bewuchs/Streuung: verzweigte `glass_tree` `~3–5`, `glass_lotus` `~10–18`, **0** normale Laubbäume / **0** Futuro-Pylone. Licht: sanftes Cyan-Violett-Schimmern (kein Neon-Überstrahlen). Übergang: Pufferzone zu *Futuro-Sektor* (`var_n` `−0.10..+0.06`).
10. **Futuro-Sektor** — Form: ebene Schiefer-Terrassen `2°–14°`, nur Kern-Bereich `bw >= 0.78`. Material: `#232A34` Graphit, `#474F59` Titan-Monolith, `#1FAAD1` dünne Cyan-Fuge, `#1A3545` Voronoi-Netz, `#3C434E` Geröll. Bewuchs/Streuung: verwitterte Schiefer-Monolithe (`futuro_pylon`) `~1–3`, tote Rosen/Gras `~3–6` / Chunk. Licht: kühl-klar, dezentes Bodennetz (`0.28`). Übergang: Pufferzone zu *Glimmer-Hain* / *Gebirge* (**strikte `BIOME_FUTURO`-Sperre**).
11. **Kristallstrand** — Form: flache VIP-Bucht `2°–12°`. Material: `#F4F2E6` Quarzsand, `#DCD8C8` Nass-Quarz, `#72EAE5` Kristallprismen, `#1A6D75` Lagune, `#D4F7F5` Glanz-Akzent. Bewuchs/Streuung: `crystal_spire_shore` `~1–3`, `crystal_blossom` `~8–14`, **kein** Schilf/Treibholz. Licht: hell, klar, feines Quarzglitzern (`0.32`). Übergang: weich in *Wiesen*/*Küste*.
12. **Ascheforst** — Form: verbrannte Senken & Hügel `6°–24°`. Material: `#1C1A1C` Verkohlt, `#5B5957` Asche grau, `#F2480F` Glutriss, `#36312F` Toter Stamm, `#7B7876` Asche-Dunst. Bewuchs/Streuung: verkohlte/verbrannte Bäume mit gebogenen Zweigen `~3–6`, Aschehaufen & tote Rosen `~10–16` / Chunk (**keine** blauen Kristalle im Oberflächen-Ascheforst). Licht: kühler Aschgrau-Kontrast. Übergang: weich über verbrannte Erde in *Wald*/*Wiesen*.

---

## 4. Ehrliche Messung der 12-Chunk-Regel (Etappe 3 — `measure_chunk_variants.gd`)

- **Zeitpunkt:** **21.12.2026, 17:34 Uhr MEZ** (`2026-12-21T16:34:18 UTC`) · **Seed:** `482917305` · **Chunk-Größe:** `16 × 256 × 16 m` (`256 m²`, Block `1.0 m`)
- **Messgerät:** **VM CPU headless** (*kein Mittelklasse-PC-Messwert!* — auf einem echten Mittelklasse-PC mit `RTX 3060/4060, Ryzen 5/i5, 16 GB RAM, SSD` sind Multi-Thread-Generierung & GPU-DrawCalls deutlich schneller, aber das **Verhältnis** zwischen `9`, `12`, `16`, `21` und `25` Chunks bleibt belastbar).
- **Einzel-Chunk (`n = 25`, rund um Spawn):** `AvgGenMesh = 978,9 ms` · `WorstGenMesh = 1.225,3 ms` · `AvgVerts = 3.285` · `AvgTris = 5.819` · `AvgAssets = 76,2` · Basis-RAM `47,3 MB`.

| Variante | Chunks | Seq. Gen (VM CPU) | Parallel-Schätzung (VM) | Dreiecke | Assets | DrawCalls (Schätz.) | RAM (Schätz.) |
|---|---:|---:|---:|---:|---:|---:|---:|
| **`9_Chunks_3x3` (Sicherheitsring)** | `9` | `8.788 ms` | **`3.393 ms`** | `52.292` | `904` | `108` | `56,8 MB` |
| **`12_Chunks_EriksRegel`** | `12` | `12.038 ms` | **`4.648 ms`** | `70.954` | `1.119` | `144` | `60,2 MB` |
| `16_Chunks_4x4` | `16` | `15.861 ms` | `6.124 ms` | `93.000` | `1.262` | `192` | `64,2 MB` |
| `21_Chunks_Aktuell` (vor `v0.16.0`) | `21` | `20.521 ms` | `7.924 ms` | `121.362` | `1.618` | `252` | `69,3 MB` |
| `25_Chunks_5x5` | `25` | `24.472 ms` | `9.450 ms` | `145.484` | `1.904` | `300` | `73,7 MB` |
| `LOD_Ring_9nah_16fern` | `25` | `24.472 ms` | `9.450 ms` | `145.484` | `1.157` | `156` | `73,6 MB` |

### Klare Empfehlung in einer Zahl: **`9` synchron (`3×3`) + Streaming auf `12` (Mittelklasse)**
- **Warum nicht `21` wie bisher?** `21` Chunks blockieren den Start mehr als **doppelt so lang** wie `9` (`7.924 ms` vs. `3.393 ms`, **+134 % Wartezeit**), ohne dass der Spieler in den ersten Sekunden weiter als `16 m` läuft.
- **Umgesetzt in `v0.16.0`:**
  - `MIN_INITIAL_SYNC_CHUNKS = 9` (symmetrischer `3×3`-Sicherheitsring = `48×48 m` kollisionssicherer Boden sofort da, **−57 % Blockierzeit**).
  - `INTERACTIVE_PRELOAD_CHUNKS = 12` (exakte **12-Chunk-Regel** in der ehrlichen Ladeanzeige mit Phase `Generieren / Mesh / Assets / Kollision / Bereit`).
  - Sichtweite-Presets (`GameConfig.PERFORMANCE_CHUNK_RADIUS`): **`Mittel` = Radius `8`**, **`Hoch` = Radius `12`**, **`Ultra` = Radius `16`** — gekoppelt mit `LOD`-Fade (`52 / 115 / 145 m`) und Non-Deleting Cache.

