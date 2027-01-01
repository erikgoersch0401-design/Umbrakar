class_name VillageResident
extends CharacterBody3D

## Animierter, interaktiver Dorf- und Hafenbewohner (v0.57.0).
## Nutzt echte Meshy-Standardvorlagen (dorfbewohner_meshy_rig.glb & weibliche
## dorfbewohnerin_meshy_rig.glb ohne Bart), berufsbezogene Kleidung, exakte
## Hand-Bone-Halterungen + Rueckentrage (Stow/Draw), Brunnen-Umgehung,
## autonomes Hinsetzen auf Baenken, eigenes Bett bei Nacht sowie
## Buergermeister-Beschwerden, 50-Chunk-Vermisstensuche, Eskorte,
## Dauer-Alarm/Spieler-Beschattung & Dorf-Feindseligkeit.

signal attacked_player(damage: float, source_label: String, knockback: Vector3)
signal village_alert_message(msg: String)

const VILLAGER_GLB := "res://assets/models/npcs/dorfbewohner_meshy_rig.glb"
const VILLAGER_FEMALE_GLB := "res://assets/models/npcs/dorfbewohnerin_meshy_rig.glb"
const FALLBACK_VILLAGER_GLB := "res://assets/models/npcs/bewohner_dorf.glb"
const NpcPoseModifierRef := preload("res://scripts/world/NpcPoseModifier.gd")
const MISSING_SEARCH_MAX_CHUNKS := 50
const MISSING_SEARCH_MAX_DIST_M := float(MISSING_SEARCH_MAX_CHUNKS) * 16.0

const ROLE_CONFIG := {
	"buergermeister": {
		"title": "Bürgermeister",
		"tunic": Color(0.08, 0.18, 0.36),
		"accent": Color(0.88, 0.74, 0.34),
		"hair": Color(0.46, 0.44, 0.42),
		"skin": Color(0.92, 0.76, 0.64),
		"speed": 1.32,
		"dialogue": "Bürgermeister: „Willkommen im Dorf! Ich achte darauf, dass jeder Bewohner, jedes Haus und jede Arbeitsgruppe vollzählig bleibt.“",
		"dialogues": [
			"Bürgermeister: „Willkommen im Dorf! Ich achte darauf, dass jeder Bewohner, jedes Haus und jede Arbeitsgruppe vollzählig bleibt.“",
			"Bürgermeister: „Wenn ein Bett, Schrank, Marktstand oder Anbau beschädigt wird, melden sich die Bewohner sofort bei mir.“",
			"Bürgermeister: „Fehlt ein Dorfbewohner, schicke ich unsere Wachen im Umkreis von 50 Chunks auf die Suche.“",
		],
	},
	"haendler": {
		"title": "Markthändler",
		"tunic": Color(0.84, 0.68, 0.44),
		"accent": Color(0.18, 0.42, 0.68),
		"hair": Color(0.36, 0.24, 0.14),
		"skin": Color(0.92, 0.76, 0.64),
		"speed": 1.45,
		"dialogue": "Markthändler: „Frische Vorräte, Werkzeuge und Quellwasser! Sprich mich am Stand mit [E] zum Handeln an.“",
		"dialogues": [
			"Markthändler: „Frische Vorräte, Werkzeuge und Quellwasser! Sprich mich am Stand mit [E] zum Handeln an.“",
			"Markthändler: „Wenn mein Wasser zur Neige geht, gehe ich kurz zum Dorfbrunnen und schöpfe neues.“",
		],
	},
	"schmied": {
		"title": "Dorfschmied",
		"tunic": Color(0.36, 0.30, 0.28),
		"accent": Color(0.68, 0.24, 0.14),
		"hair": Color(0.18, 0.14, 0.12),
		"skin": Color(0.84, 0.64, 0.50),
		"speed": 1.35,
		"dialogue": "Dorfschmied: „Bring mir deine Erze (Kupfer, Eisen, Silber, Gold oder Umbrakit) — in meinem Schmelzofen verarbeite ich sie zu echter Rüstung!“",
		"dialogues": [
			"Dorfschmied: „Bring mir deine Erze (Kupfer, Eisen, Silber, Gold oder Umbrakit) — in meinem Schmelzofen verarbeite ich sie zu echter Rüstung!“",
			"Dorfschmied: „Mit [E] kannst du direkt am Amboss Erze gegen Rüstungen tauschen — oder am Schmelzofen rohes Fleisch braten.“",
		],
	},
	"hueter": {
		"title": "Tempelhüter",
		"tunic": Color(0.90, 0.88, 0.82),
		"accent": Color(0.24, 0.46, 0.74),
		"hair": Color(0.68, 0.64, 0.58),
		"skin": Color(0.94, 0.80, 0.68),
		"speed": 1.25,
		"dialogue": "Tempelhüter: „Der Bund der Zwei Bögen wacht über dieses Dorf. Die Wege führen zu jedem Haus und zum Brunnen.“",
		"dialogues": [
			"Tempelhüter: „Der Bund der Zwei Bögen wacht über dieses Dorf. Die Wege führen zu jedem Haus und zum Brunnen.“",
			"Tempelhüter: „Das Wasser im Dorfbrunnen kommt tief aus der Quelle — schöpf dir dort ruhig welches mit [E].“",
		],
	},
	"bauer": {
		"title": "Bauer",
		"tunic": Color(0.42, 0.54, 0.34),
		"accent": Color(0.76, 0.56, 0.26),
		"hair": Color(0.48, 0.34, 0.18),
		"skin": Color(0.90, 0.74, 0.62),
		"speed": 1.45,
		"dialogue": "Bauer: „Endlich gepflasterte Wege und Laternen — nachts wirkt der Marktplatz richtig gemütlich!“",
		"dialogues": [
			"Bauer: „Endlich gepflasterte Wege und Laternen — nachts wirkt der Marktplatz richtig gemütlich!“",
			"Bauer: „Sobald es dämmert, legen wir uns in unsere eigenen Betten — nur die Dorfwachen bleiben wach.“",
		],
	},
	"fischer": {
		"title": "Hafenfischer",
		"tunic": Color(0.24, 0.44, 0.54),
		"accent": Color(0.82, 0.68, 0.38),
		"hair": Color(0.28, 0.20, 0.14),
		"skin": Color(0.82, 0.63, 0.48),
		"speed": 1.30,
		"dialogue": "Hafenfischer: „Die Treppe führt bei Ebbe und Flut bis ans Boot. Steig mit [E] ein und erkunde die Küste!“",
		"dialogues": [
			"Hafenfischer: „Die Treppe führt bei Ebbe und Flut bis ans Boot. Steig mit [E] ein und erkunde die Küste!“",
			"Hafenfischer: „An den Hafen-Kisten und Fässern kannst du dir Seile und Proviant für die Fahrt mitnehmen.“",
		],
	},
	"handwerker": {
		"title": "Dorfhandwerker",
		"tunic": Color(0.56, 0.42, 0.28),
		"accent": Color(0.28, 0.48, 0.64),
		"hair": Color(0.40, 0.28, 0.18),
		"skin": Color(0.88, 0.72, 0.58),
		"speed": 1.35,
		"dialogue": "Dorfhandwerker: „Jedes Haus im Dorf ist aus einzelnen Modulen gebaut — schau dich gern in Ruhe um!“",
		"dialogues": [
			"Dorfhandwerker: „Jedes Haus im Dorf ist aus einzelnen Modulen gebaut — schau dich gern in Ruhe um!“",
			"Dorfhandwerker: „Wenn mir Werkzeug oder Hauswand abgebaut wird, melde ich das sofort dem Bürgermeister!“",
		],
	},
	"metzger": {
		"title": "Dorfmetzger",
		"tunic": Color(0.88, 0.84, 0.78),
		"accent": Color(0.66, 0.18, 0.18),
		"hair": Color(0.28, 0.18, 0.12),
		"skin": Color(0.88, 0.70, 0.56),
		"speed": 1.28,
		"dialogue": "Dorfmetzger: „Rohes Fleisch verdirbt schnell! Bring es mir — ich pökle oder räuchere es, damit es viel länger hält. Vergammeln kann aber jedes Fleisch!“",
		"dialogues": [
			"Dorfmetzger: „Rohes Fleisch verdirbt schnell! Bring es mir — ich pökle oder räuchere es, damit es viel länger hält. Vergammeln kann aber jedes Fleisch!“",
			"Dorfmetzger: „Am Lagerfeuer oder im Schmelzofen kannst du es braten — aber gepökeltes und geräuchertes Fleisch hält am längsten.“",
		],
	},
	"wache": {
		"title": "Dorfwache",
		"tunic": Color(0.20, 0.26, 0.34),
		"accent": Color(0.18, 0.46, 0.78),
		"hair": Color(0.22, 0.18, 0.14),
		"skin": Color(0.86, 0.68, 0.54),
		"speed": 2.25,
		"dialogue": "Dorfwache: „Ich patrouilliere durch das Dorf und schütze alle Bewohner — auch nachts, wenn alle schlafen.“",
		"dialogues": [
			"Dorfwache: „Ich patrouilliere durch das Dorf und schütze alle Bewohner — auch nachts, wenn alle schlafen.“",
			"Dorfwache: „Wenn jemand fehlt, durchsuche ich bis zu 50 Chunks Umgebung und bringe ihn sicher heim.“",
		],
	},
	"mueller": {
		"title": "Dorfmüller",
		"tunic": Color(0.86, 0.82, 0.72),
		"accent": Color(0.58, 0.44, 0.28),
		"hair": Color(0.54, 0.42, 0.28),
		"skin": Color(0.92, 0.76, 0.62),
		"speed": 1.30,
		"dialogue": "Dorfmüller: „Der Wind dreht die Flügel stetig — gutes Korn für das ganze Dorf!“",
		"dialogues": [
			"Dorfmüller: „Der Wind dreht die Flügel stetig — gutes Korn für das ganze Dorf!“",
			"Dorfmüller: „Rund um die Windmühle haben wir genug Platz für den neuen Marktplatz gelassen.“",
		],
	},
	"zauberer": {
		"title": "Dorfzauberer",
		"tunic": Color(0.16, 0.28, 0.58),
		"accent": Color(0.82, 0.72, 0.36),
		"hair": Color(0.78, 0.80, 0.84),
		"skin": Color(0.90, 0.76, 0.64),
		"speed": 1.28,
		"dialogue": "Dorfzauberer: „Jeder gute Zaubertrank verlangt klares Quellwasser! Wenn mein Krug leer ist, gehe ich zum Dorfbrunnen.“",
		"dialogues": [
			"Dorfzauberer: „Jeder gute Zaubertrank verlangt klares Quellwasser! Wenn mein Krug leer ist, gehe ich zum Dorfbrunnen.“",
			"Dorfzauberer: „Meine Kollegin die Dorfhexe und ich teilen uns den Magierturm — wir wirken dieselbe Wasseralchemie.“",
		],
	},
	"hexe": {
		"title": "Dorfhexe",
		"tunic": Color(0.28, 0.16, 0.42),
		"accent": Color(0.18, 0.70, 0.56),
		"hair": Color(0.32, 0.14, 0.10),
		"skin": Color(0.94, 0.80, 0.70),
		"speed": 1.32,
		"dialogue": "Dorfhexe: „Ohne frisches Wasser aus dem Dorfbrunnen gelingt kein Kräuter-Sud und kein Kristall-Elixier.“",
		"dialogues": [
			"Dorfhexe: „Ohne frisches Wasser aus dem Dorfbrunnen gelingt kein Kräuter-Sud und kein Kristall-Elixier.“",
			"Dorfhexe: „Bring mir Quellwasser, Beeren oder Pilze — ich tausche gern fertige Tränke mit dir.“",
		],
	},
	"laternenmeisterin": {
		"title": "Laternenmeisterin",
		"tunic": Color(0.11, 0.39, 0.72),
		"accent": Color(0.84, 0.66, 0.24),
		"hair": Color(0.28, 0.18, 0.12),
		"skin": Color(0.92, 0.76, 0.64),
		"speed": 1.48,
		"dialogue": "Laternenmeisterin: „Morgens um 06:00 Uhr mache ich alle Laternen an, abends um 18:30 Uhr wieder aus — jede einzelne auf meiner Runde!“",
		"dialogues": [
			"Laternenmeisterin: „Morgens um 06:00 Uhr mache ich alle Laternen an, abends um 18:30 Uhr wieder aus — jede einzelne auf meiner Runde!“",
			"Laternenmeisterin: „Ölkanne und Zündstab sind immer dabei. So bleibt keine Laterne vergessen.“",
		],
	},
	"prediger": {
		"title": "Gläubiger-Prediger",
		"tunic": Color(0.54, 0.49, 0.41),
		"accent": Color(0.18, 0.42, 0.72),
		"hair": Color(0.45, 0.40, 0.36),
		"skin": Color(0.90, 0.76, 0.64),
		"speed": 1.24,
		"dialogue": "Gläubiger-Prediger: „In Ruhe und Ordnung liegt die Kraft unseres Dorfes.“",
		"dialogues": [
			"Gläubiger-Prediger: „In Ruhe und Ordnung liegt die Kraft unseres Dorfes.“",
			"Gläubiger-Prediger: „Die Zwei Bögen weisen uns den Weg zwischen Tag und Tiefe.“",
		],
	},
	"baumeister": {
		"title": "Dorfbaumeister",
		"tunic": Color(0.086, 0.227, 0.373),
		"accent": Color(0.824, 0.608, 0.267),
		"hair": Color(0.32, 0.22, 0.14),
		"skin": Color(0.88, 0.72, 0.58),
		"speed": 1.45,
		"dialogue": "Dorfbaumeister: „Ob Fachwerk, Dachbalken oder Steinmauer — nach der Entwarnung unserer Wache rücke ich aus und setze jedes beschädigte Haus wieder sauber instand!“",
		"dialogues": [
			"Dorfbaumeister: „Ob Fachwerk, Dachbalken oder Steinmauer — nach der Entwarnung unserer Wache rücke ich aus und setze jedes beschädigte Haus wieder sauber instand!“",
			"Dorfbaumeister: „Hammer, Kelle und gutes Bauholz habe ich immer griffbereit. Brauchst du Baumaterial oder Zunftkleidung? Sprich mich gern an!“",
			"Dorfbaumeister: „Erst prüft die Wache einen vollen Tag lang die Lage — danach schickt mich der Bürgermeister direkt zur Baustelle.“",
		],
	},
}

const WIZARD_RECIPES: Array[Dictionary] = [
	{"id": "kraeuter_sud", "name": "Kräuter-Sud", "water_cost": 1, "herbs": "2× Heilkräuter + 1× Pilz"},
	{"id": "ausdauertrank", "name": "Ausdauertrank", "water_cost": 1, "herbs": "3× Waldbeeren + 2× Wildblume"},
	{"id": "heiltrank", "name": "Heiltrank", "water_cost": 1, "herbs": "2× Heilkräuter + 3× Beeren"},
	{"id": "kristall_elixier", "name": "Kristall-Elixier", "water_cost": 2, "herbs": "2× Heilkräuter + 1× Kristall"},
]

