extends Node
## Registers the input map with PHYSICAL keys, so controls stay in the same place
## on any keyboard layout (e.g. Hebrew). An action already defined in
## Project Settings > Input Map is left alone, so you can rebind there.

const KEYS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"dash": [KEY_SPACE],
	"crescent": [KEY_Q],
	"counter": [KEY_E],
	"skill_r": [KEY_R],  # Swordsman Spin Sweep (class arena only)
	"class_skill": [KEY_C],  # Duelist Leaping Slash, Guardian Shield Bash
	"pause": [KEY_ESCAPE],
	"restart": [KEY_ENTER, KEY_KP_ENTER, KEY_F5],
	"camera_toggle": [KEY_V],  # isometric / over the shoulder
	"free_cursor": [KEY_ALT],  # over the shoulder: hold to use the cursor
	"zoom_in": [KEY_EQUAL, KEY_KP_ADD],
	"zoom_out": [KEY_MINUS, KEY_KP_SUBTRACT],
}

const MOUSE := {
	"attack": MOUSE_BUTTON_LEFT,
	"block": MOUSE_BUTTON_RIGHT,
}


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for code in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = code
			InputMap.action_add_event(action, ev)
	for action in MOUSE:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE[action]
		InputMap.action_add_event(action, mb)


## Releases every gameplay action (used on focus loss / pause so nothing stays "held").
func release_all() -> void:
	for action in KEYS:
		Input.action_release(action)
	for action in MOUSE:
		Input.action_release(action)
