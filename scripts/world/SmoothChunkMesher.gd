class_name SmoothChunkMesher
extends RefCounted

## Smooth Surface Nets Mesher fuer Umbrakar: Hollow (v0.5.0).
## - Organische Berge/Klippen/Hoehlen ohne Block-Look (1-Voxel-Rand fuer nahtlose Chunk-Grenzen)
## - Flaechengewichtete weiche Normalen (keine harten Facetten!)
## - Unterteiltes 8x8-Wasser-Mesh mit echter Wassertiefe in COLOR.r (tuerkis -> tiefblau + Schaumkante)
## - Verteilt 9 Baum-/Buscharten, Bodenbewuchs & 9 Steinarten deterministisch aus dem Seed

const OreCatalogRef := preload("res://scripts/world/OreCatalog.gd")
const CaveTreasureCatalogRef := preload("res://scripts/world/CaveTreasureCatalog.gd")

const CHUNK_SIZE := 16
const WATER_DROP := 0.15

const CORNER_OFFSETS := [
	Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0),
	Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)
]

const CUBE_EDGES := [
	[0, 1], [2, 3], [4, 5], [6, 7],
	[0, 2], [1, 3], [4, 6], [5, 7],
	[0, 4], [1, 5], [2, 6], [3, 7]
]


static func build_smooth_chunk(
	cx: int,
	cz: int,
	generator: TerrainGenerator,
	delta_storage: DeltaStorage,
	build_collision: bool,
	include_underground: bool = true,
	surface_fluid_cols: Dictionary = {},
	lod_level: int = 0
) -> Dictionary:
	var base_wx := cx * CHUNK_SIZE
	var base_wz := cz * CHUNK_SIZE
	var ent_pos := generator.get_hollow_entrance_pos()
	var chunk_cx_w := float(base_wx + 8)
	var chunk_cz_w := float(base_wz + 8)
	var near_hollow_ent := Vector2(chunk_cx_w - ent_pos.x, chunk_cz_w - ent_pos.z).length() < 34.0

	# Nachbar-Deltas frueh laden, damit Chunk-Raender und eff_underground konsistent bleiben
	var delta_cache: Dictionary = {}
	var any_deltas := false
	if delta_storage != null:
		for ndz in range(-1, 2):
			for ndx in range(-1, 2):
				var ncx := cx + ndx
				var ncz := cz + ndz
				if delta_storage.has_chunk_deltas(ncx, ncz):
					delta_cache[Vector2i(ncx, ncz)] = delta_storage.get_chunk_deltas_copy(ncx, ncz)
					any_deltas = true

	var chunk_regions: Array[Dictionary] = generator.get_planned_underground_regions_in_chunk(cx, cz)
	var has_surface_entry := false
	for reg_se in chunk_regions:
		if bool(reg_se.get("surface_entry", false)):
			has_surface_entry = true
			break

	# Schneller Distant-Chunk-LOD (LOD 1 = 2x2 m ab ~96 m, LOD 2 = 4x4 m ab ~176 m) ohne 3D-Voxel-Overhead!
	if lod_level > 0 and not build_collision and not include_underground and not any_deltas and not near_hollow_ent and not has_surface_entry and surface_fluid_cols.is_empty():
		return _build_lod_chunk(cx, cz, generator, delta_storage, lod_level)

	var dim := CHUNK_SIZE + 2
	var heights := PackedFloat32Array()
	heights.resize(dim * dim)
	var min_sy := 256.0
	var max_sy := 0.0
	var col_infos: Array = []
	col_infos.resize(dim * dim)

	var trees_by_species: Dictionary = {} # String -> Array[Transform3D]
	var ground_by_type: Dictionary = {}   # String -> Array[Transform3D]
	var rocks_by_type: Dictionary = {}    # String -> Array[Transform3D] (legacy Hollow cave crystals)
	var rocks_instanced: Dictionary = {}  # shape_key -> Array[Dictionary] (320-rock catalog)
	var tree_colliders: Array[Vector3] = []
	var tree_records: Array[Dictionary] = []
	var bush_records: Array[Dictionary] = []
	var rock_records: Array[Dictionary] = []
	var ground_records: Array[Dictionary] = []
	var prop_crystals: Array[Vector3] = []
	var crystal_records: Array[Dictionary] = []
	var fire_cave_lights: Array[Vector3] = []
	var ore_nodes: Array[Dictionary] = []
	var treasure_nodes: Array[Dictionary] = []
	var unbreakable_nodes: Array[Dictionary] = []

	var eff_underground := include_underground or any_deltas or near_hollow_ent

	# Erst alle Hoehen inkl. 1-Voxel-Rand & persistenter Terraforming-Deltas berechnen (100 % nahtlos!)
	for lz in dim:
		for lx in dim:
			var wx := base_wx + lx - 1
			var wz := base_wz + lz - 1
			var info := generator.get_column_info(wx, wz)
			var sy: float = float(info.get("surface_y_f", float(info["surface_y"])))
			if delta_storage != null:
				sy = clampf(sy + delta_storage.get_height_delta(wx, wz), 12.0, 244.0)
			heights[lz * dim + lx] = sy
			col_infos[lz * dim + lx] = info
			if sy < min_sy:
				min_sy = sy
			if sy > max_sy:
				max_sy = sy

	for lz in dim:
		for lx in dim:
			if lx < 1 or lx > CHUNK_SIZE or lz < 1 or lz > CHUNK_SIZE:
				continue
			var wx := base_wx + lx - 1
			var wz := base_wz + lz - 1
			var info: Dictionary = col_infos[lz * dim + lx]
			var sy: float = heights[lz * dim + lx]
			var h00: float = sy
			var h10: float = heights[lz * dim + (lx + 1)]
			var h01: float = heights[(lz + 1) * dim + lx]
			var h11: float = heights[(lz + 1) * dim + (lx + 1)]
			var sy_center: float = (h00 + h10 + h01 + h11) * 0.25
			var sy_min4: float = minf(minf(h00, h10), minf(h01, h11))
			var sy_max4: float = maxf(maxf(h00, h10), maxf(h01, h11))
			var cell_slope: float = sy_max4 - sy_min4
			var h_px: float = h10
			var h_mx: float = heights[lz * dim + (lx - 1)]
			var h_pz: float = h01
			var h_mz: float = heights[(lz - 1) * dim + lx]
			var local_slope: float = maxf(maxf(absf(sy - h_px), absf(sy - h_mx)), maxf(absf(sy - h_pz), absf(sy - h_mz)))

			var fx := float(lx - 1) + 0.5
			var fz := float(lz - 1) + 0.5
			var fwx := float(wx) + 0.5
			var fwz := float(wz) + 0.5
			var e_dx := fwx - ent_pos.x
			var e_dz := fwz - ent_pos.z
			var near_entrance := (e_dx * e_dx + e_dz * e_dz) < 14.0 * 14.0 or StructureCatalog.is_inside_clear_zone(fwx, fwz)
			var ground_carved := false
			if any_deltas and delta_cache.has(Vector2i(cx, cz)):
				var cd_here: Dictionary = delta_cache[Vector2i(cx, cz)]
				var sy_i := int(floor(sy))
				for dy_chk in [-1, 0, 1]:
					var wy_chk := clampi(sy_i + dy_chk, 0, TerrainGenerator.CHUNK_HEIGHT - 1)
					var li_chk := TerrainGenerator.local_index(lx - 1, wy_chk, lz - 1)
					if cd_here.has(li_chk) and int(cd_here[li_chk]) == BlockRegistry.AIR:
						ground_carved = true
						break
			var solid_here := (not ground_carved) and (true if (not near_hollow_ent and not has_surface_entry) else (generator.sample_density_with_regions(fwx, sy - 0.6, fwz, sy, chunk_regions) >= 0.0))
			var h_hash := WorldSeed.hash_2d(wx, wz, generator.world_seed.tree_seed)
			var r_hash := WorldSeed.hash_2d(wx + 31, wz - 17, generator.world_seed.detail_seed)
			var biome := int(info["biome"])

			# Echte 3D-Baeume & exklusive Biom-Strukturen (streng nach Biom, nicht auf ueberflutetem/zu steilem Boden!)
			if solid_here and not near_entrance and bool(info["has_tree"]) and sy >= float(TerrainGenerator.SEA_LEVEL) + 1.5 and sy <= 112.0 and local_slope <= 1.25:
				var species := _pick_tree_species(biome, sy, h_hash)
				if species == "futuro_pylon":
					var bw_fp := generator.get_biome_weights(fwx, fwz)
					if biome != TerrainGenerator.BIOME_FUTURO or float(bw_fp.get("futuro", 0.0)) < 0.78 or sy > float(TerrainGenerator.SEA_LEVEL) + 20.0 or local_slope > 0.65:
						continue
				var obj_key := DeltaStorage.object_key(Vector3(fwx, float(info["surface_y"]) - 0.55, fwz))
				if delta_storage != null and delta_storage.is_tree_chopped(obj_key):
					continue
				var sc_y := 0.78 + float(h_hash % 42) * 0.014
				var sc_xz := 0.80 + float((h_hash >> 4) % 34) * 0.013
				var yaw := float(h_hash % 360) * (PI / 180.0)
				var tr := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc_xz, sc_y, sc_xz)), Vector3(fx, sy - 0.55, fz))
				_append_tr(trees_by_species, species, tr)
				if species != "bush" and species != "sapling":
					var col_idx := tree_colliders.size()
					tree_colliders.append(Vector3(fx, sy + 1.8, fz))
					var rec_h := 1.25 if (species == "stump" or species == "fallen_log" or species == "root_cluster") else ((3.8 * sc_y) if species == "futuro_pylon" else (4.8 * sc_y))
					tree_records.append({
						"obj_key": obj_key,
						"local_pos": Vector3(fx, sy - 0.55, fz),
						"world_pos": Vector3(fwx, sy - 0.55, fwz),
						"species": species,
						"scale": Vector3(sc_xz, sc_y, sc_xz),
						"height": rec_h,
						"yaw": yaw,
						"species_idx": (trees_by_species[species] as Array).size() - 1,
						"collider_idx": col_idx,
						"chopped": false
					})
				else:
					var b_r := clampf(0.62 * sc_xz, 0.40, 0.95) if species == "bush" else clampf(0.32 * sc_xz, 0.24, 0.55)
					var b_h := clampf(1.25 * sc_y, 0.85, 1.80) if species == "bush" else clampf(2.20 * sc_y, 1.50, 3.00)
					var b_cy := sy + (b_h * 0.42 if species == "bush" else b_h * 0.45)
					bush_records.append({
						"obj_key": obj_key,
						"local_pos": Vector3(fx, sy - 0.55, fz),
						"world_pos": Vector3(fwx, sy, fwz),
						"kind": species,
						"label": str(HollowFoliage.TREE_LABELS.get(species, species)),
						"mmi_group": "tree",
						"inst_idx": (trees_by_species[species] as Array).size() - 1,
						"priority": 4,
						"col_radius": b_r,
						"col_height": b_h,
						"col_center": Vector3(fx, b_cy, fz),
						"picked": false
					})

			# Strand-Kristallsaeulen & Kristallblueten exklusiv am VIP-Kristallstrand
			elif solid_here and not near_entrance and biome == TerrainGenerator.BIOME_CRYSTAL_SHORE and sy >= float(TerrainGenerator.SEA_LEVEL) + 0.1 and sy <= float(TerrainGenerator.SEA_LEVEL) + 2.8:
				if (r_hash % 29) == 0 and absf(sy - h10) <= 1.8 and absf(sy - h01) <= 1.8:
					var cs_key := DeltaStorage.object_key(Vector3(fwx, float(info["surface_y"]) - 0.72, fwz))
					if delta_storage == null or not delta_storage.is_rock_broken(cs_key):
						var cyaw := float(r_hash % 360) * (PI / 180.0)
						var csc := 0.78 + float(r_hash % 35) * 0.016
						var cs_r := clampf(0.45 * csc, 0.32, 0.75)
						var cs_h := clampf(2.40 * csc, 1.60, 3.40)
						_append_tr(trees_by_species, "crystal_spire_shore", Transform3D(Basis(Vector3.UP, cyaw).scaled(Vector3.ONE * csc), Vector3(fx, sy - 0.72, fz)))
						bush_records.append({
							"obj_key": cs_key,
							"local_pos": Vector3(fx, sy - 0.72, fz),
							"world_pos": Vector3(fwx, sy, fwz),
							"kind": "crystal_spire_shore",
							"label": "Strand-Kristall",
							"mmi_group": "tree",
							"inst_idx": (trees_by_species["crystal_spire_shore"] as Array).size() - 1,
							"priority": 2,
							"col_radius": cs_r,
							"col_height": cs_h,
							"col_center": Vector3(fx, sy + cs_h * 0.45, fz),
							"picked": false
						})
				elif (r_hash % 9) == 0:
					var cb_key := DeltaStorage.object_key(Vector3(fwx, float(info["surface_y"]) - 0.14, fwz))
					if delta_storage == null or not delta_storage.is_prop_picked(cb_key):
						var byaw := float(r_hash % 360) * (PI / 180.0)
						var bsc := 0.85 + float(r_hash % 30) * 0.015
						_append_ground_tracked(ground_by_type, ground_records, "crystal_blossom", Transform3D(Basis(Vector3.UP, byaw).scaled(Vector3.ONE * bsc), Vector3(fx, sy - 0.14, fz)), Vector3(fwx, sy, fwz), cb_key)

			# Buesche & Setzlinge nur in natuerlichen Biomen (Cluster-Dichte fuer echtes Unterholz!)
			elif solid_here and not near_entrance and (biome == TerrainGenerator.BIOME_FOREST or biome == TerrainGenerator.BIOME_BEECH_FOREST or biome == TerrainGenerator.BIOME_DWARF_FOREST or biome == TerrainGenerator.BIOME_PLAINS) and sy >= float(TerrainGenerator.SEA_LEVEL + 2) and sy <= 104.0 and (r_hash % 19) == 0:
				var b_max_s := maxf(
					maxf(absf(sy - h_px), absf(sy - h_mx)),
					maxf(absf(sy - h_pz), absf(sy - h_mz))
				)
				if b_max_s <= 1.15:
					var b_sp := "bush" if (r_hash % 3 != 0) else "sapling"
					var bs_key := DeltaStorage.object_key(Vector3(fwx, float(info["surface_y"]) - 0.42, fwz))
					if delta_storage == null or not delta_storage.is_prop_picked(bs_key):
						var bsc := 0.75 + float(r_hash % 42) * 0.016
						var byaw := float(r_hash % 360) * (PI / 180.0)
						var nb_r := clampf(0.62 * bsc, 0.40, 0.95) if b_sp == "bush" else clampf(0.32 * bsc, 0.24, 0.55)
						var nb_h := clampf(1.25 * bsc, 0.85, 1.80) if b_sp == "bush" else clampf(2.20 * bsc, 1.50, 3.00)
						var nb_cy := sy + (nb_h * 0.42 if b_sp == "bush" else nb_h * 0.45)
						_append_tr(trees_by_species, b_sp, Transform3D(Basis(Vector3.UP, byaw).scaled(Vector3.ONE * bsc), Vector3(fx, sy - 0.42, fz)))
						bush_records.append({
							"obj_key": bs_key,
							"local_pos": Vector3(fx, sy - 0.42, fz),
							"world_pos": Vector3(fwx, sy, fwz),
							"kind": b_sp,
							"label": str(HollowFoliage.TREE_LABELS.get(b_sp, b_sp)),
							"mmi_group": "tree",
							"inst_idx": (trees_by_species[b_sp] as Array).size() - 1,
							"priority": 4,
							"col_radius": nb_r,
							"col_height": nb_h,
							"col_center": Vector3(fx, nb_cy, fz),
							"picked": false
						})

			# Schilf, Kiesel & Treibholz dichter am flachen Natur-Ufer (nicht auf VIP-Kristallstrand!)
			elif solid_here and not near_entrance and biome == TerrainGenerator.BIOME_SHORE and sy >= float(TerrainGenerator.SEA_LEVEL) - 0.6 and sy <= float(TerrainGenerator.SEA_LEVEL) + 2.2:
				var nb_min := minf(minf(h_px, h_mx), minf(h_pz, h_mz))
				var nb_max := maxf(maxf(h_px, h_mx), maxf(h_pz, h_mz))
				var is_gentle := (nb_max - nb_min) <= 2.4
				if is_gentle and (r_hash % 7) == 0:
					var sh_kind := "reeds" if sy <= float(TerrainGenerator.SEA_LEVEL) + 1.2 else "grass_tuft"
					var sh_key := DeltaStorage.object_key(Vector3(fwx, float(info["surface_y"]) - 0.25, fwz))
					if delta_storage == null or not delta_storage.is_prop_picked(sh_key):
						var ryaw := float(r_hash % 360) * (PI / 180.0)
						_append_ground_tracked(ground_by_type, ground_records, sh_kind, Transform3D(Basis(Vector3.UP, ryaw), Vector3(fx, sy - 0.25, fz)), Vector3(fwx, sy, fwz), sh_key)
				elif is_gentle and sy >= float(TerrainGenerator.SEA_LEVEL) + 0.3 and (r_hash % 27) == 0:
					var dw_key := DeltaStorage.object_key(Vector3(fwx, float(info["surface_y"]) - 0.14, fwz))
					if delta_storage == null or not delta_storage.is_prop_picked(dw_key):
						var dyaw := float(r_hash % 360) * (PI / 180.0)
						_append_ground_tracked(ground_by_type, ground_records, "driftwood", Transform3D(Basis(Vector3.UP, dyaw), Vector3(fx, sy - 0.14, fz)), Vector3(fwx, sy, fwz), dw_key)
				elif is_gentle and (r_hash % 11) == 0:
					var sr_key := DeltaStorage.object_key(Vector3(fwx, float(info["surface_y"]) - 0.48, fwz))
					if delta_storage == null or not delta_storage.is_rock_broken(sr_key):
						_append_instanced_rock(rocks_instanced, biome, r_hash, Vector3(fx, sy - 0.48, fz), 0.56, 0.0, sr_key, rock_records, Vector3(fwx, sy, fwz))

			# Geclusterter Bodenbewuchs & Blumen (Vordergrund/Mittelgrund dichter — keine leeren Bildhaelften!)
			if solid_here and not near_entrance and sy_min4 >= float(TerrainGenerator.SEA_LEVEL) + 0.8 and sy_center <= 106.0:
				var cluster_n := sin(fwx * 0.09 + fwz * 0.06) + cos(fwx * 0.05 - fwz * 0.11)
				var g_max_slope := maxf(maxf(absf(sy_center - h_px), absf(sy_center - h_mx)), maxf(absf(sy_center - h_pz), absf(sy_center - h_mz)))
				var is_flat := g_max_slope <= 0.82 and cell_slope <= 0.85
				if is_flat:
					var gp_kind := ""
					var gp_sc := 1.0
					var gp_y_off := -0.22
					if biome == TerrainGenerator.BIOME_GLIMMER:
						if (r_hash % 5) == 0:
							gp_kind = "glass_lotus"; gp_sc = 0.85 + float(r_hash % 48) * 0.016; gp_y_off = -0.18
					elif biome == TerrainGenerator.BIOME_ASH_FOREST:
						if (r_hash % 6) == 0:
							gp_kind = "dead_rose" if ((r_hash / 6) % 2 == 0) else "ash_mound"; gp_sc = 0.82 + float(r_hash % 48) * 0.016; gp_y_off = -0.22
					elif biome == TerrainGenerator.BIOME_FUTURO:
						if (r_hash % 13) == 0:
							gp_kind = "dead_rose" if (r_hash % 3 == 0) else "grass_tuft"; gp_sc = 0.78 + float(r_hash % 30) * 0.014; gp_y_off = -0.22
					elif biome == TerrainGenerator.BIOME_SAND_MOUNTAIN:
						if (r_hash % 19) == 0:
							var ds_m := (r_hash / 19) % 10
							if ds_m <= 1:
								gp_kind = "cactus_saguaro"; gp_sc = 0.90 + float(r_hash % 36) * 0.012; gp_y_off = -0.14
							elif ds_m <= 3:
								gp_kind = "cactus_barrel"; gp_sc = 0.88 + float(r_hash % 34) * 0.012; gp_y_off = -0.12
							elif ds_m <= 5:
								gp_kind = "cactus_prickly"; gp_sc = 0.85 + float(r_hash % 34) * 0.012; gp_y_off = -0.12
							elif ds_m <= 7:
								gp_kind = "dry_bush_desert"; gp_sc = 0.90 + float(r_hash % 38) * 0.012; gp_y_off = -0.14
							else:
								gp_kind = "tumbleweed"; gp_sc = 0.85 + float(r_hash % 32) * 0.012; gp_y_off = -0.10
					elif biome == TerrainGenerator.BIOME_STEPPE:
						if (r_hash % 13) == 0:
							var st_m := (r_hash / 13) % 8
							if st_m == 0:
								gp_kind = "cactus_prickly"; gp_sc = 0.85 + float(r_hash % 30) * 0.012; gp_y_off = -0.12
							elif st_m <= 2:
								gp_kind = "dry_bush_desert"; gp_sc = 0.90 + float(r_hash % 35) * 0.012; gp_y_off = -0.14
							elif st_m == 3:
								gp_kind = "tumbleweed"; gp_sc = 0.82 + float(r_hash % 30) * 0.012; gp_y_off = -0.10
							else:
								gp_kind = _pick_natural_ground(biome, r_hash); gp_sc = 0.82 + float(r_hash % 44) * 0.014; gp_y_off = -0.22
					elif biome == TerrainGenerator.BIOME_DWARF_FOREST:
						if (r_hash % 3) == 0:
							var df_m := r_hash % 10
							gp_kind = "moss_patch" if df_m <= 2 else ("mushroom_cluster" if df_m <= 4 else ("fallen_leaves" if df_m <= 7 else "twigs"))
							gp_sc = 0.82 + float(r_hash % 46) * 0.014; gp_y_off = -0.18
					elif cluster_n > -0.75 and ((r_hash % 3) == 0 or (cluster_n > 0.45 and (r_hash % 2) == 0)):
						gp_kind = _pick_natural_ground(biome, r_hash); gp_sc = 0.82 + float(r_hash % 52) * 0.014; gp_y_off = -0.24
					if not gp_kind.is_empty():
						var gp_py := minf(sy_center, sy_min4 + 0.14) - 0.06 + (gp_y_off + 0.14)
						var gp_key := DeltaStorage.object_key(Vector3(fwx, float(info["surface_y"]) + gp_y_off, fwz))
						if delta_storage == null or not delta_storage.is_prop_picked(gp_key):
							var gp_yaw := float(r_hash % 360) * (PI / 180.0)
							_append_ground_tracked(ground_by_type, ground_records, gp_kind, Transform3D(Basis(Vector3.UP, gp_yaw).scaled(Vector3.ONE * gp_sc), Vector3(fx, gp_py, fz)), Vector3(fwx, sy_center, fwz), gp_key)

			# Biom-Gesteine in natuerlichen Gruppen (in Sandgebirge weitlaeufiger fuer freie Duenen!)
			var rock_mod := 89 if biome == TerrainGenerator.BIOME_SAND_MOUNTAIN else 29
			if solid_here and not near_entrance and sy_min4 >= float(TerrainGenerator.SEA_LEVEL + 0.5) and (r_hash % rock_mod) == 0:
				var r_px := h_px
				var r_mx := h_mx
				var r_pz := h_pz
				var r_mz := h_mz
				var r_slope := maxf(cell_slope, maxf(maxf(absf(sy_center - r_px), absf(sy_center - r_mx)), maxf(absf(sy_center - r_pz), absf(sy_center - r_mz))))
				var avg_nb := (r_px + r_mx + r_pz + r_mz) * 0.25
				var crest_bulge := sy_center - avg_nb
				if cell_slope <= 0.72 and r_slope <= 0.78 and crest_bulge <= 0.38:
					var sand_extra := 0.38 if biome == TerrainGenerator.BIOME_SAND_MOUNTAIN else 0.0
					var sink := 1.05 + r_slope * 0.60 + maxf(0.0, crest_bulge) * 0.75 + sand_extra
					var rk_base_y := minf(sy_center, sy_min4 + 0.12)
					var rpos_w := Vector3(fx, rk_base_y - sink, fz)
					var rk_key := DeltaStorage.object_key(Vector3(fwx, rk_base_y - sink, fwz))
					if delta_storage == null or not delta_storage.is_rock_broken(rk_key):
						_append_instanced_rock(rocks_instanced, biome, r_hash, rpos_w, 1.0, r_slope, rk_key, rock_records, Vector3(fwx, rk_base_y, fwz))
					var sat_cnt := 1 if biome == TerrainGenerator.BIOME_SAND_MOUNTAIN else 2
					for sat_i in sat_cnt:
						var sat_a := float((r_hash + sat_i * 137) % 360) * (PI / 180.0)
						var sat_d := 0.95 + float(sat_i) * 0.65
						var sx_off := cos(sat_a) * sat_d
						var sz_off := sin(sat_a) * sat_d
						var sat_wx := fwx + sx_off
						var sat_wz := fwz + sz_off
						if StructureCatalog.is_inside_clear_zone(sat_wx, sat_wz):
							continue
						var sat_sy := generator.sample_surface_height_fast(sat_wx, sat_wz)
						if delta_storage != null:
							sat_sy = clampf(sat_sy + delta_storage.get_height_delta(int(floor(sat_wx)), int(floor(sat_wz))), 12.0, 244.0)
						if sat_sy < float(TerrainGenerator.SEA_LEVEL) + 0.6 or absf(sat_sy - rk_base_y) > 1.1:
							continue
						var sat_sx := generator.sample_surface_height_fast(sat_wx + 0.8, sat_wz)
						var sat_sz := generator.sample_surface_height_fast(sat_wx, sat_wz + 0.8)
						var sat_slope := maxf(absf(sat_sy - sat_sx), absf(sat_sy - sat_sz))
						if sat_slope > 0.75:
							continue
						var slx := clampi(int(floor(fx + sx_off)), 0, CHUNK_SIZE - 1)
						var slz := clampi(int(floor(fz + sz_off)), 0, CHUNK_SIZE - 1)
						var sat_carved := false
						if any_deltas and delta_cache.has(Vector2i(cx, cz)):
							var cd_sat: Dictionary = delta_cache[Vector2i(cx, cz)]
							var sy_s := clampi(int(floor(sat_sy)), 0, TerrainGenerator.CHUNK_HEIGHT - 1)
							var li_s := TerrainGenerator.local_index(slx, sy_s, slz)
							if cd_sat.has(li_s) and int(cd_sat[li_s]) == BlockRegistry.AIR:
								sat_carved = true
						var sat_sink := 0.58 + sat_slope * 0.45 + sand_extra * 0.5
						var sat_key := DeltaStorage.object_key(Vector3(sat_wx, sat_sy - sat_sink, sat_wz))
						if not sat_carved and (delta_storage == null or not delta_storage.is_rock_broken(sat_key)):
							_append_instanced_rock(rocks_instanced, biome, r_hash + (sat_i + 1) * 53, Vector3(fx + sx_off, sat_sy - sat_sink, fz + sz_off), 0.42 + float(sat_i) * 0.14, sat_slope, sat_key, rock_records, Vector3(sat_wx, sat_sy, sat_wz))
			elif solid_here and not near_entrance and biome == TerrainGenerator.BIOME_CRYSTAL_SHORE and sy_min4 >= float(TerrainGenerator.SEA_LEVEL) - 0.4 and (r_hash % 23) == 0:
				var cs_px := absf(sy_center - h_px)
				var cs_mx := absf(sy_center - h_mx)
				var cs_pz := absf(sy_center - h_pz)
				var cs_mz := absf(sy_center - h_mz)
				var cs_slope := maxf(cell_slope, maxf(maxf(cs_px, cs_mx), maxf(cs_pz, cs_mz)))
				if cs_slope <= 0.90:
					var c_sink := 0.72 + cs_slope * 0.38
					var cs_base_y := minf(sy_center, sy_min4 + 0.12)
					var crk_key := DeltaStorage.object_key(Vector3(fwx, cs_base_y - c_sink, fwz))
					if delta_storage == null or not delta_storage.is_rock_broken(crk_key):
						_append_instanced_rock(rocks_instanced, biome, r_hash, Vector3(fx, cs_base_y - c_sink, fz), 0.78, cs_slope, crk_key, rock_records, Vector3(fwx, cs_base_y, fwz))

			# Leuchtende blaue Hollow-Kristalle (Fels/Kristalltiefe) & Feuerhoehlen-Felsen/Lichter (nur wenn Regionen existieren!)
			var in_bunker_vol := false
			if eff_underground and not chunk_regions.is_empty():
				for reg_bv in chunk_regions:
					if str(reg_bv.get("kind", "")) == "bunker_box":
						var bmin_v: Vector3 = reg_bv["box_min"]
						var bmax_v: Vector3 = reg_bv["box_max"]
						if fwx >= bmin_v.x - 1.5 and fwx <= bmax_v.x + 1.5 and fwz >= bmin_v.z - 1.5 and fwz <= bmax_v.z + 1.5:
							in_bunker_vol = true
							break
			if eff_underground and not in_bunker_vol and (not chunk_regions.is_empty() or near_hollow_ent) and lx % 5 == 2 and lz % 5 == 2:
				var ch := WorldSeed.hash_2d(wx - 7, wz + 19, generator.world_seed.master_hash)
				if (ch % 3) == 0:
					for cy_test in [36.0, 42.0, 48.0]:
						var d_here := generator.sample_density_with_regions(fwx, cy_test, fwz, sy, chunk_regions)
						var d_below := generator.sample_density_with_regions(fwx, cy_test - 2.0, fwz, sy, chunk_regions)
						if d_here < -0.5 and d_below >= 0.0:
							var cry_key := DeltaStorage.object_key(Vector3(fwx, cy_test - 1.2, fwz))
							if delta_storage == null or not delta_storage.is_rock_broken(cry_key):
								var c_idx := prop_crystals.size()
								prop_crystals.append(Vector3(fx, cy_test - 1.2, fz))
								crystal_records.append({
									"obj_key": cry_key,
									"world_pos": Vector3(fwx, cy_test - 0.6, fwz),
									"kind": "kristall",
									"label": "Hollow-Kristall",
									"inst_idx": c_idx,
									"col_radius": 0.42,
									"col_height": 1.65,
									"col_center": Vector3(fx, cy_test - 0.35, fz),
									"broken": false
								})
							var sub_rt := "nachtglanz" if cy_test > 40.0 else "glutader"
							var lr_key := DeltaStorage.object_key(Vector3(fwx + 1.1, cy_test - 1.4, fwz - 0.8))
							if delta_storage == null or not delta_storage.is_rock_broken(lr_key):
								_append_tr(rocks_by_type, sub_rt, Transform3D(Basis(Vector3.UP, float(ch % 360) * 0.017), Vector3(fx + 1.1, cy_test - 1.4, fz - 0.8)))
								rock_records.append({
									"obj_key": lr_key,
									"local_pos": Vector3(fx + 1.1, cy_test - 1.4, fz - 0.8),
									"world_pos": Vector3(fwx + 1.1, cy_test - 1.0, fwz - 0.8),
									"shape_key": sub_rt,
									"inst_idx": (rocks_by_type[sub_rt] as Array).size() - 1,
									"name": str(HollowRocks.ROCK_LABELS.get(sub_rt, "Höhlenstein")),
									"radius": 0.90,
									"height": 1.1,
									"col_radius": 0.78,
									"col_height": 1.15,
									"col_center": Vector3(fx + 1.1, cy_test - 0.90, fz - 0.8),
									"legacy": true,
									"broken": false
								})
							break
				if fire_cave_lights.size() < 2 and (ch % 2) == 0:
					var d_fc_air := generator.sample_density_with_regions(fwx, 13.0, fwz, sy, chunk_regions)
					var d_fc_floor := generator.sample_density_with_regions(fwx, 10.6, fwz, sy, chunk_regions)
					if d_fc_air < -0.35 and d_fc_floor >= -0.1:
						fire_cave_lights.append(Vector3(fx, 13.8, fz))
						var fcr_key := DeltaStorage.object_key(Vector3(fwx + 1.4, 10.4, fwz - 1.1))
						if delta_storage == null or not delta_storage.is_rock_broken(fcr_key):
							_append_instanced_rock(rocks_instanced, TerrainGenerator.BIOME_FIRE_CAVE, ch, Vector3(fx + 1.4, 10.4, fz - 1.1), 0.92, 0.0, fcr_key, rock_records, Vector3(fwx + 1.4, 11.1, fwz - 1.1))
				elif (ch % 5) == 0:
					var d_fr_air := generator.sample_density_with_regions(fwx, 14.5, fwz, sy, chunk_regions)
					var d_fr_floor := generator.sample_density_with_regions(fwx, 11.2, fwz, sy, chunk_regions)
					if d_fr_air < -0.35 and d_fr_floor >= 0.0:
						var fr_key := DeltaStorage.object_key(Vector3(fwx, 11.0, fwz))
						if delta_storage == null or not delta_storage.is_rock_broken(fr_key):
							_append_instanced_rock(rocks_instanced, TerrainGenerator.BIOME_FIRE_CAVE, ch + 13, Vector3(fx, 11.0, fz), 0.85, 0.0, fr_key, rock_records, Vector3(fwx, 11.6, fwz))
				# Erze & Hoehlenschaetze (Faust / Fels / Tiefenfels / Orvex / Kristalltiefe)
				if ore_nodes.size() < 4 and (ch % 3) == 1:
					for oy_t in [-8.0, -3.0, 18.0, 24.0, 38.0, 44.0]:
						var d_oa := generator.sample_density_with_regions(fwx, oy_t, fwz, sy, chunk_regions)
						var d_ob := generator.sample_density_with_regions(fwx, oy_t - 1.8, fwz, sy, chunk_regions)
						if d_oa < -0.45 and d_ob >= 0.0:
							var ctype := generator.get_cave_type_at(fwx, oy_t, fwz)
							var oid: String = OreCatalogRef.pick_ore_for_depth(int(oy_t), ctype, ch + int(oy_t))
							if not oid.is_empty():
								var ore_key := DeltaStorage.object_key(Vector3(fwx, oy_t - 1.35, fwz))
								if delta_storage == null or not delta_storage.is_rock_broken(ore_key):
									ore_nodes.append({
										"ore_id": oid,
										"obj_key": ore_key,
										"pos": Vector3(fx, oy_t - 1.35, fz),
										"world_pos": Vector3(fwx, oy_t - 0.85, fwz),
										"col_radius": 0.52,
										"col_height": 1.10,
										"col_center": Vector3(fx, oy_t - 0.80, fz),
										"yaw": float(ch % 360) * 0.017
									})
								if treasure_nodes.is_empty() and (ch % 7) == 0:
									var tid: String = CaveTreasureCatalogRef.pick_treasure_for_cave(ctype, ch)
									var tr_key := DeltaStorage.object_key(Vector3(fwx + 1.6, oy_t - 1.35, fwz + 1.2))
									if delta_storage == null or not delta_storage.is_prop_picked(tr_key):
										treasure_nodes.append({
											"treasure_id": tid,
											"obj_key": tr_key,
											"pos": Vector3(fx + 1.6, oy_t - 1.35, fz + 1.2),
											"world_pos": Vector3(fwx + 1.6, oy_t - 0.85, fwz + 1.2),
											"yaw": float(ch % 180) * 0.017
										})
								break
				# Versiegelter unzerstoerbarer Block (Phase 4 / Vorgrath-Vorbereitung) in seltenen tiefen Hoehlen
				if unbreakable_nodes.is_empty() and (ch % 19) == 0:
					for ub_y in [18.0, 24.0, 30.0]:
						var d_ub_air := generator.sample_density_with_regions(fwx, ub_y, fwz, sy, chunk_regions)
						var d_ub_fl := generator.sample_density_with_regions(fwx, ub_y - 1.8, fwz, sy, chunk_regions)
						if d_ub_air < -0.5 and d_ub_fl >= 0.0:
							unbreakable_nodes.append({
								"local_pos": Vector3(fx, ub_y - 0.4, fz),
								"world_pos": Vector3(fwx, ub_y - 0.4, fwz),
								"reward_ore": "umbrakit" if ub_y <= 24.0 else "kristall"
							})
							break

	var use_fast_surface := (not any_deltas) and (not near_hollow_ent) and (not has_surface_entry)
	var active_bands: Array[Vector2i] = []
	if not use_fast_surface:
		var surf_b0 := maxi(TerrainGenerator.WORLD_MIN_Y + 2, int(floor(min_sy)) - 5)
		var surf_b1 := mini(248, int(ceil(max_sy)) + 3)
		active_bands.append(Vector2i(surf_b0, surf_b1))
	if eff_underground:
		for reg in chunk_regions:
			var rb0 := maxi(TerrainGenerator.WORLD_MIN_Y + 2, int(floor(float(reg.get("min_y", 6.0)))) - 3)
			var rb1 := mini(248, int(ceil(float(reg.get("max_y", 52.0)))) + 3)
			if use_fast_surface:
				rb1 = mini(rb1, maxi(rb0, int(floor(max_sy)) - 8))
			active_bands.append(Vector2i(rb0, rb1))
		if near_hollow_ent:
			active_bands.append(Vector2i(maxi(TerrainGenerator.WORLD_MIN_Y + 2, 34), mini(248, int(ceil(max_sy)) + 2)))
	if any_deltas:
		for dmap_var in delta_cache.values():
			var dmap: Dictionary = dmap_var
			var dmin_y := 999
			var dmax_y := -999
			for lk in dmap.keys():
				var ly_i := int(lk) >> 8
				if ly_i < dmin_y:
					dmin_y = ly_i
				if ly_i > dmax_y:
					dmax_y = ly_i
			if dmin_y <= dmax_y:
				active_bands.append(Vector2i(maxi(TerrainGenerator.WORLD_MIN_Y + 2, dmin_y - 2), mini(248, dmax_y + 2)))

	active_bands.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
	var merged_bands: Array[Vector2i] = []
	for bd in active_bands:
		if merged_bands.is_empty():
			merged_bands.append(bd)
		else:
			var prev: Vector2i = merged_bands[merged_bands.size() - 1]
			if bd.x <= prev.y + 3:
				merged_bands[merged_bands.size() - 1] = Vector2i(prev.x, maxi(prev.y, bd.y))
			else:
				merged_bands.append(bd)

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var is_border := PackedByteArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var indices := PackedInt32Array()
	var col_faces := PackedVector3Array()

	var grid_w := CHUNK_SIZE + 1
	var c_vals := PackedFloat32Array()
	c_vals.resize(8)
	var bw_cache_uv := PackedVector2Array()
	bw_cache_uv.resize(grid_w * grid_w)
	var bw_cache_uv2 := PackedVector2Array()
	bw_cache_uv2.resize(grid_w * grid_w)
	var bw_cache_sm := PackedFloat32Array()
	bw_cache_sm.resize(grid_w * grid_w)
	var bw_ready := PackedByteArray()
	bw_ready.resize(grid_w * grid_w)
	var bw_scratch: Array = [Vector2.ZERO, Vector2.ZERO, 0.0]

	if use_fast_surface:
		# Exaktes Dual-Heightfield (bitidentische Rand-Positionen & trilineare Rand-Normalen wie 3D Surface Nets, 15-25x schneller!)
		var surf_base_v := verts.size()
		for cz_i in grid_w:
			var r0 := cz_i * dim
			var r1 := (cz_i + 1) * dim
			var vz := float(cz_i) - 0.5
			var fwz_v := float(base_wz) + vz
			for cx_i in grid_w:
				var h00 := heights[r0 + cx_i]
				var h10 := heights[r0 + cx_i + 1]
				var h01 := heights[r1 + cx_i]
				var h11 := heights[r1 + cx_i + 1]
				var vx := float(cx_i) - 0.5
				var vy := (h00 + h10 + h01 + h11) * 0.25
				var gx := ((h10 - h00) + (h11 - h01)) * 0.5
				var gz := ((h01 - h00) + (h11 - h10)) * 0.5
				var norm := Vector3(-gx, 1.0, -gz).normalized()
				var bwi := cz_i * grid_w + cx_i
				_sample_biome_packed(generator, float(base_wx) + vx, fwz_v, bw_scratch)
				bw_cache_uv[bwi] = bw_scratch[0]
				bw_cache_uv2[bwi] = bw_scratch[1]
				bw_cache_sm[bwi] = float(bw_scratch[2])
				bw_ready[bwi] = 1
				verts.append(Vector3(vx, vy, vz))
				norms.append(norm)
				is_border.append(1 if (cx_i == 0 or cx_i == grid_w - 1 or cz_i == 0 or cz_i == grid_w - 1) else 0)
				uvs.append(bw_cache_uv[bwi])
				uv2s.append(bw_cache_uv2[bwi])
				cols.append(Color(0.0, 0.0, 0.0, bw_cache_sm[bwi]))
		for cz_i in range(1, grid_w):
			var row_a := surf_base_v + (cz_i - 1) * grid_w
			var row_b := surf_base_v + cz_i * grid_w
			for cx_i in range(1, grid_w):
				var a := row_a + (cx_i - 1)
				var b := row_a + cx_i
				var c := row_b + cx_i
				var d := row_b + (cx_i - 1)
				_emit_quad(indices, col_faces, verts, Vector3.UP, a, b, c, d, build_collision)

	var packed_regions: Array = generator.pack_regions_for_fast_sdf(chunk_regions) if not chunk_regions.is_empty() else []
	var seal_hollow_flag: bool = not UndergroundLayerSystem.is_hollow_dig_access_enabled()
	var orvex_col_flags := PackedByteArray()
	if not merged_bands.is_empty():
		orvex_col_flags.resize(dim * dim)
		for lz_o in dim:
			var wz_o := float(base_wz + lz_o - 1)
			var row_o := lz_o * dim
			for lx_o in dim:
				orvex_col_flags[row_o + lx_o] = 1 if generator._is_orvex_pocket(float(base_wx + lx_o - 1), wz_o) else 0

	for band in merged_bands:
		var min_y: int = band.x
		var max_y: int = band.y
		var y_len := max_y - min_y + 2
		# Schneller Grob-Check (Step 2) fuer reine Untergrund-Baender:
		# Wenn kein einziger Grob-Sample Luft (< 2.2) enthaelt, schneidet keine Hoehle diesen Chunk -> 15.000 Voxel komplett ueberspringen!
		if use_fast_surface and not any_deltas:
			var band_has_air := false
			var y_step_c := 2
			for cy_c in range(0, y_len, y_step_c):
				var wy_c := float(min_y + cy_c)
				for cz_c in range(0, dim, 2):
					var wz_c := float(base_wz + cz_c - 1)
					var row_c := cz_c * dim
					for cx_c in range(0, dim, 2):
						var wx_c := float(base_wx + cx_c - 1)
						var c_idx := row_c + cx_c
						var sy_c := heights[c_idx]
						if generator.sample_density_packed(wx_c, wy_c, wz_c, sy_c, packed_regions, seal_hollow_flag, orvex_col_flags[c_idx] != 0) < 2.2:
							band_has_air = true
							break
					if band_has_air:
						break
				if band_has_air:
					break
			if not band_has_air:
				continue

		var dim_sq := dim * dim
		var density := PackedFloat32Array()
		density.resize(dim_sq * y_len)
		var carved_flags := PackedByteArray()
		if any_deltas:
			carved_flags.resize(dim_sq * y_len)

		var has_carved := false
		for ly in y_len:
			var wy := float(min_y + ly)
			var iy := int(wy)
			var y_base := ly * dim_sq
			var check_d := any_deltas and iy >= TerrainGenerator.WORLD_MIN_Y and iy < 256
			for lz in dim:
				var wz_i := base_wz + lz - 1
				var wz := float(wz_i)
				var z_row := lz * dim
				var z_base := y_base + z_row
				var ncz := int(floor(float(wz_i) / float(CHUNK_SIZE))) if check_d else 0
				var nlz := posmod(wz_i, CHUNK_SIZE) if check_d else 0
				for lx in dim:
					var wx_i := base_wx + lx - 1
					var c_idx := z_row + lx
					var sy := heights[c_idx]
					var d := (sy - wy) if (wy > sy + 2.5) else generator.sample_density_packed(float(wx_i), wy, wz, sy, packed_regions, seal_hollow_flag, orvex_col_flags[c_idx] != 0)
					if check_d:
						var ncx := int(floor(float(wx_i) / float(CHUNK_SIZE)))
						var nkey := Vector2i(ncx, ncz)
						if delta_cache.has(nkey):
							var nlx := posmod(wx_i, CHUNK_SIZE)
							var l_idx := nlx + (nlz << 4) + (iy << 8)
							var dmap: Dictionary = delta_cache[nkey]
							if dmap.has(l_idx):
								var bid := int(dmap[l_idx])
								d = -2.2 if bid == BlockRegistry.AIR else maxf(d, 2.2)
								carved_flags[z_base + lx] = 1
								has_carved = true
					density[z_base + lx] = d

		var grid_h := y_len - 1
		var cell_to_vert := PackedInt32Array()
		cell_to_vert.resize(grid_w * grid_h * grid_w)
		cell_to_vert.fill(-1)

		for cy_i in grid_h:
			var wy_base := float(min_y + cy_i)
			var y0 := cy_i * dim_sq
			for cz_i in grid_w:
				var z0 := cz_i * dim
				var row_base := y0 + z0
				for cx_i in grid_w:
					var b0 := row_base + cx_i
					var cv0 := density[b0]
					var cv1 := density[b0 + 1]
					var b_y := b0 + dim_sq
					var cv2 := density[b_y]
					var cv3 := density[b_y + 1]
					var b_z := b0 + dim
					var cv4 := density[b_z]
					var cv5 := density[b_z + 1]
					var b_yz := b_y + dim
					var cv6 := density[b_yz]
					var cv7 := density[b_yz + 1]
					if cv0 >= 0.0:
						if cv1 >= 0.0 and cv2 >= 0.0 and cv3 >= 0.0 and cv4 >= 0.0 and cv5 >= 0.0 and cv6 >= 0.0 and cv7 >= 0.0:
							continue
					else:
						if cv1 < 0.0 and cv2 < 0.0 and cv3 < 0.0 and cv4 < 0.0 and cv5 < 0.0 and cv6 < 0.0 and cv7 < 0.0:
							continue
					c_vals[0] = cv0
					c_vals[1] = cv1
					c_vals[2] = cv2
					c_vals[3] = cv3
					c_vals[4] = cv4
					c_vals[5] = cv5
					c_vals[6] = cv6
					c_vals[7] = cv7

					var pos_sum := Vector3.ZERO
					var cross_count := 0
					for e in CUBE_EDGES:
						var i0: int = e[0]
						var i1: int = e[1]
						var v0 := c_vals[i0]
						var v1 := c_vals[i1]
						if (v0 >= 0.0) == (v1 >= 0.0):
							continue
						var denom := v0 - v1
						var t := clampf(v0 / denom, 0.0, 1.0) if absf(denom) > 0.0001 else 0.5
						pos_sum += Vector3(CORNER_OFFSETS[i0]).lerp(Vector3(CORNER_OFFSETS[i1]), t)
						cross_count += 1
					if cross_count == 0:
						continue

					var avg_local := pos_sum / float(cross_count)
					var vx := float(cx_i - 1) + avg_local.x
					var vy := wy_base + avg_local.y
					var vz := float(cz_i - 1) + avg_local.z

					# Exakter trilinearer Gradient aus den 8 gemeinsamen Wuerfelecken ->
					# bitidentische Normalen ueber Chunk-Grenzen hinweg (keine Zickzack-Naehte!)
					var tx := avg_local.x
					var ty := avg_local.y
					var tz := avg_local.z
					var gx := (c_vals[1] - c_vals[0]) * (1.0 - ty) * (1.0 - tz) \
						+ (c_vals[3] - c_vals[2]) * ty * (1.0 - tz) \
						+ (c_vals[5] - c_vals[4]) * (1.0 - ty) * tz \
						+ (c_vals[7] - c_vals[6]) * ty * tz
					var gy := (c_vals[2] - c_vals[0]) * (1.0 - tx) * (1.0 - tz) \
						+ (c_vals[3] - c_vals[1]) * tx * (1.0 - tz) \
						+ (c_vals[6] - c_vals[4]) * (1.0 - tx) * tz \
						+ (c_vals[7] - c_vals[5]) * tx * tz
					var gz := (c_vals[4] - c_vals[0]) * (1.0 - tx) * (1.0 - ty) \
						+ (c_vals[5] - c_vals[1]) * tx * (1.0 - ty) \
						+ (c_vals[6] - c_vals[2]) * (1.0 - tx) * ty \
						+ (c_vals[7] - c_vals[3]) * tx * ty
					var norm := -Vector3(gx, gy, gz)
					norm = norm.normalized() if norm.length_squared() > 0.00001 else Vector3.UP

					var col_sy := heights[clampi(cz_i, 0, dim - 1) * dim + clampi(cx_i, 0, dim - 1)]
					var cave_mask := clampf((col_sy - vy - 2.5) / 7.5, 0.0, 1.0)
					if vy < 58.0 and col_sy > 60.0:
						cave_mask = maxf(cave_mask, clampf((58.0 - vy) / 10.0, 0.0, 1.0))
					var layer_t := UndergroundLayerSystem.get_normalized_depth_t(vy, col_sy)
					if vy < 26.5 and not chunk_regions.is_empty():
						var ctype_v := generator.get_cave_type_at(float(base_wx) + vx, vy, float(base_wz) + vz)
						if ctype_v == "feuerhoehle":
							layer_t = maxf(layer_t, 0.88)
						elif ctype_v == "tiefenfels":
							layer_t = minf(layer_t, 0.56)
					var carved_val := 0.0
					if has_carved:
						var cf_idx := y0 + z0 + cx_i
						if cf_idx >= 0 and cf_idx < carved_flags.size() and carved_flags[cf_idx] != 0:
							carved_val = 1.0

					var bwi := cz_i * grid_w + cx_i
					if bw_ready[bwi] == 0:
						_sample_biome_packed(generator, float(base_wx) + vx, float(base_wz) + vz, bw_scratch)
						bw_cache_uv[bwi] = bw_scratch[0]
						bw_cache_uv2[bwi] = bw_scratch[1]
						bw_cache_sm[bwi] = float(bw_scratch[2])
						bw_ready[bwi] = 1
					var v_idx := verts.size()
					verts.append(Vector3(vx, vy, vz))
					norms.append(norm)
					is_border.append(1 if (cx_i == 0 or cx_i == grid_w - 1 or cz_i == 0 or cz_i == grid_w - 1) else 0)
					uvs.append(bw_cache_uv[bwi])
					uv2s.append(bw_cache_uv2[bwi])
					cols.append(Color(cave_mask, layer_t, carved_val, bw_cache_sm[bwi]))
					cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i] = v_idx

		for cy_i in range(1, grid_h):
			for cz_i in range(1, grid_w):
				for cx_i in range(1, grid_w):
					var v000 := _sample_grid(density, dim, y_len, cx_i, cy_i, cz_i)
					var s0 := v000 >= 0.0

					if s0 != (_sample_grid(density, dim, y_len, cx_i + 1, cy_i, cz_i) >= 0.0):
						var a := cell_to_vert[(cy_i - 1) * grid_w * grid_w + (cz_i - 1) * grid_w + cx_i]
						var b := cell_to_vert[(cy_i - 1) * grid_w * grid_w + cz_i * grid_w + cx_i]
						var c := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i]
						var d := cell_to_vert[cy_i * grid_w * grid_w + (cz_i - 1) * grid_w + cx_i]
						if a >= 0 and b >= 0 and c >= 0 and d >= 0:
							_emit_quad(indices, col_faces, verts, Vector3(1.0, 0.0, 0.0) if s0 else Vector3(-1.0, 0.0, 0.0), a, b, c, d, build_collision)

					if s0 != (_sample_grid(density, dim, y_len, cx_i, cy_i + 1, cz_i) >= 0.0):
						var a := cell_to_vert[cy_i * grid_w * grid_w + (cz_i - 1) * grid_w + (cx_i - 1)]
						var b := cell_to_vert[cy_i * grid_w * grid_w + (cz_i - 1) * grid_w + cx_i]
						var c := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i]
						var d := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + (cx_i - 1)]
						if a >= 0 and b >= 0 and c >= 0 and d >= 0:
							_emit_quad(indices, col_faces, verts, Vector3(0.0, 1.0, 0.0) if s0 else Vector3(0.0, -1.0, 0.0), a, b, c, d, build_collision)

					if s0 != (_sample_grid(density, dim, y_len, cx_i, cy_i, cz_i + 1) >= 0.0):
						var a := cell_to_vert[(cy_i - 1) * grid_w * grid_w + cz_i * grid_w + (cx_i - 1)]
						var b := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + (cx_i - 1)]
						var c := cell_to_vert[cy_i * grid_w * grid_w + cz_i * grid_w + cx_i]
						var d := cell_to_vert[(cy_i - 1) * grid_w * grid_w + cz_i * grid_w + cx_i]
						if a >= 0 and b >= 0 and c >= 0 and d >= 0:
							_emit_quad(indices, col_faces, verts, Vector3(0.0, 0.0, 1.0) if s0 else Vector3(0.0, 0.0, -1.0), a, b, c, d, build_collision)

	var solid_arrays: Array = []
	if verts.size() > 0 and indices.size() > 0:
		# Weiche flaechengewichtete Normalen berechnen (eliminiert facettierte Optik!)
		var smooth_norms := PackedVector3Array()
		smooth_norms.resize(verts.size())
		for i in range(0, indices.size(), 3):
			var ia := indices[i]
			var ib := indices[i + 1]
			var ic := indices[i + 2]
			var fn := (verts[ic] - verts[ia]).cross(verts[ib] - verts[ia])
			smooth_norms[ia] += fn
			smooth_norms[ib] += fn
			smooth_norms[ic] += fn
		for i in smooth_norms.size():
			if is_border[i] != 0:
				smooth_norms[i] = norms[i]
			else:
				var n := smooth_norms[i]
				smooth_norms[i] = n.normalized() if n.length_squared() > 0.00001 else norms[i]

		solid_arrays.resize(Mesh.ARRAY_MAX)
		solid_arrays[Mesh.ARRAY_VERTEX] = verts
		solid_arrays[Mesh.ARRAY_NORMAL] = smooth_norms
		solid_arrays[Mesh.ARRAY_TEX_UV] = uvs
		solid_arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		solid_arrays[Mesh.ARRAY_COLOR] = cols
		solid_arrays[Mesh.ARRAY_INDEX] = indices

	var water_arrays := _build_subdivided_water(cx, cz, heights, dim, delta_cache, any_deltas, surface_fluid_cols, generator)
	var cave_water_arrays := _build_cave_water_arrays(cx, cz, chunk_regions)

	return {
		"coord": Vector2i(cx, cz),
		"solid_arrays": solid_arrays,
		"water_arrays": water_arrays,
		"cave_water_arrays": cave_water_arrays,
		"underground_regions": chunk_regions,
		"collision_faces": col_faces,
		"trees_by_species": trees_by_species,
		"ground_by_type": ground_by_type,
		"rocks_by_type": rocks_by_type,
		"rocks_instanced": rocks_instanced,
		"tree_colliders": tree_colliders,
		"tree_records": tree_records,
		"bush_records": bush_records,
		"rock_records": rock_records,
		"ground_records": ground_records,
		"crystals": prop_crystals,
		"crystal_records": crystal_records,
		"fire_cave_lights": fire_cave_lights,
		"ore_nodes": ore_nodes,
		"treasure_nodes": treasure_nodes,
		"unbreakable_nodes": unbreakable_nodes,
		"heights": heights,
		"has_underground": eff_underground,
		"lod_level": 0
	}