const MERCHANT_OFFER_TEMPLATES := {
	"schmied_ruestung": [
		{"give_id": "kupfer_ruestung", "give_qty": 1, "cost_id": "kupfer", "cost_qty": 4, "stock": 5, "max_stock": 5},
		{"give_id": "eisen_ruestung", "give_qty": 1, "cost_id": "eisen", "cost_qty": 4, "stock": 5, "max_stock": 5},
		{"give_id": "silber_ruestung", "give_qty": 1, "cost_id": "silber", "cost_qty": 4, "stock": 3, "max_stock": 3},
		{"give_id": "gold_ruestung", "give_qty": 1, "cost_id": "gold", "cost_qty": 4, "stock": 3, "max_stock": 3},
		{"give_id": "umbrakit_ruestung", "give_qty": 1, "cost_id": "umbrakit", "cost_qty": 3, "stock": 2, "max_stock": 2},
		{"give_id": "leder_ruestung", "give_qty": 1, "cost_id": "leder", "cost_qty": 4, "stock": 5, "max_stock": 5},
		{"give_id": "kristall_ruestung", "give_qty": 1, "cost_id": "kristall", "cost_qty": 4, "stock": 2, "max_stock": 2},
		{"give_id": "kupferschwert", "give_qty": 1, "cost_id": "kupfer", "cost_qty": 3, "stock": 4, "max_stock": 4},
		{"give_id": "eisen_streitaxt", "give_qty": 1, "cost_id": "eisen", "cost_qty": 3, "stock": 4, "max_stock": 4},
		{"give_id": "eisenschild", "give_qty": 1, "cost_id": "eisen", "cost_qty": 3, "stock": 4, "max_stock": 4},
		{"give_id": "silberschwert", "give_qty": 1, "cost_id": "silber", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "gold_kriegshammer", "give_qty": 1, "cost_id": "gold", "cost_qty": 3, "stock": 2, "max_stock": 2},
		{"give_id": "kristallschwert", "give_qty": 1, "cost_id": "kristall", "cost_qty": 3, "stock": 2, "max_stock": 2},
		{"give_id": "umbrakitschwert", "give_qty": 1, "cost_id": "umbrakit", "cost_qty": 3, "stock": 2, "max_stock": 2},
		{"give_id": "umbrakitschild", "give_qty": 1, "cost_id": "umbrakit", "cost_qty": 3, "stock": 2, "max_stock": 2},
		{"give_id": "kleidung_lederschuerze_schmied", "give_qty": 1, "cost_id": "leder", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_helm_wache", "give_qty": 1, "cost_id": "eisen", "cost_qty": 2, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_brustpanzer_wache", "give_qty": 1, "cost_id": "eisen", "cost_qty": 3, "stock": 3, "max_stock": 3},
	],
	"metzger_verarbeitung": [
		{"give_id": "poekelfleisch", "give_qty": 2, "cost_id": "rohes_fleisch", "cost_qty": 2, "stock": 8, "max_stock": 8},
		{"give_id": "raeucherfleisch", "give_qty": 2, "cost_id": "rohes_fleisch", "cost_qty": 2, "stock": 8, "max_stock": 8},
		{"give_id": "raeucherfleisch", "give_qty": 2, "cost_id": "gefluegel", "cost_qty": 2, "stock": 6, "max_stock": 6},
		{"give_id": "poekelfleisch", "give_qty": 1, "cost_id": "rohes_fleisch", "cost_qty": 1, "stock": 10, "max_stock": 10},
	],
	"markt_a": [
		{"give_id": "wasser", "give_qty": 1, "cost_id": "holz", "cost_qty": 2, "stock": 2, "max_stock": 4, "is_water": true},
		{"give_id": "heilverband", "give_qty": 1, "cost_id": "fasern", "cost_qty": 4, "stock": 3, "max_stock": 3},
		{"give_id": "fackel", "give_qty": 2, "cost_id": "kohle", "cost_qty": 2, "stock": 4, "max_stock": 4},
		{"give_id": "beeren", "give_qty": 3, "cost_id": "holz", "cost_qty": 2, "stock": 4, "max_stock": 4},
		{"give_id": "eisen", "give_qty": 2, "cost_id": "stein", "cost_qty": 5, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_hut_stroh", "give_qty": 1, "cost_id": "fasern", "cost_qty": 4, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_hemd_bauer", "give_qty": 1, "cost_id": "wolle", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_kappe_haendler", "give_qty": 1, "cost_id": "wolle", "cost_qty": 2, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_weste_haendler", "give_qty": 1, "cost_id": "leder", "cost_qty": 2, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_guertel_taschen", "give_qty": 1, "cost_id": "leder", "cost_qty": 2, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_barett_buergermeister", "give_qty": 1, "cost_id": "wolle", "cost_qty": 4, "stock": 2, "max_stock": 2},
		{"give_id": "kleidung_mantel_festlich", "give_qty": 1, "cost_id": "wolle", "cost_qty": 5, "stock": 2, "max_stock": 2},
		{"give_id": "kleidung_amtskette_gold", "give_qty": 1, "cost_id": "gold", "cost_qty": 2, "stock": 2, "max_stock": 2},
		{"give_id": "kleidung_kappe_metzger", "give_qty": 1, "cost_id": "wolle", "cost_qty": 2, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_schuerze_metzger", "give_qty": 1, "cost_id": "wolle", "cost_qty": 3, "stock": 3, "max_stock": 3},
	],
	"markt_b": [
		{"give_id": "wasser", "give_qty": 1, "cost_id": "stein", "cost_qty": 2, "stock": 2, "max_stock": 4, "is_water": true},
		{"give_id": "gebratenes_fleisch", "give_qty": 1, "cost_id": "holz", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "heilkraeuter", "give_qty": 2, "cost_id": "fasern", "cost_qty": 3, "stock": 4, "max_stock": 4},
		{"give_id": "steinschwert", "give_qty": 1, "cost_id": "stein", "cost_qty": 4, "stock": 2, "max_stock": 2},
		{"give_id": "leder", "give_qty": 2, "cost_id": "holzbretter", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_kopftuch_baeuerin", "give_qty": 1, "cost_id": "fasern", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_bluse_schuerze", "give_qty": 1, "cost_id": "wolle", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_kappe_laterne", "give_qty": 1, "cost_id": "wolle", "cost_qty": 2, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_jacke_laterne", "give_qty": 1, "cost_id": "leder", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_schluesselbund_oelkanne", "give_qty": 1, "cost_id": "kupfer", "cost_qty": 2, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_kordelguertel", "give_qty": 1, "cost_id": "fasern", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_umhang_kurz", "give_qty": 1, "cost_id": "wolle", "cost_qty": 4, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_kutte_prediger", "give_qty": 1, "cost_id": "wolle", "cost_qty": 4, "stock": 2, "max_stock": 2},
		{"give_id": "kleidung_glaubenssymbol_buch", "give_qty": 1, "cost_id": "holzbretter", "cost_qty": 3, "stock": 2, "max_stock": 2},
	],
	"baumeister": [
		{"give_id": "holzbretter", "give_qty": 4, "cost_id": "holz", "cost_qty": 2, "stock": 6, "max_stock": 6},
		{"give_id": "stein", "give_qty": 4, "cost_id": "holz", "cost_qty": 2, "stock": 6, "max_stock": 6},
		{"give_id": "schiefer", "give_qty": 3, "cost_id": "stein", "cost_qty": 3, "stock": 5, "max_stock": 5},
		{"give_id": "eisen", "give_qty": 2, "cost_id": "kohle", "cost_qty": 3, "stock": 4, "max_stock": 4},
		{"give_id": "kleidung_kappe_baumeister", "give_qty": 1, "cost_id": "wolle", "cost_qty": 2, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_zunftweste_baumeister", "give_qty": 1, "cost_id": "leder", "cost_qty": 3, "stock": 3, "max_stock": 3},
	],
	"zauberer": [
		{"give_id": "kraeuter_sud", "give_qty": 1, "cost_id": "wasser", "cost_qty": 1, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "ausdauertrank", "give_qty": 1, "cost_id": "beeren", "cost_qty": 3, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "heiltrank", "give_qty": 1, "cost_id": "heilkraeuter", "cost_qty": 2, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "kristall_elixier", "give_qty": 1, "cost_id": "kristall", "cost_qty": 1, "stock": 1, "max_stock": 2, "is_potion": true},
		{"give_id": "wasser", "give_qty": 1, "cost_id": "blume", "cost_qty": 2, "stock": 2, "max_stock": 4, "is_water": true},
		{"give_id": "kleidung_hut_spitz_zauberer", "give_qty": 1, "cost_id": "kristall", "cost_qty": 1, "stock": 2, "max_stock": 2},
		{"give_id": "kleidung_gewand_zauberer", "give_qty": 1, "cost_id": "wolle", "cost_qty": 5, "stock": 2, "max_stock": 2},
	],
	"hexe": [
		{"give_id": "kraeuter_sud", "give_qty": 1, "cost_id": "pilz", "cost_qty": 2, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "ausdauertrank", "give_qty": 1, "cost_id": "wasser", "cost_qty": 1, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "heiltrank", "give_qty": 1, "cost_id": "beeren", "cost_qty": 4, "stock": 2, "max_stock": 3, "is_potion": true},
		{"give_id": "kristall_elixier", "give_qty": 1, "cost_id": "wasser", "cost_qty": 2, "stock": 1, "max_stock": 2, "is_potion": true},
		{"give_id": "heilkraeuter", "give_qty": 2, "cost_id": "fasern", "cost_qty": 3, "stock": 3, "max_stock": 3},
		{"give_id": "kleidung_hut_spitz_hexe", "give_qty": 1, "cost_id": "pilz", "cost_qty": 3, "stock": 2, "max_stock": 2},
		{"give_id": "kleidung_kleid_hexe", "give_qty": 1, "cost_id": "wolle", "cost_qty": 5, "stock": 2, "max_stock": 2},
		{"give_id": "kleidung_kraeutertasche", "give_qty": 1, "cost_id": "heilkraeuter", "cost_qty": 3, "stock": 3, "max_stock": 3},
	],
}

var role_id: String = "bauer"
var display_name: String = "Dorfbewohner"
var gender: String = "male"
var loaded_model_path: String = ""
var village_key: String = ""
var village_center: Vector3 = Vector3.ZERO
var home_building_id: String = ""
var bed_id: String = ""
var is_ground_guard: bool = false
var merchant_profile: String = ""
var trade_offers: Array[Dictionary] = []
var water_reserve: int = 0
var max_water_reserve: int = 4
var potions_brewed_count: int = 0
var well_refills_completed: int = 0
var trades_completed: int = 0
var is_fetching_water: bool = false
var is_sleeping: bool = false
var is_sitting: bool = false
var is_dwarf: bool = false
var is_dead: bool = false
var paused: bool = false
var max_hp: float = 10.0
var hp: float = 10.0
var waypoints: Array[Vector3] = []
var dialogue_text: String = ""
var work_pos: Vector3 = Vector3.ZERO
var work_look_pos: Vector3 = Vector3.ZERO
var work_action: String = ""
var station_door_front: Vector3 = Vector3.ZERO
var has_workstation: bool = false
var is_working: bool = false
var work_cycles_completed: int = 0
var has_bed: bool = false
var bed_pos: Vector3 = Vector3.ZERO
var bed_yaw_deg: float = 0.0
var bed_door_front: Vector3 = Vector3.ZERO
var well_pos: Vector3 = Vector3.ZERO
var well_stand_pos: Vector3 = Vector3.ZERO
var well_radius: float = 1.95

# Beschwerde-, Buergermeister-, Vermisstensuche- & Feindseligkeits-Zustand (v0.57.0 + Step 5 Physische Alarmkette)
var is_complaining: bool = false
var complaint_reason: String = ""
var _complaint_meta: Dictionary = {}
var complaints_received: Array[Dictionary] = []
var guard_state: String = "patrol" # patrol | inspect_damage | report_all_clear | search_missing | escort_home | shadow_player | hostile_combat
var high_alert_permanent: bool = false
var is_hostile_to_player: bool = false
var search_target_name: String = ""
var search_target_role: String = ""
var search_radius_chunks: int = MISSING_SEARCH_MAX_CHUNKS
var search_waypoints: Array[Vector3] = []
var _search_wp_idx: int = 0
var _search_elapsed: float = 0.0
var _search_target_ref: VillageResident = null
var _escort_guard_ref: VillageResident = null
var _mayor_ref: VillageResident = null
var _guard_attack_cd: float = 0.0
# Physische Dorf-Alarmkette & Baumeister-Reparatur (Step 5)
var mayor_alarm_state: String = "" # "" | "walking_to_guard" | "walking_to_builder"
var mayor_alarm_target: VillageResident = null
var mayor_pending_alarm: Dictionary = {}
var guard_alarm_aware: bool = false
var inspect_damage_pos: Vector3 = Vector3.ZERO
var inspect_alarm_meta: Dictionary = {}
var inspect_waypoints: Array[Vector3] = []
var _inspect_wp_idx: int = 0
var _inspect_pause_timer: float = 0.0
var inspect_rounds_completed: int = 0
var inspect_quiet_days: float = 0.0
var inspect_mayor_ref: VillageResident = null
var builder_state: String = "" # "" | "walking_to_damage" | "repairing"
var builder_repair_job: Dictionary = {}
var _builder_work_timer: float = 0.0
var repairs_completed: int = 0

var _world_structures: WorldStructures = null
var _fauna_manager: Node = null
var _chunk_manager: ChunkManager = null
var _player_ref: Node3D = null
var _model_root: Node3D = null
var _skeleton: Skeleton3D = null
var _pose_mod: SkeletonModifier3D = null
var _hand_grip_mod: HandGripModifier = null
var _anim_player: AnimationPlayer = null
var _col_shape: CollisionShape3D = null
var _head_attach: BoneAttachment3D = null
var _torso_attach: BoneAttachment3D = null
var _spine1_attach: BoneAttachment3D = null
var _hips_attach: BoneAttachment3D = null
var _right_hand_attach: BoneAttachment3D = null
var _left_hand_attach: BoneAttachment3D = null
var _hand_grip_slot: Node3D = null
var _left_grip_slot: Node3D = null
var _back_holster_slot: Node3D = null
var _back_shield_slot: Node3D = null
var _work_prop: Node3D = null
var _shield_prop: Node3D = null
var _guard_gear: Node3D = null
var _role_gear: Node3D = null
var _outfit_id: String = ""
var _body_texture_applied: String = ""
var _has_beard: bool = false
var _headwear_node: Node3D = null
var _modular_clothing_root: Node3D = null
var _clothing_slots: Dictionary = {}
var _water_bucket_prop: Node3D = null
var _tool_stowed: bool = false
var _current_anim: String = ""
var _wp_idx: int = 0
var _pause_timer: float = 0.0
var _move_speed: float = 1.35
var _target_yaw: float = 0.0
var _is_waving: bool = false
var _talk_timer: float = 0.0
var _talk_look_pos: Vector3 = Vector3.ZERO
var _dialogue_idx: int = 0
var _dialogues: Array[String] = []
var _rng_phase: float = 0.0
var _work_timer: float = 0.0
var _work_anim_phase: float = 0.0
var _returning_to_work: bool = false
var _returning_via_door: bool = false
var _leaving_station: bool = false
var _stroll_steps_left: int = 0
var _trading_paused: bool = false
var _pending_water_refill: bool = false
var _fetch_stage: int = 0
var _fetch_timer: float = 0.0
var _recipe_idx: int = 0
var _current_time_of_day: float = 7.0 / 24.0
var _sleep_via_door: bool = false
var _wake_leaving_bed: bool = false
var _base_work_duration: float = 9.0
var _sit_timer: float = 0.0
var _sit_cooldown: float = 12.0
var _target_seat: Dictionary = {}
var _walking_to_seat: bool = false
var _pending_seat_talk_partner_pos: Vector3 = Vector3.ZERO
var _pending_seat_talk_lines: Array[String] = []
var _pending_seat_sit_duration: float = 16.0
var _avoid_ray_timer: float = 0.0
var _door_check_timer: float = 0.0
var _ground_sample_xz: Vector2 = Vector2(1e9, 1e9)
var _ground_sample_y: float = 0.0
var _avoid_side_sign: float = 0.0
var _avoid_hold_timer: float = 0.0
var _stuck_timer: float = 0.0
var _stuck_check_timer: float = 0.0
var _last_progress_pos: Vector3 = Vector3.ZERO
var doors_opened_count: int = 0
var _lod_meshes: Array[MeshInstance3D] = []
var _lod_shadows_on: bool = true
var _lod_anim_active: bool = true
var _lod_tick_accum: float = 0.0
var _lod_tick_counter: int = 0
var _lod_check_timer: float = 0.0

static var _scene_cache: Dictionary = {}


static func is_village_sleep_time(time_of_day: float) -> bool:
	# 19:00-06:00 Schlafenszeit (laesst 18:00 Markt-Abbau & 18:30 Laternen-AUS sauber abschliessen!)
	var h := fposmod(time_of_day * 24.0, 24.0)
	return h >= 19.0 or h < 6.0


func set_paused(p: bool) -> void:
	paused = p
	if _anim_player != null:
		if p:
			_anim_player.pause()
		elif not _current_anim.is_empty() and not is_dead:
			_anim_player.play()


func set_trading_paused(p: bool) -> void:
	_trading_paused = p
	if p and _player_ref != null and is_instance_valid(_player_ref):
		_talk_look_pos = _player_ref.global_position
		set_tool_stowed(true)
		_play_anim("Idle")


func set_time_of_day(tod: float) -> void:
	var was_sleep := is_village_sleep_time(_current_time_of_day)
	_current_time_of_day = fposmod(tod, 1.0)
	var now_sleep := is_village_sleep_time(_current_time_of_day)
	if is_dead or role_id == "wache" or not has_bed or is_hostile_to_player:
		return
	if now_sleep and not was_sleep:
		stop_sitting()
		is_working = false
		is_fetching_water = false
		_leaving_station = false
		_returning_to_work = false
		_returning_via_door = false
		_wake_leaving_bed = false
		_sleep_via_door = (bed_door_front != Vector3.ZERO)
		set_tool_stowed(true)
		if _water_bucket_prop != null:
			_water_bucket_prop.visible = false
	elif not now_sleep and was_sleep and is_sleeping:
		_exit_sleep_pose()


static func _load_glb_scene(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		return null
	var sc := ResourceLoader.load(path) as PackedScene
	if sc != null:
		_scene_cache[path] = sc
	return sc


static func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for ch in root.get_children():
		var found := _find_anim_player(ch)
		if found != null:
			return found
	return null


static func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for ch in root.get_children():
		var found := _find_skeleton(ch)
		if found != null:
			return found
	return null


func setup(
	p_role_id: String,
	p_name: String,
	p_home_pos: Vector3,
	p_waypoints: Array,
	_p_is_dwarf: bool,
	p_biome_style: Dictionary,
	p_chunk_manager: ChunkManager,
	p_player: Node3D,
	p_village_key: String = "",
	p_custom_dialogue: String = "",
	p_work_pos: Vector3 = Vector3.ZERO,
	p_work_look_pos: Vector3 = Vector3.ZERO,
	p_work_action: String = "",
	p_extra: Dictionary = {}
) -> bool:
	var mapped_role := "handwerker" if p_role_id == "zwerg" else p_role_id
	var cfg: Dictionary = ROLE_CONFIG.get(mapped_role, ROLE_CONFIG["bauer"])
	role_id = mapped_role if ROLE_CONFIG.has(mapped_role) else "bauer"
	is_dwarf = false
	is_dead = false
	paused = false
	_trading_paused = false
	max_hp = 16.0 if role_id == "wache" else 10.0
	hp = max_hp
	village_key = p_village_key
	village_center = p_extra.get("village_center", p_home_pos) as Vector3
	home_building_id = str(p_extra.get("home_building_id", ""))
	bed_id = str(p_extra.get("bed_id", ""))
	is_ground_guard = bool(p_extra.get("is_ground_guard", false))
	display_name = p_name if (not p_name.is_empty() and p_role_id != "zwerg") else str(cfg.get("title", "Dorfbewohner"))
	gender = str(p_extra.get("gender", "female" if role_id == "hexe" else "male"))
	merchant_profile = str(p_extra.get("merchant_profile", ""))
	work_pos = p_work_pos
	work_look_pos = p_work_look_pos
	work_action = p_work_action
	station_door_front = p_extra.get("station_door_front", Vector3.ZERO) as Vector3
	has_workstation = (not work_action.is_empty() and work_pos != Vector3.ZERO)
	is_working = has_workstation
	work_cycles_completed = 0
	var stagger := int(p_extra.get("stagger_idx", 0))
	_base_work_duration = 9.0 if role_id in ["schmied", "metzger"] else (11.0 if role_id == "haendler" else 8.5)
	_work_timer = _base_work_duration if not has_workstation else (maxf(5.5, _base_work_duration - float(stagger % 2) * 4.0) if role_id == "haendler" else _base_work_duration)
	_work_anim_phase = 0.0
	_returning_to_work = false
	_returning_via_door = false
	_leaving_station = false
	_stroll_steps_left = 0
	_pending_water_refill = false
	is_fetching_water = false
	_fetch_stage = 0
	_fetch_timer = 0.0
	_recipe_idx = stagger % WIZARD_RECIPES.size()
	potions_brewed_count = 0
	well_refills_completed = 0
	trades_completed = 0

	bed_pos = p_extra.get("bed_pos", Vector3.ZERO) as Vector3
	bed_yaw_deg = float(p_extra.get("bed_yaw_deg", 0.0))
	bed_door_front = p_extra.get("bed_door_front", Vector3.ZERO) as Vector3
	has_bed = (bed_pos != Vector3.ZERO and role_id != "wache")
	well_pos = p_extra.get("well_pos", Vector3.ZERO) as Vector3
	well_stand_pos = p_extra.get("well_stand_pos", Vector3.ZERO) as Vector3
	well_radius = float(p_extra.get("well_radius", 1.95))
	var ws_obj = p_extra.get("world_structures", null)
	_world_structures = ws_obj as WorldStructures if ws_obj is WorldStructures else null
	var fm_obj = p_extra.get("fauna_manager", null)
	_fauna_manager = fm_obj as Node if fm_obj is Node else null
	_current_time_of_day = fposmod(float(p_extra.get("time_of_day", 7.0 / 24.0)), 1.0)
	is_sleeping = false
	is_sitting = false
	_walking_to_seat = false
	_target_seat.clear()
	_sleep_via_door = false
	_wake_leaving_bed = false
	is_complaining = false
	complaint_reason = ""
	_complaint_meta.clear()
	complaints_received.clear()
	guard_state = "patrol"
	high_alert_permanent = false
	is_hostile_to_player = false
	search_target_name = ""
	search_target_role = ""
	search_waypoints.clear()
	_search_wp_idx = 0
	_search_elapsed = 0.0
	_search_target_ref = null
	_escort_guard_ref = null
	_mayor_ref = null
	_guard_attack_cd = 0.0
	mayor_alarm_state = ""
	mayor_alarm_target = null
	mayor_pending_alarm.clear()
	guard_alarm_aware = false
	inspect_damage_pos = Vector3.ZERO
	inspect_alarm_meta.clear()
	inspect_waypoints.clear()
	_inspect_wp_idx = 0
	_inspect_pause_timer = 0.0
	inspect_rounds_completed = 0
	inspect_quiet_days = 0.0
	inspect_mayor_ref = null
	builder_state = ""
	builder_repair_job.clear()
	_builder_work_timer = 0.0
	repairs_completed = 0

	if role_id == "schmied" and merchant_profile.is_empty():
		merchant_profile = "schmied_ruestung"
	elif role_id == "metzger" and merchant_profile.is_empty():
		merchant_profile = "metzger_verarbeitung"
	elif role_id == "baumeister" and merchant_profile.is_empty():
		merchant_profile = "baumeister"
	trade_offers.clear()
	if not merchant_profile.is_empty() and MERCHANT_OFFER_TEMPLATES.has(merchant_profile):
		var tmpl: Array = MERCHANT_OFFER_TEMPLATES[merchant_profile]
		for off_d in tmpl:
			trade_offers.append((off_d as Dictionary).duplicate(true))

	max_water_reserve = 4
	if is_magic_caster():
		water_reserve = clampi(int(p_extra.get("initial_water", 2 if gender == "male" else 1)), 0, max_water_reserve)
	else:
		water_reserve = 0

	_dialogues.clear()
	if not p_custom_dialogue.is_empty():
		dialogue_text = p_custom_dialogue
		_dialogues.append(p_custom_dialogue)
	else:
		var dl_arr: Array = cfg.get("dialogues", [])
		for dl in dl_arr:
			_dialogues.append(str(dl))
		dialogue_text = _dialogues[0] if not _dialogues.is_empty() else str(cfg.get("dialogue", ""))
	_dialogue_idx = 0
	_talk_timer = 0.0
	_is_waving = false
	_move_speed = float(cfg.get("speed", 1.35))
	_chunk_manager = p_chunk_manager
	_player_ref = p_player
	_rng_phase = float(posmod(display_name.hash() ^ int(p_home_pos.x * 13.0), 1000)) * 0.001
	_avoid_ray_timer = _rng_phase * 0.24
	_sit_cooldown = 8.0 + _rng_phase * 14.0

	name = "Resident_%s_%s" % [role_id, village_key.replace(" ", "_")]
	collision_layer = FaunaCreature.FAUNA_COLLISION_LAYER
	collision_mask = 1
	set_meta("village_resident", self)

	_col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.72
	_col_shape.shape = cap
	_col_shape.position = Vector3(0.0, cap.height * 0.5, 0.0)
	add_child(_col_shape)

	# Weibliche Standardvorlage (ohne Bart, weibliche Proportionen) fuer Hexe & weibliche Bewohner!
	var want_female := (gender == "female" or role_id == "hexe")
	var use_glb := FALLBACK_VILLAGER_GLB
	if want_female and ResourceLoader.exists(VILLAGER_FEMALE_GLB):
		use_glb = VILLAGER_FEMALE_GLB
	elif ResourceLoader.exists(VILLAGER_GLB):
		use_glb = VILLAGER_GLB
	loaded_model_path = use_glb

	var sc := _load_glb_scene(use_glb)
	if sc == null:
		return false
	_model_root = sc.instantiate() as Node3D
	if _model_root == null:
		return false
	_model_root.name = "Model"
	if use_glb == VILLAGER_GLB or use_glb == VILLAGER_FEMALE_GLB:
		_model_root.scale = Vector3.ONE * (0.91 if want_female else 0.94)
	add_child(_model_root)
	_attach_role_props(_model_root)
	if _body_texture_applied.is_empty():
		_apply_role_tints(_model_root, cfg, p_biome_style)
	HollowMaterials.harden_node_materials(_model_root, true)
	_lod_meshes.clear()
	_collect_lod_meshes(_model_root)
	_lod_shadows_on = true
	_lod_anim_active = true

	_anim_player = _find_anim_player(_model_root)
	# Werkzeug/Waffe nur in der Hand wenn direkt arbeitend oder auf Wache, sonst ordentlich auf dem Ruecken!
	set_tool_stowed(not (is_working and work_action in ["smith", "butcher", "brew"]))
	_play_anim("Idle", true)

	waypoints.clear()
	for wp in p_waypoints:
		if wp is Vector3:
			waypoints.append(wp as Vector3)
	if waypoints.is_empty():
		waypoints.append(p_home_pos)

	var start_pos := work_pos if has_workstation else p_home_pos
	var start_y := start_pos.y if (has_workstation or (role_id == "wache" and not is_ground_guard)) else _sample_ground_y(start_pos.x, start_pos.z, start_pos.y)
	global_position = Vector3(start_pos.x, start_y, start_pos.z)
	if has_workstation and work_look_pos != Vector3.ZERO:
		var look_d := work_look_pos - global_position
		if Vector2(look_d.x, look_d.z).length_squared() > 0.01:
			_target_yaw = atan2(look_d.x, look_d.z)
			rotation.y = _target_yaw
	elif waypoints.size() > 1:
		var nxt := waypoints[1] - global_position
		_target_yaw = atan2(nxt.x, nxt.z)
		rotation.y = _target_yaw
	_pause_timer = 0.0 if has_workstation else (1.2 + _rng_phase * 2.8)
	_wp_idx = 0

	if is_village_sleep_time(_current_time_of_day) and has_bed:
		_enter_sleep_immediately()
	return true


func _make_bone_attach(skel: Skeleton3D, attach_name: String, candidates: Array[String]) -> BoneAttachment3D:
	if skel == null:
		return null
	for cand in candidates:
		if skel.find_bone(cand) >= 0:
			var ba := BoneAttachment3D.new()
			ba.name = attach_name
			ba.bone_name = cand
			skel.add_child(ba)
			return ba
	return null


func _make_mat(col: Color, rough: float = 0.82, metal: float = 0.0, emis: Color = Color.BLACK, emis_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emis_e > 0.0:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = emis_e
	return m


func _attach_role_props(model: Node3D) -> void:
	if model == null:
		return
	var wood_mat := _make_mat(Color(0.46, 0.30, 0.18), 0.86, 0.0)
	var water_mat := _make_mat(Color(0.24, 0.76, 0.98), 0.18, 0.0, Color(0.16, 0.62, 0.92), 0.6)

	_skeleton = _find_skeleton(model)
	if _skeleton != null:
		_pose_mod = NpcPoseModifierRef.new()
		_pose_mod.name = "NpcPoseModifier"
		_pose_mod.set("phase_offset", _rng_phase * TAU)
		_skeleton.add_child(_pose_mod)
		_hand_grip_mod = HandGripModifier.new()
		_hand_grip_mod.name = "HandGripModifier"
		_skeleton.add_child(_hand_grip_mod)
	_head_attach = _make_bone_attach(_skeleton, "HeadAttachment", ["mixamorig_Head", "mixamorig:Head", "Head"])
	_torso_attach = _make_bone_attach(_skeleton, "TorsoAttachment", ["mixamorig_Spine2", "mixamorig:Spine2", "Spine2"])
	_spine1_attach = _make_bone_attach(_skeleton, "Spine1Attachment", ["mixamorig_Spine1", "mixamorig:Spine1", "Spine1"])
	_hips_attach = _make_bone_attach(_skeleton, "HipsAttachment", ["mixamorig_Hips", "mixamorig:Hips", "Hips"])
	_right_hand_attach = _make_bone_attach(_skeleton, "RightHandAttachment", ["mixamorig_RightHand", "mixamorig:RightHand", "RightHand"])
	_left_hand_attach = _make_bone_attach(_skeleton, "LeftHandAttachment", ["mixamorig_LeftHand", "mixamorig:LeftHand", "LeftHand"])

	# Exakter Handgriff-Slot IN der geschlossenen Faust von mixamorig_RightHand / mixamorig_LeftHand
	# (+Y_tool tritt an Daumen/Zeigefinger aus, +Z_tool zeigt nach vorn ueber die Knoechel!)
	_hand_grip_slot = Node3D.new()
	_hand_grip_slot.name = "RightHandGripSlot"
	if _right_hand_attach != null:
		_hand_grip_slot.position = Vector3(-0.002, 0.098, 0.025)
		var ry := Vector3(0.985, 0.170, 0.020).normalized()
		var rz := Vector3(-0.170, 0.985, 0.000).normalized()
		var rx := ry.cross(rz).normalized()
		rz = rx.cross(ry).normalized()
		_hand_grip_slot.basis = Basis(rx, ry, rz).orthonormalized()
		_right_hand_attach.add_child(_hand_grip_slot)
	else:
		_hand_grip_slot.position = Vector3(0.32, 1.05, 0.24)
		model.add_child(_hand_grip_slot)

	_left_grip_slot = Node3D.new()
	_left_grip_slot.name = "LeftHandGripSlot"
	if _left_hand_attach != null:
		_left_grip_slot.position = Vector3(0.002, 0.094, 0.025)
		var ly := Vector3(-0.985, 0.170, 0.020).normalized()
		var lz := Vector3(0.170, 0.985, 0.000).normalized()
		var lx := ly.cross(lz).normalized()
		lz = lx.cross(ly).normalized()
		_left_grip_slot.basis = Basis(lx, ly, lz).orthonormalized()
		_left_hand_attach.add_child(_left_grip_slot)
	else:
		_left_grip_slot.position = Vector3(-0.32, 0.98, 0.22)
		model.add_child(_left_grip_slot)

	# Rueckentrage-Slot an mixamorig_Spine2 (-Z ist der Ruecken in Godot Y-Up!)
	_back_holster_slot = Node3D.new()
	_back_holster_slot.name = "BackHolsterSlot"
	_back_shield_slot = Node3D.new()
	_back_shield_slot.name = "BackShieldSlot"
	if _torso_attach != null:
		_back_holster_slot.position = Vector3(0.02, 0.03, -0.175)
		_back_holster_slot.rotation_degrees = Vector3(0.0, 0.0, -36.0)
		_torso_attach.add_child(_back_holster_slot)
		_back_shield_slot.position = Vector3(0.0, 0.02, -0.215)
		_back_shield_slot.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		_torso_attach.add_child(_back_shield_slot)
	else:
		_back_holster_slot.position = Vector3(0.0, 1.38, -0.18)
		_back_holster_slot.rotation_degrees = Vector3(0.0, 0.0, -36.0)
		model.add_child(_back_holster_slot)
		_back_shield_slot.position = Vector3(0.0, 1.36, -0.22)
		model.add_child(_back_shield_slot)

	# Versteckter Wassereimer direkt IN der linken Hand (nur waehrend is_fetching_water sichtbar)
	var b_grp := Node3D.new()
	b_grp.name = "WaterBucketProp"
	b_grp.position = Vector3(0.0, -0.16, 0.0)
	b_grp.visible = false
	var b_body := MeshInstance3D.new()
	var bcm := CylinderMesh.new()
	bcm.top_radius = 0.13; bcm.bottom_radius = 0.10; bcm.height = 0.22; bcm.radial_segments = 10
	b_body.mesh = bcm; b_body.material_override = wood_mat
	b_grp.add_child(b_body)
	var b_water := MeshInstance3D.new()
	var bwm := CylinderMesh.new()
	bwm.top_radius = 0.11; bwm.bottom_radius = 0.11; bwm.height = 0.03; bwm.radial_segments = 10
	b_water.mesh = bwm; b_water.position = Vector3(0.0, 0.09, 0.0); b_water.material_override = water_mat
	b_grp.add_child(b_water)
	_left_grip_slot.add_child(b_grp)
	_water_bucket_prop = b_grp

	# Einheitliche, kalibrierte Berufs-Ausstattung fuer ALLE Dorfbewohner (Etappe 4: keine Box-Platzhalter, kein weisses Einheitshemd!)
	var oid := NpcClothingCatalog.resolve_outfit_id(role_id, gender)
	apply_outfit(oid)
	_sync_npc_hand_grip(true)


func _apply_shield_prop_pose(stowed: bool) -> void:
	if _shield_prop == null or not is_instance_valid(_shield_prop):
		return
	if stowed:
		_shield_prop.position = Vector3.ZERO
		_shield_prop.rotation = Vector3.ZERO
	else:
		# Schild aufrecht (Spitze nach unten, Oberkante oben, Wappen nach aussen),
		# Griffstange (0, 0, -0.046 * 0.90) exakt im geschlossenen linken Faustkanal (0,0,0)!
		var b_sh := Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.BACK, deg_to_rad(-90.0))
		_shield_prop.basis = b_sh
		_shield_prop.position = -(b_sh * (Vector3(0.0, 0.0, -0.046) * 0.90))


func _sync_npc_hand_grip(instant: bool = false) -> void:
	if _hand_grip_mod == null or not is_instance_valid(_hand_grip_mod):
		return
	var r_hold := (not _tool_stowed) and (_work_prop != null and is_instance_valid(_work_prop) and _work_prop.visible)
	var l_shield := (not _tool_stowed) and (_shield_prop != null and is_instance_valid(_shield_prop) and _shield_prop.visible)
	var l_bucket := (_water_bucket_prop != null and is_instance_valid(_water_bucket_prop) and _water_bucket_prop.visible)
	var l_hold := l_shield or l_bucket
	if instant:
		_hand_grip_mod.set_instant_weights(r_hold, l_hold, l_shield)
	else:
		_hand_grip_mod.grip_right = r_hold
		_hand_grip_mod.grip_left = l_hold
		_hand_grip_mod.left_shield_guard = l_shield


func set_tool_stowed(stowed: bool) -> void:
	_tool_stowed = stowed
	if _work_prop != null and is_instance_valid(_work_prop):
		var want_parent: Node3D = _back_holster_slot if stowed else _hand_grip_slot
		if want_parent != null and _work_prop.get_parent() != want_parent:
			var old_p := _work_prop.get_parent()
			if old_p != null:
				old_p.remove_child(_work_prop)
			want_parent.add_child(_work_prop)
			_work_prop.position = Vector3.ZERO
			_work_prop.rotation = Vector3.ZERO
		if not stowed:
			_work_prop.visible = true
	if _shield_prop != null and is_instance_valid(_shield_prop):
		var want_sh: Node3D = _back_shield_slot if stowed else _left_grip_slot
		if want_sh != null and _shield_prop.get_parent() != want_sh:
			var old_sp := _shield_prop.get_parent()
			if old_sp != null:
				old_sp.remove_child(_shield_prop)
			want_sh.add_child(_shield_prop)
		_apply_shield_prop_pose(stowed)
	_sync_npc_hand_grip(false)


func is_tool_stowed() -> bool:
	return _tool_stowed


func has_hand_bone_attachment() -> bool:
	return _right_hand_attach != null and is_instance_valid(_right_hand_attach)


func has_back_holster() -> bool:
	return _back_holster_slot != null and is_instance_valid(_back_holster_slot)


func is_female_model() -> bool:
	return loaded_model_path == VILLAGER_FEMALE_GLB


func get_outfit_id() -> String:
	return _outfit_id


func get_applied_body_texture_path() -> String:
	return _body_texture_applied


func get_has_beard() -> bool:
	return _has_beard


func get_headwear_node() -> Node3D:
	return _headwear_node


func get_loaded_clothing_slots() -> Dictionary:
	return _clothing_slots.duplicate()


func _get_mount_parent_for_bone(bone_key: String) -> Node3D:
	match bone_key:
		"head":
			return _head_attach if (_head_attach != null and is_instance_valid(_head_attach)) else _model_root
		"spine1":
			if _spine1_attach != null and is_instance_valid(_spine1_attach):
				return _spine1_attach
			return _torso_attach if (_torso_attach != null and is_instance_valid(_torso_attach)) else _model_root
		"spine2":
			return _torso_attach if (_torso_attach != null and is_instance_valid(_torso_attach)) else _model_root
		"hips":
			if _hips_attach != null and is_instance_valid(_hips_attach):
				return _hips_attach
			return _spine1_attach if (_spine1_attach != null and is_instance_valid(_spine1_attach)) else _model_root
		_:
			return _spine1_attach if (_spine1_attach != null and is_instance_valid(_spine1_attach)) else _model_root


func _apply_profession_body_material(outfit_id: String, outfit: Dictionary) -> void:
	_body_texture_applied = ""
	if _model_root == null:
		return
	var hair_hex := str(outfit.get("haarfarbe", "#3b281b"))
	var stk: Array[Node] = [_model_root]
	while not stk.is_empty():
		var nd: Node = stk.pop_back()
		if nd is MeshInstance3D:
			var mi := nd as MeshInstance3D
			if mi.mesh != null:
				for s in mi.mesh.get_surface_count():
					var base := mi.get_active_material(s)
					var mn := base.resource_name.to_lower() if base != null else ""
					if mn.contains("femalehair") or mi.name == "Sphere" or mi.name == "FemaleLongHairMesh":
						var hmat := NpcClothingCatalog.get_hair_material(outfit_id, hair_hex)
						if hmat != null:
							mi.set_surface_override_material(s, hmat)
					elif mi.skin != null or mn.contains("material_0") or (base is StandardMaterial3D and (base as StandardMaterial3D).albedo_texture != null):
						var bmat := NpcClothingCatalog.get_body_material(outfit_id, base)
						if bmat != null:
							mi.set_surface_override_material(s, bmat)
							_body_texture_applied = NpcClothingCatalog.get_body_texture_path(outfit_id)
		for ch in nd.get_children():
			if not ch.has_meta("npc_clothing_slot"):
				stk.append(ch)


func _tint_part_meshes(root_n: Node, tint_hex: String, key_prefix: String) -> void:
	if root_n == null or tint_hex.is_empty():
		return
	var stk: Array[Node] = [root_n]
	var idx := 0
	while not stk.is_empty():
		var nd: Node = stk.pop_back()
		if nd is MeshInstance3D:
			var mi := nd as MeshInstance3D
			if mi.mesh != null:
				for s in mi.mesh.get_surface_count():
					if s == 0:
						var base := mi.get_active_material(s)
						var tmat := NpcClothingCatalog.get_tinted_part_material(base, tint_hex, "%s_%d" % [key_prefix, idx])
						mi.set_surface_override_material(s, tmat)
			idx += 1
		for ch in nd.get_children():
			stk.append(ch)


func _disable_part_shadows(root_n: Node) -> void:
	if root_n == null:
		return
	var stk: Array[Node] = [root_n]
	while not stk.is_empty():
		var nd: Node = stk.pop_back()
		if nd is MeshInstance3D:
			var mi := nd as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("_no_lod_shadow", true)
		for ch in nd.get_children():
			stk.append(ch)


func _configure_hand_tool_offset(inst: Node3D, part_path: String) -> void:
	var fn := part_path.get_file().to_lower()
	if fn.contains("schwert_"):
		inst.position = Vector3(0.0, -0.026, 0.0)
		inst.scale = Vector3.ONE * 0.92
	elif fn.contains("hammer_schmied"):
		inst.position = Vector3(0.0, 0.14, 0.0)
		inst.scale = Vector3.ONE * 0.95
	elif fn.contains("hammer_baumeister"):
		inst.position = Vector3(0.0, 0.10, 0.0)
		inst.scale = Vector3.ONE * 0.94
	elif fn.contains("beil_metzger"):
		inst.position = Vector3(0.0, 0.04, 0.0)
		inst.scale = Vector3.ONE * 0.95
	elif fn.contains("stab_"):
		inst.position = Vector3(0.0, 0.08, 0.0)
		inst.scale = Vector3.ONE * 0.95
	elif fn.contains("heugabel"):
		inst.position = Vector3(0.0, 0.08, 0.0)
		inst.scale = Vector3.ONE * 0.92
	elif fn.contains("zuendstab_laterne"):
		inst.position = Vector3(0.0, 0.10, 0.0)
		inst.scale = Vector3.ONE * 0.92
	elif fn.contains("korb_ernte"):
		inst.position = Vector3(0.0, -0.22, 0.04)
		inst.scale = Vector3.ONE * 0.85
	elif fn.contains("urkundenrolle"):
		inst.position = Vector3(0.0, 0.02, 0.0)
		inst.scale = Vector3.ONE * 0.88


## Tauscht separate GLB-Kleidungsteile & gecachte Berufs-Koerpertextur am bestehenden Rig aus (kein neues Koerper-GLB noetig!).
func apply_outfit(outfit_id: String, variant: Dictionary = {}) -> bool:
	var outfit := NpcClothingCatalog.get_outfit(outfit_id)
	if outfit.is_empty():
		return false
	_outfit_id = outfit_id
	_has_beard = (not is_female_model()) and bool(outfit.get("has_beard", false))
	if _modular_clothing_root != null and is_instance_valid(_modular_clothing_root):
		_modular_clothing_root.queue_free()
	_modular_clothing_root = Node3D.new()
	_modular_clothing_root.name = "ModularClothingRoot"
	_clothing_slots.clear()
	_headwear_node = null

	var hand_parent: Node3D = _hand_grip_slot if (_hand_grip_slot != null and is_instance_valid(_hand_grip_slot)) else _model_root
	var left_parent: Node3D = _left_grip_slot if (_left_grip_slot != null and is_instance_valid(_left_grip_slot)) else _model_root
	if _model_root == null:
		return false

	# Entferne alte modulare Slot-Knoten sowie etwaige alte Props sauber
	for leg_n in [_role_gear, _work_prop, _shield_prop, _guard_gear]:
		if leg_n != null and is_instance_valid(leg_n):
			leg_n.queue_free()
	_role_gear = null
	_work_prop = null
	_shield_prop = null
	_guard_gear = null
	for p_node in [_head_attach, _torso_attach, _spine1_attach, _hips_attach, _hand_grip_slot, _left_grip_slot, _back_holster_slot, _back_shield_slot, _model_root]:
		if p_node == null or not is_instance_valid(p_node):
			continue
		for old_n in p_node.get_children():
			if old_n.has_meta("npc_clothing_slot") or old_n.name in ["WizardBeard", "WitchBraid"]:
				old_n.queue_free()

	# 1) Berufsbezogene PBR-Koerpertextur (eliminiert weisses Einheitshemd komplett!)
	_apply_profession_body_material(outfit_id, outfit)

	var is_fem := is_female_model()
	var part_tints: Dictionary = outfit.get("part_tints", {}) as Dictionary
	var loaded_any := false

	# 2) Kalibrierte 3D-Montage fuer Kopfbedeckung & Accessoire (Torso-Kleidung liegt 100 % geskinnt & clipping-frei auf Mesh_0!)
	for slot_name in ["kopfbedeckung", "accessoire"]:
		var part_path := str(outfit.get(slot_name, ""))
		if part_path.is_empty():
			continue
		var inst := NpcClothingCatalog.load_part_instance(part_path)
		if inst == null:
			continue
		var spec := NpcClothingCatalog.get_part_mount_spec(part_path, is_fem, false)
		var target_p := _get_mount_parent_for_bone(str(spec.get("bone", "spine1")))
		inst.name = "Clothing_%s" % slot_name
		inst.set_meta("npc_clothing_slot", slot_name)
		inst.set_meta("part_path", part_path)
		inst.position = spec["pos"] as Vector3
		inst.rotation_degrees = spec["rot"] as Vector3
		inst.scale = spec["scale"] as Vector3
		if part_tints.has(slot_name):
			_tint_part_meshes(inst, str(part_tints[slot_name]), "%s_%s" % [outfit_id, slot_name])
		_disable_part_shadows(inst)
		if target_p != null:
			target_p.add_child(inst)
			_clothing_slots[slot_name] = part_path
			loaded_any = true
			if slot_name == "kopfbedeckung":
				_headwear_node = inst
			elif slot_name == "oberteil" and outfit_id == "wache":
				_guard_gear = inst

	# 3) Charakteristische Zusatzdetails: Silberbart fuer Dorfzauberer (erhaelt v0.54.2 WizardBeard), Zopf fuer Dorfhexe (WitchBraid)
	var head_p := _get_mount_parent_for_bone("head")
	if head_p != null:
		if outfit_id == "zauberer" and not is_fem:
			var beard := MeshInstance3D.new()
			beard.name = "WizardBeard"
			beard.set_meta("npc_clothing_slot", "beard")
			var b_m := CylinderMesh.new()
			b_m.top_radius = 0.062; b_m.bottom_radius = 0.016; b_m.height = 0.21; b_m.radial_segments = 10
			beard.mesh = b_m
			beard.position = Vector3(0.0, (-0.015 if _head_attach != null else 1.62), 0.118)
			beard.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
			beard.material_override = NpcClothingCatalog.get_hair_material("zauberer_beard", "#d6dae0")
			beard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			beard.set_meta("_no_lod_shadow", true)
			head_p.add_child(beard)
			_role_gear = beard
		elif outfit_id == "hexe" and is_fem:
			var braid := MeshInstance3D.new()
			braid.name = "WitchBraid"
			braid.set_meta("npc_clothing_slot", "braid")
			var brm := CylinderMesh.new()
			brm.top_radius = 0.032; brm.bottom_radius = 0.016; brm.height = 0.30; brm.radial_segments = 8
			braid.mesh = brm
			braid.position = Vector3(0.068, (-0.115 if _head_attach != null else 1.52), -0.095)
			braid.rotation_degrees = Vector3(14.0, 0.0, -8.0)
			braid.material_override = NpcClothingCatalog.get_hair_material("hexe_braid", "#2a1812")
			braid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			braid.set_meta("_no_lod_shadow", true)
			head_p.add_child(braid)
			_role_gear = braid

	# 4) Rechte-Hand-Werkzeug / Waffe (_work_prop) & Linke-Hand-Schild (_shield_prop) fuer Stow/Draw & HandGripModifier
	var w_path := str(outfit.get("werkzeug", ""))
	if not w_path.is_empty() and hand_parent != null:
		var w_inst := NpcClothingCatalog.load_part_instance(w_path)
		if w_inst != null:
			var w_pivot := Node3D.new()
			w_pivot.name = "GuardSwordProp" if outfit_id == "wache" else "Clothing_werkzeug"
			w_pivot.set_meta("npc_clothing_slot", "werkzeug")
			w_pivot.set_meta("part_path", w_path)
			_configure_hand_tool_offset(w_inst, w_path)
			_disable_part_shadows(w_inst)
			w_pivot.add_child(w_inst)
			hand_parent.add_child(w_pivot)
			_work_prop = w_pivot
			_clothing_slots["werkzeug"] = w_path
			loaded_any = true
			if bool(outfit.get("werkzeug_nur_am_arbeitsplatz", false)):
				w_pivot.visible = is_working

	var w2_path := str(outfit.get("werkzeug_zweit", ""))
	if not w2_path.is_empty() and left_parent != null:
		var s_inst := NpcClothingCatalog.load_part_instance(w2_path)
		if s_inst != null:
			var s_pivot := Node3D.new()
			s_pivot.name = "GuardShieldProp" if outfit_id == "wache" else "Clothing_werkzeug_zweit"
			s_pivot.set_meta("npc_clothing_slot", "werkzeug_zweit")
			s_pivot.set_meta("part_path", w2_path)
			s_inst.scale = Vector3.ONE * 0.90
			_disable_part_shadows(s_inst)
			s_pivot.add_child(s_inst)
			left_parent.add_child(s_pivot)
			_shield_prop = s_pivot
			_clothing_slots["werkzeug_zweit"] = w2_path
			loaded_any = true
			_apply_shield_prop_pose(_tool_stowed)

	# 5) Natuerliche Groessenvariation bezogen auf Standard-Skala (1.80 m Spieler-Referenz)
	var base_scale := 0.94 if not is_fem else 0.95
	var role_scale := float(variant.get("koerper_skala", outfit.get("koerper_skala", 1.0)))
	if _model_root != null:
		_model_root.scale = Vector3.ONE * clampf(base_scale * role_scale, 0.86, 1.04)
		_lod_meshes.clear()
		_collect_lod_meshes(_model_root)
		var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _lod_shadows_on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for mi in _lod_meshes:
			if mi != null and is_instance_valid(mi):
				if _lod_shadows_on and bool(mi.get_meta("_no_lod_shadow", false)):
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				else:
					mi.cast_shadow = mode
	_sync_npc_hand_grip(true)
	return loaded_any


func _apply_role_tints(root: Node, cfg: Dictionary, biome_style: Dictionary) -> void:
	var wall_tint: Color = biome_style.get("wall_tint", Color.WHITE)
	var b_mix := Color.WHITE.lerp(wall_tint, 0.14)
	var tunic_c: Color = (cfg.get("tunic", Color(0.75, 0.68, 0.56)) as Color) * b_mix
	var accent_c: Color = (cfg.get("accent", Color(0.62, 0.28, 0.20)) as Color)
	var hair_c: Color = (cfg.get("hair", Color(0.36, 0.24, 0.14)) as Color)
	var skin_c: Color = (cfg.get("skin", Color(0.88, 0.72, 0.58)) as Color)
	var v_shift := (_rng_phase - 0.5) * 0.08
	tunic_c = Color(clampf(tunic_c.r + v_shift, 0.12, 0.98), clampf(tunic_c.g + v_shift * 0.6, 0.12, 0.98), clampf(tunic_c.b - v_shift * 0.4, 0.12, 0.98))
	_tint_node_mats(root, tunic_c, accent_c, hair_c, skin_c)


func _tint_node_mats(node: Node, tunic_c: Color, accent_c: Color, hair_c: Color, skin_c: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var base := mi.get_active_material(s)
				if base is StandardMaterial3D:
					var mn := (base as StandardMaterial3D).resource_name.to_lower()
					var dup: StandardMaterial3D = null
					if mn.contains("villager_female_hair"):
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = hair_c
					elif mn.contains("villager_tunic"):
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = tunic_c
					elif mn.contains("villager_accent"):
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = accent_c
					elif mn.contains("villager_hair"):
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = hair_c
					elif mn.contains("villager_skin"):
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = skin_c
					elif (base as StandardMaterial3D).albedo_texture != null and role_id != "bauer":
						dup = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = Color.WHITE.lerp(tunic_c, 0.34)
					if dup != null:
						mi.set_surface_override_material(s, dup)
	for ch in node.get_children():
		_tint_node_mats(ch, tunic_c, accent_c, hair_c, skin_c)


func _collect_lod_meshes(node: Node) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		# Eingebaute GLB-Meshopt-LODs (bis zu 5 Stufen) freigeben statt mit lod_bias=4 zu blockieren
		mi.lod_bias = 1.0
		mi.visibility_range_end = 112.0
		mi.visibility_range_end_margin = 16.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		# Nur der Hauptkoerper (Skinned Mesh) wirft Schatten; kleine Accessoires/Kleidungsteile sparen 70 % Shadow-Draws
		if mi.skin == null and not _lod_meshes.is_empty():
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("_no_lod_shadow", true)
		_lod_meshes.append(mi)
	for ch in node.get_children():
		_collect_lod_meshes(ch)


func _set_lod_shadows(enabled: bool) -> void:
	if _lod_shadows_on == enabled:
		return
	_lod_shadows_on = enabled
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mi in _lod_meshes:
		if mi != null and is_instance_valid(mi):
			if enabled and bool(mi.get_meta("_no_lod_shadow", false)):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mi.cast_shadow = mode


func _update_distance_lod(dist_sq: float) -> void:
	if _lod_shadows_on and dist_sq > 324.0: # > 18 m
		_set_lod_shadows(false)
	elif not _lod_shadows_on and dist_sq < 256.0: # < 16 m
		_set_lod_shadows(true)
	if _anim_player != null and is_instance_valid(_anim_player):
		if _lod_anim_active and dist_sq > 3364.0: # > 58 m
			_lod_anim_active = false
			_anim_player.active = false
		elif not _lod_anim_active and dist_sq < 2916.0: # < 54 m
			_lod_anim_active = true
			_anim_player.active = true
	if _pose_mod != null and is_instance_valid(_pose_mod):
		var want_pose := _lod_anim_active and (dist_sq < 1764.0) # Prozedurale Pose nur < 42 m aktiv
		if _pose_mod.active != want_pose:
			_pose_mod.active = want_pose
	if _hand_grip_mod != null and is_instance_valid(_hand_grip_mod):
		var want_grip := _lod_anim_active and (dist_sq < 324.0) # Finger-Modifier nur < 18 m aktiv
		if _hand_grip_mod.active != want_grip:
			_hand_grip_mod.active = want_grip


func get_lod_state() -> Dictionary:
	return {
		"shadows_on": _lod_shadows_on,
		"anim_active": _lod_anim_active,
		"mesh_count": _lod_meshes.size(),
	}


func _sample_ground_y(wx: float, wz: float, fallback_y: float) -> float:
	if _chunk_manager != null and _chunk_manager.generator != null:
		var gy := _chunk_manager.get_surface_height_world(wx, wz)
		if gy >= float(TerrainGenerator.SEA_LEVEL) - 0.15:
			return gy
		if fallback_y >= float(TerrainGenerator.SEA_LEVEL) + 0.2:
			return fallback_y
	return fallback_y


func _play_anim(anim_name: String, force: bool = false) -> void:
	if _anim_player == null:
		return
	if not force and _current_anim == anim_name:
		return
	var target := anim_name
	if not _anim_player.has_animation(target):
		var alias_map := {
			"Walk": "Walk_Run",
			"Run": "Run",
			"Work": "Axtschwung",
			"Guard": "Schildblock",
			"Attack": "Schwertschwung",
			"Sit": "Sitzen",
			"Wave": "Gruessen",
			"Greet": "Gruessen",
			"Talk": "Reden",
			"Carry": "Tragen",
			"Lantern": "Laterne_Bedienen",
		}
		if alias_map.has(anim_name) and _anim_player.has_animation(str(alias_map[anim_name])):
			target = str(alias_map[anim_name])
		else:
			var found := ""
			for a_name in _anim_player.get_animation_list():
				if str(a_name).to_lower().begins_with(anim_name.to_lower()):
					found = str(a_name)
					break
			if found.is_empty():
				return
			target = found
	var anim_res := _anim_player.get_animation(target)
	if anim_res != null:
		anim_res.loop_mode = Animation.LOOP_LINEAR
	_anim_player.play(target, 0.20)
	_current_anim = anim_name
	_sync_pose_mode(anim_name)


func _sync_pose_mode(anim_name: String) -> void:
	if _pose_mod == null or not is_instance_valid(_pose_mod):
		return
	if is_sleeping or is_dead:
		_pose_mod.set("pose_mode", "passthrough")
		return
	match anim_name:
		"Sit", "Sitzen":
			_pose_mod.set("pose_mode", "sit")
		"Wave", "Greet", "Gruessen":
			_pose_mod.set("pose_mode", "greet")
		"Walk", "Walk_Run", "Run":
			_pose_mod.set("pose_mode", "calm_walk")
		"Idle", "Talk", "Reden":
			_pose_mod.set("pose_mode", "calm_idle")
		_:
			_pose_mod.set("pose_mode", "passthrough")


func get_current_anim_name() -> String:
	return _current_anim


func is_interactable_npc() -> bool:
	return not is_dead


func is_magic_caster() -> bool:
	return role_id == "zauberer" or role_id == "hexe"


func get_magic_profession() -> String:
	return "zauberer" if is_magic_caster() else ""


func is_trader() -> bool:
	return (not is_dead) and (not is_hostile_to_player) and (not trade_offers.is_empty())


func is_at_workstation() -> bool:
	if not has_workstation:
		return false
	return is_working or global_position.distance_to(work_pos) <= 2.4


func get_water_offer_index() -> int:
	for i in trade_offers.size():
		if bool(trade_offers[i].get("is_water", false)):
			return i
	return -1


func get_water_stock() -> int:
	if is_magic_caster():
		return water_reserve
	var wi := get_water_offer_index()
	if wi >= 0:
		return int(trade_offers[wi].get("stock", 0))
	return 0


func get_max_water_stock() -> int:
	if is_magic_caster():
		return max_water_reserve
	var wi := get_water_offer_index()
	if wi >= 0:
		return int(trade_offers[wi].get("max_stock", 4))
	return 0


func next_recipe_water_cost() -> int:
	var rec: Dictionary = WIZARD_RECIPES[_recipe_idx % WIZARD_RECIPES.size()]
	return int(rec.get("water_cost", 1))


func needs_water_refill() -> bool:
	if well_stand_pos == Vector3.ZERO or is_dead or is_sleeping or is_hostile_to_player:
		return false
	if role_id == "haendler":
		var wi := get_water_offer_index()
		return wi >= 0 and int(trade_offers[wi].get("stock", 0)) <= 0
	if is_magic_caster():
		return water_reserve < next_recipe_water_cost()
	return false


func can_trade_now() -> Dictionary:
	if is_dead:
		return {"ok": false, "reason": ""}
	if is_hostile_to_player:
		return {"ok": false, "reason": "%s: „Du hast unsere Dorfwache getötet! Dieses Dorf handelt nicht mehr mit dir!“" % display_name}
	if is_sleeping:
		return {"ok": false, "reason": "%s (schläft): „Es ist schon Dämmerung — komm morgen früh ab 06:00 Uhr wieder vorbei.“" % display_name}
	if is_fetching_water:
		return {"ok": false, "reason": "%s: „Mein Wasservorrat ist leer — ich hole gerade frisches Wasser am Dorfbrunnen!“" % display_name}
	if role_id == "haendler" and not is_at_workstation():
		stop_sitting()
		_returning_to_work = true
		_returning_via_door = false
		_pause_timer = 0.0
		return {"ok": false, "reason": "%s: „Ich mache gerade eine kurze Runde — komm gleich mit zu meinem Marktstand, dort können wir handeln!“" % display_name}
	return {"ok": true, "reason": ""}


func execute_trade(offer_idx: int, inv: PlayerInventory) -> Dictionary:
	var chk := can_trade_now()
	if not bool(chk.get("ok", false)):
		return {"ok": false, "message": str(chk.get("reason", "Handel derzeit nicht möglich.")), "water_depleted": false}
	if inv == null or offer_idx < 0 or offer_idx >= trade_offers.size():
		return {"ok": false, "message": "Ungültiges Angebot.", "water_depleted": false}
	var off: Dictionary = trade_offers[offer_idx]
	var stock := int(off.get("stock", 0))
	if stock <= 0:
		return {"ok": false, "message": "Dieser Posten ist derzeit ausverkauft.", "water_depleted": false}
	var give_id := str(off["give_id"])
	var give_qty := int(off["give_qty"])
	var cost_id := str(off["cost_id"])
	var cost_qty := int(off["cost_qty"])
	if not inv.has_item(cost_id, cost_qty):
		return {"ok": false, "message": "Es fehlen %d× %s." % [cost_qty, ItemCatalog.get_item_name(cost_id)], "water_depleted": false}
	inv.remove_item(cost_id, cost_qty)
	var added := inv.add_item(give_id, give_qty)
	if added <= 0:
		inv.add_item(cost_id, cost_qty)
		return {"ok": false, "message": "Dein Inventar ist voll.", "water_depleted": false}
	off["stock"] = stock - 1
	trades_completed += 1
	if role_id == "schmied" and ItemCatalog.is_armor(give_id):
		if inv.has_method("equip_armor") and ItemCatalog.get_armor_reduction(give_id) > inv.get_armor_damage_reduction():
			inv.equip_armor(give_id)
		var sm_f := get_node_or_null("/root/SoundManager") if is_inside_tree() else null
		if sm_f != null and sm_f.has_method("play_harvest_sound"):
			sm_f.play_harvest_sound("ore", true, global_position)
	if is_magic_caster() and cost_id == "wasser":
		water_reserve = mini(max_water_reserve, water_reserve + cost_qty)
	var water_depleted := false
	if bool(off.get("is_water", false)) and int(off["stock"]) <= 0:
		_pending_water_refill = true
		water_depleted = true
	var msg := "Getauscht: +%d× %s gegen %d× %s." % [added, ItemCatalog.get_item_name(give_id), cost_qty, ItemCatalog.get_item_name(cost_id)]
	if water_depleted:
		msg += " (Wasservorrat leer — holt gleich am Dorfbrunnen nach!)"
	return {"ok": true, "message": msg, "water_depleted": water_depleted, "give_id": give_id, "give_qty": added}


# --- Autonomes Hinsetzen auf Dorf-, Kirchenbank, Stuhl oder Hocker (kein Brunnenrand!) ---
func start_sitting_on_seat(seat: Dictionary) -> void:
	if seat.is_empty() or is_dead or is_sleeping:
		return
	if str(seat.get("seat_type", "")) == "well_rim":
		_walking_to_seat = false
		_target_seat.clear()
		_pending_seat_talk_lines.clear()
		return
	if _world_structures != null and is_instance_valid(_world_structures):
		if not _world_structures.claim_seat(seat, display_name):
			_walking_to_seat = false
			_target_seat.clear()
			_pending_seat_talk_lines.clear()
			return
	var sp: Vector3 = seat.get("pos", Vector3.ZERO) as Vector3
	var syaw := float(seat.get("yaw_deg", 0.0))
	# PlayerController nutzt -Z als Vorwaertsrichtung, Mixamo-VillageResident nutzt +Z -> +180 Grad drehen!
	var face_rad := deg_to_rad(syaw + 180.0)
	var fwd := Vector3(sin(face_rad), 0.0, cos(face_rad))
	is_sitting = true
	_walking_to_seat = false
	_target_seat = seat
	_sit_timer = _pending_seat_sit_duration if not _pending_seat_talk_lines.is_empty() else (10.0 + _rng_phase * 8.0)
	is_working = false
	# Kalibrierte Sitzposition fuer prozedurale Sit-Pose: Gesaess sauber auf Bankflaeche, Fuesse zum Boden
	global_position = Vector3(sp.x + fwd.x * 0.14, sp.y - 0.34, sp.z + fwd.z * 0.14)
	rotation.y = face_rad
	set_tool_stowed(true)
	_play_anim("Sit", true)
	if not _pending_seat_talk_lines.is_empty():
		var talk_lines := _pending_seat_talk_lines.duplicate()
		var partner_p := _pending_seat_talk_partner_pos
		_pending_seat_talk_lines.clear()
		_pending_seat_talk_partner_pos = Vector3.ZERO
		start_group_talk(partner_p, talk_lines, _sit_timer)


func assign_paired_bench_seat(seat: Dictionary, partner_pos: Vector3, talk_lines: Array[String], sit_duration: float = 16.0) -> bool:
	if seat.is_empty() or is_dead or is_sleeping or is_hostile_to_player or _trading_paused or is_complaining:
		return false
	if str(seat.get("seat_type", "")) == "well_rim":
		return false
	if role_id == "wache" or _lantern_round_active or _market_task != "" or is_fetching_water:
		return false
	if is_sitting or _walking_to_seat:
		return false
	_target_seat = seat
	_walking_to_seat = true
	is_working = false
	_leaving_station = false
	_returning_to_work = false
	_pending_seat_talk_partner_pos = partner_pos
	_pending_seat_talk_lines = talk_lines.duplicate()
	_pending_seat_sit_duration = maxf(8.0, sit_duration)
	set_tool_stowed(true)
	return true


func stop_sitting() -> void:
	if not is_sitting and not _walking_to_seat:
		return
	var was_sitting := is_sitting
	if not _target_seat.is_empty() and _world_structures != null and is_instance_valid(_world_structures):
		_world_structures.release_seat(_target_seat, display_name)
	is_sitting = false
	_walking_to_seat = false
	_target_seat.clear()
	_pending_seat_talk_lines.clear()
	_pending_seat_talk_partner_pos = Vector3.ZERO
	_sit_timer = 0.0
	_sit_cooldown = 45.0 + _rng_phase * 25.0
	if was_sitting:
		var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		var sx := global_position.x + fwd.x * 0.38
		var sz := global_position.z + fwd.z * 0.38
		var sy := _sample_ground_y(sx, sz, global_position.y)
		global_position = Vector3(sx, sy, sz)
	_play_anim("Idle", true)


# --- Lesbare 3D-Sprechblasen, Begruessungen (25s Cooldown) & Gruppengespraeche ---
var _speech_bubble: Label3D = null
var _speech_timer: float = 0.0
var _greet_cooldown: float = 0.0
var _group_talk_lines: Array[String] = []
var _group_talk_idx: int = 0
var _group_talk_line_timer: float = 0.0
var is_in_group_talk: bool = false


func _ensure_speech_bubble() -> Label3D:
	if _speech_bubble != null and is_instance_valid(_speech_bubble):
		return _speech_bubble
	var lbl := Label3D.new()
	lbl.name = "SpeechBubble3D"
	lbl.position = Vector3(0.0, 2.22, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.fixed_size = false
	lbl.pixel_size = 0.0042
	lbl.font_size = 34
	lbl.outline_size = 10
	lbl.modulate = Color(0.902, 0.957, 1.0, 1.0) # Ice Blue #E6F4FF
	lbl.outline_modulate = Color(0.043, 0.145, 0.271, 0.96) # Deep Navy #0B2545
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.width = 460.0
	lbl.visible = false
	add_child(lbl)
	_speech_bubble = lbl
	return lbl


func show_speech_bubble(text: String, duration: float = 3.8) -> void:
	var clean := text.strip_edges()
	if clean == "" or is_dead:
		return
	var lbl := _ensure_speech_bubble()
	lbl.text = clean
	lbl.visible = true
	_speech_timer = maxf(1.0, duration)


func clear_speech_bubble() -> void:
	if _speech_bubble != null and is_instance_valid(_speech_bubble):
		_speech_bubble.visible = false
		_speech_bubble.text = ""
	_speech_timer = 0.0


func can_greet() -> bool:
	return (not is_dead) and (not is_sleeping) and (not is_hostile_to_player) and _greet_cooldown <= 0.0


func greet_target(target_pos: Vector3, text: String) -> bool:
	if not can_greet():
		return false
	_greet_cooldown = 25.0
	var to_t := target_pos - global_position
	if Vector2(to_t.x, to_t.z).length_squared() > 0.04:
		_target_yaw = atan2(to_t.x, to_t.z)
		rotation.y = _target_yaw
	_is_waving = true
	_play_anim("Gruessen", true)
	show_speech_bubble(text, 3.6)
	return true


func start_group_talk(partner_pos: Vector3, lines: Array[String], duration: float = 10.0) -> void:
	if is_dead or is_sleeping or is_hostile_to_player or lines.is_empty():
		return
	is_in_group_talk = true
	_group_talk_lines = lines.duplicate()
	_group_talk_idx = 0
	_group_talk_line_timer = 3.6
	_talk_look_pos = partner_pos
	_talk_timer = maxf(3.6, duration)
	var to_t := partner_pos - global_position
	if Vector2(to_t.x, to_t.z).length_squared() > 0.04:
		var raw_yaw := atan2(to_t.x, to_t.z)
		if is_sitting:
			var diff_ang := wrapf(raw_yaw - rotation.y, -PI, PI)
			rotation.y += clampf(diff_ang, -0.24, 0.24)
			_target_yaw = rotation.y
		else:
			_target_yaw = raw_yaw
			rotation.y = _target_yaw
	if not is_sitting:
		_play_anim("Reden", true)
	show_speech_bubble(_group_talk_lines[0], 3.5)


func _tick_speech_and_social(delta: float) -> void:
	if _greet_cooldown > 0.0:
		_greet_cooldown = maxf(0.0, _greet_cooldown - delta)
	if _speech_timer > 0.0:
		_speech_timer -= delta
		if _speech_timer <= 0.0:
			clear_speech_bubble()
	if is_in_group_talk:
		_group_talk_line_timer -= delta
		if _talk_timer <= 0.0:
			is_in_group_talk = false
			_group_talk_lines.clear()
		elif _group_talk_line_timer <= 0.0 and _group_talk_lines.size() > 1:
			_group_talk_idx = (_group_talk_idx + 1) % _group_talk_lines.size()
			_group_talk_line_timer = 3.6
			show_speech_bubble(_group_talk_lines[_group_talk_idx], 3.5)


# --- Beschwerde-System & Physische Dorf-Alarmkette (Step 5: KEIN Funk-Alarm!) ---
func report_property_complaint(reason: String, mayor: VillageResident, meta: Dictionary = {}) -> void:
	if is_dead or role_id == "buergermeister" or role_id == "wache":
		return
	stop_sitting()
	if is_sleeping:
		_exit_sleep_pose()
	is_working = false
	is_complaining = true
	complaint_reason = reason
	_complaint_meta = meta.duplicate(true)
	_mayor_ref = mayor
	set_tool_stowed(true)
	show_speech_bubble("Schaden am Haus! Ich renne zum Bürgermeister!", 4.6)
	if mayor == null or not is_instance_valid(mayor):
		is_complaining = false


func receive_complaint(reporter: VillageResident, reason: String, meta: Dictionary = {}) -> void:
	if role_id != "buergermeister" or is_dead:
		return
	var r_name := reporter.display_name if (reporter != null and is_instance_valid(reporter)) else "Dorfbewohner"
	var entry := {
		"reporter": r_name,
		"role_id": reporter.role_id if (reporter != null and is_instance_valid(reporter)) else "",
		"reason": reason,
		"time": Time.get_ticks_msec(),
	}
	complaints_received.append(entry)
	var msg := "Bürgermeister: „%s hat Beschwerde eingereicht (%s) — ich alarmiere sofort persönlich unsere Wache!“" % [r_name, reason]
	dialogue_text = msg
	show_speech_bubble("Verstanden! Ich laufe sofort persönlich zur Wache!", 4.5)
	village_alert_message.emit(msg)
	if _fauna_manager != null and _fauna_manager.has_method("on_mayor_received_complaint"):
		_fauna_manager.on_mayor_received_complaint(village_key, self, reporter, reason, meta)


func begin_physical_alert_to_guard(guard: VillageResident, alarm_data: Dictionary) -> bool:
	if role_id != "buergermeister" or is_dead or guard == null or not is_instance_valid(guard) or guard.is_dead:
		return false
	stop_sitting()
	if is_sleeping:
		_exit_sleep_pose()
	is_working = false
	_leaving_station = false
	_returning_to_work = false
	mayor_alarm_state = "walking_to_guard"
	mayor_alarm_target = guard
	mayor_pending_alarm = alarm_data.duplicate(true)
	set_tool_stowed(true)
	show_speech_bubble("Ich muss persönlich zur Dorfwache!", 4.2)
	return true


func receive_all_clear_from_guard(guard: VillageResident, alarm_data: Dictionary) -> void:
	if role_id != "buergermeister" or is_dead:
		return
	var g_name := guard.display_name if (guard != null and is_instance_valid(guard)) else "Dorfwache"
	dialogue_text = "Bürgermeister: „%s meldet Entwarnung nach einem ruhigen Tag — ich beauftrage sofort den Baumeister!“" % g_name
	show_speech_bubble("Entwarnung! Ich hole jetzt den Baumeister!", 4.4)
	village_alert_message.emit(dialogue_text)
	if _fauna_manager != null and _fauna_manager.has_method("on_guard_reported_all_clear"):
		_fauna_manager.on_guard_reported_all_clear(village_key, self, guard, alarm_data)


func begin_physical_commission_builder(builder: VillageResident, alarm_data: Dictionary) -> bool:
	if role_id != "buergermeister" or is_dead or builder == null or not is_instance_valid(builder) or builder.is_dead:
		return false
	stop_sitting()
	if is_sleeping:
		_exit_sleep_pose()
	is_working = false
	_leaving_station = false
	_returning_to_work = false
	mayor_alarm_state = "walking_to_builder"
	mayor_alarm_target = builder
	mayor_pending_alarm = alarm_data.duplicate(true)
	set_tool_stowed(true)
	show_speech_bubble("Baumeister, wir brauchen deine Reparatur!", 4.2)
	return true


func receive_physical_alarm_from_mayor(mayor: VillageResident, alarm_data: Dictionary) -> bool:
	if role_id != "wache" or is_dead or is_hostile_to_player:
		return false
	if guard_state in ["search_missing", "escort_home", "shadow_player", "hostile_combat"]:
		return false
	stop_sitting()
	guard_alarm_aware = true
	guard_state = "inspect_damage"
	inspect_mayor_ref = mayor
	inspect_alarm_meta = alarm_data.duplicate(true)
	var dpos: Vector3 = alarm_data.get("damage_pos", village_center) as Vector3
	if dpos == Vector3.ZERO:
		dpos = village_center
	inspect_damage_pos = dpos
	inspect_rounds_completed = 0
	inspect_quiet_days = 0.0
	_inspect_wp_idx = 0
	_inspect_pause_timer = 0.0
	inspect_waypoints.clear()
	var ring_r := 3.4
	var b_aabbs: Array[AABB] = []
	if _world_structures != null and is_instance_valid(_world_structures) and _world_structures.has_method("get_building_aabbs_near"):
		b_aabbs = _world_structures.get_building_aabbs_near(dpos, 16.0)
	for k in 4:
		var ang := float(k) * (TAU * 0.25) + 0.35
		var wx := dpos.x + cos(ang) * ring_r
		var wz := dpos.z + sin(ang) * ring_r
		for ab in b_aabbs:
			var pad_ab := 1.25
			if wx > ab.position.x - pad_ab and wx < ab.end.x + pad_ab and wz > ab.position.z - pad_ab and wz < ab.end.z + pad_ab:
				var cx := (ab.position.x + ab.end.x) * 0.5
				var cz := (ab.position.z + ab.end.z) * 0.5
				var out_v := Vector2(wx - cx, wz - cz)
				if out_v.length_squared() < 0.01:
					out_v = Vector2(cos(ang), sin(ang))
				out_v = out_v.normalized()
				var ext_r := maxf(ab.size.x, ab.size.z) * 0.5 + 1.65
				wx = cx + out_v.x * ext_r
				wz = cz + out_v.y * ext_r
		var wy := _sample_ground_y(wx, wz, dpos.y)
		inspect_waypoints.append(Vector3(wx, wy, wz))
	set_tool_stowed(false)
	var plbl := str(alarm_data.get("part_label", "Gebäude"))
	dialogue_text = "%s: „Verstanden, Bürgermeister! Ich kontrolliere das beschädigte Haus (%s) gründlich rundum.“" % [display_name, plbl]
	show_speech_bubble("Verstanden! Ich rücke zur Hauskontrolle aus!", 4.5)
	village_alert_message.emit(dialogue_text)
	if _fauna_manager != null and _fauna_manager.has_method("on_guard_alerted_by_mayor"):
		_fauna_manager.on_guard_alerted_by_mayor(village_key, self, inspect_alarm_meta)
	return true


func reset_inspect_quiet_timer(new_damage_pos: Vector3 = Vector3.ZERO) -> void:
	if role_id != "wache" or guard_state != "inspect_damage":
		return
	inspect_quiet_days = 0.0
	if new_damage_pos != Vector3.ZERO:
		inspect_damage_pos = new_damage_pos
	show_speech_bubble("Erneuter Schaden bemerkt — Wachzeit startet neu!", 4.0)


func assign_repair_job(alarm_data: Dictionary, mayor: VillageResident = null) -> bool:
	if role_id != "baumeister" or is_dead or is_hostile_to_player:
		return false
	stop_sitting()
	if is_sleeping:
		_exit_sleep_pose()
	is_working = false
	_leaving_station = false
	_returning_to_work = false
	builder_state = "walking_to_damage"
	builder_repair_job = alarm_data.duplicate(true)
	if mayor != null and is_instance_valid(mayor):
		_mayor_ref = mayor
	_builder_work_timer = 0.0
	set_tool_stowed(true)
	var plbl := str(alarm_data.get("part_label", "Gebäude"))
	dialogue_text = "%s: „Auftrag erhalten! Ich rücke mit Hammer und Kelle aus und repariere %s.“" % [display_name, plbl]
	show_speech_bubble("Wird erledigt! Ich gehe sofort zur Baustelle!", 4.5)
	village_alert_message.emit(dialogue_text)
	if _fauna_manager != null and _fauna_manager.has_method("on_baumeister_commissioned"):
		_fauna_manager.on_baumeister_commissioned(village_key, self, builder_repair_job)
	return true


# --- Wachen-KI: 50-Chunk-Suche, Eskorte, Dauer-Alarm-Beschattung & Dorf-Feindseligkeit ---
func dispatch_missing_search(missing_name: String, missing_role: String, center_pos: Vector3, live_target: VillageResident = null, radius_chunks: int = MISSING_SEARCH_MAX_CHUNKS) -> void:
	if role_id != "wache" or is_dead or is_hostile_to_player:
		return
	stop_sitting()
	guard_state = "search_missing"
	search_target_name = missing_name
	search_target_role = missing_role
	search_radius_chunks = clampi(radius_chunks, 1, MISSING_SEARCH_MAX_CHUNKS)
	_search_target_ref = live_target
	_search_elapsed = 0.0
	_search_wp_idx = 0
	set_tool_stowed(false) # Waffe & Schild ziehen!
	search_waypoints.clear()
	var max_m := float(search_radius_chunks) * 16.0
	# Suchspirale bis zu 50 Chunks (800 m) um das Dorfzentrum
	for ring_frac in [0.06, 0.18, 0.42, 0.72, 1.0]:
		var r_m := maxf(20.0, max_m * float(ring_frac))
		for si in 4:
			var ang := float(si) * (TAU * 0.25) + float(ring_frac) * 1.4
			var sx := center_pos.x + cos(ang) * r_m
			var sz := center_pos.z + sin(ang) * r_m
			var sy := _sample_ground_y(sx, sz, center_pos.y)
			search_waypoints.append(Vector3(sx, sy, sz))
	var msg := "%s: „Suche nach %s im Umkreis von %d Chunks gestartet!“" % [display_name, missing_name, search_radius_chunks]
	dialogue_text = msg
	village_alert_message.emit(msg)


func evaluate_missing_search_result(found_resident: VillageResident = null) -> String:
	if role_id != "wache" or is_dead:
		return guard_state
	var max_m := float(search_radius_chunks) * 16.0
	var cand: VillageResident = found_resident if (found_resident != null and is_instance_valid(found_resident)) else _search_target_ref
	if cand != null and is_instance_valid(cand) and not cand.is_dead and cand.global_position.distance_to(village_center) <= max_m:
		guard_state = "escort_home"
		_search_target_ref = cand
		cand.start_escort_by_guard(self)
		var msg_f := "%s: „%s gefunden — begleite ihn sicher zurück ins Dorf!“" % [display_name, cand.display_name]
		dialogue_text = msg_f
		village_alert_message.emit(msg_f)
		return guard_state
	# Nicht gefunden -> dauerhafte Alarmbereitschaft & Beschattung des Spielers (greift nicht sofort an!)
	enter_permanent_high_alert_shadow()
	return guard_state


func enter_permanent_high_alert_shadow() -> void:
	if role_id != "wache" or is_dead:
		return
	guard_state = "shadow_player"
	high_alert_permanent = true
	_search_target_ref = null
	set_tool_stowed(false)
	var msg := "%s (Alarmbereitschaft): „%s bleibt vermisst — ich behalte dich ab sofort genau im Auge!“" % [display_name, search_target_name if not search_target_name.is_empty() else "Ein Dorfbewohner"]
	dialogue_text = msg
	village_alert_message.emit(msg)


func start_escort_by_guard(guard: VillageResident) -> void:
	if is_dead:
		return
	stop_sitting()
	if is_sleeping:
		_exit_sleep_pose()
	_escort_guard_ref = guard
	is_working = false
	set_tool_stowed(true)


func set_village_hostile(hostile: bool) -> void:
	is_hostile_to_player = hostile
	if hostile:
		stop_sitting()
		if is_sleeping:
			_exit_sleep_pose()
		is_working = false
		is_fetching_water = false
		_trading_paused = false
		set_tool_stowed(false)
		if role_id == "wache":
			guard_state = "hostile_combat"
			high_alert_permanent = true
			dialogue_text = "%s: „Für den Mord an unserer Wache wirst du büßen!“" % display_name
		else:
			dialogue_text = "%s: „Das ganze Dorf steht gegen dich — du hast eine Wache getötet!“" % display_name


func _start_fetch_water() -> void:
	if is_fetching_water or is_dead or is_sleeping or is_hostile_to_player or well_stand_pos == Vector3.ZERO:
		return
	stop_sitting()
	is_fetching_water = true
	is_working = false
	_leaving_station = false
	_returning_to_work = false
	_returning_via_door = false
	_wake_leaving_bed = false
	set_tool_stowed(true)
	if station_door_front != Vector3.ZERO and has_workstation and global_position.distance_to(work_pos) <= 3.0 and global_position.distance_to(station_door_front) > 0.85:
		_fetch_stage = 0
	else:
		_fetch_stage = 1
	if _water_bucket_prop != null and is_instance_valid(_water_bucket_prop):
		_water_bucket_prop.visible = true


func trigger_pending_water_refill_if_needed() -> bool:
	if (_pending_water_refill or needs_water_refill()) and not is_fetching_water and not is_sleeping and not is_dead and not _trading_paused and not is_hostile_to_player:
		_start_fetch_water()
		return is_fetching_water
	return false


func get_target_hud_text() -> String:
	if is_dead:
		return ""
	if is_hostile_to_player:
		return "[Feindselig] %s" % display_name
	if role_id == "wache" and guard_state == "shadow_player":
		return "[Alarm] %s (beobachtet dich) · [E] Sprechen" % display_name
	if role_id == "wache" and guard_state == "inspect_damage":
		return "[Sonderpatrouille] %s (kontrolliert beschädigtes Haus) · [E] Sprechen" % display_name
	if role_id == "wache" and guard_state == "report_all_clear":
		return "%s (meldet Entwarnung beim Bürgermeister) · [E] Sprechen" % display_name
	if role_id == "wache" and guard_state == "search_missing":
		return "%s (sucht %s) · [E] Sprechen" % [display_name, search_target_name]
	if role_id == "buergermeister" and mayor_alarm_state == "walking_to_guard":
		return "%s (alarmiert die Wache persönlich) · [E] Sprechen" % display_name
	if role_id == "buergermeister" and mayor_alarm_state == "walking_to_builder":
		return "%s (beauftragt den Baumeister) · [E] Sprechen" % display_name
	if role_id == "baumeister" and not builder_state.is_empty():
		return "%s (repariert Gebäudeschaden) · [E] Handeln" % display_name
	if is_complaining:
		return "%s (meldet Schaden beim Bürgermeister) · [E] Sprechen" % display_name
	if is_sleeping:
		return "%s (schläft) · [E] Ansprechen" % display_name
	if is_sitting:
		return "%s (ruht sich aus) · [E] Sprechen" % display_name
	if is_fetching_water:
		return "%s (holt Wasser am Brunnen) · [E] Sprechen" % display_name
	if is_trader():
		if is_magic_caster():
			return "%s · [E] Alchemie & Handeln" % display_name
		return "%s · [E] Handeln" % display_name
	return "%s · [E] Sprechen" % display_name


func get_dialogue_text() -> String:
	return dialogue_text


func interact_talk(player_pos: Vector3) -> String:
	if is_hostile_to_player:
		return "%s: „Du hast unsere Wache getötet! Dieses Dorf ist dir feindlich gesinnt!“" % display_name
	if role_id == "wache" and guard_state == "shadow_player":
		return "%s (Alarmbereitschaft): „Ich beobachte jeden deiner Schritte, solange %s vermisst bleibt.“" % [display_name, search_target_name if not search_target_name.is_empty() else "unser Bewohner"]
	if role_id == "wache" and guard_state == "inspect_damage":
		return "%s (Sonderpatrouille): „Der Bürgermeister hat mich persönlich informiert — ich kontrolliere dieses Haus rundum (Runde %d).“" % [display_name, inspect_rounds_completed + 1]
	if role_id == "baumeister" and not builder_state.is_empty():
		return "%s: „Nach der Entwarnung unserer Wache richte ich das beschädigte Haus gerade wieder sauber her!“" % display_name
	if role_id == "buergermeister" and not complaints_received.is_empty():
		var last_c: Dictionary = complaints_received[complaints_received.size() - 1]
		return "Bürgermeister: „%s hat sich gerade beschwert (%s). Ich kümmere mich persönlich um Wache und Baumeister!“" % [str(last_c["reporter"]), str(last_c["reason"])]
	if is_sleeping:
		return "%s (schläft): „Es ist schon Dämmerung — komm morgen früh ab 06:00 Uhr wieder vorbei.“" % display_name
	stop_sitting()
	_talk_timer = 4.5
	_talk_look_pos = player_pos
	_is_waving = false
	if role_id != "wache" or not high_alert_permanent:
		set_tool_stowed(true)
	_play_anim("Idle")
	if _dialogues.is_empty():
		return dialogue_text
	var line := _dialogues[_dialogue_idx % _dialogues.size()]
	dialogue_text = line
	_dialogue_idx = (_dialogue_idx + 1) % _dialogues.size()
	return line


func is_working_at_station() -> bool:
	return (not is_dead) and (not is_sleeping) and (not is_fetching_water) and (not is_sitting) and is_working


func take_damage(amount: float, attacker_pos: Vector3 = Vector3.ZERO, _weapon_label: String = "") -> Dictionary:
	if is_dead:
		return {"hit": false, "killed": false, "drops": [], "label": display_name, "hp": 0.0, "max_hp": max_hp}
	hp = maxf(0.0, hp - maxf(0.1, amount))
	if role_id == "wache" and hp > 0.0:
		# Angegriffene Wache geht sofort in Kampfhaltung
		guard_state = "hostile_combat"
		high_alert_permanent = true
		is_hostile_to_player = true
		set_tool_stowed(false)
		if attacker_pos != Vector3.ZERO:
			var to_a := attacker_pos - global_position
			if Vector2(to_a.x, to_a.z).length_squared() > 0.01:
				rotation.y = atan2(to_a.x, to_a.z)
	if hp <= 0.0:
		is_dead = true
		is_working = false
		is_sleeping = false
		is_sitting = false
		is_fetching_water = false
		is_complaining = false
		_trading_paused = false
		_work_timer = 0.0
		_returning_to_work = false
		velocity = Vector3.ZERO
		if _col_shape != null and is_instance_valid(_col_shape):
			_col_shape.disabled = true
		if _anim_player != null:
			_anim_player.speed_scale = 1.0
			_anim_player.stop()
		if _water_bucket_prop != null and is_instance_valid(_water_bucket_prop):
			_water_bucket_prop.visible = false
		if _model_root != null and is_instance_valid(_model_root):
			_model_root.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			_model_root.position = Vector3(0.0, 0.18, 0.0)
		var drop_id := "rohes_fleisch" if role_id == "metzger" else ("eisen" if role_id in ["schmied", "wache"] else ("wasser" if is_magic_caster() else "holzbretter"))
		return {
			"hit": true,
			"killed": true,
			"label": display_name,
			"hp": 0.0,
			"max_hp": max_hp,
			"drops": [{"id": drop_id, "count": 2}],
		}
	return {"hit": true, "killed": false, "label": display_name, "hp": hp, "max_hp": max_hp, "drops": []}


func _enter_sleep_immediately() -> void:
	stop_sitting()
	is_sleeping = true
	is_working = false
	is_fetching_water = false
	_leaving_station = false
	_returning_to_work = false
	_returning_via_door = false
	_sleep_via_door = false
	_wake_leaving_bed = false
	global_position = bed_pos
	rotation.y = deg_to_rad(bed_yaw_deg)
	set_tool_stowed(true)
	if _water_bucket_prop != null and is_instance_valid(_water_bucket_prop):
		_water_bucket_prop.visible = false
	if _work_prop != null and is_instance_valid(_work_prop):
		_work_prop.visible = false
	if _model_root != null and is_instance_valid(_model_root):
		_model_root.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		_model_root.position = Vector3(0.0, 0.14, 0.78)
	if _anim_player != null:
		_anim_player.speed_scale = 0.35
	_play_anim("Idle", true)


func _exit_sleep_pose() -> void:
	is_sleeping = false
	_wake_leaving_bed = (bed_door_front != Vector3.ZERO)
	if _model_root != null and is_instance_valid(_model_root):
		_model_root.rotation_degrees = Vector3.ZERO
		_model_root.position = Vector3.ZERO
	if _work_prop != null and is_instance_valid(_work_prop):
		_work_prop.visible = true
	if _anim_player != null:
		_anim_player.speed_scale = 1.0
	_play_anim("Idle", true)
	if has_workstation:
		_returning_to_work = true
		_returning_via_door = (station_door_front != Vector3.ZERO)


func _is_ignorable_obstacle_collider(col: Object) -> bool:
	if col == null:
		return true
	if col is Node:
		var cn := col as Node
		if cn.name == "DoorCollider":
			return true
		var p1 := cn.get_parent()
		if p1 != null:
			if p1 is BuildingDoor:
				return true
			var p2 := p1.get_parent()
			if p2 != null and p2 is BuildingDoor:
				return true
		if _walking_to_seat and cn.name == "BenchCollider":
			return true
	return false


func _resolve_village_obstacle_xz(xz: Vector2, is_clamp: bool, target_xz: Vector2 = Vector2(1e9, 1e9)) -> Dictionary:
	if _world_structures == null or not is_instance_valid(_world_structures):
		return {}
	if not _world_structures.has_method("get_village_obstacles"):
		return {}
	var obstacles: Array = _world_structures.get_village_obstacles(village_key)
	if obstacles.is_empty():
		return {}
	var pad := 0.34 if is_clamp else 0.54
	var seat_p: Vector3 = _target_seat.get("pos", Vector3.ZERO) as Vector3 if _walking_to_seat else Vector3.ZERO
	var has_tgt := target_xz.x < 1e8
	var px := xz.x
	var pz := xz.y
	for o_any in obstacles:
		var o: Dictionary = o_any
		var ox: float = o["ox"]
		var dx := px - ox
		var r_max: float = o["r_max"]
		if dx > r_max or dx < -r_max:
			continue
		var oz: float = o["oz"]
		var dz := pz - oz
		if dz > r_max or dz < -r_max:
			continue
		var kind: String = o["kind"]
		if _walking_to_seat and kind == "bench" and seat_p != Vector3.ZERO:
			var sdx := ox - seat_p.x
			var sdz := oz - seat_p.z
			if sdx * sdx + sdz * sdz <= 5.76:
				continue
		if role_id == "haendler" and (kind == "market_stall" or kind == "crate" or kind == "barrel"):
			if _market_task != "" or (has_workstation and ((ox - work_pos.x) * (ox - work_pos.x) + (oz - work_pos.z) * (oz - work_pos.z)) <= 19.36):
				continue
		if _lantern_round_active and kind == "lantern" and _lantern_idx < _lantern_route.size():
			var lp_cur: Vector3 = (_lantern_route[_lantern_idx] as Dictionary).get("pos", Vector3.ZERO) as Vector3
			var ldx := ox - lp_cur.x
			var ldz := oz - lp_cur.z
			if ldx * ldx + ldz * ldz <= 2.25:
				continue
		# Wenn der Zielpunkt selbst unmittelbar an einer Bank/Kiste/Laterne/Stand-Ecke liegt (z.B. Arbeitsplatz),
		# nicht direkt vor dem Ziel wegdruecken — Truhen ("chest") werden aber NIEMALS uebersprungen!
		if has_tgt and kind != "chest":
			var tgt_dx := target_xz.x - ox
			var tgt_dz := target_xz.y - oz
			if tgt_dx * tgt_dx + tgt_dz * tgt_dz <= float(o["tgt_skip_sq"]):
				continue
		if bool(o["is_obb"]):
			var cy: float = o["cos_y"]
			var sy: float = o["sin_y"]
			var lx := dx * cy - dz * sy
			var lz := dx * sy + dz * cy
			var ex: float = float(o["half_x"]) + pad
			var ez: float = float(o["half_z"]) + pad
			if absf(lx) < ex and absf(lz) < ez:
				var pen_x := ex - absf(lx)
				var pen_z := ez - absf(lz)
				var push_l := Vector2((pen_x if lx >= 0.0 else -pen_x), 0.0) if pen_x <= pen_z else Vector2(0.0, (pen_z if lz >= 0.0 else -pen_z))
				var push_w := Vector2(push_l.x * cy + push_l.y * sy, -push_l.x * sy + push_l.y * cy)
				return {
					"hit": true,
					"normal": push_w.normalized() if push_w.length_squared() > 0.0001 else Vector2(1.0, 0.0),
					"pushed_xz": xz + push_w,
					"kind": kind,
				}
		else:
			var r_eff := float(o["radius"]) + pad
			var d_sq := dx * dx + dz * dz
			if d_sq < r_eff * r_eff:
				var dist := sqrt(d_sq)
				var nrm := Vector2(dx / dist, dz / dist) if dist > 0.001 else Vector2(1.0, 0.0)
				return {
					"hit": true,
					"normal": nrm,
					"pushed_xz": Vector2(ox, oz) + nrm * r_eff,
					"kind": kind,
				}
	return {}


func _avoid_well_and_obstacles(cur_xz: Vector2, desired_dir: Vector2, step_dist: float, force_elevated: bool, delta: float, target_xz: Vector2 = Vector2(1e9, 1e9)) -> Vector2:
	var dir := desired_dir
	# 1) Strenge Brunnen-Umgehung: kein Dorfbewohner laeuft jemals durch den Dorfbrunnen!
	if well_pos != Vector3.ZERO and not force_elevated:
		var w_xz := Vector2(well_pos.x, well_pos.z)
		var next_xz := cur_xz + dir * step_dist
		var safe_r := maxf(1.24, well_radius - 0.34) if is_fetching_water else maxf(1.58, well_radius)
		var from_well := next_xz - w_xz
		var d_next := from_well.length()
		if d_next < safe_r:
			var radial := (cur_xz - w_xz).normalized() if (cur_xz - w_xz).length_squared() > 0.001 else Vector2(1.0, 0.0)
			var tang_a := Vector2(-radial.y, radial.x)
			var tang_b := Vector2(radial.y, -radial.x)
			var best_t := tang_a if tang_a.dot(dir) >= tang_b.dot(dir) else tang_b
			dir = (best_t * 0.85 + radial * 0.45).normalized()
	# 1b) Analytische Umgehung von Truhen, Marktstaenden, Baenken, Wegweiser, Kisten & Faessern (Step 5)
	if not force_elevated:
		var probe_xz := cur_xz + dir * maxf(step_dist, 0.55)
		var obs_hit := _resolve_village_obstacle_xz(probe_xz, false, target_xz)
		if bool(obs_hit.get("hit", false)):
			var nrm: Vector2 = obs_hit["normal"] as Vector2
			var ta := Vector2(-nrm.y, nrm.x)
			var tb := Vector2(nrm.y, -nrm.x)
			var best_ot := ta if ta.dot(dir) >= tb.dot(dir) else tb
			dir = (best_ot * 0.82 + nrm * 0.50).normalized()
	# 2) Gethrottelter 4-Hz-Physik-Raycast gegen Waende, Truhen, Baenke & Zaeune (ignoriert Tueren & Zielbank!)
	if _avoid_hold_timer > 0.0:
		_avoid_hold_timer = maxf(0.0, _avoid_hold_timer - delta)
	_avoid_ray_timer -= delta
	var directed_task := is_fetching_water or _lantern_round_active or _market_task != ""
	if not force_elevated and not directed_task and is_inside_tree():
		if _avoid_hold_timer <= 0.0 and _avoid_ray_timer <= 0.0:
			_avoid_ray_timer = 0.24 + _rng_phase * 0.04
			var world := get_world_3d()
			if world != null and world.direct_space_state != null:
				var space := world.direct_space_state
				var orig := global_position + Vector3(0.0, 0.85, 0.0)
				var orig_low := global_position + Vector3(0.0, 0.42, 0.0)
				var excl := [get_rid()]
				var fwd3 := Vector3(dir.x, 0.0, dir.y)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(orig, orig + fwd3 * 0.85, 1, excl))
				if hit.is_empty() or _is_ignorable_obstacle_collider(hit.get("collider")):
					hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(orig_low, orig_low + fwd3 * 0.85, 1, excl))
				if not hit.is_empty() and not _is_ignorable_obstacle_collider(hit.get("collider")):
					var dir_l := dir.rotated(0.55)
					var dir_r := dir.rotated(-0.55)
					var hit_l := space.intersect_ray(PhysicsRayQueryParameters3D.create(orig, orig + Vector3(dir_l.x, 0.0, dir_l.y) * 0.78, 1, excl))
					var hit_r := space.intersect_ray(PhysicsRayQueryParameters3D.create(orig, orig + Vector3(dir_r.x, 0.0, dir_r.y) * 0.78, 1, excl))
					var l_blocked := (not hit_l.is_empty()) and (not _is_ignorable_obstacle_collider(hit_l.get("collider")))
					var r_blocked := (not hit_r.is_empty()) and (not _is_ignorable_obstacle_collider(hit_r.get("collider")))
					if not l_blocked and r_blocked:
						_avoid_side_sign = 1.0
					elif not r_blocked and l_blocked:
						_avoid_side_sign = -1.0
					elif _avoid_side_sign == 0.0:
						var hn: Vector3 = hit.get("normal", Vector3.ZERO) as Vector3
						var hn2 := Vector2(hn.x, hn.z)
						if hn2.length_squared() > 0.01:
							var tang := Vector2(-hn2.y, hn2.x).normalized()
							_avoid_side_sign = 1.0 if tang.dot(dir) >= 0.0 else -1.0
						else:
							_avoid_side_sign = 1.0 if _rng_phase >= 0.5 else -1.0
					_avoid_hold_timer = 0.45
		if _avoid_hold_timer > 0.0 and _avoid_side_sign != 0.0:
			dir = dir.rotated(_avoid_side_sign * 0.68).normalized()
	return dir


func _move_toward_point(target: Vector3, delta: float, force_elevated: bool = false, speed_mult: float = 1.0) -> bool:
	var to_t := target - global_position
	var flat_d := Vector2(to_t.x, to_t.z).length()
	if flat_d <= 0.48:
		_stuck_timer = 0.0
		_stuck_check_timer = 0.0
		_avoid_hold_timer = 0.0
		return true
	# Tueren ZUERST oeffnen (6 Hz gethrottelt, 1. Schritt sofort), BEVOR Hindernis-Raycasts pruefen!
	_door_check_timer -= delta
	if _door_check_timer <= 0.0:
		_door_check_timer = 0.16
		if _world_structures != null and is_instance_valid(_world_structures) and _world_structures.has_method("open_door_for_npc"):
			if _world_structures.open_door_for_npc(global_position, 2.65):
				doors_opened_count += 1
	var cur_xz := Vector2(global_position.x, global_position.z)
	var tgt_xz := Vector2(target.x, target.z)
	var dir_xz := Vector2(to_t.x, to_t.z) / maxf(flat_d, 0.001)
	var eff_speed := _move_speed * speed_mult
	var step_dist := minf(flat_d, eff_speed * delta)
	dir_xz = _avoid_well_and_obstacles(cur_xz, dir_xz, step_dist, force_elevated, delta, tgt_xz)
	var next_x := global_position.x + dir_xz.x * step_dist
	var next_z := global_position.z + dir_xz.y * step_dist
	# Hard-Clamp ausserhalb des Brunnenrings & Dorf-Hindernisse (Truhen, Marktstaende, Wegweiser, Kisten)
	if well_pos != Vector3.ZERO and not force_elevated:
		var dv := Vector2(next_x - well_pos.x, next_z - well_pos.z)
		var min_well_r := maxf(1.65, well_radius - 0.28) if is_fetching_water else maxf(1.88, well_radius - 0.05)
		if dv.length() < min_well_r:
			var push := dv.normalized() if dv.length_squared() > 0.001 else Vector2(0.0, 1.0)
			next_x = well_pos.x + push.x * min_well_r
			next_z = well_pos.z + push.y * min_well_r
	if not force_elevated:
		var clamp_hit := _resolve_village_obstacle_xz(Vector2(next_x, next_z), true, tgt_xz)
		if bool(clamp_hit.get("hit", false)):
			var pxz: Vector2 = clamp_hit["pushed_xz"] as Vector2
			next_x = pxz.x
			next_z = pxz.y
	var is_tower_guard := (role_id == "wache" and not is_ground_guard)
	var gy_next := target.y
	if not is_tower_guard:
		var dgx := next_x - _ground_sample_xz.x
		var dgz := next_z - _ground_sample_xz.y
		if (dgx * dgx + dgz * dgz) >= 0.0324: # >= 0.18 m bewegt -> exakt neu samplen (1x statt 2x!)
			_ground_sample_xz = Vector2(next_x, next_z)
			_ground_sample_y = _sample_ground_y(next_x, next_z, target.y)
		gy_next = _ground_sample_y
	# Strikt bodennah bleiben (kein Luftlaufen!); Hoehen-Interpolation nur fuer Wachturm-Wachen oder nahe Innenraum-Ziele (<= 5.5 m)
	var is_elevated_wp := is_tower_guard or (force_elevated and flat_d <= 5.5 and target.y > gy_next + 0.35)
	var next_y := lerpf(global_position.y, target.y, minf(1.0, step_dist / maxf(flat_d, 0.05))) if is_elevated_wp else gy_next
	global_position = Vector3(next_x, next_y, next_z)
	# Sanfte Feststeck-Erkennung & Seitenschritt-Befreiung
	_stuck_check_timer += delta
	if _stuck_check_timer >= 0.35:
		var moved_xz := Vector2(global_position.x - _last_progress_pos.x, global_position.z - _last_progress_pos.z).length()
		_last_progress_pos = global_position
		if moved_xz < 0.09:
			_stuck_timer += _stuck_check_timer
			if _stuck_timer >= 1.4:
				_stuck_timer = 0.0
				_avoid_side_sign = -1.0 if _avoid_side_sign >= 0.0 else 1.0
				_avoid_hold_timer = 0.55
				var side_v := Vector2(-dir_xz.y, dir_xz.x) * (_avoid_side_sign * 0.45)
				var sx := global_position.x + side_v.x
				var sz := global_position.z + side_v.y
				_ground_sample_xz = Vector2(sx, sz)
				_ground_sample_y = _sample_ground_y(sx, sz, global_position.y)
				global_position = Vector3(sx, _ground_sample_y if not is_elevated_wp else global_position.y, sz)
		else:
			_stuck_timer = 0.0
		_stuck_check_timer = 0.0
	_target_yaw = atan2(dir_xz.x, dir_xz.y)
	rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 6.5))
	_play_anim("Run" if speed_mult >= 1.35 else "Walk")
	return false


func _refill_water_from_well() -> void:
	if role_id == "haendler":
		var wi := get_water_offer_index()
		if wi >= 0:
			trade_offers[wi]["stock"] = int(trade_offers[wi].get("max_stock", 4))
	elif is_magic_caster():
		water_reserve = max_water_reserve
		var wi2 := get_water_offer_index()
		if wi2 >= 0:
			trade_offers[wi2]["stock"] = int(trade_offers[wi2].get("max_stock", 4))
	well_refills_completed += 1
	_pending_water_refill = false


func _brew_one_potion() -> void:
	var rec: Dictionary = WIZARD_RECIPES[_recipe_idx % WIZARD_RECIPES.size()]
	var w_cost := int(rec.get("water_cost", 1))
	if water_reserve < w_cost:
		return
	water_reserve = maxi(0, water_reserve - w_cost)
	potions_brewed_count += 1
	var pot_id := str(rec.get("id", ""))
	for off in trade_offers:
		if str(off.get("give_id", "")) == pot_id:
			var max_s := int(off.get("max_stock", 3))
			off["stock"] = mini(max_s, int(off.get("stock", 0)) + 1)
			break
	_recipe_idx = (_recipe_idx + 1) % WIZARD_RECIPES.size()


func _step_mayor_alarm_chain(delta: float) -> bool:
	if role_id != "buergermeister" or mayor_alarm_state.is_empty():
		return false
	if mayor_alarm_target == null or not is_instance_valid(mayor_alarm_target) or mayor_alarm_target.is_dead:
		mayor_alarm_state = ""
		mayor_alarm_target = null
		mayor_pending_alarm.clear()
		return false
	var tpos := mayor_alarm_target.global_position
	var flat_d := Vector2(tpos.x - global_position.x, tpos.z - global_position.z).length()
	if flat_d <= 2.45:
		var to_t := tpos - global_position
		if Vector2(to_t.x, to_t.z).length_squared() > 0.01:
			_target_yaw = atan2(to_t.x, to_t.z)
			rotation.y = _target_yaw
		var payload := mayor_pending_alarm.duplicate(true)
		var target_npc := mayor_alarm_target
		var st := mayor_alarm_state
		mayor_alarm_state = ""
		mayor_alarm_target = null
		mayor_pending_alarm.clear()
		_talk_timer = 2.4
		_talk_look_pos = tpos
		_play_anim("Reden")
		if st == "walking_to_guard":
			show_speech_bubble("Wache! Ein Haus wurde beschädigt — bitte sofort kontrollieren!", 4.5)
			target_npc.receive_physical_alarm_from_mayor(self, payload)
		elif st == "walking_to_builder":
			show_speech_bubble("Baumeister! Entwarnung liegt vor — bitte das Haus reparieren!", 4.5)
			target_npc.assign_repair_job(payload, self)
		return true
	_move_toward_point(tpos, delta, false, 1.34)
	return true


func _step_baumeister_repair(delta: float) -> bool:
	if role_id != "baumeister" or builder_state.is_empty():
		return false
	var dpos: Vector3 = builder_repair_job.get("damage_pos", village_center) as Vector3
	if dpos == Vector3.ZERO:
		dpos = village_center
	if builder_state == "walking_to_damage":
		var flat_d := Vector2(dpos.x - global_position.x, dpos.z - global_position.z).length()
		if flat_d <= 2.40:
			builder_state = "repairing"
			_builder_work_timer = 3.2
			var to_d := dpos - global_position
			if Vector2(to_d.x, to_d.z).length_squared() > 0.01:
				_target_yaw = atan2(to_d.x, to_d.z)
				rotation.y = _target_yaw
			set_tool_stowed(false)
			_play_anim("Work", true)
			show_speech_bubble("Hammer bereit — ich setze das beschädigte Bauteil wieder ein!", 4.2)
			if _fauna_manager != null and _fauna_manager.has_method("on_baumeister_started_repair"):
				_fauna_manager.on_baumeister_started_repair(village_key, self, builder_repair_job)
			return true
		_move_toward_point(dpos, delta, false, 1.28)
		return true
	elif builder_state == "repairing":
		var to_d := dpos - global_position
		if Vector2(to_d.x, to_d.z).length_squared() > 0.01:
			_target_yaw = atan2(to_d.x, to_d.z)
			rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 7.0))
		set_tool_stowed(false)
		_play_anim("Work")
		_builder_work_timer -= delta
		if _builder_work_timer <= 0.0:
			var rid := str(builder_repair_job.get("repair_id", ""))
			var repaired_ok := false
			if not rid.is_empty() and _world_structures != null and is_instance_valid(_world_structures) and _world_structures.has_method("repair_damaged_part"):
				repaired_ok = _world_structures.repair_damaged_part(rid)
			else:
				repaired_ok = true
			repairs_completed += 1
			var done_job := builder_repair_job.duplicate(true)
			builder_state = ""
			builder_repair_job.clear()
			set_tool_stowed(true)
			_play_anim("Idle", true)
			show_speech_bubble("Fertig! Das Haus steht wieder wie neu.", 4.5)
			dialogue_text = "%s: „Die Reparatur ist abgeschlossen — das Gebäude ist wieder vollständig intakt!“" % display_name
			village_alert_message.emit(dialogue_text)
			if _fauna_manager != null and _fauna_manager.has_method("on_baumeister_repair_completed"):
				_fauna_manager.on_baumeister_repair_completed(village_key, self, done_job, repaired_ok)
		return true
	return false


