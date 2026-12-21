class_name HollowFoliage
extends RefCounted

## Prozedurale 3D-Vegetation fuer Umbrakar: Hollow (v0.8.0).
## Echte 2-Surface-Meshes:
##   Surface 0: verjuengte, gebogene 8-seitige Staemme, Wurzeln & Aeste mit 1K CC0-Rinden-PBR (oder Kristall/Metall/Kohle)
##   Surface 1: geschichtete, leicht gebogene Alpha-Cutout-Blatt-/Nadelkarten (oder Glasprismen/Glut/Cyan-Baender)
## 14 echte benannte Baumarten + 3 Klein/Tot + 4 exklusive Biom-Strukturen = 21 Eintraege + 8 benannte Blumen.

const REAL_TREE_SPECIES := [
	"spruce", "fir", "pine", "larch", "cedar",
	"beech", "oak", "birch", "maple", "ash_tree", "alder", "willow", "linden", "chestnut"
]
const CONIFER_TREES := ["spruce", "fir", "pine", "larch", "cedar"]
const BROADLEAF_TREES := ["beech", "oak", "birch", "maple", "ash_tree", "alder", "willow", "linden", "chestnut"]
const EXCLUSIVE_FLORA_TREES := ["glass_tree", "charred_tree", "futuro_pylon", "crystal_spire_shore"]

const TREE_SPECIES := [
	"spruce", "fir", "pine", "larch", "cedar",
	"beech", "oak", "birch", "maple", "ash_tree", "alder", "willow", "linden", "chestnut",
	"dead_tree", "sapling", "bush",
	"glass_tree", "charred_tree", "futuro_pylon", "crystal_spire_shore",
	"dwarf_oak", "dwarf_birch", "dwarf_pine", "ancient_gnarled",
	"burned_tree", "decayed_tree", "stump", "fallen_log", "root_cluster"
]
const TREE_LABELS := {
	"spruce": "Fichte",
	"fir": "Tanne",
	"pine": "Kiefer",
	"larch": "Lärche",
	"cedar": "Zeder",
	"beech": "Buche",
	"oak": "Eiche",
	"birch": "Birke",
	"maple": "Ahorn",
	"ash_tree": "Esche",
	"alder": "Erle",
	"willow": "Weide",
	"linden": "Linde",
	"chestnut": "Kastanie",
	"dead_tree": "Abgestorbener Baum",
	"sapling": "Setzling",
	"bush": "Busch",
	"glass_tree": "Glimmer-Glaspflanze",
	"charred_tree": "Verkohlter Baum",
	"futuro_pylon": "Futuro-Monolith",
	"crystal_spire_shore": "Strand-Kristall",
	"dwarf_oak": "Zwergeneiche",
	"dwarf_birch": "Zwergenbirke",
	"dwarf_pine": "Zwergenkiefer",
	"ancient_gnarled": "Uralter Knorrenbaum",
	"burned_tree": "Verbrannter Baum",
	"decayed_tree": "Vermoderter Baum",
	"stump": "Baumstumpf",
	"fallen_log": "Liegender Stamm",
	"root_cluster": "Wurzelwerk"
}

const FLOWER_TYPES := [
	"daisy", "rose", "dead_rose", "bluebell", "dandelion", "lavender", "poppy", "crystal_blossom"
]
const FLOWER_LABELS := {
	"daisy": "Gänseblümchen",
	"rose": "Rose",
	"dead_rose": "Abgestorbene Rose",
	"bluebell": "Glockenblume",
	"dandelion": "Löwenzahn",
	"lavender": "Lavendel",
	"poppy": "Mohnblume",
	"crystal_blossom": "Kristallblüte"
}

const GROUND_TYPES := [
	"grass_tuft", "fern", "wildflower", "reeds", "driftwood",
	"daisy", "rose", "dead_rose", "bluebell", "dandelion", "lavender", "poppy", "crystal_blossom",
	"glass_lotus", "ash_mound",
	"mushroom_cluster", "moss_patch", "fallen_leaves", "twigs", "dry_shrub"
]

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func get_tree_mesh(species: String) -> ArrayMesh:
	if _cache.has("tree_" + species):
		return _cache["tree_" + species]
	var mesh: ArrayMesh
	match species:
		"spruce": mesh = _build_spruce()
		"fir": mesh = _build_fir()
		"pine": mesh = _build_pine()
		"larch": mesh = _build_larch()
		"cedar": mesh = _build_cedar()
		"beech": mesh = _build_beech()
		"oak": mesh = _build_oak()
		"birch": mesh = _build_birch()
		"maple": mesh = _build_maple()
		"ash_tree": mesh = _build_ash_tree()
		"alder": mesh = _build_alder()
		"willow": mesh = _build_willow()
		"linden": mesh = _build_linden()
		"chestnut": mesh = _build_chestnut()
		"dead_tree": mesh = _build_dead_tree()
		"sapling": mesh = _build_sapling()
		"bush": mesh = _build_bush()
		"glass_tree": mesh = _build_glass_tree()
		"charred_tree": mesh = _build_charred_tree()
		"futuro_pylon": mesh = _build_futuro_pylon()
		"crystal_spire_shore": mesh = _build_crystal_spire_shore()
		"dwarf_oak": mesh = _build_dwarf_oak()
		"dwarf_birch": mesh = _build_dwarf_birch()
		"dwarf_pine": mesh = _build_dwarf_pine()
		"ancient_gnarled": mesh = _build_ancient_gnarled()
		"burned_tree": mesh = _build_burned_tree()
		"decayed_tree": mesh = _build_decayed_tree()
		"stump": mesh = _build_stump()
		"fallen_log": mesh = _build_fallen_log()
		"root_cluster": mesh = _build_root_cluster()
		_: mesh = _build_spruce()
	_cache["tree_" + species] = mesh
	return mesh


static func get_ground_mesh(kind: String) -> ArrayMesh:
	if _cache.has("ground_" + kind):
		return _cache["ground_" + kind]
	var mesh: ArrayMesh
	match kind:
		"grass_tuft": mesh = _build_grass_tuft()
		"fern": mesh = _build_fern()
		"wildflower": mesh = _build_wildflower()
		"reeds": mesh = _build_reeds()
		"driftwood": mesh = _build_driftwood()
		"daisy": mesh = _build_flower_cluster(Color(0.24, 0.44, 0.18), Color(0.96, 0.96, 0.92), Color(0.95, 0.80, 0.18), 0.0, 0.0)
		"rose": mesh = _build_flower_cluster(Color(0.18, 0.36, 0.16), Color(0.76, 0.12, 0.20), Color(0.42, 0.05, 0.08), 0.0, 0.0)
		"dead_rose": mesh = _build_flower_cluster(Color(0.22, 0.19, 0.17), Color(0.32, 0.25, 0.24), Color(0.16, 0.13, 0.12), 0.55, 0.0)
		"bluebell": mesh = _build_flower_cluster(Color(0.20, 0.42, 0.18), Color(0.24, 0.44, 0.92), Color(0.72, 0.84, 1.0), 0.22, 0.0)
		"dandelion": mesh = _build_flower_cluster(Color(0.26, 0.46, 0.18), Color(0.98, 0.82, 0.14), Color(0.84, 0.56, 0.08), 0.0, 0.0)
		"lavender": mesh = _build_lavender_cluster()
		"poppy": mesh = _build_flower_cluster(Color(0.22, 0.40, 0.18), Color(0.88, 0.16, 0.10), Color(0.12, 0.08, 0.08), 0.05, 0.0)
		"crystal_blossom": mesh = _build_flower_cluster(Color(0.68, 0.84, 0.86), Color(0.72, 0.98, 0.96), Color(0.96, 1.0, 1.0), 0.0, 0.85)
		"glass_lotus": mesh = _build_glass_lotus()
		"ash_mound": mesh = _build_ash_mound()
		"mushroom_cluster": mesh = _build_mushroom_cluster()
		"moss_patch": mesh = _build_moss_patch()
		"fallen_leaves": mesh = _build_fallen_leaves()
		"twigs": mesh = _build_twigs()
		"dry_shrub": mesh = _build_dry_shrub()
		_: mesh = _build_grass_tuft()
	_cache["ground_" + kind] = mesh
	return mesh


## --- Nadelbaeume (echte Rinde + gekreuzte Alpha-Cutout-Nadelkarten) ---

