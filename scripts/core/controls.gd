extends Node
## Registers the input map with PHYSICAL keys, so controls stay in the same place
## on any keyboard layout (e.g. Hebrew). An action already defined in
## Project Settings > Input Map is left alone, so you can rebind there.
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
	"free_cursor": [KEY_ALT],  # over the shoulder: hold to use the cursor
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
			return "MOUSE %d" % mouse.button_index
	return ""


## Releases every gameplay action (used on focus loss / pause so nothing stays "held").
func release_all() -> void:
	for action in KEYS:
		Input.action_release(action)
	for action in MOUSE:
		Input.action_release(action)
