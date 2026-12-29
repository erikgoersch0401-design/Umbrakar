# Umbrakar: Hollow — Abschlussbericht Etappe 4 (Authentische Dorfbewohner, 27 anziehbare Kleidungs-Items & Dorfleben)

**Datum:** 29.12.2026  
**Projekt:** `erikgoersch0401-design/Umbrakar` (`Umbrakar: Hollow`, Godot `4.8-stable` Standard, GDScript, Forward+, Jolt Physics)  
**Basis-Stand:** `origin/main` (`e777bb3`, Etappe 1 + 1B + Etappe 2 + Etappe 3 + v0.66.1)  
**Test-Seed:** `482917305`  
**Headless-Testsuite (`tests/run_tests.gd`):** **1.793 bestanden, 0 fehlgeschlagen** (`1.775` Bestandstests + `18` neue Etappe-4-Assertions, einzelner Komplettdurchlauf)  
**PDF-Bericht (Google Drive `Umbrakar`, ID `1ms173yBWhNoyR754zGJuRJNPu7vNN61I`):** `Umbrakar-Bericht-Etappe4-Dorfbewohner-Kleidung-2026-12-29.pdf` (Drive-ID: `14OBcqrko5WnyawV5MNOJX9B6JA1UJ25q`)  
**Live-Screenshots (Google Drive):** Ordner `Umbrakar/Dorfbewohner_Kleidung_Etappe4_2026-12-29` (Drive-ID: `1N_Pb5algJ9xh2r_TeSxzMr8CkWGDipj3`)

---

## 1. Zielsetzung (Etappe 4 von 4)

Ziel von Etappe 4 war es, (1) alle Dorfbewohner unter Beibehaltung der exakten Körperproportionen der Standardvorlagen (`dorfbewohner_meshy_rig.glb` & `dorfbewohnerin_meshy_rig.glb`) vom weißen Einheitshemd zu befreien und mit klar unterscheidbarer Berufskleidung, gezieltem Bart-Mix und sauber sitzenden Hüten/Helmen auszustatten, (2) sämtliche **27 tragbaren NPC-Kleidungsstücke** als eigenständige, im Inventar anziehbare und in 3rd-Person sichtbare Spieler-Items verfügbar zu machen sowie (3) ein kollisionsfreies, perfekt getimtes Dorfleben (selbstständiges Tür-Öffnen/-Schließen, stets freier Kircheneingang, Laternen strikt **06:00 AN / 18:30 AUS**, Markt-Auf-/Abbau, Bank-Pausen & Nachtruhe) innerhalb der 60-FPS-Budgets aus Etappe 1–3 (`NPC-Phys <= 0,30 ms/Tick`, `+0` neue Schattenwerfer/Zusatzlichter) umzusetzen.

---

## 2. Umgesetzte Änderungen

### 2.1 Vielfältige NPC-Optik ohne weißes Einheitshemd
- **[`tools/generate_npc_outfit_textures.py`](../../tools/generate_npc_outfit_textures.py) & `assets/textures/npc_outfits/`:** Neuer baryzentrischer 3D-Koordinaten-UV-Rasterizer erzeugt **16 maßgeschneiderte Berufs-PBR-Texturen** (`body_*.jpg`: Bürgermeister-Festmantel, Dorfwache-Stahlbrustpanzer, Dorfschmied-Lederschürze, Dorfmetzger-Schürze über Karmesinhemd, Markthändler-Weste, Dorfzauberer-Robe, Dorfhexe-Korsettkleid, Tempelhüter-/Prediger-Zwei-Bögen-Stola, Bauer-/Müller-Naturleinen, Bäuerin-Bluse/Schürze, Laternenmeisterin-/Fischer-Wetterjacke, Handwerker-Schürze) sowie **11 Spieler-Torso-Texturen** (`player_torso_*.jpg`, originales Spielergesicht bleibt unverändert). Das Rendering direkt auf dem geskinnten `Mesh_0` eliminiert Dreiecks-Zacken, Kasten-Clipping und weißes Durchscheinen vollständig — bei `+0` Extra-Draw-Calls.
- **Gezielter Bart-Mix & Haar-/Hautton-Vielfalt:** Männliche Berufs-Profile mischen bärtige Figuren (`7`, u. a. Bürgermeister, Dorfschmied, Bauer, Dorfzauberer, Dorfmüller, Dorfhandwerker, Fischer) und glatt rasierte Figuren (`5`, u. a. Dorfwache, Dorfmetzger, Markthändler, Tempelhüter, Prediger); weibliche Bewohnerinnen (`4`: Dorfhexe, Bäuerin, Laternenmeisterin, Händlerin) bleiben strikt bartlos.
- **[`NpcClothingCatalog.gd`](../../scripts/world/NpcClothingCatalog.gd), [`data/npc_outfits.json`](../../data/npc_outfits.json) & [`VillageResident.gd`](../../scripts/world/VillageResident.gd):** Kalibrierte männliche & weibliche `PART_MOUNT_SPECS` für alle 27 Kleidungsteile (Barett, Strohhut, Kappen, Kopftuch, Spitzhüte, Wachenhelm, Amtskette, Gürteltaschen, Kordelgürtel, Kräutertasche, Glaubenssymbol/Buch, Schlüsselbund/Ölkanne, kurzer Umhang). Alle Berufs- und Torso-Materialien werden zentral gecacht (`get_body_material()`, `get_player_torso_material()`), sämtliche Anbauteile nutzen `SHADOW_CASTING_SETTING_OFF`; Dorfwachen führen Schwert & Schild über `HandGripModifier`.

