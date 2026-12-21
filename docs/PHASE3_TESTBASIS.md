# Phase-3-Testbasis & Ist-Stand (`Umbrakar: Hollow`)

**Stand:** 21.12.2026, 06:22 Uhr MEZ (`05:22 UTC`)
**Basis-Commit:** `b8e2ea7` (`v0.10.0` · `Phase 3.11`)
**Goal:** Großes Goal — Phase 3 abschließen (`Etappe 0 → Etappe 7`, inkl. Ladefortschritt überall wo sinnvoll)
**Projektgrenze:** Ausschließlich `erikgoersch0401-design/Umbrakar` & Google Drive `Umbrakar`. Keine Berührung von FitnessKind-Repos oder -Ordnern.

---

## 1. Feste Test-Seeds & Testorte (Seed `482917305`)

- **Primär-Seed:** `482917305` (Referenz-Zweitseed: `344220139`)
- **Spawn:** `(24.5, 79.1, -20.5)`
- **Hollow-Eingang:** `(-24.4, 76.0, -8.9)`
- **Gigant-Berg:** Chunk `(-28, -5)`, Zentrum `(-440, -72)`

| Biom-ID | Biom | Testkoordinate (X, Y, Z) | Status vor Etappe 2 |
| :---: | :--- | :--- | :--- |
| `0` | Naturstrand | `(16.5, 66.4, 16.5)` | Vorhanden |
| `1` | Wiesen & Hochland | `(-15.5, 88.4, -15.5)` | Vorhanden |
| `2` | Fichtenwald | `(0.5, 76.4, 0.5)` | Vorhanden |
| `9` | Buchenwald | `(-15.5, 68.4, 0.5)` | Vorhanden |
| `3` | Gebirge | `(0.5, 93.4, -15.5)` | Vorhanden |
| `4` | Gigant-Berg | `(-440, Höhe, -72)` | Vorhanden |
| `5` | Glimmer-Hain | `(-47.5, 75.4, -127.5)` | Vorhanden |
| `6` | Futuro-Sektor | `(48.5, 88.4, -47.5)` | Vorhanden |
| `7` | Kristallstrand | `(-63.5, 65.4, 32.5)` | Vorhanden |
| `8` | Ascheforst | `(16.5, 68.4, 96.5)` | Vorhanden |
| `10` | Feuerhöhle | `Y = 8..25` (per `biome feuerhoehle`) | Vorhanden |
| `11` | **Sandgebirge** | folgt in Etappe 2 | Fehlt |
| `12` | **Zwergenwald** | folgt in Etappe 2 | Fehlt |

---

## 2. Vorher-Metriken (`tests/measure_phase3_metrics.gd`, CPU-`llvmpipe`, 1280×720)

Quelle: `xvfb-run -a -s "-screen 0 1280x720x24" godot4 --rendering-driver opengl3 --script res://tests/measure_phase3_metrics.gd`
Zeitstempel: `21.12.2026, 06:19–06:22 Uhr MEZ` (`2026-12-21 05:19:26 UTC`)

| Preset | Radius | InitMs | Loaded | Vis | Hid | Pending | FPS (`llvmpipe`) | DrawCalls | StaticMemMB |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Mittel** | `8` | `4254` | `78` | `78` | `0` | `48` | `1.0` | `1519` | `169.5` |
| **Hoch** | `12` | `4250` | `81` | `81` | `0` | `360` | `1.0` | `1536` | `170.8` |
| **Ultra** | `16` | `4213` | `80` | `80` | `0` | `736` | `1.0` | `1536` | `169.0` |

*Hinweis: FPS auf Linux-Container sind CPU-Software-Rendering (`Mesa llvmpipe`). Echte Forward+-GPU-Werte werden lokal auf Windows gemessen.*

---

## 3. Ehrliche Bestandsaufnahme (Ausgangslage `v0.10.0` vor Etappe 1)

