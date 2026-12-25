class_name PlayerInventory
extends RefCounted

## Persistentes Survival-Inventar (8 Hotbar-Slots + 24 Rucksack-Slots) fuer Phase 4.0.

signal inventory_changed

const HOTBAR_SIZE := 8
const BACKPACK_SIZE := 24
const TOTAL_SLOTS := HOTBAR_SIZE + BACKPACK_SIZE

var _slots: Array[Dictionary] = []


func _init() -> void:
	_slots.resize(TOTAL_SLOTS)
	for i in TOTAL_SLOTS:
		_slots[i] = {}


func clear_all() -> void:
	for i in TOTAL_SLOTS:
		_slots[i] = {}
	inventory_changed.emit()


func setup_starter_loadout() -> void:
	clear_all()
	_slots[0] = {"id": "steinaxt", "count": 1}
	_slots[1] = {"id": "steinspitzhacke", "count": 1}
	_slots[2] = {"id": "steinschaufel", "count": 1}
	_slots[3] = {"id": "steinschwert", "count": 1}
	_slots[4] = {"id": "fackel", "count": 2}
	_slots[5] = {"id": "beeren", "count": 4}
	_slots[6] = {"id": "heilverband", "count": 1}
	_slots[7] = {}
	_slots[8] = {"id": "holz", "count": 4}
	_slots[9] = {"id": "stein", "count": 4}
	_slots[10] = {"id": "fasern", "count": 4}
	inventory_changed.emit()


func get_slot(idx: int) -> Dictionary:
	if idx < 0 or idx >= TOTAL_SLOTS:
		return {}
	return _slots[idx].duplicate()


func get_slot_item_id(idx: int) -> String:
	if idx < 0 or idx >= TOTAL_SLOTS:
		return ""
	return str(_slots[idx].get("id", ""))


func get_slot_count(idx: int) -> int:
	if idx < 0 or idx >= TOTAL_SLOTS:
		return 0
	return int(_slots[idx].get("count", 0))


func set_slot(idx: int, item_id: String, count: int) -> void:
	if idx < 0 or idx >= TOTAL_SLOTS:
		return
	if item_id.is_empty() or count <= 0 or not ItemCatalog.has_item(item_id):
		_slots[idx] = {}
	else:
		_slots[idx] = {"id": item_id, "count": mini(count, ItemCatalog.get_max_stack(item_id))}
	inventory_changed.emit()


func swap_slots(idx_a: int, idx_b: int) -> bool:
	if idx_a < 0 or idx_a >= TOTAL_SLOTS or idx_b < 0 or idx_b >= TOTAL_SLOTS or idx_a == idx_b:
		return false
	var a := _slots[idx_a]
	var b := _slots[idx_b]
	if not a.is_empty() and not b.is_empty() and str(a["id"]) == str(b["id"]):
		var item_id := str(a["id"])
		var max_s := ItemCatalog.get_max_stack(item_id)
		var total := int(a["count"]) + int(b["count"])
		var put_b := mini(max_s, total)
		var rem := total - put_b
		_slots[idx_b] = {"id": item_id, "count": put_b}
		_slots[idx_a] = {"id": item_id, "count": rem} if rem > 0 else {}
	else:
		_slots[idx_a] = b
		_slots[idx_b] = a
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
	# Dann freie Slots belegen (Hotbar zuerst nur wenn Werkzeug/Heilung, sonst Rucksack bevorzugt? Einfacher: erste freie)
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
	return total


func has_item(item_id: String, qty: int = 1) -> bool:
	return count_item(item_id) >= qty


func remove_item(item_id: String, qty: int = 1) -> bool:
	if qty <= 0:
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
	inventory_changed.emit()
	return true


func remove_from_slot(idx: int, qty: int = 1) -> bool:
	if idx < 0 or idx >= TOTAL_SLOTS or qty <= 0 or _slots[idx].is_empty():
		return false
	var cur := int(_slots[idx].get("count", 0))
	if cur < qty:
		return false
	if cur == qty:
		_slots[idx] = {}
	else:
		_slots[idx]["count"] = cur - qty
	inventory_changed.emit()
	return true


func can_craft(recipe_id: String) -> bool:
	var rec := CraftingCatalog.get_recipe(recipe_id)
	if rec.is_empty():
		return false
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
	for k in inputs.keys():
		remove_item(str(k), int(inputs[k]))
	var out_id := str(rec["output_id"])
	var out_qty := int(rec["output_qty"])
	var added := add_item(out_id, out_qty)
	if added <= 0:
		# Zutaten zurueckgeben, falls Inventar komplett voll
		for k in inputs.keys():
			add_item(str(k), int(inputs[k]))
		return {"ok": false, "reason": "Inventar ist voll."}
	return {"ok": true, "output_id": out_id, "output_qty": added, "name": ItemCatalog.get_item_name(out_id)}


func consume_slot(idx: int) -> Dictionary:
	if idx < 0 or idx >= TOTAL_SLOTS or _slots[idx].is_empty():
		return {"ok": false}
	var item_id := str(_slots[idx].get("id", ""))
	if not ItemCatalog.is_consumable(item_id):
		return {"ok": false}
	var heal_amt := ItemCatalog.get_heal_amount(item_id)
	remove_from_slot(idx, 1)
	return {"ok": true, "item_id": item_id, "name": ItemCatalog.get_item_name(item_id), "heal": heal_amt}


func serialize() -> Array:
	var out: Array = []
	for s in _slots:
		if s.is_empty():
			out.append(null)
		else:
			out.append({"id": str(s["id"]), "count": int(s["count"])})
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
	inventory_changed.emit()
	return true


func get_summary_text() -> String:
	var parts: Array[String] = []
	var totals: Dictionary = {}
	for s in _slots:
		if not s.is_empty():
			var iid := str(s["id"])
			totals[iid] = int(totals.get(iid, 0)) + int(s["count"])
	for iid in totals.keys():
		parts.append("%s ×%d" % [ItemCatalog.get_item_name(str(iid)), int(totals[iid])])
	if parts.is_empty():
		return "Inventar ist leer."
	return ", ".join(parts)
