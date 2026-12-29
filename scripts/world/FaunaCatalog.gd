class_name FaunaCatalog
extends RefCounted

## Zentraler Katalog fuer alle 27 geriggten Fauna-GLBs (Phase 4.0 / v0.40.0).
## Quelle: Umbrakar/3D-Assets/10_Tiere_Zwerge_Insekten & data/fauna_biome_mapping.json.
## Exakte Klimazonen- und Biom-Zuordnung nach TerrainGenerator.BIOME_*.

const BIOME_SHORE := 0
const BIOME_PLAINS := 1
const BIOME_FOREST := 2
const BIOME_MOUNTAIN := 3
const BIOME_GIGANT := 4
const BIOME_GLIMMER := 5
const BIOME_FUTURO := 6
const BIOME_CRYSTAL_SHORE := 7
const BIOME_ASH_FOREST := 8
const BIOME_BEECH_FOREST := 9
const BIOME_FIRE_CAVE := 10
const BIOME_SAND_MOUNTAIN := 11
const BIOME_DWARF_FOREST := 12
const BIOME_FROST_TUNDRA := 15
const BIOME_ALPINE_MEADOW := 16
const BIOME_STEPPE := 17
const BIOME_ASH_BORDER := 18

const CREATURES := {
	# === 01_Nutztiere (12 Modelle) ===
	"schwein_eber": {
		"label": "Eber",
		"path": "res://assets/models/fauna/01_nutztiere/schwein_eber.glb",
		"group": "nutztier", "species": "schwein", "variant": "maennlich",
		"biomes": [BIOME_PLAINS, BIOME_BEECH_FOREST, BIOME_FOREST],
		"village_farm": true, "behavior": "herd_defensive", "herd_min": 1, "herd_max": 2,
		"max_hp": 7.0, "attack_damage": 1.2, "aggro_range": 7.0,
		"move_speed": 2.4, "run_speed": 4.8,
		"size": Vector3(0.70, 1.05, 1.92), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Attack"},
		"drops": [{"id": "rohes_fleisch", "min": 2, "max": 3}, {"id": "leder", "min": 1, "max": 2}, {"id": "knochen", "min": 1, "max": 1}],
	},
	"schwein_sau": {
		"label": "Sau",
		"path": "res://assets/models/fauna/01_nutztiere/schwein_sau.glb",
		"group": "nutztier", "species": "schwein", "variant": "weiblich",
		"biomes": [BIOME_PLAINS, BIOME_BEECH_FOREST, BIOME_FOREST],
		"village_farm": true, "behavior": "herd_passive", "herd_min": 2, "herd_max": 4,
		"max_hp": 5.5, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 2.1, "run_speed": 4.2,
		"size": Vector3(0.62, 0.76, 1.73), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "rohes_fleisch", "min": 1, "max": 2}, {"id": "leder", "min": 1, "max": 1}],
	},
	"schwein_ferkel": {
		"label": "Ferkel",
		"path": "res://assets/models/fauna/01_nutztiere/schwein_ferkel.glb",
		"group": "nutztier", "species": "schwein", "variant": "kind",
		"biomes": [BIOME_PLAINS, BIOME_BEECH_FOREST, BIOME_FOREST],
		"village_farm": true, "behavior": "follow_parent", "herd_min": 1, "herd_max": 3,
		"max_hp": 2.5, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 2.0, "run_speed": 4.0,
		"size": Vector3(0.34, 0.45, 0.92), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "rohes_fleisch", "min": 1, "max": 1}],
	},
	"kuh_bulle": {
		"label": "Bulle",
		"path": "res://assets/models/fauna/01_nutztiere/kuh_bulle.glb",
		"group": "nutztier", "species": "kuh", "variant": "maennlich",
		"biomes": [BIOME_PLAINS, BIOME_ALPINE_MEADOW, BIOME_BEECH_FOREST],
		"village_farm": true, "behavior": "herd_defensive", "herd_min": 1, "herd_max": 1,
		"max_hp": 11.0, "attack_damage": 1.8, "aggro_range": 8.0,
		"move_speed": 2.2, "run_speed": 4.6,
		"size": Vector3(1.15, 1.85, 2.88), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Attack"},
		"drops": [{"id": "rohes_fleisch", "min": 3, "max": 4}, {"id": "leder", "min": 2, "max": 3}, {"id": "knochen", "min": 1, "max": 2}],
	},
	"kuh_weiblich": {
		"label": "Kuh",
		"path": "res://assets/models/fauna/01_nutztiere/kuh_weiblich.glb",
		"group": "nutztier", "species": "kuh", "variant": "weiblich",
		"biomes": [BIOME_PLAINS, BIOME_ALPINE_MEADOW, BIOME_BEECH_FOREST],
		"village_farm": true, "behavior": "herd_passive", "herd_min": 2, "herd_max": 4,
		"max_hp": 8.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 1.9, "run_speed": 3.8,
		"size": Vector3(0.75, 1.57, 2.71), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "rohes_fleisch", "min": 2, "max": 3}, {"id": "leder", "min": 1, "max": 2}],
	},
	"kuh_kalb": {
		"label": "Kalb",
		"path": "res://assets/models/fauna/01_nutztiere/kuh_kalb.glb",
		"group": "nutztier", "species": "kuh", "variant": "kind",
		"biomes": [BIOME_PLAINS, BIOME_ALPINE_MEADOW, BIOME_BEECH_FOREST],
		"village_farm": true, "behavior": "follow_parent", "herd_min": 1, "herd_max": 2,
		"max_hp": 4.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 1.8, "run_speed": 3.8,
		"size": Vector3(0.55, 1.01, 1.52), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "rohes_fleisch", "min": 1, "max": 2}, {"id": "leder", "min": 1, "max": 1}],
	},
	"schaf_widder": {
		"label": "Widder",
		"path": "res://assets/models/fauna/01_nutztiere/schaf_widder.glb",
		"group": "nutztier", "species": "schaf", "variant": "maennlich",
		"biomes": [BIOME_ALPINE_MEADOW, BIOME_PLAINS, BIOME_MOUNTAIN, BIOME_STEPPE],
		"village_farm": true, "behavior": "herd_defensive", "herd_min": 1, "herd_max": 2,
		"max_hp": 6.5, "attack_damage": 1.0, "aggro_range": 6.5,
		"move_speed": 2.3, "run_speed": 4.6,
		"size": Vector3(0.62, 1.09, 1.57), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Attack"},
		"drops": [{"id": "rohes_fleisch", "min": 1, "max": 2}, {"id": "wolle", "min": 2, "max": 3}],
	},
	"schaf_weiblich": {
		"label": "Schaf",
		"path": "res://assets/models/fauna/01_nutztiere/schaf_weiblich.glb",
		"group": "nutztier", "species": "schaf", "variant": "weiblich",
		"biomes": [BIOME_ALPINE_MEADOW, BIOME_PLAINS, BIOME_MOUNTAIN, BIOME_STEPPE],
		"village_farm": true, "behavior": "herd_passive", "herd_min": 2, "herd_max": 5,
		"max_hp": 5.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 2.0, "run_speed": 4.1,
		"size": Vector3(0.56, 0.95, 1.50), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "rohes_fleisch", "min": 1, "max": 2}, {"id": "wolle", "min": 1, "max": 2}],
	},
	"schaf_lamm": {
		"label": "Lamm",
		"path": "res://assets/models/fauna/01_nutztiere/schaf_lamm.glb",
		"group": "nutztier", "species": "schaf", "variant": "kind",
		"biomes": [BIOME_ALPINE_MEADOW, BIOME_PLAINS, BIOME_MOUNTAIN, BIOME_STEPPE],
		"village_farm": true, "behavior": "follow_parent", "herd_min": 1, "herd_max": 2,
		"max_hp": 2.5, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 1.9, "run_speed": 3.9,
		"size": Vector3(0.36, 0.65, 0.93), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "rohes_fleisch", "min": 1, "max": 1}, {"id": "wolle", "min": 1, "max": 1}],
	},
	"huhn_hahn": {
		"label": "Hahn",
		"path": "res://assets/models/fauna/01_nutztiere/huhn_hahn.glb",
		"group": "nutztier", "species": "huhn", "variant": "maennlich",
		"biomes": [BIOME_PLAINS, BIOME_BEECH_FOREST, BIOME_SHORE, BIOME_STEPPE],
		"village_farm": true, "behavior": "flock_leader", "herd_min": 1, "herd_max": 1,
		"max_hp": 2.5, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 2.1, "run_speed": 4.2,
		"size": Vector3(0.30, 0.65, 0.85), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Peck"},
		"drops": [{"id": "gefluegel", "min": 1, "max": 1}, {"id": "feder", "min": 2, "max": 3}],
	},
	"huhn_henne": {
		"label": "Henne",
		"path": "res://assets/models/fauna/01_nutztiere/huhn_henne.glb",
		"group": "nutztier", "species": "huhn", "variant": "weiblich",
		"biomes": [BIOME_PLAINS, BIOME_BEECH_FOREST, BIOME_SHORE, BIOME_STEPPE],
		"village_farm": true, "behavior": "flock_passive", "herd_min": 2, "herd_max": 4,
		"max_hp": 2.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 1.9, "run_speed": 4.0,
		"size": Vector3(0.27, 0.49, 0.55), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Peck"},
		"drops": [{"id": "gefluegel", "min": 1, "max": 1}, {"id": "feder", "min": 1, "max": 2}],
	},
	"huhn_kueken": {
		"label": "Küken",
		"path": "res://assets/models/fauna/01_nutztiere/huhn_kueken.glb",
		"group": "nutztier", "species": "huhn", "variant": "kind",
		"biomes": [BIOME_PLAINS, BIOME_BEECH_FOREST, BIOME_SHORE, BIOME_STEPPE],
		"village_farm": true, "behavior": "follow_parent", "herd_min": 2, "herd_max": 3,
		"max_hp": 1.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 1.8, "run_speed": 3.6,
		"size": Vector3(0.12, 0.17, 0.21), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Peck"},
		"drops": [{"id": "feder", "min": 1, "max": 1}],
	},

	# === 02_Wildtiere_Zwerge (11 Modelle) ===
	"baer_braun": {
		"label": "Braunbär",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/baer_braun.glb",
		"group": "wildtier", "species": "baer", "variant": "braun",
		"biomes": [BIOME_FOREST, BIOME_BEECH_FOREST, BIOME_MOUNTAIN, BIOME_ALPINE_MEADOW],
		"village_farm": false, "behavior": "territorial", "herd_min": 1, "herd_max": 1,
		"max_hp": 14.0, "attack_damage": 2.2, "aggro_range": 10.5,
		"move_speed": 2.5, "run_speed": 5.3,
		"size": Vector3(0.94, 1.73, 2.23), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Attack"},
		"drops": [{"id": "rohes_fleisch", "min": 2, "max": 4}, {"id": "pelz", "min": 2, "max": 3}, {"id": "knochen", "min": 1, "max": 2}],
	},
	"eisbaer": {
		"label": "Eisbär",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/eisbaer.glb",
		"group": "wildtier", "species": "eisbaer", "variant": "kalt",
		"biomes": [BIOME_FROST_TUNDRA, BIOME_GIGANT, BIOME_MOUNTAIN],
		"village_farm": false, "behavior": "territorial", "herd_min": 1, "herd_max": 1,
		"max_hp": 16.0, "attack_damage": 2.5, "aggro_range": 11.5,
		"move_speed": 2.5, "run_speed": 5.5,
		"size": Vector3(1.00, 1.67, 2.55), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Attack"},
		"drops": [{"id": "rohes_fleisch", "min": 3, "max": 4}, {"id": "pelz", "min": 2, "max": 4}, {"id": "knochen", "min": 2, "max": 2}],
	},
	"panda": {
		"label": "Panda",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/panda.glb",
		"group": "wildtier", "species": "panda", "variant": "neutral",
		"biomes": [BIOME_BEECH_FOREST, BIOME_ALPINE_MEADOW, BIOME_GLIMMER],
		"village_farm": false, "behavior": "passive", "herd_min": 1, "herd_max": 2,
		"max_hp": 10.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 1.8, "run_speed": 3.5,
		"size": Vector3(0.75, 1.19, 1.70), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "pelz", "min": 1, "max": 2}, {"id": "heilkraeuter", "min": 1, "max": 2}],
	},
	"zwergbaer": {
		"label": "Zwergbär",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/zwergbaer.glb",
		"group": "wildtier", "species": "zwergbaer", "variant": "kuehl",
		"biomes": [BIOME_DWARF_FOREST],
		"village_farm": false, "behavior": "territorial", "herd_min": 1, "herd_max": 2,
		"max_hp": 8.5, "attack_damage": 1.5, "aggro_range": 8.5,
		"move_speed": 2.4, "run_speed": 5.0,
		"size": Vector3(0.50, 0.90, 1.16), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Attack"},
		"drops": [{"id": "rohes_fleisch", "min": 1, "max": 2}, {"id": "pelz", "min": 1, "max": 2}],
	},
	"polarfuchs": {
		"label": "Polarfuchs",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/polarfuchs.glb",
		"group": "wildtier", "species": "polarfuchs", "variant": "kalt",
		"biomes": [BIOME_FROST_TUNDRA, BIOME_MOUNTAIN, BIOME_GIGANT],
		"village_farm": false, "behavior": "shy_flee", "herd_min": 1, "herd_max": 2,
		"max_hp": 4.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 2.9, "run_speed": 6.4,
		"size": Vector3(0.27, 0.73, 1.42), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "pelz", "min": 1, "max": 2}, {"id": "knochen", "min": 1, "max": 1}],
	},
	"husky": {
		"label": "Husky",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/husky.glb",
		"group": "wildtier", "species": "husky", "variant": "kalt",
		"biomes": [BIOME_FROST_TUNDRA, BIOME_ALPINE_MEADOW, BIOME_FOREST],
		"village_farm": true, "behavior": "tameable_pack", "herd_min": 1, "herd_max": 3,
		"max_hp": 7.0, "attack_damage": 1.2, "aggro_range": 0.0,
		"move_speed": 2.8, "run_speed": 6.0,
		"size": Vector3(0.40, 1.04, 1.60), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "pelz", "min": 1, "max": 1}, {"id": "knochen", "min": 1, "max": 1}],
	},
	"schlange_gruen": {
		"label": "Grüne Schlange",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/schlange_gruen.glb",
		"group": "wildtier", "species": "schlange", "variant": "warm",
		"biomes": [BIOME_STEPPE, BIOME_SAND_MOUNTAIN, BIOME_GLIMMER, BIOME_SHORE, BIOME_ASH_BORDER],
		"village_farm": false, "behavior": "ambush", "herd_min": 1, "herd_max": 2,
		"max_hp": 4.0, "attack_damage": 1.4, "aggro_range": 7.5,
		"move_speed": 2.6, "run_speed": 4.7,
		"size": Vector3(0.47, 0.22, 1.56), "flying": false,
		"anims": {"idle": "Idle", "move": "Slither", "action": "Attack"},
		"drops": [{"id": "schlangengift", "min": 1, "max": 2}, {"id": "leder", "min": 1, "max": 1}],
	},
	"papagei": {
		"label": "Papagei",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/papagei.glb",
		"group": "wildtier", "species": "papagei", "variant": "warm",
		"biomes": [BIOME_CRYSTAL_SHORE, BIOME_GLIMMER, BIOME_SHORE, BIOME_STEPPE],
		"village_farm": false, "behavior": "flying_flock", "herd_min": 2, "herd_max": 4,
		"max_hp": 2.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 3.8, "run_speed": 6.2,
		"size": Vector3(0.76, 0.49, 0.59), "flying": true,
		"anims": {"idle": "Idle", "move": "Fly", "action": "Walk"},
		"drops": [{"id": "feder", "min": 2, "max": 4}, {"id": "gefluegel", "min": 1, "max": 1}],
	},
	"zwerg_dorf": {
		"label": "Waldzwerg",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/zwerg_dorf.glb",
		"group": "wildtier", "species": "zwerg", "variant": "wald",
		"biomes": [BIOME_DWARF_FOREST],
		"village_farm": false, "behavior": "territorial", "herd_min": 1, "herd_max": 2,
		"max_hp": 7.5, "attack_damage": 1.4, "aggro_range": 10.5,
		"move_speed": 2.1, "run_speed": 3.6,
		"size": Vector3(1.11, 1.37, 0.39), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Wave"},
		"drops": [{"id": "eisen", "min": 1, "max": 2}, {"id": "stein", "min": 1, "max": 2}, {"id": "pilz", "min": 1, "max": 2}],
	},
	"hase_feld": {
		"label": "Feldhase",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/hase_feld.glb",
		"group": "wildtier", "species": "hase", "variant": "feld",
		"biomes": [BIOME_PLAINS, BIOME_BEECH_FOREST, BIOME_FOREST, BIOME_ALPINE_MEADOW, BIOME_STEPPE, BIOME_SAND_MOUNTAIN],
		"village_farm": false, "behavior": "shy_flee", "herd_min": 1, "herd_max": 3,
		"max_hp": 2.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 2.7, "run_speed": 6.2,
		"size": Vector3(0.30, 0.58, 0.69), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "rohes_fleisch", "min": 1, "max": 1}, {"id": "pelz", "min": 1, "max": 1}],
	},
	"zwerghase": {
		"label": "Zwerghase",
		"path": "res://assets/models/fauna/02_wildtiere_zwerge/zwerghase.glb",
		"group": "wildtier", "species": "zwerghase", "variant": "zwerg",
		"biomes": [BIOME_DWARF_FOREST],
		"village_farm": false, "behavior": "shy_flee", "herd_min": 2, "herd_max": 4,
		"max_hp": 1.5, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 2.8, "run_speed": 6.0,
		"size": Vector3(0.19, 0.28, 0.38), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Eat"},
		"drops": [{"id": "rohes_fleisch", "min": 1, "max": 1}, {"id": "pelz", "min": 1, "max": 1}],
	},

	# === 03_Insekten (4 Modelle) ===
	"insekt_schmetterling": {
		"label": "Schmetterling",
		"path": "res://assets/models/fauna/03_insekten/insekt_schmetterling.glb",
		"group": "insekt", "species": "schmetterling", "variant": "ambient",
		"biomes": [BIOME_PLAINS, BIOME_ALPINE_MEADOW, BIOME_BEECH_FOREST, BIOME_GLIMMER, BIOME_DWARF_FOREST, BIOME_SHORE],
		"village_farm": false, "behavior": "ambient_fly", "herd_min": 2, "herd_max": 4,
		"max_hp": 1.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 2.2, "run_speed": 3.4,
		"size": Vector3(0.32, 0.14, 0.26), "flying": true,
		"anims": {"idle": "Idle", "move": "Fly", "action": "Perch"},
		"drops": [{"id": "fasern", "min": 1, "max": 1}],
	},
	"insekt_raupe": {
		"label": "Raupe",
		"path": "res://assets/models/fauna/03_insekten/insekt_raupe.glb",
		"group": "insekt", "species": "raupe", "variant": "ambient",
		"biomes": [BIOME_BEECH_FOREST, BIOME_PLAINS, BIOME_DWARF_FOREST, BIOME_FOREST],
		"village_farm": false, "behavior": "ambient_crawl", "herd_min": 1, "herd_max": 2,
		"max_hp": 1.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 0.65, "run_speed": 0.9,
		"size": Vector3(0.08, 0.10, 0.28), "flying": false,
		"anims": {"idle": "Idle", "move": "Crawl", "action": "Eat"},
		"drops": [{"id": "fasern", "min": 1, "max": 1}],
	},
	"insekt_ameise": {
		"label": "Ameise",
		"path": "res://assets/models/fauna/03_insekten/insekt_ameise.glb",
		"group": "insekt", "species": "ameise", "variant": "ambient",
		"biomes": [BIOME_FOREST, BIOME_BEECH_FOREST, BIOME_PLAINS, BIOME_STEPPE, BIOME_SAND_MOUNTAIN, BIOME_DWARF_FOREST],
		"village_farm": false, "behavior": "ambient_colony", "herd_min": 3, "herd_max": 5,
		"max_hp": 1.5, "attack_damage": 0.3, "aggro_range": 0.0,
		"move_speed": 1.6, "run_speed": 2.4,
		"size": Vector3(0.20, 0.12, 0.30), "flying": false,
		"anims": {"idle": "Idle", "move": "Walk", "action": "Attack"},
		"drops": [{"id": "fasern", "min": 1, "max": 1}],
	},
	"insekt_fliege": {
		"label": "Fliege",
		"path": "res://assets/models/fauna/03_insekten/insekt_fliege.glb",
		"group": "insekt", "species": "fliege", "variant": "ambient",
		"biomes": [BIOME_PLAINS, BIOME_SHORE, BIOME_STEPPE, BIOME_ASH_BORDER, BIOME_SAND_MOUNTAIN],
		"village_farm": true, "behavior": "ambient_fly", "herd_min": 2, "herd_max": 4,
		"max_hp": 1.0, "attack_damage": 0.0, "aggro_range": 0.0,
		"move_speed": 2.6, "run_speed": 4.0,
		"size": Vector3(0.25, 0.12, 0.17), "flying": true,
		"anims": {"idle": "Idle", "move": "Fly", "action": "Hover"},
		"drops": [],
	},
}