static func _pick_tree_species(biome: int, sy: float, h: int) -> String:
	if biome == TerrainGenerator.BIOME_GLIMMER:
		return "glass_tree"
	if biome == TerrainGenerator.BIOME_ASH_FOREST:
		return "burned_tree" if (h % 3 == 0) else "charred_tree"
	if biome == TerrainGenerator.BIOME_FUTURO:
		return "futuro_pylon" if (h % 4 != 0) else "dead_tree"
	if biome == TerrainGenerator.BIOME_CRYSTAL_SHORE:
		return "crystal_spire_shore"
	if biome == TerrainGenerator.BIOME_DWARF_FOREST:
		var dm := h % 16
		if dm <= 3: return "dwarf_oak"
		if dm <= 6: return "dwarf_birch"
		if dm <= 9: return "dwarf_pine"
		if dm <= 11: return "ancient_gnarled"
		if dm == 12: return "decayed_tree"
		if dm == 13: return "fallen_log"
		if dm == 14: return "stump"
		return "root_cluster"
	if sy <= float(TerrainGenerator.SEA_LEVEL + 4) and (h % 3 == 0):
		return "willow" if (h % 2 == 0) else "alder"
	if biome == TerrainGenerator.BIOME_BEECH_FOREST:
		var bm := h % 20
		if bm < 9: return "beech"
		if bm < 11: return "oak"
		if bm < 13: return "maple"
		if bm < 15: return "linden"
		if bm == 15: return "ash_tree"
		if bm == 16: return "chestnut"
		if bm == 17: return "birch"
		if bm == 18: return "alder"
		return "dead_tree"
	if biome == TerrainGenerator.BIOME_PLAINS:
		var m := h % 6
		if m == 0: return "oak"
		if m == 1: return "linden"
		if m == 2: return "birch"
		if m == 3: return "maple"
		if m == 4: return "chestnut"
		return "dead_tree"
	if sy > 88.0:
		var hm := h % 4
		return "spruce" if hm == 0 else ("fir" if hm == 1 else ("larch" if hm == 2 else "cedar"))
	var fm := h % 12
	if fm <= 2: return "spruce"
	if fm <= 4: return "fir"
	if fm <= 6: return "pine"
	if fm == 7: return "larch"
	if fm == 8: return "cedar"
	if fm == 9: return "birch"
	if fm == 10: return "beech"
	return "dead_tree"


