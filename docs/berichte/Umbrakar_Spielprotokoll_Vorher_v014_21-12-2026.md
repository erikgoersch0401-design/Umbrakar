# Umbrakar: Hollow — Spielprotokoll Vorher (`v0.14.0` · `Phase 3.15`)

- **Datum / Uhrzeit:** 21.12.2026, 15:33–15:43 Uhr MEZ (`Europe/Berlin`)
- **Build / Commit:** `v0.14.0` · `Phase 3.15` (Commit `16c3114`)
- **Seed:** `482917305` · **Wetter:** `Klar` · **Tageszeit:** `11:15` · **Sichtweite:** `8`
- **Kamera:** First-Person Augenhöhe (`1,76 m`, `FOV 68°`, `854×480`)
- **Renderer / Grenze:** `OpenGL3 / Mesa llvmpipe` (VM-CPU-Fallback, keine RTX 3080)
- **Start:** `MainMenu.tscn` -> `WorldScene.tscn` (keine Galerie-Kamera)
- **Quelle:** `tests/playthrough_route.gd -- --phase=vorher` (`45` Frames gespeichert; Segment 12 `Glimmer_Futuro_Rand` lief nach 10 Min in das VM-Command-Timeout)

## 1. Streckenprotokoll (ehrlich — mit `TELEPORT-CHECK`-Kennzeichnung)

| # | Segment | Bewegungsart | Endposition `[x, y, z]` | Max. Hang | `stuck` | DrawCalls | Befund |
|---|---|---|---|---|---|---|---|
| 1 | Naturstrand & Ufer | `WALK` | `[11.5, 66.0, 9.1]` | `14.0°` | `0` | `540` | Kahler, runder Beigebraun-Hügel blockiert die Sicht; kein Gras/Kiesel/Treibholz im Vordergrund. |
| 2 | Wiesen | `TELEPORT-CHECK (33 m)` | `[27.7, 77.0, -23.0]` | `16.7°` | `0` | `336` | Glatte Teigfläche mit 1 einzelnen Stein und 1 einzelnen Farn — leere Bildhälften. |
| 3 | Fichtenwald | `TELEPORT-CHECK (19 m)` | `[42.8, 88.1, -37.9]` | **`47.0°`** | `0` | `150` | Sehr steile Flanke am Waldrand; kaum Unterholz. |
| 4 | Buchenwald | `TELEPORT-CHECK (68 m)` | `[-21.4, 85.6, -19.2]` | **`57.9°`** | `0` | `817` | Steile Schlammwand direkt vor der Kamera; keine Buchen/Laubstreu im Sichtfeld. |
| 5 | Flussufer & Flussbett | `TELEPORT-CHECK (46 m)` | `[24.5, 77.8, -23.7]` | `23.5°` | `0` | `584` | Glatte gelbbraune Mulde ohne sichtbares Flusswasser; nur 2 einsame Grasbüschel rechts. |
| 6 | Seeufer | `TELEPORT-CHECK (38 m)` | `[11.5, 66.0, 9.1]` | `14.0°` | `0` | `929` | Ufer zu kahl, DrawCalls steigen durch gecachte Chunks stark an. |
| 7 | Schlucht | `TELEPORT-CHECK (234 m)` | `[162.9, 79.4, -172.2]` | **`54.4°`** | `0` | `208` | Unbegehbare Steilrampe statt gegliederter Felswand. |
| 8 | Höhleneingang Faust | `TELEPORT-CHECK (248 m)` | `[-15.2, 65.7, 1.2]` | **`48.3°`** | `0` | `579` | Sichtbare blockartige Zickzack-Naht am Schachtrand auf kahler Erde. |
| 9 | Gebirge | `TELEPORT-CHECK (45 m)` | `[12.0, 93.2, -39.7]` | **`60.2°`** | `0` | `447` | **Klumpen-Kuppeln** in blauweißem Dunst + **schwarze Kegelpylone** mitten im Tal! |
| 10 | Sandgebirge | `TELEPORT-CHECK (75 m)` | `[-52.9, 86.0, -6.2]` | `42.2°` | `0` | **`1136`** | Übergang zu Buchenwald wirkt abgeschnitten; DrawCalls spitze bei `1136`. |
| 11 | Biom-Übergang | `TELEPORT-CHECK (543 m)` | `[-377.5, 83.4, -441.2]` | `36.2°` | `0` | `262` | Große leere Hangflächen zwischen vereinzelten Bäumen. |
| 12 | Glimmer-/Futuro-Rand | *Timeout vor Abschluss* | — | — | — | — | VM-Laufzeitlimit (600 s) nach 45 Frames auf CPU `llvmpipe` erreicht. |

