class_name Wardrobe
extends RefCounted
## One hero's cosmetics: which looks are unlocked and which are on. A look has no stats and takes no
## bag room; with none on, the hero shows his gear.

signal changed

const START := &"cos_castaway"

var all_open := false  ## the combat arena: every look can be tried
var show_helmet := true  ## off hides the gear helmet only, never a hat
var _unlocked := {}
var _worn := {}


static func all() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: String in ItemDB.items():
		if ItemDB.type(StringName(id)) == "cosmetic":
			out.append(StringName(id))
	return out


func is_unlocked(id: StringName) -> bool:
	return ItemDB.type(id) == "cosmetic" and (all_open or id == START or _unlocked.has(id))


## True the first time.
func unlock(id: StringName) -> bool:
	if ItemDB.type(id) != "cosmetic" or id == START or _unlocked.has(id):
		return false
	_unlocked[id] = true
	changed.emit()
	return true


func wear(id: StringName) -> bool:
	if not is_unlocked(id):
		return false
	_worn[ItemDB.slot(id)] = id
	changed.emit()
	return true


func take_off(slot: StringName) -> void:
	if _worn.erase(slot):
		changed.emit()


func item_in(slot: StringName) -> StringName:
	return _worn.get(slot, &"")


## slot -> id
func worn_set() -> Dictionary:
	return _worn


func set_show_helmet(on: bool) -> void:
	if show_helmet != on:
		show_helmet = on
		changed.emit()


func to_save() -> Dictionary:
	var worn := {}
	for slot: StringName in _worn:
		worn[String(slot)] = String(_worn[slot])
	return {"unlocked": _unlocked.keys().map(func(id: StringName) -> String: return String(id)), "worn": worn, "show_helmet": show_helmet}


func from_save(data: Dictionary) -> void:
	_unlocked.clear()
	_worn.clear()
	var open: Variant = data.get("unlocked")
	if open is Array:
		for id: Variant in open:
			if ItemDB.type(StringName(str(id))) == "cosmetic" and StringName(str(id)) != START:
				_unlocked[StringName(str(id))] = true
	for id: Variant in PlayerProgress._dict(data.get("worn")).values():
		if is_unlocked(StringName(str(id))):
			_worn[ItemDB.slot(StringName(str(id)))] = StringName(str(id))
	show_helmet = data.get("show_helmet", true) != false
	changed.emit()
