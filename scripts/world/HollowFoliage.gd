class_name HollowFoliage
extends RefCounted

## Prozedurale 3D-Vegetation fuer Umbrakar: Hollow (v0.8.0).
## Echte 2-Surface-Meshes:
##   Surface 0: verjuengte, gebogene 8-seitige Staemme, Wurzeln & Aeste mit 1K CC0-Rinden-PBR (oder Kristall/Metall/Kohle)
##   Surface 1: geschichtete, leicht gebogene Alpha-Cutout-Blatt-/Nadelkarten (oder Glasprismen/Glut/Cyan-Baender)
## 14 echte benannte Baumarten + 3 Klein/Tot + 4 exklusive Biom-Strukturen = 21 Eintraege + 8 benannte Blumen.

const REAL_TREE_SPECIES := [
	"spruce", "fir", "pine", "larch", "cedar",
	"beech", "oak", "birch", "maple", "ash_tree", "alder", "willow", "linden", "chestnut"
]
const CONIFER_TREES := ["spruce", "fir", "pine", "larch", "cedar"]
const BROADLEAF_TREES := ["beech", "oak", "birch", "maple", "ash_tree", "alder", "willow", "linden", "chestnut"]
const EXCLUSIVE_FLORA_TREES := ["glass_tree", "charred_tree", "futuro_pylon", "crystal_spire_shore"]

const TREE_SPECIES := [
	"spruce", "fir", "pine", "larch", "cedar",
	"beech", "oak", "birch", "maple", "ash_tree", "alder", "willow", "linden", "chestnut",
	"dead_tree", "sapling", "bush",
	"glass_tree", "charred_tree", "futuro_pylon", "crystal_spire_shore",
	"dwarf_oak", "dwarf_birch", "dwarf_pine", "ancient_gnarled",
	"burned_tree", "decayed_tree", "stump", "fallen_log", "root_cluster"
]
const TREE_LABELS := {
	"spruce": "Fichte",
	"fir": "Tanne",
	"pine": "Kiefer",
	"larch": "Lärche",
	"cedar": "Zeder",
	"beech": "Buche",
	"oak": "Eiche",
	"birch": "Birke",
	"maple": "Ahorn",
	"ash_tree": "Esche",
	"alder": "Erle",
	"willow": "Weide",
	"linden": "Linde",
	"chestnut": "Kastanie",
	"dead_tree": "Abgestorbener Baum",
	"sapling": "Setzling",
	"bush": "Busch",
	"glass_tree": "Glimmer-Glaspflanze",
	"charred_tree": "Verkohlter Baum",
	"futuro_pylon": "Futuro-Monolith",
	"crystal_spire_shore": "Strand-Kristall",
	"dwarf_oak": "Zwergeneiche",
	"dwarf_birch": "Zwergenbirke",
	"dwarf_pine": "Zwergenkiefer",
	"ancient_gnarled": "Uralter Knorrenbaum",
	"burned_tree": "Verbrannter Baum",
	"decayed_tree": "Vermoderter Baum",
	"stump": "Baumstumpf",
	"fallen_log": "Liegender Stamm",
	"root_cluster": "Wurzelwerk"
}

const FLOWER_TYPES := [
	"daisy", "rose", "dead_rose", "bluebell", "dandelion", "lavender", "poppy", "crystal_blossom"
]
const FLOWER_LABELS := {
	"daisy": "Gänseblümchen",
	"rose": "Rose",
	"dead_rose": "Abgestorbene Rose",
	"bluebell": "Glockenblume",
	"dandelion": "Löwenzahn",
	"lavender": "Lavendel",
	"poppy": "Mohnblume",
	"crystal_blossom": "Kristallblüte"
}

const GROUND_TYPES := [
	"grass_tuft", "fern", "wildflower", "reeds", "driftwood",
	"daisy", "rose", "dead_rose", "bluebell", "dandelion", "lavender", "poppy", "crystal_blossom",
	"glass_lotus", "ash_mound",
	"mushroom_cluster", "moss_patch", "fallen_leaves", "twigs", "dry_shrub",
	"cactus_saguaro", "cactus_barrel", "cactus_prickly", "dry_bush_desert", "tumbleweed"
]

const GLB_DESERT_FLORA_ASSETS := {
	"cactus_saguaro": "res://assets/models/desert_flora/kaktus_saguaro.glb",
	"cactus_barrel": "res://assets/models/desert_flora/kaktus_kugel_gruppe.glb",
	"cactus_prickly": "res://assets/models/desert_flora/kaktus_feigen.glb",
	"dry_bush_desert": "res://assets/models/desert_flora/busch_vertrocknet_01.glb",
	"tumbleweed": "res://assets/models/desert_flora/busch_vertrocknet_steppenroller.glb",
}

const GLB_TREE_ASSETS := {
	"spruce": "res://assets/models/trees/tree_fichte_01.glb",
	"spruce_felled_fresh": "res://assets/models/trees/tree_fichte_gefaellt_gesund.glb",
	"spruce_stump_fresh": "res://assets/models/trees/stump_fichte_gesund.glb",
	"decayed_tree": "res://assets/models/trees/tree_fichte_verottet.glb",
	"spruce_felled_rotten": "res://assets/models/trees/tree_fichte_gefaellt_verottet.glb",
	"stump": "res://assets/models/trees/stump_fichte_verottet.glb",
	"fallen_log": "res://assets/models/trees/log_fichte_liegend_verottet.glb"
}

static var _cache: Dictionary = {}
static var _prewarmed: bool = false


static func clear_cache() -> void:
	_cache.clear()
	_prewarmed = false


static func prewarm_all_meshes() -> void:
	if _prewarmed:
		return
	_prewarmed = true
	HollowMaterials.ensure_initialized()
	for sp in TREE_SPECIES:
		get_tree_mesh(str(sp))
		get_tree_mesh_lod(str(sp), 1)
	for gsp in GLB_TREE_ASSETS.keys():
		get_tree_mesh(str(gsp))
		get_tree_mesh_lod(str(gsp), 1)
	for kind in GROUND_TYPES:
		get_ground_mesh(str(kind))
		get_ground_mesh_lod(str(kind), 1)


static func has_glb_tree_asset(species: String) -> bool:
	return GLB_TREE_ASSETS.has(species) and ResourceLoader.exists(str(GLB_TREE_ASSETS[species]))


static func has_glb_desert_flora_asset(kind: String) -> bool:
	return GLB_DESERT_FLORA_ASSETS.has(kind) and ResourceLoader.exists(str(GLB_DESERT_FLORA_ASSETS[kind]))


static func _find_first_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return node as MeshInstance3D
	for ch in node.get_children():
		var found := _find_first_mesh_instance(ch)
		if found != null:
			return found
	return null


static func _load_glb_mesh(res_path: String) -> ArrayMesh:
	if not ResourceLoader.exists(res_path):
		return null
	var packed := ResourceLoader.load(res_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate()
	if inst == null:
		return null
	var mi := _find_first_mesh_instance(inst)
	var out_mesh: ArrayMesh = null
	if mi != null and mi.mesh != null:
		var src_mesh := mi.mesh
		if src_mesh is ArrayMesh:
			out_mesh = (src_mesh as ArrayMesh).duplicate() as ArrayMesh
		else:
			out_mesh = ArrayMesh.new()
			for s in src_mesh.get_surface_count():
				out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src_mesh.surface_get_arrays(s))
		if out_mesh != null:
			for s in out_mesh.get_surface_count():
				var act_mat := mi.get_active_material(s)
				if act_mat != null:
					var hardened_mat := act_mat.duplicate()
					HollowMaterials.harden_material_sharpness(hardened_mat)
					out_mesh.surface_set_material(s, hardened_mat)
	inst.free()
	return out_mesh


## Extrahiert die von Godot beim Import generierte Meshopt-LOD-Stufe direkt aus dem GLB-ArrayMesh,
## sodass Region-Batches (LOD 1/2) identische Texturen & Silhouetten bei 5-10x weniger Dreiecken nutzen.
static func _extract_glb_lod_mesh(src_mesh: ArrayMesh, target_ratio: float = 0.16, min_tris: int = 72, max_tris: int = 340) -> ArrayMesh:
	if src_mesh == null:
		return null
	var rid := src_mesh.get_rid()
	var sc := src_mesh.get_surface_count()
	if sc <= 0:
		return src_mesh
	var out_mesh := ArrayMesh.new()
	var any_simplified := false
	for s in sc:
		var arrs := src_mesh.surface_get_arrays(s)
		var mat := src_mesh.surface_get_material(s)
		var v_arr: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX] if arrs.size() > Mesh.ARRAY_VERTEX and arrs[Mesh.ARRAY_VERTEX] is PackedVector3Array else PackedVector3Array()
		var v_cnt := v_arr.size()
		if v_cnt <= 0:
			continue
		var surf_dict := RenderingServer.mesh_get_surface(rid, s)
		var lods: Array = surf_dict.get("lods", []) if surf_dict is Dictionary else []
		var base_ic: int = int(surf_dict.get("index_count", 0)) if surf_dict is Dictionary else 0
		var base_bytes: PackedByteArray = surf_dict.get("index_data", PackedByteArray()) if surf_dict is Dictionary else PackedByteArray()
		var idx_stride := 2
		if base_ic > 0 and base_bytes.size() > 0:
			idx_stride = int(base_bytes.size() / base_ic)
		if idx_stride != 2 and idx_stride != 4:
			idx_stride = 2 if v_cnt <= 65536 else 4

		var best_bytes := PackedByteArray()
		var best_ic := 0
		if not lods.is_empty() and base_ic > min_tris * 3:
			var want_ic := clampi(int(round(float(base_ic) * target_ratio)), min_tris * 3, max_tris * 3)
			var best_diff := 999999999
			for lod_v in lods:
				if not (lod_v is Dictionary):
					continue
				var lb: PackedByteArray = (lod_v as Dictionary).get("index_data", PackedByteArray())
				if lb.is_empty():
					continue
				var lic := int(lb.size() / idx_stride)
				if lic < 12 or (lic % 3) != 0:
					continue
				var diff := absi(lic - want_ic)
				if diff < best_diff:
					best_diff = diff
					best_bytes = lb
					best_ic = lic

		if best_ic >= 12 and best_ic < base_ic:
			var new_idx := PackedInt32Array()
			new_idx.resize(best_ic)
			var valid_lod := true
			if idx_stride == 2:
				for k in best_ic:
					var iv := best_bytes.decode_u16(k * 2)
					if iv >= v_cnt:
						valid_lod = false
						break
					new_idx[k] = iv
			else:
				for k in best_ic:
					var iv := best_bytes.decode_u32(k * 4)
					if iv >= v_cnt:
						valid_lod = false
						break
					new_idx[k] = iv
			if valid_lod:
				var lod_arrs := arrs.duplicate()
				lod_arrs[Mesh.ARRAY_INDEX] = new_idx
				out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lod_arrs)
				if mat != null:
					out_mesh.surface_set_material(out_mesh.get_surface_count() - 1, mat)
				any_simplified = true
				continue
		out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
		if mat != null:
			out_mesh.surface_set_material(out_mesh.get_surface_count() - 1, mat)
	return out_mesh if any_simplified and out_mesh.get_surface_count() > 0 else src_mesh


