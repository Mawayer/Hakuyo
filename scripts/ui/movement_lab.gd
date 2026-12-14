extends CanvasLayer
## Movement Lab (F1): tune the hero's movement and combat live while running around.
## Two tabs: Movement (speed, jog, dash) and Combat (attack set, combo clips, attack
## speed, combat stance, block and combat idle clips).
## Sliders and pickers write straight into Game.tuning, so every change is felt at
## once. While the lab is open the monster is passive; clicks on the panel belong to it,
## clicks elsewhere attack / block as usual. WASD and Space still move and dash the hero.
##   Save         writes the values into config/tuning.tres (the new defaults)
##   Copy values  puts a short text block on the clipboard, to paste in chat
##   Reset        back to the values the game started with

const SLIDERS := [
	# [property, label, min, max, step, format]
	["move_speed", "Move speed (m/s)", 1.5, 6.0, 0.05, "%.2f"],
	["acceleration", "Acceleration", 6.0, 80.0, 1.0, "%.0f"],
	["deceleration", "Deceleration", 6.0, 100.0, 1.0, "%.0f"],
	["turn_speed_deg", "Turn speed (deg/s)", 180.0, 1440.0, 10.0, "%.0f"],
	["jog_blend", "Jog blend (0 walk - 1 run)", 0.0, 1.0, 0.01, "%.2f"],
	["loco_anim_rate", "Leg animation rate", 0.5, 2.0, 0.01, "%.2f"],
	["dash_distance", "Dash distance (m)", 1.0, 5.0, 0.05, "%.2f"],
	["dash_duration", "Dash time (s)", 0.1, 0.5, 0.01, "%.2f"],
	["dash_recovery", "Dash recovery (s)", 0.0, 0.3, 0.01, "%.2f"],
	["dash_cooldown", "Dash cooldown (s)", 0.0, 1.5, 0.01, "%.2f"],
]
const PICKERS := [
	# [property, label, prefix filter or fixed list]
	["hero_idle_clip", "Idle (calm, sword on the back)", "idle"],
	["hero_run_clip", "Run clip (the jog mixes walk + this)", ["run", "run2", "run3"]],
	["hero_dash_clip", "Dash clip", ["dash_a", "dash_b", "roll"]],
]
const COMBAT_SLIDERS := [
	["attack_speed_sword", "Sword attack speed", 0.5, 2.0, 0.01, "%.2f"],
	["attack_speed_unarmed", "Punch speed", 0.5, 1.6, 0.01, "%.2f"],
	["combat_stance_time", "Combat stance (s)", 1.0, 10.0, 0.1, "%.1f"],
]
## "sword_combo:N" = entry N of the sword combo (the sw_* clip entries in assets.cfg).
## Clip-entry pickers list logical entries ("@sw_"), the others raw clips in hero.glb.
const COMBAT_PICKERS := [
	["attack_set", "Attack set", ["sword", "unarmed"]],
	["sword_combo:0", "Sword hit 1", "@sw_"],
	["sword_combo:1", "Sword hit 2", "@sw_"],
	["sword_combo:2", "Sword hit 3 (finisher)", "@sw_"],
	["hero_combat_idle_clip", "Combat idle (sword drawn)", "idle"],
	["hero_block_clip", "Block clip", "@block_clips"],
]

var hero: Hero
var _panel: PanelContainer
var _sliders := {}
var _value_labels := {}
var _pickers := {}
var _readout: Label
var _status: Label
var _status_t := 0.0
var _start_values := {}
var _was_passive := {}
var _readout_t := 0.0


func _ready() -> void:
	layer = 20
	add_to_group("movement_lab")
	visible = false
	for row in SLIDERS:
		_start_values[row[0]] = Game.tuning.get(row[0])
	for row in PICKERS + COMBAT_PICKERS:
		_start_values[row[0]] = _tget(row[0])
	for row in COMBAT_SLIDERS:
		_start_values[row[0]] = Game.tuning.get(row[0])
	_build.call_deferred()


## Tuning value, including "sword_combo:N" entries.
func _tget(prop: String) -> Variant:
	if prop.begins_with("sword_combo:"):
		var sc := Game.tuning.sword_combo
		var i := int(prop.get_slice(":", 1))
		return sc[i] if i < sc.size() else ""
	return Game.tuning.get(prop)


func _put(prop: String, value: Variant) -> void:
	if prop.begins_with("sword_combo:"):
		var sc := Game.tuning.sword_combo.duplicate()
		while sc.size() < 3:
			sc.append("sw_tri1")
		sc[int(prop.get_slice(":", 1))] = String(value)
		Game.tuning.sword_combo = sc
		return
	Game.tuning.set(prop, value)


