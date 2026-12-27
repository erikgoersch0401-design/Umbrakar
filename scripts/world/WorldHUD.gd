extends Control

## Schlankes Phase-4-Survival-HUD im dunklen Petrol-/Gold-Stil (v0.40.0).
## Top-Kompass, 10-LP-Leiste (Regeneration je Schwierigkeit), Ausdauerbalken,
## aktive 8-Slot-Hotbar mit 2D-Icons & Stapelzahlen, Schadensvignette & Todes-Overlay.

signal respawn_requested

@onready var world_title_label: Label = %WorldTitleLabel
@onready var world_meta_label: Label = %WorldMetaLabel
@onready var phase_badge_label: Label = %PhaseBadgeLabel
@onready var target_hint_panel: PanelContainer = %TargetHintPanel
@onready var target_hint_label: Label = %TargetHintLabel
@onready var hotbar_panel: PanelContainer = %HotbarPanel
@onready var left_hand_panel: PanelContainer = %LeftHandPanel
@onready var hotbar_row: HBoxContainer = %HotbarRow
@onready var bottom_vbox: VBoxContainer = $BottomVBox

var _inventory: PlayerInventory = null
var _active_slot: int = 0
var _difficulty_label: String = "Normal"
var _slot_panels: Array[PanelContainer] = []
var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []
var _left_slot_panel: PanelContainer = null
var _left_slot_icon: TextureRect = null
var _left_slot_count: Label = null
var _equipped_name_label: Label = null
var _hp_segments: Array[ColorRect] = []
var _hp_text_label: Label = null
var _stamina_bar: ProgressBar = null
var _damage_vignette: ColorRect = null
var _damage_flash_alpha: float = 0.0
var _death_overlay: Control = null
var _death_cause_label: Label = null

var _compass_canvas: Control = null
var _compass_yaw: float = 0.0
var _gigant_bearing: float = 0.0
var _gigant_dist_m: int = 0
var _has_gigant: bool = false
var _hollow_bearing: float = 0.0
var _hollow_dist_m: int = 0
var _extra_compass_pois: Array = []
var _streaming_box: PanelContainer = null
var _streaming_label: Label = null
var _streaming_bar: ProgressBar = null
var _toast_panel: PanelContainer = null
var _toast_label: Label = null
var _toast_timer: float = 0.0
var _harvest_box: PanelContainer = null
var _harvest_label: Label = null
var _harvest_bar: ProgressBar = null
var _harvest_timer: float = 0.0
var _hazard_banner: PanelContainer = null
var _hazard_label: Label = null
var _focus_banner: PanelContainer = null
var _focus_label: Label = null
var _fps_panel: PanelContainer = null
var _fps_label: Label = null
var _fps_accum: float = 0.0
var _active_target_label: String = ""
var _active_interaction_prompt: String = ""
var _hud_window_focused: bool = true
var _show_fps_counter: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	phase_badge_label.text = "Umbrakar: Hollow  ·  %s" % GameConfig.BUILD_VERSION
	target_hint_panel.visible = false
	if hotbar_panel != null:
		hotbar_panel.visible = true
	_build_compass_bar()
	_build_focus_banner()
	_build_fps_counter()
	_build_hazard_banner()
	_build_streaming_indicator()
	_build_status_toast()
	_build_harvest_progress()
	_build_vitals_bar()
	_build_hotbar()
	_build_damage_vignette()
	_build_death_overlay()
	var ss := get_node_or_null("/root/SettingsStore")
	if ss != null:
		apply_hud_settings(ss)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false
	if _harvest_timer > 0.0:
		_harvest_timer -= delta
		if _harvest_timer <= 0.0 and _harvest_box != null:
			_harvest_box.visible = false
	if _damage_flash_alpha > 0.0 and _damage_vignette != null:
		_damage_flash_alpha = maxf(0.0, _damage_flash_alpha - delta * 2.2)
		_damage_vignette.color = Color(0.82, 0.08, 0.08, _damage_flash_alpha)
	if _show_fps_counter and _fps_panel != null and _fps_panel.visible and _fps_label != null:
		_fps_accum += delta
		if _fps_accum >= 0.25:
			_fps_accum = 0.0
			var fps_now := int(round(Engine.get_frames_per_second()))
			var f_txt := "Fokus OK" if _hud_window_focused else "Kein Fokus"
			_fps_label.text = "%d FPS  ·  %s" % [fps_now, f_txt]
			_fps_label.add_theme_color_override(
				"font_color",
				Color("#DCE9EE") if _hud_window_focused else Color("#F5B06C")
			)