static func _build_spruce() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.34, 0.06, 11.4, 8, 0.16, 0.10)
	_add_roots(st_bark, 5, 1.05, 0.18)

	var tiers := 9
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(2.2, 10.1, frac)
		var span := lerpf(2.95, 0.78, pow(frac, 0.92))
		var count := 6 if t < 5 else (5 if t < 7 else 4)
		var ang_off := float(t) * 0.73
		for b in count:
			var ang := ang_off + TAU * float(b) / float(count) + sin(float(b * 3 + t)) * 0.12
			var dir := Vector3(cos(ang), -0.34 + frac * 0.16, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			var tip := start + dir * (span * 0.72)
			_add_branch(st_bark, start, tip, 0.08 * (1.0 - frac * 0.55), 0.022)
			# Haupt-Nadelkarte + schraeg gekreuzte Zusatzkarte fuer echte 3D-Dichte
			_add_card(st_leaf, start, dir, span * 0.78, span * 1.08, -0.18, 0.18)
			var side_roll := 0.58 if ((b + t) % 2 == 0) else -0.58
			_add_card(st_leaf, start.lerp(tip, 0.22), dir, span * 0.62, span * 0.88, side_roll, 0.14)
	# Feine weiche Spitze aus 3 gekreuzten Alpha-Karten (KEIN Kegel!)
	for k in 3:
		var ang := float(k) * (PI / 3.0)
		_add_upright_card(st_leaf, Vector3(0.0, 9.8, 0.0), ang, 1.35, 2.35, 0.08)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("spruce_bough", Color(0.95, 0.98, 0.92), 0.14, 2.0))


static func _build_fir() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.36, 0.07, 10.8, 8, 0.10, 0.06)
	_add_roots(st_bark, 5, 1.02, 0.19)

	var tiers := 8
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(2.0, 9.5, frac)
		var span := lerpf(3.15, 0.95, pow(frac, 0.88))
		var count := 6 if t < 4 else 5
		var off := float(t) * 0.61
		for b in count:
			var ang := off + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), -0.14 + frac * 0.12, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			_add_branch(st_bark, start, start + dir * (span * 0.70), 0.085 * (1.0 - frac * 0.5), 0.024)
			_add_card(st_leaf, start, dir, span * 0.84, span * 1.12, 0.12, 0.16)
			_add_card(st_leaf, start + Vector3(0.0, 0.18, 0.0), dir, span * 0.68, span * 0.92, -0.45, 0.14)
	for k in 3:
		_add_upright_card(st_leaf, Vector3(0.0, 9.1, 0.0), float(k) * (PI / 3.0), 1.45, 2.15, 0.06)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("fir_bough", Color(0.92, 0.96, 0.95), 0.13, 2.0))


static func _build_pine() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.31, 0.09, 11.2, 8, 0.42, 0.24)
	_add_roots(st_bark, 4, 0.90, 0.17)

	# Schirmkrone oben (hoher freier Stamm wie echte Wald-Kiefer)
	var boughs := 7
	for i in boughs:
		var ang := TAU * float(i) / float(boughs) + sin(float(i * 5)) * 0.18
		var y0 := lerpf(6.8, 9.4, float(i % 3) * 0.48)
		var blen := lerpf(2.5, 3.6, float((i * 7) % 5) / 4.0)
		var start := Vector3(0.18, y0, 0.10)
		var dir := Vector3(cos(ang), 0.30, sin(ang)).normalized()
		var tip := start + dir * blen
		_add_branch(st_bark, start, tip, 0.13, 0.04)
		for k in 3:
			var ka := ang + float(k - 1) * 0.55
			var kdir := Vector3(cos(ka), 0.16 + float(k % 2) * 0.18, sin(ka)).normalized()
			_add_card(st_leaf, start.lerp(tip, 0.45 + float(k) * 0.16), kdir, 2.55, 2.45, (float(k) - 1.0) * 0.48, 0.22)
	for k in 4:
		_add_upright_card(st_leaf, Vector3(0.22, 9.6, 0.12), float(k) * (PI / 4.0), 3.1, 2.4, 0.18)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("pine_bough", Color(1.0, 0.98, 0.90), 0.15, 3.0))


## --- Laubbaeume (verzweigte Staemme + luftige Alpha-Cutout-Blattkarten) ---

static func _build_oak() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.44, 0.16, 6.2, 8, 0.24, -0.14)
	_add_roots(st_bark, 6, 1.30, 0.26)

	var limbs := 6
	for i in limbs:
		var ang := TAU * float(i) / float(limbs) + sin(float(i * 3)) * 0.22
		var start := Vector3(0.10, lerpf(3.4, 5.2, float(i % 2) * 0.7), -0.05)
		var dir := Vector3(cos(ang), lerpf(0.38, 0.68, float(i % 3) * 0.42), sin(ang)).normalized()
		var blen := lerpf(2.8, 3.9, float((i * 5) % 4) / 3.0)
		var tip := start + dir * blen
		_add_branch(st_bark, start, tip, 0.20, 0.055)
		# Sekundaere Aeste + Blattkarten-Cluster
		for sub in 4:
			var sa := ang + (float(sub) - 1.5) * 0.65
			var sdir := Vector3(cos(sa), lerpf(0.08, 0.55, float(sub % 2)), sin(sa)).normalized()
			var sbase := start.lerp(tip, 0.42 + float(sub) * 0.18)
			_add_card(st_leaf, sbase, sdir, 2.75, 2.75, (float(sub) - 1.5) * 0.45, 0.28)
			_add_upright_card(st_leaf, sbase + Vector3(0.0, -0.35, 0.0), sa + 0.4, 2.45, 2.45, 0.22)
	for k in 5:
		_add_upright_card(st_leaf, Vector3(0.0, 5.8, 0.0), float(k) * (TAU / 5.0), 3.3, 2.95, 0.26)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.74, 0.80, 0.66), 0.16, 2.4))


static func _build_birch() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.21, 0.05, 10.6, 8, 0.34, 0.16)
	_add_roots(st_bark, 4, 0.62, 0.13)

	var branches := 10
	for i in branches:
		var frac := float(i) / float(branches - 1)
		var ang := float(i) * 2.39996
		var y := lerpf(4.0, 9.2, frac)
		var start := Vector3(0.18 * frac, y, 0.08 * frac)
		var dir := Vector3(cos(ang), lerpf(0.32, 0.56, frac), sin(ang)).normalized()
		var blen := lerpf(2.3, 1.25, frac)
		var tip := start + dir * blen
		_add_branch(st_bark, start, tip, 0.06, 0.018)
		_add_card(st_leaf, start.lerp(tip, 0.35), dir, 2.15, 2.25, 0.35, 0.20)
		_add_upright_card(st_leaf, tip + Vector3(0.0, -0.55, 0.0), ang, 2.05, 2.15, 0.16)
	for k in 3:
		_add_upright_card(st_leaf, Vector3(0.28, 9.2, 0.12), float(k) * (PI / 3.0), 2.15, 2.45, 0.18)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(true), st_leaf, HollowMaterials.get_foliage_card_material("birch_leaves", Color(0.80, 0.84, 0.68), 0.20, 2.6))


static func _build_willow() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.40, 0.14, 5.8, 8, 0.72, 0.20)
	_add_roots(st_bark, 5, 1.18, 0.22)

	var limbs := 7
	for i in limbs:
		var ang := TAU * float(i) / float(limbs)
		var start := Vector3(0.45, 4.4, 0.12)
		var dir := Vector3(cos(ang), 0.42, sin(ang)).normalized()
		var tip := start + dir * 3.1
		_add_branch(st_bark, start, tip, 0.16, 0.04)
		# Haengende Weiden-Zweige nur aus der oberen Krone (kein Boden-Vorhang!)
		for d in 3:
			var hang_top := start.lerp(tip, 0.48 + float(d) * 0.24) + Vector3(0.0, 0.28, 0.0)
			var h_len := lerpf(1.85, 2.55, float((i + d) % 3) * 0.45)
			var flare_dir := Vector3(cos(ang) * 0.22, -0.96, sin(ang) * 0.22).normalized()
			_add_card(st_leaf, hang_top, flare_dir, 1.65, h_len, (float(d) - 1.0) * 0.35, 0.16)
	for k in 4:
		_add_upright_card(st_leaf, Vector3(0.45, 4.9, 0.12), float(k) * (PI / 4.0), 2.8, 1.85, 0.22)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(true), st_leaf, HollowMaterials.get_foliage_card_material("willow_fronds", Color(0.66, 0.74, 0.56), 0.24, 2.4))


