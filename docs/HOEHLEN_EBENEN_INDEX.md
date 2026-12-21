# Umbrakar: Hollow — Höhlen & Ebenen Bestandsliste & Index (`v0.17.0` · `Phase 3.18` / Phase 3 Teil 2)

Stand: **21.12.2026, 19:20 Uhr MEZ** · Ausgangsstand: **`v0.16.0` / `Phase 3.17`** (`487aaca` / `0b0ab9a`, CI `50848604562`, `480/480` Tests, Seed `482917305`)

> **Verbindlicher Status zu Teil 1 von Phase 3:** Teil 1 (Oberfläche, Biome, Chunk-Regel `9+12`) gilt als **„passt, aber nicht final“** — Nachbesserungen (`Zwergenwald`, `Flussufer`, `Schlucht`, RTX-3080-Live-Test) laufen weiter.  
> **Hin-Graben in die Hollow:** Bewusst **noch nicht** freigeschaltet (`hollow_dig_access_enabled = false` in `data/underground_layers.json`). Prüfung derzeit ehrlich über Debug-Zugang.

---

## 1. Bestandsliste der alten Unterwelt & Zuordnung (`Etappe 0`)

| Vorhandener Bestand | Ort / Tiefe bisher | Ehrliches Urteil | Neue Ebenen-Zuordnung & Begründung |
|---|---|---|---|
| **Hollow-Grottenportal** (`_hollow_entrance_wx/wz`) | Oberfläche (`>= SEA_LEVEL+3`) bis `Y=_hollow_chamber_y` | **behalten & einordnen** | **`Oberboden`** — lesbares horizontales Felsportal; führt durch die `Erdschicht` direkt in den `Fels`. |
| **Faust-Höhle** (`BIOME_FAUST_CAVE`) | `Y = 34..54` (eng, verwinkelt) | **einordnen (nicht doppelt bauen)** | **`Fels`** (`10–34 m` unter Oberboden) — passt exakt als natürliches, enges Höhlensystem neben Schächten & verlassenen Bunkern. |
| **Massive Trennschicht** | `Y = 26..33` (`8 m` massiv) | **behalten & umbauen** | Übergangszone **`Fels → Tiefenfels`** (trennt obere Höhlen von tiefen Kammern). |
| **Orvex-Kaverne** (`BIOME_ORVEX_CAVERN`, `_is_orvex_pocket`) | `Y = 13.5..42.5` (große Säulenhalle, `>= 180 m` vom Spawn) | **einordnen (nicht doppelt bauen)** | **`Tiefenfels` / Grenze zur `Kristalltiefe`** — riesige, seltene Kaverne mit Umbrakit-Vorkommen. |
| **Feuerhöhle** (`BIOME_FIRE_CAVE`) | `Y = 8..25` (Basaltboden, Lavakammern) | **umbauen / erweitern** | Vorgänger/Prototyp der neuen Ebene **`Hollow`** (`>= 84 m` Tiefe) — erweitert um seltene Orte `Lava-Graben`, `Hollow-Feuer-Wald`, `Feuerpilze`. |
| **OreCatalog (7 Erze)** | Kohle, Kupfer, Eisen, Silber, Gold, Kristall, Umbrakit | **behalten & verknüpfen** | Mit einstellbarer Erz-, Abbauzeit- und Werkzeug-Tabelle in `data/underground_layers.json` verknüpft. |
| **CaveTreasureCatalog (6 Schätze)** | Kristallcluster, Mineral, Reste, Lager, Relikt, Geode | **behalten** | Als Welt-Props in `Fels` (`Faust`), `Tiefenfels` (`Orvex`) und `Kristalltiefe` wiederverwendet. |
| **Vorgorth-Nest-Regel** (`is_vorgrath_nest_chunk`) | `5 %` je `70×70`-Sektor, `70`-Chunk-Sperrkreis | **einordnen & verschärfen** | **`Hollow` = Ursprung von Vorgorth**: konfigurierbar (`spawn_chance_per_chunk = 0.0004` ≈ `0,04 %`, *nur mit Nest!*). |

---

## 2. Einstellbare 6-Ebenen-Übersicht (`data/underground_layers.json`)