static func _pick_natural_ground(biome: int, r_hash: int) -> String:
	if biome == TerrainGenerator.BIOME_FOREST:
		var fm := r_hash % 10
		if fm <= 3: return "fern"
		if fm <= 7: return "grass_tuft"
		return "bluebell" if fm == 8 else "dandelion"
	if biome == TerrainGenerator.BIOME_BEECH_FOREST:
		var bm := r_hash % 14
		if bm <= 2: return "fallen_leaves"
		if bm <= 4: return "twigs"
		if bm <= 6: return "fern"
		if bm <= 8: return "moss_patch"
		if bm <= 10: return "grass_tuft"
		if bm == 11: return "daisy"
		if bm == 12: return "bluebell"
		return "wildflower"
	if biome == TerrainGenerator.BIOME_PLAINS:
		var pm := r_hash % 16
		if pm <= 6: return "grass_tuft"
		if pm == 7: return "daisy"
		if pm == 8: return "dandelion"
		if pm == 9: return "rose"
		if pm == 10: return "poppy"
		if pm == 11: return "lavender"
		if pm == 12: return "bluebell"
		return "wildflower"
	return "grass_tuft"


static func _append_ground_tracked(
	dict: Dictionary,
	records: Array[Dictionary],
	kind: String,
	tr: Transform3D,
	world_pos: Vector3,
	obj_key: String
) -> void:
	_append_tr(dict, kind, tr)
	var idx := (dict[kind] as Array).size() - 1
	var lbl := str(HollowFoliage.FLOWER_LABELS.get(kind, ""))
	if lbl.is_empty():
		match kind:
			"grass_tuft": lbl = "Grasbüschel"
			"fern": lbl = "Farn"
			"wildflower": lbl = "Wildblume"
			"reeds": lbl = "Schilf"
			"driftwood": lbl = "Treibholz"
			"glass_lotus": lbl = "Glas-Lotus"
			"ash_mound": lbl = "Aschehaufen"
			"mushroom_cluster": lbl = "Waldpilze"
			"moss_patch": lbl = "Moospolster"
			"fallen_leaves": lbl = "Laubhaufen"
			"twigs": lbl = "Zweige"
			"dry_shrub": lbl = "Trockenstrauch"
			"cactus_saguaro": lbl = "Saguaro-Kaktus"
			"cactus_barrel": lbl = "Kugelkaktus"
			"cactus_prickly": lbl = "Feigenkaktus"
			"dry_bush_desert": lbl = "Vertrockneter Wüstenbusch"
			"tumbleweed": lbl = "Steppenroller"
			_: lbl = kind.capitalize()
	var prio := 6 if kind == "grass_tuft" else (4 if kind == "fallen_leaves" or kind == "moss_patch" else 3)
	var sc_g := tr.basis.get_scale().x
	var col_radius := 0.0
	var col_height := 0.0
	var col_center := Vector3(tr.origin.x, world_pos.y, tr.origin.z)
	if kind == "dry_shrub" or kind == "dry_bush_desert":
		col_radius = clampf(0.48 * sc_g, 0.34, 0.72)
		col_height = clampf(0.92 * sc_g, 0.72, 1.35)
		col_center = Vector3(tr.origin.x, world_pos.y + col_height * 0.40, tr.origin.z)
	elif kind == "cactus_saguaro":
		col_radius = clampf(0.42 * sc_g, 0.32, 0.65)
		col_height = clampf(2.60 * sc_g, 1.90, 3.60)
		col_center = Vector3(tr.origin.x, world_pos.y + col_height * 0.45, tr.origin.z)
	elif kind == "cactus_barrel":
		col_radius = clampf(0.46 * sc_g, 0.34, 0.72)
		col_height = clampf(0.95 * sc_g, 0.72, 1.35)
		col_center = Vector3(tr.origin.x, world_pos.y + col_height * 0.40, tr.origin.z)
	elif kind == "cactus_prickly":
		col_radius = clampf(0.50 * sc_g, 0.36, 0.76)
		col_height = clampf(1.25 * sc_g, 0.90, 1.75)
		col_center = Vector3(tr.origin.x, world_pos.y + col_height * 0.42, tr.origin.z)
	elif kind == "tumbleweed":
		col_radius = clampf(0.40 * sc_g, 0.30, 0.62)
		col_height = clampf(0.78 * sc_g, 0.60, 1.10)
		col_center = Vector3(tr.origin.x, world_pos.y + col_height * 0.40, tr.origin.z)
	elif kind == "driftwood":
		col_radius = clampf(0.42 * sc_g, 0.30, 0.65)
		col_height = 0.65
		col_center = Vector3(tr.origin.x, world_pos.y + 0.22, tr.origin.z)
	records.append({
		"obj_key": obj_key,
		"world_pos": world_pos,
		"kind": kind,
		"label": lbl,
		"mmi_group": "ground",
		"inst_idx": idx,
		"priority": prio,
		"col_radius": col_radius,
		"col_height": col_height,
		"col_center": col_center,
		"picked": false
	})


