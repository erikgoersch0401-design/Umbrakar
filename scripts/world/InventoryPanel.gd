class_name InventoryPanel
extends Control

## Zweispaltiges Inventar- & Crafting-Fenster (I / Tab) im dunklen Petrol-/Gold-Stil.
## Links: 8 Hotbar-Slots + 24 Rucksack-Slots (Klick zum Tauschen, Benutzen/Essen).
## Rechts: Crafting-Liste aller Rezepte mit Zutaten-Check & Herstellen-Button.

signal close_requested
signal slot_consume_requested(slot_idx: int)
signal slot_drop_requested(slot_idx: int)
signal build_mode_requested
signal craft_requested(recipe_id: String)

var _inventory: PlayerInventory = null
var _selected_slot: int = -1
var _selected_clothing_slot: String = ""
var _slot_buttons: Array[Button] = []
var _clothing_slot_buttons: Dictionary = {}
var _left_hand_btn: Button = null
var _left_hand_action_btn: Button = null
var _info_label: Label = null
var _consume_btn: Button = null
var _drop_btn: Button = null
var _recipe_list: VBoxContainer = null
var _recipe_buttons: Dictionary = {}
var _creative_catalog_count: int = 0


func get_creative_catalog_count() -> int:
	return _creative_catalog_count


func get_clothing_slot_button_count() -> int:
	return _clothing_slot_buttons.size()


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func bind_inventory(inv: PlayerInventory) -> void:
	if _inventory != null and _inventory.inventory_changed.is_connected(refresh):
		_inventory.inventory_changed.disconnect(refresh)
	_inventory = inv
	if _inventory != null:
		_inventory.inventory_changed.connect(refresh)
	refresh()


func open_panel() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = true
	_selected_slot = -1
	_selected_clothing_slot = ""
	refresh()


func close_panel() -> void:
	visible = false
	_selected_slot = -1
	_selected_clothing_slot = ""


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		var close_key := (
			ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE
			or ke.keycode == KEY_I or ke.physical_keycode == KEY_I
			or ke.keycode == KEY_TAB or ke.physical_keycode == KEY_TAB
		)
		if close_key:
			close_requested.emit()
			get_viewport().set_input_as_handled()


