class_name BuildGhostController
extends Node3D

## Visuelles Baurahmen-System im Stil von 'The Forest 2 / Sons of the Forest' (v0.50.0).
## - Taste [B]: Baurahmen-Vorschau ein/aus (blaues Hologramm vor dem Setzen)
## - Taste [R]: 90°-Drehung | Taste [N] / Mausrad: Bauplan wechseln
## - Gueltig (flaches Gelaende + erlaubtes Biom): Umbrakar-Blau (#2E86DE) + weisse Eck-Snap-Punkte
## - Ungueltig (Kollision oder verbotenes Biom, z. B. Bauernhof in Wueste): Rot (#E0484E) + Hinweis
## - LMB: Platziert einen offenen Teilbau-Baurahmen in der Welt
## - Taste [E] am Baurahmen: Baut Modul fuer Modul aus Inventar-Materialien (oder direkt im Flugmodus)
## - Taste [X] am Baurahmen: Entfernt einen unfertigen Baurahmen

signal status_message(msg: String)
signal blueprint_changed(building_id: String, active: bool)
signal build_site_progressed(site_info: Dictionary)

const BUILDABLE_ORDER := [
	"fachwerk_haus",
	"bauernhof_scheune",
	"wuestentempel",
	"windmuehle",
	"blockhaus_wald",
	"wachturm",
	"einzel_fundament",
	"einzel_wand",
	"einzel_dach",
]

var active: bool = false
var selected_idx: int = 0
var yaw_steps: int = 0
var last_valid: bool = false
var last_reason: String = ""
var last_place_pos: Vector3 = Vector3.ZERO
var build_sites: Array[Dictionary] = [] # {"root": Node3D, "building_id": String, "parts": Array, "built_count": int, "pos": Vector3, "yaw": float}

var _ghost_preview: Node3D = null
var _ghost_valid_mat: StandardMaterial3D = null
var _ghost_invalid_mat: StandardMaterial3D = null
var _snap_mat: StandardMaterial3D = null
var _sites_root: Node3D = null
var _hud_panel: PanelContainer = null
var _hud_title: Label = null
var _hud_progress: Label = null
var _hud_list: Label = null
var _hud_hint: Label = null


func _ready() -> void:
	_sites_root = Node3D.new()
	_sites_root.name = "ModularBuildSites"
	add_child(_sites_root)

	_ghost_valid_mat = StandardMaterial3D.new()
	_ghost_valid_mat.albedo_color = Color(0.18, 0.56, 0.94, 0.42)
	_ghost_valid_mat.emission_enabled = true
	_ghost_valid_mat.emission = Color(0.24, 0.72, 1.0)
	_ghost_valid_mat.emission_energy_multiplier = 0.85
	_ghost_valid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_valid_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost_valid_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_ghost_invalid_mat = StandardMaterial3D.new()
	_ghost_invalid_mat.albedo_color = Color(0.92, 0.24, 0.24, 0.46)
	_ghost_invalid_mat.emission_enabled = true
	_ghost_invalid_mat.emission = Color(1.0, 0.26, 0.24)
	_ghost_invalid_mat.emission_energy_multiplier = 0.95
	_ghost_invalid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_invalid_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost_invalid_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_snap_mat = StandardMaterial3D.new()
	_snap_mat.albedo_color = Color("#E6F4FF")
	_snap_mat.emission_enabled = true
	_snap_mat.emission = Color("#E6F4FF")
	_snap_mat.emission_energy_multiplier = 1.6


