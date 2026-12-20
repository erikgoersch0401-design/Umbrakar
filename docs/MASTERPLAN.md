# Umbrakar: Hollow — Strukturierter Masterplan

**Stand:** 20.12.2026 (Europe/Berlin) · **Farbcode:** Blauer Umbrakar-Stil · **Engine:** Godot 4.8 Standard (GDScript)  
**Grundprinzip:** Prozedurale Welt im Code (Seed + Noise + Threaded Chunks + Delta-Speicherung) — **kein Welteditor zuerst**.

---

## 1. Leitprinzipien & Zielarchitektur

1. **Strikte Projekttrennung:** Eigenständiges Projekt, eigenes Repository (`erikgoersch0401-design/Umbrakar`), eigener Google-Drive-Ordner (`Umbrakar`).
2. **Code-first Weltgenerierung:** Die Regeln (Seed, Biome, Höhen, Wälder, Berge, Wasser, Sonder-Chunks, Gezeiten) liegen im Code. Gleicher Seed + gleiche Regeln = reproduzierbar identische Welt.
3. **Delta-Speicherung:** Aus dem Seed generierte Chunks werden nicht voll abgespeichert; gespeichert werden nur Spieleränderungen (abgebaute/gesetzte Blöcke, platzierte Objekte, Chunk-Bebauungsmarker für Vorgrath).
4. **Performance-Skalierung:** `Forward+`-Renderer in Godot 4 für hohe Grafik- und GPU-Auslastung auf starken Rechnern; Chunk-Aufbau und Meshing in Worker-Threads ohne Frame-Einfrieren; Sichtweite und Qualität in Stufen einstellbar.
5. **Modulare Multi-Welt-Struktur:** Gemeinsamer Kern `Umbrakar`; jede Welt/jeder Teil ist ein eigenes Modul mit Untertitel, Biom-Profil und genau einem Superboss (Startteil: **`Hollow`** mit Superboss **Vorgrath**; spätere Teile z. B. **`Neon`**).
6. **Vorschau- & Ehrlichkeitspflicht:** Vor jedem großen Schritt erfolgt eine Vorschau / ein Mockup für Erik. Jede Phase endet mit einem real getesteten Stand und einer ehrlichen Abgrenzung (*Was läuft / Was nur Oberfläche ist / Was fehlt*).

---

## 2. Phasenplan (Phase 0 bis Phase 7 + Später)

