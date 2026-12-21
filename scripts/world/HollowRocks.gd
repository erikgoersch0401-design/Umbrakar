class_name HollowRocks
extends RefCounted

## Prozedurale Steinarten fuer Umbrakar: Hollow (v0.5.0).
## 9 klar unterscheidbare Steinarten (7 natuerliche + 2 eigene Hollow-Eigenarten).
## Alle Felsen haben eine verankerte Basis (wachsen aus dem Hang statt zu schweben).

const ROCK_TYPES := [
	"felsen", "granit", "basalt", "sandstein", "kalkstein",
	"schiefer", "flusskiesel", "nachtglanz", "glutader"
]

const ROCK_INFO := {
	"felsen": {"name": "Felsen", "desc": "Klassisches graues Hauptgestein, kantig gebrochen, Moos oben."},
	"granit": {"name": "Granit", "desc": "Hellgrau gesprenkelt, rundlich verwittert."},
	"basalt": {"name": "Basalt", "desc": "Dunkelanthrazit, sechseckig saeulenfoermig."},
	"sandstein": {"name": "Sandstein", "desc": "Warm ocker-orange, horizontal geschichtet."},
	"kalkstein": {"name": "Kalkstein", "desc": "Hell-creme, weich gerundet und zerfurcht."},
	"schiefer": {"name": "Schiefer", "desc": "Dunkel-blaugrau, plattig geschichtet, leicht glaenzend."},
	"flusskiesel": {"name": "Flusskiesel", "desc": "Glatt gerundete, nass glaenzende Ufersteine."},
	"nachtglanz": {"name": "Nachtglanz-Stein", "desc": "Hollow-Eigenart: fast schwarz mit kaltem violettem Schimmer."},
	"glutader": {"name": "Glutader-Stein", "desc": "Hollow-Eigenart: dunkles Vulkangestein mit warmen Glutadern."}
}

static var _cache: Dictionary = {}


static func get_rock_mesh(rock_type: String) -> ArrayMesh:
	if _cache.has(rock_type):
		return _cache[rock_type]
	var mesh: ArrayMesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.84
	mat.metallic = 0.04
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	match rock_type:
		"felsen":
			mesh = _build_faceted_rock(Color("#697075"), Color("#3D4349"), Color("#3E5B32"), 1.0, 0.34, true)
		"granit":
			mesh = _build_faceted_rock(Color("#A8A6A1"), Color("#6C6A67"), Color("#898680"), 0.92, 0.16, false, true)
			mat.roughness = 0.78
		"basalt":
			mesh = _build_basalt_columns()
			mat.roughness = 0.76
			mat.metallic = 0.08
		"sandstein":
			mesh = _build_layered_rock(Color("#C98F5B"), Color("#8A5833"), 1.05, 5)
			mat.roughness = 0.90
		"kalkstein":
			mesh = _build_faceted_rock(Color("#D8D2C2"), Color("#A9A292"), Color("#C6C0B0"), 0.88, 0.18, false)
			mat.roughness = 0.92
		"schiefer":
			mesh = _build_layered_rock(Color("#36414D"), Color("#1E252D"), 0.72, 7)
			mat.roughness = 0.44
			mat.metallic = 0.12
		"flusskiesel":
			mesh = _build_pebble_cluster()
			mat.roughness = 0.24
			mat.metallic = 0.08
		"nachtglanz":
			mesh = _build_faceted_rock(Color("#2B233D"), Color("#12101A"), Color("#5B3F8A"), 0.96, 0.30, false)
			mat.roughness = 0.28
			mat.metallic = 0.32
			mat.emission_enabled = true
			mat.emission = Color("#5A3499")
			mat.emission_energy_multiplier = 0.42
		"glutader":
			mesh = _build_glutader_rock()
			mat.roughness = 0.56
			mat.metallic = 0.14
			mat.emission_enabled = true
			mat.emission = Color("#FF6A1A")
			mat.emission_energy_multiplier = 0.65
		_:
			mesh = _build_faceted_rock(Color("#697075"), Color("#3D4349"), Color("#3E5B32"), 1.0, 0.34, true)

	mesh.surface_set_material(0, mat)
	_cache[rock_type] = mesh
	return mesh