static func _append_instanced_rock(
	dict: Dictionary,
	biome: int,
	r_hash: int,
	pos: Vector3,
	scale_mult: float,
	r_slope: float = 0.0,
	obj_key: String = "",
	rock_records: Array[Dictionary] = [],
	world_pos: Vector3 = Vector3.ZERO
) -> void:
	var rk: Dictionary = BiomeRockCatalog.pick_rock(biome, r_hash)
	var shape_key := str(rk["shape"])
	if shape_key == "slab_flat" and r_slope > 0.65:
		return
	var sc_xyz: Vector3 = rk["scale_xyz"]
	var rsc := (0.62 + float(r_hash % 68) * 0.015) * scale_mult
	var ryaw := float(r_hash % 360) * (PI / 180.0)
	var tr := Transform3D(Basis(Vector3.UP, ryaw).scaled(sc_xyz * rsc), pos)
	var col: Color = rk["color"]
	var em_a := clampf(float(rk["emissive_strength"]) * 0.5, 0.0, 1.0)
	var inst_col := Color(col.r, col.g, col.b, em_a)
	var inst_custom := Color(float(rk["roughness"]), float(rk["coat_amount"]), float(rk["coat_type"]), float(rk["emissive_hue"]))
	if not dict.has(shape_key):
		dict[shape_key] = []
	var arr: Array = dict[shape_key]
	arr.append({
		"transform": tr,
		"color": inst_col,
		"custom": inst_custom,
		"name": str(rk["name"]),
		"obj_key": obj_key
	})
	if not obj_key.is_empty():
		var ab := HollowRocks.get_collider_bounds(shape_key)
		var vis_top_y := pos.y + float(ab["max_y"]) * sc_xyz.y * rsc
		var ground_y := world_pos.y
		var col_radius := 0.0
		var col_height := 0.0
		var col_center := Vector3(pos.x, ground_y, pos.z)
		if vis_top_y > ground_y + 0.04:
			col_radius = clampf(maxf(float(ab["rx"]) * sc_xyz.x, float(ab["rz"]) * sc_xyz.z) * rsc * 0.90, 0.34, 2.55)
			var col_top := maxf(vis_top_y, ground_y + 0.58)
			var col_bot := ground_y - 0.15
			col_height = clampf(col_top - col_bot, 0.65, 4.50)
			col_center = Vector3(pos.x, (col_bot + col_top) * 0.5, pos.z)
		rock_records.append({
			"obj_key": obj_key,
			"local_pos": pos,
			"world_pos": world_pos,
			"shape_key": shape_key,
			"inst_idx": arr.size() - 1,
			"name": str(rk["name"]),
			"radius": clampf(maxf(sc_xyz.x, sc_xyz.z) * rsc * 0.85, 0.55, 1.65),
			"height": clampf(sc_xyz.y * rsc * 1.4, 0.65, 3.2),
			"col_radius": col_radius,
			"col_height": col_height,
			"col_center": col_center,
			"legacy": false,
			"broken": false
		})


