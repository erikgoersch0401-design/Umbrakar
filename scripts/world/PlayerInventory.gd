class_name PlayerInventory
extends RefCounted

## Persistentes Survival-Inventar (8 Hotbar-Slots + 24 Rucksack-Slots + Linke-Hand-Slot) fuer Phase 4.2.

signal inventory_changed

const HOTBAR_SIZE := 8
const BACKPACK_SIZE := 24
const TOTAL_SLOTS := HOTBAR_SIZE + BACKPACK_SIZE
const LEFT_HAND_SLOT := TOTAL_SLOTS
const CLOTHING_SLOTS: Array[String] = ["head", "torso", "cloak", "accessory"]
const CLOTHING_SLOT_LABELS := {
	"head": "Kopf",
	"torso": "Oberteil",
	"cloak": "Umhang",
	"accessory": "Accessoire",
}

var _slots: Array[Dictionary] = []
var _left_hand: Dictionary = {}
var _clothing_slots: Dictionary = {"head": "", "torso": "", "cloak": "", "accessory": ""}
var infinite_mode: bool = false
var _survival_snapshot: Array = []
var _survival_clothing_snapshot: Dictionary = {}


func _init() -> void:
	_slots.resize(TOTAL_SLOTS)
	for i in TOTAL_SLOTS:
		_slots[i] = {}
	_left_hand = {}
	_reset_clothing_slots()


func _reset_clothing_slots() -> void:
	_clothing_slots = {"head": "", "torso": "", "cloak": "", "accessory": ""}


func set_infinite_mode(enabled: bool) -> void:
	if infinite_mode == enabled:
		return
	if enabled:
		_survival_snapshot = serialize()
		_survival_clothing_snapshot = serialize_clothing()
		infinite_mode = true
		populate_creative_loadout()
	else:
		infinite_mode = false
		if not _survival_snapshot.is_empty():
			deserialize(_survival_snapshot)
			_survival_snapshot.clear()
			if not _survival_clothing_snapshot.is_empty():
				deserialize_clothing(_survival_clothing_snapshot)
				_survival_clothing_snapshot.clear()
		else:
			inventory_changed.emit()


func populate_creative_loadout() -> void:
	var creative_hotbar := ["eisenaxt", "eisenspitzhacke", "eisenschaufel", "eisenschwert", "fackel", "heiltrank", "bunker_keycard", "kristall_elixier"]
	for i in mini(HOTBAR_SIZE, creative_hotbar.size()):
		var cid := str(creative_hotbar[i])
		if ItemCatalog.has_item(cid):
			_slots[i] = {"id": cid, "count": ItemCatalog.get_max_stack(cid)}
	var creative_mats := [
		"holz", "holzbretter", "stein", "sandstein", "schiefer", "reet", "eisen", "kristall",
		"gold", "umbrakit", "fasern", "wolle", "glas", "kohle", "kupfer", "leder",
		"beeren", "pilz", "wasser", "kraeuter_sud", "ausdauertrank", "heilverband", "kaktusfrucht", "rohes_fleisch"
	]
	for j in mini(BACKPACK_SIZE, creative_mats.size()):
		var mid := str(creative_mats[j])
		if ItemCatalog.has_item(mid):
			_slots[HOTBAR_SIZE + j] = {"id": mid, "count": ItemCatalog.get_max_stack(mid)}
	if ItemCatalog.has_item("fackel"):
		_left_hand = {"id": "fackel", "count": ItemCatalog.get_max_stack("fackel")}
	inventory_changed.emit()


func _is_valid_slot(idx: int) -> bool:
	return (idx >= 0 and idx < TOTAL_SLOTS) or idx == LEFT_HAND_SLOT


func _get_slot_raw(idx: int) -> Dictionary:
	if idx == LEFT_HAND_SLOT:
		return _left_hand
	if idx < 0 or idx >= TOTAL_SLOTS:
		return {}
	return _slots[idx]


