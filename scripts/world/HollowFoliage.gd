class_name HollowFoliage
extends RefCounted

## Prozedurale 3D-Vegetation fuer Umbrakar: Hollow (v0.5.0).
## KEINE einfachen Kegel-Baeume mehr! Echte verjuengte Staemme mit Wurzeln,
## Aesten und geschichteten Blatt-/Nadelclustern mit Lichtluecken.
## 6+ Baumarten: Fichte, Tanne, Kiefer, Eiche, Birke, Weide + Toter Baum, Setzling, Busch.
## Bodenbewuchs: Grasbueschel, Farn, Wildblumen, Schilf, Treibholz.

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
	mesh.surface_set_material(0, HollowMaterials.get_foliage_material())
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
	mesh.surface_set_material(0, HollowMaterials.get_grass_material())
	_cache["ground_" + kind] = mesh
	return mesh


## --- Nadelbaeume (mit echten Aesten & geschichteten Nadel-Polstern) ---

static func _build_spruce() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color("#3D2E22")
	_add_flared_trunk(st, 0.34, 0.08, 10.6, 6, bark, 0.14)
	_add_roots(st, 4, 0.95, 0.18, bark.darkened(0.15))

	# Etagen aus einzelnen haengenden Ast-Faechern (Luft & Lichtluecken!)
	var tiers := 7
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(2.5, 9.2, frac)
		var branch_len := lerpf(2.45, 0.65, frac)
		var count := 6 if t < 4 else (5 if t < 6 else 4)
		var angle_off := float(t) * 0.65
		for b in count:
			var ang := angle_off + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), -0.28 + frac * 0.12, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			var tip := start + dir * branch_len
			_add_branch(st, start, tip, 0.08 * (1.0 - frac * 0.5), 0.025, bark)
			var col := Color("#1E3B2C").lerp(Color("#32583C"), frac * 0.6 + float(b % 2) * 0.2)
			_add_bough_fan(st, start.lerp(tip, 0.42), dir, branch_len * 0.72, branch_len * 0.48, col)
	_add_needle_cluster(st, Vector3(0.0, 10.1, 0.0), 0.65, 1.3, Color("#2F5A3D"), 5)
	st.generate_normals()
	return st.commit()


static func _build_fir() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color("#4A443E")
	_add_flared_trunk(st, 0.36, 0.10, 10.2, 6, bark, 0.08)
	_add_roots(st, 4, 0.90, 0.18, bark.darkened(0.12))

	# Waagerechte, dichtere dunkle Tannen-Etagen
	var tiers := 6
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(2.2, 8.7, frac)
		var b_len := lerpf(2.65, 0.85, frac)
		var count := 6 if t < 4 else 5
		var off := float(t) * 0.52
		for b in count:
			var ang := off + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), -0.05 + frac * 0.10, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			var tip := start + dir * b_len
			_add_branch(st, start, tip, 0.09 * (1.0 - frac * 0.4), 0.03, bark)
			var col := Color("#17332A").lerp(Color("#264C3F"), frac * 0.45 + float((b + t) % 2) * 0.18)
			_add_bough_fan(st, start.lerp(tip, 0.48), dir, b_len * 0.78, b_len * 0.56, col)
	_add_needle_cluster(st, Vector3(0.0, 9.5, 0.0), 0.72, 1.15, Color("#214739"), 5)
	st.generate_normals()
	return st.commit()


static func _build_pine() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark_low := Color("#3E3229")
	var bark_high := Color("#8B5232") # Typische rotbraune Kiefern-Rinde oben!
	_add_flared_trunk(st, 0.34, 0.14, 9.4, 6, bark_low, 0.55, bark_high)
	_add_roots(st, 4, 0.92, 0.16, bark_low)

	# Offene, geschwungene Krone mit deutlichen Lichtluecken
	var limb_specs := [
		[Vector3(0.0, 5.8, 0.0), Vector3(2.1, 6.9, 0.8), 1.45],
		[Vector3(0.0, 6.2, 0.0), Vector3(-1.9, 7.3, 1.2), 1.40],
		[Vector3(0.0, 6.6, 0.0), Vector3(0.4, 7.8, -2.2), 1.50],
		[Vector3(0.0, 7.2, 0.0), Vector3(-1.4, 8.6, -1.0), 1.35],
		[Vector3(0.0, 7.8, 0.0), Vector3(1.4, 9.1, -0.5), 1.25],
		[Vector3(0.0, 8.5, 0.0), Vector3(0.1, 9.8, 0.2), 1.55]
	]
	for i in limb_specs.size():
		var s: Vector3 = limb_specs[i][0]
		var e: Vector3 = limb_specs[i][1]
		var rad: float = limb_specs[i][2]
		_add_branch(st, s, e, 0.11, 0.04, bark_high)
		var col := Color("#2B4F3B").lerp(Color("#446E4B"), float(i % 3) * 0.25)
		_add_leaf_puff(st, e + Vector3(0.0, 0.25, 0.0), rad, rad * 0.52, col)
		_add_leaf_puff(st, e.lerp(s, 0.35) + Vector3(0.2, 0.45, -0.15), rad * 0.72, rad * 0.42, col.lightened(0.08))
	st.generate_normals()
	return st.commit()


