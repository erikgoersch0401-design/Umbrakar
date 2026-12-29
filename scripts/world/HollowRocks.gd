class_name HollowRocks
extends RefCounted

## Prozedurale High-Detail-Gesteine fuer Umbrakar: Hollow (v0.6.0).
## Alle 9 Steinarten nutzen unterteilte Ikosphaeren (Subdiv 2 = 320 Dreiecke je Fels)
## mit Bruchflaechen-Displacement + echte CC0 1K PBR-Gesteinsshader (inkl. Top-Moos!).
## KEINE glatten Kugeln, KEINE glänzenden UFO-Kiesel, KEINE gelben Pfannkuchen-Scheiben mehr!

const ROCK_TYPES := [
	"felsen", "granit", "basalt", "sandstein", "kalkstein",
	"schiefer", "flusskiesel", "nachtglanz", "glutader"
]

const ROCK_LABELS := {
	"felsen": "Felsen (Grau)",
	"granit": "Granit",
	"basalt": "Basalt",
	"sandstein": "Sandstein",
	"kalkstein": "Kalkstein",
	"schiefer": "Schiefer",
	"flusskiesel": "Flusskiesel",
	"nachtglanz": "Nachtglanz-Stein",
	"glutader": "Glutader-Stein"
}

const ARCHETYPE_COLLIDER_BOUNDS := {
	"boulder": {"rx": 1.25, "rz": 1.10, "min_y": -0.48, "max_y": 1.08},
	"granite": {"rx": 1.45, "rz": 1.32, "min_y": -0.65, "max_y": 1.45},
	"basalt": {"rx": 0.92, "rz": 0.92, "min_y": -0.35, "max_y": 1.35},
	"sandstone": {"rx": 1.52, "rz": 1.14, "min_y": -0.46, "max_y": 1.12},
	"slate": {"rx": 1.38, "rz": 1.02, "min_y": -0.24, "max_y": 0.82},
	"pebble": {"rx": 0.82, "rz": 0.72, "min_y": -0.22, "max_y": 0.38},
	"crystal_cluster": {"rx": 0.68, "rz": 0.68, "min_y": -0.28, "max_y": 2.00},
	"monolith": {"rx": 0.88, "rz": 0.74, "min_y": -0.22, "max_y": 2.75},
	"spire": {"rx": 0.88, "rz": 0.82, "min_y": -0.55, "max_y": 3.10},
	"slab_flat": {"rx": 1.65, "rz": 1.28, "min_y": -0.30, "max_y": 0.42},
	"nachtglanz": {"rx": 1.12, "rz": 1.04, "min_y": -0.50, "max_y": 1.05},
	"glutader": {"rx": 1.16, "rz": 1.08, "min_y": -0.52, "max_y": 1.10}
}

static var _cache: Dictionary = {}
static var _prewarmed: bool = false


static func clear_cache() -> void:
	_cache.clear()
	_arch_cache.clear()
	_arch_lod_cache.clear()
	_prewarmed = false


static func prewarm_all_meshes() -> void:
	if _prewarmed:
		return
	_prewarmed = true
	HollowMaterials.ensure_initialized()
	for ak in ARCHETYPE_COLLIDER_BOUNDS.keys():
		get_archetype_mesh(str(ak))
		get_archetype_mesh_lod(str(ak))
	for rt in ROCK_TYPES:
		get_rock_mesh(str(rt))


static func get_collider_bounds(shape_key: String) -> Dictionary:
	return ARCHETYPE_COLLIDER_BOUNDS.get(shape_key, ARCHETYPE_COLLIDER_BOUNDS["boulder"])


static func get_rock_mesh(rock_type: String) -> ArrayMesh:
	if _cache.has(rock_type):
		return _cache[rock_type]
	var mesh: ArrayMesh
	match rock_type:
		"felsen": mesh = _build_fractured_boulder(Vector3(1.42, 0.92, 1.24), 11, 0.28, 3, false)
		"granit": mesh = _build_fractured_boulder(Vector3(1.65, 1.25, 1.48), 23, 0.34, 4, false)
		"basalt": mesh = _build_basalt_cluster()
		"sandstein": mesh = _build_sandstone_outcrop()
		"kalkstein": mesh = _build_fractured_boulder(Vector3(1.38, 1.04, 1.20), 47, 0.24, 3, false)
		"schiefer": mesh = _build_slate_formation()
		"flusskiesel": mesh = _build_pebble_cluster()
		"nachtglanz": mesh = _build_fractured_boulder(Vector3(1.22, 0.98, 1.12), 71, 0.36, 5, true)
		"glutader": mesh = _build_fractured_boulder(Vector3(1.28, 1.02, 1.16), 89, 0.38, 5, true)
		_: mesh = _build_fractured_boulder(Vector3(1.40, 0.90, 1.22), 11, 0.28, 3, false)
	mesh.surface_set_material(0, HollowMaterials.get_rock_material(rock_type))
	_cache[rock_type] = mesh
	return mesh