static func get_tree_mesh(species: String) -> ArrayMesh:
	if _cache.has("tree_" + species):
		return _cache["tree_" + species]
	var mesh: ArrayMesh = null
	if GLB_TREE_ASSETS.has(species):
		mesh = _load_glb_mesh(str(GLB_TREE_ASSETS[species]))
		if mesh != null:
			_cache["tree_" + species] = mesh
			return mesh
	match species:
		"spruce": mesh = _build_spruce()
		"spruce_felled_fresh": mesh = _build_spruce()
		"spruce_felled_rotten": mesh = _build_spruce()
		"spruce_stump_fresh": mesh = _build_stump()
		"fir": mesh = _build_fir()
		"pine": mesh = _build_pine()
		"larch": mesh = _build_larch()
		"cedar": mesh = _build_cedar()
		"beech": mesh = _build_beech()
		"oak": mesh = _build_oak()
		"birch": mesh = _build_birch()
		"maple": mesh = _build_maple()
		"ash_tree": mesh = _build_ash_tree()
		"alder": mesh = _build_alder()
		"willow": mesh = _build_willow()
		"linden": mesh = _build_linden()
		"chestnut": mesh = _build_chestnut()
		"dead_tree": mesh = _build_dead_tree()
		"sapling": mesh = _build_sapling()
		"bush": mesh = _build_bush()
		"glass_tree": mesh = _build_glass_tree()
		"charred_tree": mesh = _build_charred_tree()
		"futuro_pylon": mesh = _build_futuro_pylon()
		"crystal_spire_shore": mesh = _build_crystal_spire_shore()
		"dwarf_oak": mesh = _build_dwarf_oak()
		"dwarf_birch": mesh = _build_dwarf_birch()
		"dwarf_pine": mesh = _build_dwarf_pine()
		"ancient_gnarled": mesh = _build_ancient_gnarled()
		"burned_tree": mesh = _build_burned_tree()
		"decayed_tree": mesh = _build_decayed_tree()
		"stump": mesh = _build_stump()
		"fallen_log": mesh = _build_fallen_log()
		"root_cluster": mesh = _build_root_cluster()
		_: mesh = _build_spruce()
	_cache["tree_" + species] = mesh
	return mesh


## Leichtgewichtiges LOD-Mesh fuer Mittel-/Fernbereich (Region-Batches, LOD >= 1).
## Ersetzt u.a. die 9.092-Tri-GLB-Fichte (ohne eigene Meshopt-LODs) durch eine scharfe ~240-Tri-Fichte!
static func get_tree_mesh_lod(species: String, lod_tier: int = 1) -> ArrayMesh:
	if lod_tier <= 0:
		return get_tree_mesh(species)
	var ckey := "tree_lod_%s" % species
	if _cache.has(ckey):
		return _cache[ckey]
	var mesh: ArrayMesh = null
	match species:
		"spruce", "spruce_felled_fresh", "spruce_felled_rotten":
			mesh = _build_spruce_lod()
		"fir":
			mesh = _build_conifer_lod(10.8, 3.15, Color(0.84, 0.94, 0.86), "spruce_bough")
		"cedar":
			mesh = _build_conifer_lod(11.6, 3.25, Color(0.76, 0.88, 0.80), "spruce_bough")
		"larch":
			mesh = _build_conifer_lod(10.4, 2.75, Color(0.95, 0.92, 0.62), "spruce_bough")
		"glass_tree":
			mesh = _build_conifer_lod(10.2, 2.65, Color(0.76, 0.92, 1.00), "spruce_bough")
		"ancient_gnarled":
			mesh = _build_conifer_lod(9.8, 3.30, Color(0.74, 0.86, 0.72), "oak_leaves")
		"decayed_tree":
			mesh = _build_decayed_tree()
		"stump", "spruce_stump_fresh":
			mesh = _build_stump()
		"fallen_log":
			mesh = _build_fallen_log()
		_:
			mesh = get_tree_mesh(species)
	_cache[ckey] = mesh
	return mesh


static func _build_conifer_lod(height: float, base_span: float, leaf_tint: Color, foliage_key: String) -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.35, 0.06, height, 5, 0.10, 0.06)
	var tiers := 6
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(height * 0.20, height * 0.88, frac)
		var span := lerpf(base_span, base_span * 0.28, pow(frac, 0.90))
		var count := 4 if t < 4 else 3
		var ang_off := float(t) * 0.68
		for b in count:
			var ang := ang_off + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), -0.22 + frac * 0.14, sin(ang)).normalized()
			_add_card(st_leaf, Vector3(0.0, y, 0.0), dir, span * 0.88, span * 1.12, -0.14, 0.15)
	for k in 2:
		_add_upright_card(st_leaf, Vector3(0.0, height * 0.85, 0.0), float(k) * (PI * 0.5), 1.35, 2.25, 0.07)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material(foliage_key, leaf_tint, 0.14, 2.0))


static func _build_spruce_lod() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.34, 0.06, 11.4, 5, 0.10, 0.06)
	var tiers := 6
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(2.2, 10.1, frac)
		var span := lerpf(2.95, 0.78, pow(frac, 0.92))
		var count := 4 if t < 4 else 3
		var ang_off := float(t) * 0.73
		for b in count:
			var ang := ang_off + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), -0.34 + frac * 0.16, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			_add_card(st_leaf, start, dir, span * 0.88, span * 1.12, -0.18, 0.16)
	for k in 2:
		var ang := float(k) * (PI * 0.5)
		_add_upright_card(st_leaf, Vector3(0.0, 9.8, 0.0), ang, 1.35, 2.35, 0.08)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("spruce_bough", Color(0.95, 0.98, 0.92), 0.14, 2.0))


static func get_ground_mesh(kind: String) -> ArrayMesh:
	if _cache.has("ground_" + kind):
		return _cache["ground_" + kind]
	if GLB_DESERT_FLORA_ASSETS.has(kind):
		var dmesh := _load_glb_mesh(str(GLB_DESERT_FLORA_ASSETS[kind]))
		if dmesh != null:
			_cache["ground_" + kind] = dmesh
			return dmesh
	var mesh: ArrayMesh
	match kind:
		"grass_tuft": mesh = _build_grass_tuft()
		"fern": mesh = _build_fern()
		"wildflower": mesh = _build_wildflower()
		"reeds": mesh = _build_reeds()
		"driftwood": mesh = _build_driftwood()
		"daisy": mesh = _build_flower_cluster(Color(0.20, 0.36, 0.16), Color(0.84, 0.84, 0.78), Color(0.76, 0.64, 0.22), 0.0, 0.0)
		"rose": mesh = _build_flower_cluster(Color(0.16, 0.30, 0.14), Color(0.58, 0.16, 0.20), Color(0.34, 0.07, 0.09), 0.0, 0.0)
		"dead_rose": mesh = _build_flower_cluster(Color(0.22, 0.19, 0.17), Color(0.32, 0.25, 0.24), Color(0.16, 0.13, 0.12), 0.55, 0.0)
		"bluebell": mesh = _build_flower_cluster(Color(0.18, 0.34, 0.16), Color(0.26, 0.40, 0.68), Color(0.58, 0.68, 0.84), 0.22, 0.0)
		"dandelion": mesh = _build_flower_cluster(Color(0.22, 0.38, 0.16), Color(0.78, 0.64, 0.18), Color(0.64, 0.44, 0.10), 0.0, 0.0)
		"lavender": mesh = _build_lavender_cluster()
		"poppy": mesh = _build_flower_cluster(Color(0.18, 0.32, 0.15), Color(0.68, 0.20, 0.14), Color(0.12, 0.08, 0.08), 0.05, 0.0)
		"crystal_blossom": mesh = _build_flower_cluster(Color(0.68, 0.84, 0.86), Color(0.72, 0.98, 0.96), Color(0.96, 1.0, 1.0), 0.0, 0.85)
		"glass_lotus": mesh = _build_glass_lotus()
		"ash_mound": mesh = _build_ash_mound()
		"mushroom_cluster": mesh = _build_mushroom_cluster()
		"moss_patch": mesh = _build_moss_patch()
		"fallen_leaves": mesh = _build_fallen_leaves()
		"twigs": mesh = _build_twigs()
		"dry_shrub", "dry_bush_desert", "tumbleweed": mesh = _build_dry_shrub()
		_: mesh = _build_grass_tuft()
	_cache["ground_" + kind] = mesh
	return mesh


## Extrahierte Meshopt-LOD-Stufe fuer Wuesten-Kakteen/Buesche im Mittel-/Fernbereich (Region-Batches).
static func get_ground_mesh_lod(kind: String, lod_tier: int = 1) -> ArrayMesh:
	if lod_tier <= 0:
		return get_ground_mesh(kind)
	var ckey := "ground_lod_%s" % kind
	if _cache.has(ckey):
		return _cache[ckey]
	var base_mesh := get_ground_mesh(kind)
	var lod_mesh := base_mesh
	if GLB_DESERT_FLORA_ASSETS.has(kind) and base_mesh != null:
		lod_mesh = _extract_glb_lod_mesh(base_mesh, 0.14, 72, 280)
	_cache[ckey] = lod_mesh
	return lod_mesh


## --- Nadelbaeume (echte Rinde + gekreuzte Alpha-Cutout-Nadelkarten) ---

static func _build_spruce() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.34, 0.06, 11.4, 8, 0.16, 0.10)
	_add_roots(st_bark, 5, 1.05, 0.18)

	var tiers := 9
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(2.2, 10.1, frac)
		var span := lerpf(2.95, 0.78, pow(frac, 0.92))
		var count := 6 if t < 5 else (5 if t < 7 else 4)
		var ang_off := float(t) * 0.73
		for b in count:
			var ang := ang_off + TAU * float(b) / float(count) + sin(float(b * 3 + t)) * 0.12
			var dir := Vector3(cos(ang), -0.34 + frac * 0.16, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			var tip := start + dir * (span * 0.72)
			_add_branch(st_bark, start, tip, 0.08 * (1.0 - frac * 0.55), 0.022)
			# Haupt-Nadelkarte + schraeg gekreuzte Zusatzkarte fuer echte 3D-Dichte
			_add_card(st_leaf, start, dir, span * 0.78, span * 1.08, -0.18, 0.18)
			var side_roll := 0.58 if ((b + t) % 2 == 0) else -0.58
			_add_card(st_leaf, start.lerp(tip, 0.22), dir, span * 0.62, span * 0.88, side_roll, 0.14)
	# Feine weiche Spitze aus 3 gekreuzten Alpha-Karten (KEIN Kegel!)
	for k in 3:
		var ang := float(k) * (PI / 3.0)
		_add_upright_card(st_leaf, Vector3(0.0, 9.8, 0.0), ang, 1.35, 2.35, 0.08)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("spruce_bough", Color(0.95, 0.98, 0.92), 0.14, 2.0))


static func _build_fir() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.36, 0.07, 10.8, 8, 0.10, 0.06)
	_add_roots(st_bark, 5, 1.02, 0.19)

	var tiers := 8
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(2.0, 9.5, frac)
		var span := lerpf(3.15, 0.95, pow(frac, 0.88))
		var count := 6 if t < 4 else 5
		var off := float(t) * 0.61
		for b in count:
			var ang := off + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), -0.14 + frac * 0.12, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			_add_branch(st_bark, start, start + dir * (span * 0.70), 0.085 * (1.0 - frac * 0.5), 0.024)
			_add_card(st_leaf, start, dir, span * 0.84, span * 1.12, 0.12, 0.16)
			_add_card(st_leaf, start + Vector3(0.0, 0.18, 0.0), dir, span * 0.68, span * 0.92, -0.45, 0.14)
	for k in 3:
		_add_upright_card(st_leaf, Vector3(0.0, 9.1, 0.0), float(k) * (PI / 3.0), 1.45, 2.15, 0.06)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("fir_bough", Color(0.92, 0.96, 0.95), 0.13, 2.0))


