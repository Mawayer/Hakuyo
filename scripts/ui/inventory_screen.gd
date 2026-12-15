extends CanvasLayer
## Equipment screen (I): the weapon and shield slots and what the hero owns. Click an owned
## item to equip it, click a filled slot to take it off. The game is paused while it is open;
## I or Esc closes it. It shows the gear in use where the hero is (arena or story).

const Equipment := preload("res://scripts/core/equipment.gd")
const SLOTS := [[Equipment.WEAPON, "Weapon"], [Equipment.SHIELD, "Shield"]]

## slot -> its button
var slot_buttons := {}
## item id -> its button in the owned list, shown only once owned
var item_buttons := {}
var _nothing: Label


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("inventory_screen")
	_build()
	visible = false


func open() -> void:
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	# not over the pause screen, and not on the death screen
	if visible or get_tree().paused or hero == null or hero.state == Hero.State.DEAD:
		return
	visible = true
	get_tree().paused = true
	Controls.release_all()
	refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	Controls.release_all()
	# if the game was paused meanwhile (focus loss), it stays paused
	get_tree().paused = Game.is_pause_shown()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if visible:
			close()
		else:
			open()
	elif visible and event.is_action_pressed("pause"):
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible:
		refresh()  # a story grant can change the gear while the screen is open


func refresh() -> void:
	var gear := Game.gear()
	for row in SLOTS:
		var id: StringName = gear.item_in(row[0])
		var b: Button = slot_buttons[row[0]]
		b.text = "%s:  %s" % [row[1], "empty" if id == &"" else String(Equipment.NAMES[id])]
		b.tooltip_text = "" if id == &"" else "Click to take it off"
		b.disabled = id == &""
	var any := false
	for id: StringName in item_buttons:
		var b: Button = item_buttons[id]
		var on: bool = gear.item_in(Equipment.SLOT_OF[id]) == id
		b.visible = gear.owns(id)
		b.text = "%s  (equipped)" % Equipment.NAMES[id] if on else "%s  -  equip" % Equipment.NAMES[id]
		b.disabled = on
		any = any or b.visible
	_nothing.visible = not any


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.12, 0.08, 0.2, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.05, 0.12, 0.92)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(28)
	sb.border_color = Color(0.75, 0.65, 0.9, 0.45)
	sb.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_label("EQUIPMENT", 36, Color(1, 0.9, 0.95)))
	for row in SLOTS:
		var b := _button(func() -> void:
			Game.gear().unequip(row[0])
			refresh())
		box.add_child(b)
		slot_buttons[row[0]] = b
	box.add_child(HSeparator.new())
	box.add_child(_label("Owned", 24, Color(0.95, 0.92, 1.0)))
	_nothing = _label("Nothing yet", 22, Color(0.75, 0.7, 0.85))
	box.add_child(_nothing)
	for id: StringName in Equipment.NAMES:
		var b := _button(func() -> void:
			Game.equip_item(id)
			refresh())
		box.add_child(b)
		item_buttons[id] = b
	box.add_child(HSeparator.new())
	box.add_child(_label("I or Esc to close", 20, Color(0.75, 0.7, 0.85)))


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _button(cb: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 24)
	b.custom_minimum_size = Vector2(0, 52)
	b.pressed.connect(cb)
	return b
