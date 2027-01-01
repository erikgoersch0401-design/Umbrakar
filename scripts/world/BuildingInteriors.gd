class_name BuildingInteriors
extends RefCounted

## Innenausbau (Moebel, Werkbank, Hackblock, Betten, Tische, Teppiche, Kerzen),
## begehbare 3-fach-Wendeltreppe im erhoehten Wachturm samt Aussichtsplattform
## sowie interaktive modulare Tueren & Rampen (v0.53.2).

static var _mat_cache: Dictionary = {}


static func _get_pbr_mat(key: String, base_prefix: String, rough_ext: String, tint: Color, rough_v: float, metal_v: float = 0.0, tri_scale: float = 0.75, emis_col: Color = Color.BLACK, emis_energy: float = 0.0) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	var diff_p := base_prefix + "_diff.jpg"
	var nor_p := base_prefix + "_nor.jpg"
	var rough_p := base_prefix + "_rough." + rough_ext
	if ResourceLoader.exists(diff_p):
		m.albedo_texture = HollowMaterials.ensure_texture_mipmaps(ResourceLoader.load(diff_p) as Texture2D)
	m.albedo_color = tint
	if ResourceLoader.exists(nor_p):
		m.normal_enabled = true
		m.normal_texture = HollowMaterials.ensure_texture_mipmaps(ResourceLoader.load(nor_p) as Texture2D)
	if ResourceLoader.exists(rough_p):
		m.roughness_texture = HollowMaterials.ensure_texture_mipmaps(ResourceLoader.load(rough_p) as Texture2D)
	m.roughness = rough_v
	m.metallic = metal_v
	if emis_energy > 0.0:
		m.emission_enabled = true
		m.emission = emis_col
		m.emission_energy_multiplier = emis_energy
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * tri_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_cache[key] = m
	return m


static func _get_palette(style: Dictionary) -> Dictionary:
	var use_sand := bool(style.get("use_sandstone", false))
	var wall_tint: Color = style.get("wall_tint", Color.WHITE)
	var wood_tint: Color = style.get("hut_wood", Color(0.76, 0.62, 0.46)).lerp(Color.WHITE, 0.35)
	var sk := str(style.get("key", "default"))
	return {
		"wood": _get_pbr_mat("int_wood_" + sk, "res://assets/models/buildings/haus_schmied_wood_planks_floor", "png", wood_tint, 0.84, 0.0, 0.90),
		"oak": _get_pbr_mat("int_oak_" + sk, "res://assets/models/buildings/haus_bauer_timber_oak_beam", "png", wood_tint.darkened(0.28), 0.88, 0.0, 0.90),
		"stone": _get_pbr_mat("int_stone_" + sk,
			"res://assets/textures/pbr/sandstone" if use_sand else "res://assets/models/buildings/haus_schmied_stone_wall_medieval",
			"jpg" if use_sand else "png",
			wall_tint.lerp(Color.WHITE, 0.35) if use_sand else Color(0.86, 0.86, 0.88), 0.90, 0.0, 0.65),
		"iron": _get_pbr_mat("int_iron", "res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel", "png", Color(0.68, 0.70, 0.74), 0.44, 0.80, 1.10),
		"brass": _get_pbr_mat("int_brass", "res://assets/models/structures/tresor_tuer_rahmen_temple_brass", "png", Color(0.95, 0.82, 0.48), 0.34, 0.84, 1.30),
		"fabric_cream": _get_pbr_mat("int_fab_cream", "res://assets/models/buildings/haus_bauer_fachwerk_plaster", "png", Color(0.95, 0.92, 0.85), 0.94, 0.0, 1.40),
		"fabric_red": _get_pbr_mat("int_fab_red", "res://assets/models/buildings/haus_bauer_fachwerk_plaster", "png", Color(0.76, 0.19, 0.17), 0.92, 0.0, 1.40),
		"fabric_blue": _get_pbr_mat("int_fab_blue", "res://assets/models/buildings/haus_bauer_fachwerk_plaster", "png", Color(0.22, 0.42, 0.66), 0.92, 0.0, 1.40),
		"fabric_sand": _get_pbr_mat("int_fab_sand", "res://assets/models/buildings/haus_bauer_fachwerk_plaster", "png", Color(0.86, 0.68, 0.38), 0.94, 0.0, 1.40),
		"hay": _get_pbr_mat("int_hay", "res://assets/models/buildings/haus_bauer_roof_thatch", "png", Color(0.96, 0.84, 0.50), 0.96, 0.0, 1.00),
		"meat": _get_pbr_mat("int_meat", "res://assets/models/buildings/haus_bauer_fachwerk_plaster", "png", Color(0.64, 0.16, 0.15), 0.62, 0.0, 1.80),
		"coal": _get_pbr_mat("int_coal", "res://assets/models/buildings/haus_schmied_stone_wall_medieval", "png", Color(0.14, 0.14, 0.16), 0.96, 0.0, 1.10),
		"ember": _get_pbr_mat("int_ember", "res://assets/models/buildings/haus_schmied_stone_wall_medieval", "png", Color(1.0, 0.42, 0.12), 0.60, 0.0, 1.20, Color(1.0, 0.38, 0.08), 2.4),
		"clay": _get_pbr_mat("int_clay", "res://assets/textures/pbr/sandstone", "jpg", Color(0.82, 0.52, 0.36), 0.82, 0.0, 1.10),
		"fabric_purple": _get_pbr_mat("int_fab_purple", "res://assets/models/buildings/haus_bauer_fachwerk_plaster", "png", Color(0.38, 0.20, 0.56), 0.92, 0.0, 1.40),
		"brew_glow": _get_pbr_mat("int_brew_glow", "res://assets/models/buildings/haus_schmied_stone_wall_medieval", "png", Color(0.18, 0.78, 0.92), 0.25, 0.0, 1.20, Color(0.14, 0.72, 0.90), 2.0),
		"potion_green": _get_pbr_mat("int_pot_green", "res://assets/models/buildings/haus_schmied_stone_wall_medieval", "png", Color(0.22, 0.78, 0.36), 0.25, 0.0, 1.20, Color(0.20, 0.76, 0.34), 0.9),
		"potion_red": _get_pbr_mat("int_pot_red", "res://assets/models/buildings/haus_schmied_stone_wall_medieval", "png", Color(0.86, 0.20, 0.24), 0.25, 0.0, 1.20, Color(0.82, 0.18, 0.22), 0.9),
		"fur": _get_pbr_mat("int_fur", "res://assets/models/buildings/haus_bauer_roof_thatch", "png", Color(0.62, 0.54, 0.44), 0.96, 0.0, 1.15),
	}