func _set_slot_raw(idx: int, val: Dictionary) -> void:
	if idx == LEFT_HAND_SLOT:
		_left_hand = val
	elif idx >= 0 and idx < TOTAL_SLOTS:
		_slots[idx] = val


func clear_all() -> void:
	for i in TOTAL_SLOTS:
		_slots[i] = {}
	_left_hand = {}
	_reset_clothing_slots()
	inventory_changed.emit()


func setup_starter_loadout() -> void:
	clear_all()
	_slots[0] = {"id": "steinaxt", "count": 1}
	_slots[1] = {"id": "steinspitzhacke", "count": 1}
	_slots[2] = {"id": "steinschaufel", "count": 1}
	_slots[3] = {"id": "steinschwert", "count": 1}
	_slots[4] = {"id": "fackel", "count": 1}
	_slots[5] = {"id": "beeren", "count": 4}
	_slots[6] = {"id": "heilverband", "count": 1}
	_slots[7] = {}
	_slots[8] = {"id": "holz", "count": 4}
	_slots[9] = {"id": "stein", "count": 4}
	_slots[10] = {"id": "fasern", "count": 4}
	_left_hand = {"id": "fackel", "count": 1}
	inventory_changed.emit()


func get_slot(idx: int) -> Dictionary:
	if not _is_valid_slot(idx):
		return {}
	return _get_slot_raw(idx).duplicate()


func get_slot_item_id(idx: int) -> String:
	if not _is_valid_slot(idx):
		return ""
	return str(_get_slot_raw(idx).get("id", ""))


func get_slot_count(idx: int) -> int:
	if not _is_valid_slot(idx):
		return 0
	return int(_get_slot_raw(idx).get("count", 0))


func get_left_hand() -> Dictionary:
	return _left_hand.duplicate()


func get_left_hand_item_id() -> String:
	return str(_left_hand.get("id", ""))


func get_left_hand_count() -> int:
	return int(_left_hand.get("count", 0))


func set_left_hand(item_id: String, count: int = 1) -> void:
	set_slot(LEFT_HAND_SLOT, item_id, count)


func swap_with_left_hand(slot_idx: int) -> bool:
	return swap_slots(slot_idx, LEFT_HAND_SLOT)


func consume_left_hand() -> Dictionary:
	return consume_slot(LEFT_HAND_SLOT)


func set_slot(idx: int, item_id: String, count: int) -> void:
	if not _is_valid_slot(idx):
		return
	if item_id.is_empty() or count <= 0 or not ItemCatalog.has_item(item_id):
		_set_slot_raw(idx, {})
	else:
		_set_slot_raw(idx, {"id": item_id, "count": mini(count, ItemCatalog.get_max_stack(item_id))})
	inventory_changed.emit()


func swap_slots(idx_a: int, idx_b: int) -> bool:
	if not _is_valid_slot(idx_a) or not _is_valid_slot(idx_b) or idx_a == idx_b:
		return false
	var a := _get_slot_raw(idx_a)
	var b := _get_slot_raw(idx_b)
	if not a.is_empty() and not b.is_empty() and str(a["id"]) == str(b["id"]):
		var item_id := str(a["id"])
		var max_s := ItemCatalog.get_max_stack(item_id)
		var total := int(a["count"]) + int(b["count"])
		var put_b := mini(max_s, total)
		var rem := total - put_b
		_set_slot_raw(idx_b, {"id": item_id, "count": put_b})
		_set_slot_raw(idx_a, {"id": item_id, "count": rem} if rem > 0 else {})
	else:
		_set_slot_raw(idx_a, b)
		_set_slot_raw(idx_b, a)
	inventory_changed.emit()
	return true


