extends CanvasLayer
## Controls list (H): every key, grouped, in one panel that toggles on and off. It starts
## closed; the key hints in the bottom corners only have the basics and point here.

var _panel: PanelContainer


func _ready() -> void:
	layer = 22
	add_to_group("controls_panel")
	_build()
	visible = false


func toggle() -> void:
	visible = not visible
	if visible:
		Game.close_modals()
		_panel.free()  # the keys may have moved since
		_build()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_H:
		toggle()
		get_viewport().set_input_as_handled()


## [title, [[keys, what], ...]]; a StringName is an action, shown as the key it is on.
static func groups() -> Array:
	var move: Array = [["WASD / Arrows", "Move"], ["WASD", "Faces too: basic attacks go where you face"],
			["Mouse", "Skills turn you to the cursor as you cast"], ["F10", "Aim: hybrid / WASD only / mouse"],
			["Evade", "%s (Wanderer, Duelist) / %s (Guardian)" % [_k(&"roll"), _k(&"step_back")]], ["Wheel", "Scroll: zoom"],
			["In a fight", "You watch the pointer as you walk (Settings: on / off)"],
			[&"camera_toggle", "Camera: isometric / over the shoulder"],
			["Mouse (V)", "Turns the view; WASD and attacks follow it"],
			[&"free_look", "Hold: look around yourself with the mouse"],
			[&"camera_turn", "Hold, over the shoulder with F3 open: turn the view (or side button)"]]
	var combat: Array = [["1 / 2 / 3", "Wanderer / Guardian / Duelist · close T first"],
			["Skill bar", "Grey: cooling down or can't be used now · gold: the combo's next skill, with the time left"],
			[&"speed_burst", "Quickening (Guardian, Duelist): attacks and skills 30% faster for 30 s (60 s CD); evades and blocks keep their timing"],
			[&"combo", "Combo: casts the skill lit up on the skill bar (F3: hint on / off)"],
			[&"attack", "Area hit · Fist Combo / Thrust / Blade Combo"],
			["Wanderer  %s" % _k(&"dash"), "Roll: one charge, %.1f s" % Hero.FLOW_DEFAULTS.fists_roll_cd],
			["Guardian", "Guardian's Pike and Kite Shield"],
			["Guardian  %s" % _k(&"block"), "Guard: hold; planted, the shield follows the mouse"],
			["Guardian  %s" % _k(&"step_back"), "Step Back (%.0f s CD)" % Hero.FLOW_DEFAULTS.backstep_cd],
			["Guardian  %s" % _k(&"shield_bash"), "Shield Bash: shield, then pike; first attack within %.0f s of a block (%.0f s CD)" % [Hero.FLOW_DEFAULTS.bash_window, Hero.FLOW_DEFAULTS.bash_cd]],
			["Guardian  %s" % _k(&"crescent"), "Shieldquake: jump slam; fast right after Thrust 3, Breakthrough or Shield Bash, else slow"],
			["Guardian  %s" % _k(&"counter"), "Breakthrough: charge, then 3 thrusts on the enemy"],
			["Guardian  %s" % _k(&"skill_r"), "Guardian's Roar: every enemy within 6 m turns on you for 6 s (8 s CD, 4 s right after Breakthrough, Shield Bash or a full combo)"],
			["Duelist", "Twin Blades"],
			["Duelist  %s" % _k(&"roll"), "Dash: untouchable for %.1f s; two charges, one back every %.1f s" % [Hero.FLOW_DEFAULTS.sword_roll_time, Hero.FLOW_DEFAULTS.sword_roll_cd]],
			["Duelist  %s" % _k(&"leaping_slash"), "Leaping Slash: jump on the spot, slash in the air, hit on landing; untouchable (%.0f s CD)" % Hero.FLOW_DEFAULTS.leap_cd],
			["Duelist  %s" % _k(&"crescent"), "Crystal Flurry: last hit always crits; fast right after Hit 3 or Passing Cut (%.0f s CD, half after a combo)" % Hero.FLOW_DEFAULTS.cross_cd],
			["Duelist  %s" % _k(&"counter"), "Passing Cut: marks the nearest enemy for %.0f s; hits on it ignore 10%% of its defense, 5%% on bosses" % Hero.FLOW_DEFAULTS.mark_time],
			["Duelist  %s" % _k(&"skill_r"), "Blade Spiral: 4 hits all round; half the cooldown right after Hit 3 or Passing Cut"]]
	var game: Array = [[&"inventory", "Inventory: your bag, gear and looks"], [&"use_potion", "Potion: the smallest that heals you fully, or the one you pinned; half at once, half over %d s (%d s CD)" % [DataDB.table(&"items").potion_slow_seconds, DataDB.table(&"items").potion_cooldown]],
			[&"skill_window", "Skills: every skill of your class and its key"], [&"quest_log", "Quests"], [&"world_map", "The island's map; click a burning lantern to go there"],
			["Esc", "Pause: settings, your own keys, and the free cursor"], ["F4", "Quality Low / Medium"], ["F11", "Fullscreen"],
			["F12", "Screenshot"], ["Enter / F5", "Restart (after death)"]]
	var extra: Array = [["F3", "Stats panel: view and edit your stats"], ["H", "This list"], ["T", "Monster spawner"],
			["B", "Boss 1: The Bell Warden (2,700 HP preset, close T first)"],
			["N", "Shiori: toggle AI follower healer (combinable with B)"],
			["F1", "Movement Lab"], ["F2", "Hitboxes"], ["F6", "Reload tuning"], ["F7", "Monsters passive"],
			["F8", "God mode"], ["F9", "Respawn monsters"], ["[  ]", "Move speed - / +"]]
	return [["MOVEMENT", move], ["COMBAT", combat], ["GAME", game], ["DEBUG / ARENA", extra]]


