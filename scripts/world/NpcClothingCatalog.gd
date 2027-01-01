class_name NpcClothingCatalog
extends RefCounted

## Laedt und verwaltet separate, austauschbare Kleidungsteile (Etappe 2/4) aus data/npc_outfits.json,
## den datengetriebenen NPC-Kader + Tagesablauf aus data/village_npcs.json,
## Dialoge aus data/village_dialogues.json, gecachte Berufs-Koerpermaterialien (Material-Wiederverwendung
## fuer 60-FPS-Draw-Call-Budget) sowie kalibrierte Bone-Montage-Spezifikationen fuer NPCs & Spieler-Avatar.

const OUTFITS_PATH := "res://data/npc_outfits.json"
const VILLAGE_NPCS_PATH := "res://data/village_npcs.json"
const VILLAGE_DIALOGUES_PATH := "res://data/village_dialogues.json"

## Weibliche Oberteil-GLBs (aus dem 94,5%-Frauen-Mesh extrahiert -> beim maennlichen Spieler leicht aufskaliert)
const FEMALE_CONTOUR_PARTS := [
	"res://assets/models/npc_clothing/teil_kleid_hexe.glb",
	"res://assets/models/npc_clothing/teil_bluse_schuerze_baeuerin.glb",
	"res://assets/models/npc_clothing/teil_jacke_laterne.glb",
]