func attach_hud_to(ui_layer: Node) -> void:
	if ui_layer == null or _hud_panel != null:
		return
	_hud_panel = PanelContainer.new()
	_hud_panel.name = "BuildGhostHUD"
	_hud_panel.visible = false
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.anchor_left = 1.0
	_hud_panel.anchor_right = 1.0
	_hud_panel.anchor_top = 0.0
	_hud_panel.anchor_bottom = 0.0
	_hud_panel.offset_left = -376.0
	_hud_panel.offset_right = -18.0
	_hud_panel.offset_top = 86.0
	_hud_panel.offset_bottom = 296.0

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.043, 0.145, 0.271, 0.88) # Umbrakar Deep Navy (#0B2545)
	sb.border_color = Color("#2E86DE")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	_hud_panel.add_theme_stylebox_override("panel", sb)

	var mg := MarginContainer.new()
	mg.add_theme_constant_override("margin_left", 14)
	mg.add_theme_constant_override("margin_right", 14)
	mg.add_theme_constant_override("margin_top", 10)
	mg.add_theme_constant_override("margin_bottom", 10)
	_hud_panel.add_child(mg)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	mg.add_child(vb)

	_hud_title = Label.new()
	_hud_title.text = "BAURAHMEN: FACHWERK-HAUS"
	_hud_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_title.add_theme_font_size_override("font_size", 13)
	_hud_title.add_theme_color_override("font_color", Color("#E6F4FF"))
	vb.add_child(_hud_title)

	_hud_progress = Label.new()
	_hud_progress.text = "Vorschau aktiv (Gültiger Standort)"
	_hud_progress.add_theme_font_size_override("font_size", 12)
	_hud_progress.add_theme_color_override("font_color", Color("#2BD478"))
	vb.add_child(_hud_progress)

	_hud_list = Label.new()
	_hud_list.text = ""
	_hud_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_list.add_theme_font_size_override("font_size", 11)
	_hud_list.add_theme_color_override("font_color", Color("#A9C8E4"))
	vb.add_child(_hud_list)

	_hud_hint = Label.new()
	_hud_hint.text = "[LMB] Rahmen setzen  |  [R] Drehen  |  [N] Wechsel  |  [B] Aus"
	_hud_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_hint.add_theme_font_size_override("font_size", 11)
	_hud_hint.add_theme_color_override("font_color", Color("#E6F4FF"))
	vb.add_child(_hud_hint)

	ui_layer.add_child(_hud_panel)


func get_selected_building_id() -> String:
	return BUILDABLE_ORDER[posmod(selected_idx, BUILDABLE_ORDER.size())]


func toggle_build_mode() -> bool:
	set_build_mode(not active)
	return active


func set_build_mode(enabled: bool) -> void:
	active = enabled
	if active:
		_rebuild_ghost_preview()
	elif _ghost_preview != null and is_instance_valid(_ghost_preview):
		_ghost_preview.visible = false
	blueprint_changed.emit(get_selected_building_id(), active)
	if active:
		status_message.emit("Baurahmen-Modus: %s ([LMB] setzen, [R] drehen, [N] wechseln)" % str(ModularBuildingSystem.BUILDING_LABELS.get(get_selected_building_id(), "")))


func cycle_blueprint(step: int = 1) -> String:
	selected_idx = posmod(selected_idx + step, BUILDABLE_ORDER.size())
	if active:
		_rebuild_ghost_preview()
	var bid := get_selected_building_id()
	blueprint_changed.emit(bid, active)
	status_message.emit("Bauplan gewählt: %s" % str(ModularBuildingSystem.BUILDING_LABELS.get(bid, bid)))
	return bid


func select_blueprint_by_id(building_id: String) -> void:
	var idx := BUILDABLE_ORDER.find(building_id)
	if idx >= 0:
		selected_idx = idx
		if active:
			_rebuild_ghost_preview()


func rotate_90() -> void:
	yaw_steps = (yaw_steps + 1) % 4


