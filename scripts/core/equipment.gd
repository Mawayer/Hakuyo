extends RefCounted
## What one hero owns and has on. Only the weapon and shield slots exist so far, with one
## item each, equipped on the equipment screen (I); the other slots and bags come with plan row 18.
## Item ids are those of Deliverables/data_draft/items.json.

const WEAPON := &"weapon"
const SHIELD := &"shield"
const SWORD := &"item_t1_weapon_sword"
const BUCKLER := &"item_t1_shield_buckler"
const SLOT_OF := {SWORD: WEAPON, BUCKLER: SHIELD}
const NAMES := {SWORD: "Sword", BUCKLER: "Buckler"}

var _owned := {}
var _equipped := {}


## Gives an item. The first time it goes straight into its slot; after that nothing changes.
func grant(id: StringName) -> void:
	if not SLOT_OF.has(id):
		push_error("[Equipment] unknown item %s" % id)
		return
	if _owned.has(id):
		return
	_owned[id] = true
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