func bind_inventory(inv: PlayerInventory) -> void:
	if _inventory != null and _inventory.inventory_changed.is_connected(refresh_hotbar):
		_inventory.inventory_changed.disconnect(refresh_hotbar)
	_inventory = inv
	if _inventory != null:
		_inventory.inventory_changed.connect(refresh_hotbar)
	refresh_hotbar()


func set_difficulty_label(diff: String) -> void:
	_difficulty_label = diff


func set_world_header(world_name: String, world_seed: String) -> void:
	world_title_label.text = "%s  ·  Seed: %s" % [world_name, world_seed]


func update_meta(day_count: int, time_str: String, period_label: String, chunk_coord: Vector2i, player_y: int, preset: String, radius: int, biome_name: String = "", fly_active: bool = false, mode_badge: String = "") -> void:
	var bio_part := (" · " + biome_name) if not biome_name.is_empty() else ""
	var mode_part := (" [%s]" % mode_badge) if not mode_badge.is_empty() else (" [FLUG]" if fly_active else "")
	world_meta_label.text = "Tag %d · %s (%s)%s%s  ·  Chunk %d, %d · Y %d  ·  %s (%d)" % [
		day_count, time_str, period_label, bio_part, mode_part, chunk_coord.x, chunk_coord.y, player_y, preset, radius
	]


func update_compass(player_yaw: float, has_gigant: bool, gigant_bearing: float, gigant_dist_m: int, hollow_bearing: float, hollow_dist_m: int, extra_pois: Array = []) -> void:
	_compass_yaw = player_yaw
	_has_gigant = has_gigant
	_gigant_bearing = gigant_bearing
	_gigant_dist_m = gigant_dist_m
	_hollow_bearing = hollow_bearing
	_hollow_dist_m = hollow_dist_m
	_extra_compass_pois = extra_pois
	if _compass_canvas != null:
		_compass_canvas.queue_redraw()


func _refresh_target_hint_panel() -> void:
	if target_hint_panel == null or target_hint_label == null:
		return
	var display_text := _active_interaction_prompt if not _active_interaction_prompt.is_empty() else _active_target_label
	if display_text.is_empty():
		target_hint_label.text = ""
		target_hint_panel.visible = false
	else:
		target_hint_label.text = display_text
		target_hint_panel.visible = true


func set_target_block(block_name: String) -> void:
	_active_target_label = block_name
	_refresh_target_hint_panel()


func set_interaction_prompt(prompt_text: String) -> void:
	_active_interaction_prompt = prompt_text
	_refresh_target_hint_panel()


func update_health(cur_hp: float, max_hp: float) -> void:
	var total_segs := _hp_segments.size()
	for i in total_segs:
		var seg := _hp_segments[i]
		var full_threshold := float(i + 1)
		if cur_hp >= full_threshold - 0.05:
			seg.color = Color(0.86, 0.22, 0.24, 0.98)
		elif cur_hp > float(i) + 0.05:
			seg.color = Color(0.92, 0.48, 0.28, 0.94)
		else:
			seg.color = Color(0.14, 0.17, 0.22, 0.88)
	if _hp_text_label != null:
		_hp_text_label.text = "%.1f / %.0f LP  ·  %s" % [cur_hp, max_hp, _difficulty_label]


func update_stamina(cur_stamina: float, max_stamina: float) -> void:
	if _stamina_bar != null:
		_stamina_bar.max_value = maxf(1.0, max_stamina)
		_stamina_bar.value = clampf(cur_stamina, 0.0, max_stamina)


func trigger_damage_flash() -> void:
	_damage_flash_alpha = 0.34


func show_death_screen(cause: String) -> void:
	if _death_overlay != null:
		_death_overlay.visible = true
	if _death_cause_label != null:
		_death_cause_label.text = "Ursache: %s" % cause


func hide_death_screen() -> void:
	if _death_overlay != null:
		_death_overlay.visible = false


func set_active_slot(active_idx: int) -> void:
	_active_slot = posmod(active_idx, PlayerInventory.HOTBAR_SIZE)
	for i in _slot_panels.size():
		var panel := _slot_panels[i]
		var box := StyleBoxFlat.new()
		box.corner_radius_top_left = 3
		box.corner_radius_top_right = 3
		box.corner_radius_bottom_left = 3
		box.corner_radius_bottom_right = 3
		if i == _active_slot:
			box.bg_color = Color(0.082, 0.255, 0.310, 0.95)
			box.border_color = Color("#C99E54")
			box.border_width_left = 2
			box.border_width_right = 2
			box.border_width_top = 2
			box.border_width_bottom = 2
		else:
			box.bg_color = Color(0.043, 0.071, 0.102, 0.88)
			box.border_color = Color(0.27, 0.35, 0.43, 0.80)
			box.border_width_left = 1
			box.border_width_right = 1
			box.border_width_top = 1
			box.border_width_bottom = 1
		panel.add_theme_stylebox_override("panel", box)
	_update_equipped_name()


