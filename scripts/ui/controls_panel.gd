extends CanvasLayer
## Controls list (H): every key, grouped, in one panel that toggles on and off. It starts
## closed; the one-line hint along the bottom only has the basics and points here.
## What shows depends on the mode: the Crossing trial and the --classic arena differ.

var _panel: PanelContainer


func _ready() -> void:
	layer = 22
	add_to_group("controls_panel")
	_build()
	visible = false


func toggle() -> void:
	visible = not visible


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_H:
		toggle()
		get_viewport().set_input_as_handled()


## [title, [[keys, what], ...]] for this mode.
static func groups() -> Array:
	var trial: bool = Game.crossing
	var move: Array = [["WASD / Arrows", "Move"], ["WASD", "Faces too: basic attacks go where you face"], ["Mouse", "Skills turn you to the cursor as you cast"], ["F10", "Aim: hybrid / WASD only / mouse"], ["Space", "Roll"]]
	var combat: Array = [[("LMB (hold)" if trial else "LMB"), "3-hit sword or fist combo, nearest frontal enemy"],
			["RMB (hold)", "Block (needs the shield equipped)"]]
	var game: Array = [["Esc", "Pause / resume"], ["F4", "Quality Low / Medium"], ["F11", "Fullscreen"], ["F12", "Screenshot"]]
	var extra: Array = [["F3", "Stats panel: view and edit your stats"], ["H", "This list"]]
	var title := "STATS"
	combat.append(["I", "Equipment: sword, shield (the only gear switch)"])
	combat.append(["E", "Jump Counter · block a hit, then slam nearby foes"])
	combat.append(["Q", "Crescent · a ranged wave (sword, MP)" if trial else "Spin Sweep · all targets around you (sword, MP)"])
	if trial:
		game.append(["R", "Restart"])
		game.append(["M", "Mute sound"])
	else:
		move.append(["Wheel", "Zoom"])
		game.append(["Enter / F5", "Restart (after death)"])
		title = "DEBUG / ARENA"
		extra.append(["T", "Monster spawner"])
		extra.append(["F1", "Movement Lab"])
		extra.append(["F2", "Hitboxes"])
		extra.append(["F6", "Reload tuning"])
		extra.append(["F7", "Monsters passive"])
		extra.append(["F8", "God mode"])
		extra.append(["F9", "Respawn monsters"])
		extra.append(["[  ]", "Move speed - / +"])
	if Game.class_mode():
		move[4] = ["Space", "Roll (Wanderer) / Step Back (Guardian) / Dash (Duelist)"]
		combat = [["1 / 2 / 3", "Wanderer / Guardian / Duelist · close T first"],
			["LMB", "Area hit · Fist Combo / Thrust / Blade Combo"],
			["Wanderer", "Roll: one charge, %.1f s" % Hero.FLOW_DEFAULTS.fists_roll_cd],
			["Guardian", "Guardian's Pike and Kite Shield"],
			["Guardian  RMB", "Guard: hold; planted, the shield follows the mouse"],
			["Guardian  Q", "Shieldquake: jump slam, faster after a combo or block"],
			["Guardian  E", "Breakthrough: charge, then 3 thrusts on the enemy"],
			["Duelist", "Twin Blades"],
			["Duelist  Space", "Dash: two charges, one back every %.2f s" % Hero.FLOW_DEFAULTS.sword_roll_cd],
			["Duelist  Q / E / R", "Twin Cross (a combo: faster, half CD) / Passing Cut / Blade Spiral (MP)"]]
	return [["MOVEMENT", move], ["COMBAT", combat], ["GAME", game], [title, extra]]


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# centred along the bottom, growing up and to both sides with its content
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -90.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.05, 0.12, 0.9)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	sb.border_color = Color(0.75, 0.65, 0.9, 0.5)
	sb.set_border_width_all(1)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var outer := VBoxContainer.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(outer)
	outer.add_child(_label("CONTROLS   (H closes)", 18, Color(1, 0.9, 0.95)))
	var cols := HBoxContainer.new()
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_theme_constant_override("separation", 28)
	outer.add_child(cols)
	for g: Array in groups():
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 3)
		col.add_child(_label(g[0], 15, Color(1, 0.85, 0.55)))
		for row: Array in g[1]:
			var h := HBoxContainer.new()
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var k := _label(row[0], 14, Color(1, 1, 0.8))
			k.custom_minimum_size = Vector2(112, 0)
			h.add_child(k)
			h.add_child(_label(row[1], 14, Color(0.93, 0.93, 1.0)))
			col.add_child(h)
		cols.add_child(col)


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l