const HERD_BUNDLES := {
	"kuh": {"leader": "kuh_bulle", "female": "kuh_weiblich", "young": "kuh_kalb"},
	"schwein": {"leader": "schwein_eber", "female": "schwein_sau", "young": "schwein_ferkel"},
	"schaf": {"leader": "schaf_widder", "female": "schaf_weiblich", "young": "schaf_lamm"},
	"huhn": {"leader": "huhn_hahn", "female": "huhn_henne", "young": "huhn_kueken"},
}

static var _packed_cache: Dictionary = {}
static var _loading_paths: Dictionary = {}


static func clear_cache() -> void:
	_packed_cache.clear()
	_loading_paths.clear()


static func get_all_ids() -> Array[String]:
	var out: Array[String] = []
	for k in CREATURES.keys():
		out.append(str(k))
	out.sort()
	return out


static func has_creature(id: String) -> bool:
	return CREATURES.has(id)


static func get_info(id: String) -> Dictionary:
	if CREATURES.has(id):
		return CREATURES[id]
	return {}


static func get_species_for_biome(biome_id: int) -> Array[String]:
	var out: Array[String] = []
	for cid in CREATURES.keys():
		var biomes: Array = CREATURES[cid]["biomes"]
		if biome_id in biomes:
			out.append(str(cid))
	out.sort()
	return out