func _make_panel_style(bg: Color, border: Color, bw: int = 1) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.border_width_left = bw
	b.border_width_right = bw
	b.border_width_top = bw
	b.border_width_bottom = bw
	b.corner_radius_top_left = 6
	b.corner_radius_top_right = 6
	b.corner_radius_bottom_left = 6
	b.corner_radius_bottom_right = 6
	return b


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.10, 0.72)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(990, 636)
	# Verbindlicher Umbrakar-Blau-Stil (#0B2545 / #163A5F / #2E86DE / #E6F4FF)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.043, 0.145, 0.271, 0.96), Color("#2E86DE"), 2))
	center.add_child(card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 20)
	pad.add_theme_constant_override("margin_top", 16)
	pad.add_theme_constant_override("margin_right", 20)
	pad.add_theme_constant_override("margin_bottom", 16)
	card.add_child(pad)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	pad.add_child(root_vb)

	# Kopfleiste
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_vb.add_child(header)
	var title := Label.new()
	title.text = "UMBRAKAR: HOLLOW  |  INVENTAR, BAURAHMEN & HANDWERK"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#E6F4FF"))
	header.add_child(title)

	var hp_badge := Label.new()
	hp_badge.text = "10 LP (keine Auto-Regen)"
	hp_badge.add_theme_font_size_override("font_size", 12)
	hp_badge.add_theme_color_override("font_color", Color("#2BD478"))
	header.add_child(hp_badge)

	var build_btn := Button.new()
	build_btn.text = "Baurahmen [B]"
	build_btn.focus_mode = Control.FOCUS_NONE
	build_btn.custom_minimum_size = Vector2(130, 32)
	build_btn.pressed.connect(func(): build_mode_requested.emit())
	header.add_child(build_btn)

	var close_btn := Button.new()
	close_btn.text = "Schließen [I / ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(146, 32)
	close_btn.pressed.connect(func(): close_requested.emit())
	header.add_child(close_btn)

	# Zwei Spalten
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root_vb.add_child(cols)

	# Linke Spalte: Linke Hand + Hotbar (1..8) + Rucksack (24) + Detailbox
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(560, 0)
	left_vb.add_theme_constant_override("separation", 8)
	cols.add_child(left_vb)

	var hands_row := HBoxContainer.new()
	hands_row.add_theme_constant_override("separation", 8)
	left_vb.add_child(hands_row)

	_left_hand_btn = _make_slot_button(PlayerInventory.LEFT_HAND_SLOT, "L")
	hands_row.add_child(_left_hand_btn)

	var vsep := VSeparator.new()
	hands_row.add_child(vsep)

	var cloth_vb := VBoxContainer.new()
	cloth_vb.add_theme_constant_override("separation", 2)
	hands_row.add_child(cloth_vb)

	var cloth_hdr := Label.new()
	cloth_hdr.text = "Kleidung (Kopf · Oberteil · Umhang · Accessoire)"
	cloth_hdr.add_theme_font_size_override("font_size", 10)
	cloth_hdr.add_theme_color_override("font_color", Color("#E6F4FF"))
	cloth_vb.add_child(cloth_hdr)

	var cloth_row := HBoxContainer.new()
	cloth_row.add_theme_constant_override("separation", 6)
	cloth_vb.add_child(cloth_row)
	_clothing_slot_buttons.clear()
	for cslot in PlayerInventory.CLOTHING_SLOTS:
		var clbl := str(PlayerInventory.CLOTHING_SLOT_LABELS.get(cslot, cslot))
		var cbtn := _make_clothing_slot_button(cslot, clbl)
		cloth_row.add_child(cbtn)
		_clothing_slot_buttons[cslot] = cbtn

	var lh_desc := Label.new()
	lh_desc.text = "F = Hand tauschen\nQ = 3D-Drop · B = Bau"
	lh_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lh_desc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lh_desc.add_theme_font_size_override("font_size", 10)
	lh_desc.add_theme_color_override("font_color", Color("#A9C8E4"))
	hands_row.add_child(lh_desc)

	var hb_lbl := Label.new()
	hb_lbl.text = "Hotbar / Rechte Hand (Tasten 1–8 · Klick zum Auswählen & Tauschen)"
	hb_lbl.add_theme_font_size_override("font_size", 12)
	hb_lbl.add_theme_color_override("font_color", Color("#E6F4FF"))
	left_vb.add_child(hb_lbl)

	var hb_grid := GridContainer.new()
	hb_grid.columns = 8
	hb_grid.add_theme_constant_override("h_separation", 6)
	hb_grid.add_theme_constant_override("v_separation", 6)
	left_vb.add_child(hb_grid)

	_slot_buttons.clear()
	for i in PlayerInventory.HOTBAR_SIZE:
		var b := _make_slot_button(i, str(i + 1))
		hb_grid.add_child(b)
		_slot_buttons.append(b)

	var bp_lbl := Label.new()
	bp_lbl.text = "Rucksack (24 Plätze)"
	bp_lbl.add_theme_font_size_override("font_size", 12)
	bp_lbl.add_theme_color_override("font_color", Color("#A9C8E4"))
	left_vb.add_child(bp_lbl)

	var bp_grid := GridContainer.new()
	bp_grid.columns = 8
	bp_grid.add_theme_constant_override("h_separation", 6)
	bp_grid.add_theme_constant_override("v_separation", 6)
	left_vb.add_child(bp_grid)

	for i in range(PlayerInventory.HOTBAR_SIZE, PlayerInventory.TOTAL_SLOTS):
		var b := _make_slot_button(i, "")
		bp_grid.add_child(b)
		_slot_buttons.append(b)

	var info_box := PanelContainer.new()
	info_box.custom_minimum_size = Vector2(0, 78)
	info_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.086, 0.227, 0.373, 0.92), Color("#1D63B8"), 1))
	left_vb.add_child(info_box)

	var info_hb := HBoxContainer.new()
	info_hb.add_theme_constant_override("separation", 8)
	var ip := MarginContainer.new()
	ip.add_theme_constant_override("margin_left", 10)
	ip.add_theme_constant_override("margin_right", 10)
	ip.add_theme_constant_override("margin_top", 8)
	ip.add_theme_constant_override("margin_bottom", 8)
	ip.add_child(info_hb)
	info_box.add_child(ip)

	_info_label = Label.new()
	_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.text = "Wähle einen Platz, um Kleidung anzuziehen, Items zu droppen oder Plätze zu tauschen."
	_info_label.add_theme_font_size_override("font_size", 12)
	_info_label.add_theme_color_override("font_color", Color("#E6F4FF"))
	info_hb.add_child(_info_label)

	_left_hand_action_btn = Button.new()
	_left_hand_action_btn.text = "In linke Hand"
	_left_hand_action_btn.focus_mode = Control.FOCUS_NONE
	_left_hand_action_btn.custom_minimum_size = Vector2(106, 36)
	_left_hand_action_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_left_hand_action_btn.visible = false
	_left_hand_action_btn.pressed.connect(func():
		if _inventory != null and _selected_slot >= 0 and _selected_slot < PlayerInventory.TOTAL_SLOTS:
			_inventory.swap_with_left_hand(_selected_slot)
			_selected_slot = -1
			_selected_clothing_slot = ""
			refresh()
	)
	info_hb.add_child(_left_hand_action_btn)

	_consume_btn = Button.new()
	_consume_btn.text = "Essen / Heilen"
	_consume_btn.focus_mode = Control.FOCUS_NONE
	_consume_btn.custom_minimum_size = Vector2(114, 36)
	_consume_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_consume_btn.visible = false
	_consume_btn.pressed.connect(func():
		if _inventory == null:
			return
		if not _selected_clothing_slot.is_empty():
			if _inventory.unequip_clothing_slot(_selected_clothing_slot):
				_selected_clothing_slot = ""
			refresh()
			return
		if _selected_slot >= 0:
			var sl_c := _inventory.get_slot(_selected_slot)
			var cid := str(sl_c.get("id", ""))
			if ItemCatalog.is_clothing(cid):
				if _inventory.equip_clothing_from_slot(_selected_slot):
					_selected_slot = -1
				refresh()
				return
			if ItemCatalog.is_armor(cid):
				_inventory.equip_armor(cid)
				refresh()
				return
			slot_consume_requested.emit(_selected_slot)
	)
	info_hb.add_child(_consume_btn)

	_drop_btn = Button.new()
	_drop_btn.text = "Droppen [Q]"
	_drop_btn.focus_mode = Control.FOCUS_NONE
	_drop_btn.custom_minimum_size = Vector2(104, 36)
	_drop_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_drop_btn.visible = false
	_drop_btn.pressed.connect(func():
		if _selected_slot >= 0:
			slot_drop_requested.emit(_selected_slot)
	)
	info_hb.add_child(_drop_btn)

	# Rechte Spalte: Handwerk / Crafting
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	cols.add_child(right_vb)

	var cr_lbl := Label.new()
	cr_lbl.text = "Handwerk (Werkzeuge · Waffen · Überleben)"
	cr_lbl.add_theme_font_size_override("font_size", 12)
	cr_lbl.add_theme_color_override("font_color", Color("#E6F4FF"))
	right_vb.add_child(cr_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vb.add_child(scroll)

	_recipe_list = VBoxContainer.new()
	_recipe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recipe_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_recipe_list)