| Phase | Titel | Status | Vorab-Mockup | Kern-Abnahme |
| :--- | :--- | :--- | :--- | :--- |
| **Phase 0** | Fundament, Trennung & Godot-4-Setup | **In Umsetzung / Aktiv** | Hauptmenü-Mockup liegt vor | Eigenes Repo + Drive, Godot 4.8 Standard startet Projekt fehlerfrei, Regeln & Masterplan abgelegt |
| **Phase 1** | Hauptmenü, Weltauswahl & Persistenz | **In Umsetzung / Aktiv** | `docs/Umbrakar-Hollow-Mockup.png` | Menü in Blau/Grau, 4-Bögen-Logo, Welten-Liste (Name, Seed, Schwierigkeit, Datum) persistent, Einstellungen inkl. Events-Schalter, Tests + Screenshots + Win64-Build |
| **Phase 2** | Prozeduraler Weltkern (Code, kein Editor) | Geplant | **Pflicht vor Start:** 3D-Block-Stil & HUD-Mockup | Neue Welt mit Seed erzeugen → laufen → bauen/abbauen → speichern → neu laden: Terrain identisch, Änderungen da, keine Freezes |
| **Phase 3** | Weltregeln vertiefen & Performance | Geplant | **Pflicht vor Start:** Gigant-Berg, Gezeiten & Debug-Ansicht | Gigant-Berg deterministisch & mit Spawn-Mindestabstand; Flut/Ebbe überflutet Flachzonen; Performance-Stufen stabil |
| **Phase 4** | Normale Mobs, Survival & unzerstörbarer Block | Geplant | **Pflicht vor Start:** 10-HP-HUD, Ressourcen & Mob-Vorschau | 10 Spieler-Leben ohne Auto-Regen, normale Mobs & Kampf, Ressourcen, unzerstörbarer Block blockt Spieler-Abbau |
| **Phase 5** | Multiplayer (Hosten & dedizierter Server) | Geplant | **Pflicht vor Start:** Lobby- & Server-Browser-Mockup | 5a: Lokal hosten (läuft solange Host online); 5b: Externer 24/7-Server mit Freunde-Einladung |
| **Phase 6** | Unangekündigte Events & Mob-Bossfights | Geplant | **Pflicht vor Start:** Event-Atmosphäre & Boss-Konzept | Unangekündigte Events/Bossfights (Souls-Stil) aktiv; bei deaktiviertem Schalter in Einstellungen 100 % aus |
| **Phase 7** | Superboss Vorgrath (`Hollow`-Finale) | Geplant | **Pflicht vor Start:** Vorgrath-Visual, Ausbruch & Nest | ~30.000 HP vs. 10 HP, keine Regeneration, ~40-Min-Graben, meidet bebaute Chunks, durchbricht unzerstörbaren Block, Jagd/Rückzug (je 100 Schaden)/Nest, steigende Aggression |
| **Später** | Post-Hollow Erweiterungen | Backlog | Je Feature | Erdbeben, optionale RPG-Elemente, neue Welten (`Neon` + eigener Superboss), ggf. interner Struktur-Editor |

---

## 3. Detaillierte Arbeitspakete je Phase

### Phase 0 — Vorbereitung & Fundament
- **Trennung:** Eigenes Antigravity-Projekt `Umbrakar`, GitHub-Repo `erikgoersch0401-design/Umbrakar`, Verknüpfung zum Drive-Ordner `Umbrakar`.
- **Engine:** Godot 4.8 Standard (GDScript, `Forward+`), saubere Ordnerstruktur (`assets/`, `scenes/`, `scripts/`, `docs/`, `tests/`).
- **Dokumentation & Regeln:** Original-PDF, Mockup, Zusammenfassung, `GEMINI.md`, `docs/MASTERPLAN.md`, `README.md`.
- **Qualitätssicherung:** GitHub Actions Workflow für automatische Headless-Tests und Windows-64-Bit-Export.

### Phase 1 — Hauptmenü, Weltauswahl & Persistenz
- **Optik (Blau/Grau wie Mockup):**
  - Atmosphärischer Blau-/Dunkelwald-Berghintergrund.
  - Renault-inspiriertes 4-Bögen-Logo: oben grün & blau (friedlich), unten schwarz & grau (gefährlich), mittig `UMBRAKAR` / `H O L L O W`.
  - Zahnrad-Button oben links (Einstellungen), sauberes Power-Symbol + `Beenden` unten (ohne fehlerhafte Glyphen), Fußzeile `Spieler 10 Leben · Vorgrath ca. 30.000 Leben · keine Regeneration`.
- **Funktionalität:**
  - Linkes Panel: `Einzelspieler` (startet/prüft ausgewählte Welt — in Phase 1 ehrlicher Phase-2-Übergangsdialog mit gespeicherten Weltdaten), `Spiel hosten` (bewusst Oberfläche / Phase-5-Vorschau), `Server` (bewusst Oberfläche / Phase-5-Vorschau), Live-Status der Event-Einstellung.
  - Rechtes Panel: Deterministisches Seed-Vorschaubild (gleicher Seed = gleiches Panorama), scrollbare Welten-Liste (Name, Seed, Schwierigkeit, Datum, Auswählen & Löschen), Button `Neue Welt erstellen` (Modal mit Name, eigenem/zufälligem Seed, Schwierigkeit), 4 Schwierigkeitsstufen (`Sanft`, `Normal`, `Hart`, `Umbrakar`).
  - Persistenz: `user://worlds.json` und `user://settings.json` (inkl. Events-Schalter, Performance-Stufe, Audio, Vollbild).

