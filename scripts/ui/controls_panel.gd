extends CanvasLayer
## Controls list (H): every key, grouped, in one panel that toggles on and off. It starts
## closed; the one-line hint along the bottom only has the basics and points here.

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


## [title, [[keys, what], ...]]
static func groups() -> Array:
	var move: Array = [["WASD / Arrows", "Move"], ["WASD", "Faces too: basic attacks go where you face"],
			["Mouse", "Skills turn you to the cursor as you cast"], ["F10", "Aim: hybrid / WASD only / mouse"],
			["Evade", "Space (Wanderer) / Wheel click (Guardian) / RMB (Duelist)"], ["Wheel", "Scroll: zoom"],
			["V", "Camera: isometric / over the shoulder"],
			["Mouse (V)", "Turns the view; WASD and attacks follow it"],
			["Alt (hold)", "Over the shoulder: free the cursor"],
			["C (hold)", "Over the shoulder, F3 open: turn the view (or side button)"]]
	var combat: Array = [["1 / 2 / 3", "Wanderer / Guardian / Duelist · close T first"],
			["Skill bar", "Guardian and Duelist: icons and cooldowns; Quickening is not built yet"],
			["Combo prompt", "The next skill of a chain pops up · F3: by the hero / over the bar / off"],
			["LMB", "Area hit · Fist Combo / Thrust / Blade Combo"],
			["Wanderer  Space", "Roll: one charge, %.1f s" % Hero.FLOW_DEFAULTS.fists_roll_cd],
			["Guardian", "Guardian's Pike and Kite Shield"],
			["Guardian  RMB", "Guard: hold; planted, the shield follows the mouse"],
			["Guardian  Wheel", "Step Back: click the wheel (%.0f s CD)" % Hero.FLOW_DEFAULTS.backstep_cd],
			["Guardian  Space", "Shield Bash: shield, then pike; first attack within %.0f s of a block (%.0f s CD)" % [Hero.FLOW_DEFAULTS.bash_window, Hero.FLOW_DEFAULTS.bash_cd]],
			["Guardian  Q", "Shieldquake: jump slam; fast right after Thrust 3, E or Shield Bash, else slow"],
			["Guardian  E", "Breakthrough: charge, then 3 thrusts on the enemy"],
			["Guardian  R", "Guardian's Roar: 6 m AoE + 6 s taunt (8 s CD, 4 s right after E or a full combo)"],
			["Duelist", "Twin Blades"],
			["Duelist  RMB", "Roll: two charges, one back every %.1f s" % Hero.FLOW_DEFAULTS.sword_roll_cd],
			["Duelist  Space", "Leaping Slash: jump on the spot, slash in the air, hit on landing; untouchable (%.0f s CD)" % Hero.FLOW_DEFAULTS.leap_cd],
			["Duelist  Q", "Crystal Flurry: last hit always crits; fast right after Hit 3 or E (%.0f s CD, half after a combo)" % Hero.FLOW_DEFAULTS.cross_cd],
			["Duelist  E", "Passing Cut"],
			["Duelist  R", "Blade Spiral: 4 hits all round (MP)"]]
	var game: Array = [["Esc", "Pause / resume"], ["F4", "Quality Low / Medium"], ["F11", "Fullscreen"],
			["F12", "Screenshot"], ["Enter / F5", "Restart (after death)"]]
	var extra: Array = [["F3", "Stats panel: view and edit your stats"], ["H", "This list"], ["T", "Monster spawner"],
			["B", "Boss 1: The Bell Warden (2,700 HP preset, close T first)"],
			["N", "Shiori: toggle AI follower healer (combinable with B)"],
			["F1", "Movement Lab"], ["F2", "Hitboxes"], ["F6", "Reload tuning"], ["F7", "Monsters passive"],
			["F8", "God mode"], ["F9", "Respawn monsters"], ["[  ]", "Move speed - / +"]]
	return [["MOVEMENT", move], ["COMBAT", combat], ["GAME", game], ["DEBUG / ARENA", extra]]


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# centred along the bottom, growing up and to both sides with its content
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -176.0  # above the skill bar and its MP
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
		# GAME goes under MOVEMENT: four columns side by side are wider than the screen
		var col: VBoxContainer = cols.get_child(0) if g[0] == "GAME" else VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 3)
		if g[0] == "GAME": col.add_child(_label("", 6, Color.WHITE))
		col.add_child(_label(g[0], 15, Color(1, 0.85, 0.55)))
		for row: Array in g[1]:
			var h := HBoxContainer.new()
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var k := _label(row[0], 14, Color(1, 1, 0.8))
			k.custom_minimum_size = Vector2(112, 0)
			h.add_child(k)
			h.add_child(_label(row[1], 14, Color(0.93, 0.93, 1.0)))
			col.add_child(h)
		if col.get_parent() == null: cols.add_child(col)


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l