## --- Laubbaeume (Eiche, Birke, Weide) ---

static func _build_oak() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color("#3F342A")
	_add_flared_trunk(st, 0.52, 0.22, 5.2, 7, bark, 0.32)
	_add_roots(st, 5, 1.35, 0.24, bark.darkened(0.12))

	var limbs := [
		[Vector3(0.0, 3.8, 0.0), Vector3(2.8, 5.9, 0.9), 1.85],
		[Vector3(0.0, 3.9, 0.0), Vector3(-2.6, 5.7, 1.4), 1.90],
		[Vector3(0.0, 4.1, 0.0), Vector3(0.6, 6.2, -2.7), 1.80],
		[Vector3(0.0, 4.4, 0.0), Vector3(-1.5, 7.1, -1.5), 1.75],
		[Vector3(0.0, 4.6, 0.0), Vector3(1.6, 7.4, -0.8), 1.70],
		[Vector3(0.0, 4.9, 0.0), Vector3(0.0, 8.2, 0.4), 2.10]
	]
	for i in limbs.size():
		var s: Vector3 = limbs[i][0]
		var e: Vector3 = limbs[i][1]
		var rad: float = limbs[i][2]
		_add_branch(st, s, e, 0.19, 0.06, bark)
		var col := Color("#2C512A").lerp(Color("#4F7638"), float(i % 3) * 0.28)
		_add_leaf_puff(st, e, rad, rad * 0.68, col)
		_add_leaf_puff(st, e + Vector3(rad * 0.45, -0.3, -rad * 0.25), rad * 0.68, rad * 0.55, col.darkened(0.12))
	st.generate_normals()
	return st.commit()


static func _build_birch() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color("#D8D3C8") # Charakteristische weisse Birkenrinde
	var bark_spot := Color("#302E2B")
	_add_flared_trunk(st, 0.21, 0.07, 8.8, 6, bark, 0.22, bark, bark_spot)
	_add_roots(st, 3, 0.58, 0.11, Color("#7A746A"))

	var branches := [
		[Vector3(0.0, 4.2, 0.0), Vector3(1.5, 5.5, 0.6), 1.25],
		[Vector3(0.0, 4.8, 0.0), Vector3(-1.4, 6.2, -0.8), 1.20],
		[Vector3(0.0, 5.5, 0.0), Vector3(0.5, 7.1, 1.3), 1.25],
		[Vector3(0.0, 6.3, 0.0), Vector3(-0.8, 7.9, 0.5), 1.15],
		[Vector3(0.0, 7.0, 0.0), Vector3(0.2, 8.9, -0.2), 1.30]
	]
	for i in branches.size():
		var s: Vector3 = branches[i][0]
		var e: Vector3 = branches[i][1]
		var rad: float = branches[i][2]
		_add_branch(st, s, e, 0.06, 0.02, bark)
		var col := Color("#6D8E38").lerp(Color("#9AA947"), float(i % 2) * 0.45)
		_add_leaf_puff(st, e, rad, rad * 0.62, col)
	st.generate_normals()
	return st.commit()