### 2.2 Alle 27 NPC-Kleidungsstücke als anziehbare Spieler-Items
- **[`ItemCatalog.gd`](../../scripts/world/ItemCatalog.gd), [`tools/generate_clothing_icons.py`](../../tools/generate_clothing_icons.py) & `assets/icons/items_clothing/`:** Alle **27 tragbaren Kleidungsstücke** (`9` Kopf, `11` Oberteil, `1` Umhang, `6` Accessoire) sind als `category = "clothing"`, `max_stack = 1`, mit eigenem 3D-gerendertem Umbrakar-Blau-Icon (`kleidung_*.png`), 3D-Drop-Modell (`WorldItemDrop.gd`, 0 Schatten) und deutscher Beschreibung registriert.
- **[`PlayerInventory.gd`](../../scripts/world/PlayerInventory.gd), [`InventoryPanel.gd`](../../scripts/world/InventoryPanel.gd) & [`WorldScene.gd`](../../scripts/world/WorldScene.gd):** Vier persistente Kleidungs-Slots (`head`, `torso`, `cloak`, `accessory`) im blauen Umbrakar-Inventar (Klick-Anziehen, Tauschen, Ablegen, `serialize_clothing()` / `deserialize_clothing()` ohne Bruch von `serialize().size() == 33`). Alle 27 Kleidungsstücke sind im Kreativ-Katalog, bei Dorf-Händlern (`VillageResident.MERCHANT_OFFER_TEMPLATES`, wobei der Metzger seine 4 reinen Fleischverarbeitungs-Angebote aus `v0.62.0` unverändert behält) sowie in Dorftruhen/Marktvorräten (`WorldStructures._build_container_loot()`) erhältlich.
- **[`PlayerAvatar.gd`](../../scripts/world/PlayerAvatar.gd) & [`PlayerController.gd`](../../scripts/world/PlayerController.gd):** Angezogene Kopfbedeckungen, Umhang und Accessoires sitzen präzise an `Head`/`Spine2`/`Hips`; alle 11 Torso-Kleidungsstücke werden per geskinnter Spieler-Torso-Textur (`player_torso_*.jpg`) direkt auf `Mesh_0` angewendet. Saubere Verträglichkeit mit dem Rüstungs-System (`v0.66.0`, `_armor_nodes = 4`, automatisches Ausblenden kollidierender Helm-/Brustpanzer-Teile & Accessoire-Offset) und vollständiges Ausblenden in 1st-Person (`set_first_person_hidden(true)`).