static var _arch_cache: Dictionary = {}
static var _arch_lod_cache: Dictionary = {}


static func get_archetype_mesh(shape_key: String) -> ArrayMesh:
	if _arch_cache.has(shape_key):
		return _arch_cache[shape_key]
	var mesh: ArrayMesh
	match shape_key:
		"boulder": mesh = _build_fractured_boulder(Vector3(1.42, 0.92, 1.24), 11, 0.28, 3, false)
		"granite": mesh = _build_fractured_boulder(Vector3(1.65, 1.25, 1.48), 23, 0.34, 4, false)
		"basalt": mesh = _build_basalt_cluster()
		"sandstone": mesh = _build_sandstone_outcrop()
		"slate": mesh = _build_slate_formation()
		"pebble": mesh = _build_pebble_cluster()
		"crystal_cluster": mesh = _build_crystal_cluster()
		"monolith": mesh = _build_monolith()
		"spire": mesh = _build_spire()
		"slab_flat": mesh = _build_slab_flat()
		_: mesh = _build_fractured_boulder(Vector3(1.40, 0.92, 1.22), 11, 0.28, 3, false)
	mesh.surface_set_material(0, HollowMaterials.get_instanced_rock_material())
	_arch_cache[shape_key] = mesh
	return mesh


## Subdiv-1-LOD-Felsmeshes fuer Mittel-/Fernbereich (80 statt 320-1280 Dreiecke je Fels, identisches PBR-Material).
static func get_archetype_mesh_lod(shape_key: String) -> ArrayMesh:
	if _arch_lod_cache.has(shape_key):
		return _arch_lod_cache[shape_key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mesh: ArrayMesh = null
	match shape_key:
		"boulder":
			_append_fractured_ico(st, Vector3.ZERO, Vector3(1.42, 0.92, 1.24), 11, 0.28, 3, false, 1)
		"granite":
			_append_fractured_ico(st, Vector3.ZERO, Vector3(1.65, 1.25, 1.48), 23, 0.34, 4, false, 1)
		"basalt":
			_append_fractured_ico(st, Vector3(0.0, 0.26, 0.0), Vector3(0.95, 1.18, 0.88), 31, 0.24, 3, false, 1, Vector3(0.05, 0.2, -0.04))
			_append_fractured_ico(st, Vector3(0.55, 0.04, 0.24), Vector3(0.68, 0.78, 0.62), 37, 0.22, 2, false, 1, Vector3(-0.08, 0.9, 0.06))
		"sandstone":
			_append_fractured_ico(st, Vector3.ZERO, Vector3(1.75, 0.92, 1.28), 37, 0.24, 3, false, 1)
		"slate":
			_append_fractured_ico(st, Vector3(0.0, 0.16, 0.0), Vector3(1.58, 0.52, 1.12), 53, 0.24, 4, false, 1, Vector3(0.16, 0.0, 0.12))
		"pebble":
			_append_fractured_ico(st, Vector3(0.0, -0.02, 0.0), Vector3(0.66, 0.34, 0.56), 61, 0.14, 1, false, 1)
			_append_fractured_ico(st, Vector3(0.54, -0.05, 0.24), Vector3(0.42, 0.25, 0.36), 63, 0.15, 1, false, 1)
		"crystal_cluster":
			mesh = _build_crystal_cluster()
		"monolith":
			_append_fractured_ico(st, Vector3(0.0, 0.82, 0.0), Vector3(0.92, 1.92, 0.76), 91, 0.22, 3, false, 1, Vector3(0.04, 0.1, -0.04))
		"spire":
			_append_fractured_ico(st, Vector3(0.0, 0.65, 0.0), Vector3(0.95, 2.35, 0.88), 97, 0.26, 3, false, 1, Vector3(0.08, 0.0, -0.06))
		"slab_flat":
			_append_fractured_ico(st, Vector3(0.0, -0.08, 0.0), Vector3(1.92, 0.44, 1.48), 103, 0.16, 2, false, 1)
		_:
			_append_fractured_ico(st, Vector3.ZERO, Vector3(1.40, 0.92, 1.22), 11, 0.28, 3, false, 1)
	if mesh == null:
		st.index()
		st.generate_normals()
		mesh = st.commit()
	mesh.surface_set_material(0, HollowMaterials.get_instanced_rock_material())
	_arch_lod_cache[shape_key] = mesh
	return mesh


static func _build_crystal_cluster() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var specs := [
		[Vector3(0.0, -0.25, 0.0), 0.30, 2.25, Vector3(0.06, 0.0, -0.05)],
		[Vector3(0.45, -0.28, 0.16), 0.22, 1.65, Vector3(-0.22, 0.4, 0.18)],
		[Vector3(-0.38, -0.28, 0.24), 0.21, 1.42, Vector3(0.24, -0.3, -0.20)],
		[Vector3(0.14, -0.28, -0.42), 0.19, 1.28, Vector3(-0.18, 0.6, -0.24)],
		[Vector3(-0.22, -0.28, -0.34), 0.17, 1.05, Vector3(0.26, 0.2, 0.22)],
	]
	for sp in specs:
		_add_crystal_prism(st, sp[0], float(sp[1]), float(sp[2]), sp[3])
	st.generate_normals()
	return st.commit()


static func _add_crystal_prism(st: SurfaceTool, base: Vector3, rad: float, height: float, tilt: Vector3) -> void:
	var basis := Basis.from_euler(tilt)
	var sides := 6
	var body_h := height * 0.72
	var b_pts: Array[Vector3] = []
	var m_pts: Array[Vector3] = []
	for i in sides:
		var a := TAU * float(i) / float(sides)
		b_pts.append(base + basis * Vector3(cos(a) * rad, 0.0, sin(a) * rad))
		m_pts.append(base + basis * Vector3(cos(a) * rad * 0.78, body_h, sin(a) * rad * 0.78))
	var tip := base + basis * Vector3(0.0, height, 0.0)
	for i in sides:
		var j := (i + 1) % sides
		_emit_tri(st, b_pts[i], b_pts[j], m_pts[j], Color.WHITE)
		_emit_tri(st, b_pts[i], m_pts[j], m_pts[i], Color.WHITE)
		_emit_tri(st, m_pts[i], m_pts[j], tip, Color.WHITE)


static func _build_monolith() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_fractured_ico(st, Vector3(0.0, 0.78, 0.0), Vector3(0.92, 1.92, 0.76), 91, 0.22, 3, false, 2, Vector3(0.04, 0.1, -0.04))
	_append_fractured_ico(st, Vector3(0.18, 1.55, -0.10), Vector3(0.68, 1.12, 0.58), 93, 0.20, 2, false, 2, Vector3(-0.06, 0.3, 0.05))
	st.index()
	st.generate_normals()
	return st.commit()


static func _build_spire() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_fractured_ico(st, Vector3(0.0, 0.65, 0.0), Vector3(0.95, 2.35, 0.88), 97, 0.26, 3, false, 2, Vector3(0.08, 0.0, -0.06))
	st.index()
	st.generate_normals()
	return st.commit()


static func _build_slab_flat() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_fractured_ico(st, Vector3(0.0, -0.08, 0.0), Vector3(1.92, 0.44, 1.48), 103, 0.16, 2, false, 2)
	st.index()
	st.generate_normals()
	return st.commit()


## --- Unterteilte Bruch-Ikosphaere (echte Fels-Facetten & glatte Normale) ---

static func _build_fractured_boulder(scale: Vector3, seed_val: int, rough_amp: float, cut_planes: int, has_veins: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_fractured_ico(st, Vector3.ZERO, scale, seed_val, rough_amp, cut_planes, has_veins, 2)
	st.index()
	st.generate_normals()
	return st.commit()


static func _build_basalt_cluster() -> ArrayMesh:
	# Organische vulkanische Basalt-Felsgruppe (keine kantigen 6-Eck-Prismen oder Low-Poly-Oktaeder!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_fractured_ico(st, Vector3(0.0, 0.26, 0.0), Vector3(0.95, 1.18, 0.88), 31, 0.24, 3, false, 2, Vector3(0.05, 0.2, -0.04))
	_append_fractured_ico(st, Vector3(0.58, 0.04, 0.24), Vector3(0.68, 0.78, 0.62), 37, 0.22, 2, false, 2, Vector3(-0.08, 0.9, 0.06))
	_append_fractured_ico(st, Vector3(-0.54, -0.02, 0.30), Vector3(0.62, 0.66, 0.58), 41, 0.20, 2, false, 2, Vector3(0.06, 1.8, -0.07))
	_append_fractured_ico(st, Vector3(0.14, 0.06, -0.54), Vector3(0.60, 0.84, 0.56), 43, 0.24, 3, false, 2, Vector3(-0.05, 2.5, 0.05))
	st.index()
	st.generate_normals()
	return st.commit()


static func _build_sandstone_outcrop() -> ArrayMesh:
	# Organisch erodierter Felsvorsprung (geschichtet durch Wellen-Skalierung, KEINE Scheiben!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := _make_icosphere(2)
	var planes := _make_cut_planes(37, 3)
	for tri in base:
		var va := _deform_sandstone(tri[0], Vector3(1.75, 0.92, 1.28), planes)
		var vb := _deform_sandstone(tri[1], Vector3(1.75, 0.92, 1.28), planes)
		var vc := _deform_sandstone(tri[2], Vector3(1.75, 0.92, 1.28), planes)
		_emit_tri(st, va, vb, vc, Color.WHITE)
	st.index()
	st.generate_normals()
	return st.commit()


static func _build_slate_formation() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_fractured_ico(st, Vector3(0.0, 0.12, 0.0), Vector3(1.58, 0.48, 1.12), 53, 0.24, 4, false, 2, Vector3(0.18, 0.0, 0.12))
	_append_fractured_ico(st, Vector3(-0.32, 0.34, 0.22), Vector3(1.22, 0.38, 0.92), 59, 0.26, 4, false, 2, Vector3(-0.22, 0.0, 0.16))
	st.index()
	st.generate_normals()
	return st.commit()


static func _build_pebble_cluster() -> ArrayMesh:
	# Natuerliche Gruppe aus 4 glatt geschliffenen, organischen Ufer-/Feldsteinen (Subdiv 2, keine kantigen Oktaeder!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_fractured_ico(st, Vector3(0.0, -0.02, 0.0), Vector3(0.58, 0.32, 0.48), 61, 0.14, 1, false, 2)
	_append_fractured_ico(st, Vector3(0.58, -0.05, 0.24), Vector3(0.42, 0.25, 0.36), 63, 0.15, 1, false, 2)
	_append_fractured_ico(st, Vector3(-0.48, -0.06, 0.32), Vector3(0.38, 0.22, 0.32), 67, 0.14, 1, false, 2)
	_append_fractured_ico(st, Vector3(0.14, -0.06, -0.44), Vector3(0.34, 0.20, 0.30), 69, 0.15, 1, false, 2)
	st.index()
	st.generate_normals()
	return st.commit()


## --- Helfer ---

static func _append_fractured_ico(st: SurfaceTool, offset: Vector3, scale: Vector3, seed_val: int,
		rough_amp: float, cut_planes: int, has_veins: bool, subdiv: int, tilt: Vector3 = Vector3.ZERO) -> void:
	var tris := _make_icosphere(subdiv)
	var planes := _make_cut_planes(seed_val, cut_planes)
	var basis := Basis.from_euler(tilt)
	for tri in tris:
		var va := _deform_point(tri[0], scale, seed_val, rough_amp, planes)
		var vb := _deform_point(tri[1], scale, seed_val, rough_amp, planes)
		var vc := _deform_point(tri[2], scale, seed_val, rough_amp, planes)
		var col := Color.WHITE
		_emit_tri(st, offset + basis * va, offset + basis * vb, offset + basis * vc, col)


static func _make_cut_planes(seed_val: int, count: int) -> Array:
	var planes: Array = []
	for i in count:
		var ang := float(seed_val * 13 + i * 73) * 0.17
		var elev := sin(float(seed_val + i * 19) * 0.31) * 0.65 + 0.15
		var n := Vector3(cos(ang), elev, sin(ang)).normalized()
		var dist := 0.68 + float((seed_val + i * 29) % 10) * 0.025
		planes.append([n, dist])
	return planes


static func _deform_point(p: Vector3, scale: Vector3, seed_val: int, rough_amp: float, planes: Array) -> Vector3:
	var s := float(seed_val) * 0.73
	var n1 := sin(p.x * 3.1 + s) * cos(p.y * 2.9 - s * 0.5) * sin(p.z * 3.3 + s * 0.3)
	var n2 := sin((p.x + p.z) * 5.7 - s) * cos(p.y * 4.9 + s * 0.8) * 0.45
	var r := 1.0 + (n1 * 0.7 + n2 * 0.3) * rough_amp
	var q := p * r
	for pl in planes:
		var pn: Vector3 = pl[0]
		var pd: float = pl[1]
		var d := q.dot(pn)
		if d > pd:
			q -= pn * (d - pd) * 0.78
	q = Vector3(q.x * scale.x, q.y * scale.y, q.z * scale.z)
	# Flacher Boden zum sicheren Eingraben im Hang
	if q.y < -scale.y * 0.52:
		q.y = -scale.y * 0.52
	return q


static func _deform_sandstone(p: Vector3, scale: Vector3, planes: Array) -> Vector3:
	var strata := sin(p.y * 10.5 + sin(p.x * 2.4) * 0.8) * 0.11
	var wave := sin(p.x * 2.8 + p.z * 2.1) * 0.14
	var q := p * (1.0 + strata + wave)
	for pl in planes:
		var pn: Vector3 = pl[0]
		var pd: float = pl[1]
		var d := q.dot(pn)
		if d > pd:
			q -= pn * (d - pd) * 0.65
	q = Vector3(q.x * scale.x, q.y * scale.y, q.z * scale.z)
	if q.y < -scale.y * 0.50:
		q.y = -scale.y * 0.50
	return q


static func _add_hex_column(st: SurfaceTool, base: Vector3, rad: float, height: float, rot: float) -> void:
	var sides := 6
	var top_tilt := Vector3(cos(rot) * 0.12, 0.0, sin(rot) * 0.12)
	var b_pts: Array[Vector3] = []
	var t_pts: Array[Vector3] = []
	for i in sides:
		var a := rot + TAU * float(i) / float(sides)
		b_pts.append(base + Vector3(cos(a) * rad, 0.0, sin(a) * rad))
		t_pts.append(base + Vector3(cos(a) * rad * 0.94, height + (cos(a) * top_tilt.x + sin(a) * top_tilt.z), sin(a) * rad * 0.94))
	var top_center := base + Vector3(0.0, height + 0.04, 0.0)
	for i in sides:
		var j := (i + 1) % sides
		_emit_tri(st, b_pts[i], b_pts[j], t_pts[j], Color.WHITE)
		_emit_tri(st, b_pts[i], t_pts[j], t_pts[i], Color.WHITE)
		_emit_tri(st, t_pts[i], t_pts[j], top_center, Color.WHITE)


static func _make_icosphere(subdiv: int) -> Array:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var v: Array[Vector3] = [
		Vector3(-1, t, 0).normalized(), Vector3(1, t, 0).normalized(), Vector3(-1, -t, 0).normalized(), Vector3(1, -t, 0).normalized(),
		Vector3(0, -1, t).normalized(), Vector3(0, 1, t).normalized(), Vector3(0, -1, -t).normalized(), Vector3(0, 1, -t).normalized(),
		Vector3(t, 0, -1).normalized(), Vector3(t, 0, 1).normalized(), Vector3(-t, 0, -1).normalized(), Vector3(-t, 0, 1).normalized(),
	]
	var tris: Array = [
		[v[0], v[11], v[5]], [v[0], v[5], v[1]], [v[0], v[1], v[7]], [v[0], v[7], v[10]], [v[0], v[10], v[11]],
		[v[1], v[5], v[9]], [v[5], v[11], v[4]], [v[11], v[10], v[2]], [v[10], v[7], v[6]], [v[7], v[1], v[8]],
		[v[3], v[9], v[4]], [v[3], v[4], v[2]], [v[3], v[2], v[6]], [v[3], v[6], v[8]], [v[3], v[8], v[9]],
		[v[4], v[9], v[5]], [v[2], v[4], v[11]], [v[6], v[2], v[10]], [v[8], v[6], v[7]], [v[9], v[8], v[1]],
	]
	for _s in subdiv:
		var next_tris: Array = []
		for tri in tris:
			var a: Vector3 = tri[0]
			var b: Vector3 = tri[1]
			var c: Vector3 = tri[2]
			var ab := (a + b).normalized()
			var bc := (b + c).normalized()
			var ca := (c + a).normalized()
			next_tris.append([a, ab, ca])
			next_tris.append([b, bc, ab])
			next_tris.append([c, ca, bc])
			next_tris.append([ab, bc, ca])
		tris = next_tris
	return tris


static func _emit_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col); st.add_vertex(a)
	st.set_color(col); st.add_vertex(c)
	st.set_color(col); st.add_vertex(b)
