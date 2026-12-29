class_name BiomeRockCatalog
extends RefCounted

## Katalog mit 11 Biom-Katalogen x 40 eindeutig benannten Gesteinen = 440 Gesteine (Phase 3 Etappe 2).
## Alle 440 Gesteine teilen sich 10 effiziente 3D-Archetypen (GPU-Instancing per MultiMesh),
## unterscheiden sich aber klar in Form, Farbe, Rauheit, Ueberzug (Moos/Quarz/Asche/Metall) und Glimmer.

const ALL_BIOME_KEYS := [
	"fichtenwald", "buchenwald", "strand", "berg",
	"glimmer", "futuro", "kristallstrand", "ascheforst",
	"feuerhoehle", "sandgebirge", "zwergenwald"
]

const SHAPES := [
	"boulder", "granite", "basalt", "sandstone", "slate",
	"pebble", "crystal_cluster", "monolith", "spire", "slab_flat"
]

const ROCK_NAMES := {
	"fichtenwald": [
		"Moosgranit", "Tannenschiefer", "Harzsandstein", "Waldbasalt", "Wurzelfels",
		"Farnkalk", "Schattengneis", "Nadelquarz", "Tiefwald-Findling", "Hügelpophyr",
		"Flechtenfels", "Kaltquarzit", "Harzbrocken", "Moränenstein", "Feuchtschiefer",
		"Kieferngranit", "Waldboden-Platte", "Eisengrauwacke", "Bachgneis", "Rindenkalk",
		"Bemooster Dolomit", "Urwald-Block", "Nebelschiefer", "Quarzader-Fels", "Dunkelfindling",
		"Moorstein", "Forstsandstein", "Kupferflechten-Fels", "Glimmergneis", "Grüngranit",
		"Wetterfels", "Zweigkalk", "Schattenschiefer", "Harzquarz", "Kieselfindling",
		"Kaltbasalt", "Baumwurzel-Platte", "Nordgrauwacke", "Moosbrocken", "Wald-Feldspat"
	],
	"buchenwald": [
		"Buchenkalk", "Laubgranit", "Goldsandstein", "Herbstgneis", "Moosmergel",
		"Lindenkalkstein", "Eichenfels", "Humusplatte", "Wiesenfindling", "Warmquarzit",
		"Braunfeldspat", "Kreidekalk", "Flussmergel", "Laubwald-Schiefer", "Sonnengranit",
		"Tonstein-Platte", "Ahorn-Findling", "Silberbirken-Quarz", "Gelbsandstein", "Ockerfels",
		"Marmor-Sprenkel", "Waldlehm-Block", "Sattmoos-Granit", "Buchen-Dolomit", "Weichkalk",
		"Kastanien-Porphyr", "Rostsandstein", "Lichtenfels", "Bodenmergel", "Tafelkalk",
		"Eschen-Gneis", "Hasel-Schiefer", "Glimmermergel", "Kieskalk", "Feldstein-Hell",
		"Hain-Findling", "Wurzelmergel", "Tal-Quarzit", "Sandmergel", "Sommergranit"
	],
	"strand": [
		"Seesandstein", "Strandkiesel", "Muschelkalk", "Brandungsbasalt", "Salzgranit",
		"Dünenquarz", "Gezeiten-Schiefer", "Flutkiesel", "Riffkalk", "Uferfindling",
		"Gischtfels", "Meeresgneis", "Schalenmergel", "Nasser Kiesel", "Wattplatte",
		"Küstendolomit", "Bernstein-Sandstein", "Graukiesel", "Wellenstein", "Treibholz-Kalk",
		"Sandbank-Block", "Salzkruste-Fels", "Meerespophyr", "Klippen-Basalt", "Kieselbank-Stein",
		"Schaumkalk", "Strand-Quarzit", "Ocker-Kiesel", "Bucht-Schiefer", "Lagunen-Mergel",
		"Südstrand-Granit", "Feuchtsand-Platte", "Korallen-Kalk", "Algenfels", "Ebbe-Findling",
		"Brandungs-Quarz", "Ufer-Grauwacke", "Küstengneis", "Steilstrand-Fels", "Sand-Feldspat"
	],
	"berg": [
		"Alpengranit", "Gipfelgneis", "Steilbasalt", "Grat-Schiefer", "Schneequarz",
		"Felsband-Dolomit", "Kamm-Porphyr", "Eisspalten-Fels", "Geröllbrocken", "Hochland-Granit",
		"Lawinen-Block", "Zackenschiefer", "Kalkzacke", "Schrofen-Fels", "Nebelgrat-Stein",
		"Massiv-Quarzit", "Kluftbasalt", "Hornfels", "Gletscher-Findling", "Kaltgneis",
		"Schieferturm", "Bergkristall-Fels", "Rotporphyr", "Blauschiefer", "Gipfel-Kalk",
		"Erosionstafel", "Felsrippe", "Spitzgranit", "Geröllplatte", "Karr-Kalk",
		"Berg-Diorit", "Nordwand-Basalt", "Frostschiefer", "Alpen-Feldspat", "Firnstein",
		"Schatten-Diorit", "Wolkengneis", "Steinschlag-Block", "Hochkamm-Zacke", "Urgestein-Kern"
	],
	"glimmer": [
		"Äther-Kristall", "Glimmerschiefer", "Mondglas-Quarz", "Cyan-Druse", "Prismen-Fels",
		"Schimmer-Spath", "Polar-Glimmer", "Nebelquarz", "Lichtader-Stein", "Sternen-Glas",
		"Violett-Kristall", "Spiegel-Schiefer", "Aura-Granit", "Tieflicht-Druse", "Seelen-Quarz",
		"Opal-Brocken", "Frostglimmer", "Himmels-Spath", "Nachtkristall", "Azur-Zacke",
		"Iris-Quarzit", "Schleier-Glas", "Flusslicht-Stein", "Kaltfeuer-Druse", "Mond-Schiefer",
		"Silberglimmer", "Türkis-Kristall", "Echo-Quarz", "Zaubersandstein", "Amethyst-Cluster",
		"Saphir-Splitter", "Traum-Basalt", "Klang-Kristall", "Polarlicht-Platte", "Glimmer-Findling",
		"Blau-Opal", "Kristall-Rinde", "Glaswurzel-Stein", "Nachtglanz-Druse", "Äther-Platte"
	],
	"futuro": [
		"Titan-Monolith", "Graphit-Platte", "Cyan-Leitstein", "Hex-Basalt", "Vektor-Schiefer",
		"Karbon-Block", "Relikt-Obelisk", "Stahl-Gneis", "Plasma-Ader", "Raster-Platte",
		"Quanten-Quarz", "Chrom-Findling", "Modul-Fels", "Sekundär-Säule", "Netz-Granit",
		"Silizium-Stein", "Kobalt-Monolith", "Energie-Kernfels", "Antennen-Schiefer", "Prisma-Block",
		"Daten-Platte", "Kaltlicht-Pfeiler", "Orbital-Schlacke", "Keramik-Platte", "Polygon-Fels",
		"Aktor-Basalt", "Schaltkreis-Stein", "Titan-Säule", "Impuls-Quarz", "Nullpunkt-Fels",
		"Bunker-Platte", "Sektor-Block", "Legierungs-Brocken", "Phase-Monolith", "Sonden-Sockel",
		"Matrix-Schiefer", "Kryo-Metallstein", "Anoden-Säule", "Nexus-Platte", "Futuro-Kern"
	],
	"kristallstrand": [
		"Weißquarz-Druse", "Perlmutt-Stein", "Aquamarin-Kiesel", "Sonnenglas-Sandstein", "VIP-Kristall",
		"Diamant-Kiesel", "Lagunen-Quarz", "Mondstrand-Fels", "Salzkristall-Cluster", "Smaragd-Uferstein",
		"Opal-Kiesel", "Lichtsand-Platte", "Turmalin-Brocken", "Eisquarz-Zacke", "Azur-Muschelkalk",
		"Beryll-Findling", "Spiegel-Kiesel", "Alabaster-Fels", "Schnee-Sandstein", "Pracht-Quarz",
		"Edel-Schiefer", "Kristall-Koralle", "Elfenbein-Kalk", "Glitzer-Granit", "Meeres-Diamant",
		"Seiden-Quarz", "Türkis-Kiesel", "Sternsand-Block", "Heller Dolomit", "Reinquarz-Platte",
		"Zirkon-Cluster", "Marmor-Kiesel", "Strahlen-Kalk", "Kristall-Gischtstein", "Perlen-Findling",
		"Azur-Alabaster", "Weißgold-Quarzit", "Licht-Riffstein", "Klarwasser-Druse", "Sand-Saphir"
	],
	"ascheforst": [
		"Schlacken-Basalt", "Asche-Schiefer", "Kohle-Granit", "Glutader-Fels", "Brand-Findling",
		"Obsidian-Splitter", "Vulkan-Bombe", "Ruß-Platte", "Schwefel-Stein", "Rauch-Porphyr",
		"Bims-Brocken", "Verkohlter Kalk", "Lava-Kruste", "Hitzesandstein", "Feuer-Säule",
		"Kohlestaub-Block", "Aschen-Dolomit", "Funken-Gneis", "Schmelz-Platte", "Krater-Fels",
		"Glut-Zacke", "Dunkel-Schlacke", "Brandnarben-Stein", "Glüh-Basalt", "Zunder-Schiefer",
		"Pech-Granit", "Magma-Rissfels", "Verbrannter Quarz", "Ascherippe", "Vulkan-Zacke",
		"Glutkern-Brocken", "Hütten-Schlacke", "Schwarztuff", "Rost-Obsidian", "Schmiedefels",
		"Hitzekluft-Platte", "Grauasche-Findling", "Feuerstein-Schwarz", "Brand-Basalt", "Seng-Gneis"
	],
	"feuerhoehle": [
		"Magma-Basalt", "Obsidian-Zacke", "Glutkern-Fels", "Lava-Schiefer", "Schwefel-Druse",
		"Pyroklast-Block", "Feuerkrusten-Stein", "Krater-Obsidian", "Schlacken-Zacke", "Glut-Diorit",
		"Vulkanglas-Platte", "Caldera-Granit", "Magmaader-Fels", "Aschen-Tuff", "Basaltsäule-Rot",
		"Schmelz-Gneis", "Fumarolen-Stein", "Feuerspath", "Glutquarz", "Lavabombe-Groß",
		"Dunkelmagma-Block", "Schwefelkruste", "Obsidian-Scherbe", "Hitzefels", "Krusten-Basalt",
		"Glut-Findling", "Magmarippe", "Vulkan-Porphyr", "Feuerhornstein", "Rauch-Obsidian",
		"Schlackenkern", "Lavastrom-Platte", "Tiefenglut-Fels", "Schwefel-Zacke", "Glüh-Tuff",
		"Basalt-Monolith", "Kohlenglut-Stein", "Pyro-Quarzit", "Höllenschiefer", "Feuerhöhlen-Kern"
	],
	"sandgebirge": [
		"Dünensandstein", "Wüstenquarz", "Ocker-Fels", "Windgrat-Stein", "Gold-Sandstein",
		"Rost-Schiefer", "Rotfels-Block", "Tafel-Sandstein", "Sahara-Quarzit", "Seng-Kalk",
		"Bernstein-Fels", "Dünen-Findling", "Hitzebasalt", "Kamm-Sandstein", "Kupfer-Sandfels",
		"Staub-Mergel", "Sonnen-Porphyr", "Riff-Sandstein", "Trocken-Schiefer", "Sand-Diorit",
		"Ocker-Platte", "Gelbquarzit", "Salz-Sandstein", "Erosions-Zacke", "Canyon-Granit",
		"Wüsten-Konglomerat", "Kluft-Sandstein", "Lehm-Platte", "Sandrippe", "Warm-Kalkstein",
		"Terrakotta-Fels", "Dünen-Kern", "Gips-Sandstein", "Ocker-Monolith", "Windschliff-Stein",
		"Rotquarz", "Sand-Feldspat", "Trocken-Granit", "Gratsand-Block", "Sonnengrat-Fels"
	],
	"zwergenwald": [
		"Zwergen-Granit", "Moos-Basalt", "Wurzel-Schiefer", "Uralt-Gneis", "Nebel-Kalk",
		"Pilz-Findling", "Modersandstein", "Tiefmoos-Fels", "Knorren-Quarz", "Eichen-Dolomit",
		"Dunkeltorf-Stein", "Sumpf-Schiefer", "Flechten-Granit", "Altwald-Platte", "Bach-Findling",
		"Humus-Kalk", "Zwergen-Quarzit", "Grün-Basalt", "Wurzel-Monolith", "Nebel-Findling",
		"Moor-Granit", "Tann-Gneis", "Krusten-Schiefer", "Wald-Serpentin", "Modrig-Kalk",
		"Farn-Platte", "Dunkelmoos-Quarz", "Baumstumpf-Fels", "Altmoor-Block", "Urfels-Zwerg",
		"Schatten-Dolomit", "Tau-Schiefer", "Wald-Diorit", "Moosader-Stein", "Gnarl-Granit",
		"Kiefer-Basalt", "Rinden-Findling", "Sattgrün-Gneis", "Tiefwurz-Platte", "Zwergenwald-Kern"
	]
}