static func _pick_rock_type(biome: int, sy: float, h: int) -> String:
	if sy <= float(TerrainGenerator.SEA_LEVEL + 2):
		return "flusskiesel" if (h % 2 == 0) else "schiefer"
	if biome == TerrainGenerator.BIOME_GIGANT or sy > 96.0:
		var m := h % 4
		return "granit" if m == 0 else ("basalt" if m == 1 else "felsen")
	var rm := h % 12
	if rm <= 4: return "felsen"      # klassisches Hauptgestein
	if rm == 5: return "granit"
	if rm == 6: return "basalt"
	if rm == 7: return "sandstein"
	if rm == 8: return "kalkstein"
	if rm == 9: return "schiefer"
	if rm == 10: return "felsen"
	return "granit"


static func _append_tr(dict: Dictionary, key: String, tr: Transform3D) -> void:
	if not dict.has(key):
		var arr: Array[Transform3D] = []
		dict[key] = arr
	dict[key].append(tr)


static func _sample_grid(density: PackedFloat32Array, dim: int, y_len: int, x: int, y: int, z: int) -> float:
	return density[clampi(y, 0, y_len - 1) * dim * dim + clampi(z, 0, dim - 1) * dim + clampi(x, 0, dim - 1)]


static func _emit_quad(
	indices: PackedInt32Array,
	col_faces: PackedVector3Array,
	verts: PackedVector3Array,
	desired_normal: Vector3,
	a: int, b: int, c: int, d: int,
	build_col: bool
) -> void:
	var pa := verts[a]
	var pb := verts[b]
	var pc := verts[c]
	var pd := verts[d]
	var tri_n := (pc - pa).cross(pb - pa) + (pd - pa).cross(pc - pa)
	if tri_n.dot(desired_normal) >= 0.0:
		indices.append(a); indices.append(b); indices.append(c)
		indices.append(a); indices.append(c); indices.append(d)
		if build_col:
			if (pb - pa).cross(pc - pa).length_squared() >= 1e-7:
				col_faces.append(pa); col_faces.append(pb); col_faces.append(pc)
			if (pc - pa).cross(pd - pa).length_squared() >= 1e-7:
				col_faces.append(pa); col_faces.append(pc); col_faces.append(pd)
	else:
		indices.append(a); indices.append(c); indices.append(b)
		indices.append(a); indices.append(d); indices.append(c)
		if build_col:
			if (pc - pa).cross(pb - pa).length_squared() >= 1e-7:
				col_faces.append(pa); col_faces.append(pc); col_faces.append(pb)
			if (pd - pa).cross(pc - pa).length_squared() >= 1e-7:
				col_faces.append(pa); col_faces.append(pd); col_faces.append(pc)


