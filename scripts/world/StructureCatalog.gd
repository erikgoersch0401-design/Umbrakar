class_name StructureCatalog
extends RefCounted

## Zentraler Katalog fuer alle 12 Gebaeude- & Struktur-GLBs (v0.47.0).
## Quelle: Umbrakar/3D-Assets/06_Strukturen_Minen_Tresor & 07_Dorf_Haeuser.
## Ergaenzt exakte Tuer-Konfiguration, sauberes Ausschneiden von Tuer-Kollisionsdreiecken,
## flache Schwellen-Rampen und interaktive E-Tueren (BuildingDoor) sowie village_structure-Metadaten.

const CATALOG := {
	"haus_kirche_zwei_boegen": {
		"path": "res://assets/models/buildings/haus_kirche_zwei_boegen.glb",
		"label": "Kirche · Bund der Zwei Bögen",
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
		"back_door": {"x": 0.0, "z": -2.38, "w": 1.16, "h": 2.00, "floor_y": 0.36, "ramp_top_z": -2.72, "ramp_run": 1.35, "double_leaf": false, "open_angle": -98.0, "label": "Gehegetür", "is_back": true},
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
	},
	"schacht_eingang": {
		"path": "res://assets/models/structures/schacht_eingang.glb",
		"label": "Minenschacht-Eingang",
		"category": "mine",
		"size": Vector3(6.98, 4.91, 4.35),
		"light_pos": Vector3(1.12, 2.38, 1.88),
		"light_color": Color(1.0, 0.76, 0.34),
		"light_energy": 2.5,
		"light_range": 13.0,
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
		"label": "Eisen-Tresor-Tür (Scharnier)",
		"category": "vault",
		"size": Vector3(1.77, 2.22, 0.31),
	},
}

const VAULT_HINGE_OFFSET := Vector3(-0.82, -0.19, 0.0) # Exakte Scharnierachse laut INDEX_3D_ASSETS_v2.md (4 mm Spalt)

const CLEAR_ZONE_CELL_SIZE := 64.0

static var _packed_cache: Dictionary = {}
static var _trimesh_shape_cache: Dictionary = {} # key -> ConcavePolygonShape3D
static var _split_surface_cache: Dictionary = {} # mesh_rid -> Array[Dictionary] ({mesh, mat_name})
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
	var back_door_cfg: Dictionary = info.get("back_door", {})
	_configure_structure_meshes(inst, add_collision, id, label, door_cfg, back_door_cfg)

	if add_collision and not door_cfg.is_empty():
		_attach_door_and_threshold(inst, label, door_cfg, style)
	if add_collision and not back_door_cfg.is_empty():
		_attach_door_and_threshold(inst, label, back_door_cfg, style)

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
	_attach_structure_seals(id, inst, add_collision, label, style)
	BuildingInteriors.populate_catalog_interior(id, inst, add_collision, style)
	HollowMaterials.harden_node_materials(inst, true)
	return inst


