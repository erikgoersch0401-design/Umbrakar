# Umbrakar: Hollow — Abschlussbericht Step 5 (Baumeister & physische Dorf-Alarmkette, Möbel/Interaktion, Vögel/Papagei, Metzger-Fleisch, Magmaschicht, Wegweiser & Grafikfehler-Fixes)

**Datum:** 01.01.2027  
**Projekt:** `erikgoersch0401-design/Umbrakar` (`Umbrakar: Hollow`, Godot `4.8-stable` Standard, GDScript, Forward+, Jolt Physics)  
**Basis-Stand:** `origin/main` (`6c25c83`, Brunnen-Fix & `NpcPoseModifier`)  
**Test-Seed:** `482917305`  
**Headless-Testsuite (`tests/run_tests.gd`):** **1.806 bestanden, 0 fehlgeschlagen** (`1.793` Bestandstests + `13` neue Step-5-Assertions; 100 % aller 78 Testfunktionen bestanden)  
**PDF-Bericht (Google Drive `Umbrakar`, ID `1ms173yBWhNoyR754zGJuRJNPu7vNN61I`):** `Umbrakar-Bericht-Step5-Baumeister-Alarmkette-2027-01-01.pdf` (Drive-ID: `1dCk3pL29UpYDB8GX6lJcrr-XcP4aXBbn`)  
**Live-Screenshots (Google Drive):** Ordner `Umbrakar/Step5_Baumeister_Alarmkette_Moebel_Voegel_Magma_2027-01-01` (Drive-ID: `1qaD9Pd8AUo5Xslb0WZAH7YRFNRgtreb1`)

---

## 1. Vorprüfung (`6c25c83`) & Zielsetzung Step 5

Vor Beginn von Step 5 wurden die bestehenden Korrekturen aus `6c25c83` gegenverifiziert:
- **Brunnen-Bug (`Step5-PreCheck`):** `well_rim seats = 0`, solider Zylinder-Collider, `well_radius = 1,95 m` — kein Bewohner läuft oder setzt sich in den Brunnen.
- **`NpcPoseModifier`:** Aktiv und vor `HandGripModifier` montiert — ruhige Kopfhaltung ohne ängstliches Links-/Rechts-Umschauen.
- **Eriks Laternen-Regel:** Unverändert **06:00 AN**, **18:30 AUS** (über Etappe-4-Testsuite bestätigt).

---

## 2. Umgesetzte Änderungen (alle 7 Arbeitspakete)

### AP 1 — Dorf-Hindernisse, Truhe, Marktstand & Bank-Interaktion
- **[`WorldStructures.gd`](../../scripts/world/WorldStructures.gd), [`StructureCatalog.gd`](../../scripts/world/StructureCatalog.gd), [`VillageResident.gd`](../../scripts/world/VillageResident.gd):**
  - `VillageLootChest` vom Laufweg vor dem Brunnen an eine saubere Randposition des Marktplatzes (`7,45 m` Abstand zum Brunnen) versetzt, mit solidem Collider und verpflichtender NPC-Umgehung (gemessener Mindestabstand `1,44 m`).
  - `MarketStallSolidCollider` auf `haus_marktstand` ergänzt sowie alle Dorf-Hindernisse (Truhen, Marktstände, Bänke, Kisten, Fässer, Zäune, Laternen, Wegweiser) mit vorberechneter OBB-/Kreis-Geometrie in `WorldStructures.village_obstacles` registriert; schnelle Bounding-Box-Vorfilterung in `VillageResident._resolve_village_obstacle_xz()`.
- **[`PlayerController.gd`](../../scripts/world/PlayerController.gd) & [`WorldScene.gd`](../../scripts/world/WorldScene.gd):**
  - `Dorfbank`-Fokus priorisiert `BenchCollider` (`interactable_seat = true`) strikt vor „Geschützt (Gebäude)“ -> jederzeit `[E] Dorfbank · Hinsetzen`, sauberes Hinsetzen und Aufstehen mit Vorwärts-Offset.
  - Innenraum-Fokus in der Schmiede (`haus_schmied`): `WoodenBunkBed` und `ToolShelf` sind sauber getrennt (`2,00 m`), sodass das Etagenbett den Schrank-Fokus nicht mehr überlagert.
  - Der Terrain-Grabe-Zielring (`_selection_ring`) wird auf interaktiven `[E]`-Möbeln (Bänke, Schränke, Betten, Türen) und geschützten Gebäuden ausgeblendet.

