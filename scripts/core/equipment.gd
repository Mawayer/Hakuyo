extends RefCounted
## What one hero owns and has on. Only the weapon and shield slots exist so far: two weapons
## (the sword, and the pike that only the arena's Lancer class uses) and one shield, equipped
## on the equipment screen (I); the other slots and bags come with plan row 18.
## Item ids are those of Deliverables/data_draft/items.json.

const WEAPON := &"weapon"
const SHIELD := &"shield"
const SWORD := &"item_t1_weapon_sword"
const PIKE := &"item_t1_weapon_pike"
const BUCKLER := &"item_t1_shield_buckler"
const SLOT_OF := {SWORD: WEAPON, PIKE: WEAPON, BUCKLER: SHIELD}
const NAMES := {SWORD: "Sword", PIKE: "Guardian's Pike", BUCKLER: "Kite Shield"}
## Each weapon's prop section in config/assets.cfg (its model, grip, blade and back position).
const PROP_OF := {SWORD: &"prop_sword", PIKE: &"prop_pike"}

var _owned := {}
var _equipped := {}


## Gives an item. The first time it goes straight into its slot (with equip false, only
## when that slot is empty); after that nothing changes.
func grant(id: StringName, equip := true) -> void:
	if not SLOT_OF.has(id):
		push_error("[Equipment] unknown item %s" % id)
		return
	if _owned.has(id):
		return
	_owned[id] = true
	if equip or not _equipped.has(SLOT_OF[id]):
		_equipped[SLOT_OF[id]] = id


func owns(id: StringName) -> bool:
	return _owned.has(id)


## Puts an owned item in its slot. False if he doesn't own it.
func equip(id: StringName) -> bool:
	if not _owned.has(id):
		return false
	_equipped[SLOT_OF[id]] = id
	return true


func unequip(slot: StringName) -> void:
	_equipped.erase(slot)


## The id in the slot, or &"" when it is empty.
func item_in(slot: StringName) -> StringName:
	return _equipped.get(slot, &"")


func to_save() -> Dictionary:
	# plain Strings, as the file gives them back
	var equipped := {}
	for slot: StringName in _equipped:
		equipped[String(slot)] = String(_equipped[slot])
	return {"owned": _owned.keys().map(func(id: StringName) -> String: return String(id)), "equipped": equipped}


## Reads what to_save() wrote; ids this game doesn't know are left out.
func from_save(data: Dictionary) -> void:
	_owned.clear()
	_equipped.clear()
	var owned: Variant = data.get("owned")
	if owned is Array:
		for id: Variant in owned:
			if (id is String or id is StringName) and SLOT_OF.has(StringName(id)):
				_owned[StringName(id)] = true
	var equipped: Variant = data.get("equipped")
	if equipped is Dictionary:
		for id: Variant in equipped.values():
			if id is String or id is StringName:
				equip(StringName(id))