static func _attach_structure_seals(id: String, inst: Node3D, add_collision: bool, building_label: String, style: Dictionary) -> void:
	if id == "haus_schmied":
		# Step 5: Schliesst den Licht-/Geometriespalt zwischen Dachschraege und Oberwand in der Schmiede (z=+-2.42, y=3.26..3.98)
		var seal_root := Node3D.new()
		seal_root.name = "RoofWallEavesSeal"
		inst.add_child(seal_root)
		var wall_m := StandardMaterial3D.new()
		var p_diff := "res://assets/models/buildings/haus_schmied_fachwerk_plaster_diff.jpg"
		if ResourceLoader.exists(p_diff):
			wall_m.albedo_texture = ResourceLoader.load(p_diff) as Texture2D
			wall_m.albedo_color = (style.get("wall_tint", Color(0.86, 0.82, 0.76)) as Color).lerp(Color.WHITE, 0.45)
		else:
			wall_m.albedo_color = Color(0.76, 0.72, 0.66)
		wall_m.roughness = 0.92
		wall_m.uv1_triplanar = true
		wall_m.uv1_scale = Vector3(0.42, 0.42, 0.42)
		wall_m.cull_mode = BaseMaterial3D.CULL_DISABLED

		var beam_m := StandardMaterial3D.new()
		var t_diff := "res://assets/models/buildings/haus_schmied_timber_oak_beam_diff.jpg"
		if ResourceLoader.exists(t_diff):
			beam_m.albedo_texture = ResourceLoader.load(t_diff) as Texture2D
			beam_m.albedo_color = Color(0.62, 0.48, 0.36)
		else:
			beam_m.albedo_color = Color(0.32, 0.22, 0.14)
		beam_m.roughness = 0.88
		beam_m.uv1_triplanar = true
		beam_m.uv1_scale = Vector3(0.55, 0.55, 0.55)
		beam_m.cull_mode = BaseMaterial3D.CULL_DISABLED

		var room_w := 5.34 # x = -3.50 .. +1.84 (gesamter geschlossener Schmiede-Innenraum)
		var room_cx := -0.83
		for z_s in [-1.0, 1.0]:
			var sname := "EaveSeal_Back" if z_s < 0.0 else "EaveSeal_Front"
			# Vertikale Wandverlaengerung buendig unter der Dachschraege (y=3.26..3.94 -> deckt 35-57cm Spalt komplett ab)
			var wall_mi := MeshInstance3D.new()
			wall_mi.name = sname
			var wm := BoxMesh.new()
			wm.size = Vector3(room_w, 0.68, 0.26)
			wall_mi.mesh = wm
			wall_mi.material_override = wall_m
			wall_mi.position = Vector3(room_cx, 3.60, float(z_s) * 2.36)
			wall_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wall_mi.visibility_range_end = 44.0
			seal_root.add_child(wall_mi)
			# Sichtbarer Eichen-Traufbalken innen als sauberer Architektur-Abschluss
			var beam_mi := MeshInstance3D.new()
			beam_mi.name = sname + "_Beam"
			var bm := BoxMesh.new()
			bm.size = Vector3(room_w - 0.08, 0.18, 0.28)
			beam_mi.mesh = bm
			beam_mi.material_override = beam_m
			beam_mi.position = Vector3(room_cx, 3.36, float(z_s) * 2.24)
			beam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			beam_mi.visibility_range_end = 44.0
			seal_root.add_child(beam_mi)
		# Giebel-Zwischenwand-Abschluss bei x = +1.76 (Trennwand Wohnraum / offene Esse) bis unters Dach
		var part_top := MeshInstance3D.new()
		part_top.name = "EaveSeal_PartitionTop"
		var ptm := BoxMesh.new()
		ptm.size = Vector3(0.24, 0.85, 4.92)
		part_top.mesh = ptm
		part_top.material_override = wall_m
		part_top.position = Vector3(1.76, 3.68, 0.0)
		part_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part_top.visibility_range_end = 44.0
		seal_root.add_child(part_top)
		# Zweiter Dreiecks-Giebeldeckel direkt ueber der Trennwand bis zum Dachfirst (y=4.10..5.55)
		for g_idx in 3:
			var gy := 4.22 + float(g_idx) * 0.44
			var gw := maxf(0.8, 4.20 - float(g_idx) * 1.25)
			var g_mi := MeshInstance3D.new()
			g_mi.name = "EaveSeal_PartitionGable_%d" % g_idx
			var gm := BoxMesh.new()
			gm.size = Vector3(0.24, 0.48, gw)
			g_mi.mesh = gm
			g_mi.material_override = wall_m
			g_mi.position = Vector3(1.76, gy, 0.0)
			g_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g_mi.visibility_range_end = 44.0
			seal_root.add_child(g_mi)
	elif id == "haus_bauer":
		# Vorsorgliche Traufbalken-Abdichtung gegen Lichtspalten zwischen Reetdach und Fachwerkwand
		var seal_root_b := Node3D.new()
		seal_root_b.name = "RoofWallEavesSeal"
		inst.add_child(seal_root_b)
		var b_mat := StandardMaterial3D.new()
		b_mat.albedo_color = Color(0.30, 0.21, 0.13)
		b_mat.roughness = 0.90
		b_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		for z_s in [-1.0, 1.0]:
			var sb_mi := MeshInstance3D.new()
			sb_mi.name = "EaveSeal_Bauer_%s" % ("Back" if z_s < 0.0 else "Front")
			var bm := BoxMesh.new()
			bm.size = Vector3(6.20, 0.46, 0.26)
			sb_mi.mesh = bm
			sb_mi.material_override = b_mat
			sb_mi.position = Vector3(0.0, 3.34, float(z_s) * 2.36)
			sb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sb_mi.visibility_range_end = 44.0
			seal_root_b.add_child(sb_mi)
	elif id == "haus_marktstand" and add_collision:
		# Step 5: Solider Volumen-Collider fuer den Marktstand-Tresen, damit kein NPC/Spieler hineinclippt!
		var ms_sb := StaticBody3D.new()
		ms_sb.name = "MarketStallSolidCollider"
		ms_sb.collision_layer = 1
		ms_sb.set_meta("village_structure", true)
		ms_sb.set_meta("structure_label", building_label)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(3.64, 1.32, 1.66)
		cs.shape = bx
		cs.position = Vector3(-0.30, 0.66, 0.05)
		ms_sb.add_child(cs)
		inst.add_child(ms_sb)