func toggle() -> void:
	if hero == null:
		return
	visible = not visible
	hero.mouse_locked = visible
	for m in get_tree().get_nodes_in_group("enemy"):
		if visible:
			_was_passive[m] = m.passive
			m.passive = true
		else:
			m.passive = _was_passive.get(m, false)
	if visible:
		_sync_from_tuning()


func _build() -> void:
	hero = get_tree().get_first_node_in_group("hero") as Hero
	_panel = PanelContainer.new()
	_panel.position = Vector2(1920 - 500, 110)
	_panel.custom_minimum_size = Vector2(470, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.06, 0.13, 0.9)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(18)
	sb.border_color = Color(0.95, 0.75, 0.85, 0.6)
	sb.set_border_width_all(2)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	box.add_child(_label("Movement Lab", 26, Color(1, 0.9, 0.95)))
	box.add_child(_label("WASD to try it, Space to dash, click outside this panel to attack / block. The monster waits while it is open.  F1 closes.", 14,
			Color(0.85, 0.8, 0.9), true))
	var tabs := TabContainer.new()
	tabs.focus_mode = Control.FOCUS_NONE
	tabs.add_theme_font_size_override("font_size", 16)
	box.add_child(tabs)
	var move_tab := VBoxContainer.new()
	move_tab.name = "Movement"
	move_tab.add_theme_constant_override("separation", 6)
	tabs.add_child(move_tab)
	for row in SLIDERS:
		move_tab.add_child(_slider_row(row))
	move_tab.add_child(HSeparator.new())
	for row in PICKERS:
		move_tab.add_child(_picker_row(row))
	var combat_tab := VBoxContainer.new()
	combat_tab.name = "Combat"
	combat_tab.add_theme_constant_override("separation", 6)
	tabs.add_child(combat_tab)
	combat_tab.add_child(_label("Click outside the panel to swing at nothing (the monster waits). Sword hits list every sw_ entry in assets.cfg.", 14,
			Color(0.85, 0.8, 0.9), true))
	for row in COMBAT_SLIDERS:
		combat_tab.add_child(_slider_row(row))
	combat_tab.add_child(HSeparator.new())
	for row in COMBAT_PICKERS:
		combat_tab.add_child(_picker_row(row))
	if "--lab-combat" in OS.get_cmdline_user_args():
		tabs.current_tab = 1
	box.add_child(HSeparator.new())
	_readout = _label("", 16, Color(0.95, 1.0, 0.85))
	box.add_child(_readout)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	buttons.add_child(_button("Save", "Write these values into config/tuning.tres", _save))
	buttons.add_child(_button("Copy values", "Copy a text block to paste in chat", _copy))
	buttons.add_child(_button("Reset", "Back to the values the game started with", _reset))
	_status = _label("", 14, Color(1, 0.9, 0.6), true)
	box.add_child(_status)
	if "--lab" in OS.get_cmdline_user_args():  # open at start (screenshots)
		toggle()