static func _build_pine() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	# Wald-Kiefer (Ziel 04): unten graubraune Borke -> oben warm rotbraune Spiegelrinde per Vertex-Color!
	_add_trunk(st_bark, 0.32, 0.09, 11.4, 8, 0.42, 0.24, Color(0.56, 0.52, 0.47), Color(1.24, 0.72, 0.42))
	_add_roots(st_bark, 4, 0.98, 0.19, Color(0.54, 0.50, 0.45))

	# Schirmkrone oben (hoher freier Stamm wie echte Wald-Kiefer, rotbraune Aeste)
	var boughs := 7
	for i in boughs:
		var ang := TAU * float(i) / float(boughs) + sin(float(i * 5)) * 0.18
		var y0 := lerpf(6.9, 9.6, float(i % 3) * 0.48)
		var blen := lerpf(2.6, 3.8, float((i * 7) % 5) / 4.0)
		var start := Vector3(0.18, y0, 0.10)
		var dir := Vector3(cos(ang), 0.28, sin(ang)).normalized()
		var tip := start + dir * blen
		_add_branch(st_bark, start, tip, 0.13, 0.04, Color(1.18, 0.68, 0.40))
		for k in 3:
			var ka := ang + float(k - 1) * 0.55
			var kdir := Vector3(cos(ka), 0.14 + float(k % 2) * 0.18, sin(ka)).normalized()
			_add_card(st_leaf, start.lerp(tip, 0.44 + float(k) * 0.17), kdir, 2.65, 2.50, (float(k) - 1.0) * 0.48, 0.24)
	for k in 4:
		_add_upright_card(st_leaf, Vector3(0.22, 9.8, 0.12), float(k) * (PI / 4.0), 3.2, 2.45, 0.18)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material_typed("pine"), st_leaf, HollowMaterials.get_foliage_card_material("pine_bough", Color(0.98, 0.98, 0.92), 0.15, 3.0))


## --- Laubbaeume (verzweigte Staemme + luftige Alpha-Cutout-Blattkarten) ---

static func _build_oak() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.46, 0.17, 6.3, 8, 0.26, -0.14)
	_add_roots(st_bark, 6, 1.42, 0.28)

	# Knorrige zweistufig gegabelte Hauptaeste mit sichtbarer Kronenstruktur (Ziel 05)
	var limbs := 6
	for i in limbs:
		var ang := TAU * float(i) / float(limbs) + sin(float(i * 3)) * 0.22
		var start := Vector3(0.10, lerpf(3.3, 5.1, float(i % 2) * 0.7), -0.05)
		var dir := Vector3(cos(ang), lerpf(0.36, 0.64, float(i % 3) * 0.42), sin(ang)).normalized()
		var blen := lerpf(2.9, 4.1, float((i * 5) % 4) / 3.0)
		var mid := start + dir * (blen * 0.56) + Vector3(0.0, 0.22, 0.0)
		var fork_a := ang + (0.34 if (i % 2 == 0) else -0.34)
		var tip := mid + Vector3(cos(fork_a), 0.34, sin(fork_a)).normalized() * (blen * 0.52)
		var sub_tip := mid + Vector3(cos(ang - (0.42 if (i % 2 == 0) else -0.42)), 0.48, sin(ang - (0.42 if (i % 2 == 0) else -0.42))).normalized() * (blen * 0.38)
		_add_branch(st_bark, start, mid, 0.22, 0.12)
		_add_branch(st_bark, mid, tip, 0.12, 0.048)
		_add_branch(st_bark, mid, sub_tip, 0.09, 0.036)
		_add_leaf_cluster(st_leaf, mid + Vector3(0.0, 0.28, 0.0), 1.65, 1.30, i * 13 + 3, Color(0.66, 0.74, 0.58), Color(1.06, 1.12, 0.96))
		_add_leaf_cluster(st_leaf, tip + Vector3(0.0, 0.24, 0.0), 1.88, 1.48, i * 17 + 7, Color(0.70, 0.78, 0.62), Color(1.12, 1.16, 1.00))
	_add_leaf_cluster(st_leaf, Vector3(0.12, 7.0, -0.08), 2.45, 1.82, 55, Color(0.70, 0.78, 0.62), Color(1.14, 1.18, 1.02))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.84, 0.90, 0.74), 0.16, 2.4))


static func _build_birch() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	# Schlanke weisse Birke mit echter Birkenrinde & feinen haengenden Zweigen (Ziel 05)
	_add_trunk(st_bark, 0.22, 0.05, 10.8, 8, 0.36, 0.16)
	_add_roots(st_bark, 4, 0.72, 0.14)

	var branches := 10
	for i in branches:
		var frac := float(i) / float(branches - 1)
		var ang := float(i) * 2.39996
		var y := lerpf(3.9, 9.4, frac)
		var start := Vector3(0.18 * frac, y, 0.08 * frac)
		var dir := Vector3(cos(ang), lerpf(0.32, 0.56, frac), sin(ang)).normalized()
		var blen := lerpf(2.35, 1.25, frac)
		var tip := start + dir * blen
		_add_branch(st_bark, start, tip, 0.06, 0.018)
		_add_leaf_cluster(st_leaf, start.lerp(tip, 0.68), lerpf(1.42, 1.04, frac), lerpf(1.16, 0.88, frac), i * 11 + 2, Color(0.72, 0.80, 0.64), Color(1.10, 1.16, 1.00))
	_add_leaf_cluster(st_leaf, Vector3(0.28, 10.3, 0.12), 1.48, 1.28, 89, Color(0.74, 0.82, 0.66), Color(1.14, 1.18, 1.04))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material_typed("birch"), st_leaf, HollowMaterials.get_foliage_card_material("birch_leaves", Color(0.88, 0.94, 0.76), 0.20, 2.6))


static func _build_willow() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.42, 0.14, 5.8, 8, 0.72, 0.20)
	_add_roots(st_bark, 5, 1.28, 0.24)

	var limbs := 7
	for i in limbs:
		var ang := TAU * float(i) / float(limbs)
		var start := Vector3(0.45, 4.4, 0.12)
		var dir := Vector3(cos(ang), 0.28, sin(ang)).normalized()
		var tip := start + dir * 2.25
		_add_branch(st_bark, start, tip, 0.15, 0.04)
		for d in 3:
			var hang_top := start.lerp(tip, 0.42 + float(d) * 0.30) + Vector3(0.0, 0.32, 0.0)
			var h_len := lerpf(2.15, 2.95, float((i + d) % 3) * 0.45)
			var flare_dir := Vector3(cos(ang) * 0.18, -0.98, sin(ang) * 0.18).normalized()
			_add_card(st_leaf, hang_top, flare_dir, 1.82, h_len, (float(d) - 1.0) * 0.35, 0.16, Color(0.68, 0.76, 0.62), Color(1.02, 1.08, 0.92))
	_add_leaf_cluster(st_leaf, Vector3(0.45, 5.2, 0.12), 2.35, 1.55, 31, Color(0.66, 0.74, 0.60), Color(1.08, 1.14, 0.98))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(true), st_leaf, HollowMaterials.get_foliage_card_material("willow_fronds", Color(0.78, 0.86, 0.66), 0.24, 2.4))


static func _build_dead_tree() -> ArrayMesh:
	# Verwitterter silbergrauer Totholz-Stamm mit krummen abgebrochenen Astgabeln (Ziel 05)
	var st_bark := _new_st()
	_add_trunk(st_bark, 0.31, 0.07, 7.8, 8, 0.54, -0.24)
	_add_roots(st_bark, 5, 1.18, 0.21)
	for i in 6:
		var ang := float(i) * 1.24 + 0.3
		var y := lerpf(2.6, 6.6, float(i) / 5.0)
		var start := Vector3(0.24 * (y / 7.8), y, -0.10 * (y / 7.8))
		var dir := Vector3(cos(ang), lerpf(0.16, 0.54, float(i % 2)), sin(ang)).normalized()
		var blen := lerpf(2.0, 1.05, float(i) / 5.0)
		var mid := start + dir * (blen * 0.55)
		var crook := (dir + Vector3(cos(ang + 0.85) * 0.42, 0.28, sin(ang + 0.85) * 0.42)).normalized()
		_add_branch(st_bark, start, mid, 0.095, 0.052)
		_add_branch(st_bark, mid, mid + crook * (blen * 0.50), 0.052, 0.016)
	st_bark.generate_normals()
	var mesh := st_bark.commit()
	mesh.surface_set_material(0, HollowMaterials.get_bark_material_typed("dead"))
	return mesh


static func _build_sapling() -> ArrayMesh:
	# Echte kleine Mini-Fichte (keine flache Speer-Karte!)
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.08, 0.02, 2.75, 6, 0.04, 0.02)
	var tiers := 3
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(0.65, 2.05, frac)
		var span := lerpf(1.05, 0.45, frac)
		var count := 4 if t < 2 else 3
		for b in count:
			var ang := float(t) * 0.78 + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), -0.22 + frac * 0.15, sin(ang)).normalized()
			_add_card(st_leaf, Vector3(0.0, y, 0.0), dir, span * 0.85, span * 1.12, -0.15, 0.10)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("spruce_bough", Color(0.84, 0.90, 0.78), 0.18, 0.5))


static func _build_bush() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	for i in 4:
		var ang := float(i) * (TAU / 4.0)
		_add_branch(st_bark, Vector3(0.0, 0.0, 0.0), Vector3(cos(ang) * 0.42, 0.58, sin(ang) * 0.42), 0.045, 0.016)
	_add_leaf_cluster(st_leaf, Vector3(0.0, 0.56, 0.0), 0.96, 0.72, 17, Color(0.66, 0.74, 0.60), Color(1.08, 1.14, 0.98))
	_add_leaf_cluster(st_leaf, Vector3(0.24, 0.48, -0.18), 0.78, 0.62, 29, Color(0.68, 0.76, 0.62), Color(1.10, 1.16, 1.00))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.78, 0.86, 0.68), 0.16, 0.1))


## --- Bodenbewuchs (Alpha-Cutout-Karten + Treibholz mit echter Rinde) ---

static func _build_grass_tuft() -> ArrayMesh:
	var st := _new_st()
	var base_t := Color(0.48, 0.56, 0.38)
	var tip_t := Color(0.96, 1.04, 0.82)
	var specs := [
		[0.08, 0.00, 0.00, 1.05, 0.90, 0.16],
		[0.62, 0.14, 0.06, 0.92, 0.72, 0.20],
		[1.14, -0.12, 0.10, 0.98, 0.84, 0.18],
		[1.68, 0.08, -0.14, 0.86, 0.62, 0.22],
		[2.22, -0.10, -0.08, 1.02, 0.95, 0.17],
		[2.76, 0.06, 0.12, 0.84, 0.56, 0.21],
	]
	for sp in specs:
		_add_upright_card(st, Vector3(float(sp[1]), 0.0, float(sp[2])), float(sp[0]), float(sp[3]), float(sp[4]), float(sp[5]), base_t, tip_t)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, HollowMaterials.get_foliage_card_material("grass_blades", Color(0.84, 0.92, 0.72), 0.22, 0.05))
	return m