func refresh_hotbar() -> void:
	var is_inf := (_inventory != null and _inventory.infinite_mode)
	for i in _slot_panels.size():
		var icon := _slot_icons[i]
		var qty := _slot_counts[i]
		if _inventory == null:
			icon.texture = null
			qty.text = ""
			continue
		var slot := _inventory.get_slot(i)
		if slot.is_empty():
			icon.texture = null
			qty.text = ""
		else:
			var iid := str(slot["id"])
			var cnt := int(slot["count"])
			icon.texture = ItemCatalog.get_icon_texture(iid)
			qty.text = "∞" if is_inf else (str(cnt) if cnt > 1 else "")
	if _left_slot_panel != null and _left_slot_icon != null and _left_slot_count != null:
		var lh_slot: Dictionary = _inventory.get_left_hand() if _inventory != null else {}
		var lh_box := StyleBoxFlat.new()
		lh_box.corner_radius_top_left = 3
		lh_box.corner_radius_top_right = 3
		lh_box.corner_radius_bottom_left = 3
		lh_box.corner_radius_bottom_right = 3
		if lh_slot.is_empty():
			_left_slot_icon.texture = null
			_left_slot_count.text = ""
			lh_box.bg_color = Color(0.043, 0.071, 0.102, 0.88)
			lh_box.border_color = Color(0.46, 0.39, 0.24, 0.72)
			lh_box.border_width_left = 1
			lh_box.border_width_right = 1
			lh_box.border_width_top = 1
			lh_box.border_width_bottom = 1
		else:
			var l_id := str(lh_slot["id"])
			var l_cnt := int(lh_slot["count"])
			_left_slot_icon.texture = ItemCatalog.get_icon_texture(l_id)
			_left_slot_count.text = str(l_cnt) if l_cnt > 1 else ""
			lh_box.bg_color = Color(0.145, 0.125, 0.075, 0.94)
			lh_box.border_color = Color("#D8AA58")
			lh_box.border_width_left = 2
			lh_box.border_width_right = 2
			lh_box.border_width_top = 2
			lh_box.border_width_bottom = 2
		_left_slot_panel.add_theme_stylebox_override("panel", lh_box)
	_update_equipped_name()


func _update_equipped_name() -> void:
	if _equipped_name_label == null:
		return
	if _inventory == null:
		_equipped_name_label.text = ""
		return
	var r_id := _inventory.get_slot_item_id(_active_slot)
	var l_id := _inventory.get_left_hand_item_id()
	var r_name := "Frei" if r_id.is_empty() else ItemCatalog.get_item_name(r_id)
	if not l_id.is_empty():
		var l_name := ItemCatalog.get_item_name(l_id)
		_equipped_name_label.text = "L: %s  |  R: %s" % [l_name, r_name]
	elif r_id.is_empty():
		_equipped_name_label.text = "Rechte Hand (Slot %d)" % (_active_slot + 1)
	else:
		_equipped_name_label.text = "R: %s" % r_name


func get_hotbar_slot_count() -> int:
	return _slot_panels.size()


