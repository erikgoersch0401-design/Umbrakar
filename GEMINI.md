# Projekt-Memory & Verbindliche Regeln (`Umbrakar`)

Dieses Dokument hält die verbindlichen Projektregeln für **Umbrakar** (erster Teil: **Umbrakar: Hollow**) dauerhaft fest.

## 1. Strikte Projekttrennung
- **Umbrakar** ist ein vollständig eigenständiges Projekt mit eigenem GitHub-Repository (`erikgoersch0401-design/Umbrakar`) und eigenem Google-Drive-Ordner (`Umbrakar`, ID `1ms173yBWhNoyR754zGJuRJNPu7vNN61I`).
- **Keine Vermischung:** Keine Verknüpfungen, Pfade, Dateien, IDs, Berichte oder Referenzen zu anderen Projekten übernehmen oder anlegen.

## 2. Farbcode: Umbrakar bleibt BLAU
- Alle Umbrakar-Prompts, Dokumentationen, UI-Elemente und Abschlussbericht-PDFs verwenden strikt den **blauen Umbrakar-Stil**:
  - Primär (Deep Navy): `#0B2545`
  - Oberfläche (Steel Blue): `#163A5F`
  - Akzent (Umbrakar Blue): `#1D63B8` / `#2E86DE`
  - Highlight (Ice Blue): `#E6F4FF`
  - Logo-Bögen oben (friedlich): Grün `#2BD478` außen, Blau `#339AF0` innen
  - Logo-Bögen unten (gefährlich): Schwarz `#05070A` außen, Grau `#8B98A5` innen

## 3. Engine & Architektur
- **Engine:** Godot 4 Standardversion (GDScript, kein Mono/C#), aktuell `4.8-stable`.
- **Genre:** Open-World-Survival-Sandbox (bewusst ohne „RPG“ im Namen; RAM- und GPU-fordernd auf starker Hardware, über Performance-Stufen skalierbar).
- **Welt im Code – kein Welteditor zuerst:** Terrain, Biome, Höhen, Chunks, Sonder-Chunks (Gigant-Berg) und Flut/Ebbe entstehen deterministisch per Seed im Code. Nur Spieleränderungen werden gespeichert (Delta-Speicherung).
- **Titel-Struktur:** `Umbrakar` ist der Markenname; der Untertitel gilt pro Welt/Teil (zuerst `Hollow`, später z. B. `Neon` mit eigenem Superboss).

## 4. Gameplay-Kernwerte (`Umbrakar: Hollow`)
- **Spieler:** `10` Leben, **keine automatische Regeneration**.
- **Superboss Vorgrath (Phase 7, ganz zuletzt):** ca. `30.000` Leben, gräbt sich ca. `40` Minuten zum Spieler, meidet bebaute Chunks, bricht an unbebauter Fläche aus, kann den unzerstörbaren Block abbauen, Phasen Jagd / Rückzug (nach je `100` Schaden) / Nest, zeitlich steigende Aggression.
- **Events & Mob-Bossfights:** Unangekündigt (Souls-Stil), in den Einstellungen dauerhaft abschaltbar.

## 5. Reihenfolge, Vorschau & Ehrlichkeit
- **Feste Reihenfolge:** 1. Hauptmenü mit Weltauswahl & Schwierigkeit → 2. Prozedurale Welt → 3. Normale Mobs & Survival → 4. Multiplayer, Events & ganz zuletzt Vorgrath.
- **Vorschau vor jedem großen Schritt:** Vor jeder neuen größeren Phase erst ein Mockup / eine Vorschau für Erik zeigen.
- **Absolute Ehrlichkeit:** Nichts als fertig melden, was nicht läuft und verifiziert ist. Jede Rückmeldung trennt sauber zwischen *Was läuft*, *Was nur Oberfläche ist* und *Was noch fehlt*.
- **Verbindliche Pflichtregel (Erik, 21.12.2026):** **Jeder Bericht in Git (`docs/berichte/`) oder Google Drive (`Umbrakar`) muss echte Live-Test-Screenshots aus dem laufenden Spiel enthalten** (mit Dateinamen und Drive-IDs; Mockups niemals als Spiel-Screenshot ausgeben).
- **Hygiene:** Keine UI-Emojis (nur saubere Vektor-/SVG-Icons), keine Passwörter oder Schlüssel im Repo oder in Berichten.