static func _build_dead_tree() -> ArrayMesh:
	var st_bark := _new_st()
	_add_trunk(st_bark, 0.29, 0.07, 7.6, 8, 0.48, -0.22)
	_add_roots(st_bark, 5, 1.05, 0.19)
	for i in 5:
		var ang := float(i) * 1.38 + 0.3
		var y := lerpf(2.8, 6.2, float(i) / 4.0)
		var start := Vector3(0.24, y, -0.10)
		var dir := Vector3(cos(ang), lerpf(0.18, 0.52, float(i % 2)), sin(ang)).normalized()
		_add_branch(st_bark, start, start + dir * lerpf(1.9, 1.0, float(i) / 4.0), 0.085, 0.018)
	st_bark.generate_normals()
	var mesh := st_bark.commit()
	mesh.surface_set_material(0, HollowMaterials.get_bark_material(false))
	return mesh


static func _build_sapling() -> ArrayMesh:
	# Echte kleine Mini-Fichte (keine flache Speer-Karte!)
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.08, 0.02, 2.75, 6, 0.04, 0.02)
	var tiers := 3
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(0.65, 2.05, frac)
		var span := lerpf(1.05, 0.45, frac)
		var count := 4 if t < 2 else 3
		for b in count:
			var ang := float(t) * 0.78 + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), -0.22 + frac * 0.15, sin(ang)).normalized()
			_add_card(st_leaf, Vector3(0.0, y, 0.0), dir, span * 0.85, span * 1.12, -0.15, 0.10)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("spruce_bough", Color(0.76, 0.82, 0.70), 0.18, 0.5))


static func _build_bush() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	for i in 4:
		var ang := float(i) * (TAU / 4.0)
		_add_branch(st_bark, Vector3(0.0, 0.0, 0.0), Vector3(cos(ang) * 0.42, 0.58, sin(ang) * 0.42), 0.045, 0.016)
	for i in 8:
		var ang := float(i) * (TAU / 8.0) + 0.25
		var dir := Vector3(cos(ang), 0.42 + float(i % 2) * 0.22, sin(ang)).normalized()
		_add_card(st_leaf, Vector3(cos(ang) * 0.12, 0.12, sin(ang) * 0.12), dir, 1.38, 1.24, (float(i % 3) - 1.0) * 0.35, 0.22)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.68, 0.76, 0.60), 0.16, 0.1))


## --- Bodenbewuchs (Alpha-Cutout-Karten + Treibholz mit echter Rinde) ---

static func _build_grass_tuft() -> ArrayMesh:
	var st := _new_st()
	for i in 4:
		var ang := float(i) * (PI / 4.0) + 0.15
		_add_upright_card(st, Vector3(0.0, 0.0, 0.0), ang, 1.05, 0.92, 0.16)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, HollowMaterials.get_foliage_card_material("grass_blades", Color(0.76, 0.82, 0.66), 0.22, 0.05))
	return m


static func _build_fern() -> ArrayMesh:
	var st := _new_st()
	for i in 7:
		var ang := float(i) * (TAU / 7.0)
		var dir := Vector3(cos(ang), 0.52, sin(ang)).normalized()
		_add_card(st, Vector3(0.0, 0.05, 0.0), dir, 0.88, 1.32, 0.0, 0.28)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, HollowMaterials.get_foliage_card_material("fern_frond", Color(0.95, 1.02, 0.90), 0.18, 0.05))
	return m


static func _build_wildflower() -> ArrayMesh:
	var st := _new_st()
	for i in 3:
		_add_upright_card(st, Vector3(0.0, 0.0, 0.0), float(i) * (PI / 3.0), 1.08, 0.98, 0.12)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, HollowMaterials.get_foliage_card_material("reeds_flowers", Color(1.0, 1.0, 0.96), 0.20, 0.05))
	return m


static func _build_reeds() -> ArrayMesh:
	var st := _new_st()
	for i in 4:
		_add_upright_card(st, Vector3(0.0, 0.0, 0.0), float(i) * (PI / 4.0), 1.25, 1.85, 0.14)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, HollowMaterials.get_foliage_card_material("reeds_flowers", Color(0.92, 0.96, 0.86), 0.24, 0.1))
	return m


static func _build_driftwood() -> ArrayMesh:
	var st := _new_st()
	_add_branch(st, Vector3(-1.05, 0.10, -0.18), Vector3(1.12, 0.14, 0.22), 0.14, 0.07)
	_add_branch(st, Vector3(-0.20, 0.11, -0.05), Vector3(0.45, 0.30, -0.62), 0.08, 0.03)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, HollowMaterials.get_bark_material(true))
	return m


## --- Geometrie-Helfer mit sauberen UVs ---

static func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _commit_two_surface(st_bark: SurfaceTool, bark_mat: Material, st_leaf: SurfaceTool, leaf_mat: Material) -> ArrayMesh:
	st_bark.generate_normals()
	st_leaf.generate_normals()
	var mesh := st_bark.commit()
	mesh.surface_set_material(0, bark_mat)
	st_leaf.commit(mesh)
	mesh.surface_set_material(1, leaf_mat)
	return mesh


static func _add_trunk(st: SurfaceTool, r_bot: float, r_top: float, height: float, sides: int, bend_x: float, bend_z: float) -> void:
	var rings := 6
	for ry in rings:
		var t0 := float(ry) / float(rings)
		var t1 := float(ry + 1) / float(rings)
		var y0 := t0 * height
		var y1 := t1 * height
		var rr0 := lerpf(r_bot, r_top, pow(t0, 0.85))
		var rr1 := lerpf(r_bot, r_top, pow(t1, 0.85))
		var cx0 := bend_x * t0 * t0
		var cz0 := bend_z * t0 * t0
		var cx1 := bend_x * t1 * t1
		var cz1 := bend_z * t1 * t1
		var v0 := t0 * 2.5
		var v1 := t1 * 2.5
		for i in sides:
			var u0 := float(i) / float(sides)
			var u1 := float(i + 1) / float(sides)
			var a0 := TAU * u0
			var a1 := TAU * u1
			var p00 := Vector3(cx0 + cos(a0) * rr0, y0, cz0 + sin(a0) * rr0)
			var p10 := Vector3(cx0 + cos(a1) * rr0, y0, cz0 + sin(a1) * rr0)
			var p01 := Vector3(cx1 + cos(a0) * rr1, y1, cz1 + sin(a0) * rr1)
			var p11 := Vector3(cx1 + cos(a1) * rr1, y1, cz1 + sin(a1) * rr1)
			_emit_uv_quad(st, p00, p10, p11, p01, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))


static func _add_roots(st: SurfaceTool, count: int, reach: float, r_base: float) -> void:
	for i in count:
		var ang := TAU * float(i) / float(count)
		var p_in := Vector3(cos(ang) * 0.14, 0.52, sin(ang) * 0.14)
		var p_out := Vector3(cos(ang) * reach, -0.06, sin(ang) * reach)
		_add_branch(st, p_in, p_out, r_base, 0.04)


static func _add_branch(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float) -> void:
	var dir := b - a
	if dir.length_squared() < 0.0001:
		return
	var up := dir.normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up).normalized()
	var sides := 5
	for i in sides:
		var u0 := float(i) / float(sides)
		var u1 := float(i + 1) / float(sides)
		var a0 := TAU * u0
		var a1 := TAU * u1
		var d0 := side * cos(a0) + fwd * sin(a0)
		var d1 := side * cos(a1) + fwd * sin(a1)
		_emit_uv_quad(st, a + d0 * r0, a + d1 * r0, b + d1 * r1, b + d0 * r1,
			Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0))


