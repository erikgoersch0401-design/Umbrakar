class_name OreCatalog
extends RefCounted

## Katalog der 7 unterirdischen Erze fuer Umbrakar: Hollow (Phase 3, Etappe 5).
## Streng nach Tiefe, Hoehlentyp und Seltenheit geregelt. Umbrakit ist tief-Orvex-exklusiv!

const ORE_IDS := ["kohle", "kupfer", "eisen", "silber", "gold", "kristall", "umbrakit"]

const ORES := {
	"kohle": {
		"name": "Kohle",
		"min_y": 24, "max_y": 75,
		"caves": ["faust", "fels", "orvex", "surface"],
		"rarity": "Häufig", "weight": 34,
		"color": Color(0.14, 0.14, 0.16),
		"glow": Color(0.0, 0.0, 0.0), "glow_energy": 0.0
	},
	"kupfer": {
		"name": "Kupfer",
		"min_y": 22, "max_y": 64,
		"caves": ["faust", "fels", "surface"],
		"rarity": "Häufig", "weight": 26,
		"color": Color(0.76, 0.44, 0.24),
		"glow": Color(0.32, 0.16, 0.08), "glow_energy": 0.12
	},
	"eisen": {
		"name": "Eisen",
		"min_y": 8, "max_y": 56,
		"caves": ["faust", "fels", "tiefenfels", "orvex"],
		"rarity": "Mittel", "weight": 20,
		"color": Color(0.56, 0.58, 0.62),
		"glow": Color(0.18, 0.20, 0.24), "glow_energy": 0.08
	},
	"silber": {
		"name": "Silber",
		"min_y": -10, "max_y": 44,
		"caves": ["faust", "tiefenfels", "orvex"],
		"rarity": "Selten", "weight": 10,
		"color": Color(0.84, 0.88, 0.94),
		"glow": Color(0.45, 0.55, 0.72), "glow_energy": 0.22
	},
	"gold": {
		"name": "Gold",
		"min_y": -24, "max_y": 36,
		"caves": ["tiefenfels", "orvex", "kristalltiefe", "feuerhoehle"],
		"rarity": "Selten", "weight": 6,
		"color": Color(0.95, 0.76, 0.24),
		"glow": Color(0.85, 0.62, 0.14), "glow_energy": 0.35
	},
	"kristall": {
		"name": "Kristall",
		"min_y": -28, "max_y": 48,
		"caves": ["orvex", "faust", "kristalltiefe"],
		"rarity": "Sehr selten", "weight": 3,
		"color": Color(0.46, 0.90, 0.98),
		"glow": Color(0.24, 0.82, 0.96), "glow_energy": 0.85
	},
	"umbrakit": {
		"name": "Umbrakit",
		"min_y": -32, "max_y": 28,
		"caves": ["orvex", "kristalltiefe"],
		"rarity": "Ultra-selten (Orvex & Kristalltiefe)", "weight": 1,
		"color": Color(0.22, 0.18, 0.44),
		"glow": Color(0.48, 0.32, 0.96), "glow_energy": 1.35
	}
}

static var _mesh_cache: Dictionary = {}


static func get_all_ores() -> Array[String]:
	var out: Array[String] = []
	for id in ORE_IDS:
		out.append(str(id))
	return out


static func get_ore_info(ore_id: String) -> Dictionary:
	return ORES.get(ore_id, ORES["kohle"])


static func can_spawn_in(ore_id: String, y: int, cave_type: String) -> bool:
	if not ORES.has(ore_id):
		return false
	var info: Dictionary = ORES[ore_id]
	if y < int(info["min_y"]) or y > int(info["max_y"]):
		return false
	var allowed: Array = info["caves"]
	return cave_type in allowed


static func pick_ore_for_depth(y: int, cave_type: String, hash_val: int) -> String:
	var cands: Array[String] = []
	var total_w := 0
	for ore_id in ORE_IDS:
		if can_spawn_in(str(ore_id), y, cave_type):
			cands.append(str(ore_id))
			total_w += int(ORES[ore_id]["weight"])
	if cands.is_empty():
		return ""
	var roll := posmod(hash_val, maxi(1, total_w))
	var acc := 0
	for ore_id in cands:
		acc += int(ORES[ore_id]["weight"])
		if roll < acc:
			return ore_id
	return cands[0]


static func build_ore_vein_mesh(ore_id: String) -> ArrayMesh:
	if _mesh_cache.has(ore_id):
		return _mesh_cache[ore_id]
	var info := get_ore_info(ore_id)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Mehrere kantige Erz-Adern aus einem kompakten Felsblock herausragend
	var shards := [
		[Vector3(-0.22, 0.05, 0.12), Vector3(0.32, 0.92, 0.22).normalized(), 0.22, 0.56],
		[Vector3(0.24, 0.02, -0.08), Vector3(-0.28, 0.94, 0.18).normalized(), 0.18, 0.44],
		[Vector3(0.0, 0.0, 0.20), Vector3(0.08, 0.98, 0.14).normalized(), 0.25, 0.62],
	]
	for s in shards:
		HollowFoliage._add_prism_shard(st, s[0], s[1], float(s[2]), float(s[3]))
	st.generate_normals()

	var mat := StandardMaterial3D.new()
	mat.albedo_color = info["color"]
	mat.metallic = 0.68 if ore_id != "kohle" else 0.10
	mat.roughness = 0.24 if (ore_id == "kristall" or ore_id == "umbrakit") else (0.36 if ore_id == "gold" or ore_id == "silber" else 0.72)
	var g_en := float(info["glow_energy"])
	if g_en > 0.01:
		mat.emission_enabled = true
		mat.emission = info["glow"]
		mat.emission_energy_multiplier = g_en
	st.set_material(mat)
	var mesh := st.commit()
	_mesh_cache[ore_id] = mesh
	return mesh
