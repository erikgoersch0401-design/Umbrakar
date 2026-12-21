# Umbrakar: Hollow — 3D-Asset-Wunschliste (`.glb`, Prio 1)

Stand: **21.12.2026** · Ziel-Stil: **The Forest 2 / Satisfactory / Valheim** (realistisch, natuerlich, kein Minecraft-/Block-Look)

> **Google-Drive-Upload-Ordner:** `Umbrakar/3D-Assets` (ID: **`1XCzwwTLJ9xeSmtMoPXKD4ZmSGUJuMIVP`**)
> - `01_Felsen`: `1-fomlJ2uhMU6PHgHUABojS4bc_W4pruK`
> - `02_Baeume`: `121unuzR50CsEMc_C1E15-HZrSrLt_kTP`
> - `03_Bodenbewuchs`: `1MVxPDcb_WZBXStXe3ttQhR0G7of-8laI`
> - `04_Spezial-Biome`: `1jWgUgW4bLegmNihb5A_8vtZ8SDcSy5O5`
> - `05_Hoehlen-Props`: `1p6lD4880JWgRgKDRJa8Zqu8cfaHWKIq1`

---

## Technische Pflicht-Specs (damit die Dateien sofort in Godot 4.8 `MultiMeshInstance3D` funktionieren)

- **Format:** binaeres **`.glb`** (glTF 2.0)
- **Achsen & Ausrichtung:** **Y-Up** (Standard Godot/glTF)
- **Pivot / Nullpunkt:** **exakt unten in der Mitte (Boden/Fuss-Punkt `Y = 0`)** — bei haengendem `prop_hollow_feuerbaum_haengend.glb` oben am Wurzelansatz
- **Groesse:** reale Meter-Masse (Fels ca. `1,5–4 m`, Baum ca. `8–16 m`, Gras/Farn ca. `0,4–1,2 m`)
- **Texturen:** **PBR embedded im `.glb`** (`1K–2K`: BaseColor/Albedo, Normal, Roughness — bei Blaettern/Gras Alpha-Cutout)
- **Polycount-Budgets (Low-/Mid-Poly fuer fluessiges Streaming):**
  - Felsen: **`800 – 2.500 Tris`**
  - Baeume: **`3.000 – 8.000 Tris`**
  - Bodenbewuchs: **`200 – 900 Tris`**
  - Hoehlen-/Bunker-Props: **`1.000 – 4.000 Tris`**
- **Animation / Rigging:** **keine** noetig (statische Meshes; Wind machen wir im Godot-Shader, Umsturz-Physik ueber `FallenTree.gd`).
- **Dateiname:** exakt wie unten in den Tabellen (Kleinbuchstaben, Unterstriche, `.glb`).

---

## Welle 1 — Groesster Sofort-Hebel (Oberflaeche & Berge) — **zuerst erstellen**

### `01_Felsen` (`1-fomlJ2uhMU6PHgHUABojS4bc_W4pruK`)
| Dateiname | Beschreibung (Prompt-Idee) | Groesse | Polycount |
|---|---|---|---|
| `rock_granit_01.glb` | Kantiger, verwitterter Alpen-Granitblock mit feinen Rissen & leichtem Moos oben | 2,5–3,5 m | 1.000–2.200 Tris |
| `rock_granit_02.glb` | Flache, breit geschichtete Granit-Felsbank (Terrassen-Kante) | 3,5–5,0 m | 1.200–2.500 Tris |
| `rock_granit_03.glb` | Markanter, leicht schraeger Felsbrocken fuer Haenge & Bergfuss | 1,8–2,8 m | 800–1.800 Tris |
| `rock_scree_cluster.glb` | Kleines Geröll-/Schuttfeld-Cluster aus 6–10 eckigen Steinen (ein Mesh) | 2,0–3,0 m | 900–2.000 Tris |
| `rock_sandstein_01.glb` | Horizontal geschichteter, warmer Sandsteinfels (Sandgebirge) | 2,2–3,5 m | 1.000–2.200 Tris |

### `02_Baeume` (`121unuzR50CsEMc_C1E15-HZrSrLt_kTP`)
| Dateiname | Beschreibung (Prompt-Idee) | Groesse | Polycount |
|---|---|---|---|
| `tree_fichte_01.glb` | Realistische Alpen-Fichte mit abgestuften Nadel-Etagen, rauer Rinde & leicht gespreiztem Wurzelfuss | 11–14 m | 4.000–7.500 Tris |
| `tree_kiefer_01.glb` | Knorrige Bergkiefer mit leicht gebogenem Stamm & luftiger Krone | 9–12 m | 3.500–7.000 Tris |
| `tree_buche_01.glb` | Kraeftige Buche mit glatt-grauer Rinde & breiter, lichtdurchlaessiger Laubkrone | 10–13 m | 4.000–8.000 Tris |
| `tree_eiche_01.glb` | Alte Eiche mit dickem, gefurchtem Stamm & weit ausladenden Aesten | 11–14 m | 4.500–8.000 Tris |

