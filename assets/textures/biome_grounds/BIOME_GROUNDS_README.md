# Umbrakar: Hollow — 16 Einheitliche 1K-PBR-Biom-Böden (`11_Biom_Boeden_1K_PBR`)

- **Auflösung:** `1024×1024` nahtlos kachelbar (FFT-exakt, `0` Kanten-Artefakte).
- **Normalmap-Konvention:** OpenGL `+Y` (Godot-4-Standard, identisch zu `assets/textures/pbr/grass_nor.jpg`).
- **Referenz-Biom:** `BIOME_PLAINS` (Wiesen & Hochland) nutzt weiterhin die vorhandenen 1K-Sets `assets/textures/pbr/grass_*` und `earth_*`.
- **Schnee-Fix:** `ground_schnee_sauber_*` ersetzt das bisherige fleckige `assets/textures/pbr/snow_*`.
- **Wasser & Himmel:** Bestehende 1K/2K-Sets im Repo (`assets/textures/water/` & `assets/textures/sky/`) bleiben unverändert.

## Zuordnung (`BIOME_GROUNDS_MAPPING.json`)

| Key | Offizielle `TerrainGenerator`-Biome | Maps | Empf. `triplanar_scale` |
| --- | --- | --- | --- |
| `ground_fichtenwald` | `BIOME_FOREST` | diff, nor, rough | `0.24` |
| `ground_buchenwald` | `BIOME_BEECH_FOREST` | diff, nor, rough | `0.24` |
| `ground_zwergenwald` | `BIOME_DWARF_FOREST` | diff, nor, rough | `0.26` |
| `ground_bergwiese` | `BIOME_ALPINE_MEADOW` | diff, nor, rough | `0.22` |
| `ground_frosttundra` | `BIOME_FROST_TUNDRA` | diff, nor, rough | `0.2` |
| `ground_schnee_sauber` | `BIOME_MOUNTAIN`, `BIOME_GIGANT` | diff, nor, rough | `0.18` |
| `ground_gebirge_fels` | `BIOME_MOUNTAIN`, `BIOME_GIGANT` | diff, nor, rough | `0.18` |
| `ground_naturstrand_kiesel` | `BIOME_SHORE` | diff, nor, rough | `0.25` |
| `ground_steppe_savanne` | `BIOME_STEPPE` | diff, nor, rough | `0.22` |
| `ground_sandgebirge` | `BIOME_SAND_MOUNTAIN` | diff, nor, rough | `0.2` |
| `ground_glimmerstrand` | `BIOME_CRYSTAL_SHORE` | diff, nor, rough | `0.24` |
| `ground_glimmer_hain` | `BIOME_GLIMMER` | diff, nor, rough, emis | `0.22` |
| `ground_futuro_sektor` | `BIOME_FUTURO` | diff, nor, rough, emis | `0.22` |
| `ground_aschensaum` | `BIOME_ASH_BORDER` | diff, nor, rough | `0.22` |
| `ground_ascheforst` | `BIOME_ASH_FOREST` | diff, nor, rough, emis | `0.22` |
| `ground_feuerhoehle_basalt` | `BIOME_FIRE_CAVE` | diff, nor, rough, emis | `0.24` |
