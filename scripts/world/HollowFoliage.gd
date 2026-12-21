class_name HollowFoliage
extends RefCounted

## Prozedurale 3D-Vegetation fuer Umbrakar: Hollow (v0.6.0).
## Echte 2-Surface-Meshes:
##   Surface 0: verjuengte, gebogene 8-seitige Staemme, Wurzeln & Aeste mit 1K CC0-Rinden-PBR
##   Surface 1: geschichtete, leicht gebogene Alpha-Cutout-Blatt-/Nadelkarten (KEINE Kegel/Kugeln!)
## 9 Baum-/Buscharten + 5 Bodenbewuchs-Typen.

const TREE_SPECIES := [
	"spruce", "fir", "pine", "oak", "birch", "willow", "dead_tree", "sapling", "bush"
]
const TREE_LABELS := {
	"spruce": "Fichte",
	"fir": "Tanne",
	"pine": "Kiefer",
	"oak": "Eiche",
	"birch": "Birke",
	"willow": "Weide",
	"dead_tree": "Abgestorbener Baum",
	"sapling": "Setzling",
	"bush": "Busch"
}

const GROUND_TYPES := ["grass_tuft", "fern", "wildflower", "reeds", "driftwood"]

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
		"oak": mesh = _build_oak()
		"birch": mesh = _build_birch()
		"willow": mesh = _build_willow()
		"dead_tree": mesh = _build_dead_tree()
		"sapling": mesh = _build_sapling()
		"bush": mesh = _build_bush()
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