static func _triangle_hits_door_box(a: Vector3, b: Vector3, c: Vector3, door_cfg: Dictionary) -> bool:
	if door_cfg.is_empty():
		return false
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
	return cen_in or all_in or spans_door


static func _build_filtered_door_trimesh(mesh: Mesh, door_cfg: Dictionary, back_door_cfg: Dictionary = {}) -> ConcavePolygonShape3D:
	var raw_faces := mesh.get_faces()
	if raw_faces.is_empty():
		return null
	var kept := PackedVector3Array()
	for i in range(0, raw_faces.size(), 3):
		var a := raw_faces[i]
		var b := raw_faces[i + 1]
		var c := raw_faces[i + 2]
		if _triangle_hits_door_box(a, b, c, door_cfg) or _triangle_hits_door_box(a, b, c, back_door_cfg):
			continue
		kept.append(a)
		kept.append(b)
		kept.append(c)

	if kept.is_empty():
		return null
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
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
	var is_back := bool(door_cfg.get("is_back", false))
	var dir_z := -1.0 if is_back else 1.0

	var bridge_front_z := float(door_cfg.get("ramp_top_z", dz + dir_z * 0.28))
	var bridge_back_z := dz - dir_z * 0.65
	var bridge_depth := maxf(0.92, absf(bridge_front_z - bridge_back_z))
	var bridge_mid_z := (bridge_front_z + bridge_back_z) * 0.5

	# Flache Schwellen-Bruecke fuer nahtlosen Uebergang ohne Kanten-Spalt bis zur Rampen-Oberkante
	var bridge_sb := StaticBody3D.new()
	bridge_sb.name = "BackDoorThresholdBridge" if is_back else "DoorThresholdBridge"
	bridge_sb.collision_layer = 1
	bridge_sb.set_meta("village_structure", true)
	bridge_sb.set_meta("structure_label", building_label)
	ModularBuildingSystem.make_breakable_part(bridge_sb, bridge_sb, "%s · Schwelle" % building_label, 4, "stein", 1)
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
		var tilt := atan2(rise, ramp_run) * dir_z
		var thick := 0.16
		var top_mid := Vector3(dx, (floor_y - 0.06) * 0.5, bridge_front_z + dir_z * ramp_run * 0.5)
		var center_pos := top_mid - Vector3(0.0, cos(absf(tilt)), sin(absf(tilt)) * dir_z) * (thick * 0.5)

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

		var ramp_grp := Node3D.new()
		ramp_grp.name = "BackEntryRampGroup" if is_back else "EntryRampGroup"
		ramp_grp.position = center_pos
		ramp_grp.rotation.x = tilt
		inst.add_child(ramp_grp)

		var ramp_mi := MeshInstance3D.new()
		ramp_mi.name = "EntryRampMesh"
		var rm := BoxMesh.new()
		rm.size = Vector3(dw + 0.24, thick, slope_len)
		ramp_mi.mesh = rm
		ramp_mi.material_override = ramp_mat
		ramp_grp.add_child(ramp_mi)

		var ramp_sb := StaticBody3D.new()
		ramp_sb.name = "EntryRampCollider"
		ramp_sb.collision_layer = 1
		ramp_sb.set_meta("village_structure", true)
		ramp_sb.set_meta("structure_label", building_label)
		ModularBuildingSystem.make_breakable_part(ramp_grp, ramp_sb, "%s · Rampe" % building_label, 4, "stein", 2)
		var r_cs := CollisionShape3D.new()
		var r_box := BoxShape3D.new()
		r_box.size = rm.size
		r_cs.shape = r_box
		ramp_sb.add_child(r_cs)
		ramp_grp.add_child(ramp_sb)

	# Interaktive E-Tuer einsetzen
	var door := BuildingDoor.new()
	door.name = "BackBuildingDoor" if is_back else "BuildingDoor"
	door.position = Vector3(dx, floor_y, dz)
	if is_back:
		door.rotation_degrees.y = 180.0
	door.setup(d_label, dw, dh, dbl, o_ang, style)
	inst.add_child(door)
	if is_back:
		inst.set_meta("back_building_door", door)
	else:
		inst.set_meta("building_door", door)
	HollowMaterials.harden_node_materials(inst, true)