class _DragSlotButton extends Button:
	var slot_idx: int = -1
	var panel_ref: InventoryPanel = null

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if panel_ref == null or panel_ref._inventory == null or slot_idx < 0:
			return null
		var s := panel_ref._inventory.get_slot(slot_idx)
		if s.is_empty():
			return null
		if get_viewport() != null and get_viewport().gui_is_dragging():
			var preview := TextureRect.new()
			preview.custom_minimum_size = Vector2(48, 48)
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			preview.modulate = Color(1, 1, 1, 0.85)
			var icon_n := get_node_or_null("Icon") as TextureRect
			if icon_n != null and icon_n.texture != null:
				preview.texture = icon_n.texture
			set_drag_preview(preview)
		return {"source": "inventory", "slot_idx": slot_idx}

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		if not (data is Dictionary):
			return false
		var src := str((data as Dictionary).get("source", ""))
		if src == "inventory" and (data as Dictionary).has("slot_idx"):
			return true
		if src == "clothing" and (data as Dictionary).has("clothing_slot"):
			return true
		return false

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if panel_ref == null or panel_ref._inventory == null or not (data is Dictionary):
			return
		var d: Dictionary = data as Dictionary
		if str(d.get("source", "")) == "clothing":
			var cslot := str(d.get("clothing_slot", ""))
			panel_ref._inventory.unequip_clothing_slot(cslot, slot_idx)
			panel_ref._selected_slot = -1
			panel_ref._selected_clothing_slot = ""
			panel_ref.refresh()
			return
		var from_idx := int(d.get("slot_idx", -1))
		if from_idx < 0 or from_idx == slot_idx:
			return
		panel_ref._inventory.swap_slots(from_idx, slot_idx)
		panel_ref._selected_slot = -1
		panel_ref._selected_clothing_slot = ""
		panel_ref.refresh()


