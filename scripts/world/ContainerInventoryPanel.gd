class_name ContainerInventoryPanel
extends PanelContainer

## Echtes Behaelter-Inventar im blauen Umbrakar-Stil (#0B2545 / #163A5F / #2E86DE / #E6F4FF)
## fuer hohle Truhen & Faesser (Etappe 6):
## - Normale Truhe: exakt 15 Slots (5x3)
## - Kleine Truhe:  exakt  8 Slots (4x2)
## - Holzfass:      exakt  3 Slots (3x1)
## Nutzt die Stapelregeln von ItemCatalog & PlayerInventory (kein Item-Verlust bei vollem Behaelter!).

signal closed(container_id: String)
signal container_changed(container_id: String, slots: Array)

const COL_NAVY := Color("#0B2545")
const COL_STEEL := Color("#163A5F")
const COL_ACCENT := Color("#2E86DE")
const COL_ICE := Color("#E6F4FF")
const MAX_STACK := 64

var container_id: String = ""
var container_label: String = "Behälter"
var slot_count: int = 15
var container_slots: Array = []
var player_inv: PlayerInventory = null

var _title_lbl: Label = null
var _status_lbl: Label = null
var _grid: GridContainer = null
var _player_grid: GridContainer = null
var _slot_buttons: Array[Button] = []
var _player_buttons: Array[Button] = []


func _init() -> void:
	visible = false
	name = "ContainerInventoryPanel"
	_build_ui()


func _make_style(bg: Color, border: Color, border_w: int = 2, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_ui() -> void:
	add_theme_stylebox_override("panel", _make_style(COL_NAVY, COL_ACCENT, 2, 10))
	anchors_preset = Control.PRESET_CENTER
	custom_minimum_size = Vector2(620, 360)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	_title_lbl = Label.new()
	_title_lbl.text = "Behälter (15 Slots)"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_color_override("font_color", COL_ICE)
	_title_lbl.add_theme_font_size_override("font_size", 18)
	hdr.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "Schließen [ESC]"
	close_btn.add_theme_stylebox_override("normal", _make_style(COL_STEEL, COL_ACCENT, 1, 5))
	close_btn.add_theme_color_override("font_color", COL_ICE)
	close_btn.pressed.connect(close_panel)
	hdr.add_child(close_btn)

	var c_lbl := Label.new()
	c_lbl.text = "Inhalt im Behälter (Klick = ins Inventar nehmen):"
	c_lbl.add_theme_color_override("font_color", Color("#9EC5EE"))
	c_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(c_lbl)

	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(_grid)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var p_lbl := Label.new()
	p_lbl.text = "Dein Inventar (Klick = in den Behälter legen):"
	p_lbl.add_theme_color_override("font_color", Color("#9EC5EE"))
	p_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(p_lbl)

	_player_grid = GridContainer.new()
	_player_grid.columns = 8
	_player_grid.add_theme_constant_override("h_separation", 4)
	_player_grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(_player_grid)

	_status_lbl = Label.new()
	_status_lbl.text = ""
	_status_lbl.add_theme_color_override("font_color", COL_ICE)
	_status_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_status_lbl)


static func default_slots_for_type(container_type: String) -> int:
	match container_type:
		"truhe_klein", "small_chest":
			return 8
		"schrank", "cabinet":
			return 9
		"fass", "barrel":
			return 3
		_:
			return 15


func open_container(p_id: String, p_label: String, p_slot_count: int, p_slots: Array, p_inv: PlayerInventory) -> void:
	container_id = p_id
	container_label = p_label
	slot_count = p_slot_count
	player_inv = p_inv
	container_slots.clear()
	for i in slot_count:
		if i < p_slots.size() and p_slots[i] is Dictionary:
			container_slots.append((p_slots[i] as Dictionary).duplicate())
		else:
			container_slots.append({})
	_grid.columns = 5 if slot_count == 15 else (4 if slot_count == 8 else 3)
	_title_lbl.text = "%s  ·  %d Slots" % [container_label, slot_count]
	_status_lbl.text = ""
	_rebuild_buttons()
	visible = true


func close_panel() -> void:
	if not visible:
		return
	visible = false
	closed.emit(container_id)