| # | Ebene | Tiefe (unter Oberboden) | Höhlen erlaubt? | Typische Orte | Licht / Temp. | Gefahren & Funde |
|---:|---|---|---|---|---|---|
| 0 | **Oberboden** | `0 – 2 m` | Nein (Oberfläche) | Grottenportal, Schachtköpfe, Bunkertüren | Tageslicht / `8..26 °C` | Orientierung, lesbare Eingänge |
| 1 | **Erdschicht** | `2 – 10 m` | **Nein (feste Regel!)** | Keine Höhlen, keine Räume | `0,22` / `10..14 °C` | Nur Erde, Wurzeln, Lehm als Übergang |
| 2 | **Fels** | `10 – 34 m` | Ja | `Faust`, Schächte (Natur/Mine/Eingestürzt), verlassene Bunker | `0,14` / `8..12 °C` | Kohle, Kupfer, Eisen, Fallschaden-Regel |
| 3 | **Tiefenfels** | `34 – 60 m` | Ja | Aktive geschützte Bunker (Forschung/Lager/Kommando/Zuflucht), `Orvex` | `0,10` / `6..10 °C` | Verriegelt, Alarm/Wachen-Regel (Phase 4), Eisen, Silber, Gold |
| 4 | **Kristalltiefe** | `60 – 84 m` | Ja | Kristallhöhlen & -kammern, Eisflächen | `0,34` (Kristallglühen) / `-12..-4 °C` | **Kälte** (`0,35 HP/s`), **Kristallregen** (`1,25 HP/s`), **hohe Mob-Dichte**, Kristall & Umbrakit |
| 5 | **Hollow** | `>= 84 m` (Basis `Y=0..16`) | Ja | `Lava-Graben`, `Hollow-Feuer-Wald` (hängend!), `Feuerpilze` | `0,24` (Glut/Pilze) / `28..72 °C` | **Lava** (`3,0 HP/s`), **Vorgorth nur mit Nest** (`0,04 %`/Chunk), Hin-Graben erst später |

---

## 3. Zielreferenz-Index (`docs/hoehlen-ebenen/` & Drive `03_Bilderinnerungen/Hoehlen-Ebenen/`)

| Ebene | Ortstyp | Zielbild (klar als Mockup!) | Ist-Beweis | Urteil | Datum |
|---|---|---|---|---|---|
| **Oberboden** | Grottenportal / Eingang | `Mockup_Ziel_01_Oberboden_Eingang_21-12-2026.jpg` | `Umbrakar_Ist_Gelaende_Hoehleneingang_Faust_21-12-2026.png` | **teilweise** | 21.12.2026 |
| **Erdschicht** | Feste Erde ohne Höhlen | `Mockup_Ziel_02_Erdschicht_Ohne_Hoehlen_21-12-2026.jpg` | Headless-Stichproben-Test (`0` Höhlen in `2..10 m`) | **passt (Regel)** | 21.12.2026 |
| **Fels** | Schacht & verlassener Bunker | `Mockup_Ziel_03_Fels_Schacht_Bunker_21-12-2026.jpg` | Vorhandene Faust-Kammer + Bunker-Regel vorbereitet | **teilweise** | 21.12.2026 |
| **Tiefenfels** | Aktiver Bunker & Orvex | `Mockup_Ziel_04_Tiefenfels_Aktiver_Bunker_21-12-2026.jpg` | `Umbrakar_Ist_Gelaende_Hoehleneingang_Orvex_21-12-2026.png` | **teilweise** | 21.12.2026 |
| **Kristalltiefe** | Kristallkammer, Kälte & Regen | `Mockup_Ziel_05_Kristalltiefe_Kammer_21-12-2026.jpg` | Daten- & Gefahrenregeln in `data/underground_layers.json` | **teilweise** | 21.12.2026 |
| **Hollow** | Lava-Graben, Feuer-Wald, Pilze | `Mockup_Ziel_06_Hollow_Orte_21-12-2026.jpg` | Feuerhöhlen-Prototyp + seltene POI-Regel vorbereitet | **teilweise** | 21.12.2026 |