static var _built: bool = false
static var _catalog: Dictionary = {}


static func _ensure_built() -> void:
	if _built:
		return
	_built = true
	for key in ALL_BIOME_KEYS:
		var names: Array = ROCK_NAMES[key]
		var list: Array[Dictionary] = []
		for i in names.size():
			list.append(_make_entry(key, i, str(names[i])))
		_catalog[key] = list


static func _make_entry(biome_key: String, idx: int, rock_name: String) -> Dictionary:
	var h := WorldSeed.fnv1a_32("%s::rock::%d::%s" % [biome_key, idx, rock_name])
	var f0 := float(h & 255) / 255.0
	var f1 := float((h >> 8) & 255) / 255.0
	var f2 := float((h >> 16) & 255) / 255.0
	var f3 := float((h >> 24) & 255) / 255.0

	var shape := "boulder"
	var base_col := Color(0.55, 0.57, 0.58)
	var rough := 0.88
	var coat := 0.42
	var coat_type := 0.0 # 0=Moos, 0.33=Quarz/Salz, 0.66=Asche, 1.0=Futuro-Metall
	var em_hue := 0.0
	var em_str := 0.0

	match biome_key:
		"fichtenwald":
			var pool := ["boulder", "granite", "slate", "slab_flat", "basalt", "pebble"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.46, 0.72, f0)
			var cool := (f1 - 0.35) * 0.05
			base_col = Color(lum - cool * 0.4, lum + 0.01, lum + cool)
			rough = lerpf(0.84, 0.95, f3)
			coat = lerpf(0.44, 0.80, f1)
			coat_type = 0.0
		"buchenwald":
			var pool := ["boulder", "granite", "sandstone", "slab_flat", "pebble", "slate"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.50, 0.76, f0)
			var warm := lerpf(0.02, 0.08, f1)
			base_col = Color(lum + warm, lum + warm * 0.45, lum - warm * 0.5)
			rough = lerpf(0.82, 0.94, f3)
			coat = lerpf(0.34, 0.68, f1)
			coat_type = 0.0
		"strand":
			var pool := ["pebble", "sandstone", "slab_flat", "boulder", "basalt"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.48, 0.76, f0)
			var warm := lerpf(0.0, 0.06, f1)
			base_col = Color(lum + warm, lum + warm * 0.55, lum - warm * 0.35)
			rough = lerpf(0.38, 0.68, f3) if shape == "pebble" else lerpf(0.68, 0.90, f3)
			coat = lerpf(0.05, 0.24, f1)
			coat_type = 0.33
		"berg":
			var pool := ["spire", "granite", "basalt", "slate", "boulder", "slab_flat"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.44, 0.74, f0)
			var cool := lerpf(0.01, 0.07, f1)
			base_col = Color(lum - cool * 0.4, lum, lum + cool)
			rough = lerpf(0.78, 0.95, f3)
			coat = lerpf(0.14, 0.48, f1)
			coat_type = 0.33 if f2 > 0.64 else 0.0
		"glimmer":
			var pool := ["crystal_cluster", "spire", "slate", "boulder", "monolith", "pebble"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.26, 0.56, f0)
			if idx % 3 == 0:
				base_col = Color(lum * 0.85, lum * 0.72, lum * 1.35) # Tief-Violett-Kristall
				em_hue = 0.35
			else:
				base_col = Color(lum * 0.58, lum * 1.15, lum * 1.38) # Cyan-Tuerkis-Kristall
				em_hue = 0.0
			rough = lerpf(0.18, 0.48, f3)
			coat = lerpf(0.14, 0.38, f1)
			coat_type = 0.33
			em_str = lerpf(0.45, 1.05, f2)
		"futuro":
			var pool := ["monolith", "basalt", "slab_flat", "slate", "spire"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.16, 0.38, f0)
			var cool := lerpf(0.03, 0.09, f1)
			base_col = Color(lum - 0.02, lum + cool * 0.35, lum + cool)
			rough = lerpf(0.26, 0.54, f3)
			coat = lerpf(0.15, 0.42, f1)
			coat_type = 1.0
			em_hue = 0.08 # Kaltes Cyan
			em_str = lerpf(0.40, 1.05, f1) if (idx % 2 == 0) else 0.12
		"kristallstrand":
			var pool := ["crystal_cluster", "pebble", "sandstone", "slab_flat", "boulder"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.72, 0.90, f0)
			var aqua := lerpf(0.0, 0.08, f1)
			base_col = Color(lum - aqua * 0.5, lum + aqua * 0.3, lum + aqua * 0.4)
			rough = lerpf(0.18, 0.48, f3)
			coat = lerpf(0.18, 0.42, f1)
			coat_type = 0.33
			em_hue = 0.16 # Aquamarin-Quarz
			em_str = lerpf(0.20, 0.62, f0)
		"ascheforst":
			var pool := ["basalt", "spire", "boulder", "slate", "slab_flat", "granite"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.12, 0.30, f0)
			var soot := (f1 - 0.5) * 0.03
			base_col = Color(lum + maxf(0.0, soot), lum, lum - maxf(0.0, soot) * 0.5)
			rough = lerpf(0.84, 0.98, f3)
			coat = lerpf(0.28, 0.64, f1)
			coat_type = 0.66 # Graue Asche
			em_hue = 0.85 # Warmes Glut-Orange
			em_str = lerpf(0.55, 1.25, f2) if (idx % 4 == 0) else 0.0
		"feuerhoehle":
			var pool := ["basalt", "spire", "crystal_cluster", "slab_flat", "monolith", "boulder"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.09, 0.24, f0)
			base_col = Color(lum * 1.18, lum * 0.78, lum * 0.72)
			rough = lerpf(0.52, 0.92, f3)
			coat = lerpf(0.10, 0.36, f1)
			coat_type = 0.66 # Schlacke/Asche
			em_hue = 0.82 if (idx % 2 == 0) else 0.90 # Glutrot / Magma-Orange
			em_str = lerpf(0.85, 1.65, f2)
		"sandgebirge":
			var pool := ["slab_flat", "sandstone", "slab_flat", "boulder", "pebble", "sandstone"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.54, 0.82, f0)
			var warm := lerpf(0.06, 0.16, f1)
			base_col = Color(lum + warm, lum + warm * 0.38, lum - warm * 0.85)
			rough = lerpf(0.76, 0.95, f3)
			coat = lerpf(0.06, 0.22, f1)
			coat_type = 0.33
		"zwergenwald":
			var pool := ["boulder", "granite", "slate", "slab_flat", "basalt", "pebble"]
			shape = pool[idx % pool.size()]
			var lum := lerpf(0.24, 0.48, f0)
			base_col = Color(lum * 0.88, lum * 1.06, lum * 0.82)
			rough = lerpf(0.82, 0.97, f3)
			coat = lerpf(0.52, 0.88, f1)
			coat_type = 0.0

	var sx := lerpf(0.68, 1.42, f0)
	var sy := lerpf(0.62, 1.36, f1)
	var sz := lerpf(0.68, 1.38, f2)
	if biome_key == "sandgebirge":
		sx *= 1.42
		sy *= 0.36
		sz *= 1.32
	return {
		"id": "%s_%02d" % [biome_key, idx + 1],
		"name": rock_name,
		"biome_key": biome_key,
		"shape": shape,
		"color": base_col,
		"roughness": rough,
		"coat_amount": coat,
		"coat_type": coat_type,
		"emissive_hue": em_hue,
		"emissive_strength": em_str,
		"scale_xyz": Vector3(sx, sy, sz)
	}


static func get_all_biome_keys() -> Array:
	return ALL_BIOME_KEYS.duplicate()


static func get_biome_rocks(biome_key: String) -> Array:
	_ensure_built()
	if _catalog.has(biome_key):
		return _catalog[biome_key]
	return _catalog["fichtenwald"]


static func get_total_rock_count() -> int:
	_ensure_built()
	var total := 0
	for k in ALL_BIOME_KEYS:
		total += (_catalog[k] as Array).size()
	return total


static func pick_rock(biome_id: int, hash_val: int) -> Dictionary:
	_ensure_built()
	var key := TerrainGenerator.get_biome_catalog_key(biome_id, hash_val)
	var arr: Array = _catalog.get(key, _catalog["fichtenwald"])
	return arr[posmod(hash_val, arr.size())]
