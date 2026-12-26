class_name HarvestDurabilityCatalog
extends RefCounted

## Editierbare Haltbarkeits-Tabelle fuer Umbrakar: Hollow (Phase 3, Etappe 6).
## Spalten: Hand / Stein / Eisen (Anzahl Treffer bis Abbau/Faellen).
## Verbindliche Regel: KEIN Baum, Fels oder Erz bricht nach 1 Treffer (alle Werte >= 2!).

const TOOL_TIERS := ["hand", "stein", "eisen"]

const TREE_HITS := {
	"sapling":          {"hand": 3,  "stein": 2,  "eisen": 2},
	"bush":             {"hand": 3,  "stein": 2,  "eisen": 2},
	"decayed_tree":     {"hand": 5,  "stein": 4,  "eisen": 3},
	"burned_tree":      {"hand": 6,  "stein": 5,  "eisen": 4},
	"charred_tree":     {"hand": 6,  "stein": 5,  "eisen": 4},
	"dead_tree":        {"hand": 7,  "stein": 5,  "eisen": 4},
	"dwarf_birch":      {"hand": 7,  "stein": 5,  "eisen": 4},
	"dwarf_pine":       {"hand": 8,  "stein": 6,  "eisen": 4},
	"dwarf_oak":        {"hand": 9,  "stein": 6,  "eisen": 5},
	"birch":            {"hand": 9,  "stein": 6,  "eisen": 4},
	"spruce":           {"hand": 10, "stein": 7,  "eisen": 5},
	"fir":              {"hand": 10, "stein": 7,  "eisen": 5},
	"pine":             {"hand": 10, "stein": 7,  "eisen": 5},
	"larch":            {"hand": 10, "stein": 7,  "eisen": 5},
	"cedar":            {"hand": 11, "stein": 8,  "eisen": 5},
	"beech":            {"hand": 11, "stein": 8,  "eisen": 5},
	"oak":              {"hand": 12, "stein": 8,  "eisen": 6},
	"maple":            {"hand": 10, "stein": 7,  "eisen": 5},
	"ash_tree":         {"hand": 11, "stein": 7,  "eisen": 5},
	"alder":            {"hand": 9,  "stein": 6,  "eisen": 4},
	"willow":           {"hand": 9,  "stein": 6,  "eisen": 4},
	"linden":           {"hand": 10, "stein": 7,  "eisen": 5},
	"chestnut":         {"hand": 11, "stein": 8,  "eisen": 5},
	"ancient_gnarled":  {"hand": 16, "stein": 11, "eisen": 8},
	"glass_tree":       {"hand": 9,  "stein": 6,  "eisen": 4},
	"crystal_spire_shore": {"hand": 10, "stein": 7, "eisen": 5},
	"stump":            {"hand": 6,  "stein": 4,  "eisen": 3},
	"fallen_log":       {"hand": 5,  "stein": 3,  "eisen": 2},
	"root_cluster":     {"hand": 5,  "stein": 3,  "eisen": 2},
	"fire_tree":        {"hand": 10, "stein": 7,  "eisen": 5},
	"fire_mushroom":    {"hand": 7,  "stein": 5,  "eisen": 3},
}

const ROCK_ORE_HITS := {
	"rock":           {"hand": 8,  "stein": 5,  "eisen": 3},
	"futuro_pylon":   {"hand": 12, "stein": 8,  "eisen": 5},
	"vorgorth_bone":  {"hand": 10, "stein": 7,  "eisen": 4},
	"ash_mound":      {"hand": 4,  "stein": 3,  "eisen": 2},
	"kohle":          {"hand": 7,  "stein": 5,  "eisen": 3},
	"kupfer":         {"hand": 9,  "stein": 6,  "eisen": 4},
	"eisen":          {"hand": 11, "stein": 7,  "eisen": 5},
	"silber":         {"hand": 12, "stein": 8,  "eisen": 6},
	"gold":           {"hand": 13, "stein": 9,  "eisen": 6},
	"kristall":       {"hand": 14, "stein": 10, "eisen": 7},
	"umbrakit":       {"hand": 20, "stein": 14, "eisen": 10},
}


static func get_tree_hits(species: String, tool_tier: String = "stein") -> int:
	var tier := tool_tier.to_lower()
	if not (tier in TOOL_TIERS):
		tier = "stein"
	var row: Dictionary = TREE_HITS.get(species, {"hand": 10, "stein": 7, "eisen": 5})
	return maxi(2, int(row.get(tier, 7)))


static func get_rock_hits(kind_id: String, tool_tier: String = "stein") -> int:
	var tier := tool_tier.to_lower()
	if not (tier in TOOL_TIERS):
		tier = "stein"
	var row: Dictionary = ROCK_ORE_HITS.get(kind_id, {"hand": 8, "stein": 5, "eisen": 3})
	return maxi(2, int(row.get(tier, 5)))


static func get_crack_stage(current_hits: int, max_hits: int) -> int:
	if current_hits <= 0:
		return 0
	var ratio := float(current_hits) / float(maxi(1, max_hits))
	if ratio >= 0.72:
		return 3
	if ratio >= 0.40:
		return 2
	return 1


static func get_table_summary() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for k in TREE_HITS.keys():
		var r: Dictionary = TREE_HITS[k]
		rows.append({"type": "Baum", "id": str(k), "hand": int(r["hand"]), "stein": int(r["stein"]), "eisen": int(r["eisen"])})
	for k in ROCK_ORE_HITS.keys():
		var r: Dictionary = ROCK_ORE_HITS[k]
		rows.append({"type": "Fels/Erz", "id": str(k), "hand": int(r["hand"]), "stein": int(r["stein"]), "eisen": int(r["eisen"])})
	return rows