## Kalibrierte Bone-Montage fuer ALLE 27 tragbaren Kleidungs- & Accessoire-GLBs.
## Skelett-Referenzwerte (dorfbewohner_meshy_rig.glb / dorfbewohnerin_meshy_rig.glb):
##   mixamorig:Head   = (0, 1.640, -0.037) | Maennl. Kopfoberkante 1.900 (+0.260) | Weibl. Kopfoberkante 1.795 (+0.155)
##   mixamorig:Spine2 = (0, 1.410, -0.037)
##   mixamorig:Spine1 = (0, 1.254, -0.022) | alle teil_*.glb sind auf Welt-Y = 1.240 zentriert -> local_y = -0.014, local_z = +0.022
##   mixamorig:Hips   = (0, 1.009,  0.000)
const PART_MOUNT_SPECS := {
	# --- 9 Kopfbedeckungen (bone = "head") ---
	"res://assets/models/npc_clothing/barett_buergermeister.glb": {
		"bone": "head", "slot": "head",
		"pos_m": Vector3(0.0, 0.208, 0.014), "rot_m": Vector3(-3.0, 0.0, -4.0), "scale_m": Vector3(0.76, 0.90, 0.76),
		"pos_f": Vector3(0.0, 0.116, 0.012), "rot_f": Vector3(-3.0, 0.0, -4.0), "scale_f": Vector3(0.72, 0.86, 0.72),
	},
	"res://assets/models/npc_clothing/hut_stroh.glb": {
		"bone": "head", "slot": "head",
		"pos_m": Vector3(0.0, 0.208, 0.022), "rot_m": Vector3(-4.0, 0.0, 0.0), "scale_m": Vector3(0.95, 0.95, 0.95),
		"pos_f": Vector3(0.0, 0.114, 0.020), "rot_f": Vector3(-4.0, 0.0, 0.0), "scale_f": Vector3(0.89, 0.91, 0.89),
	},
	"res://assets/models/npc_clothing/hut_spitz_zauberer.glb": {
		"bone": "head", "slot": "head",
		"pos_m": Vector3(0.0, 0.204, 0.020), "rot_m": Vector3(-5.0, 0.0, 0.0), "scale_m": Vector3(0.94, 0.94, 0.94),
		"pos_f": Vector3(0.0, 0.112, 0.018), "rot_f": Vector3(-5.0, 0.0, 0.0), "scale_f": Vector3(0.88, 0.90, 0.88),
	},
	"res://assets/models/npc_clothing/hut_spitz_hexe.glb": {
		"bone": "head", "slot": "head",
		"pos_m": Vector3(0.0, 0.204, 0.020), "rot_m": Vector3(-5.0, 0.0, 0.0), "scale_m": Vector3(0.94, 0.94, 0.94),
		"pos_f": Vector3(0.0, 0.114, 0.018), "rot_f": Vector3(-5.0, 0.0, 0.0), "scale_f": Vector3(0.89, 0.91, 0.89),
	},
	"res://assets/models/npc_clothing/helm_wache.glb": {
		"bone": "head", "slot": "head",
		"pos_m": Vector3(0.0, 0.214, 0.014), "rot_m": Vector3(0.0, 0.0, 0.0), "scale_m": Vector3(0.86, 0.84, 0.88),
		"pos_f": Vector3(0.0, 0.118, 0.012), "rot_f": Vector3(0.0, 0.0, 0.0), "scale_f": Vector3(0.81, 0.80, 0.83),
	},
	"res://assets/models/npc_clothing/kappe_haendler.glb": {
		"bone": "head", "slot": "head",
		"pos_m": Vector3(0.0, 0.214, 0.028), "rot_m": Vector3(-4.0, 0.0, 0.0), "scale_m": Vector3(0.95, 0.93, 0.95),
		"pos_f": Vector3(0.0, 0.120, 0.025), "rot_f": Vector3(-4.0, 0.0, 0.0), "scale_f": Vector3(0.89, 0.89, 0.91),
	},
	"res://assets/models/npc_clothing/kappe_laterne.glb": {
		"bone": "head", "slot": "head",
		"pos_m": Vector3(0.0, 0.214, 0.028), "rot_m": Vector3(-4.0, 0.0, 0.0), "scale_m": Vector3(0.95, 0.93, 0.95),
		"pos_f": Vector3(0.0, 0.120, 0.025), "rot_f": Vector3(-4.0, 0.0, 0.0), "scale_f": Vector3(0.89, 0.89, 0.91),
	},
	"res://assets/models/npc_clothing/kappe_metzger.glb": {
		"bone": "head", "slot": "head",
		"pos_m": Vector3(0.0, 0.214, 0.028), "rot_m": Vector3(-4.0, 0.0, 0.0), "scale_m": Vector3(0.95, 0.93, 0.95),
		"pos_f": Vector3(0.0, 0.120, 0.025), "rot_f": Vector3(-4.0, 0.0, 0.0), "scale_f": Vector3(0.89, 0.89, 0.91),
	},
	"res://assets/models/npc_clothing/kappe_baumeister.glb": {
		"bone": "head", "slot": "head",
		"pos_m": Vector3(0.0, 0.214, 0.028), "rot_m": Vector3(-4.0, 0.0, 0.0), "scale_m": Vector3(0.95, 0.93, 0.95),
		"pos_f": Vector3(0.0, 0.120, 0.025), "rot_f": Vector3(-4.0, 0.0, 0.0), "scale_f": Vector3(0.89, 0.89, 0.91),
	},
	"res://assets/models/npc_clothing/kopftuch_baeuerin.glb": {
		"bone": "head", "slot": "head",
		"pos_m": Vector3(0.0, 0.184, 0.020), "rot_m": Vector3(-6.0, 0.0, 0.0), "scale_m": Vector3(1.04, 1.02, 1.04),
		"pos_f": Vector3(0.0, 0.094, 0.018), "rot_f": Vector3(-6.0, 0.0, 0.0), "scale_f": Vector3(0.98, 0.98, 1.00),
	},

	# --- 12 Torso-Oberteile / Maentel / Schuerzen / Roben (bone = "spine1") ---
	"res://assets/models/npc_clothing/teil_mantel_festlich.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, -0.014, 0.022), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.02, 1.00, 1.04),
		"pos_f": Vector3(0.0, -0.068, 0.020), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.93, 0.94, 0.95),
	},
	"res://assets/models/npc_clothing/teil_hemd_bauer.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, -0.014, 0.022), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.02, 1.00, 1.04),
		"pos_f": Vector3(0.0, -0.068, 0.020), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.92, 0.94, 0.95),
	},
	"res://assets/models/npc_clothing/teil_brustpanzer_wache.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, -0.014, 0.024), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.03, 1.00, 1.06),
		"pos_f": Vector3(0.0, -0.068, 0.022), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.93, 0.94, 0.96),
	},
	"res://assets/models/npc_clothing/teil_lederschuerze_schmied.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, -0.014, 0.028), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.03, 1.00, 1.05),
		"pos_f": Vector3(0.0, -0.068, 0.024), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.93, 0.94, 0.96),
	},
	"res://assets/models/npc_clothing/teil_schuerze_hell_metzger.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, -0.014, 0.028), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.03, 1.00, 1.05),
		"pos_f": Vector3(0.0, -0.068, 0.024), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.93, 0.94, 0.96),
	},
	"res://assets/models/npc_clothing/teil_weste_haendler.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, -0.014, 0.024), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.03, 1.00, 1.06),
		"pos_f": Vector3(0.0, -0.068, 0.022), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.92, 0.94, 0.96),
	},
	"res://assets/models/npc_clothing/teil_zunftweste_baumeister.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, -0.014, 0.024), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.03, 1.00, 1.06),
		"pos_f": Vector3(0.0, -0.068, 0.022), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.92, 0.94, 0.96),
	},
	"res://assets/models/npc_clothing/teil_gewand_lang.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, -0.014, 0.022), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.02, 1.00, 1.04),
		"pos_f": Vector3(0.0, -0.068, 0.020), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.93, 0.94, 0.95),
	},
	"res://assets/models/npc_clothing/teil_kutte_prediger.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, -0.014, 0.022), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.02, 1.00, 1.04),
		"pos_f": Vector3(0.0, -0.068, 0.020), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.93, 0.94, 0.95),
	},
	"res://assets/models/npc_clothing/teil_kleid_hexe.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, 0.048, 0.024), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.10, 1.05, 1.09),
		"pos_f": Vector3(0.0, -0.014, 0.022), "rot_f": Vector3.ZERO, "scale_f": Vector3(1.02, 1.00, 1.04),
	},
	"res://assets/models/npc_clothing/teil_bluse_schuerze_baeuerin.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, 0.048, 0.024), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.10, 1.05, 1.09),
		"pos_f": Vector3(0.0, -0.014, 0.022), "rot_f": Vector3.ZERO, "scale_f": Vector3(1.02, 1.00, 1.04),
	},
	"res://assets/models/npc_clothing/teil_jacke_laterne.glb": {
		"bone": "spine1", "slot": "torso",
		"pos_m": Vector3(0.0, 0.046, 0.024), "rot_m": Vector3.ZERO, "scale_m": Vector3(1.10, 1.05, 1.09),
		"pos_f": Vector3(0.0, -0.014, 0.022), "rot_f": Vector3.ZERO, "scale_f": Vector3(1.02, 1.00, 1.04),
	},

	# --- 1 Umhang (bone = "spine2") ---
	"res://assets/models/npc_clothing/umhang_kurz.glb": {
		"bone": "spine2", "slot": "cloak",
		"pos_m": Vector3(0.0, -0.195, -0.152), "rot_m": Vector3(12.0, 0.0, 0.0), "scale_m": Vector3(0.92, 1.04, 0.75),
		"pos_f": Vector3(0.0, -0.235, -0.138), "rot_f": Vector3(12.0, 0.0, 0.0), "scale_f": Vector3(0.84, 0.96, 0.72),
		"armor_offset": Vector3(0.0, 0.0, -0.042),
	},

	# --- 6 Accessoires (bone = "spine2" / "hips") ---
	"res://assets/models/npc_clothing/amtskette_gold.glb": {
		"bone": "spine2", "slot": "accessory",
		"pos_m": Vector3(0.0, 0.008, 0.132), "rot_m": Vector3(-24.0, 0.0, 0.0), "scale_m": Vector3(0.76, 0.72, 0.60),
		"pos_f": Vector3(0.0, -0.052, 0.120), "rot_f": Vector3(-24.0, 0.0, 0.0), "scale_f": Vector3(0.70, 0.66, 0.56),
		"armor_offset": Vector3(0.0, 0.0, 0.036),
	},
	"res://assets/models/npc_clothing/guertel_taschen.glb": {
		"bone": "hips", "slot": "accessory",
		"pos_m": Vector3(0.0, 0.068, 0.008), "rot_m": Vector3.ZERO, "scale_m": Vector3(0.98, 1.00, 0.98),
		"pos_f": Vector3(0.0, -0.008, 0.006), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.90, 0.94, 0.90),
		"armor_offset": Vector3(0.0, 0.0, 0.024),
	},
	"res://assets/models/npc_clothing/kordelguertel.glb": {
		"bone": "hips", "slot": "accessory",
		"pos_m": Vector3(0.0, 0.070, 0.008), "rot_m": Vector3.ZERO, "scale_m": Vector3(0.96, 1.00, 0.96),
		"pos_f": Vector3(0.0, -0.006, 0.006), "rot_f": Vector3.ZERO, "scale_f": Vector3(0.88, 0.94, 0.88),
		"armor_offset": Vector3(0.0, 0.0, 0.024),
	},
	"res://assets/models/npc_clothing/kraeutertasche.glb": {
		"bone": "hips", "slot": "accessory",
		"pos_m": Vector3(-0.215, -0.020, 0.045), "rot_m": Vector3(0.0, -18.0, 0.0), "scale_m": Vector3(0.96, 0.96, 0.96),
		"pos_f": Vector3(-0.188, -0.062, 0.036), "rot_f": Vector3(0.0, -18.0, 0.0), "scale_f": Vector3(0.90, 0.90, 0.90),
		"armor_offset": Vector3(-0.028, 0.0, 0.015),
	},
	"res://assets/models/npc_clothing/glaubenssymbol_buch.glb": {
		"bone": "hips", "slot": "accessory",
		"pos_m": Vector3(0.245, 0.085, 0.145), "rot_m": Vector3(0.0, 22.0, 0.0), "scale_m": Vector3(0.86, 0.86, 0.86),
		"pos_f": Vector3(0.215, 0.025, 0.130), "rot_f": Vector3(0.0, 22.0, 0.0), "scale_f": Vector3(0.82, 0.82, 0.82),
		"armor_offset": Vector3(0.025, 0.0, 0.020),
	},
	"res://assets/models/npc_clothing/schluesselbund_oelkanne.glb": {
		"bone": "hips", "slot": "accessory",
		"pos_m": Vector3(0.255, 0.010, 0.040), "rot_m": Vector3(0.0, 12.0, 0.0), "scale_m": Vector3(0.66, 0.66, 0.66),
		"pos_f": Vector3(0.230, -0.045, 0.032), "rot_f": Vector3(0.0, 12.0, 0.0), "scale_f": Vector3(0.62, 0.62, 0.62),
		"armor_offset": Vector3(0.028, 0.0, 0.015),
	},
}