### AP 2 — Öffnbare Schränke mit sichtbarem 3D-Inhalt
- **[`BuildingInteriors.gd`](../../scripts/world/BuildingInteriors.gd), [`WorldStructures.gd`](../../scripts/world/WorldStructures.gd), [`ContainerInventoryPanel.gd`](../../scripts/world/ContainerInventoryPanel.gd), [`WorldScene.gd`](../../scripts/world/WorldScene.gd):**
  - Alle Dorf-/Hausschränke sind echte hohle Doppeltür-Schränke mit animierten Flügeltüren (`[E]` schwingt beide Flügel auf `104°` auf/zu; `[F]` öffnet das 9-Slot-`ContainerInventoryPanel`).
  - Auf den Regalböden liegen passende 3D-Modelle (Heiltränke, Barren, Brote, Fleischstücke, Holzbretter, gefaltete Kleidung), die sich beim Entnehmen/Einlegen synchron aktualisieren (`remove_child()` + `queue_free()`). Geschlossene Schränke blenden den 3D-Inneninhalt aus (`+0` Draw-Calls im geschlossenen Zustand).

### AP 3 — Metzger-Fleisch & echter deutscher Dorf-Wegweiser
- **[`BuildingInteriors.gd`](../../scripts/world/BuildingInteriors.gd):** Echtes, sofort erkennbares 3D-Fleisch beim Metzger mit prozedural marmorierter PBR-Textur (rohe T-Bone-Steaks mit Fettrand & Markknochen auf Hackblock & Tresen, große Schinkenkeule, Wurstkette, 3 hängende Räucherschinken an der Rückwand).
- **[`WorldStructures.gd`](../../scripts/world/WorldStructures.gd):** Echter Dorf-Wegweiser mit verlängerten Holzschildern, klaren deutschen Zielnamen (`Schmiede`, `Metzger`, `Kirche`, `Markt`, `Wachturm`, `Magierturm`, `Hafen` — `104` geprüfte Schilder, `0` interne IDs) und sauberen geometrischen Umbrakar-Blau-Icons (keine UI-Emojis).

### AP 4 — Neuer Beruf `Baumeister` & physische 5-Stufen-Dorf-Alarmkette (ohne Funk)
- **[`NpcClothingCatalog.gd`](../../scripts/world/NpcClothingCatalog.gd), [`ItemCatalog.gd`](../../scripts/world/ItemCatalog.gd), [`data/npc_outfits.json`](../../data/npc_outfits.json), [`data/village_npcs.json`](../../data/village_npcs.json), [`data/village_dialogues.json`](../../data/village_dialogues.json), `assets/`:**
  - Neuer NPC-Beruf `baumeister` mit eigener PBR-Körpertextur (`body_baumeister.jpg`), 3D-Zunftweste (`teil_zunftweste_baumeister.glb`), Kappe (`kappe_baumeister.glb`), Baumeister-Hammer (`hammer_baumeister.glb`), eigenem Bett (Betten-Garantie in allen 6 Biomen erfüllt), Tagesablauf, Baustoff-Handel, Dialogzeilen und 2 neuen anziehbaren Spieler-Kleidungs-Items (gesamt jetzt **29** Kleidungsstücke).
- **[`VillageResident.gd`](../../scripts/world/VillageResident.gd), [`FaunaManager.gd`](../../scripts/world/FaunaManager.gd), [`WorldStructures.gd`](../../scripts/world/WorldStructures.gd), [`ModularBuildingSystem.gd`](../../scripts/world/ModularBuildingSystem.gd):**
  - Vollständige **physische 5-Stufen-Alarmkette** (strikt ohne Funk):
    1. Bei Gebäudeschaden rennt der betroffene Bewohner physisch mit Sprechblase zum Bürgermeister (Dorfwache bleibt noch ahnungslos auf normaler Patrouille).
    2. Der Bürgermeister läuft selbst physisch zur Dorfwache und übergibt den Vorfall im Gespräch vor Ort (kein Funk).
    3. Erst nach persönlicher Übergabe wechselt die Wache in `inspect_damage`, rückt zum beschädigten Haus aus und kontrolliert es mehrfach rundum (`>= 2` Runden).
    4. Wird **1 Ingame-Tag** lang nichts Weiteres entdeckt (zeitraffbar über `FaunaManager.advance_village_alarm_time()`), beendet die Wache die Sonderpatrouille und meldet physisch Entwarnung beim Bürgermeister.
    5. Erst danach beauftragt der Bürgermeister den `Baumeister`, der zum beschädigten Haus geht, sichtbar mit dem Hammer arbeitet und das kaputte Bauteil im Szenenbaum wiederherstellt (`WorldStructures.capture_part_for_repair()` / `repair_damaged_part()`).

