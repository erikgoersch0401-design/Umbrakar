# Umbrakar: Hollow — Abschlussbericht Etappe 3 (Charakter-Haltung, saubere Animationen & Tier-Qualität)

**Datum:** 29.12.2026  
**Projekt:** `erikgoersch0401-design/Umbrakar` (`Umbrakar: Hollow`, Godot `4.8-stable` Standard, GDScript, Forward+, Jolt Physics)  
**Basis-Stand:** `origin/main` (`7cae4f1`, Etappe 1 + 1B + Etappe 2 + v0.66.1)  
**Test-Seed:** `482917305`  
**Headless-Testsuite (`tests/run_tests.gd`):** **1.775 bestanden, 0 fehlgeschlagen** (`1.764` Bestandstests + `11` neue Etappe-3-Assertions)  
**PDF-Bericht (Google Drive `Umbrakar`, ID `1ms173yBWhNoyR754zGJuRJNPu7vNN61I`):** `Umbrakar-Bericht-Etappe3-Charakter-Fauna-2026-12-29.pdf` (Drive-ID: `1qBGY_FZjVng8-a3cPjA5HNizVj1uKElz`)  
**Live-Screenshots (Google Drive):** Ordner `Umbrakar/Charakter_Fauna_Etappe3_2026-12-29` (Drive-ID: `1Lz5yJmTHklg_Bf2DvGYZjAvhUCgpgZX7`)

---

## 1. Zielsetzung (Etappe 3 von 4)

Ziel von Etappe 3 war es, die Spielfigur (3rd-Person und 1st-Person, rechte und linke Hand inkl. `[F]`-Handtausch) sowie die gesamte Land-Tierwelt (Nutz- und Wildtiere) in **Umbrakar: Hollow** natürlich, rund und fehlerfrei auszuarbeiten — strikt ohne Verschlechterung der 60-FPS-, Draw-Call- und Physik-Budgets aus Etappe 1/1B/2 (`Fauna-Phys <= 0,30 ms/Tick`, `+0` Draw-Calls, `+0` neue schattenwerfende Lichter).

---

## 2. Umgesetzte Änderungen

### 2.1 Charakter-Haltung, Handgriff & Animations-Übergänge
- **[`HandGripModifier.gd`](../../scripts/world/HandGripModifier.gd):** Aufbauend auf dem 30-Knochen-`SkeletonModifier3D` aus `v0.66.1` erweitert um vier Griffprofile (`tight`, `shaft`, `bow`, `pinch`) sowie symmetrisch gespiegelte Tragehaltungen für rechte **und** linke Hand (`shield`, `torch`, `weapon`, `polearm`, `bow`, `consumable`), `right_shield_guard`, `suppress_arm_poses` und `set_hand_state(...)`. Die gelösten entspannten Ellbogen-Parameter halten beide Oberarme natürlich am Körper (`y ≈ 1,27 m` analog zur Idle- und Schildhaltung), während Fackel, Spitzhacke, Axt, Schaufel, Schwert, Streitaxt, Speer, Kriegshammer, Dolch und Verbrauchsitems sauber nach vorn-oben-außen ausgerichtet sind — ohne verdrehte Handgelenke und ohne Bauch-, Brust- oder Unterarm-Clipping. Während Schwung, Klettern, Schwimmen, Sitzen oder aktivem Schildblock blenden die Arm-Korrekturen weich aus.
- **[`EquippedToolRig.gd`](../../scripts/world/EquippedToolRig.gd):** Zentrale Item-Kategorisierung und Griffprofil-Zuordnung für alle 12 Item-Kategorien (`resolve_item_category()`, `get_grip_profile()`). `compute_shield_transform()` fixiert die Schild-Griffstange in rechter und linker Hand mit `< 0,005 m` Präzision im Faustkanal bei 12° Außenkant (frei vom Unterarm). Werkzeug-Äxte (`tool_steinaxt.glb`, `tool_eisenaxt.glb`) und Streitaxt-GLBs erhielten eine 180°-Y-Schneidenkorrektur in 3rd-Person, sodass die Schneide strikt nach vorn (`+Z_tool`) zeigt. Verbrauchsitems (Beeren, Heiltrank, Verband, Fleisch) erhalten leichte, schattenfreie 3D-Props in einem separaten `_consumable_root` (`has_consumable_model()` / `has_held_visual()`, volle Rückwärtskompatibilität zu `v0.42.0`). In 1st-Person sorgen weicher `_equip_blend`, `_block_weight` und `set_motion_context(...)` für ruhige Sichtfeld-Lage ohne Zucken oder Hotbar-Clipping.
- **[`PlayerAvatar.gd`](../../scripts/world/PlayerAvatar.gd) & [`PlayerController.gd`](../../scripts/world/PlayerController.gd):** Zustandsabhängige Cross-Blend-Dauern (`get_transition_blend_time()`) zwischen `Idle`, `Walk`, `Sprint`, `Jump/Fall`, `Crouch`, `Swim`, `Climb` und `Block`, geglättete `speed_scale`, `0,12 s` Airborne-Grace-Timer gegen 1-Frame-Sprungflackern, fließendes Dauer-Abbauen (LMB gedrückt halten ohne Hard-Reset) und sofortiges Auflösen alter Schwünge bei Slot- (1–8) oder `[F]`-Wechsel. RMB bei ausgerüstetem Schild aktiviert nun aktives Schildblocken in 3rd-Person und 1st-Person und blockiert dabei versehentliches Blockplatzieren.