static func _build_fern() -> ArrayMesh:
	# 2-Ebenen gefaecherte Waldfarn-Rosette (aeussere bogige Wedel + innere junge Wedel, Ziel 06)
	var st := _new_st()
	for i in 7:
		var ang := float(i) * (TAU / 7.0) + 0.15
		var dir := Vector3(cos(ang), 0.44 + float(i % 2) * 0.08, sin(ang)).normalized()
		_add_card(st, Vector3(0.0, 0.05, 0.0), dir, 0.86, 1.38, 0.0, 0.34, Color(0.54, 0.64, 0.44), Color(1.04, 1.12, 0.92))
	for j in 5:
		var ang2 := float(j) * (TAU / 5.0) + 0.62
		var dir2 := Vector3(cos(ang2), 0.82, sin(ang2)).normalized()
		_add_card(st, Vector3(0.0, 0.08, 0.0), dir2, 0.62, 0.94, 0.0, 0.22, Color(0.62, 0.74, 0.50), Color(1.10, 1.18, 0.96))
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, HollowMaterials.get_foliage_card_material("fern_frond", Color(0.96, 1.04, 0.90), 0.18, 0.05))
	return m


static func _build_wildflower() -> ArrayMesh:
	var st := _new_st()
	for i in 3:
		_add_upright_card(st, Vector3(0.0, 0.0, 0.0), float(i) * (PI / 3.0), 1.08, 0.98, 0.12)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, HollowMaterials.get_foliage_card_material("reeds_flowers", Color(1.0, 1.0, 0.96), 0.20, 0.05))
	return m


static func _build_reeds() -> ArrayMesh:
	var st := _new_st()
	for i in 4:
		_add_upright_card(st, Vector3(0.0, 0.0, 0.0), float(i) * (PI / 4.0), 1.25, 1.85, 0.14)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, HollowMaterials.get_foliage_card_material("reeds_flowers", Color(0.92, 0.96, 0.86), 0.24, 0.1))
	return m


static func _build_driftwood() -> ArrayMesh:
	var st := _new_st()
	_add_branch(st, Vector3(-1.05, 0.10, -0.18), Vector3(1.12, 0.14, 0.22), 0.14, 0.07)
	_add_branch(st, Vector3(-0.20, 0.11, -0.05), Vector3(0.45, 0.30, -0.62), 0.08, 0.03)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, HollowMaterials.get_bark_material_typed("dead"))
	return m


## --- Geometrie-Helfer mit sauberen UVs ---

static func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _commit_two_surface(st_bark: SurfaceTool, bark_mat: Material, st_leaf: SurfaceTool, leaf_mat: Material) -> ArrayMesh:
	st_bark.generate_normals()
	st_leaf.generate_normals()
	var mesh := st_bark.commit()
	mesh.surface_set_material(0, bark_mat)
	st_leaf.commit(mesh)
	mesh.surface_set_material(1, leaf_mat)
	return mesh


static func _add_trunk(st: SurfaceTool, r_bot: float, r_top: float, height: float, sides: int, bend_x: float, bend_z: float,
		col_bot: Color = Color.WHITE, col_top: Color = Color.WHITE) -> void:
	var rings := 7
	for ry in rings:
		var t0 := float(ry) / float(rings)
		var t1 := float(ry + 1) / float(rings)
		var y0 := t0 * height - (0.28 if ry == 0 else 0.0)
		var y1 := t1 * height
		# Natuerliche Stammfuss-Ausweitung (Root-Flare) fuer geerdeten Stand (Ziel 04, 05)
		var flare0 := 1.0 + 0.30 * pow(maxf(0.0, 1.0 - t0 * 5.2), 2.0)
		var flare1 := 1.0 + 0.30 * pow(maxf(0.0, 1.0 - t1 * 5.2), 2.0)
		var rr0 := lerpf(r_bot, r_top, pow(t0, 0.85)) * flare0
		var rr1 := lerpf(r_bot, r_top, pow(t1, 0.85)) * flare1
		var cx0 := bend_x * t0 * t0
		var cz0 := bend_z * t0 * t0
		var cx1 := bend_x * t1 * t1
		var cz1 := bend_z * t1 * t1
		var v0 := t0 * 2.5
		var v1 := t1 * 2.5
		var c0 := col_bot.lerp(col_top, smoothstep(0.28, 0.68, t0))
		var c1 := col_bot.lerp(col_top, smoothstep(0.28, 0.68, t1))
		for i in sides:
			var u0 := float(i) / float(sides)
			var u1 := float(i + 1) / float(sides)
			var a0 := TAU * u0
			var a1 := TAU * u1
			var p00 := Vector3(cx0 + cos(a0) * rr0, y0, cz0 + sin(a0) * rr0)
			var p10 := Vector3(cx0 + cos(a1) * rr0, y0, cz0 + sin(a1) * rr0)
			var p01 := Vector3(cx1 + cos(a0) * rr1, y1, cz1 + sin(a0) * rr1)
			var p11 := Vector3(cx1 + cos(a1) * rr1, y1, cz1 + sin(a1) * rr1)
			_emit_uv_quad_col(st, p00, p10, p11, p01, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1), c0, c0, c1, c1)


static func _add_roots(st: SurfaceTool, count: int, reach: float, r_base: float, root_col: Color = Color.WHITE) -> void:
	# Zweistufig gekruemmte Brettwurzeln mit sichtbarem Knie ueber dem Waldboden & tiefer Hang-Verankerung (Ziel 04, 05)
	for i in count:
		var ang := TAU * float(i) / float(count) + sin(float(i * 7)) * 0.16
		var ca := cos(ang)
		var sa := sin(ang)
		var knee_r := reach * 0.52
		var p_in := Vector3(ca * 0.16, 0.72, sa * 0.16)
		var p_knee := Vector3(ca * knee_r, 0.16 + float(i % 2) * 0.08, sa * knee_r)
		var p_out := Vector3(ca * (reach * 1.15), -0.58, sa * (reach * 1.15))
		_add_branch(st, p_in, p_knee, r_base * 1.05, r_base * 0.62, root_col)
		_add_branch(st, p_knee, p_out, r_base * 0.62, 0.045, root_col)


static func _add_branch(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, col: Color = Color.WHITE) -> void:
	var dir := b - a
	if dir.length_squared() < 0.0001:
		return
	var up := dir.normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up).normalized()
	var sides := 5
	for i in sides:
		var u0 := float(i) / float(sides)
		var u1 := float(i + 1) / float(sides)
		var a0 := TAU * u0
		var a1 := TAU * u1
		var d0 := side * cos(a0) + fwd * sin(a0)
		var d1 := side * cos(a1) + fwd * sin(a1)
		_emit_uv_quad_col(st, a + d0 * r0, a + d1 * r0, b + d1 * r1, b + d0 * r1,
			Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0), col, col, col, col)


## Gebogene Ast-/Blatt-Karte mit Basis bei `origin` und Ausrichtung entlang `dir` (UV y=1 unten -> y=0 Spitze)
static func _add_card(st: SurfaceTool, origin: Vector3, dir: Vector3, width: float, length: float, roll: float, arch: float, base_tint: Color = Color(0.70, 0.72, 0.68), tip_tint: Color = Color(1.06, 1.08, 1.02)) -> void:
	var fwd := dir.normalized()
	var right := fwd.cross(Vector3.UP if absf(fwd.y) < 0.92 else Vector3.RIGHT).normalized()
	var up := right.cross(fwd).normalized()
	if absf(roll) > 0.001:
		var cr := cos(roll)
		var sr := sin(roll)
		var nr := right * cr + up * sr
		up = up * cr - right * sr
		right = nr
	var hw := width * 0.5
	var p00 := origin - right * hw
	var p10 := origin + right * hw
	var mid := origin + fwd * (length * 0.52) + up * arch
	var pm0 := mid - right * hw
	var pm1 := mid + right * hw
	var tip := origin + fwd * length - up * (arch * 0.5)
	var pt0 := tip - right * hw
	var pt1 := tip + right * hw
	var mid_tint := base_tint.lerp(tip_tint, 0.55)
	_emit_uv_quad_col(st, p00, p10, pm1, pm0, Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.48), Vector2(0.0, 0.48), base_tint, base_tint, mid_tint, mid_tint)
	_emit_uv_quad_col(st, pm0, pm1, pt1, pt0, Vector2(0.0, 0.48), Vector2(1.0, 0.48), Vector2(1.0, 0.0), Vector2(0.0, 0.0), mid_tint, mid_tint, tip_tint, tip_tint)


## Aufrechte, leicht gewoelbte Alpha-Karte (Basis unten bei `base_pos`)
static func _add_upright_card(st: SurfaceTool, base_pos: Vector3, yaw: float, width: float, height: float, bend: float, base_tint: Color = Color(0.68, 0.70, 0.66), tip_tint: Color = Color(1.08, 1.10, 1.04)) -> void:
	var right := Vector3(cos(yaw), 0.0, sin(yaw))
	var out := Vector3(-sin(yaw), 0.0, cos(yaw))
	var hw := width * 0.5
	var b0 := base_pos - right * hw
	var b1 := base_pos + right * hw
	var m0 := base_pos + Vector3(0.0, height * 0.5, 0.0) - right * hw + out * bend
	var m1 := base_pos + Vector3(0.0, height * 0.5, 0.0) + right * hw + out * bend
	var t0 := base_pos + Vector3(0.0, height, 0.0) - right * hw + out * (bend * 1.4)
	var t1 := base_pos + Vector3(0.0, height, 0.0) + right * hw + out * (bend * 1.4)
	var mid_tint := base_tint.lerp(tip_tint, 0.55)
	_emit_uv_quad_col(st, b0, b1, m1, m0, Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.5), Vector2(0.0, 0.5), base_tint, base_tint, mid_tint, mid_tint)
	_emit_uv_quad_col(st, m0, m1, t1, t0, Vector2(0.0, 0.5), Vector2(1.0, 0.5), Vector2(1.0, 0.0), Vector2(0.0, 0.0), mid_tint, mid_tint, tip_tint, tip_tint)


## Gerundetes 3D-Blattbueschel aus 4 gewinkelten, leicht gewoelbten Alpha-Karten mit Tiefenschattierung
static func _add_leaf_cluster(st: SurfaceTool, center: Vector3, rx: float, ry: float, seed_id: int,
		inner_tint: Color = Color(0.64, 0.68, 0.62), outer_tint: Color = Color(1.08, 1.12, 1.04)) -> void:
	var base_ang := float(seed_id) * 1.37
	for k in 4:
		var ang := base_ang + float(k) * (TAU / 4.0) + sin(float(seed_id + k * 7)) * 0.24
		var tilt := 0.24 + float(k % 2) * 0.28
		var dir := Vector3(cos(ang), tilt, sin(ang)).normalized()
		var origin := center - dir * (rx * 0.35) + Vector3(0.0, float(k % 2 - 0.5) * ry * 0.16, 0.0)
		var roll := (float(k % 3) - 1.0) * 0.42
		_add_card(st, origin, dir, rx * 1.48, rx * 1.38, roll, ry * 0.24, inner_tint, outer_tint)


