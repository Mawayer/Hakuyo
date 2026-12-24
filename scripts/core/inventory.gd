class_name Inventory
extends RefCounted
## One hero's bag: a row of cells that each hold one stack, and a separate quest bag that takes no
## room. The story hero has one and so does the combat arena (Game.bag() picks).

signal changed

## A cell is {} or {"id": StringName, "n": int}. Always at least slots() long.
var cells: Array[Dictionary] = []
var quest_items := {}  ## id -> count
var upgrades: Array[String] = []  ## bag upgrades bought, by id
var potion_pin := &""  ## the potion G always uses, or &"" to let it choose


func _init() -> void:
	changed.connect(func() -> void: _potions_known = false)
	_fit()


func slots() -> int:
	var bag: Dictionary = DataDB.table(&"items").bag
	var n := int(bag.slots)
	for up: Dictionary in bag.upgrades:
		if up.id in upgrades:
			n += int(up.slots)
	return n


## Makes the row slots() long. Items past the end (a smaller bag in a later version) stay until used.
func _fit() -> void:
	while cells.size() < slots():
		cells.append({})
	while cells.size() > slots() and cells[-1].is_empty():
		cells.pop_back()


func add_upgrade(id: String) -> bool:
	var known: bool = DataDB.table(&"items").bag.upgrades.any(func(u: Dictionary) -> bool: return u.id == id)
	if not known or id in upgrades:
		return false
	upgrades.append(id)
	_fit()
	changed.emit()
	return true


func used() -> int:
	return cells.reduce(func(n: int, c: Dictionary) -> int: return n + (0 if c.is_empty() else 1), 0)


func first_free() -> int:
	for i in slots():
		if cells[i].is_empty():
			return i
	return -1


func count(id: StringName) -> int:
	if ItemDB.type(id) == "quest":
		return quest_items.get(id, 0)
	return cells.reduce(func(n: int, c: Dictionary) -> int: return n + (c.n if c.get("id") == id else 0), 0)


## Puts items in, onto stacks first. Returns how many did not fit.
func add(id: StringName, n := 1) -> int:
	if not ItemDB.has(id) or ItemDB.type(id) == "cosmetic":
		push_error("[Inventory] %s doesn't go into a bag" % id)
		return n
	if n <= 0:
		return 0
	if ItemDB.type(id) == "quest":
		quest_items[id] = int(quest_items.get(id, 0)) + n
		changed.emit()
		return 0
	var most := ItemDB.stack(id)
	var left := n
	for c in cells:
		if left > 0 and c.get("id") == id and c.n < most:
			var put := mini(most - c.n, left)
			c.n += put
			left -= put
	while left > 0:
		var at := first_free()
		if at < 0:
			break
		cells[at] = {"id": id, "n": mini(left, most)}
		left -= cells[at].n
	if left < n:
		changed.emit()
	return left


## Takes n away, the last stack first. False, and nothing taken, when there aren't that many.
func remove(id: StringName, n := 1) -> bool:
	if n <= 0 or count(id) < n:
		return false
	if ItemDB.type(id) == "quest":
		quest_items[id] -= n
		if quest_items[id] <= 0:
			quest_items.erase(id)
	else:
		for i in range(cells.size() - 1, -1, -1):
			if n > 0 and cells[i].get("id") == id:
				var took := mini(cells[i].n, n)
				n -= took
				cells[i].n -= took
				if cells[i].n <= 0:
					cells[i] = {}
	_fit()
	changed.emit()
	return true


## Like add(), but never loses it: with no room it waits past the end, as from a smaller bag.
func keep(id: StringName) -> void:
	if first_free() < 0 and ItemDB.type(id) != "quest":
		cells.append({"id": id, "n": 1})
		changed.emit()
	else:
		add(id)


## Takes up to n out of one cell.
func take_from(at: int, n: int) -> void:
	if at >= 0 and at < cells.size() and not cells[at].is_empty():
		if cells[at].n <= n:
			clear_cell(at)
		else:
			cells[at].n -= n
			changed.emit()


## Empties one cell.
func clear_cell(at: int) -> void:
	if at >= 0 and at < cells.size() and not cells[at].is_empty():
		cells[at] = {}
		_fit()
		changed.emit()


## Drags one cell onto another: the same item stacks up, anything else trades places.
func move(from: int, to: int) -> void:
	if from == to or mini(from, to) < 0 or from >= cells.size() or to >= slots() or cells[from].is_empty():
		return
	var a := cells[from]
	var b := cells[to]
	if a.id == b.get("id") and b.n < ItemDB.stack(a.id):
		var put := mini(ItemDB.stack(a.id) - b.n, a.n)
		b.n += put
		a.n -= put
		if a.n <= 0:
			cells[from] = {}
	else:
		cells[to] = a
		cells[from] = b
	_fit()
	changed.emit()


