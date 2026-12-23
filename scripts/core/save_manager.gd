extends Node
## The one save slot (autoload "SaveManager", D165): a JSON file with a schema_version, written by
## itself at level-ups, quests, dungeon clears, deaths and on quitting. Game says when (save_wanted).
##
## A save never leaves a half-written file behind: it goes to .tmp, is read back, the last good save
## is copied to .bak, and only then does .tmp take the slot's name. Loading takes the first of slot,
## .tmp and .bak that is whole; a broken slot is kept beside them as .broken.
##
## The file has the story hero at the top level and the combat arena's own things under "arena", so
## nothing done in the arena reaches the story (D81). A save from before there was a bag has no
## "inventory" and "cosmetics": the story hero then starts with an empty one, the arena with its kit.

const SLOT := "user://save_slot_1.json"
const SCHEMA := 1

## Off in automated runs and scripts, which must never touch the player's save, and when the file
## comes from a newer game, which this one would cut down.
var enabled := false
## A line for the player about what loading found ("" when all was well). The HUD shows it once.
var notice := ""
var _queued := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = not Game.automated and get_tree().get_script() == null
	if enabled:
		load_slot()
	if enabled:  # closing the window waits for the save (close_requested)
		get_tree().auto_accept_quit = false
	Game.save_wanted.connect(_queue)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not get_tree().auto_accept_quit:
		close_requested()


## The window's X or Alt+F4. A failed save keeps the game open on the pause card, which says so;
## closing again leaves without it.
func close_requested(path := SLOT) -> void:
	if Game.is_save_failed_shown():
		get_tree().quit()
	elif not save_and_quit(path):
		Game.show_save_failed()


## Several reasons to save in one frame make one save.
func _queue() -> void:
	if enabled and not _queued:
		_queued = true
		save_slot.call_deferred()


func save_slot(path := SLOT) -> Error:
	_queued = false
	var err := write_file(path, snapshot())
	if err != OK:
		push_warning("[SaveManager] could not save %s (%s)" % [path, error_string(err)])
		Game.note_posted.emit("Couldn't save the game")
	return err


## True when it is quitting; false when the save failed and the game stays open.
func save_and_quit(path := SLOT) -> bool:
	if enabled and save_slot(path) != OK:
		return false
	Engine.time_scale = 1.0
	get_tree().quit()
	return true


## Puts a save into the game. False when there was none to use, so the game starts new.
func load_slot(path := SLOT) -> bool:
	notice = ""
	var found := read_file(path)
	match found.from:
		"none":
			return false
		"broken":
			_set_aside(path)
			notice = "The save couldn't be read. Starting a new game"
			return false
		"newer":
			enabled = false
			notice = "This save is from a newer version. Nothing will be saved"
			return false
		"tmp":
			_set_aside(path)
			DirAccess.rename_absolute(path + ".tmp", path)  # it takes the slot's name; if it can't, it stays
			notice = "The last save was damaged. Loaded the backup"
		"bak":
			_set_aside(path)
			notice = "The last save was damaged. Loaded the backup"
	if found.from != "tmp":  # a leftover from a failed save must never pass a later backup
		_remove(path + ".tmp")
	restore(found.data)
	return true


# ---------------------------------------------------------------- the game's state
func snapshot() -> Dictionary:
	var data := {"schema_version": SCHEMA}
	data.merge(Game.story_progress.to_save())
	data.merge(_kit(Game.kept_gear if Game.kept_gear else Game.story_gear, Game.story_bag, Game.story_wardrobe))
	data["story"] = Game.story.to_save()
	data["arena"] = Game.arena_progress.to_save()
	data.arena.merge(_kit(Game.arena_gear, Game.arena_bag, Game.arena_wardrobe))
	return data


static func _kit(gear: Game.Equipment, bag: Inventory, looks: Wardrobe) -> Dictionary:
	return {"equipment": gear.to_save(), "inventory": bag.to_save(), "cosmetics": looks.to_save()}