func _build_vitals_bar() -> void:
	if bottom_vbox == null:
		return
	var row := HBoxContainer.new()
	row.name = "VitalsRow"
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 10-LP-Leiste (exakt 10 Segmente, Regeneration je Schwierigkeit!)
	var hp_panel := PanelContainer.new()
	hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp_box := StyleBoxFlat.new()
	hp_box.bg_color = Color(0.043, 0.071, 0.102, 0.88)
	hp_box.border_color = Color(0.79, 0.62, 0.33, 0.72)
	hp_box.border_width_left = 1
	hp_box.border_width_right = 1
	hp_box.border_width_top = 1
	hp_box.border_width_bottom = 1
	hp_box.corner_radius_top_left = 3
	hp_box.corner_radius_top_right = 3
	hp_box.corner_radius_bottom_left = 3
	hp_box.corner_radius_bottom_right = 3
	hp_box.content_margin_left = 8
	hp_box.content_margin_right = 8
	hp_box.content_margin_top = 4
	hp_box.content_margin_bottom = 4
	hp_panel.add_theme_stylebox_override("panel", hp_box)

	var hp_hb := HBoxContainer.new()
	hp_hb.add_theme_constant_override("separation", 4)
	hp_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_panel.add_child(hp_hb)

	_hp_segments.clear()
	for i in 10:
		var seg := ColorRect.new()
		seg.custom_minimum_size = Vector2(14, 12)
		seg.color = Color(0.86, 0.22, 0.24, 0.98)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hp_hb.add_child(seg)
		_hp_segments.append(seg)

	_hp_text_label = Label.new()
	_hp_text_label.text = "10.0 / 10 LP  ·  Normal"
	_hp_text_label.add_theme_font_size_override("font_size", 11)
	_hp_text_label.add_theme_color_override("font_color", Color("#F6DFD8"))
	_hp_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_hb.add_child(_hp_text_label)
	row.add_child(hp_panel)

	# Aktives Werkzeug-Label (mit dunkler Petrol-Pille für guten Kontrast)
	var tool_panel := PanelContainer.new()
	tool_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tool_box := hp_box.duplicate() as StyleBoxFlat
	tool_box.border_color = Color(0.79, 0.62, 0.33, 0.55)
	tool_panel.add_theme_stylebox_override("panel", tool_box)
	_equipped_name_label = Label.new()
	_equipped_name_label.text = ""
	_equipped_name_label.custom_minimum_size = Vector2(168, 0)
	_equipped_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_equipped_name_label.add_theme_font_size_override("font_size", 11)
	_equipped_name_label.add_theme_color_override("font_color", Color("#F2DFBA"))
	_equipped_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tool_panel.add_child(_equipped_name_label)
	row.add_child(tool_panel)

	# Ausdauerbalken (mit dunkler Petrol-Pille für guten Kontrast)
	var st_panel := PanelContainer.new()
	st_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_box := hp_box.duplicate() as StyleBoxFlat
	st_box.border_color = Color(0.32, 0.66, 0.84, 0.58)
	st_panel.add_theme_stylebox_override("panel", st_box)
	var st_vb := HBoxContainer.new()
	st_vb.add_theme_constant_override("separation", 6)
	st_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_lbl := Label.new()
	st_lbl.text = "Ausdauer"
	st_lbl.add_theme_font_size_override("font_size", 10)
	st_lbl.add_theme_color_override("font_color", Color("#B9DCF2"))
	st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_vb.add_child(st_lbl)
	_stamina_bar = ProgressBar.new()
	_stamina_bar.custom_minimum_size = Vector2(96, 10)
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_stamina_bar.show_percentage = false
	_stamina_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0.06, 0.09, 0.13, 0.90)
	var sfg := StyleBoxFlat.new()
	sfg.bg_color = Color(0.24, 0.72, 0.88, 0.96)
	_stamina_bar.add_theme_stylebox_override("background", sbg)
	_stamina_bar.add_theme_stylebox_override("fill", sfg)
	st_vb.add_child(_stamina_bar)
	st_panel.add_child(st_vb)
	row.add_child(st_panel)

	bottom_vbox.add_child(row)
	bottom_vbox.move_child(row, 0)


func _build_hotbar() -> void:
	if left_hand_panel != null:
		for ch in left_hand_panel.get_children():
			ch.queue_free()
		var lh_slot := PanelContainer.new()
		lh_slot.name = "LeftHandSlot"
		lh_slot.custom_minimum_size = Vector2(54, 54)
		lh_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var lh_holder := Control.new()
		lh_holder.custom_minimum_size = Vector2(50, 50)
		lh_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lh_slot.add_child(lh_holder)

		var lh_icon := TextureRect.new()
		lh_icon.name = "LeftHandIcon"
		lh_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		lh_icon.offset_left = 5
		lh_icon.offset_top = 5
		lh_icon.offset_right = -5
		lh_icon.offset_bottom = -5
		lh_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lh_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lh_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lh_holder.add_child(lh_icon)

		var lh_badge := Label.new()
		lh_badge.text = "L"
		lh_badge.position = Vector2(4, 1)
		lh_badge.add_theme_font_size_override("font_size", 10)
		lh_badge.add_theme_color_override("font_color", Color("#F2C97D"))
		lh_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lh_holder.add_child(lh_badge)

		var lh_key := Label.new()
		lh_key.text = "F"
		lh_key.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		lh_key.offset_left = 4
		lh_key.offset_top = -15
		lh_key.offset_right = 18
		lh_key.offset_bottom = -1
		lh_key.add_theme_font_size_override("font_size", 9)
		lh_key.add_theme_color_override("font_color", Color("#9CB8CF"))
		lh_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lh_holder.add_child(lh_key)

		var lh_qty := Label.new()
		lh_qty.name = "LeftHandCount"
		lh_qty.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		lh_qty.offset_left = -24
		lh_qty.offset_top = -15
		lh_qty.offset_right = -2
		lh_qty.offset_bottom = -1
		lh_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lh_qty.add_theme_font_size_override("font_size", 10)
		lh_qty.add_theme_color_override("font_color", Color("#FFFFFF"))
		lh_qty.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.92))
		lh_qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lh_holder.add_child(lh_qty)

		left_hand_panel.add_child(lh_slot)
		_left_slot_panel = lh_slot
		_left_slot_icon = lh_icon
		_left_slot_count = lh_qty

	for c in hotbar_row.get_children():
		c.queue_free()
	_slot_panels.clear()
	_slot_icons.clear()
	_slot_counts.clear()

	for i in PlayerInventory.HOTBAR_SIZE:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(54, 54)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var holder := Control.new()
		holder.custom_minimum_size = Vector2(50, 50)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(holder)

		var icon := TextureRect.new()
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 5
		icon.offset_top = 5
		icon.offset_right = -5
		icon.offset_bottom = -5
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(icon)

		var num_lbl := Label.new()
		num_lbl.text = str(i + 1)
		num_lbl.position = Vector2(3, 1)
		num_lbl.add_theme_font_size_override("font_size", 9)
		num_lbl.add_theme_color_override("font_color", Color("#A8D2F5"))
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(num_lbl)

		var qty_lbl := Label.new()
		qty_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		qty_lbl.offset_left = -24
		qty_lbl.offset_top = -15
		qty_lbl.offset_right = -2
		qty_lbl.offset_bottom = -1
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty_lbl.add_theme_font_size_override("font_size", 10)
		qty_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
		qty_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.92))
		qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(qty_lbl)

		hotbar_row.add_child(panel)
		_slot_panels.append(panel)
		_slot_icons.append(icon)
		_slot_counts.append(qty_lbl)

	set_active_slot(0)
	refresh_hotbar()


