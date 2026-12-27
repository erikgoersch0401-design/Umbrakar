class_name TradePanel
extends Control

## Handels- & Alchemie-Fenster (Umbrakar-Blau-Stil) fuer Marktstaende, Dorfzauberer & Dorfhexe (v0.54.2).
## Kein Emoji in der Oberflaeche, tastaturfreundlich ([E] / [ESC] schliesst).

signal close_requested
signal trade_executed(result: Dictionary)

var _resident: VillageResident = null
var _inventory: PlayerInventory = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _water_badge: Label = null
var _offer_list: VBoxContainer = null
var _inv_summary_label: Label = null
var _status_label: Label = null
var _recipe_box: PanelContainer = null
var _recipe_list_label: Label = null
var _offer_buttons: Array[Button] = []


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func open_for_resident(resident: VillageResident, inv: PlayerInventory) -> void:
	_resident = resident
	if _inventory != null and _inventory.inventory_changed.is_connected(refresh):
		_inventory.inventory_changed.disconnect(refresh)
	_inventory = inv
	if _inventory != null and not _inventory.inventory_changed.is_connected(refresh):
		_inventory.inventory_changed.connect(refresh)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = true
	if _status_label != null:
		_status_label.text = "Wähle ein Angebot zum Tauschen."
		_status_label.add_theme_color_override("font_color", Color("#A9C8E4"))
	refresh()


func close_panel() -> void:
	visible = false
	if _inventory != null and _inventory.inventory_changed.is_connected(refresh):
		_inventory.inventory_changed.disconnect(refresh)
	_resident = null


func get_active_resident() -> VillageResident:
	return _resident


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if (
			ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE
			or ke.keycode == KEY_E or ke.physical_keycode == KEY_E
		):
			close_requested.emit()
			get_viewport().set_input_as_handled()


func _make_style(bg: Color, border: Color, bw: int = 1) -> StyleBoxFlat:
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
	card.custom_minimum_size = Vector2(960, 580)
	card.add_theme_stylebox_override("panel", _make_style(Color(0.043, 0.145, 0.271, 0.96), Color("#2E86DE"), 2))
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

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vb.add_child(header)

	var h_left := VBoxContainer.new()
	h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(h_left)

	_title_label = Label.new()
	_title_label.text = "MARKTSTAND-HANDEL"
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", Color("#E6F4FF"))
	h_left.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "Tausche gesammelte Rohstoffe gegen Vorräte & Quellwasser."
	_subtitle_label.add_theme_font_size_override("font_size", 11)
	_subtitle_label.add_theme_color_override("font_color", Color("#A9C8E4"))
	h_left.add_child(_subtitle_label)

	_water_badge = Label.new()
	_water_badge.text = "Quellwasser-Vorrat: 0/0"
	_water_badge.add_theme_font_size_override("font_size", 12)
	_water_badge.add_theme_color_override("font_color", Color("#64D9FF"))
	header.add_child(_water_badge)

	var close_btn := Button.new()
	close_btn.text = "Schließen [E / ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(150, 34)
	close_btn.pressed.connect(func(): close_requested.emit())
	header.add_child(close_btn)

	# Main split
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	root_vb.add_child(cols)

	# Left: Offers list
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.custom_minimum_size = Vector2(610, 0)
	left_vb.add_theme_constant_override("separation", 8)
	cols.add_child(left_vb)

	var list_hdr := Label.new()
	list_hdr.text = "Verfügbare Tauschangebote"
	list_hdr.add_theme_font_size_override("font_size", 13)
	list_hdr.add_theme_color_override("font_color", Color("#E6F4FF"))
	left_vb.add_child(list_hdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vb.add_child(scroll)

	_offer_list = VBoxContainer.new()
	_offer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_offer_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_offer_list)

	# Right: Inventory summary + status + optional Alchemy legend
	var right_vb := VBoxContainer.new()
	right_vb.custom_minimum_size = Vector2(280, 0)
	right_vb.add_theme_constant_override("separation", 10)
	cols.add_child(right_vb)

	var status_box := PanelContainer.new()
	status_box.add_theme_stylebox_override("panel", _make_style(Color(0.086, 0.227, 0.373, 0.94), Color("#2E86DE"), 1))
	right_vb.add_child(status_box)
	var sp := MarginContainer.new()
	sp.add_theme_constant_override("margin_left", 10)
	sp.add_theme_constant_override("margin_right", 10)
	sp.add_theme_constant_override("margin_top", 8)
	sp.add_theme_constant_override("margin_bottom", 8)
	status_box.add_child(sp)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.text = "Wähle ein Angebot zum Tauschen."
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color("#A9C8E4"))
	sp.add_child(_status_label)

	var inv_box := PanelContainer.new()
	inv_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inv_box.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.14, 0.24, 0.94), Color("#1D63B8"), 1))
	right_vb.add_child(inv_box)
	var ip := MarginContainer.new()
	ip.add_theme_constant_override("margin_left", 10)
	ip.add_theme_constant_override("margin_right", 10)
	ip.add_theme_constant_override("margin_top", 8)
	ip.add_theme_constant_override("margin_bottom", 8)
	inv_box.add_child(ip)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 6)
	ip.add_child(ivb)
	var ihdr := Label.new()
	ihdr.text = "Dein Beutel (Rohstoffe)"
	ihdr.add_theme_font_size_override("font_size", 12)
	ihdr.add_theme_color_override("font_color", Color("#E6F4FF"))
	ivb.add_child(ihdr)
	_inv_summary_label = Label.new()
	_inv_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inv_summary_label.add_theme_font_size_override("font_size", 11)
	_inv_summary_label.add_theme_color_override("font_color", Color("#A9C8E4"))
	ivb.add_child(_inv_summary_label)

	_recipe_box = PanelContainer.new()
	_recipe_box.visible = false
	_recipe_box.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.10, 0.24, 0.95), Color("#6E56CF"), 1))
	right_vb.add_child(_recipe_box)
	var rp := MarginContainer.new()
	rp.add_theme_constant_override("margin_left", 10)
	rp.add_theme_constant_override("margin_right", 10)
	rp.add_theme_constant_override("margin_top", 8)
	rp.add_theme_constant_override("margin_bottom", 8)
	_recipe_box.add_child(rp)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 4)
	rp.add_child(rvb)
	var rhdr := Label.new()
	rhdr.text = "Wasser-Rezepte (Alchemie)"
	rhdr.add_theme_font_size_override("font_size", 12)
	rhdr.add_theme_color_override("font_color", Color("#D8C8FF"))
	rvb.add_child(rhdr)
	_recipe_list_label = Label.new()
	_recipe_list_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_recipe_list_label.add_theme_font_size_override("font_size", 10)
	_recipe_list_label.add_theme_color_override("font_color", Color("#C4D2EE"))
	rvb.add_child(_recipe_list_label)