static func _build_faceted_rock(col_top: Color, col_bot: Color, col_accent: Color, height_scale: float, jagged: float, moss_top: bool, speckled: bool = false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 5
	var segs := 9
	var pts: Array = []
	for r in range(rings + 1):
		var phi := float(r) / float(rings) * PI
		var row: Array[Vector3] = []
		for s in segs:
			var theta := float(s) / float(segs) * TAU
			var base := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			var n := sin(theta * 3.0 + float(r) * 1.7) * cos(phi * 2.5 - float(s) * 0.6)
			var rad := 1.0 + n * jagged
			var p := base * rad
			p.y = (p.y * height_scale) + 0.38 * height_scale
			if r == rings:
				p.y = -0.35 # fest im Boden verankert
			row.append(p)
		pts.append(row)

	for r in rings:
		for s in segs:
			var sn := (s + 1) % segs
			var a: Vector3 = pts[r][s]
			var b: Vector3 = pts[r][sn]
			var c: Vector3 = pts[r + 1][sn]
			var d: Vector3 = pts[r + 1][s]
			var avg_y := (a.y + b.y + c.y + d.y) * 0.25
			var col := col_bot.lerp(col_top, clampf((avg_y + 0.1) * 0.72, 0.0, 1.0))
			if moss_top and r <= 1 and (s % 2 == 0 or r == 0):
				col = col.lerp(col_accent, 0.72)
			elif speckled and ((r * 7 + s * 3) % 4 == 0):
				col = col.lerp(col_accent.darkened(0.28), 0.55)
			elif not moss_top and not speckled and r == 0:
				col = col.lerp(col_accent, 0.45)
			_emit_tri(st, a, b, c, col)
			_emit_tri(st, a, c, d, col)
	st.generate_normals()
	return st.commit()


static func _build_basalt_columns() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var specs := [
		[Vector2(0.0, 0.0), 0.36, 1.95],
		[Vector2(0.52, 0.20), 0.30, 1.45],
		[Vector2(-0.48, 0.28), 0.32, 1.62],
		[Vector2(0.18, -0.52), 0.28, 1.18],
		[Vector2(-0.34, -0.42), 0.27, 0.95]
	]
	for i in specs.size():
		var off: Vector2 = specs[i][0]
		var r: float = specs[i][1]
		var h: float = specs[i][2]
		var c_side := Color("#23282E").lerp(Color("#363D46"), float(i % 2) * 0.45)
		var c_top := Color("#454D57")
		for s in 6:
			var a0 := TAU * float(s) / 6.0
			var a1 := TAU * float(s + 1) / 6.0
			var b0 := Vector3(off.x + cos(a0) * r, -0.35, off.y + sin(a0) * r)
			var b1 := Vector3(off.x + cos(a1) * r, -0.35, off.y + sin(a1) * r)
			var t0 := Vector3(off.x + cos(a0) * r * 0.96, h, off.y + sin(a0) * r * 0.96)
			var t1 := Vector3(off.x + cos(a1) * r * 0.96, h, off.y + sin(a1) * r * 0.96)
			_emit_tri(st, b0, b1, t1, c_side)
			_emit_tri(st, b0, t1, t0, c_side)
			_emit_tri(st, Vector3(off.x, h + 0.04, off.y), t0, t1, c_top)
	st.generate_normals()
	return st.commit()


static func _build_layered_rock(col_a: Color, col_b: Color, h_scale: float, layers: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in layers:
		var t := float(l) / float(layers)
		var y0 := -0.32 + t * 1.25 * h_scale - 0.06
		var y1 := -0.32 + (t + 1.0 / float(layers)) * 1.25 * h_scale + 0.04
		var rad := lerpf(1.22, 0.76, t) * (0.94 + 0.08 * sin(float(l) * 2.1))
		var off := Vector2(sin(float(l) * 1.5) * 0.08, cos(float(l) * 1.8) * 0.06)
		var col := col_a.lerp(col_b, float(l % 2) * 0.65)
		var segs := 8
		for s in segs:
			var a0 := TAU * float(s) / float(segs)
			var a1 := TAU * float(s + 1) / float(segs)
			var b0 := Vector3(off.x + cos(a0) * rad, y0, off.y + sin(a0) * rad)
			var b1 := Vector3(off.x + cos(a1) * rad, y0, off.y + sin(a1) * rad)
			var t0 := Vector3(off.x + cos(a0) * rad * 0.96, y1, off.y + sin(a0) * rad * 0.96)
			var t1 := Vector3(off.x + cos(a1) * rad * 0.96, y1, off.y + sin(a1) * rad * 0.96)
			_emit_tri(st, b0, b1, t1, col)
			_emit_tri(st, b0, t1, t0, col)
			_emit_tri(st, Vector3(off.x, y1, off.y), t0, t1, col.lightened(0.06))
			_emit_tri(st, Vector3(off.x, y0, off.y), b1, b0, col.darkened(0.10))
	st.generate_normals()
	return st.commit()


static func _build_pebble_cluster() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pebbles := [
		[Vector3(0.0, 0.10, 0.0), Vector3(0.45, 0.24, 0.38), Color("#6E675C")],
		[Vector3(0.55, 0.06, 0.22), Vector3(0.32, 0.18, 0.28), Color("#545B61")],
		[Vector3(-0.42, 0.08, 0.35), Vector3(0.36, 0.20, 0.26), Color("#8B806D")],
		[Vector3(0.18, 0.05, -0.46), Vector3(0.28, 0.15, 0.24), Color("#4C5157")]
	]
	for p in pebbles:
		var pos: Vector3 = p[0]
		var sc: Vector3 = p[1]
		var col: Color = p[2]
		var rings := 3
		var segs := 7
		for r in rings:
			var phi0 := float(r) / float(rings) * PI
			var phi1 := float(r + 1) / float(rings) * PI
			for s in segs:
				var t0 := float(s) / float(segs) * TAU
				var t1 := float(s + 1) / float(segs) * TAU
				var a := pos + Vector3(sin(phi0) * cos(t0) * sc.x, cos(phi0) * sc.y, sin(phi0) * sin(t0) * sc.z)
				var b := pos + Vector3(sin(phi0) * cos(t1) * sc.x, cos(phi0) * sc.y, sin(phi0) * sin(t1) * sc.z)
				var c := pos + Vector3(sin(phi1) * cos(t1) * sc.x, cos(phi1) * sc.y, sin(phi1) * sin(t1) * sc.z)
				var d := pos + Vector3(sin(phi1) * cos(t0) * sc.x, cos(phi1) * sc.y, sin(phi1) * sin(t0) * sc.z)
				_emit_tri(st, a, b, c, col)
				_emit_tri(st, a, c, d, col)
	st.generate_normals()
	return st.commit()


static func _build_glutader_rock() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 5
	var segs := 9
	var pts: Array = []
	for r in range(rings + 1):
		var phi := float(r) / float(rings) * PI
		var row: Array[Vector3] = []
		for s in segs:
			var theta := float(s) / float(segs) * TAU
			var base := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			var rad := 1.0 + sin(theta * 3.0 + float(r) * 1.9) * 0.24
			var p := base * rad
			p.y = p.y * 0.96 + 0.36
			if r == rings:
				p.y = -0.35
			row.append(p)
		pts.append(row)

	var dark_col := Color("#232022")
	var ember_col := Color("#FF6E1F")
	for r in rings:
		for s in segs:
			var sn := (s + 1) % segs
			var a: Vector3 = pts[r][s]
			var b: Vector3 = pts[r][sn]
			var c: Vector3 = pts[r + 1][sn]
			var d: Vector3 = pts[r + 1][s]
			var is_vein := ((r == 2 and s % 2 == 0) or (s == 3 and r >= 1 and r <= 3))
			var col := ember_col if is_vein else dark_col.lerp(Color("#3A3538"), float(r % 2) * 0.5)
			_emit_tri(st, a, b, c, col)
			_emit_tri(st, a, c, d, col)
	st.generate_normals()
	return st.commit()


static func _emit_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(c)
	st.set_color(col)
	st.add_vertex(b)
