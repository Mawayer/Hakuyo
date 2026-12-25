extends Node
## The game's shared state (autoload "G"): who is where, the settings, what is remembered between days.

signal banner(title: String, line: String, colour: Color)

const SAVE := "user://sunshower.json"
const SETTINGS := "user://settings.json"

var world: World
var fx: Fx
var hero: Hero
var cam: Cam
var hud: Hud
var game: Game
var args := {}
var automated := false
var sharp_now := 1.0
var settings := {"mouse": 1.0, "flip_y": false, "fov": 60.0, "shake": 1.0, "sound": 0.9, "music": 0.7, "full": false, "sharp": 1.0, "auto": true, "storm": "usual"}
var saved := {"storm": 1, "awake": [], "taught": false, "best": {}}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	for k: String in ["shots", "check", "film", "bench"]:
		automated = automated or args.has(k)
	if not automated:
		for pair: Array in [[SETTINGS, settings], [SAVE, saved]]:
			var s: Variant = read(pair[0])
			if s is Dictionary:
				for k: String in s:
					if pair[1].has(k) and (typeof(s[k]) == typeof(pair[1][k]) or s[k] is float):
						pair[1][k] = s[k]
	else:
		saved.taught = true
		settings.sound = 0.8 if args.has("film") else 0.0
		settings.music = 0.5 if args.has("film") else 0.0
	var map := {"ahead": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "jump": [KEY_SPACE], "dash": [KEY_SHIFT], "q": [KEY_Q], "e": [KEY_E], "r": [KEY_R], "lock": [KEY_TAB], "menu": [KEY_ESCAPE], "go": [KEY_ENTER, KEY_F], "guard": [KEY_F, KEY_CTRL], "skip": [KEY_ENTER]}
	for id: String in map:
		InputMap.add_action(id)
		for k: Key in map[id]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(id, e)
	for pair: Array in [["strike", MOUSE_BUTTON_LEFT], ["guard", MOUSE_BUTTON_RIGHT], ["lock", MOUSE_BUTTON_MIDDLE]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
		var e := InputEventMouseButton.new()
		e.button_index = pair[1]
		InputMap.action_add_event(pair[0], e)


func read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## Written beside the old file first, so a crash never leaves half a file.
func write(path: String, what: Variant) -> void:
	if automated:
		return
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(what))
	f.close()
	DirAccess.rename_absolute(path + ".new", path)


func keep_settings() -> void:
	write(SETTINGS, settings)
	apply()


func apply() -> void:
	if automated:
		return
	var w := get_window()
	if (w.mode == Window.MODE_FULLSCREEN) != settings.full:
		w.mode = Window.MODE_FULLSCREEN if settings.full else Window.MODE_WINDOWED
	get_viewport().scaling_3d_scale = minf(settings.sharp, sharp_now if settings.auto else 1.0)


## Called now and then with the frame rate: trades sharpness for speed, slowly, and only when asked to.
func watch(fps: float) -> void:
	if automated or not settings.auto:
		return
	var was := sharp_now
	if fps < 43.0:
		sharp_now = maxf(sharp_now - 0.1, 0.6)
	elif fps > 57.0:
		sharp_now = minf(sharp_now + 0.1, 1.0)
	if was != sharp_now:
		get_viewport().scaling_3d_scale = minf(settings.sharp, sharp_now)
