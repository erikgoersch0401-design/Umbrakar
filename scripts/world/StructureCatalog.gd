class_name StructureCatalog
extends RefCounted

## Zentraler Katalog fuer alle 12 Gebaeude- & Struktur-GLBs (v0.27.0).
## Quelle: Umbrakar/3D-Assets/06_Strukturen_Minen_Tresor & 07_Dorf_Haeuser.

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
	},
	"iglu_begehbar": {
		"path": "res://assets/models/structures/iglu_begehbar.glb",
		"label": "Begehbares Iglu",
		"category": "cold_shelter",
		"size": Vector3(5.90, 3.25, 7.30),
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
static var _trimesh_shape_cache: Dictionary = {} # Mesh RID -> ConcavePolygonShape3D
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


static func instantiate_structure(id: String, add_collision: bool = true) -> Node3D:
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
	_configure_structure_meshes(inst, add_collision)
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


static func _configure_structure_meshes(node: Node, add_collision: bool) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			mi.visibility_range_end = 360.0
			mi.visibility_range_end_margin = 40.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if add_collision:
				var m_key := mi.mesh.get_rid()
				var shape: Shape3D = _trimesh_shape_cache.get(m_key, null)
				if shape == null:
					shape = mi.mesh.create_trimesh_shape()
					if shape != null:
						_trimesh_shape_cache[m_key] = shape
				if shape != null:
					var sb := StaticBody3D.new()
					sb.name = "CachedCollider"
					var cs := CollisionShape3D.new()
					cs.shape = shape
					sb.add_child(cs)
					mi.add_child(sb)
	for ch in node.get_children():
		_configure_structure_meshes(ch, add_collision)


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
		"base_y": min_y + 0.08 if slope_diff > 1.2 else avg_y - 0.12,
		"min_y": min_y,
		"max_y": max_y,
		"slope_diff": slope_diff,
	}