func _rebuild_ghost_preview() -> void:
	if _ghost_preview != null and is_instance_valid(_ghost_preview):
		_ghost_preview.queue_free()
	var bid := get_selected_building_id()
	_ghost_preview = Node3D.new()
	_ghost_preview.name = "GhostPreview_" + bid
	add_child(_ghost_preview)
	var parts := ModularBuildingSystem.get_blueprint_parts(bid)
	var min_x := 999.0
	var max_x := -999.0
	var min_z := 999.0
	var max_z := -999.0
	for i in parts.size():
		var p: Dictionary = parts[i]
		var pos: Vector3 = p.get("pos", Vector3.ZERO)
		min_x = minf(min_x, pos.x - 1.0)
		max_x = maxf(max_x, pos.x + 1.0)
		min_z = minf(min_z, pos.z - 1.0)
		max_z = maxf(max_z, pos.z + 1.0)
		var g_part := ModularBuildingSystem.instantiate_module(str(p["mod"]), false, _ghost_valid_mat, bid)
		g_part.position = pos
		g_part.rotation_degrees.y = float(p.get("yaw", 0.0))
		g_part.scale = p.get("scale", Vector3.ONE)
		_ghost_preview.add_child(g_part)
	# 4 leuchtende Eck-Snap-Punkte (The-Forest-2-Stil)
	if min_x < 900.0:
		var sp_mesh := SphereMesh.new()
		sp_mesh.radius = 0.14
		sp_mesh.height = 0.28
		for corner in [Vector3(min_x, 0.15, min_z), Vector3(max_x, 0.15, min_z), Vector3(min_x, 0.15, max_z), Vector3(max_x, 0.15, max_z)]:
			var sm := MeshInstance3D.new()
			sm.mesh = sp_mesh
			sm.material_override = _snap_mat
			sm.position = corner
			_ghost_preview.add_child(sm)


func update_preview(player_pos: Vector3, look_forward: Vector3, generator: TerrainGenerator) -> void:
	if active and _ghost_preview != null and is_instance_valid(_ghost_preview):
		var flat_fwd := Vector3(look_forward.x, 0.0, look_forward.z)
		if flat_fwd.length_squared() < 0.001:
			flat_fwd = Vector3(0, 0, -1)
		flat_fwd = flat_fwd.normalized()
		var raw_pos := player_pos + flat_fwd * 7.5
		# Sauberes 2,0-m-Bauraster-Snapping
		var sx := roundf(raw_pos.x / 2.0) * 2.0
		var sz := roundf(raw_pos.z / 2.0) * 2.0
		var sy := player_pos.y
		var biome_id := TerrainGenerator.BIOME_PLAINS
		var slope_span := 0.0
		if generator != null:
			var col := generator.get_column_info(int(floor(sx)), int(floor(sz)))
			sy = float(col.get("surface_y_f", col.get("surface_y", player_pos.y)))
			biome_id = int(col.get("biome", TerrainGenerator.BIOME_PLAINS))
			var h_min := sy
			var h_max := sy
			for off in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
				var c2 := generator.get_column_info(int(floor(sx + off.x)), int(floor(sz + off.y)))
				var hy := float(c2.get("surface_y_f", sy))
				h_min = minf(h_min, hy)
				h_max = maxf(h_max, hy)
			slope_span = h_max - h_min

		last_place_pos = Vector3(sx, sy, sz)
		_ghost_preview.visible = true
		_ghost_preview.global_position = last_place_pos
		_ghost_preview.rotation_degrees.y = float(yaw_steps) * 90.0

		var bid := get_selected_building_id()
		var biome_ok := ModularBuildingSystem.is_building_allowed_in_biome(bid, biome_id)
		var underwater := sy < float(TerrainGenerator.SEA_LEVEL) + 0.3
		var too_steep := slope_span > 3.2
		last_valid = biome_ok and (not underwater) and (not too_steep)
		if not biome_ok:
			last_reason = ModularBuildingSystem.get_biome_restriction_reason(bid, biome_id)
		elif underwater:
			last_reason = "Baurahmen nicht unter Wasser platzierbar!"
		elif too_steep:
			last_reason = "Hang zu steil für diesen Baurahmen!"
		else:
			last_reason = "Gültiger Bauplatz (%s)" % TerrainGenerator.get_biome_name(biome_id)

		var target_mat := _ghost_valid_mat if last_valid else _ghost_invalid_mat
		for ch in _ghost_preview.get_children():
			if ch.has_meta("modular_part"):
				ModularBuildingSystem._apply_material_recursive(ch, target_mat)
		_update_hud_for_preview(bid)
		return

	# Wenn nicht im Vorschau-Modus: nahen offenen Teilbau-Baurahmen im HUD anzeigen!
	var nearest := get_nearest_incomplete_site(player_pos, 10.5)
	if not nearest.is_empty():
		_update_hud_for_site(nearest)
	elif _hud_panel != null:
		_hud_panel.visible = false


