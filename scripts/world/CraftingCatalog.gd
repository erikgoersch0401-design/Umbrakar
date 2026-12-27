class_name CraftingCatalog
extends RefCounted

## Crafting-Rezepte fuer Umbrakar: Hollow (Phase 4.0 / v0.40.0).

const RECIPES: Array[Dictionary] = [
	{
		"id": "stock",
		"name": "Stöcke (×4)",
		"category": "Grundstoffe",
		"inputs": {"holz": 1},
		"output_id": "stock",
		"output_qty": 4,
	},
	{
		"id": "holzknueppel",
		"name": "Holzknüppel",
		"category": "Waffen",
		"inputs": {"holz": 2, "stock": 1},
		"output_id": "holzknueppel",
		"output_qty": 1,
	},
	{
		"id": "steinaxt",
		"name": "Steinaxt",
		"category": "Werkzeuge",
		"inputs": {"stein": 3, "stock": 2, "fasern": 2},
		"output_id": "steinaxt",
		"output_qty": 1,
	},
	{
		"id": "steinspitzhacke",
		"name": "Steinspitzhacke",
		"category": "Werkzeuge",
		"inputs": {"stein": 3, "stock": 2, "fasern": 2},
		"output_id": "steinspitzhacke",
		"output_qty": 1,
	},
	{
		"id": "steinschaufel",
		"name": "Steinschaufel",
		"category": "Werkzeuge",
		"inputs": {"stein": 2, "stock": 2, "fasern": 1},
		"output_id": "steinschaufel",
		"output_qty": 1,
	},
	{
		"id": "steinschwert",
		"name": "Steinschwert",
		"category": "Waffen",
		"inputs": {"stein": 4, "stock": 1, "fasern": 2},
		"output_id": "steinschwert",
		"output_qty": 1,
	},
	{
		"id": "holzspeer",
		"name": "Holzspeer",
		"category": "Waffen",
		"inputs": {"stock": 3, "stein": 1, "fasern": 2},
		"output_id": "holzspeer",
		"output_qty": 1,
	},
	{
		"id": "fackel",
		"name": "Fackel (×2)",
		"category": "Überleben",
		"inputs": {"stock": 2, "harz": 1, "fasern": 1},
		"output_id": "fackel",
		"output_qty": 2,
	},
	{
		"id": "fackel_kohle",
		"name": "Fackel mit Kohle (×3)",
		"category": "Überleben",
		"inputs": {"stock": 2, "kohle": 1},
		"output_id": "fackel",
		"output_qty": 3,
	},
	{
		"id": "eisenaxt",
		"name": "Eisenaxt",
		"category": "Werkzeuge",
		"inputs": {"eisen": 3, "stock": 2, "leder": 1},
		"output_id": "eisenaxt",
		"output_qty": 1,
	},
	{
		"id": "eisenspitzhacke",
		"name": "Eisenspitzhacke",
		"category": "Werkzeuge",
		"inputs": {"eisen": 3, "stock": 2, "leder": 1},
		"output_id": "eisenspitzhacke",
		"output_qty": 1,
	},
	{
		"id": "eisenschaufel",
		"name": "Eisenschaufel",
		"category": "Werkzeuge",
		"inputs": {"eisen": 2, "stock": 2, "leder": 1},
		"output_id": "eisenschaufel",
		"output_qty": 1,
	},
	{
		"id": "eisenschwert",
		"name": "Eisenschwert",
		"category": "Waffen",
		"inputs": {"eisen": 4, "stock": 1, "leder": 1},
		"output_id": "eisenschwert",
		"output_qty": 1,
	},
	{
		"id": "gebratenes_fleisch",
		"name": "Gebratenes Fleisch",
		"category": "Überleben",
		"inputs": {"rohes_fleisch": 1, "holz": 1},
		"output_id": "gebratenes_fleisch",
		"output_qty": 1,
	},
	{
		"id": "gebratenes_gefluegel",
		"name": "Gebratenes Geflügel",
		"category": "Überleben",
		"inputs": {"gefluegel": 1, "holz": 1},
		"output_id": "gebratenes_gefluegel",
		"output_qty": 1,
	},
	{
		"id": "heilverband",
		"name": "Heilverband",
		"category": "Überleben",
		"inputs": {"fasern": 3, "heilkraeuter": 2},
		"output_id": "heilverband",
		"output_qty": 1,
	},
	{
		"id": "heiltrank",
		"name": "Heiltrank",
		"category": "Überleben",
		"inputs": {"heilkraeuter": 2, "beeren": 3, "kristall": 1},
		"output_id": "heiltrank",
		"output_qty": 1,
	},
	{
		"id": "kraeuter_sud",
		"name": "Kräuter-Sud",
		"category": "Alchemie",
		"inputs": {"wasser": 1, "heilkraeuter": 2, "pilz": 1},
		"output_id": "kraeuter_sud",
		"output_qty": 1,
	},
	{
		"id": "ausdauertrank",
		"name": "Ausdauertrank",
		"category": "Alchemie",
		"inputs": {"wasser": 1, "beeren": 3, "blume": 2},
		"output_id": "ausdauertrank",
		"output_qty": 1,
	},
	{
		"id": "kristall_elixier",
		"name": "Kristall-Elixier",
		"category": "Alchemie",
		"inputs": {"wasser": 2, "heilkraeuter": 2, "kristall": 1},
		"output_id": "kristall_elixier",
		"output_qty": 1,
	},
]


static func get_all_recipes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in RECIPES:
		out.append(r)
	return out


static func get_recipe(recipe_id: String) -> Dictionary:
	for r in RECIPES:
		if str(r["id"]) == recipe_id:
			return r
	return {}
