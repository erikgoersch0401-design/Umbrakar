class_name ModularBuildingSystem
extends RefCounted

## Modulares Gebaeudesystem fuer Umbrakar: Hollow (v0.50.0).
## Gebaeude sind KEINE monolithischen Einzelbloecke mehr, sondern werden aus bis zu 24
## einzeln abbaubaren .glb-Modulen (2x2 m Raster, 3 m Stockwerk) zusammengesetzt.
## Jedes Modul besitzt eigene Kollision, eigene Haltbarkeit & eigene 3D-Item-Drops.
## Erzwingt strikte Biom-Regeln (z. B. Bauernhof NUR auf Wiesen/Grasland, niemals in Wueste;
## Wuestentempel & Karawanserei NUR in Sandgebirge/Steppe).

const MODULES_DIR := "res://assets/models/modular_buildings/"
const BLUEPRINTS_JSON := "res://assets/models/modular_buildings/BUILDING_BLUEPRINTS.json"

## 24 einzelne modulare Bauteile mit Material, Haltbarkeit & 3D-Drop-Zuweisung
const MODULE_DEFS := {
	"mod_fundament_stein": {"label": "Steinfundament (2×2 m)", "hp": 4, "drop_id": "stein", "drop_count": 4, "size": Vector3(2.0, 0.55, 2.0)},
	"mod_fundament_sandstein": {"label": "Sandstein-Sockel (2×2 m)", "hp": 4, "drop_id": "sandstein", "drop_count": 4, "size": Vector3(2.0, 0.55, 2.0)},
	"mod_boden_holzplanken": {"label": "Holzplanken-Boden", "hp": 2, "drop_id": "holzbretter", "drop_count": 3, "size": Vector3(2.0, 0.18, 2.0)},
	"mod_wand_fachwerk": {"label": "Fachwerk-Wand", "hp": 3, "drop_id": "holzbretter", "drop_count": 3, "size": Vector3(2.0, 3.0, 0.30)},
	"mod_wand_fachwerk_fenster": {"label": "Fachwerk-Fensterwand", "hp": 3, "drop_id": "holzbretter", "drop_count": 3, "size": Vector3(2.0, 3.0, 0.30)},
	"mod_wand_fachwerk_tuer": {"label": "Fachwerk-Türrahmen", "hp": 3, "drop_id": "holzbretter", "drop_count": 2, "size": Vector3(2.0, 3.0, 0.30), "is_doorway": true},
	"mod_wand_stein": {"label": "Bruchstein-Wand", "hp": 4, "drop_id": "stein", "drop_count": 4, "size": Vector3(2.0, 3.0, 0.34)},
	"mod_wand_stein_fenster": {"label": "Stein-Bogenfenster", "hp": 4, "drop_id": "stein", "drop_count": 3, "size": Vector3(2.0, 3.0, 0.34)},
	"mod_wand_stein_tor": {"label": "Stein-Torbogen", "hp": 4, "drop_id": "stein", "drop_count": 3, "size": Vector3(2.0, 3.0, 0.34), "is_doorway": true},
	"mod_wand_blockholz": {"label": "Blockholz-Wand", "hp": 3, "drop_id": "holz", "drop_count": 4, "size": Vector3(2.0, 3.0, 0.34)},
	"mod_wand_blockholz_fenster": {"label": "Blockholz-Fensterwand", "hp": 3, "drop_id": "holz", "drop_count": 3, "size": Vector3(2.0, 3.0, 0.34)},
	"mod_wand_sandstein": {"label": "Sandstein-Wand", "hp": 4, "drop_id": "sandstein", "drop_count": 4, "size": Vector3(2.0, 3.0, 0.36)},
	"mod_wand_sandstein_relief": {"label": "Tempel-Reliefwand", "hp": 4, "drop_id": "sandstein", "drop_count": 4, "size": Vector3(2.0, 3.0, 0.36)},
	"mod_saeule_sandstein": {"label": "Wüstentempel-Säule", "hp": 4, "drop_id": "sandstein", "drop_count": 3, "size": Vector3(0.70, 3.2, 0.70)},
	"mod_tempel_portal_sandstein": {"label": "Wüstentempel-Portal", "hp": 5, "drop_id": "sandstein", "drop_count": 6, "size": Vector3(3.4, 3.8, 0.85), "is_doorway": true},
	"mod_dach_reet": {"label": "Reetdach-Modul", "hp": 2, "drop_id": "reet", "drop_count": 3, "size": Vector3(2.1, 1.5, 2.2)},
	"mod_dach_schiefer_blau": {"label": "Umbrakar-Schieferdach", "hp": 3, "drop_id": "schiefer", "drop_count": 3, "size": Vector3(2.1, 1.5, 2.2)},
	"mod_dach_sandstein_flach": {"label": "Sandstein-Flachdach", "hp": 4, "drop_id": "sandstein", "drop_count": 3, "size": Vector3(2.1, 0.65, 2.1)},
	"mod_treppe_holz": {"label": "Eichen-Treppe", "hp": 2, "drop_id": "holzbretter", "drop_count": 4, "size": Vector3(1.4, 1.8, 2.0)},
	"mod_pfeiler_eiche": {"label": "Eichen-Eckpfeiler", "hp": 2, "drop_id": "holz", "drop_count": 2, "size": Vector3(0.32, 3.0, 0.32)},
	"mod_zaun_holz": {"label": "Weidezaun-Element", "hp": 2, "drop_id": "holzbretter", "drop_count": 2, "size": Vector3(2.0, 1.1, 0.22)},
	"mod_tuer_eiche": {"label": "Eichen-Tür", "hp": 2, "drop_id": "holzbretter", "drop_count": 2, "size": Vector3(1.1, 2.25, 0.14), "is_swing_door": true},
	"mod_schmiede_esse": {"label": "Schmiede-Esse", "hp": 4, "drop_id": "stein", "drop_count": 5, "size": Vector3(1.6, 2.4, 1.4)},
	"mod_altar_zwei_boegen": {"label": "Altar der Zwei Bögen", "hp": 5, "drop_id": "kristall", "drop_count": 2, "size": Vector3(1.8, 2.2, 1.4)},
}

## Strikte Biom-Erlaubnis pro Gebaeudetyp (Bauernhof NIEMALS in Wueste/Schnee/Asche!)
const BUILDING_ALLOWED_BIOMES := {
	"bauernhof_scheune": [
		TerrainGenerator.BIOME_PLAINS,
		TerrainGenerator.BIOME_BEECH_FOREST,
		TerrainGenerator.BIOME_ALPINE_MEADOW,
	],
	"windmuehle": [
		TerrainGenerator.BIOME_PLAINS,
		TerrainGenerator.BIOME_ALPINE_MEADOW,
		TerrainGenerator.BIOME_STEPPE,
	],
	"wuestentempel": [
		TerrainGenerator.BIOME_SAND_MOUNTAIN,
		TerrainGenerator.BIOME_STEPPE,
		TerrainGenerator.BIOME_ASH_BORDER,
	],
	"wuesten_karawanserei": [
		TerrainGenerator.BIOME_SAND_MOUNTAIN,
		TerrainGenerator.BIOME_STEPPE,
	],
	"blockhaus_wald": [
		TerrainGenerator.BIOME_FOREST,
		TerrainGenerator.BIOME_BEECH_FOREST,
		TerrainGenerator.BIOME_DWARF_FOREST,
		TerrainGenerator.BIOME_FROST_TUNDRA,
	],
	"wachturm": [], # in jedem Biom fuer jedes Dorf verfuegbar (v0.53.2)
	"metzger": [], # in jedem Biom fuer jedes Dorf verfuegbar (v0.53.2)
	"fachwerk_haus": [
		TerrainGenerator.BIOME_PLAINS,
		TerrainGenerator.BIOME_FOREST,
		TerrainGenerator.BIOME_BEECH_FOREST,
		TerrainGenerator.BIOME_ALPINE_MEADOW,
		TerrainGenerator.BIOME_SHORE,
		TerrainGenerator.BIOME_GLIMMER,
		TerrainGenerator.BIOME_DWARF_FOREST,
		TerrainGenerator.BIOME_STEPPE,
	],
	"einzel_wand": [], # ueberall baubar
	"einzel_fundament": [],
	"einzel_dach": [],
	"einzel_pfeiler": [],
	"einzel_wand_blockholz": [],
	"einzel_wand_fenster": [],
	"einzel_wand_tuer": [],
	"einzel_wand_stein": [],
	"einzel_wand_stein_fenster": [],
	"einzel_wand_stein_tor": [],
	"einzel_boden": [],
	"einzel_dach_reet": [],
	"einzel_treppe": [],
	"einzel_zaun": [],
	"einzel_tuer": [],
}

