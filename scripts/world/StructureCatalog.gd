class_name StructureCatalog
extends RefCounted

## Zentraler Katalog fuer alle 12 Gebaeude- & Struktur-GLBs (v0.47.0).
## Quelle: Umbrakar/3D-Assets/06_Strukturen_Minen_Tresor & 07_Dorf_Haeuser.
## Ergaenzt exakte Tuer-Konfiguration, sauberes Ausschneiden von Tuer-Kollisionsdreiecken,
## flache Schwellen-Rampen und interaktive E-Tueren (BuildingDoor) sowie village_structure-Metadaten.

const CATALOG := {
	"haus_kirche_zwei_boegen": {
		"path": "res://assets/models/buildings/haus_kirche_zwei_boegen.glb",
		"label": "Heiligtum · Bund der Zwei Boegen",
		"category": "village",
		"size": Vector3(8.59, 12.87, 10.21),
		"light_pos": Vector3(0.0, 2.2, 0.0),
		"light_color": Color(0.28, 0.72, 1.0),
		"light_energy": 2.4,
		"light_range": 10.5,
		"door": {"x": 0.0, "z": 3.74, "w": 1.88, "h": 2.60, "floor_y": 0.52, "ramp_top_z": 5.62, "ramp_run": 1.85, "double_leaf": true, "open_angle": -96.0, "label": "Kirchentür"},
	},
	"haus_marktstand": {
		"path": "res://assets/models/buildings/haus_marktstand.glb",
		"label": "Marktstand (Umbrakar-Blau)",
		"category": "village",
		"size": Vector3(4.62, 3.09, 2.71),
	},
	"haus_schmied": {
		"path": "res://assets/models/buildings/haus_schmied.glb",
		"label": "Schmiede (begehbar)",
		"category": "village",
		"size": Vector3(9.56, 6.73, 6.13),
		"light_pos": Vector3(2.1, 1.5, 0.0),
		"light_color": Color(1.0, 0.48, 0.14),
		"light_energy": 2.8,
		"light_range": 9.0,
		"door": {"x": -0.82, "z": 2.38, "w": 1.16, "h": 2.10, "floor_y": 0.31, "ramp_top_z": 2.68, "ramp_run": 1.45, "double_leaf": false, "open_angle": 98.0, "label": "Schmiedetür"},
	},
	"haus_bauer": {
		"path": "res://assets/models/buildings/haus_bauer.glb",
		"label": "Bauernhaus (Fachwerk)",
		"category": "village",
		"size": Vector3(7.68, 6.07, 6.60),
		"light_pos": Vector3(0.0, 1.8, 0.0),
		"light_color": Color(1.0, 0.76, 0.38),
		"light_energy": 1.6,
		"light_range": 7.5,
		"door": {"x": 0.0, "z": 2.38, "w": 1.22, "h": 2.00, "floor_y": 0.36, "ramp_top_z": 3.38, "ramp_run": 1.55, "double_leaf": false, "open_angle": 98.0, "label": "Haustür"},
	},
	"haus_zauberer": {
		"path": "res://assets/models/buildings/haus_zauberer.glb",
		"label": "Magierturm",
		"category": "village",
		"size": Vector3(6.61, 12.79, 6.61),
		"light_pos": Vector3(0.0, 11.4, 0.0),
		"light_color": Color(0.32, 0.76, 1.0),
		"light_energy": 2.2,
		"light_range": 12.0,
		"door": {"x": 0.0, "z": 2.48, "w": 1.10, "h": 2.15, "floor_y": 0.30, "ramp_top_z": 2.78, "ramp_run": 1.45, "double_leaf": false, "open_angle": 98.0, "label": "Turmtür"},
	},
	"iglu_begehbar": {
		"path": "res://assets/models/structures/iglu_begehbar.glb",
		"label": "Begehbares Iglu",
		"category": "cold_shelter",
		"size": Vector3(7.20, 3.97, 8.91),
		"scale": 1.22,
		"light_pos": Vector3(0.0, 1.1, 0.0),
		"light_color": Color(1.0, 0.54, 0.18),
		"light_energy": 2.2,
		"light_range": 7.0,
		"door": {"x": 0.0, "z": 3.98, "w": 0.94, "h": 1.78, "floor_y": 0.03, "double_leaf": false, "open_angle": 98.0, "label": "Iglu-Tür"},
	},
	"schacht_eingang": {
		"path": "res://assets/models/structures/schacht_eingang.glb",
		"label": "Minenschacht-Eingang",
		"category": "mine",
		"size": Vector3(6.98, 4.91, 4.35),
		"light_pos": Vector3(0.0, 2.3, 1.2),
		"light_color": Color(1.0, 0.74, 0.32),
		"light_energy": 2.0,
		"light_range": 8.5,
	},
	"schiene_gerade": {
		"path": "res://assets/models/structures/schiene_gerade.glb",
		"label": "Schiene Gerade (2,0 m)",
		"category": "mine",
		"size": Vector3(1.56, 0.22, 2.00),
	},
	"schiene_kurve_90": {
		"path": "res://assets/models/structures/schiene_kurve_90.glb",
		"label": "Schiene 90°-Kurve",
		"category": "mine",
		"size": Vector3(3.28, 0.22, 3.28),
	},
	"schiene_prellbock": {
		"path": "res://assets/models/structures/schiene_prellbock.glb",
		"label": "Schiene Prellbock",
		"category": "mine",
		"size": Vector3(1.56, 0.90, 1.54),
	},
	"tresor_tuer_rahmen": {
		"path": "res://assets/models/structures/tresor_tuer_rahmen.glb",
		"label": "Eisen-Tresor-Rahmen",
		"category": "vault",
		"size": Vector3(2.24, 2.58, 0.48),
	},
	"tresor_tuer_blatt": {
		"path": "res://assets/models/structures/tresor_tuer_blatt.glb",
		"label": "Eisen-Tresor-Tuer (Scharnier)",
		"category": "vault",
		"size": Vector3(1.77, 2.22, 0.31),
	},
}