static func _build_subdivided_water(
	cx: int,
	cz: int,
	heights: PackedFloat32Array,
	dim: int,
	delta_cache: Dictionary,
	any_deltas: bool,
	surface_fluid_cols: Dictionary,
	generator: TerrainGenerator = null
) -> Array:
	var water_cap := float(TerrainGenerator.SEA_LEVEL) + 2.2
	var sea_y := float(TerrainGenerator.SEA_LEVEL) + 0.35 - WATER_DROP
	var base_wx_f := float(cx * CHUNK_SIZE)
	var base_wz_f := float(cz * CHUNK_SIZE)

	# Fast-Path fuer unveraenderte Chunks (keine zusaetzliche Laufzeit!)
	if not any_deltas and surface_fluid_cols.is_empty():
		var has_water := false
		for lz in CHUNK_SIZE:
			for lx in CHUNK_SIZE:
				if heights[(lz + 1) * dim + (lx + 1)] <= water_cap:
					has_water = true
					break
			if has_water:
				break
		if not has_water:
			return []

		var sub := 8
		var step := float(CHUNK_SIZE) / float(sub)
		var w_verts := PackedVector3Array()
		var w_norms := PackedVector3Array()
		var w_tans := PackedFloat32Array()
		var w_uvs := PackedVector2Array()
		var w_cols := PackedColorArray()
		var w_idx := PackedInt32Array()
		var corner_h := PackedFloat32Array()
		corner_h.resize((sub + 1) * (sub + 1))

		for gz in range(sub + 1):
			for gx in range(sub + 1):
				var lx := float(gx) * step
				var lz := float(gz) * step
				var hx := clampi(int(round(lx)) + 1, 0, dim - 1)
				var hz := clampi(int(round(lz)) + 1, 0, dim - 1)
				var sy := heights[hz * dim + hx]
				corner_h[gz * (sub + 1) + gx] = sy
				var depth := clampf((sea_y - sy) / 16.0, 0.0, 1.0)
				var flow := generator.sample_river_flow_fast(base_wx_f + lx, base_wz_f + lz) if (generator != null and sy <= water_cap) else Vector3.ZERO
				w_verts.append(Vector3(lx, sea_y, lz))
				w_norms.append(Vector3.UP)
				w_tans.append(1.0); w_tans.append(0.0); w_tans.append(0.0); w_tans.append(1.0)
				w_uvs.append(Vector2(lx / float(CHUNK_SIZE), lz / float(CHUNK_SIZE)))
				w_cols.append(Color(depth, 0.5 + 0.45 * flow.x, 0.5 + 0.45 * flow.y, clampf(flow.z, 0.0, 0.95)))

		var stride := sub + 1
		for gz in sub:
			for gx in sub:
				var i0 := gz * stride + gx
				var i1 := i0 + 1
				var i2 := i0 + stride + 1
				var i3 := i0 + stride
				if corner_h[i0] > water_cap and corner_h[i1] > water_cap and corner_h[i2] > water_cap and corner_h[i3] > water_cap:
					continue
				w_idx.append(i0); w_idx.append(i1); w_idx.append(i2)
				w_idx.append(i0); w_idx.append(i2); w_idx.append(i3)

		if w_idx.is_empty():
			return []

		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = w_verts
		arr[Mesh.ARRAY_NORMAL] = w_norms
		arr[Mesh.ARRAY_TANGENT] = w_tans
		arr[Mesh.ARRAY_TEX_UV] = w_uvs
		arr[Mesh.ARRAY_COLOR] = w_cols
		arr[Mesh.ARRAY_INDEX] = w_idx
		return arr

	# Bearbeiteter oder gefluteter Chunk: 1 m Aufloesung (sub=16) fuer nahtlose gegrabene Uferbuchten
	var base_wx := cx * CHUNK_SIZE
	var base_wz := cz * CHUNK_SIZE
	var sub_e := 16
	var stride_e := sub_e + 1
	var w_verts_e := PackedVector3Array()
	var w_norms_e := PackedVector3Array()
	var w_tans_e := PackedFloat32Array()
	var w_uvs_e := PackedVector2Array()
	var w_cols_e := PackedColorArray()
	var w_idx_e := PackedInt32Array()
	var corner_want := PackedByteArray()
	corner_want.resize(stride_e * stride_e)
	var any_want := false
	var y_bot := maxi(TerrainGenerator.SEA_LEVEL - 10, int(TerrainGenerator.WORLD_BEDROCK_Y) + 2)
	var y_cap_i := int(ceil(water_cap))

	for gz in range(stride_e):
		var wz := base_wz + gz
		var ncz := int(floor(float(wz) / float(CHUNK_SIZE)))
		var nlz := posmod(wz, CHUNK_SIZE)
		for gx in range(stride_e):
			var wx := base_wx + gx
			var ncx := int(floor(float(wx) / float(CHUNK_SIZE)))
			var nlx := posmod(wx, CHUNK_SIZE)
			var orig_sy := heights[(gz + 1) * dim + (gx + 1)]
			var eff_sy := orig_sy
			var want_w := (orig_sy <= water_cap)
			var col_k := Vector2i(wx, wz)
			if surface_fluid_cols.has(col_k):
				want_w = true
				eff_sy = minf(eff_sy, float(surface_fluid_cols[col_k]) - 0.35)

			if any_deltas:
				var ck := Vector2i(ncx, ncz)
				if delta_cache.has(ck):
					var dmap: Dictionary = delta_cache[ck]
					var y_top := mini(int(ceil(orig_sy)) + 1, y_cap_i)
					var found_air := false
					var lowest_air_y := 999
					for y_chk in range(y_top, y_bot - 1, -1):
						var l_idx := TerrainGenerator.local_index(nlx, y_chk, nlz)
						if dmap.has(l_idx):
							if int(dmap[l_idx]) == BlockRegistry.AIR:
								found_air = true
								lowest_air_y = y_chk
							elif found_air:
								break
					if found_air and lowest_air_y <= y_cap_i:
						if want_w:
							eff_sy = minf(eff_sy, float(lowest_air_y) - 0.35)
						elif lowest_air_y <= TerrainGenerator.SEA_LEVEL + 1:
							var near_water := false
							for dz_n in range(-2, 3):
								for dx_n in range(-2, 3):
									if dx_n == 0 and dz_n == 0:
										continue
									if absi(dx_n) + absi(dz_n) > 2:
										continue
									var h_ix := clampi(gx + 1 + dx_n, 0, dim - 1)
									var h_iz := clampi(gz + 1 + dz_n, 0, dim - 1)
									if heights[h_iz * dim + h_ix] <= water_cap:
										near_water = true
										break
								if near_water:
									break
							if near_water:
								want_w = true
								eff_sy = minf(eff_sy, float(lowest_air_y) - 0.35)

			if want_w:
				corner_want[gz * stride_e + gx] = 1
				any_want = true
			var depth_e := clampf((sea_y - eff_sy) / 16.0, 0.0, 1.0)
			var flow_e := generator.sample_river_flow_fast(float(wx), float(wz)) if (generator != null and want_w) else Vector3.ZERO
			w_verts_e.append(Vector3(float(gx), sea_y, float(gz)))
			w_norms_e.append(Vector3.UP)
			w_tans_e.append(1.0); w_tans_e.append(0.0); w_tans_e.append(0.0); w_tans_e.append(1.0)
			w_uvs_e.append(Vector2(float(gx) / float(CHUNK_SIZE), float(gz) / float(CHUNK_SIZE)))
			w_cols_e.append(Color(depth_e, 0.5 + 0.45 * flow_e.x, 0.5 + 0.45 * flow_e.y, clampf(flow_e.z, 0.0, 0.95)))

	if not any_want:
		return []

	for gz in sub_e:
		for gx in sub_e:
			var i0 := gz * stride_e + gx
			var i1 := i0 + 1
			var i2 := i0 + stride_e + 1
			var i3 := i0 + stride_e
			if corner_want[i0] == 0 and corner_want[i1] == 0 and corner_want[i2] == 0 and corner_want[i3] == 0:
				continue
			w_idx_e.append(i0); w_idx_e.append(i1); w_idx_e.append(i2)
			w_idx_e.append(i0); w_idx_e.append(i2); w_idx_e.append(i3)

	if w_idx_e.is_empty():
		return []

	var arr_e: Array = []
	arr_e.resize(Mesh.ARRAY_MAX)
	arr_e[Mesh.ARRAY_VERTEX] = w_verts_e
	arr_e[Mesh.ARRAY_NORMAL] = w_norms_e
	arr_e[Mesh.ARRAY_TANGENT] = w_tans_e
	arr_e[Mesh.ARRAY_TEX_UV] = w_uvs_e
	arr_e[Mesh.ARRAY_COLOR] = w_cols_e
	arr_e[Mesh.ARRAY_INDEX] = w_idx_e
	return arr_e


## Erzeugt glatte Wasserflaechen AUSSCHLIESSLICH innerhalb explizit geplanter Hoehlenteich-Becken (KEINE globale Ebene!).
## Der Rand reicht leicht bis in die ansteigende Felsboeschung (0.94 * r), sodass der Hoehlenfels das Ufer organisch zuschneidet.
static func _build_cave_water_arrays(cx: int, cz: int, chunk_regions: Array[Dictionary]) -> Array:
	var pools: Array[Dictionary] = []
	for reg in chunk_regions:
		if str(reg.get("kind", "")) == "cave_water_pool":
			pools.append(reg)
	if pools.is_empty():
		return []

	var base_wx := float(cx * CHUNK_SIZE)
	var base_wz := float(cz * CHUNK_SIZE)
	var c_max := float(CHUNK_SIZE)
	var w_verts := PackedVector3Array()
	var w_norms := PackedVector3Array()
	var w_tans := PackedFloat32Array()
	var w_uvs := PackedVector2Array()
	var w_cols := PackedColorArray()
	var w_idx := PackedInt32Array()

	const SEGS := 40
	const RINGS := 5

	for reg in pools:
		var c: Vector3 = reg["center"]
		var cx_l := c.x - base_wx
		var cz_l := c.z - base_wz
		var rx := maxf(1.0, float(reg.get("rx", 10.0)) * 0.94)
		var rz := maxf(1.0, float(reg.get("rz", 10.0)) * 0.94)
		var pool_y := float(reg.get("pool_y", 40.5))
		var floor_y := float(reg.get("floor_y", 37.2))
		var depth_norm := clampf((pool_y - floor_y) / 6.0, 0.28, 0.92)

		for ring in RINGS:
			var r0 := float(ring) / float(RINGS)
			var r1 := float(ring + 1) / float(RINGS)
			for s in SEGS:
				var a0 := float(s) * TAU / float(SEGS)
				var a1 := float(s + 1) * TAU / float(SEGS)
				var ca0 := cos(a0); var sa0 := sin(a0)
				var ca1 := cos(a1); var sa1 := sin(a1)
				var tris: Array = []
				if ring == 0:
					tris.append([
						Vector2(cx_l, cz_l),
						Vector2(cx_l + ca0 * rx * r1, cz_l + sa0 * rz * r1),
						Vector2(cx_l + ca1 * rx * r1, cz_l + sa1 * rz * r1),
					])
				else:
					var p00 := Vector2(cx_l + ca0 * rx * r0, cz_l + sa0 * rz * r0)
					var p10 := Vector2(cx_l + ca0 * rx * r1, cz_l + sa0 * rz * r1)
					var p11 := Vector2(cx_l + ca1 * rx * r1, cz_l + sa1 * rz * r1)
					var p01 := Vector2(cx_l + ca1 * rx * r0, cz_l + sa1 * rz * r0)
					tris.append([p00, p10, p11])
					tris.append([p00, p11, p01])
				for tri in tris:
					var poly := _clip_poly_to_chunk(tri, c_max)
					if poly.size() < 3:
						continue
					var base_i := w_verts.size()
					for pt2 in poly:
						var p: Vector2 = pt2
						var nx := (p.x - cx_l) / rx
						var nz := (p.y - cz_l) / rz
						var edge_t := clampf((1.0 - sqrt(nx * nx + nz * nz)) / 0.30, 0.0, 1.0)
						var d_pt := depth_norm * lerpf(0.28, 1.0, edge_t)
						w_verts.append(Vector3(p.x, pool_y, p.y))
						w_norms.append(Vector3.UP)
						w_tans.append(1.0); w_tans.append(0.0); w_tans.append(0.0); w_tans.append(1.0)
						w_uvs.append(Vector2(p.x / c_max, p.y / c_max))
						w_cols.append(Color(d_pt, 1.0, 0.0, 1.0))
					for k in range(1, poly.size() - 1):
						w_idx.append(base_i)
						w_idx.append(base_i + k)
						w_idx.append(base_i + k + 1)

	if w_idx.is_empty():
		return []

	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = w_verts
	arr[Mesh.ARRAY_NORMAL] = w_norms
	arr[Mesh.ARRAY_TANGENT] = w_tans
	arr[Mesh.ARRAY_TEX_UV] = w_uvs
	arr[Mesh.ARRAY_COLOR] = w_cols
	arr[Mesh.ARRAY_INDEX] = w_idx
	return arr


static func _clip_poly_to_chunk(poly_in: Array, c_max: float) -> Array:
	var poly := poly_in
	for edge in 4:
		if poly.is_empty():
			return poly
		var out: Array = []
		var prev: Vector2 = poly[poly.size() - 1]
		var prev_in := _inside_chunk_edge(prev, edge, c_max)
		for curr_v in poly:
			var curr: Vector2 = curr_v
			var curr_in := _inside_chunk_edge(curr, edge, c_max)
			if curr_in:
				if not prev_in:
					out.append(_intersect_chunk_edge(prev, curr, edge, c_max))
				out.append(curr)
			elif prev_in:
				out.append(_intersect_chunk_edge(prev, curr, edge, c_max))
			prev = curr
			prev_in = curr_in
		poly = out
	return poly


static func _inside_chunk_edge(p: Vector2, edge: int, c_max: float) -> bool:
	match edge:
		0: return p.x >= 0.0
		1: return p.x <= c_max
		2: return p.y >= 0.0
		_: return p.y <= c_max


static func _intersect_chunk_edge(a: Vector2, b: Vector2, edge: int, c_max: float) -> Vector2:
	var t := 0.0
	match edge:
		0:
			t = (0.0 - a.x) / (b.x - a.x) if absf(b.x - a.x) > 1e-6 else 0.0
		1:
			t = (c_max - a.x) / (b.x - a.x) if absf(b.x - a.x) > 1e-6 else 0.0
		2:
			t = (0.0 - a.y) / (b.y - a.y) if absf(b.y - a.y) > 1e-6 else 0.0
		_:
			t = (c_max - a.y) / (b.y - a.y) if absf(b.y - a.y) > 1e-6 else 0.0
	return a.lerp(b, clampf(t, 0.0, 1.0))


