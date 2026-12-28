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


## Verarbeitet einen Treffer auf ein einzelnes Gebaeudemodul -> gibt bei Zerstoerung die 3D-Drops zurueck!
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
		part_node.queue_free()
		return {
			"hit": true,
			"broken": true,
			"label": label,
			"drop_pos": drop_pos,
			"drops": [{"id": drop_id, "count": drop_cnt}],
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
