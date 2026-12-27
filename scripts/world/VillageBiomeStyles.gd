class_name VillageBiomeStyles
extends RefCounted

## Optische Biom-Paletten fuer biomeigene Doerfer (v0.28.0).
## Jedes Oberflaechen-Biom erhaelt eine stimmige Farb-/Material- & Lichtsignatur,
## sodass Doerfer in Ascheforst, Glimmer-Hain, Futuro-Sektor, Frosttundra usw.
## sofort visuell zum jeweiligen Biom passen.

const STYLES := {
	TerrainGenerator.BIOME_PLAINS: {
		"key": "wiesen",
		"label": "Wiesendorf",
		"plaza_color": Color(0.35, 0.32, 0.27),
		"foundation_color": Color(0.29, 0.28, 0.26),
		"wall_tint": Color(1.0, 1.0, 1.0),
		"light_color": Color(1.0, 0.78, 0.42),
		"accent_emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"hut_wood": Color(0.38, 0.27, 0.17),
		"hut_roof": Color(0.22, 0.31, 0.40),
	},
	TerrainGenerator.BIOME_BEECH_FOREST: {
		"key": "buchenwald",
		"label": "Buchenhain-Dorf",
		"plaza_color": Color(0.36, 0.30, 0.22),
		"foundation_color": Color(0.31, 0.27, 0.21),
		"wall_tint": Color(1.0, 0.94, 0.84),
		"light_color": Color(1.0, 0.72, 0.32),
		"accent_emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"hut_wood": Color(0.45, 0.29, 0.16),
		"hut_roof": Color(0.42, 0.24, 0.14),
	},
	TerrainGenerator.BIOME_FOREST: {
		"key": "fichtenwald",
		"label": "Fichtenwald-Dorf",
		"plaza_color": Color(0.28, 0.27, 0.25),
		"foundation_color": Color(0.24, 0.25, 0.26),
		"wall_tint": Color(0.84, 0.86, 0.88),
		"light_color": Color(1.0, 0.70, 0.34),
		"accent_emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"hut_wood": Color(0.28, 0.20, 0.14),
		"hut_roof": Color(0.18, 0.24, 0.28),
	},
	TerrainGenerator.BIOME_DWARF_FOREST: {
		"key": "zwergenwald",
		"label": "Zwergenwald-Siedlung",
		"plaza_color": Color(0.27, 0.30, 0.25),
		"foundation_color": Color(0.22, 0.25, 0.21),
		"wall_tint": Color(0.88, 0.84, 0.74),
		"light_color": Color(1.0, 0.62, 0.24),
		"accent_emission": Color(0.35, 0.22, 0.05),
		"emission_energy": 0.15,
		"hut_wood": Color(0.30, 0.23, 0.15),
		"hut_roof": Color(0.20, 0.30, 0.22),
	},
	TerrainGenerator.BIOME_SHORE: {
		"key": "naturstrand",
		"label": "Kuestendorf",
		"plaza_color": Color(0.56, 0.50, 0.38),
		"foundation_color": Color(0.46, 0.42, 0.34),
		"wall_tint": Color(1.0, 0.97, 0.90),
		"light_color": Color(1.0, 0.82, 0.52),
		"accent_emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"hut_wood": Color(0.48, 0.39, 0.28),
		"hut_roof": Color(0.22, 0.38, 0.46),
	},
	TerrainGenerator.BIOME_OCEAN: {
		"key": "meer",
		"label": "Fischerhafen",
		"plaza_color": Color(0.42, 0.38, 0.30),
		"foundation_color": Color(0.30, 0.29, 0.27),
		"wall_tint": Color(0.96, 0.96, 0.92),
		"light_color": Color(1.0, 0.80, 0.48),
		"accent_emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"hut_wood": Color(0.39, 0.31, 0.22),
		"hut_roof": Color(0.16, 0.30, 0.42),
	},
	TerrainGenerator.BIOME_CRYSTAL_SHORE: {
		"key": "glimmerstrand",
		"label": "Glimmerstrand-Dorf",
		"plaza_color": Color(0.58, 0.66, 0.72),
		"foundation_color": Color(0.42, 0.52, 0.60),
		"wall_tint": Color(0.86, 0.98, 1.0),
		"light_color": Color(0.38, 0.88, 1.0),
		"accent_emission": Color(0.12, 0.58, 0.78),
		"emission_energy": 0.38,
		"hut_wood": Color(0.46, 0.54, 0.60),
		"hut_roof": Color(0.18, 0.50, 0.66),
	},
	TerrainGenerator.BIOME_GLIMMER: {
		"key": "glimmer",
		"label": "Glimmer-Hain-Siedlung",
		"plaza_color": Color(0.32, 0.44, 0.54),
		"foundation_color": Color(0.24, 0.34, 0.44),
		"wall_tint": Color(0.76, 0.96, 1.0),
		"light_color": Color(0.32, 0.86, 1.0),
		"accent_emission": Color(0.14, 0.66, 0.92),
		"emission_energy": 0.48,
		"hut_wood": Color(0.30, 0.42, 0.52),
		"hut_roof": Color(0.14, 0.46, 0.68),
	},
	TerrainGenerator.BIOME_FUTURO: {
		"key": "futuro",
		"label": "Futuro-Außenposten",
		"plaza_color": Color(0.14, 0.17, 0.22),
		"foundation_color": Color(0.10, 0.13, 0.18),
		"wall_tint": Color(0.62, 0.74, 0.86),
		"light_color": Color(0.24, 0.82, 1.0),
		"accent_emission": Color(0.08, 0.52, 0.92),
		"emission_energy": 0.55,
		"hut_wood": Color(0.18, 0.22, 0.28),
		"hut_roof": Color(0.08, 0.26, 0.40),
	},
	TerrainGenerator.BIOME_ASH_FOREST: {
		"key": "ascheforst",
		"label": "Ascheforst-Lager",
		"plaza_color": Color(0.18, 0.16, 0.15),
		"foundation_color": Color(0.13, 0.12, 0.12),
		"wall_tint": Color(0.56, 0.50, 0.48),
		"roof_tint": Color(0.32, 0.24, 0.22),
		"light_color": Color(1.0, 0.42, 0.14),
		"accent_emission": Color(0.62, 0.18, 0.04),
		"emission_energy": 0.30,
		"hut_wood": Color(0.24, 0.19, 0.17),
		"hut_roof": Color(0.26, 0.19, 0.17),
		"use_thatch": false,
	},
	TerrainGenerator.BIOME_ASH_BORDER: {
		"key": "aschensaum",
		"label": "Aschensaum-Wacht",
		"plaza_color": Color(0.24, 0.21, 0.19),
		"foundation_color": Color(0.19, 0.17, 0.16),
		"wall_tint": Color(0.70, 0.62, 0.56),
		"roof_tint": Color(0.42, 0.30, 0.24),
		"light_color": Color(1.0, 0.52, 0.20),
		"accent_emission": Color(0.42, 0.16, 0.05),
		"emission_energy": 0.18,
		"hut_wood": Color(0.30, 0.22, 0.18),
		"hut_roof": Color(0.34, 0.23, 0.19),
		"use_thatch": false,
	},
	TerrainGenerator.BIOME_FROST_TUNDRA: {
		"key": "frosttundra",
		"label": "Frosttundra-Siedlung",
		"plaza_color": Color(0.58, 0.64, 0.70),
		"foundation_color": Color(0.42, 0.48, 0.55),
		"wall_tint": Color(0.86, 0.92, 1.0),
		"light_color": Color(1.0, 0.66, 0.32),
		"accent_emission": Color(0.14, 0.28, 0.44),
		"emission_energy": 0.12,
		"hut_wood": Color(0.36, 0.38, 0.42),
		"hut_roof": Color(0.68, 0.76, 0.84),
	},
	TerrainGenerator.BIOME_ALPINE_MEADOW: {
		"key": "bergwiese",
		"label": "Bergwiesen-Alm",
		"plaza_color": Color(0.36, 0.35, 0.32),
		"foundation_color": Color(0.30, 0.30, 0.29),
		"wall_tint": Color(0.95, 0.95, 0.92),
		"light_color": Color(1.0, 0.78, 0.42),
		"accent_emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"hut_wood": Color(0.40, 0.30, 0.20),
		"hut_roof": Color(0.26, 0.28, 0.31),
	},
	TerrainGenerator.BIOME_MOUNTAIN: {
		"key": "gebirge",
		"label": "Bergfeste",
		"plaza_color": Color(0.30, 0.31, 0.33),
		"foundation_color": Color(0.24, 0.25, 0.27),
		"wall_tint": Color(0.80, 0.83, 0.88),
		"light_color": Color(1.0, 0.70, 0.36),
		"accent_emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"hut_wood": Color(0.28, 0.25, 0.23),
		"hut_roof": Color(0.20, 0.23, 0.27),
	},
	TerrainGenerator.BIOME_SAND_MOUNTAIN: {
		"key": "sandgebirge",
		"label": "Sandstein-Oase",
		"plaza_color": Color(0.60, 0.48, 0.32),
		"foundation_color": Color(0.58, 0.44, 0.28),
		"wall_tint": Color(1.0, 0.88, 0.68),
		"roof_tint": Color(0.88, 0.60, 0.36),
		"light_color": Color(1.0, 0.74, 0.34),
		"accent_emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"hut_wood": Color(0.62, 0.46, 0.28),
		"hut_roof": Color(0.74, 0.54, 0.34),
		"use_sandstone": true,
		"use_thatch": true,
	},
	TerrainGenerator.BIOME_STEPPE: {
		"key": "steppe",
		"label": "Steppen-Dorf",
		"plaza_color": Color(0.52, 0.42, 0.28),
		"foundation_color": Color(0.50, 0.39, 0.25),
		"wall_tint": Color(0.98, 0.89, 0.72),
		"roof_tint": Color(0.82, 0.58, 0.36),
		"light_color": Color(1.0, 0.76, 0.36),
		"accent_emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
		"hut_wood": Color(0.54, 0.40, 0.24),
		"hut_roof": Color(0.66, 0.48, 0.29),
		"use_sandstone": true,
		"use_thatch": true,
	},
}