const BUILDING_LABELS := {
	"fachwerk_haus": "Fachwerk-Wohnhaus (16 Module)",
	"bauernhof_scheune": "Bauernhof & Scheune (Nur Wiese)",
	"wuestentempel": "Wüstentempel (Sandstein-Heiligtum)",
	"wuesten_karawanserei": "Wüsten-Karawanserei (Sandstein)",
	"windmuehle": "Windmühle (Wiese / Steppe)",
	"blockhaus_wald": "Holzfäller-Blockhaus (Wald)",
	"wachturm": "Stein-Wachturm (Wendeltreppe & Aussicht)",
	"metzger": "Metzger (begehbar)",
	"einzel_wand": "Einzelteil: Fachwerk-Wand",
	"einzel_fundament": "Einzelteil: Steinfundament",
	"einzel_dach": "Einzelteil: Umbrakar-Schieferdach",
	"einzel_pfeiler": "Einzelteil: Eichen-Eckpfeiler",
	"einzel_wand_blockholz": "Einzelteil: Blockholz-Wand",
	"einzel_wand_fenster": "Einzelteil: Fachwerk-Fensterwand",
	"einzel_wand_tuer": "Einzelteil: Fachwerk-Türrahmen",
	"einzel_wand_stein": "Einzelteil: Bruchstein-Wand",
	"einzel_wand_stein_fenster": "Einzelteil: Stein-Bogenfenster",
	"einzel_wand_stein_tor": "Einzelteil: Stein-Torbogen",
	"einzel_boden": "Einzelteil: Holzplanken-Boden",
	"einzel_dach_reet": "Einzelteil: Reetdach-Modul",
	"einzel_treppe": "Einzelteil: Eichen-Treppe",
	"einzel_zaun": "Einzelteil: Weidezaun-Element",
	"einzel_tuer": "Einzelteil: Eichen-Tür",
}

const BUILDING_SHORT_NAMES := {
	"fachwerk_haus": "Fachwerk-Wohnhaus",
	"bauernhof_scheune": "Bauernhof & Scheune",
	"wuestentempel": "Wüstentempel",
	"wuesten_karawanserei": "Wüsten-Karawanserei",
	"windmuehle": "Windmühle",
	"blockhaus_wald": "Holzfäller-Blockhaus",
	"wachturm": "Stein-Wachturm",
	"metzger": "Metzger",
}


static func is_single_piece_blueprint(building_id: String) -> bool:
	return building_id.begins_with("einzel_")

static var _packed_cache: Dictionary = {}
static var _upgraded_mod_mat_cache: Dictionary = {}


static func clear_cache() -> void:
	_packed_cache.clear()
	_upgraded_mod_mat_cache.clear()


static func get_module_path(mod_id: String) -> String:
	return MODULES_DIR + mod_id + ".glb"


static func has_module_asset(mod_id: String) -> bool:
	return MODULE_DEFS.has(mod_id) and ResourceLoader.exists(get_module_path(mod_id))


static func get_all_module_ids() -> Array[String]:
	var out: Array[String] = []
	for k in MODULE_DEFS.keys():
		out.append(str(k))
	out.sort()
	return out


static func is_building_allowed_in_biome(building_id: String, biome_id: int) -> bool:
	if not BUILDING_ALLOWED_BIOMES.has(building_id):
		return true
	var allowed: Array = BUILDING_ALLOWED_BIOMES[building_id]
	if allowed.is_empty():
		return true
	return allowed.has(biome_id)


static func get_biome_restriction_reason(building_id: String, biome_id: int) -> String:
	if is_building_allowed_in_biome(building_id, biome_id):
		return ""
	var bname := TerrainGenerator.get_biome_name(biome_id)
	match building_id:
		"bauernhof_scheune":
			return "Bauernhof nur in Gras-/Wiesenbiomen baubar (nicht in %s)!" % bname
		"wuestentempel", "wuesten_karawanserei":
			return "Wüstenbauwerk nur in Sandgebirge/Steppe baubar (nicht in %s)!" % bname
		"blockhaus_wald":
			return "Holzfäller-Blockhaus nur in Wald-/Taiga-Biomen baubar (nicht in %s)!" % bname
		"windmuehle":
			return "Windmühle nur in Wiese, Bergwiese oder Steppe baubar (nicht in %s)!" % bname
		_:
			return "%s hier (%s) nicht erlaubt." % [str(BUILDING_LABELS.get(building_id, building_id)), bname]