static func _accum_biome_packed_pair(bid: int, w: float, out_w: Array) -> void:
	match bid:
		TerrainGenerator.BIOME_GLIMMER:
			out_w[0] = clampf(float(out_w[0]) + w, 0.0, 1.0)
		TerrainGenerator.BIOME_CRYSTAL_SHORE:
			out_w[2] = clampf(float(out_w[2]) + w, 0.0, 1.0)
			out_w[0] = clampf(float(out_w[0]) + w, 0.0, 1.0)
		TerrainGenerator.BIOME_FUTURO:
			out_w[1] = clampf(float(out_w[1]) + w, 0.0, 1.0)
		TerrainGenerator.BIOME_ASH_FOREST, TerrainGenerator.BIOME_ASH_BORDER:
			out_w[3] = clampf(float(out_w[3]) + w, 0.0, 1.0)
		TerrainGenerator.BIOME_SAND_MOUNTAIN, TerrainGenerator.BIOME_STEPPE:
			out_w[4] = clampf(float(out_w[4]) + w, 0.0, 1.0)
		TerrainGenerator.BIOME_DWARF_FOREST:
			out_w[5] = clampf(float(out_w[5]) + w, 0.0, 1.0)


static func _pack_biome_from_v4(mv: Vector4, out_arr: Array) -> void:
	var b1 := int(mv.x)
	var b2 := int(mv.y)
	var bt := mv.z
	# Fast-Path fuer die 12 Standard-Biome fernab von Spezialbiom-Grenzen: alle 6 Gewichte = 0!
	var b1_special := (
		b1 == TerrainGenerator.BIOME_GLIMMER
		or b1 == TerrainGenerator.BIOME_CRYSTAL_SHORE
		or b1 == TerrainGenerator.BIOME_FUTURO
		or b1 == TerrainGenerator.BIOME_ASH_FOREST
		or b1 == TerrainGenerator.BIOME_ASH_BORDER
		or b1 == TerrainGenerator.BIOME_SAND_MOUNTAIN
		or b1 == TerrainGenerator.BIOME_STEPPE
		or b1 == TerrainGenerator.BIOME_DWARF_FOREST
	)
	var b2_special := (b2 != b1 and bt < 0.998) and (
		b2 == TerrainGenerator.BIOME_GLIMMER
		or b2 == TerrainGenerator.BIOME_CRYSTAL_SHORE
		or b2 == TerrainGenerator.BIOME_FUTURO
		or b2 == TerrainGenerator.BIOME_ASH_FOREST
		or b2 == TerrainGenerator.BIOME_ASH_BORDER
		or b2 == TerrainGenerator.BIOME_SAND_MOUNTAIN
		or b2 == TerrainGenerator.BIOME_STEPPE
		or b2 == TerrainGenerator.BIOME_DWARF_FOREST
	)
	if not b1_special and not b2_special:
		out_arr[0] = Vector2.ZERO
		out_arr[1] = Vector2.ZERO
		out_arr[2] = 0.0
		return
	var w1 := 0.5 + 0.5 * bt
	var w2 := 0.5 - 0.5 * bt
	var w_glim := 0.0
	var w_fut := 0.0
	var w_crys := 0.0
	var w_ash := 0.0
	var w_sm := 0.0
	var w_df := 0.0
	match b1:
		TerrainGenerator.BIOME_GLIMMER: w_glim = clampf(w_glim + w1, 0.0, 1.0)
		TerrainGenerator.BIOME_CRYSTAL_SHORE:
			w_crys = clampf(w_crys + w1, 0.0, 1.0)
			w_glim = clampf(w_glim + w1, 0.0, 1.0)
		TerrainGenerator.BIOME_FUTURO: w_fut = clampf(w_fut + w1, 0.0, 1.0)
		TerrainGenerator.BIOME_ASH_FOREST, TerrainGenerator.BIOME_ASH_BORDER: w_ash = clampf(w_ash + w1, 0.0, 1.0)
		TerrainGenerator.BIOME_SAND_MOUNTAIN, TerrainGenerator.BIOME_STEPPE: w_sm = clampf(w_sm + w1, 0.0, 1.0)
		TerrainGenerator.BIOME_DWARF_FOREST: w_df = clampf(w_df + w1, 0.0, 1.0)
	if b2_special and w2 > 0.001:
		match b2:
			TerrainGenerator.BIOME_GLIMMER: w_glim = clampf(w_glim + w2, 0.0, 1.0)
			TerrainGenerator.BIOME_CRYSTAL_SHORE:
				w_crys = clampf(w_crys + w2, 0.0, 1.0)
				w_glim = clampf(w_glim + w2, 0.0, 1.0)
			TerrainGenerator.BIOME_FUTURO: w_fut = clampf(w_fut + w2, 0.0, 1.0)
			TerrainGenerator.BIOME_ASH_FOREST, TerrainGenerator.BIOME_ASH_BORDER: w_ash = clampf(w_ash + w2, 0.0, 1.0)
			TerrainGenerator.BIOME_SAND_MOUNTAIN, TerrainGenerator.BIOME_STEPPE: w_sm = clampf(w_sm + w2, 0.0, 1.0)
			TerrainGenerator.BIOME_DWARF_FOREST: w_df = clampf(w_df + w2, 0.0, 1.0)
	out_arr[0] = Vector2(w_glim, w_fut)
	out_arr[1] = Vector2(w_crys, -w_df if w_df > w_ash else w_ash)
	out_arr[2] = w_sm


static func _sample_biome_packed(generator: TerrainGenerator, wx: float, wz: float, out_arr: Array) -> void:
	_pack_biome_from_v4(generator.sample_macro_biome_fast_v4(wx, wz), out_arr)