func add_item(item_id: String, qty: int = 1) -> int:
	if qty <= 0 or not ItemCatalog.has_item(item_id):
		return 0
	var max_s := ItemCatalog.get_max_stack(item_id)
	var rem := qty
	# Zuerst bestehende Stapel auffuellen
	for i in TOTAL_SLOTS:
		if rem <= 0:
			break
		if str(_slots[i].get("id", "")) == item_id:
			var cur := int(_slots[i]["count"])
			if cur < max_s:
				var take := mini(rem, max_s - cur)
				_slots[i]["count"] = cur + take
				rem -= take
	# Dann freie Slots belegen (Hotbar/Rucksack)
	for i in TOTAL_SLOTS:
		if rem <= 0:
			break
		if _slots[i].is_empty():
			var take := mini(rem, max_s)
			_slots[i] = {"id": item_id, "count": take}
			rem -= take
	var added := qty - rem
	if added > 0:
		inventory_changed.emit()
	return added


func count_item(item_id: String) -> int:
	var total := 0
	for s in _slots:
		if str(s.get("id", "")) == item_id:
			total += int(s.get("count", 0))
	if str(_left_hand.get("id", "")) == item_id:
		total += int(_left_hand.get("count", 0))
	if infinite_mode and ItemCatalog.has_item(item_id):
		return maxi(999, total)
	return total


func has_item(item_id: String, qty: int = 1) -> bool:
	if infinite_mode and ItemCatalog.has_item(item_id):
		return true
	return count_item(item_id) >= qty


func remove_item(item_id: String, qty: int = 1) -> bool:
	if qty <= 0:
		return true
	if infinite_mode and ItemCatalog.has_item(item_id):
		return true
	if count_item(item_id) < qty:
		return false
	var rem := qty
	for i in range(TOTAL_SLOTS - 1, -1, -1):
		if rem <= 0:
			break
		if str(_slots[i].get("id", "")) == item_id:
			var cur := int(_slots[i]["count"])
			if cur <= rem:
				rem -= cur
				_slots[i] = {}
			else:
				_slots[i]["count"] = cur - rem
				rem = 0
	if rem > 0 and str(_left_hand.get("id", "")) == item_id:
		var cur_l := int(_left_hand.get("count", 0))
		if cur_l <= rem:
			_left_hand = {}
		else:
			_left_hand["count"] = cur_l - rem
	inventory_changed.emit()
	return true


func remove_from_slot(idx: int, qty: int = 1) -> bool:
	if not _is_valid_slot(idx) or qty <= 0:
		return false
	var slot_ref := _get_slot_raw(idx)
	if slot_ref.is_empty():
		return false
	if infinite_mode:
		return true
	var cur := int(slot_ref.get("count", 0))
	if cur < qty:
		return false
	if cur == qty:
		_set_slot_raw(idx, {})
	else:
		slot_ref["count"] = cur - qty
		_set_slot_raw(idx, slot_ref)
	inventory_changed.emit()
	return true


func can_craft(recipe_id: String) -> bool:
	var rec := CraftingCatalog.get_recipe(recipe_id)
	if rec.is_empty():
		return false
	if infinite_mode:
		return true
	var inputs: Dictionary = rec.get("inputs", {})
	for k in inputs.keys():
		if not has_item(str(k), int(inputs[k])):
			return false
	return true


func craft(recipe_id: String) -> Dictionary:
	var rec := CraftingCatalog.get_recipe(recipe_id)
	if rec.is_empty():
		return {"ok": false, "reason": "Unbekanntes Rezept."}
	if not can_craft(recipe_id):
		return {"ok": false, "reason": "Zutaten fehlen."}
	var inputs: Dictionary = rec.get("inputs", {})
	if not infinite_mode:
		for k in inputs.keys():
			remove_item(str(k), int(inputs[k]))
	var out_id := str(rec["output_id"])
	var out_qty := int(rec["output_qty"])
	var added := add_item(out_id, out_qty)
	if added <= 0:
		if not infinite_mode:
			# Zutaten zurueckgeben, falls Inventar komplett voll
			for k in inputs.keys():
				add_item(str(k), int(inputs[k]))
		return {"ok": false, "reason": "Inventar ist voll."}
	return {"ok": true, "output_id": out_id, "output_qty": added, "name": ItemCatalog.get_item_name(out_id)}