static var _outfits_cache: Dictionary = {}
static var _npcs_cache: Dictionary = {}
static var _dialogues_cache: Dictionary = {}
static var _scene_cache: Dictionary = {}
static var _body_mat_cache: Dictionary = {}
static var _hair_mat_cache: Dictionary = {}
static var _part_tint_mat_cache: Dictionary = {}


static func ensure_loaded() -> void:
	if _outfits_cache.is_empty():
		var txt := FileAccess.get_file_as_string(OUTFITS_PATH)
		var parsed = JSON.parse_string(txt)
		if typeof(parsed) == TYPE_DICTIONARY:
			_outfits_cache = parsed.get("outfits", {})
	if _npcs_cache.is_empty():
		var txt2 := FileAccess.get_file_as_string(VILLAGE_NPCS_PATH)
		var parsed2 = JSON.parse_string(txt2)
		if typeof(parsed2) == TYPE_DICTIONARY:
			_npcs_cache = parsed2
	if _dialogues_cache.is_empty() and FileAccess.file_exists(VILLAGE_DIALOGUES_PATH):
		var txt3 := FileAccess.get_file_as_string(VILLAGE_DIALOGUES_PATH)
		var parsed3 = JSON.parse_string(txt3)
		if typeof(parsed3) == TYPE_DICTIONARY:
			_dialogues_cache = parsed3