class _ClothingSlotButton extends Button:
	var clothing_slot: String = ""
	var panel_ref: InventoryPanel = null

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if panel_ref == null or panel_ref._inventory == null or clothing_slot.is_empty():
			return null
		var cid := panel_ref._inventory.get_equipped_clothing_in_slot(clothing_slot)
		if cid.is_empty():
			return null
		if get_viewport() != null and get_viewport().gui_is_dragging():
			var preview := TextureRect.new()
			preview.custom_minimum_size = Vector2(48, 48)
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			preview.modulate = Color(1, 1, 1, 0.85)
			var icon_n := get_node_or_null("Icon") as TextureRect
			if icon_n != null and icon_n.texture != null:
				preview.texture = icon_n.texture
			set_drag_preview(preview)
		return {"source": "clothing", "clothing_slot": clothing_slot}

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		if panel_ref == null or panel_ref._inventory == null or not (data is Dictionary):
			return false
		var d: Dictionary = data as Dictionary
		if str(d.get("source", "")) != "inventory" or not d.has("slot_idx"):
			return false
		var s := panel_ref._inventory.get_slot(int(d["slot_idx"]))
		if s.is_empty():
			return false
		var cid := str(s.get("id", ""))
		return ItemCatalog.is_clothing(cid) and ItemCatalog.get_clothing_slot(cid) == clothing_slot

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if panel_ref == null or panel_ref._inventory == null or not (data is Dictionary):
			return
		var from_idx := int((data as Dictionary).get("slot_idx", -1))
		if from_idx >= 0:
			panel_ref._inventory.equip_clothing_from_slot(from_idx)
			panel_ref._selected_slot = -1
			panel_ref._selected_clothing_slot = ""
			panel_ref.refresh()


func _make_clothing_slot_button(cslot: String, label_txt: String) -> Button:
	var btn := _ClothingSlotButton.new()
	btn.clothing_slot = cslot
	btn.panel_ref = self
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(58, 58)
	btn.clip_contents = true
	btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.06, 0.14, 0.24, 0.94), Color("#2E86DE"), 1))
	btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.11, 0.25, 0.42, 0.96), Color("#E6F4FF"), 2))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(Color(0.14, 0.34, 0.56, 0.98), Color("#E6F4FF"), 2))
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 6
	icon.offset_top = 12
	icon.offset_right = -6
	icon.offset_bottom = -4
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon)

	var tag := Label.new()
	tag.name = "SlotTag"
	tag.text = label_txt
	tag.position = Vector2(4, 1)
	tag.add_theme_font_size_override("font_size", 8)
	tag.add_theme_color_override("font_color", Color("#A9C8E4"))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(tag)

	btn.pressed.connect(func(): _on_clothing_slot_clicked(cslot))
	return btn


