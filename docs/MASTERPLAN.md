# Umbrakar: Hollow — Strukturierter Masterplan

**Stand:** 20.12.2026, 23:31 Uhr (MEZ / Europe/Berlin) · **Farbcode:** Blauer Umbrakar-Stil · **Engine:** Godot 4.8 Standard (GDScript)  
**Grundprinzip:** Prozedurale Welt im Code (Seed + Noise + Threaded Chunks + Delta-Speicherung) — **kein Welteditor zuerst**.  
**Fokus (Erik, 20.12.2026):** **Singleplayer zuerst** — Online/Multiplayer folgt in Zukunft nach Vorgrath.

---

## 1. Leitprinzipien & Zielarchitektur

1. **Strikte Projekttrennung:** Eigenständiges Projekt, eigenes Repository (`erikgoersch0401-design/Umbrakar`), eigener Google-Drive-Ordner (`Umbrakar`).
2. **Code-first Weltgenerierung:** Die Regeln (Seed, Biome, Höhen, Wälder, Berge, Wasser, Sonder-Chunks, Gezeiten) liegen im Code. Gleicher Seed + gleiche Regeln = reproduzierbar identische Welt.
3. **Festgelegte Voxel-Architektur (Entscheidung #2):** Blockgröße `1,0 m`; Chunks `16 × 256 × 16` (intern `16 × 16 × 16` Sub-Chunks für hohe Gigant-Berge & flüssiges `WorkerThreadPool`-Meshing). Performance-Stufen: `Mittel` = 8, `Hoch` = 16, `Ultra` = 24–32 Chunks.
4. **Delta-Speicherung:** Aus dem Seed generierte Chunks werden nicht voll abgespeichert; gespeichert werden nur Spieleränderungen (abgebaute/gesetzte Blöcke, platzierte Objekte, Chunk-Bebauungsmarker für Vorgrath).
5. **Modulare Multi-Welt-Struktur:** Gemeinsamer Kern `Umbrakar`; jede Welt/jeder Teil ist ein eigenes Modul mit Untertitel, Biom-Profil und genau einem Superboss (Startteil: **`Hollow`** mit Superboss **Vorgrath**; spätere Teile z. B. **`Neon`**).
6. **Vorschau- & Ehrlichkeitspflicht:** Vor jedem großen Schritt erfolgt eine Vorschau / ein Mockup für Erik. Jede Phase endet mit einem real getesteten Stand und einer ehrlichen Abgrenzung (*Was läuft / Was nur Oberfläche ist / Was fehlt*).

---

## 2. Aktualisierter Phasenplan (Singleplayer-Fokus)

| Phase | Titel | Status | Vorab-Mockup | Kern-Abnahme |
| :--- | :--- | :--- | :--- | :--- |
| **Phase 0** | Fundament, Trennung & Godot-4-Setup | **Erledigt & abgenommen** | Hauptmenü-Mockup | Eigenes Repo + Drive, Godot 4.8 Standard, Regeln & Masterplan |
| **Phase 1** | Hauptmenü, Weltauswahl & Persistenz | **Erledigt & abgenommen** | `docs/Umbrakar-Hollow-Mockup.png` | Blau/Grau-Menü, 4-Bögen-Logo, Welten-Liste persistent, Events-Schalter, 53/53 Tests, Win64-Build |
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, Code) | **Erledigt & abgenommen** | `docs/mockups/Phase-2-Weltkern-Tag-Mockup.png` & `Nacht-Pause-Mockup.png` | Erik: „passt welt lädt und übernimmt änderungen“ (20.12.2026) · **101/101 Tests grün** (inkl. E2E), Win64-CI `50693578774` (`19d1dcf`) |
| **Phase 3** | Weltregeln vertiefen & Performance | **Nächster Schritt** | **Pflicht vor Start:** Gigant-Berg, Gezeiten & Debug-Ansicht | Gigant-Berg deterministisch & mit Spawn-Mindestabstand; Flut/Ebbe (`24 Min`, `±2 Blöcke`) überflutet Flachzonen; Performance-Stufen stabil |
| **Phase 4** | Normale Mobs, Survival & unzerstörbarer Block | Geplant | **Pflicht vor Start:** 10-HP-HUD, Ressourcen & Mob-Vorschau | 10 Spieler-Leben ohne Auto-Regen (auch `Sanft`!), normale Mobs & Kampf, Ressourcen, unzerstörbarer Block blockt Spieler-Abbau |
| **Phase 5** | Unangekündigte Events & Mob-Bossfights *(vorgezogen)* | Geplant | **Pflicht vor Start:** Event-Atmosphäre & Boss-Konzept | Unangekündigte Events/Bossfights (Souls-Stil) aktiv; bei deaktiviertem Schalter in Einstellungen 100 % aus |
| **Phase 6** | Superboss Vorgrath (`Hollow`-Finale) *(vorgezogen)* | Geplant | **Pflicht vor Start:** Vorgrath-Visual, Ausbruch & Nest | ~30.000 HP vs. 10 HP, keine Regeneration, ~40-Min-Graben, meidet bebaute Chunks, durchbricht unzerstörbaren Block, Jagd/Rückzug (je 100 Schaden)/Nest, steigende Aggression |
| **Zukunft / Später** | Online/Multiplayer & Post-Hollow | Backlog | Je Feature | **Multiplayer** (`Spiel hosten` lokal + 24/7-Server mit Einladungen), Erdbeben, optionale **RPG-Elemente** *(erst nach Vorgrath)*, weitere Welten (z. B. `Neon`), ggf. interner Struktur-Editor |