## Gebogene Ast-/Blatt-Karte mit Basis bei `origin` und Ausrichtung entlang `dir` (UV y=1 unten -> y=0 Spitze)
static func _add_card(st: SurfaceTool, origin: Vector3, dir: Vector3, width: float, length: float, roll: float, arch: float) -> void:
	var fwd := dir.normalized()
	var right := fwd.cross(Vector3.UP if absf(fwd.y) < 0.92 else Vector3.RIGHT).normalized()
	var up := right.cross(fwd).normalized()
	if absf(roll) > 0.001:
		var cr := cos(roll)
		var sr := sin(roll)
		var nr := right * cr + up * sr
		up = up * cr - right * sr
		right = nr
	var hw := width * 0.5
	var p00 := origin - right * hw
	var p10 := origin + right * hw
	var mid := origin + fwd * (length * 0.52) + up * arch
	var pm0 := mid - right * hw
	var pm1 := mid + right * hw
	var tip := origin + fwd * length - up * (arch * 0.5)
	var pt0 := tip - right * hw
	var pt1 := tip + right * hw
	_emit_uv_quad(st, p00, p10, pm1, pm0, Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.48), Vector2(0.0, 0.48))
	_emit_uv_quad(st, pm0, pm1, pt1, pt0, Vector2(0.0, 0.48), Vector2(1.0, 0.48), Vector2(1.0, 0.0), Vector2(0.0, 0.0))


## Aufrechte, leicht gewoelbte Alpha-Karte (Basis unten bei `base_pos`)
static func _add_upright_card(st: SurfaceTool, base_pos: Vector3, yaw: float, width: float, height: float, bend: float) -> void:
	var right := Vector3(cos(yaw), 0.0, sin(yaw))
	var out := Vector3(-sin(yaw), 0.0, cos(yaw))
	var hw := width * 0.5
	var b0 := base_pos - right * hw
	var b1 := base_pos + right * hw
	var m0 := base_pos + Vector3(0.0, height * 0.5, 0.0) - right * hw + out * bend
	var m1 := base_pos + Vector3(0.0, height * 0.5, 0.0) + right * hw + out * bend
	var t0 := base_pos + Vector3(0.0, height, 0.0) - right * hw + out * (bend * 1.4)
	var t1 := base_pos + Vector3(0.0, height, 0.0) + right * hw + out * (bend * 1.4)
	_emit_uv_quad(st, b0, b1, m1, m0, Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.5), Vector2(0.0, 0.5))
	_emit_uv_quad(st, m0, m1, t1, t0, Vector2(0.0, 0.5), Vector2(1.0, 0.5), Vector2(1.0, 0.0), Vector2(0.0, 0.0))


## Haengende Karte (fuer Trauerweide, UV y=0 oben -> y=1 unten)
static func _add_hanging_card(st: SurfaceTool, top_pos: Vector3, yaw: float, width: float, height: float) -> void:
	var right := Vector3(cos(yaw), 0.0, sin(yaw))
	var hw := width * 0.5
	var t0 := top_pos - right * hw
	var t1 := top_pos + right * hw
	var b0 := top_pos + Vector3(0.0, -height, 0.0) - right * hw
	var b1 := top_pos + Vector3(0.0, -height, 0.0) + right * hw
	_emit_uv_quad(st, b0, b1, t1, t0, Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0))


static func _emit_uv_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		uva: Vector2, uvb: Vector2, uvc: Vector2, uvd: Vector2) -> void:
	st.set_uv(uva); st.add_vertex(a)
	st.set_uv(uvb); st.add_vertex(b)
	st.set_uv(uvc); st.add_vertex(c)
	st.set_uv(uva); st.add_vertex(a)
	st.set_uv(uvc); st.add_vertex(c)
	st.set_uv(uvd); st.add_vertex(d)


## --- 8 weitere echte Baumarten (v0.8.0: 14 benannte Arten insgesamt) ---

static func _build_larch() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.30, 0.05, 11.8, 8, 0.14, -0.08)
	_add_roots(st_bark, 5, 0.92, 0.16)
	var tiers := 8
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(2.8, 10.6, frac)
		var span := lerpf(2.45, 0.72, pow(frac, 0.95))
		var count := 5 if t < 5 else 4
		for b in count:
			var ang := float(t) * 0.85 + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), -0.22 + frac * 0.18, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			_add_branch(st_bark, start, start + dir * (span * 0.68), 0.065 * (1.0 - frac * 0.5), 0.018)
			_add_card(st_leaf, start, dir, span * 0.72, span * 0.98, 0.16, 0.18)
	for k in 3:
		_add_upright_card(st_leaf, Vector3(0.0, 10.2, 0.0), float(k) * (PI / 3.0), 1.15, 2.05, 0.06)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("pine_bough", Color(0.98, 0.92, 0.54), 0.16, 2.2))


static func _build_cedar() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.44, 0.10, 10.4, 8, -0.18, 0.14)
	_add_roots(st_bark, 6, 1.35, 0.25)
	var tiers := 6
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(3.2, 9.4, frac)
		var span := lerpf(3.85, 1.55, frac)
		var count := 6 if t < 4 else 5
		for b in count:
			var ang := float(t) * 0.52 + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), 0.06 + frac * 0.08, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			_add_branch(st_bark, start, start + dir * (span * 0.75), 0.11 * (1.0 - frac * 0.4), 0.03)
			_add_card(st_leaf, start, dir, span * 0.90, span * 1.08, 0.0, 0.10)
			_add_card(st_leaf, start + Vector3(0.0, 0.26, 0.0), dir, span * 0.76, span * 0.88, 0.28, 0.08)
	for k in 4:
		_add_upright_card(st_leaf, Vector3(0.0, 9.2, 0.0), float(k) * (PI / 4.0), 2.4, 1.65, 0.12)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("fir_bough", Color(0.68, 0.86, 0.74), 0.12, 2.2))


static func _build_beech() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.36, 0.12, 8.8, 8, 0.14, 0.08)
	_add_roots(st_bark, 5, 1.08, 0.20)
	var limbs := 7
	for i in limbs:
		var ang := TAU * float(i) / float(limbs) + 0.18
		var start := Vector3(0.06, lerpf(4.2, 6.8, float(i % 3) * 0.45), 0.03)
		var dir := Vector3(cos(ang), lerpf(0.46, 0.72, float(i % 2)), sin(ang)).normalized()
		var tip := start + dir * lerpf(2.6, 3.4, float(i % 3) * 0.4)
		_add_branch(st_bark, start, tip, 0.16, 0.045)
		for sub in 3:
			var sa := ang + float(sub - 1) * 0.58
			var sdir := Vector3(cos(sa), 0.25 + float(sub % 2) * 0.22, sin(sa)).normalized()
			var sbase := start.lerp(tip, 0.45 + float(sub) * 0.22)
			_add_card(st_leaf, sbase, sdir, 2.65, 2.55, float(sub - 1) * 0.35, 0.24)
			_add_upright_card(st_leaf, sbase + Vector3(0.0, -0.25, 0.0), sa, 2.35, 2.40, 0.20)
	for k in 5:
		_add_upright_card(st_leaf, Vector3(0.08, 7.6, 0.04), float(k) * (TAU / 5.0), 3.1, 2.85, 0.22)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(true), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.68, 0.88, 0.52), 0.18, 2.5))


static func _build_maple() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.35, 0.12, 6.8, 8, -0.16, -0.10)
	_add_roots(st_bark, 5, 1.05, 0.19)
	for i in 6:
		var ang := TAU * float(i) / 6.0 + 0.35
		var start := Vector3(-0.08, lerpf(3.4, 5.2, float(i % 2) * 0.8), -0.05)
		var dir := Vector3(cos(ang), lerpf(0.38, 0.62, float(i % 3) * 0.4), sin(ang)).normalized()
		var tip := start + dir * lerpf(2.4, 3.3, float(i % 2))
		_add_branch(st_bark, start, tip, 0.14, 0.04)
		for sub in 3:
			var sa := ang + float(sub - 1) * 0.6
			var sbase := start.lerp(tip, 0.42 + float(sub) * 0.22)
			_add_card(st_leaf, sbase, Vector3(cos(sa), 0.28, sin(sa)).normalized(), 2.45, 2.45, float(sub - 1) * 0.38, 0.26)
	for k in 4:
		_add_upright_card(st_leaf, Vector3(-0.10, 6.0, -0.06), float(k) * (PI / 4.0), 2.85, 2.65, 0.22)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.92, 0.72, 0.34), 0.18, 2.4))


static func _build_ash_tree() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.31, 0.09, 9.6, 8, 0.22, -0.14)
	_add_roots(st_bark, 4, 0.90, 0.17)
	for i in 8:
		var frac := float(i) / 7.0
		var ang := float(i) * 2.15
		var start := Vector3(0.12 * frac, lerpf(4.4, 8.2, frac), -0.08 * frac)
		var dir := Vector3(cos(ang), 0.48 + frac * 0.15, sin(ang)).normalized()
		var tip := start + dir * lerpf(2.8, 1.5, frac)
		_add_branch(st_bark, start, tip, 0.10, 0.025)
		_add_card(st_leaf, start.lerp(tip, 0.35), dir, 2.25, 2.35, 0.28, 0.18)
		_add_upright_card(st_leaf, tip + Vector3(0.0, -0.35, 0.0), ang, 2.15, 2.25, 0.18)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(true), st_leaf, HollowMaterials.get_foliage_card_material("birch_leaves", Color(0.64, 0.80, 0.56), 0.20, 2.4))