func _update_hud_for_preview(bid: String) -> void:
	if _hud_panel == null:
		return
	_hud_panel.visible = true
	_hud_title.text = "BAURAHMEN: %s" % str(ModularBuildingSystem.BUILDING_LABELS.get(bid, bid)).to_upper()
	_hud_progress.text = last_reason
	_hud_progress.add_theme_color_override("font_color", Color("#2BD478") if last_valid else Color("#F26464"))
	var parts := ModularBuildingSystem.get_blueprint_parts(bid)
	_hud_list.text = "Bauteile: %d einzeln abbaubare Module\nDrehung: %d°" % [parts.size(), yaw_steps * 90]
	_hud_hint.text = "[LMB] Baurahmen setzen  |  [R] Drehen  |  [N] Bauplan  |  [B] Beenden"


func _update_hud_for_site(site: Dictionary) -> void:
	if _hud_panel == null:
		return
	_hud_panel.visible = true
	var bid := str(site["building_id"])
	var total: int = (site["parts"] as Array).size()
	var built: int = int(site["built_count"])
	var pct := int(round(float(built) / float(maxi(1, total)) * 100.0))
	_hud_title.text = "BAUSTELLE: %s" % str(ModularBuildingSystem.BUILDING_LABELS.get(bid, bid)).to_upper()
	_hud_progress.text = "Fortschritt: %d / %d Module (%d %%)" % [built, total, pct]
	_hud_progress.add_theme_color_override("font_color", Color("#2BD478"))
	var next_def := _get_next_unbuilt_part_req(site)
	if not next_def.is_empty():
		_hud_list.text = "Nächstes Bauteil: %s\nBenötigt: %dx %s" % [
			str(next_def["label"]),
			int(next_def["cost"]),
			ItemCatalog.get_item_name(str(next_def["item_id"])),
		]
	else:
		_hud_list.text = "Bauwerk fertiggestellt!"
	_hud_hint.text = "[E] Material einsetzen  |  [X] Baurahmen abbrechen"


func _get_next_unbuilt_part_req(site: Dictionary) -> Dictionary:
	var parts: Array = site["parts"]
	for p in parts:
		if not bool(p["built"]):
			var mod_id := str(p["mod"])
			var def: Dictionary = ModularBuildingSystem.MODULE_DEFS.get(mod_id, {})
			return {
				"mod": mod_id,
				"label": str(def.get("label", mod_id)),
				"item_id": str(def.get("drop_id", "holz")),
				"cost": maxi(1, int(def.get("drop_count", 2)) - 1),
			}
	return {}


## Platziert den aktiven Baurahmen als offene Teilbau-Baustelle in der Welt!
func place_active_blueprint(force_pos: Vector3 = Vector3.INF, force_valid: bool = false) -> Dictionary:
	if not active and not force_valid:
		return {"placed": false, "reason": "Baurahmen-Modus nicht aktiv."}
	if not last_valid and not force_valid:
		status_message.emit(last_reason)
		return {"placed": false, "reason": last_reason}

	var bid := get_selected_building_id()
	var place_pos := force_pos if force_pos != Vector3.INF else last_place_pos
	var yaw := float(yaw_steps) * 90.0
	var site_root := Node3D.new()
	site_root.name = "BuildSite_%s_%d" % [bid, build_sites.size() + 1]
	site_root.position = place_pos
	site_root.rotation_degrees.y = yaw
	_sites_root.add_child(site_root)

	var bp_parts := ModularBuildingSystem.get_blueprint_parts(bid)
	var site_parts: Array = []
	for i in bp_parts.size():
		var p: Dictionary = bp_parts[i]
		var mod_id := str(p["mod"])
		var g_node := ModularBuildingSystem.instantiate_module(mod_id, false, _ghost_valid_mat, bid)
		g_node.name = "Ghost_%s_%02d" % [mod_id, i]
		g_node.position = p.get("pos", Vector3.ZERO)
		g_node.rotation_degrees.y = float(p.get("yaw", 0.0))
		g_node.scale = p.get("scale", Vector3.ONE)
		site_root.add_child(g_node)
		site_parts.append({
			"mod": mod_id,
			"pos": p.get("pos", Vector3.ZERO),
			"yaw": float(p.get("yaw", 0.0)),
			"scale": p.get("scale", Vector3.ONE),
			"built": false,
			"node": g_node,
		})

	var site := {
		"root": site_root,
		"building_id": bid,
		"parts": site_parts,
		"built_count": 0,
		"pos": place_pos,
		"yaw": yaw,
	}
	build_sites.append(site)
	set_build_mode(false)
	status_message.emit("Baurahmen platziert: %s — drücke [E] zum Aufbauen!" % str(ModularBuildingSystem.BUILDING_LABELS.get(bid, bid)))
	return {"placed": true, "site": site}