static func _k(action: StringName) -> String:
	return HudKit.key_caption(Controls.key_label(action))


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# centred along the bottom, growing up and to both sides with its content
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -188.0  # above the skill bar
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_panel.add_theme_stylebox_override("panel", HudKit.panel_box(32.0))
	# a calm ground for this much small text, over the stretched leather
	_panel.draw.connect(func() -> void: _panel.draw_rect(Rect2(Vector2.ZERO, _panel.size).grow(-26.0), Color("1f1a22e6")))
	add_child(_panel)
	var outer := VBoxContainer.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(outer)
	outer.add_child(_label("Controls   ·   H closes", 24, HudKit.PAPER, true))
	var cols := HBoxContainer.new()
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_theme_constant_override("separation", 28)
	outer.add_child(cols)
	var wide := [345.0, 610.0, 345.0, 330.0]
	for g: Array in groups():
		var text_width: float = wide.pop_front()
		# GAME goes under MOVEMENT: four columns side by side are wider than the screen
		var col: VBoxContainer = cols.get_child(0) if g[0] == "GAME" else VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 1)
		if g[0] == "GAME": col.add_child(_label("", 6, Color.WHITE))
		col.add_child(_label(String(g[0]).capitalize(), 18, HudKit.GOLD, true))
		for row: Array in g[1]:
			var h := HBoxContainer.new()
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var k := _label(_k(row[0]) if row[0] is StringName else row[0], 16, HudKit.PAPER, true)
			k.custom_minimum_size = Vector2(140, 0)
			k.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			h.add_child(k)
			var what := _label(row[1], 16, HudKit.MUTED)
			what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			what.custom_minimum_size = Vector2(text_width, 0)
			h.add_child(what)
			col.add_child(h)
		if col.get_parent() == null: cols.add_child(col)


func _label(text: String, size: int, col: Color, heavy := false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", HudKit.bold if heavy else HudKit.body)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l
