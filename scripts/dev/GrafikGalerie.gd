extends Node3D

## Interne Grafik-Galerie (Testszene, NICHT im Spielmenue sichtbar).
## Zeigt alle 9 Baum-/Buscharten, Bodenbewuchs, alle 9 Steinarten,
## ein Mini-Bergprofil mit Schichtung und ein Wasserbecken mit Tiefenverlauf.

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	HollowMaterials.ensure_initialized()
	_build_ground_floor()
	_build_trees_row()
	_build_ground_cover_patch()
	_build_rocks_row()
	_build_mini_terrain_and_water()


func _build_ground_floor() -> void:
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(96, 64)
	floor_mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#2C3B2A")
	mat.roughness = 0.92
	floor_mi.material_override = mat
	add_child(floor_mi)


func _build_trees_row() -> void:
	var root_trees := Node3D.new()
	root_trees.name = "TreesGallery"
	root_trees.position = Vector3(-24.0, 0.0, -8.0)
	add_child(root_trees)

	for i in HollowFoliage.TREE_SPECIES.size():
		var sp: String = HollowFoliage.TREE_SPECIES[i]
		var mi := MeshInstance3D.new()
		mi.mesh = HollowFoliage.get_tree_mesh(sp)
		mi.position = Vector3(float(i) * 6.0, 0.0, 0.0)
		root_trees.add_child(mi)


func _build_ground_cover_patch() -> void:
	var root_g := Node3D.new()
	root_g.name = "GroundCoverGallery"
	root_g.position = Vector3(-14.0, 0.0, 4.0)
	add_child(root_g)

	for i in HollowFoliage.GROUND_TYPES.size():
		var kind: String = HollowFoliage.GROUND_TYPES[i]
		for j in 4:
			var mi := MeshInstance3D.new()
			mi.mesh = HollowFoliage.get_ground_mesh(kind)
			mi.position = Vector3(float(i) * 6.5 + (j % 2) * 1.4, 0.0, float(j / 2) * 1.4)
			mi.rotation.y = float(j) * 1.3
			root_g.add_child(mi)


func _build_rocks_row() -> void:
	var root_r := Node3D.new()
	root_r.name = "RocksGallery"
	root_r.position = Vector3(-16.0, 0.0, 14.0)
	add_child(root_r)

	for i in HollowRocks.ROCK_TYPES.size():
		var rt: String = HollowRocks.ROCK_TYPES[i]
		var mi := MeshInstance3D.new()
		mi.mesh = HollowRocks.get_rock_mesh(rt)
		mi.position = Vector3(float(i) * 4.0, 0.0, 0.0)
		root_r.add_child(mi)


func _build_mini_terrain_and_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size_x := 36
	var size_z := 24
	for z in size_z:
		for x in size_x:
			var fx0 := float(x) - 18.0
			var fz0 := float(z) - 12.0
			var p00 := _mini_pt(fx0, fz0)
			var p10 := _mini_pt(fx0 + 1.0, fz0)
			var p11 := _mini_pt(fx0 + 1.0, fz0 + 1.0)
			var p01 := _mini_pt(fx0, fz0 + 1.0)
			for p in [p00, p10, p11, p00, p11, p01]:
				st.set_color(Color(0.0, 0.0, 0.0, 1.0))
				st.add_vertex(p)
	st.generate_normals()
	var t_mesh := st.commit()
	var t_mi := MeshInstance3D.new()
	t_mi.mesh = t_mesh
	var t_mat := HollowMaterials.get_terrain_material().duplicate() as ShaderMaterial
	t_mat.set_shader_parameter("u_water_level", 2.2)
	t_mat.set_shader_parameter("u_snow_line", 10.5)
	t_mi.material_override = t_mat
	t_mi.position = Vector3(0.0, 0.0, -26.0)
	add_child(t_mi)

	# Wasserbecken mit Tiefenverlauf in COLOR.r
	var ws := SurfaceTool.new()
	ws.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wy := 2.2
	for z in size_z:
		for x in size_x:
			var fx0 := float(x) - 18.0
			var fz0 := float(z) - 12.0
			var corners := [
				Vector2(fx0, fz0), Vector2(fx0 + 1.0, fz0),
				Vector2(fx0 + 1.0, fz0 + 1.0), Vector2(fx0, fz0 + 1.0)
			]
			var idx_order := [0, 1, 2, 0, 2, 3]
			for ii in idx_order:
				var c: Vector2 = corners[ii]
				var terrain_y := _mini_pt(c.x, c.y).y
				var depth := clampf((wy - terrain_y) / 16.0, 0.0, 1.0)
				ws.set_color(Color(depth, 0.0, 0.0, 1.0))
				ws.set_normal(Vector3.UP)
				ws.add_vertex(Vector3(c.x, wy, c.y))
	var w_mi := MeshInstance3D.new()
	w_mi.mesh = ws.commit()
	w_mi.material_override = HollowMaterials.get_water_material()
	w_mi.position = Vector3(0.0, 0.0, -26.0)
	add_child(w_mi)


func _mini_pt(x: float, z: float) -> Vector3:
	var ridge := maxf(0.0, 14.0 - absf(x - 4.0) * 0.85 - (z + 6.0) * 0.55)
	var basin := -3.5 * exp(-((x + 7.0) * (x + 7.0) + (z - 2.0) * (z - 2.0)) / 52.0)
	var y := 2.0 + ridge * 0.8 + basin + sin(x * 0.35) * cos(z * 0.35) * 0.65
	return Vector3(x, maxf(0.1, y), z)