func _build_damage_vignette() -> void:
	_damage_vignette = ColorRect.new()
	_damage_vignette.name = "DamageVignette"
	_damage_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_vignette.color = Color(0.82, 0.08, 0.08, 0.0)
	_damage_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_damage_vignette)


func _build_death_overlay() -> void:
	_death_overlay = Control.new()
	_death_overlay.name = "DeathOverlay"
	_death_overlay.visible = false
	_death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_death_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.02, 0.02, 0.72)
	_death_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(380, 190)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.055, 0.04, 0.05, 0.96)
	box.border_color = Color(0.82, 0.24, 0.22, 0.92)
	box.border_width_left = 2
	box.border_width_right = 2
	box.border_width_top = 2
	box.border_width_bottom = 2
	box.corner_radius_top_left = 4
	box.corner_radius_top_right = 4
	box.corner_radius_bottom_left = 4
	box.corner_radius_bottom_right = 4
	card.add_theme_stylebox_override("panel", box)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	var mp := MarginContainer.new()
	mp.add_theme_constant_override("margin_left", 24)
	mp.add_theme_constant_override("margin_right", 24)
	mp.add_theme_constant_override("margin_top", 20)
	mp.add_theme_constant_override("margin_bottom", 20)
	mp.add_child(vb)
	card.add_child(mp)

	var t := Label.new()
	t.text = "DU BIST GEFALLEN"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", Color("#F2C4C0"))
	vb.add_child(t)

	_death_cause_label = Label.new()
	_death_cause_label.text = "Ursache: Unbekannt"
	_death_cause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_cause_label.add_theme_font_size_override("font_size", 13)
	_death_cause_label.add_theme_color_override("font_color", Color("#D8B8B4"))
	vb.add_child(_death_cause_label)

	var rbtn := Button.new()
	rbtn.text = "WIEDERBELEBEN (10 LP)"
	rbtn.custom_minimum_size = Vector2(210, 38)
	rbtn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rbtn.pressed.connect(func(): respawn_requested.emit())
	vb.add_child(rbtn)


func _build_compass_bar() -> void:
	_compass_canvas = Control.new()
	_compass_canvas.custom_minimum_size = Vector2(360, 62)
	_compass_canvas.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_compass_canvas.offset_left = -180.0
	_compass_canvas.offset_top = 16.0
	_compass_canvas.offset_right = 180.0
	_compass_canvas.offset_bottom = 78.0
	_compass_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_canvas.draw.connect(_draw_compass)
	add_child(_compass_canvas)