const VAULT_HINGE_OFFSET := Vector3(-0.82, -0.19, 0.0) # Exakte Scharnierachse laut INDEX_3D_ASSETS_v2.md (4 mm Spalt)

const CLEAR_ZONE_CELL_SIZE := 64.0

static var _packed_cache: Dictionary = {}
static var _trimesh_shape_cache: Dictionary = {} # key -> ConcavePolygonShape3D
static var clear_zones: Array[Vector3] = [] # (world_x, world_z, radius_m)
static var _clear_zone_grid: Dictionary = {} # Vector2i -> Array[Vector3]


static func clear_all_zones() -> void:
	clear_zones.clear()
	_clear_zone_grid.clear()


static func register_clear_zone(wx: float, wz: float, radius_m: float) -> void:
	var z := Vector3(wx, wz, radius_m)
	clear_zones.append(z)
	var min_cx := int(floor((wx - radius_m) / CLEAR_ZONE_CELL_SIZE))
	var max_cx := int(floor((wx + radius_m) / CLEAR_ZONE_CELL_SIZE))
	var min_cz := int(floor((wz - radius_m) / CLEAR_ZONE_CELL_SIZE))
	var max_cz := int(floor((wz + radius_m) / CLEAR_ZONE_CELL_SIZE))
	for cz in range(min_cz, max_cz + 1):
		for cx in range(min_cx, max_cx + 1):
			var key := Vector2i(cx, cz)
			if not _clear_zone_grid.has(key):
				_clear_zone_grid[key] = []
			(_clear_zone_grid[key] as Array).append(z)


static func is_inside_clear_zone(wx: float, wz: float) -> bool:
	var key := Vector2i(int(floor(wx / CLEAR_ZONE_CELL_SIZE)), int(floor(wz / CLEAR_ZONE_CELL_SIZE)))
	if not _clear_zone_grid.has(key):
		return false
	for cz in (_clear_zone_grid[key] as Array):
		var z: Vector3 = cz
		var dx := wx - z.x
		var dz := wz - z.y
		if dx * dx + dz * dz <= z.z * z.z:
			return true
	return false


static func get_all_ids() -> Array[String]:
	var out: Array[String] = []
	for k in CATALOG.keys():
		out.append(str(k))
	return out