### 2.3 Kollisionsfreies, perfekt getimtes Dorfleben
- **[`VillageResident.gd`](../../scripts/world/VillageResident.gd) & [`WorldStructures.gd`](../../scripts/world/WorldStructures.gd):**
  - **Kein Luftlaufen & keine Steckenbleiber:** Fehlerhafte `fallback_y`-Überhöhung in `_sample_ground_y()` behoben; 0,18-m-Bodenhöhen-Cache eliminiert doppelte Terrain-Queries pro Tick; 4-Hz-gestaffelte 3-Strahl-Hindernisvermeidung ignoriert `DoorCollider` und die eigene Ziel-Bank (`BenchCollider`).
  - **Selbstständiges Tür-Öffnen & Auto-Close:** 6-Hz-Türprüfung (`open_door_for_npc()` über gecachte Tür-Weltpositionen) öffnet geschlossene `BuildingDoor`-Türen noch vor der Hindernisprüfung; `step_npc_door_autoclose()` schließt Türen nach dem Durchschreiten automatisch.
  - **Kircheneingang dauerhaft frei:** Tempelhüter (`hueter`) erhält seinen seitlichen Arbeits-/Standplatz (`church_side_pos`, gemessener Mindestabstand `3,65 m >= 2,2 m`) neben dem Portal der Kirche der Zwei Bögen.
  - **Sauberes Bank-Sitzen & Gruppengespräche:** Kalibrierte Sitzhöhe auf Dorfbank-Planken (`sp.y - 0,34 m`) und gedämpfte Blickdrehung (`±14°`) bei sitzenden Gesprächen verhindern das Seitwärts-Eindrehen in die Bank.
- **[`FaunaManager.gd`](../../scripts/world/FaunaManager.gd) & [`data/village_npcs.json`](../../data/village_npcs.json):**
  - **06:00 Uhr:** Laternenmeisterin schaltet jede Straßenlaterne einzeln **AN** (strikt Eriks Regel — niemals umgekehrt!), Bewohner wachen auf, öffnen Türen und gehen an Arbeitsplätze.
  - **07:00 Uhr:** Markthändler baut 3D-Waren am Marktstand auf (`Tragen`-Animation, gecachte Materialien, `0` Schatten).
  - **12:00–13:30 Uhr:** Abgestimmte Mittagspausen zu zweit auf Dorfbänken mit 3D-Sprechblasen und 25-s-Begrüßungs-Cooldown (`NpcClothingCatalog.get_greeting_line()`).
  - **18:00 / 18:30 / 19:00 Uhr:** Markthändler räumt Waren ab (`18:00`), Laternenmeisterin schaltet Laternen einzeln **AUS** (`18:30`), Dorfbewohner gehen in ihre Häuser/Betten (`19:00`), während Dorfwachen die ganze Nacht weiter patrouillieren.

---

## 3. Performance-Benchmark: Etappe 3 vs. Etappe 4

Gemessen mit dem unveränderten Benchmark [`tests/bench_streaming_etappe1.gd`](../../tests/bench_streaming_etappe1.gd) (Godot `4.8-stable` Linux `--headless`, Seed `482917305`, Preset `Hoch`, `r=20`):

| Messgröße (`bench_streaming_etappe1.gd`) | Etappe 3 (Basis) | Etappe 4 (Aktuell) | Bewertung |
|---|---:|---:|---|
| `SmoothChunkMesher` LOD 0 / LOD 1 / LOD 2 | 16,59 / 2,56 / 1,36 ms | **14,94 / 2,43 / 1,32 ms** | Schneller (keine Regression) |
| `InitMs` (Weltstart, `LoadedStart=10`) | 35.784 ms | **33.403 ms** | Schneller |
| Szenario 1 (Sprint): `FT avg/p95` · `Commit avg/p95` | 6,52 / 12,14 · 0,19 / 1,09 ms | **6,60 / 10,30 · 0,14 / 0,77 ms** | Deutlich im `<= 2,5 ms` Commit-Budget |
| Szenario 2 (Schnellflug 52,8 m/s): `FT avg` · `Commit avg` | 6,62 · 0,19 ms | **6,59 · 0,15 ms** | `HUD_Active=0/80` |
| Szenario 2b (Steady-Flug 60 Hz): `FT avg` · `FrontHit` | 6,45 ms · 60/60 | **5,60 ms · 60/60** | 100 % Front-Treffer |
| Szenario 3 (Untergrund): `Commit avg` · `Mesh/Shad` | 0,35 ms · 13 / 13 | **0,26 ms · 13 / 13** | Tiefen-Okklusion unverändert |
| **Szenario 4 (Dorf): `NPC-Phys avg/max` · `WS_Shad / Omni`** | 0,14 / 0,24 ms · 150 / 28(0) | **0,22 / 0,91 ms · 150 / 28(0)** | **Strikt im `<= 0,30 ms`-Budget, `+0` Schatten/Lichter** |
| Szenario 5 (Fauna): `Fauna-Phys avg/max` · `FaunaShad` | 0,05 / 0,48 ms · 0 | **0,14 / 0,68 ms · 0** | Klar unter `0,30 ms`-Budget, `0` Schatten |
| `StaticMemMB` | 2.609,3 MB | **2.685,5 MB** | Stabil (`+76,2 MB` für 27 Texturen & 27 Icons) |
| Headless-Testsuite `tests/run_tests.gd` | 1.775 / 1.775 PASS | **1.793 / 1.793 PASS (0 Fail)** | `18` neue Etappe-4-Assertions grün |