func _draw_compass() -> void:
	var w := _compass_canvas.size.x
	var cx := w * 0.5
	var fov_rad := PI * 0.85

	_compass_canvas.draw_rect(Rect2(0, 0, w, 24), Color(0.043, 0.071, 0.102, 0.82), true)
	_compass_canvas.draw_line(Vector2(0, 24), Vector2(w, 24), Color(0.79, 0.62, 0.33, 0.72), 1.5)
	_compass_canvas.draw_line(Vector2(cx, 0), Vector2(cx, 24), Color(0.95, 0.85, 0.65, 0.65), 1.2)

	var font := ThemeDB.fallback_font
	var player_heading := -_compass_yaw
	var cards := [["N", 0.0], ["O", PI * 0.5], ["S", PI], ["W", -PI * 0.5]]
	for item in cards:
		var lbl: String = item[0]
		var ang: float = item[1]
		var diff := _wrap_angle(ang - player_heading)
		if absf(diff) > fov_rad * 0.52:
			continue
		var px := cx + (diff / (fov_rad * 0.5)) * (w * 0.46)
		_compass_canvas.draw_string(font, Vector2(px - 5, 16), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ECEFF2"))

	var used_label_rects: Array[Rect2] = []
	var place_label := func(target_x: float, text_str: String, col: Color) -> void:
		var tw := font.get_string_size(text_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		var tx := clampf(target_x - tw * 0.5, 4.0, maxf(4.0, w - tw - 4.0))
		var chosen_y := 35.0
		for row_y in [35.0, 47.0, 59.0]:
			var cand := Rect2(tx - 4.0, row_y - 9.0, tw + 8.0, 12.0)
			var collides := false
			for ur in used_label_rects:
				if cand.intersects(ur):
					collides = true
					break
			if not collides:
				chosen_y = row_y
				used_label_rects.append(cand)
				break
		_compass_canvas.draw_string(font, Vector2(tx, chosen_y), text_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)

	if _has_gigant:
		var g_diff := _wrap_angle(_gigant_bearing - player_heading)
		var g_clamped := clampf(g_diff, -fov_rad * 0.48, fov_rad * 0.48)
		var gx := cx + (g_clamped / (fov_rad * 0.5)) * (w * 0.46)
		var diamond := PackedVector2Array([
			Vector2(gx, 2), Vector2(gx + 6, 9), Vector2(gx, 16), Vector2(gx - 6, 9)
		])
		_compass_canvas.draw_colored_polygon(diamond, Color("#D8A24A"))
		place_label.call(gx, "Berg %dm" % _gigant_dist_m, Color("#F2D299"))

	var h_diff := _wrap_angle(_hollow_bearing - player_heading)
	if absf(h_diff) <= fov_rad * 0.5:
		var hx := cx + (h_diff / (fov_rad * 0.5)) * (w * 0.46)
		_compass_canvas.draw_circle(Vector2(hx, 20), 4.0, Color("#3EC9A8"))

	for poi in _extra_compass_pois:
		if typeof(poi) != TYPE_DICTIONARY:
			continue
		var p_dist := int(poi.get("dist_m", 9999))
		if p_dist > 320:
			continue
		var p_diff := _wrap_angle(float(poi.get("bearing", 0.0)) - player_heading)
		if absf(p_diff) > fov_rad * 0.50:
			continue
		var px := cx + (p_diff / (fov_rad * 0.5)) * (w * 0.46)
		var pcol: Color = poi.get("color", Color("#64B5F6"))
		var plbl := "%s %dm" % [str(poi.get("label", "POI")), p_dist]
		_compass_canvas.draw_circle(Vector2(px, 9), 3.6, pcol)
		place_label.call(px, plbl, pcol)


static func _wrap_angle(a: float) -> float:
	return fposmod(a + PI, TAU) - PI


func _build_streaming_indicator() -> void:
	_streaming_box = PanelContainer.new()
	_streaming_box.name = "StreamingProgressBox"
	_streaming_box.visible = false
	_streaming_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streaming_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_streaming_box.offset_left = -258.0
	_streaming_box.offset_top = -62.0
	_streaming_box.offset_right = -18.0
	_streaming_box.offset_bottom = -16.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.043, 0.071, 0.102, 0.88)
	box.border_color = Color(0.79, 0.62, 0.33, 0.78)
	box.border_width_left = 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.corner_radius_bottom_right = 3
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	_streaming_box.add_theme_stylebox_override("panel", box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streaming_box.add_child(vb)

	_streaming_label = Label.new()
	_streaming_label.text = "Chunks werden geladen…"
	_streaming_label.add_theme_font_size_override("font_size", 11)
	_streaming_label.add_theme_color_override("font_color", Color("#E6D4AE"))
	_streaming_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_streaming_label)

	_streaming_bar = ProgressBar.new()
	_streaming_bar.custom_minimum_size = Vector2(216, 8)
	_streaming_bar.show_percentage = false
	_streaming_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.11, 0.15, 0.96)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.14, 0.45, 0.52, 1.0)
	_streaming_bar.add_theme_stylebox_override("background", bg)
	_streaming_bar.add_theme_stylebox_override("fill", fill)
	vb.add_child(_streaming_bar)

	add_child(_streaming_box)


func update_streaming_progress(active: bool, loaded: int, total: int, pct: float, label_text: String = "") -> void:
	if _streaming_box == null:
		return
	_streaming_box.visible = active
	if not active:
		return
	if _streaming_label != null:
		var base := label_text if not label_text.is_empty() else "Umgebung wird geladen…"
		_streaming_label.text = "%s %d/%d (%d %%)" % [base, loaded, total, int(round(pct))]
	if _streaming_bar != null:
		_streaming_bar.value = clampf(pct, 0.0, 100.0)