## Liefert die vollstaendige Modulliste (Position in Godot Y-up, Rotation Y in Grad, Scale) fuer jedes modulare Gebaeude!
static func get_blueprint_parts(building_id: String) -> Array[Dictionary]:
	# Hinweis Koordinaten: Blender (x, y_fwd_neg, z_up) -> Godot (x, z_up, -y)
	match building_id:
		"fachwerk_haus":
			return [
				{"mod": "mod_fundament_stein", "pos": Vector3(-1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(-1, 0, -1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(1, 0, -1), "yaw": 0.0},
				{"mod": "mod_wand_fachwerk_tuer", "pos": Vector3(-1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(-1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(-2, 0.5, 1), "yaw": -90.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(-2, 0.5, -1), "yaw": -90.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(2, 0.5, 1), "yaw": 90.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(2, 0.5, -1), "yaw": 90.0},
				{"mod": "mod_dach_reet", "pos": Vector3(-1, 3.3, 1.1), "yaw": 0.0},
				{"mod": "mod_dach_reet", "pos": Vector3(1, 3.3, 1.1), "yaw": 0.0},
				{"mod": "mod_dach_reet", "pos": Vector3(-1, 3.3, -1.1), "yaw": 180.0},
				{"mod": "mod_dach_reet", "pos": Vector3(1, 3.3, -1.1), "yaw": 180.0},
			]
		"bauernhof_scheune":
			return [
				# Wohnhaus (links)
				{"mod": "mod_fundament_stein", "pos": Vector3(-3, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(-1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(-3, 0, -1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(-1, 0, -1), "yaw": 0.0},
				{"mod": "mod_wand_fachwerk_tuer", "pos": Vector3(-3, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(-1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(-3, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(-1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(-4, 0.5, 1), "yaw": -90.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(-4, 0.5, -1), "yaw": -90.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(0, 0.5, 1), "yaw": 90.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(0, 0.5, -1), "yaw": 90.0},
				{"mod": "mod_dach_reet", "pos": Vector3(-3, 3.3, 1.1), "yaw": 0.0},
				{"mod": "mod_dach_reet", "pos": Vector3(-1, 3.3, 1.1), "yaw": 0.0},
				{"mod": "mod_dach_reet", "pos": Vector3(-3, 3.3, -1.1), "yaw": 180.0},
				{"mod": "mod_dach_reet", "pos": Vector3(-1, 3.3, -1.1), "yaw": 180.0},
				# Offene Scheune + Weidezaun-Gehege (rechts)
				{"mod": "mod_fundament_stein", "pos": Vector3(2, 0, 0), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(4, 0, 0), "yaw": 0.0},
				{"mod": "mod_wand_blockholz", "pos": Vector3(2, 0.5, -1), "yaw": 180.0},
				{"mod": "mod_wand_blockholz", "pos": Vector3(4, 0.5, -1), "yaw": 180.0},
				{"mod": "mod_wand_blockholz", "pos": Vector3(5, 0.5, 0), "yaw": 90.0},
				{"mod": "mod_pfeiler_eiche", "pos": Vector3(1.2, 0.5, 0.9), "yaw": 0.0},
				{"mod": "mod_pfeiler_eiche", "pos": Vector3(4.8, 0.5, 0.9), "yaw": 0.0},
				{"mod": "mod_dach_reet", "pos": Vector3(2, 3.3, 0.2), "yaw": 0.0},
				{"mod": "mod_dach_reet", "pos": Vector3(4, 3.3, 0.2), "yaw": 0.0},
				{"mod": "mod_zaun_holz", "pos": Vector3(2, 0, 3.2), "yaw": 0.0},
				{"mod": "mod_zaun_holz", "pos": Vector3(4, 0, 3.2), "yaw": 0.0},
				{"mod": "mod_zaun_holz", "pos": Vector3(5, 0, 2.2), "yaw": 90.0},
				{"mod": "mod_zaun_holz", "pos": Vector3(1, 0, 2.2), "yaw": 90.0},
			]
		"wuestentempel":
			return [
				{"mod": "mod_fundament_sandstein", "pos": Vector3(-2, 0, 2), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(0, 0, 2), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(2, 0, 2), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(-2, 0, 0), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(0, 0, 0), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(2, 0, 0), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(-2, 0, -2), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(0, 0, -2), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(2, 0, -2), "yaw": 0.0},
				{"mod": "mod_tempel_portal_sandstein", "pos": Vector3(0, 0.5, 3.0), "yaw": 0.0},
				{"mod": "mod_saeule_sandstein", "pos": Vector3(-2.6, 0.5, 2.4), "yaw": 0.0},
				{"mod": "mod_saeule_sandstein", "pos": Vector3(2.6, 0.5, 2.4), "yaw": 0.0},
				{"mod": "mod_saeule_sandstein", "pos": Vector3(-2.6, 0.5, 0.2), "yaw": 0.0},
				{"mod": "mod_saeule_sandstein", "pos": Vector3(2.6, 0.5, 0.2), "yaw": 0.0},
				{"mod": "mod_wand_sandstein_relief", "pos": Vector3(-2, 0.5, -3), "yaw": 180.0},
				{"mod": "mod_wand_sandstein_relief", "pos": Vector3(0, 0.5, -3), "yaw": 180.0},
				{"mod": "mod_wand_sandstein_relief", "pos": Vector3(2, 0.5, -3), "yaw": 180.0},
				{"mod": "mod_wand_sandstein", "pos": Vector3(-3, 0.5, -2), "yaw": -90.0},
				{"mod": "mod_wand_sandstein", "pos": Vector3(3, 0.5, -2), "yaw": 90.0},
				{"mod": "mod_altar_zwei_boegen", "pos": Vector3(0, 0.5, -1.6), "yaw": 0.0},
				{"mod": "mod_dach_sandstein_flach", "pos": Vector3(-2, 3.5, 0), "yaw": 0.0},
				{"mod": "mod_dach_sandstein_flach", "pos": Vector3(0, 3.5, 0), "yaw": 0.0},
				{"mod": "mod_dach_sandstein_flach", "pos": Vector3(2, 3.5, 0), "yaw": 0.0},
				{"mod": "mod_dach_sandstein_flach", "pos": Vector3(-2, 3.5, -2), "yaw": 0.0},
				{"mod": "mod_dach_sandstein_flach", "pos": Vector3(0, 3.5, -2), "yaw": 0.0},
				{"mod": "mod_dach_sandstein_flach", "pos": Vector3(2, 3.5, -2), "yaw": 0.0},
			]
		"wuesten_karawanserei":
			return [
				{"mod": "mod_fundament_sandstein", "pos": Vector3(-1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(-1, 0, -1), "yaw": 0.0},
				{"mod": "mod_fundament_sandstein", "pos": Vector3(1, 0, -1), "yaw": 0.0},
				{"mod": "mod_wand_stein_tor", "pos": Vector3(-1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_sandstein_relief", "pos": Vector3(1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_sandstein", "pos": Vector3(-1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_sandstein", "pos": Vector3(1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_sandstein", "pos": Vector3(-2, 0.5, 1), "yaw": -90.0},
				{"mod": "mod_wand_sandstein", "pos": Vector3(-2, 0.5, -1), "yaw": -90.0},
				{"mod": "mod_wand_sandstein", "pos": Vector3(2, 0.5, 1), "yaw": 90.0},
				{"mod": "mod_wand_sandstein", "pos": Vector3(2, 0.5, -1), "yaw": 90.0},
				{"mod": "mod_dach_sandstein_flach", "pos": Vector3(-1, 3.5, 1), "yaw": 0.0},
				{"mod": "mod_dach_sandstein_flach", "pos": Vector3(1, 3.5, 1), "yaw": 0.0},
				{"mod": "mod_dach_sandstein_flach", "pos": Vector3(-1, 3.5, -1), "yaw": 0.0},
				{"mod": "mod_dach_sandstein_flach", "pos": Vector3(1, 3.5, -1), "yaw": 0.0},
			]
		"windmuehle":
			return [
				{"mod": "mod_fundament_stein", "pos": Vector3(0, 0, 0), "yaw": 0.0, "scale": Vector3(1.15, 1.0, 1.15)},
				{"mod": "mod_wand_stein_tor", "pos": Vector3(0, 0.5, 1.0), "yaw": 0.0},
				{"mod": "mod_wand_stein", "pos": Vector3(0, 0.5, -1.0), "yaw": 180.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(-1.0, 0.5, 0), "yaw": -90.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(1.0, 0.5, 0), "yaw": 90.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(0, 3.5, 0.92), "yaw": 0.0, "scale": Vector3(0.94, 1.0, 0.94)},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(0, 3.5, -0.92), "yaw": 180.0, "scale": Vector3(0.94, 1.0, 0.94)},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(-0.92, 3.5, 0), "yaw": -90.0, "scale": Vector3(0.94, 1.0, 0.94)},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(0.92, 3.5, 0), "yaw": 90.0, "scale": Vector3(0.94, 1.0, 0.94)},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(0, 6.2, 0.58), "yaw": 0.0, "scale": Vector3(1.15, 1.0, 0.58)},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(0, 6.2, -0.58), "yaw": 180.0, "scale": Vector3(1.15, 1.0, 0.58)},
			]
		"blockhaus_wald":
			return [
				{"mod": "mod_fundament_stein", "pos": Vector3(-1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(-1, 0, -1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(1, 0, -1), "yaw": 0.0},
				{"mod": "mod_wand_fachwerk_tuer", "pos": Vector3(-1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_blockholz_fenster", "pos": Vector3(1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_blockholz", "pos": Vector3(-1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_blockholz", "pos": Vector3(1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_blockholz_fenster", "pos": Vector3(-2, 0.5, 1), "yaw": -90.0},
				{"mod": "mod_wand_blockholz", "pos": Vector3(-2, 0.5, -1), "yaw": -90.0},
				{"mod": "mod_wand_blockholz", "pos": Vector3(2, 0.5, 1), "yaw": 90.0},
				{"mod": "mod_wand_blockholz_fenster", "pos": Vector3(2, 0.5, -1), "yaw": 90.0},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(-1, 3.3, 1.1), "yaw": 0.0},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(1, 3.3, 1.1), "yaw": 0.0},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(-1, 3.3, -1.1), "yaw": 180.0},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(1, 3.3, -1.1), "yaw": 180.0},
			]
		"metzger":
			return [
				{"mod": "mod_fundament_stein", "pos": Vector3(-1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(-1, 0, -1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(1, 0, -1), "yaw": 0.0},
				{"mod": "mod_wand_fachwerk_tuer", "pos": Vector3(-1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(-1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(-2, 0.5, 1), "yaw": -90.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(-2, 0.5, -1), "yaw": -90.0},
				{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(2, 0.5, 1), "yaw": 90.0},
				{"mod": "mod_wand_fachwerk", "pos": Vector3(2, 0.5, -1), "yaw": 90.0},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(-1, 3.3, 1.1), "yaw": 0.0},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(1, 3.3, 1.1), "yaw": 0.0},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(-1, 3.3, -1.1), "yaw": 180.0},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(1, 3.3, -1.1), "yaw": 180.0},
			]
		"wachturm":
			return [
				{"mod": "mod_fundament_stein", "pos": Vector3(-1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(1, 0, 1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(-1, 0, -1), "yaw": 0.0},
				{"mod": "mod_fundament_stein", "pos": Vector3(1, 0, -1), "yaw": 0.0},
				# Stockwerk 1 (EG, y=0.5..3.5) mit offenem Torbogen fuer Turmtuer
				{"mod": "mod_wand_stein_tor", "pos": Vector3(-1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_stein", "pos": Vector3(1, 0.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_stein", "pos": Vector3(-1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_stein", "pos": Vector3(1, 0.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_stein", "pos": Vector3(-2, 0.5, 1), "yaw": -90.0},
				{"mod": "mod_wand_stein", "pos": Vector3(-2, 0.5, -1), "yaw": -90.0},
				{"mod": "mod_wand_stein", "pos": Vector3(2, 0.5, 1), "yaw": 90.0},
				{"mod": "mod_wand_stein", "pos": Vector3(2, 0.5, -1), "yaw": 90.0},
				# Stockwerk 2 (y=3.5..6.5)
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(-1, 3.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(1, 3.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(-1, 3.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(1, 3.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(-2, 3.5, 1), "yaw": -90.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(-2, 3.5, -1), "yaw": -90.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(2, 3.5, 1), "yaw": 90.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(2, 3.5, -1), "yaw": 90.0},
				# Stockwerk 3 (y=6.5..9.5) — innen komplett offen fuer 3-fach-Wendeltreppe bis LookoutDeck (y=9.55)!
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(-1, 6.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(1, 6.5, 2), "yaw": 0.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(-1, 6.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(1, 6.5, -2), "yaw": 180.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(-2, 6.5, 1), "yaw": -90.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(-2, 6.5, -1), "yaw": -90.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(2, 6.5, 1), "yaw": 90.0},
				{"mod": "mod_wand_stein_fenster", "pos": Vector3(2, 6.5, -1), "yaw": 90.0},
				# Aussichtsdach auf 4 Eichenpfeilern ueber der 5.2x5.2 m Plattform (freie Rundumsicht!)
				{"mod": "mod_pfeiler_eiche", "pos": Vector3(-2.35, 9.55, 2.35), "yaw": 0.0},
				{"mod": "mod_pfeiler_eiche", "pos": Vector3(2.35, 9.55, 2.35), "yaw": 0.0},
				{"mod": "mod_pfeiler_eiche", "pos": Vector3(-2.35, 9.55, -2.35), "yaw": 0.0},
				{"mod": "mod_pfeiler_eiche", "pos": Vector3(2.35, 9.55, -2.35), "yaw": 0.0},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(-1.28, 12.45, 1.38), "yaw": 0.0, "scale": Vector3(1.28, 1.0, 1.28)},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(1.28, 12.45, 1.38), "yaw": 0.0, "scale": Vector3(1.28, 1.0, 1.28)},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(-1.28, 12.45, -1.38), "yaw": 180.0, "scale": Vector3(1.28, 1.0, 1.28)},
				{"mod": "mod_dach_schiefer_blau", "pos": Vector3(1.28, 12.45, -1.38), "yaw": 180.0, "scale": Vector3(1.28, 1.0, 1.28)},
			]
		"einzel_wand":
			return [{"mod": "mod_wand_fachwerk", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_fundament":
			return [{"mod": "mod_fundament_stein", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_dach":
			return [{"mod": "mod_dach_schiefer_blau", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_pfeiler":
			return [{"mod": "mod_pfeiler_eiche", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_wand_blockholz":
			return [{"mod": "mod_wand_blockholz", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_wand_fenster":
			return [{"mod": "mod_wand_fachwerk_fenster", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_wand_tuer":
			return [{"mod": "mod_wand_fachwerk_tuer", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_wand_stein":
			return [{"mod": "mod_wand_stein", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_wand_stein_fenster":
			return [{"mod": "mod_wand_stein_fenster", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_wand_stein_tor":
			return [{"mod": "mod_wand_stein_tor", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_boden":
			return [{"mod": "mod_boden_holzplanken", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_dach_reet":
			return [{"mod": "mod_dach_reet", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_treppe":
			return [{"mod": "mod_treppe_holz", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_zaun":
			return [{"mod": "mod_zaun_holz", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		"einzel_tuer":
			return [{"mod": "mod_tuer_eiche", "pos": Vector3(0, 0, 0), "yaw": 0.0}]
		_:
			return [{"mod": "mod_fundament_stein", "pos": Vector3(0, 0, 0), "yaw": 0.0}]


static func _apply_pbr_set(m: StandardMaterial3D, base_prefix: String, rough_ext: String, tint: Color, rough_v: float, metal_v: float = 0.0, emis_path: String = "", emis_energy: float = 0.0) -> void:
	var diff_p := base_prefix + "_diff.jpg"
	var nor_p := base_prefix + "_nor.jpg"
	var rough_p := base_prefix + "_rough." + rough_ext
	if ResourceLoader.exists(diff_p):
		m.albedo_texture = HollowMaterials._load_tex(diff_p, true)
	m.albedo_color = tint
	if ResourceLoader.exists(nor_p):
		m.normal_enabled = true
		m.normal_texture = HollowMaterials._load_tex(nor_p, true)
	if ResourceLoader.exists(rough_p):
		m.roughness_texture = HollowMaterials._load_tex(rough_p, true)
	m.roughness = rough_v
	m.metallic = metal_v
	if not emis_path.is_empty() and emis_energy > 0.01 and ResourceLoader.exists(emis_path):
		m.emission_enabled = true
		m.emission_texture = HollowMaterials._load_tex(emis_path, true)
		m.emission = Color.WHITE
		m.emission_energy_multiplier = emis_energy


static func _get_upgraded_module_material(base_mat: StandardMaterial3D) -> StandardMaterial3D:
	var cache_key := "%d_%s" % [base_mat.get_rid().get_id(), base_mat.resource_name]
	if _upgraded_mod_mat_cache.has(cache_key):
		return _upgraded_mod_mat_cache[cache_key] as StandardMaterial3D
	var m := base_mat.duplicate() as StandardMaterial3D
	var mn := base_mat.resource_name.strip_edges().to_lower()
	match mn:
		"m_thatch":
			_apply_pbr_set(m, "res://assets/models/buildings/haus_bauer_roof_thatch", "png", Color(0.98, 0.94, 0.86), 0.92)
		"m_slateblu":
			_apply_pbr_set(m, "res://assets/models/buildings/haus_schmied_roof_slate_blue", "png", Color(0.95, 0.97, 1.0), 0.84)
		"m_plaster":
			_apply_pbr_set(m, "res://assets/models/buildings/haus_schmied_fachwerk_plaster", "png", Color(0.98, 0.96, 0.92), 0.90)
		"m_oak":
			_apply_pbr_set(m, "res://assets/models/buildings/haus_bauer_timber_oak_beam", "png", Color(0.92, 0.86, 0.78), 0.88)
		"m_plank":
			_apply_pbr_set(m, "res://assets/models/buildings/haus_schmied_wood_planks_floor", "png", Color(0.95, 0.90, 0.82), 0.86)
		"m_stone":
			_apply_pbr_set(m, "res://assets/models/buildings/haus_schmied_stone_wall_medieval", "png", Color(0.94, 0.94, 0.92), 0.92)
		"m_iron":
			_apply_pbr_set(m, "res://assets/models/buildings/haus_schmied_iron_vault_steel", "png", Color(0.86, 0.88, 0.92), 0.44, 0.76)
		"m_glasswrm":
			m.albedo_texture = null
			m.normal_enabled = false
			m.roughness_texture = null
			m.emission_enabled = false
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.76, 0.90, 0.98, 0.22)
			m.roughness = 0.08
			m.metallic = 0.14
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		"m_ember":
			_apply_pbr_set(m, "res://assets/models/buildings/haus_schmied_forge_ember", "png", Color.WHITE, 0.55, 0.0, "res://assets/models/buildings/haus_schmied_forge_ember_emis.jpg", 1.6)
	HollowMaterials.harden_material_sharpness(m)
	_upgraded_mod_mat_cache[cache_key] = m
	return m


static func _configure_module_visuals(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.lod_bias = 4.0
		mi.visibility_range_end = 0.0
		mi.visibility_range_end_margin = 0.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var base_mat := mi.get_active_material(s)
				if base_mat is StandardMaterial3D:
					mi.set_surface_override_material(s, _get_upgraded_module_material(base_mat as StandardMaterial3D))
	for ch in node.get_children():
		_configure_module_visuals(ch)


## Instanziiert GENAU EIN einzelnes abbaubares Modul (.glb) inkl. eigener Kollision & Metadaten.
static func instantiate_module(mod_id: String, add_collision: bool = true, ghost_mat: Material = null, building_tag: String = "") -> Node3D:
	var path := get_module_path(mod_id)
	if not _packed_cache.has(path) and ResourceLoader.exists(path):
		_packed_cache[path] = ResourceLoader.load(path)
	var packed := _packed_cache.get(path, null) as PackedScene
	var inst: Node3D = null
	if packed != null:
		inst = packed.instantiate() as Node3D
	if inst == null:
		inst = Node3D.new()
	var def: Dictionary = MODULE_DEFS.get(mod_id, {})
	var base_lbl := str(def.get("label", mod_id))
	var full_lbl := ("%s · %s" % [str(BUILDING_SHORT_NAMES[building_tag]), base_lbl]) if BUILDING_SHORT_NAMES.has(building_tag) else base_lbl
	inst.name = mod_id
	inst.set_meta("modular_part", true)
	inst.set_meta("module_id", mod_id)
	inst.set_meta("module_label", full_lbl)
	inst.set_meta("structure_label", full_lbl)
	inst.set_meta("module_hp", int(def.get("hp", 3)))
	inst.set_meta("module_max_hp", int(def.get("hp", 3)))
	inst.set_meta("drop_id", str(def.get("drop_id", "holz")))
	inst.set_meta("drop_count", int(def.get("drop_count", 2)))
	inst.set_meta("building_id", building_tag)

	if ghost_mat != null:
		_apply_material_recursive(inst, ghost_mat)
	else:
		_configure_module_visuals(inst)
		if add_collision:
			_attach_module_collision(inst, mod_id, def, full_lbl)
	return inst


static func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in node.get_children():
		_apply_material_recursive(ch, mat)


static func _attach_module_collision(part_root: Node3D, mod_id: String, def: Dictionary, label_override: String = "") -> void:
	var use_lbl := label_override if not label_override.is_empty() else str(def.get("label", mod_id))
	var sb := StaticBody3D.new()
	sb.name = "ModCollider"
	sb.set_meta("modular_building_part", true)
	sb.set_meta("modular_part_node", part_root)
	sb.set_meta("module_id", mod_id)
	sb.set_meta("module_label", use_lbl)
	sb.set_meta("village_structure", true)
	sb.set_meta("structure_label", use_lbl)

	var sz: Vector3 = def.get("size", Vector3(2.0, 2.5, 0.35))
	if bool(def.get("is_doorway", false)):
		# Zwei seitliche Pfeiler + Sturz -> Tuerdurchgang bleibt voll begehbar!
		var side_w := maxf(0.28, (sz.x - 1.15) * 0.5)
		for sx in [-1.0, 1.0]:
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(side_w, sz.y, sz.z)
			cs.shape = bx
			cs.position = Vector3(sx * (sz.x * 0.5 - side_w * 0.5), sz.y * 0.5, 0.0)
			sb.add_child(cs)
		var top_cs := CollisionShape3D.new()
		var top_bx := BoxShape3D.new()
		top_bx.size = Vector3(sz.x, 0.65, sz.z)
		top_cs.shape = top_bx
		top_cs.position = Vector3(0.0, sz.y - 0.32, 0.0)
		sb.add_child(top_cs)
	elif mod_id.begins_with("mod_dach_") or mod_id == "mod_treppe_holz":
		# Exakte Trimesh-Kollision mit backface_collision=true -> Spieler steht stabil auf jedem schraegen Dach & Treppenstufe!
		var added_tri := _add_trimesh_shapes_recursive(part_root, part_root, sb)
		if not added_tri:
			var cs_fb := CollisionShape3D.new()
			var bx_fb := BoxShape3D.new()
			bx_fb.size = sz
			cs_fb.shape = bx_fb
			cs_fb.position = Vector3(0.0, sz.y * 0.5, 0.0)
			sb.add_child(cs_fb)
	else:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = sz
		cs.shape = bx
		cs.position = Vector3(0.0, sz.y * 0.5, 0.0)
		sb.add_child(cs)

	part_root.add_child(sb)


static func _add_trimesh_shapes_recursive(node: Node, root: Node3D, target_body: StaticBody3D) -> bool:
	var any_added := false
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var sh := mi.mesh.create_trimesh_shape()
			if sh != null:
				if sh is ConcavePolygonShape3D:
					(sh as ConcavePolygonShape3D).backface_collision = true
				var cs := CollisionShape3D.new()
				cs.shape = sh
				# Lokale Transformation relativ zum Modul-Root uebernehmen
				var rel := Transform3D.IDENTITY
				var cur: Node = mi
				while cur != null and cur != root:
					if cur is Node3D:
						rel = (cur as Node3D).transform * rel
					cur = cur.get_parent()
				cs.transform = rel
				target_body.add_child(cs)
				any_added = true
	for ch in node.get_children():
		if _add_trimesh_shapes_recursive(ch, root, target_body):
			any_added = true
	return any_added


## Baut ein komplettes modulares Gebaeude aus allen seinen einzeln abbaubaren Teilen auf!
static func build_modular_building(building_id: String, add_collision: bool = true, style: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "Modular_" + building_id
	root.set_meta("modular_building", true)
	root.set_meta("building_id", building_id)
	var parts := get_blueprint_parts(building_id)
	for i in parts.size():
		var p: Dictionary = parts[i]
		var mod_id := str(p["mod"])
		var part := instantiate_module(mod_id, add_collision, null, building_id)
		part.name = "%s_%02d" % [mod_id, i]
		part.position = p.get("pos", Vector3.ZERO)
		part.rotation_degrees.y = float(p.get("yaw", 0.0))
		part.scale = p.get("scale", Vector3.ONE)
		root.add_child(part)

	# Optionale Windmuehlen-Fluegel (auch als abbaubares Einzelteil)
	if building_id == "windmuehle":
		var sails := _build_windmill_sails_node()
		root.add_child(sails)

	# Geschlossene Dachgiebel fuer alle Satteldach-Modulgebaeude (kein offenes Himmels-Dreieck mehr!)
	_attach_roof_gables(building_id, root, add_collision)

	if not style.is_empty() and bool(style.get("use_sandstone", false)) and building_id in ["wachturm", "metzger"]:
		VillageBiomeStyles.apply_tint_recursive(root, style)

	BuildingInteriors.populate_modular_interior(building_id, root, add_collision, style)
	BuildingInteriors.attach_modular_door_and_ramp(building_id, root, add_collision, style)
	return root


static func _make_gable_prism_mesh(base_width_z: float, peak_height: float, thickness_x: float) -> ArrayMesh:
	var hz := base_width_z * 0.5
	var hx := thickness_x * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# +X face
	var p0 := Vector3(hx, 0.0, -hz)
	var p1 := Vector3(hx, 0.0, hz)
	var p2 := Vector3(hx, peak_height, 0.0)
	# -X face
	var q0 := Vector3(-hx, 0.0, -hz)
	var q1 := Vector3(-hx, 0.0, hz)
	var q2 := Vector3(-hx, peak_height, 0.0)
	# Outer +X triangle
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p1)
	st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(p2)
	# Inner -X triangle (reversed winding)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(q1)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(q0)
	st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(q2)
	# Bottom edge + two sloped edges
	var quads := [
		[q0, q1, p1, p0],
		[p1, q1, q2, p2],
		[q0, p0, p2, q2],
	]
	for q in quads:
		st.set_uv(Vector2(0, 0)); st.add_vertex(q[0])
		st.set_uv(Vector2(1, 0)); st.add_vertex(q[1])
		st.set_uv(Vector2(1, 1)); st.add_vertex(q[2])
		st.set_uv(Vector2(0, 0)); st.add_vertex(q[0])
		st.set_uv(Vector2(1, 1)); st.add_vertex(q[2])
		st.set_uv(Vector2(0, 1)); st.add_vertex(q[3])
	st.generate_normals()
	return st.commit()


static func _attach_roof_gables(building_id: String, root: Node3D, add_collision: bool) -> void:
	var gable_specs: Array[Dictionary] = []
	var is_log := (building_id == "blockhaus_wald")
	match building_id:
		"blockhaus_wald", "fachwerk_haus", "metzger":
			gable_specs = [
				{"x": -1.96, "y": 3.30, "z": 0.0, "w": 4.24, "h": 1.62},
				{"x": 1.96, "y": 3.30, "z": 0.0, "w": 4.24, "h": 1.62},
			]
		"bauernhof_scheune":
			gable_specs = [
				{"x": -3.96, "y": 3.30, "z": 0.0, "w": 4.24, "h": 1.62},
				{"x": -0.04, "y": 3.30, "z": 0.0, "w": 4.24, "h": 1.62},
			]
		"windmuehle":
			gable_specs = [
				{"x": -0.94, "y": 6.20, "z": 0.0, "w": 2.26, "h": 1.15},
				{"x": 0.94, "y": 6.20, "z": 0.0, "w": 2.26, "h": 1.15},
			]
		_:
			return

	var mat := StandardMaterial3D.new()
	if is_log:
		_apply_pbr_set(mat, "res://assets/models/buildings/haus_bauer_timber_oak_beam", "png", Color(0.76, 0.58, 0.42), 0.90)
	else:
		_apply_pbr_set(mat, "res://assets/models/buildings/haus_schmied_fachwerk_plaster", "png", Color(0.95, 0.92, 0.86), 0.92)
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.65
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	HollowMaterials.harden_material_sharpness(mat)

	var grp := Node3D.new()
	grp.name = "RoofGables"
	root.add_child(grp)
	var b_lbl := str(BUILDING_SHORT_NAMES.get(building_id, building_id)) + " · Dachgiebel"
	for gi in gable_specs.size():
		var gs: Dictionary = gable_specs[gi]
		var gw := float(gs["w"])
		var gh := float(gs["h"])
		var mi := MeshInstance3D.new()
		mi.name = "RoofGable_%d" % gi
		mi.mesh = _make_gable_prism_mesh(gw, gh, 0.24)
		mi.material_override = mat
		mi.position = Vector3(float(gs["x"]), float(gs["y"]), float(gs["z"]))
		grp.add_child(mi)
		if add_collision:
			var sb := StaticBody3D.new()
			sb.name = "GableCollider_%d" % gi
			sb.collision_layer = 1
			sb.position = mi.position + Vector3(0.0, gh * 0.42, 0.0)
			sb.set_meta("village_structure", true)
			sb.set_meta("structure_label", b_lbl)
			make_breakable_part(mi, sb, b_lbl, 3, "holzbretter", 2)
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(0.26, gh * 0.85, gw * 0.82)
			cs.shape = bx
			sb.add_child(cs)
			grp.add_child(sb)

	# Step 5 Grafikfehler-Fix: Trauf- & First-Lichtspalte zwischen Oberwand und Dach sauber schliessen
	var timber_mat := StandardMaterial3D.new()
	_apply_pbr_set(timber_mat, "res://assets/models/buildings/haus_bauer_timber_oak_beam", "png", Color(0.56, 0.42, 0.28), 0.90)
	timber_mat.uv1_triplanar = true
	timber_mat.uv1_scale = Vector3.ONE * 0.75
	timber_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	HollowMaterials.harden_material_sharpness(timber_mat)

	var x_min := float(gable_specs[0]["x"])
	var x_max := float(gable_specs[gable_specs.size() - 1]["x"])
	var span_x := maxf(1.8, absf(x_max - x_min) + 0.28)
	var mid_x := (x_min + x_max) * 0.5
	var base_y_g := float(gable_specs[0]["y"])
	var half_z_g := float(gable_specs[0]["w"]) * 0.5 - 0.16
	var ridge_y := base_y_g + float(gable_specs[0]["h"]) - 0.08
	for side_z in [-half_z_g, half_z_g]:
		var eave := MeshInstance3D.new()
		eave.name = "EaveSeal_%s" % ("S" if float(side_z) > 0.0 else "N")
		var ebm := BoxMesh.new()
		ebm.size = Vector3(span_x, 0.34, 0.34)
		eave.mesh = ebm
		eave.material_override = timber_mat
		eave.position = Vector3(mid_x, base_y_g + 0.20, float(side_z))
		eave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		grp.add_child(eave)
	var ridge := MeshInstance3D.new()
	ridge.name = "RidgeSeal"
	var rbm := BoxMesh.new()
	rbm.size = Vector3(span_x + 0.12, 0.24, 0.32)
	ridge.mesh = rbm
	ridge.material_override = timber_mat
	ridge.position = Vector3(mid_x, ridge_y, 0.0)
	ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	grp.add_child(ridge)


static func _build_windmill_sails_node() -> Node3D:
	var hub := Node3D.new()
	hub.name = "WindmillSails"
	hub.position = Vector3(0.0, 5.2, 1.35)
	var wood_mat := StandardMaterial3D.new()
	_apply_pbr_set(wood_mat, "res://assets/models/buildings/haus_bauer_timber_oak_beam", "png", Color(0.92, 0.85, 0.76), 0.86)
	wood_mat.uv1_triplanar = true
	wood_mat.uv1_scale = Vector3.ONE * 0.8
	wood_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	HollowMaterials.harden_material_sharpness(wood_mat)
	var sail_mat := StandardMaterial3D.new()
	_apply_pbr_set(sail_mat, "res://assets/models/buildings/haus_marktstand_canvas_umbrakar", "png", Color(0.95, 0.93, 0.87), 0.84)
	sail_mat.uv1_triplanar = true
	sail_mat.uv1_scale = Vector3.ONE * 0.75
	sail_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	HollowMaterials.harden_material_sharpness(sail_mat)
	var sail_label := "Windmühle · Windmühlenflügel"
	for deg in [18.0, 108.0, 198.0, 288.0]:
		var arm := Node3D.new()
		arm.rotation_degrees.z = deg
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.6, 0.14, 0.14)
		beam.mesh = bm
		beam.position = Vector3(1.8, 0.0, 0.0)
		beam.material_override = wood_mat
		beam.lod_bias = 4.0
		beam.visibility_range_end = 0.0
		beam.visibility_range_end_margin = 0.0
		beam.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		var b_sb := StaticBody3D.new()
		b_sb.set_meta("village_structure", true)
		b_sb.set_meta("structure_label", sail_label)
		make_breakable_part(beam, b_sb, sail_label, 2, "holzbretter", 2)
		var b_cs := CollisionShape3D.new()
		var b_bx := BoxShape3D.new()
		b_bx.size = bm.size
		b_cs.shape = b_bx
		b_sb.add_child(b_cs)
		beam.add_child(b_sb)
		arm.add_child(beam)
		var cloth := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(2.9, 0.68, 0.04)
		cloth.mesh = cm
		cloth.position = Vector3(2.05, 0.36, 0.04)
		cloth.material_override = sail_mat
		cloth.lod_bias = 4.0
		cloth.visibility_range_end = 0.0
		cloth.visibility_range_end_margin = 0.0
		cloth.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		var c_sb := StaticBody3D.new()
		c_sb.set_meta("village_structure", true)
		c_sb.set_meta("structure_label", sail_label)
		make_breakable_part(cloth, c_sb, sail_label, 2, "holzbretter", 2)
		var c_cs := CollisionShape3D.new()
		var c_bx := BoxShape3D.new()
		c_bx.size = cm.size
		c_cs.shape = c_bx
		c_sb.add_child(c_cs)
		cloth.add_child(c_sb)
		arm.add_child(cloth)
		hub.add_child(arm)
	return hub


## Markiert ein beliebiges Gebaeude- oder Bunkerelement als einzeln abbaubares Bauteil (inkl. village_structure-Kompatibilitaet).
static func make_breakable_part(
	part_node: Node3D,
	collider_sb: StaticBody3D,
	label: String,
	hp: int = 4,
	drop_id: String = "stein",
	drop_count: int = 2
) -> void:
	if part_node == null or collider_sb == null:
		return
	part_node.set_meta("modular_part", true)
	part_node.set_meta("module_hp", hp)
	part_node.set_meta("module_max_hp", hp)
	part_node.set_meta("module_label", label)
	part_node.set_meta("drop_id", drop_id)
	part_node.set_meta("drop_count", drop_count)
	collider_sb.set_meta("modular_building_part", true)
	collider_sb.set_meta("modular_part_node", part_node)
	collider_sb.set_meta("module_label", label)


## Verarbeitet einen Treffer auf ein einzelnes Gebaeudemodul -> gibt bei Zerstoerung die 3D-Drops & Reparatur-Metadaten zurueck!
static func damage_module_part(part_node: Node3D, dmg: int = 1) -> Dictionary:
	if part_node == null or not is_instance_valid(part_node) or not part_node.has_meta("modular_part"):
		return {"hit": false}
	var hp := int(part_node.get_meta("module_hp", 3)) - maxi(1, dmg)
	var max_hp := int(part_node.get_meta("module_max_hp", 3))
	var label := str(part_node.get_meta("module_label", "Bauteil"))
	var drop_pos: Vector3
	if part_node.is_inside_tree():
		if part_node is MeshInstance3D and (part_node as MeshInstance3D).mesh != null:
			drop_pos = part_node.to_global((part_node as MeshInstance3D).get_aabb().get_center())
		else:
			drop_pos = part_node.global_position + Vector3(0.0, 0.9, 0.0)
	else:
		drop_pos = part_node.position + Vector3(0.0, 0.9, 0.0)
	if hp <= 0:
		var drop_id := str(part_node.get_meta("drop_id", "holz"))
		var drop_cnt := int(part_node.get_meta("drop_count", 2))
		var repair_spec := {
			"part_name": str(part_node.name),
			"parent_node": part_node.get_parent(),
			"mod_id": str(part_node.get_meta("mod_id", "")),
			"building_id": str(part_node.get_meta("building_id", "")),
			"local_pos": part_node.position,
			"local_rot_deg": part_node.rotation_degrees,
			"local_scale": part_node.scale,
			"label": label,
			"max_hp": max_hp,
			"drop_id": drop_id,
			"drop_count": drop_cnt,
			"world_pos": drop_pos,
		}
		# Falls das Bauteil Teil eines statischen Visual-Batches ist, Batch sauber aufloesen
		var unbaked_roots: Dictionary = {}
		if part_node.has_meta("_batched_root"):
			var br := part_node.get_meta("_batched_root") as Node3D
			if br != null and is_instance_valid(br) and not unbaked_roots.has(br.get_instance_id()):
				unbaked_roots[br.get_instance_id()] = true
				unbake_static_visual_batches(br)
		var anc: Node = part_node
		for _depth in 8:
			if anc == null:
				break
			if anc is Node3D and anc.has_meta("_baked_source_meshes"):
				if not unbaked_roots.has(anc.get_instance_id()):
					unbaked_roots[anc.get_instance_id()] = true
					unbake_static_visual_batches(anc as Node3D)
				break
			anc = anc.get_parent()
		part_node.queue_free()
		return {
			"hit": true,
			"broken": true,
			"label": label,
			"drop_pos": drop_pos,
			"drops": [{"id": drop_id, "count": drop_cnt}],
			"repair_spec": repair_spec,
		}
	part_node.set_meta("module_hp", hp)
	return {
		"hit": true,
		"broken": false,
		"hp": hp,
		"max_hp": max_hp,
		"label": label,
		"drop_pos": drop_pos,
		"drops": [],
	}


const _DEFAULT_BATCH_SKIP_SUBSTRINGS := [
	"buildingdoor", "windmillsails", "lidpivot", "shaftcage", "leverpivot",
	"vaultdoor", "securitycamera", "winchcable", "winchdrum", "guidesheave",
	"bunkerdoor", "campfireflame", "keycard_beacon", "lanternglass", "lampglass",
	"fixtureglass", "fishingboat", "lantern", "lamp", "beacon",
	"leftdoorpivot", "rightdoorpivot", "cabinetcontents", "cabinetdoor",
	"dorfwegweiser", "signboard", "signpost",
]


static func _should_skip_batch_node(node: Node, skip_names: Array[String]) -> bool:
	if node == null or node.is_queued_for_deletion():
		return true
	var nname := String(node.name)
	if nname == "_BakedVisualBatches":
		return true
	if node.has_meta("no_batch") or node.has_meta("is_lantern_glass"):
		return true
	if node is BuildingDoor or node is FishingBoat or node is Skeleton3D:
		return true
	for sn in skip_names:
		if nname == sn:
			return true
	var low := nname.to_lower()
	for sub in _DEFAULT_BATCH_SKIP_SUBSTRINGS:
		if low.contains(sub):
			return true
	return false


static func _collect_batchable_meshes(
	node: Node,
	root: Node3D,
	acc_xform: Transform3D,
	skip_names: Array[String],
	out_entries: Array[Dictionary]
) -> void:
	if node != root:
		if _should_skip_batch_node(node, skip_names):
			return
		# Bereits separat gebatchte Unterbaeume (z. B. Gebaeude oder InteriorFurniture) nicht doppelt batchen
		if node is Node3D and node.has_meta("_baked_source_meshes"):
			return
	var cur_xform := acc_xform
	if node != root and node is Node3D:
		var n3 := node as Node3D
		if not n3.visible:
			return
		cur_xform = acc_xform * n3.transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.skin == null and mi.skeleton.is_empty() and mi.material_overlay == null:
			var sc := mi.mesh.get_surface_count()
			var all_tri := sc > 0
			var total_v := 0
			if mi.mesh is ArrayMesh:
				var am := mi.mesh as ArrayMesh
				for s in sc:
					if am.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
						all_tri = false
						break
					total_v += am.surface_get_array_len(s)
					if total_v > 2500:
						all_tri = false
						break
			elif not (mi.mesh is PrimitiveMesh):
				all_tri = false
			if all_tri:
				out_entries.append({"mi": mi, "xform": cur_xform})
	for ch in node.get_children():
		_collect_batchable_meshes(ch, root, cur_xform, skip_names, out_entries)


static func _std_mat_batch_signature(mat: StandardMaterial3D, bake_albedo_vc: bool) -> String:
	var a_tex := mat.albedo_texture.get_instance_id() if mat.albedo_texture != null else 0
	var n_tex := mat.normal_texture.get_instance_id() if mat.normal_texture != null else 0
	var r_tex := mat.roughness_texture.get_instance_id() if mat.roughness_texture != null else 0
	var m_tex := mat.metallic_texture.get_instance_id() if mat.metallic_texture != null else 0
	var e_tex := mat.emission_texture.get_instance_id() if mat.emission_texture != null else 0
	var rq := int(round(mat.roughness * 20.0))
	var mq := int(round(mat.metallic * 20.0))
	var uvx := int(round(mat.uv1_scale.x * 10.0))
	var uvy := int(round(mat.uv1_scale.y * 10.0))
	var tri := 1 if mat.uv1_triplanar else 0
	var tri_w := 1 if mat.uv1_world_triplanar else 0
	var em := 1 if mat.emission_enabled else 0
	var base_sig := "std|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [
		a_tex, n_tex, r_tex, m_tex, e_tex, rq, mq, uvx, uvy, tri, tri_w,
		int(mat.transparency), int(mat.cull_mode), int(mat.shading_mode), em
	]
	if bake_albedo_vc:
		return base_sig + "|vc"
	var ac := mat.albedo_color
	var ec := mat.emission
	return "%s|c%d_%d_%d_%d|e%d_%d_%d_%d" % [
		base_sig,
		int(round(ac.r * 255.0)), int(round(ac.g * 255.0)), int(round(ac.b * 255.0)), int(round(ac.a * 255.0)),
		int(round(ec.r * 255.0)), int(round(ec.g * 255.0)), int(round(ec.b * 255.0)), int(round(mat.emission_energy_multiplier * 20.0))
	]


static func _can_bake_albedo_to_vc(mat: Material) -> bool:
	if not (mat is StandardMaterial3D):
		return false
	var sm := mat as StandardMaterial3D
	if sm.next_pass != null:
		return false
	if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	if sm.emission_enabled or sm.rim_enabled or sm.clearcoat_enabled or sm.backlight_enabled:
		return false
	return true


## Fasst statische MeshInstance3D-Unterbaeume material- & schattenrein in wenige ArrayMesh-Draw-Calls zusammen.
## Alle Original-Nodes, Collider & Abbau-Metadaten bleiben erhalten; bei Abbau loest damage_module_part() den Batch auf.
static func bake_static_visual_batches(
	root: Node3D,
	skip_names: Array[String] = [],
	force_cast_shadow: int = -1,
	batch_lod_bias: float = 2.0
) -> Node3D:
	if root == null or not is_instance_valid(root):
		return null
	if root.has_meta("_baked_source_meshes"):
		return root.get_node_or_null("_BakedVisualBatches") as Node3D

	var entries: Array[Dictionary] = []
	_collect_batchable_meshes(root, root, Transform3D.IDENTITY, skip_names, entries)
	if entries.size() < 2:
		if force_cast_shadow >= 0 and entries.size() == 1:
			var single_mi: MeshInstance3D = entries[0]["mi"] as MeshInstance3D
			single_mi.cast_shadow = force_cast_shadow
		return null

	var buckets: Dictionary = {} # key -> {"mat": Material, "cs": int, "vc_albedo": bool, "items": Array[Dictionary]}
	var mi_surface_counts: Dictionary = {}
	for e in entries:
		var mi: MeshInstance3D = e["mi"] as MeshInstance3D
		var xf: Transform3D = e["xform"] as Transform3D
		var cs_mode: int = force_cast_shadow if force_cast_shadow >= 0 else int(mi.cast_shadow)
		var sc := mi.mesh.get_surface_count()
		mi_surface_counts[mi.get_instance_id()] = sc
		for s in sc:
			var mat: Material = mi.get_active_material(s)
			var vc_mode := _can_bake_albedo_to_vc(mat)
			var bkey: String
			var tint_col := Color.WHITE
			if mat is StandardMaterial3D:
				var sm := mat as StandardMaterial3D
				bkey = "%s|%d" % [_std_mat_batch_signature(sm, vc_mode), cs_mode]
				if vc_mode:
					tint_col = sm.albedo_color
			else:
				var mat_id: int = mat.get_instance_id() if mat != null else 0
				bkey = "raw_%d_%d" % [mat_id, cs_mode]
			if not buckets.has(bkey):
				var bucket_mat: Material = mat
				if vc_mode and mat is StandardMaterial3D:
					var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.albedo_color = Color.WHITE
					dup.vertex_color_use_as_albedo = true
					dup.vertex_color_is_srgb = true
					bucket_mat = dup
				buckets[bkey] = {"mat": bucket_mat, "cs": cs_mode, "vc_albedo": vc_mode, "items": []}
			(buckets[bkey]["items"] as Array).append({
				"mi": mi,
				"mesh": mi.mesh,
				"surf": s,
				"xform": xf,
				"tint": tint_col,
			})

	# Nur Buckets mit >= 2 Teilen wirklich mergen; einzelne 1-Surface-Meshes bleiben ohne Vertex-Kopie direkt sichtbar!
	var merge_buckets: Array[Dictionary] = []
	var hidden_set: Dictionary = {}
	var hidden_mis: Array[MeshInstance3D] = []
	for bkey in buckets.keys():
		var bucket: Dictionary = buckets[bkey]
		var items: Array = bucket["items"]
		var cs_mode: int = int(bucket["cs"])
		if items.size() == 1:
			var only_mi: MeshInstance3D = items[0]["mi"] as MeshInstance3D
			if int(mi_surface_counts.get(only_mi.get_instance_id(), 1)) == 1:
				if force_cast_shadow >= 0:
					only_mi.cast_shadow = cs_mode
				continue
		merge_buckets.append(bucket)
		for it in items:
			var src_mi: MeshInstance3D = it["mi"] as MeshInstance3D
			var mid := src_mi.get_instance_id()
			if not hidden_set.has(mid):
				hidden_set[mid] = true
				src_mi.visible = false
				src_mi.set_meta("_batched_root", root)
				hidden_mis.append(src_mi)

	if merge_buckets.is_empty():
		return null

	var batch_holder := Node3D.new()
	batch_holder.name = "_BakedVisualBatches"
	batch_holder.set_meta("no_batch", true)
	root.add_child(batch_holder)
	root.set_meta("_baked_source_meshes", hidden_mis)

	var b_idx := 0
	var use_lod_bias := maxf(batch_lod_bias, 2.0)
	for bucket in merge_buckets:
		var items: Array = bucket["items"]
		var mat: Material = bucket["mat"] as Material
		var cs_mode: int = int(bucket["cs"])
		var vc_mode: bool = bool(bucket.get("vc_albedo", false))
		var merged_mesh := _merge_surface_items(items, mat, vc_mode)
		if merged_mesh == null:
			continue
		var bmi := MeshInstance3D.new()
		bmi.name = "Batch_%02d" % b_idx
		bmi.mesh = merged_mesh
		bmi.cast_shadow = cs_mode
		bmi.lod_bias = use_lod_bias
		bmi.visibility_range_end = 0.0
		bmi.visibility_range_end_margin = 0.0
		bmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		batch_holder.add_child(bmi)
		b_idx += 1

	return batch_holder


static func _merge_surface_items(items: Array, mat: Material, bake_tint_to_vc: bool = false) -> ArrayMesh:
	var cached_arrs: Array[Array] = []
	var has_norm := false
	var has_uv := false
	var has_tan := false
	var has_col := bake_tint_to_vc
	var total_verts := 0
	var total_indices := 0

	for it in items:
		var m: Mesh = it["mesh"] as Mesh
		var s: int = int(it["surf"])
		var arrs := m.surface_get_arrays(s)
		if arrs.size() <= Mesh.ARRAY_VERTEX:
			continue
		var v_arr: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var vc := v_arr.size()
		if vc == 0:
			continue
		cached_arrs.append([arrs, it["xform"] as Transform3D, it.get("tint", Color.WHITE) as Color])
		total_verts += vc
		if arrs.size() > Mesh.ARRAY_NORMAL and arrs[Mesh.ARRAY_NORMAL] is PackedVector3Array and (arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() == vc:
			has_norm = true
		if arrs.size() > Mesh.ARRAY_TEX_UV and arrs[Mesh.ARRAY_TEX_UV] is PackedVector2Array and (arrs[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() == vc:
			has_uv = true
		if arrs.size() > Mesh.ARRAY_TANGENT and arrs[Mesh.ARRAY_TANGENT] is PackedFloat32Array and (arrs[Mesh.ARRAY_TANGENT] as PackedFloat32Array).size() == vc * 4:
			has_tan = true
		if arrs.size() > Mesh.ARRAY_COLOR and arrs[Mesh.ARRAY_COLOR] is PackedColorArray and (arrs[Mesh.ARRAY_COLOR] as PackedColorArray).size() == vc:
			has_col = true
		if arrs.size() > Mesh.ARRAY_INDEX and arrs[Mesh.ARRAY_INDEX] is PackedInt32Array and (arrs[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
			total_indices += (arrs[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		else:
			total_indices += vc

	if total_verts == 0 or total_indices == 0:
		return null

	var out_v := PackedVector3Array()
	out_v.resize(total_verts)
	var out_n := PackedVector3Array()
	if has_norm:
		out_n.resize(total_verts)
	var out_uv := PackedVector2Array()
	if has_uv:
		out_uv.resize(total_verts)
	var out_t := PackedFloat32Array()
	if has_tan:
		out_t.resize(total_verts * 4)
	var out_c := PackedColorArray()
	if has_col:
		out_c.resize(total_verts)
	var out_idx := PackedInt32Array()
	out_idx.resize(total_indices)

	var v_off := 0
	var i_off := 0
	for pair in cached_arrs:
		var arrs: Array = pair[0]
		var xf: Transform3D = pair[1]
		var tint: Color = pair[2]
		var basis := xf.basis
		var det := basis.determinant()
		var flip := det < 0.0
		var norm_basis := basis.inverse().transposed() if absf(det) > 0.000001 else Basis.IDENTITY

		var v_arr: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var vc := v_arr.size()
		for vi in vc:
			out_v[v_off + vi] = xf * v_arr[vi]

		if has_norm:
			if arrs.size() > Mesh.ARRAY_NORMAL and arrs[Mesh.ARRAY_NORMAL] is PackedVector3Array and (arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() == vc:
				var n_arr: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
				for vi in vc:
					out_n[v_off + vi] = (norm_basis * n_arr[vi]).normalized()
			else:
				for vi in vc:
					out_n[v_off + vi] = Vector3.UP

		if has_uv:
			if arrs.size() > Mesh.ARRAY_TEX_UV and arrs[Mesh.ARRAY_TEX_UV] is PackedVector2Array and (arrs[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() == vc:
				var uv_arr: PackedVector2Array = arrs[Mesh.ARRAY_TEX_UV]
				for vi in vc:
					out_uv[v_off + vi] = uv_arr[vi]
			else:
				for vi in vc:
					out_uv[v_off + vi] = Vector2.ZERO

		if has_tan:
			if arrs.size() > Mesh.ARRAY_TANGENT and arrs[Mesh.ARRAY_TANGENT] is PackedFloat32Array and (arrs[Mesh.ARRAY_TANGENT] as PackedFloat32Array).size() == vc * 4:
				var t_arr: PackedFloat32Array = arrs[Mesh.ARRAY_TANGENT]
				var s_mul := -1.0 if flip else 1.0
				for vi in vc:
					var s4 := vi * 4
					var d4 := (v_off + vi) * 4
					var tv := (basis * Vector3(t_arr[s4], t_arr[s4 + 1], t_arr[s4 + 2])).normalized()
					out_t[d4] = tv.x
					out_t[d4 + 1] = tv.y
					out_t[d4 + 2] = tv.z
					out_t[d4 + 3] = t_arr[s4 + 3] * s_mul
			else:
				for vi in vc:
					var d4 := (v_off + vi) * 4
					out_t[d4] = 1.0
					out_t[d4 + 1] = 0.0
					out_t[d4 + 2] = 0.0
					out_t[d4 + 3] = 1.0

		if has_col:
			var has_src_col := (arrs.size() > Mesh.ARRAY_COLOR and arrs[Mesh.ARRAY_COLOR] is PackedColorArray and (arrs[Mesh.ARRAY_COLOR] as PackedColorArray).size() == vc)
			if has_src_col:
				var c_arr: PackedColorArray = arrs[Mesh.ARRAY_COLOR]
				if bake_tint_to_vc:
					for vi in vc:
						out_c[v_off + vi] = c_arr[vi] * tint
				else:
					for vi in vc:
						out_c[v_off + vi] = c_arr[vi]
			else:
				var fill_c := tint if bake_tint_to_vc else Color.WHITE
				for vi in vc:
					out_c[v_off + vi] = fill_c

		var has_local_idx := (arrs.size() > Mesh.ARRAY_INDEX and arrs[Mesh.ARRAY_INDEX] is PackedInt32Array and (arrs[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0)
		if has_local_idx:
			var idx_arr: PackedInt32Array = arrs[Mesh.ARRAY_INDEX]
			var ic := idx_arr.size()
			if flip:
				var k := 0
				while k + 2 < ic:
					out_idx[i_off + k] = v_off + idx_arr[k]
					out_idx[i_off + k + 1] = v_off + idx_arr[k + 2]
					out_idx[i_off + k + 2] = v_off + idx_arr[k + 1]
					k += 3
				while k < ic:
					out_idx[i_off + k] = v_off + idx_arr[k]
					k += 1
			else:
				for k in ic:
					out_idx[i_off + k] = v_off + idx_arr[k]
			i_off += ic
		else:
			if flip:
				var k := 0
				while k + 2 < vc:
					out_idx[i_off + k] = v_off + k
					out_idx[i_off + k + 1] = v_off + k + 2
					out_idx[i_off + k + 2] = v_off + k + 1
					k += 3
				while k < vc:
					out_idx[i_off + k] = v_off + k
					k += 1
			else:
				for k in vc:
					out_idx[i_off + k] = v_off + k
			i_off += vc

		v_off += vc

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out_v
	if has_norm:
		arrays[Mesh.ARRAY_NORMAL] = out_n
	if has_uv:
		arrays[Mesh.ARRAY_TEX_UV] = out_uv
	if has_tan:
		arrays[Mesh.ARRAY_TANGENT] = out_t
	if has_col:
		arrays[Mesh.ARRAY_COLOR] = out_c
	arrays[Mesh.ARRAY_INDEX] = out_idx

	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if mat != null:
		am.surface_set_material(0, mat)
	return am


static func unbake_static_visual_batches(root: Node3D) -> void:
	if root == null or not is_instance_valid(root):
		return
	var holder := root.get_node_or_null("_BakedVisualBatches")
	if holder != null:
		root.remove_child(holder)
		holder.queue_free()
	if root.has_meta("_baked_source_meshes"):
		var src_arr = root.get_meta("_baked_source_meshes")
		if src_arr is Array:
			for mi_v in src_arr:
				if mi_v is MeshInstance3D and is_instance_valid(mi_v):
					var mi := mi_v as MeshInstance3D
					mi.visible = true
					if mi.has_meta("_batched_root"):
						mi.remove_meta("_batched_root")
		root.remove_meta("_baked_source_meshes")

