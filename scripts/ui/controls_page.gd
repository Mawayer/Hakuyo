class_name ControlsPage
extends Control
## The settings' Controls page (D227): every action of Controls.PAGE with the key it is on. Click an action, then press
## a key or a mouse button. If the same class had something on that key, the two change places. Esc lets go of the
## action, then goes back. Controls keeps the keys.

signal closed

const PANEL := Rect2(180, 84, 1560, 912)
const COLUMN := 492.0
const ROW := Vector2(468, 58)
const FIRST := Vector2(222, 246)
const STEP := 66.0
const HINT := "Click an action, then press the key or mouse button you want for it."

var rows := {}  ## action -> its button
var waiting := &""  ## the action the next key goes to
var line := HINT
var _names := {}


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	for x in Controls.PAGE.size():
		for y in Controls.PAGE[x][1].size():
			var row: Array = Controls.PAGE[x][1][y]
			var action := StringName(row[0])
			_names[action] = row[1]
			var b := Button.new()
			b.position = FIRST + Vector2(x * COLUMN, y * STEP)
			b.size = ROW
			b.focus_mode = FOCUS_NONE
			b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			b.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
				b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			b.draw.connect(_draw_row.bind(b, action))
			b.pressed.connect(wait_for.bind(action))
			add_child(b)
			rows[action] = b
	var reset := HudKit.button("Reset all", 280.0)
	reset.position = Vector2(660, 912)
	reset.pressed.connect(func() -> void:
		Controls.reset_keys()
		_say(&"", "Every action is back on its first key."))
	add_child(reset)
	var back := HudKit.button("Back", 280.0)
	back.position = Vector2(980, 912)
	back.pressed.connect(close)
	add_child(back)


func open() -> void:
	visible = true
	_say(&"", HINT)


func close() -> void:
	waiting = &""
	visible = false
	closed.emit()


func wait_for(action: StringName) -> void:
	_say(action, "%s: press a key or a mouse button. Esc keeps the one it has." % _names[action])


## In _input, before anything else can take the key.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo() \
			or not (event is InputEventKey or event is InputEventMouseButton):
		return
	if event.is_action_pressed("pause"):
		if waiting == &"":
			close()
		else:
			_say(&"", HINT)
		get_viewport().set_input_as_handled()
		return
	if waiting == &"":
		return
	var mouse := event as InputEventMouseButton
	if mouse and mouse.button_index == MOUSE_BUTTON_LEFT:
		# the left button chooses: it is meant for the action only on the action's own row
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * mouse.position
		if not Rect2(rows[waiting].position, ROW).has_point(at):
			_say(&"", HINT)
			return
	get_viewport().set_input_as_handled()
	take(event)


## The waiting action gets this key.
func take(event: InputEvent) -> void:
	var no := Controls.refusal(event)
	if no != "":
		_say(waiting, no + " Press another.")
		return
	var action := waiting
	var moved := Controls.rebind(action, event)
	var said := "%s is on %s." % [_names[action], _key(action)]
	if not moved.is_empty():
		said += " %s went to %s." % [" and ".join(moved.map(func(a: StringName) -> String: return _names[a])), _key(moved[0])]
	_say(&"", said)


func _say(action: StringName, what: String) -> void:
	waiting = action
	line = what
	queue_redraw()
	for b: Button in rows.values():
		b.queue_redraw()


static func _key(action: StringName) -> String:
	return HudKit.key_caption(Controls.key_label(action))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(HudKit.DARK, 0.6))
	HudKit.frame(self, &"panel", PANEL, 26.0)
	HudKit.text(self, "Controls", Vector2(PANEL.get_center().x, 130), 44, HudKit.PAPER, 1, true)
	HudKit.text(self, line, Vector2(PANEL.get_center().x, 176), 23, HudKit.GOLD if waiting != &"" else HudKit.MUTED, 1)
	for x in Controls.PAGE.size():
		HudKit.text(self, Controls.PAGE[x][0], Vector2(FIRST.x + x * COLUMN + 12, 222), 24, HudKit.GOLD, 0, true)
	HudKit.text(self, "Esc, H and the F keys stay as they are. The scroll of the wheel always zooms.", Vector2(PANEL.get_center().x, 864), 20, HudKit.MUTED, 1)


func _draw_row(b: Button, action: StringName) -> void:
	var mine := waiting == action
	var r := Rect2(Vector2.ZERO, b.size)
	b.draw_rect(r, Color(HudKit.GOLD, 0.22) if mine else Color(HudKit.GOLD, 0.12) if b.is_hovered() else Color(HudKit.DARK, 0.45))
	if mine or b.is_hovered():
		b.draw_rect(r.grow(-1), HudKit.GOLD, false, 2.0)
	HudKit.text(b, _names[action], Vector2(14, r.get_center().y), 23, HudKit.PAPER, 0, false, 0, 310.0)
	var key := "..." if mine else Controls.key_label(action)
	HudKit.keycap(b, Vector2(b.size.x - 14 - minf(HudKit.keycap_width(key, 20), 130.0) * 0.5, r.get_center().y), key, HudKit.GOLD, 20, 130.0)