## Ultra-schneller Distant-Chunk-LOD (LOD 1 = 2x2 m, LOD 2 = 4x4 m) mit Rand-Schuerze gegen Risse!
## Spart 85-95 % CPU-Zeit bei entfernten Chunks (> 96 m) -> Horizont fuellt sich in wenigen Sekunden.
static func _build_lod_chunk(
	cx: int,
	cz: int,
	generator: TerrainGenerator,
	delta_storage: DeltaStorage,
	lod_level: int
) -> Dictionary:
	var step := 2 if lod_level <= 1 else 4
	var cells := CHUNK_SIZE / step
	var grid_w := cells + 1
	var sample_dim := cells + 3 # 1-Zellen-Rand fuer exakte Rand-Normalen
	var base_wx := cx * CHUNK_SIZE
	var base_wz := cz * CHUNK_SIZE
	var ent_pos := generator.get_hollow_entrance_pos()

	var h_coarse := PackedFloat32Array()
	h_coarse.resize(sample_dim * sample_dim)
	var b_coarse := PackedInt32Array()
	b_coarse.resize(sample_dim * sample_dim)
	var b2_coarse := PackedInt32Array()
	b2_coarse.resize(sample_dim * sample_dim)
	var bt_coarse := PackedFloat32Array()
	bt_coarse.resize(sample_dim * sample_dim)
	var trees_by_species: Dictionary = {}
	var ground_by_type: Dictionary = {}
	var rocks_instanced: Dictionary = {}
	var dummy_rock_recs: Array[Dictionary] = []
	var dummy_ground_recs: Array[Dictionary] = []

	for gz in sample_dim:
		var wz := base_wz + (gz - 1) * step
		var fwz_s := float(wz) - 0.5
		var row_off := gz * sample_dim
		for gx in sample_dim:
			var wx := base_wx + (gx - 1) * step
			var fwx_s := float(wx) - 0.5
			var sv := generator.sample_surface_fast_v4(fwx_s, fwz_s)
			var sy: float = sv.x
			if delta_storage != null:
				sy = clampf(sy + delta_storage.get_height_delta(wx, wz), 12.0, 244.0)
			var idx_s := row_off + gx
			h_coarse[idx_s] = sy
			b_coarse[idx_s] = int(sv.y)
			b2_coarse[idx_s] = int(sv.z)
			bt_coarse[idx_s] = sv.w

	# 4x4 Grobraster fuer Biom & Wald-Dichte direkt aus dem bereits abgetasteten Coarse-Grid (0 extra get_column_info()-Aufrufe!)
	var bio_grid := PackedInt32Array()
	bio_grid.resize(16)
	var fval_grid := PackedFloat32Array()
	fval_grid.resize(16)
	var b_stride_step := 2 if lod_level <= 1 else 1
	for bz in 4:
		var swz := base_wz + bz * 4 + 2
		var sg_bz := mini(sample_dim - 2, bz * b_stride_step + 1)
		for bx in 4:
			var swx := base_wx + bx * 4 + 2
			var sg_bx := mini(sample_dim - 2, bx * b_stride_step + 1)
			var bi_idx := bz * 4 + bx
			bio_grid[bi_idx] = b_coarse[sg_bz * sample_dim + sg_bx]
			fval_grid[bi_idx] = generator._forest_noise.get_noise_2d(float(swx), float(swz))

	var inv_step := 1.0 / float(step)
	var sea_f := float(TerrainGenerator.SEA_LEVEL)
	for lz in CHUNK_SIZE:
		var wz := base_wz + lz
		var fz := float(lz) + 0.5
		var fwz := float(wz) + 0.5
		var v_coord := (fz + 0.5) * inv_step
		var v_i := clampi(int(floor(v_coord)), 0, cells - 1)
		var v_f := clampf(v_coord - float(v_i), 0.0, 1.0)
		var sg_z0 := v_i + 1
		var row_z0 := sg_z0 * sample_dim
		var row_z1 := (sg_z0 + 1) * sample_dim
		var b_row := (lz >> 2) * 4
		for lx in CHUNK_SIZE:
			var wx := base_wx + lx
			var fx := float(lx) + 0.5
			var fwx := float(wx) + 0.5
			var e_dx := fwx - ent_pos.x
			var e_dz := fwz - ent_pos.z
			if (e_dx * e_dx + e_dz * e_dz) < 14.0 * 14.0 or StructureCatalog.is_inside_clear_zone(fwx, fwz):
				continue

			var u_coord := (fx + 0.5) * inv_step
			var u_i := clampi(int(floor(u_coord)), 0, cells - 1)
			var u_f := clampf(u_coord - float(u_i), 0.0, 1.0)
			var sg_x0 := u_i + 1
			var h00 := h_coarse[row_z0 + sg_x0]
			var h10 := h_coarse[row_z0 + sg_x0 + 1]
			var h01 := h_coarse[row_z1 + sg_x0]
			var h11 := h_coarse[row_z1 + sg_x0 + 1]
			var sy := lerpf(lerpf(h00, h10, u_f), lerpf(h01, h11, u_f), v_f)
			if sy < sea_f - 0.6:
				continue
			var slope_x := absf(h10 - h00) * inv_step
			var slope_z := absf(h01 - h00) * inv_step
			var local_slope := maxf(slope_x, slope_z)
			var bi_idx := b_row + (lx >> 2)
			var biome := bio_grid[bi_idx]
			if biome == TerrainGenerator.BIOME_OCEAN:
				continue
			var sy_i := int(round(sy))
			var h_hash := WorldSeed.hash_2d(wx, wz, generator.world_seed.tree_seed)
			var r_hash := WorldSeed.hash_2d(wx + 31, wz - 17, generator.world_seed.detail_seed)

			# 1) 100 % identische Baum-Verteilung (kein 1/4- oder 1/16-Nachpoppen mehr!)
			var has_tree_here := false
			if lx >= 2 and lx <= 13 and lz >= 2 and lz <= 13 and (lx % 3 == 0 or lz % 3 == 0) and sy_i >= TerrainGenerator.SEA_LEVEL + 3 and sy_i <= TerrainGenerator.SEA_LEVEL + 28 and sy >= sea_f + 1.5 and sy <= 112.0 and local_slope <= 1.25:
				var allows_trees := (
					biome == TerrainGenerator.BIOME_FOREST
					or biome == TerrainGenerator.BIOME_BEECH_FOREST
					or biome == TerrainGenerator.BIOME_DWARF_FOREST
					or biome == TerrainGenerator.BIOME_GLIMMER
					or biome == TerrainGenerator.BIOME_ASH_FOREST
					or biome == TerrainGenerator.BIOME_ASH_BORDER
					or biome == TerrainGenerator.BIOME_FUTURO
				)
				if allows_trees:
					var chance_mod := 13 if fval_grid[bi_idx] > 0.14 else 17
					if biome == TerrainGenerator.BIOME_FUTURO:
						chance_mod = 29
					elif biome == TerrainGenerator.BIOME_DWARF_FOREST:
						chance_mod = 11
					elif biome == TerrainGenerator.BIOME_GLIMMER or biome == TerrainGenerator.BIOME_ASH_FOREST:
						chance_mod = 15
					if (h_hash % chance_mod) == 0:
						has_tree_here = true
						var species := _pick_tree_species(biome, sy, h_hash)
						if species != "futuro_pylon" or (biome == TerrainGenerator.BIOME_FUTURO and sy <= sea_f + 20.0 and local_slope <= 0.65):
							var obj_key := DeltaStorage.object_key(Vector3(fwx, float(sy_i) - 0.55, fwz))
							if delta_storage == null or not delta_storage.is_tree_chopped(obj_key):
								var sc_y := 0.78 + float(h_hash % 42) * 0.014
								var sc_xz := 0.80 + float((h_hash >> 4) % 34) * 0.013
								var yaw := float(h_hash % 360) * (PI / 180.0)
								_append_tr(trees_by_species, species, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc_xz, sc_y, sc_xz)), Vector3(fx, sy - 0.55, fz)))

			# 2) Strand-Kristalle, Buesche & Schilf (gleichzeitig mit dem Terrain!)
			if not has_tree_here:
				if biome == TerrainGenerator.BIOME_CRYSTAL_SHORE and sy >= sea_f + 0.1 and sy <= sea_f + 2.8:
					if (r_hash % 29) == 0 and local_slope <= 1.2:
						var cyaw := float(r_hash % 360) * (PI / 180.0)
						var csc := 0.78 + float(r_hash % 35) * 0.016
						_append_tr(trees_by_species, "crystal_spire_shore", Transform3D(Basis(Vector3.UP, cyaw).scaled(Vector3.ONE * csc), Vector3(fx, sy - 0.72, fz)))
				elif (biome == TerrainGenerator.BIOME_FOREST or biome == TerrainGenerator.BIOME_BEECH_FOREST or biome == TerrainGenerator.BIOME_DWARF_FOREST or biome == TerrainGenerator.BIOME_PLAINS) and sy >= sea_f + 2.0 and sy <= 104.0 and (r_hash % 19) == 0 and local_slope <= 1.15:
					var b_sp := "bush" if (r_hash % 3 != 0) else "sapling"
					var bsc := 0.75 + float(r_hash % 42) * 0.016
					var byaw := float(r_hash % 360) * (PI / 180.0)
					_append_tr(trees_by_species, b_sp, Transform3D(Basis(Vector3.UP, byaw).scaled(Vector3.ONE * bsc), Vector3(fx, sy - 0.42, fz)))
				elif biome == TerrainGenerator.BIOME_SHORE and sy >= sea_f - 0.6 and sy <= sea_f + 2.2 and local_slope <= 1.4 and (r_hash % 7) == 0:
					var sh_kind := "reeds" if sy <= sea_f + 1.2 else "grass_tuft"
					var ryaw := float(r_hash % 360) * (PI / 180.0)
					_append_ground_tracked(ground_by_type, dummy_ground_recs, sh_kind, Transform3D(Basis(Vector3.UP, ryaw), Vector3(fx, sy - 0.25, fz)), Vector3(fwx, sy, fwz), "")

			# 3) Sichtbare Bodenflora (Gras, Kakteen, Trockenbuesche, Glas-Lotus, Moos — kein ploetzliches Gras-Aufpoppen!)
			if sy >= sea_f + 0.8 and sy <= 106.0 and local_slope <= 0.82:
				var gp_kind := ""
				var gp_sc := 1.0
				var gp_y_off := -0.22
				if biome == TerrainGenerator.BIOME_GLIMMER:
					if (r_hash % 5) == 0:
						gp_kind = "glass_lotus"; gp_sc = 0.85 + float(r_hash % 48) * 0.016; gp_y_off = -0.18
				elif biome == TerrainGenerator.BIOME_ASH_FOREST:
					if (r_hash % 6) == 0:
						gp_kind = "dead_rose" if ((r_hash / 6) % 2 == 0) else "ash_mound"; gp_sc = 0.82 + float(r_hash % 48) * 0.016; gp_y_off = -0.22
				elif biome == TerrainGenerator.BIOME_FUTURO:
					if (r_hash % 13) == 0:
						gp_kind = "dead_rose" if (r_hash % 3 == 0) else "grass_tuft"; gp_sc = 0.78 + float(r_hash % 30) * 0.014; gp_y_off = -0.22
				elif biome == TerrainGenerator.BIOME_SAND_MOUNTAIN:
					if (r_hash % 19) == 0:
						var ds_m := (r_hash / 19) % 10
						if ds_m <= 1:
							gp_kind = "cactus_saguaro"; gp_sc = 0.90 + float(r_hash % 36) * 0.012; gp_y_off = -0.14
						elif ds_m <= 3:
							gp_kind = "cactus_barrel"; gp_sc = 0.88 + float(r_hash % 34) * 0.012; gp_y_off = -0.12
						elif ds_m <= 5:
							gp_kind = "cactus_prickly"; gp_sc = 0.85 + float(r_hash % 34) * 0.012; gp_y_off = -0.12
						elif ds_m <= 7:
							gp_kind = "dry_bush_desert"; gp_sc = 0.90 + float(r_hash % 38) * 0.012; gp_y_off = -0.14
						else:
							gp_kind = "tumbleweed"; gp_sc = 0.85 + float(r_hash % 32) * 0.012; gp_y_off = -0.10
				elif biome == TerrainGenerator.BIOME_STEPPE:
					if (r_hash % 13) == 0:
						var st_m := (r_hash / 13) % 8
						if st_m == 0:
							gp_kind = "cactus_prickly"; gp_sc = 0.85 + float(r_hash % 30) * 0.012; gp_y_off = -0.12
						elif st_m <= 2:
							gp_kind = "dry_bush_desert"; gp_sc = 0.90 + float(r_hash % 35) * 0.012; gp_y_off = -0.14
						elif st_m == 3:
							gp_kind = "tumbleweed"; gp_sc = 0.82 + float(r_hash % 30) * 0.012; gp_y_off = -0.10
						else:
							gp_kind = "grass_tuft"; gp_sc = 0.82 + float(r_hash % 44) * 0.014; gp_y_off = -0.22
				elif biome == TerrainGenerator.BIOME_DWARF_FOREST:
					if (r_hash % 4) == 0:
						gp_kind = "moss_patch" if ((r_hash % 10) <= 5) else "mushroom_cluster"
						gp_sc = 0.82 + float(r_hash % 46) * 0.014; gp_y_off = -0.18
				else:
					var cluster_n := sin(fwx * 0.09 + fwz * 0.06) + cos(fwx * 0.05 - fwz * 0.11)
					if cluster_n > -0.75 and ((r_hash % 3) == 0 or (cluster_n > 0.45 and (r_hash % 2) == 0)):
						# Draw-Call-optimiert auf Distanz: Primaer Gras & Farn statt 10 Mini-Einzelblumen-MMIs pro Fern-Chunk
						gp_kind = "fern" if ((r_hash % 7) == 0 and (biome == TerrainGenerator.BIOME_FOREST or biome == TerrainGenerator.BIOME_BEECH_FOREST)) else "grass_tuft"
						gp_sc = 0.82 + float(r_hash % 52) * 0.014; gp_y_off = -0.24
				if not gp_kind.is_empty():
					var gp_py := sy - 0.06 + (gp_y_off + 0.14)
					var gp_yaw := float(r_hash % 360) * (PI / 180.0)
					_append_ground_tracked(ground_by_type, dummy_ground_recs, gp_kind, Transform3D(Basis(Vector3.UP, gp_yaw).scaled(Vector3.ONE * gp_sc), Vector3(fx, gp_py, fz)), Vector3(fwx, sy, fwz), "")

			# 4) Haupt-Biomfelsen (ohne kleine Satelliten-Kiesel fuer geringe Draw-Calls auf Distanz)
			var rock_mod := 89 if biome == TerrainGenerator.BIOME_SAND_MOUNTAIN else 29
			if sy >= sea_f + 0.5 and (r_hash % rock_mod) == 0 and local_slope <= 0.78:
				var sand_extra := 0.38 if biome == TerrainGenerator.BIOME_SAND_MOUNTAIN else 0.0
				var sink := 1.05 + local_slope * 0.60 + sand_extra
				var rk_key := DeltaStorage.object_key(Vector3(fwx, sy - sink, fwz))
				if delta_storage == null or not delta_storage.is_rock_broken(rk_key):
					_append_instanced_rock(rocks_instanced, biome, r_hash, Vector3(fx, sy - sink, fz), 1.0, local_slope, rk_key, dummy_rock_recs, Vector3(fwx, sy, fwz))

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var indices := PackedInt32Array()
	var bw_scratch: Array = [Vector2.ZERO, Vector2.ZERO, 0.0]

	var inv_2step := 1.0 / float(step * 2)
	for gz in grid_w:
		var sg_z := gz + 1
		var vz := float(gz * step) - 0.5
		for gx in grid_w:
			var sg_x := gx + 1
			var vx := float(gx * step) - 0.5
			var s_idx := sg_z * sample_dim + sg_x
			var vy := h_coarse[s_idx]
			var h_l := h_coarse[s_idx - 1]
			var h_r := h_coarse[s_idx + 1]
			var h_u := h_coarse[s_idx - sample_dim]
			var h_d := h_coarse[s_idx + sample_dim]
			var norm := Vector3((h_l - h_r) * inv_2step, 1.0, (h_u - h_d) * inv_2step).normalized()
			_pack_biome_from_v4(Vector4(float(b_coarse[s_idx]), float(b2_coarse[s_idx]), bt_coarse[s_idx], 0.0), bw_scratch)
			verts.append(Vector3(vx, vy, vz))
			norms.append(norm)
			uvs.append(bw_scratch[0])
			uv2s.append(bw_scratch[1])
			cols.append(Color(0.0, 0.0, 0.0, float(bw_scratch[2])))

	for gz in cells:
		var row_a := gz * grid_w
		var row_b := (gz + 1) * grid_w
		for gx in cells:
			var a := row_a + gx
			var b := row_a + gx + 1
			var c := row_b + gx + 1
			var d := row_b + gx
			indices.append(a); indices.append(b); indices.append(c)
			indices.append(a); indices.append(c); indices.append(d)

	# Tiefe Abwaerts-Schuerze an allen 4 Chunk-Kanten (verhindert jegliche Risse an LOD0/LOD1/LOD2-Uebergaengen!)
	var skirt_drop := 2.0 if lod_level <= 1 else 3.6
	var edge_rings: Array = [
		[], [], [], []
	]
	for i in grid_w:
		edge_rings[0].append(i)                                # Nord (z = 0)
		edge_rings[1].append(cells * grid_w + (grid_w - 1 - i)) # Sued (z = 16)
		edge_rings[2].append(i * grid_w + cells)               # Ost  (x = 16)
		edge_rings[3].append((grid_w - 1 - i) * grid_w)        # West (x = 0)
	for ring_v in edge_rings:
		var ring: Array = ring_v
		var skirt_start := verts.size()
		for k in ring.size():
			var src_i: int = int(ring[k])
			var sv := verts[src_i]
			verts.append(Vector3(sv.x, sv.y - skirt_drop, sv.z))
			norms.append(norms[src_i])
			uvs.append(uvs[src_i])
			uv2s.append(uv2s[src_i])
			cols.append(cols[src_i])
		for k in ring.size() - 1:
			var t0: int = int(ring[k])
			var t1: int = int(ring[k + 1])
			var b0 := skirt_start + k
			var b1 := skirt_start + k + 1
			indices.append(t0); indices.append(b0); indices.append(b1)
			indices.append(t0); indices.append(b1); indices.append(t1)

	var solid_arrays: Array = []
	if not verts.is_empty() and not indices.is_empty():
		solid_arrays.resize(Mesh.ARRAY_MAX)
		solid_arrays[Mesh.ARRAY_VERTEX] = verts
		solid_arrays[Mesh.ARRAY_NORMAL] = norms
		solid_arrays[Mesh.ARRAY_TEX_UV] = uvs
		solid_arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		solid_arrays[Mesh.ARRAY_COLOR] = cols
		solid_arrays[Mesh.ARRAY_INDEX] = indices

	var water_arrays := _build_lod_water(h_coarse, sample_dim, cells, step, cx, cz, generator)

	return {
		"coord": Vector2i(cx, cz),
		"solid_arrays": solid_arrays,
		"water_arrays": water_arrays,
		"cave_water_arrays": [],
		"underground_regions": [],
		"collision_faces": PackedVector3Array(),
		"trees_by_species": trees_by_species,
		"ground_by_type": ground_by_type,
		"rocks_by_type": {},
		"rocks_instanced": rocks_instanced,
		"tree_colliders": [],
		"tree_records": [],
		"bush_records": [],
		"rock_records": [],
		"ground_records": [],
		"crystals": [],
		"crystal_records": [],
		"fire_cave_lights": [],
		"ore_nodes": [],
		"treasure_nodes": [],
		"unbreakable_nodes": [],
		"heights": PackedFloat32Array(),
		"has_underground": false,
		"lod_level": lod_level,
		"unified_surface_props": true
	}


static func _build_lod_water(
	h_coarse: PackedFloat32Array,
	sample_dim: int,
	cells: int,
	step: int,
	cx: int = 0,
	cz: int = 0,
	generator: TerrainGenerator = null
) -> Array:
	var sea_y := float(TerrainGenerator.SEA_LEVEL) + 0.35 - WATER_DROP
	var water_cap := sea_y + 2.6
	var stride := cells + 1
	var corner_want := PackedByteArray()
	corner_want.resize(stride * stride)
	var any_want := false
	var base_wx_f := float(cx * CHUNK_SIZE)
	var base_wz_f := float(cz * CHUNK_SIZE)

	var w_verts := PackedVector3Array()
	var w_norms := PackedVector3Array()
	var w_tans := PackedFloat32Array()
	var w_uvs := PackedVector2Array()
	var w_cols := PackedColorArray()
	var w_idx := PackedInt32Array()

	for gz in stride:
		var sg_z := gz + 1
		var fz := float(gz * step)
		for gx in stride:
			var sg_x := gx + 1
			var fx := float(gx * step)
			var sy := h_coarse[sg_z * sample_dim + sg_x]
			if sy <= water_cap:
				corner_want[gz * stride + gx] = 1
				any_want = true
			var depth_e := clampf((sea_y - sy) / 16.0, 0.0, 1.0)
			var flow_e := generator.sample_river_flow_fast(base_wx_f + fx, base_wz_f + fz) if (generator != null and sy <= water_cap) else Vector3.ZERO
			w_verts.append(Vector3(fx, sea_y, fz))
			w_norms.append(Vector3.UP)
			w_tans.append(1.0); w_tans.append(0.0); w_tans.append(0.0); w_tans.append(1.0)
			w_uvs.append(Vector2(fx / float(CHUNK_SIZE), fz / float(CHUNK_SIZE)))
			w_cols.append(Color(depth_e, 0.5 + 0.45 * flow_e.x, 0.5 + 0.45 * flow_e.y, clampf(flow_e.z, 0.0, 0.95)))

	if not any_want:
		return []

	for gz in cells:
		for gx in cells:
			var i0 := gz * stride + gx
			var i1 := i0 + 1
			var i2 := i0 + stride + 1
			var i3 := i0 + stride
			if corner_want[i0] == 0 and corner_want[i1] == 0 and corner_want[i2] == 0 and corner_want[i3] == 0:
				continue
			w_idx.append(i0); w_idx.append(i1); w_idx.append(i2)
			w_idx.append(i0); w_idx.append(i2); w_idx.append(i3)

	if w_idx.is_empty():
		return []

	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = w_verts
	arr[Mesh.ARRAY_NORMAL] = w_norms
	arr[Mesh.ARRAY_TANGENT] = w_tans
	arr[Mesh.ARRAY_TEX_UV] = w_uvs
	arr[Mesh.ARRAY_COLOR] = w_cols
	arr[Mesh.ARRAY_INDEX] = w_idx
	return arr