### 2.2 Tier-Qualität, Bodenhaftung, KI & Nutztier-Silhouetten
- **[`FaunaCreature.gd`](../../scripts/world/FaunaCreature.gd):**
  - **O(1)-gecachte 5-Punkt-Hangausrichtung (`_update_land_grounding()`):** Misst lokale Terrain-Neigung gedrosselt (~10 Hz bzw. ab `0,22 m` Bewegung) mit weicher 60-Hz-Interpolation, baut eine exakt orthonormale `_model_root.basis` (`det = 1,000`) und kompensiert konvexe Kuppen, sodass alle Landtiere auch an 17°-Hängen satt ohne Schweben oder Versinken stehen und laufen.
  - **Schritt-Sync ohne Rutschen:** Geschwindigkeitsrampe (`_cur_move_speed`) koppelt die Laufanimations-`speed_scale` direkt an die reale Geschwindigkeit; bei Stillstand oder Blockade schaltet das Tier sauber auf `idle`.
  - **Wasser-, Klippen- & Hindernis-Abweisung:** Mehrfach-Wasser- und Klippenprüfung (`> 38°`, ~8 Hz) sowie größenangepasstes 2-Strahl-Ausweichen (~8 Hz) verhindern das Hineinlaufen ins tiefe Meer sowie Durchlaufen durch Felsen, Zäune und Gebäude.
  - **Lebendige Kopf-/Blickbewegung:** LOD-gekoppeltes (`< 18 m`) sanftes Schwenken der `Head`-/`Neck`-Knochen in Richtung Spieler/Ziel.
- **[`FaunaManager.gd`](../../scripts/world/FaunaManager.gd) & [`FaunaCatalog.gd`](../../scripts/world/FaunaCatalog.gd):** `_spawn_herd_bundle()` prüft trockenen, begehbaren Boden (`SEA_LEVEL + 0,65 m`, Neigung `< 36°`) für alle Herdenmitglieder (`_is_safe_land_spawn()`, `_find_nearby_dry_spawn()`). `verify_raw_meat_drops_only()` prüft alle 17 jagdbaren Tierarten auf ausschließlich rohes Fleisch (`rohes_fleisch` / `gefluegel`, `0` Fehler).
- **[`tools/refine_nutztiere_snouts.py`](../../tools/refine_nutztiere_snouts.py) & `assets/models/fauna/01_nutztiere/*.glb`:** Verlustfreie Verfeinerung der Kopf-/Kiefer-Vertices von `kuh_bulle.glb`, `kuh_weiblich.glb`, `schaf_weiblich.glb` und `schwein_sau.glb` für natürlich breite, abgerundete Schnauzen — alle 27 Skelett-Knochen, Skin-Weights, UVs, PBR-Texturen und Animationen blieben 100 % intakt.

---

## 3. Performance-Benchmark: Etappe 2 vs. Etappe 3

Gemessen mit dem unveränderten Benchmark [`tests/bench_streaming_etappe1.gd`](../../tests/bench_streaming_etappe1.gd) (Godot `4.8-stable` Linux `--headless`, Seed `482917305`, Preset `Hoch`, `r=20`):