func _step_guard_special_ai(delta: float) -> bool:
	if role_id != "wache":
		return false
	if _guard_attack_cd > 0.0:
		_guard_attack_cd = maxf(0.0, _guard_attack_cd - delta)

	# A) Feindseliger Dorf-Kampf gegen Spieler (nach Mord an einer Wache)
	if is_hostile_to_player or guard_state == "hostile_combat":
		set_tool_stowed(false)
		if _player_ref != null and is_instance_valid(_player_ref):
			var dist_p := global_position.distance_to(_player_ref.global_position)
			if dist_p <= 2.35:
				var to_p := _player_ref.global_position - global_position
				if Vector2(to_p.x, to_p.z).length_squared() > 0.01:
					rotation.y = lerp_angle(rotation.y, atan2(to_p.x, to_p.z), minf(1.0, delta * 9.0))
				_play_anim("Attack")
				if _guard_attack_cd <= 0.0:
					_guard_attack_cd = 1.25
					var kb := Vector3(to_p.x, 0.2, to_p.z).normalized()
					attacked_player.emit(2.0, display_name, kb)
			elif dist_p <= 85.0:
				_move_toward_point(_player_ref.global_position, delta, false, 1.45)
			else:
				_play_anim("Guard")
		return true

	# B) Dauerhafte Alarmbereitschaft: beobachtet & beschattet den Spieler permanent (OHNE direkt anzugreifen!)
	if guard_state == "shadow_player" or high_alert_permanent:
		set_tool_stowed(false)
		if _player_ref != null and is_instance_valid(_player_ref):
			var ppos := _player_ref.global_position
			var to_p := ppos - global_position
			var dist_xz := Vector2(to_p.x, to_p.z).length()
			if dist_xz > 6.0 and dist_xz <= MISSING_SEARCH_MAX_DIST_M:
				_move_toward_point(ppos, delta, false, 1.30 if dist_xz > 14.0 else 1.05)
			else:
				if dist_xz > 0.05:
					rotation.y = lerp_angle(rotation.y, atan2(to_p.x, to_p.z), minf(1.0, delta * 7.0))
				_play_anim("Guard")
		return true

	# C) Aktive Vermisstensuche im Umkreis von bis zu 50 Chunks (800 m)
	if guard_state == "search_missing":
		set_tool_stowed(false)
		_search_elapsed += delta
		var max_m := float(search_radius_chunks) * 16.0
		# Lebenden Vermissten direkt innerhalb 50 Chunks orten
		if _search_target_ref != null and is_instance_valid(_search_target_ref) and not _search_target_ref.is_dead:
			var d_home := _search_target_ref.global_position.distance_to(village_center)
			if d_home <= max_m:
				if _move_toward_point(_search_target_ref.global_position, delta, false, 1.40):
					evaluate_missing_search_result(_search_target_ref)
				return true
		# Suchpunkte ablaufen
		if _search_wp_idx < search_waypoints.size() and _search_elapsed < 45.0:
			if _move_toward_point(search_waypoints[_search_wp_idx], delta, false, 1.35):
				_search_wp_idx += 1
			return true
		# Suche erfolglos beendet -> Dauer-Alarm & Spieler-Beschattung
		evaluate_missing_search_result(null)
		return true

	# D) Gefundenen Bewohner sicher zurueck ins Dorf begleiten
	if guard_state == "escort_home":
		set_tool_stowed(false)
		if _search_target_ref == null or not is_instance_valid(_search_target_ref) or _search_target_ref.is_dead:
			enter_permanent_high_alert_shadow()
			return true
		if _move_toward_point(village_center, delta, false, 1.0):
			_search_target_ref._escort_guard_ref = null
			_search_target_ref = null
			guard_state = "patrol"
			set_tool_stowed(true)
			village_alert_message.emit("%s: „Bewohner sicher zurück ins Dorf begleitet!“" % display_name)
		return true

	# E) Sonderpatrouille am beschaedigten Haus (Step 5): mehrfache Rundum-Kontrolle bis 1 Ingame-Tag ruhig!
	if guard_state == "inspect_damage":
		set_tool_stowed(false)
		if inspect_quiet_days >= 1.0 and inspect_rounds_completed >= 2:
			guard_state = "report_all_clear"
			set_tool_stowed(true)
			show_speech_bubble("1 Tag lang keine weiteren Vorfälle — melde Entwarnung!", 4.4)
			return true
		if inspect_waypoints.is_empty():
			inspect_waypoints.append(inspect_damage_pos)
		if _inspect_pause_timer > 0.0:
			_inspect_pause_timer -= delta
			var to_dmg := inspect_damage_pos - global_position
			if Vector2(to_dmg.x, to_dmg.z).length_squared() > 0.01:
				rotation.y = lerp_angle(rotation.y, atan2(to_dmg.x, to_dmg.z), minf(1.0, delta * 7.0))
			_play_anim("Guard")
			return true
		var wp_i: Vector3 = inspect_waypoints[_inspect_wp_idx % inspect_waypoints.size()]
		if _move_toward_point(wp_i, delta, false, 1.24):
			_inspect_wp_idx += 1
			_inspect_pause_timer = 0.75
			if _inspect_wp_idx >= inspect_waypoints.size():
				_inspect_wp_idx = 0
				inspect_rounds_completed += 1
				show_speech_bubble("Kontrollrunde %d abgeschlossen — ich bleibe wachsam." % inspect_rounds_completed, 3.6)
		return true

	# F) Entwarnung physisch beim Buergermeister melden -> danach beauftragt dieser den Baumeister!
	if guard_state == "report_all_clear":
		set_tool_stowed(true)
		var mayor := inspect_mayor_ref
		if (mayor == null or not is_instance_valid(mayor) or mayor.is_dead) and _fauna_manager != null and _fauna_manager.has_method("get_village_mayor"):
			mayor = _fauna_manager.get_village_mayor(village_key)
			inspect_mayor_ref = mayor
		if mayor == null or not is_instance_valid(mayor) or mayor.is_dead:
			guard_alarm_aware = false
			guard_state = "patrol"
			return true
		var flat_m := Vector2(mayor.global_position.x - global_position.x, mayor.global_position.z - global_position.z).length()
		if flat_m <= 2.45:
			var to_my := mayor.global_position - global_position
			if Vector2(to_my.x, to_my.z).length_squared() > 0.01:
				rotation.y = atan2(to_my.x, to_my.z)
			var meta_done := inspect_alarm_meta.duplicate(true)
			meta_done["inspect_rounds"] = inspect_rounds_completed
			meta_done["quiet_ingame_days"] = inspect_quiet_days
			guard_alarm_aware = false
			guard_state = "patrol"
			inspect_alarm_meta.clear()
			inspect_waypoints.clear()
			show_speech_bubble("Entwarnung, Bürgermeister! Alles sicher seit 1 Tag.", 4.4)
			dialogue_text = "%s: „Entwarnung! Nach einem ruhigen Tag kann der Baumeister nun ausrücken.“" % display_name
			mayor.receive_all_clear_from_guard(self, meta_done)
			_talk_timer = 2.0
			_talk_look_pos = mayor.global_position
			_play_anim("Idle")
			return true
		_move_toward_point(mayor.global_position, delta, false, 1.24)
		return true

	return false