### Phase 2 — Prozeduraler Weltkern (Code, kein Editor)
- **Vorab-Vorschau:** Mockup von 3D-Block-Optik, Beleuchtung, Wasser und Minimal-HUD für Erik.
- **Module (`scripts/world/`):**
  - `WorldSeed.gd`: Deterministischer Hash & Sub-Seed-Ableitung für Höhen, Biome, Bäume, Sonder-Chunks.
  - `TerrainGenerator.gd`: FastNoiseLite-Schichten für Ebenen, Wälder, Berge, Flüsse/Seen.
  - `ChunkManager.gd` & `ChunkMesher.gd`: Asynchrones Laden/Generieren/Meshen via `WorkerThreadPool` im Chunk-Radius um den Spieler, sauberes Entladen.
  - `DeltaStorage.gd`: Speichert ausschließlich Spieleränderungen pro Chunk (`user://worlds/<world_id>/chunks/cx_cz.bin`) plus Bebauungs-Zähler (später direkt von Vorgrath genutzt).
  - `PlayerController.gd`: First-Person-Bewegung, Kollision, Raycast-Block-Abbau und -Platzierung.
  - `DayNightCycle.gd`: Dynamisches Sonnen-/Mondlicht & Himmelsfarbe.

### Phase 3 — Weltregeln vertiefen & Performance
- **Gigant-Berg (Sonder-Chunk):** Deterministische Prüfung je Region/Chunk mit niedriger Wahrscheinlichkeit und konfigurierbarem Mindestabstand zum Spawnpunkt; markante überragende Silhouette.
- **Flut & Ebbe:** Globaler deterministischer Gezeiten-Zeitgeber hebt/senkt den Meeresspiegel langsam und vorhersehbar; Ufer und flache Zonen werden periodisch überflutet und wieder freigegeben.
- **Performance-Stufen:** Live umschaltbarer Chunk-Radius (`Mittel` / `Hoch` / `Ultra`), Schatten- & LOD-Optionen.
- **Optionales internes Debug-Werkzeug:** 2D-Seed-/Biom-/Chunk-Ansicht (nur für Entwicklung/Feintuning, kein Spieler-Welteditor).

### Phase 4 — Normale Mobs, Survival & unzerstörbarer Block
- **Survival-Kern:** Exakt `10` Spieler-Leben, keine automatische Regeneration; Schaden, Tod, Respawn, grundlegendes Inventar & Ressourcen-Abbau.
- **Normale Mobs:** Biom- und tageszeitabhängiges Spawning, Navigation/Verfolgung, Nahkampfschaden, Ressourcen-Drops.
- **Unzerstörbarer Block:** Spezieller Tiefen-/Kammer-Block (`hardness = INF` für Spielerwerkzeuge), hinter dem seltene Ressourcen liegen; trägt Flag `breakable_by_supermob = true` als Vorbereitung für Phase 7.

### Phase 5 — Multiplayer
- **5a — Spiel hosten (lokal):** Godot `ENetMultiplayerPeer`, Host startet eigene Welt als Server; Welt läuft solange der Host online ist; Synchronisation von Seed, Chunk-Deltas, Spielern und Mobs.
- **5b — Server (24/7 extern):** Dedizierter Godot-Headless-Server, Server-Eintrag/Direktverbindung, Freunde-Einladungssystem.

### Phase 6 — Unangekündigte Events & Mob-Bossfights
- **Event-Director:** Triggert Live-Events und Mob-Bossfights ohne Vorwarnung/Countdown (Souls-Stil).
- **Abschaltbarkeit:** Prüft strikt `SettingsStore.events_without_warning` — bei `false` keinerlei unangekündigte Events oder Boss-Spawns.

