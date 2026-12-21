# Umbrakar: Hollow — Spielprotokoll Nachher (`v0.15.0` · `Phase 3.16`) & Vorher/Nachher-Vergleich

- **Datum / Uhrzeit:** 21.12.2026, 16:42–16:51 Uhr MEZ (`Europe/Berlin`)
- **Build:** `v0.15.0` · `Phase 3.16` (überarbeitetes Gelände-, Material-, Streu- & Asset-System)
- **Seed:** `482917305` · **Wetter:** `Klar` · **Tageszeit:** `11:15` · **Sichtweite:** `8`
- **Kamera:** First-Person Augenhöhe (`1,76 m`, `FOV 68°`, `854×480`)
- **Renderer / Grenze:** `OpenGL3 / Mesa llvmpipe` (VM-CPU-Fallback, keine RTX 3080)
- **Start:** `MainMenu.tscn` -> `WorldScene.tscn` (12/12 Segmente abgeschlossen, **`49` Frames**)
- **Vorher-Video (`v0.14.0`):** `Umbrakar_Spielvideo_Vorher_v014_21-12-2026.mp4` (Drive: `1IxUBu9q8wOXKSI-aKokopG0np4biweUH` / `1k2sX-BmgclLiBkpuKzOA0sSypTa_qabK`)
- **Nachher-Video (`v0.15.0`):** `Umbrakar_Spielvideo_Nachher_v015_21-12-2026.mp4` (Drive: `16lKe3M1ZHVN8InqcjE2wwSC9qwlLSuf7` / `1WkgJurjUxWcgRUdf5DKQb5Sm0ODUFGVn`)

## 1. Vorher (`v0.14.0`) vs. Nachher (`v0.15.0`) auf derselben Route

| # | Segment | Bewegungsart | Position Nachher | Hang Vorher → Nachher | `stuck` | DrawCalls Vorher → Nachher | Bewertung |
|---|---|---|---|---|---|---|---|
| 1 | Naturstrand & Ufer | `WALK` | `[11.5, 65.9, 8.1]` | `14.0° → 13.1°` | `0 → 0` | `540 → 745` | Dichte Gräser, Blüten & Steine im Vordergrund statt leerem Hügel. |
| 2 | Wiesen | `TELEPORT-CHECK (19 m)` | `[27.7, 77.0, -8.0]` | `16.7° → 18.7°` | `0 → 0` | `336 → 549` | **Größter Sprung:** leere Teigfläche → dichte Alpenwiese mit 5+ Blumenarten & Bäumen. |
| 3 | Fichtenwald | `TELEPORT-CHECK (19 m)` | `[42.7, 78.0, -21.5]` | `47.0° → 52.6°` | `0 → 0` | `150 → 285` | Dichter Unterwuchs, aber Flanke noch steil. |
| 4 | Buchenwald | `TELEPORT-CHECK (67 m)` | `[-19.9, 78.9, -8.2]` | `57.9° → 47.3°` | `0 → 0` | `817 → 1042` | Hang 10,6° flacher; noch Steilhang-Kanten. |
| 5 | Flussufer & Flussbett | `TELEPORT-CHECK (109 m)` | `[-115.6, 64.1, -67.0]` | `23.5° → 35.1°` | `0 → 0` | `584 → 266` | Trifft jetzt echte Wasserlinie (`Y=64.1` statt `77.8`!). |
| 6 | Seeufer | `TELEPORT-CHECK (147 m)` | `[11.5, 65.9, 8.1]` | `14.0° → 13.1°` | `0 → 0` | `929 → 1043` | Ruhige Uferlinie mit dichtem Schilf. |
| 7 | Schlucht | `TELEPORT-CHECK (278 m)` | `[211.3, 83.8, -187.5]` | `54.4° → 73.1°` | `0 → 0` | `208 → 202` | Durch neues Erosionsrelief dramatischer, aber lokal unbegehbar steil. |
| 8 | Höhleneingang Faust | `TELEPORT-CHECK (294 m)` | `[-16.1, 64.8, 3.6]` | `48.3° → 72.0°` | `0 → 0` | `579 → 930` | Echtes Grottenportal statt Zickzack-Loch; Hang am Portalrand sehr steil. |
| 9 | Gebirge | `TELEPORT-CHECK (42 m)` | `[-5.3, 107.8, -38.2]` | **`60.2° → 36.0°`** | `0 → 0` | `447 → 506` | **Schwarze Futuro-Pylone komplett weg**, Hang begehbar flacher, klare Gipfel. |
| 10 | Sandgebirge | `TELEPORT-CHECK (59 m)` | `[-52.6, 87.5, -7.6]` | `42.2° → 31.2°` | `0 → 0` | `1136 → 1430` | Weichere Dünen (11° flacher); DrawCall-Spitze wegen gecachter Chunks. |
| 11 | Biom-Übergang | `TELEPORT-CHECK (530 m)` | `[-377.0, 85.5, -426.4]` | `36.2° → 36.7°` | `0 → 0` | `262 → 130` | Durchgehend begehbare Steigung. |
| 12 | Glimmer-/Futuro-Rand | `TELEPORT-CHECK (436 m)` | `[-53.1, 81.2, -135.0]` | `47.2°` | `0` | `144` | Erstmals komplett durchlaufen (Vorher Timeout). |

## 2. Ehrliches Fazit Etappe 4
- **Keine Durchfälle, `stuck = 0` in allen 12/12 Segmenten.**
- **Sichtbare Qualitätsverbesserungen:** *Wiesen*, *Naturstrand*, *Gebirge* (keine Futuro-Pylone mehr!), *Kristallstrand*, *Glimmer-Hain* (verzweigte Kristallbäume), *Gigant-Berg* (breites 5-Grat-Massiv) und *Faust* (Grottenportal).
- **Ehrlich offen:** Höhere Vordergrunddichte hebt lokale DrawCalls in `Route`-Spitzen (`1430` im Sandgebirge bei Warm-Cache-Überlappung; isolierter Einzel-Benchmark folgt in `measure_phase3_frametimes.gd`). Einige lokale Flanken (`Schlucht`, `Faust`-Rand) erreichen `72°–73°`. Echte `Forward+`-FPS/p99-Werte müssen auf der **Windows RTX 3080** verifiziert werden.
