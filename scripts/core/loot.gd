class_name Loot
extends RefCounted
## What a kill drops, from data/loot.json. Gear is only ever for the hero's own class.


## [{"id": StringName, "n": int}, ...]. `role` is "guardian", "duelist" or "" (bare fists: no gear).
static func roll(tier: StringName, kind: StringName, role: StringName, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tiers: Dictionary = DataDB.table(&"loot").tiers
	var row: Dictionary = tiers.get("A" if tier == &"A+" else String(tier), {}).get(String(kind), {})
	if row.has("gear") and _hits(row.gear.percent, rng):
		var pool := gear_pool(int(row.gear.tier), role)
		if not pool.is_empty():
			out.append({"id": pool[rng.randi_range(0, pool.size() - 1)], "n": 1})
	for it: Dictionary in row.get("items", []):
		if _hits(it.percent, rng):
			out.append({"id": StringName(it.item), "n": 1})
	return out


static func _hits(percent: float, rng: RandomNumberGenerator) -> bool:
	return rng.randf() * 100.0 < percent


## The plain pieces of a tier a class can find: no weapons (the class weapon is a quest's) and no rares.
static func gear_pool(tier: int, role: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if role == &"":
		return out
	for key: String in ItemDB.items():
		var id := StringName(key)
		if ItemDB.type(id) == "gear" and ItemDB.tier(id) == tier and ItemDB.role_of(id) == role \
				and ItemDB.slot(id) != &"weapon" and ItemDB.rarity(id) in ["blank", "verdant"]:
			out.append(id)
	return out


## What the F3 panel hands a class to try on: its weapons and secondaries of every tier, and the armor of
## Tiers 1 and 2 with the rares (Tier 3 armor has no look of its own yet).
static func arena_pool(role: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for key: String in ItemDB.items():
		var id := StringName(key)
		if ItemDB.type(id) == "gear" and ItemDB.role_of(id) == role \
				and (ItemDB.tier(id) < 3 or ItemDB.slot(id) in [&"weapon", &"shield"]):
			out.append(id)
	return out