static func _build_willow() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color("#4B4236")
	_add_flared_trunk(st, 0.44, 0.18, 4.6, 6, bark, 0.42)
	_add_roots(st, 4, 1.15, 0.20, bark.darkened(0.1))

	var crown_pts := [
		Vector3(2.1, 5.8, 0.8), Vector3(-2.0, 5.6, 0.9),
		Vector3(0.5, 6.1, -2.1), Vector3(-0.9, 6.6, -1.0), Vector3(0.1, 7.1, 0.2)
	]
	for i in crown_pts.size():
		var e: Vector3 = crown_pts[i]
		_add_branch(st, Vector3(0.0, 3.6, 0.0), e, 0.14, 0.04, bark)
		var col := Color("#4D6F3D").lerp(Color("#698B4E"), float(i % 2) * 0.35)
		_add_leaf_puff(st, e, 1.55, 0.85, col)
		# Haengende Weiden-Vorhaenge
		for d in 5:
			var ang := TAU * float(d) / 5.0 + float(i) * 0.4
			var top := e + Vector3(cos(ang) * 1.15, -0.2, sin(ang) * 1.15)
			var bot := top + Vector3(cos(ang) * 0.28, -3.4 - float(d % 2) * 0.7, sin(ang) * 0.28)
			_add_hanging_ribbon(st, top, bot, 0.38, col.darkened(0.08))
	st.generate_normals()
	return st.commit()


static func _build_dead_tree() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color("#5D5852")
	_add_flared_trunk(st, 0.34, 0.09, 6.8, 6, bark, 0.45)
	_add_roots(st, 4, 1.0, 0.18, Color("#3B472E")) # bemooster Fuss!
	_add_branch(st, Vector3(0.0, 3.2, 0.0), Vector3(1.8, 4.9, 0.4), 0.11, 0.025, bark)
	_add_branch(st, Vector3(0.8, 4.0, 0.2), Vector3(1.3, 5.4, 0.9), 0.06, 0.015, bark)
	_add_branch(st, Vector3(0.0, 4.1, 0.0), Vector3(-1.9, 5.8, -0.7), 0.10, 0.025, bark)
	_add_branch(st, Vector3(0.0, 5.3, 0.0), Vector3(0.7, 7.2, -1.1), 0.08, 0.02, bark)
	_add_branch(st, Vector3(0.0, 5.8, 0.0), Vector3(-0.6, 7.6, 0.6), 0.07, 0.018, bark)
	st.generate_normals()
	return st.commit()


static func _build_sapling() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color("#4B3A2C")
	_add_flared_trunk(st, 0.07, 0.025, 1.85, 5, bark, 0.10)
	_add_leaf_puff(st, Vector3(0.0, 1.55, 0.0), 0.58, 0.52, Color("#3F6B3A"))
	_add_leaf_puff(st, Vector3(0.22, 1.15, 0.15), 0.42, 0.35, Color("#335A31"))
	st.generate_normals()
	return st.commit()


static func _build_bush() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_leaf_puff(st, Vector3(0.0, 0.45, 0.0), 0.85, 0.55, Color("#2E522B"))
	_add_leaf_puff(st, Vector3(0.42, 0.36, 0.25), 0.58, 0.44, Color("#3C6534"))
	_add_leaf_puff(st, Vector3(-0.38, 0.34, -0.22), 0.62, 0.46, Color("#274725"))
	st.generate_normals()
	return st.commit()


## --- Bodenbewuchs ---

static func _build_grass_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := 6
	for i in blades:
		var ang := TAU * float(i) / float(blades) + float(i % 2) * 0.22
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-sin(ang), 0.0, cos(ang)) * 0.055
		var h := 0.42 + float(i % 3) * 0.14
		var base := dir * 0.12
		var lean := dir * (0.16 + float(i % 2) * 0.10)
		var c_bot := Color("#274024")
		var c_top := Color("#5F8442").lerp(Color("#7C994C"), float(i % 2) * 0.45)
		_emit_tri(st, base - side, base + side, base + lean + Vector3(0.0, h, 0.0), c_bot, c_bot, c_top)
	st.generate_normals()
	return st.commit()


static func _build_fern() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fronds := 6
	for i in fronds:
		var ang := TAU * float(i) / float(fronds)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-sin(ang), 0.0, cos(ang)) * 0.16
		var mid := dir * 0.42 + Vector3(0.0, 0.38, 0.0)
		var tip := dir * 0.86 + Vector3(0.0, 0.14, 0.0)
		var c0 := Color("#234725")
		var c1 := Color("#467537")
		_emit_tri(st, Vector3.ZERO, mid - side, mid + side, c0, c1, c1)
		_emit_tri(st, mid - side, tip, mid + side, c1, c1.lightened(0.08), c1)
	st.generate_normals()
	return st.commit()