func consume_slot(idx: int) -> Dictionary:
	if not _is_valid_slot(idx):
		return {"ok": false}
	var slot_ref := _get_slot_raw(idx)
	if slot_ref.is_empty():
		return {"ok": false}
	var item_id := str(slot_ref.get("id", ""))
	if not ItemCatalog.is_consumable(item_id):
		return {"ok": false}
	var heal_amt := ItemCatalog.get_heal_amount(item_id)
	var stam_amt := ItemCatalog.get_stamina_amount(item_id)
	remove_from_slot(idx, 1)
	return {"ok": true, "item_id": item_id, "name": ItemCatalog.get_item_name(item_id), "heal": heal_amt, "stamina": stam_amt}


func serialize() -> Array:
	var out: Array = []
	for s in _slots:
		if s.is_empty():
			out.append(null)
		else:
			out.append({"id": str(s["id"]), "count": int(s["count"])})
	# Element 32 (LEFT_HAND_SLOT): rueckwaertskompatible Erweiterung fuer Linke Hand
	if _left_hand.is_empty():
		out.append(null)
	else:
		out.append({"id": str(_left_hand["id"]), "count": int(_left_hand["count"])})
	return out


func deserialize(data: Variant) -> bool:
	if typeof(data) != TYPE_ARRAY or (data as Array).is_empty():
		return false
	var arr: Array = data
	for i in TOTAL_SLOTS:
		if i < arr.size() and typeof(arr[i]) == TYPE_DICTIONARY:
			var e: Dictionary = arr[i]
			var iid := str(e.get("id", ""))
			var cnt := int(e.get("count", 0))
			if ItemCatalog.has_item(iid) and cnt > 0:
				_slots[i] = {"id": iid, "count": mini(cnt, ItemCatalog.get_max_stack(iid))}
			else:
				_slots[i] = {}
		else:
			_slots[i] = {}
	if arr.size() > LEFT_HAND_SLOT and typeof(arr[LEFT_HAND_SLOT]) == TYPE_DICTIONARY:
		var lh: Dictionary = arr[LEFT_HAND_SLOT]
		var l_id := str(lh.get("id", ""))
		var l_cnt := int(lh.get("count", 0))
		if ItemCatalog.has_item(l_id) and l_cnt > 0:
			_left_hand = {"id": l_id, "count": mini(l_cnt, ItemCatalog.get_max_stack(l_id))}
		else:
			_left_hand = {}
	else:
		_left_hand = {}
	inventory_changed.emit()
	return true


func get_summary_text() -> String:
	var parts: Array[String] = []
	var totals: Dictionary = {}
	for s in _slots:
		if not s.is_empty():
			var iid := str(s["id"])
			totals[iid] = int(totals.get(iid, 0)) + int(s["count"])
	if not _left_hand.is_empty():
		var li := str(_left_hand["id"])
		totals[li] = int(totals.get(li, 0)) + int(_left_hand["count"])
	for iid in totals.keys():
		parts.append("%s ×%d" % [ItemCatalog.get_item_name(str(iid)), int(totals[iid])])
	if parts.is_empty():
		return "Inventar ist leer."
	return ", ".join(parts)


# --- Ruestungssystem (v0.61.0): aktive Ruestung & reale Schadensreduktion ---
var equipped_armor_id: String = ""


func equip_armor(item_id: String) -> bool:
	if item_id.is_empty():
		equipped_armor_id = ""
		inventory_changed.emit()
		return true
	if not ItemCatalog.is_armor(item_id) or not has_item(item_id, 1):
		return false
	equipped_armor_id = item_id
	inventory_changed.emit()
	return true