## Joins split stacks and lines everything up by type, tier, rarity and name.
func sort() -> void:
	var sums := {}
	for c in cells:
		if not c.is_empty():
			sums[c.id] = int(sums.get(c.id, 0)) + c.n
	var ids := sums.keys()
	ids.sort_custom(ItemDB.before)
	var out: Array[Dictionary] = []
	for id: StringName in ids:
		var left: int = sums[id]
		while left > 0:
			out.append({"id": id, "n": mini(left, ItemDB.stack(id))})
			left -= out[-1].n
	cells = out
	_fit()
	changed.emit()


# ---------------------------------------------------------------- potions
## Asked every frame by the HUD, so it is counted once per change.
func potions() -> Array[StringName]:
	if _potions_known:
		return _potions
	var out: Array[StringName] = []
	for id: String in ItemDB.items():
		if ItemDB.type(StringName(id)) == "potion" and count(StringName(id)) > 0:
			out.append(StringName(id))
	_potions = out
	_potions_known = true
	return out


var _potions: Array[StringName] = []
var _potions_known := false


## The potion G would use for this much missing HP: the pinned one while there are any, else the
## smallest HP potion that covers it, else the biggest there is. A draught only when it's all he has.
func pick_potion(missing: float, max_hp := 100.0) -> StringName:
	if potion_pin != &"" and count(potion_pin) > 0:
		return potion_pin
	var heals := potions().filter(func(id: StringName) -> bool: return not ItemDB.row(id).get("cleanse", false))
	heals.sort_custom(func(a: StringName, b: StringName) -> bool: return ItemDB.row(a).heal_percent < ItemDB.row(b).heal_percent)
	for id: StringName in heals:
		if ItemDB.potion_heal(id, max_hp) >= missing:
			return id
	if not heals.is_empty():
		return heals[-1]
	var rest := potions()
	return rest[0] if not rest.is_empty() else &""


## Pins a potion for G; the same one again lets G choose.
func pin_potion(id: StringName) -> void:
	if id != &"" and ItemDB.type(id) != "potion":
		return
	potion_pin = &"" if id == potion_pin else id
	changed.emit()


# ---------------------------------------------------------------- saving
func to_save() -> Dictionary:
	var items := []
	for i in cells.size():
		if not cells[i].is_empty():
			items.append({"item_id": String(cells[i].id), "qty": cells[i].n, "cell": i})
	var quest := {}
	for id: StringName in quest_items:
		quest[String(id)] = quest_items[id]
	return {"items": items, "quest_items": quest, "upgrades": upgrades.duplicate(), "potion_pin": String(potion_pin)}


## Reads what to_save() wrote. Items this game doesn't know are left out; nothing else is lost.
func from_save(data: Dictionary) -> void:
	cells.clear()
	quest_items.clear()
	upgrades.clear()
	var bought: Variant = data.get("upgrades")
	if bought is Array:
		for up: Dictionary in DataDB.table(&"items").bag.upgrades:
			if up.id in bought:
				upgrades.append(up.id)
	_fit()
	var homeless: Array[Dictionary] = []
	var items: Variant = data.get("items")
	if items is Array:
		for it: Variant in items:
			var e := PlayerProgress._dict(it)
			var id := StringName(str(e.get("item_id", "")))
			# no bag ever holds a hundred stacks of one thing: a damaged number must not fill the memory
			var n := int(minf(PlayerProgress._number(e.get("qty")), ItemDB.stack(id) * 100.0)) if ItemDB.has(id) else 0
			if n <= 0 or not ItemDB.has(id) or ItemDB.type(id) in ["quest", "cosmetic"]:
				continue
			var at := int(PlayerProgress._number(e.get("cell", -1)))
			while n > 0:  # a stack above the limit is split, not cut
				var c := {"id": id, "n": mini(n, ItemDB.stack(id))}
				n -= c.n
				if at >= 0 and at < slots() and cells[at].is_empty():
					cells[at] = c
				else:
					homeless.append(c)
				at = -1
	for c in homeless:
		var at := first_free()
		if at >= 0:
			cells[at] = c
		else:
			cells.append(c)
	var quest := PlayerProgress._dict(data.get("quest_items"))
	for id: Variant in quest:
		var n := int(PlayerProgress._number(quest[id]))
		if n > 0 and ItemDB.type(StringName(str(id))) == "quest":
			quest_items[StringName(str(id))] = n
	var pin := StringName(str(data.get("potion_pin", "")))
	potion_pin = pin if ItemDB.type(pin) == "potion" else &""
	changed.emit()
