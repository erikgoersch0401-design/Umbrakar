# Biom-Labor — Kurzanleitung (Deutsch, Schritt für Schritt)

**Stand:** 22.12.2026 (`v0.19.0`) · **Szene:** `scenes/dev/BiomLabor.tscn` · **Schalter:** `GameConfig.use_layer_terrain = false` (alter Welt-Weg bleibt bis zu Eriks Abnahme aktiv)

---

## 1. Biom-Labor öffnen
1. Im Ordner `Umbrakar` `git pull origin main` ausführen.
2. Projekt in **Godot 4.8 Standard** öffnen.
3. Szene `scenes/dev/BiomLabor.tscn` öffnen und mit **`F6`** (Aktuelle Szene starten) ausführen.

## 2. Kamera & Navigation
- **Kamera drehen:** Rechte Maustaste gedrückt halten + Maus bewegen.
- **Zoomen:** Mausrad hoch / runter.
- **Spielen auf Augenhöhe:** Oben links auf **„Spielen (Augenhoehe)“** klicken.
  - **`WASD`** = Laufen · **`Shift`** = Rennen · **`Leertaste`** = Springen · **`Esc`** = zurück in den Editor.

## 3. Bereiche selbst formen (nicht zerstörend!)
Alle Änderungen landen auf der **eigenen Korrektur-Ebene** (`override_*`). Die prozedurale Grundlage wird niemals überschrieben.
1. **Formen-Pinsel:** `Heben`, `Senken`, `Glaetten`, `Abflachen`, `Boeschung`, `Felsstufe` — danach mit der **linken Maustaste** über das Gelände ziehen.
2. **Schicht-Pinsel (Dicke & Gewicht):** `Erde +` / `Erde -`, `Wiese +` / `Wiese -`, `Felsen frei`. Die Stapelregel verhindert automatisch negative Dicken (Abtragen von Erde legt Felsen darunter frei — **kein Loch ins Leere**).
3. **Bewuchs- & Wasser-Werkzeug:** `Gras`, `Buesche`, `Baeume`, `Radieren`, `Ufer formen`, `Flusspunkt` (fügt einen Stützpunkt zum Bachlauf hinzu).
4. **Regler:** `Groesse (m)` (1,5–24,0 m) und `Staerke (%)` (10–100 %).

## 4. Prüfen & Vergleichen
- **Prüf-Ansichten (Dropdown):**
  - `Normal (PBR-Schichten)`
  - `Schicht-Gewichte (R=Fels, G=Wiese, B=Erde)`
  - `Hohlraeume / Stapelfehler (Rot=Fehler)`
  - `Hangneigung (Gruen=Laufen, Gelb=Rutschen, Rot=Klettern)`
  - `Kollisions-Abweichung (Blau=0,00 m)`
  - `Chunk-Naehte (16 m Raster)`
- **Zielreferenz überblenden:** Schalter aktivieren, um die Ziel-Grafik direkt über die Live-Ansicht zu legen.
- **Korrektur-Ebene aktiv:** Ein-/Ausschalten, um sofort zwischen Original-Grundlage und deinen Handkorrekturen zu vergleichen.

## 5. Rückgängig, Sicherungsstände & Profil speichern
- **Rückgängig / Wiederholen** für jeden Pinselstrich (bis zu 32 Schritte).
- **Sicherungsstände:** Namen eingeben (z. B. `vor Ufer-Korrektur`) → **„Sichern“**. Mit **„Laden“** jederzeit exakt zurückspringen.
- **Grundlage neu erzeugen (ohne Verlust):** Berechnet das prozedurale Gelände neu, ohne deine Handkorrekturen zu löschen.
- **Biom-Profil speichern:** Speichert als JSON unter `data/biome_profiles/`. Ist ein Profil als `approved: true` freigegeben, wird automatisch eine neue Versionsnummer (`_v2.json`, …) angelegt.