static func _add_box(
	parent: Node3D,
	node_name: String,
	size: Vector3,
	pos: Vector3,
	mat: Material,
	add_col: bool,
	label: String,
	drop_id: String = "holzbretter",
	hp: int = 2,
	drop_cnt: int = 2,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.lod_bias = 4.0
	mi.visibility_range_end = 0.0
	mi.visibility_range_end_margin = 0.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(mi)
	if add_col:
		var sb := StaticBody3D.new()
		sb.name = node_name + "_Col"
		sb.collision_layer = 1
		sb.set_meta("village_structure", true)
		sb.set_meta("structure_label", label)
		ModularBuildingSystem.make_breakable_part(mi, sb, label, hp, drop_id, drop_cnt)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = size
		cs.shape = bx
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


static func _add_cyl(
	parent: Node3D,
	node_name: String,
	r_top: float,
	r_bot: float,
	h: float,
	pos: Vector3,
	mat: Material,
	add_col: bool,
	label: String,
	drop_id: String = "holz",
	segs: int = 12
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.lod_bias = 4.0
	mi.visibility_range_end = 0.0
	mi.visibility_range_end_margin = 0.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(mi)
	if add_col:
		var sb := StaticBody3D.new()
		sb.name = node_name + "_Col"
		sb.collision_layer = 1
		sb.set_meta("village_structure", true)
		sb.set_meta("structure_label", label)
		ModularBuildingSystem.make_breakable_part(mi, sb, label, 3, drop_id, 2)
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = maxf(r_top, r_bot)
		cy.height = h
		cs.shape = cy
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


static func _add_lamp(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = "InteriorLamp"
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 32.0
	l.distance_fade_length = 8.0
	parent.add_child(l)
	return l


static func _register_bed_slot(root: Node3D, mattress_local_pos: Vector3, yaw_deg: float, label: String) -> void:
	if root == null:
		return
	var slots: Array = []
	if root.has_meta("bed_slots_local"):
		var existing = root.get_meta("bed_slots_local")
		if existing is Array:
			slots = (existing as Array).duplicate()
	slots.append({
		"pos": mattress_local_pos,
		"yaw_deg": yaw_deg,
		"label": label,
	})
	root.set_meta("bed_slots_local", slots)


static func _add_bed(
	parent: Node3D,
	origin: Vector3,
	yaw_deg: float,
	pal: Dictionary,
	add_col: bool,
	prefix: String,
	blanket_key: String = "fabric_blue",
	root_for_meta: Node3D = null,
	node_name: String = "WoodenBed",
	scale_xz: Vector2 = Vector2.ONE
) -> void:
	var g := Node3D.new()
	g.name = node_name
	g.position = origin
	g.rotation_degrees.y = yaw_deg
	parent.add_child(g)
	var sx := scale_xz.x
	var sz := scale_xz.y
	var lbl := prefix + " · Holzbett"
	var frame_mi := _add_box(g, "Frame", Vector3(1.12 * sx, 0.24, 1.92 * sz), Vector3(0.0, 0.24, 0.0), pal["oak"], add_col, lbl, "holzbretter", 2, 3)
	if add_col and frame_mi != null:
		var fcol := frame_mi.get_node_or_null("Frame_Col") as StaticBody3D
		if fcol != null:
			fcol.set_meta("interactable_bed", true)
			fcol.set_meta("bed_label", lbl)
	for lx in [-0.50 * sx, 0.50 * sx]:
		for lz in [-0.88 * sz, 0.88 * sz]:
			_add_box(g, "Leg", Vector3(0.11, 0.30, 0.11), Vector3(float(lx), 0.15, float(lz)), pal["oak"], false, lbl)
	_add_box(g, "Headboard", Vector3(1.14 * sx, 0.62, 0.09), Vector3(0.0, 0.55, -0.92 * sz), pal["oak"], false, lbl)
	_add_box(g, "Mattress", Vector3(1.00 * sx, 0.16, 1.76 * sz), Vector3(0.0, 0.42, 0.0), pal["fabric_cream"], false, lbl)
	_add_box(g, "Pillow", Vector3(0.76 * sx, 0.11, 0.36 * sz), Vector3(0.0, 0.53, -0.62 * sz), pal["fabric_cream"], false, lbl)
	_add_box(g, "Blanket", Vector3(1.02 * sx, 0.11, 1.12 * sz), Vector3(0.0, 0.50, 0.28 * sz), pal[blanket_key], false, lbl)
	if root_for_meta != null:
		_register_bed_slot(root_for_meta, origin + Vector3(0.0, 0.52, 0.0), yaw_deg, lbl)


static func _add_bunk_bed(
	parent: Node3D,
	root_for_meta: Node3D,
	node_name: String,
	origin: Vector3,
	yaw_deg: float,
	pal: Dictionary,
	add_col: bool,
	prefix: String,
	blanket_low: String = "fabric_blue",
	blanket_hi: String = "fabric_red",
	scale_xz: Vector2 = Vector2.ONE
) -> void:
	var g := Node3D.new()
	g.name = node_name
	g.position = origin
	g.rotation_degrees.y = yaw_deg
	parent.add_child(g)
	var sx := scale_xz.x
	var sz := scale_xz.y
	var lbl := prefix + " · Etagenbett"
	# Lower berth named WoodenBed so existing child lookup stays green
	var low := Node3D.new()
	low.name = "WoodenBed"
	g.add_child(low)
	var fl_mi := _add_box(low, "FrameLow", Vector3(1.12 * sx, 0.20, 1.92 * sz), Vector3(0.0, 0.24, 0.0), pal["oak"], add_col, lbl, "holzbretter", 2, 3)
	if add_col and fl_mi != null:
		var flc := fl_mi.get_node_or_null("FrameLow_Col") as StaticBody3D
		if flc != null:
			flc.set_meta("interactable_bed", true)
			flc.set_meta("bed_label", lbl + " (unten)")
	_add_box(low, "MattressLow", Vector3(1.00 * sx, 0.16, 1.78 * sz), Vector3(0.0, 0.42, 0.0), pal["fabric_cream"], false, lbl)
	_add_box(low, "PillowLow", Vector3(0.76 * sx, 0.11, 0.34 * sz), Vector3(0.0, 0.53, -0.62 * sz), pal["fabric_cream"], false, lbl)
	_add_box(low, "BlanketLow", Vector3(1.02 * sx, 0.11, 1.12 * sz), Vector3(0.0, 0.50, 0.28 * sz), pal[blanket_low], false, lbl)
	# Upper berth
	_add_box(g, "FrameHi", Vector3(1.12 * sx, 0.18, 1.92 * sz), Vector3(0.0, 1.30, 0.0), pal["oak"], false, lbl)
	_add_box(g, "MattressHi", Vector3(1.00 * sx, 0.16, 1.78 * sz), Vector3(0.0, 1.46, 0.0), pal["fabric_cream"], false, lbl)
	_add_box(g, "PillowHi", Vector3(0.76 * sx, 0.11, 0.34 * sz), Vector3(0.0, 1.57, -0.62 * sz), pal["fabric_cream"], false, lbl)
	_add_box(g, "BlanketHi", Vector3(1.02 * sx, 0.11, 1.12 * sz), Vector3(0.0, 1.54, 0.28 * sz), pal[blanket_hi], false, lbl)
	# 4 corner posts + upper guardrail + side ladder
	for lx in [-0.52 * sx, 0.52 * sx]:
		for lz in [-0.90 * sz, 0.90 * sz]:
			_add_box(g, "Post", Vector3(0.11, 1.98, 0.11), Vector3(float(lx), 0.99, float(lz)), pal["oak"], false, lbl)
	_add_box(g, "Headboard", Vector3(1.14 * sx, 1.66, 0.08), Vector3(0.0, 0.98, -0.92 * sz), pal["oak"], false, lbl)
	_add_box(g, "GuardRail", Vector3(0.07, 0.22, 1.32 * sz), Vector3(-0.52 * sx, 1.64, -0.10 * sz), pal["oak"], false, lbl)
	for ri in 4:
		_add_box(g, "LadderRung_%d" % ri, Vector3(0.38, 0.05, 0.06), Vector3(-0.54 * sx, 0.36 + float(ri) * 0.34, 0.68 * sz), pal["wood"], false, lbl)
	if root_for_meta != null:
		_register_bed_slot(root_for_meta, origin + Vector3(0.0, 0.52, 0.0), yaw_deg, lbl + " (unten)")
		_register_bed_slot(root_for_meta, origin + Vector3(0.0, 1.56, 0.0), yaw_deg, lbl + " (oben)")


static func _add_table(parent: Node3D, node_name: String, origin: Vector3, size_xz: Vector2, h: float, pal: Dictionary, add_col: bool, lbl: String, with_mugs: bool = true) -> void:
	var g := Node3D.new()
	g.name = node_name
	g.position = origin
	parent.add_child(g)
	_add_box(g, "Top", Vector3(size_xz.x, 0.07, size_xz.y), Vector3(0.0, h - 0.035, 0.0), pal["wood"], add_col, lbl, "holzbretter", 2, 3)
	for lx in [-1.0, 1.0]:
		for lz in [-1.0, 1.0]:
			_add_box(g, "Leg", Vector3(0.08, h - 0.05, 0.08), Vector3(float(lx) * (size_xz.x * 0.5 - 0.10), (h - 0.05) * 0.5, float(lz) * (size_xz.y * 0.5 - 0.10)), pal["oak"], false, lbl)
	if with_mugs:
		_add_cyl(g, "Mug", 0.05, 0.055, 0.13, Vector3(-size_xz.x * 0.22, h + 0.065, 0.04), pal["clay"], false, lbl, "stein", 10)
		_add_cyl(g, "Bowl", 0.13, 0.08, 0.08, Vector3(size_xz.x * 0.18, h + 0.04, -0.05), pal["wood"], false, lbl, "holz", 12)


static func _add_chair(parent: Node3D, node_name: String, origin: Vector3, yaw_deg: float, pal: Dictionary, add_col: bool, lbl: String, root_for_meta: Node3D = null) -> void:
	var g := Node3D.new()
	g.name = node_name
	g.position = origin
	g.rotation_degrees.y = yaw_deg
	parent.add_child(g)
	var seat_mi := _add_box(g, "Seat", Vector3(0.46, 0.06, 0.46), Vector3(0.0, 0.46, 0.0), pal["wood"], add_col, lbl, "holzbretter", 1, 2)
	if add_col and seat_mi != null:
		var scol := seat_mi.get_node_or_null("Seat_Col") as StaticBody3D
		if scol != null:
			scol.set_meta("interactable_seat", true)
			scol.set_meta("seat_label", lbl)
	for lx in [-0.18, 0.18]:
		for lz in [-0.18, 0.18]:
			_add_box(g, "Leg", Vector3(0.06, 0.45, 0.06), Vector3(float(lx), 0.225, float(lz)), pal["oak"], false, lbl)
	_add_box(g, "Back", Vector3(0.46, 0.48, 0.06), Vector3(0.0, 0.72, -0.20), pal["oak"], false, lbl)
	if root_for_meta != null:
		# Backrest is at -Z local, so sitter looks toward +Z local (yaw_deg + 180)
		_register_seat_slot(root_for_meta, origin + Vector3(0.0, 0.48, 0.04), yaw_deg + 180.0, lbl, "chair")


static func _register_seat_slot(root_node: Node3D, local_pos: Vector3, seat_yaw_deg: float, label: String, seat_type: String = "bench") -> void:
	if root_node == null:
		return
	var arr: Array = root_node.get_meta("seat_slots", []) as Array
	arr.append({"local_pos": local_pos, "yaw_deg": seat_yaw_deg, "label": label, "seat_type": seat_type})
	root_node.set_meta("seat_slots", arr)


static func _register_cabinet_slot(root_node: Node3D, local_pos: Vector3, label: String, extra: Dictionary = {}) -> void:
	if root_node == null:
		return
	var arr: Array = root_node.get_meta("cabinet_slots", []) as Array
	var slot_d := {"local_pos": local_pos, "label": label}
	for k in extra.keys():
		slot_d[k] = extra[k]
	arr.append(slot_d)
	root_node.set_meta("cabinet_slots", arr)


static func _add_church_pew(
	parent: Node3D,
	root_for_meta: Node3D,
	node_name: String,
	origin: Vector3,
	yaw_deg: float,
	pal: Dictionary,
	add_col: bool,
	lbl: String = "Kirchenbank"
) -> void:
	# Sitzflaeche zeigt nach -Z (direkt zum Altar!), Rueckenlehne liegt bei +Z!
	var g := Node3D.new()
	g.name = node_name
	g.position = origin
	g.rotation_degrees.y = yaw_deg
	parent.add_child(g)
	var pw := 1.88
	# Solider Sitz & Kollisionskoerper (kein Durchlaufen mehr!)
	var sp_mi := _add_box(g, "SeatPlank", Vector3(pw, 0.08, 0.46), Vector3(0.0, 0.46, 0.0), pal["wood"], add_col, lbl, "holzbretter", 2, 2)
	var br_mi := _add_box(g, "Backrest", Vector3(pw, 0.50, 0.08), Vector3(0.0, 0.74, 0.21), pal["oak"], add_col, lbl, "holzbretter", 2, 2)
	if add_col:
		for m_n in [sp_mi, br_mi]:
			if m_n != null:
				for ch in m_n.get_children():
					if ch is StaticBody3D:
						(ch as StaticBody3D).set_meta("interactable_seat", true)
						(ch as StaticBody3D).set_meta("seat_label", lbl)
	_add_box(g, "TopRail", Vector3(pw + 0.06, 0.06, 0.11), Vector3(0.0, 1.00, 0.21), pal["oak"], false, lbl)
	for sx in [-pw * 0.44, pw * 0.44]:
		_add_box(g, "SideSupport", Vector3(0.10, 0.96, 0.50), Vector3(float(sx), 0.48, 0.02), pal["oak"], false, lbl)
		_add_box(g, "Foot", Vector3(0.14, 0.08, 0.56), Vector3(float(sx), 0.04, 0.02), pal["oak"], false, lbl)
	if root_for_meta != null:
		# Sitzposition + Blickrichtung direkt zum Altar (yaw_deg + 0 -> -Z lokal)
		_register_seat_slot(root_for_meta, origin + Vector3(0.0, 0.48, 0.0), yaw_deg, lbl)


static func _get_simple_mat(key: String, col: Color, rough: float = 0.72, metal: float = 0.0, emis: Color = Color.BLACK, emis_e: float = 0.0) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emis_e > 0.0:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = emis_e
	_mat_cache[key] = m
	return m


static func _get_marbled_meat_mat(cured: bool = false) -> StandardMaterial3D:
	var key := "pbr_meat_cured" if cured else "pbr_meat_raw"
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var res := 128
	var img := Image.create(res, res, false, Image.FORMAT_RGB8)
	var base_c := Color(0.46, 0.14, 0.10) if cured else Color(0.68, 0.11, 0.12)
	var deep_c := Color(0.30, 0.08, 0.06) if cured else Color(0.46, 0.06, 0.07)
	var fat_c := Color(0.86, 0.74, 0.56) if cured else Color(0.96, 0.90, 0.84)
	for py in res:
		for px in res:
			var u := float(px) / float(res)
			var v := float(py) / float(res)
			# Organische Muskelfasern + feine weisse Fettmarmorierung
			var fiber := sin(u * 26.0 + sin(v * 14.0) * 1.8) * 0.5 + 0.5
			var vein_a := absf(sin((u * 3.8 + v * 2.4) * PI + sin(v * 9.0) * 0.9))
			var vein_b := absf(sin((u * 5.2 - v * 4.1) * PI + cos(u * 11.0) * 0.7))
			var marbling := 0.0
			if vein_a < 0.095 or vein_b < 0.065:
				marbling = clampf(1.0 - minf(vein_a / 0.095, vein_b / 0.065), 0.0, 1.0)
			var c := deep_c.lerp(base_c, 0.42 + fiber * 0.58)
			c = c.lerp(fat_c, marbling * (0.62 if cured else 0.85))
			img.set_pixel(px, py, c)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color.WHITE
	m.roughness = 0.44 if cured else 0.34
	m.metallic = 0.0
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 2.4
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_cache[key] = m
	return m


static func _add_mesh_part(parent: Node3D, node_name: String, mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 26.0
	mi.lod_bias = 4.0
	parent.add_child(mi)
	return mi


static func _add_butcher_steak(parent: Node3D, node_name: String, pos: Vector3, yaw_deg: float, scale_f: float = 1.0) -> Node3D:
	# Erkennbares rohes T-Bone / Ribeye-Steak mit weissem Fettrand, Marmorierung & Markknochen
	var g := Node3D.new()
	g.name = node_name
	g.position = pos
	g.rotation_degrees.y = yaw_deg
	g.scale = Vector3.ONE * scale_f
	parent.add_child(g)
	var raw_m := _get_marbled_meat_mat(false)
	var fat_m := _get_simple_mat("pbr_meat_fat", Color(0.95, 0.90, 0.82), 0.48)
	var bone_m := _get_simple_mat("pbr_meat_bone", Color(0.93, 0.89, 0.81), 0.56)
	var marrow_m := _get_simple_mat("pbr_meat_marrow", Color(0.76, 0.34, 0.30), 0.42)
	# Hauptlappen (abgerundetes Steak) + auesserer Fettrand
	var outer_c := CylinderMesh.new()
	outer_c.top_radius = 0.145; outer_c.bottom_radius = 0.15; outer_c.height = 0.056; outer_c.radial_segments = 14
	_add_mesh_part(g, "FatRim", outer_c, Vector3(0.0, 0.028, 0.0), fat_m, Vector3.ZERO, Vector3(1.22, 1.0, 0.86))
	var meat_c := CylinderMesh.new()
	meat_c.top_radius = 0.130; meat_c.bottom_radius = 0.135; meat_c.height = 0.062; meat_c.radial_segments = 14
	_add_mesh_part(g, "MeatCore", meat_c, Vector3(-0.008, 0.031, 0.0), raw_m, Vector3.ZERO, Vector3(1.16, 1.0, 0.80))
	var lobe_c := CylinderMesh.new()
	lobe_c.top_radius = 0.078; lobe_c.bottom_radius = 0.082; lobe_c.height = 0.060; lobe_c.radial_segments = 12
	_add_mesh_part(g, "MeatLobe", lobe_c, Vector3(0.105, 0.030, 0.042), raw_m, Vector3.ZERO, Vector3(1.05, 1.0, 0.82))
	# T-Knochen mit zentralem Markring
	var b_cyl := CylinderMesh.new()
	b_cyl.top_radius = 0.024; b_cyl.bottom_radius = 0.024; b_cyl.height = 0.068; b_cyl.radial_segments = 10
	_add_mesh_part(g, "BoneEye", b_cyl, Vector3(0.048, 0.034, -0.020), bone_m)
	var m_cyl := CylinderMesh.new()
	m_cyl.top_radius = 0.011; m_cyl.bottom_radius = 0.011; m_cyl.height = 0.071; m_cyl.radial_segments = 8
	_add_mesh_part(g, "BoneMarrow", m_cyl, Vector3(0.048, 0.0355, -0.020), marrow_m)
	var b_bar := BoxMesh.new(); b_bar.size = Vector3(0.13, 0.065, 0.022)
	_add_mesh_part(g, "BoneStem", b_bar, Vector3(0.075, 0.033, 0.018), bone_m, Vector3(0.0, 32.0, 0.0))
	return g


static func _add_butcher_ham_leg(parent: Node3D, node_name: String, pos: Vector3, rot_deg: Vector3, scale_f: float = 1.0, cured: bool = true, hanging: bool = false) -> Node3D:
	# Erkennbare Schinkenkeule mit geraeucherter Schwarte, Schnittflaeche & vorstehendem Gelenkknochen
	var g := Node3D.new()
	g.name = node_name
	g.position = pos
	g.rotation_degrees = rot_deg
	g.scale = Vector3.ONE * scale_f
	parent.add_child(g)
	var rind_m := _get_simple_mat("pbr_ham_rind" if cured else "pbr_raw_ham_rind", Color(0.42, 0.16, 0.09) if cured else Color(0.76, 0.24, 0.22), 0.46)
	var cut_m := _get_marbled_meat_mat(cured)
	var bone_m := _get_simple_mat("pbr_meat_bone", Color(0.93, 0.89, 0.81), 0.56)
	var twine_m := _get_simple_mat("pbr_butcher_twine", Color(0.84, 0.78, 0.64), 0.90)
	# Birnenfoermige Keule
	var belly := SphereMesh.new()
	belly.radius = 0.125; belly.height = 0.34; belly.radial_segments = 14; belly.rings = 8
	_add_mesh_part(g, "HamBody", belly, Vector3(0.0, 0.0, 0.0), rind_m, Vector3.ZERO, Vector3(1.0, 1.0, 0.84))
	# Angeschnittene rote Fleischflaeche seitlich
	var cut_disc := CylinderMesh.new()
	cut_disc.top_radius = 0.092; cut_disc.bottom_radius = 0.096; cut_disc.height = 0.05; cut_disc.radial_segments = 12
	_add_mesh_part(g, "HamCutFace", cut_disc, Vector3(0.0, -0.09, 0.0), cut_m)
	# Verjuengter Haxen-Hals + hervortretender Knochen mit Gelenkkopf
	var shank := CylinderMesh.new()
	shank.top_radius = 0.042; shank.bottom_radius = 0.088; shank.height = 0.16; shank.radial_segments = 10
	_add_mesh_part(g, "HamShank", shank, Vector3(0.0, 0.18, 0.0), rind_m)
	var bone_shaft := CylinderMesh.new()
	bone_shaft.top_radius = 0.022; bone_shaft.bottom_radius = 0.026; bone_shaft.height = 0.14; bone_shaft.radial_segments = 8
	_add_mesh_part(g, "HamBone", bone_shaft, Vector3(0.0, 0.29, 0.0), bone_m)
	for kb_x in [-0.018, 0.018]:
		var knob := SphereMesh.new(); knob.radius = 0.022; knob.height = 0.044; knob.radial_segments = 8; knob.rings = 5
		_add_mesh_part(g, "Knuckle", knob, Vector3(float(kb_x), 0.355, 0.0), bone_m)
	# Metzger-Garn (Bindfaden)
	for ty in [-0.05, 0.04, 0.12]:
		var band := CylinderMesh.new()
		band.top_radius = 0.118 if absf(float(ty)) < 0.06 else 0.096
		band.bottom_radius = band.top_radius
		band.height = 0.012; band.radial_segments = 12
		_add_mesh_part(g, "Twine", band, Vector3(0.0, float(ty), 0.0), twine_m, Vector3.ZERO, Vector3(1.0, 1.0, 0.85))
	if hanging:
		var loop := CylinderMesh.new(); loop.top_radius = 0.008; loop.bottom_radius = 0.008; loop.height = 0.12; loop.radial_segments = 6
		_add_mesh_part(g, "HangLoop", loop, Vector3(0.0, 0.40, 0.0), twine_m)
	return g


static func _add_butcher_sausage_links(parent: Node3D, node_name: String, pos: Vector3, yaw_deg: float, count: int = 3) -> Node3D:
	var g := Node3D.new()
	g.name = node_name
	g.position = pos
	g.rotation_degrees.y = yaw_deg
	parent.add_child(g)
	var saus_m := _get_simple_mat("pbr_sausage", Color(0.56, 0.18, 0.12), 0.38)
	var twine_m := _get_simple_mat("pbr_butcher_twine", Color(0.84, 0.78, 0.64), 0.90)
	for i in count:
		var cap := CapsuleMesh.new()
		cap.radius = 0.026; cap.height = 0.135; cap.radial_segments = 8; cap.rings = 4
		var ox := (float(i) - float(count - 1) * 0.5) * 0.118
		var oz := sin(float(i) * 1.15) * 0.028
		_add_mesh_part(g, "Sausage_%d" % i, cap, Vector3(ox, 0.028, oz), saus_m, Vector3(0.0, 12.0 if i % 2 == 0 else -12.0, 90.0))
		if i < count - 1:
			var knot := SphereMesh.new(); knot.radius = 0.011; knot.height = 0.022; knot.radial_segments = 6; knot.rings = 4
			_add_mesh_part(g, "Knot_%d" % i, knot, Vector3(ox + 0.059, 0.028, oz), twine_m)
	return g


static func populate_cabinet_3d_items(contents_root: Node3D, slots: Array, w: float, h: float, depth: float) -> void:
	if contents_root == null or not is_instance_valid(contents_root):
		return
	for ch in contents_root.get_children():
		contents_root.remove_child(ch)
		ch.queue_free()
	var shelf_ys := [0.16, h * 0.39 + 0.02, h * 0.68 + 0.02]
	var inner_w := maxf(0.42, w - 0.18)
	var col_xs := [-inner_w * 0.30, 0.0, inner_w * 0.30]
	var slot_idx := 0
	for s_v in slots:
		if slot_idx >= 9:
			break
		if not (s_v is Dictionary):
			continue
		var sd: Dictionary = s_v
		var iid := str(sd.get("id", ""))
		var qty := int(sd.get("count", 0))
		if iid.is_empty() or qty <= 0:
			continue
		var row := slot_idx / 3
		var col := slot_idx % 3
		var ipos := Vector3(col_xs[col], shelf_ys[mini(row, shelf_ys.size() - 1)], 0.01)
		_spawn_cabinet_item_prop(contents_root, "ShelfItem_%d_%s" % [slot_idx, iid], iid, qty, ipos, minf(inner_w / 3.2, depth * 0.72))
		slot_idx += 1


static func _spawn_cabinet_item_prop(parent: Node3D, node_name: String, item_id: String, qty: int, pos: Vector3, max_span: float) -> void:
	var g := Node3D.new()
	g.name = node_name
	g.position = pos
	parent.add_child(g)
	var il := item_id.to_lower()
	if il.contains("fleisch") or il.contains("gefluegel"):
		_add_butcher_steak(g, "MeatProp", Vector3(0.0, 0.0, 0.0), 18.0, clampf(max_span / 0.36, 0.45, 0.78))
	elif il == "brot" or il.contains("beeren") or il.contains("pilz"):
		var bread_m := _get_simple_mat("cab_bread", Color(0.76, 0.52, 0.24), 0.84)
		var crust_m := _get_simple_mat("cab_crust", Color(0.56, 0.34, 0.14), 0.88)
		var loaf := SphereMesh.new(); loaf.radius = 0.085; loaf.height = 0.12; loaf.radial_segments = 10; loaf.rings = 6
		_add_mesh_part(g, "Loaf", loaf, Vector3(0.0, 0.048, 0.0), bread_m, Vector3.ZERO, Vector3(1.25, 0.78, 0.88))
		if qty >= 2:
			_add_mesh_part(g, "Loaf2", loaf, Vector3(0.02, 0.115, -0.02), crust_m, Vector3(0.0, 22.0, 0.0), Vector3(1.10, 0.72, 0.82))
	elif il.contains("trank") or il.contains("wasser") or il.contains("elixier") or il.contains("sud"):
		var liq_col := Color(0.86, 0.18, 0.22) if il.contains("heil") else (Color(0.20, 0.78, 0.36) if il.contains("ausdauer") or il.contains("kraeuter") else Color(0.20, 0.72, 0.96))
		var flask_m := _get_simple_mat("cab_flask_" + liq_col.to_html(false), liq_col, 0.16, 0.05, liq_col, 0.55)
		var cork_m := _get_simple_mat("cab_cork", Color(0.58, 0.42, 0.24), 0.90)
		var n_bottles := mini(2, maxi(1, qty))
		for bi in n_bottles:
			var bx := -0.048 + float(bi) * 0.096 if n_bottles > 1 else 0.0
			var body := SphereMesh.new(); body.radius = 0.048; body.height = 0.11; body.radial_segments = 10; body.rings = 6
			_add_mesh_part(g, "FlaskBody_%d" % bi, body, Vector3(bx, 0.055, 0.0), flask_m)
			var neck := CylinderMesh.new(); neck.top_radius = 0.017; neck.bottom_radius = 0.024; neck.height = 0.058; neck.radial_segments = 8
			_add_mesh_part(g, "FlaskNeck_%d" % bi, neck, Vector3(bx, 0.125, 0.0), flask_m)
			var cork := CylinderMesh.new(); cork.top_radius = 0.015; cork.bottom_radius = 0.013; cork.height = 0.022; cork.radial_segments = 8
			_add_mesh_part(g, "FlaskCork_%d" % bi, cork, Vector3(bx, 0.162, 0.0), cork_m)
	elif il in ["eisen", "kupfer", "silber", "gold", "umbrakit", "kohle", "kristall", "stein"]:
		var col_map := {
			"eisen": Color(0.68, 0.72, 0.78), "kupfer": Color(0.82, 0.44, 0.24),
			"silber": Color(0.86, 0.90, 0.95), "gold": Color(0.96, 0.78, 0.24),
			"umbrakit": Color(0.18, 0.56, 0.96), "kohle": Color(0.16, 0.16, 0.19),
			"kristall": Color(0.38, 0.84, 0.98), "stein": Color(0.56, 0.58, 0.60),
		}
		var ic: Color = col_map.get(il, Color(0.68, 0.72, 0.78))
		var is_metal := il in ["eisen", "kupfer", "silber", "gold", "umbrakit"]
		var em_e := 0.75 if il in ["umbrakit", "kristall"] else 0.0
		var ing_m := _get_simple_mat("cab_ingot_" + il, ic, 0.34 if is_metal else 0.82, 0.82 if is_metal else 0.0, ic, em_e)
		var bm := BoxMesh.new(); bm.size = Vector3(0.135, 0.044, 0.068)
		var layers := mini(3, maxi(1, qty))
		for li in layers:
			var ly := 0.022 + float(li) * 0.044
			var yaw_i := 14.0 if (li % 2 == 1) else -6.0
			_add_mesh_part(g, "Ingot_%d" % li, bm, Vector3(0.0, ly, 0.0), ing_m, Vector3(0.0, yaw_i, 0.0))
	elif il.contains("holz") or il.contains("bretter"):
		var wood_m := _get_simple_mat("cab_plank", Color(0.64, 0.45, 0.26), 0.86)
		var pm := BoxMesh.new(); pm.size = Vector3(0.17, 0.032, 0.095)
		for pi in mini(3, maxi(1, qty)):
			_add_mesh_part(g, "Plank_%d" % pi, pm, Vector3(0.0, 0.016 + float(pi) * 0.034, 0.0), wood_m, Vector3(0.0, float(pi) * 8.0 - 6.0, 0.0))
	elif il.begins_with("kleidung_"):
		var cloth_m := _get_simple_mat("cab_cloth", Color(0.18, 0.46, 0.78), 0.90)
		var trim_m := _get_simple_mat("cab_cloth_trim", Color(0.86, 0.70, 0.28), 0.65)
		var fm := BoxMesh.new(); fm.size = Vector3(0.16, 0.075, 0.13)
		_add_mesh_part(g, "FoldedGarment", fm, Vector3(0.0, 0.038, 0.0), cloth_m, Vector3(0.0, 10.0, 0.0))
		var tm := BoxMesh.new(); tm.size = Vector3(0.164, 0.018, 0.032)
		_add_mesh_part(g, "FoldedRibbon", tm, Vector3(0.0, 0.044, 0.0), trim_m, Vector3(0.0, 10.0, 0.0))
	else:
		# Allgemeiner Vorratsbeutel / Holzkistchen
		var box_m := _get_simple_mat("cab_misc_pouch", Color(0.54, 0.40, 0.26), 0.86)
		var band_m := _get_simple_mat("cab_misc_band", Color(0.22, 0.52, 0.84), 0.72)
		var sm := BoxMesh.new(); sm.size = Vector3(0.13, 0.11, 0.11)
		_add_mesh_part(g, "SupplyBox", sm, Vector3(0.0, 0.055, 0.0), box_m)
		var bm2 := BoxMesh.new(); bm2.size = Vector3(0.136, 0.024, 0.116)
		_add_mesh_part(g, "SupplyBand", bm2, Vector3(0.0, 0.062, 0.0), band_m)


static func _add_shelf(parent: Node3D, node_name: String, origin: Vector3, yaw_deg: float, w: float, h: float, pal: Dictionary, add_col: bool, lbl: String, root_for_meta: Node3D = null) -> void:
	# Echter hohler Doppeltuer-Holzschrank mit animierbaren Fluegeltueren, Regalböden & 3D-Inhalt (Step 5)
	var g := Node3D.new()
	g.name = node_name
	g.position = origin
	g.rotation_degrees.y = yaw_deg
	parent.add_child(g)
	var depth := 0.48
	var wall_t := 0.055
	var dark_in := _get_simple_mat("cab_dark_interior", Color(0.16, 0.11, 0.08), 0.94)
	# Hohler Korpus (Rueckwand, Seitenwaende, Boden, Deckplatte, 2 Innenregale, Sockel, Kranz)
	var body_h := h - 0.12
	var body_cy := body_h * 0.5 + 0.06
	_add_box(g, "BackPanel", Vector3(w, body_h, wall_t), Vector3(0.0, body_cy, -depth * 0.5 + wall_t * 0.5), dark_in, false, lbl)
	_add_box(g, "SideLeft", Vector3(wall_t, body_h, depth), Vector3(-w * 0.5 + wall_t * 0.5, body_cy, 0.0), pal["oak"], false, lbl)
	_add_box(g, "SideRight", Vector3(wall_t, body_h, depth), Vector3(w * 0.5 - wall_t * 0.5, body_cy, 0.0), pal["oak"], false, lbl)
	_add_box(g, "BottomBoard", Vector3(w - wall_t * 1.5, 0.05, depth - wall_t), Vector3(0.0, 0.12, 0.01), pal["wood"], false, lbl)
	_add_box(g, "ShelfBoard_0", Vector3(w - wall_t * 1.8, 0.04, depth - wall_t * 1.4), Vector3(0.0, h * 0.39, -0.01), pal["wood"], false, lbl)
	_add_box(g, "ShelfBoard_1", Vector3(w - wall_t * 1.8, 0.04, depth - wall_t * 1.4), Vector3(0.0, h * 0.68, -0.01), pal["wood"], false, lbl)
	_add_box(g, "TopBoard", Vector3(w, 0.06, depth), Vector3(0.0, h - 0.09, 0.0), pal["oak"], false, lbl)
	_add_box(g, "Plinth", Vector3(w + 0.06, 0.08, depth + 0.05), Vector3(0.0, 0.04, 0.01), pal["oak"], false, lbl)
	_add_box(g, "Crown", Vector3(w + 0.10, 0.09, depth + 0.08), Vector3(0.0, h - 0.045, 0.02), pal["oak"], false, lbl)

	# 3D-Inhalts-Container auf den Regalböden (wird von WorldStructures passend zum Inhalt gefuellt!)
	var contents_root := Node3D.new()
	contents_root.name = "CabinetContents"
	g.add_child(contents_root)

	# Zwei echte animierte Fluegeltueren mit Scharnier-Pivots aussen (+Z vorne)
	var door_w := (w - 0.12) * 0.5
	var door_h := h - 0.28
	var door_y := h * 0.5
	var left_pivot := Node3D.new()
	left_pivot.name = "LeftDoorPivot"
	left_pivot.position = Vector3(-w * 0.5 + 0.04, door_y, depth * 0.5 + 0.01)
	g.add_child(left_pivot)
	var right_pivot := Node3D.new()
	right_pivot.name = "RightDoorPivot"
	right_pivot.position = Vector3(w * 0.5 - 0.04, door_y, depth * 0.5 + 0.01)
	g.add_child(right_pivot)

	for side_i in [-1, 1]:
		var piv: Node3D = left_pivot if side_i == -1 else right_pivot
		var inward := -float(side_i) # +1 fuer linke Tuer (waechst nach +X), -1 fuer rechte Tuer (waechst nach -X)
		var leaf_cx := inward * (door_w * 0.5)
		_add_box(piv, "CabinetDoor_%d" % side_i, Vector3(door_w, door_h, 0.04), Vector3(leaf_cx, 0.0, 0.01), pal["wood"], false, lbl)
		_add_box(piv, "DoorTrimTop_%d" % side_i, Vector3(door_w - 0.08, 0.05, 0.02), Vector3(leaf_cx, door_h * 0.34, 0.035), pal["oak"], false, lbl)
		_add_box(piv, "DoorTrimBot_%d" % side_i, Vector3(door_w - 0.08, 0.05, 0.02), Vector3(leaf_cx, -door_h * 0.34, 0.035), pal["oak"], false, lbl)
		var knob_x := inward * (door_w - 0.075)
		_add_box(piv, "BrassHandle_%d" % side_i, Vector3(0.032, 0.11, 0.045), Vector3(knob_x, 0.0, 0.045), pal["brass"], false, lbl)
		for hy in [-door_h * 0.30, door_h * 0.30]:
			_add_box(piv, "Hinge_%d" % side_i, Vector3(0.08, 0.04, 0.03), Vector3(inward * 0.02, float(hy), 0.03), pal["iron"], false, lbl)

	# Solider Interaktions-Collider fuer den Schrank (Fokus-Prioritaet vor Etagenbett!)
	var cab_sb: StaticBody3D = null
	if add_col:
		cab_sb = StaticBody3D.new()
		cab_sb.name = "CabinetCollider"
		cab_sb.collision_layer = 1
		cab_sb.set_meta("interactable_container", true)
		cab_sb.set_meta("is_cabinet", true)
		cab_sb.set_meta("village_structure", true)
		cab_sb.set_meta("structure_label", lbl)
		ModularBuildingSystem.make_breakable_part(g, cab_sb, lbl, 2, "holzbretter", 2)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(w + 0.04, h, depth + 0.12)
		cs.shape = bx
		cs.position = Vector3(0.0, h * 0.5, 0.03)
		cab_sb.add_child(cs)
		g.add_child(cab_sb)

	# Deko oben auf dem Schrank (Krug + kleine Holzkiste)
	_add_cyl(g, "Jar", 0.08, 0.07, 0.20, Vector3(-w * 0.24, h + 0.10, 0.02), pal["clay"], false, lbl, "stein", 10)
	_add_box(g, "CrateProp", Vector3(0.24, 0.16, 0.20), Vector3(w * 0.22, h + 0.08, 0.02), pal["wood"], false, lbl)
	if root_for_meta != null:
		_register_cabinet_slot(root_for_meta, origin + Vector3(0.0, 0.85, 0.0), lbl, {
			"cabinet_node": g,
			"left_door_pivot": left_pivot,
			"right_door_pivot": right_pivot,
			"contents_root": contents_root,
			"collider": cab_sb,
			"width": w,
			"height": h,
			"depth": depth,
		})



static func _add_weapon_rack(parent: Node3D, node_name: String, origin: Vector3, yaw_deg: float, pal: Dictionary, add_col: bool, lbl: String) -> void:
	var g := Node3D.new()
	g.name = node_name
	g.position = origin
	g.rotation_degrees.y = yaw_deg
	parent.add_child(g)
	_add_box(g, "Base", Vector3(1.18, 0.10, 0.34), Vector3(0.0, 0.05, 0.0), pal["oak"], add_col, lbl, "holzbretter", 2, 3)
	_add_box(g, "PostL", Vector3(0.09, 1.32, 0.09), Vector3(-0.52, 0.70, 0.0), pal["oak"], false, lbl)
	_add_box(g, "PostR", Vector3(0.09, 1.32, 0.09), Vector3(0.52, 0.70, 0.0), pal["oak"], false, lbl)
	_add_box(g, "Bar", Vector3(1.14, 0.08, 0.09), Vector3(0.0, 1.12, 0.0), pal["oak"], false, lbl)
	for wx in [-0.30, 0.0, 0.30]:
		_add_box(g, "Blade", Vector3(0.06, 0.88, 0.025), Vector3(float(wx), 0.78, 0.04), pal["iron"], false, lbl, "eisen", 2, 1)
		_add_box(g, "Guard", Vector3(0.20, 0.045, 0.05), Vector3(float(wx), 0.42, 0.04), pal["brass"], false, lbl, "eisen")
		_add_box(g, "Hilt", Vector3(0.05, 0.22, 0.04), Vector3(float(wx), 0.29, 0.04), pal["oak"], false, lbl)


static func _add_anvil_block(parent: Node3D, node_name: String, origin: Vector3, yaw_deg: float, pal: Dictionary, add_col: bool, lbl: String) -> void:
	var g := Node3D.new()
	g.name = node_name
	g.position = origin
	g.rotation_degrees.y = yaw_deg
	parent.add_child(g)
	_add_cyl(g, "Stump", 0.34, 0.36, 0.56, Vector3(0.0, 0.28, 0.0), pal["oak"], add_col, lbl, "holz", 12)
	_add_box(g, "AnvilBase", Vector3(0.52, 0.14, 0.28), Vector3(0.0, 0.63, 0.0), pal["iron"], false, lbl, "eisen")
	_add_box(g, "AnvilWaist", Vector3(0.32, 0.18, 0.18), Vector3(0.0, 0.79, 0.0), pal["iron"], false, lbl, "eisen")
	_add_box(g, "AnvilTop", Vector3(0.68, 0.16, 0.26), Vector3(0.04, 0.96, 0.0), pal["iron"], false, lbl, "eisen")
	_add_box(g, "AnvilHorn", Vector3(0.24, 0.11, 0.14), Vector3(-0.36, 0.95, 0.0), pal["iron"], false, lbl, "eisen")


static func _add_smelting_furnace(parent: Node3D, node_name: String, origin: Vector3, yaw_deg: float, pal: Dictionary, add_col: bool, lbl: String) -> Node3D:
	var g := Node3D.new()
	g.name = node_name
	g.position = origin
	g.rotation_degrees.y = yaw_deg
	g.set_meta("smelting_furnace", true)
	g.set_meta("cooking_station", true)
	g.set_meta("village_structure", true)
	g.set_meta("structure_label", lbl)
	parent.add_child(g)

	# Steinsockel und Rueck-/Seitenwaende (Schmelzofen-Kuppel)
	_add_box(g, "FurnaceBase", Vector3(1.18, 0.34, 0.96), Vector3(0.0, 0.17, 0.0), pal["stone"], false, lbl, "stein", 4, 3)
	_add_box(g, "FurnaceBack", Vector3(1.12, 1.12, 0.24), Vector3(0.0, 0.88, -0.34), pal["stone"], false, lbl, "stein", 4, 3)
	_add_box(g, "FurnaceSideL", Vector3(0.24, 1.06, 0.88), Vector3(-0.44, 0.86, 0.0), pal["stone"], false, lbl, "stein", 4, 3)
	_add_box(g, "FurnaceSideR", Vector3(0.24, 1.06, 0.88), Vector3(0.44, 0.86, 0.0), pal["stone"], false, lbl, "stein", 4, 3)
	_add_box(g, "FurnaceArch", Vector3(1.14, 0.32, 0.92), Vector3(0.0, 1.40, 0.0), pal["stone"], false, lbl, "stein", 4, 3)
	# Rauchabzug / Schornstein nach oben
	_add_box(g, "FurnaceChimney", Vector3(0.56, 1.90, 0.52), Vector3(0.0, 2.38, -0.14), pal["stone"], false, lbl, "stein", 4, 3)
	_add_box(g, "ChimneyRim", Vector3(0.68, 0.12, 0.64), Vector3(0.0, 3.34, -0.14), pal["iron"], false, lbl, "eisen")
	# Gluehende Glutkammer + Eisenrost + Schmelztiegel
	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color(1.0, 0.42, 0.08)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.38, 0.06)
	ember_mat.emission_energy_multiplier = 3.2
	ember_mat.roughness = 0.72
	_add_box(g, "FurnaceEmber", Vector3(0.62, 0.24, 0.52), Vector3(0.0, 0.46, 0.06), ember_mat, false, lbl)
	# Eisenrost vorne
	for bi in range(-2, 3):
		_add_box(g, "GrateBar_%d" % (bi + 2), Vector3(0.04, 0.44, 0.04), Vector3(float(bi) * 0.12, 0.76, 0.36), pal["iron"], false, lbl, "eisen")
	_add_cyl(g, "Crucible", 0.14, 0.10, 0.26, Vector3(0.0, 0.68, 0.05), pal["iron"], false, lbl, "eisen", 10)
	# Blasebalg seitlich
	_add_box(g, "BellowsBase", Vector3(0.46, 0.18, 0.32), Vector3(-0.78, 0.56, 0.05), pal["oak"], false, lbl, "holz", 2, 1, Vector3(0.0, 0.0, 14.0))
	_add_box(g, "BellowsNozzle", Vector3(0.28, 0.08, 0.08), Vector3(-0.56, 0.60, 0.05), pal["iron"], false, lbl, "eisen")
	# Warmes Ofenlicht
	var fl := OmniLight3D.new()
	fl.name = "FurnaceLight"
	fl.position = Vector3(0.0, 0.88, 0.58)
	fl.light_color = Color(1.0, 0.52, 0.18)
	fl.light_energy = 2.8
	fl.omni_range = 7.5
	fl.omni_attenuation = 1.4
	fl.shadow_enabled = false
	fl.distance_fade_enabled = true
	fl.distance_fade_begin = 28.0
	fl.distance_fade_length = 8.0
	g.add_child(fl)

	if add_col:
		var sb := StaticBody3D.new()
		sb.name = "Furnace_Col"
		sb.collision_layer = 1
		sb.set_meta("smelting_furnace", true)
		sb.set_meta("cooking_station", true)
		sb.set_meta("village_structure", true)
		sb.set_meta("structure_label", lbl)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(1.24, 1.56, 1.02)
		cs.shape = bx
		cs.position = Vector3(0.0, 0.78, 0.0)
		sb.add_child(cs)
		g.add_child(sb)
	return g


static func populate_catalog_interior(building_id: String, root: Node3D, add_collision: bool, style: Dictionary = {}) -> void:
	if root == null or root.get_node_or_null("InteriorFurniture") != null:
		return
	var pal := _get_palette(style)
	if building_id == "haus_schmied":
		var furn := Node3D.new()
		furn.name = "InteriorFurniture"
		root.add_child(furn)
		var fy := 0.31
		# Durchgang x in [-1.50, -0.15], z in [0.2, 2.3] bleibt komplett frei!
		_add_table(furn, "SmithWorkbench", Vector3(-2.55, fy, -1.55), Vector2(1.35, 0.72), 0.88, pal, add_collision, "Schmiede · Werkbank", false)
		_add_box(furn, "Vise", Vector3(0.18, 0.22, 0.22), Vector3(-2.10, fy + 0.98, -1.35), pal["iron"], false, "Schmiede · Schraubstock")
		_add_box(furn, "IngotA", Vector3(0.24, 0.06, 0.10), Vector3(-2.72, fy + 0.91, -1.62), pal["iron"], false, "Schmiede · Eisenbarren", "eisen")
		_add_box(furn, "IngotB", Vector3(0.24, 0.06, 0.10), Vector3(-2.52, fy + 0.91, -1.46), pal["iron"], false, "Schmiede · Eisenbarren", "eisen")
		_add_box(furn, "HammerHead", Vector3(0.18, 0.08, 0.09), Vector3(-2.90, fy + 0.92, -1.38), pal["iron"], false, "Schmiede · Hammer")
		_add_box(furn, "HammerShaft", Vector3(0.34, 0.04, 0.04), Vector3(-2.76, fy + 0.90, -1.38), pal["oak"], false, "Schmiede · Hammer")
		_add_weapon_rack(furn, "WeaponRack", Vector3(0.55, fy, -1.85), 0.0, pal, add_collision, "Schmiede · Waffenständer")
		_add_smelting_furnace(furn, "SmeltingFurnace", Vector3(2.35, fy, -1.25), -20.0, pal, add_collision, "Schmiede · Schmelzofen")
		_add_anvil_block(furn, "InnerAnvilBlock", Vector3(0.95, fy, -0.35), -90.0, pal, add_collision, "Schmiede · Innen-Amboss")
		_add_box(furn, "CoalBin", Vector3(0.76, 0.52, 0.62), Vector3(0.95, fy + 0.26, 1.35), pal["oak"], add_collision, "Schmiede · Kohlenkiste", "holzbretter", 2, 2)
		_add_box(furn, "CoalFill", Vector3(0.64, 0.10, 0.50), Vector3(0.95, fy + 0.52, 1.35), pal["coal"], false, "Schmiede · Kohle")
		_add_shelf(furn, "ToolShelf", Vector3(-2.95, fy, -0.42), 90.0, 1.12, 1.65, pal, add_collision, "Schmiede · Werkzeugschrank", root)
		var stool_mi := _add_box(furn, "WoodStool", Vector3(0.36, 0.44, 0.36), Vector3(-2.15, fy + 0.22, -0.85), pal["oak"], add_collision, "Schmiede · Hocker")
		if add_collision and stool_mi != null:
			var stcol := stool_mi.get_node_or_null("WoodStool_Col") as StaticBody3D
			if stcol != null:
				stcol.set_meta("interactable_seat", true)
				stcol.set_meta("seat_label", "Schmiede · Hocker")
		_register_seat_slot(root, Vector3(-2.15, fy + 0.46, -0.85), 90.0, "Schmiede · Hocker", "stool")
		_add_bunk_bed(furn, root, "WoodenBunkBed", Vector3(-2.40, fy, 1.50), 90.0, pal, add_collision, "Schmiede", "fabric_red", "fabric_blue", Vector2(0.86, 0.84))
		# Arbeitsplatz am offenen Aussen-Amboss des GLBs (x=3.60, z=0.55)
		root.set_meta("work_pos_local", Vector3(3.60, fy, 1.48))
		root.set_meta("work_look_local", Vector3(3.60, 1.05, 0.55))
		root.set_meta("work_action", "smith")
	elif building_id == "haus_bauer":
		var furn := Node3D.new()
		furn.name = "InteriorFurniture"
		root.add_child(furn)
		var fy := 0.36
		# Durchgang x in [-0.75, +0.75], z in [-2.38, +2.38] (Front- zu Gehegetuer hinten!) bleibt komplett frei!
		_add_bed(furn, Vector3(-2.22, fy, -1.15), 0.0, pal, add_collision, "Bauernhaus", "fabric_blue", root, "WoodenBed")
		_add_bed(furn, Vector3(-1.26, fy, -1.15), 0.0, pal, add_collision, "Bauernhaus", "fabric_red", root, "WoodenBed_1", Vector2(0.86, 0.90))
		_add_bunk_bed(furn, root, "WoodenBunkBed_2", Vector3(-1.86, fy, 1.25), 90.0, pal, add_collision, "Bauernhaus", "fabric_sand", "fabric_blue", Vector2(0.92, 0.90))
		_add_table(furn, "DiningTable", Vector3(1.85, fy, 0.45), Vector2(1.04, 0.76), 0.76, pal, add_collision, "Bauernhaus · Esstisch", true)
		_add_chair(furn, "Chair_0", Vector3(1.18, fy, 0.45), 90.0, pal, add_collision, "Bauernhaus · Holzstuhl", root)
		_add_chair(furn, "Chair_1", Vector3(1.85, fy, 1.08), 180.0, pal, add_collision, "Bauernhaus · Holzstuhl", root)
		_add_shelf(furn, "Cupboard", Vector3(1.18, fy, -1.86), 0.0, 1.10, 1.82, pal, add_collision, "Bauernhaus · Vorratsschrank", root)
		_add_box(furn, "HearthStove", Vector3(0.86, 0.92, 0.68), Vector3(2.26, fy + 0.46, -1.52), pal["stone"], add_collision, "Bauernhaus · Herdofen", "stein", 4, 3)
		_add_box(furn, "HearthEmber", Vector3(0.46, 0.16, 0.18), Vector3(2.26, fy + 0.42, -1.16), pal["ember"], false, "Bauernhaus · Glut")
		_add_box(furn, "Nightstand", Vector3(0.48, 0.54, 0.44), Vector3(-2.55, fy + 0.27, 0.25), pal["oak"], add_collision, "Bauernhaus · Nachttisch")
		_add_box(furn, "Rug", Vector3(1.50, 0.025, 1.30), Vector3(0.0, fy + 0.013, -0.35), pal["fabric_red"], false, "Bauernhaus · Teppich")
	elif building_id == "haus_marktstand":
		var furn := Node3D.new()
		furn.name = "InteriorFurniture"
		root.add_child(furn)
		# Wasserkrug und Handelsbox auf dem Tresen (z in [0.47, 1.09], y ~ 1.06)
		_add_cyl(furn, "StallWaterPitcher", 0.09, 0.14, 0.34, Vector3(-1.18, 1.23, 0.78), pal["clay"], false, "Marktstand · Wasserkrug", "stein", 10)
		_add_cyl(furn, "StallWaterRim", 0.075, 0.075, 0.04, Vector3(-1.18, 1.39, 0.78), pal["brew_glow"], false, "Marktstand · Quellwasser", "stein", 10)
		_add_box(furn, "StallCrateProp", Vector3(0.38, 0.26, 0.30), Vector3(1.08, 1.19, 0.78), pal["wood"], false, "Marktstand · Auslage")
		root.set_meta("work_pos_local", Vector3(-0.15, 0.06, -0.25))
		root.set_meta("work_look_local", Vector3(-0.15, 1.05, 2.60))
		root.set_meta("work_action", "trade")
		root.set_meta("station_door_local", Vector3(2.15, 0.0, 0.45))
	elif building_id == "haus_zauberer":
		var furn := Node3D.new()
		furn.name = "InteriorFurniture"
		root.add_child(furn)
		var fy := 0.30
		# Durchgang x in [-0.75, +0.75], z in [0.20, 2.50] und Kristallpodest [-0.42..0.42, -0.82..0.02] bleiben frei!
		# Alchemie-Kessel links (Zauberer)
		var cauldron := Node3D.new()
		cauldron.name = "AlchemyCauldron"
		cauldron.position = Vector3(-1.30, fy, -0.35)
		furn.add_child(cauldron)
		_add_cyl(cauldron, "CauldronPot", 0.34, 0.28, 0.52, Vector3(0.0, 0.28, 0.0), pal["iron"], add_collision, "Magierturm · Alchemie-Kessel", "eisen", 14)
		for li in 3:
			var ang := float(li) * (TAU / 3.0)
			_add_box(cauldron, "TripodLeg_%d" % li, Vector3(0.06, 0.28, 0.06), Vector3(cos(ang) * 0.28, 0.14, sin(ang) * 0.28), pal["iron"], false, "Magierturm · Kesselbein")
		_add_cyl(cauldron, "BrewSurface", 0.29, 0.29, 0.04, Vector3(0.0, 0.51, 0.0), pal["brew_glow"], false, "Magierturm · Zauber-Sud", "kristall", 12)
		_add_box(cauldron, "BrewLadle", Vector3(0.045, 0.62, 0.045), Vector3(0.11, 0.66, 0.05), pal["oak"], false, "Magierturm · Rührstab", "holz", 1, 1, Vector3(0.0, 0.0, -22.0))
		_add_lamp(cauldron, Vector3(0.0, 0.88, 0.0), Color(0.28, 0.86, 1.0), 1.5, 6.5)
		# Alchemie-Tisch rechts (Hexe)
		_add_table(furn, "AlchemyTable", Vector3(1.32, fy, -0.25), Vector2(0.56, 1.04), 0.82, pal, add_collision, "Magierturm · Alchemie-Tisch", false)
		_add_cyl(furn, "PotionVial_Blue", 0.055, 0.07, 0.20, Vector3(1.22, fy + 0.92, -0.50), pal["brew_glow"], false, "Magierturm · Kristall-Elixier", "kristall", 10)
		_add_cyl(furn, "PotionVial_Green", 0.05, 0.065, 0.18, Vector3(1.40, fy + 0.91, -0.28), pal["potion_green"], false, "Magierturm · Kräuter-Sud", "glas_splitter", 10)
		_add_cyl(furn, "PotionVial_Red", 0.05, 0.065, 0.19, Vector3(1.24, fy + 0.915, -0.06), pal["potion_red"], false, "Magierturm · Heiltrank", "glas_splitter", 10)
		_add_cyl(furn, "WaterJug", 0.08, 0.11, 0.28, Vector3(1.40, fy + 0.96, 0.10), pal["clay"], false, "Magierturm · Wasserkrug", "stein", 10)
		_add_box(furn, "SpellBook", Vector3(0.28, 0.06, 0.36), Vector3(1.24, fy + 0.85, 0.14), pal["fabric_purple"], false, "Magierturm · Zauberbuch", "holzbretter")
		# Etagenbett (2 Betten fuer Dorfzauberer & Dorfhexe) hinter dem Kristallpodest
		_add_bunk_bed(furn, root, "WoodenBunkBed", Vector3(0.0, fy, -1.50), 90.0, pal, add_collision, "Magierturm", "fabric_blue", "fabric_purple", Vector2(0.84, 0.88))
		_add_lamp(furn, Vector3(0.0, 2.75, 0.45), Color(0.68, 0.84, 1.0), 1.5, 8.0)
		root.set_meta("work_pos_local", Vector3(-1.08, fy, 0.58))
		root.set_meta("work_look_local", Vector3(-1.30, fy + 0.82, -0.35))
		root.set_meta("work_action", "brew")
		root.set_meta("work_pos_2_local", Vector3(1.04, fy, 0.62))
		root.set_meta("work_look_2_local", Vector3(1.32, fy + 0.85, -0.25))
		root.set_meta("work_action_2", "brew")
	elif building_id == "iglu_begehbar":
		var furn := Node3D.new()
		furn.name = "InteriorFurniture"
		root.add_child(furn)
		# 3 Fell-Schlafplaetze auf der Eis-Schlafbank (z in [-2.24, -0.71], y = 0.46)
		_add_bed(furn, Vector3(-1.12, 0.46, -1.42), 0.0, pal, add_collision, "Iglu", "fur", root, "WoodenBed", Vector2(0.74, 0.68))
		_add_bed(furn, Vector3(0.0, 0.46, -1.50), 0.0, pal, add_collision, "Iglu", "fabric_blue", root, "WoodenBed_1", Vector2(0.74, 0.68))
		_add_bed(furn, Vector3(1.12, 0.46, -1.42), 0.0, pal, add_collision, "Iglu", "fur", root, "WoodenBed_2", Vector2(0.74, 0.68))
	elif building_id == "haus_kirche_zwei_boegen":
		var furn := Node3D.new()
		furn.name = "InteriorFurniture"
		root.add_child(furn)
		var fy := 0.52
		for sx in [-1.65, 1.65]:
			var cx := float(sx)
			_add_cyl(furn, "CandleStand", 0.07, 0.16, 1.18, Vector3(cx, fy + 0.59, -1.65), pal["brass"], add_collision, "Kirche · Kerzenständer", "eisen", 10)
			_add_cyl(furn, "Candle", 0.04, 0.04, 0.24, Vector3(cx, fy + 1.30, -1.65), pal["fabric_cream"], false, "Kirche · Kerze", "holz", 8)
			_add_box(furn, "CandleFlame", Vector3(0.06, 0.11, 0.06), Vector3(cx, fy + 1.46, -1.65), pal["ember"], false, "Kirche · Flamme")
		# 4 Kirchenbaenke mit Blickrichtung ZUM Altar (-Z, yaw=0.0!), solider Kollision & [E] Hinsetzen!
		_add_church_pew(furn, root, "ChurchPew_L0", Vector3(-1.68, fy, 0.45), 0.0, pal, add_collision, "Kirchenbank")
		_add_church_pew(furn, root, "ChurchPew_L1", Vector3(-1.68, fy, 1.62), 0.0, pal, add_collision, "Kirchenbank")
		_add_church_pew(furn, root, "ChurchPew_R0", Vector3(1.68, fy, 0.45), 0.0, pal, add_collision, "Kirchenbank")
		_add_church_pew(furn, root, "ChurchPew_R1", Vector3(1.68, fy, 1.62), 0.0, pal, add_collision, "Kirchenbank")


static func populate_modular_interior(building_id: String, root: Node3D, add_collision: bool, style: Dictionary = {}) -> void:
	if root == null or root.get_node_or_null("InteriorFurniture") != null:
		return
	var pal := _get_palette(style)
	if building_id in ["fachwerk_haus", "blockhaus_wald", "wuesten_karawanserei"]:
		var furn := Node3D.new()
		furn.name = "InteriorFurniture"
		root.add_child(furn)
		var fy := 0.55
		var lbl_p := str(ModularBuildingSystem.BUILDING_SHORT_NAMES.get(building_id, building_id))
		var b_key := "fabric_sand" if building_id == "wuesten_karawanserei" else "fabric_blue"
		var b_hi := "fabric_sand" if building_id == "wuesten_karawanserei" else "fabric_red"
		# Tuer bei (-1.0, 0.55, 2.0) -> Durchgang x in [-1.70, -0.30], z in [0.40, 2.0] bleibt frei!
		_add_bunk_bed(furn, root, "WoodenBunkBed", Vector3(0.82, fy, -1.18), -90.0, pal, add_collision, lbl_p, b_key, b_hi, Vector2(0.92, 0.94))
		_add_bunk_bed(furn, root, "WoodenBunkBed_2", Vector3(-1.22, fy, -0.82), 0.0, pal, add_collision, lbl_p, b_key, b_hi, Vector2(0.90, 0.88))
		_add_table(furn, "Table", Vector3(1.04, fy, 0.94), Vector2(0.84, 0.60), 0.75, pal, add_collision, lbl_p + " · Tisch", true)
		_add_chair(furn, "Chair", Vector3(0.36, fy, 0.94), 90.0, pal, add_collision, lbl_p + " · Stuhl", root)
		_add_shelf(furn, "Shelf", Vector3(1.52, fy, 0.02), -90.0, 0.92, 1.70, pal, add_collision, lbl_p + " · Holzschrank", root)
		_add_box(furn, "Rug", Vector3(1.55, 0.025, 1.25), Vector3(0.0, fy + 0.013, 0.0), pal["fabric_red" if building_id != "wuesten_karawanserei" else "fabric_sand"], false, lbl_p + " · Teppich")
		if building_id == "blockhaus_wald":
			for li in 3:
				_add_cyl(furn, "Firewood_%d" % li, 0.11, 0.11, 0.64, Vector3(-1.45, fy + 0.11 + float(li) * 0.19, 0.30), pal["oak"], li == 0 and add_collision, lbl_p + " · Brennholz", "holz", 8)
		elif building_id == "wuesten_karawanserei":
			_add_cyl(furn, "Amphora_0", 0.12, 0.18, 0.56, Vector3(0.05, fy + 0.28, -1.48), pal["clay"], add_collision, lbl_p + " · Amphore", "stein", 10)
			_add_cyl(furn, "Amphora_1", 0.09, 0.14, 0.44, Vector3(-0.35, fy + 0.22, -1.45), pal["clay"], add_collision, lbl_p + " · Amphore", "stein", 10)
		_add_lamp(furn, Vector3(0.0, 2.85, 0.0), Color(1.0, 0.78, 0.44), 1.6, 7.5)
	elif building_id == "bauernhof_scheune":
		var furn := Node3D.new()
		furn.name = "InteriorFurniture"
		root.add_child(furn)
		var fy := 0.55
		# Wohnhaus-Seite: Tuer (-3.0, 0.55, 2.0) -> x in [-3.70, -2.30], z in [0.40, 2.0] frei!
		_add_bunk_bed(furn, root, "WoodenBunkBed", Vector3(-1.18, fy, -1.18), -90.0, pal, add_collision, "Bauernhof & Scheune", "fabric_blue", "fabric_red", Vector2(0.92, 0.94))
		_add_bunk_bed(furn, root, "WoodenBunkBed_2", Vector3(-3.22, fy, -0.82), 0.0, pal, add_collision, "Bauernhof & Scheune", "fabric_blue", "fabric_red", Vector2(0.90, 0.88))
		_add_table(furn, "DiningTable", Vector3(-0.96, fy, 0.94), Vector2(0.84, 0.60), 0.76, pal, add_collision, "Bauernhof & Scheune · Esstisch", true)
		_add_chair(furn, "Chair_0", Vector3(-1.64, fy, 0.94), 90.0, pal, add_collision, "Bauernhof & Scheune · Stuhl", root)
		_add_shelf(furn, "Cupboard", Vector3(-0.48, fy, 0.02), -90.0, 0.92, 1.72, pal, add_collision, "Bauernhof & Scheune · Vorratsschrank", root)
		_add_box(furn, "Rug", Vector3(1.50, 0.025, 1.25), Vector3(-2.0, fy + 0.013, 0.0), pal["fabric_red"], false, "Bauernhof & Scheune · Teppich")
		# Scheunen-Seite: Heuballen, Futtertrog, Werkbank
		_add_box(furn, "HayBale_0", Vector3(0.92, 0.56, 0.68), Vector3(4.05, fy + 0.28, -0.35), pal["hay"], add_collision, "Bauernhof & Scheune · Heuballen", "reet", 1, 2)
		_add_box(furn, "HayBale_1", Vector3(0.84, 0.52, 0.64), Vector3(4.05, fy + 0.82, -0.38), pal["hay"], false, "Bauernhof & Scheune · Heuballen", "reet", 1, 2, Vector3(0.0, 12.0, 0.0))
		_add_box(furn, "FeedTrough", Vector3(1.22, 0.44, 0.52), Vector3(2.45, fy + 0.22, -0.55), pal["oak"], add_collision, "Bauernhof & Scheune · Futtertrog", "holzbretter", 2, 2)
		_add_box(furn, "TroughHay", Vector3(1.06, 0.14, 0.36), Vector3(2.45, fy + 0.42, -0.55), pal["hay"], false, "Bauernhof & Scheune · Heu")
		_add_table(furn, "FarmWorkbench", Vector3(1.55, fy, -0.35), Vector2(0.86, 0.58), 0.84, pal, add_collision, "Bauernhof & Scheune · Werkbank", false)
		_add_lamp(furn, Vector3(-2.0, 2.85, 0.0), Color(1.0, 0.78, 0.44), 1.6, 8.0)
	elif building_id == "metzger":
		var furn := Node3D.new()
		furn.name = "InteriorFurniture"
		root.add_child(furn)
		var fy := 0.55
		# Vordach (rot-weiss gestreift) + Haengeschild aussen
		for si in 5:
			var sc: Material = pal["fabric_red"] if (si % 2 == 0) else pal["fabric_cream"]
			_add_box(furn, "ButcherAwning_%d" % si, Vector3(0.76, 0.08, 0.96), Vector3(-1.52 + float(si) * 0.76, 2.75, 2.48), sc, false, "Metzger · Markise", "holzbretter", 2, 1, Vector3(18.0, 0.0, 0.0))
		_add_box(furn, "ButcherSignArm", Vector3(0.08, 0.08, 0.72), Vector3(-0.05, 2.62, 2.38), pal["iron"], false, "Metzger · Schild")
		_add_box(furn, "ButcherSign", Vector3(0.08, 0.48, 0.62), Vector3(-0.05, 2.32, 2.52), pal["oak"], false, "Metzger · Zunftschild")
		_add_box(furn, "ButcherSignBadge", Vector3(0.11, 0.24, 0.34), Vector3(-0.05, 2.32, 2.52), pal["fabric_red"], false, "Metzger · Zunftschild")
		# Innenraum (Tuer (-1.0, 0.55, 2.0) bleibt frei!)
		_add_box(furn, "ButcherBlock", Vector3(0.68, 0.86, 0.68), Vector3(0.30, fy + 0.43, -0.35), pal["oak"], add_collision, "Metzger · Hackblock", "holz", 3, 3)
		_add_box(furn, "BlockTop", Vector3(0.72, 0.12, 0.72), Vector3(0.30, fy + 0.86, -0.35), pal["wood"], false, "Metzger · Hackblock")
		_add_box(furn, "CleaverBlade", Vector3(0.26, 0.02, 0.12), Vector3(0.14, fy + 0.93, -0.22), pal["iron"], false, "Metzger · Hackmesser", "eisen")
		_add_box(furn, "CleaverHandle", Vector3(0.14, 0.032, 0.036), Vector3(-0.02, fy + 0.932, -0.20), pal["oak"], false, "Metzger · Hackmesser")
		# Echtes 3D-Steak mit Marmorierung, Fettrand & Markknochen auf dem Hackblock
		_add_butcher_steak(furn, "BlockMeat", Vector3(0.42, fy + 0.92, -0.42), 24.0, 1.05)
		_add_box(furn, "ButcherCounter", Vector3(1.55, 0.92, 0.62), Vector3(0.75, fy + 0.46, 1.05), pal["wood"], add_collision, "Metzger · Verkaufstresen", "holzbretter", 2, 3)
		_add_box(furn, "CounterBoard", Vector3(0.64, 0.04, 0.40), Vector3(0.46, fy + 0.94, 1.05), pal["oak"], false, "Metzger · Schneidebrett")
		# Frische 3D-Auslage auf dem Verkaufstresen: 2 marmorierte Steaks, 1 Schinkenkeule & Wurstkette!
		_add_butcher_steak(furn, "CounterMeat_0", Vector3(0.34, fy + 0.96, 1.03), -16.0, 0.92)
		_add_butcher_steak(furn, "CounterMeat_0b", Vector3(0.62, fy + 0.96, 1.08), 32.0, 0.85)
		_add_butcher_ham_leg(furn, "CounterMeat_1", Vector3(1.06, fy + 1.01, 1.04), Vector3(0.0, 22.0, 82.0), 0.92, false, false)
		_add_butcher_sausage_links(furn, "CounterSausages", Vector3(1.26, fy + 0.93, 1.16), -18.0, 3)
		# Fleisch-Haengegestell hinten mit echten geraeucherten 3D-Schinkenkeulen & Wuersten
		_add_box(furn, "HangingRackPostL", Vector3(0.10, 1.98, 0.10), Vector3(-1.05, fy + 0.99, -1.55), pal["oak"], add_collision, "Metzger · Fleisch-Hängegestell")
		_add_box(furn, "HangingRackPostR", Vector3(0.10, 1.98, 0.10), Vector3(0.35, fy + 0.99, -1.55), pal["oak"], add_collision, "Metzger · Fleisch-Hängegestell")
		_add_box(furn, "HangingRackBar", Vector3(1.52, 0.09, 0.09), Vector3(-0.35, fy + 1.94, -1.55), pal["oak"], false, "Metzger · Fleisch-Hängegestell")
		var ham_idx := 0
		for hx in [-0.74, -0.35, 0.04]:
			_add_box(furn, "IronHook_%d" % ham_idx, Vector3(0.03, 0.18, 0.03), Vector3(float(hx), fy + 1.84, -1.55), pal["iron"], false, "Metzger · Fleischerhaken")
			_add_butcher_ham_leg(furn, "CuredCut_%d" % ham_idx, Vector3(float(hx), fy + 1.44, -1.55), Vector3(0.0, float(ham_idx) * 28.0 - 20.0, 0.0), 0.98 if ham_idx == 1 else 0.90, true, true)
			ham_idx += 1
		_add_shelf(furn, "ButcherShelf", Vector3(-1.42, fy, -0.75), 90.0, 1.05, 1.65, pal, add_collision, "Metzger · Vorratsschrank", root)
		_add_cyl(furn, "SaltBarrel", 0.28, 0.30, 0.68, Vector3(-1.38, fy + 0.34, 0.08), pal["oak"], add_collision, "Metzger · Pökelfass", "holz", 12)
		_add_bed(furn, Vector3(1.32, fy, -1.20), 0.0, pal, add_collision, "Metzger", "fabric_red", root, "ButcherBed", Vector2(0.74, 0.74))
		_add_lamp(furn, Vector3(0.0, 2.85, 0.0), Color(1.0, 0.76, 0.42), 1.8, 8.0)
		root.set_meta("work_pos_local", Vector3(-0.55, fy, -0.35))
		root.set_meta("work_look_local", Vector3(0.30, fy + 0.90, -0.35))
		root.set_meta("work_action", "butcher")
	elif building_id == "wachturm":
		_build_watchtower_interior(root, add_collision, pal)


static func _build_watchtower_interior(root: Node3D, add_collision: bool, pal: Dictionary) -> void:
	var furn := Node3D.new()
	furn.name = "InteriorFurniture"
	root.add_child(furn)

	# Erdgeschoss-Ausstattung (Durchgang x in [-1.6, -0.4], z in [0.5, 2.0] frei!)
	_add_weapon_rack(furn, "GuardWeaponRack", Vector3(1.45, 0.55, 1.38), -90.0, pal, add_collision, "Stein-Wachturm · Waffenständer")
	_add_table(furn, "GuardDesk", Vector3(-1.42, 0.55, -1.42), Vector2(0.88, 0.62), 0.76, pal, add_collision, "Stein-Wachturm · Wachpult", true)
	_add_bunk_bed(furn, root, "GuardBunkBed", Vector3(1.44, 0.55, -1.36), 0.0, pal, add_collision, "Stein-Wachturm", "fabric_blue", "fabric_blue", Vector2(0.72, 0.72))
	_add_lamp(furn, Vector3(0.0, 3.10, 0.0), Color(1.0, 0.80, 0.48), 1.9, 9.0)
	_add_lamp(furn, Vector3(0.0, 6.20, 0.0), Color(1.0, 0.80, 0.48), 1.6, 8.5)

	# Begehbare 3-fach-Wendeltreppe (y = 0.55 -> 9.55, 48 Stufen, 16 Stufen/Umdrehung, 3.00 m Kopffreiheit/Umdrehung)
	var stair := Node3D.new()
	stair.name = "TowerSpiralStair"
	furn.add_child(stair)
	_add_cyl(stair, "SpiralSpindle", 0.22, 0.24, 10.1, Vector3(0.0, 5.55, 0.0), pal["oak"], add_collision, "Stein-Wachturm · Treppenspindel", "holz", 12)

	var steps_n := 48
	var steps_per_turn := 16
	var total_rise := 9.0
	var rise := total_rise / float(steps_n)
	var da := TAU / float(steps_per_turn)
	var r_mid := 1.00
	var tread_w := 1.44
	var arc_len := r_mid * da
	var seg_len := sqrt(arc_len * arc_len + rise * rise)
	var a0 := 1.60 # Startet direkt vor der Turmtuer (-1.0, +2.0) -> (0.0, +1.0) und windet sich gegen den Uhrzeigersinn nach oben!

	for i in steps_n:
		var a_i := a0 - float(i) * da
		var y_i := 0.55 + (float(i) + 0.5) * rise
		var ca := cos(a_i)
		var sa := sin(a_i)
		var r_dir := Vector3(ca, 0.0, sa)
		var t_dir := Vector3(sa, 0.0, -ca)
		var step_pos := Vector3(ca * r_mid, y_i, sa * r_mid)

		# Optische Eichenstufe (ohne eigenen Stufen-Collider, damit CharacterBody3D nicht an Setzstufen haengen bleibt)
		var tread := MeshInstance3D.new()
		tread.name = "Step_%02d" % i
		var tm := BoxMesh.new()
		tm.size = Vector3(tread_w, 0.11, 0.44)
		tread.mesh = tm
		tread.position = step_pos
		tread.rotation.y = -a_i
		tread.material_override = pal["wood"]
		tread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tread.lod_bias = 4.0
		tread.visibility_range_end = 0.0
		tread.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		stair.add_child(tread)

		# Aeussere Gelaenderstuetze alle 4 Stufen
		if i % 4 == 0:
			var post_p := Vector3(ca * (r_mid + 0.64), y_i + 0.48, sa * (r_mid + 0.64))
			_add_box(stair, "RailPost_%02d" % i, Vector3(0.07, 0.96, 0.07), post_p, pal["oak"], false, "Stein-Wachturm · Geländer")

		if add_collision:
			# Exakte geneigte Rampen-Basis (b_x = radial aussen, b_y = Rampennormale, b_z = rueckwaerts bergab -> -Z bergauf!)
			var n_dir := (t_dir * (-rise) + Vector3.UP * arc_len).normalized()
			var b_x := r_dir.normalized()
			var b_y := n_dir
			var b_z := b_x.cross(b_y).normalized()
			var r_sb := StaticBody3D.new()
			r_sb.name = "StepRamp_%02d" % i
			r_sb.collision_layer = 1
			r_sb.set_meta("village_structure", true)
			r_sb.set_meta("structure_label", "Stein-Wachturm · Wendeltreppe")
			ModularBuildingSystem.make_breakable_part(tread, r_sb, "Stein-Wachturm · Wendeltreppe", 4, "holzbretter", 2)
			var r_cs := CollisionShape3D.new()
			var r_bx := BoxShape3D.new()
			r_bx.size = Vector3(tread_w, 0.14, seg_len * 1.25)
			r_cs.shape = r_bx
			r_sb.transform = Transform3D(Basis(b_x, b_y, b_z), step_pos - b_y * 0.02)
			r_sb.add_child(r_cs)
			stair.add_child(r_sb)

	# Auskragende 5.2x5.2 m Aussichtsplattform bei y = 9.55 rund um die offene 2.9x2.9 m Treppenoeffnung
	var deck := Node3D.new()
	deck.name = "LookoutDeck"
	furn.add_child(deck)
	var dy := 9.55
	var d_lbl := "Stein-Wachturm · Aussichtsplattform"
	# 4 Umlauf-Platten (Oberkante exakt y = 9.55, Dicke 0.24 -> Mitte y = 9.43)
	_add_box(deck, "DeckSouth", Vector3(5.20, 0.24, 1.15), Vector3(0.0, dy - 0.12, 2.025), pal["wood"], add_collision, d_lbl, "holzbretter", 4, 4)
	_add_box(deck, "DeckNorth", Vector3(5.20, 0.24, 1.15), Vector3(0.0, dy - 0.12, -2.025), pal["wood"], add_collision, d_lbl, "holzbretter", 4, 4)
	_add_box(deck, "DeckWest", Vector3(1.15, 0.24, 2.90), Vector3(-2.025, dy - 0.12, 0.0), pal["wood"], add_collision, d_lbl, "holzbretter", 4, 4)
	_add_box(deck, "DeckEast", Vector3(1.15, 0.24, 2.90), Vector3(2.025, dy - 0.12, 0.0), pal["wood"], add_collision, d_lbl, "holzbretter", 4, 4)
	# Ausstiegs-Podest verbindet Stufe 47 direkt buendig mit DeckSouth / DeckEast!
	_add_box(deck, "ArrivalLanding", Vector3(1.70, 0.24, 1.25), Vector3(0.70, dy - 0.12, 0.825), pal["wood"], add_collision, d_lbl, "holzbretter", 3, 2)

	# 8 Eichen-Stuetzkonsolen unter dem Ueberhang
	for side_s in [-1.0, 1.0]:
		for off_v in [-1.1, 1.1]:
			_add_box(deck, "CorbelNS", Vector3(0.22, 0.62, 0.56), Vector3(float(off_v), dy - 0.48, float(side_s) * 2.22), pal["oak"], false, d_lbl, "holz")
			_add_box(deck, "CorbelEW", Vector3(0.56, 0.62, 0.22), Vector3(float(side_s) * 2.22, dy - 0.48, float(off_v)), pal["oak"], false, d_lbl, "holz")

	# Inneres Absturzgelaender um das Treppenloch (West, Nord, Ost-Nord, Sued-West; Ausstieg vorn-rechts bleibt offen!)
	_add_box(deck, "InnerRailW", Vector3(0.10, 0.96, 2.90), Vector3(-1.42, dy + 0.48, 0.0), pal["oak"], add_collision, "Stein-Wachturm · Treppengeländer", "holz")
	_add_box(deck, "InnerRailN", Vector3(2.90, 0.96, 0.10), Vector3(0.0, dy + 0.48, -1.42), pal["oak"], add_collision, "Stein-Wachturm · Treppengeländer", "holz")
	_add_box(deck, "InnerRailEN", Vector3(0.10, 0.96, 1.62), Vector3(1.42, dy + 0.48, -0.61), pal["oak"], add_collision, "Stein-Wachturm · Treppengeländer", "holz")
	_add_box(deck, "InnerRailSW", Vector3(1.30, 0.96, 0.10), Vector3(-0.80, dy + 0.48, 1.42), pal["oak"], add_collision, "Stein-Wachturm · Treppengeländer", "holz")

	# Aeussere Steinbrueüstung mit Zinnen (freie 360-Grad-Rundumsicht ab y = dy + 0.98!)
	var p_lbl := "Stein-Wachturm · Zinnenbrüstung"
	_add_box(deck, "ParapetS", Vector3(5.20, 0.98, 0.24), Vector3(0.0, dy + 0.49, 2.48), pal["stone"], add_collision, p_lbl, "stein", 4, 3)
	_add_box(deck, "ParapetN", Vector3(5.20, 0.98, 0.24), Vector3(0.0, dy + 0.49, -2.48), pal["stone"], add_collision, p_lbl, "stein", 4, 3)
	_add_box(deck, "ParapetW", Vector3(0.24, 0.98, 4.72), Vector3(-2.48, dy + 0.49, 0.0), pal["stone"], add_collision, p_lbl, "stein", 4, 3)
	_add_box(deck, "ParapetE", Vector3(0.24, 0.98, 4.72), Vector3(2.48, dy + 0.49, 0.0), pal["stone"], add_collision, p_lbl, "stein", 4, 3)
	for m_pos in [
		Vector3(-2.34, dy + 1.16, 2.48), Vector3(0.0, dy + 1.16, 2.48), Vector3(2.34, dy + 1.16, 2.48),
		Vector3(-2.34, dy + 1.16, -2.48), Vector3(0.0, dy + 1.16, -2.48), Vector3(2.34, dy + 1.16, -2.48),
		Vector3(-2.48, dy + 1.16, 0.0), Vector3(2.48, dy + 1.16, 0.0),
	]:
		var sz_m := Vector3(0.62, 0.36, 0.28) if absf(m_pos.z) > 2.0 else Vector3(0.28, 0.36, 0.62)
		_add_box(deck, "Merlon", sz_m, m_pos, pal["stone"], false, p_lbl, "stein")

	_add_lamp(deck, Vector3(0.0, 12.10, 0.0), Color(1.0, 0.80, 0.44), 2.4, 14.0)

	# Wachposten-Metadaten auf der Aussichtsplattform
	root.set_meta("work_pos_local", Vector3(-1.85, dy, 1.85))
	root.set_meta("work_look_local", Vector3(0.0, dy, 12.0))
	root.set_meta("work_action", "guard")
	root.set_meta("guard_waypoints_local", [
		Vector3(-1.85, dy, 1.85),
		Vector3(1.85, dy, 1.85),
		Vector3(1.85, dy, -1.85),
		Vector3(-1.85, dy, -1.85),
	])
	HollowMaterials.harden_node_materials(furn, true)



static func attach_modular_door_and_ramp(building_id: String, root: Node3D, add_collision: bool, style: Dictionary = {}) -> void:
	if root == null or root.has_meta("building_door"):
		return
	var cfg := {}
	match building_id:
		"wachturm":
			cfg = {"dx": -1.0, "dz": 2.02, "fy": 0.55, "label": "Turmtür"}
		"metzger":
			cfg = {"dx": -1.0, "dz": 2.02, "fy": 0.55, "label": "Metzgertür"}
		"fachwerk_haus", "blockhaus_wald", "wuesten_karawanserei":
			cfg = {"dx": -1.0, "dz": 2.02, "fy": 0.55, "label": "Haustür"}
		"bauernhof_scheune":
			cfg = {"dx": -3.0, "dz": 2.02, "fy": 0.55, "label": "Haustür"}
		"windmuehle":
			cfg = {"dx": 0.0, "dz": 1.02, "fy": 0.55, "label": "Mühlentür"}
		_:
			return

	var dx := float(cfg["dx"])
	var dz := float(cfg["dz"])
	var fy := float(cfg["fy"])
	var d_label := str(cfg["label"])

	var door := BuildingDoor.new()
	door.name = "BuildingDoor"
	door.setup(d_label, 1.12, 2.15, false, 98.0, style)
	door.position = Vector3(dx, fy, dz)
	root.add_child(door)
	HollowMaterials.harden_node_materials(door, true)
	root.set_meta("building_door", door)
	root.set_meta("door_front_local", Vector3(dx, 0.0, dz + 1.85))

	# Glatte Einstiegs-Rampe vom Boden (y=0.0) buendig auf Bodenhöhe (y=fy)
	var pal := _get_palette(style)
	var r_run := 1.45
	var r_w := 1.32
	var r_len := sqrt(r_run * r_run + fy * fy)
	var r_ang := atan2(fy, r_run)
	var ramp := MeshInstance3D.new()
	ramp.name = "EntryRampMesh"
	var bm := BoxMesh.new()
	bm.size = Vector3(r_w, 0.14, r_len)
	ramp.mesh = bm
	ramp.material_override = pal["stone"]
	ramp.lod_bias = 4.0
	ramp.visibility_range_end = 0.0
	ramp.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	var mid_z := dz + r_run * 0.5
	var mid_y := fy * 0.5 - 0.06
	ramp.position = Vector3(dx, mid_y, mid_z)
	ramp.rotation.x = r_ang
	root.add_child(ramp)
	if add_collision:
		var r_sb := StaticBody3D.new()
		r_sb.name = "EntryRampCol"
		r_sb.collision_layer = 1
		r_sb.set_meta("village_structure", true)
		r_sb.set_meta("structure_label", d_label + " · Rampe")
		ModularBuildingSystem.make_breakable_part(ramp, r_sb, d_label + " · Rampe", 3, "stein", 2)
		var r_cs := CollisionShape3D.new()
		var r_bx := BoxShape3D.new()
		r_bx.size = bm.size
		r_cs.shape = r_bx
		r_sb.add_child(r_cs)
		ramp.add_child(r_sb)