func _physics_process(delta: float) -> void:
	if paused or is_dead:
		return

	# Etappe 1 (60-FPS-Haertung): Distanz-LOD fuer Schatten, Animation & Physik-Tickrate
	var eff_delta := delta
	if _player_ref != null and is_instance_valid(_player_ref):
		var d_sq := global_position.distance_squared_to(_player_ref.global_position)
		_lod_check_timer -= delta
		if _lod_check_timer <= 0.0:
			_lod_check_timer = 0.25
			_update_distance_lod(d_sq)
		var urgent_state := (
			is_hostile_to_player
			or _trading_paused
			or is_complaining
			or not mayor_alarm_state.is_empty()
			or not builder_state.is_empty()
			or (role_id == "wache" and guard_state != "patrol" and not guard_state.is_empty())
		)
		if not urgent_state and d_sq > 784.0: # > 28 m
			var stride := 12 if d_sq > 3600.0 else 4 # > 60 m -> 5 Hz, 28..60 m -> 15 Hz
			_lod_tick_accum += delta
			_lod_tick_counter += 1
			if (_lod_tick_counter % stride) != 0:
				return
			eff_delta = minf(_lod_tick_accum, 0.25)
			_lod_tick_accum = 0.0
		else:
			_lod_tick_accum = 0.0
	delta = eff_delta
	_tick_speech_and_social(delta)

	# 0) Wachen-Sonderlogik (Suche / Eskorte / Beschattung / Haus-Kontrolle / Entwarnung / Feindseligkeit)
	if _step_guard_special_ai(delta):
		return

	# 0b) Dorfbewohner wird gerade von einer Wache ins Dorf zurueckbegleitet
	if _escort_guard_ref != null and is_instance_valid(_escort_guard_ref) and not _escort_guard_ref.is_dead:
		var follow_p := _escort_guard_ref.global_position - Vector3(sin(_escort_guard_ref.rotation.y), 0.0, cos(_escort_guard_ref.rotation.y)) * 1.8
		_move_toward_point(follow_p, delta, false, 1.15)
		return

	# 0b2) Physische Alarmkette: Buergermeister laeuft persoenlich zur Wache oder zum Baumeister (KEIN Funk!)
	if _step_mayor_alarm_chain(delta):
		return

	# 0b3) Baumeister laeuft nach Entwarnung zur Baustelle und repariert kaputte Bauteile
	if _step_baumeister_repair(delta):
		return

	# 0c) Beschwerde-Gang zum Buergermeister (Bett/Schrank/Stand/Haus/Anbau kaputt!)
	if is_complaining and _mayor_ref != null and is_instance_valid(_mayor_ref) and not _mayor_ref.is_dead:
		var to_m := _mayor_ref.global_position - global_position
		if Vector2(to_m.x, to_m.z).length() <= 2.35:
			var c_meta := _complaint_meta.duplicate(true)
			var c_reason := complaint_reason
			is_complaining = false
			complaint_reason = ""
			_complaint_meta.clear()
			show_speech_bubble("Bürgermeister, mein Haus wurde beschädigt!", 4.2)
			_mayor_ref.receive_complaint(self, c_reason, c_meta)
			_talk_timer = 3.0
			_talk_look_pos = _mayor_ref.global_position
			_play_anim("Reden")
			return
		_move_toward_point(_mayor_ref.global_position, delta, false, 1.38)
		return

	# 0d) Dorf ist feindselig gegen den Spieler (nach Wachen-Mord)
	if is_hostile_to_player and _player_ref != null and is_instance_valid(_player_ref):
		set_tool_stowed(false)
		var to_hp := _player_ref.global_position - global_position
		if Vector2(to_hp.x, to_hp.z).length_squared() > 0.04:
			rotation.y = lerp_angle(rotation.y, atan2(to_hp.x, to_hp.z), minf(1.0, delta * 6.0))
		_play_anim("Guard")
		return

	# 1) Waehrend geoeffnetem Handelsfenster ruhig zum Spieler schauen
	if _trading_paused:
		if _player_ref != null and is_instance_valid(_player_ref):
			var to_tp := _player_ref.global_position - global_position
			if Vector2(to_tp.x, to_tp.z).length_squared() > 0.04:
				_target_yaw = atan2(to_tp.x, to_tp.z)
				rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 6.0))
		_play_anim("Idle")
		return

	# 2) Daemmerung/Nacht (19:00-06:00): Jeder Bewohner geht gezielt in SEIN eigenes Bett! (Wachen bleiben wach)
	var cur_h := fposmod(_current_time_of_day * 24.0, 24.0)
	var finish_evening_duty := (_lantern_round_active or _market_task != "") and cur_h >= 18.0 and cur_h < 19.5
	if is_village_sleep_time(_current_time_of_day) and has_bed and not finish_evening_duty:
		if is_sleeping:
			global_position = bed_pos
			rotation.y = deg_to_rad(bed_yaw_deg)
			if _model_root != null and is_instance_valid(_model_root):
				_model_root.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
				_model_root.position = Vector3(0.0, 0.14, 0.78)
			_play_anim("Idle")
			return
		set_tool_stowed(true)
		if _sleep_via_door and bed_door_front != Vector3.ZERO:
			if _move_toward_point(bed_door_front, delta, true):
				_sleep_via_door = false
			return
		if _move_toward_point(bed_pos, delta, true):
			_enter_sleep_immediately()
		return

	# 3) Morgen (06:00-19:00): Aus dem eigenen Bett aufstehen und geordnet aus der Tuer treten
	if is_sleeping:
		_exit_sleep_pose()
	if _wake_leaving_bed and bed_door_front != Vector3.ZERO:
		if _move_toward_point(bed_door_front, delta, true):
			_wake_leaving_bed = false
		return

	# 4) Ruhiges Gespraech nach [E] oder Gruppengespraech (aufrecht ODER sitzend auf Dorfbank!)
	if is_sitting:
		if _talk_timer > 0.0:
			_talk_timer = maxf(0.0, _talk_timer - delta)
		_sit_timer -= delta
		_play_anim("Sit")
		if _sit_timer <= 0.0:
			stop_sitting()
		return
	if _talk_timer > 0.0:
		_talk_timer -= delta
		if not is_in_group_talk and _player_ref != null and is_instance_valid(_player_ref) and _player_ref.global_position.distance_to(global_position) > 6.5:
			_talk_timer = 0.0
		else:
			var to_p := _talk_look_pos - global_position
			if Vector2(to_p.x, to_p.z).length_squared() > 0.04:
				_target_yaw = atan2(to_p.x, to_p.z)
				rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 5.0))
			_is_waving = false
			_play_anim("Reden" if is_in_group_talk else "Idle")
			velocity = Vector3.ZERO
			return

	_is_waving = false

	# 4b) Autonomes Hingehen zu einer freien Dorfbank oder Kirchenbank
	if _walking_to_seat and not _target_seat.is_empty():
		var sp_t: Vector3 = _target_seat.get("pos", Vector3.ZERO) as Vector3
		if _move_toward_point(sp_t, delta, false):
			start_sitting_on_seat(_target_seat)
		return
	if _sit_cooldown > 0.0:
		_sit_cooldown -= delta

	# 4c) Laternenmeisterin-Rundgang (06:00 AN, 18:30 AUS) & Marktstand-Auf/Abbau
	if _step_lantern_round(delta):
		return
	if _step_market_stall_task(delta):
		return

	# 5) Wasser am Dorfbrunnen nachholen (Haendler / Zauberer / Hexe)
	if is_fetching_water or needs_water_refill():
		if not is_fetching_water:
			_start_fetch_water()
		if _fetch_stage == 0:
			if station_door_front != Vector3.ZERO and _move_toward_point(station_door_front, delta, true):
				_fetch_stage = 1
			return
		elif _fetch_stage == 1:
			var d_ws := Vector2(global_position.x - well_stand_pos.x, global_position.z - well_stand_pos.z).length()
			if d_ws <= 1.15 or _move_toward_point(well_stand_pos, delta, false):
				_fetch_stage = 2
				_fetch_timer = 2.4
				if well_pos != Vector3.ZERO:
					var tw := well_pos - global_position
					if Vector2(tw.x, tw.z).length_squared() > 0.01:
						_target_yaw = atan2(tw.x, tw.z)
						rotation.y = _target_yaw
				if _world_structures != null and is_instance_valid(_world_structures):
					var we := _world_structures.get_well_for_village(village_key)
					if not we.is_empty():
						_world_structures.trigger_well_draw_animation(we, display_name)
			return
		elif _fetch_stage == 2:
			_fetch_timer -= delta
			_play_anim("Idle")
			if _fetch_timer <= 0.0:
				_refill_water_from_well()
				_fetch_stage = 3
				_returning_via_door = (station_door_front != Vector3.ZERO and has_workstation)
			return
		elif _fetch_stage == 3:
			if _returning_via_door and station_door_front != Vector3.ZERO:
				if _move_toward_point(station_door_front, delta, false):
					_returning_via_door = false
				return
			if has_workstation:
				if _move_toward_point(work_pos, delta, true):
					global_position = work_pos
					is_fetching_water = false
					is_working = true
					_work_timer = _base_work_duration
					if _water_bucket_prop != null and is_instance_valid(_water_bucket_prop):
						_water_bucket_prop.visible = false
					_play_anim("Idle")
			else:
				is_fetching_water = false
				if _water_bucket_prop != null and is_instance_valid(_water_bucket_prop):
					_water_bucket_prop.visible = false
			return

	# 6) Berufs-Arbeitsplatz + Dorfrundgang (Schmied, Metzger, Haendler, Baumeister, Zauberer, Hexe, Buergermeister)
	if has_workstation:
		if is_working:
			_work_timer -= delta
			_work_anim_phase += delta * (7.5 if work_action in ["smith", "build"] else (3.6 if work_action == "brew" else (2.0 if work_action == "trade" else 6.0)))
			if work_look_pos != Vector3.ZERO:
				var to_w := work_look_pos - global_position
				if Vector2(to_w.x, to_w.z).length_squared() > 0.01:
					_target_yaw = atan2(to_w.x, to_w.z)
					rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 6.0))
			if work_action in ["smith", "butcher", "brew", "govern", "build"]:
				set_tool_stowed(false)
			if work_action in ["smith", "butcher", "build"]:
				_play_anim("Work")
			else:
				_play_anim("Idle")
			if _work_timer <= 0.0:
				if work_action == "brew":
					_brew_one_potion()
					if needs_water_refill():
						_start_fetch_water()
						return
				is_working = false
				work_cycles_completed += 1
				set_tool_stowed(true) # Beim Dorfrundgang Werkzeug sauber auf den Ruecken legen!
				_stroll_steps_left = maxi(1, waypoints.size())
				_leaving_station = (station_door_front != Vector3.ZERO)
				_returning_to_work = false
				_pause_timer = 0.4
			return
		if _leaving_station and station_door_front != Vector3.ZERO:
			if _move_toward_point(station_door_front, delta, true):
				_leaving_station = false
			return
		if _returning_to_work:
			if _returning_via_door and station_door_front != Vector3.ZERO:
				if _move_toward_point(station_door_front, delta, false):
					_returning_via_door = false
				return
			if _move_toward_point(work_pos, delta, true):
				global_position = work_pos
				is_working = true
				_work_timer = _base_work_duration
				_returning_to_work = false
				_play_anim("Idle")
			return

	# 7) Ruhige Dorf- oder Wachturm-Patrouille (mit gelegentlichem Hinsetzen auf freie Baenke!)
	if waypoints.size() <= 1:
		set_tool_stowed(role_id != "wache")
		_play_anim("Idle")
		return

	if _pause_timer > 0.0:
		_pause_timer -= delta
		_play_anim("Idle")
		return

	# Beim normalen Gehen Werkzeuge/Waffen ordentlich auf dem Ruecken verstaut
	set_tool_stowed(true)
	if _move_toward_point(waypoints[_wp_idx], delta, false):
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		# Gelegentlich auf eine freie Dorf- oder Kirchenbank setzen!
		if role_id != "wache" and _sit_cooldown <= 0.0 and _world_structures != null and is_instance_valid(_world_structures):
			var seats := _world_structures.get_seats_near(global_position, 22.0)
			if not seats.is_empty():
				var pick_idx := posmod(int(global_position.x * 7.0) + _wp_idx + display_name.hash(), seats.size())
				_target_seat = seats[pick_idx]
				_walking_to_seat = true
				return
		if has_workstation:
			_stroll_steps_left -= 1
			if _stroll_steps_left <= 0:
				_returning_to_work = true
				_returning_via_door = (station_door_front != Vector3.ZERO)
				_pause_timer = 0.4
				return
		_pause_timer = 1.8 + fmod(absf(sin(float(_wp_idx) * 2.13 + _rng_phase * 9.7)) * 1.7, 1.7)
		_play_anim("Idle")