func _label(text: String, size: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(430, 0)
	return l


func _slider_row(row: Array) -> Control:
	var h := HBoxContainer.new()
	var name_l := _label(row[1], 15, Color(0.95, 0.92, 1.0))
	name_l.custom_minimum_size = Vector2(205, 0)
	h.add_child(name_l)
	var s := HSlider.new()
	s.min_value = row[2]
	s.max_value = row[3]
	s.step = row[4]
	s.value = Game.tuning.get(row[0])
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE  # arrow keys keep moving the hero
	s.value_changed.connect(func(v: float) -> void: _set_value(row[0], v))
	h.add_child(s)
	var v_l := _label(row[5] % s.value, 15, Color(1, 1, 0.8))
	v_l.custom_minimum_size = Vector2(56, 0)
	v_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(v_l)
	_sliders[row[0]] = s
	_value_labels[row[0]] = [v_l, row[5]]
	return h


func _picker_row(row: Array) -> Control:
	var v := VBoxContainer.new()
	v.add_child(_label(row[1], 15, Color(0.95, 0.92, 1.0)))
	var ob := OptionButton.new()
	ob.focus_mode = Control.FOCUS_NONE
	var items: Array = []
	var raw_clips := true
	if row[2] is Array:
		items = row[2]
		raw_clips = row[0] != "attack_set"
	elif String(row[2]) == "@block_clips":
		items = (AssetConfig.get_value("hero", "block_clips", {}) as Dictionary).keys()
	elif String(row[2]).begins_with("@"):
		raw_clips = false
		var table: Dictionary = AssetConfig.get_value("hero", "clips", {})
		for k in table:
			if String(k).begins_with(String(row[2]).substr(1)):
				items.append(k)
	elif hero:
		for n in hero.visual.animation_names():
			if n.begins_with(row[2]) or (row[0] == "hero_combat_idle_clip" and n == "combat_idle"):
				items.append(n)
	for it in items:
		if not raw_clips or hero == null or hero.visual.anim_player == null or hero.visual.anim_player.has_animation(it):
			ob.add_item(it)
	ob.item_selected.connect(func(i: int) -> void:
		_put(row[0], ob.get_item_text(i))
		if hero:
			hero.apply_anim_choices())
	v.add_child(ob)
	_pickers[row[0]] = ob
	return v


func _button(text: String, tip: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	b.custom_minimum_size = Vector2(130, 38)
	b.pressed.connect(cb)
	return b


func _set_value(prop: String, v: float) -> void:
	Game.tuning.set(prop, v)
	var vl: Array = _value_labels[prop]
	(vl[0] as Label).text = vl[1] % v


func _sync_from_tuning() -> void:
	for prop in _sliders:
		(_sliders[prop] as HSlider).set_value_no_signal(Game.tuning.get(prop))
		var vl: Array = _value_labels[prop]
		(vl[0] as Label).text = vl[1] % Game.tuning.get(prop)
	for prop in _pickers:
		var ob: OptionButton = _pickers[prop]
		for i in ob.item_count:
			if ob.get_item_text(i) == String(_tget(prop)):
				ob.select(i)


func _process(delta: float) -> void:
	if not visible or hero == null:
		return
	hero.mouse_locked = _mouse_on_panel()
	_status_t -= delta
	if _status_t <= 0.0:
		_status.text = ""
	_readout_t -= delta
	if _readout_t > 0.0:
		return
	_readout_t = 0.1
	_readout.text = readout_text()


## Clicks belong to the panel only while the mouse is over it (or a dropdown is open);
## elsewhere left / right mouse attack and block as usual, to try the combat values.
func _mouse_on_panel() -> bool:
	for ob in _pickers.values():
		if (ob as OptionButton).get_popup().visible:
			return true
	return _panel.get_global_rect().grow(8.0).has_point(_panel.get_viewport().get_mouse_position())


## Live numbers: ground speed, the walk/run mix and how fast the feet step.
func readout_text() -> String:
	var t := Game.tuning
	var sp := hero.velocity.length() if hero.state == Hero.State.MOVE else 0.0
	var vis := hero.visual
	var steps := 0.0
	if vis.gait_cycle > 0.0 and sp > 0.2:
		steps = 2.0 * vis.loco_speed() / vis.gait_cycle  # two steps per cycle
	var run_mix := t.jog_blend * 100.0
	return "Speed now  %.2f m/s   (top %.2f)\nLegs at top speed  %d%% walk + %d%% run\nSteps  %.1f per second" % [
		sp, t.move_speed, roundi(100.0 - run_mix), roundi(run_mix), steps]


## Plain text block of every lab value (for pasting into chat).
func values_text() -> String:
	var lines := PackedStringArray(["ChibiValley movement + combat (Movement Lab)"])
	for row in SLIDERS + COMBAT_SLIDERS:
		lines.append("%s = %s" % [row[0], row[5] % Game.tuning.get(row[0])])
	for row in PICKERS:
		lines.append("%s = \"%s\"" % [row[0], Game.tuning.get(row[0])])
	lines.append("attack_set = \"%s\"" % Game.tuning.attack_set)
	lines.append("sword_combo = %s" % JSON.stringify(Array(Game.tuning.sword_combo)))
	lines.append("hero_combat_idle_clip = \"%s\"" % Game.tuning.hero_combat_idle_clip)
	lines.append("hero_block_clip = \"%s\"" % Game.tuning.hero_block_clip)
	return "\n".join(lines)


func _copy() -> void:
	DisplayServer.clipboard_set(values_text())
	_flash_status("Copied. Paste it in chat.")


func _save() -> void:
	var err := ResourceSaver.save(Game.tuning, Game.TUNING_PATH)
	if err == OK:
		_flash_status("Saved to %s" % Game.TUNING_PATH)
	else:
		var alt := "user://tuning.tres"
		ResourceSaver.save(Game.tuning, alt)
		_flash_status("Could not write %s (error %d). Saved to %s instead; use Copy values." % [
			Game.TUNING_PATH, err, ProjectSettings.globalize_path(alt)])


func _reset() -> void:
	for prop in _start_values:
		_put(prop, _start_values[prop])
	_sync_from_tuning()
	hero.apply_anim_choices()
	_flash_status("Reset to the starting values.")


func _flash_status(text: String) -> void:
	_status.text = text
	_status_t = 4.0