static func _build_wildflower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors := [Color("#E8EEF5"), Color("#89A8F2"), Color("#D6C66A")]
	for i in 3:
		var ang := TAU * float(i) / 3.0
		var base := Vector3(cos(ang) * 0.16, 0.0, sin(ang) * 0.16)
		var top := base + Vector3(cos(ang) * 0.06, 0.42 + float(i) * 0.06, sin(ang) * 0.06)
		_add_branch(st, base, top, 0.015, 0.01, Color("#355B2E"))
		_add_needle_cluster(st, top, 0.10, 0.06, colors[i], 4)
	st.generate_normals()
	return st.commit()


static func _build_reeds() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var ang := TAU * float(i) / 7.0
		var r := 0.10 + float(i % 3) * 0.11
		var base := Vector3(cos(ang) * r, -0.1, sin(ang) * r)
		var top := base + Vector3(cos(ang) * 0.14, 1.35 + float(i % 3) * 0.35, sin(ang) * 0.14)
		var side := Vector3(-sin(ang), 0.0, cos(ang)) * 0.035
		_emit_tri(st, base - side, base + side, top, Color("#3A4F2B"), Color("#3A4F2B"), Color("#7E874B"))
		if i % 2 == 0:
			_add_needle_cluster(st, top - Vector3(0.0, 0.14, 0.0), 0.045, 0.24, Color("#4D3520"), 4)
	st.generate_normals()
	return st.commit()


static func _build_driftwood() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := Color("#7C7263")
	_add_branch(st, Vector3(-1.2, 0.08, 0.0), Vector3(1.1, 0.16, 0.18), 0.14, 0.08, col)
	_add_branch(st, Vector3(0.2, 0.12, 0.06), Vector3(0.85, 0.42, -0.35), 0.06, 0.02, col.lightened(0.08))
	st.generate_normals()
	return st.commit()


## --- Geometrie-Helfer ---

static func _add_flared_trunk(st: SurfaceTool, r_bot: float, r_top: float, height: float, segs: int, col_low: Color, bend: float, col_high: Color = Color(-1, 0, 0), spot_col: Color = Color(-1, 0, 0)) -> void:
	var use_high := col_high.r >= 0.0
	var use_spot := spot_col.r >= 0.0
	var rings := 5
	for r in rings:
		var t0 := float(r) / float(rings)
		var t1 := float(r + 1) / float(rings)
		var y0 := t0 * height
		var y1 := t1 * height
		var rad0 := lerpf(r_bot, r_top, t0) * (1.28 if r == 0 else 1.0)
		var rad1 := lerpf(r_bot, r_top, t1)
		var off0 := Vector3(sin(t0 * PI) * bend, y0, cos(t0 * PI * 0.7) * bend * 0.4)
		var off1 := Vector3(sin(t1 * PI) * bend, y1, cos(t1 * PI * 0.7) * bend * 0.4)
		var c0 := col_low.lerp(col_high, smoothstep(0.4, 0.85, t0)) if use_high else col_low
		var c1 := col_low.lerp(col_high, smoothstep(0.4, 0.85, t1)) if use_high else col_low
		for s in segs:
			var a0 := TAU * float(s) / float(segs)
			var a1 := TAU * float(s + 1) / float(segs)
			var p00 := off0 + Vector3(cos(a0) * rad0, 0.0, sin(a0) * rad0)
			var p01 := off0 + Vector3(cos(a1) * rad0, 0.0, sin(a1) * rad0)
			var p10 := off1 + Vector3(cos(a0) * rad1, 0.0, sin(a0) * rad1)
			var p11 := off1 + Vector3(cos(a1) * rad1, 0.0, sin(a1) * rad1)
			var cc := c0
			if use_spot and ((r + s) % 3 == 0):
				cc = c0.lerp(spot_col, 0.65)
			_emit_tri(st, p00, p01, p11, cc, cc, c1)
			_emit_tri(st, p00, p11, p10, cc, c1, c1)


static func _add_roots(st: SurfaceTool, count: int, length: float, r_base: float, col: Color) -> void:
	for i in count:
		var ang := TAU * float(i) / float(count) + 0.3
		var start := Vector3(cos(ang) * r_base * 0.7, 0.38, sin(ang) * r_base * 0.7)
		var end := Vector3(cos(ang) * length, -0.22, sin(ang) * length)
		_add_branch(st, start, end, r_base * 0.65, 0.04, col)