func force_wave_for_preview() -> void:
	_is_waving = true
	_play_anim("Wave", true)


func force_walk_for_preview() -> void:
	_is_waving = false
	_play_anim("Walk", true)


# --- Etappe 7: Marktstand Tag/Abend (07:00 Aufbau, 18:00 Abbau mit Tragen-Animation) ---
var _market_stall: Dictionary = {}
var _market_task: String = "" # "", "pack_to_storage", "pack_to_counter", "unpack_to_counter", "unpack_to_storage"
var _market_steps_left: int = 0
var _market_carry_prop: MeshInstance3D = null
var market_cycles_completed: int = 0


func set_market_stall(stall_entry: Dictionary) -> void:
	_market_stall = stall_entry


func _ensure_market_carry_prop() -> MeshInstance3D:
	if _market_carry_prop != null and is_instance_valid(_market_carry_prop):
		return _market_carry_prop
	var mi := MeshInstance3D.new()
	mi.name = "CarriedMarketCrate"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 0.28, 0.34)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.50, 0.33, 0.18)
	mat.roughness = 0.86
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, 1.05, 0.42)
	mi.visible = false
	add_child(mi)
	_market_carry_prop = mi
	return mi


func trigger_market_packup() -> bool:
	if _market_stall.is_empty() or is_dead or is_sleeping:
		return false
	stop_sitting()
	var items: Array = _market_stall.get("goods_items", []) as Array
	_market_steps_left = maxi(1, int(_market_stall.get("visible_count", items.size())))
	_market_task = "pack_to_storage"
	is_working = false
	set_tool_stowed(true)
	_ensure_market_carry_prop().visible = true
	if _world_structures != null and is_instance_valid(_world_structures):
		_market_steps_left = maxi(0, _market_steps_left - 1)
		_world_structures.set_market_stall_open(_market_stall, _market_steps_left > 0, _market_steps_left)
	return true


