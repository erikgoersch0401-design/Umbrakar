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
| **Phase 2** | Prozeduraler Weltkern (Singleplayer, Code) | **Vorschau bereit — wartet auf Freigabe** | `docs/mockups/Phase-2-Weltkern-Tag-Mockup.png` & `Nacht-Pause-Mockup.png` | Neue Welt mit Seed → laufen → bauen/abbauen → speichern → neu laden: Terrain identisch, Änderungen da, keine Freezes |
| **Phase 3** | Weltregeln vertiefen & Performance | Geplant | **Pflicht vor Start:** Gigant-Berg, Gezeiten & Debug-Ansicht | Gigant-Berg deterministisch & mit Spawn-Mindestabstand; Flut/Ebbe überflutet Flachzonen; Performance-Stufen stabil |
| **Phase 4** | Normale Mobs, Survival & unzerstörbarer Block | Geplant | **Pflicht vor Start:** 10-HP-HUD, Ressourcen & Mob-Vorschau | 10 Spieler-Leben ohne Auto-Regen, normale Mobs & Kampf, Ressourcen, unzerstörbarer Block blockt Spieler-Abbau |
| **Phase 5** | Unangekündigte Events & Mob-Bossfights *(vorgezogen)* | Geplant | **Pflicht vor Start:** Event-Atmosphäre & Boss-Konzept | Unangekündigte Events/Bossfights (Souls-Stil) aktiv; bei deaktiviertem Schalter in Einstellungen 100 % aus |
| **Phase 6** | Superboss Vorgrath (`Hollow`-Finale) *(vorgezogen)* | Geplant | **Pflicht vor Start:** Vorgrath-Visual, Ausbruch & Nest | ~30.000 HP vs. 10 HP, keine Regeneration, ~40-Min-Graben, meidet bebaute Chunks, durchbricht unzerstörbaren Block, Jagd/Rückzug (je 100 Schaden)/Nest, steigende Aggression |
| **Zukunft / Später** | Online/Multiplayer & Post-Hollow | Backlog | Je Feature | **Multiplayer** (`Spiel hosten` lokal + 24/7-Server mit Einladungen), Erdbeben, optionale **RPG-Elemente** *(erst nach Vorgrath)*, weitere Welten (z. B. `Neon`), ggf. interner Struktur-Editor |

---

## 3. Detaillierte Arbeitspakete je Phase

### Phase 0 & 1 — Abgeschlossen & von Erik abgenommen (`passt`, 20.12.2026)
- Eigenes Projekt, Repo `erikgoersch0401-design/Umbrakar`, Google-Drive-Ordner `Umbrakar`.
- Godot `4.8-stable` Standard, Hauptmenü in Blau/Grau mit 4-Bögen-Logo, `user://worlds.json` & `user://settings.json`, Events-Schalter, 53/53 Headless-Tests grün, Windows-64-Bit-Build über GitHub Actions (`Umbrakar-Hollow-Win64`).

### Phase 2 — Prozeduraler Weltkern (Code, kein Editor)
- **Vorab-Vorschau (liegt vor):**
  - `docs/mockups/Phase-2-Weltkern-Tag-Mockup.png`
  - `docs/mockups/Phase-2-Weltkern-Nacht-Pause-Mockup.png`
  - `docs/mockups/Umbrakar-Vorschau-Phase-2-Weltkern.pdf`
- **Festgelegter Zuschnitt:**
  - Blockgröße: `1,0 m` · Chunks: `16 × 256 × 16` (intern `16 × 16 × 16` Sub-Chunks).
  - Sichtweite gekoppelt an `SettingsStore`: `Mittel` = 8, `Hoch` = 16, `Ultra` = 24 Chunks (später optional 32).
  - Startblöcke (Hotbar 1–6): Gras, Erde, Stein, Holz, Laub, Sand (+ Wasserfläche auf Meereshöhe `Y=64`).