### Bereits funktional & zu erhalten
- Rigged 3D-Spielfigur `assets/characters/player_umbrakar.glb` (`1,9 MB`, 26k Tris, 19 Knochen) + `PlayerAvatar.gd` (Third-Person Standard, `V` Kamerawechsel).
- Geschichteter Untergrund inkl. `Feuerhöhle` (`Y=8..25`), `8-m-Fels-Trennschicht`, obere Hollow-Höhlen (`Y=34..54`).
- Non-Deleting Chunk-Cache, 12+-Chunk-Vorablader, Vorausschau-Streaming.
- Einheitliche dunkel-nordische Menüs & HUD (`#0B121A` / `#C99E54`), `_input()`-Tastenfix, sanftes Fliegen (`F2`), Konsole (`F1`), Rettung (`F4`).
- 14 echte Baumarten + 4 exklusive Strukturen + 6-Stufen-Verrottung (`FallenTree.gd`), `9 × 40 = 360` Biom-Gesteine.

### Noch offen / in Etappe 1–7 umzusetzen
1. **Etappe 1 — Chunk-Fundament & Ladefortschritt:** Chunk-Randnormalen (Seam-Fix), `DistantOcean`-Versatz gegen Z-Fighting, `MAX_CACHED_CHUNKS` nach Preset, persistente Objekt-Deltas (`world_objects.json`), steilere Steinhänge (`slab_flat`), **Ladefortschritt überall wo sinnvoll** (Startpreload mit %, Teleport/Region-Overlay, Streaming-Fortschritt im HUD, Speicher-Status, Hauptmenü-Startfeedback).
2. **Etappe 2 — 12 Biome:** `Sandgebirge` (`11`), `Zwergenwald` (`12`), Sub-Zonen (`get_subzone_type`), `+80` Gesteine (`440` gesamt).
3. **Etappe 3 — Assets & Baumzustände:** Eigene Silhouetten-Meshes für `dwarf_oak`, `dwarf_birch`, `dwarf_pine`, `ancient_gnarled`, `burned_tree`, `charred_tree`, `decayed_tree`, `stump`, `fallen_log`, `root_cluster` + Boden-Assets (`mushroom_cluster`, `moss_patch`, `fallen_leaves`, `twigs`, `dry_shrub`).
4. **Etappe 4 — Wetter (alle 9 Arten):** `Sonnenstrahlen/Klar`, `Bewölkt`, `Niesel`, `Regen`, `Gewitter` (3D-Blitze), `Nebel`, `Leichter Wind`, `Starker Wind`, `Tornado` (Warnphase, Trichter, lokale Zugkraft ohne Zerstörung) + sanfte `6,0 s`-Übergänge.
5. **Etappe 5 — Unterwelt (`Faust`, `Orvex`, Schätze & 7 Erze):** Nahtlose Zugänge, enge gewundene `Faust`-Höhlen, gewaltige `Orvex`-Kavernen, `OreCatalog.gd` (`Kohle`, `Kupfer`, `Eisen`, `Silber`, `Gold`, `Kristall`, `Umbrakit`), `CaveTreasureCatalog.gd`.
6. **Etappe 6 — Mehrstufiger Abbau:** `HarvestDurabilityCatalog.gd` (`Hand`/`Stein`/`Eisen`, kein Baum/Fels fällt nach 1 Hit), Wackeln, Späne, Kerbe, Rissstufen `1..3`, langsamer Umsturz (`~2,0 s`), persistenter Schaden/Stümpfe, Abbau-Fortschritt im HUD.
7. **Etappe 7 — Integration, Nachher-Metriken, `v0.11.0`-CI & blauer Abschlussbericht-PDF.**

---

## 4. Referenz-Abgleich (`Umbrakar/Referenzen/Umbrakar_Referenzen-Index.md`)
- `01_Referenzen-von-Erik`: Ist-Referenzvideos (Weltgenerierung & Wald/Wasser/Höhle) ausgewertet und in `v0.7..v0.10` verarbeitet.
- `02_Referenzen-von-KI`: Vorher/Nachher- & `v0.6..v0.10`-Screenshots als Vergleichsbasis vorhanden.
- `03_Bilderinnerungen`: Gezielte Ordner (`Baum`, `Berg`, `Felsen`, `Gras`, `Spielfigur`, `Spitzhacke`, `Steinarten`, `Wasser`, `Wetter`) sind angelegt; neue Live-Screenshots der Etappen 1–6 werden dort zusätzlich zu `Grafik-Referenzen` abgelegt.