static func _build_alder() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.26, 0.07, 8.2, 8, -0.12, 0.16)
	_add_roots(st_bark, 4, 0.78, 0.14)
	for i in 7:
		var frac := float(i) / 6.0
		var ang := float(i) * 1.9 + 0.4
		var start := Vector3(-0.08 * frac, lerpf(3.0, 6.8, frac), 0.10 * frac)
		var dir := Vector3(cos(ang), 0.36 + frac * 0.18, sin(ang)).normalized()
		var tip := start + dir * lerpf(2.1, 1.2, frac)
		_add_branch(st_bark, start, tip, 0.085, 0.02)
		_add_card(st_leaf, start.lerp(tip, 0.32), dir, 1.95, 2.05, -0.25, 0.18)
		_add_upright_card(st_leaf, tip + Vector3(0.0, -0.30, 0.0), ang, 1.85, 1.95, 0.16)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("birch_leaves", Color(0.56, 0.76, 0.48), 0.18, 2.2))


static func _build_linden() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.40, 0.14, 7.2, 8, 0.08, -0.06)
	_add_roots(st_bark, 6, 1.20, 0.23)
	for i in 6:
		var ang := TAU * float(i) / 6.0
		var start := Vector3(0.0, lerpf(3.6, 5.4, float(i % 2) * 0.7), 0.0)
		var dir := Vector3(cos(ang), 0.56, sin(ang)).normalized()
		var tip := start + dir * 2.8
		_add_branch(st_bark, start, tip, 0.16, 0.045)
		for sub in 3:
			var sbase := start.lerp(tip, 0.40 + float(sub) * 0.25)
			var sa := ang + float(sub - 1) * 0.55
			_add_card(st_leaf, sbase, Vector3(cos(sa), 0.32, sin(sa)).normalized(), 2.65, 2.60, float(sub - 1) * 0.3, 0.25)
	for k in 5:
		_add_upright_card(st_leaf, Vector3(0.0, 6.4, 0.0), float(k) * (TAU / 5.0), 3.15, 3.2, 0.24)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(true), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.76, 0.90, 0.54), 0.18, 2.4))


static func _build_chestnut() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.46, 0.18, 6.4, 8, -0.14, -0.12)
	_add_roots(st_bark, 6, 1.38, 0.27)
	for i in 7:
		var ang := TAU * float(i) / 7.0 + 0.12
		var start := Vector3(-0.08, lerpf(3.2, 5.0, float(i % 2) * 0.7), -0.06)
		var dir := Vector3(cos(ang), lerpf(0.28, 0.56, float(i % 3) * 0.4), sin(ang)).normalized()
		var tip := start + dir * lerpf(2.9, 3.8, float(i % 2))
		_add_branch(st_bark, start, tip, 0.19, 0.05)
		for sub in 3:
			var sbase := start.lerp(tip, 0.40 + float(sub) * 0.24)
			var sa := ang + float(sub - 1) * 0.62
			_add_card(st_leaf, sbase, Vector3(cos(sa), 0.18, sin(sa)).normalized(), 2.85, 2.75, float(sub - 1) * 0.4, 0.28)
			_add_upright_card(st_leaf, sbase + Vector3(0.0, -0.25, 0.0), sa, 2.55, 2.55, 0.22)
	for k in 5:
		_add_upright_card(st_leaf, Vector3(-0.08, 5.8, -0.06), float(k) * (TAU / 5.0), 3.35, 2.85, 0.26)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.58, 0.78, 0.46), 0.16, 2.3))


## --- 4 exklusive Biom-Strukturen (keine normalen Baeume!) ---

static func _build_glass_tree() -> ArrayMesh:
	var st_trunk := _new_st()
	var st_petals := _new_st()
	_add_trunk(st_trunk, 0.30, 0.09, 7.6, 6, 0.26, -0.18)
	_add_roots(st_trunk, 5, 1.15, 0.18)
	for i in 6:
		var ang := TAU * float(i) / 6.0 + 0.2
		var start := Vector3(0.12, lerpf(3.4, 6.2, float(i % 3) * 0.45), -0.08)
		var dir := Vector3(cos(ang), lerpf(0.35, 0.68, float(i % 2)), sin(ang)).normalized()
		var tip := start + dir * lerpf(2.4, 3.3, float(i % 2))
		_add_branch(st_trunk, start, tip, 0.12, 0.04)
		for p in 3:
			var pa := ang + float(p - 1) * 0.55
			var pdir := Vector3(cos(pa), 0.55 + float(p % 2) * 0.28, sin(pa)).normalized()
			_add_prism_shard(st_petals, start.lerp(tip, 0.5 + float(p) * 0.2), pdir, 0.22, 1.65)
	for k in 5:
		var ang := TAU * float(k) / 5.0
		_add_prism_shard(st_petals, Vector3(0.22, 6.8, -0.14), Vector3(cos(ang) * 0.42, 0.92, sin(ang) * 0.42).normalized(), 0.26, 2.25)
	var m_trunk := HollowMaterials.get_cached_standard_material("glass_trunk", Color(0.18, 0.68, 0.84), 0.14, 0.18, Color(0.10, 0.72, 0.92), 0.48, 0.84)
	var m_petals := HollowMaterials.get_cached_standard_material("glass_petals", Color(0.38, 0.58, 0.98), 0.10, 0.22, Color(0.34, 0.44, 0.95), 0.68, 0.76)
	return _commit_two_surface(st_trunk, m_trunk, st_petals, m_petals)


static func _build_charred_tree() -> ArrayMesh:
	var st_trunk := _new_st()
	var st_ember := _new_st()
	_add_trunk(st_trunk, 0.36, 0.09, 8.6, 7, 0.42, -0.26)
	_add_roots(st_trunk, 5, 1.12, 0.20)
	for i in 6:
		var frac := float(i) / 5.0
		var ang := float(i) * 1.45 + 0.22
		var start := Vector3(0.22 * frac, lerpf(2.8, 7.0, frac), -0.14 * frac)
		var dir := Vector3(cos(ang), lerpf(0.28, 0.68, float(i % 2)), sin(ang)).normalized()
		var tip := start + dir * lerpf(2.2, 1.0, frac)
		_add_branch(st_trunk, start, tip, 0.13 * (1.0 - frac * 0.4), 0.032)
		if i < 3:
			var sub_dir := (dir + Vector3(cos(ang + 1.1) * 0.4, 0.35, sin(ang + 1.1) * 0.4)).normalized()
			_add_branch(st_trunk, start.lerp(tip, 0.55), start.lerp(tip, 0.55) + sub_dir * 0.95, 0.06, 0.018)
	# Glutrisse eng am unteren verkohlten Stamm
	_add_prism_shard(st_ember, Vector3(0.06, 0.45, 0.20), Vector3(0.06, 0.99, -0.02).normalized(), 0.065, 1.75)
	_add_prism_shard(st_ember, Vector3(-0.14, 1.35, -0.12), Vector3(0.05, 0.99, 0.02).normalized(), 0.055, 1.50)
	var m_bark := HollowMaterials.get_cached_standard_material("charred_bark", Color(0.09, 0.08, 0.09), 0.96, 0.0)
	var m_ember := HollowMaterials.get_cached_standard_material("charred_ember", Color(0.28, 0.14, 0.10), 0.85, 0.0, Color(0.95, 0.28, 0.05), 0.65)
	return _commit_two_surface(st_trunk, m_bark, st_ember, m_ember)