func get_active_armor_id() -> String:
	if not equipped_armor_id.is_empty() and has_item(equipped_armor_id, 1) and ItemCatalog.is_armor(equipped_armor_id):
		return equipped_armor_id
	var best_id := ""
	var best_red := 0.0
	for s in _slots:
		if not s.is_empty():
			var iid := str(s.get("id", ""))
			if ItemCatalog.is_armor(iid):
				var r := ItemCatalog.get_armor_reduction(iid)
				if r > best_red:
					best_red = r
					best_id = iid
	return best_id


func get_armor_damage_reduction() -> float:
	return clampf(ItemCatalog.get_armor_reduction(get_active_armor_id()), 0.0, 0.75)


# --- Anziehbare Dorfbewohner-Kleidung (Etappe 4: 4 persistente Koerperslots head/torso/cloak/accessory) ---
func get_equipped_clothing() -> Dictionary:
	return _clothing_slots.duplicate()


func get_equipped_clothing_in_slot(slot_name: String) -> String:
	return str(_clothing_slots.get(slot_name, ""))


func is_clothing_equipped(item_id: String) -> bool:
	if item_id.is_empty():
		return false
	for slot_name in CLOTHING_SLOTS:
		if str(_clothing_slots.get(slot_name, "")) == item_id:
			return true
	return false


func equip_clothing_from_slot(slot_idx: int) -> bool:
	if not _is_valid_slot(slot_idx):
		return false
	var raw := _get_slot_raw(slot_idx)
	if raw.is_empty():
		return false
	var item_id := str(raw.get("id", ""))
	if not ItemCatalog.is_clothing(item_id):
		return false
	var cslot := ItemCatalog.get_clothing_slot(item_id)
	if cslot.is_empty() or not CLOTHING_SLOTS.has(cslot):
		return false
	var prev_id := str(_clothing_slots.get(cslot, ""))
	if prev_id == item_id:
		return true
	if not infinite_mode:
		var cnt := int(raw.get("count", 1))
		if cnt <= 1:
			_set_slot_raw(slot_idx, {"id": prev_id, "count": 1} if not prev_id.is_empty() else {})
		else:
			raw["count"] = cnt - 1
			_set_slot_raw(slot_idx, raw)
			if not prev_id.is_empty():
				add_item(prev_id, 1)
	_clothing_slots[cslot] = item_id
	inventory_changed.emit()
	return true


func equip_clothing_item(item_id: String) -> bool:
	if item_id.is_empty() or not ItemCatalog.is_clothing(item_id):
		return false
	var cslot := ItemCatalog.get_clothing_slot(item_id)
	if cslot.is_empty() or not CLOTHING_SLOTS.has(cslot):
		return false
	if infinite_mode:
		_clothing_slots[cslot] = item_id
		inventory_changed.emit()
		return true
	for i in TOTAL_SLOTS:
		if str(_slots[i].get("id", "")) == item_id:
			return equip_clothing_from_slot(i)
	if str(_left_hand.get("id", "")) == item_id:
		return equip_clothing_from_slot(LEFT_HAND_SLOT)
	return false


func unequip_clothing_slot(slot_name: String, target_slot_idx: int = -1) -> bool:
	if not CLOTHING_SLOTS.has(slot_name):
		return false
	var cur_id := str(_clothing_slots.get(slot_name, ""))
	if cur_id.is_empty():
		return false
	if infinite_mode:
		_clothing_slots[slot_name] = ""
		inventory_changed.emit()
		return true
	if _is_valid_slot(target_slot_idx) and _get_slot_raw(target_slot_idx).is_empty():
		_set_slot_raw(target_slot_idx, {"id": cur_id, "count": 1})
		_clothing_slots[slot_name] = ""
		inventory_changed.emit()
		return true
	var added := add_item(cur_id, 1)
	if added <= 0:
		return false
	_clothing_slots[slot_name] = ""
	inventory_changed.emit()
	return true


