extends Node
## The one save slot (autoload "SaveManager", D165): a JSON file with a schema_version, written by
## itself at level-ups, quests, dungeon clears, deaths and on quitting. Game says when (save_wanted).
##
## A save never leaves a half-written file behind: it goes to .tmp, is read back, the last good save
## is copied to .bak, and only then does .tmp take the slot's name. Loading takes the first of slot,
## .tmp and .bak that is whole; a broken slot is kept beside them as .broken.
##
## The file has the story hero at the top level and the combat arena's own level and coins under
## "arena", so nothing done in the arena reaches the story (D81).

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
	Game.save_wanted.connect(_queue)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and enabled:
		save_slot()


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
func save_and_quit() -> bool:
	if enabled and save_slot() != OK:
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
		"tmp", "bak":
			_set_aside(path)
			notice = "The last save was damaged. Loaded the backup"
	restore(found.data)
	return true


# ---------------------------------------------------------------- the game's state
func snapshot() -> Dictionary:
	var data := {"schema_version": SCHEMA}
	data.merge(Game.story_progress.to_save())
	data["equipment"] = Game.story_gear.to_save()
	data["arena"] = Game.arena_progress.to_save()
	return data


func restore(data: Dictionary) -> void:
	Game.story_progress.from_save(data)
	Game.quests_done = Game.story_progress.story_quests_done()
	Game.story_gear.from_save(PlayerProgress._dict(data.get("equipment")))
	Game.arena_progress.from_save(PlayerProgress._dict(data.get("arena")))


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
	if err != OK:
		return err
	if FileAccess.get_file_as_string(tmp) != text:
		return ERR_FILE_CORRUPT
	if _state(path) == "ok":  # a broken slot must not replace a good backup
		err = DirAccess.copy_absolute(path, path + ".bak")
		if err != OK:
			return err
	return DirAccess.rename_absolute(tmp, path)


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
	var hero: Variant = data.get("hero")
	return "ok" if hero is Dictionary and hero.get("exp") is float and hero.get("coins") is float else "broken"


static func _parse(path: String) -> Dictionary:
	var json := JSON.new()  # JSON.parse_string would print an error for a broken file
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data


static func _set_aside(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".broken")