func _make_slot_button(idx: int, corner_txt: String) -> Button:
	var btn := _DragSlotButton.new()
	btn.slot_idx = idx
	btn.panel_ref = self
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(62, 62)
	btn.clip_contents = true
	btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.06, 0.10, 0.14, 0.94), Color(0.28, 0.36, 0.44, 0.85), 1))
	btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.10, 0.18, 0.24, 0.96), Color(0.79, 0.62, 0.33, 0.95), 1))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(Color(0.12, 0.24, 0.30, 0.98), Color(0.95, 0.78, 0.42, 1.0), 2))
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 7
	icon.offset_top = 7
	icon.offset_right = -7
	icon.offset_bottom = -9
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon)

	var qty := Label.new()
	qty.name = "Qty"
	qty.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	qty.offset_left = -28
	qty.offset_top = -18
	qty.offset_right = -4
	qty.offset_bottom = -2
	qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qty.add_theme_font_size_override("font_size", 11)
	qty.add_theme_color_override("font_color", Color("#FFFFFF"))
	qty.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(qty)

	if not corner_txt.is_empty():
		var num := Label.new()
		num.text = corner_txt
		num.position = Vector2(5, 2)
		num.add_theme_font_size_override("font_size", 9)
		num.add_theme_color_override("font_color", Color("#9CB8CF"))
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(num)

	btn.pressed.connect(func(): _on_slot_clicked(idx))
	return btn


func _on_clothing_slot_clicked(cslot: String) -> void:
	if _inventory == null:
		return
	if _selected_slot >= 0:
		var sl := _inventory.get_slot(_selected_slot)
		var cid := str(sl.get("id", ""))
		if ItemCatalog.is_clothing(cid) and ItemCatalog.get_clothing_slot(cid) == cslot:
			_inventory.equip_clothing_from_slot(_selected_slot)
			_selected_slot = -1
			_selected_clothing_slot = ""
			refresh()
			return
		_selected_slot = -1
	if _selected_clothing_slot == cslot:
		# Zweiter Klick legt angezogenes Kleidungsstueck direkt wieder ab!
		_inventory.unequip_clothing_slot(cslot)
		_selected_clothing_slot = ""
	else:
		_selected_clothing_slot = cslot
	refresh()


func _on_slot_clicked(idx: int) -> void:
	if _inventory == null:
		return
	if not _selected_clothing_slot.is_empty():
		var sl_t := _inventory.get_slot(idx)
		if sl_t.is_empty():
			_inventory.unequip_clothing_slot(_selected_clothing_slot, idx)
			_selected_clothing_slot = ""
			refresh()
			return
		var tid := str(sl_t.get("id", ""))
		if ItemCatalog.is_clothing(tid) and ItemCatalog.get_clothing_slot(tid) == _selected_clothing_slot:
			_inventory.equip_clothing_from_slot(idx)
			_selected_clothing_slot = ""
			refresh()
			return
		_selected_clothing_slot = ""
	if _selected_slot == -1:
		_selected_slot = idx
	elif _selected_slot == idx:
		_selected_slot = -1
	else:
		_inventory.swap_slots(_selected_slot, idx)
		_selected_slot = -1
	refresh()