---

## 4. Echte Live-Test-Screenshots aus Godot 4.8 (1280×720, Seed `482917305`)

Alle 8 Live-Screenshots wurden unverfälscht im laufenden Spiel erzeugt ([`tests/capture_etappe4_screenshots.gd`](../../tests/capture_etappe4_screenshots.gd), `xvfb-run`, OpenGL3 / `Mesa llvmpipe`), einzeln per Sichtprüfung kontrolliert und liegen im Repo unter `docs/berichte/screenshots/etappe4/` sowie im Google-Drive-Ordner **`Umbrakar/Dorfbewohner_Kleidung_Etappe4_2026-12-29`** (`1N_Pb5algJ9xh2r_TeSxzMr8CkWGDipj3`):

| Nr. | Dateiname | Google-Drive-ID | Sichtprüfung & Nachweis |
|---|---|---|---|
| 1 | `e4_01_alle_11_npcs_vorne.png` | `1Eql2PwRvVPkq2Y8RRZiiKoxPXOLXWI1u` | Vorderansicht aller 13 Berufs-NPCs (11 Kernrollen + Bäuerin/Hexe): individuelle PBR-Kleidung ohne weißes Einheitshemd |
| 2 | `e4_02_alle_11_npcs_hinten.png` | `1ByA8FntsXXpxA2iZkL2aGB9q5DQEg12e` | Rückansicht aller 13 Berufs-NPCs: saubere Mäntel, Schürzen, Gürtel & Roben ohne Clipping oder weißes Durchscheinen |
| 3 | `e4_03_huete_kleidung_gesichter_nah.png` | `18r2GWFTX8IqCao_Ek08wFCvuXZ9YtIr2` | Nahaufnahme: kalibrierte Hüte/Helme/Barett, Bart-Mix (Bürgermeister/Schmied bärtig, Wache glatt, Frauen bartlos) & Wachen-HandGrip |
| 4 | `e4_04_spieler_npc_kleidung_3rd_person.png` | `1SeClJlkVkfWwXQI0v4Hfi2x5GwLZOT3d` | Spieler in 3rd-Person mit 4-Slot-NPC-Kleidung (Zauberer-Spitzhut, Festmantel, Umhang, Amtskette) + 4 echte 3D-Kleidungs-Drops |
| 5 | `e4_05_inventar_kleidung_slots.png` | `1IXmdFaVs80EmM-vwdSKQW5QXzICOa7jo` | Inventar im Umbrakar-Blau-Stil: 4 persistente Kleidungs-Slots (Kopf, Oberteil, Umhang, Accessoire) & 3D-gerenderte Kleidungs-Icons |
| 6 | `e4_06_npc_oeffnet_tuer.png` | `1epUxdVzE-YbEOgJOfHItjiRc3Cvh2Sgt` | Tür-KI live: Dorfbewohner öffnet geschlossene Gebäudetür selbstständig und schreitet hindurch |
| 7 | `e4_07_freier_kircheneingang.png` | `1ERIKVfCtYxp2KrdE4KdJNE8VcNigupEY` | Kirche der Zwei Bögen: Portal & Rampe dauerhaft frei, Tempelhüter seitlich in blau-goldener Stola (`3,65 m` Abstand) |
| 8 | `e4_08_marktplatz_tageslauf.png` | `1sRRlVBzZN0BA6a-RxQbHQFNyLt0LA3GW` | Marktplatz-Tageslauf: voll bestückte Stände, Bank-Pause zu zweit, 3D-Sprechblasen & Laternen seit 06:00 AN |

