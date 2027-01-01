class_name WorldStructures
extends Node3D

## Platziert deterministisch:
## 1) Optisch passende Doerfer in JEDEM Oberflaechen-Biom (mit festen Fundamenten & Aussparungszonen)
## 2) Fischerhuetten bei nahem Bach, See oder Meer
## 3) Holzsteg + benutzbares Fischerboot am Meer-Hafen (E-Taste zum Einsteigen/Fahren)
## 4) Minenschacht NUR in Fels-Eingaengen (inkl. sauber ausgerichteter 90°-Schienenkurve)
## 5) Unterirdischer Bunker NUR in den Hoehlen-Ebenen (Fels/Tiefenfels) mit E-Tresortuer & Innenraum

signal bunker_alarm_triggered(vault_pos: Vector3)

const PIER_MIN_DECK_Y := float(TerrainGenerator.SEA_LEVEL) + TideCycle.AMPLITUDE + 0.85
const SHAFT_LIFT_DISPLAY_NAME := "Minenschacht mit Förderaufzug"
const MINE_ENTRANCE_DISPLAY_NAME := "Minenschacht"

var landmarks: Dictionary = {} # "dorf" / "dorf_<biom>" / "dorf_<biom>_N" / "hafen" / "boot" / "mine" / "iglu" / "tresor" / "schachtkopf" / "minenschacht_foerderaufzug" / "bunkertuer_oben" -> Vector3
var village_centers: Array[Vector2] = []
var village_count: int = 0
var villages_by_cell: Dictionary = {} # "cx,cz" -> int
var village_tier_counts: Dictionary = {0: 0, 1: 0, 2: 0}
var village_metadata: Dictionary = {} # landmark_key -> {biome, size_tier, size_name, max_villages, cell_key}
var village_buildings_meta: Array[Dictionary] = []
var village_plaza_meta: Array[Dictionary] = []
var village_resident_plans: Array[Dictionary] = []
var harbor_props_meta: Dictionary = {}
var fisher_piers_meta: Array[Dictionary] = []
var building_doors: Array[BuildingDoor] = []
var fisher_hut_count: int = 0
var has_starter_village: bool = false
var has_starter_surface_shaft: bool = false
var has_starter_surface_bunker: bool = false
var village_loot_chests: Array[Dictionary] = []
var village_wells: Array[Dictionary] = []
var village_obstacles: Dictionary = {} # village_key -> Array[Dictionary] ({pos, radius, kind, half_x, half_z, yaw_deg})
var village_building_aabbs: Array[AABB] = []
var village_signposts: Array[Dictionary] = []
var damaged_parts: Dictionary = {} # repair_id -> Dictionary ({parent, name, transform, repair_spec, backup_node, world_pos, label, building_id, repaired})
var _repair_seq: int = 0
var interactive_seats: Array[Dictionary] = []
var interactive_beds: Array[Dictionary] = []
var farmhouse_pens: Array[Dictionary] = []
var shaft_lifts: Array[Dictionary] = []
var shaft_ladders: Array[Dictionary] = []
var boats: Array[FishingBoat] = []
var _avoid_spawn_pos: Vector3 = Vector3.INF
var _prop_scene_cache: Dictionary = {}

var _vault_door_node: Node3D = null
var _vault_door_world_pos: Vector3 = Vector3.ZERO
var _vault_lock_collider: StaticBody3D = null
var _vault_lock_col_shape: CollisionShape3D = null
var _vault_is_open: bool = false
var _vault_angle_deg: float = 0.0
var _vault_target_angle_deg: float = 0.0
var _bunker_layer_id: String = "tiefenfels"
var _abandoned_bunker_rooms: Array[String] = []
var _abandoned_bunker_console_pos: Vector3 = Vector3.ZERO
var _abandoned_bunker_keycard_taken: bool = false
var _active_bunker_purpose: String = "Forschung"
var _active_bunker_locked: bool = true
var _active_bunker_alarm: bool = false
var _active_bunker_switch_pos: Vector3 = Vector3.ZERO
var _active_bunker_guard_posts: Array[Dictionary] = []
var _active_bunker_beacon_light: OmniLight3D = null
var _active_bunker_beacon_mat: StandardMaterial3D = null
var _security_camera_head: Node3D = null
var _security_camera_led_mat: StandardMaterial3D = null
var _cam_scan_accum: float = 0.0
var _alarm_blink_accum: float = 0.0
var _mine_is_rock_face: bool = false
var _cullable_groups: Array[Dictionary] = []
var _interior_cull_groups: Array[Dictionary] = []
var _night_only_lamps: Array[Dictionary] = []
var _last_lamp_time_of_day: float = 0.5
var _last_lamps_on: int = -1
var _last_lamps_count: int = -1
var _surface_bunker_interior_lamps: Array[Dictionary] = []
var _surface_bunker_door: BuildingDoor = null
var _has_surface_bunker_door: bool = false
var _last_surface_bunker_open: bool = false
var _npc_opened_doors: Dictionary = {} # BuildingDoor -> remaining open seconds

const INTERIOR_CULL_RADIUS_M: float = 44.0

var _underground_mode: bool = false
var _last_vis_pos: Vector3 = Vector3.ZERO
var _last_vis_min_r: float = 0.0

var _bunker_mat: StandardMaterial3D = null
var _bunker_floor_mat: StandardMaterial3D = null
var _bunker_metal_mat: StandardMaterial3D = null
var _bunker_rust_mat: StandardMaterial3D = null
var _bunker_brass_mat: StandardMaterial3D = null
var _bunker_crate_mat: StandardMaterial3D = null
var _bunker_glass_mat: StandardMaterial3D = null
var _pbr_cache: Dictionary = {}


func _free_damaged_part_backups() -> void:
	for k in damaged_parts.keys():
		var rec: Dictionary = damaged_parts[k]
		var bn: Variant = rec.get("backup_node", null)
		if bn is Node and is_instance_valid(bn) and not (bn as Node).is_inside_tree():
			(bn as Node).free()
	damaged_parts.clear()


func _exit_tree() -> void:
	_free_damaged_part_backups()


func register_village_obstacle(village_key: String, pos: Vector3, radius: float, kind: String = "prop", half_x: float = 0.0, half_z: float = 0.0, yaw_deg: float = 0.0) -> void:
	var vk := village_key if not village_key.is_empty() else "default"
	if not village_obstacles.has(vk):
		village_obstacles[vk] = []
	var is_obb := half_x > 0.05 and half_z > 0.05
	var rad_y := deg_to_rad(yaw_deg)
	var r_reach := (sqrt(half_x * half_x + half_z * half_z) if is_obb else radius) + 0.90
	var tgt_skip_r := maxf(radius, maxf(half_x, half_z)) + 1.05
	(village_obstacles[vk] as Array).append({
		"pos": pos,
		"ox": pos.x,
		"oz": pos.z,
		"radius": radius,
		"kind": kind,
		"half_x": half_x,
		"half_z": half_z,
		"is_obb": is_obb,
		"yaw_deg": yaw_deg,
		"cos_y": cos(rad_y),
		"sin_y": sin(rad_y),
		"r_max": r_reach,
		"tgt_skip_sq": tgt_skip_r * tgt_skip_r,
	})


func get_village_obstacles(village_key: String) -> Array:
	if village_obstacles.has(village_key):
		return village_obstacles[village_key] as Array
	if village_obstacles.has("default"):
		return village_obstacles["default"] as Array
	return []


func get_building_aabbs_near(world_pos: Vector3, max_radius: float = 36.0) -> Array[AABB]:
	var out: Array[AABB] = []
	var max_sq := max_radius * max_radius
	for ab in village_building_aabbs:
		var cen := ab.get_center()
		var dx := cen.x - world_pos.x
		var dz := cen.z - world_pos.z
		var pad_r := maxf(ab.size.x, ab.size.z) * 0.5 + max_radius
		if dx * dx + dz * dz <= pad_r * pad_r or (dx * dx + dz * dz) <= max_sq:
			out.append(ab)
	return out


func capture_part_for_repair(part_node: Node3D, dmg_res: Dictionary = {}) -> String:
	if part_node == null or not is_instance_valid(part_node):
		return ""
	var par := part_node.get_parent() as Node3D
	if par == null or not is_instance_valid(par):
		return ""
	_repair_seq += 1
	var repair_id := "repair_%d" % _repair_seq
	var wpos: Vector3 = part_node.global_position if part_node.is_inside_tree() else (par.global_transform * part_node.position)
	var rspec: Dictionary = dmg_res.get("repair_spec", {}) as Dictionary
	var lbl := str(dmg_res.get("label", part_node.get_meta("module_label", part_node.name)))
	var bid := str(part_node.get_meta("building_id", ""))
	if bid.is_empty():
		var anc: Node = par
		for _d in 5:
			if anc == null:
				break
			if anc.has_meta("building_id"):
				bid = str(anc.get_meta("building_id"))
				break
			if anc.name in StructureCatalog.CATALOG or ModularBuildingSystem.BUILDING_ALLOWED_BIOMES.has(anc.name):
				bid = anc.name
				break
			anc = anc.get_parent()
	# Backup-Klon anlegen BEVOR queue_free() greift, damit der Baumeister JEDES Modul-/Katalogteil 1:1 wiederherstellen kann!
	var backup_node: Node3D = null
	var dup := part_node.duplicate()
	if dup is Node3D:
		backup_node = dup as Node3D
		backup_node.name = part_node.name
		backup_node.transform = part_node.transform
		var max_hp := int(part_node.get_meta("module_max_hp", part_node.get_meta("max_hp", 3)))
		backup_node.set_meta("module_hp", max_hp)
		backup_node.set_meta("module_max_hp", max_hp)
		backup_node.set_meta("hp", max_hp)
		backup_node.set_meta("max_hp", max_hp)
		backup_node.set_meta("building_id", bid)
		# Re-link modular_part_node auf dem Klon-Collider!
		for ch in backup_node.get_children():
			if ch is StaticBody3D:
				(ch as StaticBody3D).set_meta("modular_part_node", backup_node)
			for sub in ch.get_children():
				if sub is StaticBody3D:
					(sub as StaticBody3D).set_meta("modular_part_node", backup_node)
	damaged_parts[repair_id] = {
		"repair_id": repair_id,
		"parent": par,
		"name": part_node.name,
		"transform": part_node.transform,
		"repair_spec": rspec,
		"backup_node": backup_node,
		"world_pos": wpos,
		"label": lbl,
		"building_id": bid,
		"repaired": false,
	}
	return repair_id


func repair_damaged_part(repair_id: String) -> bool:
	if not damaged_parts.has(repair_id):
		return false
	var rec: Dictionary = damaged_parts[repair_id]
	if bool(rec.get("repaired", false)):
		return true
	var par := rec.get("parent", null) as Node3D
	if par == null or not is_instance_valid(par):
		return false
	var restored: Node3D = null
	var bn := rec.get("backup_node", null) as Node3D
	if bn != null and is_instance_valid(bn):
		restored = bn
		rec["backup_node"] = null
		restored.transform = rec.get("transform", Transform3D.IDENTITY) as Transform3D
		par.add_child(restored)
	else:
		var rspec: Dictionary = rec.get("repair_spec", {}) as Dictionary
		var mid := str(rspec.get("module_id", ""))
		if not mid.is_empty():
			restored = ModularBuildingSystem.instantiate_module(mid, true, null, str(rec.get("building_id", "")))
			if restored != null:
				restored.name = str(rec.get("name", mid))
				restored.transform = rec.get("transform", Transform3D.IDENTITY) as Transform3D
				par.add_child(restored)
	if restored == null:
		return false
	HollowMaterials.harden_node_materials(restored, true)
	rec["repaired"] = true
	rec["restored_node"] = restored
	damaged_parts[repair_id] = rec
	return true


func get_damaged_part_info(repair_id: String) -> Dictionary:
	return damaged_parts.get(repair_id, {})


static func should_spawn_starter_village(generator: TerrainGenerator) -> bool:
	if generator == null or generator.world_seed == null:
		return false
	return posmod(WorldSeed.fnv1a_32("%s::starter_village_20pct" % generator.world_seed.seed_string), 100) < 20


func populate(generator: TerrainGenerator, spawn_pos: Vector3, force_starter_village: bool = false) -> void:
	_free_damaged_part_backups()
	for ch in get_children():
		ch.queue_free()
	landmarks.clear()
	village_centers.clear()
	villages_by_cell.clear()
	village_tier_counts = {0: 0, 1: 0, 2: 0}
	village_metadata.clear()
	village_buildings_meta.clear()
	village_plaza_meta.clear()
	village_resident_plans.clear()
	harbor_props_meta.clear()
	fisher_piers_meta.clear()
	building_doors.clear()
	_npc_opened_doors.clear()
	village_loot_chests.clear()
	village_wells.clear()
	village_obstacles.clear()
	village_building_aabbs.clear()
	village_signposts.clear()
	_repair_seq = 0
	village_lanterns.clear()
	market_stalls.clear()
	interactive_seats.clear()
	interactive_beds.clear()
	farmhouse_pens.clear()
	shaft_lifts.clear()
	shaft_ladders.clear()
	boats.clear()
	_cullable_groups.clear()
	_interior_cull_groups.clear()
	_underground_mode = false
	_night_only_lamps.clear()
	_last_lamps_on = -1
	_last_lamps_count = -1
	_surface_bunker_interior_lamps.clear()
	_surface_bunker_door = null
	_has_surface_bunker_door = false
	_last_surface_bunker_open = false
	village_count = 0
	fisher_hut_count = 0
	has_starter_village = false
	has_starter_surface_shaft = false
	has_starter_surface_bunker = false
	_avoid_spawn_pos = spawn_pos
	_vault_door_node = null
	_vault_lock_collider = null
	_vault_lock_col_shape = null
	_vault_is_open = false
	_vault_angle_deg = 0.0
	_vault_target_angle_deg = 0.0
	_active_bunker_locked = true
	_active_bunker_alarm = false
	_active_bunker_beacon_light = null
	_active_bunker_beacon_mat = null
	_security_camera_head = null
	_security_camera_led_mat = null
	_cam_scan_accum = 0.0
	_abandoned_bunker_rooms.clear()
	_abandoned_bunker_console_pos = Vector3.ZERO
	_abandoned_bunker_keycard_taken = false
	_mine_is_rock_face = false
	StructureCatalog.clear_all_zones()
	if generator == null:
		return
	has_starter_surface_shaft = generator.has_starter_surface_shaft
	has_starter_surface_bunker = generator.has_starter_surface_bunker
	generator.clear_terrain_pads()

	_ensure_shared_mats()
	_place_all_biome_villages(generator, spawn_pos, force_starter_village)
	_place_ocean_harbor(generator, spawn_pos)
	_place_mine_in_rock(generator, spawn_pos)
	_place_surface_cave_entries(generator)
	_place_abandoned_fels_bunker(generator)
	_place_underground_bunker(generator, spawn_pos)
	_place_cold_igloo(generator, spawn_pos)
	_collect_interior_cull_groups()
	update_day_night_lights(_last_lamp_time_of_day, true)
	update_visibility(spawn_pos)


static func is_night_lamp_time(time_of_day: float) -> bool:
	var hour := fposmod(time_of_day * 24.0, 24.0)
	return hour >= 18.0 or hour < 6.0


static func is_village_lantern_lit_time(time_of_day: float) -> bool:
	# Eriks verbindliche Laternen-Regel: morgens 06:00 AN, abends 18:30 AUS (NICHT umkehren!)
	var hour := fposmod(time_of_day * 24.0, 24.0)
	return hour >= 6.0 and hour < 18.5


func _apply_night_lamp_entry(entry: Dictionary, is_on: bool) -> void:
	var pl := entry.get("light", null) as OmniLight3D
	if pl != null and is_instance_valid(pl):
		pl.visible = is_on
		pl.light_energy = float(entry.get("on_energy", 2.2)) if is_on else 0.0
	var dm := entry.get("diff_mat", null) as StandardMaterial3D
	if dm != null:
		var on_col: Color = entry.get("on_color", Color(1.0, 0.66, 0.30))
		var has_emis_tex := dm.emission_texture != null
		dm.emission_enabled = is_on
		dm.emission = (Color.WHITE if has_emis_tex else on_col) if is_on else Color.BLACK
		dm.emission_energy_multiplier = float(entry.get("on_emis_energy", 1.55)) if is_on else 0.0
		dm.albedo_color = (Color.WHITE if has_emis_tex else on_col.lerp(Color.WHITE, 0.25)) if is_on else Color(0.24, 0.26, 0.28)


func update_day_night_lights(time_of_day: float, force: bool = false) -> void:
	_last_lamp_time_of_day = time_of_day
	var is_on := is_night_lamp_time(time_of_day)
	var next_state := 1 if is_on else 0
	var lamp_cnt := _night_only_lamps.size()
	if not force and next_state == _last_lamps_on and lamp_cnt == _last_lamps_count:
		return
	_last_lamps_on = next_state
	_last_lamps_count = lamp_cnt
	for entry in _night_only_lamps:
		_apply_night_lamp_entry(entry, is_on)


func get_night_only_lamp_states() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in _night_only_lamps:
		var pl := entry.get("light", null) as OmniLight3D
		var dm := entry.get("diff_mat", null) as StandardMaterial3D
		out.append({
			"name": str(entry.get("name", "")),
			"light_visible": pl != null and is_instance_valid(pl) and pl.visible,
			"light_energy": pl.light_energy if (pl != null and is_instance_valid(pl)) else 0.0,
			"emission_enabled": dm != null and dm.emission_enabled,
		})
	return out


func update_surface_bunker_interior_lights() -> void:
	var is_open := _has_surface_bunker_door and ((_surface_bunker_door == null or not is_instance_valid(_surface_bunker_door)) or _surface_bunker_door.is_open)
	_last_surface_bunker_open = is_open
	for entry in _surface_bunker_interior_lamps:
		_apply_night_lamp_entry(entry, is_open)


func get_surface_bunker_interior_lamp_states() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in _surface_bunker_interior_lamps:
		var pl := entry.get("light", null) as OmniLight3D
		var dm := entry.get("diff_mat", null) as StandardMaterial3D
		out.append({
			"name": str(entry.get("name", "")),
			"light_visible": pl != null and is_instance_valid(pl) and pl.visible,
			"light_energy": pl.light_energy if (pl != null and is_instance_valid(pl)) else 0.0,
			"emission_enabled": dm != null and dm.emission_enabled,
		})
	return out


func _register_cullable(group_node: Node3D, wx: float, wz: float, radius_m: float = 640.0, is_underground: bool = false, wy: float = 64.0) -> void:
	_cullable_groups.append({
		"node": group_node,
		"pos2": Vector2(wx, wz),
		"pos3": Vector3(wx, wy, wz),
		"r_m": radius_m,
		"r_sq": radius_m * radius_m,
		"underground": is_underground,
		"is_entry_portal": (group_node.name == "Surface_Schachtkopf" or group_node.name == "Surface_Bunkertuer"),
	})


func set_underground_mode(active: bool) -> void:
	if _underground_mode == active:
		return
	_underground_mode = active
	update_visibility(_last_vis_pos, _last_vis_min_r)


func is_underground_mode() -> bool:
	return _underground_mode


func _collect_interior_cull_groups() -> void:
	_interior_cull_groups.clear()
	for ch in get_children():
		if not ch.is_queued_for_deletion():
			_collect_interior_cull_groups_rec(ch, Transform3D.IDENTITY)


func _collect_interior_cull_groups_rec(node: Node, acc_xform: Transform3D) -> void:
	var cur_xform := acc_xform
	if node is Node3D:
		cur_xform = acc_xform * (node as Node3D).transform
		if node.name == "InteriorFurniture":
			var wp := cur_xform.origin
			_interior_cull_groups.append({
				"node": node,
				"pos2": Vector2(wp.x, wp.z),
				"r_m": INTERIOR_CULL_RADIUS_M,
				"r_sq": INTERIOR_CULL_RADIUS_M * INTERIOR_CULL_RADIUS_M,
			})
			return
	for ch in node.get_children():
		if not ch.is_queued_for_deletion():
			_collect_interior_cull_groups_rec(ch, cur_xform)


func get_interior_cull_group_count() -> int:
	return _interior_cull_groups.size()


func update_visibility(player_pos: Vector3, min_radius_m: float = 0.0) -> void:
	_last_vis_pos = player_pos
	_last_vis_min_r = min_radius_m
	var p2 := Vector2(player_pos.x, player_pos.z)
	for g in _cullable_groups:
		var gn: Node3D = g["node"]
		if gn != null and is_instance_valid(gn):
			var pos2: Vector2 = g["pos2"]
			var is_ug := bool(g.get("underground", false))
			var vis := false
			if is_ug:
				if _underground_mode:
					var ug_r := float(g.get("r_m", 220.0))
					vis = (p2.distance_squared_to(pos2) <= ug_r * ug_r)
				else:
					var pos3: Vector3 = g.get("pos3", Vector3(pos2.x, 24.0, pos2.y))
					vis = (player_pos.distance_squared_to(pos3) <= 52.0 * 52.0)
			else:
				if _underground_mode:
					if bool(g.get("is_entry_portal", false)):
						vis = (p2.distance_squared_to(pos2) <= 72.0 * 72.0)
					else:
						vis = false
				else:
					var eff_r := maxf(float(g.get("r_m", 640.0)), min_radius_m)
					vis = (p2.distance_squared_to(pos2) <= eff_r * eff_r)
			if gn.visible != vis:
				gn.visible = vis
			if vis and not gn.has_meta("_lazy_visual_batched"):
				_ensure_cullable_batched(gn, is_ug)
	for ig in _interior_cull_groups:
		var ign: Node3D = ig["node"]
		if ign != null and is_instance_valid(ign):
			var ivis := false
			if not _underground_mode:
				var ipos2: Vector2 = ig["pos2"]
				var ir_sq := float(ig["r_sq"])
				ivis = (p2.distance_squared_to(ipos2) <= ir_sq)
			if ign.visible != ivis:
				ign.visible = ivis
			if ivis and not ign.has_meta("_lazy_visual_batched"):
				ign.set_meta("_lazy_visual_batched", true)
				ModularBuildingSystem.bake_static_visual_batches(ign, [], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


const _LAZY_BATCH_SKIP_ROOT: Array[String] = [
	"InteriorFurniture", "Dorf_Ausstattung", "BuildingDoor", "LidPivot", "WindmillSails",
	"WellWinchPivot", "WellRope", "WellBucket",
	"CampfireFlame", "ShaftCage", "LeverPivot", "WinchCableA", "WinchCableB", "WinchDrum",
	"GuideSheave", "ShaftPortalLantern", "SurfaceBunkerDoor", "AbandonedBunkerDoor",
	"Keycard_Beacon", "VaultDoorPivot", "SecurityCameraHead",
]


static func _bake_doors_recursive(node: Node) -> void:
	if node is BuildingDoor:
		(node as BuildingDoor).bake_visual_batches()
		return
	for ch in node.get_children():
		_bake_doors_recursive(ch)


static func _disable_small_detail_shadows(node: Node, force_all: bool = false) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			if force_all:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif mi.mesh != null:
				var aabb := mi.mesh.get_aabb()
				var s := mi.scale.abs()
				var max_dim := maxf(aabb.size.x * s.x, maxf(aabb.size.y * s.y, aabb.size.z * s.z))
				var nl := String(mi.name).to_lower()
				if max_dim < 1.15 or nl.contains("glass") or nl.contains("window") or nl.contains("pane") or nl.contains("lantern") or nl.contains("candle") or nl.contains("rope") or nl.contains("chain") or nl.contains("sign") or nl.contains("crystal") or nl.contains("bottle") or nl.contains("book") or nl.contains("bread") or nl.contains("latch") or nl.contains("knob"):
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in node.get_children():
		if ch is BuildingDoor:
			continue
		_disable_small_detail_shadows(ch, force_all)


static func _ensure_cullable_batched(gn: Node3D, is_ug: bool) -> void:
	gn.set_meta("_lazy_visual_batched", true)
	_bake_doors_recursive(gn)
	var props_n := gn.get_node_or_null("Dorf_Ausstattung") as Node3D
	if props_n != null:
		_disable_small_detail_shadows(props_n, true)
		ModularBuildingSystem.bake_static_visual_batches(props_n, ["LidPivot"], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	if String(gn.name).begins_with("Village_"):
		for ch in gn.get_children():
			if ch is Node3D and ch != props_n and not (ch is BuildingDoor):
				var ch_n := String(ch.name)
				if ch_n != "InteriorFurniture" and ch_n != "_BakedVisualBatches":
					_disable_small_detail_shadows(ch, false)
					var skip_list: Array[String] = ["BuildingDoor", "WindmillSails", "InteriorFurniture"]
					if ch_n == "Dorfbrunnen":
						skip_list.append("WellWinchPivot")
						skip_list.append("WellRope")
						skip_list.append("WellBucket")
					ModularBuildingSystem.bake_static_visual_batches(ch as Node3D, skip_list)
	var force_shad := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if is_ug else -1
	ModularBuildingSystem.bake_static_visual_batches(gn, _LAZY_BATCH_SKIP_ROOT, force_shad)


static func _add_box_collider(
	mi: MeshInstance3D,
	sz: Vector3,
	is_struct: bool = true,
	label: String = "Dorfstruktur",
	breakable: bool = true,
	hp: int = 4,
	drop_id: String = "stein",
	drop_count: int = 2
) -> StaticBody3D:
	var sb := StaticBody3D.new()
	if is_struct:
		sb.set_meta("village_structure", true)
		sb.set_meta("structure_label", label)
		if breakable:
			ModularBuildingSystem.make_breakable_part(mi, sb, label, hp, drop_id, drop_count)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	cs.shape = shape
	sb.add_child(cs)
	mi.add_child(sb)
	return sb


func get_landmark(key: String) -> Vector3:
	return landmarks.get(key.strip_edges().to_lower(), Vector3.ZERO)


func has_landmark(key: String) -> bool:
	return landmarks.has(key.strip_edges().to_lower())


func get_village_keys() -> Array[String]:
	var out: Array[String] = []
	for k in landmarks.keys():
		var ks := str(k)
		if ks == "dorf" or ks.begins_with("dorf_"):
			out.append(ks)
	out.sort()
	return out


func get_placed_count() -> int:
	var n := 0
	for ch in get_children():
		n += ch.get_child_count()
	return n


func get_vault_door_pos() -> Vector3:
	return _vault_door_world_pos


func is_vault_open() -> bool:
	return _vault_is_open


func get_bunker_layer_id() -> String:
	return _bunker_layer_id


func get_active_bunker_purpose() -> String:
	return _active_bunker_purpose


func is_active_bunker_locked() -> bool:
	return _active_bunker_locked


func is_active_bunker_alarm_active() -> bool:
	return _active_bunker_alarm


func get_active_bunker_switch_pos() -> Vector3:
	return _active_bunker_switch_pos


func get_active_bunker_guard_posts() -> Array[Dictionary]:
	return _active_bunker_guard_posts.duplicate(true)


func get_abandoned_bunker_rooms() -> Array[String]:
	return _abandoned_bunker_rooms.duplicate()


func is_mine_in_rock_face() -> bool:
	return _mine_is_rock_face


func get_abandoned_bunker_console_pos() -> Vector3:
	return _abandoned_bunker_console_pos


func try_loot_abandoned_bunker_keycard(inventory: PlayerInventory) -> Dictionary:
	if _abandoned_bunker_console_pos == Vector3.ZERO:
		return {"handled": false}
	if not _abandoned_bunker_keycard_taken:
		_abandoned_bunker_keycard_taken = true
		if inventory != null:
			inventory.add_item("bunker_keycard", 1)
		return {
			"handled": true,
			"looted": true,
			"message": "Log-Notiz & Bunker-Schlüsselkarte gefunden! Damit lässt sich der aktive Tiefenfels-Bunker ohne Alarm öffnen.",
		}
	return {
		"handled": true,
		"looted": false,
		"message": "Log-Notiz: „Tief unter dem %s liegt der aktive %s-Bunker. Nebenraum-Schalter oder Schlüsselkarte nutzen!“" % [SHAFT_LIFT_DISPLAY_NAME, _active_bunker_purpose],
	}


static func get_building_display_name(building_id: String) -> String:
	if ModularBuildingSystem.BUILDING_SHORT_NAMES.has(building_id):
		return str(ModularBuildingSystem.BUILDING_SHORT_NAMES[building_id])
	if StructureCatalog.CATALOG.has(building_id):
		return str(StructureCatalog.CATALOG[building_id].get("label", building_id))
	return building_id


func get_nearby_structure_name(player_pos: Vector3) -> String:
	var sh_root := get_node_or_null("Surface_Schachtkopf") as Node3D
	if sh_root != null and is_instance_valid(sh_root):
		var lp := sh_root.to_local(player_pos)
		var near_top := absf(lp.y) <= 5.5
		var near_bot := false
		if not shaft_lifts.is_empty():
			var bot_y := float(shaft_lifts[0].get("bottom_y", -999.0))
			near_bot = absf(lp.y - bot_y) <= 4.5
		if lp.x >= -4.8 and lp.x <= 12.5 and absf(lp.z) <= 6.5 and (near_top or near_bot):
			return SHAFT_LIFT_DISPLAY_NAME
	var m_root := get_node_or_null("Mine_Entrance") as Node3D
	if m_root != null and is_instance_valid(m_root):
		var mp := m_root.to_local(player_pos)
		if mp.z >= -7.5 and mp.z <= 12.5 and absf(mp.x) <= 6.0 and absf(mp.y) <= 5.0:
			return MINE_ENTRANCE_DISPLAY_NAME
	var be_root := get_node_or_null("Surface_Bunkertuer") as Node3D
	if be_root != null and is_instance_valid(be_root):
		var bp := be_root.to_local(player_pos)
		if Vector2(bp.x, bp.z).length() <= 9.5 and absf(bp.y) <= 4.5:
			return "Oberbunker"
	var ig_root := get_node_or_null("Cold_Igloo") as Node3D
	if ig_root != null and is_instance_valid(ig_root):
		var ip := ig_root.global_position
		if Vector2(player_pos.x - ip.x, player_pos.z - ip.z).length() <= 6.5 and absf(player_pos.y - ip.y) <= 4.5:
			return "Begehbares Iglu"

	var best_lbl := ""
	var best_d := INF
	for b_rec in village_buildings_meta:
		var bid := str(b_rec.get("id", ""))
		var bpos: Vector3 = b_rec.get("pos", Vector3.ZERO)
		if absf(player_pos.y - bpos.y) > (15.0 if bid == "wachturm" else 5.5):
			continue
		var sz := _get_building_footprint_size(bid)
		var r_max := maxf(sz.x, sz.z) * 0.5 + 2.6
		var d2 := Vector2(player_pos.x - bpos.x, player_pos.z - bpos.z).length()
		if d2 <= r_max and d2 < best_d:
			best_d = d2
			best_lbl = get_building_display_name(bid)
	for pm in village_plaza_meta:
		var pc: Vector3 = pm.get("center", Vector3.ZERO)
		if absf(player_pos.y - pc.y) > 4.5:
			continue
		var d_w := Vector2(player_pos.x - pc.x, player_pos.z - pc.z).length()
		if d_w <= 3.2 and d_w < best_d:
			best_d = d_w
			best_lbl = "Dorfbrunnen"
	for hp in fisher_piers_meta:
		var hpos: Vector3 = hp.get("hut_pos", Vector3.ZERO)
		if absf(player_pos.y - hpos.y) > 4.8:
			continue
		var d_h := Vector2(player_pos.x - hpos.x, player_pos.z - hpos.z).length()
		if d_h <= 5.5 and d_h < best_d:
			best_d = d_h
			best_lbl = "Fischerhütte (Hafen)" if bool(hp.get("is_harbor", false)) else "Fischerhütte"
	return best_lbl


func toggle_vault_door() -> bool:
	_vault_is_open = not _vault_is_open
	_vault_target_angle_deg = -95.0 if _vault_is_open else 0.0
	if _vault_lock_col_shape != null and is_instance_valid(_vault_lock_col_shape):
		_vault_lock_col_shape.disabled = _vault_is_open
	return _vault_is_open


func _set_beacon_state(unlocked: bool, alarm: bool) -> void:
	var col := Color(0.18, 0.92, 0.42) if unlocked else (Color(1.0, 0.14, 0.10) if alarm else Color(0.98, 0.56, 0.12))
	if _active_bunker_beacon_light != null and is_instance_valid(_active_bunker_beacon_light):
		_active_bunker_beacon_light.light_color = col
		_active_bunker_beacon_light.light_energy = 3.2 if alarm else 2.2
	if _active_bunker_beacon_mat != null:
		_active_bunker_beacon_mat.albedo_color = col
		_active_bunker_beacon_mat.emission = col
		_active_bunker_beacon_mat.emission_energy_multiplier = 3.0 if alarm else 1.8
	if _security_camera_led_mat != null:
		_security_camera_led_mat.albedo_color = col
		_security_camera_led_mat.emission = col
		_security_camera_led_mat.emission_energy_multiplier = 3.2 if alarm else 1.8


func unlock_active_bunker() -> void:
	_active_bunker_locked = false
	_active_bunker_alarm = false
	_set_beacon_state(true, false)


func can_interact_vault_door(player_pos: Vector3, max_dist: float = 4.5) -> bool:
	if _vault_door_world_pos == Vector3.ZERO:
		return false
	if player_pos.distance_to(_vault_door_world_pos) > max_dist:
		return false
	var dv := player_pos - _vault_door_world_pos
	return dv.z >= -0.05 and dv.z <= 3.6 and absf(dv.x) <= 2.1 and absf(dv.y) <= 2.4


func try_interact_underground_bunker(player_pos: Vector3, has_keycard: bool = false) -> Dictionary:
	if _active_bunker_switch_pos != Vector3.ZERO and player_pos.distance_to(_active_bunker_switch_pos) <= 3.6:
		if _active_bunker_locked:
			unlock_active_bunker()
			return {"handled": true, "message": "Sicherheitsschalter deaktiviert! Alarm aus — Tresortür des %s-Bunkers entriegelt." % _active_bunker_purpose}
		return {"handled": true, "message": "Sicherheitssystem ist bereits abgeschaltet (Bunker entriegelt)."}
	if can_interact_vault_door(player_pos, 4.5):
		if _active_bunker_locked:
			if has_keycard:
				unlock_active_bunker()
				var opened_kc := toggle_vault_door()
				return {"handled": true, "opened": opened_kc, "used_keycard": true, "message": "Bunker-Schlüsselkarte akzeptiert — Sicherheitssystem abgeschaltet & Tresortür geöffnet!"}
			_active_bunker_alarm = true
			_set_beacon_state(false, true)
			bunker_alarm_triggered.emit(_vault_door_world_pos)
			return {"handled": true, "alarm": true, "message": "ALARM! Tresortür verschlossen — deaktiviere zuerst den Stromschalter im Nebenraum rechts oder nutze eine Schlüsselkarte!"}
		var opened := toggle_vault_door()
		return {"handled": true, "opened": opened, "message": "Tresortür wird %s." % ("geöffnet" if opened else "geschlossen")}
	return {"handled": false}


func open_door_for_npc(npc_pos: Vector3, max_dist: float = 2.65) -> bool:
	var opened_any := false
	var max_d_sq := max_dist * max_dist
	for d in building_doors:
		if d == null or not is_instance_valid(d) or d == _surface_bunker_door:
			continue
		var dp: Vector3
		if d.has_meta("_cached_door_gpos"):
			dp = d.get_meta("_cached_door_gpos") as Vector3
		else:
			dp = d.global_position
			if d.is_inside_tree():
				d.set_meta("_cached_door_gpos", dp)
		var dx := dp.x - npc_pos.x
		if absf(dx) > max_dist:
			continue
		var dz := dp.z - npc_pos.z
		if absf(dz) > max_dist:
			continue
		if absf(dp.y - npc_pos.y) > 2.4:
			continue
		if (dx * dx + dz * dz) <= max_d_sq:
			if not d.is_open:
				d.toggle()
				_npc_opened_doors[d] = 3.2
				opened_any = true
			elif _npc_opened_doors.has(d):
				_npc_opened_doors[d] = 3.2
	return opened_any


func step_npc_door_autoclose(delta: float, residents: Array, player_pos: Vector3 = Vector3(1e9, 0.0, 1e9)) -> int:
	if _npc_opened_doors.is_empty():
		return 0
	var closed_count := 0
	var to_erase: Array = []
	for d_key in _npc_opened_doors.keys():
		var d := d_key as BuildingDoor
		if d == null or not is_instance_valid(d) or not d.is_open:
			to_erase.append(d_key)
			continue
		var dp := d.global_position
		var someone_near := (
			absf(player_pos.y - dp.y) <= 2.6
			and Vector2(player_pos.x - dp.x, player_pos.z - dp.z).length() <= 2.35
		)
		if not someone_near:
			for r in residents:
				if r == null or not is_instance_valid(r):
					continue
				if "is_dead" in r and bool(r.is_dead):
					continue
				var rp: Vector3 = r.global_position
				if absf(rp.y - dp.y) <= 2.4 and Vector2(rp.x - dp.x, rp.z - dp.z).length() <= 2.35:
					someone_near = true
					break
		if someone_near:
			_npc_opened_doors[d_key] = 2.6
		else:
			var rem := float(_npc_opened_doors[d_key]) - delta
			if rem <= 0.0:
				d.toggle()
				to_erase.append(d_key)
				closed_count += 1
			else:
				_npc_opened_doors[d_key] = rem
	for k in to_erase:
		_npc_opened_doors.erase(k)
	return closed_count


func get_npc_opened_door_count() -> int:
	return _npc_opened_doors.size()


func get_church_door_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for b in village_buildings_meta:
		var bid := str(b.get("id", ""))
		if bid in ["haus_kirche_zwei_boegen", "wuestentempel"]:
			var dp: Vector3 = b.get("church_door_pos", b.get("door_front", Vector3.ZERO)) as Vector3
			if dp != Vector3.ZERO:
				out.append(dp)
	return out


func find_nearest_building_door(
	world_pos: Vector3,
	max_dist: float = 3.6,
	cam_origin: Vector3 = Vector3.ZERO,
	cam_forward: Vector3 = Vector3.ZERO
) -> BuildingDoor:
	var best: BuildingDoor = null
	var best_d := max_dist
	for d in building_doors:
		if d != null and is_instance_valid(d):
			if not d.can_interact_from(world_pos, max_dist, cam_origin, cam_forward):
				continue
			var dist := d.get_interact_world_pos().distance_to(world_pos)
			if dist <= best_d:
				best_d = dist
				best = d
	return best


func try_interact_building_door(
	world_pos: Vector3,
	max_dist: float = 3.6,
	cam_origin: Vector3 = Vector3.ZERO,
	cam_forward: Vector3 = Vector3.ZERO
) -> Dictionary:
	var door := find_nearest_building_door(world_pos, max_dist, cam_origin, cam_forward)
	if door == null:
		return {"handled": false}
	var opened := door.toggle()
	_npc_opened_doors.erase(door)
	if door == _surface_bunker_door:
		update_surface_bunker_interior_lights()
	return {
		"handled": true,
		"opened": opened,
		"label": door.door_label,
		"message": "%s %s." % [door.door_label, "geöffnet" if opened else "geschlossen"],
	}


func find_nearest_seat(
	world_pos: Vector3,
	max_dist: float = 2.6,
	cam_origin: Vector3 = Vector3.ZERO,
	cam_forward: Vector3 = Vector3.ZERO
) -> Dictionary:
	var best: Dictionary = {}
	var best_score := max_dist + 1.0
	var use_cam := cam_forward.length_squared() > 0.01
	var c_dir := cam_forward.normalized() if use_cam else Vector3.ZERO
	var c_orig := cam_origin if cam_origin != Vector3.ZERO else (world_pos + Vector3(0.0, 1.55, 0.0))
	for seat in interactive_seats:
		var sp: Vector3 = seat.get("pos", Vector3.ZERO) as Vector3
		var d := sp.distance_to(world_pos)
		if d > max_dist:
			continue
		if use_cam:
			var to_s := (sp + Vector3(0.0, 0.20, 0.0)) - c_orig
			var sl := to_s.length()
			if sl > 0.08 and c_dir.dot(to_s / sl) < 0.62:
				continue
		if d < best_score:
			best_score = d
			best = seat
	return best


func get_seats_near(world_pos: Vector3, max_dist: float = 38.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for seat in interactive_seats:
		var sp: Vector3 = seat.get("pos", Vector3.ZERO) as Vector3
		if sp.distance_to(world_pos) <= max_dist:
			out.append(seat)
	return out


func find_free_seat_near(world_pos: Vector3, max_dist: float = 38.0, preferred_type: String = "") -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist + 1.0
	for seat in interactive_seats:
		if str(seat.get("occupied_by", "")) != "":
			continue
		if preferred_type != "" and str(seat.get("seat_type", "bench")) != preferred_type:
			continue
		var d := (seat.get("pos", Vector3.ZERO) as Vector3).distance_to(world_pos)
		if d <= max_dist and d < best_d:
			best_d = d
			best = seat
	return best


func claim_seat(seat: Dictionary, occupant_id: String) -> bool:
	if seat.is_empty() or occupant_id == "":
		return false
	var sid := str(seat.get("seat_id", ""))
	for i in interactive_seats.size():
		if sid != "" and str(interactive_seats[i].get("seat_id", "")) == sid:
			var cur := str(interactive_seats[i].get("occupied_by", ""))
			if cur != "" and cur != occupant_id:
				return false
			interactive_seats[i]["occupied_by"] = occupant_id
			seat["occupied_by"] = occupant_id
			return true
	var cur_d := str(seat.get("occupied_by", ""))
	if cur_d != "" and cur_d != occupant_id:
		return false
	seat["occupied_by"] = occupant_id
	return true


func release_seat(seat: Dictionary, occupant_id: String = "") -> void:
	if seat.is_empty():
		return
	var sid := str(seat.get("seat_id", ""))
	for i in interactive_seats.size():
		if sid != "" and str(interactive_seats[i].get("seat_id", "")) == sid:
			var cur := str(interactive_seats[i].get("occupied_by", ""))
			if occupant_id == "" or cur == occupant_id:
				interactive_seats[i]["occupied_by"] = ""
			break
	if occupant_id == "" or str(seat.get("occupied_by", "")) == occupant_id:
		seat["occupied_by"] = ""


func find_nearest_bed(
	world_pos: Vector3,
	max_dist: float = 2.8,
	cam_origin: Vector3 = Vector3.ZERO,
	cam_forward: Vector3 = Vector3.ZERO
) -> Dictionary:
	var best: Dictionary = {}
	var best_score := max_dist + 1.0
	var use_cam := cam_forward.length_squared() > 0.01
	var c_dir := cam_forward.normalized() if use_cam else Vector3.ZERO
	var c_orig := cam_origin if cam_origin != Vector3.ZERO else (world_pos + Vector3(0.0, 1.55, 0.0))
	for bed in interactive_beds:
		var bp: Vector3 = bed.get("pos", Vector3.ZERO) as Vector3
		var d := bp.distance_to(world_pos)
		if d > max_dist:
			continue
		if use_cam:
			var to_b := (bp + Vector3(0.0, 0.15, 0.0)) - c_orig
			var bl := to_b.length()
			if bl > 0.08 and c_dir.dot(to_b / bl) < 0.58:
				continue
		if d < best_score:
			best_score = d
			best = bed
	return best


func get_farmhouse_pens() -> Array[Dictionary]:
	return farmhouse_pens


func step_animations(delta: float) -> void:
	if _vault_door_node != null:
		_vault_angle_deg = move_toward(_vault_angle_deg, _vault_target_angle_deg, 78.0 * delta)
		_vault_door_node.rotation_degrees.y = _vault_angle_deg
	if _security_camera_head != null and is_instance_valid(_security_camera_head):
		var speed_m := 3.2 if _active_bunker_alarm else 0.75
		_cam_scan_accum += delta * speed_m
		_security_camera_head.rotation_degrees.y = sin(_cam_scan_accum) * 34.0
	if _active_bunker_alarm and _active_bunker_beacon_light != null and is_instance_valid(_active_bunker_beacon_light):
		_alarm_blink_accum += delta * 6.0
		_active_bunker_beacon_light.light_energy = 1.2 + 2.8 * (0.5 + 0.5 * sin(_alarm_blink_accum))
		if _security_camera_led_mat != null:
			_security_camera_led_mat.emission_energy_multiplier = 1.4 + 3.2 * (0.5 + 0.5 * sin(_alarm_blink_accum * 1.6))
	for d in building_doors:
		if d != null and is_instance_valid(d):
			d.step_animation(delta)
	if _has_surface_bunker_door:
		var now_open := (_surface_bunker_door == null or not is_instance_valid(_surface_bunker_door)) or _surface_bunker_door.is_open
		if now_open != _last_surface_bunker_open:
			update_surface_bunker_interior_lights()
	for we in village_wells:
		var dt_rem := float(we.get("draw_anim_t", 0.0))
		var bucket := we.get("bucket", null) as Node3D
		var rope := we.get("rope", null) as Node3D
		var winch := we.get("winch_pivot", null) as Node3D
		if dt_rem > 0.0:
			dt_rem = maxf(0.0, dt_rem - delta)
			we["draw_anim_t"] = dt_rem
			var t := 1.0 - (dt_rem / 2.4)
			var dip := sin(t * PI)
			if bucket != null and is_instance_valid(bucket):
				bucket.position.y = lerpf(1.12, 0.62, dip)
			if rope != null and is_instance_valid(rope):
				rope.scale.y = lerpf(1.0, 1.80, dip)
				rope.position.y = lerpf(1.40, 1.15, dip)
			if winch != null and is_instance_valid(winch):
				winch.rotation.x = sin(t * PI) * 4.2
			if dt_rem <= 0.0:
				if bucket != null and is_instance_valid(bucket):
					bucket.position.y = 1.12
				if rope != null and is_instance_valid(rope):
					rope.scale.y = 1.0
					rope.position.y = 1.40
				if winch != null and is_instance_valid(winch):
					winch.rotation.x = 0.0
	# Step 5: Animierte Fluegeltueren fuer alle oeffenbaren Dorfschraenke
	for ch in village_loot_chests:
		if str(ch.get("container_type", "")) != "schrank":
			continue
		var cur_a := float(ch.get("door_angle_deg", 0.0))
		var tgt_a := float(ch.get("target_door_angle_deg", 0.0))
		if absf(cur_a - tgt_a) > 0.05:
			cur_a = move_toward(cur_a, tgt_a, 240.0 * delta)
			ch["door_angle_deg"] = cur_a
			var lp := ch.get("left_door_pivot", null) as Node3D
			var rp := ch.get("right_door_pivot", null) as Node3D
			if lp != null and is_instance_valid(lp):
				lp.rotation_degrees.y = -cur_a
			if rp != null and is_instance_valid(rp):
				rp.rotation_degrees.y = cur_a
			var cr := ch.get("contents_root", null) as Node3D
			if cr != null and is_instance_valid(cr):
				cr.visible = cur_a > 1.5


func find_nearest_village_well(world_pos: Vector3, max_dist: float = 3.6) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	for we in village_wells:
		var wp: Vector3 = we.get("pos", Vector3.ZERO) as Vector3
		var wn := we.get("node", null) as Node3D
		if wn != null and is_instance_valid(wn) and wn.is_inside_tree():
			wp = wn.global_position
		var d := wp.distance_to(world_pos)
		if d <= best_d:
			best_d = d
			best = we
	return best


func get_well_for_village(v_key: String) -> Dictionary:
	for we in village_wells:
		if str(we.get("village_key", "")) == v_key:
			return we
	return {}


func trigger_well_draw_animation(well_entry: Dictionary, user_name: String = "Spieler") -> void:
	if well_entry.is_empty():
		return
	well_entry["draw_anim_t"] = 2.4
	well_entry["draw_count"] = int(well_entry.get("draw_count", 0)) + 1
	well_entry["last_user"] = user_name


func interact_village_well(well_entry: Dictionary, inventory: Variant) -> Dictionary:
	if well_entry.is_empty():
		return {"ok": false, "added": 0, "message": ""}
	trigger_well_draw_animation(well_entry, "Spieler")
	var added := 0
	if inventory != null and inventory.has_method("add_item"):
		added = int(inventory.add_item("wasser", 1))
	if added > 0:
		return {"ok": true, "added": added, "message": "Frisches Quellwasser aus dem Dorfbrunnen geschöpft (+1× Quellwasser)."}
	return {"ok": false, "added": 0, "message": "Dein Inventar ist voll — Quellwasser konnte nicht aufgenommen werden."}


func find_nearest_boat(world_pos: Vector3, max_dist: float = 5.2) -> FishingBoat:
	var best: FishingBoat = null
	var best_d := max_dist
	for b in boats:
		if is_instance_valid(b):
			var d := b.global_position.distance_to(world_pos)
			if d <= best_d:
				best_d = d
				best = b
	return best


static func get_container_world_pos(entry: Dictionary) -> Vector3:
	var node_c := entry.get("node", null) as Node3D
	if node_c != null and is_instance_valid(node_c) and node_c.is_inside_tree():
		return node_c.global_position
	var cab_c := entry.get("cabinet_node", null) as Node3D
	if cab_c != null and is_instance_valid(cab_c) and cab_c.is_inside_tree():
		return cab_c.global_position + Vector3(0.0, 0.85, 0.0)
	return entry.get("pos", Vector3.ZERO) as Vector3


func sync_cabinet_visuals(entry: Dictionary) -> void:
	if entry.is_empty() or str(entry.get("container_type", "")) != "schrank":
		return
	var croot := entry.get("contents_root", null) as Node3D
	if croot == null or not is_instance_valid(croot):
		return
	var slots_arr: Array = entry.get("slots", []) as Array
	BuildingInteriors.populate_cabinet_3d_items(
		croot,
		slots_arr,
		float(entry.get("width", 1.15)),
		float(entry.get("height", 1.70)),
		float(entry.get("depth", 0.48))
	)
	croot.visible = bool(entry.get("is_open", false)) or float(entry.get("door_angle_deg", 0.0)) > 1.5


func toggle_cabinet_doors(entry: Dictionary, instant: bool = false) -> Dictionary:
	if entry.is_empty() or str(entry.get("container_type", "")) != "schrank":
		return {"ok": false, "is_open": false, "message": ""}
	var now_open := not bool(entry.get("is_open", false))
	entry["is_open"] = now_open
	entry["opened"] = now_open
	entry["target_door_angle_deg"] = 104.0 if now_open else 0.0
	if instant:
		entry["door_angle_deg"] = float(entry["target_door_angle_deg"])
		var lp := entry.get("left_door_pivot", null) as Node3D
		var rp := entry.get("right_door_pivot", null) as Node3D
		if lp != null and is_instance_valid(lp):
			lp.rotation_degrees.y = -float(entry["door_angle_deg"])
		if rp != null and is_instance_valid(rp):
			rp.rotation_degrees.y = float(entry["door_angle_deg"])
	sync_cabinet_visuals(entry)
	var lbl := str(entry.get("label", "Holzschrank"))
	var msg := "%s geöffnet · [F] Inhalt ansehen/entnehmen · [E] Schließen" % lbl if now_open else "%s geschlossen." % lbl
	return {"ok": true, "is_open": now_open, "label": lbl, "message": msg}


func get_cabinet_by_id(container_id: String) -> Dictionary:
	for ch in village_loot_chests:
		if str(ch.get("container_id", "")) == container_id:
			return ch
	return {}


func update_cabinet_slots(container_id: String, new_slots: Array) -> void:
	var entry := get_cabinet_by_id(container_id)
	if entry.is_empty():
		return
	entry["slots"] = new_slots.duplicate(true)
	sync_cabinet_visuals(entry)


func find_nearest_village_chest(
	world_pos: Vector3,
	max_dist: float = 3.4,
	cam_origin: Vector3 = Vector3.ZERO,
	cam_forward: Vector3 = Vector3.ZERO
) -> Dictionary:
	var best: Dictionary = {}
	var best_score := max_dist + 1.0
	var use_cam := cam_forward.length_squared() > 0.01
	var c_dir := cam_forward.normalized() if use_cam else Vector3.ZERO
	var c_orig := cam_origin if cam_origin != Vector3.ZERO else (world_pos + Vector3(0.0, 1.55, 0.0))
	for ch in village_loot_chests:
		var is_cab := (str(ch.get("container_type", "")) == "schrank")
		if not is_cab and bool(ch.get("opened", false)):
			continue
		var p := get_container_world_pos(ch)
		var d := p.distance_to(world_pos)
		if d > max_dist:
			continue
		var score := d
		if use_cam:
			var to_c := p - c_orig
			var cl := to_c.length()
			if cl > 0.08:
				var dot := c_dir.dot(to_c / cl)
				if is_cab and dot < 0.35:
					continue
				score -= dot * 0.65
		if score < best_score:
			best_score = score
			best = ch
	return best


func open_village_chest(entry: Dictionary, inventory: Variant) -> String:
	if entry.is_empty():
		return ""
	var ctype := str(entry.get("container_type", "truhe"))
	if ctype == "schrank":
		var res := toggle_cabinet_doors(entry)
		return str(res.get("message", ""))
	if bool(entry.get("opened", false)):
		return ""
	entry["opened"] = true
	var lbl := str(entry.get("label", "Dorf-Vorratstruhe"))
	var lid := entry.get("lid", null) as Node3D
	if lid != null and is_instance_valid(lid):
		if ctype == "fass":
			lid.position = Vector3(0.42, 0.30, 0.16)
			lid.rotation_degrees = Vector3(0.0, -18.0, -78.0)
		else:
			lid.rotation_degrees.x = -102.0
	var hollow := entry.get("hollow", null) as Node3D
	if hollow != null and is_instance_valid(hollow):
		hollow.visible = true
	var granted_parts: Array[String] = []
	var loot: Array = entry.get("loot", [
		{"id": "heiltrank", "count": 2, "label": "2× Heiltrank"},
		{"id": "eisen", "count": 4, "label": "4× Eisen"},
		{"id": "holzbretter", "count": 6, "label": "6× Holzbretter"},
		{"id": "beeren", "count": 5, "label": "5× Beeren"},
	])
	if inventory != null and inventory.has_method("add_item"):
		for item in loot:
			var iid := str(item["id"])
			var cnt := int(item["count"])
			if cnt > 0 and ItemCatalog.has_item(iid):
				inventory.add_item(iid, cnt)
				var ilbl := str(item.get("label", "%d× %s" % [cnt, ItemCatalog.get_item_name(iid)]))
				granted_parts.append(ilbl)
	if granted_parts.is_empty():
		return "%s geöffnet." % lbl
	return "%s geöffnet: %s" % [lbl, ", ".join(granted_parts)]


static func _add_cable_segment(parent: Node3D, node_name: String, p_a: Vector3, p_b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var diff := p_b - p_a
	var length := diff.length()
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = maxf(0.05, length)
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat
	mi.position = (p_a + p_b) * 0.5
	if length > 0.0001:
		var y_axis := diff / length
		var ref := Vector3.FORWARD if absf(y_axis.dot(Vector3.FORWARD)) < 0.92 else Vector3.RIGHT
		var x_axis := ref.cross(y_axis).normalized()
		var z_axis := x_axis.cross(y_axis).normalized()
		mi.basis = Basis(x_axis, y_axis, z_axis).orthonormalized()
	parent.add_child(mi)
	return mi


func get_nearest_shaft_lever_dist(entry: Dictionary, world_pos: Vector3) -> float:
	var best_d := INF
	var positions = entry.get("winch_positions", [])
	if typeof(positions) == TYPE_ARRAY and not (positions as Array).is_empty():
		for wp_v in (positions as Array):
			if wp_v is Vector3:
				best_d = minf(best_d, (wp_v as Vector3).distance_to(world_pos))
	else:
		var wp: Vector3 = entry.get("winch_pos", Vector3.ZERO)
		best_d = wp.distance_to(world_pos)
	return best_d


func find_nearest_shaft_interact(world_pos: Vector3, max_dist: float = 2.0) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	for s in shaft_lifts:
		var root := s.get("root", null) as Node3D
		if root == null or not is_instance_valid(root):
			continue
		var d_w := get_nearest_shaft_lever_dist(s, world_pos)
		if d_w <= best_d:
			best_d = d_w
			best = s
	return best


func find_nearest_shaft_ladder(world_pos: Vector3, max_dist: float = 2.3) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	for l in shaft_ladders:
		var root := l.get("root", null) as Node3D
		if root == null or not is_instance_valid(root):
			continue
		var rx := float(l.get("rung_x", 0.0))
		var cz := float(l.get("climb_z", 0.0))
		var min_y := float(l.get("min_y", 0.0))
		var max_y := float(l.get("max_y", 0.0))
		var d := Vector3(rx, clampf(world_pos.y, min_y, max_y + 0.3), cz).distance_to(world_pos)
		if d <= best_d:
			best_d = d
			best = l
	return best


func interact_shaft(entry: Dictionary, _player: Node3D = null) -> String:
	if entry.is_empty():
		return ""
	var go_down := not bool(entry.get("at_bottom", false))
	entry["at_bottom"] = go_down
	entry["target_local_y"] = float(entry["bottom_y"]) if go_down else float(entry["top_y"])
	entry["lever_target_deg"] = -112.0 if go_down else -28.0
	entry["moving"] = true
	return "Aufzug-Hebel gezogen — Lastenaufzug fährt nach unten..." if go_down else "Aufzug-Hebel hochgezogen — Lastenaufzug fährt nach oben..."


func step_shaft_lifts(delta: float, player: Node3D = null) -> void:
	for s in shaft_lifts:
		var cur_deg := float(s.get("lever_angle_deg", -28.0))
		var tgt_deg := float(s.get("lever_target_deg", cur_deg))
		if absf(cur_deg - tgt_deg) > 0.05:
			var next_deg := move_toward(cur_deg, tgt_deg, 180.0 * delta)
			s["lever_angle_deg"] = next_deg
			var pivots = s.get("lever_pivots", [])
			if typeof(pivots) == TYPE_ARRAY and not (pivots as Array).is_empty():
				for lp_v in (pivots as Array):
					var lp := lp_v as Node3D
					if lp != null and is_instance_valid(lp):
						lp.rotation_degrees.z = next_deg
			else:
				var lever_pivot := s.get("lever_pivot", null) as Node3D
				if lever_pivot != null and is_instance_valid(lever_pivot):
					lever_pivot.rotation_degrees.z = next_deg
		var cage := s.get("cage", null) as Node3D
		if cage == null or not is_instance_valid(cage):
			continue
		var cur_y := float(s.get("cage_local_y", cage.position.y))
		var tgt_y := float(s.get("target_local_y", cur_y))
		if absf(cur_y - tgt_y) < 0.01:
			s["moving"] = false
			continue
		s["moving"] = true
		var next_y := move_toward(cur_y, tgt_y, 6.5 * delta)
		var dy := next_y - cur_y
		s["cage_local_y"] = next_y
		cage.position.y = next_y
		var cable := s.get("cable", null) as MeshInstance3D
		if cable != null and is_instance_valid(cable):
			var top_anchor := 4.95
			var cage_hook := next_y + 2.66
			var c_len := maxf(0.25, top_anchor - cage_hook)
			var cbm := cable.mesh as CylinderMesh
			if cbm != null:
				cbm.height = c_len
			cable.position = Vector3(1.92, (top_anchor + cage_hook) * 0.5, 0.0)
		var wheel_ang := float(s.get("wheel_angle", 0.0)) + dy * 1.15
		s["wheel_angle"] = wheel_ang
		var wheel := s.get("wheel", null) as Node3D
		if wheel != null and is_instance_valid(wheel):
			wheel.basis = Basis(Vector3.BACK, wheel_ang) * Basis(Vector3.RIGHT, PI * 0.5)
		var drums = s.get("drums", [])
		if typeof(drums) == TYPE_ARRAY and not (drums as Array).is_empty():
			for dm_v in (drums as Array):
				var dm := dm_v as Node3D
				if dm != null and is_instance_valid(dm):
					dm.basis = Basis(Vector3.BACK, wheel_ang * 2.2) * Basis(Vector3.RIGHT, PI * 0.5)
		else:
			var drum := s.get("drum", null) as Node3D
			if drum != null and is_instance_valid(drum):
				drum.basis = Basis(Vector3.BACK, wheel_ang * 2.2) * Basis(Vector3.RIGHT, PI * 0.5)
		if player != null and is_instance_valid(player) and cage.is_inside_tree() and player.is_inside_tree():
			var local_p := cage.to_local(player.global_position)
			if absf(local_p.x) <= 1.32 and absf(local_p.z) <= 1.32 and local_p.y >= -0.35 and local_p.y <= 2.3:
				player.global_position.y += dy


func _make_pbr_mat(
	cache_key: String,
	diff_path: String,
	nor_path: String,
	rough_path: String,
	tint: Color = Color.WHITE,
	rough_v: float = 0.88,
	metal_v: float = 0.0,
	tri_scale: float = 0.45,
	emis_path: String = "",
	emis_energy: float = 0.0
) -> StandardMaterial3D:
	if _pbr_cache.has(cache_key):
		return _pbr_cache[cache_key]
	var m := StandardMaterial3D.new()
	if not diff_path.is_empty() and ResourceLoader.exists(diff_path):
		m.albedo_texture = HollowMaterials.ensure_texture_mipmaps(ResourceLoader.load(diff_path) as Texture2D)
	m.albedo_color = tint
	if not nor_path.is_empty() and ResourceLoader.exists(nor_path):
		m.normal_enabled = true
		m.normal_texture = HollowMaterials.ensure_texture_mipmaps(ResourceLoader.load(nor_path) as Texture2D)
	if not rough_path.is_empty() and ResourceLoader.exists(rough_path):
		m.roughness_texture = HollowMaterials.ensure_texture_mipmaps(ResourceLoader.load(rough_path) as Texture2D)
	if not emis_path.is_empty() and emis_energy > 0.01 and ResourceLoader.exists(emis_path):
		m.emission_enabled = true
		m.emission_texture = HollowMaterials.ensure_texture_mipmaps(ResourceLoader.load(emis_path) as Texture2D)
		m.emission_energy_multiplier = emis_energy
	elif emis_energy > 0.01:
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = emis_energy
	m.roughness = rough_v
	m.metallic = metal_v
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * tri_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_pbr_cache[cache_key] = m
	return m


func _get_wood_planks_mat(key_suffix: String, tint: Color, tri_scale: float = 0.55) -> StandardMaterial3D:
	return _make_pbr_mat(
		"wood_planks_" + key_suffix,
		"res://assets/models/buildings/haus_schmied_wood_planks_floor_diff.jpg",
		"res://assets/models/buildings/haus_schmied_wood_planks_floor_nor.jpg",
		"res://assets/models/buildings/haus_schmied_wood_planks_floor_rough.png",
		tint, 0.88, 0.0, tri_scale
	)


func _get_oak_timber_mat(key_suffix: String, tint: Color, tri_scale: float = 0.65) -> StandardMaterial3D:
	return _make_pbr_mat(
		"timber_oak_" + key_suffix,
		"res://assets/models/structures/schacht_eingang_timber_oak_beam_diff.jpg",
		"res://assets/models/structures/schacht_eingang_timber_oak_beam_nor.jpg",
		"res://assets/models/structures/schacht_eingang_timber_oak_beam_rough.png",
		tint, 0.90, 0.0, tri_scale
	)


func _get_stone_mat(style: Dictionary, key_suffix: String, tri_scale: float = 0.42) -> StandardMaterial3D:
	var use_sand := bool(style.get("use_sandstone", false))
	var sk := str(style.get("key", "default")) + "_" + key_suffix
	if use_sand:
		return _make_pbr_mat(
			"sandstone_" + sk,
			"res://assets/textures/pbr/sandstone_diff.jpg",
			"res://assets/textures/pbr/sandstone_nor.jpg",
			"res://assets/textures/pbr/sandstone_rough.jpg",
			Color(0.96, 0.86, 0.72), 0.92, 0.0, tri_scale
		)
	var tint: Color = style.get("wall_tint", Color.WHITE).lerp(Color.WHITE, 0.45)
	return _make_pbr_mat(
		"stone_" + sk,
		"res://assets/models/buildings/haus_schmied_stone_wall_medieval_diff.jpg",
		"res://assets/models/buildings/haus_schmied_stone_wall_medieval_nor.jpg",
		"res://assets/models/buildings/haus_schmied_stone_wall_medieval_rough.png",
		tint, 0.94, 0.0, tri_scale
	)


func _get_roof_mat(style: Dictionary, key_suffix: String, tri_scale: float = 0.50) -> StandardMaterial3D:
	var use_thatch := bool(style.get("use_thatch", false))
	var sk := str(style.get("key", "default")) + "_" + key_suffix
	if use_thatch:
		return _make_pbr_mat(
			"thatch_" + sk,
			"res://assets/models/buildings/haus_bauer_roof_thatch_diff.jpg",
			"res://assets/models/buildings/haus_bauer_roof_thatch_nor.jpg",
			"res://assets/models/buildings/haus_bauer_roof_thatch_rough.png",
			Color(0.96, 0.86, 0.68), 0.94, 0.0, tri_scale
		)
	var rt: Color = style.get("roof_tint", style.get("hut_roof", Color(0.75, 0.80, 0.86))).lerp(Color.WHITE, 0.48)
	return _make_pbr_mat(
		"slate_" + sk,
		"res://assets/models/buildings/haus_schmied_roof_slate_blue_diff.jpg",
		"res://assets/models/buildings/haus_schmied_roof_slate_blue_nor.jpg",
		"res://assets/models/buildings/haus_schmied_roof_slate_blue_rough.png",
		rt, 0.84, 0.0, tri_scale
	)


func _get_bark_pile_mat() -> StandardMaterial3D:
	return _make_pbr_mat(
		"bark_pile",
		"res://assets/textures/pbr/bark_dark_diff.jpg",
		"res://assets/textures/pbr/bark_dark_nor.jpg",
		"res://assets/textures/pbr/bark_dark_rough.jpg",
		Color(0.84, 0.78, 0.72), 0.96, 0.0, 0.80
	)


func _add_pitched_roof(
	parent: Node3D,
	base_pos: Vector3,
	span_x: float,
	length_z: float,
	rise_y: float,
	roof_mat: Material,
	timber_mat: Material,
	gable_mat: Material = null,
	node_prefix: String = "Roof"
) -> void:
	var half_x := span_x * 0.5
	var slope_len := sqrt(half_x * half_x + rise_y * rise_y) + 0.24
	var angle_rad := atan2(rise_y, half_x)
	var thick := 0.14
	for side_v in [-1.0, 1.0]:
		var side := float(side_v)
		var slab := MeshInstance3D.new()
		slab.name = "%sSlope_%s" % [node_prefix, "L" if side < 0.0 else "R"]
		var bm := BoxMesh.new()
		bm.size = Vector3(slope_len, thick, length_z)
		slab.mesh = bm
		slab.material_override = roof_mat
		slab.position = base_pos + Vector3(side * half_x * 0.5, rise_y * 0.5, 0.0)
		slab.rotation.z = -side * angle_rad
		parent.add_child(slab)
	# Firstbalken (Ridge beam)
	var ridge := MeshInstance3D.new()
	ridge.name = node_prefix + "Ridge"
	var rbm := BoxMesh.new()
	rbm.size = Vector3(0.20, 0.22, length_z + 0.10)
	ridge.mesh = rbm
	ridge.material_override = timber_mat
	ridge.position = base_pos + Vector3(0.0, rise_y + 0.04, 0.0)
	parent.add_child(ridge)
	# Giebel-Dreiecke vorne/hinten fuer dichten Abschluss
	if gable_mat != null:
		for gz_v in [-1.0, 1.0]:
			var gz := float(gz_v) * (length_z * 0.5 - 0.34)
			var gable := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(span_x - 0.44, rise_y - 0.06, 0.20)
			gable.mesh = pm
			gable.material_override = gable_mat
			gable.position = base_pos + Vector3(0.0, (rise_y - 0.06) * 0.5, gz)
			parent.add_child(gable)


func _add_lantern_fixture(
	parent: Node3D,
	pos: Vector3,
	light_col: Color,
	energy: float = 2.0,
	rng: float = 10.0,
	night_only: bool = false,
	fixture_name: String = "Lantern"
) -> void:
	var iron_m := _bunker_rust_mat if _bunker_rust_mat != null else _make_pbr_mat(
		"lantern_iron",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_diff.jpg",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_nor.jpg",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_rough.png",
		Color(0.55, 0.55, 0.58), 0.58, 0.72, 1.4
	)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.20
	cm.height = 0.12
	cm.radial_segments = 8
	cap.mesh = cm
	cap.material_override = iron_m
	cap.position = pos + Vector3(0.0, 0.20, 0.0)
	parent.add_child(cap)
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.16
	bm.bottom_radius = 0.12
	bm.height = 0.07
	bm.radial_segments = 8
	base.mesh = bm
	base.material_override = iron_m
	base.position = pos + Vector3(0.0, -0.15, 0.0)
	parent.add_child(base)
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.20, 0.26, 0.20)
	glass.mesh = gm
	var gmat := _make_pbr_mat(
		"lantern_glass_" + light_col.to_html(false),
		"res://assets/models/structures/schacht_eingang_window_warm_glass_diff.jpg",
		"res://assets/models/structures/schacht_eingang_window_warm_glass_nor.jpg",
		"res://assets/models/structures/schacht_eingang_window_warm_glass_rough.png",
		light_col, 0.25, 0.0, 1.0,
		"res://assets/models/structures/schacht_eingang_window_warm_glass_emis.jpg",
		1.45
	)
	if night_only:
		gmat = gmat.duplicate() as StandardMaterial3D
		glass.name = fixture_name + "_Glass"
	glass.material_override = gmat
	glass.position = pos + Vector3(0.0, 0.02, 0.0)
	parent.add_child(glass)
	var pl := OmniLight3D.new()
	if night_only:
		pl.name = fixture_name + "_Light"
	pl.position = pos
	pl.light_color = light_col
	pl.light_energy = energy
	pl.omni_range = rng
	pl.shadow_enabled = false
	pl.distance_fade_enabled = true
	pl.distance_fade_begin = 38.0
	pl.distance_fade_length = 12.0
	parent.add_child(pl)
	if night_only:
		var lamp_entry := {
			"name": fixture_name,
			"light": pl,
			"diff_mat": gmat,
			"on_color": light_col,
			"on_energy": energy,
			"on_emis_energy": 1.65,
		}
		_night_only_lamps.append(lamp_entry)
		_apply_night_lamp_entry(lamp_entry, is_night_lamp_time(_last_lamp_time_of_day))


## Dorflaternen fuer die Laternenmeisterin (strikt nach Eriks Regel: morgens 06:00 AN, abends 18:30 AUS!)
var village_lanterns: Array[Dictionary] = []


func build_village_campfire(
	parent: Node3D,
	node_name: String,
	pos: Vector3,
	_style: Dictionary = {}
) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.set_meta("cooking_station", true)
	root.set_meta("campfire", true)
	root.set_meta("village_structure", true)
	root.set_meta("structure_label", "Lagerfeuer")
	parent.add_child(root)

	# Steinkreis
	var stone_m := StandardMaterial3D.new()
	stone_m.albedo_color = Color(0.36, 0.37, 0.40)
	stone_m.roughness = 0.88
	for i in range(8):
		var ang := float(i) * TAU / 8.0
		var st := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.24, 0.16, 0.22)
		st.mesh = sb
		st.material_override = stone_m
		st.position = Vector3(cos(ang) * 0.52, 0.08, sin(ang) * 0.52)
		st.rotation_degrees.y = -rad_to_deg(ang)
		root.add_child(st)

	# Gekreuzte Holzscheite
	var log_m := StandardMaterial3D.new()
	log_m.albedo_color = Color(0.32, 0.20, 0.12)
	log_m.roughness = 0.92
	for li in range(3):
		var lg := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.055; cy.bottom_radius = 0.065; cy.height = 0.72; cy.radial_segments = 8
		lg.mesh = cy
		lg.material_override = log_m
		lg.position = Vector3(0.0, 0.10, 0.0)
		lg.rotation_degrees = Vector3(72.0, float(li) * 60.0, 0.0)
		root.add_child(lg)

	# Glutkern + Flamme
	var flame_m := StandardMaterial3D.new()
	flame_m.albedo_color = Color(1.0, 0.50, 0.12)
	flame_m.emission_enabled = true
	flame_m.emission = Color(1.0, 0.45, 0.08)
	flame_m.emission_energy_multiplier = 3.0
	flame_m.roughness = 0.5
	var flame := MeshInstance3D.new()
	flame.name = "CampfireFlame"
	var fc := CylinderMesh.new()
	fc.top_radius = 0.02; fc.bottom_radius = 0.20; fc.height = 0.46; fc.radial_segments = 8
	flame.mesh = fc
	flame.material_override = flame_m
	flame.position = Vector3(0.0, 0.28, 0.0)
	root.add_child(flame)

	var fl := OmniLight3D.new()
	fl.name = "CampfireLight"
	fl.position = Vector3(0.0, 0.58, 0.0)
	fl.light_color = Color(1.0, 0.56, 0.20)
	fl.light_energy = 2.4
	fl.omni_range = 7.0
	fl.omni_attenuation = 1.4
	fl.shadow_enabled = false
	fl.distance_fade_enabled = true
	fl.distance_fade_begin = 32.0
	fl.distance_fade_length = 10.0
	root.add_child(fl)

	var col_sb := StaticBody3D.new()
	col_sb.name = "Campfire_Col"
	col_sb.collision_layer = 1
	col_sb.set_meta("cooking_station", true)
	col_sb.set_meta("campfire", true)
	col_sb.set_meta("village_structure", true)
	col_sb.set_meta("structure_label", "Lagerfeuer")
	var cs := CollisionShape3D.new()
	var cy_s := CylinderShape3D.new()
	cy_s.radius = 0.62
	cy_s.height = 0.45
	cs.shape = cy_s
	cs.position = Vector3(0.0, 0.22, 0.0)
	col_sb.add_child(cs)
	root.add_child(col_sb)
	return root


func build_village_lantern(
	parent: Node3D,
	lantern_id: String,
	kind: String,
	pos: Vector3,
	yaw_deg: float = 0.0,
	light_col: Color = Color(1.0, 0.80, 0.42),
	initial_lit: bool = false,
	village_key: String = ""
) -> Dictionary:
	var root := Node3D.new()
	root.name = "VillageLantern_%s" % lantern_id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	var iron_m := StandardMaterial3D.new()
	iron_m.albedo_color = Color(0.14, 0.16, 0.20)
	iron_m.roughness = 0.56
	iron_m.metallic = 0.78

	var lantern_offset := Vector3(0.0, 2.25, 0.0)
	if kind == "standing":
		# Standlaterne: Sockel + Pfosten + geschwungener Ausleger
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.11; bm.bottom_radius = 0.18; bm.height = 0.36; bm.radial_segments = 8
		base.mesh = bm; base.material_override = iron_m; base.position = Vector3(0.0, 0.18, 0.0)
		root.add_child(base)
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.055; pm.bottom_radius = 0.075; pm.height = 2.38; pm.radial_segments = 8
		post.mesh = pm; post.material_override = iron_m; post.position = Vector3(0.0, 1.35, 0.0)
		root.add_child(post)
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new(); am.size = Vector3(0.06, 0.06, 0.48)
		arm.mesh = am; arm.material_override = iron_m; arm.position = Vector3(0.0, 2.48, 0.22)
		root.add_child(arm)
		lantern_offset = Vector3(0.0, 2.22, 0.40)
	elif kind == "wall":
		# Wandlaterne: Mauerplatte + schraeger Eisenarm
		var plate := MeshInstance3D.new()
		var plm := BoxMesh.new(); plm.size = Vector3(0.18, 0.36, 0.05)
		plate.mesh = plm; plate.material_override = iron_m; plate.position = Vector3(0.0, 1.98, 0.025)
		root.add_child(plate)
		var arm_w := MeshInstance3D.new()
		var awm := BoxMesh.new(); awm.size = Vector3(0.05, 0.05, 0.40)
		arm_w.mesh = awm; arm_w.material_override = iron_m; arm_w.position = Vector3(0.0, 2.08, 0.20)
		root.add_child(arm_w)
		lantern_offset = Vector3(0.0, 1.84, 0.36)
	else:
		# Haengelaterne: Kette von oben
		var chain := MeshInstance3D.new()
		var chm := CylinderMesh.new()
		chm.top_radius = 0.018; chm.bottom_radius = 0.018; chm.height = 0.52; chm.radial_segments = 6
		chain.mesh = chm; chain.material_override = iron_m; chain.position = Vector3(0.0, 2.52, 0.0)
		root.add_child(chain)
		lantern_offset = Vector3(0.0, 2.10, 0.0)

	# Laternengehaeuse (Hut, Rahmen, Boden, eigenes Glasmaterial pro Laterne!)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05; cm.bottom_radius = 0.19; cm.height = 0.11; cm.radial_segments = 8
	cap.mesh = cm; cap.material_override = iron_m; cap.position = lantern_offset + Vector3(0.0, 0.18, 0.0)
	root.add_child(cap)
	var foot := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.14; fm.bottom_radius = 0.10; fm.height = 0.06; fm.radial_segments = 8
	foot.mesh = fm; foot.material_override = iron_m; foot.position = lantern_offset + Vector3(0.0, -0.16, 0.0)
	root.add_child(foot)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.roughness = 0.22
	glass_mat.emission_enabled = true
	var glass := MeshInstance3D.new()
	glass.name = "LanternGlass"
	var gm := BoxMesh.new(); gm.size = Vector3(0.18, 0.24, 0.18)
	glass.mesh = gm; glass.material_override = glass_mat; glass.position = lantern_offset
	root.add_child(glass)

	var pl := OmniLight3D.new()
	pl.name = "LanternLight"
	pl.position = lantern_offset
	pl.light_color = light_col
	pl.omni_range = 9.5
	pl.shadow_enabled = false
	pl.distance_fade_enabled = true
	pl.distance_fade_begin = 32.0
	pl.distance_fade_length = 12.0
	root.add_child(pl)

	var world_pos := (root.global_position if root.is_inside_tree() else pos)
	var stand_pos := world_pos + Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Vector3(0.0, 0.0, 0.85)
	var entry := {
		"lantern_id": lantern_id,
		"village_key": village_key,
		"kind": kind,
		"node": root,
		"light": pl,
		"glass_mat": glass_mat,
		"on_color": light_col,
		"on_energy": 2.15,
		"pos": world_pos,
		"stand_pos": stand_pos,
		"is_lit": initial_lit,
	}
	set_lantern_lit(entry, initial_lit)
	village_lanterns.append(entry)
	return entry


func set_lantern_lit(entry: Dictionary, lit: bool) -> void:
	if entry.is_empty():
		return
	entry["is_lit"] = lit
	var pl := entry.get("light") as OmniLight3D
	var gm := entry.get("glass_mat") as StandardMaterial3D
	var on_col: Color = entry.get("on_color", Color(1.0, 0.80, 0.42)) as Color
	if pl != null and is_instance_valid(pl):
		pl.visible = lit
		pl.light_energy = float(entry.get("on_energy", 2.15)) if lit else 0.0
	if gm != null:
		if lit:
			gm.albedo_color = on_col
			gm.emission = on_col
			gm.emission_energy_multiplier = 2.4
		else:
			gm.albedo_color = Color(0.24, 0.28, 0.34)
			gm.emission = Color(0.0, 0.0, 0.0)
			gm.emission_energy_multiplier = 0.0


func get_lanterns_for_village(village_key: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for le in village_lanterns:
		if village_key == "" or str(le.get("village_key", "")) == village_key:
			out.append(le)
	return out


## Marktstaende mit einzelnen 3D-Waren (Tag) und Lagerkiste/Ladenklappe (Abend/Nacht)
var market_stalls: Array[Dictionary] = []


func populate_market_stall_goods(
	parent: Node3D,
	stall_id: String,
	stall_pos: Vector3,
	yaw_deg: float,
	village_key: String = ""
) -> Dictionary:
	var root := Node3D.new()
	root.name = "MarketGoodsRoot_%s" % stall_id
	root.position = stall_pos
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	var goods_root := Node3D.new()
	goods_root.name = "Goods"
	root.add_child(goods_root)

	var items: Array[Node3D] = []
	var make_mat := func(col: Color, rough: float = 0.72) -> StandardMaterial3D:
		var mkey := "mkt_%s_%.2f" % [col.to_html(false), rough]
		if _pbr_cache.has(mkey):
			return _pbr_cache[mkey] as StandardMaterial3D
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		_pbr_cache[mkey] = m
		return m

	# 1) Brotlaibe
	for bi in 2:
		var bread := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.24, 0.12, 0.16)
		bread.mesh = bm; bread.material_override = make_mat.call(Color(0.72, 0.50, 0.26), 0.85)
		bread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bread.position = Vector3(-0.72 + float(bi) * 0.28, 0.98, 0.22)
		goods_root.add_child(bread); items.append(bread)
	# 2) Apfel-Kiste mit einzelnen Aepfeln
	var crate := Node3D.new()
	crate.position = Vector3(-0.08, 0.92, 0.22)
	var cbox := MeshInstance3D.new()
	var cbm := BoxMesh.new(); cbm.size = Vector3(0.42, 0.14, 0.30)
	cbox.mesh = cbm; cbox.material_override = make_mat.call(Color(0.44, 0.30, 0.18), 0.88)
	cbox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cbox.position = Vector3(0.0, 0.07, 0.0)
	crate.add_child(cbox)
	for ai in 3:
		var ap := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.055; sm.height = 0.11; sm.radial_segments = 8; sm.rings = 5
		ap.mesh = sm; ap.material_override = make_mat.call(Color(0.78, 0.20, 0.16), 0.48)
		ap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ap.position = Vector3(-0.11 + float(ai) * 0.11, 0.15, 0.0)
		crate.add_child(ap)
	goods_root.add_child(crate); items.append(crate)
	# 3) Wasserkruege
	for ji in 2:
		var jug := MeshInstance3D.new()
		var jm := CylinderMesh.new(); jm.top_radius = 0.055; jm.bottom_radius = 0.085; jm.height = 0.24; jm.radial_segments = 8
		jug.mesh = jm; jug.material_override = make_mat.call(Color(0.62, 0.42, 0.30), 0.65)
		jug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jug.position = Vector3(0.42 + float(ji) * 0.22, 1.04, 0.20)
		goods_root.add_child(jug); items.append(jug)
	# 4) Stoffrolle (Umbrakar-Blau)
	var roll := MeshInstance3D.new()
	var rm := CylinderMesh.new(); rm.top_radius = 0.07; rm.bottom_radius = 0.07; rm.height = 0.42; rm.radial_segments = 10
	roll.mesh = rm; roll.material_override = make_mat.call(Color(0.114, 0.388, 0.722), 0.86)
	roll.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roll.position = Vector3(0.86, 1.00, 0.22)
	roll.rotation_degrees.z = 90.0
	goods_root.add_child(roll); items.append(roll)
	# 5) Holzladen / Nachtabdeckung (vor dem Tresen wenn geschlossen)
	var shutter := MeshInstance3D.new()
	shutter.name = "NightShutter"
	var shm := BoxMesh.new(); shm.size = Vector3(2.25, 0.92, 0.08)
	shutter.mesh = shm; shutter.material_override = make_mat.call(Color(0.28, 0.19, 0.12), 0.90)
	shutter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shutter.position = Vector3(0.0, 1.38, 0.56)
	shutter.visible = false
	root.add_child(shutter)

	var b := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	var entry := {
		"stall_id": stall_id,
		"village_key": village_key,
		"root": root,
		"goods_root": goods_root,
		"goods_items": items,
		"shutter": shutter,
		"counter_pos": stall_pos + b * Vector3(0.0, 0.0, -0.75),
		"storage_pos": stall_pos + b * Vector3(-1.85, 0.0, -1.65),
		"is_open": true,
		"visible_count": items.size(),
	}
	market_stalls.append(entry)
	return entry


func get_market_stalls_for_village(village_key: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for st in market_stalls:
		if village_key == "" or str(st.get("village_key", "")) == village_key:
			out.append(st)
	return out


func set_market_stall_open(entry: Dictionary, is_open: bool, visible_count: int = -1) -> void:
	if entry.is_empty():
		return
	var items: Array = entry.get("goods_items", []) as Array
	var show_n := visible_count if visible_count >= 0 else (items.size() if is_open else 0)
	show_n = clampi(show_n, 0, items.size())
	for i in items.size():
		var n := items[i] as Node3D
		if n != null and is_instance_valid(n):
			n.visible = (i < show_n)
	var sh := entry.get("shutter") as Node3D
	if sh != null and is_instance_valid(sh):
		sh.visible = (not is_open) and (show_n == 0)
	entry["is_open"] = is_open
	entry["visible_count"] = show_n


func _ensure_shared_mats() -> void:
	if _bunker_mat == null:
		_bunker_mat = _make_pbr_mat(
			"bunker_concrete",
			"res://assets/models/buildings/haus_kirche_zwei_boegen_temple_stone_umbrakar_diff.jpg",
			"res://assets/models/buildings/haus_kirche_zwei_boegen_temple_stone_umbrakar_nor.jpg",
			"res://assets/models/buildings/haus_kirche_zwei_boegen_temple_stone_umbrakar_rough.png",
			Color(0.54, 0.58, 0.62), 0.90, 0.04, 0.36
		)
	if _bunker_floor_mat == null:
		_bunker_floor_mat = _make_pbr_mat(
			"bunker_floor_basalt",
			"res://assets/models/structures/iglu_begehbar_rock_basalt_diff.jpg",
			"res://assets/models/structures/iglu_begehbar_rock_basalt_nor.jpg",
			"res://assets/models/structures/iglu_begehbar_rock_basalt_rough.png",
			Color(0.70, 0.74, 0.78), 0.74, 0.14, 0.42
		)
	if _bunker_metal_mat == null:
		_bunker_metal_mat = _make_pbr_mat(
			"bunker_vault_steel",
			"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_diff.jpg",
			"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_nor.jpg",
			"res://assets/models/structures/tresor_tuer_rahmen_iron_vault_steel_rough.png",
			Color(0.78, 0.82, 0.86), 0.44, 0.78, 0.65
		)
	if _bunker_rust_mat == null:
		_bunker_rust_mat = _make_pbr_mat(
			"bunker_iron_rust",
			"res://assets/models/structures/schiene_gerade_iron_rail_rust_diff.jpg",
			"res://assets/models/structures/schiene_gerade_iron_rail_rust_nor.jpg",
			"res://assets/models/structures/schiene_gerade_iron_rail_rust_rough.png",
			Color(0.78, 0.70, 0.66), 0.62, 0.64, 0.85
		)
	if _bunker_brass_mat == null:
		_bunker_brass_mat = _make_pbr_mat(
			"bunker_temple_brass",
			"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_diff.jpg",
			"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_nor.jpg",
			"res://assets/models/structures/tresor_tuer_rahmen_temple_brass_rough.png",
			Color(0.95, 0.84, 0.56), 0.36, 0.84, 1.15
		)
	if _bunker_crate_mat == null:
		_bunker_crate_mat = _make_pbr_mat(
			"bunker_crate_wood",
			"res://assets/models/buildings/haus_schmied_wood_planks_floor_diff.jpg",
			"res://assets/models/buildings/haus_schmied_wood_planks_floor_nor.jpg",
			"res://assets/models/buildings/haus_schmied_wood_planks_floor_rough.png",
			Color(0.84, 0.74, 0.60), 0.90, 0.0, 0.95
		)
	if _bunker_glass_mat == null:
		_bunker_glass_mat = _make_pbr_mat(
			"bunker_warm_glass",
			"res://assets/models/structures/schacht_eingang_window_warm_glass_diff.jpg",
			"res://assets/models/structures/schacht_eingang_window_warm_glass_nor.jpg",
			"res://assets/models/structures/schacht_eingang_window_warm_glass_rough.png",
			Color(1.0, 0.84, 0.58), 0.24, 0.0, 1.0,
			"res://assets/models/structures/schacht_eingang_window_warm_glass_emis.jpg",
			1.25
		)


func _is_far_from_villages(wx: float, wz: float, min_sep: float) -> bool:
	var p := Vector2(wx, wz)
	for vp in village_centers:
		if p.distance_to(vp) < min_sep:
			return false
	return true


func _find_flat_spot(generator: TerrainGenerator, origin: Vector3, min_r: float, max_r: float, step_m: float, fp_x: float, fp_z: float, min_village_sep: float = 0.0, require_biome: int = -1) -> Dictionary:
	var best_site := {"pos": origin + Vector3(min_r, 0.0, 0.0), "base_y": origin.y, "slope_diff": 999.0, "valid": false}
	var r := min_r
	while r <= max_r:
		for i in 24:
			var ang := float(i) * (TAU / 24.0)
			var wx := origin.x + cos(ang) * r
			var wz := origin.z + sin(ang) * r
			if min_village_sep > 0.0 and not _is_far_from_villages(wx, wz, min_village_sep):
				continue
			var sh_e := generator.get_surface_shaft_pos()
			var bk_e := generator.get_surface_bunker_entry_pos()
			var hl_e := generator.get_hollow_entrance_pos()
			var p2_e := Vector2(wx, wz)
			if (sh_e != Vector3.ZERO and p2_e.distance_to(Vector2(sh_e.x, sh_e.z)) < 62.0) or (bk_e != Vector3.ZERO and p2_e.distance_to(Vector2(bk_e.x, bk_e.z)) < 62.0) or (hl_e != Vector3.ZERO and p2_e.distance_to(Vector2(hl_e.x, hl_e.z)) < 48.0):
				continue
			if require_biome >= 0:
				var col := generator.get_column_info(int(floor(wx)), int(floor(wz)))
				if int(col["biome"]) != require_biome:
					continue
			var site := StructureCatalog.evaluate_site_placement(wx, wz, fp_x, fp_z, generator, 2.2)
			if float(site["min_y"]) >= float(TerrainGenerator.SEA_LEVEL) + 1.5 and float(site["slope_diff"]) < float(best_site["slope_diff"]):
				best_site = {
					"pos": Vector3(wx, float(site["base_y"]), wz),
					"base_y": float(site["base_y"]),
					"slope_diff": float(site["slope_diff"]),
					"valid": bool(site["valid"]),
				}
				if bool(site["valid"]) and float(site["slope_diff"]) <= 1.2:
					return best_site
		r += step_m
	return best_site


func _sample_dense_max_y(generator: TerrainGenerator, cx: float, cz: float, rx: float, rz: float, step: float = 2.0) -> float:
	var max_v_y := -9999.0
	var gx := -rx
	while gx <= rx:
		var gz := -rz
		while gz <= rz:
			var sy := float(generator.get_column_info(int(floor(cx + gx)), int(floor(cz + gz)))["surface_y"])
			max_v_y = maxf(max_v_y, sy)
			gz += step
		gx += step
	return max_v_y


func _add_foundation_plinth(parent: Node3D, wx: float, base_y: float, wz: float, size_x: float, size_z: float, depth: float, yaw_deg: float, mat: Material, node_name: String = "Foundation") -> void:
	var plinth := MeshInstance3D.new()
	plinth.name = node_name
	var bm := BoxMesh.new()
	bm.size = Vector3(size_x, depth, size_z)
	plinth.mesh = bm
	plinth.material_override = mat
	plinth.position = Vector3(wx, base_y - depth * 0.5 + 0.06, wz)
	plinth.rotation_degrees.y = yaw_deg
	_add_box_collider(plinth, bm.size)
	parent.add_child(plinth)


func _get_building_footprint_size(id: String) -> Vector3:
	match id:
		"bauernhof_scheune": return Vector3(10.0, 5.2, 7.2)
		"wuestentempel": return Vector3(7.2, 4.8, 7.2)
		"wuesten_karawanserei": return Vector3(5.2, 4.5, 5.2)
		"windmuehle": return Vector3(3.6, 8.2, 3.6)
		"blockhaus_wald": return Vector3(5.2, 5.0, 5.2)
		"wachturm": return Vector3(6.2, 14.2, 6.2)
		"metzger": return Vector3(5.2, 5.0, 5.2)
		"fachwerk_haus": return Vector3(5.2, 5.0, 5.2)
	var info := StructureCatalog.get_info(id)
	var sc := float(info.get("scale", 1.0))
	return info.get("size", Vector3(6.0, 4.0, 6.0)) * sc


func _place_grounded_building(parent: Node3D, id: String, wx: float, wz: float, yaw_deg: float, base_y: float, plinth_depth: float, plinth_mat: Material, style: Dictionary = {}) -> Node3D:
	var sz := _get_building_footprint_size(id)
	var is_modular := ModularBuildingSystem.BUILDING_ALLOWED_BIOMES.has(id)
	var node: Node3D = null
	if is_modular:
		node = ModularBuildingSystem.build_modular_building(id, true, style)
	else:
		node = StructureCatalog.instantiate_structure(id, true, style)
	if node == null:
		return null
	node.position = Vector3(wx, base_y, wz)
	node.rotation_degrees.y = yaw_deg
	if not is_modular and not style.is_empty():
		VillageBiomeStyles.apply_tint_recursive(node, style)
	parent.add_child(node)
	var door_v: Variant = node.get_meta("building_door") if node.has_meta("building_door") else null
	if door_v is BuildingDoor:
		building_doors.append(door_v as BuildingDoor)
	var back_door_v: Variant = node.get_meta("back_building_door") if node.has_meta("back_building_door") else null
	if back_door_v is BuildingDoor:
		building_doors.append(back_door_v as BuildingDoor)
	var b_xform := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), Vector3(wx, base_y, wz))
	var b_scale := node.scale
	if node.has_meta("seat_slots"):
		for ss_v in (node.get_meta("seat_slots") as Array):
			if ss_v is Dictionary:
				var ss_d: Dictionary = ss_v
				var sl_pos := (ss_d.get("local_pos", Vector3.ZERO) as Vector3) * b_scale
				interactive_seats.append({
					"seat_id": "%s_%d" % [id, interactive_seats.size()],
					"pos": b_xform * sl_pos,
					"yaw_deg": yaw_deg + float(ss_d.get("yaw_deg", 0.0)),
					"label": str(ss_d.get("label", "Sitzbank")),
					"building_id": id,
					"seat_type": str(ss_d.get("seat_type", "bench")),
					"occupied_by": "",
				})
	if node.has_meta("bed_slots_local"):
		for bs_v in (node.get_meta("bed_slots_local") as Array):
			if bs_v is Dictionary:
				var bs_d: Dictionary = bs_v
				var bl_pos := (bs_d.get("pos", Vector3.ZERO) as Vector3) * b_scale
				interactive_beds.append({
					"pos": b_xform * bl_pos,
					"yaw_deg": yaw_deg + float(bs_d.get("yaw_deg", 0.0)),
					"label": str(bs_d.get("label", "Holzbett")),
					"building_id": id,
				})
	node.set_meta("building_id", id)
	if node.has_meta("cabinet_slots"):
		var cab_idx := 0
		for cs_v in (node.get_meta("cabinet_slots") as Array):
			if cs_v is Dictionary:
				var cs_d: Dictionary = cs_v
				var cl_pos := (cs_d.get("local_pos", Vector3.ZERO) as Vector3) * b_scale
				var cab_loot: Array = []
				if id == "metzger":
					cab_loot = [
						{"id": "rohes_fleisch", "count": 3, "label": "3× Rohes Fleisch"},
						{"id": "gebratenes_fleisch", "count": 2, "label": "2× Gebratenes Fleisch"},
						{"id": "wasser", "count": 2, "label": "2× Quellwasser"},
						{"id": "heiltrank", "count": 1, "label": "1× Heiltrank"},
						{"id": "holzbretter", "count": 2, "label": "2× Holzbretter"},
					]
				elif id == "haus_schmied":
					cab_loot = [
						{"id": "eisen", "count": 4, "label": "4× Eisen"},
						{"id": "kohle", "count": 4, "label": "4× Kohle"},
						{"id": "kupfer", "count": 3, "label": "3× Kupfer"},
						{"id": "holzbretter", "count": 3, "label": "3× Holzbretter"},
						{"id": "heiltrank", "count": 1, "label": "1× Heiltrank"},
					]
				elif id == "haus_zauberer":
					cab_loot = [
						{"id": "heiltrank", "count": 2, "label": "2× Heiltrank"},
						{"id": "wasser", "count": 2, "label": "2× Quellwasser"},
						{"id": "kristall", "count": 2, "label": "2× Kristall"},
						{"id": "heilkraeuter", "count": 3, "label": "3× Heilkräuter"},
						{"id": "brot", "count": 2, "label": "2× Brot"},
					]
				elif cab_idx % 2 == 1:
					cab_loot = [
						{"id": "heiltrank", "count": 2, "label": "2× Heiltrank"},
						{"id": "eisen", "count": 4, "label": "4× Eisen"},
						{"id": "wasser", "count": 2, "label": "2× Quellwasser"},
						{"id": "brot", "count": 2, "label": "2× Brot"},
						{"id": "kleidung_umhang_kurz", "count": 1, "label": "1× Umhang"},
					]
				else:
					cab_loot = [
						{"id": "brot", "count": 2, "label": "2× Brot"},
						{"id": "eisen", "count": 4, "label": "4× Eisen"},
						{"id": "holzbretter", "count": 4, "label": "4× Holzbretter"},
						{"id": "heiltrank", "count": 1, "label": "1× Heiltrank"},
						{"id": "wasser", "count": 2, "label": "2× Quellwasser"},
					]
				var cab_slots: Array = []
				for s_i in 9:
					if s_i < cab_loot.size():
						var item_d: Dictionary = cab_loot[s_i]
						cab_slots.append({"id": str(item_d["id"]), "count": int(item_d["count"])})
					else:
						cab_slots.append({})
				var cid := "schrank_%s_%d" % [id, village_loot_chests.size()]
				var cab_node := cs_d.get("cabinet_node", null) as Node3D
				var cab_col := cs_d.get("collider", null) as StaticBody3D
				var cab_entry := {
					"container_id": cid,
					"pos": b_xform * cl_pos,
					"label": str(cs_d.get("label", "Holzschrank")),
					"type": "schrank",
					"container_type": "schrank",
					"is_cabinet": true,
					"opened": false,
					"is_open": false,
					"door_angle_deg": 0.0,
					"target_door_angle_deg": 0.0,
					"slot_count": 9,
					"columns": 3,
					"rows": 3,
					"slots": cab_slots,
					"loot": cab_loot,
					"building_id": id,
					"cabinet_node": cab_node,
					"left_door_pivot": cs_d.get("left_door_pivot", null),
					"right_door_pivot": cs_d.get("right_door_pivot", null),
					"contents_root": cs_d.get("contents_root", null),
					"collider": cab_col,
					"width": float(cs_d.get("width", 1.15)),
					"height": float(cs_d.get("height", 1.70)),
					"depth": float(cs_d.get("depth", 0.48)),
				}
				if cab_col != null and is_instance_valid(cab_col):
					cab_col.set_meta("interactable_container", true)
					cab_col.set_meta("is_cabinet", true)
					cab_col.set_meta("container_entry", cab_entry)
				village_loot_chests.append(cab_entry)
				sync_cabinet_visuals(cab_entry)
				cab_idx += 1
	if plinth_depth > 0.0 and plinth_mat != null:
		_add_foundation_plinth(parent, wx, base_y, wz, sz.x * 0.94, sz.z * 0.94, plinth_depth, yaw_deg, plinth_mat, "Fundament_" + id)
	StructureCatalog.register_clear_zone(wx, wz, maxf(sz.x, sz.z) * 0.65 + 1.8)
	# Step 5: Konservative Gebaeude-AABB in Weltkoordinaten fuer Vogel-/Papagei-Ausweichung registrieren
	var yr_ab := deg_to_rad(yaw_deg)
	var ca_ab := absf(cos(yr_ab))
	var sa_ab := absf(sin(yr_ab))
	var ext_x := (sz.x * 0.5) * ca_ab + (sz.z * 0.5) * sa_ab + 0.65
	var ext_z := (sz.x * 0.5) * sa_ab + (sz.z * 0.5) * ca_ab + 0.65
	var ext_y := maxf(sz.y, 4.2) + 0.95
	village_building_aabbs.append(AABB(Vector3(wx - ext_x, base_y - 0.5, wz - ext_z), Vector3(ext_x * 2.0, ext_y + 0.5, ext_z * 2.0)))
	return node


func _eval_oriented_footprint(generator: TerrainGenerator, wx: float, wz: float, half_x: float, half_z: float, yaw_deg: float, center_y: float = NAN) -> Dictionary:
	var yr := deg_to_rad(yaw_deg)
	var cy := cos(yr)
	var sy := sin(yr)
	var c_y := float(generator.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y_f"]) if is_nan(center_y) else center_y
	var min_y := c_y
	var max_y := c_y
	var sum_y := c_y
	for lz_s in [-1.0, 1.0]:
		var lz: float = lz_s * half_z
		for lx_s in [-1.0, 1.0]:
			var lx: float = lx_s * half_x
			var px := wx + lx * cy + lz * sy
			var pz := wz - lx * sy + lz * cy
			var h := float(generator.get_column_info(int(floor(px)), int(floor(pz)))["surface_y_f"])
			min_y = minf(min_y, h)
			max_y = maxf(max_y, h)
			sum_y += h
	return {
		"min_y": min_y,
		"max_y": max_y,
		"avg_y": sum_y * 0.2,
		"slope_diff": max_y - min_y,
	}


func _pick_best_apron_yaw(generator: TerrainGenerator, wx: float, wz: float, base_y: float, yaw_to_vc: float, sz_z: float) -> float:
	var chosen_yaw := yaw_to_vc
	var best_apron_diff := 999.0
	for y_off in [0.0, 90.0, -90.0, 180.0]:
		var try_yaw: float = yaw_to_vc + float(y_off)
		var tr := deg_to_rad(try_yaw)
		var ax := wx + sin(tr) * (sz_z * 0.5 + 3.2)
		var az := wz + cos(tr) * (sz_z * 0.5 + 3.2)
		var ah := float(generator.get_column_info(int(floor(ax)), int(floor(az)))["surface_y_f"])
		if ah < float(TerrainGenerator.SEA_LEVEL) + 1.0:
			continue
		var ad := absf(ah - base_y)
		if y_off == 0.0 and ad <= 1.1:
			return try_yaw
		if ad < best_apron_diff:
			best_apron_diff = ad
			chosen_yaw = try_yaw
	return chosen_yaw


func _find_flat_building_site(
	generator: TerrainGenerator,
	vc: Vector3,
	b_id: String,
	placed_sites: Array[Dictionary],
	biome_id: int,
	seed_salt: int,
	preferred_min_r: float = 11.5,
	preferred_max_r: float = 56.0,
	preferred_target_r: float = 18.0,
	sep_pad: float = 5.8,
	keep_face_center: bool = false
) -> Dictionary:
	var sz := _get_building_footprint_size(b_id)
	var r_this := maxf(sz.x, sz.z) * 0.5
	var fp_hx := sz.x * 0.5 + 1.0
	var fp_hz := sz.z * 0.5 + 1.0
	var base_ang := float(posmod(WorldSeed.hash_2d(int(floor(vc.x)), int(floor(vc.z)), generator.world_seed.master_hash ^ seed_salt), 360)) * (PI / 180.0)
	var sea_min := float(TerrainGenerator.SEA_LEVEL) + 2.2

	var best := {
		"found": false,
		"wx": vc.x + cos(base_ang) * preferred_target_r,
		"wz": vc.z + sin(base_ang) * preferred_target_r,
		"base_y": vc.y,
		"yaw_deg": rad_to_deg(atan2(-cos(base_ang), -sin(base_ang))),
		"slope_diff": 999.0,
		"score": 999999.0,
		"r": r_this,
		"sz": sz,
	}

	for pass_idx in 3:
		var max_r := preferred_max_r if pass_idx == 0 else (maxf(preferred_max_r + 24.0, 72.0) if pass_idx == 1 else 136.0)
		var step_r := 3.0 if (pass_idx == 0 and preferred_max_r <= 20.0) else 5.0
		var max_slope := 1.15 if pass_idx == 0 else (2.00 if pass_idx == 1 else 4.20)
		var require_same_biome := (pass_idx == 0)
		var min_y_req := sea_min if pass_idx < 2 else (float(TerrainGenerator.SEA_LEVEL) + 1.1)
		var r := preferred_min_r if pass_idx == 0 else 11.5
		while r <= max_r:
			for i in 16:
				var ang := base_ang + float(i) * (TAU / 16.0)
				var wx := vc.x + cos(ang) * r
				var wz := vc.z + sin(ang) * r
				if _avoid_spawn_pos != Vector3.INF:
					var sp_d := Vector2(wx - _avoid_spawn_pos.x, wz - _avoid_spawn_pos.z).length()
					if sp_d < r_this + 8.0:
						continue
				var sep_ok := true
				for ps in placed_sites:
					var d_p := Vector2(wx - float(ps["wx"]), wz - float(ps["wz"])).length()
					var extra_pad := 1.8 if (bool(ps.get("is_well", false)) and b_id == "haus_marktstand") else sep_pad
					if d_p < r_this + float(ps["r"]) + extra_pad:
						sep_ok = false
						break
				if not sep_ok:
					continue
				var col := generator.get_column_info(int(floor(wx)), int(floor(wz)))
				var c_bid := int(col["biome"])
				var c_y := float(col["surface_y_f"])
				if c_bid == TerrainGenerator.BIOME_OCEAN or c_y < min_y_req:
					continue
				var same_biome := (c_bid == biome_id)
				if require_same_biome and not same_biome:
					continue
				var yaw_to_vc := rad_to_deg(atan2(vc.x - wx, vc.z - wz))
				var ev := _eval_oriented_footprint(generator, wx, wz, fp_hx, fp_hz, yaw_to_vc, c_y)
				var slope := float(ev["slope_diff"])
				if float(ev["min_y"]) < min_y_req or slope > max_slope:
					continue
				var ev_outer := _eval_oriented_footprint(generator, wx, wz, fp_hx + 2.0, fp_hz + 2.0, yaw_to_vc, c_y)
				var min_y := minf(float(ev["min_y"]), float(ev_outer["min_y"]))
				var outer_slope := float(ev_outer["slope_diff"])
				if min_y < min_y_req or outer_slope > max_slope + 1.4:
					continue
				var score := slope * 14.0 + outer_slope * 5.0 + absf(r - preferred_target_r) * 0.85 + (0.0 if same_biome else 6.0)
				if score < float(best["score"]):
					var base_y := float(ev["avg_y"]) - 0.04
					best = {
						"found": true,
						"wx": wx,
						"wz": wz,
						"base_y": base_y,
						"yaw_deg": yaw_to_vc,
						"slope_diff": slope,
						"score": score,
						"r": r_this,
						"sz": sz,
					}
					if pass_idx == 0 and same_biome and slope <= 0.72 and r <= preferred_target_r + 3.5:
						if not keep_face_center:
							best["yaw_deg"] = _pick_best_apron_yaw(generator, wx, wz, base_y, yaw_to_vc, sz.z)
						return best
					if pass_idx == 1 and slope <= 1.35:
						if not keep_face_center:
							best["yaw_deg"] = _pick_best_apron_yaw(generator, wx, wz, base_y, yaw_to_vc, sz.z)
						return best
					if pass_idx == 2 and slope <= 2.4:
						if not keep_face_center:
							best["yaw_deg"] = _pick_best_apron_yaw(generator, wx, wz, base_y, yaw_to_vc, sz.z)
						return best
			r += step_r
		if bool(best["found"]):
			if not keep_face_center:
				best["yaw_deg"] = _pick_best_apron_yaw(generator, float(best["wx"]), float(best["wz"]), float(best["base_y"]), float(best["yaw_deg"]), sz.z)
			return best
	best["base_y"] = float(generator.get_column_info(int(floor(float(best["wx"]))), int(floor(float(best["wz"]))))["surface_y_f"]) - 0.04
	return best


func _load_prop_scene(res_path: String) -> PackedScene:
	if _prop_scene_cache.has(res_path):
		return _prop_scene_cache[res_path] as PackedScene
	if not ResourceLoader.exists(res_path):
		return null
	var sc := ResourceLoader.load(res_path) as PackedScene
	if sc != null:
		_prop_scene_cache[res_path] = sc
	return sc


func _place_prop_glb(parent: Node3D, res_path: String, node_name: String, pos: Vector3, yaw_deg: float, style: Dictionary = {}, scale_f: float = 1.0, register_clear_r: float = 0.0) -> Node3D:
	var sc := _load_prop_scene(res_path)
	if sc == null:
		return null
	var inst := sc.instantiate() as Node3D
	if inst == null:
		return null
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	inst.scale = Vector3.ONE * scale_f
	if not style.is_empty():
		VillageBiomeStyles.apply_tint_recursive(inst, style)
	HollowMaterials.harden_node_materials(inst, true)
	parent.add_child(inst)
	if register_clear_r > 0.0:
		StructureCatalog.register_clear_zone(pos.x, pos.z, register_clear_r)
	return inst


func _place_bench_with_seat(
	parent: Node3D,
	node_name: String,
	pos: Vector3,
	yaw_deg: float,
	style: Dictionary,
	seat_label: String = "Dorfbank",
	village_key: String = ""
) -> Node3D:
	var inst := _place_prop_glb(parent, "res://assets/models/props/dorf_bank.glb", node_name, pos, yaw_deg, style, 1.0, 1.2)
	if inst == null:
		return null
	# Solider Kollisionskoerper (v0.56.0: Spieler & Tiere koennen nicht mehr durch die Bank laufen!)
	var sb := StaticBody3D.new()
	sb.name = "BenchCollider"
	sb.collision_layer = 1
	sb.set_meta("village_structure", true)
	sb.set_meta("structure_label", seat_label)
	var cs_seat := CollisionShape3D.new()
	var bs_seat := BoxShape3D.new()
	bs_seat.size = Vector3(1.92, 0.50, 0.52)
	cs_seat.shape = bs_seat
	cs_seat.position = Vector3(0.0, 0.25, -0.02)
	sb.add_child(cs_seat)
	var cs_back := CollisionShape3D.new()
	var bs_back := BoxShape3D.new()
	bs_back.size = Vector3(1.92, 0.44, 0.16)
	cs_back.shape = bs_back
	cs_back.position = Vector3(0.0, 0.72, -0.26)
	sb.add_child(cs_back)
	inst.add_child(sb)
	# dorf_bank.glb hat die Rueckenlehne bei -Z -> sitzender Spieler/NPC blickt nach +Z lokal (yaw_deg + 180)
	var seat_xform := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), pos)
	var bgroup := "%s::%s" % [village_key, node_name]
	var bench_seats: Array[Dictionary] = []
	for si in 2:
		var sx := -0.44 if si == 0 else 0.44
		var s_entry := {
			"seat_id": "%s_seat_%d_%d" % [node_name, si, interactive_seats.size()],
			"pos": seat_xform * Vector3(sx, 0.48, 0.08),
			"yaw_deg": yaw_deg + 180.0,
			"label": seat_label,
			"building_id": "dorf_bank",
			"seat_type": "bench",
			"village_key": village_key,
			"bench_group": bgroup,
			"occupied_by": "",
		}
		interactive_seats.append(s_entry)
		bench_seats.append(s_entry)
	# Step 5: Dorfbank-Fokus priorisiert direkt [E] Hinsetzen statt "Geschuetzt (Gebaeude)"!
	sb.set_meta("interactable_seat", true)
	sb.set_meta("seat_label", seat_label)
	sb.set_meta("seat_entries", bench_seats)
	register_village_obstacle(village_key, pos, 1.05, "bench", 0.98, 0.36, yaw_deg)
	return inst


func _build_farmhouse_pen(
	parent: Node3D,
	generator: TerrainGenerator,
	wx: float,
	wz: float,
	base_y: float,
	yaw_deg: float,
	style: Dictionary,
	village_key: String,
	biome_id: int,
	pen_idx: int
) -> Dictionary:
	# Umzaeuntes Hinterhof-Gehege direkt hinter haus_bauer (Anschluss an hintere Gehegetuer z=-2.38)
	var b_xform := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), Vector3(wx, base_y, wz))
	var pen_center_local := Vector3(0.0, 0.0, -6.2)
	var pen_center_w := b_xform * pen_center_local
	generator.register_terrain_pad(pen_center_w.x, pen_center_w.z, 4.3, 4.1, yaw_deg, base_y, 6.0, 2.5, false)
	StructureCatalog.register_clear_zone(pen_center_w.x, pen_center_w.z, 5.4)

	var pen_root := Node3D.new()
	pen_root.name = "BauernhausGehege_%d" % pen_idx
	pen_root.position = Vector3(wx, base_y, wz)
	pen_root.rotation_degrees.y = yaw_deg
	parent.add_child(pen_root)

	# Holz-Zaun-Segmente mit solider Kollision (mod_zaun_holz: 2.0 m breit, 1.1 m hoch)
	# Links (x = -3.6), Rechts (x = +3.6), Hinten (z = -9.8 mit Torluecke bei x = +1.0)
	var fence_placements := [
		{"pos": Vector3(-3.6, 0.0, -3.55), "yaw": 90.0},
		{"pos": Vector3(-3.6, 0.0, -5.55), "yaw": 90.0},
		{"pos": Vector3(-3.6, 0.0, -7.55), "yaw": 90.0},
		{"pos": Vector3(-3.6, 0.0, -8.90), "yaw": 90.0},
		{"pos": Vector3(3.6, 0.0, -3.55), "yaw": 90.0},
		{"pos": Vector3(3.6, 0.0, -5.55), "yaw": 90.0},
		{"pos": Vector3(3.6, 0.0, -7.55), "yaw": 90.0},
		{"pos": Vector3(3.6, 0.0, -8.90), "yaw": 90.0},
		{"pos": Vector3(-2.6, 0.0, -9.80), "yaw": 0.0},
		{"pos": Vector3(-0.6, 0.0, -9.80), "yaw": 0.0},
		{"pos": Vector3(2.6, 0.0, -9.80), "yaw": 0.0},
	]
	for fi in fence_placements.size():
		var fp_d: Dictionary = fence_placements[fi]
		var seg := ModularBuildingSystem.instantiate_module("mod_zaun_holz", true, null, "bauernhof_gehege")
		if seg != null:
			seg.name = "GehegeZaun_%d" % fi
			seg.position = fp_d["pos"] as Vector3
			seg.rotation_degrees.y = float(fp_d["yaw"])
			pen_root.add_child(seg)

	# Stabile Eck- & Torpfosten + interaktives Gartentor (E-Taste)
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = (style.get("hut_wood", Color(0.46, 0.31, 0.19)) as Color).darkened(0.14)
	post_mat.roughness = 0.88
	for px in [-3.6, 3.6, 0.34, 1.66]:
		var pz := -9.80
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.18, 1.32, 0.18)
		post.mesh = pm
		post.material_override = post_mat
		post.position = Vector3(float(px), 0.66, pz)
		pen_root.add_child(post)

	var gate := BuildingDoor.new()
	gate.name = "GehegeGartentor"
	gate.setup("Gartentor", 1.28, 1.14, false, 96.0, style)
	gate.position = Vector3(1.0, 0.02, -9.80)
	pen_root.add_child(gate)
	building_doors.append(gate)

	# Wassertraenke + Heuballen im Gehege (fuer liebe Nutztiere!)
	var trough := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.35, 0.42, 0.58)
	trough.mesh = tm
	trough.material_override = post_mat
	trough.position = Vector3(-2.35, 0.21, -7.8)
	pen_root.add_child(trough)
	var twater := MeshInstance3D.new()
	var twm := BoxMesh.new()
	twm.size = Vector3(1.18, 0.05, 0.44)
	var tw_mat := StandardMaterial3D.new()
	tw_mat.albedo_color = Color(0.18, 0.52, 0.72, 0.88)
	tw_mat.roughness = 0.12
	tw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	twater.mesh = twm
	twater.material_override = tw_mat
	twater.position = Vector3(-2.35, 0.40, -7.8)
	pen_root.add_child(twater)
	var hay_mat := StandardMaterial3D.new()
	hay_mat.albedo_color = Color(0.76, 0.64, 0.28)
	hay_mat.roughness = 0.96
	for hi in 2:
		var hay := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.92, 0.56, 0.68)
		hay.mesh = hm
		hay.material_override = hay_mat
		hay.position = Vector3(2.25 - float(hi) * 0.42, 0.28 + float(hi) * 0.46, -5.2)
		hay.rotation_degrees.y = 14.0 if hi == 0 else -18.0
		pen_root.add_child(hay)

	var spawn_pts: Array[Vector3] = []
	var local_pts: Array[Vector3] = [
		Vector3(-1.3, 0.0, -5.6),
		Vector3(1.2, 0.0, -5.8),
		Vector3(-0.9, 0.0, -7.6),
		Vector3(1.4, 0.0, -7.4),
	]
	for lp in local_pts:
		var wp: Vector3 = b_xform * lp
		wp.y = base_y + 0.05
		spawn_pts.append(wp)

	var pen_info := {
		"village_key": village_key,
		"biome": biome_id,
		"center": Vector3(pen_center_w.x, base_y, pen_center_w.z),
		"yaw_deg": yaw_deg,
		"half_x": 3.05,
		"half_z": 2.95,
		"base_y": base_y,
		"gate_door": gate,
		"spawn_points": spawn_pts,
	}
	farmhouse_pens.append(pen_info)
	return pen_info


func _place_street_lantern(parent: Node3D, node_name: String, pos: Vector3, yaw_deg: float, style: Dictionary, village_key: String = "") -> Node3D:
	var lan := _place_prop_glb(parent, "res://assets/models/props/dorf_laterne.glb", node_name, pos, yaw_deg, style, 1.0, 1.2)
	if lan == null:
		return null
	var on_col: Color = style.get("light_color", Color(1.0, 0.78, 0.42)) as Color
	var pl := OmniLight3D.new()
	pl.name = "LanternLight"
	pl.position = Vector3(0.0, 2.04, 0.60)
	pl.light_color = on_col
	pl.light_energy = 1.9
	pl.omni_range = 11.5
	pl.shadow_enabled = false
	pl.distance_fade_enabled = true
	pl.distance_fade_begin = 42.0
	pl.distance_fade_length = 12.0
	lan.add_child(pl)
	var stand_pos := pos + Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Vector3(0.0, 0.0, 0.95)
	var initial_lit := is_village_lantern_lit_time(_last_lamp_time_of_day)
	var l_entry := {
		"lantern_id": "%s_%s_%d" % [village_key, node_name, village_lanterns.size()],
		"village_key": village_key,
		"kind": "standing",
		"node": lan,
		"light": pl,
		"glass_mat": null,
		"on_color": on_col,
		"on_energy": 1.9,
		"pos": pos,
		"stand_pos": stand_pos,
		"is_lit": initial_lit,
	}
	set_lantern_lit(l_entry, initial_lit)
	village_lanterns.append(l_entry)
	return lan


func _get_cobble_path_mat(style: Dictionary, suffix: String) -> StandardMaterial3D:
	var use_sand := bool(style.get("use_sandstone", false))
	var sk := str(style.get("key", "default")) + "_" + suffix
	var pc: Color = Color(0.84, 0.66, 0.44) if use_sand else style.get("plaza_color", Color(0.55, 0.52, 0.46)).lerp(Color.WHITE, 0.52)
	var m := _make_pbr_mat(
		("cobble_sand_" if use_sand else "cobble_stone_") + sk,
		"res://assets/models/buildings/haus_schmied_stone_wall_medieval_diff.jpg",
		"res://assets/models/buildings/haus_schmied_stone_wall_medieval_nor.jpg",
		"res://assets/models/buildings/haus_schmied_stone_wall_medieval_rough.png",
		pc, 0.91, 0.0, 1.0
	)
	m.uv1_triplanar = false
	m.uv1_scale = Vector3.ONE
	return m


func _emit_up_tri(st: SurfaceTool, a: Vector3, ua: Vector2, b: Vector3, ub: Vector2, c: Vector3, uc: Vector2) -> void:
	# Godot 4 front-face winding ist im Uhrzeigersinn (CW von +Y aus betrachtet -> Cross-Produkt (b-a)x(c-a) hat y < 0)!
	var n := (b - a).cross(c - a)
	if n.y > 0.0:
		st.set_uv(ua); st.add_vertex(a)
		st.set_uv(uc); st.add_vertex(c)
		st.set_uv(ub); st.add_vertex(b)
	else:
		st.set_uv(ua); st.add_vertex(a)
		st.set_uv(ub); st.add_vertex(b)
		st.set_uv(uc); st.add_vertex(c)


func _build_market_plaza(parent: Node3D, generator: TerrainGenerator, vc: Vector3, radius: float, style: Dictionary) -> MeshInstance3D:
	# Step 5: Strenge Hoehen-Staffelung (+0.115 m) & steile eingebettete Bordstein-Schuerze (-0.14 m)
	# verhindert helle Dreiecks-Luecken & Z-Fighting mit dem Gelaende und anschliessenden Dorfwegen!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 32
	var r_stops := [0.0, 2.2, 4.5, 6.8, radius - 0.24, radius]
	var y_offs := [0.118, 0.116, 0.115, 0.114, 0.112, -0.140]
	var rings: Array = []
	for ri in r_stops.size():
		var rv := float(r_stops[ri])
		var yo := float(y_offs[ri])
		var ring: Array[Vector3] = []
		for si in segs:
			var ang := float(si) * (TAU / float(segs))
			var vx := vc.x + cos(ang) * rv
			var vz := vc.z + sin(ang) * rv
			var gy := generator.get_surface_height_smooth(vx, vz)
			ring.append(Vector3(vx, gy + yo, vz))
		rings.append(ring)

	for ri in r_stops.size() - 1:
		var r0: Array = rings[ri]
		var r1: Array = rings[ri + 1]
		for si in segs:
			var sn := (si + 1) % segs
			var a: Vector3 = r0[si]
			var b: Vector3 = r1[si]
			var c: Vector3 = r1[sn]
			var d: Vector3 = r0[sn]
			if ri == 0:
				_emit_up_tri(st, a, Vector2(a.x * 0.28, a.z * 0.28), b, Vector2(b.x * 0.28, b.z * 0.28), c, Vector2(c.x * 0.28, c.z * 0.28))
			else:
				_emit_up_tri(st, a, Vector2(a.x * 0.28, a.z * 0.28), b, Vector2(b.x * 0.28, b.z * 0.28), c, Vector2(c.x * 0.28, c.z * 0.28))
				_emit_up_tri(st, a, Vector2(a.x * 0.28, a.z * 0.28), c, Vector2(c.x * 0.28, c.z * 0.28), d, Vector2(d.x * 0.28, d.z * 0.28))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Marktplatz_Pflaster"
	mi.mesh = st.commit()
	mi.material_override = _get_cobble_path_mat(style, "plaza")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	StructureCatalog.register_clear_zone(vc.x, vc.z, 10.5)
	return mi


func _build_terrain_path(
	parent: Node3D,
	generator: TerrainGenerator,
	node_name: String,
	p_start: Vector2,
	p_end: Vector2,
	width: float,
	mat: Material,
	elevation_offset: float = 0.088
) -> Dictionary:
	var delta_v := p_end - p_start
	var dist := delta_v.length()
	if dist < 1.2:
		return {"node": null, "length": 0.0, "max_vert_delta": 0.0}
	var fwd := delta_v / dist
	var right := Vector2(-fwd.y, fwd.x)
	# Step 5: Feinere 0.85m-Teilung + gestaffelte Hoehe (radial +0.088m < Platz +0.115m, Spurs +0.070m)
	# + steile eingegrabene Randkanten (-0.13m) eliminieren Sand-/Gras-Dreiecke & Z-Fighting sauber (max_vert_delta <= 0.16m)!
	var steps := maxi(3, int(ceil(dist / 0.85)))
	var lat_fracs := [-0.50, -0.41, 0.0, 0.41, 0.50]
	var y_offs := [-0.130, elevation_offset, elevation_offset + 0.006, elevation_offset, -0.130]
	var rows: Array = []
	var max_v_delta := 0.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in steps + 1:
		var t := float(i) / float(steps)
		var c := p_start.lerp(p_end, t)
		var c_gy := generator.get_surface_height_smooth(c.x, c.y)
		var row: Array[Vector3] = []
		for j in 5:
			var pt := c + right * (width * float(lat_fracs[j]))
			var gy := generator.get_surface_height_smooth(pt.x, pt.y)
			var vy := gy + float(y_offs[j])
			if j >= 1 and j <= 3:
				# Schutz gegen kleine Querneigungs-Kuppen, die das Band lokal schneiden wuerden (max +-0.165 m gedeckelt)
				var safe_floor := c_gy + elevation_offset - 0.025
				vy = clampf(maxf(vy, safe_floor), gy - 0.15, gy + 0.165)
			max_v_delta = maxf(max_v_delta, absf(vy - gy))
			row.append(Vector3(pt.x, vy, pt.y))
		rows.append(row)

	for i in steps:
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		var v0 := float(i) * (dist / float(steps)) * 0.34
		var v1 := float(i + 1) * (dist / float(steps)) * 0.34
		for j in 4:
			var u0 := (float(lat_fracs[j]) + 0.5) * width * 0.36
			var u1 := (float(lat_fracs[j + 1]) + 0.5) * width * 0.36
			var a: Vector3 = r0[j]
			var b: Vector3 = r0[j + 1]
			var c: Vector3 = r1[j + 1]
			var d: Vector3 = r1[j]
			_emit_up_tri(st, a, Vector2(u0, v0), d, Vector2(u0, v1), c, Vector2(u1, v1))
			_emit_up_tri(st, a, Vector2(u0, v0), c, Vector2(u1, v1), b, Vector2(u1, v0))

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

	var cd := 0.0
	while cd <= dist:
		var cp := p_start + fwd * cd
		StructureCatalog.register_clear_zone(cp.x, cp.y, 2.0)
		cd += 2.0
	StructureCatalog.register_clear_zone(p_end.x, p_end.y, 2.0)
	return {"node": mi, "length": dist, "max_vert_delta": max_v_delta}


static func _signpost_german_label_for_building(building_id: String) -> Dictionary:
	match building_id:
		"haus_schmied":
			return {"label": "Schmiede", "icon": "anvil", "priority": 1}
		"metzger":
			return {"label": "Metzger", "icon": "cleaver", "priority": 2}
		"haus_kirche_zwei_boegen":
			return {"label": "Kirche", "icon": "arch", "priority": 3}
		"wuestentempel":
			return {"label": "Tempel", "icon": "arch", "priority": 3}
		"haus_marktstand":
			return {"label": "Markt", "icon": "awning", "priority": 4}
		"wachturm":
			return {"label": "Wachturm", "icon": "tower", "priority": 5}
		"haus_zauberer":
			return {"label": "Magierturm", "icon": "star", "priority": 6}
		"windmuehle":
			return {"label": "Mühle", "icon": "mill", "priority": 7}
		_:
			return {}


func _add_signpost_icon(parent: Node3D, icon_kind: String, pos: Vector3, mat_blue: Material, mat_ice: Material) -> void:
	# Sauberes geometrisches Vektor-/Silhouetten-Icon im blauen Umbrakar-Stil (keine Emojis!)
	var g := Node3D.new()
	g.name = "Icon_" + icon_kind
	g.position = pos
	parent.add_child(g)
	var add_chip := func(nm: String, sz: Vector3, p: Vector3, m: Material, rz: float = 0.0) -> void:
		var mi := MeshInstance3D.new()
		mi.name = nm
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.position = p
		mi.rotation_degrees.z = rz
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)
	# Blauer Grundschild-Hintergrund
	add_chip.call("BadgeBg", Vector3(0.11, 0.11, 0.012), Vector3(0.0, 0.0, 0.0), mat_blue)
	match icon_kind:
		"anvil":
			add_chip.call("Top", Vector3(0.082, 0.024, 0.016), Vector3(0.0, 0.022, 0.004), mat_ice)
			add_chip.call("Waist", Vector3(0.044, 0.026, 0.016), Vector3(0.0, -0.004, 0.004), mat_ice)
			add_chip.call("Foot", Vector3(0.070, 0.020, 0.016), Vector3(0.0, -0.028, 0.004), mat_ice)
		"cleaver":
			add_chip.call("Blade", Vector3(0.062, 0.044, 0.016), Vector3(0.010, 0.012, 0.004), mat_ice, -12.0)
			add_chip.call("Grip", Vector3(0.042, 0.016, 0.016), Vector3(-0.026, -0.020, 0.004), mat_ice, -12.0)
		"arch":
			add_chip.call("PillarL", Vector3(0.018, 0.062, 0.016), Vector3(-0.024, -0.006, 0.004), mat_ice)
			add_chip.call("PillarR", Vector3(0.018, 0.062, 0.016), Vector3(0.024, -0.006, 0.004), mat_ice)
			add_chip.call("ArchTop", Vector3(0.066, 0.018, 0.016), Vector3(0.0, 0.028, 0.004), mat_ice)
		"awning":
			add_chip.call("Roof", Vector3(0.080, 0.026, 0.016), Vector3(0.0, 0.022, 0.004), mat_ice)
			add_chip.call("Counter", Vector3(0.072, 0.022, 0.016), Vector3(0.0, -0.024, 0.004), mat_ice)
		"tower":
			add_chip.call("Body", Vector3(0.046, 0.066, 0.016), Vector3(0.0, -0.006, 0.004), mat_ice)
			add_chip.call("Battlement", Vector3(0.068, 0.018, 0.016), Vector3(0.0, 0.030, 0.004), mat_ice)
		_:
			add_chip.call("DiamondA", Vector3(0.056, 0.056, 0.016), Vector3(0.0, 0.0, 0.004), mat_ice, 45.0)


func _build_village_signpost(
	parent: Node3D,
	pos: Vector3,
	vc: Vector3,
	placed_buildings: Array[Dictionary],
	style: Dictionary,
	village_key: String,
	water_spot: Dictionary = {}
) -> Node3D:
	# Step 5: Echter Dorf-Wegweiser mit sauberen deutschen Beschriftungen, verlaengerten Pfeilschildern
	# und kleinen Umbrakar-Silhouetten-Icons (keine internen IDs / Datennamen!)
	var sp_root := Node3D.new()
	sp_root.name = "DorfWegweiser"
	sp_root.position = pos
	parent.add_child(sp_root)

	var sk := str(style.get("key", "default"))
	var oak_m := _get_oak_timber_mat("signpost_oak_" + sk, Color(0.42, 0.28, 0.16), 0.86)
	var board_m := _get_wood_planks_mat("signpost_board_" + sk, Color(0.56, 0.39, 0.24), 0.84)
	var stone_m := _get_cobble_path_mat(style, "signbase")
	var iron_m := _bunker_rust_mat if _bunker_rust_mat != null else oak_m
	var umb_blue_m := StandardMaterial3D.new()
	umb_blue_m.albedo_color = Color("#1D63B8")
	umb_blue_m.roughness = 0.55
	var umb_ice_m := StandardMaterial3D.new()
	umb_ice_m.albedo_color = Color("#E6F4FF")
	umb_ice_m.roughness = 0.40

	# Steinsockel + massiver Eichenpfosten + Abschlusskappe + blaues Zunftband
	_add_local_box(sp_root, "SignStoneBase", Vector3(0.44, 0.24, 0.44), Vector3(0.0, 0.12, 0.0), stone_m, false, "Dorf-Wegweiser")
	_add_local_box(sp_root, "SignPostOak", Vector3(0.16, 2.68, 0.16), Vector3(0.0, 1.38, 0.0), oak_m, false, "Dorf-Wegweiser")
	_add_local_box(sp_root, "SignPostCollar", Vector3(0.19, 0.08, 0.19), Vector3(0.0, 2.62, 0.0), umb_blue_m, false, "Dorf-Wegweiser")
	_add_local_box(sp_root, "SignPostCap", Vector3(0.22, 0.09, 0.22), Vector3(0.0, 2.74, 0.0), iron_m, false, "Dorf-Wegweiser")

	# Echte Zielorte aus dem Dorf sammeln (keine Duplikate, sortiert nach Prioritaet)
	var targets: Array[Dictionary] = []
	var seen_labels: Dictionary = {}
	for pb in placed_buildings:
		var bid := str(pb.get("id", ""))
		var info := _signpost_german_label_for_building(bid)
		if info.is_empty():
			continue
		var lbl := str(info["label"])
		if seen_labels.has(lbl):
			continue
		seen_labels[lbl] = true
		var bpos: Vector3 = pb.get("pos", vc) as Vector3
		targets.append({
			"label": lbl,
			"icon": str(info["icon"]),
			"priority": int(info["priority"]),
			"target_pos": bpos,
		})
	if bool(water_spot.get("found", false)) and not seen_labels.has("Hafen"):
		seen_labels["Hafen"] = true
		targets.append({
			"label": "Hafen",
			"icon": "anchor",
			"priority": 4,
			"target_pos": water_spot.get("land_pos", vc + Vector3(32.0, 0.0, 0.0)) as Vector3,
		})
	targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["priority"]) < int(b["priority"])
	)
	if targets.is_empty():
		targets.append({"label": "Markt", "icon": "awning", "priority": 1, "target_pos": vc})

	var board_count := mini(4, targets.size())
	var board_labels: Array[String] = []
	for bi in board_count:
		var td: Dictionary = targets[bi]
		var lbl := str(td["label"])
		var icon_k := str(td["icon"])
		var tpos: Vector3 = td["target_pos"] as Vector3
		board_labels.append(lbl)

		var dx := tpos.x - pos.x
		var dz := tpos.z - pos.z
		# Pfeilschild zeigt in +X lokal -> rotation.y = atan2(-dz, dx) richtet +X exakt auf (dx, dz)!
		var aim_yaw := atan2(-dz, dx) if (dx * dx + dz * dz) > 0.25 else (float(bi) * 1.45)
		var board_y := 2.40 - float(bi) * 0.27
		var board_len := clampf(0.84 + float(lbl.length()) * 0.045, 0.96, 1.32)
		var board_h := 0.21
		var board_t := 0.046

		var arm := Node3D.new()
		arm.name = "SignBoard_%d" % bi
		arm.position = Vector3(0.0, board_y, 0.0)
		arm.rotation.y = aim_yaw
		sp_root.add_child(arm)

		# Verlaengertes Holzbrett + zugespitzte Pfeilspitze (+X Richtung = Ziel!)
		var cx := board_len * 0.5 + 0.04
		var plank := _add_local_box(arm, "SignPlank_%d" % bi, Vector3(board_len, board_h, board_t), Vector3(cx, 0.0, 0.0), board_m, false, "Dorf-Wegweiser")
		plank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tip := MeshInstance3D.new()
		tip.name = "SignArrowTip_%d" % bi
		var prism := PrismMesh.new()
		prism.left_to_right = 0.5
		prism.size = Vector3(board_h, 0.16, board_t)
		tip.mesh = prism
		tip.material_override = board_m
		tip.position = Vector3(cx + board_len * 0.5 + 0.08, 0.0, 0.0)
		tip.rotation_degrees.z = -90.0
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arm.add_child(tip)
		# Kleiner blauer Umbrakar-Akzentstreifen am Pfosten-Ansatz
		var accent := _add_local_box(arm, "SignAccent_%d" % bi, Vector3(0.045, board_h + 0.01, board_t + 0.012), Vector3(0.10, 0.0, 0.0), umb_blue_m, false, "Dorf-Wegweiser")
		accent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Beidseitige gestochen scharfe deutsche Beschriftung + Silhouetten-Icon
		for face_s in [-1.0, 1.0]:
			var l3d := Label3D.new()
			l3d.name = "SignLabel_%d_%s" % [bi, "F" if face_s > 0.0 else "B"]
			l3d.text = lbl
			l3d.font_size = 44
			l3d.pixel_size = 0.00255
			l3d.modulate = Color("#F5F8FC")
			l3d.outline_size = 9
			l3d.outline_modulate = Color("#0B2545")
			l3d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l3d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l3d.position = Vector3(cx + 0.05, 0.0, float(face_s) * (board_t * 0.5 + 0.008))
			if face_s < 0.0:
				l3d.rotation_degrees.y = 180.0
			arm.add_child(l3d)
			var icon_holder := Node3D.new()
			icon_holder.name = "IconFace_%d_%s" % [bi, "F" if face_s > 0.0 else "B"]
			icon_holder.position = Vector3(0.22, 0.0, float(face_s) * (board_t * 0.5 + 0.005))
			if face_s < 0.0:
				icon_holder.rotation_degrees.y = 180.0
			arm.add_child(icon_holder)
			_add_signpost_icon(icon_holder, icon_k, Vector3.ZERO, umb_blue_m, umb_ice_m)

	# Solide Pfosten-Kollision + Hindernis-Registrierung fuer NPCs
	var sb := StaticBody3D.new()
	sb.name = "SignpostCollider"
	sb.collision_layer = 1
	sb.set_meta("village_structure", true)
	sb.set_meta("structure_label", "Dorf-Wegweiser")
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.34
	cyl.height = 2.75
	cs.shape = cyl
	cs.position = Vector3(0.0, 1.38, 0.0)
	sb.add_child(cs)
	sp_root.add_child(sb)

	StructureCatalog.register_clear_zone(pos.x, pos.z, 1.35)
	register_village_obstacle(village_key, pos, 0.72, "signpost")
	village_signposts.append({
		"pos": pos,
		"village_key": village_key,
		"labels": board_labels,
		"node": sp_root,
	})
	return sp_root


func _populate_village_props(
	parent: Node3D,
	generator: TerrainGenerator,
	vc: Vector3,
	style: Dictionary,
	path_segments: Array[Dictionary],
	placed_buildings: Array[Dictionary],
	village_key: String = "",
	water_spot: Dictionary = {}
) -> Dictionary:
	var props_root := Node3D.new()
	props_root.name = "Dorf_Ausstattung"
	parent.add_child(props_root)

	var lantern_cnt := 0
	var bench_cnt := 0
	var signpost_cnt := 0
	var fence_cnt := 0
	var crate_cnt := 0
	var prop_positions: Array[Vector2] = []

	# 4 Laternen rund um den Marktplatz (Arm zeigt zur Platzmitte!)
	for li in 4:
		var ang := float(li) * (TAU / 4.0) + 0.39
		var lx := vc.x + cos(ang) * 8.75
		var lz := vc.z + sin(ang) * 8.75
		var ly := generator.get_surface_height_smooth(lx, lz) - 0.03
		var yaw := rad_to_deg(atan2(vc.x - lx, vc.z - lz))
		if _place_street_lantern(props_root, "PlatzLaterne_%d" % li, Vector3(lx, ly, lz), yaw, style, village_key) != null:
			lantern_cnt += 1
			prop_positions.append(Vector2(lx, lz))
			register_village_obstacle(village_key, Vector3(lx, ly, lz), 0.55, "lantern")

	# 2 Baenke gegenueber am Brunnen-Rand (Blick Richtung Brunnen)
	for bi in 2:
		var bang := float(bi) * PI + 1.18
		var bx := vc.x + cos(bang) * 6.0
		var bz := vc.z + sin(bang) * 6.0
		var by := generator.get_surface_height_smooth(bx, bz) - 0.02
		var byaw := rad_to_deg(atan2(vc.x - bx, vc.z - bz))
		if _place_bench_with_seat(props_root, "PlatzBank_%d" % bi, Vector3(bx, by, bz), byaw, style, "Dorfbank", village_key) != null:
			bench_cnt += 1
			prop_positions.append(Vector2(bx, bz))

	# 1 echter deutscher Wegweiser am Hauptzugang des Marktplatzes (seitlich neben dem Weg, niemals mitten auf dem Weg!)
	var sp_ang := 0.0
	if not path_segments.is_empty():
		var first_end: Vector2 = path_segments[0]["end"]
		sp_ang = atan2(first_end.y - vc.z, first_end.x - vc.x) + 0.42
	var swx := vc.x + cos(sp_ang) * 8.95
	var swz := vc.z + sin(sp_ang) * 8.95
	if _is_point_near_paths(Vector2(swx, swz), path_segments, 2.0):
		sp_ang += 0.35
		swx = vc.x + cos(sp_ang) * 9.25
		swz = vc.z + sin(sp_ang) * 9.25
	var swy := generator.get_surface_height_smooth(swx, swz) - 0.02
	if _build_village_signpost(props_root, Vector3(swx, swy, swz), vc, placed_buildings, style, village_key, water_spot) != null:
		signpost_cnt += 1
		prop_positions.append(Vector2(swx, swz))

	# Kisten & Faesser neben JEDEM Marktstand + Schmiede (alle einzeln oeffenbar & als NPC-Hindernis registriert!)
	var lm_key_props := village_key if not village_key.is_empty() else str(style.get("key", "wiesen"))
	for pb in placed_buildings:
		var bid := str(pb.get("id", ""))
		var yaw_deg_b := float(pb.get("yaw_deg", 0.0))
		var yaw_r := deg_to_rad(yaw_deg_b)
		var right := Vector3(cos(yaw_r), 0.0, -sin(yaw_r))
		var fwd := Vector3(sin(yaw_r), 0.0, cos(yaw_r))
		var base_p: Vector3 = pb["pos"]
		if bid == "haus_marktstand":
			# Direkt neben jedem Marktstand: 2 Paare (vorn & hinten) echt hohler, einzeln oeffenbarer Kisten & Faesser
			var mk_p := base_p + right * 2.55 + fwd * 0.55
			mk_p.y = generator.get_surface_height_smooth(mk_p.x, mk_p.z) - 0.02
			_build_openable_crate(props_root, "Marktkiste_%d" % crate_cnt, "Marktkiste", "kiste", mk_p, yaw_deg_b + 8.0, style, lm_key_props)
			register_village_obstacle(village_key, mk_p, 0.72, "crate")
			var mf_p := base_p + right * 3.55 + fwd * 0.45
			mf_p.y = generator.get_surface_height_smooth(mf_p.x, mf_p.z) - 0.02
			_build_openable_barrel(props_root, "Marktfass_%d" % crate_cnt, "Marktfass", mf_p, yaw_deg_b + 4.0, style, lm_key_props)
			register_village_obstacle(village_key, mf_p, 0.65, "barrel")
			var msk_p := base_p + right * 2.60 + fwd * -0.55
			msk_p.y = generator.get_surface_height_smooth(msk_p.x, msk_p.z) - 0.02
			_build_openable_crate(props_root, "MarktstandKiste_%d" % crate_cnt, "Marktstand-Kiste", "markt_vorrat", msk_p, yaw_deg_b - 6.0, style, lm_key_props)
			register_village_obstacle(village_key, msk_p, 0.68, "crate")
			var msf_p := base_p + right * 3.60 + fwd * -0.60
			msf_p.y = generator.get_surface_height_smooth(msf_p.x, msf_p.z) - 0.02
			_build_openable_barrel(props_root, "MarktstandFass_%d" % crate_cnt, "Marktstand-Fass", msf_p, yaw_deg_b + 12.0, style, lm_key_props)
			register_village_obstacle(village_key, msf_p, 0.65, "barrel")
			StructureCatalog.register_clear_zone(mk_p.x + right.x * 0.5, mk_p.z + right.z * 0.5, 1.8)
			prop_positions.append(Vector2(mk_p.x, mk_p.z))
			crate_cnt += 1
		elif bid == "haus_schmied" and crate_cnt < 4:
			var sk_p := base_p + right * 5.0 + fwd * 1.8
			sk_p.y = generator.get_surface_height_smooth(sk_p.x, sk_p.z) - 0.02
			_build_openable_crate(props_root, "SchmiedeKiste_%d" % crate_cnt, "Marktkiste", "kiste", sk_p, yaw_deg_b + 14.0, style, lm_key_props)
			register_village_obstacle(village_key, sk_p, 0.72, "crate")
			var sf_p := base_p + right * 6.0 + fwd * 1.6
			sf_p.y = generator.get_surface_height_smooth(sf_p.x, sf_p.z) - 0.02
			_build_openable_barrel(props_root, "SchmiedeFass_%d" % crate_cnt, "Marktfass", sf_p, yaw_deg_b - 8.0, style, lm_key_props)
			register_village_obstacle(village_key, sf_p, 0.65, "barrel")
			StructureCatalog.register_clear_zone(sk_p.x + right.x * 0.5, sk_p.z + right.z * 0.5, 1.4)
			crate_cnt += 1
		# Blumenzaeune / Blumentöpfe sauber SEITLICH an die Hauswand setzen (niemals mitten auf Dorfwege oder Tuerachsen!)
		if bid in ["bauernhof_scheune", "blockhaus_wald", "fachwerk_haus", "haus_bauer"]:
			var yaw_r2 := deg_to_rad(float(pb.get("yaw_deg", 0.0)))
			var right2 := Vector3(cos(yaw_r2), 0.0, -sin(yaw_r2))
			var fwd2 := Vector3(sin(yaw_r2), 0.0, cos(yaw_r2))
			var bp: Vector3 = pb["pos"]
			var door_p: Vector3 = pb.get("door_front", bp + fwd2 * 4.5) as Vector3
			for s_idx in 2:
				var side_s := -1.0 if s_idx == 0 else 1.0
				var fp := bp + right2 * (side_s * 3.85) + fwd2 * 1.35
				var fp2 := Vector2(fp.x, fp.z)
				# Wenn zu nah an einem Weg, Brunnenplatz oder einer Tuer, weiter seitlich verschieben oder ueberspringen
				if _is_point_near_paths(fp2, path_segments, 2.25) or fp2.distance_to(Vector2(door_p.x, door_p.z)) < 2.6 or fp2.distance_to(Vector2(vc.x, vc.z)) < 8.4:
					fp = bp + right2 * (side_s * 4.55) + fwd2 * 0.25
					fp2 = Vector2(fp.x, fp.z)
				if _is_point_near_paths(fp2, path_segments, 2.15) or fp2.distance_to(Vector2(door_p.x, door_p.z)) < 2.3 or fp2.distance_to(Vector2(vc.x, vc.z)) < 8.0:
					continue
				fp.y = generator.get_surface_height_smooth(fp.x, fp.z) - 0.03
				if _place_prop_glb(props_root, "res://assets/models/props/dorf_zaun_blumen.glb", "Blumenzaun_%d_%d" % [fence_cnt, s_idx], fp, float(pb.get("yaw_deg", 0.0)) + side_s * 90.0, style, 0.92, 1.3) != null:
					fence_cnt += 1
					register_village_obstacle(village_key, fp, 0.85, "fence")

	# Strassenlaternen entlang laengerer Dorfwege (>= 10 m)
	for pi in path_segments.size():
		var seg: Dictionary = path_segments[pi]
		var seg_len := float(seg.get("length", 0.0))
		if seg_len < 10.0:
			continue
		var p0: Vector2 = seg["start"]
		var p1: Vector2 = seg["end"]
		var dir2 := (p1 - p0) / seg_len
		var side2 := Vector2(-dir2.y, dir2.x)
		var side_sign := 1.0 if (pi % 2) == 0 else -1.0
		var lp2 := p0.lerp(p1, 0.56) + side2 * (2.25 * side_sign)
		var ly2 := generator.get_surface_height_smooth(lp2.x, lp2.y) - 0.03
		var lyaw := rad_to_deg(atan2(-side2.x * side_sign, -side2.y * side_sign))
		if _place_street_lantern(props_root, "WegLaterne_%d" % pi, Vector3(lp2.x, ly2, lp2.y), lyaw, style, village_key) != null:
			lantern_cnt += 1
			register_village_obstacle(village_key, Vector3(lp2.x, ly2, lp2.y), 0.55, "lantern")

	return {
		"lantern_count": lantern_cnt,
		"bench_count": bench_cnt,
		"signpost_count": signpost_cnt,
		"fence_count": fence_cnt,
		"crate_count": crate_cnt,
		"prop_count": lantern_cnt + bench_cnt + signpost_cnt + fence_cnt + crate_cnt,
		"prop_positions": prop_positions,
	}


static func _is_point_near_paths(pt: Vector2, path_segments: Array, min_dist: float) -> bool:
	for seg_v in path_segments:
		var seg: Dictionary = seg_v
		var a: Vector2 = seg.get("start", Vector2.ZERO) as Vector2
		var b: Vector2 = seg.get("end", Vector2.ZERO) as Vector2
		var ab := b - a
		var len_sq := ab.length_squared()
		if len_sq < 0.001:
			if pt.distance_to(a) < min_dist:
				return true
			continue
		var t := clampf((pt - a).dot(ab) / len_sq, 0.0, 1.0)
		var proj := a + ab * t
		if pt.distance_to(proj) < min_dist:
			return true
	return false


func _build_container_loot(container_type: String, style_key: String, salt: int) -> Array[Dictionary]:
	var is_desert := (style_key == "sandgebirge" or style_key == "steppe")
	var out: Array[Dictionary] = []
	if container_type == "fass":
		if is_desert:
			out.append({"id": "kaktusfrucht", "count": 3, "label": "3× Kaktusfrucht"})
		else:
			out.append({"id": "beeren", "count": 4, "label": "4× Waldbeeren"})
		out.append({"id": "heilkraeuter", "count": 2 + (salt % 2), "label": "%d× Heilkräuter" % (2 + (salt % 2))})
		if (salt % 2) == 0:
			out.append({"id": "heilverband", "count": 1, "label": "1× Heilverband"})
		else:
			out.append({"id": "gebratenes_fleisch", "count": 2, "label": "2× Gebratenes Fleisch"})
	elif container_type == "markt_vorrat":
		out.append({"id": "holzbretter", "count": 3, "label": "3× Eichen-Bretter"})
		out.append({"id": "wolle", "count": 2, "label": "2× Wolle"})
		out.append({"id": "harz", "count": 2, "label": "2× Harz"})
		if (salt % 2) == 0:
			out.append({"id": "heiltrank", "count": 1, "label": "1× Heiltrank"})
		else:
			out.append({"id": "beeren", "count": 3, "label": "3× Waldbeeren"})
		var market_clothes := [
			"kleidung_hut_stroh", "kleidung_kappe_haendler", "kleidung_weste_haendler",
			"kleidung_umhang_kurz", "kleidung_guertel_taschen", "kleidung_kopftuch_baeuerin",
		]
		var mc_id := str(market_clothes[posmod(salt, market_clothes.size())])
		out.append({"id": mc_id, "count": 1, "label": "1× %s" % ItemCatalog.get_item_name(mc_id)})
	else:
		out.append({"id": "holzbretter", "count": 3 + (salt % 3), "label": "%d× Eichen-Bretter" % (3 + (salt % 3))})
		out.append({"id": "eisen", "count": 2 + (salt % 2), "label": "%d× Eisenerz" % (2 + (salt % 2))})
		out.append({"id": "fackel", "count": 2, "label": "2× Fackel"})
		out.append({"id": "fasern", "count": 3 + (salt % 2), "label": "%d× Fasern" % (3 + (salt % 2))})
		out.append({"id": "stein", "count": 2, "label": "2× Stein"})
		var chest_clothes := [
			"kleidung_hemd_bauer", "kleidung_kordelguertel", "kleidung_kappe_laterne",
			"kleidung_umhang_kurz", "kleidung_kraeutertasche", "kleidung_barett_buergermeister",
		]
		var cc_id := str(chest_clothes[posmod(salt, chest_clothes.size())])
		out.append({"id": cc_id, "count": 1, "label": "1× %s" % ItemCatalog.get_item_name(cc_id)})
	return out


static func _add_container_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	mi.lod_bias = 4.0
	parent.add_child(mi)
	return mi


func _build_openable_crate(
	parent: Node3D,
	node_name: String,
	label: String,
	container_type: String,
	local_pos: Vector3,
	yaw_deg: float,
	style: Dictionary,
	lm_key: String
) -> Dictionary:
	var c_root := Node3D.new()
	c_root.name = node_name
	c_root.position = local_pos
	c_root.rotation_degrees.y = yaw_deg
	parent.add_child(c_root)

	var sk := str(style.get("key", "default"))
	var salt := absi((lm_key + "_" + node_name).hash())
	var wood_m := _get_wood_planks_mat("container_" + sk, Color(0.68, 0.50, 0.34), 0.85)
	var trim_m := _get_oak_timber_mat("container_trim_" + sk, Color(0.36, 0.25, 0.16), 0.88)
	var dark_m := _get_oak_timber_mat("container_in_" + sk, Color(0.11, 0.08, 0.06), 0.95)
	var iron_m := _bunker_rust_mat if _bunker_rust_mat != null else (_bunker_metal_mat if _bunker_metal_mat != null else trim_m)
	var brass_m := _bunker_brass_mat if _bunker_brass_mat != null else iron_m

	var w := 0.80 if container_type == "kiste" else 0.72
	var h := 0.64 if container_type == "kiste" else 0.56
	var d := 0.66 if container_type == "kiste" else 0.58
	var wall_t := 0.06

	# 4 echt hohle Holzwände + dunkler Boden + 4 Eckpfosten + 2 Eisenbänder
	_add_container_box(c_root, "WallFront", Vector3(w, h, wall_t), Vector3(0.0, h * 0.5, d * 0.5 - wall_t * 0.5), wood_m)
	_add_container_box(c_root, "WallBack", Vector3(w, h, wall_t), Vector3(0.0, h * 0.5, -d * 0.5 + wall_t * 0.5), wood_m)
	_add_container_box(c_root, "WallLeft", Vector3(wall_t, h, d - wall_t * 2.0), Vector3(-w * 0.5 + wall_t * 0.5, h * 0.5, 0.0), wood_m)
	_add_container_box(c_root, "WallRight", Vector3(wall_t, h, d - wall_t * 2.0), Vector3(w * 0.5 - wall_t * 0.5, h * 0.5, 0.0), wood_m)
	_add_container_box(c_root, "FloorBottom", Vector3(w - wall_t, 0.08, d - wall_t), Vector3(0.0, 0.04, 0.0), dark_m)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_container_box(c_root, "CornerPost", Vector3(0.08, h, 0.08), Vector3(float(sx) * (w * 0.5 - 0.03), h * 0.5, float(sz) * (d * 0.5 - 0.03)), trim_m)
	for bx_f in [-0.28, 0.28]:
		_add_container_box(c_root, "IronStrapF", Vector3(0.055, h - 0.04, 0.02), Vector3(float(bx_f) * w, h * 0.5, d * 0.5 + 0.005), iron_m)
		_add_container_box(c_root, "IronStrapB", Vector3(0.055, h - 0.04, 0.02), Vector3(float(bx_f) * w, h * 0.5, -d * 0.5 - 0.005), iron_m)

	var hollow_mi := _add_container_box(c_root, "HollowInterior", Vector3(w - wall_t * 2.1, 0.02, d - wall_t * 2.1), Vector3(0.0, 0.09, 0.0), dark_m)
	hollow_mi.visible = false

	# Klappdeckel hinten angeschlagen (y = h, z = -d*0.5)
	var lid_pivot := Node3D.new()
	lid_pivot.name = "LidPivot"
	lid_pivot.position = Vector3(0.0, h, -d * 0.5)
	c_root.add_child(lid_pivot)
	_add_container_box(lid_pivot, "CrateLid", Vector3(w + 0.02, 0.06, d + 0.02), Vector3(0.0, 0.03, d * 0.5), wood_m)
	for bx_f in [-0.28, 0.28]:
		_add_container_box(lid_pivot, "LidBatten", Vector3(0.075, 0.028, d + 0.03), Vector3(float(bx_f) * w, 0.068, d * 0.5), trim_m)
	_add_container_box(lid_pivot, "BrassLatch", Vector3(0.10, 0.08, 0.03), Vector3(0.0, 0.01, d + 0.02), brass_m)

	HollowMaterials.harden_node_materials(c_root, true)

	var col_sb := StaticBody3D.new()
	col_sb.name = "ContainerCollider"
	col_sb.set_meta("interactable_container", true)
	col_sb.set_meta("structure_label", label)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(w + 0.08, h + 0.12, d + 0.08)
	cs.shape = bx
	cs.position = Vector3(0.0, h * 0.5, 0.0)
	col_sb.add_child(cs)
	c_root.add_child(col_sb)

	var wpos := (c_root.global_position + Vector3(0.0, h * 0.5, 0.0)) if c_root.is_inside_tree() else (local_pos + Vector3(0.0, h * 0.5, 0.0))
	var slot_spec := get_container_slot_spec(container_type)
	var cid := "%s_%s" % [lm_key, node_name]
	var entry := {
		"node": c_root,
		"lid": lid_pivot,
		"hollow": hollow_mi,
		"collider": col_sb,
		"pos": wpos,
		"opened": false,
		"label": label,
		"container_id": cid,
		"container_type": container_type,
		"slot_count": int(slot_spec["slots"]),
		"columns": int(slot_spec["cols"]),
		"rows": int(slot_spec["rows"]),
		"loot": _build_container_loot(container_type, sk, salt),
		"village_key": lm_key,
	}
	col_sb.set_meta("container_entry", entry)
	village_loot_chests.append(entry)
	return entry


static func get_container_slot_spec(container_type: String) -> Dictionary:
	var t := container_type.to_lower()
	if t == "fass" or t == "barrel":
		return {"slots": 3, "cols": 3, "rows": 1}
	elif t == "kleine_kiste" or t == "chest_small" or t == "markt_vorrat":
		return {"slots": 8, "cols": 4, "rows": 2}
	return {"slots": 15, "cols": 5, "rows": 3}


func _build_openable_barrel(
	parent: Node3D,
	node_name: String,
	label: String,
	local_pos: Vector3,
	yaw_deg: float,
	style: Dictionary,
	lm_key: String
) -> Dictionary:
	var c_root := Node3D.new()
	c_root.name = node_name
	c_root.position = local_pos
	c_root.rotation_degrees.y = yaw_deg
	parent.add_child(c_root)

	var sk := str(style.get("key", "default"))
	var salt := absi((lm_key + "_" + node_name).hash())
	var wood_m := _get_wood_planks_mat("container_barrel_" + sk, Color(0.64, 0.45, 0.29), 0.85)
	var trim_m := _get_oak_timber_mat("container_btrim_" + sk, Color(0.36, 0.24, 0.15), 0.88)
	var dark_m := _get_oak_timber_mat("container_bin_" + sk, Color(0.10, 0.07, 0.05), 0.96)
	var iron_m := _bunker_rust_mat if _bunker_rust_mat != null else (_bunker_metal_mat if _bunker_metal_mat != null else trim_m)

	# Echte hohle Fasswand (CW-Normalen, keine Deckelflaeche)
	var wall_mi := MeshInstance3D.new()
	wall_mi.name = "BarrelWall"
	wall_mi.mesh = _build_hollow_ring_mesh(0.28, 0.34, 0.78, 16)
	wall_mi.position = Vector3(0.0, 0.39, 0.0)
	wall_mi.material_override = wood_m
	wall_mi.lod_bias = 4.0
	c_root.add_child(wall_mi)

	# 3 Eisenreifen
	var hoop_mesh := _build_hollow_ring_mesh(0.335, 0.358, 0.055, 16)
	for hy in [0.14, 0.40, 0.66]:
		var hoop_mi := MeshInstance3D.new()
		hoop_mi.name = "IronHoop"
		hoop_mi.mesh = hoop_mesh
		hoop_mi.position = Vector3(0.0, float(hy), 0.0)
		hoop_mi.material_override = iron_m
		hoop_mi.lod_bias = 4.0
		c_root.add_child(hoop_mi)

	# Dunkler Fassboden
	var bot_mi := MeshInstance3D.new()
	bot_mi.name = "BarrelBottom"
	var bot_cyl := CylinderMesh.new()
	bot_cyl.top_radius = 0.285
	bot_cyl.bottom_radius = 0.285
	bot_cyl.height = 0.06
	bot_cyl.radial_segments = 16
	bot_mi.mesh = bot_cyl
	bot_mi.position = Vector3(0.0, 0.06, 0.0)
	bot_mi.material_override = dark_m
	bot_mi.lod_bias = 4.0
	c_root.add_child(bot_mi)

	# Innenraum-Schattenscheibe (wird beim Oeffnen sichtbar)
	var hollow_mi := MeshInstance3D.new()
	hollow_mi.name = "HollowInterior"
	var h_cyl := CylinderMesh.new()
	h_cyl.top_radius = 0.275
	h_cyl.bottom_radius = 0.275
	h_cyl.height = 0.02
	h_cyl.radial_segments = 16
	hollow_mi.mesh = h_cyl
	hollow_mi.position = Vector3(0.0, 0.10, 0.0)
	hollow_mi.material_override = dark_m
	hollow_mi.visible = false
	hollow_mi.lod_bias = 4.0
	c_root.add_child(hollow_mi)

	# Eingelassener Deckel mit Holzgriff
	var lid_pivot := Node3D.new()
	lid_pivot.name = "LidPivot"
	lid_pivot.position = Vector3(0.0, 0.75, 0.0)
	c_root.add_child(lid_pivot)
	var l_mi := MeshInstance3D.new()
	l_mi.name = "BarrelLid"
	var l_cyl := CylinderMesh.new()
	l_cyl.top_radius = 0.292
	l_cyl.bottom_radius = 0.292
	l_cyl.height = 0.048
	l_cyl.radial_segments = 16
	l_mi.mesh = l_cyl
	l_mi.material_override = wood_m
	l_mi.lod_bias = 4.0
	lid_pivot.add_child(l_mi)
	_add_container_box(lid_pivot, "LidHandle", Vector3(0.36, 0.045, 0.06), Vector3(0.0, 0.04, 0.0), trim_m)

	HollowMaterials.harden_node_materials(c_root, true)

	var col_sb := StaticBody3D.new()
	col_sb.name = "ContainerCollider"
	col_sb.set_meta("interactable_container", true)
	col_sb.set_meta("structure_label", label)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.76, 0.84, 0.76)
	cs.shape = bx
	cs.position = Vector3(0.0, 0.42, 0.0)
	col_sb.add_child(cs)
	c_root.add_child(col_sb)

	var wpos := (c_root.global_position + Vector3(0.0, 0.42, 0.0)) if c_root.is_inside_tree() else (local_pos + Vector3(0.0, 0.42, 0.0))
	var entry := {
		"node": c_root,
		"lid": lid_pivot,
		"hollow": hollow_mi,
		"collider": col_sb,
		"pos": wpos,
		"opened": false,
		"label": label,
		"container_id": "%s_%s" % [lm_key, node_name],
		"container_type": "fass",
		"slot_count": 3,
		"columns": 3,
		"rows": 1,
		"loot": _build_container_loot("fass", sk, salt),
		"village_key": lm_key,
	}
	col_sb.set_meta("container_entry", entry)
	village_loot_chests.append(entry)
	return entry


static func _build_hollow_ring_mesh(inner_r: float, outer_r: float, height: float, segs: int = 16) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hy := height * 0.5
	for i in segs:
		var a0 := float(i) * (TAU / float(segs))
		var a1 := float(i + 1) * (TAU / float(segs))
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		var u0 := float(i) / float(segs) * 4.0
		var u1 := float(i + 1) / float(segs) * 4.0

		var ob0 := Vector3(c0 * outer_r, -hy, s0 * outer_r)
		var ob1 := Vector3(c1 * outer_r, -hy, s1 * outer_r)
		var ot0 := Vector3(c0 * outer_r, hy, s0 * outer_r)
		var ot1 := Vector3(c1 * outer_r, hy, s1 * outer_r)
		var ib0 := Vector3(c0 * inner_r, -hy, s0 * inner_r)
		var ib1 := Vector3(c1 * inner_r, -hy, s1 * inner_r)
		var it0 := Vector3(c0 * inner_r, hy, s0 * inner_r)
		var it1 := Vector3(c1 * inner_r, hy, s1 * inner_r)

		var no0 := Vector3(c0, 0.0, s0)
		var no1 := Vector3(c1, 0.0, s1)
		var ni0 := Vector3(-c0, 0.0, -s0)
		var ni1 := Vector3(-c1, 0.0, -s1)

		# Aussenwand (Godot CW-Frontface, Normale nach aussen)
		st.set_normal(no0); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ob0)
		st.set_normal(no1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ot1)
		st.set_normal(no0); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ot0)
		st.set_normal(no0); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ob0)
		st.set_normal(no1); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ob1)
		st.set_normal(no1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ot1)

		# Innenwand (Godot CW-Frontface, Normale nach innen)
		st.set_normal(ni0); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ib0)
		st.set_normal(ni0); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(it0)
		st.set_normal(ni1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(it1)
		st.set_normal(ni0); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ib0)
		st.set_normal(ni1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(it1)
		st.set_normal(ni1); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ib1)

		# Oberer Ring-Deckel (Annulus, Godot CW-Frontface, Normale +Y)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(it0.x * 0.6, it0.z * 0.6)); st.add_vertex(it0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(ot0.x * 0.6, ot0.z * 0.6)); st.add_vertex(ot0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(ot1.x * 0.6, ot1.z * 0.6)); st.add_vertex(ot1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(it0.x * 0.6, it0.z * 0.6)); st.add_vertex(it0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(ot1.x * 0.6, ot1.z * 0.6)); st.add_vertex(ot1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(it1.x * 0.6, it1.z * 0.6)); st.add_vertex(it1)

		# Unterer Ring-Deckel (Godot CW-Frontface, Normale -Y)
		st.set_normal(Vector3.DOWN); st.set_uv(Vector2(ib0.x * 0.6, ib0.z * 0.6)); st.add_vertex(ib0)
		st.set_normal(Vector3.DOWN); st.set_uv(Vector2(ob1.x * 0.6, ob1.z * 0.6)); st.add_vertex(ob1)
		st.set_normal(Vector3.DOWN); st.set_uv(Vector2(ob0.x * 0.6, ob0.z * 0.6)); st.add_vertex(ob0)
		st.set_normal(Vector3.DOWN); st.set_uv(Vector2(ib0.x * 0.6, ib0.z * 0.6)); st.add_vertex(ib0)
		st.set_normal(Vector3.DOWN); st.set_uv(Vector2(ib1.x * 0.6, ib1.z * 0.6)); st.add_vertex(ib1)
		st.set_normal(Vector3.DOWN); st.set_uv(Vector2(ob1.x * 0.6, ob1.z * 0.6)); st.add_vertex(ob1)

	return st.commit()


static func _build_water_disc_mesh(radius: float, segs: int = 20, rings: int = 6) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ri in rings:
		var f0 := float(ri) / float(rings)
		var f1 := float(ri + 1) / float(rings)
		var r0 := radius * f0
		var r1 := radius * f1
		# Radialer Tiefenverlauf (0.26 = ~4.1 m Tiefe in Schachtmitte, 0.06 = ~1.0 m am nassen Steinrand)
		var c0 := lerpf(0.26, 0.065, f0 * f0)
		var c1 := lerpf(0.26, 0.065, f1 * f1)
		var col0 := Color(c0, c0, c0, 1.0)
		var col1 := Color(c1, c1, c1, 1.0)
		for si in segs:
			var a0 := float(si) * (TAU / float(segs))
			var a1 := float(si + 1) * (TAU / float(segs))
			var p00 := Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
			var p10 := Vector3(cos(a0) * r1, 0.0, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, 0.0, sin(a1) * r1)
			if ri == 0:
				st.set_color(col0); st.set_normal(Vector3.UP); st.set_uv(Vector2(p00.x, p00.z)); st.add_vertex(p00)
				st.set_color(col1); st.set_normal(Vector3.UP); st.set_uv(Vector2(p10.x, p10.z)); st.add_vertex(p10)
				st.set_color(col1); st.set_normal(Vector3.UP); st.set_uv(Vector2(p11.x, p11.z)); st.add_vertex(p11)
			else:
				st.set_color(col0); st.set_normal(Vector3.UP); st.set_uv(Vector2(p00.x, p00.z)); st.add_vertex(p00)
				st.set_color(col1); st.set_normal(Vector3.UP); st.set_uv(Vector2(p10.x, p10.z)); st.add_vertex(p10)
				st.set_color(col1); st.set_normal(Vector3.UP); st.set_uv(Vector2(p11.x, p11.z)); st.add_vertex(p11)
				st.set_color(col0); st.set_normal(Vector3.UP); st.set_uv(Vector2(p00.x, p00.z)); st.add_vertex(p00)
				st.set_color(col1); st.set_normal(Vector3.UP); st.set_uv(Vector2(p11.x, p11.z)); st.add_vertex(p11)
				st.set_color(col0); st.set_normal(Vector3.UP); st.set_uv(Vector2(p01.x, p01.z)); st.add_vertex(p01)
	return st.commit()


func _build_village_well(parent: Node3D, generator: TerrainGenerator, wx: float, wz: float, style: Dictionary, village_key: String = "") -> float:
	var wy := float(generator.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y_f"]) - 0.04
	generator.register_terrain_pad(wx, wz, 2.5, 2.5, 0.0, wy, 4.5, 0.0, false)
	# Echter tiefer Brunnenschacht im Gelaende (3.35 m tief unter Brunnensockel!)
	generator.register_well_pit(wx, wz, 0.88, wy - 3.35)
	StructureCatalog.register_clear_zone(wx, wz, 5.5)

	var well := Node3D.new()
	well.name = "Dorfbrunnen"
	well.position = Vector3(wx, wy, wz)

	var stone_mat := _get_stone_mat(style, "well_stone", 0.55)
	var coping_mat := _get_stone_mat(style, "well_coping", 0.72)
	var wet_shaft_mat := StandardMaterial3D.new()
	wet_shaft_mat.albedo_color = Color(0.14, 0.19, 0.21)
	wet_shaft_mat.roughness = 0.42
	wet_shaft_mat.metallic = 0.05
	var wood_tint: Color = style.get("hut_wood", Color(0.76, 0.62, 0.46)).lerp(Color.WHITE, 0.42)
	var timber_mat := _get_oak_timber_mat("well_" + str(style.get("key", "def")), wood_tint, 0.75)
	var plank_mat := _get_wood_planks_mat("well_bucket", Color(0.84, 0.70, 0.54), 1.1)
	var roof_mat := _get_roof_mat(style, "well_roof", 0.62)
	var iron_mat := _bunker_rust_mat if _bunker_rust_mat != null else _bunker_metal_mat
	var basin_mat := StandardMaterial3D.new()
	basin_mat.albedo_color = Color(0.08, 0.12, 0.15)
	basin_mat.roughness = 0.55

	# Pflasterstein-Sockelring rund um den Brunnen (hohler Ring, damit der tiefe Schacht in der Mitte offen bleibt!)
	var apron := MeshInstance3D.new()
	apron.name = "WellApron"
	apron.mesh = _build_hollow_ring_mesh(0.86, 2.10, 0.20, 20)
	apron.material_override = coping_mat
	apron.lod_bias = 4.0
	apron.position = Vector3(0.0, -0.02, 0.0)
	well.add_child(apron)

	# Tiefer, nass-moosiger unterirdischer Steinschacht (y = -3.35 .. +0.02)
	var deep_shaft := MeshInstance3D.new()
	deep_shaft.name = "WellShaftDeep"
	deep_shaft.mesh = _build_hollow_ring_mesh(0.83, 1.16, 3.38, 20)
	deep_shaft.material_override = wet_shaft_mat
	deep_shaft.lod_bias = 4.0
	deep_shaft.position = Vector3(0.0, -1.67, 0.0)
	well.add_child(deep_shaft)

	# Echter hohler Brunnenring ueber dem Boden (y = -0.02 .. +0.98) + solide Kollision
	var rim := MeshInstance3D.new()
	rim.name = "WellCurb"
	rim.mesh = _build_hollow_ring_mesh(0.86, 1.18, 1.00, 20)
	rim.material_override = stone_mat
	rim.lod_bias = 4.0
	rim.position = Vector3(0.0, 0.48, 0.0)
	var rim_sb := StaticBody3D.new()
	rim_sb.name = "WellCurbCollider"
	rim_sb.collision_layer = 1
	rim_sb.set_meta("village_structure", true)
	rim_sb.set_meta("structure_label", "Dorfbrunnen · Brunnenring")
	var rim_cs := CollisionShape3D.new()
	var rim_cyl := CylinderShape3D.new()
	rim_cyl.radius = 1.32
	rim_cyl.height = 1.12
	rim_cs.shape = rim_cyl
	rim_sb.add_child(rim_cs)
	rim.add_child(rim_sb)
	well.add_child(rim)

	# Ueberstehender hohler Decksteinrand (y = 0.93 .. 1.08)
	var lip := MeshInstance3D.new()
	lip.name = "WellLip"
	lip.mesh = _build_hollow_ring_mesh(0.83, 1.29, 0.15, 20)
	lip.material_override = coping_mat
	lip.lod_bias = 4.0
	lip.position = Vector3(0.0, 1.005, 0.0)
	well.add_child(lip)

	# Dunkler, tiefer Brunnengrund bei y = -3.18 m mit sichtbaren Flusskieseln im tiefen Wasser
	var basin := MeshInstance3D.new()
	basin.name = "WellBasinFloor"
	var bfm := CylinderMesh.new()
	bfm.top_radius = 0.87
	bfm.bottom_radius = 0.87
	bfm.height = 0.16
	bfm.radial_segments = 16
	basin.mesh = bfm
	basin.material_override = basin_mat
	basin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	basin.lod_bias = 4.0
	basin.position = Vector3(0.0, -3.22, 0.0)
	well.add_child(basin)

	for pi in 5:
		var pa := float(pi) * 1.26 + 0.4
		var pr := 0.22 + float(pi % 3) * 0.18
		var peb := MeshInstance3D.new()
		peb.name = "WellFloorStone_%d" % pi
		var spm := SphereMesh.new()
		spm.radius = 0.12 + float(pi % 2) * 0.05
		spm.height = 0.14
		peb.mesh = spm
		peb.material_override = stone_mat
		peb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		peb.position = Vector3(cos(pa) * pr, -3.10, sin(pa) * pr)
		well.add_child(peb)

	# Echtes klassisches animiertes Wasser (hollow_water.gdshader) bei y = 0.46 (0.62 m unter Lippe, 3.64 m tief!)
	var water := MeshInstance3D.new()
	water.name = "WellWater"
	water.mesh = _build_water_disc_mesh(0.855, 20, 6)
	water.material_override = HollowMaterials.get_well_water_material()
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.lod_bias = 4.0
	water.position = Vector3(0.0, 0.46, 0.0)
	well.add_child(water)

	# Eichen-Tragebalken (mit Kollision!) + Kopfbänder + Winde + Seil + Eimer
	for px_v in [-0.98, 0.98]:
		var px := float(px_v)
		_add_local_box(well, "WellPost", Vector3(0.19, 2.05, 0.19), Vector3(px, 1.92, 0.0), timber_mat, true, "Dorfbrunnen · Holzpfosten")
		var brace := _add_local_box(well, "WellBrace", Vector3(0.12, 0.62, 0.12), Vector3(px * 0.78, 2.55, 0.0), timber_mat, false, "Dorfbrunnen · Kopfband")
		brace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		brace.rotation.z = signf(px) * 0.72
	_add_local_box(well, "WellTopBeam", Vector3(2.38, 0.18, 0.22), Vector3(0.0, 2.86, 0.0), timber_mat, true, "Dorfbrunnen · Firstbalken")

	var winch_pivot := Node3D.new()
	winch_pivot.name = "WellWinchPivot"
	winch_pivot.position = Vector3(0.0, 1.72, 0.0)
	well.add_child(winch_pivot)

	var drum := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.11
	dm.bottom_radius = 0.11
	dm.height = 1.98
	drum.mesh = dm
	drum.material_override = timber_mat
	drum.rotation_degrees.z = 90.0
	drum.position = Vector3.ZERO
	winch_pivot.add_child(drum)

	var crank := _add_local_box(winch_pivot, "WellCrank", Vector3(0.06, 0.34, 0.06), Vector3(1.12, 0.12, 0.0), iron_mat, false, "Dorfbrunnen · Kurbel")
	crank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crank.rotation.z = 0.0
	var grip := _add_local_box(winch_pivot, "WellCrankGrip", Vector3(0.24, 0.06, 0.06), Vector3(1.22, 0.27, 0.0), timber_mat, false, "Dorfbrunnen · Griff")
	grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var rope := MeshInstance3D.new()
	rope.name = "WellRope"
	var rpm := CylinderMesh.new()
	rpm.top_radius = 0.024
	rpm.bottom_radius = 0.024
	rpm.height = 0.76
	rope.mesh = rpm
	rope.material_override = plank_mat
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rope.position = Vector3(0.0, 1.34, 0.0)
	well.add_child(rope)

	var bucket := MeshInstance3D.new()
	bucket.name = "WellBucket"
	var bkm := CylinderMesh.new()
	bkm.top_radius = 0.18
	bkm.bottom_radius = 0.14
	bkm.height = 0.28
	bkm.radial_segments = 10
	bucket.mesh = bkm
	bucket.material_override = plank_mat
	bucket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bucket.position = Vector3(0.0, 1.02, 0.0)
	well.add_child(bucket)

	# Echtes zweiflaechiges Satteldach mit Firstbalken & Kollision (begehbar!)
	_add_pitched_roof(well, Vector3(0.0, 2.86, 0.0), 2.75, 2.25, 0.96, roof_mat, timber_mat, timber_mat, "WellRoof")
	var wr_col := StaticBody3D.new()
	wr_col.name = "WellRoofCollider"
	wr_col.collision_layer = 1
	wr_col.position = Vector3(0.0, 3.18, 0.0)
	wr_col.set_meta("village_structure", true)
	wr_col.set_meta("structure_label", "Dorfbrunnen · Dach")
	var wr_cs := CollisionShape3D.new()
	var wr_box := BoxShape3D.new()
	wr_box.size = Vector3(2.75, 0.35, 2.25)
	wr_cs.shape = wr_box
	wr_col.add_child(wr_cs)
	well.add_child(wr_col)

	# Geschmiedete Laterne unter dem Dachfirst
	_add_lantern_fixture(well, Vector3(0.0, 2.52, 0.62), style.get("light_color", Color(1.0, 0.78, 0.42)), 2.0, 11.0)

	parent.add_child(well)
	var stand_p := Vector3(wx, generator.get_surface_height_smooth(wx, wz + 2.05), wz + 2.05)
	var well_entry := {
		"node": well,
		"village_key": village_key,
		"pos": Vector3(wx, wy, wz),
		"stand_pos": stand_p,
		"water_y": wy + 0.46,
		"well_depth": 3.64,
		"collision_radius": 1.38,
		"winch_pivot": winch_pivot,
		"rope": rope,
		"bucket": bucket,
		"draw_anim_t": 0.0,
		"draw_count": 0,
		"last_user": "",
	}
	for rc in rim.get_children():
		if rc is StaticBody3D:
			(rc as StaticBody3D).set_meta("interactable_well", true)
			(rc as StaticBody3D).set_meta("well_entry", well_entry)
			(rc as StaticBody3D).set_meta("structure_label", "Dorfbrunnen")
	village_wells.append(well_entry)
	# Brunnenrand-Sitzplaetze bewusst entfernt: NPCs clippten in die Steinwand & Holzpfosten.
	return wy


func _add_village_loot_chest(
	parent: Node3D,
	generator: TerrainGenerator,
	vc: Vector3,
	style: Dictionary,
	lm_key: String,
	path_segments: Array = [],
	avoid_pts: Array = [],
	placed_buildings: Array = []
) -> Node3D:
	# Step 5: Vorratstruhe aus dem Laufweg vor dem Brunnen (ehem. vc+3.2,-2.6) an eine saubere
	# Randposition des Marktplatzes (r = 7.45 m) versetzen — frei von Wegen, Baenken, Laternen & Staenden!
	var best_x := vc.x + 6.45
	var best_z := vc.z - 3.75
	var best_score := -1e9
	for ai in 24:
		var ang := float(ai) * (TAU / 24.0) + 0.17
		var tx := vc.x + cos(ang) * 7.45
		var tz := vc.z + sin(ang) * 7.45
		var tp2 := Vector2(tx, tz)
		var min_d := 99.0
		for seg_v in path_segments:
			var seg: Dictionary = seg_v
			var a: Vector2 = seg.get("start", Vector2.ZERO) as Vector2
			var b: Vector2 = seg.get("end", Vector2.ZERO) as Vector2
			var ab := b - a
			var lsq := ab.length_squared()
			var t := clampf((tp2 - a).dot(ab) / lsq, 0.0, 1.0) if lsq > 0.001 else 0.0
			min_d = minf(min_d, tp2.distance_to(a + ab * t))
		for ap_v in avoid_pts:
			if ap_v is Vector2:
				min_d = minf(min_d, tp2.distance_to(ap_v as Vector2))
		for pb_v in placed_buildings:
			var pb: Dictionary = pb_v
			var bp: Vector3 = pb.get("pos", vc) as Vector3
			min_d = minf(min_d, tp2.distance_to(Vector2(bp.x, bp.z)) - 2.2)
		if min_d > best_score:
			best_score = min_d
			best_x = tx
			best_z = tz
	var cx := best_x
	var cz := best_z
	var cy := generator.get_surface_height_smooth(cx, cz) + 0.09
	var chest_root := Node3D.new()
	chest_root.name = "VillageLootChest"
	chest_root.position = Vector3(cx, cy, cz)
	chest_root.rotation_degrees.y = rad_to_deg(atan2(vc.x - cx, vc.z - cz))

	var sk := str(style.get("key", "default"))
	var wood_m := _get_wood_planks_mat("chest_" + sk, Color(0.54, 0.36, 0.22), 0.72)
	var iron_m := _bunker_rust_mat if _bunker_rust_mat != null else _bunker_metal_mat
	var brass_m := _bunker_brass_mat if _bunker_brass_mat != null else iron_m

	var body_mi := _add_local_box(chest_root, "ChestBody", Vector3(0.96, 0.54, 0.62), Vector3(0.0, 0.27, 0.0), wood_m, true, "Dorf-Vorratstruhe")
	for bx_v in [-0.36, 0.36]:
		_add_local_box(chest_root, "ChestBand", Vector3(0.07, 0.56, 0.65), Vector3(float(bx_v), 0.27, 0.0), iron_m, false, "Dorf-Vorratstruhe")
	_add_local_box(chest_root, "ChestLockBase", Vector3(0.16, 0.16, 0.05), Vector3(0.0, 0.44, 0.32), brass_m, false, "Dorf-Vorratstruhe")

	var lid_pivot := Node3D.new()
	lid_pivot.name = "LidPivot"
	lid_pivot.position = Vector3(0.0, 0.54, -0.31)
	chest_root.add_child(lid_pivot)
	_add_local_box(lid_pivot, "ChestLid", Vector3(0.98, 0.18, 0.64), Vector3(0.0, 0.09, 0.31), wood_m, false, "Dorf-Vorratstruhe")
	for bx_v in [-0.36, 0.36]:
		_add_local_box(lid_pivot, "LidBand", Vector3(0.07, 0.20, 0.66), Vector3(float(bx_v), 0.09, 0.31), iron_m, false, "Dorf-Vorratstruhe")
	_add_local_box(lid_pivot, "LidHasp", Vector3(0.08, 0.12, 0.04), Vector3(0.0, 0.04, 0.64), brass_m, false, "Dorf-Vorratstruhe")

	parent.add_child(chest_root)
	StructureCatalog.register_clear_zone(cx, cz, 1.55)
	register_village_obstacle(lm_key, Vector3(cx, cy, cz), 1.05, "chest", 0.58, 0.42, chest_root.rotation_degrees.y)
	var entry := {
		"node": chest_root,
		"lid": lid_pivot,
		"pos": Vector3(cx, cy + 0.45, cz),
		"opened": false,
		"label": "Dorf-Vorratstruhe",
		"type": "truhe",
		"container_type": "truhe",
		"slot_count": 15,
		"village_key": lm_key,
	}
	if body_mi != null:
		for ch in body_mi.get_children():
			if ch is StaticBody3D:
				(ch as StaticBody3D).set_meta("interactable_container", true)
				(ch as StaticBody3D).set_meta("container_entry", entry)
				(ch as StaticBody3D).set_meta("structure_label", "Dorf-Vorratstruhe")
	village_loot_chests.push_front(entry)
	return chest_root


func _build_village_at(generator: TerrainGenerator, biome_id: int, vc: Vector3, is_starter: bool, village_idx_in_biome: int = 1, cell_info: Dictionary = {}) -> String:
	var style := VillageBiomeStyles.get_style(biome_id)
	var key := str(style.get("key", "wiesen"))
	var v_root := Node3D.new()
	v_root.name = "Village_Starter" if is_starter else ("Village_%s_%d" % [key.capitalize(), village_idx_in_biome])
	add_child(v_root)
	_register_cullable(v_root, vc.x, vc.z, 640.0)

	var lm_key := ("dorf_" + key) if village_idx_in_biome <= 1 else ("dorf_%s_%d" % [key, village_idx_in_biome])

	# 1) Natuerlicher Dorfbrunnen + Marktplatz-Gelaendepad ZUERST registrieren!
	var well_y := _build_village_well(v_root, generator, vc.x, vc.z, style, lm_key)
	generator.register_terrain_pad(vc.x, vc.z, 7.6, 7.6, 0.0, well_y, 7.0, 0.0, false)
	var well_pos_v := Vector3(vc.x, well_y, vc.z)
	var well_stand_p := Vector3(vc.x, generator.get_surface_height_smooth(vc.x, vc.z + 1.85), vc.z + 1.85)
	var building_ids: Array[String] = []
	if biome_id == TerrainGenerator.BIOME_FROST_TUNDRA and not is_starter:
		building_ids = ["haus_marktstand", "haus_marktstand", "iglu_begehbar", "iglu_begehbar", "blockhaus_wald", "haus_schmied", "metzger", "wachturm", "haus_zauberer"]
	elif biome_id == TerrainGenerator.BIOME_SAND_MOUNTAIN or biome_id == TerrainGenerator.BIOME_STEPPE:
		# Strikte Biom-Regel (v0.50.0+): KEIN Bauernhof in der Wueste/Steppe! Stattdessen Wuestentempel & Karawansereien.
		building_ids = ["haus_marktstand", "haus_marktstand", "wuestentempel", "wuesten_karawanserei", "wuesten_karawanserei", "wuesten_karawanserei", "haus_schmied", "metzger", "wachturm", "haus_zauberer"]
	elif biome_id == TerrainGenerator.BIOME_PLAINS or biome_id == TerrainGenerator.BIOME_ALPINE_MEADOW:
		# Wiesen & Bergwiese: Bauernhof + Scheune + Bauernhaus + Fachwerkhaus + Windmuehle + Metzger + Schmied + Wachturm
		building_ids = ["haus_marktstand", "haus_marktstand", "haus_kirche_zwei_boegen", "bauernhof_scheune", "haus_bauer", "fachwerk_haus", "windmuehle", "haus_schmied", "metzger", "wachturm", "haus_zauberer"]
	elif biome_id == TerrainGenerator.BIOME_FOREST or biome_id == TerrainGenerator.BIOME_BEECH_FOREST or biome_id == TerrainGenerator.BIOME_DWARF_FOREST:
		building_ids = ["haus_marktstand", "haus_marktstand", "haus_kirche_zwei_boegen", "blockhaus_wald", "blockhaus_wald", "haus_bauer", "haus_schmied", "metzger", "wachturm", "haus_zauberer"]
	elif biome_id == TerrainGenerator.BIOME_MOUNTAIN:
		building_ids = ["haus_marktstand", "haus_marktstand", "haus_kirche_zwei_boegen", "haus_bauer", "haus_bauer", "haus_bauer", "haus_schmied", "metzger", "wachturm", "haus_zauberer"]
	else:
		building_ids = ["haus_marktstand", "haus_marktstand", "haus_kirche_zwei_boegen", "fachwerk_haus", "fachwerk_haus", "haus_bauer", "haus_schmied", "metzger", "wachturm", "haus_zauberer"]

	# 2) Alle Gebaeude-Standorte finden, Pads registrieren und Gebaeude buendig setzen
	var placed_sites: Array[Dictionary] = [{"wx": vc.x, "wz": vc.z, "r": 2.4, "is_well": true}]
	var placed_buildings: Array[Dictionary] = []
	var village_beds: Array[Dictionary] = []
	var salt := 0x101
	var stall_count := 0
	var house_count := 0
	var smith_count := 0
	var butcher_count := 0
	var watchtower_count := 0
	var wizard_count := 0
	for b_id in building_ids:
		var is_stall := (b_id == "haus_marktstand")
		var site := _find_flat_building_site(
			generator, vc, b_id, placed_sites, biome_id, salt,
			8.4 if is_stall else 13.5,
			14.5 if is_stall else 68.0,
			10.6 if is_stall else 21.0,
			3.4 if is_stall else 4.6,
			is_stall
		)
		salt += 0x137
		var wx := float(site["wx"])
		var wz := float(site["wz"])
		var base_y := float(site["base_y"])
		var yaw_deg := float(site["yaw_deg"])
		var sz: Vector3 = site.get("sz", Vector3(6.0, 4.0, 6.0))
		var r_this := float(site.get("r", maxf(sz.x, sz.z) * 0.5))

		# Sanfte Gelaende-Anpassung (Pad) ohne Podest oder Kasten!
		generator.register_terrain_pad(wx, wz, sz.x * 0.5 + 1.5, sz.z * 0.5 + 1.5, yaw_deg, base_y, 7.5, 2.8, false)
		var b_node := _place_grounded_building(v_root, b_id, wx, wz, yaw_deg, base_y, 0.0, null, style)
		placed_sites.append({"wx": wx, "wz": wz, "r": r_this})
		if b_id == "haus_bauer":
			var pen_info := _build_farmhouse_pen(v_root, generator, wx, wz, base_y, yaw_deg, style, lm_key, biome_id, farmhouse_pens.size())
			var pc_v: Vector3 = pen_info.get("center", Vector3.ZERO) as Vector3
			placed_sites.append({"wx": pc_v.x, "wz": pc_v.z, "r": 5.2})
		var has_door := (b_node != null and b_node.has_meta("building_door") and b_node.get_meta("building_door") is BuildingDoor)
		var door_cfg: Dictionary = StructureCatalog.get_info(b_id).get("door", {})
		var b_xform := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), Vector3(wx, base_y, wz))
		var b_scale := b_node.scale if b_node != null else Vector3.ONE
		var door_local := Vector3(0.0, 0.0, sz.z * 0.5 + 1.1)
		if b_node != null and b_node.has_meta("door_front_local"):
			door_local = b_node.get_meta("door_front_local") as Vector3
		elif not door_cfg.is_empty():
			door_local = Vector3(float(door_cfg.get("x", 0.0)), 0.0, float(door_cfg.get("z", sz.z * 0.5)) + 1.8)
		var door_world := b_xform * (door_local * b_scale)
		var door_world_g := Vector3(door_world.x, generator.get_surface_height_smooth(door_world.x, door_world.z), door_world.z)
		var station_door_w := door_world_g
		if b_node != null and b_node.has_meta("station_door_local"):
			var sdl := b_xform * ((b_node.get_meta("station_door_local") as Vector3) * b_scale)
			station_door_w = Vector3(sdl.x, generator.get_surface_height_smooth(sdl.x, sdl.z), sdl.z)
		var w_pos_w := Vector3.ZERO
		var w_look_w := Vector3.ZERO
		var w_act := ""
		var w_pos_2_w := Vector3.ZERO
		var w_look_2_w := Vector3.ZERO
		var w_act_2 := ""
		var g_wps_w: Array[Vector3] = []
		if b_node != null and b_node.has_meta("work_action"):
			w_act = str(b_node.get_meta("work_action"))
			if b_node.has_meta("work_pos_local"):
				w_pos_w = b_xform * ((b_node.get_meta("work_pos_local") as Vector3) * b_scale)
			if b_node.has_meta("work_look_local"):
				w_look_w = b_xform * ((b_node.get_meta("work_look_local") as Vector3) * b_scale)
		if b_node != null and b_node.has_meta("work_action_2"):
			w_act_2 = str(b_node.get_meta("work_action_2"))
			if b_node.has_meta("work_pos_2_local"):
				w_pos_2_w = b_xform * ((b_node.get_meta("work_pos_2_local") as Vector3) * b_scale)
			if b_node.has_meta("work_look_2_local"):
				w_look_2_w = b_xform * ((b_node.get_meta("work_look_2_local") as Vector3) * b_scale)
		if b_node != null and b_node.has_meta("guard_waypoints_local"):
			for lp_v in (b_node.get_meta("guard_waypoints_local") as Array):
				if lp_v is Vector3:
					g_wps_w.append(b_xform * ((lp_v as Vector3) * b_scale))
		if b_node != null and b_node.has_meta("bed_slots_local"):
			for bs_v in (b_node.get_meta("bed_slots_local") as Array):
				if bs_v is Dictionary:
					var bs_d: Dictionary = bs_v
					var bl_pos := (bs_d.get("pos", Vector3.ZERO) as Vector3) * b_scale
					var bw_pos := b_xform * bl_pos
					var bw_yaw := yaw_deg + float(bs_d.get("yaw_deg", 0.0))
					village_beds.append({
						"pos": bw_pos,
						"yaw_deg": bw_yaw,
						"door_front": door_world_g,
						"building_id": b_id,
						"label": str(bs_d.get("label", b_id)),
						"assigned": false,
					})
		var market_stall_id := ""
		if is_stall:
			market_stall_id = "%s_stall_%d" % [lm_key, stall_count]
			populate_market_stall_goods(v_root, market_stall_id, Vector3(wx, base_y, wz), yaw_deg, lm_key)
			register_village_obstacle(lm_key, Vector3(wx, base_y, wz), 2.45, "market_stall", 2.15, 1.15, yaw_deg)
		var church_door_world := Vector3.ZERO
		var church_side_pos := Vector3.ZERO
		if b_id in ["haus_kirche_zwei_boegen", "wuestentempel"]:
			var cd_local := Vector3(float(door_cfg.get("x", 0.0)), 0.0, float(door_cfg.get("z", sz.z * 0.5)))
			church_door_world = b_xform * (cd_local * b_scale)
			church_door_world.y = generator.get_surface_height_smooth(church_door_world.x, church_door_world.z)
			var side_z := float(door_cfg.get("ramp_top_z", sz.z * 0.5 + 1.2)) + 0.65
			var cs_raw := b_xform * (Vector3(3.15, 0.0, side_z) * b_scale)
			church_side_pos = Vector3(cs_raw.x, generator.get_surface_height_smooth(cs_raw.x, cs_raw.z), cs_raw.z)
		var b_rec := {
			"village_key": lm_key,
			"biome": biome_id,
			"id": b_id,
			"modular": ModularBuildingSystem.BUILDING_ALLOWED_BIOMES.has(b_id),
			"pos": Vector3(wx, base_y, wz),
			"door_front": door_world,
			"station_door_front": station_door_w,
			"church_door_pos": church_door_world,
			"church_side_pos": church_side_pos,
			"market_stall_id": market_stall_id,
			"yaw_deg": yaw_deg,
			"slope_diff": float(site.get("slope_diff", 0.0)),
			"has_door": has_door,
			"work_pos": w_pos_w,
			"work_look_pos": w_look_w,
			"work_action": w_act,
			"work_pos_2": w_pos_2_w,
			"work_look_pos_2": w_look_2_w,
			"work_action_2": w_act_2,
			"guard_waypoints": g_wps_w,
		}
		village_buildings_meta.append(b_rec)
		placed_buildings.append(b_rec)
		if is_stall:
			stall_count += 1
		elif b_id == "haus_schmied":
			smith_count += 1
		elif b_id == "metzger":
			butcher_count += 1
		elif b_id == "wachturm":
			watchtower_count += 1
		elif b_id == "haus_zauberer":
			wizard_count += 1
		elif b_id in ["fachwerk_haus", "blockhaus_wald", "wuesten_karawanserei", "bauernhof_scheune", "haus_bauer", "iglu_begehbar"]:
			house_count += 1

	# 3) NACHDEM alle Pads registriert sind: Marktplatz-Pflaster & gelaendetreue Dorfwege (gestaffelte Hoehen gegen Z-Fighting!)
	_build_market_plaza(v_root, generator, vc, 8.6, style)
	var path_mat := _get_cobble_path_mat(style, "road")
	var path_segments: Array[Dictionary] = []
	var max_path_delta := 0.0
	var paths_root := Node3D.new()
	paths_root.name = "Dorfwege"
	v_root.add_child(paths_root)
	var main_door_pts: Array[Vector2] = []
	for bi in placed_buildings.size():
		var pb: Dictionary = placed_buildings[bi]
		var bid := str(pb["id"])
		var df: Vector3 = pb["door_front"]
		var df2 := Vector2(df.x, df.z)
		var vc2 := Vector2(vc.x, vc.z)
		var to_d := df2 - vc2
		var d_len := to_d.length()
		if d_len > 8.4:
			var rim2 := vc2 + (to_d / d_len) * 8.15
			var p_res := _build_terrain_path(paths_root, generator, "Dorfweg_%s_%d" % [bid, bi], rim2, df2, 2.0 if bid == "haus_marktstand" else 2.5, path_mat, 0.088)
			if p_res["node"] != null:
				max_path_delta = maxf(max_path_delta, float(p_res["max_vert_delta"]))
				path_segments.append({"start": rim2, "end": df2, "length": float(p_res["length"]), "id": bid})
		if bid != "haus_marktstand":
			main_door_pts.append(df2)
	# Verbindende Ring-/Querverbindung zwischen benachbarten Hauptgebaeuden (< 28 m)
	var spur_idx := 0
	for i in main_door_pts.size():
		var a := main_door_pts[i]
		var best_j := -1
		var best_d := 28.0
		for j in range(i + 1, main_door_pts.size()):
			var d_ab := a.distance_to(main_door_pts[j])
			if d_ab >= 6.0 and d_ab < best_d:
				best_d = d_ab
				best_j = j
		if best_j >= 0:
			var spur_elev := 0.070 - 0.005 * float(spur_idx % 3)
			var sp_res := _build_terrain_path(paths_root, generator, "Dorfweg_Spur_%d" % spur_idx, a, main_door_pts[best_j], 2.1, path_mat, spur_elev)
			if sp_res["node"] != null:
				max_path_delta = maxf(max_path_delta, float(sp_res["max_vert_delta"]))
				path_segments.append({"start": a, "end": main_door_pts[best_j], "length": float(sp_res["length"]), "id": "spur"})
				spur_idx += 1

	# 4) Hafen-Standort vorab pruefen (fuer Wegweiser "Hafen"), dann Props & Vorratstruhe sauber am Platzrand!
	var water_spot := _find_waterfront_pier_site(generator, vc.x, vc.z, 24.0, 104.0, 12.0, 14.0)
	var prop_stats := _populate_village_props(v_root, generator, vc, style, path_segments, placed_buildings, lm_key, water_spot)
	_add_village_loot_chest(v_root, generator, vc, style, lm_key, path_segments, prop_stats.get("prop_positions", []), placed_buildings)

	# 5) Berufsbezogene menschliche Dorfbewohner planen (KEINE Dorfzwerge! Pro Berufsgebaeude >= 1 Bewohner)
	var well_front := Vector3(vc.x + 2.8, generator.get_surface_height_smooth(vc.x + 2.8, vc.z + 2.8), vc.z + 2.8)
	var well_side := Vector3(vc.x - 3.6, generator.get_surface_height_smooth(vc.x - 3.6, vc.z + 2.0), vc.z + 2.0)
	var stall_wps: Array[Vector3] = []
	var smith_p := Vector3(vc.x + 6.0, well_y, vc.z + 3.0)
	var farm_p := Vector3(vc.x + 4.0, well_y, vc.z - 7.0)
	for pb in placed_buildings:
		var b_id := str(pb["id"])
		var dfp: Vector3 = pb["door_front"]
		var dfp_g := Vector3(dfp.x, generator.get_surface_height_smooth(dfp.x, dfp.z), dfp.z)
		if b_id == "haus_marktstand":
			stall_wps.append(dfp_g)
		elif b_id == "haus_schmied":
			smith_p = dfp_g
		elif b_id in ["bauernhof_scheune", "blockhaus_wald", "fachwerk_haus", "wuesten_karawanserei", "haus_bauer", "iglu_begehbar"]:
			farm_p = dfp_g
	var stall_b_fb := stall_wps[1] if stall_wps.size() > 1 else Vector3(vc.x - 5.0, well_y, vc.z + 4.2)

	var resident_defs: Array[Dictionary] = []
	var stall_seen := 0
	for pb in placed_buildings:
		var b_id := str(pb["id"])
		var dfp: Vector3 = pb["door_front"]
		var dfp_g := Vector3(dfp.x, generator.get_surface_height_smooth(dfp.x, dfp.z), dfp.z)
		var st_door: Vector3 = pb.get("station_door_front", dfp_g) as Vector3
		var wp_pos: Vector3 = pb.get("work_pos", Vector3.ZERO)
		var wp_look: Vector3 = pb.get("work_look_pos", Vector3.ZERO)
		var wp_act := str(pb.get("work_action", ""))
		if b_id == "haus_marktstand":
			var s_other := stall_wps[(stall_seen + 1) % maxi(1, stall_wps.size())] if not stall_wps.is_empty() else well_front
			var m_name := "Markthändler" if (stall_seen % 2 == 0) else "Krämerin"
			var m_prof := "markt_a" if (stall_seen % 2 == 0) else "markt_b"
			var m_gender := "male" if (stall_seen % 2 == 0) else "female"
			var m_wps := [st_door, well_front, s_other] if (stall_seen % 2 == 0) else [st_door, Vector3(vc.x, well_y, vc.z + 5.2), s_other]
			var m_home := wp_pos if (wp_act == "trade" and wp_pos != Vector3.ZERO) else dfp_g
			resident_defs.append({
				"role": "haendler", "name": m_name, "gender": m_gender, "dwarf": false,
				"wps": m_wps, "home": m_home, "work_pos": wp_pos, "work_look_pos": wp_look, "work_action": wp_act,
				"station_door_front": st_door, "merchant_profile": m_prof, "initial_water": 2, "stagger_idx": stall_seen,
				"market_stall_id": str(pb.get("market_stall_id", "")),
				"pref_bid": "haus_bauer",
			})
			stall_seen += 1
		elif b_id == "haus_schmied":
			var s_home := wp_pos if (wp_act == "smith" and wp_pos != Vector3.ZERO) else dfp_g
			resident_defs.append({
				"role": "schmied", "name": "Dorfschmied", "gender": "male", "dwarf": false,
				"wps": [dfp_g, well_front.lerp(dfp_g, 0.45), well_front], "home": s_home,
				"work_pos": wp_pos, "work_look_pos": wp_look, "work_action": wp_act,
				"station_door_front": dfp_g, "pref_bid": "haus_schmied",
			})
		elif b_id == "metzger":
			var b_home := wp_pos if (wp_act == "butcher" and wp_pos != Vector3.ZERO) else dfp_g
			resident_defs.append({
				"role": "metzger", "name": "Dorfmetzger", "gender": "male", "dwarf": false,
				"wps": [dfp_g, well_front, well_side], "home": b_home,
				"work_pos": wp_pos, "work_look_pos": wp_look, "work_action": wp_act,
				"station_door_front": dfp_g, "pref_bid": "metzger",
			})
		elif b_id == "haus_zauberer":
			var wp_pos_2: Vector3 = pb.get("work_pos_2", Vector3.ZERO)
			var wp_look_2: Vector3 = pb.get("work_look_pos_2", Vector3.ZERO)
			var wp_act_2 := str(pb.get("work_action_2", ""))
			var z_home := wp_pos if (wp_act == "brew" and wp_pos != Vector3.ZERO) else dfp_g
			var h_home := wp_pos_2 if (wp_act_2 == "brew" and wp_pos_2 != Vector3.ZERO) else dfp_g
			resident_defs.append({
				"role": "zauberer", "name": "Dorfzauberer", "gender": "male", "dwarf": false,
				"wps": [dfp_g, well_front, well_side], "home": z_home,
				"work_pos": wp_pos, "work_look_pos": wp_look, "work_action": wp_act,
				"station_door_front": dfp_g, "merchant_profile": "zauberer", "initial_water": 2, "stagger_idx": 0,
				"pref_bid": "haus_zauberer",
			})
			resident_defs.append({
				"role": "hexe", "name": "Dorfhexe", "gender": "female", "dwarf": false,
				"wps": [dfp_g, well_side, well_front], "home": h_home,
				"work_pos": wp_pos_2, "work_look_pos": wp_look_2, "work_action": wp_act_2,
				"station_door_front": dfp_g, "merchant_profile": "hexe", "initial_water": 1, "stagger_idx": 1,
				"pref_bid": "haus_zauberer",
			})
		elif b_id == "wachturm":
			var gwps_raw: Array = pb.get("guard_waypoints", [])
			var gwps: Array[Vector3] = []
			for gwp in gwps_raw:
				if gwp is Vector3:
					gwps.append(gwp as Vector3)
			if gwps.is_empty():
				gwps.append(dfp_g)
			resident_defs.append({
				"role": "wache", "name": "Dorfwache", "gender": "male", "dwarf": false,
				"wps": gwps, "home": gwps[0], "work_pos": Vector3.ZERO, "work_look_pos": Vector3.ZERO, "work_action": "",
				"pref_bid": "wachturm",
			})
		elif b_id in ["haus_kirche_zwei_boegen", "wuestentempel"]:
			# Kircheneingang IMMER frei: Tempelhueter steht seitlich neben dem Portal, niemals mittig in der Tuer!
			var h_side: Vector3 = pb.get("church_side_pos", Vector3.ZERO) as Vector3
			if h_side == Vector3.ZERO:
				var hy_rad := deg_to_rad(float(pb.get("yaw_deg", 0.0)))
				var h_right := Vector3(cos(hy_rad), 0.0, -sin(hy_rad))
				h_side = dfp_g + h_right * 3.15
				h_side.y = generator.get_surface_height_smooth(h_side.x, h_side.z)
			resident_defs.append({
				"role": "hueter", "name": "Tempelhüter", "gender": "male", "dwarf": false,
				"wps": [h_side, well_side], "home": h_side,
				"work_pos": h_side, "work_look_pos": well_pos_v, "work_action": "preach",
				"station_door_front": Vector3.ZERO, "pref_bid": "",
			})
		elif b_id == "windmuehle":
			resident_defs.append({"role": "mueller", "name": "Dorfmüller", "gender": "male", "dwarf": false, "wps": [dfp_g, well_front], "home": dfp_g, "work_pos": Vector3.ZERO, "work_look_pos": Vector3.ZERO, "work_action": "", "pref_bid": ""})

	# Buergermeister (Dorfleitung, nimmt Beschwerden entgegen & koordiniert Wachen) + Boden-Dorfwache + Baumeister (Step 5)
	var mayor_p := Vector3(vc.x + 3.2, generator.get_surface_height_smooth(vc.x + 3.2, vc.z - 2.6), vc.z - 2.6)
	var guard_patrol_a := Vector3(vc.x - 4.4, generator.get_surface_height_smooth(vc.x - 4.4, vc.z - 3.6), vc.z - 3.6)
	var guard_patrol_b := Vector3(vc.x + 4.4, generator.get_surface_height_smooth(vc.x + 4.4, vc.z + 3.8), vc.z + 3.8)
	var builder_p := Vector3(vc.x - 2.8, generator.get_surface_height_smooth(vc.x - 2.8, vc.z - 4.2), vc.z - 4.2)
	resident_defs.append({
		"role": "buergermeister", "name": "Bürgermeister", "gender": "male", "dwarf": false,
		"wps": [mayor_p, well_front, well_side, stall_b_fb], "home": mayor_p,
		"work_pos": mayor_p, "work_look_pos": well_pos_v, "work_action": "govern",
		"station_door_front": Vector3.ZERO, "pref_bid": "fachwerk_haus",
	})
	resident_defs.append({
		"role": "wache", "name": "Dorfplatz-Wache", "gender": "male", "dwarf": false,
		"wps": [guard_patrol_a, well_front, guard_patrol_b, well_side], "home": guard_patrol_a,
		"work_pos": Vector3.ZERO, "work_look_pos": Vector3.ZERO, "work_action": "",
		"pref_bid": "wachturm", "is_ground_guard": true,
	})
	resident_defs.append({
		"role": "baumeister", "name": "Dorfbaumeister", "gender": "male", "dwarf": false,
		"wps": [builder_p, smith_p.lerp(well_front, 0.55), well_side, farm_p], "home": builder_p,
		"work_pos": builder_p, "work_look_pos": well_pos_v, "work_action": "build",
		"station_door_front": Vector3.ZERO, "merchant_profile": "baumeister", "pref_bid": "fachwerk_haus",
	})
	resident_defs.append({"role": "bauer", "name": "Bauer", "gender": "male", "dwarf": false, "wps": [farm_p, well_side, stall_b_fb, well_front], "home": farm_p, "work_pos": Vector3.ZERO, "work_look_pos": Vector3.ZERO, "work_action": "", "pref_bid": "haus_bauer"})
	resident_defs.append({"role": "bauer", "name": "Bäuerin", "gender": "female", "dwarf": false, "wps": [well_side, farm_p, well_front, stall_b_fb], "home": well_side, "work_pos": Vector3.ZERO, "work_look_pos": Vector3.ZERO, "work_action": "", "pref_bid": "haus_bauer"})
	resident_defs.append({"role": "laternenmeisterin", "name": "Laternenmeisterin", "gender": "female", "dwarf": false, "wps": [well_front, well_side, mayor_p, stall_b_fb], "home": well_front, "work_pos": Vector3.ZERO, "work_look_pos": Vector3.ZERO, "work_action": "lantern", "pref_bid": "blockhaus_wald"})
	resident_defs.append({"role": "prediger", "name": "Gläubiger-Prediger", "gender": "male", "dwarf": false, "wps": [well_side, mayor_p, well_front], "home": well_side, "work_pos": Vector3.ZERO, "work_look_pos": Vector3.ZERO, "work_action": "preach", "pref_bid": "fachwerk_haus"})
	resident_defs.append({"role": "handwerker", "name": "Dorfhandwerker", "gender": "male", "dwarf": false, "wps": [well_side, well_front, smith_p.lerp(well_front, 0.55)], "home": well_side, "work_pos": Vector3.ZERO, "work_look_pos": Vector3.ZERO, "work_action": "", "pref_bid": "blockhaus_wald"})

	# Jedem Bewohner eindeutig ein freies Bett zuweisen (bevorzugt im eigenen Gebaeude!)
	var planned_residents := 0
	for ri in resident_defs.size():
		var rd: Dictionary = resident_defs[ri]
		var wps: Array = rd["wps"]
		var hp: Vector3 = rd.get("home", wps[0]) as Vector3
		var pref_bid := str(rd.get("pref_bid", ""))
		var chosen_bed: Dictionary = {}
		var chosen_bed_idx := -1
		if not pref_bid.is_empty():
			for bi in village_beds.size():
				if not bool(village_beds[bi]["assigned"]) and str(village_beds[bi]["building_id"]) == pref_bid:
					village_beds[bi]["assigned"] = true
					chosen_bed = village_beds[bi]
					chosen_bed_idx = bi
					break
		if chosen_bed.is_empty():
			for bi in village_beds.size():
				if not bool(village_beds[bi]["assigned"]):
					village_beds[bi]["assigned"] = true
					chosen_bed = village_beds[bi]
					chosen_bed_idx = bi
					break
		village_resident_plans.append({
			"plan_key": "%s_res_%d" % [lm_key, ri],
			"village_key": lm_key,
			"village_center": vc,
			"role_id": str(rd["role"]),
			"display_name": str(rd["name"]),
			"gender": str(rd.get("gender", "male")),
			"home_pos": hp,
			"waypoints": wps,
			"is_dwarf": bool(rd["dwarf"]),
			"is_ground_guard": bool(rd.get("is_ground_guard", false)),
			"style": style,
			"work_pos": rd.get("work_pos", Vector3.ZERO) as Vector3,
			"work_look_pos": rd.get("work_look_pos", Vector3.ZERO) as Vector3,
			"work_action": str(rd.get("work_action", "")),
			"station_door_front": rd.get("station_door_front", Vector3.ZERO) as Vector3,
			"merchant_profile": str(rd.get("merchant_profile", "")),
			"market_stall_id": str(rd.get("market_stall_id", "")),
			"initial_water": int(rd.get("initial_water", 0)),
			"stagger_idx": int(rd.get("stagger_idx", 0)),
			"home_building_id": str(chosen_bed.get("building_id", pref_bid)),
			"bed_id": ("%s_bed_%d" % [lm_key, chosen_bed_idx]) if chosen_bed_idx >= 0 else "",
			"bed_pos": chosen_bed.get("pos", Vector3.ZERO) as Vector3,
			"bed_yaw_deg": float(chosen_bed.get("yaw_deg", 0.0)),
			"bed_door_front": chosen_bed.get("door_front", Vector3.ZERO) as Vector3,
			"well_pos": well_pos_v,
			"well_stand_pos": well_stand_p,
			"well_radius": 1.95,
		})
		planned_residents += 1

	village_plaza_meta.append({
		"village_key": lm_key,
		"center": vc,
		"radius": 8.6,
		"stall_count": stall_count,
		"house_count": house_count,
		"smith_count": smith_count,
		"butcher_count": butcher_count,
		"watchtower_count": watchtower_count,
		"wizard_count": wizard_count,
		"bed_count": village_beds.size(),
		"path_count": path_segments.size(),
		"max_path_vert_delta": max_path_delta,
		"lantern_count": int(prop_stats["lantern_count"]),
		"bench_count": int(prop_stats["bench_count"]),
		"signpost_count": int(prop_stats["signpost_count"]),
		"fence_count": int(prop_stats["fence_count"]),
		"crate_count": int(prop_stats["crate_count"]),
		"prop_count": int(prop_stats["prop_count"]),
		"resident_plan_count": planned_residents,
	})

	village_centers.append(Vector2(vc.x, vc.z))
	village_count += 1
	var lm := Vector3(vc.x, well_y + 1.8, vc.z + 5.0)
	if is_starter:
		landmarks["dorf"] = lm
	landmarks[lm_key] = lm

	var c_info := cell_info if not cell_info.is_empty() else generator.get_macro_cell_info(vc.x, vc.z)
	var cell_key := "%d,%d" % [int(c_info.get("cell_x", 0)), int(c_info.get("cell_z", 0))]
	var s_tier := int(c_info.get("size_tier", 0))
	villages_by_cell[cell_key] = int(villages_by_cell.get(cell_key, 0)) + 1
	village_tier_counts[s_tier] = int(village_tier_counts.get(s_tier, 0)) + 1
	village_metadata[lm_key] = {
		"biome": biome_id,
		"size_tier": s_tier,
		"size_name": str(c_info.get("size_name", "Klein")),
		"max_villages": int(c_info.get("max_villages", 1)),
		"cell_key": cell_key,
	}

	# Automatische Fischerhuette + Steg, wenn ein echtes Gewaesser in der Naehe ist!
	if bool(water_spot.get("found", false)):
		_build_fisherman_hut_and_pier(v_root, generator, water_spot["land_pos"], water_spot["water_dir"], style, 12.0, false, water_spot.get("shore_profile", {}))
	return lm_key


func _place_extra_villages_in_cell(generator: TerrainGenerator, cell: Dictionary, already_placed: int, max_v: int) -> int:
	var bid := int(cell["biome"])
	var cell_x := int(cell["cell_x"])
	var cell_z := int(cell["cell_z"])
	var center_wx := float(cell["center_wx"])
	var center_wz := float(cell["center_wz"])
	var min_sep := maxf(400.0, float(cell["min_village_sep_m"]))
	var placed := already_placed
	if placed >= max_v:
		return placed

	var base_h := WorldSeed.hash_2d(cell_x, cell_z, generator.world_seed.master_hash ^ 0x56494C4C)
	var base_ang := float(posmod(base_h, 360)) * (PI / 180.0)
	if already_placed > 0 and village_centers.size() > 0:
		var last_v := village_centers[village_centers.size() - 1]
		base_ang = atan2(last_v.y - center_wz, last_v.x - center_wx)

	var radii: Array = [0.0, 120.0] if max_v == 1 else ([380.0, 560.0, 740.0] if max_v == 2 else [520.0, 680.0, 840.0])
	var sector_count := maxi(1, max_v)
	var candidates: Array[Vector2] = []
	for s_idx in sector_count:
		var s_ang := base_ang + (TAU / float(sector_count)) * float(s_idx + (1 if already_placed > 0 else 0))
		for r_item in radii:
			var r_val: float = float(r_item)
			candidates.append(Vector2(center_wx + cos(s_ang) * r_val, center_wz + sin(s_ang) * r_val))
	# Extra Zwischenwinkel als Fallback bei Kuesten-/Wasserzellen
	for k in 16:
		var f_ang := base_ang + (TAU / 16.0) * float(k)
		for r_item in [240.0, 460.0, 680.0, 900.0]:
			var r_val: float = float(r_item)
			candidates.append(Vector2(center_wx + cos(f_ang) * r_val, center_wz + sin(f_ang) * r_val))

	var scored_cands: Array[Dictionary] = []
	for pt in candidates:
		if not _is_far_from_villages(pt.x, pt.y, min_sep):
			continue
		var mc := generator.get_macro_cell_info(pt.x, pt.y)
		if int(mc["cell_x"]) != cell_x or int(mc["cell_z"]) != cell_z:
			continue
		var col := generator.get_column_info(int(floor(pt.x)), int(floor(pt.y)))
		if int(col["biome"]) != bid:
			continue
		var sy := float(col["surface_y"])
		if sy < float(TerrainGenerator.SEA_LEVEL) + 2.2:
			continue
		var min_y24 := sy
		var max_y24 := sy
		var card_offs: Array[Vector2] = [
			Vector2(-12.0, 0.0),
			Vector2(12.0, 0.0),
			Vector2(0.0, -12.0),
			Vector2(0.0, 12.0),
		]
		for off_v in card_offs:
			var hs := float(generator.get_column_info(int(floor(pt.x + off_v.x)), int(floor(pt.y + off_v.y)))["surface_y_f"])
			min_y24 = minf(min_y24, hs)
			max_y24 = maxf(max_y24, hs)
		var flat_span := max_y24 - min_y24
		if min_y24 < float(TerrainGenerator.SEA_LEVEL) + 1.2:
			flat_span += 12.0
		scored_cands.append({"pt": pt, "sy": sy, "span": flat_span})
	scored_cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["span"]) < float(b["span"])
	)
	for cand in scored_cands:
		if placed >= max_v:
			break
		var pt: Vector2 = cand["pt"]
		if not _is_far_from_villages(pt.x, pt.y, min_sep):
			continue
		if _avoid_spawn_pos != Vector3.INF and not has_starter_village and pt.distance_to(Vector2(_avoid_spawn_pos.x, _avoid_spawn_pos.z)) < 260.0:
			continue
		_build_village_at(generator, bid, Vector3(pt.x, float(cand["sy"]), pt.y), false, placed + 1, cell)
		placed += 1
	return placed


func _place_all_biome_villages(generator: TerrainGenerator, spawn_pos: Vector3, force_starter_village: bool = false) -> void:
	# 1) Startdorf nur in ~20 % der Seeds direkt nahe Spawn (deterministisch per WorldSeed!)
	var spawn_starter := force_starter_village or should_spawn_starter_village(generator)
	has_starter_village = spawn_starter
	var start_cell := generator.get_macro_cell_by_grid(0, 0)
	var start_bid := int(start_cell["biome"])
	var start_max_v := int(start_cell["max_villages"])
	if spawn_starter:
		var starter_site := _find_flat_spot(generator, spawn_pos, 56.0, 340.0, 18.0, 14.0, 14.0, 0.0, start_bid)
		var starter_pos: Vector3 = starter_site["pos"]
		if not bool(starter_site.get("valid", false)):
			starter_site = _find_flat_spot(generator, spawn_pos, 56.0, 340.0, 18.0, 14.0, 14.0)
			starter_pos = starter_site["pos"]
		_build_village_at(generator, start_bid, starter_pos, true, 1, start_cell)
		if start_max_v > 1:
			_place_extra_villages_in_cell(generator, start_cell, 1, start_max_v)
	elif start_max_v > 1:
		_place_extra_villages_in_cell(generator, start_cell, 0, start_max_v - 1)

	# 2) Makro-Gitter [-5..5] x [-5..5] nach naechster Zelle je weiterem Oberflaechen-Biom durchsuchen
	var allowed_biomes := VillageBiomeStyles.get_all_village_biomes()
	var best_cell_for_biome: Dictionary = {}
	var best_dist_for_biome: Dictionary = {}
	for cz in range(-5, 6):
		for cx in range(-5, 6):
			if cx == 0 and cz == 0:
				continue
			var cell := generator.get_macro_cell_by_grid(cx, cz)
			var bid := int(cell["biome"])
			if bid == start_bid or bid == TerrainGenerator.BIOME_OCEAN or not (bid in allowed_biomes):
				continue
			var dist := Vector2(float(cell["center_wx"]) - spawn_pos.x, float(cell["center_wz"]) - spawn_pos.z).length()
			if not best_dist_for_biome.has(bid) or dist < float(best_dist_for_biome[bid]):
				best_dist_for_biome[bid] = dist
				best_cell_for_biome[bid] = cell

	for bid in allowed_biomes:
		if not best_cell_for_biome.has(bid):
			continue
		var cell: Dictionary = best_cell_for_biome[bid]
		var max_v := int(cell["max_villages"])
		_place_extra_villages_in_cell(generator, cell, 0, max_v)

	# Fallback fuer /tp dorf, wenn in diesem Seed kein Startdorf direkt am Spawn steht
	if not landmarks.has("dorf"):
		var best_k := ""
		var best_d := 1e18
		for lk in landmarks.keys():
			var lks := str(lk)
			if lks.begins_with("dorf_"):
				var lv: Vector3 = landmarks[lk]
				var dv := Vector2(lv.x - spawn_pos.x, lv.z - spawn_pos.z).length()
				if dv < best_d:
					best_d = dv
					best_k = lks
		if not best_k.is_empty():
			landmarks["dorf"] = landmarks[best_k]


func _analyze_shore_profile(generator: TerrainGenerator, wx: float, wz: float, wd: Vector3, max_d: float = 28.0) -> Dictionary:
	var d_flut := max_d
	var d_mid := max_d
	var d_ebbe := max_d
	var d_deep := max_d
	var got_flut := false
	var got_mid := false
	var got_ebbe := false
	var got_deep := false
	var d := 0.0
	while d <= max_d + 0.01:
		var px := wx + wd.x * d
		var pz := wz + wd.z * d
		var py := float(generator.get_column_info(int(floor(px)), int(floor(pz)))["surface_y_f"])
		if not got_flut and py < 66.0:
			d_flut = d
			got_flut = true
		if not got_mid and py < 64.0:
			d_mid = d
			got_mid = true
		if not got_ebbe and py < 62.0:
			d_ebbe = d
			got_ebbe = true
		if not got_deep and py <= 60.8:
			d_deep = d
			got_deep = true
		d += 1.0
	var shore_type := "bank" if d_mid <= 6.5 else "beach"
	return {
		"d_flut": d_flut,
		"d_mid": d_mid,
		"d_ebbe": d_ebbe,
		"d_deep": d_deep,
		"shore_type": shore_type,
	}


func _find_waterfront_pier_site(
	generator: TerrainGenerator,
	origin_x: float,
	origin_z: float,
	min_r: float,
	max_r: float,
	pier_len: float = 14.0,
	step_r: float = 10.0
) -> Dictionary:
	var best := {"found": false, "score": 999999.0}
	var sea := float(TerrainGenerator.SEA_LEVEL)
	var max_d := 3.4 + pier_len
	var r := min_r
	while r <= max_r:
		var ang_cnt := 1 if r <= 0.01 else 12
		for i in ang_cnt:
			var ang := float(i) * (TAU / float(ang_cnt))
			var wx := origin_x + cos(ang) * r
			var wz := origin_z + sin(ang) * r
			var lsy := float(generator.get_column_info(int(floor(wx)), int(floor(wz)))["surface_y_f"])
			if lsy < PIER_MIN_DECK_Y - 0.65 or lsy > sea + 4.8:
				continue
			for h_idx in 8:
				var h_ang := float(h_idx) * (TAU / 8.0)
				var wd := Vector3(cos(h_ang), 0.0, sin(h_ang))
				# Schneller Vorab-Check: Spitze muss tief unter Wasser sein (verwirft ~98 % Binnenland sofort!)
				var tip_p := Vector3(wx, 0.0, wz) + wd * max_d
				var tip_y := float(generator.get_column_info(int(floor(tip_p.x)), int(floor(tip_p.z)))["surface_y_f"])
				if tip_y > sea - 1.4:
					continue
				var side := Vector3(-wd.z, 0.0, wd.x)
				var pier_y := maxf(PIER_MIN_DECK_Y, lsy + 0.08)

				# 1) Huetten-Grundflaeche: Mitte/Rueckseite trocken ueber Wasser, vordere Uferkante auf trockenem Strand
				var hut_ok := true
				var h_min := 9999.0
				var h_max := -9999.0
				for fwd_off in [-2.6, 0.0, 2.0]:
					var min_req_y := (sea + 0.35) if float(fwd_off) > 0.5 else (sea + 1.0)
					for lat_off in [-2.3, 0.0, 2.3]:
						var hp := Vector3(wx, 0.0, wz) + wd * float(fwd_off) + side * float(lat_off)
						var h_y := float(generator.get_column_info(int(floor(hp.x)), int(floor(hp.z)))["surface_y_f"])
						if h_y < min_req_y:
							hut_ok = false
							break
						h_min = minf(h_min, h_y)
						h_max = maxf(h_max, h_y)
					if not hut_ok:
						break
				if not hut_ok or (h_max - h_min) > 2.4:
					continue

				# 2) Gesamter Steg-Korridor (Breite ±1.2 m) darf nicht vom Boden geschnitten werden
				#    und muss ab ~7.5 m bis zur Spitze komplett im offenen Wasser liegen!
				var pier_ok := true
				var d := 3.4
				while d <= max_d + 0.01:
					for lat_off in [-1.2, 0.0, 1.2]:
						var pp := Vector3(wx, 0.0, wz) + wd * d + side * float(lat_off)
						var py := float(generator.get_column_info(int(floor(pp.x)), int(floor(pp.z)))["surface_y_f"])
						if py > pier_y - 0.35:
							pier_ok = false
							break
						if d >= maxf(7.5, pier_len * 0.50) and py > sea - 0.45:
							pier_ok = false
							break
						if d >= max_d - 1.5 and lat_off == 0.0:
							tip_y = minf(tip_y, py)
					if not pier_ok:
						break
					d += 2.0
				if not pier_ok or tip_y > sea - 1.4:
					continue

				# 3) Uferprofil analysieren -> kompakte Uferkante (Wasser direkt unter Veranda) stark bevorzugen!
				var profile := _analyze_shore_profile(generator, wx, wz, wd, 28.0)
				var d_mid := float(profile["d_mid"])
				var bank_bonus := -22.0 if d_mid <= 6.5 else maxf(0.0, d_mid - 6.5) * 1.6
				var score := (h_max - h_min) * 5.0 + maxf(0.0, pier_y - PIER_MIN_DECK_Y) * 2.5 + r * 0.015 + (tip_y - (sea - 4.0)) * 0.4 + bank_bonus
				if score < float(best["score"]):
					best = {
						"found": true,
						"land_pos": Vector3(wx, lsy, wz),
						"water_dir": wd,
						"yaw_deg": rad_to_deg(atan2(wd.x, wd.z)),
						"pier_y": pier_y,
						"tip_seabed_y": tip_y,
						"score": score,
						"shore_profile": profile,
					}
					if str(profile["shore_type"]) == "bank" and (h_max - h_min) <= 1.4 and tip_y <= sea - 1.6 and pier_y <= PIER_MIN_DECK_Y + 0.90:
						return best
		r += step_r
	return best


func _add_local_box(parent: Node3D, node_name: String, sz: Vector3, pos: Vector3, mat: Material, with_col: bool = true, label: String = "Fischerhütte") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if with_col:
		_add_box_collider(mi, sz, true, label)
	parent.add_child(mi)
	return mi


func _add_pier_stair_flight(
	pier_node: Node3D,
	local_x: float,
	width: float,
	z_start: float,
	y_start: float,
	z_end: float,
	y_end: float,
	deck_mat: Material,
	timber_mat: Material,
	node_prefix: String
) -> void:
	var run := z_end - z_start
	var drop := y_start - y_end
	var slope_l := sqrt(run * run + drop * drop)
	# +X rotation: local +Z sinks by -sin(tilt_x) -> positive tilt_x lowers +Z!
	var tilt_x := atan2(drop, run)
	var thick := 0.14
	var top_mid := Vector3(local_x, (y_start + y_end) * 0.5, (z_start + z_end) * 0.5)
	var c_pos := top_mid - Vector3(0.0, cos(tilt_x), sin(tilt_x)) * (thick * 0.5)
	var flight_grp := Node3D.new()
	flight_grp.name = node_prefix + "_Group"
	pier_node.add_child(flight_grp)

	# Unsichtbarer glatter Rampen-Collider -> kein Hängenbleiben an Stufen!
	var col_sb := StaticBody3D.new()
	col_sb.name = node_prefix + "_RampCollider"
	col_sb.position = c_pos
	col_sb.rotation.x = tilt_x
	col_sb.set_meta("village_structure", true)
	col_sb.set_meta("structure_label", "Bootssteg-Treppe")
	ModularBuildingSystem.make_breakable_part(flight_grp, col_sb, "Bootssteg-Treppe", 3, "holzbretter", 2)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, thick, slope_l)
	cs.shape = bs
	col_sb.add_child(cs)
	flight_grp.add_child(col_sb)

	# Sichtbare Treppenwangen (Stringers)
	for sx_v in [-width * 0.46, width * 0.46]:
		var sx := float(sx_v)
		var st := _add_local_box(flight_grp, node_prefix + "_Stringer", Vector3(0.11, 0.20, slope_l + 0.12), c_pos + Vector3(sx, -0.02, 0.0), timber_mat, false, "Holzsteg")
		st.rotation.x = tilt_x

	# Sichtbare Holzstufen entlang der Rampe
	var step_cnt := maxi(4, int(ceil(absf(drop) / 0.24)))
	for i in step_cnt:
		var t := (float(i) + 0.5) / float(step_cnt)
		var sz_p := lerpf(z_start, z_end, t)
		var sy_p := lerpf(y_start, y_end, t) - 0.06
		_add_local_box(flight_grp, node_prefix + "_Step", Vector3(width - 0.08, 0.08, (absf(run) / float(step_cnt)) + 0.08), Vector3(local_x, sy_p, sz_p), deck_mat, false, "Holzsteg")

	# Ausseres Handlauf-Gelaender an der Treppe
	var rail_x := local_x - width * 0.46
	var hr_mid := top_mid + Vector3(rail_x - local_x, 0.90, 0.0)
	var hr := _add_local_box(flight_grp, node_prefix + "_Handrail", Vector3(0.08, 0.08, slope_l + 0.14), hr_mid, timber_mat, false, "Holzsteg")
	hr.rotation.x = tilt_x
	_add_local_box(flight_grp, node_prefix + "_PostStart", Vector3(0.10, 0.98, 0.10), Vector3(rail_x, y_start + 0.45, z_start + 0.08), timber_mat, false, "Holzsteg")
	_add_local_box(flight_grp, node_prefix + "_PostEnd", Vector3(0.10, 0.98, 0.10), Vector3(rail_x, y_end + 0.45, z_end - 0.08), timber_mat, false, "Holzsteg")


func _build_fisherman_hut_and_pier(
	parent: Node3D,
	generator: TerrainGenerator,
	land_pos: Vector3,
	water_dir: Vector3,
	style: Dictionary,
	pier_len: float = 14.0,
	with_boat: bool = false,
	shore_profile: Dictionary = {}
) -> Node3D:
	var wd := Vector3(water_dir.x, 0.0, water_dir.z)
	if wd.length() < 0.01:
		wd = Vector3(0.0, 0.0, 1.0)
	wd = wd.normalized()
	var yaw_deg := rad_to_deg(atan2(wd.x, wd.z))
	var side_vec := Vector3(-wd.z, 0.0, wd.x)

	var land_y := float(generator.get_column_info(int(floor(land_pos.x)), int(floor(land_pos.z)))["surface_y_f"])
	# Sanftes Pad nur unter der Landseite, Meeresboden bleibt unangetastet!
	var pad_target := minf(land_y, PIER_MIN_DECK_Y + 1.2)
	generator.register_terrain_pad(land_pos.x, land_pos.z, 3.0, 2.8, yaw_deg, pad_target, 3.8, 0.0, true)

	# Boden/Steg liegen IMMER oberhalb der maximalen Flut (66.0 + 0.20 Wellenmesh -> >= 66.85 m)
	var pier_y := maxf(PIER_MIN_DECK_Y, land_y + 0.08)

	var hut := Node3D.new()
	hut.name = "Fischerhuette"
	hut.position = Vector3(land_pos.x, pier_y, land_pos.z)
	hut.rotation_degrees.y = yaw_deg

	var sk := str(style.get("key", "default"))
	var wood_tint: Color = style.get("hut_wood", Color(0.76, 0.62, 0.46)).lerp(Color.WHITE, 0.44)
	var wood_mat := _get_wood_planks_mat("hut_" + sk, wood_tint, 0.58)
	var timber_mat := _get_oak_timber_mat("hut_" + sk, wood_tint.darkened(0.18), 0.72)
	var roof_mat := _get_roof_mat(style, "hut_roof", 0.48)
	var pile_mat := _get_bark_pile_mat()
	var wall_mat := _make_pbr_mat(
		"hut_wall_" + sk,
		"res://assets/textures/pbr/sandstone_diff.jpg" if bool(style.get("use_sandstone", false)) else "res://assets/models/buildings/haus_schmied_fachwerk_plaster_diff.jpg",
		"res://assets/textures/pbr/sandstone_nor.jpg" if bool(style.get("use_sandstone", false)) else "res://assets/models/buildings/haus_schmied_fachwerk_plaster_nor.jpg",
		"res://assets/textures/pbr/sandstone_rough.jpg" if bool(style.get("use_sandstone", false)) else "res://assets/models/buildings/haus_schmied_fachwerk_plaster_rough.png",
		Color(0.95, 0.85, 0.70) if bool(style.get("use_sandstone", false)) else style.get("wall_tint", Color(0.94, 0.90, 0.84)),
		0.92, 0.0, 0.46
	)
	var iron_mat := _bunker_rust_mat if _bunker_rust_mat != null else _bunker_metal_mat
	var glass_mat := _bunker_glass_mat

	# Begehbarer Boden & Veranda (+Z = Wasserseite), oben exakt auf y = 0.0
	_add_local_box(hut, "HutFloor", Vector3(4.6, 0.22, 4.2), Vector3(0.0, -0.11, -0.4), wood_mat, true, "Fischerhütte")
	_add_local_box(hut, "VerandaDeck", Vector3(4.6, 0.22, 1.8), Vector3(0.0, -0.11, 2.5), wood_mat, true, "Fischerhütte")

	# Robustes Holz-Stelzenwerk + Querstreben unter der Huette
	for sx_v in [-2.05, 2.05]:
		var sx := float(sx_v)
		for sz_v in [-2.25, 1.50, 3.15]:
			var sz := float(sz_v)
			var stilt := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.15
			sm.bottom_radius = 0.18
			sm.height = 6.8
			stilt.mesh = sm
			stilt.material_override = pile_mat
			stilt.position = Vector3(sx, -3.50, sz)
			hut.add_child(stilt)
		_add_local_box(hut, "StiltTie", Vector3(0.14, 0.20, 5.6), Vector3(sx, -0.26, 0.45), timber_mat, false, "Fischerhütte")
	_add_local_box(hut, "StiltCrossF", Vector3(4.3, 0.18, 0.14), Vector3(0.0, -1.05, 3.15), timber_mat, false, "Fischerhütte")

	# Hohler begehbarer Innenraum (4 duenne Waende, Fronttuer 1.40 x 2.25 m offen!)
	_add_local_box(hut, "WallBack", Vector3(4.6, 2.65, 0.22), Vector3(0.0, 1.325, -2.39), wall_mat, true, "Fischerhütte")
	_add_local_box(hut, "WallLeft", Vector3(0.22, 2.65, 4.2), Vector3(-2.19, 1.325, -0.4), wall_mat, true, "Fischerhütte")
	_add_local_box(hut, "WallRight", Vector3(0.22, 2.65, 4.2), Vector3(2.19, 1.325, -0.4), wall_mat, true, "Fischerhütte")
	_add_local_box(hut, "WallFrontL", Vector3(1.60, 2.65, 0.22), Vector3(-1.50, 1.325, 1.59), wall_mat, true, "Fischerhütte")
	_add_local_box(hut, "WallFrontR", Vector3(1.60, 2.65, 0.22), Vector3(1.50, 1.325, 1.59), wall_mat, true, "Fischerhütte")
	_add_local_box(hut, "WallFrontLintel", Vector3(1.44, 0.40, 0.22), Vector3(0.0, 2.45, 1.59), wall_mat, true, "Fischerhütte")

	# Echtes Fachwerk: Eckpfosten, Schwellbalken, Traufbalken & Tuerrahmen
	for cx_v in [-2.22, 2.22]:
		var cx := float(cx_v)
		for cz_v in [-2.42, 1.62]:
			var cz := float(cz_v)
			_add_local_box(hut, "CornerPost", Vector3(0.24, 2.74, 0.24), Vector3(cx, 1.36, cz), timber_mat, false, "Fischerhütte")
	for by_v in [0.09, 2.62]:
		var by := float(by_v)
		_add_local_box(hut, "SillX_F", Vector3(4.74, 0.16, 0.26), Vector3(0.0, by, 1.62), timber_mat, false, "Fischerhütte")
		_add_local_box(hut, "SillX_B", Vector3(4.74, 0.16, 0.26), Vector3(0.0, by, -2.42), timber_mat, false, "Fischerhütte")
		_add_local_box(hut, "SillZ_L", Vector3(0.26, 0.16, 4.30), Vector3(-2.22, by, -0.40), timber_mat, false, "Fischerhütte")
		_add_local_box(hut, "SillZ_R", Vector3(0.26, 0.16, 4.30), Vector3(2.22, by, -0.40), timber_mat, false, "Fischerhütte")
	# Tuerzarge
	for dx_v in [-0.73, 0.73]:
		_add_local_box(hut, "DoorJamb", Vector3(0.11, 2.28, 0.28), Vector3(float(dx_v), 1.14, 1.60), timber_mat, false, "Fischerhütte")
	_add_local_box(hut, "DoorHeader", Vector3(1.58, 0.12, 0.30), Vector3(0.0, 2.28, 1.60), timber_mat, false, "Fischerhütte")

	# Gerahmte Fenster links & rechts mit warmem Glas & Fensterlaeden
	for s_v in [-1.0, 1.0]:
		var s := float(s_v)
		var wx := s * 2.31
		_add_local_box(hut, "WinGlass", Vector3(0.06, 0.72, 0.86), Vector3(wx, 1.48, -0.40), glass_mat, false, "Fischerhütte")
		_add_local_box(hut, "WinSill", Vector3(0.18, 0.08, 1.08), Vector3(wx + s * 0.04, 1.09, -0.40), timber_mat, false, "Fischerhütte")
		_add_local_box(hut, "WinTop", Vector3(0.16, 0.08, 1.06), Vector3(wx + s * 0.03, 1.87, -0.40), timber_mat, false, "Fischerhütte")
		for sz_v in [-0.94, 0.14]:
			_add_local_box(hut, "WinShutter", Vector3(0.06, 0.76, 0.24), Vector3(wx + s * 0.02, 1.48, float(sz_v)), wood_mat, false, "Fischerhütte")

	# Zweiflaechiges ueberstehendes Satteldach mit Firstbalken & Giebel-Dreieck
	_add_pitched_roof(hut, Vector3(0.0, 2.66, -0.40), 5.65, 5.20, 1.72, roof_mat, timber_mat, wood_mat, "HutRoof")

	# Veranda-Vordach + Stuetzpfosten + seitliches Gelaender
	for vx_v in [-2.08, 2.08]:
		var vx := float(vx_v)
		_add_local_box(hut, "VerandaPost", Vector3(0.16, 2.28, 0.16), Vector3(vx, 1.14, 3.16), timber_mat, false, "Fischerhütte")
		_add_local_box(hut, "VerandaRail", Vector3(0.10, 0.09, 1.60), Vector3(vx, 0.92, 2.40), timber_mat, false, "Fischerhütte")
	var awning := _add_local_box(hut, "VerandaAwning", Vector3(5.20, 0.12, 1.98), Vector3(0.0, 2.38, 2.52), roof_mat, false, "Fischerhütte")
	awning.rotation.x = 0.24
	_add_local_box(hut, "VerandaBeam", Vector3(4.56, 0.14, 0.16), Vector3(0.0, 2.22, 3.16), timber_mat, false, "Fischerhütte")

	# Innenraum-Einrichtung seitlich (Durchgang & Mitte komplett frei!)
	_add_local_box(hut, "HutTable", Vector3(1.25, 0.10, 0.72), Vector3(-1.35, 0.74, -1.78), wood_mat, true, "Fischerhütte")
	for lx_v in [-1.85, -0.85]:
		_add_local_box(hut, "TableLeg", Vector3(0.10, 0.70, 0.56), Vector3(float(lx_v), 0.35, -1.78), timber_mat, false, "Fischerhütte")
	_add_local_box(hut, "HutCrateIn", Vector3(0.70, 0.60, 0.70), Vector3(1.55, 0.30, -1.78), _bunker_crate_mat, true, "Fischerhütte")
	_add_local_box(hut, "VerandaCrate", Vector3(0.65, 0.55, 0.65), Vector3(1.75, 0.275, 2.75), _bunker_crate_mat, true, "Fischerhütte")
	# Holzfass auf Veranda
	var barrel := MeshInstance3D.new()
	var brm := CylinderMesh.new()
	brm.top_radius = 0.24
	brm.bottom_radius = 0.26
	brm.height = 0.72
	brm.radial_segments = 12
	barrel.mesh = brm
	barrel.material_override = wood_mat
	barrel.position = Vector3(-1.68, 0.36, 2.78)
	hut.add_child(barrel)
	for bh_v in [0.16, 0.56]:
		var hoop := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.265
		hm.bottom_radius = 0.265
		hm.height = 0.05
		hm.radial_segments = 12
		hoop.mesh = hm
		hoop.material_override = iron_mat
		hoop.position = Vector3(-1.68, float(bh_v), 2.78)
		hut.add_child(hoop)

	# Interaktive E-Tuer Richtung Steg (+Z)
	var door := BuildingDoor.new()
	door.name = "BuildingDoor"
	door.position = Vector3(0.0, 0.0, 1.59)
	door.setup("Fischerhütten-Tür", 1.38, 2.22, false, 98.0, style)
	hut.add_child(door)
	hut.set_meta("building_door", door)
	building_doors.append(door)

	# Seitliche Holzrampe auf der trockeneren/hoeheren Landseite (exakte Godot-Achse local +X = (wd.z, 0, -wd.x)!)
	var right_vec := Vector3(wd.z, 0.0, -wd.x)
	var probe_z := 2.4
	var p_left_w := land_pos - right_vec * 4.6 + wd * probe_z
	var p_right_w := land_pos + right_vec * 4.6 + wd * probe_z
	var g_left := float(generator.get_column_info(int(floor(p_left_w.x)), int(floor(p_left_w.z)))["surface_y_f"])
	var g_right := float(generator.get_column_info(int(floor(p_right_w.x)), int(floor(p_right_w.z)))["surface_y_f"])
	var sx_sign := -1.0 if g_left >= g_right else 1.0
	var side_g_y := maxf(g_left, g_right)
	var sea_f := float(TerrainGenerator.SEA_LEVEL)
	var rear_w := land_pos - wd * 4.6
	var rear_g_y := float(generator.get_column_info(int(floor(rear_w.x)), int(floor(rear_w.z)))["surface_y_f"])
	if side_g_y < sea_f + 1.2 and rear_g_y >= sea_f + 1.0:
		var r_drop := pier_y - rear_g_y
		if r_drop > 0.14:
			var r_run := clampf(r_drop * 2.2, 1.8, 3.8)
			var r_end_drop := r_drop + 0.28
			var r_slope_l := sqrt(r_run * r_run + r_end_drop * r_end_drop)
			var tilt_x := -atan2(r_end_drop, r_run)
			var r_thick := 0.16
			var r_top_mid := Vector3(0.0, -r_end_drop * 0.5, -2.50 - r_run * 0.5)
			var r_c_pos := r_top_mid - Vector3(0.0, cos(tilt_x), -sin(tilt_x)) * (r_thick * 0.5)
			var rr_mi := MeshInstance3D.new()
			rr_mi.name = "LandAccessRampRear"
			var rrbm := BoxMesh.new()
			rrbm.size = Vector3(1.50, r_thick, r_slope_l)
			rr_mi.mesh = rrbm
			rr_mi.material_override = wood_mat
			rr_mi.position = r_c_pos
			rr_mi.rotation.x = tilt_x
			_add_box_collider(rr_mi, rrbm.size, true, "Fischerhütte")
			hut.add_child(rr_mi)
	else:
		var drop := pier_y - side_g_y
		if drop > 0.14:
			var run := clampf(drop * 2.2, 1.8, 3.6)
			var end_drop := drop + 0.28
			var slope_l := sqrt(run * run + end_drop * end_drop)
			var tilt_z := -sx_sign * atan2(end_drop, run)
			var thick := 0.16
			var top_mid := Vector3(sx_sign * (2.30 + run * 0.5), -end_drop * 0.5, probe_z)
			var c_pos := top_mid - Vector3(-sin(tilt_z), cos(tilt_z), 0.0) * (thick * 0.5)
			var ramp_mi := MeshInstance3D.new()
			ramp_mi.name = "LandAccessRamp"
			var rbm := BoxMesh.new()
			rbm.size = Vector3(slope_l, thick, 1.45)
			ramp_mi.mesh = rbm
			ramp_mi.material_override = wood_mat
			ramp_mi.position = c_pos
			ramp_mi.rotation.z = tilt_z
			_add_box_collider(ramp_mi, rbm.size, true, "Fischerhütte")
			hut.add_child(ramp_mi)

	var in_lantern := OmniLight3D.new()
	in_lantern.position = Vector3(0.0, 2.25, -0.4)
	in_lantern.light_color = style.get("light_color", Color(1.0, 0.78, 0.42))
	in_lantern.light_energy = 1.9
	in_lantern.omni_range = 8.0
	in_lantern.shadow_enabled = false
	in_lantern.distance_fade_enabled = true
	in_lantern.distance_fade_begin = 38.0
	in_lantern.distance_fade_length = 12.0
	hut.add_child(in_lantern)

	_add_lantern_fixture(hut, Vector3(1.18, 2.02, 2.15), style.get("light_color", Color(1.0, 0.78, 0.42)), 1.9, 9.0)

	parent.add_child(hut)
	StructureCatalog.register_clear_zone(land_pos.x, land_pos.z, 6.0)
	fisher_hut_count += 1

	# Holzsteg buendig ab Verandakante (+Z = water_dir), Pfaehle tief im Wasser!
	var pier_start := Vector3(land_pos.x, pier_y, land_pos.z) + wd * 3.4
	var pier_end := pier_start + wd * pier_len
	var pier_mid := pier_start + wd * (pier_len * 0.5)
	var tip_seabed_y := float(generator.get_column_info(int(floor(pier_end.x)), int(floor(pier_end.z)))["surface_y_f"])

	var pier_node := Node3D.new()
	pier_node.name = "Holzsteg"
	pier_node.position = Vector3(pier_mid.x, pier_y, pier_mid.z)
	pier_node.rotation_degrees.y = yaw_deg

	var deck := _add_local_box(pier_node, "StegDeck", Vector3(2.8, 0.22, pier_len), Vector3(0.0, -0.11, 0.0), wood_mat, true, "Holzsteg")
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# Seitliche Bohlen-Randbalken
	for rx_v in [-1.34, 1.34]:
		_add_local_box(pier_node, "DeckCurb", Vector3(0.14, 0.14, pier_len), Vector3(float(rx_v), 0.06, 0.0), timber_mat, false, "Holzsteg")

	var pile_z_start := -pier_len * 0.5 + 0.9
	var pile_z_end := pier_len * 0.5 - 0.55
	var pile_pairs := maxi(3, int(round((pile_z_end - pile_z_start) / 3.6)) + 1)
	for pi_idx in pile_pairs:
		var t_p := float(pi_idx) / float(maxi(1, pile_pairs - 1))
		var z_off := lerpf(pile_z_start, pile_z_end, t_p)
		for px_v in [-1.18, 1.18]:
			var px := float(px_v)
			var pile := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.15
			pm.bottom_radius = 0.18
			pm.height = 14.0
			pile.mesh = pm
			pile.material_override = pile_mat
			pile.position = Vector3(px, -6.95, z_off)
			pier_node.add_child(pile)
			# Pollerkappe ragt als Festmacher ueber das Stegdeck
			var cap := MeshInstance3D.new()
			var cpm := CylinderMesh.new()
			cpm.top_radius = 0.14
			cpm.bottom_radius = 0.15
			cpm.height = 0.78
			cap.mesh = cpm
			cap.material_override = timber_mat
			cap.position = Vector3(px, 0.39, z_off)
			pier_node.add_child(cap)
			var band := MeshInstance3D.new()
			var bdm := CylinderMesh.new()
			bdm.top_radius = 0.156
			bdm.bottom_radius = 0.156
			bdm.height = 0.06
			band.mesh = bdm
			band.material_override = iron_mat
			band.position = Vector3(px, 0.62, z_off)
			pier_node.add_child(band)
		# Unterzug / Querstrebe unter dem Deck
		_add_local_box(pier_node, "PileCross", Vector3(2.50, 0.14, 0.14), Vector3(0.0, -0.34, z_off), timber_mat, false, "Holzsteg")

	# Durchgaengiges Gelaender auf der rechten Seite (+X), links (-X) offen zum Treppen-Abstieg
	_add_local_box(pier_node, "PierRailR", Vector3(0.09, 0.09, pier_len - 1.2), Vector3(1.18, 0.76, 0.0), timber_mat, false, "Holzsteg")
	_add_local_box(pier_node, "PierMidRailR", Vector3(0.07, 0.07, pier_len - 1.2), Vector3(1.18, 0.42, 0.0), timber_mat, false, "Holzsteg")

	# Laternenpfosten an der Stegspitze
	var l_post_z := pier_len * 0.5 - 0.75
	_add_local_box(pier_node, "LanternPost", Vector3(0.16, 2.55, 0.16), Vector3(1.14, 1.28, l_post_z), timber_mat, false, "Holzsteg")
	_add_local_box(pier_node, "LanternArm", Vector3(0.75, 0.10, 0.10), Vector3(0.82, 2.48, l_post_z), iron_mat, false, "Holzsteg")
	_add_lantern_fixture(pier_node, Vector3(0.50, 2.22, l_post_z), Color(1.0, 0.78, 0.42), 2.1, 10.5)

	# 2-stufiger begehbarer Boots-Abstieg (local -X == world +side_vec -> direkt ans Boot bei Ebbe UND Flut!)
	var low_dock_world_y := 62.7
	var mid_dock_world_y := clampf(64.5, low_dock_world_y + 1.4, (pier_y + low_dock_world_y) * 0.52)
	var mid_local_y := mid_dock_world_y - pier_y
	var low_local_y := low_dock_world_y - pier_y
	var dock_w := 1.65
	var dock_lx := -1.4 - dock_w * 0.5 # buendig an linker Kante des Hauptstegs (-1.4 .. -3.05)

	var z_tip := pier_len * 0.5
	var z_low_end := z_tip - 0.25
	var low_len_set := 3.1 if pier_len >= 15.0 else 2.6
	var ramp2_run := 2.5 if pier_len >= 15.0 else 2.3
	var mid_len_set := 1.8 if pier_len >= 15.0 else 1.5
	var ramp1_run := 3.6 if pier_len >= 15.0 else 3.2
	var top_land_len := 1.5 if pier_len >= 15.0 else 1.3
	var z_low_start := z_low_end - low_len_set
	var z_ramp2_start := z_low_start - ramp2_run
	var z_mid_start := z_ramp2_start - mid_len_set
	var z_ramp1_start := z_mid_start - ramp1_run

	# Obere Einstiegs-Plattform-Bruecke (verbindet Hauptsteg auf y=0 mit Treppe 1)
	_add_local_box(pier_node, "StairTopLanding", Vector3(dock_w, 0.20, top_land_len), Vector3(dock_lx, -0.10, z_ramp1_start - top_land_len * 0.5), wood_mat, true, "Bootssteg")
	# Links-Gelaender auf dem Hauptsteg nur bis vor die Einstiegs-Oeffnung
	var pre_rail_len := maxf(0.0, (z_ramp1_start - top_land_len) - (-pier_len * 0.5 + 0.6))
	if pre_rail_len > 1.0:
		_add_local_box(pier_node, "PierRailL_Pre", Vector3(0.09, 0.09, pre_rail_len), Vector3(-1.18, 0.76, -pier_len * 0.5 + 0.6 + pre_rail_len * 0.5), timber_mat, false, "Holzsteg")

	# Treppe 1: Oberer Steg (pier_y) -> Mittleres Flut-Podest (mid_dock_world_y)
	_add_pier_stair_flight(pier_node, dock_lx, dock_w, z_ramp1_start, 0.0, z_mid_start, mid_local_y, wood_mat, timber_mat, "BoatStairUpper")
	# Mittleres Podest (Flut-Einstieg)
	var mid_len := z_ramp2_start - z_mid_start
	_add_local_box(pier_node, "MidBoatDock", Vector3(dock_w, 0.20, mid_len), Vector3(dock_lx, mid_local_y - 0.10, (z_mid_start + z_ramp2_start) * 0.5), wood_mat, true, "Bootssteg")
	# Treppe 2: Mittleres Podest -> Unterer Ebbe-Bootsanleger (62.7 m)
	_add_pier_stair_flight(pier_node, dock_lx, dock_w, z_ramp2_start, mid_local_y, z_low_start, low_local_y, wood_mat, timber_mat, "BoatStairLower")
	# Unterer Bootsanleger (Ebbe-Einstieg, trocken bei Ebbe 62.0!)
	var low_len := z_low_end - z_low_start
	var low_mid_z := (z_low_start + z_low_end) * 0.5
	_add_local_box(pier_node, "LowBoatDock", Vector3(dock_w + 0.15, 0.22, low_len), Vector3(dock_lx - 0.05, low_local_y - 0.11, low_mid_z), wood_mat, true, "Bootssteg")

	# Stuetzpfaehle unter Podesten buendig unter jeweiliger Deck-Hoehe (ragen nicht in die Luft!)
	var dock_pile_specs := [
		[z_ramp1_start - 0.6, 0.0],
		[z_mid_start + 0.2, mid_local_y],
		[z_ramp2_start - 0.2, mid_local_y],
		[z_low_start + 0.25, low_local_y],
		[z_low_end - 0.25, low_local_y],
	]
	for spec in dock_pile_specs:
		var dp_z := float(spec[0])
		var dp_top := float(spec[1]) - 0.05
		var dp_h := 9.0
		var dp := MeshInstance3D.new()
		var dpm := CylinderMesh.new()
		dpm.top_radius = 0.12
		dpm.bottom_radius = 0.14
		dpm.height = dp_h
		dp.mesh = dpm
		dp.material_override = pile_mat
		dp.position = Vector3(dock_lx - dock_w * 0.42, dp_top - dp_h * 0.5, dp_z)
		pier_node.add_child(dp)
	# Poller am unteren Bootsanleger
	for bz_v in [z_low_start + 0.45, z_low_end - 0.45]:
		var boll := MeshInstance3D.new()
		var bm_p := CylinderMesh.new()
		bm_p.top_radius = 0.10
		bm_p.bottom_radius = 0.11
		bm_p.height = 0.55
		boll.mesh = bm_p
		boll.material_override = timber_mat
		boll.position = Vector3(dock_lx - dock_w * 0.36, low_local_y + 0.26, float(bz_v))
		pier_node.add_child(boll)
	# Kleine Eisenleiter an der Stirnseite des unteren Docks fuer Schwimmer
	var lad_top := low_local_y + 0.05
	var lad_bot := 61.3 - pier_y
	var lad_h := lad_top - lad_bot
	for lx_v in [dock_lx - 0.30, dock_lx + 0.30]:
		_add_local_box(pier_node, "SwimLadderRail", Vector3(0.05, lad_h, 0.05), Vector3(float(lx_v), (lad_top + lad_bot) * 0.5, z_low_end + 0.08), iron_mat, false, "Bootssteg")
	var rung_cnt := maxi(3, int(round(lad_h / 0.32)))
	for ri in rung_cnt:
		var ry := lerpf(lad_bot + 0.15, lad_top - 0.15, float(ri) / float(maxi(1, rung_cnt - 1)))
		_add_local_box(pier_node, "SwimLadderRung", Vector3(0.62, 0.04, 0.04), Vector3(dock_lx, ry, z_low_end + 0.08), iron_mat, false, "Bootssteg")

	parent.add_child(pier_node)
	StructureCatalog.register_clear_zone(pier_mid.x, pier_mid.z, pier_len * 0.58)

	var low_dock_world_pos := pier_mid + wd * low_mid_z + side_vec * absf(dock_lx)
	low_dock_world_pos.y = low_dock_world_y + 0.95
	var high_dock_world_pos := pier_mid + wd * ((z_mid_start + z_ramp2_start) * 0.5) + side_vec * absf(dock_lx)
	high_dock_world_pos.y = mid_dock_world_y + 0.95

	fisher_piers_meta.append({
		"hut_pos": Vector3(land_pos.x, pier_y, land_pos.z),
		"water_dir": wd,
		"yaw_deg": yaw_deg,
		"pier_y": pier_y,
		"pier_start": pier_start,
		"pier_end": pier_end,
		"pier_len": pier_len,
		"tip_seabed_y": tip_seabed_y,
		"is_harbor": with_boat,
		"has_boat_stairs": true,
		"low_dock_y": low_dock_world_y,
		"mid_dock_y": mid_dock_world_y,
		"boat_dock_pos": low_dock_world_pos,
		"stair_top_world_pos": pier_mid + wd * (z_ramp1_start - 0.75) + side_vec * absf(dock_lx),
	})

	var resolved_profile := shore_profile if not shore_profile.is_empty() else _analyze_shore_profile(generator, land_pos.x, land_pos.z, wd, 28.0)

	if with_boat:
		# Boot liegt direkt neben dem unteren Bootsanleger (local_x = -4.25 -> +side_vec * 4.25!)
		var boat_pos := pier_mid + wd * low_mid_z + side_vec * 4.25
		boat_pos.y = float(TerrainGenerator.SEA_LEVEL) + 0.14
		var boat := FishingBoat.new()
		boat.name = "Fischerboot_1"
		boat.position = boat_pos
		boat.rotation_degrees.y = yaw_deg
		boat.set_landing_positions(low_dock_world_pos, high_dock_world_pos)
		parent.add_child(boat)
		boats.append(boat)

		var lm := pier_mid + wd * (z_tip - 2.4)
		lm.y = pier_y + 1.6
		landmarks["hafen"] = lm
		landmarks["steg"] = lm
		landmarks["boot"] = low_dock_world_pos

		_populate_harbor_outpost(parent, generator, land_pos, wd, pier_mid, pier_y, pier_len, style, resolved_profile)
	else:
		# Kompakte Dorf-Fischerhuetten bekommen 1 Netzgestell & 1 Kisten-/Fass-Gruppe an Land
		var right_v := Vector3(wd.z, 0.0, -wd.x)
		for side_s in [-1.0, 1.0]:
			var rp := land_pos + right_v * (float(side_s) * 4.4) - wd * 0.5
			var rgy := generator.get_surface_height_smooth(rp.x, rp.z)
			if rgy >= float(TerrainGenerator.SEA_LEVEL) + 0.45:
				if side_s < 0.0:
					_place_prop_glb(parent, "res://assets/models/props/hafen_netzgestell.glb", "DorfHafenNetz", Vector3(rp.x, rgy - 0.03, rp.z), yaw_deg + 14.0, style, 1.0, 1.6)
				else:
					var h_lm_key := str(style.get("key", "hafen"))
					var hk_p := rp - right_v * 0.475
					hk_p.y = generator.get_surface_height_smooth(hk_p.x, hk_p.z) - 0.02
					var hf_p := rp + right_v * 0.475
					hf_p.y = generator.get_surface_height_smooth(hf_p.x, hf_p.z) - 0.02
					_build_openable_crate(parent, "DorfHafenkiste", "Hafenkiste", "kiste", hk_p, yaw_deg - 10.0, style, h_lm_key)
					_build_openable_barrel(parent, "DorfHafenfass", "Hafenfass", hf_p, yaw_deg - 14.0, style, h_lm_key)
					StructureCatalog.register_clear_zone(rp.x, rp.z, 1.4)

	return hut


func _find_dry_harbor_spot(generator: TerrainGenerator, land_pos: Vector3, wd: Vector3, right_v: Vector3, candidates: Array, min_y: float, used: Array[Dictionary], min_sep: float) -> Dictionary:
	for cand in candidates:
		var lat := float(cand[0])
		var fwd := float(cand[1])
		var p := land_pos + right_v * lat + wd * fwd
		var gy := generator.get_surface_height_smooth(p.x, p.z)
		if gy < min_y:
			continue
		var too_close := false
		for u in used:
			if Vector2(p.x - float(u["x"]), p.z - float(u["z"])).length() < min_sep + float(u["r"]):
				too_close = true
				break
		if too_close:
			continue
		return {"found": true, "pos": Vector3(p.x, gy, p.z)}
	var fb_p := land_pos + right_v * float(candidates[0][0]) + wd * float(candidates[0][1])
	return {"found": false, "pos": Vector3(fb_p.x, maxf(min_y, generator.get_surface_height_smooth(fb_p.x, fb_p.z)), fb_p.z)}


func _populate_harbor_outpost(
	parent: Node3D,
	generator: TerrainGenerator,
	land_pos: Vector3,
	wd: Vector3,
	pier_mid: Vector3,
	pier_y: float,
	pier_len: float,
	style: Dictionary,
	shore_profile: Dictionary
) -> void:
	var outpost := Node3D.new()
	outpost.name = "Hafen_Ausstattung"
	parent.add_child(outpost)

	var right_v := Vector3(wd.z, 0.0, -wd.x)
	var yaw_deg := rad_to_deg(atan2(wd.x, wd.z))
	var sea := float(TerrainGenerator.SEA_LEVEL)
	var min_dry_y := sea + 0.38
	var shore_type := str(shore_profile.get("shore_type", "bank"))

	# Vorbelegter Huetten- & Steg-Bereich
	var used: Array[Dictionary] = [{"x": land_pos.x, "z": land_pos.z, "r": 4.4}]
	var has_boardwalk := false

	# 1) Hafen-Unterstand (material "roof_slate_blue" -> automatischer Reetdach-Tausch in Wueste!)
	var sh_res := _find_dry_harbor_spot(generator, land_pos, wd, right_v, [[7.8, -1.2], [-7.8, -1.2], [8.5, -4.0], [-8.5, -4.0], [5.8, -6.5], [-5.8, -6.5]], min_dry_y + 0.15, used, 2.4)
	var sh_pos: Vector3 = sh_res["pos"]
	var sh_yaw := yaw_deg + (-18.0 if sh_pos.dot(right_v) > land_pos.dot(right_v) else 18.0)
	generator.register_terrain_pad(sh_pos.x, sh_pos.z, 2.6, 1.9, sh_yaw, sh_pos.y - 0.03, 4.0, 0.0, false)
	var has_shelter := _place_prop_glb(outpost, "res://assets/models/props/hafen_unterstand.glb", "HafenUnterstand", sh_pos - Vector3(0.0, 0.03, 0.0), sh_yaw, style, 1.0, 3.6) != null
	used.append({"x": sh_pos.x, "z": sh_pos.z, "r": 2.9})
	if has_shelter:
		var sh_l := OmniLight3D.new()
		sh_l.position = sh_pos + Vector3(0.0, 1.85, 0.0)
		sh_l.light_color = style.get("light_color", Color(1.0, 0.78, 0.42))
		sh_l.light_energy = 1.6
		sh_l.omni_range = 8.5
		sh_l.shadow_enabled = false
		sh_l.distance_fade_enabled = true
		sh_l.distance_fade_begin = 38.0
		sh_l.distance_fade_length = 10.0
		outpost.add_child(sh_l)

	# Gelaendetreuer Strandbohlenweg zwischen Landzugang der Huette und Unterstand / Strand (kein Schweben!)
	if shore_type == "beach":
		var bw_mat := _get_wood_planks_mat("harbor_bw_" + str(style.get("key", "def")), Color(0.84, 0.72, 0.56), 1.0)
		bw_mat.uv1_triplanar = false
		bw_mat.uv1_scale = Vector3.ONE
		var bw_start3 := land_pos + (right_v * 3.4 if sh_pos.dot(right_v) > land_pos.dot(right_v) else -right_v * 3.4) - wd * 0.4
		var bw_end3 := sh_pos + wd * 1.4
		var bw_res := _build_terrain_path(outpost, generator, "Strandbohlenweg", Vector2(bw_start3.x, bw_start3.z), Vector2(bw_end3.x, bw_end3.z), 1.85, bw_mat)
		has_boardwalk = (bw_res["node"] != null)

	# 2) 2x Fischernetz-Trockengestelle
	var net_cnt := 0
	for ni in 2:
		var n_cands := [[-5.6, -1.6], [-6.8, 0.8], [5.4, 1.2], [-4.8, -5.2]] if ni == 0 else [[5.8, -4.4], [-9.2, -2.5], [9.8, -3.5], [4.5, -6.2]]
		var nr := _find_dry_harbor_spot(generator, land_pos, wd, right_v, n_cands, min_dry_y, used, 1.8)
		var np: Vector3 = nr["pos"]
		if _place_prop_glb(outpost, "res://assets/models/props/hafen_netzgestell.glb", "HafenNetz_%d" % ni, np - Vector3(0.0, 0.03, 0.0), yaw_deg + (22.0 if ni == 0 else -16.0), style, 1.0, 1.8) != null:
			net_cnt += 1
			used.append({"x": np.x, "z": np.z, "r": 1.7})

	# 3) 2x Kisten- & Faesser-Cluster
	var crate_cnt := 0
	for ci in 2:
		var c_cands := [[4.0, -2.2], [4.6, 0.8], [-4.2, -3.0], [3.5, -4.2]] if ci == 0 else [[-4.8, 1.5], [6.2, 2.0], [-6.2, -3.8], [0.5, -4.8]]
		var cr := _find_dry_harbor_spot(generator, land_pos, wd, right_v, c_cands, min_dry_y, used, 1.1)
		var cp: Vector3 = cr["pos"]
		var h_lm_key := str(style.get("key", "hafen"))
		var hk_p := cp - right_v * 0.475
		hk_p.y = generator.get_surface_height_smooth(hk_p.x, hk_p.z) - 0.02
		var hf_p := cp + right_v * 0.475
		hf_p.y = generator.get_surface_height_smooth(hf_p.x, hf_p.z) - 0.02
		_build_openable_crate(outpost, "Hafenkiste_%d" % ci, "Hafenkiste", "kiste", hk_p, yaw_deg + (10.0 if ci == 0 else -18.0), style, h_lm_key)
		_build_openable_barrel(outpost, "Hafenfass_%d" % ci, "Hafenfass", hf_p, yaw_deg + (14.0 if ci == 0 else -22.0), style, h_lm_key)
		StructureCatalog.register_clear_zone(cp.x, cp.z, 1.3)
		crate_cnt += 1
		used.append({"x": cp.x, "z": cp.z, "r": 1.1})

	# 4) 2x Hafen-Laternen (nahe Huetten-Zugang & Unterstand)
	var lan_cnt := 0
	for li in 2:
		var l_cands := [[3.4, 2.2], [4.2, 0.4], [3.8, -1.0]] if li == 0 else [[-4.0, 2.2], [-4.8, -0.4], [-3.2, -4.0]]
		var lr := _find_dry_harbor_spot(generator, land_pos, wd, right_v, l_cands, min_dry_y, used, 0.9)
		var lp: Vector3 = lr["pos"]
		if _place_street_lantern(outpost, "HafenLaterne_%d" % li, lp - Vector3(0.0, 0.03, 0.0), yaw_deg + (90.0 if li == 0 else -90.0), style) != null:
			lan_cnt += 1
			used.append({"x": lp.x, "z": lp.z, "r": 0.9})

	# 5) 1x Holzbank mit Blick aufs Meer
	var br := _find_dry_harbor_spot(generator, land_pos, wd, right_v, [[-3.8, -2.0], [3.8, -4.8], [-6.2, -1.0], [6.4, -0.6]], min_dry_y, used, 1.2)
	var has_bench := _place_bench_with_seat(outpost, "HafenBank", (br["pos"] as Vector3) - Vector3(0.0, 0.02, 0.0), yaw_deg, style, "Hafenbank") != null
	if has_bench:
		used.append({"x": (br["pos"] as Vector3).x, "z": (br["pos"] as Vector3).z, "r": 1.2})

	# 6) Steinkreis-Lagerfeuer mit Glut & warmem Licht
	var fr := _find_dry_harbor_spot(generator, land_pos, wd, right_v, [[4.8, -0.8], [-5.4, -3.4], [0.8, -5.6], [-2.5, -5.2]], min_dry_y, used, 1.3)
	var fp: Vector3 = fr["pos"]
	var fire_root := Node3D.new()
	fire_root.name = "HafenLagerfeuer"
	fire_root.position = fp
	outpost.add_child(fire_root)
	var stone_m := _get_stone_mat(style, "fire_stone", 0.9)
	for si in 7:
		var sa := float(si) * (TAU / 7.0)
		var rock := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.28, 0.18, 0.24)
		rock.mesh = rm
		rock.material_override = stone_m
		rock.position = Vector3(cos(sa) * 0.52, 0.07, sin(sa) * 0.52)
		rock.rotation_degrees.y = rad_to_deg(-sa) + 18.0
		fire_root.add_child(rock)
	var log_m := _get_bark_pile_mat()
	for li_f in 3:
		var lg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.06
		lm.bottom_radius = 0.07
		lm.height = 0.72
		lg.mesh = lm
		lg.material_override = log_m
		lg.rotation_degrees = Vector3(68.0, float(li_f) * 60.0, 0.0)
		lg.position = Vector3(0.0, 0.14, 0.0)
		fire_root.add_child(lg)
	var ember_m := StandardMaterial3D.new()
	ember_m.albedo_color = Color(0.95, 0.36, 0.08)
	ember_m.emission_enabled = true
	ember_m.emission = Color(1.0, 0.44, 0.10)
	ember_m.emission_energy_multiplier = 2.8
	var emb := MeshInstance3D.new()
	var ebm := SphereMesh.new()
	ebm.radius = 0.24
	ebm.height = 0.22
	emb.mesh = ebm
	emb.material_override = ember_m
	emb.position = Vector3(0.0, 0.10, 0.0)
	fire_root.add_child(emb)
	var fl := OmniLight3D.new()
	fl.position = Vector3(0.0, 0.65, 0.0)
	fl.light_color = Color(1.0, 0.58, 0.22)
	fl.light_energy = 2.2
	fl.omni_range = 10.5
	fl.shadow_enabled = false
	fl.distance_fade_enabled = true
	fl.distance_fade_begin = 38.0
	fl.distance_fade_length = 12.0
	fire_root.add_child(fl)
	StructureCatalog.register_clear_zone(fp.x, fp.z, 2.2)
	used.append({"x": fp.x, "z": fp.z, "r": 1.4})

	# 7) 3 Ufer-Felsbrocken (Sandstein in Wueste, sonst Basalt) mit Abstand >= 2.4 m zu allen Props
	var boulder_glb := "res://assets/models/rocks/fels_sandstein.glb" if bool(style.get("use_sandstone", false)) else "res://assets/models/rocks/fels_basalt.glb"
	var boulder_cnt := 0
	var b_offsets := [[-9.8, 3.0, 0.62], [9.8, 2.4, 0.72], [-11.8, -1.6, 0.80]]
	for bi in b_offsets.size():
		var bo: Array = b_offsets[bi]
		var bp := land_pos + right_v * float(bo[0]) + wd * float(bo[1])
		var clear_ok := true
		for u in used:
			if Vector2(bp.x - float(u["x"]), bp.z - float(u["z"])).length() < 2.4 + float(u["r"]):
				clear_ok = false
				break
		if not clear_ok:
			bp = land_pos + right_v * (signf(float(bo[0])) * (absf(float(bo[0])) + 2.8)) + wd * float(bo[1])
		var bgy := generator.get_surface_height_smooth(bp.x, bp.z)
		if _place_prop_glb(outpost, boulder_glb, "UferFels_%d" % bi, Vector3(bp.x, bgy - 0.18, bp.z), yaw_deg + float(bi) * 67.0, {}, float(bo[2]), 1.4) != null:
			boulder_cnt += 1

	# 8) Animierter Hafenfischer gut sichtbar auf dem offenen Steg (deck Y = pier_y!)
	var p_pier_land := Vector3(land_pos.x, pier_y, land_pos.z) + wd * 4.2
	var p_pier_mid := Vector3(pier_mid.x, pier_y, pier_mid.z)
	var p_pier_tip := pier_mid + wd * (pier_len * 0.5 - 2.6)
	p_pier_tip.y = pier_y
	village_resident_plans.append({
		"plan_key": "harbor_fischer_0",
		"village_key": "hafen",
		"role_id": "fischer",
		"display_name": "Hafenfischer",
		"home_pos": p_pier_mid,
		"waypoints": [p_pier_mid, p_pier_tip, p_pier_land],
		"is_dwarf": false,
		"style": style,
	})

	harbor_props_meta = {
		"shore_type": shore_type,
		"land_biome_key": str(style.get("key", "meer")),
		"d_flut": float(shore_profile.get("d_flut", 0.0)),
		"d_mid": float(shore_profile.get("d_mid", 0.0)),
		"d_ebbe": float(shore_profile.get("d_ebbe", 0.0)),
		"d_deep": float(shore_profile.get("d_deep", 0.0)),
		"has_shelter": has_shelter,
		"net_rack_count": net_cnt,
		"crate_count": crate_cnt,
		"lantern_count": lan_cnt,
		"has_bench": has_bench,
		"has_campfire": true,
		"boulder_count": boulder_cnt,
		"has_boardwalk": has_boardwalk,
		"has_fisher": true,
	}


func _place_ocean_harbor(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	# Suche echten Kuestenpunkt am Meer-Biom (von Tiefwasser Richtung Spawn entlanggehen -> echte Uferlinie!)
	var ocean_res := generator.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_OCEAN, 12000)
	var target_origin := spawn_pos
	if bool(ocean_res.get("found", false)):
		var op: Vector3 = ocean_res["pos"]
		target_origin = op
		var to_spawn := Vector3(spawn_pos.x - op.x, 0.0, spawn_pos.z - op.z)
		var total_d := to_spawn.length()
		if total_d > 32.0:
			var step_dir := to_spawn / total_d
			var d := 0.0
			while d <= total_d:
				var probe := op + step_dir * d
				var py := float(generator.get_column_info(int(floor(probe.x)), int(floor(probe.z)))["surface_y_f"])
				if py >= float(TerrainGenerator.SEA_LEVEL):
					target_origin = probe
					break
				d += 28.0

	var pier_len := 16.0
	var coast := _find_waterfront_pier_site(generator, target_origin.x, target_origin.z, 0.0, 560.0, 16.0, 20.0)
	if not bool(coast.get("found", false)):
		coast = _find_waterfront_pier_site(generator, target_origin.x, target_origin.z, 0.0, 680.0, 22.0, 22.0)
		if bool(coast.get("found", false)):
			pier_len = 22.0
	if not bool(coast.get("found", false)):
		coast = _find_waterfront_pier_site(generator, target_origin.x, target_origin.z, 0.0, 820.0, 26.0, 24.0)
		if bool(coast.get("found", false)):
			pier_len = 26.0
	if not bool(coast.get("found", false)):
		coast = _find_waterfront_pier_site(generator, spawn_pos.x, spawn_pos.z, 0.0, 960.0, 16.0, 18.0)
		pier_len = 16.0
	if not bool(coast.get("found", false)):
		return

	var land_p: Vector3 = coast["land_pos"]
	var water_dir: Vector3 = coast["water_dir"]

	var harbor_root := Node3D.new()
	harbor_root.name = "Ocean_Harbor"
	add_child(harbor_root)
	_register_cullable(harbor_root, land_p.x, land_p.z, 640.0)

	# Echtes Land-Biom an der Kueste bestimmen (Wuestenkuesten -> Sandstein/Reetdach statt blauem Schiefer!)
	var land_col := generator.get_column_info(int(floor(land_p.x)), int(floor(land_p.z)))
	var land_bid := int(land_col["biome"])
	if land_bid == TerrainGenerator.BIOME_OCEAN:
		land_bid = TerrainGenerator.BIOME_SHORE
	var style := VillageBiomeStyles.get_style(land_bid)
	harbor_props_meta["biome_id"] = land_bid
	_build_fisherman_hut_and_pier(harbor_root, generator, land_p, water_dir, style, pier_len, true, coast.get("shore_profile", {}))
	harbor_props_meta["biome_id"] = land_bid


func _place_mine_in_rock(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	# Minen NUR in Fels-Eingaengen / Steilhaengen! (Pass 1: Hochland/Gebirge, Pass 2: echte Hangflanke >= SEA_LEVEL+10)
	var best_pos := Vector3.ZERO
	var best_score := -9999.0
	var best_yaw := 0.0
	var found_rock := false

	for pass_idx in 2:
		var max_r := 1088.0 if pass_idx == 0 else 960.0
		var r := 96.0
		while r <= max_r:
			for i in 24:
				var ang := float(i) * (TAU / 24.0)
				var wx := spawn_pos.x + cos(ang) * r
				var wz := spawn_pos.z + sin(ang) * r
				if not _is_far_from_villages(wx, wz, 80.0):
					continue
				var col := generator.get_column_info(int(floor(wx)), int(floor(wz)))
				var sy := float(col["surface_y"])
				var bid := int(col["biome"])
				var is_rocky := (
					bool(col.get("is_mountain", false))
					or bid == TerrainGenerator.BIOME_MOUNTAIN
					or bid == TerrainGenerator.BIOME_SAND_MOUNTAIN
					or bid == TerrainGenerator.BIOME_GIGANT
					or sy >= float(TerrainGenerator.SEA_LEVEL) + (18.0 if pass_idx == 0 else 10.0)
				)
				if not is_rocky or sy < float(TerrainGenerator.SEA_LEVEL) + 8.0:
					continue
				# Suche abfallende Flanke -> Portal schaut aus dem Fels hinaus ins Tal
				var h_n := float(generator.get_column_info(int(floor(wx)), int(floor(wz - 6.0)))["surface_y"])
				var h_s := float(generator.get_column_info(int(floor(wx)), int(floor(wz + 6.0)))["surface_y"])
				var h_e := float(generator.get_column_info(int(floor(wx + 6.0)), int(floor(wz)))["surface_y"])
				var h_w := float(generator.get_column_info(int(floor(wx - 6.0)), int(floor(wz)))["surface_y"])
				var max_h := maxf(maxf(h_n, h_s), maxf(h_e, h_w))
				var min_h := minf(minf(h_n, h_s), minf(h_e, h_w))
				var diff := max_h - min_h
				var req_diff := 2.0 if pass_idx == 0 else 2.5
				if diff >= req_diff:
					var score := sy + diff * 2.0 - r * 0.015
					if score > best_score:
						best_score = score
						best_pos = Vector3(wx, sy, wz)
						# Portal oeffnet zur niedrigsten Seite (weg von der Felswand)
						if min_h == h_s: best_yaw = 0.0
						elif min_h == h_n: best_yaw = 180.0
						elif min_h == h_e: best_yaw = 90.0
						else: best_yaw = -90.0
						found_rock = true
			r += 32.0
		if found_rock:
			break

	if not found_rock:
		var fb := _find_flat_spot(generator, spawn_pos, 120.0, 420.0, 24.0, 12.0, 16.0, 80.0)
		best_pos = fb["pos"]
		best_yaw = 0.0
	_mine_is_rock_face = found_rock

	var fwd_dir := Vector3(sin(deg_to_rad(best_yaw)), 0.0, cos(deg_to_rad(best_yaw)))
	var sy_portal := float(generator.get_column_info(int(floor(best_pos.x)), int(floor(best_pos.z)))["surface_y_f"])
	var fore_pt := best_pos + fwd_dir * 6.5
	var sy_fore := float(generator.get_column_info(int(floor(fore_pt.x)), int(floor(fore_pt.z)))["surface_y_f"])
	var pad_y := maxf(float(TerrainGenerator.SEA_LEVEL) + 3.0, minf(sy_portal, sy_fore + 0.85))
	var mine_pos := Vector3(best_pos.x, pad_y, best_pos.z)

	# Gelaende-Einbettung NUR auf dem Vorfeld (z_local in [0..12.8]), damit der Berg hinter dem Portal ungestoert ansteigt!
	var pad_c := mine_pos + fwd_dir * 5.6
	generator.register_terrain_pad(pad_c.x, pad_c.z, 4.4, 5.6, best_yaw, pad_y, 4.2, 1.6, false)

	var m_col := generator.get_column_info(int(floor(mine_pos.x)), int(floor(mine_pos.z)))
	var mine_style := VillageBiomeStyles.get_style(int(m_col["biome"]))

	var m_root := Node3D.new()
	m_root.name = "Mine_Entrance"
	m_root.position = mine_pos
	m_root.rotation_degrees.y = best_yaw
	m_root.set_meta("display_name", MINE_ENTRANCE_DISPLAY_NAME)
	m_root.set_meta("structure_label", MINE_ENTRANCE_DISPLAY_NAME)
	m_root.set_meta("structure_part_prefix", MINE_ENTRANCE_DISPLAY_NAME)
	add_child(m_root)
	_register_cullable(m_root, mine_pos.x, mine_pos.z, 640.0)
	StructureCatalog.register_clear_zone(mine_pos.x, mine_pos.z, 13.5)

	var mine_portal := _place_grounded_building(m_root, "schacht_eingang", 0.0, 0.0, 0.0, 0.0, 0.0, null, mine_style)
	if mine_portal != null:
		var portal_pl := mine_portal.get_node_or_null("InteriorLight") as OmniLight3D
		var glass_mi: MeshInstance3D = null
		var stk_p: Array[Node] = [mine_portal]
		while not stk_p.is_empty():
			var pn: Node = stk_p.pop_back()
			if pn is MeshInstance3D and bool((pn as Object).get_meta("is_lantern_glass", false)):
				glass_mi = pn as MeshInstance3D
				break
			for pch in pn.get_children():
				stk_p.append(pch)
		if glass_mi == null:
			glass_mi = mine_portal.find_child("Part_3", true, false) as MeshInstance3D
		var lantern_dm: StandardMaterial3D = null
		if glass_mi != null:
			var base_m := glass_mi.get_active_material(0)
			if base_m is StandardMaterial3D:
				lantern_dm = (base_m as StandardMaterial3D).duplicate() as StandardMaterial3D
			else:
				lantern_dm = _make_pbr_mat(
					"mine_entrance_lantern_glass",
					"res://assets/models/structures/schacht_eingang_window_warm_glass_diff.jpg",
					"res://assets/models/structures/schacht_eingang_window_warm_glass_nor.jpg",
					"res://assets/models/structures/schacht_eingang_window_warm_glass_rough.png",
					Color(1.0, 0.76, 0.34), 0.25, 0.0, 1.0,
					"res://assets/models/structures/schacht_eingang_window_warm_glass_emis.jpg",
					1.65
				).duplicate() as StandardMaterial3D
			glass_mi.material_override = lantern_dm
		if portal_pl != null or lantern_dm != null:
			var m_lamp := {
				"name": "MineEntranceLamp",
				"light": portal_pl,
				"diff_mat": lantern_dm,
				"on_color": Color(1.0, 0.76, 0.34),
				"on_energy": 2.5,
				"on_emis_energy": 1.65,
			}
			_night_only_lamps.append(m_lamp)
			_apply_night_lamp_entry(m_lamp, is_night_lamp_time(_last_lamp_time_of_day))

	# Fester Stollen-Unterbau, 2 Eichen-Ausbaurahmen & Dachverschalung direkt hinter dem Portal (0 Luecke!)
	var mine_stone_m := _get_stone_mat(mine_style, "mine_interior", 0.44)
	var mine_timber_m := _get_oak_timber_mat("mine_interior", Color(0.76, 0.64, 0.50), 0.72)
	_add_bunker_box(m_root, "MineInteriorTrackbed", Vector3(3.40, 0.82, 8.6), Vector3(0.0, -0.41, -2.3), mine_stone_m, true, "Minenschacht · Gleisbett", 5, "stein")
	var inner_frame_zs := [-3.20, -5.40]
	for fi in inner_frame_zs.size():
		var fz := float(inner_frame_zs[fi])
		var frm := Node3D.new()
		frm.name = "MineInteriorFrame_%d" % fi
		m_root.add_child(frm)
		for sx_v in [-1.48, 1.48]:
			var sx := float(sx_v)
			_add_bunker_box(frm, "FramePost", Vector3(0.28, 2.92, 0.28), Vector3(sx, 1.46, fz), mine_timber_m, true, "Minenschacht · Stollenstütze", 4, "holzbretter")
			var brace := _add_bunker_box(frm, "FrameBrace", Vector3(0.20, 0.88, 0.20), Vector3(1.18 if sx > 0.0 else -1.18, 2.52, fz), mine_timber_m, false)
			brace.rotation_degrees.z = 42.0 * (1.0 if sx > 0.0 else -1.0)
		_add_bunker_box(frm, "FrameTopBeam", Vector3(3.44, 0.28, 0.30), Vector3(0.0, 2.92, fz), mine_timber_m, true, "Minenschacht · Stollenbalken", 4, "holzbretter")
	_add_bunker_box(m_root, "MineInteriorLagging", Vector3(3.40, 0.22, 4.40), Vector3(0.0, 3.12, -3.75), mine_timber_m, true, "Minenschacht · Stollendecke", 4, "holzbretter")

	# Biom-Felsbrocken rahmen Portal-Flanken und oberen Uebergang zum Berghang lueckenlos ein
	var flank_glb := "res://assets/models/rocks/fels_sandstein.glb" if bool(mine_style.get("use_sandstone", false)) else "res://assets/models/rocks/fels_basalt.glb"
	if ResourceLoader.exists(flank_glb):
		var rock_scene := ResourceLoader.load(flank_glb) as PackedScene
		if rock_scene != null:
			var specs := [
				{"pos": Vector3(-3.2, -0.35, -0.5), "yaw": 25.0, "sc": 0.95},
				{"pos": Vector3(3.2, -0.35, -0.5), "yaw": -140.0, "sc": 1.05},
				{"pos": Vector3(-2.85, 0.10, -2.9), "yaw": 110.0, "sc": 1.15},
				{"pos": Vector3(2.85, 0.10, -2.9), "yaw": -65.0, "sc": 1.15},
				{"pos": Vector3(0.0, 3.15, -3.2), "yaw": 15.0, "sc": 1.20},
			]
			for rs in specs:
				var r_inst := rock_scene.instantiate() as Node3D
				if r_inst != null:
					r_inst.position = rs["pos"]
					r_inst.rotation_degrees.y = float(rs["yaw"])
					r_inst.scale = Vector3.ONE * float(rs["sc"])
					m_root.add_child(r_inst)
	# 4 gerade Schienen (je 2.0 m) geradeaus in den offenen Stollen -> z=[-5.80..+2.20], 0.00 m Luecke zu Aussen-Schiene!
	var inner_rail_zs := [1.2, -0.8, -2.8, -4.8]
	for ir_i in inner_rail_zs.size():
		var ir_n := _place_grounded_building(m_root, "schiene_gerade", 0.0, float(inner_rail_zs[ir_i]), 0.0, 0.0, 0.0, null)
		if ir_n != null:
			ir_n.name = "MineInnerRail_%d" % ir_i
	# 3 gerade Schienen (je 2.0 m) entlang +Z -> Endpunkt exakt (0.00, 8.20)
	for i in 3:
		_place_grounded_building(m_root, "schiene_gerade", 0.0, 3.2 + float(i) * 2.0, 0.0, 0.0, 0.0, null)
	# 90°-Kurve (R=2.50 m, Enden (+1.25,+1.25) & (-1.25,-1.25)): rot=180° bei (1.25, 9.45) -> Anschluss (0.00, 8.20), Ausgang (2.50, 10.70) nach +X!
	_place_grounded_building(m_root, "schiene_kurve_90", 1.25, 9.45, 180.0, 0.0, 0.0, null)
	# Prellbock (z=[-0.75,+0.75], Stahlpuffer zeigt zu +Z_local): rot=-90° bei (3.25, 10.70) -> buendig an (2.50, 10.70), Puffer weist gegen -X!
	_place_grounded_building(m_root, "schiene_prellbock", 3.25, 10.70, -90.0, 0.0, 0.0, null)

	var lm_local := Vector3(0.0, 1.8, 8.5)
	landmarks["mine"] = Transform3D(Basis(Vector3.UP, deg_to_rad(best_yaw)), mine_pos) * lm_local
	var inward_dir := -fwd_dir
	generator.register_surface_mine_tunnel(mine_pos, inward_dir)


func _place_surface_cave_entries(generator: TerrainGenerator) -> void:
	# 1) Oberboden-Schachtkopf: echtes schacht_eingang.glb + PBR-Mauerkragen + A-Rahmen-Foerderturm + Gleise!
	var sh_p := generator.get_surface_shaft_pos()
	if sh_p != Vector3.ZERO:
		var sh_col := generator.get_column_info(int(floor(sh_p.x)), int(floor(sh_p.z)))
		var sh_style := VillageBiomeStyles.get_style(int(sh_col["biome"]))
		var sh_sk := str(sh_style.get("key", "default"))
		var stone_m := _make_pbr_mat(
			"shaft_collar_sand_weathered",
			"res://assets/textures/pbr/sandstone_diff.jpg",
			"res://assets/textures/pbr/sandstone_nor.jpg",
			"res://assets/textures/pbr/sandstone_rough.jpg",
			Color(0.68, 0.60, 0.50), 0.94, 0.02, 0.44
		) if bool(sh_style.get("use_sandstone", false)) else _get_stone_mat(sh_style, "shaft_collar", 0.44)
		var timber_m := _get_oak_timber_mat("shaft_" + sh_sk, Color(0.84, 0.72, 0.56), 0.72)
		var plank_m := _get_wood_planks_mat("shaft_" + sh_sk, Color(0.82, 0.70, 0.56), 0.65)
		var roof_m := _get_roof_mat(sh_style, "shaft_roof", 0.52)
		var iron_m := _bunker_rust_mat
		var steel_m := _bunker_metal_mat

		var shaft_floor_local_y := minf(18.5 - sh_p.y, -8.0)
		var lift_bottom_local_y := shaft_floor_local_y

		# Sanfte Gelaende-Anpassung rund um den Schachtkopf, Hebel und die Gleise (kein abstehender Holz-Kasten!)
		generator.register_terrain_pad(sh_p.x + 3.6, sh_p.z, 8.2, 5.4, 0.0, sh_p.y, 9.0, 0.0, false)

		var sh_root := Node3D.new()
		sh_root.name = "Surface_Schachtkopf"
		sh_root.position = Vector3(sh_p.x, sh_p.y, sh_p.z)
		sh_root.set_meta("display_name", SHAFT_LIFT_DISPLAY_NAME)
		sh_root.set_meta("structure_label", SHAFT_LIFT_DISPLAY_NAME)
		sh_root.set_meta("structure_part_prefix", SHAFT_LIFT_DISPLAY_NAME)
		add_child(sh_root)
		_register_cullable(sh_root, sh_p.x, sh_p.z, 640.0)
		StructureCatalog.register_clear_zone(sh_p.x, sh_p.z, 10.5)

		# Massiver PBR-Mauerkragen auf 3 Seiten (tief verankert -2.15 m gegen Hang-Spalte!), +X bleibt Einstieg
		_add_bunker_box(sh_root, "CollarN", Vector3(7.6, 3.2, 0.85), Vector3(0.0, -0.55, -3.55), stone_m)
		_add_bunker_box(sh_root, "CollarS", Vector3(7.6, 3.2, 0.85), Vector3(0.0, -0.55, 3.55), stone_m)
		_add_bunker_box(sh_root, "CollarW", Vector3(0.85, 3.2, 6.6), Vector3(-3.55, -0.55, 0.0), stone_m)
		# Abdeckplatten / Steinrand oben auf dem Mauerkragen (buendig auf CollarN/S/W Oberkante y=1.05)
		_add_bunker_box(sh_root, "CollarCapN", Vector3(7.9, 0.22, 1.05), Vector3(0.0, 1.16, -3.55), stone_m, false)
		_add_bunker_box(sh_root, "CollarCapS", Vector3(7.9, 0.22, 1.05), Vector3(0.0, 1.16, 3.55), stone_m, false)
		_add_bunker_box(sh_root, "CollarCapW", Vector3(1.05, 0.22, 6.8), Vector3(-3.55, 1.16, 0.0), stone_m, false)

		# Offenes Eichen-Foerderportal (ohne blockierende Felsbrocken -> freier Blick auf Korb, Leiter & Winde!)
		var gate := Node3D.new()
		gate.name = "ShaftOpenPortal"
		sh_root.add_child(gate)
		for gz_v in [-2.85, 2.85]:
			var gz := float(gz_v)
			_add_bunker_box(gate, "ShaftGatePost", Vector3(0.34, 3.74, 0.34), Vector3(3.35, 1.72, gz), timber_m, true)
			var g_brace := _add_bunker_box(gate, "ShaftGateBrace", Vector3(0.22, 1.25, 0.22), Vector3(3.35, 2.95, gz * 0.82), timber_m, false)
			g_brace.rotation_degrees.x = 42.0 * (-1.0 if gz > 0.0 else 1.0)
		_add_bunker_box(gate, "ShaftGateLintel", Vector3(0.38, 0.36, 6.70), Vector3(3.35, 3.55, 0.0), timber_m, false)
		_add_bunker_box(gate, "ShaftGateTrim", Vector3(0.46, 0.14, 6.90), Vector3(3.35, 3.78, 0.0), iron_m, false)
		# Massive Steinschwelle: Innenkante x=3.05 schliesst buendig an Aufzugs-Vorderkante, Oberkante y=0.0
		_add_bunker_box(gate, "ShaftSill", Vector3(1.10, 0.50, 6.60), Vector3(3.60, -0.25, 0.0), stone_m, true)

		# Drei echte Minenschienen + Prellbock buendig ab Innenkante x=3.05 (+X)
		for ti in 3:
			var rail := StructureCatalog.instantiate_structure("schiene_gerade", true)
			if rail != null:
				rail.position = Vector3(4.05 + float(ti) * 2.0, 0.0, 0.0)
				rail.rotation_degrees.y = 90.0
				sh_root.add_child(rail)
		var buf := StructureCatalog.instantiate_structure("schiene_prellbock", true)
		if buf != null:
			buf.position = Vector3(9.80, 0.0, 0.0)
			buf.rotation_degrees.y = 90.0
			sh_root.add_child(buf)

		# Stabiler A-Rahmen-Holz-Foerderturm zentriert ueber dem Aufzug (x=1.92), fest auf CollarCapN/S verankert
		for sz_v in [-3.48, 3.48]:
			var sz := float(sz_v)
			var leg_l := _add_bunker_box(sh_root, "ALegL", Vector3(0.30, 5.15, 0.30), Vector3(1.07, 3.685, sz), timber_m, false)
			leg_l.rotation_degrees.z = -12.6
			var leg_r := _add_bunker_box(sh_root, "ALegR", Vector3(0.30, 5.15, 0.30), Vector3(2.77, 3.685, sz), timber_m, false)
			leg_r.rotation_degrees.z = 12.6
			_add_bunker_box(sh_root, "ACross", Vector3(2.75, 0.24, 0.26), Vector3(1.92, 3.55, sz), timber_m, false)
			_add_bunker_box(sh_root, "ATopBeam", Vector3(1.65, 0.28, 0.32), Vector3(1.92, 6.15, sz), timber_m, false)
		_add_bunker_box(sh_root, "AxleBeam", Vector3(0.32, 0.32, 7.60), Vector3(1.92, 6.15, 0.0), steel_m, false)
		_add_pitched_roof(sh_root, Vector3(1.92, 6.29, 0.0), 3.2, 7.9, 1.05, roof_m, timber_m, timber_m, "ShaftRoof")

		# Stahl-Haengetraeger (PulleyBracketN/S) zwischen AxleBeam & Seilscheiben-Achse (kein Schweben!)
		_add_bunker_box(sh_root, "PulleyBracketN", Vector3(0.26, 1.48, 0.14), Vector3(1.92, 5.48, -0.32), steel_m, false)
		_add_bunker_box(sh_root, "PulleyBracketS", Vector3(0.26, 1.48, 0.14), Vector3(1.92, 5.48, 0.32), steel_m, false)
		var wheel := MeshInstance3D.new()
		wheel.name = "PulleyWheel"
		var wm := CylinderMesh.new()
		wm.top_radius = 0.90
		wm.bottom_radius = 0.90
		wm.height = 0.22
		wm.radial_segments = 16
		wheel.mesh = wm
		wheel.material_override = iron_m
		wheel.rotation_degrees.x = 90.0
		wheel.position = Vector3(1.92, 4.95, 0.0)
		sh_root.add_child(wheel)
		var hub := MeshInstance3D.new()
		hub.name = "PulleyHub"
		var hm := CylinderMesh.new()
		hm.top_radius = 0.22
		hm.bottom_radius = 0.22
		hm.height = 0.86
		hub.mesh = hm
		hub.material_override = _bunker_brass_mat
		hub.rotation_degrees.x = 90.0
		hub.position = Vector3(1.92, 4.95, 0.0)
		sh_root.add_child(hub)

		# Feste vertikale Stahl-Fuehrungsschienen bis in ShaftPitFloor + Querstreben oben, im Kragen & ueber Sohle
		var guide_bot_y := shaft_floor_local_y - 0.36
		var guide_h := 6.15 - guide_bot_y
		var guide_cy := (6.15 + guide_bot_y) * 0.5
		_add_bunker_box(sh_root, "ShaftGuideRailN", Vector3(0.18, guide_h, 0.18), Vector3(1.92, guide_cy, -1.22), steel_m, false)
		_add_bunker_box(sh_root, "ShaftGuideRailS", Vector3(0.18, guide_h, 0.18), Vector3(1.92, guide_cy, 1.22), steel_m, false)
		for by_v in [shaft_floor_local_y + 3.20, -1.65, 3.55]:
			var by := float(by_v)
			_add_bunker_box(sh_root, "GuideBraceN", Vector3(0.20, 0.22, 2.38), Vector3(1.92, by, -2.38), timber_m, false)
			_add_bunker_box(sh_root, "GuideBraceS", Vector3(0.20, 0.22, 2.38), Vector3(1.92, by, 2.38), timber_m, false)

		# Begehbarer Lastenaufzug mit echter schiene_gerade buendig an x=3.05 (oben & unten 0.00 m Spalt!)
		var cage := Node3D.new()
		cage.name = "ShaftCage"
		cage.position = Vector3(1.92, 0.0, 0.0)
		sh_root.add_child(cage)
		_add_bunker_box(cage, "CageFloor", Vector3(2.20, 0.16, 2.20), Vector3(0.0, -0.08, 0.0), plank_m, true)
		_add_bunker_box(cage, "CageFrameRim", Vector3(2.28, 0.12, 2.28), Vector3(0.0, -0.10, 0.0), iron_m, false)
		_add_bunker_box(cage, "CageFrontLip", Vector3(0.08, 0.05, 2.16), Vector3(1.09, -0.025, 0.0), steel_m, false)
		var cage_rail := StructureCatalog.instantiate_structure("schiene_gerade", false)
		if cage_rail != null:
			cage_rail.name = "CageMineRail"
			cage_rail.position = Vector3(0.09, 0.0, 0.0)
			cage_rail.scale = Vector3(1.0, 1.0, 1.04)
			cage_rail.rotation_degrees.y = 90.0
			cage.add_child(cage_rail)
		else:
			_add_bunker_box(cage, "CageDeckRailN", Vector3(2.16, 0.04, 0.07), Vector3(0.0, 0.02, -0.52), steel_m, false)
			_add_bunker_box(cage, "CageDeckRailS", Vector3(2.16, 0.04, 0.07), Vector3(0.0, 0.02, 0.52), steel_m, false)
		for cx_v in [-1.04, 1.04]:
			for cz_v in [-1.04, 1.04]:
				_add_bunker_box(cage, "CagePost", Vector3(0.10, 2.66, 0.10), Vector3(float(cx_v), 1.25, float(cz_v)), iron_m, false)
		for ry_v in [0.45, 0.95]:
			_add_bunker_box(cage, "CageRailW", Vector3(0.06, 0.06, 2.12), Vector3(-1.04, float(ry_v), 0.0), iron_m, false)
			_add_bunker_box(cage, "CageRailN", Vector3(2.12, 0.06, 0.06), Vector3(0.0, float(ry_v), -1.04), iron_m, false)
			_add_bunker_box(cage, "CageRailS", Vector3(2.12, 0.06, 0.06), Vector3(0.0, float(ry_v), 1.04), iron_m, false)
		_add_bunker_box(cage, "CageTopW", Vector3(0.09, 0.09, 2.18), Vector3(-1.04, 2.53, 0.0), iron_m, false)
		_add_bunker_box(cage, "CageTopE", Vector3(0.09, 0.09, 2.18), Vector3(1.04, 2.53, 0.0), iron_m, false)
		_add_bunker_box(cage, "CageTopN", Vector3(2.18, 0.09, 0.09), Vector3(0.0, 2.53, -1.04), iron_m, false)
		_add_bunker_box(cage, "CageTopS", Vector3(2.18, 0.09, 0.09), Vector3(0.0, 2.53, 1.04), iron_m, false)
		_add_bunker_box(cage, "CageYokeX", Vector3(2.22, 0.12, 0.14), Vector3(0.0, 2.53, 0.0), steel_m, false)
		_add_bunker_box(cage, "CageYokeZ", Vector3(0.14, 0.12, 2.22), Vector3(0.0, 2.53, 0.0), steel_m, false)
		_add_bunker_box(cage, "CageHook", Vector3(0.24, 0.24, 0.24), Vector3(0.0, 2.66, 0.0), _bunker_brass_mat, false)
		for sy_v in [1.30, 2.42]:
			for sz_v in [-1.17, 1.17]:
				_add_bunker_box(cage, "CageGuideShoe", Vector3(0.24, 0.16, 0.18), Vector3(0.0, float(sy_v), float(sz_v)), steel_m, false)

		# Feste untere Schacht-Station & ausgerichteter Schienen-Stollen auf Sohlen-Niveau (World Y=18.50)
		_add_bunker_box(sh_root, "ShaftPitFloor", Vector3(6.60, 0.40, 6.60), Vector3(0.0, shaft_floor_local_y - 0.36, 0.0), stone_m, true)
		_add_bunker_box(sh_root, "ShaftBottomLanding", Vector3(2.20, 0.42, 5.60), Vector3(4.15, shaft_floor_local_y - 0.21, 0.0), stone_m, true)
		_add_bunker_box(sh_root, "ShaftBottomTrackbed", Vector3(13.60, 0.42, 4.40), Vector3(12.05, shaft_floor_local_y - 0.21, 0.0), stone_m, true)

		var bot_rails := Node3D.new()
		bot_rails.name = "ShaftBottomRails"
		sh_root.add_child(bot_rails)
		for bi in 7:
			var b_rail := StructureCatalog.instantiate_structure("schiene_gerade", true)
			if b_rail != null:
				b_rail.name = "BottomRail_%d" % bi
				b_rail.position = Vector3(4.05 + float(bi) * 2.0, shaft_floor_local_y, 0.0)
				b_rail.rotation_degrees.y = 90.0
				bot_rails.add_child(b_rail)
		var b_buf := StructureCatalog.instantiate_structure("schiene_prellbock", true)
		if b_buf != null:
			b_buf.name = "BottomRailBuffer"
			b_buf.position = Vector3(17.80, shaft_floor_local_y, 0.0)
			b_buf.rotation_degrees.y = 90.0
			bot_rails.add_child(b_buf)

		# 4 Holz-Ausbaurahmen im unteren Schienen-Stollen + Laternen fest an Rahmen/Schachtwand
		var frame_xs := [3.35, 7.35, 11.35, 15.35]
		for fi in frame_xs.size():
			var fx := float(frame_xs[fi])
			var post_z := 2.65 if fi == 0 else 2.05
			var frm := Node3D.new()
			frm.name = "BottomMineFrame_%d" % fi
			sh_root.add_child(frm)
			for sz_v in [-post_z, post_z]:
				var sz := float(sz_v)
				_add_bunker_box(frm, "FramePost", Vector3(0.28, 3.15, 0.28), Vector3(fx, shaft_floor_local_y + 1.575, sz), timber_m, true)
				var f_brace := _add_bunker_box(frm, "FrameBrace", Vector3(0.20, 0.90, 0.20), Vector3(fx, shaft_floor_local_y + 2.75, sz + (-0.34 if sz > 0.0 else 0.34)), timber_m, false)
				f_brace.rotation_degrees.x = 42.0 * (-1.0 if sz > 0.0 else 1.0)
			_add_bunker_box(frm, "FrameTopBeam", Vector3(0.30, 0.28, post_z * 2.0 + 0.36), Vector3(fx, shaft_floor_local_y + 3.15, 0.0), timber_m, false)
		for lx_v in [3.35, 7.35, 15.35]:
			var lxv := float(lx_v)
			_add_bunker_box(sh_root, "BottomLanternRod", Vector3(0.05, 0.32, 0.05), Vector3(lxv, shaft_floor_local_y + 2.98, 1.65), iron_m, false)
			_add_lantern_fixture(sh_root, Vector3(lxv, shaft_floor_local_y + 2.76, 1.65), Color(1.0, 0.78, 0.42), 2.8, 16.0)
		_add_bunker_box(sh_root, "BottomWallLanternArm", Vector3(0.10, 0.10, 0.80), Vector3(1.92, shaft_floor_local_y + 3.05, -2.85), iron_m, false)
		_add_lantern_fixture(sh_root, Vector3(1.92, shaft_floor_local_y + 2.83, -2.55), Color(1.0, 0.78, 0.42), 3.0, 18.0)

		# Kräftiges Tragseil exakt zwischen PulleyWheel (4.95) und CageHook (2.66)
		var cable := MeshInstance3D.new()
		cable.name = "ShaftCable"
		var cbm := CylinderMesh.new()
		cbm.top_radius = 0.055
		cbm.bottom_radius = 0.055
		cbm.height = 2.29
		cbm.radial_segments = 10
		cable.mesh = cbm
		cable.material_override = steel_m
		cable.position = Vector3(1.92, 3.805, 0.0)
		sh_root.add_child(cable)

		# Einzige Aufzug-Steuerung oben: animierte Seilwinde mit schwenkbarem Hebel vorn (x=4.38, z=2.10)
		var winch := Node3D.new()
		winch.name = "ShaftWinchControl"
		winch.position = Vector3(4.38, 0.0, 2.10)
		sh_root.add_child(winch)
		_add_bunker_box(winch, "WinchBase", Vector3(0.76, 0.36, 0.76), Vector3(0.0, -0.02, 0.0), stone_m, true)
		_add_bunker_box(winch, "WinchPost", Vector3(0.26, 0.96, 0.26), Vector3(0.0, 0.64, 0.0), timber_m, true)
		_add_bunker_box(winch, "WinchCross", Vector3(0.30, 0.14, 0.56), Vector3(0.0, 0.86, 0.0), iron_m, false)
		_add_bunker_box(winch, "WinchCheekN", Vector3(0.34, 0.44, 0.07), Vector3(0.0, 0.98, -0.23), iron_m, false)
		_add_bunker_box(winch, "WinchCheekS", Vector3(0.34, 0.44, 0.07), Vector3(0.0, 0.98, 0.23), iron_m, false)
		var w_drum := MeshInstance3D.new()
		w_drum.name = "WinchDrum"
		var wdm := CylinderMesh.new()
		wdm.top_radius = 0.20
		wdm.bottom_radius = 0.20
		wdm.height = 0.44
		wdm.radial_segments = 14
		w_drum.mesh = wdm
		w_drum.material_override = iron_m
		w_drum.rotation_degrees.x = 90.0
		w_drum.position = Vector3(0.0, 1.05, 0.0)
		winch.add_child(w_drum)
		var lever_pivot := Node3D.new()
		lever_pivot.name = "LeverPivot"
		lever_pivot.position = Vector3(0.0, 1.05, 0.0)
		lever_pivot.rotation_degrees.z = -28.0
		winch.add_child(lever_pivot)
		_add_bunker_box(lever_pivot, "WinchLeverCollar", Vector3(0.20, 0.20, 0.10), Vector3(0.0, 0.0, 0.29), steel_m, false)
		_add_bunker_box(lever_pivot, "WinchLever", Vector3(0.07, 0.72, 0.07), Vector3(0.0, 0.36, 0.31), _bunker_brass_mat, false)
		_add_bunker_box(lever_pivot, "WinchGrip", Vector3(0.09, 0.09, 0.26), Vector3(0.0, 0.72, 0.42), timber_m, false)

		# Synchronisierter unterer Aufzug-Hebel auf ShaftBottomLanding (x=4.38, y=shaft_floor_local_y, z=2.10)
		var b_winch := Node3D.new()
		b_winch.name = "ShaftBottomWinchControl"
		b_winch.position = Vector3(4.38, shaft_floor_local_y, 2.10)
		sh_root.add_child(b_winch)
		_add_bunker_box(b_winch, "WinchBase", Vector3(0.76, 0.36, 0.76), Vector3(0.0, -0.02, 0.0), stone_m, true)
		_add_bunker_box(b_winch, "WinchPost", Vector3(0.26, 0.96, 0.26), Vector3(0.0, 0.64, 0.0), timber_m, true)
		_add_bunker_box(b_winch, "WinchCross", Vector3(0.30, 0.14, 0.56), Vector3(0.0, 0.86, 0.0), iron_m, false)
		_add_bunker_box(b_winch, "WinchCheekN", Vector3(0.34, 0.44, 0.07), Vector3(0.0, 0.98, -0.23), iron_m, false)
		_add_bunker_box(b_winch, "WinchCheekS", Vector3(0.34, 0.44, 0.07), Vector3(0.0, 0.98, 0.23), iron_m, false)
		var b_drum := MeshInstance3D.new()
		b_drum.name = "WinchDrum"
		b_drum.mesh = wdm
		b_drum.material_override = iron_m
		b_drum.rotation_degrees.x = 90.0
		b_drum.position = Vector3(0.0, 1.05, 0.0)
		b_winch.add_child(b_drum)
		var b_lever_pivot := Node3D.new()
		b_lever_pivot.name = "LeverPivot"
		b_lever_pivot.position = Vector3(0.0, 1.05, 0.0)
		b_lever_pivot.rotation_degrees.z = -28.0
		b_winch.add_child(b_lever_pivot)
		_add_bunker_box(b_lever_pivot, "WinchLeverCollar", Vector3(0.20, 0.20, 0.10), Vector3(0.0, 0.0, 0.29), steel_m, false)
		_add_bunker_box(b_lever_pivot, "WinchLever", Vector3(0.07, 0.72, 0.07), Vector3(0.0, 0.36, 0.31), _bunker_brass_mat, false)
		_add_bunker_box(b_lever_pivot, "WinchGrip", Vector3(0.09, 0.09, 0.26), Vector3(0.0, 0.72, 0.42), timber_m, false)

		# Umlenkrolle am Portalsturz + straffes Zugseil von der Seilscheibe ueber Umlenkrolle zur Windentrommel
		_add_bunker_box(sh_root, "GuideSheaveBracket", Vector3(0.36, 0.28, 0.16), Vector3(3.49, 3.47, 1.72), steel_m, false)
		var sheave := MeshInstance3D.new()
		sheave.name = "GuideSheave"
		var shm := CylinderMesh.new()
		shm.top_radius = 0.22
		shm.bottom_radius = 0.22
		shm.height = 0.10
		shm.radial_segments = 14
		sheave.mesh = shm
		sheave.material_override = iron_m
		sheave.rotation_degrees.x = 90.0
		sheave.position = Vector3(3.62, 3.36, 1.72)
		sh_root.add_child(sheave)
		_add_cable_segment(sh_root, "WinchCableA", Vector3(2.48, 5.65, 0.0), Vector3(3.62, 3.38, 1.72), 0.04, steel_m)
		_add_cable_segment(sh_root, "WinchCableB", Vector3(3.62, 3.36, 1.72), Vector3(4.24, 1.18, 2.10), 0.04, steel_m)

		shaft_lifts.append({
			"root": sh_root,
			"cage": cage,
			"cable": cable,
			"wheel": wheel,
			"drum": w_drum,
			"drums": [w_drum, b_drum],
			"lever_pivot": lever_pivot,
			"lever_pivots": [lever_pivot, b_lever_pivot],
			"lever_angle_deg": -28.0,
			"lever_target_deg": -28.0,
			"wheel_angle": 0.0,
			"winch_pos": sh_p + Vector3(4.38, 0.9, 2.10),
			"winch_positions": [sh_p + Vector3(4.38, 0.9, 2.10), sh_p + Vector3(4.38, shaft_floor_local_y + 0.9, 2.10)],
			"top_y": 0.0,
			"bottom_y": lift_bottom_local_y,
			"cage_local_y": 0.0,
			"target_local_y": 0.0,
			"at_bottom": false,
			"moving": false,
		})

		# Interaktive Front-Schachtleiter direkt hinter dem Hebel (x=2.96, z=2.10, per [E] besteigbar!)
		var ladder := Node3D.new()
		ladder.name = "ShaftLadder"
		sh_root.add_child(ladder)
		var lad_min_y := shaft_floor_local_y
		var lad_top_y := 0.90
		var lad_h := lad_top_y - lad_min_y
		var lad_cy := (lad_top_y + lad_min_y) * 0.5
		for lz_v in [1.78, 2.42]:
			var lz := float(lz_v)
			_add_bunker_box(ladder, "LadderRail", Vector3(0.09, lad_h, 0.09), Vector3(2.96, lad_cy, lz), timber_m, false)
			_add_bunker_box(ladder, "LadderHookBar", Vector3(0.36, 0.08, 0.08), Vector3(3.12, 0.06, lz), steel_m, false)
			_add_bunker_box(ladder, "LadderHookClamp", Vector3(0.08, 0.12, 0.08), Vector3(3.28, 0.02, lz), steel_m, false)
			var sy_off := -0.35
			while sy_off >= lad_min_y + 4.4:
				_add_bunker_box(ladder, "LadderStandoff", Vector3(0.75, 0.08, 0.08), Vector3(3.33, sy_off, lz), steel_m, false)
				sy_off -= 2.4
		var rung_y := 0.06
		while rung_y >= lad_min_y + 0.30:
			_add_bunker_box(ladder, "LadderRung", Vector3(0.06, 0.06, 0.68), Vector3(2.96, rung_y, 2.10), plank_m, false)
			rung_y -= 0.38
		shaft_ladders.append({
			"root": sh_root,
			"rung_x": sh_p.x + 2.96,
			"climb_x": sh_p.x + 2.52,
			"climb_z": sh_p.z + 2.10,
			"min_y": sh_p.y + lad_min_y,
			"max_y": sh_p.y,
			"exit_top_pos": sh_p + Vector3(3.50, 0.08, 2.10),
			"exit_bottom_pos": sh_p + Vector3(3.50, shaft_floor_local_y + 0.08, 2.10),
		})

		# Geschmiedete Laterne mit Haltestange direkt unter dem Portalsturz (nur 18:00-06:00 an!)
		_add_bunker_box(sh_root, "LanternHangerRod", Vector3(0.05, 0.30, 0.05), Vector3(3.35, 3.38, 2.25), iron_m, false)
		_add_lantern_fixture(sh_root, Vector3(3.35, 3.16, 2.25), Color(1.0, 0.78, 0.40), 2.4, 15.0, true, "ShaftPortalLantern")
		landmarks["schachtkopf"] = sh_p + Vector3(7.0, 1.8, 0.0)
		landmarks["minenschacht_foerderaufzug"] = sh_p + Vector3(7.0, 1.8, 0.0)
		landmarks["schachtkopf_unten"] = sh_p + Vector3(7.0, shaft_floor_local_y + 1.5, 0.0)

	# 2) Oberboden-Bunkertuer: breiter 4-seitig geschlossener Stahlbeton-Bunker (8.70 m aussen / 6.80 m innen)
	# mit breiten Zwischenetagen, null Z-Fighting, tuergesteuertem Innenlicht & einzeln abbaubarer Treppe!
	var be_p := generator.get_surface_bunker_entry_pos()
	if be_p != Vector3.ZERO:
		var be_col := generator.get_column_info(int(floor(be_p.x)), int(floor(be_p.z)))
		var be_style := VillageBiomeStyles.get_style(int(be_col["biome"]))
		var wall_m := _make_pbr_mat(
			"bunker_portal_sand_weathered",
			"res://assets/textures/pbr/sandstone_diff.jpg",
			"res://assets/textures/pbr/sandstone_nor.jpg",
			"res://assets/textures/pbr/sandstone_rough.jpg",
			Color(0.66, 0.58, 0.48), 0.94, 0.02, 0.34
		) if bool(be_style.get("use_sandstone", false)) else _bunker_mat
		var steel_m := _bunker_metal_mat
		var rust_m := _bunker_rust_mat
		var trim_m := _bunker_brass_mat

		# Gelaende-Pad 14 cm unter Bunkerboden -> kein Grafikflattern mit Vorplatz/Schwelle/Boden!
		generator.register_terrain_pad(be_p.x, be_p.z, 5.6, 5.2, 0.0, be_p.y - 0.14, 9.5, 3.0, false)

		var be_root := Node3D.new()
		be_root.name = "Surface_Bunkertuer"
		be_root.position = Vector3(be_p.x, be_p.y, be_p.z)
		add_child(be_root)
		_register_cullable(be_root, be_p.x, be_p.z, 640.0)
		StructureCatalog.register_clear_zone(be_p.x, be_p.z, 12.0)

		# Seitenwaende (x in [-4.35,-3.40] / [+3.40,+4.35], z in [-2.85,+2.95]) — 0 Overlap mit Front-/Rueckwand!
		_add_bunker_box(be_root, "EntryWallL_Front", Vector3(0.95, 3.60, 2.90), Vector3(-3.875, 1.40, 1.50), wall_m, true, "Bunker-Seitenwand", 6)
		_add_bunker_box(be_root, "EntryWallL_Back", Vector3(0.95, 3.60, 2.90), Vector3(-3.875, 1.40, -1.40), wall_m, true, "Bunker-Seitenwand", 6)
		_add_bunker_box(be_root, "EntrySkirtL", Vector3(0.95, 2.60, 5.80), Vector3(-3.875, -1.70, 0.05), wall_m, true, "Bunker-Sockelwand", 6)
		_add_bunker_box(be_root, "EntryWallR_Front", Vector3(0.95, 3.60, 2.90), Vector3(3.875, 1.40, 1.50), wall_m, true, "Bunker-Seitenwand", 6)
		_add_bunker_box(be_root, "EntryWallR_Back", Vector3(0.95, 3.60, 2.90), Vector3(3.875, 1.40, -1.40), wall_m, true, "Bunker-Seitenwand", 6)
		_add_bunker_box(be_root, "EntrySkirtR", Vector3(0.95, 2.60, 5.80), Vector3(3.875, -1.70, 0.05), wall_m, true, "Bunker-Sockelwand", 6)

		# RUECKWAND KOMPLETT GESCHLOSSEN (x in [-4.35,+4.35], z in [-3.75,-2.85])
		_add_bunker_box(be_root, "EntryBackWall_L", Vector3(4.35, 3.60, 0.90), Vector3(-2.175, 1.40, -3.30), wall_m, true, "Bunker-Rückwand", 6)
		_add_bunker_box(be_root, "EntryBackWall_R", Vector3(4.35, 3.60, 0.90), Vector3(2.175, 1.40, -3.30), wall_m, true, "Bunker-Rückwand", 6)
		_add_bunker_box(be_root, "EntrySkirtBack", Vector3(8.70, 2.60, 0.90), Vector3(0.0, -1.70, -3.30), wall_m, true, "Bunker-Sockelwand", 6)
		_add_bunker_box(be_root, "EntryBackButtressL", Vector3(0.64, 3.40, 0.56), Vector3(-2.35, 1.30, -4.03), wall_m, true, "Bunker-Strebepfeiler", 5)
		_add_bunker_box(be_root, "EntryBackButtressR", Vector3(0.64, 3.40, 0.56), Vector3(2.35, 1.30, -4.03), wall_m, true, "Bunker-Strebepfeiler", 5)

		# FRONTWAND (z in [+2.95,+3.65]) + Sturz STRIKT oberhalb y=2.86 (kein Ueberstand ueber Stahlrahmen!)
		_add_bunker_box(be_root, "EntryFrontWallL", Vector3(3.10, 3.60, 0.70), Vector3(-2.80, 1.40, 3.30), wall_m, true, "Bunker-Frontwand", 6)
		_add_bunker_box(be_root, "EntryFrontWallR", Vector3(3.10, 3.60, 0.70), Vector3(2.80, 1.40, 3.30), wall_m, true, "Bunker-Frontwand", 6)
		_add_bunker_box(be_root, "EntryFrontLintel", Vector3(2.50, 0.34, 0.70), Vector3(0.0, 3.03, 3.30), wall_m, true, "Bunker-Frontsturz", 6)

		# Seitliche Fluegelmauern & Strebepfeiler ausserhalb des Stahlrahmens
		for side_v in [-1.0, 1.0]:
			var s := float(side_v)
			var side_lbl := "L" if s < 0.0 else "R"
			var wing := _add_bunker_box(be_root, "EntryWing" + side_lbl, Vector3(0.88, 3.40, 2.80), Vector3(s * 4.55, 0.05, 3.85), wall_m, true, "Bunker-Flügelmauer", 5)
			wing.rotation_degrees.y = -s * 20.0
			var butt := _add_bunker_box(be_root, "EntryButtress" + side_lbl, Vector3(0.58, 3.10, 0.84), Vector3(s * 1.88, 1.15, 3.96), wall_m, true, "Bunker-Strebepfeiler", 5)
			butt.rotation_degrees.x = -8.0

		# Schweres Stahlbetondach (y in [3.20,3.82], 0 Overlap mit Waenden) + 4-seitige Bruestung ohne Eck-Overlap
		_add_bunker_box(be_root, "EntryRoof_L", Vector3(4.55, 0.62, 7.90), Vector3(-2.275, 3.51, -0.05), wall_m, true, "Bunker-Dachplatte", 6)
		_add_bunker_box(be_root, "EntryRoof_R", Vector3(4.55, 0.62, 7.90), Vector3(2.275, 3.51, -0.05), wall_m, true, "Bunker-Dachplatte", 6)
		_add_bunker_box(be_root, "EntryParapetF", Vector3(9.10, 0.42, 0.42), Vector3(0.0, 4.03, 3.69), wall_m, true, "Bunker-Brüstung", 4)
		_add_bunker_box(be_root, "EntryParapetB", Vector3(9.10, 0.42, 0.42), Vector3(0.0, 4.03, -3.79), wall_m, true, "Bunker-Brüstung", 4)
		_add_bunker_box(be_root, "EntryParapetL", Vector3(0.42, 0.42, 7.06), Vector3(-4.34, 4.03, -0.05), wall_m, true, "Bunker-Brüstung", 4)
		_add_bunker_box(be_root, "EntryParapetR", Vector3(0.42, 0.42, 7.06), Vector3(4.34, 4.03, -0.05), wall_m, true, "Bunker-Brüstung", 4)
		_add_bunker_box(be_root, "VentBox", Vector3(1.55, 0.65, 1.15), Vector3(-1.80, 4.145, -0.90), rust_m, true, "Bunker-Belüftung", 4, "eisen")
		var pipe := MeshInstance3D.new()
		pipe.name = "VentPipe"
		var pm := CylinderMesh.new()
		pm.top_radius = 0.18
		pm.bottom_radius = 0.18
		pm.height = 1.25
		pipe.mesh = pm
		pipe.material_override = rust_m
		pipe.position = Vector3(1.95, 4.445, -0.90)
		_add_box_collider(pipe, Vector3(0.42, 1.25, 0.42), true, "Bunker-Abluftrohr", true, 3, "eisen", 1)
		be_root.add_child(pipe)

		# Komplett geschlossener 4-seitiger Panzerstahl-Tuerrahmen (0 koplanare Ueberlappungen!)
		_add_bunker_box(be_root, "SteelFrameL", Vector3(0.29, 2.36, 0.78), Vector3(-1.105, 1.18, 3.30), steel_m, true, "Bunker-Stahlrahmen", 6, "eisen")
		_add_bunker_box(be_root, "SteelFrameR", Vector3(0.29, 2.36, 0.78), Vector3(1.105, 1.18, 3.30), steel_m, true, "Bunker-Stahlrahmen", 6, "eisen")
		_add_bunker_box(be_root, "SteelFrameTop", Vector3(2.50, 0.50, 0.80), Vector3(0.0, 2.61, 3.30), steel_m, true, "Bunker-Stahlrahmen", 6, "eisen")
		var hood := _add_bunker_box(be_root, "SteelRainHood", Vector3(2.74, 0.14, 0.92), Vector3(0.0, 2.88, 3.96), rust_m, true, "Bunker-Regendach", 4, "eisen")
		hood.rotation_degrees.x = 14.0
		_add_bunker_box(be_root, "EntryThreshold", Vector3(2.50, 0.18, 0.82), Vector3(0.0, -0.09, 3.36), steel_m, true, "Bunker-Stahlschwelle", 5, "eisen")
		_add_bunker_box(be_root, "EntryThresholdSub", Vector3(2.50, 0.22, 0.70), Vector3(0.0, -0.29, 3.30), wall_m, true, "Bunker-Sockelwand", 5)
		_add_bunker_box(be_root, "EntryApronPad", Vector3(4.40, 0.50, 2.50), Vector3(0.0, -0.27, 5.02), wall_m, true, "Bunker-Vorplatz", 5)
		var apron_ramp := _add_bunker_box(be_root, "EntryApronRamp", Vector3(4.40, 0.14, 0.65), Vector3(0.0, -0.14, 6.56), wall_m, true, "Bunker-Auffahrt", 4)
		apron_ramp.rotation_degrees.x = 11.0
		_add_bunker_box(be_root, "BrassBadge", Vector3(0.92, 0.22, 0.08), Vector3(0.0, 2.62, 3.74), trim_m, true, "Bunker-Plakette", 2, "eisen")

		var b_style := {"key": "bunker_surface", "is_metal": true, "wood": Color(0.56, 0.60, 0.64), "trim": Color(0.72, 0.56, 0.30)}
		var b_door := BuildingDoor.new()
		b_door.name = "SurfaceBunkerDoor"
		b_door.position = Vector3(0.0, 0.015, 3.30)
		b_door.front_only = true
		b_door.setup("Oberboden-Bunkertür", 1.90, 2.345, false, -96.0, b_style)
		be_root.add_child(b_door)
		building_doors.append(b_door)
		_surface_bunker_door = b_door
		_has_surface_bunker_door = true
		b_door.state_changed.connect(func(_o: bool) -> void: update_surface_bunker_interior_lights())

		# Aussen-Tuerlampe: leuchtet NUR in der Daemmerung/Nacht (18:00-06:00 Uhr)!
		_add_bunker_fixture(be_root, Vector3(0.0, 3.04, 3.96), Color(1.0, 0.66, 0.30), 2.3, 13.0, true, "SurfaceBunkerDoorLamp")

		# Breites geschlossenes Beton-Treppenhaus mit breiten 180°-Zwischenetagen & tuergesteuertem Innenlicht bis Y=43.0
		_build_surface_bunker_stairwell(be_root, be_p.y, wall_m, _bunker_floor_mat, steel_m, rust_m)
		landmarks["bunkertuer_oben"] = be_p + Vector3(0.0, 1.8, 6.2)


func _build_surface_bunker_stairwell(
	be_root: Node3D,
	be_y: float,
	wall_m: Material,
	_floor_m: Material,
	steel_m: Material,
	rust_m: Material
) -> void:
	var stair_root := Node3D.new()
	stair_root.name = "BunkerStairwell"
	be_root.add_child(stair_root)

	var stair_step_m := _make_pbr_mat(
		"bunker_stair_concrete",
		"res://assets/models/buildings/haus_schmied_stone_wall_medieval_diff.jpg",
		"res://assets/models/buildings/haus_schmied_stone_wall_medieval_nor.jpg",
		"res://assets/models/buildings/haus_schmied_stone_wall_medieval_rough.png",
		Color(0.62, 0.64, 0.68), 0.90, 0.04, 0.55
	)

	var bottom_local_y := 43.0 - be_y
	var total_drop := maxf(6.0, be_y - 43.0)
	# Ungerade Laufzahl >= 3 -> angenehme Steigung + letzter Lauf endet links hinten am Ausgang!
	var num_flights := maxi(3, 2 * int(floor(total_drop / 3.0)) + 1)
	var step_drop := total_drop / float(num_flights)

	# Oberes Einstiegs-Podest (z in [+1.15,+2.95], y in [-0.26,0.00], 0 Overlap mit Schwelle & Seitenwaenden!)
	_add_bunker_box(stair_root, "EntryInteriorFloor", Vector3(6.78, 0.26, 1.80), Vector3(0.0, -0.13, 2.05), stair_step_m, true, "Bunker-Einstiegspodest", 6)
	# Absturzsicherung rechts oben -> leitet sauber nach links auf Lauf 0
	_add_bunker_box(stair_root, "EntryGuardRailTop", Vector3(3.12, 0.08, 0.08), Vector3(1.76, 0.94, 1.18), rust_m, true, "Bunker-Geländer", 3, "eisen")
	_add_bunker_box(stair_root, "EntryGuardRailMid", Vector3(3.12, 0.05, 0.05), Vector3(1.76, 0.50, 1.18), rust_m, true, "Bunker-Geländer", 3, "eisen")
	_add_bunker_box(stair_root, "EntryGuardPostL", Vector3(0.08, 0.98, 0.08), Vector3(0.24, 0.49, 1.18), steel_m, true, "Bunker-Geländer", 3, "eisen")
	_add_bunker_box(stair_root, "EntryGuardPostM", Vector3(0.08, 0.98, 0.08), Vector3(1.76, 0.49, 1.18), steel_m, true, "Bunker-Geländer", 3, "eisen")
	_add_bunker_box(stair_root, "EntryGuardPostR", Vector3(0.08, 0.98, 0.08), Vector3(3.28, 0.49, 1.18), steel_m, true, "Bunker-Geländer", 3, "eisen")
	_surface_bunker_interior_lamps.append(_add_bunker_fixture(stair_root, Vector3(0.0, 3.08, 0.35), Color(0.95, 0.86, 0.68), 2.0, 12.0, false, "StairTopLamp"))

	# Geschlossene modulare Beton-Schachtwaende bis zur Sohle Y=43.0 (exakt fluchtend mit oberen Waenden!)
	var wall_top_side := -3.00
	var seg_idx := 0
	var cur_top := wall_top_side
	while cur_top > bottom_local_y + 0.05:
		var seg_bot := maxf(bottom_local_y - 0.30, cur_top - 3.0)
		var seg_h := cur_top - seg_bot
		var seg_cy := (cur_top + seg_bot) * 0.5
		_add_bunker_box(stair_root, "StairWallL_%d" % seg_idx, Vector3(0.95, seg_h, 5.80), Vector3(-3.875, seg_cy, 0.05), wall_m, true, "Bunker-Schachtwand", 6)
		_add_bunker_box(stair_root, "StairWallR_%d" % seg_idx, Vector3(0.95, seg_h, 5.80), Vector3(3.875, seg_cy, 0.05), wall_m, true, "Bunker-Schachtwand", 6)
		# Rueckwand oben komplett zu; unten bei [bottom_local_y, bottom_local_y + 2.75] 2.80 m breite Ausgangsoeffnung x in [-2.20,+0.60]!
		var exit_top := bottom_local_y + 2.75
		if seg_bot >= exit_top - 0.01:
			_add_bunker_box(stair_root, "StairWallB_%d" % seg_idx, Vector3(8.70, seg_h, 0.90), Vector3(0.0, seg_cy, -3.30), wall_m, true, "Bunker-Schachtwand", 6)
		else:
			if cur_top > exit_top:
				var lint_h := cur_top - exit_top
				_add_bunker_box(stair_root, "StairExitLintel_%d" % seg_idx, Vector3(8.70, lint_h, 0.90), Vector3(0.0, (cur_top + exit_top) * 0.5, -3.30), wall_m, true, "Bunker-Ausgangssturz", 6)
			var low_top := minf(cur_top, exit_top)
			var low_h := low_top - seg_bot
			var low_cy := (low_top + seg_bot) * 0.5
			_add_bunker_box(stair_root, "StairExitWallL_%d" % seg_idx, Vector3(2.15, low_h, 0.90), Vector3(-3.275, low_cy, -3.30), wall_m, true, "Bunker-Ausgangswand", 6)
			_add_bunker_box(stair_root, "StairExitWallR_%d" % seg_idx, Vector3(3.75, low_h, 0.90), Vector3(2.475, low_cy, -3.30), wall_m, true, "Bunker-Ausgangswand", 6)
		cur_top = seg_bot
		seg_idx += 1

	# Vordere Schachtwand (f_top=-0.40 unter EntryThresholdSub) & Mittel-Kernwand (z in [-1.15,+1.15])
	var front_idx := 0
	var f_top := -0.40
	while f_top > bottom_local_y + 0.05:
		var f_bot := maxf(bottom_local_y - 0.30, f_top - 3.0)
		var f_h := f_top - f_bot
		var f_cy := (f_top + f_bot) * 0.5
		_add_bunker_box(stair_root, "StairWallF_%d" % front_idx, Vector3(8.70, f_h, 0.70), Vector3(0.0, f_cy, 3.30), wall_m, true, "Bunker-Schachtwand", 6)
		f_top = f_bot
		front_idx += 1

	var core_idx := 0
	var c_top := -0.26
	while c_top > bottom_local_y + 0.05:
		var c_bot := maxf(bottom_local_y, c_top - 3.0)
		var c_h := c_top - c_bot
		var c_cy := (c_top + c_bot) * 0.5
		_add_bunker_box(stair_root, "StairCore_%d" % core_idx, Vector3(0.24, c_h, 2.00), Vector3(0.0, c_cy, 0.0), wall_m, true, "Bunker-Mittelwand", 6)
		c_top = c_bot
		core_idx += 1

	# Unterer Stahlrahmen am Ausgang (x in [-2.20,+0.60]) + echte Bunkertuer + Bodenplatte
	_add_bunker_box(stair_root, "StairExitFrameL", Vector3(0.20, 2.75, 0.94), Vector3(-2.10, bottom_local_y + 1.375, -3.30), steel_m, true, "Bunker-Stahlrahmen", 6, "eisen")
	_add_bunker_box(stair_root, "StairExitFrameR", Vector3(0.20, 2.75, 0.94), Vector3(0.50, bottom_local_y + 1.375, -3.30), steel_m, true, "Bunker-Stahlrahmen", 6, "eisen")
	_add_bunker_box(stair_root, "StairExitFrameTop", Vector3(2.80, 0.24, 0.96), Vector3(-0.80, bottom_local_y + 2.66, -3.30), steel_m, true, "Bunker-Stahlrahmen", 6, "eisen")
	var exit_door := BuildingDoor.new()
	exit_door.name = "OberbunkerExitDoor"
	exit_door.position = Vector3(-0.80, bottom_local_y, -3.30)
	exit_door.front_only = true
	exit_door.setup("Oberbunker-Ausgangstür", 2.40, 2.54, false, 98.0, {"key": "bunker_exit", "is_metal": true, "wood": Color(0.36, 0.40, 0.46), "trim": Color(0.76, 0.62, 0.34)})
	stair_root.add_child(exit_door)
	building_doors.append(exit_door)
	_add_bunker_box(stair_root, "StairBottomFloor", Vector3(6.80, 0.40, 5.80), Vector3(0.0, bottom_local_y - 0.20, 0.05), stair_step_m, true, "Bunker-Bodenplatte", 6)

	# Wechselnde, einzeln abbaubare Treppenlaeufe (StairFlight_*) mit deutlich breiteren 180°-Zwischenetagen!
	var run_len := 2.00
	var slope_len := sqrt(run_len * run_len + step_drop * step_drop)
	var thick := 0.18
	for fi in num_flights:
		var is_even := (fi % 2 == 0)
		var lane_x := -1.78 if is_even else 1.78
		var lane_w := 3.26
		var z_local_start := run_len * 0.5 if is_even else -run_len * 0.5
		var z_local_end := -z_local_start
		var y_top := -float(fi) * step_drop
		var y_bot := -float(fi + 1) * step_drop
		var tilt_x := -atan2(step_drop, run_len) if is_even else atan2(step_drop, run_len)
		var top_mid := Vector3(lane_x, (y_top + y_bot) * 0.5, 0.0)
		var normal_down := Vector3(0.0, cos(tilt_x), sin(tilt_x))
		var c_off := -normal_down * (thick * 0.5)

		var flight_grp := Node3D.new()
		flight_grp.name = "StairFlight_%d" % fi
		flight_grp.position = top_mid
		stair_root.add_child(flight_grp)

		var ramp_sb := StaticBody3D.new()
		ramp_sb.name = "StairRampCollider_%d" % fi
		ramp_sb.position = c_off
		ramp_sb.rotation.x = tilt_x
		ramp_sb.collision_layer = 1
		ramp_sb.set_meta("village_structure", true)
		ramp_sb.set_meta("structure_label", "Bunker-Treppe")
		ModularBuildingSystem.make_breakable_part(flight_grp, ramp_sb, "Bunker-Treppe", 5, "stein", 2)
		var r_cs := CollisionShape3D.new()
		var r_bs := BoxShape3D.new()
		r_bs.size = Vector3(lane_w, thick, slope_len)
		r_cs.shape = r_bs
		ramp_sb.add_child(r_cs)
		flight_grp.add_child(ramp_sb)

		# Sichtbare Beton-Unterplatte leicht zurueckgesetzt (stoesst nicht durch Podestkanten!)
		var soffit := _add_bunker_box(flight_grp, "StairSoffit_%d" % fi, Vector3(lane_w, thick, slope_len - 0.08), c_off - normal_down * 0.04, wall_m, false)
		soffit.rotation.x = tilt_x
		# 8 Stufen strikt innerhalb [-run_len/2, +run_len/2] -> kein Z-Fighting an den Zwischenetagen!
		var step_cnt := 8
		var step_d := run_len / float(step_cnt)
		var step_h := step_drop / float(step_cnt)
		for si in step_cnt:
			var t := (float(si) + 0.5) / float(step_cnt)
			var sz_l := lerpf(z_local_start, z_local_end, t)
			var sy_top_l := step_drop * 0.5 - float(si) * step_h
			var box_h := step_h + 0.10
			_add_bunker_box(flight_grp, "StairStep_%d_%d" % [fi, si], Vector3(lane_w - 0.04, box_h, step_d), Vector3(0.0, sy_top_l - box_h * 0.5, sz_l), stair_step_m, false)

		# Stahlgelaender an der Mittelwand-Seite (lokal relativ zu top_mid)
		var local_rail_x := (-0.24 if is_even else 0.24) - lane_x
		var rail_bar := _add_bunker_box(flight_grp, "StairRail_%d" % fi, Vector3(0.06, 0.06, slope_len), Vector3(local_rail_x, 0.88, 0.0), rust_m, false)
		rail_bar.rotation.x = tilt_x
		_add_bunker_box(flight_grp, "StairRailPostT_%d" % fi, Vector3(0.07, 0.94, 0.07), Vector3(local_rail_x, step_drop * 0.5 + 0.44, z_local_start), steel_m, false)
		_add_bunker_box(flight_grp, "StairRailPostB_%d" % fi, Vector3(0.07, 0.94, 0.07), Vector3(local_rail_x, -step_drop * 0.5 + 0.44, z_local_end), steel_m, false)

		# Breite 180°-Zwischenetage ("Treppenwende"): hinten 6.78x2.00 m, vorn 6.78x2.10 m!
		if fi < num_flights - 1:
			var land_d := 2.00 if is_even else 2.10
			var land_z := -1.85 if is_even else 1.90
			_add_bunker_box(stair_root, "StairLanding_%d" % fi, Vector3(6.78, 0.24, land_d), Vector3(0.0, y_bot - 0.12, land_z), stair_step_m, true, "Bunker-Treppenpodest", 6)
			if fi >= 1 and fi % 2 == 1:
				var ceil_y_l := (-0.26 if fi == 1 else (y_bot + 2.0 * step_drop - 0.24)) - 0.08
				_surface_bunker_interior_lamps.append(_add_bunker_fixture(stair_root, Vector3(0.0, ceil_y_l, 2.05), Color(0.96, 0.82, 0.56), 2.0, 11.5, false, "StairTurnLamp_%d" % fi))
			elif fi >= 2 and fi % 2 == 0:
				var ceil_y_l := (y_bot + 2.0 * step_drop - 0.24) - 0.08
				_surface_bunker_interior_lamps.append(_add_bunker_fixture(stair_root, Vector3(0.0, ceil_y_l, -2.00), Color(0.96, 0.82, 0.56), 2.0, 11.5, false, "StairTurnLamp_%d" % fi))

	# Ausgangsleuchte direkt vor dem unteren Stollen-Durchgang (ebenfalls tuergesteuert!)
	_surface_bunker_interior_lamps.append(_add_bunker_fixture(stair_root, Vector3(-0.80, bottom_local_y + 2.45, -2.00), Color(0.96, 0.78, 0.46), 2.1, 12.0, false, "StairBottomLamp"))
	update_surface_bunker_interior_lights()
	var _be_done := stair_root != null


func _place_abandoned_fels_bunker(generator: TerrainGenerator) -> void:
	var slot := generator.get_abandoned_bunker_slot()
	if slot == Vector3.ZERO:
		return
	var bx := slot.x
	var by := slot.y
	var bz := slot.z
	_abandoned_bunker_rooms = ["Eingang", "Lager", "Schlafbereich", "Technik"]

	var ab_root := Node3D.new()
	ab_root.name = "Abandoned_Fels_Bunker"
	ab_root.position = Vector3(bx, by, bz)
	add_child(ab_root)
	_register_cullable(ab_root, bx, bz, 220.0, true, by)

	var rusty_m := _make_pbr_mat(
		"ab_bunker_wall",
		"res://assets/models/buildings/haus_kirche_zwei_boegen_temple_stone_umbrakar_diff.jpg",
		"res://assets/models/buildings/haus_kirche_zwei_boegen_temple_stone_umbrakar_nor.jpg",
		"res://assets/models/buildings/haus_kirche_zwei_boegen_temple_stone_umbrakar_rough.png",
		Color(0.68, 0.62, 0.56), 0.94, 0.06, 0.36
	)
	var cot_m := _bunker_crate_mat
	var kc_mat := StandardMaterial3D.new()
	kc_mat.albedo_color = Color(0.26, 0.88, 1.0)
	kc_mat.emission_enabled = true
	kc_mat.emission = Color(0.22, 0.82, 1.0)
	kc_mat.emission_energy_multiplier = 2.0

	# Boden & Decke ueber alle 4 verbundenen Raeume (Eingang, Lager, Schlafbereich, Technik)
	_add_bunker_box(ab_root, "AB_Boden", Vector3(15.6, 0.4, 16.8), Vector3(0.0, -0.2, -3.5), _bunker_floor_mat)
	_add_bunker_box(ab_root, "AB_Decke", Vector3(15.6, 0.4, 16.8), Vector3(0.0, 3.8, -3.5), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_L", Vector3(0.4, 4.0, 16.8), Vector3(-7.6, 1.8, -3.5), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_R", Vector3(0.4, 4.0, 16.8), Vector3(7.6, 1.8, -3.5), rusty_m)
	for rib_z_v in [2.0, -1.5, -5.5, -9.5]:
		var rz := float(rib_z_v)
		_add_bunker_box(ab_root, "AB_RibL", Vector3(0.28, 3.65, 0.34), Vector3(-7.28, 1.82, rz), _bunker_rust_mat, false)
		_add_bunker_box(ab_root, "AB_RibR", Vector3(0.28, 3.65, 0.34), Vector3(7.28, 1.82, rz), _bunker_rust_mat, false)
		_add_bunker_box(ab_root, "AB_Girder", Vector3(14.8, 0.28, 0.32), Vector3(0.0, 3.48, rz), _bunker_rust_mat, false)
	# Echter 2.4 m breiter Eingangsdurchgang in AB_Wand_V (Z = +4.8) fuer Treppengang & Schacht-Stollen!
	_add_bunker_box(ab_root, "AB_Wand_V_L", Vector3(6.6, 4.0, 0.4), Vector3(-4.5, 1.8, 4.8), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_V_R", Vector3(6.6, 4.0, 0.4), Vector3(4.5, 1.8, 4.8), rusty_m)
	_add_bunker_box(ab_root, "AB_Wand_V_Oben", Vector3(2.5, 1.4, 0.4), Vector3(0.0, 3.1, 4.8), rusty_m)
	var ab_door := BuildingDoor.new()
	ab_door.name = "AbandonedBunkerDoor"
	ab_door.position = Vector3(0.0, 0.0, 4.8)
	ab_door.front_only = true
	ab_door.setup("Verlassene Bunkertür", 2.25, 2.38, false, 98.0, {"key": "bunker_ab", "is_metal": true, "wood": Color(0.54, 0.48, 0.44), "trim": Color(0.68, 0.54, 0.32)})
	ab_root.add_child(ab_door)
	building_doors.append(ab_door)

	_add_bunker_box(ab_root, "AB_Wand_H", Vector3(15.6, 4.0, 0.4), Vector3(0.0, 1.8, -11.8), rusty_m)
	# Offene Trennwaende mit breitem Durchgang zwischen den 4 Bereichen
	_add_bunker_box(ab_root, "AB_Div_Mid_L", Vector3(5.6, 4.0, 0.35), Vector3(-4.8, 1.8, -3.5), rusty_m)
	_add_bunker_box(ab_root, "AB_Div_Mid_R", Vector3(5.6, 4.0, 0.35), Vector3(4.8, 1.8, -3.5), rusty_m)
	# Einrichtung: Lager (links vorne), Schlafbereich (links hinten), Technik (rechts hinten)
	_add_bunker_box(ab_root, "Lager_Regal", Vector3(1.0, 2.2, 3.8), Vector3(-6.2, 1.1, 0.6), _bunker_metal_mat)
	_add_bunker_box(ab_root, "Lager_Kiste", Vector3(1.0, 0.9, 1.0), Vector3(-4.5, 0.45, 2.2), cot_m)
	var ab_style := {"key": "bunker_ab", "wood": Color(0.46, 0.36, 0.26), "trim": Color(0.30, 0.32, 0.36)}
	_build_openable_crate(ab_root, "BunkerTruhe_15", "Bunker-Vorratskiste", "kiste", Vector3(-4.2, 0.0, 0.4), 90.0, ab_style, "bunker_verlassen")
	_build_openable_crate(ab_root, "BunkerTruhe_8", "Bunker-Schmuckkiste", "kleine_kiste", Vector3(-4.2, 0.0, -1.2), 90.0, ab_style, "bunker_verlassen")
	_build_openable_barrel(ab_root, "BunkerFass_3", "Bunker-Fass", Vector3(5.6, 0.0, 1.8), 0.0, ab_style, "bunker_verlassen")
	_add_bunker_box(ab_root, "Schlaf_Bett_1", Vector3(2.2, 0.6, 1.0), Vector3(-5.6, 0.3, -7.2), cot_m)
	_add_bunker_box(ab_root, "Schlaf_Bett_2", Vector3(2.2, 0.6, 1.0), Vector3(-5.6, 0.3, -9.4), cot_m)
	_add_bunker_box(ab_root, "Technik_Konsole", Vector3(3.2, 1.1, 1.2), Vector3(4.8, 0.55, -9.5), _bunker_metal_mat)
	_add_bunker_box(ab_root, "Keycard_Beacon", Vector3(0.42, 0.14, 0.28), Vector3(4.8, 1.18, -9.3), kc_mat, false)
	_abandoned_bunker_console_pos = Vector3(bx + 4.8, by + 1.1, bz - 8.5)
	# Schwache alte Notlampen mit Kaefig-Fassung
	_add_bunker_fixture(ab_root, Vector3(0.0, 3.42, 1.5), Color(0.95, 0.80, 0.54), 2.1, 11.0)
	_add_bunker_fixture(ab_root, Vector3(-4.6, 3.42, -8.2), Color(0.92, 0.72, 0.48), 1.8, 10.0)
	_add_bunker_fixture(ab_root, Vector3(4.6, 3.42, -8.2), Color(0.76, 0.86, 0.92), 1.8, 10.0)
	landmarks["bunker_verlassen"] = Vector3(bx, by + 1.2, bz + 2.6)


func _place_underground_bunker(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	# Aktiver geschuetzter Tiefenfels-Bunker (exakt in vorgekerbter Kammer von TerrainGenerator!)
	var slot := generator.get_active_bunker_slot()
	var bx := slot.x if slot != Vector3.ZERO else spawn_pos.x - 120.0
	var bz := slot.z if slot != Vector3.ZERO else spawn_pos.z - 110.0
	var surf_y := float(generator.get_column_info(int(floor(bx)), int(floor(bz)))["surface_y"])
	var by := slot.y if slot != Vector3.ZERO else clampf(surf_y - 46.0, 17.0, 20.5)
	_bunker_layer_id = UndergroundLayerSystem.get_layer_id_at(by, surf_y)
	var purposes := ["Forschung", "Lager", "Kommando", "Zuflucht"]
	_active_bunker_purpose = str(purposes[posmod(generator.world_seed.master_hash, purposes.size())])

	var vault_root := Node3D.new()
	vault_root.name = "Underground_Bunker"
	vault_root.position = Vector3(bx, by, bz)
	add_child(vault_root)
	_register_cullable(vault_root, bx, bz, 220.0, true, by)

	# 1) Großer, geschmückter Bunker-Flur & Vorraum (X = -4.2 .. +3.4, Z = +0.2 .. +8.4)
	_add_bunker_box(vault_root, "Vorraum_Boden", Vector3(7.8, 0.4, 8.4), Vector3(-0.4, -0.2, 4.3), _bunker_floor_mat)
	_add_bunker_box(vault_root, "Vorraum_Runner", Vector3(2.10, 0.04, 7.9), Vector3(0.0, 0.015, 4.25), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Vorraum_Decke", Vector3(7.8, 0.4, 8.4), Vector3(-0.4, 3.65, 4.3), _bunker_mat)
	_add_bunker_box(vault_root, "Vorraum_Wand_L", Vector3(0.45, 3.9, 8.4), Vector3(-4.2, 1.72, 4.3), _bunker_mat)
	# Gepanzerter Eingangsrahmen in den Bunker-Flur (Z = +8.4, Durchgang X = -1.35 .. +1.35)
	_add_bunker_box(vault_root, "Vorraum_Rueck_L", Vector3(3.0, 3.9, 0.48), Vector3(-2.85, 1.72, 8.4), _bunker_mat)
	_add_bunker_box(vault_root, "Vorraum_Rueck_R", Vector3(2.2, 3.9, 0.48), Vector3(2.45, 1.72, 8.4), _bunker_mat)
	_add_bunker_box(vault_root, "Vorraum_Rueck_Oben", Vector3(2.9, 1.25, 0.48), Vector3(0.0, 3.08, 8.4), _bunker_mat)
	# Schwerer Stahl-Tuerrahmen am Bunkereingang + Umbrakar-Blau Sektor-Lichtbalken
	_add_bunker_box(vault_root, "Eingang_FrameL", Vector3(0.30, 3.45, 0.62), Vector3(-1.38, 1.72, 8.42), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Eingang_FrameR", Vector3(0.30, 3.45, 0.62), Vector3(1.38, 1.72, 8.42), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Eingang_Lintel", Vector3(3.15, 0.34, 0.66), Vector3(0.0, 2.58, 8.44), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Eingang_Schwelle", Vector3(2.75, 0.06, 0.72), Vector3(0.0, 0.03, 8.42), _bunker_rust_mat, false)
	var sector_blue_mat := StandardMaterial3D.new()
	sector_blue_mat.albedo_color = Color("#2E86DE")
	sector_blue_mat.emission_enabled = true
	sector_blue_mat.emission = Color("#2E86DE")
	sector_blue_mat.emission_energy_multiplier = 2.2
	_add_bunker_box(vault_root, "Eingang_SectorLight", Vector3(1.85, 0.12, 0.10), Vector3(0.0, 2.74, 8.74), sector_blue_mat, false)

	# Innerer Stahl-Schott-Rahmen bei Z = +5.4 (unterteilt Vorraum-Eingangszone & Tresor-Flur)
	_add_bunker_box(vault_root, "Schott_PilasterL", Vector3(0.36, 3.45, 0.38), Vector3(-1.62, 1.72, 5.4), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Schott_PilasterR", Vector3(0.36, 3.45, 0.38), Vector3(1.62, 1.72, 5.4), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Schott_Sturz", Vector3(3.60, 0.34, 0.40), Vector3(0.0, 3.22, 5.4), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Schott_FluegelL", Vector3(2.35, 3.45, 0.24), Vector3(-2.90, 1.72, 5.4), _bunker_mat)
	_add_bunker_box(vault_root, "Schott_WarnStreifenL", Vector3(0.14, 1.4, 0.42), Vector3(-1.42, 1.25, 5.4), _bunker_brass_mat, false)
	_add_bunker_box(vault_root, "Schott_WarnStreifenR", Vector3(0.14, 1.4, 0.42), Vector3(1.42, 1.25, 5.4), _bunker_brass_mat, false)

	# Sockelleisten, Stahlrippen & Decken-Quertraeger im grossen Flur
	_add_bunker_box(vault_root, "Vor_BaseL", Vector3(0.16, 0.24, 8.1), Vector3(-3.92, 0.12, 4.3), _bunker_metal_mat, false)
	for rz_v in [1.1, 3.2, 5.4, 7.5]:
		var rz := float(rz_v)
		_add_bunker_box(vault_root, "Vor_RibL", Vector3(0.28, 3.48, 0.30), Vector3(-3.88, 1.74, rz), _bunker_metal_mat, false)
		_add_bunker_box(vault_root, "Vor_Girder", Vector3(7.3, 0.24, 0.28), Vector3(-0.35, 3.34, rz), _bunker_metal_mat, false)
	# Kabelrohre / Rohrleitungen an der linken Flurwand mit Messing-Schellen
	for py_v in [2.62, 2.88]:
		var pipe := MeshInstance3D.new()
		var ppm := CylinderMesh.new()
		ppm.top_radius = 0.058
		ppm.bottom_radius = 0.058
		ppm.height = 8.0
		pipe.mesh = ppm
		pipe.material_override = _bunker_rust_mat
		pipe.rotation_degrees.x = 90.0
		pipe.position = Vector3(-3.82, float(py_v), 4.3)
		vault_root.add_child(pipe)
		for bz_v in [1.1, 3.2, 5.4, 7.5]:
			var clamp_m := _add_bunker_box(vault_root, "PipeClamp", Vector3(0.14, 0.15, 0.10), Vector3(-3.82, float(py_v), float(bz_v)), _bunker_brass_mat, false)
			clamp_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Flur-Schmuck & Einrichtung: Wandschraenke, Schaltkonsole, Vorratskisten, Stahlfaesser, Warnstreifen
	_add_bunker_box(vault_root, "Flur_Konsole_L", Vector3(0.75, 1.15, 2.10), Vector3(-3.55, 0.58, 2.2), _bunker_metal_mat)
	_add_bunker_box(vault_root, "Flur_Konsole_LED", Vector3(0.08, 0.18, 1.65), Vector3(-3.16, 1.02, 2.2), sector_blue_mat, false)
	_add_bunker_box(vault_root, "Flur_Spind_1", Vector3(0.72, 2.15, 0.85), Vector3(-3.56, 1.08, 6.7), _bunker_metal_mat)
	_add_bunker_box(vault_root, "Flur_Spind_2", Vector3(0.72, 2.15, 0.85), Vector3(-3.56, 1.08, 7.62), _bunker_rust_mat)
	_add_bunker_box(vault_root, "Flur_Kiste_1", Vector3(0.88, 0.78, 0.88), Vector3(-3.35, 0.39, 4.15), _bunker_crate_mat)
	_add_bunker_box(vault_root, "Flur_Kiste_2", Vector3(0.78, 0.72, 0.78), Vector3(-3.35, 1.14, 4.18), _bunker_crate_mat)
	_add_bunker_box(vault_root, "Flur_Kiste_R", Vector3(0.85, 0.78, 0.85), Vector3(2.45, 0.39, 7.35), _bunker_crate_mat)
	for brl_p in [Vector3(-2.55, 0.48, 7.45), Vector3(-2.12, 0.48, 7.65), Vector3(2.65, 0.48, 6.35)]:
		var brl := MeshInstance3D.new()
		var bm_c := CylinderMesh.new()
		bm_c.top_radius = 0.26
		bm_c.bottom_radius = 0.26
		bm_c.height = 0.96
		bm_c.radial_segments = 12
		brl.mesh = bm_c
		brl.material_override = _bunker_rust_mat
		brl.position = brl_p
		vault_root.add_child(brl)

	# Fels-Einbettungs-Kragen (BunkerFelsMantel) aussen rund um die Frontwand:
	# Von der Hoehle aus sieht man NUR den gepanzerten Bunkereingang mitten im Tiefenfels — KEINE freien Beton-Aussenwaende!
	var rock_collar_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/pbr/basalt_diff.jpg"):
		rock_collar_mat.albedo_texture = ResourceLoader.load("res://assets/textures/pbr/basalt_diff.jpg") as Texture2D
	if ResourceLoader.exists("res://assets/textures/pbr/basalt_nor.jpg"):
		rock_collar_mat.normal_enabled = true
		rock_collar_mat.normal_texture = ResourceLoader.load("res://assets/textures/pbr/basalt_nor.jpg") as Texture2D
	if ResourceLoader.exists("res://assets/textures/pbr/basalt_rough.jpg"):
		rock_collar_mat.roughness_texture = ResourceLoader.load("res://assets/textures/pbr/basalt_rough.jpg") as Texture2D
	rock_collar_mat.albedo_color = Color(0.54, 0.56, 0.60)
	rock_collar_mat.roughness = 0.88
	rock_collar_mat.uv1_triplanar = true
	rock_collar_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	_add_bunker_box(vault_root, "BunkerFelsMantel_L", Vector3(3.4, 4.6, 1.15), Vector3(-3.25, 1.9, 9.05), rock_collar_mat)
	_add_bunker_box(vault_root, "BunkerFelsMantel_R", Vector3(3.4, 4.6, 1.15), Vector3(3.25, 1.9, 9.05), rock_collar_mat)
	_add_bunker_box(vault_root, "BunkerFelsMantel_Oben", Vector3(9.8, 1.8, 1.35), Vector3(0.0, 3.85, 9.05), rock_collar_mat)
	for rf_spec in [
		{"id": "fels_basalt", "pos": Vector3(-2.35, -0.1, 9.45), "sc": Vector3(1.55, 2.25, 1.35), "yaw": 24.0},
		{"id": "fels_schiefer", "pos": Vector3(2.40, -0.1, 9.45), "sc": Vector3(1.60, 2.30, 1.35), "yaw": -32.0},
		{"id": "fels_basalt", "pos": Vector3(-3.65, 0.2, 8.95), "sc": Vector3(1.85, 2.65, 1.55), "yaw": 68.0},
		{"id": "fels_basalt", "pos": Vector3(3.75, 0.2, 8.95), "sc": Vector3(1.85, 2.65, 1.55), "yaw": -58.0},
		{"id": "fels_schiefer", "pos": Vector3(0.0, 3.35, 9.35), "sc": Vector3(2.8, 0.95, 1.30), "yaw": 12.0},
	]:
		var rp_path := "res://assets/models/rocks/%s.glb" % str(rf_spec["id"])
		if ResourceLoader.exists(rp_path):
			var rp_res := ResourceLoader.load(rp_path)
			if rp_res is PackedScene:
				var rock_prop := (rp_res as PackedScene).instantiate() as Node3D
				if rock_prop != null:
					rock_prop.name = "BunkerFels_" + str(rf_spec["id"])
					rock_prop.position = rf_spec["pos"] as Vector3
					rock_prop.scale = rf_spec["sc"] as Vector3
					rock_prop.rotation_degrees.y = float(rf_spec["yaw"])
					var rf_sb := StaticBody3D.new()
					rf_sb.name = "RockPropCollider"
					rf_sb.collision_layer = 1
					var rf_cs := CollisionShape3D.new()
					var rf_bx := BoxShape3D.new()
					rf_bx.size = Vector3(1.1, 1.2, 1.1)
					rf_cs.shape = rf_bx
					rf_cs.position = Vector3(0.0, 0.55, 0.0)
					rf_sb.add_child(rf_cs)
					rock_prop.add_child(rf_sb)
					vault_root.add_child(rock_prop)

	# Sicherheits-Nebenraum rechts vom Flur (X = +3.4 .. +10.0, Z = +0.2 .. +7.4) — komplett geschlossene Aussenwand ohne Nebentuer hinter dem Schalter!
	_add_bunker_box(vault_root, "Sec_Boden", Vector3(6.8, 0.4, 7.4), Vector3(6.7, -0.2, 3.8), _bunker_floor_mat)
	_add_bunker_box(vault_root, "Sec_Decke", Vector3(6.8, 0.4, 7.4), Vector3(6.7, 3.65, 3.8), _bunker_mat)
	_add_bunker_box(vault_root, "Sec_Wand_R", Vector3(0.55, 3.9, 7.65), Vector3(10.0, 1.72, 3.8), _bunker_mat)
	_add_bunker_box(vault_root, "Sec_Wand_V", Vector3(6.8, 3.9, 0.45), Vector3(6.7, 1.72, 0.2), _bunker_mat)
	_add_bunker_box(vault_root, "Sec_Wand_H", Vector3(6.8, 3.9, 0.45), Vector3(6.7, 1.72, 7.4), _bunker_mat)
	_add_bunker_box(vault_root, "Sec_RibF", Vector3(0.28, 3.48, 0.30), Vector3(3.45, 1.74, 0.55), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Sec_RibB", Vector3(0.28, 3.48, 0.30), Vector3(3.45, 1.74, 7.05), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Sec_Girder", Vector3(6.4, 0.24, 0.28), Vector3(6.7, 3.34, 3.2), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Sec_ServerRack_1", Vector3(1.15, 2.25, 0.78), Vector3(5.6, 1.12, 0.78), _bunker_metal_mat)
	_add_bunker_box(vault_root, "Sec_ServerLED_1", Vector3(0.88, 0.14, 0.06), Vector3(5.6, 1.85, 1.18), sector_blue_mat, false)
	_add_bunker_box(vault_root, "Sec_Crate_1", Vector3(0.9, 0.8, 0.9), Vector3(8.8, 0.4, 6.2), _bunker_crate_mat)
	_add_bunker_box(vault_root, "Sec_Crate_2", Vector3(0.9, 0.8, 0.9), Vector3(7.8, 0.4, 6.2), _bunker_crate_mat)
	# Interaktiver Strom-/Sicherheitsschalter buendig an der geschlossenen Rueckwand (E entriegelt Bunker & loescht Alarm!)
	_add_bunker_box(vault_root, "Security_Panel", Vector3(0.86, 1.70, 0.78), Vector3(9.25, 0.85, 3.2), _bunker_metal_mat)
	_add_bunker_box(vault_root, "Security_Trim", Vector3(0.92, 0.12, 0.84), Vector3(9.25, 1.73, 3.2), _bunker_brass_mat, false)
	var sw_mat := StandardMaterial3D.new()
	sw_mat.albedo_color = Color(0.98, 0.56, 0.14)
	sw_mat.emission_enabled = true
	sw_mat.emission = Color(1.0, 0.48, 0.10)
	sw_mat.emission_energy_multiplier = 2.0
	_add_bunker_box(vault_root, "Security_Lever", Vector3(0.36, 0.36, 0.18), Vector3(8.78, 1.18, 3.2), sw_mat, false)
	_active_bunker_switch_pos = Vector3(bx + 8.1, by + 1.1, bz + 3.2)

	# Schwenkende detaillierte Industrie-Sicherheitskamera (Flansch, Arm, Zylinder-Gehaeuse, Linse, winzige LED)
	var cam_mount := Node3D.new()
	cam_mount.name = "SecurityCameraMount"
	cam_mount.position = Vector3(-3.75, 3.12, 0.70)
	vault_root.add_child(cam_mount)
	var flange := MeshInstance3D.new()
	var flm := CylinderMesh.new()
	flm.top_radius = 0.14
	flm.bottom_radius = 0.14
	flm.height = 0.08
	flange.mesh = flm
	flange.material_override = _bunker_metal_mat
	flange.rotation_degrees.z = 90.0
	cam_mount.add_child(flange)
	_add_bunker_box(cam_mount, "CamArm", Vector3(0.34, 0.07, 0.07), Vector3(0.18, 0.0, 0.0), _bunker_rust_mat, false)
	_security_camera_head = Node3D.new()
	_security_camera_head.name = "CameraHead"
	_security_camera_head.position = Vector3(0.32, -0.06, 0.0)
	cam_mount.add_child(_security_camera_head)
	var barrel := MeshInstance3D.new()
	var brm := CylinderMesh.new()
	brm.top_radius = 0.10
	brm.bottom_radius = 0.11
	brm.height = 0.44
	brm.radial_segments = 12
	barrel.mesh = brm
	barrel.material_override = _bunker_metal_mat
	barrel.rotation_degrees.x = 90.0
	barrel.position = Vector3(0.0, -0.06, 0.18)
	_security_camera_head.add_child(barrel)
	_add_bunker_box(_security_camera_head, "CamHood", Vector3(0.24, 0.05, 0.48), Vector3(0.0, 0.05, 0.22), _bunker_rust_mat, false)
	var lens_m := StandardMaterial3D.new()
	lens_m.albedo_color = Color(0.04, 0.06, 0.09)
	lens_m.metallic = 0.90
	lens_m.roughness = 0.08
	var lens := MeshInstance3D.new()
	var lsm := CylinderMesh.new()
	lsm.top_radius = 0.072
	lsm.bottom_radius = 0.072
	lsm.height = 0.05
	lsm.radial_segments = 12
	lens.mesh = lsm
	lens.material_override = lens_m
	lens.rotation_degrees.x = 90.0
	lens.position = Vector3(0.0, -0.06, 0.40)
	_security_camera_head.add_child(lens)
	_security_camera_led_mat = StandardMaterial3D.new()
	_security_camera_led_mat.albedo_color = Color(0.98, 0.56, 0.12)
	_security_camera_led_mat.emission_enabled = true
	_security_camera_led_mat.emission = Color(0.98, 0.56, 0.12)
	_security_camera_led_mat.emission_energy_multiplier = 1.9
	var led := MeshInstance3D.new()
	var led_s := SphereMesh.new()
	led_s.radius = 0.028
	led_s.height = 0.056
	led.mesh = led_s
	led.material_override = _security_camera_led_mat
	led.position = Vector3(0.07, 0.0, 0.41)
	_security_camera_head.add_child(led)

	# Stirnwand mit Durchgang (Z = 0.0) rund um den Tresorrahmen + Stahl-Einfassung
	_add_bunker_box(vault_root, "Stirn_L", Vector3(3.15, 3.9, 0.5), Vector3(-2.65, 1.72, 0.0), _bunker_mat)
	_add_bunker_box(vault_root, "Stirn_R", Vector3(2.35, 3.9, 0.5), Vector3(2.25, 1.72, 0.0), _bunker_mat)
	_add_bunker_box(vault_root, "Stirn_Oben", Vector3(2.3, 1.30, 0.5), Vector3(0.0, 3.08, 0.0), _bunker_mat)
	_add_bunker_box(vault_root, "Stirn_BaseL", Vector3(2.90, 0.24, 0.14), Vector3(-2.65, 0.12, 0.30), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Stirn_BaseR", Vector3(2.10, 0.24, 0.14), Vector3(2.25, 0.12, 0.30), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Stirn_PilasterL", Vector3(0.26, 3.48, 0.26), Vector3(-1.32, 1.74, 0.30), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Stirn_PilasterR", Vector3(0.26, 3.48, 0.26), Vector3(1.32, 1.74, 0.30), _bunker_metal_mat, false)

	# 2) Begehbarer Bunker-Innenraum hinter der Tresortuer (Z = -0.2 .. -10.8)
	_add_bunker_box(vault_root, "Innen_Boden", Vector3(9.4, 0.4, 11.0), Vector3(0.0, -0.2, -5.6), _bunker_floor_mat)
	_add_bunker_box(vault_root, "Innen_Runner", Vector3(2.0, 0.04, 10.2), Vector3(0.0, 0.015, -5.4), _bunker_metal_mat, false)
	_add_bunker_box(vault_root, "Innen_Decke", Vector3(9.4, 0.4, 11.0), Vector3(0.0, 3.8, -5.6), _bunker_mat)
	_add_bunker_box(vault_root, "Innen_Wand_L", Vector3(0.4, 4.0, 11.0), Vector3(-4.5, 1.8, -5.6), _bunker_mat)
	_add_bunker_box(vault_root, "Innen_Wand_R", Vector3(0.4, 4.0, 11.0), Vector3(4.5, 1.8, -5.6), _bunker_mat)
	_add_bunker_box(vault_root, "Innen_Rueckwand", Vector3(9.4, 4.0, 0.5), Vector3(0.0, 1.8, -11.0), _bunker_mat)
	for iz_v in [-2.0, -5.5, -9.0]:
		var iz := float(iz_v)
		_add_bunker_box(vault_root, "In_RibL", Vector3(0.28, 3.62, 0.30), Vector3(-4.20, 1.80, iz), _bunker_metal_mat, false)
		_add_bunker_box(vault_root, "In_RibR", Vector3(0.28, 3.62, 0.30), Vector3(4.20, 1.80, iz), _bunker_metal_mat, false)
		_add_bunker_box(vault_root, "In_Girder", Vector3(8.7, 0.26, 0.30), Vector3(0.0, 3.48, iz), _bunker_metal_mat, false)

	# Einrichtung im Bunker-Innenraum: PBR Schaltpult, Monitor mit Rahmen, Regale, Kisten
	_add_bunker_box(vault_root, "Schaltpult", Vector3(3.2, 0.95, 1.1), Vector3(0.0, 0.48, -8.2), _bunker_metal_mat)
	_add_bunker_box(vault_root, "Schaltpult_Trim", Vector3(3.3, 0.08, 1.18), Vector3(0.0, 0.98, -8.2), _bunker_brass_mat, false)
	_add_bunker_box(vault_root, "Terminal_Bezel", Vector3(2.28, 0.92, 0.14), Vector3(0.0, 1.48, -8.68), _bunker_metal_mat, false)
	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.18, 0.78, 1.0)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.12, 0.68, 1.0)
	screen_mat.emission_energy_multiplier = 1.9
	_add_bunker_box(vault_root, "Terminal_Screen", Vector3(2.08, 0.72, 0.06), Vector3(0.0, 1.48, -8.61), screen_mat, false)

	# Regal mit echten Ebenen & Pfosten
	_add_bunker_box(vault_root, "Regal_Links_Col", Vector3(0.85, 2.25, 3.65), Vector3(-3.8, 1.12, -5.0), _bunker_metal_mat)
	for sy_v in [0.55, 1.25, 1.95]:
		_add_bunker_box(vault_root, "Regal_Plank", Vector3(0.92, 0.07, 3.72), Vector3(-3.8, float(sy_v), -5.0), _bunker_brass_mat, false)
	_add_bunker_box(vault_root, "Vorratskiste_1", Vector3(0.9, 0.8, 0.9), Vector3(3.5, 0.4, -3.5), _bunker_crate_mat)
	_add_bunker_box(vault_root, "Vorratskiste_2", Vector3(0.9, 0.8, 0.9), Vector3(3.5, 0.4, -4.6), _bunker_crate_mat)
	_add_bunker_box(vault_root, "Vorratskiste_3", Vector3(0.9, 0.8, 0.9), Vector3(3.5, 1.2, -4.05), _bunker_crate_mat)
	_add_bunker_box(vault_root, "Werkbank_Rechts", Vector3(1.1, 0.9, 3.0), Vector3(3.6, 0.45, -7.8), _bunker_metal_mat)
	_add_bunker_box(vault_root, "Werkbank_Top", Vector3(1.18, 0.08, 3.08), Vector3(3.6, 0.93, -7.8), _bunker_crate_mat, false)

	# Industrie-Schutzkaefig-Warnleuchte ueber der Stahl-Tresortuer (kein weisser Klotz!)
	_add_bunker_box(vault_root, "Alarm_Plate", Vector3(0.66, 0.34, 0.08), Vector3(0.0, 2.94, 0.28), _bunker_metal_mat, false)
	_active_bunker_beacon_mat = StandardMaterial3D.new()
	_active_bunker_beacon_mat.albedo_color = Color(0.98, 0.56, 0.12)
	_active_bunker_beacon_mat.emission_enabled = true
	_active_bunker_beacon_mat.emission = Color(0.98, 0.56, 0.12)
	_active_bunker_beacon_mat.emission_energy_multiplier = 1.65
	var dome := MeshInstance3D.new()
	dome.name = "Alarm_Beacon"
	var dm_s := CylinderMesh.new()
	dm_s.top_radius = 0.12
	dm_s.bottom_radius = 0.13
	dm_s.height = 0.20
	dm_s.radial_segments = 12
	dome.mesh = dm_s
	dome.material_override = _active_bunker_beacon_mat
	dome.rotation_degrees.x = 90.0
	dome.position = Vector3(0.0, 2.94, 0.38)
	vault_root.add_child(dome)
	for gx_v in [-0.14, 0.0, 0.14]:
		_add_bunker_box(vault_root, "BeaconCage", Vector3(0.025, 0.28, 0.16), Vector3(float(gx_v), 2.94, 0.41), _bunker_rust_mat, false)
	var b_pl := OmniLight3D.new()
	b_pl.position = Vector3(0.0, 2.86, 0.95)
	b_pl.light_color = Color(0.98, 0.56, 0.12)
	b_pl.light_energy = 2.1
	b_pl.omni_range = 10.0
	b_pl.shadow_enabled = false
	b_pl.distance_fade_enabled = true
	b_pl.distance_fade_begin = 36.0
	b_pl.distance_fade_length = 10.0
	vault_root.add_child(b_pl)
	_active_bunker_beacon_light = b_pl

	# Beleuchtung mit realen Decken-Kaefigleuchten (Eingangs-Vorraum + Flur + Sicherheitsnische + Innenraum)
	_add_bunker_fixture(vault_root, Vector3(0.0, 3.38, 6.9), Color(0.74, 0.88, 1.0), 2.3, 10.5)
	_add_bunker_fixture(vault_root, Vector3(0.0, 3.38, 2.8), Color(0.86, 0.92, 1.0), 2.3, 10.5)
	_add_bunker_fixture(vault_root, Vector3(6.8, 3.38, 3.4), Color(1.0, 0.72, 0.36), 2.1, 10.0)
	_add_bunker_fixture(vault_root, Vector3(0.0, 3.52, -4.0), Color(0.76, 0.90, 1.0), 2.4, 12.0)
	_add_bunker_fixture(vault_root, Vector3(0.0, 3.52, -8.5), Color(0.32, 0.80, 1.0), 2.1, 10.0)
	_add_bunker_light(vault_root, Vector3(-3.8, 2.6, -9.8), Color(1.0, 0.30, 0.16), 1.3, 6.0)
	# Aussenbeleuchtung direkt am Fels-Portal
	_add_bunker_light(vault_root, Vector3(0.0, 2.75, 9.65), Color(0.35, 0.72, 1.0), 2.0, 9.5)

	# 3) Interaktive Eisen-Tresortuer + physischer Lock-Collider (mit E-Taste oeffnen/schliessen!)
	_vault_lock_collider = StaticBody3D.new()
	_vault_lock_collider.name = "VaultLockBlocker"
	_vault_lock_collider.collision_layer = 1
	_vault_lock_collider.position = Vector3(0.0, 1.25, 0.18)
	_vault_lock_col_shape = CollisionShape3D.new()
	var lbs := BoxShape3D.new()
	lbs.size = Vector3(2.2, 2.6, 0.45)
	_vault_lock_col_shape.shape = lbs
	_vault_lock_col_shape.disabled = false
	_vault_lock_collider.add_child(_vault_lock_col_shape)
	vault_root.add_child(_vault_lock_collider)

	var frame := StructureCatalog.instantiate_structure("tresor_tuer_rahmen", true)
	if frame != null:
		frame.position = Vector3(0.0, 0.0, 0.18)
		vault_root.add_child(frame)
		var door := StructureCatalog.instantiate_structure("tresor_tuer_blatt", true)
		if door != null:
			door.position = StructureCatalog.VAULT_HINGE_OFFSET
			door.rotation_degrees.y = 0.0 # Start geschlossen -> erst nach Entriegelung oeffenbar!
			frame.add_child(door)
			_vault_door_node = door
	_vault_door_world_pos = Vector3(bx, by + 1.2, bz + 0.18)

	# 4) 3 feste Bunker-Wachposten registrieren (1x Eingangsrahmen/Vorraum, 1x Sicherheitsschalter, 1x direkt vor Tresortuer!)
	_active_bunker_guard_posts = [
		{
			"id": "guard_entry",
			"label": "Bunker-Wache (Eingang)",
			"pos": Vector3(bx + 0.0, by + 0.05, bz + 6.9),
			"yaw": PI,
		},
		{
			"id": "guard_switch",
			"label": "Bunker-Wache (Schalter)",
			"pos": Vector3(bx + 7.1, by + 0.05, bz + 3.2),
			"yaw": PI * 0.5,
		},
		{
			"id": "guard_vault",
			"label": "Bunker-Wache (Tresortür)",
			"pos": Vector3(bx + 0.0, by + 0.05, bz + 1.8),
			"yaw": PI,
		},
	]

	landmarks["tresor"] = Vector3(bx, by + 1.2, bz + 3.6)
	landmarks["bunker_aktiv"] = Vector3(bx, by + 1.2, bz + 9.8)


func _infer_bunker_part_meta(node_name: String, mat: Material) -> Dictionary:
	var nl := node_name.to_lower()
	if mat == _bunker_metal_mat or mat == _bunker_rust_mat or mat == _bunker_brass_mat \
		or nl.contains("steel") or nl.contains("iron") or nl.contains("metal") \
		or nl.contains("rail") or nl.contains("vent") or nl.contains("pipe") \
		or nl.contains("badge") or nl.contains("frame") or nl.contains("hood") \
		or nl.contains("rib") or nl.contains("girder") or nl.contains("fixture") \
		or nl.contains("cage") or nl.contains("pult") or nl.contains("terminal") \
		or nl.contains("regal") or nl.contains("werkbank") or nl.contains("security"):
		var hp_m := 3 if (nl.contains("badge") or nl.contains("fixture") or nl.contains("rail") or nl.contains("cage")) else 5
		var lbl_m := "Bunker-Stahlteil"
		if nl.contains("frame"): lbl_m = "Bunker-Stahlrahmen"
		elif nl.contains("rail"): lbl_m = "Bunker-Geländer"
		elif nl.contains("vent") or nl.contains("pipe"): lbl_m = "Bunker-Belüftung"
		elif nl.contains("fixture"): lbl_m = "Bunker-Lampe"
		elif nl.contains("pult") or nl.contains("terminal") or nl.contains("regal") or nl.contains("werkbank") or nl.contains("security"): lbl_m = "Bunker-Einrichtung"
		return {"label": lbl_m, "hp": hp_m, "drop_id": "eisen", "drop_count": 1 if hp_m <= 3 else 2}
	if mat == _bunker_crate_mat or nl.contains("crate") or nl.contains("kiste") or nl.contains("wood") \
		or nl.contains("plank") or nl.contains("timber") or nl.contains("post") \
		or nl.contains("beam") or nl.contains("ladder") or nl.contains("steg") \
		or nl.contains("dock") or nl.contains("boot") or nl.contains("bett"):
		return {"label": "Bunkerkiste" if (nl.contains("crate") or nl.contains("kiste")) else "Holzbauteil", "hp": 3, "drop_id": "holzbretter", "drop_count": 2}
	var drop_s := "stein"
	if mat is StandardMaterial3D and str((mat as StandardMaterial3D).resource_name).to_lower().contains("sand"):
		drop_s = "sandstein"
	var lbl_s := "Bunker-Betonwand"
	var hp_s := 6
	if nl.contains("backwall"): lbl_s = "Bunker-Rückwand"
	elif nl.contains("walll") or nl.contains("wallr"): lbl_s = "Bunker-Seitenwand"
	elif nl.contains("front"): lbl_s = "Bunker-Frontwand"
	elif nl.contains("roof") or nl.contains("decke"): lbl_s = "Bunker-Dachplatte"
	elif nl.contains("parapet"):
		lbl_s = "Bunker-Brüstung"
		hp_s = 4
	elif nl.contains("buttress") or nl.contains("wing"):
		lbl_s = "Bunker-Stütze"
		hp_s = 5
	elif nl.contains("landing") or nl.contains("podest"): lbl_s = "Bunker-Treppenpodest"
	return {"label": lbl_s, "hp": hp_s, "drop_id": drop_s, "drop_count": 2}


func _add_bunker_box(
	parent: Node3D,
	node_name: String,
	sz: Vector3,
	pos: Vector3,
	mat: Material,
	with_col: bool = true,
	custom_label: String = "",
	custom_hp: int = 0,
	custom_drop: String = ""
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if with_col:
		var meta := _infer_bunker_part_meta(node_name, mat)
		var p_lbl := custom_label
		if p_lbl.is_empty():
			p_lbl = str(meta["label"])
			var anc: Node = parent
			for _d in 3:
				if anc == null:
					break
				if anc.has_meta("structure_part_prefix"):
					var pref := str(anc.get_meta("structure_part_prefix"))
					var short_lbl := p_lbl.replace("Bunker-Betonwand", "Mauerwerk").replace("Bunker-", "")
					p_lbl = "%s · %s" % [pref, short_lbl]
					break
				anc = anc.get_parent()
		var p_hp := custom_hp if custom_hp > 0 else int(meta["hp"])
		var p_drop := custom_drop if not custom_drop.is_empty() else str(meta["drop_id"])
		var p_cnt := int(meta["drop_count"])
		_add_box_collider(mi, sz, true, p_lbl, true, p_hp, p_drop, p_cnt)
	parent.add_child(mi)
	return mi


func _add_bunker_fixture(
	parent: Node3D,
	pos: Vector3,
	col: Color,
	energy: float,
	rng: float,
	night_only: bool = false,
	fixture_name: String = "BunkerLampe"
) -> Dictionary:
	_add_bunker_box(parent, fixture_name + "_Frame", Vector3(0.92, 0.10, 0.34), pos + Vector3(0.0, 0.04, 0.0), _bunker_metal_mat, true, "Bunker-Lampe", 2, "eisen")
	var diff_m := StandardMaterial3D.new()
	diff_m.albedo_color = col.lerp(Color.WHITE, 0.25)
	diff_m.emission_enabled = true
	diff_m.emission = col
	diff_m.emission_energy_multiplier = 1.35
	_add_bunker_box(parent, fixture_name + "_Diffuser", Vector3(0.76, 0.06, 0.22), pos + Vector3(0.0, -0.02, 0.0), diff_m, false)
	for cx_v in [-0.26, 0.0, 0.26]:
		_add_bunker_box(parent, fixture_name + "_Bar", Vector3(0.03, 0.08, 0.26), pos + Vector3(float(cx_v), -0.03, 0.0), _bunker_rust_mat, false)
	var pl := _add_bunker_light(parent, pos + Vector3(0.0, -0.18, 0.0), col, energy, rng)
	pl.name = fixture_name + "_Light"
	var entry := {
		"name": fixture_name,
		"light": pl,
		"diff_mat": diff_m,
		"on_color": col,
		"on_energy": energy,
		"on_emis_energy": 1.35,
	}
	if night_only:
		entry["on_emis_energy"] = 1.55
		_night_only_lamps.append(entry)
		var is_on := is_night_lamp_time(_last_lamp_time_of_day)
		pl.visible = is_on
		pl.light_energy = energy if is_on else 0.0
		diff_m.emission_enabled = is_on
		diff_m.emission_energy_multiplier = 1.55 if is_on else 0.0
		diff_m.albedo_color = col.lerp(Color.WHITE, 0.25) if is_on else Color(0.28, 0.30, 0.32)
	return entry


func _add_bunker_light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var pl := OmniLight3D.new()
	pl.position = pos
	pl.light_color = col
	pl.light_energy = energy
	pl.omni_range = rng
	pl.shadow_enabled = false
	pl.distance_fade_enabled = true
	pl.distance_fade_begin = 38.0
	pl.distance_fade_length = 12.0
	parent.add_child(pl)
	return pl


func _place_cold_igloo(generator: TerrainGenerator, spawn_pos: Vector3) -> void:
	var res := generator.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_FROST_TUNDRA, 12000)
	if not bool(res.get("found", false)):
		res = generator.find_nearest_biome(spawn_pos.x, spawn_pos.z, TerrainGenerator.BIOME_MOUNTAIN, 12000)
	if not bool(res.get("found", false)):
		return
	var raw_ip: Vector3 = res["pos"]
	var flat_site := _find_flat_spot(generator, raw_ip, 0.0, 48.0, 8.0, 11.0, 13.0)
	var ip: Vector3 = flat_site["pos"]
	var base_y := float(generator.get_column_info(int(floor(ip.x)), int(floor(ip.z)))["surface_y_f"]) - 0.04
	var ig_root := Node3D.new()
	ig_root.name = "Cold_Igloo"
	add_child(ig_root)
	_register_cullable(ig_root, ip.x, ip.z, 640.0)
	var style := VillageBiomeStyles.get_style(TerrainGenerator.BIOME_FROST_TUNDRA)
	generator.register_terrain_pad(ip.x, ip.z, 5.2, 6.2, 0.0, base_y, 5.0, 2.6, false)
	_place_grounded_building(ig_root, "iglu_begehbar", ip.x, ip.z, 0.0, base_y, 0.0, null, style)
	landmarks["iglu"] = Vector3(ip.x, base_y + 1.8, ip.z + 7.2)
