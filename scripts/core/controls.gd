extends Node
## Registers the input map with PHYSICAL keys, so controls stay in the same place
## on any keyboard layout (e.g. Hebrew). An action already defined in
## Project Settings > Input Map is left alone.
## The player moves actions to other keys on the settings' Controls page (rebind), kept in user://settings.cfg.
##
## Each class has its own evade and class attack actions (Hero.evade_action), so two classes can share
## a button and each stays rebindable by itself. Space is the combo button for all of them: it casts
## the skill the bar lights up (Hero.chain_skill). E is free, kept for a skill to come (D207).

const KEYS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"combo": [KEY_SPACE],  # the skill the combo hint shows
	"crescent": [KEY_Q],
	"counter": [KEY_C],  # Breakthrough / Passing Cut
	"skill_r": [KEY_R],  # Swordsman Spin Sweep (class arena only)
	"shield_bash": [KEY_X],  # Guardian
	"speed_burst": [KEY_SHIFT],  # Quickening: faster attacks (D122)
	"use_potion": [KEY_G],
	"skill_window": [KEY_K],
	"inventory": [KEY_I],
	"interact": [KEY_F],  # talk, light, take, read
	"quest_log": [KEY_J],
	"world_map": [KEY_M],
	"pause": [KEY_ESCAPE],
	"restart": [KEY_ENTER, KEY_KP_ENTER, KEY_F5],
	"camera_toggle": [KEY_V],  # isometric / over the shoulder
	"free_look": [KEY_ALT],  # hold: the mouse turns the camera round the hero, and nothing else
	"camera_turn": [KEY_Z],  # over the shoulder with a panel (F3) open: hold to turn the view
	"zoom_in": [KEY_EQUAL, KEY_KP_ADD],
	"zoom_out": [KEY_MINUS, KEY_KP_SUBTRACT],
}

const MOUSE := {
	"attack": MOUSE_BUTTON_LEFT,
	"block": MOUSE_BUTTON_RIGHT,  # Guardian
	"dash": MOUSE_BUTTON_RIGHT,  # Wanderer roll
	"roll": MOUSE_BUTTON_RIGHT,  # Duelist
	"step_back": MOUSE_BUTTON_MIDDLE,  # Guardian; the wheel's scroll still zooms
	"leaping_slash": MOUSE_BUTTON_MIDDLE,  # Duelist
	"camera_turn": MOUSE_BUTTON_XBUTTON1,  # the side button does the same as the key
}

## What the Controls page shows, column by column.
const PAGE := [
	["Move and look", [["move_up", "Forward"], ["move_down", "Back"], ["move_left", "Left"], ["move_right", "Right"],
			["camera_toggle", "Change camera"], ["free_look", "Look around (hold)"], ["camera_turn", "Turn the view, panel open"],
			["zoom_in", "Zoom in"], ["zoom_out", "Zoom out"]]],
	["Fight", [["attack", "Basic attack"], ["combo", "Combo button"], ["crescent", "Shieldquake / Crystal Flurry"],
			["counter", "Breakthrough / Passing Cut"], ["skill_r", "Guardian's Roar / Blade Spiral"], ["speed_burst", "Quickening"],
			["block", "Guard"], ["step_back", "Step Back"], ["shield_bash", "Shield Bash"]]],
	["More", [["roll", "Dash (Duelist)"], ["leaping_slash", "Leaping Slash"], ["dash", "Roll (Wanderer)"], ["use_potion", "Drink a potion"],
			["interact", "Talk and use"], ["inventory", "Inventory"], ["skill_window", "Skills"], ["quest_log", "Quests"], ["world_map", "Map"]]],
]
## The one class that uses an action. Two classes may share a key; two actions of one class may not.
const OWNER := {"block": 2, "step_back": 2, "shield_bash": 2, "roll": 3, "leaping_slash": 3, "dash": 1}
## Never given to an action: the game reads these itself (pause, this list, the F keys).
const FIXED := [KEY_ESCAPE, KEY_H, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12]
const SETTINGS := "user://settings.cfg"


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var project_actions := InputMap.get_actions()
	for action in KEYS:
		if project_actions.has(StringName(action)):
			continue
		InputMap.add_action(action, 0.2)
		for code in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = code
			InputMap.action_add_event(action, ev)
	for action in MOUSE:
		if project_actions.has(StringName(action)):
			continue
		if not InputMap.has_action(action):  # one may have a key too
			InputMap.add_action(action)
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE[action]
		InputMap.action_add_event(action, mb)


## What the keycap of an action reads, from its first binding: "Q", "SPACE", "LMB".
static func key_label(action: StringName) -> String:
	if not InputMap.has_action(action):
		return ""
	for ev in InputMap.action_get_events(action):
		var key := ev as InputEventKey
		if key:
			var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
			return OS.get_keycode_string(code).to_upper()
		var mouse := ev as InputEventMouseButton
		if mouse:
			match mouse.button_index:
				MOUSE_BUTTON_LEFT: return "LMB"
				MOUSE_BUTTON_RIGHT: return "RMB"
				MOUSE_BUTTON_MIDDLE: return "MMB"
				MOUSE_BUTTON_XBUTTON1: return "SIDE 1"
				MOUSE_BUTTON_XBUTTON2: return "SIDE 2"
			return "MOUSE %d" % mouse.button_index
	return ""