static func get_hostile_species_for_biome(biome_id: int) -> Array[String]:
	var out: Array[String] = []
	for cid in get_species_for_biome(biome_id):
		var beh := str(CREATURES[cid].get("behavior", "passive"))
		if beh == "territorial" or beh == "ambush":
			out.append(cid)
	return out


static func get_village_species_for_biome(biome_id: int) -> Array[String]:
	var out: Array[String] = []
	for cid in CREATURES.keys():
		var info: Dictionary = CREATURES[cid]
		if bool(info.get("village_farm", false)) and (biome_id in (info["biomes"] as Array)):
			out.append(str(cid))
	if out.is_empty():
		# Fallback fuer Spezial-Biome ohne eigene Nutztiere (KEINE Zwerge in Doerfern!)
		if biome_id == BIOME_FROST_TUNDRA or biome_id == BIOME_GIGANT:
			out = ["husky", "schaf_weiblich"]
		else:
			out = ["huhn_hahn", "huhn_henne"]
	out.sort()
	return out


static func get_biome_fauna_map() -> Dictionary:
	var m: Dictionary = {}
	for b in [
		BIOME_SHORE, BIOME_PLAINS, BIOME_FOREST, BIOME_MOUNTAIN, BIOME_GIGANT,
		BIOME_GLIMMER, BIOME_CRYSTAL_SHORE, BIOME_ASH_BORDER, BIOME_BEECH_FOREST,
		BIOME_SAND_MOUNTAIN, BIOME_DWARF_FOREST, BIOME_FROST_TUNDRA, BIOME_ALPINE_MEADOW, BIOME_STEPPE
	]:
		m[b] = get_species_for_biome(b)
	return m


