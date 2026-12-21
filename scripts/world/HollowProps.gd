class_name HollowProps
extends RefCounted

## Prozedurale 3D-Props fuer Umbrakar: Hollow (Phase 3.5).
## Echte organische Nadelbaeume, Schiefer-Felsen & leuchtende blaue Hollow-Kristalle
## fuer schnelles GPU-Instancing via MultiMeshInstance3D (kein Minecraft-Wuerfel-Laub!).

static var _pine_mesh: ArrayMesh = null
static var _rock_mesh: ArrayMesh = null
static var _crystal_mesh: ArrayMesh = null
static var _crystal_mat: StandardMaterial3D = null


static func get_pine_mesh() -> ArrayMesh:
	if _pine_mesh != null:
		return _pine_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Dunkler, verjuengter Stamm
	_add_cone(st, Vector3(0.0, 0.0, 0.0), 0.34, 0.14, 5.8, 7, Color("#332922"))
	# 4 abgestufte nordische Tannen-Kronen (gedaempftes Blau-Gruen)
	_add_cone(st, Vector3(0.0, 2.0, 0.0), 2.35, 0.35, 3.0, 8, Color("#1D3830"))
	_add_cone(st, Vector3(0.0, 3.7, 0.0), 1.90, 0.28, 2.8, 8, Color("#214037"))
	_add_cone(st, Vector3(0.0, 5.2, 0.0), 1.40, 0.20, 2.4, 7, Color("#254A3E"))
	_add_cone(st, Vector3(0.0, 6.5, 0.0), 0.88, 0.04, 2.0, 7, Color("#2B5548"))

	st.generate_normals()
	_pine_mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.88
	mat.metallic = 0.02
	_pine_mesh.surface_set_material(0, mat)
	return _pine_mesh


static func get_rock_mesh() -> ArrayMesh:
	if _rock_mesh != null:
		return _rock_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Unregelmaessiger geschichteter Schiefer-Fels
	var rings := 4
	var segs := 8
	var pts: Array[Array] = []
	for r in range(rings + 1):
		var v := float(r) / float(rings)
		var phi := v * PI
		var row: Array[Vector3] = []
		for s in range(segs):
			var u := float(s) / float(segs)
			var theta := u * TAU
			var base := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			var wobble := 0.82 + 0.28 * sin(theta * 3.0 + float(r) * 1.9) * cos(phi * 2.0)
			if r == rings:
				wobble = 0.5
			var p := base * wobble
			p.y = (p.y + 0.72) * 0.92
			row.append(p)
		pts.append(row)

	var col_top := Color("#3E4954")
	var col_bot := Color("#232B33")
	for r in range(rings):
		for s in range(segs):
			var sn := (s + 1) % segs
			var a: Vector3 = pts[r][s]
			var b: Vector3 = pts[r][sn]
			var c: Vector3 = pts[r + 1][sn]
			var d: Vector3 = pts[r + 1][s]
			var ct := col_bot.lerp(col_top, clampf(a.y * 0.55, 0.0, 1.0))
			_emit_tri(st, a, b, c, ct)
			_emit_tri(st, a, c, d, ct)

	st.generate_normals()
	_rock_mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.82
	mat.metallic = 0.06
	_rock_mesh.surface_set_material(0, mat)
	return _rock_mesh


static func get_crystal_mesh() -> ArrayMesh:
	if _crystal_mesh != null:
		return _crystal_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 3 schraeg wachsende eisblaue Hollow-Kristallspitzen
	_add_tilted_cone(st, Vector3(0.0, 0.0, 0.0), Vector3(0.06, 1.0, 0.04).normalized(), 0.24, 0.02, 1.75, 5, Color("#56C8FF"))
	_add_tilted_cone(st, Vector3(0.22, 0.0, 0.14), Vector3(0.32, 0.92, 0.18).normalized(), 0.17, 0.02, 1.25, 5, Color("#3AA8F0"))
	_add_tilted_cone(st, Vector3(-0.20, 0.0, 0.10), Vector3(-0.28, 0.94, 0.12).normalized(), 0.15, 0.02, 1.05, 5, Color("#7AD8FF"))

	st.generate_normals()
	_crystal_mesh = st.commit()
	_crystal_mat = StandardMaterial3D.new()
	_crystal_mat.vertex_color_use_as_albedo = true
	_crystal_mat.emission_enabled = true
	_crystal_mat.emission = Color("#3BB8FF")
	_crystal_mat.emission_energy_multiplier = 2.4
	_crystal_mat.roughness = 0.18
	_crystal_mat.metallic = 0.15
	_crystal_mesh.surface_set_material(0, _crystal_mat)
	return _crystal_mesh


static func _add_cone(st: SurfaceTool, base_pos: Vector3, r_bot: float, r_top: float, height: float, segs: int, col: Color) -> void:
	for s in segs:
		var a0 := TAU * float(s) / float(segs)
		var a1 := TAU * float(s + 1) / float(segs)
		var b0 := base_pos + Vector3(cos(a0) * r_bot, 0.0, sin(a0) * r_bot)
		var b1 := base_pos + Vector3(cos(a1) * r_bot, 0.0, sin(a1) * r_bot)
		var t0 := base_pos + Vector3(cos(a0) * r_top, height, sin(a0) * r_top)
		var t1 := base_pos + Vector3(cos(a1) * r_top, height, sin(a1) * r_top)
		var shade := 0.88 + 0.18 * (0.5 + 0.5 * cos(a0 + 0.6))
		var c := col * Color(shade, shade, shade, 1.0)
		_emit_tri(st, b0, b1, t1, c)
		_emit_tri(st, b0, t1, t0, c)
		# Bodenkappe
		_emit_tri(st, base_pos, b1, b0, col * Color(0.7, 0.7, 0.7, 1.0))


static func _add_tilted_cone(st: SurfaceTool, base_pos: Vector3, up_dir: Vector3, r_bot: float, r_top: float, height: float, segs: int, col: Color) -> void:
	var side := up_dir.cross(Vector3.FORWARD)
	if side.length_squared() < 0.01:
		side = up_dir.cross(Vector3.RIGHT)
	side = side.normalized()
	var fwd := side.cross(up_dir).normalized()
	for s in segs:
		var a0 := TAU * float(s) / float(segs)
		var a1 := TAU * float(s + 1) / float(segs)
		var d0 := side * cos(a0) + fwd * sin(a0)
		var d1 := side * cos(a1) + fwd * sin(a1)
		var b0 := base_pos + d0 * r_bot
		var b1 := base_pos + d1 * r_bot
		var t0 := base_pos + up_dir * height + d0 * r_top
		var t1 := base_pos + up_dir * height + d1 * r_top
		_emit_tri(st, b0, b1, t1, col)
		_emit_tri(st, b0, t1, t0, col)


static func _emit_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