func _build_status_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "StatusToastPanel"
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast_panel.grow_vertical = Control.GROW_DIRECTION_END
	_toast_panel.custom_minimum_size = Vector2(220.0, 0.0)
	_toast_panel.offset_left = -460.0
	_toast_panel.offset_top = 60.0
	_toast_panel.offset_right = -18.0
	_toast_panel.offset_bottom = 96.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.043, 0.071, 0.102, 0.92)
	box.border_color = Color(0.24, 0.78, 0.65, 0.85)
	box.border_width_left = 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.corner_radius_bottom_right = 3
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	_toast_panel.add_theme_stylebox_override("panel", box)
	_toast_label = Label.new()
	_toast_label.add_theme_font_size_override("font_size", 11)
	_toast_label.add_theme_color_override("font_color", Color("#DCE9EE"))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.custom_minimum_size = Vector2(416.0, 0.0)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_toast_label)
	add_child(_toast_panel)


func show_status_toast(text: String, duration: float = 2.4) -> void:
	if _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = text
	_toast_panel.visible = true
	_toast_timer = duration


func _build_harvest_progress() -> void:
	_harvest_box = PanelContainer.new()
	_harvest_box.name = "HarvestProgressBox"
	_harvest_box.visible = false
	_harvest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_harvest_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_harvest_box.offset_left = -135.0
	_harvest_box.offset_top = -182.0
	_harvest_box.offset_right = 135.0
	_harvest_box.offset_bottom = -138.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.043, 0.071, 0.102, 0.92)
	box.border_color = Color(0.84, 0.64, 0.30, 0.88)
	box.border_width_left = 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.corner_radius_bottom_right = 3
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	_harvest_box.add_theme_stylebox_override("panel", box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_harvest_box.add_child(vb)

	_harvest_label = Label.new()
	_harvest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_harvest_label.add_theme_font_size_override("font_size", 11)
	_harvest_label.add_theme_color_override("font_color", Color("#F2DFBA"))
	_harvest_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_harvest_label)

	_harvest_bar = ProgressBar.new()
	_harvest_bar.custom_minimum_size = Vector2(240, 8)
	_harvest_bar.show_percentage = false
	_harvest_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.11, 0.15, 0.96)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.86, 0.56, 0.22, 1.0)
	_harvest_bar.add_theme_stylebox_override("background", bg)
	_harvest_bar.add_theme_stylebox_override("fill", fill)
	vb.add_child(_harvest_bar)

	add_child(_harvest_box)


func show_harvest_progress(label: String, hits: int, max_hits: int, verb: String = "Kerbe", duration: float = 2.6) -> void:
	if _harvest_box == null:
		return
	var stage: int = HarvestDurabilityCatalog.get_crack_stage(hits, max_hits)
	if _harvest_label != null:
		_harvest_label.text = "%s · %s %d/%d (Stufe %d)" % [label, verb, hits, max_hits, stage]
	if _harvest_bar != null:
		_harvest_bar.max_value = maxf(1.0, float(max_hits))
		_harvest_bar.value = float(hits)
	_harvest_box.visible = true
	_harvest_timer = duration


func _build_hazard_banner() -> void:
	_hazard_banner = PanelContainer.new()
	_hazard_banner.name = "HazardBanner"
	_hazard_banner.visible = false
	_hazard_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hazard_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hazard_banner.offset_left = -245.0
	_hazard_banner.offset_top = 86.0
	_hazard_banner.offset_right = 245.0
	_hazard_banner.offset_bottom = 116.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.24, 0.06, 0.06, 0.90)
	box.border_color = Color(0.95, 0.36, 0.24, 0.92)
	box.border_width_left = 2
	box.border_width_right = 2
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.corner_radius_top_left = 4
	box.corner_radius_top_right = 4
	box.corner_radius_bottom_left = 4
	box.corner_radius_bottom_right = 4
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	_hazard_banner.add_theme_stylebox_override("panel", box)
	_hazard_label = Label.new()
	_hazard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hazard_label.add_theme_font_size_override("font_size", 12)
	_hazard_label.add_theme_color_override("font_color", Color("#FFE6DC"))
	_hazard_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hazard_banner.add_child(_hazard_label)
	add_child(_hazard_banner)