func trigger_market_buildup() -> bool:
	if _market_stall.is_empty() or is_dead:
		return false
	if is_sleeping:
		_exit_sleep_pose()
	stop_sitting()
	var items: Array = _market_stall.get("goods_items", []) as Array
	_market_steps_left = maxi(1, items.size())
	_market_task = "unpack_to_counter"
	is_working = false
	set_tool_stowed(true)
	_ensure_market_carry_prop().visible = true
	return true


func is_market_busy() -> bool:
	return _market_task != ""


func _step_market_stall_task(delta: float) -> bool:
	if _market_task == "" or _market_stall.is_empty():
		return false
	var counter_p: Vector3 = _market_stall.get("counter_pos", work_pos) as Vector3
	var storage_p: Vector3 = _market_stall.get("storage_pos", counter_p) as Vector3
	var prop := _ensure_market_carry_prop()
	if _market_task == "pack_to_storage":
		prop.visible = true
		if _move_toward_point(storage_p, delta, false, 1.0):
			prop.visible = false
			if _market_steps_left <= 0:
				if _world_structures != null and is_instance_valid(_world_structures):
					_world_structures.set_market_stall_open(_market_stall, false, 0)
				_market_task = ""
				market_cycles_completed += 1
				_play_anim("Idle")
			else:
				_market_task = "pack_to_counter"
		else:
			_play_anim("Tragen")
		return true
	elif _market_task == "pack_to_counter":
		prop.visible = false
		if _move_toward_point(counter_p, delta, false, 1.0):
			_market_steps_left = maxi(0, _market_steps_left - 1)
			if _world_structures != null and is_instance_valid(_world_structures):
				_world_structures.set_market_stall_open(_market_stall, _market_steps_left > 0, _market_steps_left)
			_market_task = "pack_to_storage"
			prop.visible = true
		return true
	elif _market_task == "unpack_to_counter":
		prop.visible = true
		if _move_toward_point(counter_p, delta, false, 1.0):
			prop.visible = false
			var items: Array = _market_stall.get("goods_items", []) as Array
			var cur_vis := mini(items.size(), int(_market_stall.get("visible_count", 0)) + 1)
			if _world_structures != null and is_instance_valid(_world_structures):
				_world_structures.set_market_stall_open(_market_stall, true, cur_vis)
			if cur_vis >= items.size():
				_market_task = ""
				is_working = true
				market_cycles_completed += 1
				_play_anim("Idle")
			else:
				_market_task = "unpack_to_storage"
		else:
			_play_anim("Tragen")
		return true
	elif _market_task == "unpack_to_storage":
		prop.visible = false
		if _move_toward_point(storage_p, delta, false, 1.0):
			_market_task = "unpack_to_counter"
			prop.visible = true
		return true
	return false