| Messgröße (`bench_streaming_etappe1.gd`) | Etappe 2 (Basis) | Etappe 3 (Aktuell) | Bewertung |
|---|---:|---:|---|
| `SmoothChunkMesher` LOD 0 / LOD 1 / LOD 2 | 19,93 / 2,56 / 1,40 ms | **16,59 / 2,56 / 1,36 ms** | Schneller (keine Regression) |
| `InitMs` (Weltstart, `LoadedStart=10`) | 38.880 ms | **35.784 ms** | Schneller |
| Szenario 1 (Sprint): `FT avg/p95` · `Commit avg/p95` | 6,75 / 11,95 · 0,25 / 1,43 ms | **6,52 / 12,14 · 0,19 / 1,09 ms** | Im `<= 2,5 ms` Commit-Budget |
| Szenario 2 (Schnellflug 52,8 m/s): `FT avg` · `Commit avg` | 6,62 · 0,31 ms | **6,62 · 0,19 ms** | `HUD_Active=0/80` |
| Szenario 2b (Steady-Flug 60 Hz): `FT avg` · `FrontHit` | 8,36 ms · 60/60 | **6,45 ms · 60/60** | 100 % Front-Treffer |
| Szenario 3 (Untergrund): `Commit avg` · `Mesh/Shad` | 0,31 ms · 13 / 13 | **0,35 ms · 13 / 13** | Tiefen-Okklusion unverändert |
| Szenario 4 (Dorf): `NPC-Phys avg/max` · `WS_Mesh / Omni` | 0,19 / 0,37 ms · 271 / 28(0) | **0,14 / 0,24 ms · 271 / 28(0)** | **`+0` Draws**, `NoFade=0` |
| **Szenario 5 (Fauna): `Fauna-Phys avg/max` · `FaunaShad`** | 0,11 ms · 0 | **0,05 / 0,48 ms · 0** | **6x unter `0,30 ms`-Budget, `0` Schatten** |
| `StaticMemMB` | 2.600,3 MB | **2.609,3 MB** | Stabil (`+9,0 MB`) |
| Headless-Testsuite `tests/run_tests.gd` | 1.764 / 1.764 PASS | **1.775 / 1.775 PASS (0 Fail)** | `11` neue Etappe-3-Assertions grün |

---

## 4. Echte Live-Test-Screenshots aus Godot 4.8 (1280×720, Seed `482917305`)

Alle 7 Live-Screenshots wurden unverfälscht im laufenden Spiel erzeugt ([`tests/capture_etappe3_screenshots.gd`](../../tests/capture_etappe3_screenshots.gd), `xvfb-run`, OpenGL3 / `Mesa llvmpipe`), einzeln per Sichtprüfung kontrolliert und liegen im Repo unter `docs/berichte/screenshots/etappe3/` sowie im Google-Drive-Ordner **`Umbrakar/Charakter_Fauna_Etappe3_2026-12-29`** (`1Lz5yJmTHklg_Bf2DvGYZjAvhUCgpgZX7`):

| Nr. | Dateiname | Google-Drive-ID | Sichtprüfung & Nachweis |
|---|---|---|---|
| 1 | `e3_01_tp_fackel_und_spitzhacke_nah.png` | `1ZZ7dcg3bGT1XbNP38MqIyOMLOOn1XRWt` | 3rd-Person Nahaufnahme: Eisenspitzhacke (R) & aufrechte Fackel (L), entspannte Ellbogen, geschlossener 30-Knochen-Fingergriff, kein Bauch-/Arm-Clipping |
| 2 | `e3_02_tp_schwert_und_schild_nah.png` | `1lSsZ7kXQFudN_kJKEmxKxsiQ3PDMivvZ` | 3rd-Person Nahaufnahme: Umbrakit-Schwert (R) nach vorn-oben-außen, Kristallschild (L) aufrecht und frei vor dem Unterarm (`< 0,005 m` Griffkanal) |
| 3 | `e3_03_tp_streitaxt_und_speer_nah.png` | `1FeNxIxMK2U1RTcMtMMOKlIndzkkLc4FO` | 3rd-Person: Eisen-Streitaxt mit 180°-korrigierter Schneide strikt vorn (`+Z_tool`), Eisenspeer in linker Hand frei von Brust & Schulter |
| 4 | `e3_04_fp_schwert_und_schild.png` | `14VqU0qJQL2WZLq2xbhKwKPvbYuds-Kcx` | 1st-Person Viewmodel: Kristallschwert (R) & Kristallschild (L) ruhig im Sichtfeld ohne Zucken oder Hotbar-Überdeckung |
| 5 | `e3_05_fp_spitzhacke_und_fackel.png` | `1bMajVi6oFtEs0iggdJY7UtYZnt_KCEwq` | 1st-Person Viewmodel: Eisenspitzhacke (R) & Fackel (L) natürlich im Sichtfeld ohne Clipping und ohne Schatten-Draws |
| 6 | `e3_06_tiere_hang_bodenhaftung.png` | `1eAWU-m3vViQGIBxbW8lwrHlWd5-sxOPG` | Landtiere am 17°-Hang: Bulle (`+16,8°`), Kuh (`-17,0°`), Schaf (`+15,5°`), Schwein (`-14,3°` Roll) & Braunbär (`-16,7°`) stehen satt auf dem Terrain |
| 7 | `e3_07_tiere_ufer_und_nutztier_silhouetten.png` | `1hQqdQx77qTSlAijiG4dlXTJdDSIAgFq_` | Verfeinerte Nutztier-Silhouetten (abgerundete Rinder-/Schweineschnauzen, Huhn, Schaf) sicher am trockenen Meeresufer |