### `03_Bodenbewuchs` (`1MVxPDcb_WZBXStXe3ttQhR0G7of-8laI`)
| Dateiname | Beschreibung (Prompt-Idee) | Groesse | Polycount |
|---|---|---|---|
| `plant_farn_01.glb` | Natuerlicher Waldfarn-Horst mit leicht gebogenen Wedeln (Alpha-Cutout) | 0,7–1,0 m | 300–800 Tris |
| `plant_gras_cluster_01.glb` | Dichtes Wiesen-/Berggras-Bueschel in unterschiedlichen Halmhoehen | 0,4–0,6 m | 200–500 Tris |
| `plant_wildblumen_01.glb` | Gemischter Alpenblumen-Horst (Gaensebluemchen, gelbe & violette Blueten) | 0,35–0,55 m | 250–700 Tris |

---

## Welle 2 — Spezial-Biome (`04_Spezial-Biome`: `1jWgUgW4bLegmNihb5A_8vtZ8SDcSy5O5`)

| Dateiname | Biom | Beschreibung | Groesse | Polycount |
|---|---|---|---|---|
| `tree_glimmer_glas_01.glb` | Glimmer-Hain | Verzweigter, transparenter Glas-/Kristallbaum, sanftes Cyan-Violett | 6–10 m | 2.500–6.000 Tris |
| `prop_futuro_monolith_01.glb` | Futuro-Sektor | Verwitterter, leicht schraeger Schiefer-/Metall-Monolith mit duenner Cyan-Fuge | 4–7 m | 800–2.200 Tris |
| `prop_kristall_cluster_01.glb` | Kristallstrand / Kristalltiefe | Kantiges Quarz-/Cyan-Kristallbuendel auf kleinem Felssockel | 1,5–2,8 m | 600–1.800 Tris |
| `tree_ascheforst_verkohlt_01.glb` | Ascheforst | Verkohlter, blattloser Baumstamm mit geschwungenen verbrannten Aesten | 7–11 m | 2.000–5.000 Tris |
| `tree_zwergen_knorre_01.glb` | Zwergenwald | Niedriger, bemooster, stark verwachsener Knorrenbaum | 4–6 m | 3.000–6.500 Tris |

---

## Welle 3 — Hoehlen & 6 Unterwelt-Ebenen (`05_Hoehlen-Props`: `1p6lD4880JWgRgKDRJa8Zqu8cfaHWKIq1`)

| Dateiname | Ebene | Beschreibung | Groesse | Polycount |
|---|---|---|---|---|
| `prop_schacht_leiter_01.glb` | Fels | Verwitterte Holz-Minenleiter mit eisernen Sprossen/Haltern (modular stapelbar) | 3,0 m hoch | 400–1.200 Tris |
| `prop_bunker_tuer_verlassen.glb` | Fels | Alte, verrostete Stahl-Bunkertuer im Betonrahmen, leicht angelehnt | 2,4 × 3,2 m | 1.000–2.800 Tris |
| `prop_bunker_tuer_aktiv.glb` | Tiefenfels | Massive verschlossene Sicherheits-Stahltuer mit Warnlicht-Gehaeuse & Kabeln | 2,6 × 3,4 m | 1.500–3.800 Tris |
| `prop_hollow_feuerbaum_haengend.glb` | Hollow | Von der Decke haengender, verkohlter Feuerbaum (Wurzeln oben, glimmende Krone unten) | 6–9 m | 2.500–5.500 Tris |
| `prop_hollow_feuerpilz_plattform.glb` | Hollow | Riesiger, flacher, warm leuchtender Feuerpilz — oben begehbar als Plattform | 4–6 m breit | 1.200–3.000 Tris |

---

**Sobald du die ersten `.glb`-Dateien in Google Drive (`Umbrakar/3D-Assets/...`) hochgeladen hast**, ziehe ich sie automatisch ins Repo (`assets/models/`), pruefe Pivot/Groesse/Polycount und tausche unsere Code-Meshes direkt in `HollowRocks.gd` / `HollowFoliage.gd` gegen echte `MultiMeshInstance3D`-`.glb`s aus.