static func _build_futuro_pylon() -> ArrayMesh:
	var st_body := _new_st()
	var st_glow := _new_st()
	# Abgewinkelter dunkler Graphit-Titan-Monolith mit seitlicher Strebepfeiler-Geometrie (scharfe Kanten!)
	_add_box_taper(st_body, Vector3(0.0, -0.6, 0.0), 1.30, 0.92, 0.72, 0.52, 9.0)
	_add_box_taper(st_body, Vector3(0.95, -0.6, 0.18), 0.46, 0.40, 0.28, 0.26, 5.1)
	_add_box_taper(st_body, Vector3(-0.88, -0.6, -0.22), 0.42, 0.36, 0.24, 0.22, 3.8)
	# Kalte Cyan-Leuchtbaender
	_add_box_taper(st_glow, Vector3(0.0, 2.2, 0.48), 0.70, 0.06, 0.66, 0.05, 0.24)
	_add_box_taper(st_glow, Vector3(0.0, 4.6, 0.42), 0.60, 0.06, 0.56, 0.05, 0.22)
	_add_box_taper(st_glow, Vector3(0.0, 6.8, 0.35), 0.48, 0.06, 0.44, 0.05, 0.20)
	_add_box_taper(st_glow, Vector3(0.0, 1.8, -0.44), 0.12, 0.06, 0.12, 0.06, 5.4)
	var m_body := HollowMaterials.get_cached_standard_material("futuro_metal", Color(0.14, 0.17, 0.22), 0.38, 0.62)
	var m_glow := HollowMaterials.get_cached_standard_material("futuro_cyan", Color(0.15, 0.82, 1.0), 0.20, 0.1, Color(0.12, 0.82, 1.0), 1.35)
	return _commit_two_surface(st_body, m_body, st_glow, m_glow)


static func _build_crystal_spire_shore() -> ArrayMesh:
	var st_base := _new_st()
	var st_crys := _new_st()
	_add_prism_shard(st_base, Vector3(0.0, -0.55, 0.0), Vector3(0.12, 0.99, -0.08).normalized(), 0.82, 1.45)
	_add_prism_shard(st_crys, Vector3(0.0, 0.15, 0.0), Vector3(0.06, 0.99, -0.05).normalized(), 0.42, 4.4)
	_add_prism_shard(st_crys, Vector3(0.55, 0.0, 0.24), Vector3(0.32, 0.93, 0.16).normalized(), 0.28, 3.0)
	_add_prism_shard(st_crys, Vector3(-0.48, 0.0, -0.18), Vector3(-0.28, 0.94, -0.14).normalized(), 0.26, 2.6)
	var m_base := HollowMaterials.get_cached_standard_material("crystal_shore_base", Color(0.76, 0.80, 0.80), 0.62, 0.05)
	var m_crys := HollowMaterials.get_cached_standard_material("crystal_shore_prism", Color(0.46, 0.92, 0.90), 0.12, 0.15, Color(0.24, 0.82, 0.82), 0.52, 0.80)
	return _commit_two_surface(st_base, m_base, st_crys, m_crys)


## --- 8 benannte Blumen + Glas-Lotus + Aschehaufen ---

static func _build_flower_cluster(stem_col: Color, petal_col: Color, center_col: Color, droop: float, em_energy: float) -> ArrayMesh:
	var st_stem := _new_st()
	var st_petal := _new_st()
	var count := 4
	for i in count:
		var ang := TAU * float(i) / float(count) + 0.35
		var rad := 0.14 + float(i % 2) * 0.14
		var h := 0.42 + float(i % 3) * 0.14
		var base := Vector3(cos(ang) * rad * 0.5, 0.0, sin(ang) * rad * 0.5)
		var top := Vector3(cos(ang) * (rad + droop * 0.18), h - droop * 0.12, sin(ang) * (rad + droop * 0.18))
		_add_branch(st_stem, base, top, 0.022, 0.014)
		for p in 5:
			var pa := TAU * float(p) / 5.0 + float(i) * 0.4
			var pdir := Vector3(cos(pa), 0.25 - droop * 0.65, sin(pa)).normalized()
			_add_prism_shard(st_petal, top, pdir, 0.042, 0.16)
		_add_prism_shard(st_stem, top - Vector3(0.0, 0.02, 0.0), Vector3.UP, 0.045, 0.07)
	var key_s := "fl_stem_%s" % stem_col.to_html(false)
	var key_p := "fl_pet_%s_%.2f" % [petal_col.to_html(false), em_energy]
	var m_stem := HollowMaterials.get_cached_standard_material(key_s, stem_col.lerp(center_col, 0.28), 0.78, 0.0)
	var m_petal := HollowMaterials.get_cached_standard_material(key_p, petal_col, 0.35 if em_energy > 0.1 else 0.72, 0.0, petal_col, em_energy)
	return _commit_two_surface(st_stem, m_stem, st_petal, m_petal)


static func _build_lavender_cluster() -> ArrayMesh:
	var st_stem := _new_st()
	var st_bloom := _new_st()
	for i in 6:
		var ang := TAU * float(i) / 6.0
		var rad := 0.10 + float(i % 2) * 0.12
		var base := Vector3(cos(ang) * rad * 0.5, 0.0, sin(ang) * rad * 0.5)
		var top := Vector3(cos(ang) * (rad + 0.06), 0.58 + float(i % 3) * 0.09, sin(ang) * (rad + 0.06))
		_add_branch(st_stem, base, top, 0.018, 0.010)
		_add_prism_shard(st_bloom, top - Vector3(0.0, 0.18, 0.0), (top - base).normalized(), 0.055, 0.30)
	var m_stem := HollowMaterials.get_cached_standard_material("lav_stem", Color(0.24, 0.42, 0.24), 0.85, 0.0)
	var m_bloom := HollowMaterials.get_cached_standard_material("lav_bloom", Color(0.56, 0.36, 0.84), 0.68, 0.0)
	return _commit_two_surface(st_stem, m_stem, st_bloom, m_bloom)


static func _build_glass_lotus() -> ArrayMesh:
	var st_base := _new_st()
	var st_petals := _new_st()
	for p in 6:
		var ang := TAU * float(p) / 6.0
		_add_prism_shard(st_base, Vector3(0.0, 0.04, 0.0), Vector3(cos(ang) * 0.86, 0.32, sin(ang) * 0.86).normalized(), 0.10, 0.62)
		_add_prism_shard(st_petals, Vector3(0.0, 0.10, 0.0), Vector3(cos(ang + 0.52) * 0.48, 0.84, sin(ang + 0.52) * 0.48).normalized(), 0.09, 0.72)
	var m_base := HollowMaterials.get_cached_standard_material("glass_lotus_base", Color(0.16, 0.72, 0.88), 0.14, 0.18, Color(0.10, 0.76, 0.96), 0.72, 0.80)
	var m_petals := HollowMaterials.get_cached_standard_material("glass_lotus_petals", Color(0.58, 0.38, 0.96), 0.12, 0.18, Color(0.60, 0.28, 0.96), 0.88, 0.76)
	return _commit_two_surface(st_base, m_base, st_petals, m_petals)


static func _build_ash_mound() -> ArrayMesh:
	var st_ash := _new_st()
	var st_cinder := _new_st()
	_add_prism_shard(st_ash, Vector3(0.0, -0.20, 0.0), Vector3(0.05, 0.99, -0.04).normalized(), 0.72, 0.68)
	_add_prism_shard(st_ash, Vector3(0.36, -0.20, 0.20), Vector3(-0.18, 0.97, 0.12).normalized(), 0.48, 0.48)
	_add_prism_shard(st_ash, Vector3(-0.32, -0.20, -0.16), Vector3(0.15, 0.98, -0.10).normalized(), 0.42, 0.44)
	_add_prism_shard(st_cinder, Vector3(-0.08, 0.10, 0.08), Vector3(0.2, 0.95, 0.1).normalized(), 0.09, 0.26)
	_add_prism_shard(st_cinder, Vector3(0.18, 0.08, -0.08), Vector3(-0.15, 0.96, 0.2).normalized(), 0.07, 0.22)
	var m_ash := HollowMaterials.get_cached_standard_material("ash_mound_grey", Color(0.24, 0.23, 0.23), 0.98, 0.0)
	var m_cinder := HollowMaterials.get_cached_standard_material("ash_mound_ember", Color(0.20, 0.12, 0.10), 0.88, 0.0, Color(0.95, 0.30, 0.05), 0.70)
	return _commit_two_surface(st_ash, m_ash, st_cinder, m_cinder)