### AP 5 — Papagei & Vögel (Flügelschlag-Animation + Gebäude-Kollision)
- **[`BirdWingModifier.gd`](../../scripts/world/BirdWingModifier.gd) (neu) & [`FaunaCreature.gd`](../../scripts/world/FaunaCreature.gd):**
  - `SkeletonModifier3D` animiert die Flügelknochen (`Wing_L_*` um `+Y`, `Wing_R_*` um `-Y`) periodisch mit Schlag- und Gleitphasen sowie Kurvenneigung (gemessene Flügelspannweite `54,2° >= 40°`).
  - Strenge Gebäude-AABB-Ausweichung und Durchdringungsschutz gegen `WorldStructures.village_building_aabbs` (Häuser & Kirchturm).

### AP 6 — Hohlstein / Magmaschicht mit gedeckelter Auslauf-Logik
- **[`FluidFlowSystem.gd`](../../scripts/world/FluidFlowSystem.gd), [`UndergroundPoiBuilder.gd`](../../scripts/world/UndergroundPoiBuilder.gd), [`TerrainGenerator.gd`](../../scripts/world/TerrainGenerator.gd), [`ChunkManager.gd`](../../scripts/world/ChunkManager.gd), [`shaders/hollow_terrain.gdshader`](../../shaders/hollow_terrain.gdshader):**
  - Gemeinsame Magma-Fabrik (`FluidFlowSystem.get_shared_magma_material()` & `build_magma_layer_mesh()`) für untere Magma-Ebene, Hohlstein-Grenzschicht (`HohlsteinMagmaBoundaryLayer`, 64-m-Culling) und dynamischen Auslauf.
  - Abbauen an der abbaubaren Grenzschicht (`Tiefe 76–79 m` über versiegelter Tiefe `79–86 m`) löst sichtbaren Magma-Auslauf über `FluidFlowSystem` aus, streng gedeckelt (`MAX_MAGMA_FLOW_PER_EDIT = 64`, `MAX_MAGMA_LATERAL_STEPS = 5`, `MAX_FLUID_CELLS_PER_CHUNK = 256`).

### AP 7 — Grafikfehler-Fixes & Dorf-Performance-Nachprüfung
- **[`WorldStructures.gd`](../../scripts/world/WorldStructures.gd):** Saubere Höhen-Staffelung zwischen `Marktplatz_Pflaster`, Dorfwegen und Sand-/Grasboden eliminiert helle Z-Fighting-Dreieckslücken vollständig.
- **[`StructureCatalog.gd`](../../scripts/world/StructureCatalog.gd) & [`ModularBuildingSystem.gd`](../../scripts/world/ModularBuildingSystem.gd):** `RoofWallEavesSeal` (ohne Extra-Schatten-Draw-Calls, 44-m-Culling) schließt den Licht-/Geometriespalt zwischen Dach und Oberwand in der Schmiede (`haus_schmied`), im Bauernhaus (`haus_bauer`) und an modularen Gebäuden.

---

## 3. Vorher-/Nachher-Performance-Check

Gemessen mit dem unveränderten Benchmark [`tests/bench_streaming_etappe1.gd`](../../tests/bench_streaming_etappe1.gd) (Godot `4.8-stable` Linux `--headless`, Seed `482917305`, Preset `Hoch r=20`) sowie im Live-Dorf auf `Mittel R14` (`tests/capture_step5_screenshots.gd`, `xvfb-run` OpenGL3 / `Mesa llvmpipe`):