- **Module (`scripts/world/`):**
  - `WorldSeed.gd`: Deterministischer Hash & Sub-Seed-Ableitung für Höhen, Biome, Bäume, Sonder-Chunks.
  - `TerrainGenerator.gd`: `FastNoiseLite`-Schichten für Ebenen, Wälder, Berge und Gewässer.
  - `ChunkManager.gd` & `ChunkMesher.gd`: Asynchrones Laden, Generieren und Face-Culled-Meshing via `WorkerThreadPool`.
  - `DeltaStorage.gd`: Speichert ausschließlich Spieleränderungen pro Chunk (`user://worlds/<world_id>/chunks/cx_cz.bin`) plus Bebauungs-Zähler (Grundlage, damit Vorgrath bebaute Chunks erkennt und meidet).
  - `PlayerController.gd`: First-Person-Bewegung (`WASD`, Sprung, Maus), Kollision, Raycast-Abbau (LMB) und -Platzierung (RMB), 6-Slot-Hotbar.
  - `DayNightCycle.gd`: Dynamischer `20`-Minuten-Tag/Nacht-Zyklus (Sonne, Mond, Himmel, Lichtstimmung).
  - `WorldPauseMenu.tscn`: Blaues Pause-Panel (`ESC`) mit `Weiterspielen`, `Welt jetzt speichern`, `Einstellungen`, `Speichern & Hauptmenü`.
- **Übergang aus Phase 1:** Der `Einzelspieler`-Button lädt ab Phase 2 direkt die ausgewählte Welt aus `WorldStore`. `Spiel hosten` und `Server` bleiben bis zur Zukunft-Phase als vorbereitete Oberfläche.

### Phase 3 — Weltregeln vertiefen & Performance
- **Gigant-Berg (Sonder-Chunk):** Deterministische Prüfung je Region/Chunk mit niedriger Wahrscheinlichkeit und Mindestabstand zum Spawnpunkt.
- **Flut & Ebbe (Empfehlung eingetragen):** Vollzyklus `24 Minuten` (12 Min auflaufend / 12 Min ablaufend), bewusst versetzt zum 20-Min-Tag/Nacht-Zyklus für abwechslungsreiche Situationen; Tidenhub `±2 Blöcke` (4 Blöcke gesamt: Ebbe `Y=62`, Normal `Y=64`, Flut `Y=66`); natürliche Warnzeichen ohne UI-Spam (nasser dunkler Uferrand, Schaumkante, ansteigendes Meeresrauschen, ca. 1 Block Pegeländerung alle 3 Min).
- **Performance-Stufen & Debug-Overlay:** Live umschaltbare Sichtweite (`Mittel`/`Hoch`/`Ultra`), optionales internes 2D-Seed-/Biom-/Chunk-Debug-Werkzeug (kein Spieler-Welteditor).

### Phase 4 — Normale Mobs, Survival & unzerstörbarer Block
- Exakt `10` Spieler-Leben, keine automatische Regeneration; Schaden, Tod, Respawn, Ressourcen & grundlegendes Inventar.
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
- **Erdbeben**, **optionale RPG-Elemente** *(Entscheidung #5 bestätigt: erst nach Vorgrath)*, weitere Welten/Teile mit eigenem Untertitel & Superboss (z. B. `Umbrakar: Neon`), ggf. kleiner interner Struktur-Editor.

---

## 4. Status der 5 Entscheidungen (Stand: 20.12.2026)

| # | Thema | Status | Ergebnis / Vorschlag |
| :--- | :--- | :--- | :--- |
| **1** | **Schwierigkeitsstufen** (`Sanft`, `Normal`, `Hart`, `Umbrakar`) | Offen vor Phase 4 | Vorschlag: Schadens-/Spawn-Multiplikatoren 0,5× / 1,0× / 1,5× / 2,0×. *(Kurz klären: Bleiben 10 Leben ohne Regeneration auch auf `Sanft` strikt aktiv?)* |
| **2** | **Block-/Chunk-Größe & Sichtweite** | **Festgelegt (Erik: „ja“)** | `1,0 m` Blöcke, `16 × 256 × 16` (`16³` Sub-Chunks), Stufen `Mittel` 8 / `Hoch` 16 / `Ultra` 24–32 Chunks. |
| **3** | **Flut & Ebbe (Zyklus & Warnzeichen)** | **Empfehlung steht — wartet auf Eriks OK** | `24 Min` Zyklus (versetzt zum `20 Min` Tag/Nacht-Zyklus), Hub `±2 Blöcke` (`Y=62..66`), natürliche Warnzeichen (nasser Uferrand, Schaumkante, Rauschen). |
| **4** | **Online / Server** | **Festgelegt (Erik: Singleplayer zuerst)** | Zuerst reiner **Singleplayer** bis einschließlich Vorgrath. Online (`Spiel hosten` & 24/7-Server) erst danach in Zukunft. |
| **5** | **RPG-Elemente** | **Festgelegt (Erik: „7 ja“ → nach Vorgrath)** | Bewusst zurückgestellt bis nach Superboss Vorgrath, damit der Sandbox-Survival-Kern sauber rund läuft. |