### Phase 7 — Superboss Vorgrath (`Hollow`-Finale)
- **Ein Superboss pro Welt:** Riesenwurm **Vorgrath** (~30.000 Leben, keine Regeneration; Spieler 10 Leben, keine Regeneration).
- **Annäherung (~40 Minuten):** Unterirdische Grab-Simulation Richtung Spieler; prüft `DeltaStorage` und **meidet bebaute Chunks**; bricht ausschließlich an unbebauter Oberfläche aus.
- **Blockdurchbruch:** Zerstört den unzerstörbaren Block und eröffnet Zugang zu dahinterliegenden Ressourcen.
- **Kampfphasen:**
  1. **Jagd:** Direkter Angriff mit zeitlich steigender Aggression.
  2. **Rückzug:** Nach jeweils `100` erlittenem Schaden zieht sich Vorgrath unterirdisch zurück und formiert neu.
  3. **Nest:** Unterirdische/entlegene Nest-Phase mit hoher Gefahr und Ressourcen-Belohnung.

### Später (Post-Hollow)
- Erdbeben-System, optionale RPG-Mechaniken, weitere Welten/Teile mit eigenem Untertitel & Superboss (z. B. `Umbrakar: Neon`), ggf. kleiner interner Struktur-Editor für handgebaute Ruinen/Nester.

---

## 4. Offene Entscheidungen — Strukturierte Entscheidungsvorlage für Erik

Diese 5 Punkte blockieren Phase 0 und 1 **nicht**, sollten aber vor dem Start von Phase 2, 3 bzw. 5 festgelegt werden:

| # | Offene Entscheidung | Konkreter Vorschlag (Empfehlung) | Benötigt vor |
| :--- | :--- | :--- | :--- |
| **1** | **Schwierigkeitsstufen** (`Sanft`, `Normal`, `Hart`, `Umbrakar`) | `Sanft`: geringerer Mob-Schaden (0,5×), mehr Ressourcen, langsamere Vorgrath-Aggression · `Normal`: Standard (1,0×, 10 Leben, keine Regen) · `Hart`: Mob-Schaden 1,5×, häufigere Spawns, schnellerer Aggressionsanstieg · `Umbrakar`: Mob-Schaden 2,0×, knappe Ressourcen, maximale Aggression. *(Frage an Erik: Bleiben 10 Leben ohne Regeneration auch auf `Sanft` strikt aktiv?)* | Phase 4 (Grundwerte ab Phase 2) |
| **2** | **Blockgröße, Chunk-Größe & Sichtweite** | Blockgröße `1,0 m`; Chunks `16 × 256 × 16` (intern in `16×16×16` Sub-Chunks für hohe Gigant-Berge & schnelles Meshing); Performance-Stufen: `Mittel` = 8 Chunks, `Hoch` = 16 Chunks, `Ultra` = 24–32 Chunks. | **Phase 2** |
| **3** | **Flut & Ebbe (Zyklus & Warnzeichen)** | Vollzyklus ca. `24 Minuten` (Ebbe → Flut → Ebbe), `+3` bis `+5` Blöcke Tidenhub; natürliche Warnzeichen ohne UI-Spam: steigendes Wasserrauschen, Schaumkante am Ufer, langsam ansteigender Pegel. | **Phase 3** |
| **4** | **Server-Betrieb (24/7 & Einladungen)** | Eigener Godot-4-Headless-Server (Docker auf kleinem Linux-VPS, ab ca. 5–10 €/Monat) + kurzer Einladungscode/Lobby-Token für Freunde. | **Phase 5** |
| **5** | **RPG-Elemente (ob & wann)** | Bewusst zurückstellen bis nach Phase 7, damit der Survival-Sandbox-Kern + Vorgrath zuerst kompromisslos rund laufen. | Nach Phase 7 |