func clear_all_clothing(return_to_inventory: bool = false) -> void:
	var changed := false
	for slot_name in CLOTHING_SLOTS:
		var cid := str(_clothing_slots.get(slot_name, ""))
		if not cid.is_empty():
			if return_to_inventory and not infinite_mode:
				add_item(cid, 1)
			_clothing_slots[slot_name] = ""
			changed = true
	if changed:
		inventory_changed.emit()


func serialize_clothing() -> Dictionary:
	var out: Dictionary = {}
	for slot_name in CLOTHING_SLOTS:
		var cid := str(_clothing_slots.get(slot_name, ""))
		if not cid.is_empty() and ItemCatalog.is_clothing(cid):
			out[slot_name] = cid
		else:
			out[slot_name] = ""
	return out


func deserialize_clothing(data: Variant) -> bool:
	_reset_clothing_slots()
	if typeof(data) != TYPE_DICTIONARY:
		inventory_changed.emit()
		return false
	var d: Dictionary = data as Dictionary
	for slot_name in CLOTHING_SLOTS:
		var cid := str(d.get(slot_name, ""))
		if not cid.is_empty() and ItemCatalog.is_clothing(cid) and ItemCatalog.get_clothing_slot(cid) == slot_name:
			_clothing_slots[slot_name] = cid
	inventory_changed.emit()
	return true


# --- Fleisch-Verderben & Braten am Lagerfeuer/Ofen (v0.62.0) ---
func tick_spoilage(delta: float) -> Array[String]:
	var msgs: Array[String] = []
	if delta <= 0.0:
		return msgs
	var changed := false
	for i in _slots.size():
		var s: Dictionary = _slots[i]
		if s.is_empty():
			continue
		var iid := str(s.get("id", ""))
		if not ItemCatalog.is_perishable_meat(iid):
			continue
		var max_s := ItemCatalog.get_spoil_seconds(iid)
		var left := float(s.get("spoil_left", max_s)) - delta
		if left <= 0.0:
			var cnt := int(s.get("count", 1))
			msgs.append("%d× %s ist vergammelt!" % [cnt, ItemCatalog.get_item_name(iid)])
			_slots[i] = {"id": "verdorbenes_fleisch", "count": cnt}
			changed = true
		else:
			s["spoil_left"] = left
	if not _left_hand.is_empty():
		var lid := str(_left_hand.get("id", ""))
		if ItemCatalog.is_perishable_meat(lid):
			var lmax := ItemCatalog.get_spoil_seconds(lid)
			var lleft := float(_left_hand.get("spoil_left", lmax)) - delta
			if lleft <= 0.0:
				var lcnt := int(_left_hand.get("count", 1))
				msgs.append("%d× %s ist vergammelt!" % [lcnt, ItemCatalog.get_item_name(lid)])
				_left_hand = {"id": "verdorbenes_fleisch", "count": lcnt}
				changed = true
			else:
				_left_hand["spoil_left"] = lleft
	if changed:
		inventory_changed.emit()
	return msgs


func cook_raw_meat_at_fire() -> Dictionary:
	if has_item("rohes_fleisch", 1):
		remove_item("rohes_fleisch", 1)
		add_item("gebratenes_fleisch", 1)
		return {"ok": true, "output_id": "gebratenes_fleisch", "message": "1× Rohes Fleisch zu Gebratenem Fleisch gebraten!"}
	elif has_item("gefluegel", 1):
		remove_item("gefluegel", 1)
		add_item("gebratenes_gefluegel", 1)
		return {"ok": true, "output_id": "gebratenes_gefluegel", "message": "1× Rohes Geflügel zu Gebratenem Geflügel gebraten!"}
	return {"ok": false, "message": "Kein rohes Fleisch zum Braten im Inventar."}