## 2. Dokumentierte Klump-, Bühnen- und Diorama-Stellen (mit Ursache in 1 Satz)

1. **`klump_vorher_Naturstrand_und_Ufer.png`:** Ein glatter, aufgeblasener Erdhügel füllt den Vordergrund ohne Kiesel, Treibholz oder Gras, weil das Dichtefeld zu wenig Mittel-/Mikrorelief und die Ufer-Streuung zu geringe Dichte hat.
2. **`klump_vorher_Wiesen.png`:** Eine einfarbig-olivbraune Teigfläche mit genau einem einzelnen Stein und einem Farn wirkt wie eine leere Bühne, weil die Bodenstreu nicht geclustert und zu dünn verteilt ist.
3. **`klump_vorher_Buchenwald.png`:** Eine kahle `57,9°`-Erdkante klebt vor der Kamera ohne Buchen oder Laubstreu, weil die Hangform nicht terrassiert ist und der Waldrand-Spawner steile Flanken kahl lässt.
4. **`klump_vorher_Flussufer_und_Flussbett.png`:** Eine glatte gelbbraune Rinne ohne Wasser und Steine sieht nicht nach Flussufer aus, weil die Rinne zu hoch über `SEA_LEVEL` eingeschnitten und ohne Ufer-Cluster gestaltet ist.
5. **`klump_vorher_Hoehleneingang_Faust.png`:** Eine scharfe Zickzack-Stufe durchschneidet die kahle Böschung, weil der vertikale runde Schacht abrupt auf das glatte Höhentopologie-Feld trifft statt als Fels-Grotte in einen Hang eingeschnitten zu sein.
6. **`klump_vorher_Gebirge.png`:** Runde, ausgewaschene blauweiße Bergkuppeln stehen hinter einem Pulk schwarzer Kegel-Pylone mit Cyan-Ringen, weil `Mount`/`Gigant`-Rücken zu weich geglättet sind, der Höhennebel zu milchig wirkt und `futuro_pylon` in einer zu klobigen Säulenform erzeugt wird.
7. **`klump_vorher_Sandgebirge.png`:** Der Testpunkt landet an einem dunklen Laubwald-Steilhang vor einer hellen Sandkuppel, weil die Suchfunktion den Rand des Bioms statt eines charakteristischen Dünenkamms traf und Material-/Formkontraste zu flach sind.

## 3. Zusammenfassung Etappe 1 (Input für Etappe 2)
- Keine Durchfälle oder `stuck > 0` in den 11 abgeschlossenen Segmenten, **aber** mehrere unbegehbar steile Hänge (`47°–60°`).
- Hauptursachen des Klumpen-Looks sind eindeutig **systemisch**: fehlendes Mehrskalen-Relief, zu kahle/ungeclusterte Streuung, zu einfarbige Teig-Materialien, milchiger Nebel, klobige `futuro_pylon`-Säulen und ein vertikaler statt grottenartiger Faust-Eingang.
- Ziel für **Etappe 2 (`v0.15.0 · Phase 3.16`)**: alle 8 Ursachen systemweit beheben und danach dieselbe Route + alle 20 Ziel/Ist-Paare auf Augenhöhe erneut prüfen.