static func _classify_surface_part(mat_name: String, struct_label: String, surf_idx: int) -> Dictionary:
	var mn := mat_name.to_lower()
	if mn.contains("roof") or mn.contains("thatch") or mn.contains("shingle") or mn.contains("tile") or mn.contains("dach") or mn.contains("slate"):
		return {"label": "%s · Dach" % struct_label, "hp": 4, "drop_id": "schiefer", "drop_count": 2}
	if mn.contains("wood") or mn.contains("timber") or mn.contains("plank") or mn.contains("beam") or mn.contains("oak") or mn.contains("log") or mn.contains("holz"):
		return {"label": "%s · Holzteil" % struct_label, "hp": 3, "drop_id": "holzbretter", "drop_count": 2}
	if mn.contains("stone") or mn.contains("brick") or mn.contains("cobble") or mn.contains("plinth") or mn.contains("foundation") or mn.contains("temple") or mn.contains("stein"):
		return {"label": "%s · Mauerwerk" % struct_label, "hp": 5, "drop_id": "stein", "drop_count": 2}
	if mn.contains("plaster") or mn.contains("stucco") or mn.contains("wall") or mn.contains("wand"):
		return {"label": "%s · Wand" % struct_label, "hp": 4, "drop_id": "stein", "drop_count": 2}
	if mn.contains("iron") or mn.contains("steel") or mn.contains("metal") or mn.contains("brass") or mn.contains("anvil") or mn.contains("rail") or mn.contains("vault"):
		return {"label": "%s · Metallteil" % struct_label, "hp": 6, "drop_id": "eisen", "drop_count": 2}
	if mn.contains("ice") or mn.contains("snow") or mn.contains("iglu"):
		return {"label": "%s · Eisblock" % struct_label, "hp": 3, "drop_id": "stein", "drop_count": 1}
	if mn.contains("window") or mn.contains("glass") or mn.contains("lantern") or mn.contains("glow"):
		return {"label": "%s · Fenster" % struct_label, "hp": 2, "drop_id": "stein", "drop_count": 1}
	if mn.contains("cloth") or mn.contains("awning") or mn.contains("fabric") or mn.contains("tent"):
		return {"label": "%s · Markise" % struct_label, "hp": 2, "drop_id": "holz", "drop_count": 1}
	return {"label": "%s · Bauteil %d" % [struct_label, surf_idx + 1], "hp": 4, "drop_id": "stein", "drop_count": 2}