## Haengende Karte (fuer Trauerweide, UV y=0 oben -> y=1 unten)
static func _add_hanging_card(st: SurfaceTool, top_pos: Vector3, yaw: float, width: float, height: float) -> void:
	var right := Vector3(cos(yaw), 0.0, sin(yaw))
	var hw := width * 0.5
	var t0 := top_pos - right * hw
	var t1 := top_pos + right * hw
	var b0 := top_pos + Vector3(0.0, -height, 0.0) - right * hw
	var b1 := top_pos + Vector3(0.0, -height, 0.0) + right * hw
	_emit_uv_quad_col(st, b0, b1, t1, t0, Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0), Color(0.88, 0.92, 0.84), Color(0.88, 0.92, 0.84), Color(0.68, 0.72, 0.64), Color(0.68, 0.72, 0.64))


static func _emit_uv_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		uva: Vector2, uvb: Vector2, uvc: Vector2, uvd: Vector2) -> void:
	_emit_uv_quad_col(st, a, b, c, d, uva, uvb, uvc, uvd, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE)


static func _emit_uv_quad_col(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		uva: Vector2, uvb: Vector2, uvc: Vector2, uvd: Vector2,
		ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	st.set_color(ca); st.set_uv(uva); st.add_vertex(a)
	st.set_color(cb); st.set_uv(uvb); st.add_vertex(b)
	st.set_color(cc); st.set_uv(uvc); st.add_vertex(c)
	st.set_color(ca); st.set_uv(uva); st.add_vertex(a)
	st.set_color(cc); st.set_uv(uvc); st.add_vertex(c)
	st.set_color(cd); st.set_uv(uvd); st.add_vertex(d)


## --- 8 weitere echte Baumarten (v0.8.0: 14 benannte Arten insgesamt) ---

static func _build_larch() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.30, 0.05, 11.8, 8, 0.14, -0.08)
	_add_roots(st_bark, 5, 0.92, 0.16)
	var tiers := 8
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(2.8, 10.6, frac)
		var span := lerpf(2.45, 0.72, pow(frac, 0.95))
		var count := 5 if t < 5 else 4
		for b in count:
			var ang := float(t) * 0.85 + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), -0.22 + frac * 0.18, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			_add_branch(st_bark, start, start + dir * (span * 0.68), 0.065 * (1.0 - frac * 0.5), 0.018)
			_add_card(st_leaf, start, dir, span * 0.72, span * 0.98, 0.16, 0.18)
	for k in 3:
		_add_upright_card(st_leaf, Vector3(0.0, 10.2, 0.0), float(k) * (PI / 3.0), 1.15, 2.05, 0.06)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("pine_bough", Color(0.98, 0.92, 0.54), 0.16, 2.2))


static func _build_cedar() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.44, 0.10, 10.4, 8, -0.18, 0.14)
	_add_roots(st_bark, 6, 1.35, 0.25)
	var tiers := 6
	for t in tiers:
		var frac := float(t) / float(tiers - 1)
		var y := lerpf(3.2, 9.4, frac)
		var span := lerpf(3.85, 1.55, frac)
		var count := 6 if t < 4 else 5
		for b in count:
			var ang := float(t) * 0.52 + TAU * float(b) / float(count)
			var dir := Vector3(cos(ang), 0.06 + frac * 0.08, sin(ang)).normalized()
			var start := Vector3(0.0, y, 0.0)
			_add_branch(st_bark, start, start + dir * (span * 0.75), 0.11 * (1.0 - frac * 0.4), 0.03)
			_add_card(st_leaf, start, dir, span * 0.90, span * 1.08, 0.0, 0.10)
			_add_card(st_leaf, start + Vector3(0.0, 0.26, 0.0), dir, span * 0.76, span * 0.88, 0.28, 0.08)
	for k in 4:
		_add_upright_card(st_leaf, Vector3(0.0, 9.2, 0.0), float(k) * (PI / 4.0), 2.4, 1.65, 0.12)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("fir_bough", Color(0.68, 0.86, 0.74), 0.12, 2.2))


static func _build_beech() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.36, 0.12, 8.8, 8, 0.14, 0.08)
	_add_roots(st_bark, 5, 1.08, 0.20)
	var limbs := 7
	for i in limbs:
		var ang := TAU * float(i) / float(limbs) + 0.18
		var start := Vector3(0.06, lerpf(4.2, 6.8, float(i % 3) * 0.45), 0.03)
		var dir := Vector3(cos(ang), lerpf(0.46, 0.72, float(i % 2)), sin(ang)).normalized()
		var tip := start + dir * lerpf(2.6, 3.4, float(i % 3) * 0.4)
		_add_branch(st_bark, start, tip, 0.16, 0.045)
		_add_leaf_cluster(st_leaf, start.lerp(tip, 0.56), 1.58, 1.28, i * 11 + 4, Color(0.60, 0.68, 0.54), Color(1.06, 1.12, 0.98))
		_add_leaf_cluster(st_leaf, tip + Vector3(0.0, 0.22, 0.0), 1.72, 1.42, i * 19 + 8, Color(0.64, 0.72, 0.58), Color(1.10, 1.14, 1.02))
	_add_leaf_cluster(st_leaf, Vector3(0.08, 8.6, 0.04), 2.25, 1.85, 67, Color(0.66, 0.74, 0.60), Color(1.12, 1.16, 1.04))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(true), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.68, 0.88, 0.52), 0.18, 2.5))


static func _build_maple() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.35, 0.12, 6.8, 8, -0.16, -0.10)
	_add_roots(st_bark, 5, 1.05, 0.19)
	for i in 6:
		var ang := TAU * float(i) / 6.0 + 0.35
		var start := Vector3(-0.08, lerpf(3.4, 5.2, float(i % 2) * 0.8), -0.05)
		var dir := Vector3(cos(ang), lerpf(0.38, 0.62, float(i % 3) * 0.4), sin(ang)).normalized()
		var tip := start + dir * lerpf(2.4, 3.3, float(i % 2))
		_add_branch(st_bark, start, tip, 0.14, 0.04)
		_add_leaf_cluster(st_leaf, start.lerp(tip, 0.55), 1.52, 1.24, i * 13 + 6, Color(0.66, 0.60, 0.48), Color(1.10, 1.04, 0.90))
		_add_leaf_cluster(st_leaf, tip + Vector3(0.0, 0.24, 0.0), 1.65, 1.38, i * 23 + 11, Color(0.70, 0.64, 0.52), Color(1.14, 1.08, 0.94))
	_add_leaf_cluster(st_leaf, Vector3(-0.10, 6.9, -0.06), 2.15, 1.68, 79, Color(0.70, 0.64, 0.54), Color(1.14, 1.08, 0.96))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.92, 0.72, 0.34), 0.18, 2.4))


static func _build_ash_tree() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.31, 0.09, 9.6, 8, 0.22, -0.14)
	_add_roots(st_bark, 4, 0.90, 0.17)
	for i in 8:
		var frac := float(i) / 7.0
		var ang := float(i) * 2.15
		var start := Vector3(0.12 * frac, lerpf(4.4, 8.2, frac), -0.08 * frac)
		var dir := Vector3(cos(ang), 0.48 + frac * 0.15, sin(ang)).normalized()
		var tip := start + dir * lerpf(2.8, 1.5, frac)
		_add_branch(st_bark, start, tip, 0.10, 0.025)
		_add_leaf_cluster(st_leaf, start.lerp(tip, 0.68), lerpf(1.48, 1.08, frac), lerpf(1.18, 0.92, frac), i * 17 + 1, Color(0.62, 0.68, 0.56), Color(1.06, 1.12, 0.98))
	_add_leaf_cluster(st_leaf, Vector3(0.14, 9.2, -0.10), 1.65, 1.38, 93, Color(0.66, 0.72, 0.60), Color(1.10, 1.14, 1.02))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(true), st_leaf, HollowMaterials.get_foliage_card_material("birch_leaves", Color(0.64, 0.80, 0.56), 0.20, 2.4))


static func _build_alder() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.26, 0.07, 8.2, 8, -0.12, 0.16)
	_add_roots(st_bark, 4, 0.78, 0.14)
	for i in 7:
		var frac := float(i) / 6.0
		var ang := float(i) * 1.9 + 0.4
		var start := Vector3(-0.08 * frac, lerpf(3.0, 6.8, frac), 0.10 * frac)
		var dir := Vector3(cos(ang), 0.36 + frac * 0.18, sin(ang)).normalized()
		var tip := start + dir * lerpf(2.1, 1.2, frac)
		_add_branch(st_bark, start, tip, 0.085, 0.02)
		_add_leaf_cluster(st_leaf, start.lerp(tip, 0.65), lerpf(1.32, 0.96, frac), lerpf(1.08, 0.82, frac), i * 13 + 5, Color(0.60, 0.66, 0.54), Color(1.06, 1.12, 0.98))
	_add_leaf_cluster(st_leaf, Vector3(-0.08, 7.6, 0.10), 1.42, 1.22, 83, Color(0.64, 0.70, 0.58), Color(1.10, 1.14, 1.00))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("birch_leaves", Color(0.56, 0.76, 0.48), 0.18, 2.2))


static func _build_linden() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.40, 0.14, 7.2, 8, 0.08, -0.06)
	_add_roots(st_bark, 6, 1.20, 0.23)
	for i in 6:
		var ang := TAU * float(i) / 6.0
		var start := Vector3(0.0, lerpf(3.6, 5.4, float(i % 2) * 0.7), 0.0)
		var dir := Vector3(cos(ang), 0.56, sin(ang)).normalized()
		var tip := start + dir * 2.8
		_add_branch(st_bark, start, tip, 0.16, 0.045)
		_add_leaf_cluster(st_leaf, start.lerp(tip, 0.58), 1.62, 1.35, i * 19 + 2, Color(0.62, 0.68, 0.56), Color(1.08, 1.14, 1.00))
		_add_leaf_cluster(st_leaf, tip + Vector3(0.0, 0.25, 0.0), 1.72, 1.42, i * 29 + 3, Color(0.66, 0.72, 0.60), Color(1.12, 1.16, 1.02))
	_add_leaf_cluster(st_leaf, Vector3(0.0, 7.5, 0.0), 2.35, 1.95, 71, Color(0.66, 0.74, 0.62), Color(1.12, 1.16, 1.04))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(true), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.76, 0.90, 0.54), 0.18, 2.4))


static func _build_chestnut() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.46, 0.18, 6.4, 8, -0.14, -0.12)
	_add_roots(st_bark, 6, 1.38, 0.27)
	for i in 7:
		var ang := TAU * float(i) / 7.0 + 0.12
		var start := Vector3(-0.08, lerpf(3.2, 5.0, float(i % 2) * 0.7), -0.06)
		var dir := Vector3(cos(ang), lerpf(0.28, 0.56, float(i % 3) * 0.4), sin(ang)).normalized()
		var tip := start + dir * lerpf(2.9, 3.8, float(i % 2))
		_add_branch(st_bark, start, tip, 0.19, 0.05)
		_add_leaf_cluster(st_leaf, start.lerp(tip, 0.54), 1.68, 1.35, i * 13 + 9, Color(0.58, 0.66, 0.52), Color(1.04, 1.10, 0.96))
		_add_leaf_cluster(st_leaf, tip + Vector3(0.0, 0.22, 0.0), 1.82, 1.48, i * 23 + 4, Color(0.62, 0.70, 0.56), Color(1.10, 1.14, 1.00))
	_add_leaf_cluster(st_leaf, Vector3(-0.08, 6.8, -0.06), 2.42, 1.85, 97, Color(0.64, 0.72, 0.58), Color(1.12, 1.16, 1.02))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.58, 0.78, 0.46), 0.16, 2.3))


