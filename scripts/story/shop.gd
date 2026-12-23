class_name Shop
extends RefCounted
## Old Haru's shop (data/region1/shop.json): what he has now, what it costs, and the trades themselves.
## Every trade answers "" when it went through, or why it didn't.


static func table() -> Dictionary:
	return DataDB.table(&"region1/shop")


## What he sells today: [{"kind": "item"|"bag"|"look", "id", "price", "problem"}].
static func wares() -> Array[Dictionary]:
	var t := table()
	var out: Array[Dictionary] = []
	for it: Dictionary in t.supplies:
		if Game.story.holds(it.when):
			_put(out, "item", it.id, int(ItemDB.row(it.id).price))
	var role := str(Game.story.flag("class"))
	for key: String in ItemDB.items():
		var id := StringName(key)
		if ItemDB.type(id) == "gear" and ItemDB.slot(id) != &"weapon" and ItemDB.row(id).get("price") != null and ItemDB.role_of(id) == StringName(role) \
				and Game.story.holds(t.gear.get(str(ItemDB.tier(id)), "flag:none")):
			_put(out, "item", id, int(ItemDB.row(id).price))
	if Game.story.is_done("q1"):
		for up: Dictionary in DataDB.table(&"items").bag.upgrades:
			if up.id not in Game.story_bag.upgrades:
				_put(out, "bag", up.id, int(up.price))
				if Game.story_progress.level < int(up.level):
					out[-1].problem = "Needs level %d" % int(up.level)
				break  # each needs the one before it
	if Game.story.holds(t.keepsakes.when):
		for id: String in t.keepsakes.ids:
			if not Game.story_wardrobe.is_unlocked(StringName(id)):
				_put(out, "look", id, int(ItemDB.row(id).price))
	return out


static func _put(out: Array[Dictionary], kind: String, id: String, price: int) -> void:
	out.append({"kind": kind, "id": StringName(id), "price": price, "problem": "" if Game.story_progress.coins >= price else "Not enough coins"})


static func title(ware: Dictionary) -> String:
	if ware.kind == "bag":
		for up: Dictionary in DataDB.table(&"items").bag.upgrades:
			if up.id == String(ware.id):
				return "%s, %d more slots" % [up.name, int(up.slots)]
	return ItemDB.title(ware.id)


static func buy(id: StringName) -> String:
	for w in wares():
		if w.id != id:
			continue
		if w.problem != "":
			return w.problem
		match w.kind:
			"item":
				if Game.story_bag.add(id) > 0:
					return "Your bag is full"
			"bag": Game.story_bag.add_upgrade(id)
			"look": Game.unlock_cosmetic(id)
		_pay(-int(w.price))
		return ""
	return "Not for sale"


## One from a bag cell, or the whole stack.
static func sell(cell: int, all := false) -> String:
	var bag := Game.story_bag
	if cell < 0 or cell >= bag.cells.size() or bag.cells[cell].is_empty():
		return "Nothing there"
	var id: StringName = bag.cells[cell].id
	var each := ItemDB.sell_price(id)
	if each <= 0:
		return "Haru won't take that"
	var n: int = bag.cells[cell].n if all else 1
	bag.take_from(cell, n)
	_pay(each * n)
	return ""


## Worn Tier 2 pieces he can make over: [{"id", "to", "price", "ingots", "problem"}].
static func reforges() -> Array[Dictionary]:
	var r: Dictionary = table().reforge
	var out: Array[Dictionary] = []
	for id: StringName in Game.story_gear.worn():
		if r.to.has(String(id)):
			var ingots := mini(Game.story_bag.count(StringName(r.ingot)), int(r.ingots_most))
			var price := int(r.price[String(ItemDB.slot(id))]) - ingots * int(r.ingot_saves)
			var problem := ""
			if Game.story_progress.level < int(r.level):
				problem = "Needs level %d" % int(r.level)
			elif Game.story_progress.coins < price:
				problem = "Not enough coins"
			out.append({"id": id, "to": StringName(r.to[String(id)]), "price": price, "ingots": ingots, "problem": problem})
	return out


static func reforge(id: StringName) -> String:
	for w in reforges():
		if w.id == id:
			if w.problem != "":
				return w.problem
			if w.ingots > 0:
				Game.story_bag.remove(StringName(table().reforge.ingot), w.ingots)
			Game.story_gear.put_on(w.to)
			_pay(-int(w.price))
			Game.gear_changed.emit()
			return ""
	return "He can't work that"


static func _pay(coins: int) -> void:
	if coins < 0:
		Game.story_progress.spend(-coins)
	else:
		Game.story_progress.gain(0, coins)
	Game.save_wanted.emit()