# ---------------------------------------------------------------- the player's own keys
static func rebindable() -> Array[StringName]:
	var out: Array[StringName] = []
	for column: Array in PAGE:
		for row: Array in column[1]:
			out.append(StringName(row[0]))
	return out


## Why this key or button can't be given to an action, or "".
static func refusal(ev: InputEvent) -> String:
	var key := ev as InputEventKey
	if key:
		return "That key stays as it is." if _code(key) in FIXED or _code(key) == KEY_NONE else ""
	var mouse := ev as InputEventMouseButton
	if mouse == null:
		return "Use a key or a mouse button."
	return "The wheel's scroll stays the zoom." if mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN,
			MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT] else ""


## Puts `action` on this key. What the same class had there takes the key `action` leaves, so nothing is ever left
## without one. Returns the actions that moved that way.
func rebind(action: StringName, ev: InputEvent) -> Array[StringName]:
	var moved: Array[StringName] = []
	var from := bind_code(action)
	var to := _write(ev)
	if from == to or refusal(ev) != "":
		return moved
	var turn: Array[StringName] = [action]
	while not turn.is_empty():
		var one: StringName = turn.pop_front()
		var there := to if bind_code(one) == from else from
		for other in rebindable():
			if other == one or other == action or other in moved or not _clash(one, other):
				continue
			if bind_code(other) == there:
				moved.append(other)
				turn.append(other)
			else:
				_drop(other, there)  # its second key, which it can do without
		_drop(one, there)
		var events := InputMap.action_get_events(one)
		InputMap.action_erase_events(one)
		InputMap.action_add_event(one, _read(there))
		for i in range(1, events.size()):
			InputMap.action_add_event(one, events[i])
	_save()
	return moved


## Every action back on its first keys.
func reset_keys() -> void:
	for action in rebindable():
		InputMap.action_erase_events(action)
		for code in defaults(action):
			InputMap.action_add_event(action, _read(code))
	_save()


## Whether an action the player can move is on this key now: then it is his, and not an arena shortcut's.
static func is_taken(code: int) -> bool:
	return rebindable().any(func(a: StringName) -> bool: return codes(a).has("k%d" % code))


## The first key of an action, as it is saved: "k81" or, for a mouse button, "m1".
static func bind_code(action: StringName) -> String:
	var all := codes(action)
	return all[0] if not all.is_empty() else ""


static func codes(action: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	for ev in InputMap.action_get_events(action):
		out.append(_write(ev))
	return out


static func defaults(action: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	for code: int in KEYS.get(String(action), []):
		out.append("k%d" % code)
	if MOUSE.has(String(action)):
		out.append("m%d" % MOUSE[String(action)])
	return out


static func _clash(a: StringName, b: StringName) -> bool:
	return not OWNER.has(String(a)) or not OWNER.has(String(b)) or OWNER[String(a)] == OWNER[String(b)]


static func _drop(action: StringName, code: String) -> void:
	for ev in InputMap.action_get_events(action):
		if _write(ev) == code:
			InputMap.action_erase_event(action, ev)


static func _code(key: InputEventKey) -> int:
	return key.physical_keycode if key.physical_keycode != 0 else key.keycode


static func _write(ev: InputEvent) -> String:
	return "k%d" % _code(ev) if ev is InputEventKey else "m%d" % (ev as InputEventMouseButton).button_index


static func _read(code: String) -> InputEvent:
	if code.begins_with("m"):
		var mouse := InputEventMouseButton.new()
		mouse.button_index = int(code.substr(1)) as MouseButton
		return mouse
	var key := InputEventKey.new()
	key.physical_keycode = int(code.substr(1)) as Key
	return key


## Only what differs from the first keys is kept, so a later version's new keys still reach the player.
func _save() -> void:
	if Game.automated:
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	if cfg.has_section("controls"):
		cfg.erase_section("controls")
	for action in rebindable():
		if codes(action) != defaults(action):
			cfg.set_value("controls", action, codes(action))
	cfg.save(SETTINGS)


## The saved keys; Game calls it as it starts, except in automated runs.
func load_saved(cfg: ConfigFile) -> void:
	for action in rebindable():
		var saved := PackedStringArray(Array(cfg.get_value("controls", action, [])))
		if saved.is_empty():
			continue
		InputMap.action_erase_events(action)
		for code in saved:
			InputMap.action_add_event(action, _read(code))


## Releases every gameplay action (used on focus loss / pause so nothing stays "held").
func release_all() -> void:
	for action in KEYS:
		Input.action_release(action)
	for action in MOUSE:
		Input.action_release(action)