## --- 4 exklusive Biom-Strukturen (keine normalen Baeume!) ---

static func _build_glass_tree() -> ArrayMesh:
	var st_trunk := _new_st()
	var st_petals := _new_st()
	_add_trunk(st_trunk, 0.30, 0.08, 8.6, 8, 0.34, -0.22)
	_add_roots(st_trunk, 6, 1.48, 0.18)
	for i in 7:
		var ang := TAU * float(i) / 7.0 + 0.28
		var start := Vector3(0.16, lerpf(3.4, 7.2, float(i % 3) * 0.45), -0.10)
		var dir := Vector3(cos(ang), lerpf(0.32, 0.65, float(i % 2)), sin(ang)).normalized()
		var tip := start + dir * lerpf(2.9, 4.1, float(i % 2))
		_add_branch(st_trunk, start, tip, 0.11, 0.032)
		# Feine geschwungene Kristall-Zweigfaecher (keine klobigen Saeulen!)
		for p in 4:
			var pa := ang + (float(p) - 1.5) * 0.52
			var pdir := Vector3(cos(pa), 0.46 + float(p % 2) * 0.30, sin(pa)).normalized()
			_add_prism_shard(st_petals, start.lerp(tip, 0.38 + float(p) * 0.18), pdir, 0.18, 1.55 + float(p % 2) * 0.45)
	for k in 6:
		var ang := TAU * float(k) / 6.0
		_add_prism_shard(st_petals, Vector3(0.28, 7.9, -0.18), Vector3(cos(ang) * 0.50, 0.86, sin(ang) * 0.50).normalized(), 0.22, 2.15)
	var m_trunk := HollowMaterials.get_cached_standard_material("glass_trunk", Color(0.20, 0.64, 0.78), 0.16, 0.18, Color(0.12, 0.70, 0.88), 0.38, 0.86)
	var m_petals := HollowMaterials.get_cached_standard_material("glass_petals", Color(0.36, 0.64, 0.96), 0.12, 0.18, Color(0.28, 0.58, 0.94), 0.52, 0.74)
	return _commit_two_surface(st_trunk, m_trunk, st_petals, m_petals)


static func _build_charred_tree() -> ArrayMesh:
	var st_trunk := _new_st()
	var st_ember := _new_st()
	_add_trunk(st_trunk, 0.36, 0.09, 8.6, 7, 0.42, -0.26)
	_add_roots(st_trunk, 5, 1.12, 0.20)
	for i in 6:
		var frac := float(i) / 5.0
		var ang := float(i) * 1.45 + 0.22
		var start := Vector3(0.22 * frac, lerpf(2.6, 6.8, frac), -0.14 * frac)
		var dir := Vector3(cos(ang), lerpf(0.24, 0.58, float(i % 2)), sin(ang)).normalized()
		var mid := start + dir * lerpf(1.25, 0.65, frac) + Vector3(0.0, 0.22, 0.0)
		var tip_dir := (dir + Vector3(cos(ang + 0.7) * 0.32, 0.42, sin(ang + 0.7) * 0.32)).normalized()
		var tip := mid + tip_dir * lerpf(1.15, 0.55, frac)
		_add_branch(st_trunk, start, mid, 0.14 * (1.0 - frac * 0.35), 0.075 * (1.0 - frac * 0.3))
		_add_branch(st_trunk, mid, tip, 0.075 * (1.0 - frac * 0.3), 0.022)
		if i < 4:
			var sub_dir := (dir + Vector3(cos(ang - 1.0) * 0.45, 0.38, sin(ang - 1.0) * 0.45)).normalized()
			_add_branch(st_trunk, mid, mid + sub_dir * 0.85, 0.055, 0.016)
	# Glutrisse eng am unteren verkohlten Stamm
	_add_prism_shard(st_ember, Vector3(0.06, 0.45, 0.20), Vector3(0.06, 0.99, -0.02).normalized(), 0.065, 1.75)
	_add_prism_shard(st_ember, Vector3(-0.14, 1.35, -0.12), Vector3(0.05, 0.99, 0.02).normalized(), 0.055, 1.50)
	var m_bark := HollowMaterials.get_cached_standard_material("charred_bark", Color(0.09, 0.08, 0.09), 0.96, 0.0)
	var m_ember := HollowMaterials.get_cached_standard_material("charred_ember", Color(0.28, 0.14, 0.10), 0.85, 0.0, Color(0.95, 0.28, 0.05), 0.65)
	return _commit_two_surface(st_trunk, m_bark, st_ember, m_ember)


static func _build_futuro_pylon() -> ArrayMesh:
	var st_body := _new_st()
	var st_glow := _new_st()
	# Verwitterter, schraeg stehender Schiefer-Titan-Monolith mit Sockelplinthe (kein schwarzer Kegel-Klumpen!)
	_add_box_taper(st_body, Vector3(0.0, -0.65, 0.0), 1.25, 0.95, 0.98, 0.72, 1.35)
	_add_box_taper(st_body, Vector3(0.04, 0.55, -0.04), 0.82, 0.58, 0.42, 0.30, 5.8)
	_add_branch(st_body, Vector3(0.86, -0.4, 0.20), Vector3(0.32, 3.6, 0.08), 0.24, 0.11)
	_add_branch(st_body, Vector3(-0.80, -0.4, -0.18), Vector3(-0.28, 2.8, -0.06), 0.22, 0.10)
	# Feine eingelassene Cyan-Energiefugen an den Seitenkanten
	_add_prism_shard(st_glow, Vector3(0.56, 1.15, 0.0), Vector3(-0.07, 0.99, 0.0).normalized(), 0.042, 3.9)
	_add_prism_shard(st_glow, Vector3(-0.56, 1.35, 0.0), Vector3(0.07, 0.99, 0.0).normalized(), 0.040, 3.3)
	var m_body := HollowMaterials.get_cached_standard_material("futuro_metal", Color(0.28, 0.31, 0.35), 0.62, 0.38)
	var m_glow := HollowMaterials.get_cached_standard_material("futuro_cyan", Color(0.14, 0.72, 0.88), 0.26, 0.05, Color(0.12, 0.68, 0.86), 0.48)
	return _commit_two_surface(st_body, m_body, st_glow, m_glow)


static func _build_crystal_spire_shore() -> ArrayMesh:
	var st_base := _new_st()
	var st_crys := _new_st()
	_add_prism_shard(st_base, Vector3(0.0, -0.55, 0.0), Vector3(0.12, 0.99, -0.08).normalized(), 0.82, 1.45)
	_add_prism_shard(st_crys, Vector3(0.0, 0.15, 0.0), Vector3(0.06, 0.99, -0.05).normalized(), 0.42, 4.4)
	_add_prism_shard(st_crys, Vector3(0.55, 0.0, 0.24), Vector3(0.32, 0.93, 0.16).normalized(), 0.28, 3.0)
	_add_prism_shard(st_crys, Vector3(-0.48, 0.0, -0.18), Vector3(-0.28, 0.94, -0.14).normalized(), 0.26, 2.6)
	var m_base := HollowMaterials.get_cached_standard_material("crystal_shore_base", Color(0.76, 0.80, 0.80), 0.62, 0.05)
	var m_crys := HollowMaterials.get_cached_standard_material("crystal_shore_prism", Color(0.46, 0.92, 0.90), 0.12, 0.15, Color(0.24, 0.82, 0.82), 0.52, 0.80)
	return _commit_two_surface(st_base, m_base, st_crys, m_crys)


## --- 8 benannte Blumen + Glas-Lotus + Aschehaufen ---

static func _build_flower_cluster(stem_col: Color, petal_col: Color, center_col: Color, droop: float, em_energy: float) -> ArrayMesh:
	var st_stem := _new_st()
	var st_petal := _new_st()
	var count := 4
	for i in count:
		var ang := TAU * float(i) / float(count) + 0.35
		var rad := 0.14 + float(i % 2) * 0.14
		var h := 0.42 + float(i % 3) * 0.14
		var base := Vector3(cos(ang) * rad * 0.5, 0.0, sin(ang) * rad * 0.5)
		var top := Vector3(cos(ang) * (rad + droop * 0.18), h - droop * 0.12, sin(ang) * (rad + droop * 0.18))
		_add_branch(st_stem, base, top, 0.022, 0.014)
		for p in 5:
			var pa := TAU * float(p) / 5.0 + float(i) * 0.4
			var pdir := Vector3(cos(pa), 0.25 - droop * 0.65, sin(pa)).normalized()
			_add_prism_shard(st_petal, top, pdir, 0.042, 0.16)
		_add_prism_shard(st_stem, top - Vector3(0.0, 0.02, 0.0), Vector3.UP, 0.045, 0.07)
	var key_s := "fl_stem_%s" % stem_col.to_html(false)
	var key_p := "fl_pet_%s_%.2f" % [petal_col.to_html(false), em_energy]
	var m_stem := HollowMaterials.get_cached_standard_material(key_s, stem_col.lerp(center_col, 0.28), 0.78, 0.0)
	var m_petal := HollowMaterials.get_cached_standard_material(key_p, petal_col, 0.35 if em_energy > 0.1 else 0.72, 0.0, petal_col, em_energy)
	return _commit_two_surface(st_stem, m_stem, st_petal, m_petal)


static func _build_lavender_cluster() -> ArrayMesh:
	var st_stem := _new_st()
	var st_bloom := _new_st()
	for i in 6:
		var ang := TAU * float(i) / 6.0
		var rad := 0.10 + float(i % 2) * 0.12
		var base := Vector3(cos(ang) * rad * 0.5, 0.0, sin(ang) * rad * 0.5)
		var top := Vector3(cos(ang) * (rad + 0.06), 0.58 + float(i % 3) * 0.09, sin(ang) * (rad + 0.06))
		_add_branch(st_stem, base, top, 0.018, 0.010)
		_add_prism_shard(st_bloom, top - Vector3(0.0, 0.18, 0.0), (top - base).normalized(), 0.055, 0.30)
	var m_stem := HollowMaterials.get_cached_standard_material("lav_stem", Color(0.24, 0.42, 0.24), 0.85, 0.0)
	var m_bloom := HollowMaterials.get_cached_standard_material("lav_bloom", Color(0.56, 0.36, 0.84), 0.68, 0.0)
	return _commit_two_surface(st_stem, m_stem, st_bloom, m_bloom)


static func _build_glass_lotus() -> ArrayMesh:
	var st_base := _new_st()
	var st_petals := _new_st()
	for p in 6:
		var ang := TAU * float(p) / 6.0
		_add_prism_shard(st_base, Vector3(0.0, 0.04, 0.0), Vector3(cos(ang) * 0.86, 0.32, sin(ang) * 0.86).normalized(), 0.10, 0.62)
		_add_prism_shard(st_petals, Vector3(0.0, 0.10, 0.0), Vector3(cos(ang + 0.52) * 0.48, 0.84, sin(ang + 0.52) * 0.48).normalized(), 0.09, 0.72)
	var m_base := HollowMaterials.get_cached_standard_material("glass_lotus_base", Color(0.16, 0.72, 0.88), 0.14, 0.18, Color(0.10, 0.76, 0.96), 0.72, 0.80)
	var m_petals := HollowMaterials.get_cached_standard_material("glass_lotus_petals", Color(0.58, 0.38, 0.96), 0.12, 0.18, Color(0.60, 0.28, 0.96), 0.88, 0.76)
	return _commit_two_surface(st_base, m_base, st_petals, m_petals)


