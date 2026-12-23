# Map-Elemente vs. Umgebung (Verbindliche Trennung — v0.25.0)

Dieses Dokument trennt eindeutig zwischen **festen Boden-Schichten (Umgebung)** und **temporären, abbaubaren Map-Elementen**, die auf Untergrundverlust reagieren.

## 1. Kategorie A — Umgebung (Boden-Schichten / Terrain)
Fester Bestandteil der Gelände-Geometrie. Kann abgebaut/umgeformt werden, **löst sich aber nicht als separates Objekt auf** und speichert Höhen-/Voxel-Änderungen über `DeltaStorage`.

- Gras-Oberboden / Wiese
- Erde / Humus / Ascheboden
- Sand / Glimmersand
- Kies / Geröll-Schicht
- Stein / Fels / Tiefenfels / Basalt
- Grundgestein (Bedrock, unzerstörbar)

## 2. Kategorie B — Temporäre Map-Elemente (Assets auf der Umgebung)
Alle auf dem Terrain platzierten Objekte (Vegetation, Steine/Felsbrocken, Deko-Assets). **Alle** sind abbaubar und werden über `MapElementSupportSystem.gd` gegen den Untergrund unter ihrem Fußabdruck geprüft.

### 2.1 Kleine Elemente (`Höhe <= 5 cm` / `0,05 m`)
- **Regel bei Untergrundverlust (`>= 70 %` fehlt):** Lösen sich **sofort ohne Fallanimation** auf (Performance-Schutz, kein Schweben in der Luft).
- **Beispiele:** Winzige Blumen, Bodendecker, Moos-Flecken, kleine Kraut-/Gras-Elemente, kleine Aschebüschel.

### 2.2 Größere Elemente (`Höhe > 5 cm` / `0,05 m`)
- **Regel bei Untergrundverlust (`>= 70 %` fehlt):** Dürfen **nicht** wie in Minecraft in der Luft schweben. Sie **kippen in Richtung des fehlenden Untergrunds** (`tip_direction`).
- **Beispiele & Verhalten:**
  - **Bäume (14 Arten, inkl. Fichte/Buche/Zwerg/Glimmer/Asche):** Kippen über das Scharnier **in Richtung des fehlenden Untergrunds** (wie beim Fällen, kein gerades Herunterfallen wie ein Stock!) und **rollen anschließend** entlang der Gelände-Neigung weiter, bis sie an einer passenden flachen Stelle zur Ruhe kommen.
  - **Steine & Felsbrocken (440 Biom-Gesteinstypen):** Lösen sich, kippen in Richtung der fehlenden Stütze und rollen hangabwärts.
  - **Größere Büsche, Kristallcluster, Pilze & Glas-Pflanzen (`> 5 cm`):** Kippen weg bzw. brechen/lösen sich in Richtung des Lochs auf.

## 3. Performance-Schwellwert (70-%-Stützflächen-Regel)
- Es werden **9 Stützpunkte** (Zentrum + 8 Ringpunkte im Fußabdruck) **nur dann** geprüft, wenn direkt in der Nähe Boden abgebaut wird (`sculpt_sphere`).
- Kein dauerhafter Frame-für-Frame-Scan über die ganze Welt.
- **Schwellwert:** `missing_ratio >= 0.70` (`<= 30 %` Boden verbleibend) → Element reagiert sofort.
- **Kipprichtung:** Vektor vom Element-Zentrum zum Schwerpunkt der **fehlenden** Stützpunkte (`tip_direction`).

## 4. Verknüpfte Dateien im Code
- [`scripts/world/MapElementSupportSystem.gd`](../scripts/world/MapElementSupportSystem.gd) — Klassifizierung (`<= 5 cm` vs. `> 5 cm`), 70-%-Prüfung, Kipprichtung & Hangabwärts-Rollvektor.
- [`scripts/world/FallenTree.gd`](../scripts/world/FallenTree.gd) — Kipp-Animation + anschließendes **Rollen hangabwärts** entlang des Geländes.
- [`scripts/world/ChunkManager.gd`](../scripts/world/ChunkManager.gd) — Löst `tree_undermined` aus, sobald `>= 70 %` des Untergrunds unter einem Baum weggegraben werden.
- [`scripts/world/FluidFlowSystem.gd`](../scripts/world/FluidFlowSystem.gd) — Wasser & Lava fließen beim Abbauen nach.