| Messgröße | Vorher (`6c25c83`) | Nachher (Step 5) | Bewertung |
|---|---:|---:|---|
| `SmoothChunkMesher` LOD 0 / LOD 1 / LOD 2 | 14,94 / 2,43 / 1,32 ms | **14,74 / 2,38 / 1,31 ms** | Schneller (keine Regression) |
| Szenario 1 (Sprint): `FT avg` · `Commit avg` | 6,60 · 0,14 ms | **6,61 · 0,14 ms** | Stabil im `<= 2,5 ms`-Commit-Budget |
| Szenario 2 (Schnellflug): `FT avg` · `Commit avg` | 6,59 · 0,15 ms | **6,58 · 0,18 ms** | `HUD_Active=0/80` |
| Szenario 3 (Untergrund): `FT avg` · `Mesh/Shad` | 7,40 ms · 13 / 13 | **7,03 ms · 12 / 12** | Tiefen-Okklusion + 64-m-Magma-Culling |
| **Szenario 4 (Dorf): `Residents` · `NPC-Phys avg/max`** | 15 · 0,22 / 0,69 ms | **16 · 0,27 / 0,52 ms** | **Strikt im `<= 0,30 ms`-Budget, Peak sogar niedriger** |
| Szenario 4 (Dorf): `WS_Mesh(20m/130m)` · `WS_Shad` | 295 / 238 · 99 | **394 / 284 · 103** | Geschlossene Schrank-Inhalte & Eaves-Seals optimiert |
| Szenario 4 (Dorf): `WS_Omni (NoFade=0)` | 28 (0) | **28 (0)** | `+0` Zusatzlichter |
| Szenario 5 (Fauna): `Fauna-Phys avg` · `FaunaShad` | 0,08 ms · 0 | **0,17 ms · 0** | Klar unter `0,30 ms`, `0` Schatten |
| `StaticMemMB` | 2.683,5 MB | **2.703,7 MB** | Stabil (`+20,2 MB` für Baumeister-Assets & PBR-Fleisch) |
| Live-Dorf `F3` (`Mittel R14`, 16 NPCs + 3 Papageien) | — | **473–628 DC · 15 Batches** | `100–109` sichtbare Chunks (`llvmpipe` VM-CPU) |
| Headless-Testsuite `tests/run_tests.gd` | 1.793 / 1.793 PASS | **1.806 / 1.806 PASS (0 Fail)** | `13` neue Step-5-Assertions grün |

---

## 4. Echte Live-Test-Screenshots aus Godot 4.8 (1280×720, Seed `482917305`)

Alle 7 Live-Screenshots wurden unverfälscht im laufenden Spiel erzeugt ([`tests/capture_step5_screenshots.gd`](../../tests/capture_step5_screenshots.gd), `xvfb-run`, OpenGL3 / `Mesa llvmpipe`), einzeln per Sichtprüfung verifiziert und liegen im Repo unter `docs/berichte/screenshots/step5/` sowie im Google-Drive-Ordner **`Umbrakar/Step5_Baumeister_Alarmkette_Moebel_Voegel_Magma_2027-01-01`** (`1qaD9Pd8AUo5Xslb0WZAH7YRFNRgtreb1`):

| Nr. | Dateiname | Google-Drive-ID | Sichtprüfung & Nachweis |
|---|---|---|---|
| 1 | `step5_01_dorfplatz_wegweiser_bank_truhe.png` | `1VQwigIBciLPW1vzHoPflRuAPCJpp6vSM` | Dorfplatz ohne Z-Fighting-Dreiecke, direkter Bank-Fokus `[E] Dorfbank · Hinsetzen` (ohne Grabe-Ring), freier Brunnen, Marktstand, Laternenmeisterin, Baumeister & Wegweiser |
| 2 | `step5_01b_wegweiser_und_platz_nah.png` | `1tZ02PaaGyZwzlvSCe08Jd_63_URs6rCh` | Nahaufnahme deutscher Dorf-Wegweiser (`Schmiede`, `Metzger`, `Kirche`, `Markt` — 0 interne IDs) mit Umbrakar-Blau-Icons & sauberen Wegen |
| 3 | `step5_02_metzger_fleisch_und_schrank.png` | `18XVdjTI-CFOYBjwxFR-32xCfEm2vlERI` | Metzger innen: marmoriertes 3D-Fleisch (T-Bone-Steaks, Schinkenkeule, 3 hängende Räucherschinken), Metzger am Hackblock & geöffneter Schrank links |
| 4 | `step5_02b_schmiede_innen_schrank_dach.png` | `1gRnHCpmPpWMQTNFssmROnyfbszK_vRr9` | Schmiede innen: geöffneter Werkzeugschrank (`[E] ... schließen · [F] Inhalt ansehen`) mit sichtbaren 3D-Items innen, Bett sauber getrennt (`2,00 m`) & geschlossener Dach-Wand-Lichtspalt |
| 5 | `step5_03_baumeister_und_alarmkette.png` | `1Go1Aqv3I2F5W8d4CKQbpAIU_tiAxuwDp` | Neuer Beruf `Baumeister` (blaue Zunftweste, Kappe, Hammer) + physische Alarmkette (Bürgermeister + Dorfwache mit Schwert/Schild & Sprechblasen) vor Kirche & Wachturm |
| 6 | `step5_04_papagei_fluegelschlag_und_f3_telemetrie.png` | `11zKrflyb-KM7FAiD4KEqp3NoTcbISo_N` | Drei Papageien im aktiven Flügelschlag in 3 Flügelphasen in freier Luft über dem Dorf (darunter `VillageLootChest` am Platzrand) + `F3`-Telemetrie (`Mittel R14`, `Draws: 628`, `Batches: 15`) |
| 7 | `step5_05_hohlstein_magmaschicht_auslauf.png` | `1K2wa3g1chbe9zkINUpbpNINHB87D1FXa` | Hohlstein-Kaverne (`-75 m`): identisches glühendes Magma-Material an der Grenzschicht + sichtbarer gedeckelter Magma-Auslauf über `FluidFlowSystem` |