func refresh() -> void:
	if _inventory == null:
		return
	var is_inf := _inventory.infinite_mode
	for i in _slot_buttons.size():
		var btn := _slot_buttons[i]
		var slot := _inventory.get_slot(i)
		var icon := btn.get_node_or_null("Icon") as TextureRect
		var qty := btn.get_node_or_null("Qty") as Label
		if slot.is_empty():
			if icon != null: icon.texture = null
			if qty != null: qty.text = ""
			btn.tooltip_text = "Leer"
		else:
			var iid := str(slot["id"])
			var cnt := int(slot["count"])
			if icon != null: icon.texture = ItemCatalog.get_icon_texture(iid)
			if qty != null: qty.text = "∞" if is_inf else (str(cnt) if cnt > 1 else "")
			btn.tooltip_text = "%s (%s)" % [ItemCatalog.get_item_name(iid), "Unendlich" if is_inf else ("×%d" % cnt)]
		if i == _selected_slot:
			btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.11, 0.25, 0.31, 0.96), Color(0.95, 0.78, 0.42, 1.0), 2))
		else:
			btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.06, 0.10, 0.14, 0.94), Color(0.28, 0.36, 0.44, 0.85), 1))

	if _left_hand_btn != null:
		var lh_slot := _inventory.get_left_hand()
		var lh_icon := _left_hand_btn.get_node_or_null("Icon") as TextureRect
		var lh_qty := _left_hand_btn.get_node_or_null("Qty") as Label
		if lh_slot.is_empty():
			if lh_icon != null: lh_icon.texture = null
			if lh_qty != null: lh_qty.text = ""
			_left_hand_btn.tooltip_text = "Linke Hand (leer)"
		else:
			var l_id := str(lh_slot["id"])
			var l_cnt := int(lh_slot["count"])
			if lh_icon != null: lh_icon.texture = ItemCatalog.get_icon_texture(l_id)
			if lh_qty != null: lh_qty.text = "∞" if is_inf else (str(l_cnt) if l_cnt > 1 else "")
			_left_hand_btn.tooltip_text = "Linke Hand: %s (%s)" % [ItemCatalog.get_item_name(l_id), "Unendlich" if is_inf else ("×%d" % l_cnt)]
		if _selected_slot == PlayerInventory.LEFT_HAND_SLOT:
			_left_hand_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.16, 0.22, 0.12, 0.98), Color(0.98, 0.82, 0.42, 1.0), 2))
		elif not lh_slot.is_empty():
			_left_hand_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.145, 0.125, 0.075, 0.95), Color(0.85, 0.67, 0.35, 0.95), 2))
		else:
			_left_hand_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.06, 0.10, 0.14, 0.94), Color(0.55, 0.45, 0.28, 0.82), 1))

	for cslot in _clothing_slot_buttons.keys():
		var cbtn := _clothing_slot_buttons[cslot] as Button
		if cbtn == null:
			continue
		var eq_id := _inventory.get_equipped_clothing_in_slot(str(cslot))
		var cicon := cbtn.get_node_or_null("Icon") as TextureRect
		var sl_lbl := str(PlayerInventory.CLOTHING_SLOT_LABELS.get(cslot, cslot))
		if eq_id.is_empty():
			if cicon != null: cicon.texture = null
			cbtn.tooltip_text = "Kleidung (%s): leer" % sl_lbl
		else:
			if cicon != null: cicon.texture = ItemCatalog.get_icon_texture(eq_id)
			cbtn.tooltip_text = "%s: %s (Klick zum Auswählen / Doppelklick zum Ablegen)" % [sl_lbl, ItemCatalog.get_item_name(eq_id)]
		if _selected_clothing_slot == str(cslot):
			cbtn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.12, 0.34, 0.56, 0.98), Color("#E6F4FF"), 2))
		elif not eq_id.is_empty():
			cbtn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.09, 0.25, 0.44, 0.96), Color("#2BD478"), 2))
		else:
			cbtn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.06, 0.14, 0.24, 0.94), Color("#2E86DE"), 1))

	if _info_label != null and _consume_btn != null:
		if not _selected_clothing_slot.is_empty():
			var eq_id := _inventory.get_equipped_clothing_in_slot(_selected_clothing_slot)
			var sl_lbl := str(PlayerInventory.CLOTHING_SLOT_LABELS.get(_selected_clothing_slot, _selected_clothing_slot))
			if not eq_id.is_empty():
				var cinfo := ItemCatalog.get_item(eq_id)
				_info_label.text = "[Angezogen · %s] %s\n%s" % [sl_lbl, ItemCatalog.get_item_name(eq_id), str(cinfo.get("desc", ""))]
				_consume_btn.text = "Ablegen"
				_consume_btn.visible = true
			else:
				_info_label.text = "Kleidungs-Platz (%s) ist leer — ziehe ein passendes Kleidungsstück hierher oder klicke im Rucksack auf „Anziehen“." % sl_lbl
				_consume_btn.visible = false
			if _drop_btn != null:
				_drop_btn.visible = false
			if _left_hand_action_btn != null:
				_left_hand_action_btn.visible = false
		elif _selected_slot >= 0:
			var sl := _inventory.get_slot(_selected_slot)
			var is_left_sel := (_selected_slot == PlayerInventory.LEFT_HAND_SLOT)
			if not sl.is_empty():
				var iid := str(sl["id"])
				var info := ItemCatalog.get_item(iid)
				var extra := ""
				if ItemCatalog.is_clothing(iid):
					var cs := ItemCatalog.get_clothing_slot(iid)
					extra = " · Kleidung (%s)" % str(PlayerInventory.CLOTHING_SLOT_LABELS.get(cs, cs))
				elif ItemCatalog.is_shield(iid):
					extra = " · Schaden: %.1f · Blockschutz: -%d %%" % [ItemCatalog.get_attack_damage(iid), int(round(ItemCatalog.get_shield_reduction(iid) * 100.0))]
				elif ItemCatalog.is_weapon(iid) or ItemCatalog.is_tool_item(iid):
					extra = " · Schaden: %.1f" % ItemCatalog.get_attack_damage(iid)
				elif ItemCatalog.is_armor(iid):
					var is_eq := (_inventory.get_active_armor_id() == iid)
					extra = " · Schutz: -%d %%%s" % [int(round(ItemCatalog.get_armor_reduction(iid) * 100.0)), " · Angelegt" if is_eq else ""]
				elif ItemCatalog.is_consumable(iid):
					var stam_v := ItemCatalog.get_stamina_amount(iid)
					extra = " · Heilt +%.1f LP" % ItemCatalog.get_heal_amount(iid)
					if stam_v > 0.0:
						extra += " · +%d Ausdauer" % int(round(stam_v))
				var prefix := "[Linke Hand] " if is_left_sel else ""
				var q_lbl := "∞" if is_inf else ("×%d" % int(sl["count"]))
				_info_label.text = "%s%s (%s)%s\n%s" % [prefix, ItemCatalog.get_item_name(iid), q_lbl, extra, str(info.get("desc", ""))]
				if ItemCatalog.is_clothing(iid):
					_consume_btn.text = "Anziehen"
					_consume_btn.visible = true
				elif ItemCatalog.is_armor(iid):
					_consume_btn.text = "Angelegt" if (_inventory.get_active_armor_id() == iid) else "Rüstung anlegen"
					_consume_btn.visible = true
				else:
					_consume_btn.text = "Essen / Heilen"
					_consume_btn.visible = ItemCatalog.is_consumable(iid)
				if _drop_btn != null:
					_drop_btn.visible = true
				if _left_hand_action_btn != null:
					_left_hand_action_btn.visible = (not is_left_sel) and (not ItemCatalog.is_clothing(iid))
			else:
				_info_label.text = "Leere linke Hand — klicke einen Platz, um ihn hier auszurüsten." if is_left_sel else "Leerer Platz — klicke einen belegten Platz, um ihn hierher zu verschieben."
				_consume_btn.visible = false
				if _drop_btn != null:
					_drop_btn.visible = false
				if _left_hand_action_btn != null:
					_left_hand_action_btn.visible = false
		else:
			_info_label.text = "KREATIV-MODUS aktiv: Unendliche Items & alle 27 NPC-Kleidungsstücke! Klicke rechts im Katalog oder oben in die Kleidungs-Slots." if is_inf else "Klicke einen Platz, um Kleidung anzuziehen, Items als 3D-Objekt zu droppen oder Plätze zu tauschen."
			_consume_btn.visible = false
			if _drop_btn != null:
				_drop_btn.visible = false
			if _left_hand_action_btn != null:
				_left_hand_action_btn.visible = false

	_rebuild_recipes()