func restore(data: Dictionary) -> void:
	Game.story_progress.from_save(data)
	Game.quests_done = Game.story_progress.story_quests_done()
	Game.story_gear.from_save(PlayerProgress._dict(data.get("equipment")))
	Game.story_bag.from_save(PlayerProgress._dict(data.get("inventory")))
	Game.story_wardrobe.from_save(PlayerProgress._dict(data.get("cosmetics")))
	Game.story.from_save(PlayerProgress._dict(data.get("story")))
	var arena := PlayerProgress._dict(data.get("arena"))
	Game.arena_progress.from_save(arena)
	Game.reset_arena_kit()
	if arena.has("equipment"):
		Game.arena_gear.from_save(arena.equipment)
		Game.fill_arena_starters()
	if arena.has("inventory"):
		Game.arena_bag.from_save(arena.inventory)
	if arena.has("cosmetics"):
		Game.arena_wardrobe.from_save(arena.cosmetics)
	Game.gear_changed.emit()


# ---------------------------------------------------------------- the file
static func write_file(path: String, data: Dictionary) -> Error:
	var text := JSON.stringify(data, "\t", false)
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.flush()
	var err := file.get_error()
	file.close()
	if err == OK and FileAccess.get_file_as_string(tmp) != text:
		err = ERR_FILE_CORRUPT
	if err != OK:
		_remove(tmp)
		return err
	if _state(path) == "ok":  # a broken slot must not replace a good backup
		err = DirAccess.copy_absolute(path, path + ".bak")
	if err == OK:
		err = DirAccess.rename_absolute(tmp, path)
	# a failed save leaves no .tmp to outrank the backup; with no good slot it is the newest save there is
	if err != OK and _state(path) == "ok":
		_remove(tmp)
	return err


## {from, data}: from is "slot", "tmp" or "bak" for the file used, or "none", "broken" or "newer".
static func read_file(path: String) -> Dictionary:
	var any := false
	for from: String in ["slot", "tmp", "bak"]:
		var file := path if from == "slot" else "%s.%s" % [path, from]
		match _state(file):
			"ok": return {"from": from, "data": _parse(file)}
			"newer": return {"from": "newer", "data": {}}
			"broken": any = true
	return {"from": "broken" if any else "none", "data": {}}


static func _state(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "missing"
	var data := _parse(path)
	var version: Variant = data.get("schema_version")
	if not version is float or version < 1.0:
		return "broken"
	if version > SCHEMA:
		return "newer"
	return "ok" if _whole(data) else "broken"


## The story hero is there, and every other block that is there has the shape to_save() gives it:
## a damaged one must load the backup, not quietly come back empty.
static func _whole(data: Dictionary) -> bool:
	if not _hero_whole(data.get("hero")) or not _blocks_whole(data):
		return false
	if data.has("arena"):
		var arena: Variant = data.arena
		return arena is Dictionary and _hero_whole(arena.get("hero")) and _blocks_whole(arena)
	return true


static func _hero_whole(hero: Variant) -> bool:
	return hero is Dictionary and hero.get("exp") is float and hero.get("coins") is float \
			and hero.exp >= 0.0 and hero.coins >= 0.0


static func _blocks_whole(data: Dictionary) -> bool:
	for block: Array in [["quests", "completed", TYPE_ARRAY], ["dungeons", "cleared", TYPE_DICTIONARY],
			["equipment", "owned", TYPE_ARRAY], ["equipment", "equipped", TYPE_DICTIONARY], ["equipment", "parked", TYPE_DICTIONARY],
			["inventory", "items", TYPE_ARRAY], ["inventory", "quest_items", TYPE_DICTIONARY], ["inventory", "upgrades", TYPE_ARRAY],
			["story", "flags", TYPE_DICTIONARY], ["story", "active", TYPE_DICTIONARY],
			["cosmetics", "unlocked", TYPE_ARRAY], ["cosmetics", "worn", TYPE_DICTIONARY]]:
		if not data.has(block[0]):
			continue
		var value: Variant = data[block[0]]
		if not value is Dictionary or (value.has(block[1]) and typeof(value[block[1]]) != block[2]):
			return false
	return true


static func _parse(path: String) -> Dictionary:
	var json := JSON.new()  # JSON.parse_string would print an error for a broken file
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data


## Kept for a look later as .broken; an earlier one stays, the new one taking .broken2, .broken3...
static func _set_aside(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var aside := path + ".broken"
	var n := 1
	while FileAccess.file_exists(aside):
		n += 1
		aside = "%s.broken%d" % [path, n]
	DirAccess.rename_absolute(path, aside)


static func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