static func _build_ash_mound() -> ArrayMesh:
	# Organischer, sanft abgerundeter Asche-/Schlackehuegel (keine eckigen 5-Kant-Pyramiden!)
	var st_ash := _new_st()
	st_ash.set_smooth_group(0)
	_add_smooth_mound_dome(st_ash, Vector3(0.0, -0.10, 0.0), Vector3(0.86, 0.34, 0.78), 10, 6, 1.3)
	_add_smooth_mound_dome(st_ash, Vector3(0.38, -0.12, 0.22), Vector3(0.50, 0.22, 0.44), 8, 5, 2.1)
	_add_smooth_mound_dome(st_ash, Vector3(-0.32, -0.12, -0.18), Vector3(0.46, 0.20, 0.40), 8, 5, 3.7)
	st_ash.generate_normals()
	var st_cinder := _new_st()
	st_cinder.set_smooth_group(0)
	_add_smooth_mound_dome(st_cinder, Vector3(-0.06, 0.14, 0.04), Vector3(0.24, 0.10, 0.20), 6, 4, 5.2)
	_add_smooth_mound_dome(st_cinder, Vector3(0.22, 0.08, -0.10), Vector3(0.16, 0.07, 0.14), 6, 4, 7.4)
	st_cinder.generate_normals()
	var m_ash := HollowMaterials.get_rock_material("basalt")
	var m_cinder := HollowMaterials.get_cached_standard_material("ash_mound_ember", Color(0.22, 0.12, 0.09), 0.90, 0.0, Color(0.90, 0.28, 0.05), 0.42)
	return _commit_two_surface(st_ash, m_ash, st_cinder, m_cinder)


static func _add_smooth_mound_dome(st: SurfaceTool, center: Vector3, radii: Vector3, segs: int, rings: int, seed_f: float) -> void:
	for r_i in rings:
		var v0 := float(r_i) / float(rings)
		var v1 := float(r_i + 1) / float(rings)
		var phi0 := v0 * (PI * 0.56)
		var phi1 := v1 * (PI * 0.56)
		for s_i in segs:
			var a0 := TAU * float(s_i) / float(segs)
			var a1 := TAU * float(s_i + 1) / float(segs)
			var p00 := _mound_pt(center, radii, phi0, a0, seed_f)
			var p10 := _mound_pt(center, radii, phi0, a1, seed_f)
			var p11 := _mound_pt(center, radii, phi1, a1, seed_f)
			var p01 := _mound_pt(center, radii, phi1, a0, seed_f)
			st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p11)
			st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p01)


static func _mound_pt(center: Vector3, radii: Vector3, phi: float, ang: float, seed_f: float) -> Vector3:
	var sp := sin(phi)
	var cp := cos(phi)
	var wobble := 1.0 + sin(ang * 3.0 + seed_f) * 0.09 * sp + cos(ang * 2.0 - seed_f * 1.4) * 0.06 * cp
	return center + Vector3(cos(ang) * sp * radii.x * wobble, cp * radii.y * (0.94 + 0.08 * sin(seed_f + ang)), sin(ang) * sp * radii.z * wobble)


static func _add_prism_shard(st: SurfaceTool, origin: Vector3, dir: Vector3, rad: float, length: float) -> void:
	st.set_smooth_group(-1)
	var up := dir.normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up).normalized()
	var sides := 5
	var b_pts: Array[Vector3] = []
	var m_pts: Array[Vector3] = []
	for i in sides:
		var a := TAU * float(i) / float(sides)
		var ring := side * cos(a) + fwd * sin(a)
		b_pts.append(origin + ring * rad)
		m_pts.append(origin + up * (length * 0.62) + ring * (rad * 0.72))
	var tip := origin + up * length
	for i in sides:
		var j := (i + 1) % sides
		_emit_uv_quad(st, b_pts[i], b_pts[j], m_pts[j], m_pts[i], Vector2(0, 1), Vector2(1, 1), Vector2(1, 0.4), Vector2(0, 0.4))
		st.set_uv(Vector2(0, 0.4)); st.add_vertex(m_pts[i])
		st.set_uv(Vector2(1, 0.4)); st.add_vertex(m_pts[j])
		st.set_uv(Vector2(0.5, 0)); st.add_vertex(tip)


static func _add_box_taper(st: SurfaceTool, base: Vector3, bx: float, bz: float, tx: float, tz: float, h: float) -> void:
	st.set_smooth_group(-1)
	var b := [
		base + Vector3(-bx, 0.0, -bz), base + Vector3(bx, 0.0, -bz),
		base + Vector3(bx, 0.0, bz), base + Vector3(-bx, 0.0, bz)
	]
	var t := [
		base + Vector3(-tx, h, -tz), base + Vector3(tx, h, -tz),
		base + Vector3(tx, h, tz), base + Vector3(-tx, h, tz)
	]
	for i in 4:
		var j := (i + 1) % 4
		_emit_uv_quad(st, b[i], b[j], t[j], t[i], Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))
	_emit_uv_quad(st, t[0], t[1], t[2], t[3], Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))


## --- Etappe 3: Zwergenwald-, Altbaum-, Verbrannt-, Moder- & Boden-Assets (eigene Silhouetten!) ---

static func _build_dwarf_oak() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.42, 0.20, 4.4, 8, 0.55, -0.35)
	_add_roots(st_bark, 6, 1.35, 0.24)
	for i in 6:
		var ang := TAU * float(i) / 6.0 + 0.3
		var start := Vector3(0.28, lerpf(2.2, 3.6, float(i % 2) * 0.8), -0.16)
		var dir := Vector3(cos(ang), 0.26, sin(ang)).normalized()
		var tip := start + dir * lerpf(2.0, 2.8, float(i % 3) * 0.4)
		_add_branch(st_bark, start, tip, 0.16, 0.05)
		_add_leaf_cluster(st_leaf, start.lerp(tip, 0.55), 1.35, 1.05, i * 11 + 1, Color(0.62, 0.68, 0.58), Color(1.06, 1.12, 0.98))
		_add_leaf_cluster(st_leaf, tip + Vector3(0.0, 0.25, 0.0), 1.48, 1.18, i * 17 + 5, Color(0.66, 0.72, 0.62), Color(1.10, 1.14, 1.02))
	_add_leaf_cluster(st_leaf, Vector3(0.28, 4.3, -0.14), 1.95, 1.45, 73, Color(0.68, 0.74, 0.64), Color(1.12, 1.16, 1.04))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.76, 0.88, 0.62), 0.14, 2.5))


static func _build_dwarf_birch() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	for s in 3:
		var ang := TAU * float(s) / 3.0 + 0.2
		var b := Vector3(cos(ang) * 0.25, 0.0, sin(ang) * 0.25)
		var mid := Vector3(cos(ang) * 0.72, 2.0 + float(s) * 0.25, sin(ang) * 0.72)
		var top := Vector3(cos(ang) * 1.15, 3.9 + float(s % 2) * 0.8, sin(ang) * 1.15)
		_add_branch(st_bark, b, mid, 0.13, 0.09)
		_add_branch(st_bark, mid, top, 0.09, 0.03)
		_add_leaf_cluster(st_leaf, mid.lerp(top, 0.62), 1.18, 0.96, s * 19 + 3, Color(0.70, 0.78, 0.62), Color(1.10, 1.16, 1.00))
		_add_leaf_cluster(st_leaf, top + Vector3(0.0, 0.2, 0.0), 1.28, 1.08, s * 23 + 7, Color(0.74, 0.82, 0.66), Color(1.14, 1.18, 1.04))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material_typed("birch"), st_leaf, HollowMaterials.get_foliage_card_material("birch_leaves", Color(0.88, 0.94, 0.72), 0.16, 2.5))


static func _build_dwarf_pine() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.30, 0.10, 4.9, 8, 0.72, 0.32, Color(0.56, 0.52, 0.47), Color(1.18, 0.68, 0.42))
	_add_roots(st_bark, 4, 1.05, 0.18, Color(0.54, 0.50, 0.45))
	for t in 4:
		var frac := float(t) / 3.0
		var y := lerpf(1.8, 4.4, frac)
		var span := lerpf(2.6, 1.15, frac)
		for b in 4:
			var ang := float(t) * 0.8 + TAU * float(b) / 4.0 + 0.3
			var dir := Vector3(cos(ang) * 1.12, 0.10, sin(ang) * 0.88).normalized()
			var start := Vector3(frac * 0.55, y, frac * 0.25)
			var tip := start + dir * (span * 0.68)
			_add_branch(st_bark, start, tip, 0.09, 0.03, Color(1.14, 0.66, 0.40))
			_add_card(st_leaf, start, dir, span * 0.92, span * 0.94, 0.10, 0.16, Color(0.66, 0.74, 0.64), Color(1.08, 1.14, 1.02))
			_add_card(st_leaf, start.lerp(tip, 0.32), dir, span * 0.74, span * 0.78, -0.42, 0.18, Color(0.70, 0.78, 0.68), Color(1.10, 1.16, 1.04))
	_add_leaf_cluster(st_leaf, Vector3(0.55, 4.65, 0.25), 1.18, 0.92, 41, Color(0.70, 0.78, 0.68), Color(1.12, 1.16, 1.04))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material_typed("pine"), st_leaf, HollowMaterials.get_foliage_card_material("pine_bough", Color(0.84, 0.94, 0.78), 0.12, 2.0))


static func _build_ancient_gnarled() -> ArrayMesh:
	var st_bark := _new_st()
	var st_leaf := _new_st()
	_add_trunk(st_bark, 0.82, 0.32, 7.6, 10, 0.95, -0.58)
	_add_roots(st_bark, 7, 2.35, 0.34)
	for i in 7:
		var ang := TAU * float(i) / 7.0
		var y0 := lerpf(3.4, 6.2, float(i % 3) * 0.45)
		var start := Vector3(0.45, y0, -0.28)
		var mid := start + Vector3(cos(ang) * 1.9, 0.8, sin(ang) * 1.9)
		var tip := mid + Vector3(cos(ang + 0.3) * 2.1, 0.5, sin(ang + 0.3) * 2.1)
		_add_branch(st_bark, start, mid, 0.28, 0.16)
		_add_branch(st_bark, mid, tip, 0.16, 0.06)
		_add_leaf_cluster(st_leaf, mid + Vector3(0.0, 0.35, 0.0), 1.75, 1.35, i * 13 + 2, Color(0.58, 0.66, 0.54), Color(1.04, 1.10, 0.96))
		_add_leaf_cluster(st_leaf, tip + Vector3(0.0, 0.30, 0.0), 1.85, 1.45, i * 29 + 9, Color(0.64, 0.72, 0.58), Color(1.10, 1.14, 1.00))
	_add_leaf_cluster(st_leaf, Vector3(0.55, 7.2, -0.35), 2.55, 1.95, 101, Color(0.64, 0.70, 0.58), Color(1.12, 1.16, 1.02))
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_leaf, HollowMaterials.get_foliage_card_material("oak_leaves", Color(0.76, 0.88, 0.64), 0.12, 2.0))