---

## 3. Detaillierte Arbeitspakete je Phase

### Phase 0 & 1 — Abgeschlossen & von Erik abgenommen (`passt`, 20.12.2026)
- Eigenes Projekt, Repo `erikgoersch0401-design/Umbrakar`, Google-Drive-Ordner `Umbrakar`.
- Godot `4.8-stable` Standard, Hauptmenü in Blau/Grau mit 4-Bögen-Logo, `user://worlds.json` & `user://settings.json`, Events-Schalter, 53/53 Headless-Tests grün, Windows-64-Bit-Build über GitHub Actions (`Umbrakar-Hollow-Win64`).

### Phase 2 — Prozeduraler Weltkern — Abgeschlossen & von Erik abgenommen (20.12.2026, `v0.2.0` / `19d1dcf`)
- **Abnahme:** Erik bestätigt auf Windows: „passt welt lädt und übernimmt änderungen“.
- **Abnahme-Bericht:** `docs/berichte/Umbrakar-Bericht-Phase-2-2026-12-20.pdf`
- **Vorab-Vorschau (von Erik freigegeben):** `docs/mockups/Phase-2-Weltkern-Tag-Mockup.png` & `Nacht-Pause-Mockup.png`
- **Build-Kennung & E2E-Absicherung (`19d1dcf`):** `build_info.json` + Banner im Hauptmenü, `3D-Welt generieren & starten`, Fehlerdialog bei Szenenwechsel, automatische EXE-Inhaltsprüfung in CI (`50693578774`) und **101/101 Tests grün** (inkl. E2E `MainMenu` → `Einzelspieler` → `WorldScene`).
- **Real umgesetzte Module (`scripts/world/`, `scenes/world/`):**
  - `BlockRegistry.gd`, `BlockAtlas.gd` (prozeduraler 64×64-Atlas im Code, 11 Block-Texturen, `NEAREST_WITH_MIPMAPS`).
  - `WorldSeed.gd` (plattformunabhängiger FNV-1a-Hash + Sub-Seeds), `TerrainGenerator.gd` (`FastNoiseLite`, Ebenen, Nadelwälder, Felsberge, Schnee, Wasser `Y=64`, flacher offener Spawn).
  - `DeltaStorage.gd` (Binärformat `UKD1` pro geändertem Chunk + Vorgrath-Bebauungszähler + `world_state.json`).
  - `ChunkMesher.gd` (`16×16×16` Sub-Chunks, Face-Culling, korrekte Godot-4-CW-Winding-Order, Directional Shading & Top-AO).
  - `ChunkManager.gd` (`WorkerThreadPool`-Streaming, sofortige `3×3`-Startzone, Kollisions-Blase Radius 2, exaktes DDA-Voxel-Raycast, Live-Sichtweite).
  - `DayNightCycle.gd` (20-Min-Zyklus, Sonne/Mond/Nebel), `PlayerController.gd` (`WASD`, Sprung, Schwimmen, `LMB`/`RMB`, `1–6`, Auswahlbox).
  - `WorldHUD.tscn`, `WorldPauseMenu.tscn` (inkl. `SettingsDialog`), `WorldScene.tscn` (direkt aus Hauptmenü `Einzelspieler` gestartet, 60-s-Autosave).

