extends RefCounted
## What one hero has on: six slots (weapon, shield, helmet, armor, gloves, boots), and what he owns
## outside the bag. "shield" is the Secondary slot: the Guardian's kite or the Duelist's charm.
## Each class keeps its own set, so changing class in the arena brings its pieces back.
## Items are rows of data/items.json; looks are the Wardrobe's.

const WEAPON := &"weapon"
const SHIELD := &"shield"
const SWORD := &"item_t1_weapon_sword"
const PIKE := &"item_t1_weapon_pike"
const BUCKLER := &"item_t1_shield_buckler"
## The class weapons' prop sections in config/assets.cfg (grip, blade and back position). Every pike shares
## the pike's and every pair of blades the sword's; an item's own model is its look (GearLook).
const PROP_OF := {&"duelist": &"prop_sword", &"guardian": &"prop_pike"}

var _owned := {}  ## worn, set aside for the other class, or a spare starter; never what's in the bag
var _equipped := {}
var _parked := {}  ## class -> {slot: id}, the set a class left on when it was changed


static func is_gear(id: StringName) -> bool:
	return ItemDB.type(id) == "gear"


## Gives an item. The first time it goes straight into its slot (with equip false, only
## when that slot is empty); after that nothing changes.
func grant(id: StringName, equip := true) -> void:
	if not is_gear(id):
		push_error("[Equipment] unknown item %s" % id)
		return
	if _owned.has(id):
		return
	_owned[id] = true
	if equip or not _equipped.has(ItemDB.slot(id)):
		_equipped[ItemDB.slot(id)] = id


## Whether a class has anything for this slot, worn or set aside.
func has_for(slot: StringName, role: StringName) -> bool:
	return _owned.keys().any(func(id: StringName) -> bool: return ItemDB.slot(id) == slot and ItemDB.role_of(id) == role)


func owns(id: StringName) -> bool:
	return _owned.has(id)


## Puts an owned item in its slot. False if he doesn't own it.
func equip(id: StringName) -> bool:
	if not _owned.has(id):
		return false
	_equipped[ItemDB.slot(id)] = id
	return true


## No longer his here: it went to the bag.
func release(id: StringName) -> void:
	_owned.erase(id)


func unequip(slot: StringName) -> void:
	_equipped.erase(slot)


## The id in the slot, or &"" when it is empty.
func item_in(slot: StringName) -> StringName:
	return _equipped.get(slot, &"")


func worn() -> Array:
	return _equipped.values()


## slot -> id
func worn_set() -> Dictionary:
	return _equipped


## Puts on a piece from the bag. Returns the one it replaced, which is no longer his here: it goes
## back to the bag.
func put_on(id: StringName) -> StringName:
	var old := item_in(ItemDB.slot(id))
	if old != &"":
		_owned.erase(old)
	_owned[id] = true
	_equipped[ItemDB.slot(id)] = id
	return old


## Takes a piece off for the bag. Returns it, or &"".
func take_off(slot: StringName) -> StringName:
	var old := item_in(slot)
	_equipped.erase(slot)
	_owned.erase(old)
	return old


## Changes to a class's own set ("" for bare fists: everything off). A slot it left empty takes a
## spare it owns, such as the class's first weapon.
func wear_class(role: StringName) -> void:
	for slot: StringName in _equipped.keys():
		var id: StringName = _equipped[slot]
		if ItemDB.role_of(id) != role:
			_parked.get_or_add(ItemDB.role_of(id), {})[slot] = id
			_equipped.erase(slot)
	for slot: StringName in _parked.get(role, {}):
		if not _equipped.has(slot):
			_equipped[slot] = _parked[role][slot]
	_parked.erase(role)
	if role == &"":
		return
	for id: StringName in _owned:
		if ItemDB.role_of(id) == role and not _equipped.has(ItemDB.slot(id)):
			_equipped[ItemDB.slot(id)] = id


func to_save() -> Dictionary:
	# plain Strings, as the file gives them back
	var out := {"owned": _owned.keys().map(func(id: StringName) -> String: return String(id)), "equipped": _plain(_equipped)}
	var parked := {}
	for role: StringName in _parked:
		if not _parked[role].is_empty():
			parked[String(role)] = _plain(_parked[role])
	if not parked.is_empty():
		out["parked"] = parked
	return out


static func _plain(set_of: Dictionary) -> Dictionary:
	var out := {}
	for slot: StringName in set_of:
		out[String(slot)] = String(set_of[slot])
	return out


## Reads what to_save() wrote; ids this game doesn't know are left out.
func from_save(data: Dictionary) -> void:
	_owned.clear()
	_equipped.clear()
	_parked.clear()
	var owned: Variant = data.get("owned")
	if owned is Array:
		for id: Variant in owned:
			if (id is String or id is StringName) and is_gear(StringName(id)):
				_owned[StringName(id)] = true
	var equipped: Variant = data.get("equipped")
	if equipped is Dictionary:
		for id: Variant in equipped.values():
			if id is String or id is StringName:
				equip(StringName(id))
	var parked := PlayerProgress._dict(data.get("parked"))
	for role: Variant in parked:
		for id: Variant in PlayerProgress._dict(parked[role]).values():
			if (id is String or id is StringName) and _owned.has(StringName(id)):
				_parked.get_or_add(ItemDB.role_of(StringName(id)), {})[ItemDB.slot(StringName(id))] = StringName(id)
