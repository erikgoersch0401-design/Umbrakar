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
	# Harmonisiert mit HollowFoliage-Fichten-LOD statt alter spitzer Kegel-Optik
	_pine_mesh = HollowFoliage.get_tree_mesh_lod("spruce", 1)
	return _pine_mesh


static func get_rock_mesh() -> ArrayMesh:
	if _rock_mesh != null:
		return _rock_mesh
	# Harmonisiert mit HollowRocks-Bruchfelsen (Subdiv-1-LOD, scharfe Bruchflaechen)
	_rock_mesh = HollowRocks.get_archetype_mesh_lod("boulder")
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