static func get_herd_bundle_for_species(species: String) -> Dictionary:
	return HERD_BUNDLES.get(species, {})


## Stellt sicher, dass gejagte Tiere ausschliesslich rohes Fleisch (rohes_fleisch / gefluegel)
## und niemals gebratenes oder verarbeitetes Fleisch droppen.
static func verify_raw_meat_drops_only() -> Dictionary:
	var forbidden := ["gebratenes_fleisch", "gebratenes_gefluegel", "poekelfleisch", "raeucherfleisch", "verdorbenes_fleisch"]
	var bad_ids: Array[String] = []
	var meat_species := 0
	for cid in CREATURES.keys():
		var drops: Array = CREATURES[cid].get("drops", [])
		for d in drops:
			var did := str(d.get("id", ""))
			if did in forbidden:
				bad_ids.append("%s:%s" % [str(cid), did])
			elif did == "rohes_fleisch" or did == "gefluegel":
				meat_species += 1
	return {"ok": bad_ids.is_empty() and meat_species >= 12, "bad": bad_ids, "raw_meat_entries": meat_species}


static func try_prepare_model_async(id: String) -> int:
	if not CREATURES.has(id):
		return -1
	var p := str(CREATURES[id]["path"])
	if _packed_cache.has(p):
		return 1
	if not ResourceLoader.exists(p):
		return -1
	if not _loading_paths.has(p):
		var err := ResourceLoader.load_threaded_request(p)
		if err != OK:
			return -1
		_loading_paths[p] = true
		return 0
	var status := ResourceLoader.load_threaded_get_status(p)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var loaded := ResourceLoader.load_threaded_get(p)
		_loading_paths.erase(p)
		if loaded != null and loaded is PackedScene:
			_packed_cache[p] = loaded
			return 1
		return -1
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return 0
	_loading_paths.erase(p)
	return -1


static func instantiate_model(id: String) -> Node3D:
	if not CREATURES.has(id):
		return null
	var p := str(CREATURES[id]["path"])
	if not _packed_cache.has(p):
		if not ResourceLoader.exists(p):
			push_warning("FaunaCatalog: Modell fehlt: " + p)
			return null
		var loaded := ResourceLoader.load(p)
		if loaded == null or not (loaded is PackedScene):
			push_warning("FaunaCatalog: Kein PackedScene: " + p)
			return null
		_packed_cache[p] = loaded
	var packed: PackedScene = _packed_cache[p]
	return packed.instantiate() as Node3D