func _rebuild_buttons() -> void:
	for c in _grid.get_children():
		c.queue_free()
	_slot_buttons.clear()
	for i in slot_count:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(104, 52)
		btn.add_theme_stylebox_override("normal", _make_style(COL_STEEL, COL_ACCENT, 1, 5))
		btn.add_theme_color_override("font_color", COL_ICE)
		var slot: Dictionary = container_slots[i] if i < container_slots.size() else {}
		var item_id := str(slot.get("id", ""))
		var qty := int(slot.get("count", 0))
		if item_id.is_empty() or qty <= 0:
			btn.text = "[%d] Leer" % (i + 1)
		else:
			btn.text = "%s\n×%d" % [ItemCatalog.get_item_name(item_id), qty]
		var idx := i
		btn.pressed.connect(func() -> void: take_from_container(idx))
		_grid.add_child(btn)
		_slot_buttons.append(btn)

	for c in _player_grid.get_children():
		c.queue_free()
	_player_buttons.clear()
	if player_inv == null:
		return
	for pi in 8:
		var pb := Button.new()
		pb.custom_minimum_size = Vector2(70, 44)
		pb.add_theme_stylebox_override("normal", _make_style(Color("#102E4F"), Color("#2E86DE"), 1, 4))
		pb.add_theme_color_override("font_color", COL_ICE)
		var id := player_inv.get_slot_item_id(pi)
		var q := player_inv.get_slot_count(pi)
		if id.is_empty() or q <= 0:
			pb.text = "%d: —" % (pi + 1)
		else:
			pb.text = "%s\n×%d" % [ItemCatalog.get_item_name(id).left(7), q]
		var pidx := pi
		pb.pressed.connect(func() -> void: deposit_from_player_slot(pidx))
		_player_grid.add_child(pb)
		_player_buttons.append(pb)


func get_slot_button_count() -> int:
	return _slot_buttons.size()


func deposit_item(item_id: String, qty: int) -> int:
	if item_id.is_empty() or qty <= 0:
		return 0
	var remaining := qty
	# 1) Bestehende Stapel auffuellen
	for i in slot_count:
		if remaining <= 0:
			break
		var s: Dictionary = container_slots[i]
		if str(s.get("id", "")) == item_id:
			var cur := int(s.get("count", 0))
			var space := maxi(0, MAX_STACK - cur)
			if space > 0:
				var add_n := mini(space, remaining)
				s["count"] = cur + add_n
				container_slots[i] = s
				remaining -= add_n
	# 2) Leere Slots belegen
	for i in slot_count:
		if remaining <= 0:
			break
		var s: Dictionary = container_slots[i]
		if str(s.get("id", "")).is_empty() or int(s.get("count", 0)) <= 0:
			var put_n := mini(MAX_STACK, remaining)
			container_slots[i] = {"id": item_id, "count": put_n}
			remaining -= put_n
	var moved := qty - remaining
	if moved > 0:
		container_changed.emit(container_id, serialize_slots())
		if visible:
			_rebuild_buttons()
	elif visible:
		_status_lbl.text = "Behälter ist voll (%d/%d Slots belegt) — nichts abgelegt!" % [slot_count, slot_count]
	return moved


func deposit_from_player_slot(player_slot_idx: int) -> bool:
	if player_inv == null:
		return false
	var id := player_inv.get_slot_item_id(player_slot_idx)
	var qty := player_inv.get_slot_count(player_slot_idx)
	if id.is_empty() or qty <= 0:
		return false
	var moved := deposit_item(id, qty)
	if moved <= 0:
		return false
	player_inv.remove_from_slot(player_slot_idx, moved)
	_status_lbl.text = "Hineingelegt: %d× %s" % [moved, ItemCatalog.get_item_name(id)]
	_rebuild_buttons()
	return true


func take_from_container(slot_idx: int) -> bool:
	if player_inv == null or slot_idx < 0 or slot_idx >= slot_count:
		return false
	var s: Dictionary = container_slots[slot_idx]
	var id := str(s.get("id", ""))
	var qty := int(s.get("count", 0))
	if id.is_empty() or qty <= 0:
		return false
	var added := player_inv.add_item(id, qty)
	if added <= 0:
		_status_lbl.text = "Spieler-Inventar ist voll!"
		return false
	var left := qty - added
	container_slots[slot_idx] = {} if left <= 0 else {"id": id, "count": left}
	_status_lbl.text = "Herausgenommen: %d× %s" % [added, ItemCatalog.get_item_name(id)]
	container_changed.emit(container_id, serialize_slots())
	_rebuild_buttons()
	return true


func serialize_slots() -> Array:
	var out: Array = []
	for i in slot_count:
		if i < container_slots.size() and container_slots[i] is Dictionary:
			out.append((container_slots[i] as Dictionary).duplicate())
		else:
			out.append({})
	return out