static func get_info(id: String) -> Dictionary:
	return CATALOG.get(id, {})


static func has_asset(id: String) -> bool:
	var info := get_info(id)
	if info.is_empty():
		return false
	return ResourceLoader.exists(str(info["path"]))


static func instantiate_structure(id: String, add_collision: bool = true, style: Dictionary = {}) -> Node3D:
	var info := get_info(id)
	if info.is_empty():
		return null
	var path := str(info["path"])
	if not _packed_cache.has(path):
		if not ResourceLoader.exists(path):
			return null
		_packed_cache[path] = ResourceLoader.load(path)
	var res = _packed_cache[path]
	if not (res is PackedScene):
		return null
	var inst := (res as PackedScene).instantiate() as Node3D
	if inst == null:
		return null
	inst.name = id
	var sc_f := float(info.get("scale", 1.0))
	if not is_equal_approx(sc_f, 1.0):
		inst.scale = Vector3.ONE * sc_f
	var label := str(info.get("label", id))
	var door_cfg: Dictionary = info.get("door", {})
	_configure_structure_meshes(inst, add_collision, id, label, door_cfg)

	if add_collision and not door_cfg.is_empty():
		_attach_door_and_threshold(inst, label, door_cfg, style)

	if info.has("light_pos"):
		var pl := OmniLight3D.new()
		pl.name = "InteriorLight"
		pl.position = info["light_pos"]
		pl.light_color = info["light_color"]
		pl.light_energy = float(info["light_energy"])
		pl.omni_range = float(info["light_range"])
		pl.shadow_enabled = false
		pl.distance_fade_enabled = true
		pl.distance_fade_begin = 38.0
		pl.distance_fade_length = 12.0
		inst.add_child(pl)
	return inst


static func _build_filtered_door_trimesh(mesh: Mesh, door_cfg: Dictionary) -> ConcavePolygonShape3D:
	var raw_faces := mesh.get_faces()
	if raw_faces.is_empty():
		return null
	var dx := float(door_cfg.get("x", 0.0))
	var dz := float(door_cfg.get("z", 2.4))
	var half_w := float(door_cfg.get("w", 1.2)) * 0.5 + 0.04
	var floor_y := float(door_cfg.get("floor_y", 0.3))
	var door_h := float(door_cfg.get("h", 2.1))
	var x_lo := dx - half_w
	var x_hi := dx + half_w
	var y_lo := floor_y + 0.05
	var y_hi := floor_y + door_h + 0.12
	var z_lo := dz - 0.70
	var z_hi := dz + 0.90

	var kept := PackedVector3Array()
	for i in range(0, raw_faces.size(), 3):
		var a := raw_faces[i]
		var b := raw_faces[i + 1]
		var c := raw_faces[i + 2]
		var cen := (a + b + c) / 3.0
		var cen_in := (cen.x >= x_lo and cen.x <= x_hi and cen.y >= y_lo and cen.y <= y_hi and cen.z >= z_lo and cen.z <= z_hi)
		var all_in := (
			a.x >= x_lo and a.x <= x_hi and a.y >= y_lo and a.y <= y_hi and a.z >= z_lo and a.z <= z_hi
			and b.x >= x_lo and b.x <= x_hi and b.y >= y_lo and b.y <= y_hi and b.z >= z_lo and b.z <= z_hi
			and c.x >= x_lo and c.x <= x_hi and c.y >= y_lo and c.y <= y_hi and c.z >= z_lo and c.z <= z_hi
		)
		var t_xmin := minf(a.x, minf(b.x, c.x))
		var t_xmax := maxf(a.x, maxf(b.x, c.x))
		var t_ymin := minf(a.y, minf(b.y, c.y))
		var t_ymax := maxf(a.y, maxf(b.y, c.y))
		var t_zmin := minf(a.z, minf(b.z, c.z))
		var t_zmax := maxf(a.z, maxf(b.z, c.z))
		var spans_door := (
			t_xmin < dx - half_w * 0.6 and t_xmax > dx + half_w * 0.6
			and t_ymin >= floor_y + 0.05 and t_ymax <= floor_y + door_h - 0.04
			and t_zmax >= dz - 0.35 and t_zmin <= dz + 0.35
		)
		if cen_in or all_in or spans_door:
			continue
		kept.append(a)
		kept.append(b)
		kept.append(c)

	if kept.is_empty():
		return null
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(kept)
	return shape