static func _add_branch(st: SurfaceTool, a: Vector3, b: Vector3, r_a: float, r_b: float, col: Color) -> void:
	var axis := (b - a)
	if axis.length_squared() < 0.0001:
		return
	var up := axis.normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length_squared() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	var fwd := side.cross(up).normalized()
	var segs := 5
	for s in segs:
		var a0 := TAU * float(s) / float(segs)
		var a1 := TAU * float(s + 1) / float(segs)
		var d0 := side * cos(a0) + fwd * sin(a0)
		var d1 := side * cos(a1) + fwd * sin(a1)
		_emit_tri(st, a + d0 * r_a, a + d1 * r_a, b + d1 * r_b, col, col, col)
		_emit_tri(st, a + d0 * r_a, b + d1 * r_b, b + d0 * r_b, col, col, col)


static func _add_bough_fan(st: SurfaceTool, center: Vector3, dir: Vector3, length: float, width: float, col: Color) -> void:
	var fwd := Vector3(dir.x, 0.0, dir.z).normalized()
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var p_back := center - fwd * (length * 0.32) + Vector3(0.0, 0.14, 0.0)
	var p_tip := center + fwd * (length * 0.68) + Vector3(0.0, -0.22, 0.0)
	var p_l := center + side * (width * 0.62) + Vector3(0.0, -0.18, 0.0)
	var p_r := center - side * (width * 0.62) + Vector3(0.0, -0.18, 0.0)
	var c_hi := col.lightened(0.12)
	var c_lo := col.darkened(0.14)
	_emit_tri(st, p_back, p_l, p_tip, c_hi, c_lo, col)
	_emit_tri(st, p_back, p_tip, p_r, c_hi, col, c_lo)
	# Quergekreuzter leicht angehobener Faecher fuer 3D-Volumen aus jedem Winkel
	var p_top := center + Vector3(0.0, width * 0.32, 0.0)
	_emit_tri(st, p_back, p_top, p_tip, c_hi, c_hi, col)


static func _add_leaf_puff(st: SurfaceTool, center: Vector3, radius_xz: float, radius_y: float, col: Color) -> void:
	var rings := 5
	var segs := 10
	for r in rings:
		var phi0 := float(r) / float(rings) * PI
		var phi1 := float(r + 1) / float(rings) * PI
		for s in segs:
			var t0 := float(s) / float(segs) * TAU
			var t1 := float(s + 1) / float(segs) * TAU
			var p00 := center + _puff_pt(phi0, t0, radius_xz, radius_y, s + r)
			var p01 := center + _puff_pt(phi0, t1, radius_xz, radius_y, s + 1 + r)
			var p10 := center + _puff_pt(phi1, t0, radius_xz, radius_y, s + r + 1)
			var p11 := center + _puff_pt(phi1, t1, radius_xz, radius_y, s + 1 + r + 1)
			var shade := lerpf(0.76, 1.12, cos(phi0) * 0.5 + 0.5)
			var cc := col * Color(shade, shade, shade, 1.0)
			_emit_tri(st, p00, p01, p11, cc, cc, cc)
			_emit_tri(st, p00, p11, p10, cc, cc, cc)


static func _puff_pt(phi: float, theta: float, rxz: float, ry: float, seed_i: int) -> Vector3:
	var wob := 0.84 + 0.28 * sin(float(seed_i) * 2.31 + theta * 2.0)
	return Vector3(sin(phi) * cos(theta) * rxz * wob, cos(phi) * ry * wob, sin(phi) * sin(theta) * rxz * wob)


static func _add_needle_cluster(st: SurfaceTool, center: Vector3, r: float, h: float, col: Color, segs: int) -> void:
	var apex := center + Vector3(0.0, h, 0.0)
	var base := center - Vector3(0.0, h * 0.35, 0.0)
	for s in segs:
		var a0 := TAU * float(s) / float(segs)
		var a1 := TAU * float(s + 1) / float(segs)
		var p0 := center + Vector3(cos(a0) * r, 0.0, sin(a0) * r)
		var p1 := center + Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		_emit_tri(st, p0, p1, apex, col.darkened(0.08), col.darkened(0.08), col.lightened(0.14))
		_emit_tri(st, p1, p0, base, col.darkened(0.12), col.darkened(0.12), col.darkened(0.24))


static func _add_hanging_ribbon(st: SurfaceTool, top: Vector3, bot: Vector3, w: float, col: Color) -> void:
	var side := Vector3(w * 0.5, 0.0, w * 0.35)
	_emit_tri(st, top - side, top + side, bot, col.lightened(0.06), col.lightened(0.06), col.darkened(0.16))


static func _emit_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)
