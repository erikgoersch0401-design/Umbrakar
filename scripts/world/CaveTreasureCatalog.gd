class_name CaveTreasureCatalog
extends RefCounted

## Katalog der 6 unterirdischen Welt-Schaetze fuer Umbrakar: Hollow (Phase 3, Etappe 5).
## Reine Welt-Assets ohne Phase-4-Loot-UI: Kristallcluster, Seltenes Mineral, Versteinerte Reste,
## Altes Lager / Werkzeugreste, Umbra-Relikt, Tiefen-Geode.

const TREASURE_IDS := [
	"kristallcluster",
	"seltenes_mineral",
	"versteinerte_reste",
	"altes_lager",
	"umbra_relikt",
	"tiefen_geode"
]

const TREASURES := {
	"kristallcluster": {
		"name": "Kristallcluster",
		"cave": "orvex",
		"color": Color(0.42, 0.90, 0.98),
		"glow": Color(0.22, 0.80, 0.96), "glow_energy": 1.15
	},
	"seltenes_mineral": {
		"name": "Seltenes Mineral",
		"cave": "faust",
		"color": Color(0.76, 0.42, 0.92),
		"glow": Color(0.62, 0.28, 0.88), "glow_energy": 0.90
	},
	"versteinerte_reste": {
		"name": "Versteinerte Reste",
		"cave": "faust",
		"color": Color(0.72, 0.66, 0.56),
		"glow": Color(0.0, 0.0, 0.0), "glow_energy": 0.0
	},
	"altes_lager": {
		"name": "Altes Lager / Werkzeugreste",
		"cave": "faust",
		"color": Color(0.48, 0.34, 0.22),
		"glow": Color(0.95, 0.55, 0.18), "glow_energy": 0.38
	},
	"umbra_relikt": {
		"name": "Umbra-Relikt",
		"cave": "orvex",
		"color": Color(0.18, 0.20, 0.36),
		"glow": Color(0.54, 0.36, 1.0), "glow_energy": 1.55
	},
	"tiefen_geode": {
		"name": "Tiefen-Geode",
		"cave": "orvex",
		"color": Color(0.28, 0.26, 0.32),
		"glow": Color(0.32, 0.94, 0.78), "glow_energy": 1.25
	}
}

static var _mesh_cache: Dictionary = {}


static func get_all_treasures() -> Array[String]:
	var out: Array[String] = []
	for id in TREASURE_IDS:
		out.append(str(id))
	return out


static func get_treasure_info(tid: String) -> Dictionary:
	return TREASURES.get(tid, TREASURES["kristallcluster"])


static func pick_treasure_for_cave(cave_type: String, hash_val: int) -> String:
	var cands: Array[String] = []
	for tid in TREASURE_IDS:
		if str(TREASURES[tid]["cave"]) == cave_type:
			cands.append(str(tid))
	if cands.is_empty():
		return TREASURE_IDS[posmod(hash_val, TREASURE_IDS.size())]
	return cands[posmod(hash_val, cands.size())]


static func build_treasure_mesh(tid: String) -> ArrayMesh:
	if _mesh_cache.has(tid):
		return _mesh_cache[tid]
	var info := get_treasure_info(tid)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	match tid:
		"kristallcluster", "seltenes_mineral":
			for i in 5:
				var a := TAU * float(i) / 5.0
				HollowFoliage._add_prism_shard(st, Vector3(cos(a) * 0.16, 0.0, sin(a) * 0.16), Vector3(cos(a) * 0.38, 0.92, sin(a) * 0.38).normalized(), 0.14, 0.68 + float(i % 2) * 0.32)
		"umbra_relikt":
			HollowFoliage._add_box_taper(st, Vector3.ZERO, 0.36, 0.36, 0.14, 0.14, 1.55)
			HollowFoliage._add_prism_shard(st, Vector3(0.0, 1.48, 0.0), Vector3.UP, 0.18, 0.62)
		"tiefen_geode":
			HollowFoliage._add_prism_shard(st, Vector3(-0.18, 0.0, 0.0), Vector3(-0.3, 0.95, 0.1).normalized(), 0.38, 0.64)
			HollowFoliage._add_prism_shard(st, Vector3(0.18, 0.0, 0.06), Vector3(0.32, 0.94, -0.1).normalized(), 0.34, 0.58)
		"altes_lager":
			HollowFoliage._add_box_taper(st, Vector3(-0.32, 0.0, -0.22), 0.34, 0.24, 0.34, 0.24, 0.38)
			HollowFoliage._add_branch(st, Vector3(0.15, 0.0, 0.18), Vector3(0.55, 0.68, -0.15), 0.04, 0.03)
		_:
			# versteinerte_reste
			for i in 4:
				var x := float(i) * 0.26 - 0.38
				HollowFoliage._add_prism_shard(st, Vector3(x, 0.0, 0.0), Vector3(0.12, 0.95, sin(float(i)) * 0.35).normalized(), 0.09, 0.42)

	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = info["color"]
	mat.roughness = 0.28 if float(info["glow_energy"]) > 0.5 else 0.82
	mat.metallic = 0.45 if tid == "umbra_relikt" else 0.12
	var ge := float(info["glow_energy"])
	if ge > 0.01:
		mat.emission_enabled = true
		mat.emission = info["glow"]
		mat.emission_energy_multiplier = ge
	st.set_material(mat)
	var mesh := st.commit()
	_mesh_cache[tid] = mesh
	return mesh