static func _attach_door_and_threshold(inst: Node3D, building_label: String, door_cfg: Dictionary, style: Dictionary) -> void:
	var dx := float(door_cfg.get("x", 0.0))
	var dz := float(door_cfg.get("z", 2.4))
	var dw := float(door_cfg.get("w", 1.2))
	var dh := float(door_cfg.get("h", 2.1))
	var floor_y := float(door_cfg.get("floor_y", 0.3))
	var dbl := bool(door_cfg.get("double_leaf", false))
	var o_ang := float(door_cfg.get("open_angle", 98.0))
	var d_label := str(door_cfg.get("label", "Tür"))

	var bridge_front_z := float(door_cfg.get("ramp_top_z", dz + 0.28))
	var bridge_back_z := dz - 0.65
	var bridge_depth := maxf(0.92, bridge_front_z - bridge_back_z)
	var bridge_mid_z := (bridge_front_z + bridge_back_z) * 0.5

	# Flache Schwellen-Bruecke fuer nahtlosen Uebergang ohne Kanten-Spalt bis zur Rampen-Oberkante
	var bridge_sb := StaticBody3D.new()
	bridge_sb.name = "DoorThresholdBridge"
	bridge_sb.collision_layer = 1
	bridge_sb.set_meta("village_structure", true)
	bridge_sb.set_meta("structure_label", building_label)
	var b_cs := CollisionShape3D.new()
	var b_box := BoxShape3D.new()
	b_box.size = Vector3(dw + 0.22, 0.12, bridge_depth)
	b_cs.shape = b_box
	bridge_sb.position = Vector3(dx, floor_y - 0.06, bridge_mid_z)
	bridge_sb.add_child(b_cs)
	inst.add_child(bridge_sb)

	# Sanfte begehbare Rampe aussen buendig ab bridge_front_z (kein Springen/Haengenbleiben an Stufen!)
	if floor_y > 0.12:
		var ramp_run := float(door_cfg.get("ramp_run", maxf(1.50, floor_y * 3.0)))
		var rise := floor_y + 0.06
		var slope_len := sqrt(ramp_run * ramp_run + rise * rise)
		var tilt := atan2(rise, ramp_run) # +X rotation: -Z steigt auf +Y an!
		var thick := 0.16
		var top_mid := Vector3(dx, (floor_y - 0.06) * 0.5, bridge_front_z + ramp_run * 0.5)
		var center_pos := top_mid - Vector3(0.0, cos(tilt), sin(tilt)) * (thick * 0.5)

		var use_sand := bool(style.get("use_sandstone", false))
		var base_col: Color = style.get("foundation_color", Color(0.76, 0.72, 0.66))
		var ramp_mat := StandardMaterial3D.new()
		var d_path := "res://assets/textures/pbr/sandstone_diff.jpg" if use_sand else "res://assets/models/buildings/haus_schmied_stone_wall_medieval_diff.jpg"
		var n_path := "res://assets/textures/pbr/sandstone_nor.jpg" if use_sand else "res://assets/models/buildings/haus_schmied_stone_wall_medieval_nor.jpg"
		var r_path := "res://assets/textures/pbr/sandstone_rough.jpg" if use_sand else "res://assets/models/buildings/haus_schmied_stone_wall_medieval_rough.png"
		if ResourceLoader.exists(d_path):
			ramp_mat.albedo_texture = ResourceLoader.load(d_path) as Texture2D
			ramp_mat.albedo_color = Color(0.95, 0.85, 0.72) if use_sand else base_col.lerp(Color.WHITE, 0.55)
		else:
			ramp_mat.albedo_color = base_col
		if ResourceLoader.exists(n_path):
			ramp_mat.normal_enabled = true
			ramp_mat.normal_texture = ResourceLoader.load(n_path) as Texture2D
		if ResourceLoader.exists(r_path):
			ramp_mat.roughness_texture = ResourceLoader.load(r_path) as Texture2D
		ramp_mat.uv1_triplanar = true
		ramp_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
		ramp_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		ramp_mat.roughness = 0.94

		var ramp_mi := MeshInstance3D.new()
		ramp_mi.name = "EntryRampMesh"
		var rm := BoxMesh.new()
		rm.size = Vector3(dw + 0.24, thick, slope_len)
		ramp_mi.mesh = rm
		ramp_mi.material_override = ramp_mat
		ramp_mi.position = center_pos
		ramp_mi.rotation.x = tilt
		inst.add_child(ramp_mi)

		var ramp_sb := StaticBody3D.new()
		ramp_sb.name = "EntryRampCollider"
		ramp_sb.collision_layer = 1
		ramp_sb.position = center_pos
		ramp_sb.rotation.x = tilt
		ramp_sb.set_meta("village_structure", true)
		ramp_sb.set_meta("structure_label", building_label)
		var r_cs := CollisionShape3D.new()
		var r_box := BoxShape3D.new()
		r_box.size = rm.size
		r_cs.shape = r_box
		ramp_sb.add_child(r_cs)
		inst.add_child(ramp_sb)

	# Interaktive E-Tuer einsetzen
	var door := BuildingDoor.new()
	door.name = "BuildingDoor"
	door.position = Vector3(dx, floor_y, dz)
	door.setup(d_label, dw, dh, dbl, o_ang, style)
	inst.add_child(door)
	inst.set_meta("building_door", door)