func _rebuild_recipes() -> void:
	if _recipe_list == null or _inventory == null:
		return
	for ch in _recipe_list.get_children():
		ch.queue_free()
	_recipe_buttons.clear()
	_creative_catalog_count = 0

	if _inventory.infinite_mode:
		var cat_panel := PanelContainer.new()
		cat_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.086, 0.227, 0.373, 0.95), Color("#2E86DE"), 2))
		var cm := MarginContainer.new()
		cm.add_theme_constant_override("margin_left", 8)
		cm.add_theme_constant_override("margin_right", 8)
		cm.add_theme_constant_override("margin_top", 8)
		cm.add_theme_constant_override("margin_bottom", 8)
		cat_panel.add_child(cm)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		cm.add_child(cvb)
		var clbl := Label.new()
		clbl.text = "KREATIV-KATALOG · Alle Items unendlich (Klick = Voller Stapel)"
		clbl.add_theme_font_size_override("font_size", 11)
		clbl.add_theme_color_override("font_color", Color("#E6F4FF"))
		cvb.add_child(clbl)
		var grid := GridContainer.new()
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		cvb.add_child(grid)
		var all_ids := ItemCatalog.ITEMS.keys()
		all_ids.sort()
		_creative_catalog_count = all_ids.size()
		for raw_id in all_ids:
			var iid := str(raw_id)
			var ibtn := Button.new()
			ibtn.focus_mode = Control.FOCUS_NONE
			ibtn.custom_minimum_size = Vector2(52, 52)
			ibtn.tooltip_text = "%s (Unendlich — Klick zum Hinzufügen)" % ItemCatalog.get_item_name(iid)
			ibtn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.043, 0.145, 0.271, 0.94), Color("#2E86DE"), 1))
			ibtn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.114, 0.388, 0.722, 0.96), Color("#E6F4FF"), 1))
			var ic := TextureRect.new()
			ic.set_anchors_preset(Control.PRESET_FULL_RECT)
			ic.offset_left = 6; ic.offset_top = 6; ic.offset_right = -6; ic.offset_bottom = -6
			ic.texture = ItemCatalog.get_icon_texture(iid)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ibtn.add_child(ic)
			ibtn.pressed.connect(func():
				if _inventory == null:
					return
				var target_slot := _selected_slot if _selected_slot >= 0 else -1
				if target_slot >= 0:
					_inventory.set_slot(target_slot, iid, ItemCatalog.get_max_stack(iid))
				else:
					var added := _inventory.add_item(iid, ItemCatalog.get_max_stack(iid))
					if added <= 0:
						_inventory.set_slot(0, iid, ItemCatalog.get_max_stack(iid))
				refresh()
			)
			grid.add_child(ibtn)
		_recipe_list.add_child(cat_panel)

	for rec in CraftingCatalog.get_all_recipes():
		var rid := str(rec["id"])
		var can := _inventory.can_craft(rid)
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_panel_style(
			Color(0.06, 0.12, 0.16, 0.94) if can else Color(0.045, 0.07, 0.095, 0.86),
			Color(0.79, 0.62, 0.33, 0.85) if can else Color(0.22, 0.28, 0.34, 0.72),
			1
		))
		var mp := MarginContainer.new()
		mp.add_theme_constant_override("margin_left", 8)
		mp.add_theme_constant_override("margin_right", 8)
		mp.add_theme_constant_override("margin_top", 6)
		mp.add_theme_constant_override("margin_bottom", 6)
		row_panel.add_child(mp)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		mp.add_child(hb)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(36, 36)
		icon.texture = ItemCatalog.get_icon_texture(str(rec["output_id"]))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(icon)

		var tvb := VBoxContainer.new()
		tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(tvb)

		var rname := Label.new()
		rname.text = "%s  [%s]" % [str(rec["name"]), str(rec["category"])]
		rname.add_theme_font_size_override("font_size", 12)
		rname.add_theme_color_override("font_color", Color("#F2E6CE") if can else Color("#8CA0B2"))
		tvb.add_child(rname)

		var ing_parts: Array[String] = []
		var inputs: Dictionary = rec["inputs"]
		for k in inputs.keys():
			var need := int(inputs[k])
			var have := _inventory.count_item(str(k))
			ing_parts.append("%s %s/%d" % [ItemCatalog.get_item_name(str(k)), "∞" if _inventory.infinite_mode else str(have), need])
		var ring := Label.new()
		ring.text = " · ".join(ing_parts)
		ring.add_theme_font_size_override("font_size", 10)
		ring.add_theme_color_override("font_color", Color("#64D99B") if can else Color("#B87B72"))
		tvb.add_child(ring)

		var cbtn := Button.new()
		cbtn.text = "Herstellen"
		cbtn.focus_mode = Control.FOCUS_NONE
		cbtn.disabled = not can
		cbtn.custom_minimum_size = Vector2(88, 30)
		cbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cbtn.pressed.connect(func(): craft_requested.emit(rid))
		hb.add_child(cbtn)
		_recipe_buttons[rid] = cbtn

		_recipe_list.add_child(row_panel)
