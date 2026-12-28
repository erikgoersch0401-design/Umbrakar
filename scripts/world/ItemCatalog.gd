class_name ItemCatalog
extends RefCounted

## Zentraler Item-Katalog fuer Umbrakar: Hollow (Phase 4.0 / v0.40.0).
## Alle Werkzeuge, Waffen, Ressourcen, Erze, Heilmittel & Tier-Drops inkl. 2D-Icons & 3D-Modellen.

const ITEMS := {
	# === Werkzeuge & Waffen (11 mit eigenen 3D-GLBs) ===
	"holzknueppel": {
		"name": "Holzknüppel", "category": "weapon", "tool_type": "club", "tier": "hand",
		"stack": 1, "damage": 2.0, "range": 3.2, "cooldown": 0.55,
		"model_path": "res://assets/models/tools/tool_holzknueppel.glb",
		"icon_path": "res://assets/icons/items/holzknueppel.png",
		"desc": "Einfache Nahkampfwaffe aus festem Holz.",
	},
	"steinaxt": {
		"name": "Steinaxt", "category": "tool", "tool_type": "axe", "tier": "stein",
		"stack": 1, "damage": 2.5, "range": 3.3, "cooldown": 0.58,
		"model_path": "res://assets/models/tools/tool_steinaxt.glb",
		"icon_path": "res://assets/icons/items/steinaxt.png",
		"desc": "Zum schnellen Fällen von Bäumen & Holzgewinnung.",
	},
	"steinspitzhacke": {
		"name": "Steinspitzhacke", "category": "tool", "tool_type": "pickaxe", "tier": "stein",
		"stack": 1, "damage": 2.0, "range": 3.3, "cooldown": 0.56,
		"model_path": "res://assets/models/tools/tool_steinspitzhacke.glb",
		"icon_path": "res://assets/icons/items/steinspitzhacke.png",
		"desc": "Zum Abbauen einzelner Steine, Felsen & Erzadern.",
	},
	"steinschaufel": {
		"name": "Steinschaufel", "category": "tool", "tool_type": "shovel", "tier": "stein",
		"stack": 1, "damage": 1.6, "range": 3.3, "cooldown": 0.52,
		"model_path": "res://assets/models/tools/tool_steinschaufel.glb",
		"icon_path": "res://assets/icons/items/steinschaufel.png",
		"desc": "Zum Graben & Formen von Erde, Sand und Boden.",
	},
	"steinschwert": {
		"name": "Steinschwert", "category": "weapon", "tool_type": "sword", "tier": "stein",
		"stack": 1, "damage": 3.5, "range": 3.6, "cooldown": 0.48,
		"model_path": "res://assets/models/tools/tool_steinschwert.glb",
		"icon_path": "res://assets/icons/items/steinschwert.png",
		"desc": "Scharfe Nahkampfklinge gegen Wildtiere & Gefahren.",
	},
	"holzspeer": {
		"name": "Holzspeer", "category": "weapon", "tool_type": "spear", "tier": "stein",
		"stack": 1, "damage": 3.2, "range": 4.4, "cooldown": 0.58,
		"model_path": "res://assets/models/tools/tool_holzspeer.glb",
		"icon_path": "res://assets/icons/items/holzspeer.png",
		"desc": "Hohe Reichweite gegen Bären & Schlangen.",
	},
	"eisenaxt": {
		"name": "Eisenaxt", "category": "tool", "tool_type": "axe", "tier": "eisen",
		"stack": 1, "damage": 4.0, "range": 3.4, "cooldown": 0.50,
		"model_path": "res://assets/models/tools/tool_eisenaxt.glb",
		"icon_path": "res://assets/icons/items/eisenaxt.png",
		"desc": "Starke Eisenaxt für schnelles Fällen.",
	},
	"eisenspitzhacke": {
		"name": "Eisenspitzhacke", "category": "tool", "tool_type": "pickaxe", "tier": "eisen",
		"stack": 1, "damage": 3.0, "range": 3.4, "cooldown": 0.48,
		"model_path": "res://assets/models/tools/tool_eisenspitzhacke.glb",
		"icon_path": "res://assets/icons/items/eisenspitzhacke.png",
		"desc": "Baut selbst tiefes Erz & Kristalle zügig ab.",
	},
	"eisenschaufel": {
		"name": "Eisenschaufel", "category": "tool", "tool_type": "shovel", "tier": "eisen",
		"stack": 1, "damage": 2.4, "range": 3.4, "cooldown": 0.46,
		"model_path": "res://assets/models/tools/tool_eisenschaufel.glb",
		"icon_path": "res://assets/icons/items/eisenschaufel.png",
		"desc": "Effiziente Schaufel für Erd- und Sandarbeiten.",
	},
	"eisenschwert": {
		"name": "Eisenschwert", "category": "weapon", "tool_type": "sword", "tier": "eisen",
		"stack": 1, "damage": 5.5, "range": 3.8, "cooldown": 0.44,
		"model_path": "res://assets/models/tools/tool_eisenschwert.glb",
		"icon_path": "res://assets/icons/items/eisenschwert.png",
		"desc": "Hochwertige Eisenklinge mit hohem Schaden.",
	},
	"fackel": {
		"name": "Fackel", "category": "tool", "tool_type": "torch", "tier": "hand",
		"stack": 8, "damage": 1.4, "range": 3.0, "cooldown": 0.50,
		"model_path": "res://assets/models/tools/tool_fackel.glb",
		"icon_path": "res://assets/icons/items/fackel.png",
		"desc": "Spendet warmes Licht in Höhlen und bei Nacht.",
	},

	# === Ressourcen, Erze & Natur-Elemente ===
	"holz": {"name": "Holz", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/holz.png", "desc": "Stammholz aus gefällten Bäumen."},
	"stock": {"name": "Stock", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/stock.png", "desc": "Griffmaterial für Werkzeuge, Waffen & Fackeln."},
	"fasern": {"name": "Fasern", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/fasern.png", "desc": "Pflanzenfasern aus Gras, Schilf, Büschen & Farnen."},
	"erde": {"name": "Erde", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/erde.png", "desc": "Ausgehobener Boden. RMB schüttet wieder auf."},
	"sand": {"name": "Sand", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/sand.png", "desc": "Körniger Strand- und Dünensand."},
	"stein": {"name": "Stein", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/stein.png", "desc": "Bruchstein aus einzelnen Felsen."},
	"feuerstein": {"name": "Feuerstein", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/feuerstein.png", "desc": "Scharfer Splitter zum Entzünden & Handwerk."},
	"kohle": {"name": "Kohle", "category": "ore", "stack": 64, "icon_path": "res://assets/icons/items/kohle.png", "desc": "Brennstoff für Fackeln & zum Braten."},
	"kupfer": {"name": "Kupfererz", "category": "ore", "stack": 64, "icon_path": "res://assets/icons/items/kupfer.png", "desc": "Häufiges Erz aus oberen Fels- & Höhlenzonen."},
	"eisen": {"name": "Eisenerz", "category": "ore", "stack": 64, "icon_path": "res://assets/icons/items/eisen.png", "desc": "Wichtiges Metall für starke Werkzeuge & Schwerter."},
	"silber": {"name": "Silbererz", "category": "ore", "stack": 64, "icon_path": "res://assets/icons/items/silber.png", "desc": "Seltenes helles Erz aus tiefen Höhlen."},
	"gold": {"name": "Golderz", "category": "ore", "stack": 64, "icon_path": "res://assets/icons/items/gold.png", "desc": "Seltenes Edelmetall aus Orvex & Feuerhöhle."},
	"kristall": {"name": "Kristall", "category": "ore", "stack": 32, "icon_path": "res://assets/icons/items/kristall.png", "desc": "Leuchtender Höhlen- & Strandkristall."},
	"umbrakit": {"name": "Umbrakit", "category": "ore", "stack": 16, "icon_path": "res://assets/icons/items/umbrakit.png", "desc": "Extrem seltenes Tiefen-Erz (Orvex-exklusiv)."},
	"glas_splitter": {"name": "Glassplitter", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/glas_splitter.png", "desc": "Schimmerndes Bruchstück aus dem Glimmer-Hain."},
	"asche": {"name": "Asche", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/asche.png", "desc": "Feine graue Asche aus dem Ascheforst."},
	"harz": {"name": "Harz", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/harz.png", "desc": "Klebriges Baumharz — ideal für Fackeln."},
	"blume": {"name": "Wildblume", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/blume.png", "desc": "Einzeln gepflückte Blume der Spielwelt."},

	# === Nahrung, Heilung (wichtig: 10 LP ohne Auto-Regen!) & Tier-Drops ===
	"beeren": {"name": "Waldbeeren", "category": "consumable", "stack": 32, "heal": 1.0, "icon_path": "res://assets/icons/items/beeren.png", "desc": "Heilt +1,0 LP (RMB oder Inventar)."},
	"pilz": {"name": "Waldpilz", "category": "consumable", "stack": 32, "heal": 1.0, "icon_path": "res://assets/icons/items/pilz.png", "desc": "Heilt +1,0 LP."},
	"heilkraeuter": {"name": "Heilkräuter", "category": "consumable", "stack": 32, "heal": 1.5, "icon_path": "res://assets/icons/items/heilkraeuter.png", "desc": "Heilt +1,5 LP oder Zutat für Verbände."},
	"rohes_fleisch": {"name": "Rohes Fleisch", "category": "consumable", "stack": 24, "heal": 1.0, "spoil_seconds": 300.0, "icon_path": "res://assets/icons/items/rohes_fleisch.png", "desc": "Heilt +1,0 LP. Vergammelt nach 5 Min. — am Lagerfeuer/Ofen braten oder beim Metzger haltbar machen!"},
	"gefluegel": {"name": "Rohes Geflügel", "category": "consumable", "stack": 24, "heal": 0.5, "spoil_seconds": 300.0, "icon_path": "res://assets/icons/items/gefluegel.png", "desc": "Heilt +0,5 LP. Vergammelt nach 5 Min. — am Lagerfeuer/Ofen braten oder beim Metzger haltbar machen!"},
	"gebratenes_fleisch": {"name": "Gebratenes Fleisch", "category": "consumable", "stack": 24, "heal": 3.5, "spoil_seconds": 720.0, "icon_path": "res://assets/icons/items/gebratenes_fleisch.png", "desc": "Herzhaft! Heilt +3,5 LP (hält 12 Min., kann trotzdem vergammeln)."},
	"gebratenes_gefluegel": {"name": "Gebr. Geflügel", "category": "consumable", "stack": 24, "heal": 2.5, "spoil_seconds": 720.0, "icon_path": "res://assets/icons/items/gebratenes_gefluegel.png", "desc": "Heilt +2,5 LP (hält 12 Min., kann trotzdem vergammeln)."},
	"poekelfleisch": {"name": "Pökelfleisch", "category": "consumable", "stack": 24, "heal": 3.0, "spoil_seconds": 1500.0, "icon_path": "res://assets/icons/items/gebratenes_fleisch.png", "desc": "Vom Metzger gepökelt: hält 5× länger (25 Min., +3,0 LP), kann aber trotzdem vergammeln."},
	"raeucherfleisch": {"name": "Räucherfleisch", "category": "consumable", "stack": 24, "heal": 4.0, "spoil_seconds": 2400.0, "icon_path": "res://assets/icons/items/gebratenes_fleisch.png", "desc": "Vom Metzger geräuchert: hält 8× länger (40 Min., +4,0 LP), kann aber trotzdem vergammeln."},
	"verdorbenes_fleisch": {"name": "Verdorbenes Fleisch", "category": "resource", "stack": 24, "heal": 0.0, "spoil_seconds": 0.0, "icon_path": "res://assets/icons/items/rohes_fleisch.png", "desc": "Vergammeltes Fleisch — ungenießbar."},
	"heilverband": {"name": "Heilverband", "category": "consumable", "stack": 16, "heal": 4.0, "icon_path": "res://assets/icons/items/heilverband.png", "desc": "Wichtige Heilung: +4,0 LP sofort."},
	"heiltrank": {"name": "Heiltrank", "category": "consumable", "stack": 8, "heal": 7.0, "icon_path": "res://assets/icons/items/heiltrank.png", "desc": "Starkes Elixier: +7,0 LP sofort."},
	"leder": {"name": "Leder", "category": "resource", "stack": 48, "icon_path": "res://assets/icons/items/leder.png", "desc": "Robuste Tierhaut."},
	"pelz": {"name": "Pelz", "category": "resource", "stack": 48, "icon_path": "res://assets/icons/items/pelz.png", "desc": "Dichtes Fell von Wildtieren."},
	"wolle": {"name": "Wolle", "category": "resource", "stack": 48, "icon_path": "res://assets/icons/items/wolle.png", "desc": "Weiche Schafswolle für Verbände & Kleidung."},
	"feder": {"name": "Feder", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items/feder.png", "desc": "Leichte Vogel- oder Hühnerfeder."},
	"knochen": {"name": "Knochen", "category": "resource", "stack": 48, "icon_path": "res://assets/icons/items/knochen.png", "desc": "Stabiler Tierknochen."},
	"schlangengift": {"name": "Schlangengift", "category": "resource", "stack": 16, "icon_path": "res://assets/icons/items/schlangengift.png", "desc": "Seltenes Gift der grünen Schlange."},
	"bunker_keycard": {"name": "Bunker-Schlüsselkarte", "category": "resource", "stack": 4, "icon_path": "res://assets/icons/items/kristall.png", "desc": "Entriegelt geschützte Tiefenfels-Bunker ohne Stromschalter & Alarm."},
	# === Neue modulare Bau- & Wuesten-Drops (v0.50.0, organische 3D-GLBs) ===
	"holzbretter": {"name": "Eichen-Bretter", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items_3d/drop_holzbretter.png", "desc": "Zugesägte Eichenbretter aus abgebauten Fachwerk- & Holzmodulen."},
	"sandstein": {"name": "Sandstein-Block", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items_3d/drop_sandsteinblock.png", "desc": "Behauener Wüsten-Sandstein aus Tempeln & Karawansereien."},
	"schiefer": {"name": "Umbrakar-Schiefer", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items_3d/drop_schieferplatten.png", "desc": "Blaugraue Dachschieferplatten für modulare Dächer."},
	"reet": {"name": "Reet-Bündel", "category": "resource", "stack": 64, "icon_path": "res://assets/icons/items_3d/drop_reetbuendel.png", "desc": "Gebundenes Dachreet für Bauernhöfe & Fachwerkhäuser."},
	"kaktusfrucht": {"name": "Kaktusfrucht", "category": "consumable", "stack": 32, "heal": 1.5, "icon_path": "res://assets/icons/items_3d/drop_kaktusfrucht.png", "desc": "Saftige Wüstenfrucht aus Kakteen. Heilt +1,5 LP."},
	# === Brunnenwasser & Alchemie-Tränke (v0.54.2) ===
	"wasser": {"name": "Quellwasser", "category": "consumable", "stack": 16, "heal": 1.0, "stamina": 35.0, "icon_path": "res://assets/icons/items/wasser.png", "desc": "Klares Brunnenwasser. Heilt +1,0 LP, erfrischt Ausdauer und ist Grundzutat für Zaubertränke."},
	"ausdauertrank": {"name": "Ausdauertrank", "category": "consumable", "stack": 8, "heal": 2.0, "stamina": 100.0, "icon_path": "res://assets/icons/items/ausdauertrank.png", "desc": "Alchemie-Trank auf Wasserbasis: +2,0 LP und volle Ausdauer."},
	"kraeuter_sud": {"name": "Kräuter-Sud", "category": "consumable", "stack": 12, "heal": 4.5, "stamina": 50.0, "icon_path": "res://assets/icons/items/kraeuter_sud.png", "desc": "Hexen-Aufguss aus Quellwasser, Heilkräutern & Pilzen: +4,5 LP."},
	"kristall_elixier": {"name": "Kristall-Elixier", "category": "consumable", "stack": 8, "heal": 9.0, "stamina": 100.0, "icon_path": "res://assets/icons/items/kristall_elixier.png", "desc": "Starkes Zauberer-Elixier aus Quellwasser & Kristall: +9,0 LP und volle Ausdauer."},
	# === Geschmiedete Erz-Ruestungen (v0.61.0, beim Dorfschmied aus Erzen) ===
	"kupfer_ruestung": {"name": "Kupferrüstung", "category": "armor", "stack": 1, "defense": 2, "armor_reduction": 0.15, "icon_path": "res://assets/icons/items/kupfer.png", "desc": "Leichte Rüstung aus Kupfererz. Reduziert Schaden um 15 %."},
	"eisen_ruestung": {"name": "Eisenrüstung", "category": "armor", "stack": 1, "defense": 4, "armor_reduction": 0.28, "icon_path": "res://assets/icons/items/eisen.png", "desc": "Solide Rüstung aus Eisenerz. Reduziert Schaden um 28 %."},
	"silber_ruestung": {"name": "Silberrüstung", "category": "armor", "stack": 1, "defense": 5, "armor_reduction": 0.36, "icon_path": "res://assets/icons/items/silber.png", "desc": "Gehärtete Rüstung aus Silbererz. Reduziert Schaden um 36 %."},
	"gold_ruestung": {"name": "Goldrüstung", "category": "armor", "stack": 1, "defense": 6, "armor_reduction": 0.44, "icon_path": "res://assets/icons/items/gold.png", "desc": "Prächtige Schutzrüstung aus Golderz. Reduziert Schaden um 44 %."},
	"umbrakit_ruestung": {"name": "Umbrakit-Rüstung", "category": "armor", "stack": 1, "defense": 8, "armor_reduction": 0.55, "icon_path": "res://assets/icons/items/umbrakit.png", "desc": "Meisterrüstung aus seltenem Umbrakit. Reduziert Schaden um 55 %."},
}

static var _icon_cache: Dictionary = {}


static func clear_cache() -> void:
	_icon_cache.clear()


static func has_item(item_id: String) -> bool:
	return ITEMS.has(item_id)


static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {})


static func get_item_name(item_id: String) -> String:
	var d: Dictionary = ITEMS.get(item_id, {})
	return str(d.get("name", item_id))


static func is_armor(item_id: String) -> bool:
	var d: Dictionary = ITEMS.get(item_id, {})
	return str(d.get("category", "")) == "armor"


static func get_armor_reduction(item_id: String) -> float:
	var d: Dictionary = ITEMS.get(item_id, {})
	if str(d.get("category", "")) != "armor":
		return 0.0
	return clampf(float(d.get("armor_reduction", 0.0)), 0.0, 0.75)


static func get_spoil_seconds(item_id: String) -> float:
	var d: Dictionary = ITEMS.get(item_id, {})
	return maxf(0.0, float(d.get("spoil_seconds", 0.0)))


static func is_perishable_meat(item_id: String) -> bool:
	return get_spoil_seconds(item_id) > 0.0


static func get_all_ids() -> Array[String]:
	var out: Array[String] = []
	for k in ITEMS.keys():
		out.append(str(k))
	out.sort()
	return out


static func get_max_stack(item_id: String) -> int:
	return maxi(1, int(ITEMS.get(item_id, {}).get("stack", 1)))


static func is_tool(item_id: String) -> bool:
	return is_tool_item(item_id)


static func is_tool_item(item_id: String) -> bool:
	return str(ITEMS.get(item_id, {}).get("category", "")) == "tool"


static func is_weapon(item_id: String) -> bool:
	return str(ITEMS.get(item_id, {}).get("category", "")) == "weapon"


static func is_consumable(item_id: String) -> bool:
	return str(ITEMS.get(item_id, {}).get("category", "")) == "consumable"


static func get_heal_amount(item_id: String) -> float:
	return float(ITEMS.get(item_id, {}).get("heal", 0.0))


static func get_stamina_amount(item_id: String) -> float:
	return float(ITEMS.get(item_id, {}).get("stamina", 0.0))


static func get_attack_damage(item_id: String) -> float:
	if item_id.is_empty() or not ITEMS.has(item_id):
		return 1.0 # bloße Hand
	return float(ITEMS[item_id].get("damage", 1.0))


static func get_attack_range(item_id: String) -> float:
	if item_id.is_empty() or not ITEMS.has(item_id):
		return 2.9
	return float(ITEMS[item_id].get("range", 3.1))


static func get_attack_cooldown(item_id: String) -> float:
	if item_id.is_empty() or not ITEMS.has(item_id):
		return 0.45
	return float(ITEMS[item_id].get("cooldown", 0.50))


static func get_tool_category(item_id: String) -> String:
	if item_id.is_empty() or not ITEMS.has(item_id):
		return "hand"
	return str(ITEMS[item_id].get("tool_type", "hand"))


static func get_harvest_tier(item_id: String) -> String:
	if item_id.is_empty() or not ITEMS.has(item_id):
		return "hand"
	var t := str(ITEMS[item_id].get("tier", "hand"))
	if t == "eisen" or t == "stein":
		return t
	return "hand"


static func can_dig_earth(item_id: String) -> bool:
	var tt := get_tool_category(item_id)
	return tt == "shovel" or tt == "pickaxe"


static func get_model_path(item_id: String) -> String:
	return str(ITEMS.get(item_id, {}).get("model_path", ""))


static func get_icon_texture(item_id: String) -> Texture2D:
	if _icon_cache.has(item_id):
		return _icon_cache[item_id]
	var p := str(ITEMS.get(item_id, {}).get("icon_path", ""))
	if p.is_empty() or not ResourceLoader.exists(p):
		return null
	var tex := ResourceLoader.load(p) as Texture2D
	if tex != null:
		_icon_cache[item_id] = tex
	return tex
