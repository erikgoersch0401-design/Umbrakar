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
		"model_path": "res://assets/models/weapons/eisen/schwert_eisen.glb",
		"icon_path": "res://assets/icons/items_equipment/schwert_eisen.png",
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
	# === 7 Modulare 3D-Ruestungs-Sets (v0.66.0: Leder + 6 Erze, ohne Kohle) ===
	"leder_ruestung": {
		"name": "Lederrüstung", "category": "armor", "armor_set": "leder", "stack": 1, "defense": 1, "armor_reduction": 0.10,
		"model_path": "res://assets/models/armor/leder/ruestung_leder_komplett.glb",
		"icon_path": "res://assets/icons/items_equipment/leder_ruestung.png",
		"desc": "Leichte Waldläufer-Rüstung aus gegerbtem Leder. Reduziert Schaden um 10 %.",
	},
	"kupfer_ruestung": {
		"name": "Kupferrüstung", "category": "armor", "armor_set": "kupfer", "stack": 1, "defense": 2, "armor_reduction": 0.15,
		"model_path": "res://assets/models/armor/kupfer/ruestung_kupfer_komplett.glb",
		"icon_path": "res://assets/icons/items_equipment/kupfer_ruestung.png",
		"desc": "Gehämmerte Rüstung aus Kupfererz mit Nasalhelm. Reduziert Schaden um 15 %.",
	},
	"eisen_ruestung": {
		"name": "Eisenrüstung", "category": "armor", "armor_set": "eisen", "stack": 1, "defense": 4, "armor_reduction": 0.28,
		"model_path": "res://assets/models/armor/eisen/ruestung_eisen_komplett.glb",
		"icon_path": "res://assets/icons/items_equipment/eisen_ruestung.png",
		"desc": "Solide Ritterrüstung aus gebürstetem Eisen. Reduziert Schaden um 28 %.",
	},
	"silber_ruestung": {
		"name": "Silberrüstung", "category": "armor", "armor_set": "silber", "stack": 1, "defense": 5, "armor_reduction": 0.36,
		"model_path": "res://assets/models/armor/silber/ruestung_silber_komplett.glb",
		"icon_path": "res://assets/icons/items_equipment/silber_ruestung.png",
		"desc": "Gehärtete Paladin-Rüstung aus poliertem Silber. Reduziert Schaden um 36 %.",
	},
	"gold_ruestung": {
		"name": "Goldrüstung", "category": "armor", "armor_set": "gold", "stack": 1, "defense": 6, "armor_reduction": 0.44,
		"model_path": "res://assets/models/armor/gold/ruestung_gold_komplett.glb",
		"icon_path": "res://assets/icons/items_equipment/gold_ruestung.png",
		"desc": "Prächtige Herrscher-Rüstung aus gehärtetem Gold. Reduziert Schaden um 44 %.",
	},
	"kristall_ruestung": {
		"name": "Kristallrüstung", "category": "armor", "armor_set": "kristall", "stack": 1, "defense": 7, "armor_reduction": 0.50,
		"model_path": "res://assets/models/armor/kristall/ruestung_kristall_komplett.glb",
		"icon_path": "res://assets/icons/items_equipment/kristall_ruestung.png",
		"desc": "Facettierte Eisblau-Kristallrüstung mit Silberfassung. Reduziert Schaden um 50 %.",
	},
	"umbrakit_ruestung": {
		"name": "Umbrakit-Rüstung", "category": "armor", "armor_set": "umbrakit", "stack": 1, "defense": 8, "armor_reduction": 0.55,
		"model_path": "res://assets/models/armor/umbrakit/ruestung_umbrakit_komplett.glb",
		"icon_path": "res://assets/icons/items_equipment/umbrakit_ruestung.png",
		"desc": "Meisterrüstung aus seltenem Orvex-Umbrakit mit Runenadern. Reduziert Schaden um 55 %.",
	},

	# === 36 Erz-Waffen (v0.66.0: Kupfer, Eisen, Silber, Gold, Kristall, Umbrakit — ohne Kohle & Leder) ===
	# --- Kupfer ---
	"kupferschwert": {
		"name": "Kupferschwert", "category": "weapon", "tool_type": "sword", "tier": "kupfer", "stack": 1,
		"damage": 4.5, "range": 3.7, "cooldown": 0.46,
		"model_path": "res://assets/models/weapons/kupfer/schwert_kupfer.glb",
		"icon_path": "res://assets/icons/items_equipment/schwert_kupfer.png",
		"desc": "Geschmiedete Kupferklinge mit Bronzeschutz.",
	},
	"kupfer_streitaxt": {
		"name": "Kupfer-Streitaxt", "category": "weapon", "tool_type": "axe", "tier": "kupfer", "stack": 1,
		"damage": 5.2, "range": 3.5, "cooldown": 0.54,
		"model_path": "res://assets/models/weapons/kupfer/streitaxt_kupfer.glb",
		"icon_path": "res://assets/icons/items_equipment/streitaxt_kupfer.png",
		"desc": "Schwere gehämmerte Kupfer-Kampfaxt.",
	},
	"kupferspeer": {
		"name": "Kupferspeer", "category": "weapon", "tool_type": "spear", "tier": "kupfer", "stack": 1,
		"damage": 4.4, "range": 4.6, "cooldown": 0.52,
		"model_path": "res://assets/models/weapons/kupfer/speer_kupfer.glb",
		"icon_path": "res://assets/icons/items_equipment/speer_kupfer.png",
		"desc": "Langer Stoßspeer mit gehärteter Kupferspitze.",
	},
	"kupfer_kriegshammer": {
		"name": "Kupfer-Kriegshammer", "category": "weapon", "tool_type": "warhammer", "tier": "kupfer", "stack": 1,
		"damage": 5.6, "range": 3.5, "cooldown": 0.60,
		"model_path": "res://assets/models/weapons/kupfer/kriegshammer_kupfer.glb",
		"icon_path": "res://assets/icons/items_equipment/kriegshammer_kupfer.png",
		"desc": "Wuchtiger Kupfer-Kriegshammer mit Rüstungsdorn.",
	},
	"kupferdolch": {
		"name": "Kupferdolch", "category": "weapon", "tool_type": "dagger", "tier": "kupfer", "stack": 1,
		"damage": 3.4, "range": 3.1, "cooldown": 0.30,
		"model_path": "res://assets/models/weapons/kupfer/dolch_kupfer.glb",
		"icon_path": "res://assets/icons/items_equipment/dolch_kupfer.png",
		"desc": "Schneller Nahkampfdolch aus Kupfer.",
	},
	"kupferschild": {
		"name": "Kupferschild", "category": "weapon", "tool_type": "shield", "tier": "kupfer", "stack": 1,
		"damage": 2.0, "range": 3.0, "cooldown": 0.55, "block_reduction": 0.32,
		"model_path": "res://assets/models/weapons/kupfer/schild_kupfer.glb",
		"icon_path": "res://assets/icons/items_equipment/schild_kupfer.png",
		"desc": "Genieteter Kupfer-Rundschild. In der Hand reduziert er Trefferschaden spürbar.",
	},

	# --- Eisen (eisenschwert oben!) ---
	"eisen_streitaxt": {
		"name": "Eisen-Streitaxt", "category": "weapon", "tool_type": "axe", "tier": "eisen", "stack": 1,
		"damage": 6.4, "range": 3.6, "cooldown": 0.52,
		"model_path": "res://assets/models/weapons/eisen/streitaxt_eisen.glb",
		"icon_path": "res://assets/icons/items_equipment/streitaxt_eisen.png",
		"desc": "Kräftige Eisen-Streitaxt mit Durchschlagsdorn.",
	},
	"eisenspeer": {
		"name": "Eisenspeer", "category": "weapon", "tool_type": "spear", "tier": "eisen", "stack": 1,
		"damage": 5.4, "range": 4.7, "cooldown": 0.50,
		"model_path": "res://assets/models/weapons/eisen/speer_eisen.glb",
		"icon_path": "res://assets/icons/items_equipment/speer_eisen.png",
		"desc": "Flügelspeer aus geschmiedetem Eisen.",
	},
	"eisen_kriegshammer": {
		"name": "Eisen-Kriegshammer", "category": "weapon", "tool_type": "warhammer", "tier": "eisen", "stack": 1,
		"damage": 6.8, "range": 3.6, "cooldown": 0.58,
		"model_path": "res://assets/models/weapons/eisen/kriegshammer_eisen.glb",
		"icon_path": "res://assets/icons/items_equipment/kriegshammer_eisen.png",
		"desc": "Schwerer Ritter-Kriegshammer aus gehärtetem Stahl.",
	},
	"eisendolch": {
		"name": "Eisendolch", "category": "weapon", "tool_type": "dagger", "tier": "eisen", "stack": 1,
		"damage": 4.2, "range": 3.1, "cooldown": 0.28,
		"model_path": "res://assets/models/weapons/eisen/dolch_eisen.glb",
		"icon_path": "res://assets/icons/items_equipment/dolch_eisen.png",
		"desc": "Blitzschneller geschmiedeter Eisendolch.",
	},
	"eisenschild": {
		"name": "Eisenschild", "category": "weapon", "tool_type": "shield", "tier": "eisen", "stack": 1,
		"damage": 2.4, "range": 3.0, "cooldown": 0.55, "block_reduction": 0.42,
		"model_path": "res://assets/models/weapons/eisen/schild_eisen.glb",
		"icon_path": "res://assets/icons/items_equipment/schild_eisen.png",
		"desc": "Robuster Eisen-Wappenschild mit starkem Blockwert.",
	},

	# --- Silber ---
	"silberschwert": {
		"name": "Silberschwert", "category": "weapon", "tool_type": "sword", "tier": "silber", "stack": 1,
		"damage": 6.8, "range": 3.9, "cooldown": 0.42,
		"model_path": "res://assets/models/weapons/silber/schwert_silber.glb",
		"icon_path": "res://assets/icons/items_equipment/schwert_silber.png",
		"desc": "Polierte Paladin-Silberklinge mit goldener Parierstange.",
	},
	"silber_streitaxt": {
		"name": "Silber-Streitaxt", "category": "weapon", "tool_type": "axe", "tier": "silber", "stack": 1,
		"damage": 7.6, "range": 3.7, "cooldown": 0.50,
		"model_path": "res://assets/models/weapons/silber/streitaxt_silber.glb",
		"icon_path": "res://assets/icons/items_equipment/streitaxt_silber.png",
		"desc": "Ausbalancierte Doppelblatt-Streitaxt aus gehärtetem Silber.",
	},
	"silberspeer": {
		"name": "Silberspeer", "category": "weapon", "tool_type": "spear", "tier": "silber", "stack": 1,
		"damage": 6.5, "range": 4.8, "cooldown": 0.48,
		"model_path": "res://assets/models/weapons/silber/speer_silber.glb",
		"icon_path": "res://assets/icons/items_equipment/speer_silber.png",
		"desc": "Präziser Paladin-Flügelspeer aus Silber.",
	},
	"silber_kriegshammer": {
		"name": "Silber-Kriegshammer", "category": "weapon", "tool_type": "warhammer", "tier": "silber", "stack": 1,
		"damage": 8.0, "range": 3.7, "cooldown": 0.56,
		"model_path": "res://assets/models/weapons/silber/kriegshammer_silber.glb",
		"icon_path": "res://assets/icons/items_equipment/kriegshammer_silber.png",
		"desc": "Wuchtiger Paladin-Kriegshammer mit blauem Schaft.",
	},
	"silberdolch": {
		"name": "Silberdolch", "category": "weapon", "tool_type": "dagger", "tier": "silber", "stack": 1,
		"damage": 5.0, "range": 3.2, "cooldown": 0.26,
		"model_path": "res://assets/models/weapons/silber/dolch_silber.glb",
		"icon_path": "res://assets/icons/items_equipment/dolch_silber.png",
		"desc": "Fein geschliffener Silberdolch mit höchster Schlagfrequenz.",
	},
	"silberschild": {
		"name": "Silberschild", "category": "weapon", "tool_type": "shield", "tier": "silber", "stack": 1,
		"damage": 2.8, "range": 3.0, "cooldown": 0.54, "block_reduction": 0.48,
		"model_path": "res://assets/models/weapons/silber/schild_silber.glb",
		"icon_path": "res://assets/icons/items_equipment/schild_silber.png",
		"desc": "Geweihter Silber-Wappenschild mit goldenem Ring.",
	},

	# --- Gold ---
	"goldschwert": {
		"name": "Goldschwert", "category": "weapon", "tool_type": "sword", "tier": "gold", "stack": 1,
		"damage": 7.8, "range": 3.9, "cooldown": 0.41,
		"model_path": "res://assets/models/weapons/gold/schwert_gold.glb",
		"icon_path": "res://assets/icons/items_equipment/schwert_gold.png",
		"desc": "Prunkvolles Herrscher-Schwert aus gehärtetem Gold.",
	},
	"gold_streitaxt": {
		"name": "Gold-Streitaxt", "category": "weapon", "tool_type": "axe", "tier": "gold", "stack": 1,
		"damage": 8.6, "range": 3.7, "cooldown": 0.49,
		"model_path": "res://assets/models/weapons/gold/streitaxt_gold.glb",
		"icon_path": "res://assets/icons/items_equipment/streitaxt_gold.png",
		"desc": "Prunk-Doppelaxt aus schwerem Gold.",
	},
	"goldspeer": {
		"name": "Goldspeer", "category": "weapon", "tool_type": "spear", "tier": "gold", "stack": 1,
		"damage": 7.4, "range": 4.9, "cooldown": 0.47,
		"model_path": "res://assets/models/weapons/gold/speer_gold.glb",
		"icon_path": "res://assets/icons/items_equipment/speer_gold.png",
		"desc": "Königlicher Stoßspeer mit goldener Flügelklinge.",
	},
	"gold_kriegshammer": {
		"name": "Gold-Kriegshammer", "category": "weapon", "tool_type": "warhammer", "tier": "gold", "stack": 1,
		"damage": 9.2, "range": 3.7, "cooldown": 0.55,
		"model_path": "res://assets/models/weapons/gold/kriegshammer_gold.glb",
		"icon_path": "res://assets/icons/items_equipment/kriegshammer_gold.png",
		"desc": "Monumentaler Doppelkopf-Kriegshammer aus Gold.",
	},
	"golddolch": {
		"name": "Golddolch", "category": "weapon", "tool_type": "dagger", "tier": "gold", "stack": 1,
		"damage": 5.8, "range": 3.2, "cooldown": 0.25,
		"model_path": "res://assets/models/weapons/gold/dolch_gold.glb",
		"icon_path": "res://assets/icons/items_equipment/dolch_gold.png",
		"desc": "Rasiermesserscharfer Zeremonien- und Kampfdolch aus Gold.",
	},
	"goldschild": {
		"name": "Goldschild", "category": "weapon", "tool_type": "shield", "tier": "gold", "stack": 1,
		"damage": 3.2, "range": 3.0, "cooldown": 0.52, "block_reduction": 0.54,
		"model_path": "res://assets/models/weapons/gold/schild_gold.glb",
		"icon_path": "res://assets/icons/items_equipment/schild_gold.png",
		"desc": "Prunkvoller Umbrakar-Goldschild mit hohem Schutzwert.",
	},

	# --- Kristall ---
	"kristallschwert": {
		"name": "Kristallschwert", "category": "weapon", "tool_type": "sword", "tier": "kristall", "stack": 1,
		"damage": 9.2, "range": 4.0, "cooldown": 0.39,
		"model_path": "res://assets/models/weapons/kristall/schwert_kristall.glb",
		"icon_path": "res://assets/icons/items_equipment/schwert_kristall.png",
		"desc": "Facettierte eisblaue Kristallklinge mit innerem Glanz.",
	},
	"kristall_streitaxt": {
		"name": "Kristall-Streitaxt", "category": "weapon", "tool_type": "axe", "tier": "kristall", "stack": 1,
		"damage": 10.4, "range": 3.8, "cooldown": 0.48,
		"model_path": "res://assets/models/weapons/kristall/streitaxt_kristall.glb",
		"icon_path": "res://assets/icons/items_equipment/streitaxt_kristall.png",
		"desc": "Messerscharfe Kristall-Doppelaxt in Silberfassung.",
	},
	"kristallspeer": {
		"name": "Kristallspeer", "category": "weapon", "tool_type": "spear", "tier": "kristall", "stack": 1,
		"damage": 8.8, "range": 5.0, "cooldown": 0.46,
		"model_path": "res://assets/models/weapons/kristall/speer_kristall.glb",
		"icon_path": "res://assets/icons/items_equipment/speer_kristall.png",
		"desc": "Leuchtender Kristall-Stoßspeer mit großer Reichweite.",
	},
	"kristall_kriegshammer": {
		"name": "Kristall-Kriegshammer", "category": "weapon", "tool_type": "warhammer", "tier": "kristall", "stack": 1,
		"damage": 11.0, "range": 3.8, "cooldown": 0.54,
		"model_path": "res://assets/models/weapons/kristall/kriegshammer_kristall.glb",
		"icon_path": "res://assets/icons/items_equipment/kriegshammer_kristall.png",
		"desc": "Schwerer Kristall-Brechhammer mit Silberstiel.",
	},
	"kristalldolch": {
		"name": "Kristalldolch", "category": "weapon", "tool_type": "dagger", "tier": "kristall", "stack": 1,
		"damage": 6.8, "range": 3.2, "cooldown": 0.24,
		"model_path": "res://assets/models/weapons/kristall/dolch_kristall.glb",
		"icon_path": "res://assets/icons/items_equipment/dolch_kristall.png",
		"desc": "Ultraschneller geschliffener Kristalldolch.",
	},
	"kristallschild": {
		"name": "Kristallschild", "category": "weapon", "tool_type": "shield", "tier": "kristall", "stack": 1,
		"damage": 3.6, "range": 3.1, "cooldown": 0.50, "block_reduction": 0.60,
		"model_path": "res://assets/models/weapons/kristall/schild_kristall.glb",
		"icon_path": "res://assets/icons/items_equipment/schild_kristall.png",
		"desc": "Geflügelter Kristall-Großschild mit schimmerndem Schildkern.",
	},

	# --- Umbrakit (Orvex) ---
	"umbrakitschwert": {
		"name": "Umbrakit-Schwert", "category": "weapon", "tool_type": "sword", "tier": "umbrakit", "stack": 1,
		"damage": 11.5, "range": 4.2, "cooldown": 0.38,
		"model_path": "res://assets/models/weapons/umbrakit/schwert_umbrakit.glb",
		"icon_path": "res://assets/icons/items_equipment/schwert_umbrakit.png",
		"desc": "Legendäre Orvex-Runenklinge aus tiefstem Umbrakit.",
	},
	"umbrakit_streitaxt": {
		"name": "Umbrakit-Streitaxt", "category": "weapon", "tool_type": "axe", "tier": "umbrakit", "stack": 1,
		"damage": 13.0, "range": 3.9, "cooldown": 0.47,
		"model_path": "res://assets/models/weapons/umbrakit/streitaxt_umbrakit.glb",
		"icon_path": "res://assets/icons/items_equipment/streitaxt_umbrakit.png",
		"desc": "Verheerende Orvex-Doppelaxt mit leuchtenden Runenadern.",
	},
	"umbrakitspeer": {
		"name": "Umbrakit-Speer", "category": "weapon", "tool_type": "spear", "tier": "umbrakit", "stack": 1,
		"damage": 10.8, "range": 5.2, "cooldown": 0.45,
		"model_path": "res://assets/models/weapons/umbrakit/speer_umbrakit.glb",
		"icon_path": "res://assets/icons/items_equipment/speer_umbrakit.png",
		"desc": "Legendärer Orvex-Kriegsspeer mit maximaler Reichweite.",
	},
	"umbrakit_kriegshammer": {
		"name": "Umbrakit-Kriegshammer", "category": "weapon", "tool_type": "warhammer", "tier": "umbrakit", "stack": 1,
		"damage": 14.0, "range": 3.9, "cooldown": 0.52,
		"model_path": "res://assets/models/weapons/umbrakit/kriegshammer_umbrakit.glb",
		"icon_path": "res://assets/icons/items_equipment/kriegshammer_umbrakit.png",
		"desc": "Zerschmetternder Orvex-Kriegshammer mit Kristallkern.",
	},
	"umbrakitdolch": {
		"name": "Umbrakit-Dolch", "category": "weapon", "tool_type": "dagger", "tier": "umbrakit", "stack": 1,
		"damage": 8.4, "range": 3.3, "cooldown": 0.22,
		"model_path": "res://assets/models/weapons/umbrakit/dolch_umbrakit.glb",
		"icon_path": "res://assets/icons/items_equipment/dolch_umbrakit.png",
		"desc": "Tödlicher Orvex-Runendolch mit blitzschneller Schlagfolge.",
	},
	"umbrakitschild": {
		"name": "Umbrakit-Schild", "category": "weapon", "tool_type": "shield", "tier": "umbrakit", "stack": 1,
		"damage": 4.2, "range": 3.2, "cooldown": 0.48, "block_reduction": 0.68,
		"model_path": "res://assets/models/weapons/umbrakit/schild_umbrakit.glb",
		"icon_path": "res://assets/icons/items_equipment/schild_umbrakit.png",
		"desc": "Gehörnter Orvex-Großschild mit höchstem Schutz im Spiel.",
	},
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
	if t in ["eisen", "silber", "gold", "kristall", "umbrakit"]:
		return "eisen"
	if t in ["stein", "kupfer"]:
		return "stein"
	return "hand"


static func get_armor_set_id(item_id: String) -> String:
	if not is_armor(item_id):
		return ""
	return str(ITEMS.get(item_id, {}).get("armor_set", ""))


static func get_armor_part_path(item_id: String, part: String = "komplett") -> String:
	var aset := get_armor_set_id(item_id)
	if aset.is_empty():
		return ""
	return "res://assets/models/armor/%s/ruestung_%s_%s.glb" % [aset, aset, part]


static func is_shield(item_id: String) -> bool:
	return get_tool_category(item_id) == "shield"


static func get_shield_reduction(item_id: String) -> float:
	if not is_shield(item_id):
		return 0.0
	return clampf(float(ITEMS.get(item_id, {}).get("block_reduction", 0.30)), 0.0, 0.75)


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