func get_nearest_incomplete_site(player_pos: Vector3, max_dist: float = 10.5) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	for s in build_sites:
		var parts: Array = s["parts"]
		if int(s["built_count"]) >= parts.size():
			continue
		var d := player_pos.distance_to(s["pos"] as Vector3)
		if d < best_d:
			best_d = d
			best = s
	return best


## Baut das naechste Ghost-Modul einer Baustelle zu einem echten soliden, einzeln abbaubaren GLB aus!
func advance_nearest_site(player_pos: Vector3, inventory: PlayerInventory, free_build: bool = false) -> Dictionary:
	var site := get_nearest_incomplete_site(player_pos, 10.5)
	if site.is_empty():
		return {"handled": false}
	var req := _get_next_unbuilt_part_req(site)
	if req.is_empty():
		return {"handled": false}

	var need_id := str(req["item_id"])
	var need_cnt := int(req["cost"])
	if not free_build and inventory != null:
		if inventory.count_item(need_id) < need_cnt:
			var msg := "Fehlt für %s: %dx %s (vorhanden: %d)" % [str(req["label"]), need_cnt, ItemCatalog.get_item_name(need_id), inventory.count_item(need_id)]
			status_message.emit(msg)
			return {"handled": true, "advanced": false, "message": msg}
		inventory.remove_item(need_id, need_cnt)

	var parts: Array = site["parts"]
	var site_root: Node3D = site["root"]
	for i in parts.size():
		var p: Dictionary = parts[i]
		if not bool(p["built"]):
			var old_n: Node = p["node"]
			if old_n != null and is_instance_valid(old_n):
				old_n.queue_free()
			var solid := ModularBuildingSystem.instantiate_module(str(p["mod"]), true, null, str(site["building_id"]))
			solid.name = "Built_%s_%02d" % [str(p["mod"]), i]
			solid.position = p["pos"]
			solid.rotation_degrees.y = float(p["yaw"])
			solid.scale = p["scale"]
			site_root.add_child(solid)
			p["node"] = solid
			p["built"] = true
			site["built_count"] = int(site["built_count"]) + 1
			break

	var total := parts.size()
	var built := int(site["built_count"])
	build_site_progressed.emit(site)
	var done_msg := "Bauteil gesetzt (%d/%d): %s" % [built, total, str(req["label"])]
	if built >= total:
		done_msg = "Bauwerk komplett fertiggestellt: %s!" % str(ModularBuildingSystem.BUILDING_LABELS.get(str(site["building_id"]), ""))
	status_message.emit(done_msg)
	return {"handled": true, "advanced": true, "built_count": built, "total": total, "message": done_msg}


func cancel_nearest_site(player_pos: Vector3) -> bool:
	var site := get_nearest_incomplete_site(player_pos, 10.5)
	if site.is_empty():
		return false
	var r: Node3D = site["root"]
	if r != null and is_instance_valid(r):
		r.queue_free()
	build_sites.erase(site)
	status_message.emit("Unfertiger Baurahmen entfernt.")
	return true