static func _build_burned_tree() -> ArrayMesh:
	var st_trunk := _new_st()
	var st_ash := _new_st()
	# Angesengter Stamm mit abgebrochenen spitzen Aesten (klar verschieden von charred_tree!)
	_add_trunk(st_trunk, 0.36, 0.11, 7.8, 7, 0.48, -0.26)
	_add_roots(st_trunk, 4, 1.12, 0.16)
	for i in 5:
		var ang := TAU * float(i) / 5.0 + 0.4
		var start := Vector3(0.18, lerpf(2.8, 6.4, float(i) / 4.0), -0.10)
		var dir := Vector3(cos(ang), 0.45 - float(i % 2) * 0.25, sin(ang)).normalized()
		var tip := start + dir * lerpf(1.4, 2.2, float(i % 3) * 0.35)
		_add_branch(st_trunk, start, tip, 0.09, 0.025)
		_add_prism_shard(st_ash, tip, dir, 0.06, 0.45)
	_add_prism_shard(st_ash, Vector3(0.32, 7.5, -0.18), Vector3(0.18, 0.96, -0.12).normalized(), 0.11, 0.95)
	var m_scorched := HollowMaterials.get_cached_standard_material("burned_bark", Color(0.20, 0.15, 0.13), 0.95, 0.0)
	var m_ash := HollowMaterials.get_cached_standard_material("burned_tips", Color(0.36, 0.33, 0.32), 0.98, 0.0)
	return _commit_two_surface(st_trunk, m_scorched, st_ash, m_ash)


static func _build_decayed_tree() -> ArrayMesh:
	var st_wood := _new_st()
	var st_moss := _new_st()
	# Schiefer, angebrochener Moder-Stamm mit Konsolenpilzen & Moospolstern
	_add_trunk(st_wood, 0.42, 0.24, 5.1, 7, 1.05, 0.45)
	_add_roots(st_wood, 5, 1.30, 0.22)
	_add_branch(st_wood, Vector3(0.55, 2.9, 0.22), Vector3(1.65, 3.6, 0.58), 0.16, 0.06)
	_add_branch(st_wood, Vector3(0.88, 4.1, 0.38), Vector3(0.32, 4.9, 1.15), 0.14, 0.05)
	for f in 5:
		var fy := lerpf(0.9, 3.8, float(f) / 4.0)
		var fa := float(f) * 1.4
		_add_prism_shard(st_moss, Vector3(0.20 * float(f), fy, 0.08 * float(f)) + Vector3(cos(fa) * 0.28, 0.0, sin(fa) * 0.28), Vector3(cos(fa), 0.18, sin(fa)).normalized(), 0.22, 0.38)
	var m_wood := HollowMaterials.get_cached_standard_material("decayed_wood", Color(0.28, 0.23, 0.18), 0.96, 0.0)
	var m_moss := HollowMaterials.get_cached_standard_material("decayed_moss", Color(0.26, 0.42, 0.18), 0.92, 0.0)
	return _commit_two_surface(st_wood, m_wood, st_moss, m_moss)


static func _build_stump() -> ArrayMesh:
	var st_bark := _new_st()
	var st_cut := _new_st()
	_add_trunk(st_bark, 0.54, 0.38, 1.15, 9, 0.04, 0.02)
	_add_roots(st_bark, 6, 1.32, 0.22)
	_add_box_taper(st_cut, Vector3(0.02, 1.08, 0.01), 0.34, 0.34, 0.33, 0.33, 0.08)
	var m_cut := HollowMaterials.get_cached_standard_material("stump_cut", Color(0.58, 0.44, 0.28), 0.88, 0.0)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_cut, m_cut)


static func _build_fallen_log() -> ArrayMesh:
	var st_bark := _new_st()
	var st_moss := _new_st()
	_add_branch(st_bark, Vector3(-2.6, 0.22, 0.0), Vector3(2.8, 0.28, 0.22), 0.36, 0.28)
	_add_branch(st_bark, Vector3(-0.8, 0.34, 0.05), Vector3(-1.3, 0.95, 0.72), 0.12, 0.04)
	_add_branch(st_bark, Vector3(1.1, 0.36, 0.12), Vector3(1.65, 0.88, -0.48), 0.10, 0.04)
	st_moss.set_smooth_group(0)
	for i in 4:
		var x := lerpf(-1.8, 1.8, float(i) / 3.0)
		_add_smooth_mound_dome(st_moss, Vector3(x, 0.46, 0.06), Vector3(0.42, 0.12, 0.24), 7, 4, float(i) * 1.9 + 0.7)
	var m_moss := HollowMaterials.get_cached_standard_material("log_moss", Color(0.24, 0.42, 0.17), 0.94, 0.0)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_moss, m_moss)


static func _build_root_cluster() -> ArrayMesh:
	var st_bark := _new_st()
	var st_moss := _new_st()
	st_moss.set_smooth_group(0)
	for i in 5:
		var ang := TAU * float(i) / 5.0
		var p0 := Vector3(cos(ang) * 0.18, 0.15, sin(ang) * 0.18)
		var p1 := Vector3(cos(ang) * 0.92, 0.62 + float(i % 2) * 0.20, sin(ang) * 0.92)
		var p2 := Vector3(cos(ang) * 1.95, -0.10, sin(ang) * 1.95)
		_add_branch(st_bark, p0, p1, 0.16, 0.12)
		_add_branch(st_bark, p1, p2, 0.12, 0.05)
		_add_smooth_mound_dome(st_moss, p1 + Vector3(0.0, 0.04, 0.0), Vector3(0.24, 0.10, 0.22), 6, 4, float(i) * 2.3)
	var m_moss := HollowMaterials.get_cached_standard_material("root_moss", Color(0.24, 0.40, 0.16), 0.94, 0.0)
	return _commit_two_surface(st_bark, HollowMaterials.get_bark_material(false), st_moss, m_moss)


static func _build_mushroom_cluster() -> ArrayMesh:
	var st_stem := _new_st()
	var st_cap := _new_st()
	for i in 5:
		var ang := TAU * float(i) / 5.0 + 0.2
		var r := 0.12 + float(i % 2) * 0.16
		var h := 0.26 + float(i % 3) * 0.13
		var base := Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		var top := base + Vector3(cos(ang) * 0.04, h, sin(ang) * 0.04)
		_add_branch(st_stem, base, top, 0.042, 0.030)
		_add_prism_shard(st_cap, top - Vector3(0.0, 0.03, 0.0), Vector3.UP, 0.13 + float(i % 2) * 0.04, 0.12)
	var m_stem := HollowMaterials.get_cached_standard_material("mush_stem", Color(0.84, 0.78, 0.66), 0.85, 0.0)
	var m_cap := HollowMaterials.get_cached_standard_material("mush_cap", Color(0.68, 0.28, 0.18), 0.68, 0.0)
	return _commit_two_surface(st_stem, m_stem, st_cap, m_cap)


static func _build_moss_patch() -> ArrayMesh:
	# Sanft gerundete organische Moospolster statt spitzer Prismen-Zacken (Ziel 06)
	var st_a := _new_st()
	var st_b := _new_st()
	st_a.set_smooth_group(0)
	st_b.set_smooth_group(0)
	for i in 5:
		var ang := TAU * float(i) / 5.0 + 0.25
		var p := Vector3(cos(ang) * 0.30, -0.04, sin(ang) * 0.30)
		var rx := 0.34 + float(i % 2) * 0.08
		_add_smooth_mound_dome(st_a, p, Vector3(rx, 0.12 + float(i % 2) * 0.04, rx * 0.88), 7, 4, float(i) * 1.7 + 0.5)
	_add_smooth_mound_dome(st_b, Vector3(0.0, -0.02, 0.0), Vector3(0.44, 0.16, 0.38), 8, 5, 3.1)
	var m_a := HollowMaterials.get_cached_standard_material("moss_dark", Color(0.18, 0.35, 0.12), 0.96, 0.0)
	var m_b := HollowMaterials.get_cached_standard_material("moss_light", Color(0.28, 0.49, 0.17), 0.94, 0.0)
	return _commit_two_surface(st_a, m_a, st_b, m_b)


static func _build_fallen_leaves() -> ArrayMesh:
	# Flach aufliegende, leicht gewoelbte Herbstlaub-Blaetter statt senkrechter Prismen (Ziel 06)
	var st_a := _new_st()
	var st_b := _new_st()
	for i in 10:
		var ang := float(i) * 2.39996 + 0.3
		var rad := 0.10 + float(i % 4) * 0.18
		var p := Vector3(cos(ang) * rad, 0.03 + float(i % 3) * 0.012, sin(ang) * rad)
		var target_st := st_a if (i % 2 == 0) else st_b
		var dir := Vector3(cos(ang + 0.7), 0.06, sin(ang + 0.7)).normalized()
		_add_card(target_st, p, dir, 0.14 + float(i % 2) * 0.05, 0.22 + float(i % 3) * 0.04, float(i % 3 - 1) * 0.18, 0.03)
	var m_a := HollowMaterials.get_cached_standard_material("leaf_amber", Color(0.56, 0.34, 0.14), 0.88, 0.0)
	var m_b := HollowMaterials.get_cached_standard_material("leaf_russet", Color(0.42, 0.26, 0.12), 0.90, 0.0)
	return _commit_two_surface(st_a, m_a, st_b, m_b)


static func _build_twigs() -> ArrayMesh:
	var st_a := _new_st()
	var st_b := _new_st()
	_add_branch(st_a, Vector3(-0.55, 0.04, -0.22), Vector3(0.52, 0.09, 0.18), 0.028, 0.018)
	_add_branch(st_a, Vector3(-0.18, 0.05, 0.46), Vector3(0.38, 0.10, -0.34), 0.024, 0.016)
	_add_branch(st_b, Vector3(0.05, 0.06, -0.05), Vector3(0.42, 0.24, 0.22), 0.018, 0.010)
	var m_a := HollowMaterials.get_cached_standard_material("twig_dark", Color(0.28, 0.21, 0.14), 0.94, 0.0)
	var m_b := HollowMaterials.get_cached_standard_material("twig_dry", Color(0.44, 0.35, 0.24), 0.92, 0.0)
	return _commit_two_surface(st_a, m_a, st_b, m_b)


static func _build_dry_shrub() -> ArrayMesh:
	var st_stem := _new_st()
	var st_tip := _new_st()
	for i in 7:
		var ang := TAU * float(i) / 7.0
		var dir := Vector3(cos(ang) * 0.72, 0.68, sin(ang) * 0.72).normalized()
		var p1 := dir * (0.45 + float(i % 3) * 0.14)
		_add_branch(st_stem, Vector3(0.0, 0.0, 0.0), p1, 0.032, 0.014)
		_add_prism_shard(st_tip, p1, dir, 0.055, 0.24)
	var m_stem := HollowMaterials.get_cached_standard_material("dry_shrub_wood", Color(0.44, 0.34, 0.22), 0.96, 0.0)
	var m_tip := HollowMaterials.get_cached_standard_material("dry_shrub_tip", Color(0.62, 0.50, 0.30), 0.94, 0.0)
	return _commit_two_surface(st_stem, m_stem, st_tip, m_tip)