func set_hazard_warning(text: String, kind: String = "danger") -> void:
	if _hazard_banner == null or _hazard_label == null:
		return
	if text.is_empty():
		_hazard_banner.visible = false
		return
	var box := _hazard_banner.get_theme_stylebox("panel") as StyleBoxFlat
	if box != null:
		if kind == "cold":
			box.bg_color = Color(0.05, 0.14, 0.24, 0.90)
			box.border_color = Color(0.36, 0.84, 1.0, 0.92)
		elif kind == "crystal":
			box.bg_color = Color(0.14, 0.08, 0.26, 0.92)
			box.border_color = Color(0.72, 0.48, 1.0, 0.95)
		elif kind == "heat":
			box.bg_color = Color(0.28, 0.10, 0.04, 0.92)
			box.border_color = Color(1.0, 0.46, 0.14, 0.95)
		elif kind == "info":
			box.bg_color = Color(0.06, 0.12, 0.22, 0.88)
			box.border_color = Color(0.42, 0.72, 0.96, 0.90)
		else:
			box.bg_color = Color(0.26, 0.05, 0.05, 0.92)
			box.border_color = Color(0.98, 0.28, 0.20, 0.96)
	_hazard_label.text = text
	_hazard_banner.visible = true


func _build_focus_banner() -> void:
	_focus_banner = PanelContainer.new()
	_focus_banner.name = "FocusWarningBanner"
	_focus_banner.visible = false
	_focus_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_focus_banner.offset_left = -310.0
	_focus_banner.offset_top = 52.0
	_focus_banner.offset_right = 310.0
	_focus_banner.offset_bottom = 84.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.043, 0.118, 0.165, 0.95)
	box.border_color = Color(0.85, 0.66, 0.34, 0.96)
	box.border_width_left = 2
	box.border_width_right = 2
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.corner_radius_top_left = 4
	box.corner_radius_top_right = 4
	box.corner_radius_bottom_left = 4
	box.corner_radius_bottom_right = 4
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	_focus_banner.add_theme_stylebox_override("panel", box)
	_focus_label = Label.new()
	_focus_label.text = "Spielfenster nicht aktiv — Linksklick ins Spiel für Tastatur & Maus  ·  F11 = Fensterrahmen"
	_focus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_focus_label.add_theme_font_size_override("font_size", 12)
	_focus_label.add_theme_color_override("font_color", Color("#F6DFB0"))
	_focus_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_banner.add_child(_focus_label)
	add_child(_focus_banner)


func set_focus_hint_visible(show_hint: bool) -> void:
	if _focus_banner != null:
		_focus_banner.visible = show_hint


func set_window_focus_state(focused: bool) -> void:
	_hud_window_focused = focused
	if _show_fps_counter and _fps_label != null:
		var fps_now := int(round(Engine.get_frames_per_second()))
		var f_txt := "Fokus OK" if _hud_window_focused else "Kein Fokus"
		_fps_label.text = "%d FPS  ·  %s" % [fps_now, f_txt]
		_fps_label.add_theme_color_override(
			"font_color",
			Color("#DCE9EE") if _hud_window_focused else Color("#F5B06C")
		)


func _build_fps_counter() -> void:
	_fps_panel = PanelContainer.new()
	_fps_panel.name = "FpsCounterPanel"
	_fps_panel.visible = false
	_fps_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_fps_panel.offset_left = -250.0
	_fps_panel.offset_top = 48.0
	_fps_panel.offset_right = -18.0
	_fps_panel.offset_bottom = 72.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.043, 0.071, 0.102, 0.86)
	box.border_color = Color(0.32, 0.42, 0.50, 0.85)
	box.border_width_left = 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.corner_radius_bottom_right = 3
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	_fps_panel.add_theme_stylebox_override("panel", box)
	_fps_label = Label.new()
	_fps_label.text = "60 FPS  ·  Fokus OK"
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_label.add_theme_font_size_override("font_size", 11)
	_fps_label.add_theme_color_override("font_color", Color("#DCE9EE"))
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_panel.add_child(_fps_label)
	add_child(_fps_panel)


func apply_hud_settings(ss: Node) -> void:
	if ss == null:
		return
	var ch_h := get_node_or_null("CrosshairH") as CanvasItem
	var ch_v := get_node_or_null("CrosshairV") as CanvasItem
	var show_ch := bool(ss.show_crosshair)
	if ch_h != null:
		ch_h.visible = show_ch
	if ch_v != null:
		ch_v.visible = show_ch
	if _compass_canvas != null:
		_compass_canvas.visible = bool(ss.show_compass)
	var hint := get_node_or_null("BottomVBox/ControlsHint") as CanvasItem
	if hint != null:
		hint.visible = bool(ss.show_controls_hint)
	_show_fps_counter = bool(ss.show_fps_counter)
	if _fps_panel != null:
		_fps_panel.visible = _show_fps_counter
	if _toast_panel != null:
		_toast_panel.offset_top = 80.0 if _show_fps_counter else 56.0
		_toast_panel.offset_bottom = _toast_panel.offset_top + 34.0

