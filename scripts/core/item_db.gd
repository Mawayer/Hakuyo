class_name ItemDB
extends RefCounted
## Reads data/items.json: what each item is called, stacks to, costs, does and looks like.

const GEAR_SLOTS: Array[StringName] = [&"weapon", &"shield", &"helmet", &"armor", &"gloves", &"boots"]
const COSMETIC_SLOTS: Array[StringName] = [&"hat", &"outfit", &"cape", &"weapon_skin"]
const SLOT_NAMES := {&"weapon": "Weapon", &"shield": "Secondary", &"helmet": "Helmet", &"armor": "Armor", &"gloves": "Gloves",
		&"boots": "Boots", &"hat": "Hat", &"outfit": "Outfit", &"cape": "Cape", &"weapon_skin": "Weapon Skin"}
## The bag's sorting order.
const TYPES: Array[String] = ["gear", "potion", "food", "scroll", "material", "salvage", "quest", "cosmetic"]
const TYPE_NAMES := {"gear": "Gear", "potion": "Potion", "food": "Food", "scroll": "Scroll", "material": "Material",
		"salvage": "Salvage", "quest": "Quest item", "cosmetic": "Cosmetic"}
const RARITIES: Array[String] = ["blank", "verdant", "amber", "crimson", "gilded"]
## What a worn piece can add, in the order the screens list them.
const STATS: Array[String] = ["hit_min", "hit_max", "hp", "defense", "shield_defense", "crit_rate", "crit_damage", "guard_mult"]
const ATLAS_CELL := 128
const FIRST_WEAPON_HIT := 1.5  ## a Tier 1 weapon's +1 to +2, on average


static func items() -> Dictionary:
	return DataDB.table(&"items").items


static func has(id: StringName) -> bool:
	return items().has(String(id))


static func row(id: StringName) -> Dictionary:
	return items().get(String(id), {})


static func title(id: StringName) -> String:
	return row(id).get("name", String(id))


static func type(id: StringName) -> String:
	return row(id).get("type", "")


static func slot(id: StringName) -> StringName:
	return StringName(row(id).get("slot", ""))


## "guardian", "duelist", or "" for anyone.
static func role_of(id: StringName) -> StringName:
	return StringName(row(id).get("class", ""))


static func tier(id: StringName) -> int:
	return int(row(id).get("tier", 0))


static func rarity(id: StringName) -> String:
	return row(id).get("rarity", "blank")


static func rarity_color(id: StringName) -> Color:
	return Color(String(DataDB.table(&"items").rarities[rarity(id)].color))


static func stack(id: StringName) -> int:
	return maxi(int(row(id).get("stack", 1)), 1)


static func stats(id: StringName) -> Dictionary:
	return row(id).get("stats", {})


static func look(id: StringName) -> Dictionary:
	return row(id).get("look", {})


## What a weapon adds to a hit, on average (D142's ladder). No weapon counts as a first one.
static func weapon_hit(id: StringName) -> float:
	var s := stats(id)
	return (float(s.hit_min) + float(s.hit_max)) * 0.5 if s.has("hit_max") else FIRST_WEAPON_HIT


## Where its picture is in assets/ui/items41/atlas.png.
static func icon_region(id: StringName) -> Rect2:
	var at: Array = row(id).get("icon", [0, 0])
	return Rect2(at[0], at[1], ATLAS_CELL, ATLAS_CELL)


## What a potion gives a hero with this much max HP, in whole HP: its percent of it (D225).
static func potion_heal(id: StringName, max_hp: float) -> float:
	return roundf(max_hp * float(row(id).heal_percent) / 100.0)


## Coins a merchant pays; 0 for what can't be sold.
static func sell_price(id: StringName) -> int:
	var r := row(id)
	if r.get("type") in ["quest", "cosmetic"]:
		return 0
	return int(r.sell) if r.has("sell") else int(r.get("price", 0)) / 4


## What several worn pieces add together. guard_mult is the best one's, not a sum.
static func total(ids: Array) -> Dictionary:
	var out := {}
	for stat in STATS:
		out[stat] = 1.0 if stat == "guard_mult" else 0.0
	for id: StringName in ids:
		var s := stats(id)
		for stat: String in s:
			out[stat] = maxf(out[stat], float(s[stat])) if stat == "guard_mult" else out[stat] + float(s[stat])
	return out


## Type, then the higher tier, then the rarer, then the name.
static func before(a: StringName, b: StringName) -> bool:
	var ka := [TYPES.find(type(a)), -tier(a), -RARITIES.find(rarity(a)), title(a)]
	var kb := [TYPES.find(type(b)), -tier(b), -RARITIES.find(rarity(b)), title(b)]
	for i in ka.size():
		if ka[i] != kb[i]:
			return ka[i] < kb[i]
	return String(a) < String(b)