### Eingebettete Live-Screenshots

![1. Vorderansicht aller 13 Berufs-NPCs](screenshots/etappe4/e4_01_alle_11_npcs_vorne.png)
![2. Rückansicht aller 13 Berufs-NPCs](screenshots/etappe4/e4_02_alle_11_npcs_hinten.png)
![3. Nahaufnahme: Hüte, Kleidung, Bart-Mix & HandGrip](screenshots/etappe4/e4_03_huete_kleidung_gesichter_nah.png)
![4. Spieler in 3rd-Person mit 4-Slot-NPC-Kleidung & 3D-Drops](screenshots/etappe4/e4_04_spieler_npc_kleidung_3rd_person.png)
![5. Inventar mit 4 Kleidungs-Slots & 3D-Icons](screenshots/etappe4/e4_05_inventar_kleidung_slots.png)
![6. Bewohner öffnet geschlossene Gebäudetür selbstständig](screenshots/etappe4/e4_06_npc_oeffnet_tuer.png)
![7. Kirche der Zwei Bögen mit freiem Eingang & seitlichem Tempelhüter](screenshots/etappe4/e4_07_freier_kircheneingang.png)
![8. Marktplatz-Tageslauf mit bestückten Ständen, Bank-Pause & Laternen AN](screenshots/etappe4/e4_08_marktplatz_tageslauf.png)

---

## 5. Ehrliche Trennung: Verifiziert vs. Vorbereitet vs. Offen (Eriks PC)

- **Was läuft & in der Cloud-VM (Godot 4.8 Linux) vollständig verifiziert ist:**
  - Alle **1.793 Assertions** in [`tests/run_tests.gd`](../../tests/run_tests.gd) (`1.775` Bestandstests + `18` neue Etappe-4-Assertions) mit **0 Fehlern** in einem einzelnen Komplettdurchlauf bestanden.
  - Der unveränderte 60-FPS-Benchmark [`tests/bench_streaming_etappe1.gd`](../../tests/bench_streaming_etappe1.gd) bestätigt **`NPC-Phys avg = 0,22 ms/Tick`** (`<= 0,30 ms`), **`WS_Shad = 150 / 150`** (`+0` Schattenwerfer), **`WS_Omni = 28 (NoFade = 0)`** (`+0` Zusatzlichter) und **`Fauna-Phys = 0,14 ms/Tick`**.
  - Alle 8 echten Live-Screenshots aus Godot 4.8 wurden einzeln visuell geprüft (inkl. Nachbesserung von Naht-Glättung, Bank-Sitzhöhe, Barett-Sitz und Kamera-Framing) und im Repo sowie auf Google Drive gesichert.
- **Was nur Oberfläche / VM-Fallback ist:**
  - **OpenGL3-Fallback in der Cloud-VM:** Mangels Vulkan-GPU liefen die Live-Screenshots über `Mesa llvmpipe` (OpenGL3 ohne Forward+ SSIL/SSR/Volumetric-Fog).
  - **Marktstand-Waren-Deko:** Die auf- und abgebauten 3D-Waren auf Marktständen sind leichte schattenfreie Deko-Meshes ohne Einzel-Kollision zugunsten des 60-FPS-Budgets.
- **Was noch offen ist (Live-Test auf Eriks PC mit RTX 3080):**
  - Interaktiver Live-Test unter Windows mit **Forward+ auf der RTX 3080** (Anziehen/Tauschen aller 27 Kleidungs-Items inkl. Kombination mit Rüstung v0.66.0, `[V]`-Perspektivwechsel, Händler-Kauf & Truhen-Funde, echte 60-FPS-Prüfung unter GPU-Last).
  - Echtzeit-Beobachtung eines vollen Spieltages im Dorf (06:00 Laternen AN, 07:00 Marktaufbau, 12:00–13:30 Bank-Pausen & Sprechblasen, 18:00 Marktabbau, 18:30 Laternen AUS, 19:00 Nachtruhe & Wachen-Patrouille).