static func _add_prism_shard(st: SurfaceTool, origin: Vector3, dir: Vector3, rad: float, length: float) -> void:
	st.set_smooth_group(-1)
	var up := dir.normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up).normalized()
	var sides := 5
	var b_pts: Array[Vector3] = []
	var m_pts: Array[Vector3] = []
	for i in sides:
		var a := TAU * float(i) / float(sides)
		var ring := side * cos(a) + fwd * sin(a)
		b_pts.append(origin + ring * rad)
		m_pts.append(origin + up * (length * 0.62) + ring * (rad * 0.72))
	var tip := origin + up * length
	for i in sides:
		var j := (i + 1) % sides
		_emit_uv_quad(st, b_pts[i], b_pts[j], m_pts[j], m_pts[i], Vector2(0, 1), Vector2(1, 1), Vector2(1, 0.4), Vector2(0, 0.4))
		st.set_uv(Vector2(0, 0.4)); st.add_vertex(m_pts[i])
		st.set_uv(Vector2(1, 0.4)); st.add_vertex(m_pts[j])
		st.set_uv(Vector2(0.5, 0)); st.add_vertex(tip)


static func _add_box_taper(st: SurfaceTool, base: Vector3, bx: float, bz: float, tx: float, tz: float, h: float) -> void:
	st.set_smooth_group(-1)
	var b := [
		base + Vector3(-bx, 0.0, -bz), base + Vector3(bx, 0.0, -bz),
		base + Vector3(bx, 0.0, bz), base + Vector3(-bx, 0.0, bz)
	]
	var t := [
		base + Vector3(-tx, h, -tz), base + Vector3(tx, h, -tz),
		base + Vector3(tx, h, tz), base + Vector3(-tx, h, tz)
	]
	for i in 4:
		var j := (i + 1) % 4
		_emit_uv_quad(st, b[i], b[j], t[j], t[i], Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))
	_emit_uv_quad(st, t[0], t[1], t[2], t[3], Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))


## --- Etappe 3: Zwergenwald-, Altbaum-, Verbrannt-, Moder- & Boden-Assets (eigene Silhouetten!) ---

static func _build_dwarf_oak() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.42, 0.20, 4.4, 8, 0.55, -0.35)
	_add_roots(st_bark, 6, 1.35, 0.24)
	for i in 6:
		var ang := TAU * float(i) / 6.0 + 0.3
		var start := Vector3(0.28, lerpf(2.2, 3.6, float(i % 2) * 0.8), -0.16)
		var dir := Vector3(cos(ang), 0.24, sin(ang)).normalized()
		var tip := start + dir * lerpf(2.2, 3.1, float(i % 3) * 0.4)
		_add_branch(st_bark, start, tip, 0.16, 0.05)
		_add_card(st_leaf, start.lerp(tip, 0.45), dir, 2.5, 2.3, float(i % 2) * 0.45 - 0.22, 0.22)
		_add_card(st_leaf, tip, Vector3(cos(ang + 0.5), 0.35, sin(ang + 0.5)).normalized(), 2.2, 2.0, -0.35, 0.22)
	for k in 3:
		_add_upright_card(st_leaf, Vector3(0.24, 3.9, -0.12), float(k) * (PI / 3.0), 3.4, 2.1, 0.20)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaf", Color(0.76, 0.90, 0.64), 0.14, 2.5))


static func _build_dwarf_birch() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	for s in 3:
		var ang := TAU * float(s) / 3.0 + 0.2
		var b := Vector3(cos(ang) * 0.25, 0.0, sin(ang) * 0.25)
		var mid := Vector3(cos(ang) * 0.72, 2.0 + float(s) * 0.25, sin(ang) * 0.72)
		var top := Vector3(cos(ang) * 1.15, 3.9 + float(s % 2) * 0.8, sin(ang) * 1.15)
		_add_branch(st_bark, b, mid, 0.13, 0.09)
		_add_branch(st_bark, mid, top, 0.09, 0.03)
		for k in 3:
			var ka := ang + float(k - 1) * 0.9
			var kdir := Vector3(cos(ka), 0.35, sin(ka)).normalized()
			_add_card(st_leaf, mid.lerp(top, 0.55 + float(k) * 0.15), kdir, 1.85, 1.75, float(k) * 0.3 - 0.3, 0.18)
	var m_birch := HollowMaterials.get_cached_standard_material("dwarf_birch_bark", Color(0.76, 0.74, 0.68), 0.84, 0.0)
	return _commit_two_surface(st_bark, m_birch, st_leaf, HollowMaterials.get_foliage_card_material("birch_leaf", Color(0.88, 0.96, 0.62), 0.14, 2.5))


static func _build_dwarf_pine() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.30, 0.10, 4.9, 8, 0.72, 0.32)
	_add_roots(st_bark, 4, 1.05, 0.18)
	for t in 4:
		var frac := float(t) / 3.0
		var y := lerpf(1.8, 4.4, frac)
		var span := lerpf(2.8, 1.2, frac)
		for b in 4:
			var ang := float(t) * 0.8 + TAU * float(b) / 4.0 + 0.3
			var dir := Vector3(cos(ang) * 1.15, 0.08, sin(ang) * 0.85).normalized()
			var start := Vector3(frac * 0.55, y, frac * 0.25)
			_add_branch(st_bark, start, start + dir * (span * 0.68), 0.09, 0.03)
			_add_card(st_leaf, start, dir, span * 0.92, span * 0.88, 0.08, 0.15)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("pine_bough", Color(0.72, 0.90, 0.74), 0.12, 2.0))


static func _build_ancient_gnarled() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.82, 0.32, 7.6, 10, 0.95, -0.58)
	_add_roots(st_bark, 7, 2.35, 0.34)
	for i in 7:
		var ang := TAU * float(i) / 7.0
		var y0 := lerpf(3.4, 6.2, float(i % 3) * 0.45)
		var start := Vector3(0.45, y0, -0.28)
		var mid := start + Vector3(cos(ang) * 1.9, 0.8, sin(ang) * 1.9)
		var tip := mid + Vector3(cos(ang + 0.3) * 2.2, 0.5, sin(ang + 0.3) * 2.2)
		_add_branch(st_bark, start, mid, 0.28, 0.16)
		_add_branch(st_bark, mid, tip, 0.16, 0.06)
		_add_card(st_leaf, mid, (tip - mid).normalized(), 3.2, 3.0, 0.22, 0.28)
		_add_card(st_leaf, tip, Vector3(cos(ang), 0.32, sin(ang)).normalized(), 2.9, 2.8, -0.28, 0.28)
	for k in 4:
		_add_upright_card(st_leaf, Vector3(0.55, 6.8, -0.35), float(k) * (PI / 4.0), 4.6, 2.8, 0.25)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("beech_leaf", Color(0.66, 0.84, 0.58), 0.12, 2.0))


static func _build_burned_tree() -> ArrayMesh:
	var st_trunk := _new_st()
	var st_ash := _new_st()
	# Angesengter Stamm mit abgebrochenen spitzen Aesten (klar verschieden von charred_tree!)
	_add_trunk(st_trunk, 0.36, 0.11, 7.8, 7, 0.48, -0.26)
	_add_roots(st_trunk, 4, 1.12, 0.16)
	for i in 5:
		var ang := TAU * float(i) / 5.0 + 0.4
		var start := Vector3(0.18, lerpf(2.8, 6.4, float(i) / 4.0), -0.10)
		var dir := Vector3(cos(ang), 0.45 - float(i % 2) * 0.25, sin(ang)).normalized()
		var tip := start + dir * lerpf(1.4, 2.2, float(i % 3) * 0.35)
		_add_branch(st_trunk, start, tip, 0.09, 0.025)
		_add_prism_shard(st_ash, tip, dir, 0.06, 0.45)
	_add_prism_shard(st_ash, Vector3(0.32, 7.5, -0.18), Vector3(0.18, 0.96, -0.12).normalized(), 0.11, 0.95)
	var m_scorched := HollowMaterials.get_cached_standard_material("burned_bark", Color(0.20, 0.15, 0.13), 0.95, 0.0)
	var m_ash := HollowMaterials.get_cached_standard_material("burned_tips", Color(0.36, 0.33, 0.32), 0.98, 0.0)
	return _commit_two_surface(st_trunk, m_scorched, st_ash, m_ash)