static func clear_caches() -> void:
	_scene_cache.clear()
	_body_mat_cache.clear()
	_hair_mat_cache.clear()
	_part_tint_mat_cache.clear()


static func resolve_outfit_id(role_id: String, gender: String = "male") -> String:
	ensure_loaded()
	if role_id == "bauer" and gender == "female" and _outfits_cache.has("baeuerin"):
		return "baeuerin"
	if role_id == "haendler" and gender == "female" and _outfits_cache.has("haendlerin"):
		return "haendlerin"
	if _outfits_cache.has(role_id):
		return role_id
	if role_id == "hueter" and _outfits_cache.has("prediger"):
		return "prediger"
	return "bauer"


static func get_outfit_ids() -> Array[String]:
	ensure_loaded()
	var out: Array[String] = []
	for k in _outfits_cache.keys():
		out.append(str(k))
	return out


static func get_outfit(outfit_id: String) -> Dictionary:
	ensure_loaded()
	if _outfits_cache.has(outfit_id):
		return (_outfits_cache[outfit_id] as Dictionary).duplicate(true)
	return (_outfits_cache.get("bauer", {}) as Dictionary).duplicate(true)


static func get_body_texture_path(outfit_id: String) -> String:
	var od := get_outfit(outfit_id)
	return str(od.get("body_texture", ""))