static func get_style(biome_id: int) -> Dictionary:
	return STYLES.get(biome_id, STYLES[TerrainGenerator.BIOME_PLAINS])


static func get_all_village_biomes() -> Array[int]:
	var out: Array[int] = []
	for k in STYLES.keys():
		if int(k) != TerrainGenerator.BIOME_OCEAN:
			out.append(int(k))
	return out


static func find_biome_by_key(key: String) -> int:
	var k := key.strip_edges().to_lower()
	for bid in STYLES.keys():
		var st: Dictionary = STYLES[bid]
		var sk: String = str(st.get("key", ""))
		if sk == k or sk.begins_with(k) or k.begins_with(sk):
			return int(bid)
	return -1


static var _tinted_mat_cache: Dictionary = {}


static func apply_tint_recursive(node: Node, style: Dictionary) -> void:
	var wall_tint: Color = style.get("wall_tint", Color.WHITE)
	var has_roof_tint := style.has("roof_tint")
	var roof_tint: Color = style.get("roof_tint", wall_tint)
	var em_col: Color = style.get("accent_emission", Color.BLACK)
	var em_en: float = float(style.get("emission_energy", 0.0))
	var light_col: Color = style.get("light_color", Color(1.0, 0.78, 0.42))
	var is_default := wall_tint.is_equal_approx(Color.WHITE) and em_en <= 0.01 and not has_roof_tint
	var style_key := str(style.get("key", "default"))

	if node is OmniLight3D:
		(node as OmniLight3D).light_color = light_col
	elif node is MeshInstance3D:
		if is_default:
			HollowMaterials.harden_node_materials(node, false)
		else:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var sc := mi.mesh.get_surface_count()
				for s in sc:
					var base_mat := mi.get_active_material(s)
					if base_mat is StandardMaterial3D:
						var sm_base := base_mat as StandardMaterial3D
						var tex_path := ""
						if sm_base.albedo_texture != null:
							tex_path = sm_base.albedo_texture.resource_path.to_lower()
						var mat_name := sm_base.resource_name.to_lower()
						var is_canvas := has_roof_tint and (
							tex_path.contains("canvas_umbrakar")
							or mat_name.contains("canvas_umbrakar")
						)
						var is_roof_or_canvas := has_roof_tint and (
							is_canvas
							or tex_path.contains("roof_slate")
							or mat_name.contains("roof_slate")
						)
						var cache_key := "%d_%s_%d_%d" % [base_mat.get_rid().get_id(), style_key, 1 if is_roof_or_canvas else 0, 1 if is_canvas else 0]
						var tinted: StandardMaterial3D = _tinted_mat_cache.get(cache_key, null) as StandardMaterial3D
						if tinted == null:
							tinted = sm_base.duplicate() as StandardMaterial3D
							if is_roof_or_canvas:
								if bool(style.get("use_thatch", false)):
									if ResourceLoader.exists("res://assets/models/buildings/haus_bauer_roof_thatch_diff.jpg"):
										tinted.albedo_texture = HollowMaterials.ensure_texture_mipmaps(ResourceLoader.load("res://assets/models/buildings/haus_bauer_roof_thatch_diff.jpg") as Texture2D)
									if ResourceLoader.exists("res://assets/models/buildings/haus_bauer_roof_thatch_nor.jpg"):
										tinted.normal_enabled = true
										tinted.normal_texture = HollowMaterials.ensure_texture_mipmaps(ResourceLoader.load("res://assets/models/buildings/haus_bauer_roof_thatch_nor.jpg") as Texture2D)
									if ResourceLoader.exists("res://assets/models/buildings/haus_bauer_roof_thatch_rough.png"):
										tinted.roughness_texture = HollowMaterials.ensure_texture_mipmaps(ResourceLoader.load("res://assets/models/buildings/haus_bauer_roof_thatch_rough.png") as Texture2D)
									tinted.albedo_color = Color(0.96, 0.72, 0.44) if is_canvas else Color(0.95, 0.80, 0.58)
									tinted.roughness = 0.90
								else:
									tinted.albedo_color = Color(roof_tint.r, roof_tint.g, roof_tint.b, tinted.albedo_color.a)
									tinted.roughness = maxf(tinted.roughness, 0.86)
							else:
								tinted.albedo_color = tinted.albedo_color * wall_tint
							if em_en > 0.01:
								tinted.emission_enabled = true
								tinted.emission = em_col
								tinted.emission_energy_multiplier = em_en * 0.45
							HollowMaterials.harden_material_sharpness(tinted)
							_tinted_mat_cache[cache_key] = tinted
						mi.set_surface_override_material(s, tinted)
	for ch in node.get_children():
		apply_tint_recursive(ch, style)
