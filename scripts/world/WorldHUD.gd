extends Control

## Minimal-HUD im blauen Umbrakar-Stil (gemaess genehmigtem Phase-2-Tag-Mockup).

@onready var world_title_label: Label = %WorldTitleLabel
@onready var world_meta_label: Label = %WorldMetaLabel
@onready var phase_badge_label: Label = %PhaseBadgeLabel
@onready var target_hint_panel: PanelContainer = %TargetHintPanel
@onready var target_hint_label: Label = %TargetHintLabel
@onready var hotbar_row: HBoxContainer = %HotbarRow

var _slot_panels: Array[PanelContainer] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	phase_badge_label.text = "Umbrakar: Hollow  ·  Phase 2"
	target_hint_panel.visible = false
	_build_hotbar()


func set_world_header(world_name: String, world_seed: String) -> void:
	world_title_label.text = "%s  ·  Seed: %s" % [world_name, world_seed]


func update_meta(day_count: int, time_str: String, period_label: String, chunk_coord: Vector2i, player_y: int, preset: String, radius: int) -> void:
	world_meta_label.text = "Tag %d · %s (%s)  ·  Chunk %d, %d · Y %d  ·  %s (%d Chunks)" % [
		day_count, time_str, period_label, chunk_coord.x, chunk_coord.y, player_y, preset, radius
	]


func set_target_block(block_name: String) -> void:
	if block_name.is_empty():
		target_hint_panel.visible = false
	else:
		target_hint_label.text = "%s  ·  LMB Abbauen  ·  RMB Platzieren" % block_name
		target_hint_panel.visible = true


func set_active_slot(active_idx: int) -> void:
	for i in _slot_panels.size():
		var panel := _slot_panels[i]
		var box := StyleBoxFlat.new()
		box.corner_radius_top_left = 8
		box.corner_radius_top_right = 8
		box.corner_radius_bottom_left = 8
		box.corner_radius_bottom_right = 8
		box.content_margin_left = 6
		box.content_margin_right = 6
		box.content_margin_top = 5
		box.content_margin_bottom = 4
		if i == active_idx:
			box.bg_color = Color(0.118, 0.376, 0.510, 0.96)
			box.border_color = Color("#63C5EA")
			box.border_width_left = 2
			box.border_width_right = 2
			box.border_width_top = 2
			box.border_width_bottom = 2
		else:
			box.bg_color = Color(0.078, 0.188, 0.306, 0.88)
			box.border_color = Color(0.294, 0.463, 0.620, 0.78)
			box.border_width_left = 1
			box.border_width_right = 1
			box.border_width_top = 1
			box.border_width_bottom = 1
		panel.add_theme_stylebox_override("panel", box)


func _build_hotbar() -> void:
	for c in hotbar_row.get_children():
		c.queue_free()
	_slot_panels.clear()

	for i in BlockRegistry.HOTBAR_BLOCKS.size():
		var bid: int = BlockRegistry.HOTBAR_BLOCKS[i]
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(76, 66)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 3)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(vbox)

		var num_lbl := Label.new()
		num_lbl.text = str(i + 1)
		num_lbl.add_theme_font_size_override("font_size", 10)
		num_lbl.add_theme_color_override("font_color", Color("#A8D2F5"))
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(num_lbl)

		var swatch_center := CenterContainer.new()
		swatch_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(swatch_center)

		var swatch := VBoxContainer.new()
		swatch.custom_minimum_size = Vector2(30, 24)
		swatch.add_theme_constant_override("separation", 0)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch_center.add_child(swatch)

		var top_rect := ColorRect.new()
		top_rect.color = BlockRegistry.SWATCH_TOP.get(bid, Color.GRAY)
		top_rect.custom_minimum_size = Vector2(30, 9 if bid == BlockRegistry.GRASS else 12)
		top_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.add_child(top_rect)

		var side_rect := ColorRect.new()
		side_rect.color = BlockRegistry.SWATCH_SIDE.get(bid, Color.DARK_GRAY)
		side_rect.custom_minimum_size = Vector2(30, 15 if bid == BlockRegistry.GRASS else 12)
		side_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.add_child(side_rect)

		var name_lbl := Label.new()
		name_lbl.text = BlockRegistry.get_block_name(bid)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.add_theme_color_override("font_color", Color("#E6F4FF"))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(name_lbl)

		hotbar_row.add_child(panel)
		_slot_panels.append(panel)

	set_active_slot(0)