### Phase 3 — Weltregeln vertiefen & Performance
- **Gigant-Berg (Sonder-Chunk):** Deterministische Prüfung je Region/Chunk mit niedriger Wahrscheinlichkeit und Mindestabstand zum Spawnpunkt.
- **Flut & Ebbe (Festgelegt, Erik: „passt alles“):** Vollzyklus `24 Minuten` (12 Min auflaufend / 12 Min ablaufend), versetzt zum 20-Min-Tag/Nacht-Zyklus; Tidenhub `±2 Blöcke` (4 Blöcke gesamt: Ebbe `Y=62`, Normal `Y=64`, Flut `Y=66`); natürliche Warnzeichen ohne UI-Spam (nasser dunkler Uferrand, Schaumkante, ansteigendes Meeresrauschen, ca. 1 Block Pegeländerung alle 3 Min).
- **Performance-Stufen & Debug-Overlay:** Live umschaltbare Sichtweite (`Mittel`/`Hoch`/`Ultra`), optionales internes 2D-Seed-/Biom-/Chunk-Debug-Werkzeug (kein Spieler-Welteditor).

### Phase 4 — Normale Mobs, Survival & unzerstörbarer Block
- Exakt `10` Spieler-Leben, keine automatische Regeneration **(auch auf `Sanft`!)**; Schaden, Tod, Respawn, Ressourcen & grundlegendes Inventar.
- Normale Mobs mit biom- und tageszeitabhängigem Spawning.
- Unzerstörbarer Block (`hardness = INF` für Spieler, `breakable_by_supermob = true`) mit seltenen Ressourcen dahinter.

### Phase 5 — Unangekündigte Live-Events & Mob-Bossfights *(Singleplayer)*
- Event-Director im Souls-Stil ohne Ankündigung/Countdown.
- Strikt gekoppelt an `SettingsStore.events_without_warning` (bei `false` 100 % abgeschaltet).

### Phase 6 — Superboss Vorgrath (`Hollow`-Finale, *Singleplayer*)
- Ein Superboss pro Welt (~30.000 Leben vs. 10 Spieler-Leben, keine Regeneration).
- ~40 Minuten Grab-Timer Richtung Spieler; liest `DeltaStorage` und meidet bebaute Chunks; bricht an unbebauter Fläche aus; zerstört den unzerstörbaren Block.
- Phasen: Jagd, Rückzug (nach je `100` Schaden), Nest; zeitlich steigende Aggression.

### Zukunft / Später (nach Vorgrath)
- **Online / Multiplayer:** Zuerst `Spiel hosten` (lokal via `ENetMultiplayerPeer`), später dedizierter 24/7-Server mit Einladungscode.
- **Erdbeben**, **optionale RPG-Elemente** *(erst nach Vorgrath)*, weitere Welten/Teile mit eigenem Untertitel & Superboss (z. B. `Umbrakar: Neon`), ggf. kleiner interner Struktur-Editor.

---

## 4. Alle 5 Entscheidungen — Vollständig festgelegt (20.12.2026)

| # | Thema | Status | Festgelegtes Ergebnis |
| :--- | :--- | :--- | :--- |
| **1** | **Schwierigkeitsstufen** (`Sanft`, `Normal`, `Hart`, `Umbrakar`) | **Festgelegt (Erik: „passt alles“)** | **10 Leben ohne Regeneration auf allen Stufen (auch `Sanft`).** Schadens-/Spawn-Multiplikatoren 0,5× / 1,0× / 1,5× / 2,0× (ab Phase 4). |
| **2** | **Block-/Chunk-Größe & Sichtweite** | **Festgelegt** | `1,0 m` Blöcke, `16 × 256 × 16` (`16³` Sub-Chunks), Stufen `Mittel` 8 / `Hoch` 16 / `Ultra` 24–32 Chunks. |
| **3** | **Flut & Ebbe (Zyklus & Warnzeichen)** | **Festgelegt (Erik: „passt alles“)** | `24 Min` Zyklus (versetzt zum `20 Min` Tag/Nacht-Zyklus), Hub `±2 Blöcke` (`Y=62..66`), natürliche Warnzeichen (nasser Uferrand, Schaumkante, Rauschen). |
| **4** | **Online / Server** | **Festgelegt** | Zuerst reiner **Singleplayer** bis einschließlich Vorgrath. Online (`Spiel hosten` & 24/7-Server) erst danach in Zukunft. |
| **5** | **RPG-Elemente** | **Festgelegt** | Bewusst zurückgestellt bis nach Superboss Vorgrath, damit der Sandbox-Survival-Kern sauber rund läuft. |
