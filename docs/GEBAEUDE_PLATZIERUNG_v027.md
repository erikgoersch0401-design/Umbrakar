# Gebäude- & Struktur-Platzierung (Auswertung v0.27.0)

Stand: **23.12.2026** · Quelle: `Umbrakar/3D-Assets/06_Strukturen_Minen_Tresor` & `07_Dorf_Haeuser` (`INDEX_3D_ASSETS_v2.md`)

## 1. Einordnung gegen Biome & Zielreferenzen

| Datei (`.glb`) | Maße (B×H×T) | Ziel-Biom / Ebene | Platzierungsregel | Referenz |
| :--- | :--- | :--- | :--- | :--- |
| `haus_kirche_zwei_boegen.glb` | `8,59 × 12,87 × 10,21 m` | `Wiesen & Hochland`, `Buchenwald`, `Bergwiese` | **Dorf-Zentrum**, mit blauem Altar-Punktlicht innen | `05_dorf_haeuser_und_zwei_boegen_tempel.png` |
| `haus_marktstand.glb` | `4,62 × 3,09 × 2,71 m` | `Wiesen & Hochland`, `Buchenwald`, `Bergwiese` | **Dorf-Platz**, neben Schmied & Heiligtum | `05_dorf_haeuser_und_zwei_boegen_tempel.png` |
| `haus_schmied.glb` | `9,56 × 6,73 × 6,13 m` | `Wiesen & Hochland`, `Buchenwald`, `Bergwiese` | **Dorf-Platz**, warmes Schmiede-Feuerlicht | `05_dorf_haeuser_und_zwei_boegen_tempel.png` |
| `haus_bauer.glb` | `7,68 × 6,07 × 6,60 m` | `Wiesen & Hochland`, `Buchenwald`, `Bergwiese` | **Dorf-Rand**, flaches Fundament (`<= 2,2 m` Gefälle) | `05_dorf_haeuser_und_zwei_boegen_tempel.png` |
| `haus_zauberer.glb` | `6,61 × 12,79 × 6,61 m` | `Wiesen & Hochland`, `Buchenwald`, `Glimmer-Hain` | **Dorf-Rand / leichte Anhöhe**, blau-goldener Dachkristall | `05_dorf_haeuser_und_zwei_boegen_tempel.png` |
| `iglu_begehbar.glb` | `5,90 × 3,25 × 7,30 m` | `Frosttundra`, `Gebirge` (`temp < 0 °C`) | **Kalte Zone**, flache Schneefläche, warmes Innenlicht | `04_iglu_schacht_schienen_tresor.png` |
| `schacht_eingang.glb` | `6,98 × 4,91 × 4,35 m` | `Wiesen & Hochland`, `Bergwiese`, `Gebirge` | **Übergang Oberwelt → Fels**, Laternen-Punktlicht | `Mockup_Ziel_01/03` & `04_iglu_schacht...` |
| `schiene_gerade.glb` | `1,56 × 0,22 × 2,00 m` | Direkt vor `schacht_eingang.glb` | `1,00 m` Spurweite, nahtloses `2,00 m`-Raster | `04_iglu_schacht_schienen_tresor.png` |
| `schiene_kurve_90.glb` | `3,28 × 0,22 × 3,28 m` | Anschluss an `schiene_gerade.glb` | 90°-Abzweig auf gleicher Höhe | `04_iglu_schacht_schienen_tresor.png` |
| `schiene_prellbock.glb` | `1,56 × 0,90 × 1,54 m` | Gleisende | Schließt die Schienenstrecke sauber ab | `04_iglu_schacht_schienen_tresor.png` |
| `tresor_tuer_rahmen.glb` | `2,24 × 2,58 × 0,48 m` | `Tiefenfels` / Bunker / `Orvex` | Fester Bunker-Eingangsrahmen | `Mockup_Ziel_04_Tiefenfels_Aktiver_Bunker` |
| `tresor_tuer_blatt.glb` | `1,77 × 2,22 × 0,31 m` | Exakt am Rahmen eingehängt | Linke Scharnierachse `(-0.82, -0.19, 0)` (`4 mm` Spaltmaß) | `04_iglu_schacht_schienen_tresor.png` |

## 2. Konsole (`F1`) zum sofortigen Testen
- `dorf` — Teleportiert auf den Dorfplatz (*Bund der Zwei Bögen*, Schmied, Zauberer, Bauer, Marktstand)
- `mine` — Teleportiert vor den Minenschacht-Eingang inkl. Schienenstrecke & Prellbock
- `iglu` — Teleportiert zum begehbaren Iglu in der `Frosttundra` / kalten Zone
- `tresor` — Teleportiert vor das eingehängte Eisen-Tresor-Tor (`38°` geöffnet)

## 3. Technische Umsetzung
- [`scripts/world/StructureCatalog.gd`](../scripts/world/StructureCatalog.gd) — Katalog, Mesh-Cache, Gelände-Ebenheitsprüfung (`evaluate_site_placement`)
- [`scripts/world/WorldStructures.gd`](../scripts/world/WorldStructures.gd) — Deterministisches Platzieren aller Gebäude, Begehbarkeit per `create_trimesh_collision()` & Innenraum-Lichter
- **Ehrlich offen:** Automatische Dorf-Streulage in jedem Biom-Cluster und interaktives Öffnen/Schließen der Tresor-Tür per Taste `E` sind als nächster Ausbauschritt offen.