static func _build_decayed_tree() -> ArrayMesh:
	var st_wood := _new_st()
	var st_moss := _new_st()
	# Schiefer, angebrochener Moder-Stamm mit Konsolenpilzen & Moospolstern
	_add_trunk(st_wood, 0.42, 0.24, 5.1, 7, 1.05, 0.45)
	_add_roots(st_wood, 5, 1.30, 0.22)
	_add_branch(st_wood, Vector3(0.55, 2.9, 0.22), Vector3(1.65, 3.6, 0.58), 0.16, 0.06)
	_add_branch(st_wood, Vector3(0.88, 4.1, 0.38), Vector3(0.32, 4.9, 1.15), 0.14, 0.05)
	for f in 5:
		var fy := lerpf(0.9, 3.8, float(f) / 4.0)
		var fa := float(f) * 1.4
		_add_prism_shard(st_moss, Vector3(0.20 * float(f), fy, 0.08 * float(f)) + Vector3(cos(fa) * 0.28, 0.0, sin(fa) * 0.28), Vector3(cos(fa), 0.18, sin(fa)).normalized(), 0.22, 0.38)
	var m_wood := HollowMaterials.get_cached_standard_material("decayed_wood", Color(0.28, 0.23, 0.18), 0.96, 0.0)
	var m_moss := HollowMaterials.get_cached_standard_material("decayed_moss", Color(0.26, 0.42, 0.18), 0.92, 0.0)
	return _commit_two_surface(st_wood, m_wood, st_moss, m_moss)


static func _build_stump() -> ArrayMesh:
	var st_bark := _new_st()
	var st_cut := _new_st()
	_add_trunk(st_bark, 0.54, 0.38, 1.15, 9, 0.04, 0.02)
	_add_roots(st_bark, 6, 1.32, 0.22)
	_add_box_taper(st_cut, Vector3(0.02, 1.08, 0.01), 0.34, 0.34, 0.33, 0.33, 0.08)
	var m_cut := HollowMaterials.get_cached_standard_material("stump_cut", Color(0.58, 0.44, 0.28), 0.88, 0.0)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_cut, m_cut)


static func _build_fallen_log() -> ArrayMesh:
	var st_bark := _new_st()
	var st_moss := _new_st()
	_add_branch(st_bark, Vector3(-2.6, 0.22, 0.0), Vector3(2.8, 0.28, 0.22), 0.36, 0.28)
	_add_branch(st_bark, Vector3(-0.8, 0.34, 0.05), Vector3(-1.3, 0.95, 0.72), 0.12, 0.04)
	_add_branch(st_bark, Vector3(1.1, 0.36, 0.12), Vector3(1.65, 0.88, -0.48), 0.10, 0.04)
	for i in 4:
		var x := lerpf(-1.8, 1.8, float(i) / 3.0)
		_add_prism_shard(st_moss, Vector3(x, 0.50, 0.06), Vector3(0.05, 0.98, 0.08).normalized(), 0.26, 0.18)
	var m_moss := HollowMaterials.get_cached_standard_material("log_moss", Color(0.24, 0.42, 0.17), 0.92, 0.0)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_moss, m_moss)


static func _build_root_cluster() -> ArrayMesh:
	var st_bark := _new_st()
	var st_moss := _new_st()
	for i in 5:
		var ang := TAU * float(i) / 5.0
		var p0 := Vector3(cos(ang) * 0.18, 0.15, sin(ang) * 0.18)
		var p1 := Vector3(cos(ang) * 0.92, 0.62 + float(i % 2) * 0.20, sin(ang) * 0.92)
		var p2 := Vector3(cos(ang) * 1.95, -0.10, sin(ang) * 1.95)
		_add_branch(st_bark, p0, p1, 0.16, 0.12)
		_add_branch(st_bark, p1, p2, 0.12, 0.05)
		_add_prism_shard(st_moss, p1, Vector3.UP, 0.14, 0.14)
	var m_moss := HollowMaterials.get_cached_standard_material("root_moss", Color(0.24, 0.40, 0.16), 0.92, 0.0)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_moss, m_moss)


static func _build_mushroom_cluster() -> ArrayMesh:
	var st_stem := _new_st()
	var st_cap := _new_st()
	for i in 5:
		var ang := TAU * float(i) / 5.0 + 0.2
		var r := 0.12 + float(i % 2) * 0.16
		var h := 0.26 + float(i % 3) * 0.13
		var base := Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		var top := base + Vector3(cos(ang) * 0.04, h, sin(ang) * 0.04)
		_add_branch(st_stem, base, top, 0.042, 0.030)
		_add_prism_shard(st_cap, top - Vector3(0.0, 0.03, 0.0), Vector3.UP, 0.13 + float(i % 2) * 0.04, 0.12)
	var m_stem := HollowMaterials.get_cached_standard_material("mush_stem", Color(0.84, 0.78, 0.66), 0.85, 0.0)
	var m_cap := HollowMaterials.get_cached_standard_material("mush_cap", Color(0.68, 0.28, 0.18), 0.68, 0.0)
	return _commit_two_surface(st_stem, m_stem, st_cap, m_cap)


static func _build_moss_patch() -> ArrayMesh:
	var st_a := _new_st()
	var st_b := _new_st()
	for i in 5:
		var ang := TAU * float(i) / 5.0
		var p := Vector3(cos(ang) * 0.26, -0.04, sin(ang) * 0.26)
		_add_prism_shard(st_a, p, Vector3(cos(ang) * 0.12, 0.99, sin(ang) * 0.12).normalized(), 0.28 + float(i % 2) * 0.08, 0.16)
	_add_prism_shard(st_b, Vector3.ZERO, Vector3.UP, 0.34, 0.20)
	var m_a := HollowMaterials.get_cached_standard_material("moss_dark", Color(0.18, 0.34, 0.13), 0.95, 0.0)
	var m_b := HollowMaterials.get_cached_standard_material("moss_light", Color(0.28, 0.48, 0.18), 0.92, 0.0)
	return _commit_two_surface(st_a, m_a, st_b, m_b)


static func _build_fallen_leaves() -> ArrayMesh:
	var st_a := _new_st()
	var st_b := _new_st()
	for i in 8:
		var ang := TAU * float(i) / 8.0 + 0.3
		var rad := 0.15 + float(i % 3) * 0.20
		var p := Vector3(cos(ang) * rad, 0.04, sin(ang) * rad)
		var target_st := st_a if (i % 2 == 0) else st_b
		_add_prism_shard(target_st, p, Vector3(cos(ang) * 0.85, 0.18, sin(ang) * 0.85).normalized(), 0.09, 0.22)
	var m_a := HollowMaterials.get_cached_standard_material("leaf_amber", Color(0.56, 0.34, 0.14), 0.88, 0.0)
	var m_b := HollowMaterials.get_cached_standard_material("leaf_russet", Color(0.42, 0.26, 0.12), 0.90, 0.0)
	return _commit_two_surface(st_a, m_a, st_b, m_b)


static func _build_twigs() -> ArrayMesh:
	var st_a := _new_st()
	var st_b := _new_st()
	_add_branch(st_a, Vector3(-0.55, 0.04, -0.22), Vector3(0.52, 0.09, 0.18), 0.028, 0.018)
	_add_branch(st_a, Vector3(-0.18, 0.05, 0.46), Vector3(0.38, 0.10, -0.34), 0.024, 0.016)
	_add_branch(st_b, Vector3(0.05, 0.06, -0.05), Vector3(0.42, 0.24, 0.22), 0.018, 0.010)
	var m_a := HollowMaterials.get_cached_standard_material("twig_dark", Color(0.28, 0.21, 0.14), 0.94, 0.0)
	var m_b := HollowMaterials.get_cached_standard_material("twig_dry", Color(0.44, 0.35, 0.24), 0.92, 0.0)
	return _commit_two_surface(st_a, m_a, st_b, m_b)


static func _build_dry_shrub() -> ArrayMesh:
	var st_stem := _new_st()
	var st_tip := _new_st()
	for i in 7:
		var ang := TAU * float(i) / 7.0
		var dir := Vector3(cos(ang) * 0.72, 0.68, sin(ang) * 0.72).normalized()
		var p1 := dir * (0.45 + float(i % 3) * 0.14)
		_add_branch(st_stem, Vector3(0.0, 0.0, 0.0), p1, 0.032, 0.014)
		_add_prism_shard(st_tip, p1, dir, 0.055, 0.24)
	var m_stem := HollowMaterials.get_cached_standard_material("dry_shrub_wood", Color(0.44, 0.34, 0.22), 0.96, 0.0)
	var m_tip := HollowMaterials.get_cached_standard_material("dry_shrub_tip", Color(0.62, 0.50, 0.30), 0.94, 0.0)
	return _commit_two_surface(st_stem, m_stem, st_tip, m_tip)