static func _get_split_surfaces(src_mesh: Mesh) -> Array:
	var m_id := src_mesh.get_rid().get_id()
	if _split_surface_cache.has(m_id):
		return _split_surface_cache[m_id]
	var parts: Array = []
	if src_mesh is ArrayMesh:
		var am := src_mesh as ArrayMesh
		var sc := am.get_surface_count()
		for s in sc:
			var arr := am.surface_get_arrays(s)
			if arr.is_empty():
				continue
			var sub := ArrayMesh.new()
			var ptype := am.surface_get_primitive_type(s)
			sub.add_surface_from_arrays(ptype, arr)
			var mat := am.surface_get_material(s)
			var mat_name := ""
			if mat != null:
				sub.surface_set_material(0, mat)
				mat_name = mat.resource_name
			if mat_name.is_empty():
				mat_name = am.surface_get_name(s)
			parts.append({"mesh": sub, "mat_name": mat_name, "surf_idx": s})
	_split_surface_cache[m_id] = parts
	return parts


static var _clear_glass_warm_mat: StandardMaterial3D = null
static var _clear_glass_arcane_mat: StandardMaterial3D = null


static func _get_transparent_window_mat(is_arcane: bool) -> StandardMaterial3D:
	if is_arcane:
		if _clear_glass_arcane_mat == null:
			_clear_glass_arcane_mat = StandardMaterial3D.new()
			_clear_glass_arcane_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_clear_glass_arcane_mat.albedo_color = Color(0.52, 0.80, 0.98, 0.26)
			_clear_glass_arcane_mat.roughness = 0.08
			_clear_glass_arcane_mat.metallic = 0.14
			_clear_glass_arcane_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_clear_glass_arcane_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		return _clear_glass_arcane_mat
	if _clear_glass_warm_mat == null:
		_clear_glass_warm_mat = StandardMaterial3D.new()
		_clear_glass_warm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_clear_glass_warm_mat.albedo_color = Color(0.76, 0.90, 0.98, 0.22)
		_clear_glass_warm_mat.roughness = 0.08
		_clear_glass_warm_mat.metallic = 0.14
		_clear_glass_warm_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_clear_glass_warm_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return _clear_glass_warm_mat