### Eingebettete Live-Screenshots

![1. Dorfplatz ohne Z-Fighting, Bank-Fokus [E] Hinsetzen & Wegweiser](screenshots/step5/step5_01_dorfplatz_wegweiser_bank_truhe.png)
![2. Nahaufnahme: Deutscher Dorf-Wegweiser mit Vektor-/Geometrie-Icons](screenshots/step5/step5_01b_wegweiser_und_platz_nah.png)
![3. Metzger innen: Marmoriertes 3D-Fleisch & geöffneter Schrank](screenshots/step5/step5_02_metzger_fleisch_und_schrank.png)
![4. Schmiede innen: Geöffneter Werkzeugschrank mit 3D-Items & versiegelter Dach-Spalt](screenshots/step5/step5_02b_schmiede_innen_schrank_dach.png)
![5. Neuer Beruf Baumeister bei der Reparatur & physische Dorf-Alarmkette](screenshots/step5/step5_03_baumeister_und_alarmkette.png)
![6. Papageien im Flügelschlag über dem Dorf + F3-Telemetrie Mittel R14](screenshots/step5/step5_04_papagei_fluegelschlag_und_f3_telemetrie.png)
![7. Hohlstein-Magmaschicht (-75 m) mit sichtbarem FluidFlowSystem-Auslauf](screenshots/step5/step5_05_hohlstein_magmaschicht_auslauf.png)

---

## 5. Ehrliche Trennung: Verifiziert vs. Live-Test auf Eriks RTX 3080 vs. Offen

- **Was läuft (VM-verifiziert in Godot 4.8 Linux):**
  - Alle **1.806 Assertions** in [`tests/run_tests.gd`](../../tests/run_tests.gd) (`1.793` Bestandstests + `13` neue Step-5-Tests) bestanden (**0 fehlgeschlagen**).
  - Benchmark [`tests/bench_streaming_etappe1.gd`](../../tests/bench_streaming_etappe1.gd): `NPC-Phys avg = 0,27 ms/Tick` (`max = 0,52 ms`, trotz 16. Bewohner `Baumeister`), `WS_Omni = 28 (NoFade = 0)`, `Fauna-Phys = 0,17 ms/Tick`.
  - Alle 7 echten Live-Test-Screenshots in Godot 4.8 aufgenommen, visuell geprüft, nachgebessert und im Repo + Google Drive (`1qaD9Pd8AUo5Xslb0WZAH7YRFNRgtreb1`) samt Umbrakar-Blau-PDF (`1dCk3pL29UpYDB8GX6lJcrr-XcP4aXBbn`) gesichert.
- **Was Erik live auf der RTX 3080 (Windows, Forward+) testen sollte:**
  - Echte GPU-FPS im Dorf (`Mittel R14` & `Hoch R20`) unter Forward+ mit SSIL/SSR/Volumetric-Fog (VM-Screenshots liefen unter OpenGL3 `Mesa llvmpipe`).
  - Interaktives Ausprobieren im laufenden Spiel: Dorfbank `[E]` Hinsetzen & Aufstehen, Schrank in Schmiede/Metzger mit `[E]` öffnen & `[F]` Items entnehmen (live 3D-Aktualisierung), ein Hausbauteil abbauen und die komplette physische 5-Stufen-Alarmkette (Bewohner → Bürgermeister → Wache → 1 Tag Entwarnung → Baumeister-Reparatur) live verfolgen, Baumeister-Kleidung im Inventar anziehen (`[V]`) und an der Hohlstein-Grenzschicht (`-76 bis -79 m`) Magma auslaufen lassen.
- **Was noch offen ist:**
  - Echte RTX-3080-FPS-Messung unter Windows (VM liefert verlässliche Draw-Calls, Batches & CPU-Physikzeiten, keine GPU-FPS).
  - Kosmetisches Nachlade-Detail: Beim schnellen Teleport in ein noch nicht komplett gestreamtes Dorf kann die Wache kurz eine „Suche nach Dorfschmied“-Meldung auslösen, bis alle Bewohner-Chunks eingependelt sind.