# --- Etappe 8: Laternenmeisterin (strikt nach Eriks Regel: morgens 06:00 AN, abends 18:30 AUS!) ---
var _lantern_route: Array[Dictionary] = []
var _lantern_idx: int = 0
var _lantern_round_active: bool = false
var _lantern_target_lit: bool = false
var _lantern_op_timer: float = 0.0
var lantern_toggles_completed: int = 0
var lantern_toggle_log: Array[Dictionary] = []


func set_lantern_route(lanterns: Array[Dictionary]) -> void:
	_lantern_route = lanterns.duplicate()


func trigger_lantern_round(turn_on: bool) -> bool:
	if _lantern_route.is_empty() or is_dead:
		return false
	if is_sleeping:
		_exit_sleep_pose()
	stop_sitting()
	_lantern_round_active = true
	_lantern_target_lit = turn_on
	_lantern_idx = 0
	_lantern_op_timer = 0.0
	is_working = false
	set_tool_stowed(true)
	return true


func is_lantern_round_active() -> bool:
	return _lantern_round_active


func _step_lantern_round(delta: float) -> bool:
	if not _lantern_round_active or _lantern_idx >= _lantern_route.size():
		_lantern_round_active = false
		return false
	var le: Dictionary = _lantern_route[_lantern_idx]
	var sp: Vector3 = le.get("stand_pos", le.get("pos", Vector3.ZERO)) as Vector3
	if _lantern_op_timer > 0.0:
		_lantern_op_timer -= delta
		_play_anim("Laterne_Bedienen")
		var lp: Vector3 = le.get("pos", sp) as Vector3
		var tl := lp - global_position
		if Vector2(tl.x, tl.z).length_squared() > 0.01:
			rotation.y = atan2(tl.x, tl.z)
		if _lantern_op_timer <= 0.0:
			if _world_structures != null and is_instance_valid(_world_structures):
				_world_structures.set_lantern_lit(le, _lantern_target_lit)
			lantern_toggles_completed += 1
			lantern_toggle_log.append({
				"lantern_id": str(le.get("lantern_id", "")),
				"lit": _lantern_target_lit,
				"time_sec": Time.get_ticks_msec() / 1000.0,
			})
			_lantern_idx += 1
			if _lantern_idx >= _lantern_route.size():
				_lantern_round_active = false
		return true
	if _move_toward_point(sp, delta, false, 1.0):
		_lantern_op_timer = 1.4
		_play_anim("Laterne_Bedienen", true)
	return true