func refresh() -> void:
	if _offer_list == null:
		return
	for ch in _offer_list.get_children():
		ch.queue_free()
	_offer_buttons.clear()
	if _resident == null or not is_instance_valid(_resident) or _inventory == null:
		return

	var is_magic := _resident.is_magic_caster()
	if is_magic:
		_title_label.text = "%s  |  ALCHEMIE & ZAUBERTRÄNKE" % _resident.display_name.to_upper()
		_subtitle_label.text = "Jedes Rezept benötigt klares Quellwasser aus dem Dorfbrunnen."
	else:
		_title_label.text = "%s  |  MARKTSTAND-HANDEL" % _resident.display_name.to_upper()
		_subtitle_label.text = "Tausche Vorräte direkt am Marktstand. Leeres Wasser wird am Dorfbrunnen aufgefüllt."

	var ws := _resident.get_water_stock()
	var wmax := _resident.get_max_water_stock()
	if ws <= 0:
		_water_badge.text = "Wasservorrat leer — holt am Brunnen nach!"
		_water_badge.add_theme_color_override("font_color", Color("#F2A65A"))
	else:
		_water_badge.text = "Quellwasser-Vorrat: %d/%d" % [ws, wmax]
		_water_badge.add_theme_color_override("font_color", Color("#64D9FF"))

	for idx in _resident.trade_offers.size():
		var off: Dictionary = _resident.trade_offers[idx]
		var give_id := str(off["give_id"])
		var give_qty := int(off["give_qty"])
		var cost_id := str(off["cost_id"])
		var cost_qty := int(off["cost_qty"])
		var stock := int(off.get("stock", 0))
		var max_s := int(off.get("max_stock", 1))
		var have_cost := _inventory.count_item(cost_id)
		var can_buy := (stock > 0) and (have_cost >= cost_qty) and bool(_resident.can_trade_now().get("ok", false))

		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_style(
			Color(0.086, 0.227, 0.373, 0.94) if can_buy else Color(0.045, 0.095, 0.165, 0.88),
			Color("#2E86DE") if can_buy else Color("#1D3E5E"),
			1
		))
		var mp := MarginContainer.new()
		mp.add_theme_constant_override("margin_left", 10)
		mp.add_theme_constant_override("margin_right", 10)
		mp.add_theme_constant_override("margin_top", 8)
		mp.add_theme_constant_override("margin_bottom", 8)
		row.add_child(mp)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		mp.add_child(hb)

		var g_icon := TextureRect.new()
		g_icon.custom_minimum_size = Vector2(44, 44)
		g_icon.texture = ItemCatalog.get_icon_texture(give_id)
		g_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(g_icon)

		var tvb := VBoxContainer.new()
		tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tvb.add_theme_constant_override("separation", 2)
		hb.add_child(tvb)

		var title_r := Label.new()
		title_r.text = "%d× %s" % [give_qty, ItemCatalog.get_item_name(give_id)]
		title_r.add_theme_font_size_override("font_size", 14)
		title_r.add_theme_color_override("font_color", Color("#E6F4FF") if stock > 0 else Color("#7A92AA"))
		tvb.add_child(title_r)

		var desc_r := Label.new()
		desc_r.text = str(ItemCatalog.get_item(give_id).get("desc", ""))
		desc_r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_r.add_theme_font_size_override("font_size", 10)
		desc_r.add_theme_color_override("font_color", Color("#9CB8CF"))
		tvb.add_child(desc_r)

		var price_hb := HBoxContainer.new()
		price_hb.add_theme_constant_override("separation", 6)
		tvb.add_child(price_hb)
		var c_icon := TextureRect.new()
		c_icon.custom_minimum_size = Vector2(18, 18)
		c_icon.texture = ItemCatalog.get_icon_texture(cost_id)
		c_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		price_hb.add_child(c_icon)
		var p_lbl := Label.new()
		p_lbl.text = "Preis: %d× %s (Du hast: %d)" % [cost_qty, ItemCatalog.get_item_name(cost_id), have_cost]
		p_lbl.add_theme_font_size_override("font_size", 11)
		p_lbl.add_theme_color_override("font_color", Color("#64D99B") if have_cost >= cost_qty else Color("#D47A72"))
		price_hb.add_child(p_lbl)

		var right_col := VBoxContainer.new()
		right_col.alignment = BoxContainer.ALIGNMENT_CENTER
		right_col.add_theme_constant_override("separation", 4)
		hb.add_child(right_col)

		var st_lbl := Label.new()
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_lbl.text = "Vorrat: %d/%d" % [stock, max_s] if stock > 0 else "Ausverkauft"
		st_lbl.add_theme_font_size_override("font_size", 10)
		st_lbl.add_theme_color_override("font_color", Color("#A9C8E4") if stock > 0 else Color("#F2A65A"))
		right_col.add_child(st_lbl)

		var btn := Button.new()
		btn.text = "Handeln" if stock > 0 else "Leer"
		btn.focus_mode = Control.FOCUS_NONE
		btn.disabled = not can_buy
		btn.custom_minimum_size = Vector2(96, 32)
		var captured_idx := idx
		btn.pressed.connect(func(): _on_buy_pressed(captured_idx))
		right_col.add_child(btn)
		_offer_buttons.append(btn)

		_offer_list.add_child(row)

	var lines: Array[String] = []
	for key_id in ["wasser", "holz", "stein", "fasern", "kohle", "beeren", "pilz", "blume", "heilkraeuter", "kristall", "holzbretter", "eisen"]:
		var cnt := _inventory.count_item(key_id)
		lines.append("%s: %d" % [ItemCatalog.get_item_name(key_id), cnt])
	_inv_summary_label.text = "\n".join(lines)

	_recipe_box.visible = is_magic
	if is_magic:
		var r_lines: Array[String] = []
		for rec in VillageResident.WIZARD_RECIPES:
			r_lines.append("• %s: %d× Quellwasser + %s" % [str(rec["name"]), int(rec["water_cost"]), str(rec["herbs"])])
		_recipe_list_label.text = "\n".join(r_lines)


func _on_buy_pressed(offer_idx: int) -> void:
	if _resident == null or _inventory == null:
		return
	var res := _resident.execute_trade(offer_idx, _inventory)
	if _status_label != null:
		_status_label.text = str(res.get("message", ""))
		_status_label.add_theme_color_override("font_color", Color("#64D99B") if bool(res.get("ok", false)) else Color("#D47A72"))
	trade_executed.emit(res)
	refresh()