### Eingebettete Live-Screenshots

![1. 3rd-Person: Eisenspitzhacke & Fackel](screenshots/etappe3/e3_01_tp_fackel_und_spitzhacke_nah.png)
![2. 3rd-Person: Umbrakit-Schwert & Kristallschild](screenshots/etappe3/e3_02_tp_schwert_und_schild_nah.png)
![3. 3rd-Person: Eisen-Streitaxt & Eisenspeer](screenshots/etappe3/e3_03_tp_streitaxt_und_speer_nah.png)
![4. 1st-Person: Kristallschwert & Kristallschild](screenshots/etappe3/e3_04_fp_schwert_und_schild.png)
![5. 1st-Person: Eisenspitzhacke & Fackel](screenshots/etappe3/e3_05_fp_spitzhacke_und_fackel.png)
![6. Landtiere am 17°-Hügelhang mit exakter Bodenhaftung](screenshots/etappe3/e3_06_tiere_hang_bodenhaftung.png)
![7. Verfeinerte Nutztier-Silhouetten & Meeresufer](screenshots/etappe3/e3_07_tiere_ufer_und_nutztier_silhouetten.png)

---

## 5. Ehrliche Trennung: Verifiziert vs. Vorbereitet vs. Offen (Eriks PC)

- **Was läuft & in der Cloud-VM (Godot 4.8 Linux) verifiziert ist:**
  - Alle **1.775 Assertions** in [`tests/run_tests.gd`](../../tests/run_tests.gd) (`1.764` Bestandstests + `11` neue Etappe-3-Assertions) mit **0 Fehlern** bestanden (in zwei nahtlosen Durchläufen `1.319 + 456` wegen des 10-Minuten-Befehlslimits der Cloud-VM; GitHub Actions führt das unveränderte Gesamtscript im Release-Workflow am Stück aus).
  - Benchmark [`tests/bench_streaming_etappe1.gd`](../../tests/bench_streaming_etappe1.gd) bestätigt **`Fauna-Phys = 0,05 ms/Tick`** (Budget `<= 0,30 ms`), **`FaunaShad = 0`**, **`NPC-Phys = 0,14 ms/Tick`** und `+0` zusätzliche Draw-Calls/Schattenlichter.
  - Alle 7 echten Live-Screenshots aus Godot 4.8 wurden visuell kontrolliert und im Repo sowie in Google Drive abgelegt.
- **Was nur vorbereitet / Oberfläche ist:**
  - **Bogen-Profil (`"bow"`):** Griffprofil, Hand-Ausrichtung und Tragehaltung sind in `EquippedToolRig.gd` und `HandGripModifier.gd` vollständig implementiert und getestet; ein spielbares Bogen-Item inkl. Pfeil-System existiert im aktuellen Item-Katalog von `Umbrakar: Hollow` jedoch noch nicht.
  - **OpenGL3-Fallback in der VM:** Mangels Vulkan-GPU in der Cloud-VM liefen die Live-Screenshots über `Mesa llvmpipe` (OpenGL3-Fallback ohne Forward+ SSIL/SSR/Volumetric-Fog).
- **Was noch offen ist (Live-Test auf Eriks PC mit RTX 3080):**
  - Interaktiver Live-Test unter Windows mit **Forward+ auf der RTX 3080** (Spielgefühl bei Slot-Wechsel `1–8`, `[F]`-Handtausch, Dauer-Abbau mit gedrückter LMB, aktivem RMB-Schildblock, Klettern, Schwimmen sowie echte 60-FPS-Verifikation unter GPU-Last).
  - Langzeit-Beobachtung freilaufender Tierherden in Dörfern, an steilen Klippen und an Küstenlinien im regulären Spielbetrieb.