static func _configure_structure_meshes(node: Node, add_collision: bool, struct_id: String, struct_label: String, door_cfg: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			mi.visibility_range_end = 360.0
			mi.visibility_range_end_margin = 40.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if add_collision:
				var has_door := not door_cfg.is_empty()
				var m_key := ("%d_%s" % [mi.mesh.get_rid().get_id(), struct_id]) if has_door else str(mi.mesh.get_rid().get_id())
				var shape: Shape3D = _trimesh_shape_cache.get(m_key, null)
				if shape == null:
					if has_door:
						shape = _build_filtered_door_trimesh(mi.mesh, door_cfg)
					else:
						shape = mi.mesh.create_trimesh_shape()
					if shape != null:
						_trimesh_shape_cache[m_key] = shape
				if shape != null:
					var sb := StaticBody3D.new()
					sb.name = "CachedCollider"
					sb.set_meta("village_structure", true)
					sb.set_meta("structure_label", struct_label)
					var cs := CollisionShape3D.new()
					cs.shape = shape
					sb.add_child(cs)
					mi.add_child(sb)
	for ch in node.get_children():
		_configure_structure_meshes(ch, add_collision, struct_id, struct_label, door_cfg)


## Prueft, ob eine Grundflaeche (footprint_x x footprint_z) ueber Meeresspiegel und ausreichend eben ist.
static func evaluate_site_placement(
	center_wx: float,
	center_wz: float,
	footprint_x: float,
	footprint_z: float,
	generator: TerrainGenerator,
	max_slope_diff: float = 2.6
) -> Dictionary:
	if generator == null:
		return {"valid": false, "base_y": 0.0, "min_y": 0.0, "max_y": 0.0, "slope_diff": 999.0}
	var hx := footprint_x * 0.5
	var hz := footprint_z * 0.5
	var pts: Array[Vector2] = []
	for gz in [-hz, 0.0, hz]:
		for gx in [-hx, 0.0, hx]:
			pts.append(Vector2(center_wx + gx, center_wz + gz))
	var min_y := 9999.0
	var max_y := -9999.0
	var sum_y := 0.0
	for p in pts:
		var sy := float(generator.get_column_info(int(floor(p.x)), int(floor(p.y)))["surface_y"])
		min_y = minf(min_y, sy)
		max_y = maxf(max_y, sy)
		sum_y += sy
	var slope_diff := max_y - min_y
	var avg_y := sum_y / float(pts.size())
	var above_sea := min_y >= float(TerrainGenerator.SEA_LEVEL) + 1.5
	return {
		"valid": above_sea and slope_diff <= max_slope_diff,
		"base_y": avg_y - 0.04 if slope_diff <= 1.35 else (min_y + 0.06),
		"min_y": min_y,
		"max_y": max_y,
		"slope_diff": slope_diff,
	}