static func has_beard(outfit_id: String) -> bool:
	var od := get_outfit(outfit_id)
	return bool(od.get("has_beard", false))


static func get_body_material(outfit_id: String, template_mat: Material = null) -> StandardMaterial3D:
	ensure_loaded()
	if _body_mat_cache.has(outfit_id):
		return _body_mat_cache[outfit_id] as StandardMaterial3D
	var tex_path := get_body_texture_path(outfit_id)
	if tex_path.is_empty() or not ResourceLoader.exists(tex_path):
		return null
	var tex := ResourceLoader.load(tex_path) as Texture2D
	if tex == null:
		return null
	var mat: StandardMaterial3D
	if template_mat is StandardMaterial3D:
		mat = (template_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
	else:
		mat = StandardMaterial3D.new()
		mat.roughness = 0.84
	mat.resource_name = "NpcBodyMat_%s" % outfit_id
	mat.albedo_texture = tex
	mat.albedo_color = Color.WHITE
	mat.metallic = 0.0
	mat.roughness = clampf(mat.roughness, 0.72, 0.92)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_body_mat_cache[outfit_id] = mat
	return mat


static var _player_torso_mat_cache: Dictionary = {}


static func get_player_torso_texture_path(item_id: String) -> String:
	if item_id.is_empty():
		return ""
	return "res://assets/textures/npc_outfits/player_torso_%s.jpg" % item_id


static func get_player_torso_material(item_id: String, template_mat: Material = null) -> StandardMaterial3D:
	if item_id.is_empty():
		return null
	if _player_torso_mat_cache.has(item_id):
		return _player_torso_mat_cache[item_id] as StandardMaterial3D
	var tex_path := get_player_torso_texture_path(item_id)
	if not ResourceLoader.exists(tex_path):
		return null
	var tex := ResourceLoader.load(tex_path) as Texture2D
	if tex == null:
		return null
	var mat: StandardMaterial3D
	if template_mat is StandardMaterial3D:
		mat = (template_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
	else:
		mat = StandardMaterial3D.new()
		mat.roughness = 0.84
	mat.resource_name = "PlayerTorsoClothingMat_%s" % item_id
	mat.albedo_texture = tex
	mat.albedo_color = Color.WHITE
	mat.metallic = 0.0
	mat.roughness = clampf(mat.roughness, 0.72, 0.92)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_player_torso_mat_cache[item_id] = mat
	return mat


static func get_hair_material(outfit_id: String, hair_hex: String) -> StandardMaterial3D:
	var key := "%s_%s" % [outfit_id, hair_hex]
	if _hair_mat_cache.has(key):
		return _hair_mat_cache[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.resource_name = "NpcHairMat_%s" % outfit_id
	mat.albedo_color = Color.from_string(hair_hex, Color(0.24, 0.15, 0.10))
	mat.roughness = 0.76
	mat.metallic = 0.0
	_hair_mat_cache[key] = mat
	return mat


static func get_tinted_part_material(base_mat: Material, tint_hex: String, key_suffix: String) -> StandardMaterial3D:
	var key := "%s_%s" % [key_suffix, tint_hex]
	if _part_tint_mat_cache.has(key):
		return _part_tint_mat_cache[key] as StandardMaterial3D
	var mat: StandardMaterial3D
	if base_mat is StandardMaterial3D:
		mat = (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
	else:
		mat = StandardMaterial3D.new()
		mat.roughness = 0.84
	mat.albedo_color = Color.from_string(tint_hex, Color.WHITE)
	_part_tint_mat_cache[key] = mat
	return mat


static func get_part_mount_spec(part_path: String, is_female: bool = false, over_armor: bool = false) -> Dictionary:
	var raw: Dictionary = PART_MOUNT_SPECS.get(part_path, {})
	if raw.is_empty():
		return {
			"bone": "spine1",
			"slot": "torso",
			"pos": Vector3(0.0, -0.014, 0.022),
			"rot": Vector3.ZERO,
			"scale": Vector3.ONE,
		}
	var pos: Vector3 = (raw.get("pos_f", raw.get("pos_m", Vector3.ZERO)) if is_female else raw.get("pos_m", Vector3.ZERO)) as Vector3
	var rot: Vector3 = (raw.get("rot_f", raw.get("rot_m", Vector3.ZERO)) if is_female else raw.get("rot_m", Vector3.ZERO)) as Vector3
	var sca: Vector3 = (raw.get("scale_f", raw.get("scale_m", Vector3.ONE)) if is_female else raw.get("scale_m", Vector3.ONE)) as Vector3
	if over_armor and raw.has("armor_offset"):
		pos += raw["armor_offset"] as Vector3
	return {
		"bone": str(raw.get("bone", "spine1")),
		"slot": str(raw.get("slot", "torso")),
		"pos": pos,
		"rot": rot,
		"scale": sca,
	}


static func get_all_clothing_part_paths() -> Array[String]:
	ensure_loaded()
	var seen := {}
	var out: Array[String] = []
	for oid in _outfits_cache.keys():
		var d: Dictionary = _outfits_cache[oid]
		for slot in ["oberteil", "kopfbedeckung", "accessoire", "werkzeug", "werkzeug_zweit"]:
			var p := str(d.get(slot, ""))
			if not p.is_empty() and not seen.has(p):
				seen[p] = true
				out.append(p)
	out.sort()
	return out


static func get_all_wearable_part_paths() -> Array[String]:
	var out: Array[String] = []
	for k in PART_MOUNT_SPECS.keys():
		out.append(str(k))
	out.sort()
	return out


static func load_part_instance(res_path: String) -> Node3D:
	if res_path.is_empty() or not ResourceLoader.exists(res_path):
		return null
	if not _scene_cache.has(res_path):
		_scene_cache[res_path] = ResourceLoader.load(res_path)
	var ps := _scene_cache[res_path] as PackedScene
	if ps == null:
		return null
	return ps.instantiate() as Node3D


static func get_schedule_table() -> Array:
	ensure_loaded()
	var raw = _npcs_cache.get("schedule_table", [])
	return (raw as Array).duplicate(true) if raw is Array else []


static func get_villager_roster() -> Array:
	ensure_loaded()
	var raw = _npcs_cache.get("villagers", [])
	return (raw as Array).duplicate(true) if raw is Array else []


static func get_greeting_line(hour: float, role_id: String, seed_idx: int = 0) -> String:
	ensure_loaded()
	var pool: Array = []
	if hour < 10.5:
		pool = _dialogues_cache.get("greetings_morning", []) as Array
	elif hour >= 17.5:
		pool = _dialogues_cache.get("greetings_evening", []) as Array
	if pool.is_empty():
		pool = _dialogues_cache.get("greetings", ["Guten Tag!"]) as Array
	var by_role: Dictionary = _dialogues_cache.get("by_role", {}) as Dictionary
	var role_lines: Array = by_role.get(role_id, []) as Array
	if not role_lines.is_empty() and (seed_idx % 2) == 1:
		return str(role_lines[posmod(seed_idx / 2, role_lines.size())])
	if pool.is_empty():
		return "Guten Tag!"
	return str(pool[posmod(seed_idx, pool.size())])


static func get_group_topic(topic_idx: int = 0) -> Array[String]:
	ensure_loaded()
	var topics: Array = _dialogues_cache.get("group_topics", []) as Array
	if topics.is_empty():
		return ["Schöner Tag im Dorf heute.", "Ja, die Arbeit läuft ruhig."]
	var raw = topics[posmod(topic_idx, topics.size())]
	var out: Array[String] = []
	if raw is Array:
		for line in raw:
			out.append(str(line))
	return out