static func _configure_structure_meshes(node: Node, add_collision: bool, struct_id: String, struct_label: String, door_cfg: Dictionary, back_door_cfg: Dictionary = {}) -> void:
	var orig_children := node.get_children()
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			mi.lod_bias = 4.0
			mi.visibility_range_end = 0.0
			mi.visibility_range_end_margin = 0.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			if add_collision:
				var has_door := (not door_cfg.is_empty()) or (not back_door_cfg.is_empty())
				var orig_rid_id := mi.mesh.get_rid().get_id()
				var orig_mat_override := mi.material_override
				if orig_mat_override != null:
					HollowMaterials.harden_material_sharpness(orig_mat_override)
				var split_parts := _get_split_surfaces(mi.mesh)
				if split_parts.size() >= 1:
					var orig_surf_overrides: Array = []
					for s_i in mi.mesh.get_surface_count():
						var sov := mi.get_surface_override_material(s_i)
						if sov != null:
							HollowMaterials.harden_material_sharpness(sov)
						orig_surf_overrides.append(sov)
					mi.mesh = null
					for p_dict in split_parts:
						var sub_mesh: Mesh = p_dict["mesh"]
						var s_idx := int(p_dict["surf_idx"])
						var mat_name := str(p_dict["mat_name"])
						var mn_l := mat_name.to_lower()
						if struct_id == "schacht_eingang" and mn_l == "darktunnel":
							continue
						if sub_mesh.get_surface_count() > 0:
							var smat := sub_mesh.surface_get_material(0)
							if smat != null:
								HollowMaterials.harden_material_sharpness(smat)
						var part_mi := MeshInstance3D.new()
						part_mi.name = "Part_%d" % s_idx
						var is_building_window := (struct_id != "schacht_eingang" and (mn_l.contains("window_warm_glass") or mn_l.contains("window_arcane_blue")))
						if struct_id == "schacht_eingang" and (mn_l.contains("window_warm_glass") or mn_l.contains("lantern")):
							part_mi.set_meta("is_lantern_glass", true)
						part_mi.mesh = sub_mesh
						part_mi.lod_bias = 4.0
						part_mi.visibility_range_end = 0.0
						part_mi.visibility_range_end_margin = 0.0
						part_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
						if is_building_window:
							part_mi.material_override = _get_transparent_window_mat(mn_l.contains("arcane"))
							part_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						elif orig_mat_override != null:
							part_mi.material_override = orig_mat_override
						elif s_idx < orig_surf_overrides.size() and orig_surf_overrides[s_idx] != null:
							part_mi.set_surface_override_material(0, orig_surf_overrides[s_idx])
						mi.add_child(part_mi)

						var m_key := ("%d_%s_s%d" % [orig_rid_id, struct_id, s_idx]) if has_door else ("%d_s%d" % [orig_rid_id, s_idx])
						var shape: Shape3D = _trimesh_shape_cache.get(m_key, null)
						if shape == null:
							if has_door:
								shape = _build_filtered_door_trimesh(sub_mesh, door_cfg, back_door_cfg)
							else:
								shape = sub_mesh.create_trimesh_shape()
								if shape is ConcavePolygonShape3D:
									(shape as ConcavePolygonShape3D).backface_collision = true
							if shape != null:
								_trimesh_shape_cache[m_key] = shape
						if shape != null:
							var pinfo := _classify_surface_part(mat_name, struct_label, s_idx)
							var sb := StaticBody3D.new()
							sb.name = "CachedCollider"
							sb.set_meta("village_structure", true)
							sb.set_meta("structure_label", struct_label)
							ModularBuildingSystem.make_breakable_part(
								part_mi,
								sb,
								str(pinfo["label"]),
								int(pinfo["hp"]),
								str(pinfo["drop_id"]),
								int(pinfo["drop_count"])
							)
							var cs := CollisionShape3D.new()
							cs.shape = shape
							sb.add_child(cs)
							part_mi.add_child(sb)
				else:
					HollowMaterials.harden_node_materials(mi, true)
					var m_key := ("%d_%s" % [orig_rid_id, struct_id]) if has_door else str(orig_rid_id)
					var shape: Shape3D = _trimesh_shape_cache.get(m_key, null)
					if shape == null:
						if has_door:
							shape = _build_filtered_door_trimesh(mi.mesh, door_cfg, back_door_cfg)
						else:
							shape = mi.mesh.create_trimesh_shape()
							if shape is ConcavePolygonShape3D:
								(shape as ConcavePolygonShape3D).backface_collision = true
						if shape != null:
							_trimesh_shape_cache[m_key] = shape
					if shape != null:
						var sb := StaticBody3D.new()
						sb.name = "CachedCollider"
						sb.set_meta("village_structure", true)
						sb.set_meta("structure_label", struct_label)
						ModularBuildingSystem.make_breakable_part(sb, sb, struct_label, 5, "stein", 2)
						var cs := CollisionShape3D.new()
						cs.shape = shape
						sb.add_child(cs)
						mi.add_child(sb)
			else:
				HollowMaterials.harden_node_materials(mi, true)
	for ch in orig_children:
		_configure_structure_meshes(ch, add_collision, struct_id, struct_label, door_cfg, back_door_cfg)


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
