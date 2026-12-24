extends CanvasLayer
## Arena stats panel (F3, combat arena only): live combat numbers for the hero and the
## enemies, editable while you fight. Left column = hero, right column = perf + enemies.
## Edits go to the actors' own session values (never to Game.tuning or a file). They are
## kept in Game.arena_stats, so they last until the game closes: a restart or an F6
## tuning reload puts them back. "Reset Defaults" goes back to config/tuning.tres.
## Clicks on a panel belong to it; clicks elsewhere attack and block as usual.

const WIDTH := 340.0
## [stat, label, min, max, step, shown = value * scale, format]
const HERO_ROWS := [
	["sword_pause", "Blade end pause", 0, 0.8, 0.05, 1.0, "%.2f s"],
	["fist_pause", "Fist end pause", 0, 0.8, 0.05, 1.0, "%.2f s"],
	["fist_hits", "Fist hits", 2, 3, 1, 1.0, "%.0f"],
	["front_arc", "Front cone", 30, 180, 5, 1.0, "%.2f °"],
	["fists_roll_cd", "Wanderer roll recharge", 0.5, 12, 0.25, 1.0, "%.2f s"],
	["sword_roll_cd", "Duelist roll recharge", 0.5, 10, 0.25, 1.0, "%.2f s"],
	["sword_rolls", "Duelist roll charges", 1, 3, 1, 1.0, "%.0f"],
	["sword_roll_time", "Duelist roll: length and i-frames", 0.3, 1.0, 0.02, 1.0, "%.2f s"],
	["sword_roll_range", "Duelist roll distance", 0.5, 4.0, 0.1, 1.0, "%.1f m"],
	["backstep_cd", "Step Back CD", 0.5, 10, 0.25, 1.0, "%.2f s"],
	["backstep_time", "Step Back: length and i-frames", 0.3, 1.0, 0.02, 1.0, "%.2f s"],
	["backstep_range", "Step Back distance", 0.5, 4.0, 0.1, 1.0, "%.1f m"],
	["guardian_stagger", "Guardian stagger length", 0.2, 1.5, 0.05, 1.0, "%.2f ×"],
	["cross_cd", "Crystal Flurry CD", 0.5, 16, 0.25, 1.0, "%.2f s"],
	["twin_rush_cd", "Passing Cut CD", 0.5, 12, 0.25, 1.0, "%.2f s"],
	["rush_cd", "Breakthrough CD", 0.5, 12, 0.25, 1.0, "%.2f s"],
	["quickening_speed", "Quickening attack speed", 1.0, 2.0, 0.05, 1.0, "%.2f ×"],
	["quickening_time", "Quickening lasts", 1, 60, 1, 1.0, "%.0f s"],
	["quickening_cd", "Quickening CD", 1, 120, 1, 1.0, "%.0f s"],
	["rush_range", "E skill range", 1, 6, 0.1, 1.0, "%.1f m"],
	["spin_radius", "Blade Spiral radius", 0.5, 3, 0.05, 1.0, "%.2f m"],
	["spin_cd", "Blade Spiral cooldown", 0, 10, 0.25, 1.0, "%.2f s"],
	["spin_combo_cd", "Blade Spiral CD after combo/E", 0, 10, 0.25, 1.0, "%.2f s"],
	["spin_cost", "Blade Spiral MP", 0, 30, 1, 1.0, "%.0f"],
	["spin_power", "Blade Spiral damage, each of 4", 0.1, 3, 0.05, 1.0, "%.2f ×"],
	["slam_radius", "Shieldquake radius", 0.5, 3, 0.05, 1.0, "%.2f m"],
	["slam_cd", "Shieldquake cooldown", 0, 12, 0.25, 1.0, "%.2f s"],
	["slam_travel", "Shieldquake travel", 0, 1.8, 0.05, 1.0, "%.2f m"],
	["slam_power", "Shieldquake damage", 0.1, 8, 0.02, 1.0, "%.2f ×"],
	["slam_stop", "Shieldquake hit-stop", 0, 0.2, 0.005, 1.0, "%.3f s"],
	["slam_slow", "Shieldquake speed, no combo", 0.3, 1.5, 0.05, 1.0, "%.2f ×"],
	["lancer_rate", "Thrust combo speed", 0.3, 1.5, 0.05, 1.0, "%.2f ×"],
	["sword_rate", "Blade Combo speed", 0.5, 2.0, 0.01, 1.0, "%.2f ×"],
	["rush_rate", "Breakthrough speed", 0.3, 1.5, 0.05, 1.0, "%.2f ×"],
	["roar_rate", "Guardian's Roar speed", 0.3, 1.5, 0.05, 1.0, "%.2f ×"],
	["roar_cd", "Guardian's Roar CD", 1.0, 20.0, 0.5, 1.0, "%.1f s"],
	["roar_combo_cd", "Roar CD after combo/E", 1.0, 20.0, 0.5, 1.0, "%.1f s"],
	["roar_radius", "Guardian's Roar radius", 2.0, 10.0, 0.25, 1.0, "%.2f m"],
	["roar_power", "Guardian's Roar damage", 0.2, 4.0, 0.1, 1.0, "%.2f ×"],
	["roar_taunt", "Guardian's Roar taunt", 1.0, 12.0, 0.5, 1.0, "%.1f s"],
	["leap_cd", "Leaping Slash CD", 1.0, 20.0, 0.5, 1.0, "%.1f s"],
	["leap_rate", "Leaping Slash speed", 0.3, 1.5, 0.05, 1.0, "%.2f ×"],
	["leap_iframes", "Leaping Slash i-frames, at least", 0.0, 1.5, 0.05, 1.0, "%.2f s"],
	["leap_radius", "Leaping Slash radius", 0.5, 3.0, 0.05, 1.0, "%.2f m"],
	["leap_slash_damage", "Leaping Slash, in the air", 1.0, 80.0, 1.0, 1.0, "%.0f"],
	["leap_damage", "Leaping Slash, landing", 1.0, 80.0, 1.0, 1.0, "%.0f"],
	["bash_rate", "Shield Bash speed", 0.3, 1.5, 0.05, 1.0, "%.2f ×"],
	["bash_window", "Shield Bash window after a block", 0.2, 5.0, 0.05, 1.0, "%.2f s"],
	["bash_cd", "Shield Bash CD", 0.0, 12.0, 0.5, 1.0, "%.1f s"],
	["bash_damage", "Shield Bash: shield damage", 1.0, 60.0, 1.0, 1.0, "%.0f"],
	["bash_pike_damage", "Shield Bash: pike damage", 1.0, 60.0, 1.0, 1.0, "%.0f"],
	["fist_reach", "Fist extra reach", 0, 0.6, 0.05, 1.0, "%.2f m"],
	["cross_cut_damage", "Crystal Flurry, each of 10 cuts", 1.0, 20.0, 0.5, 1.0, "%.1f"],
	["cross_combo_cd", "Crystal Flurry CD after combo", 0.1, 1.0, 0.05, 1.0, "%.2f ×"],
	["cross_slow", "Crystal Flurry speed, no combo", 0.3, 1.0, 0.05, 1.0, "%.2f ×"],
	["block_turn", "Guard turn speed", 90, 1440, 30, 1.0, "%.0f °/s"],
	["fists_arc", "Fist Combo arc", 20, 180, 5, 1.0, "%.0f °"],
	["lancer_arc", "Thrust arc", 20, 180, 5, 1.0, "%.0f °"],
	["sword_arc", "Blade Combo arc", 20, 180, 5, 1.0, "%.0f °"],
	["hp", "HP", 0.0, 500.0, 5.0, 1.0, "%.0f"],
	["max_hp", "Max HP", 10.0, 500.0, 10.0, 1.0, "%.0f"],
	["max_mp", "Max MP", 10.0, 100.0, 1.0, 1.0, "%.0f"],
	["level", "Arena level (saved)", 1.0, 10.0, 1.0, 1.0, "%.0f"],
	["attack", "Attack scale", 0.25, 3.0, 0.05, 1.0, "%.2fx"],
	["attack_speed", "Attack speed", 0.25, 3.0, 0.05, 1.0, "%.2fx"],
	["defense", "Defense", 0.0, 50.0, 1.0, 1.0, "%.0f"],
	["shield_defense", "Shield DEF", 0.0, 30.0, 1.0, 1.0, "%.0f"],
	["crit_rate", "Crit Rate", 0.0, 100.0, 1.0, 100.0, "%.0f%%"],
	["crit_damage", "Crit Damage", 1.0, 3.0, 0.05, 1.0, "%.2fx"],
	["guard_mult", "Guard meter", 0.25, 5.0, 0.25, 1.0, "%.2fx"],
	["block_arc", "Block angle", 0.0, 180.0, 5.0, 1.0, "%.0f°"],
	["move_speed", "Move speed", 1.0, 6.0, 0.1, 1.0, "%.1f"],
]
## What the gear switch sets.
const GEAR_STATS: Array[String] = ["max_hp", "max_mp", "defense", "shield_defense", "crit_rate", "crit_damage", "guard_mult"]
const ENEMY_ROWS := [
	["hp", "HP", 0.0, 5000.0, 5.0, 1.0, "%.0f"],
	["max_hp", "Max HP", 10.0, 5000.0, 10.0, 1.0, "%.0f"],
	["attack", "Attack", 1.0, 100.0, 1.0, 1.0, "%.0f"],
	["defense", "Defense", 0.0, 50.0, 1.0, 1.0, "%.0f"],
	["crit_rate", "Crit Rate", 0.0, 100.0, 1.0, 100.0, "%.0f%%"],
	["crit_damage", "Crit Damage", 1.0, 3.0, 0.05, 1.0, "%.2fx"],
	["move_speed", "Move speed", 0.5, 5.0, 0.1, 1.0, "%.1f"],
]

var hero: Hero
var apply_all: CheckBox
var picker: OptionButton
var hero_readout: Label
var enemy_readout: Label
var perf_label: Label
var _left: PanelContainer
var _right: PanelContainer
var _header: PanelContainer
var _passive_button: Button
var _gear_button: Button
var _gear_role := -1  ## the class the gear stats on the hero are for
## "hero:stat" / "enemy:stat" -> {slider, value, minus, plus, row}
var rows := {}
var _refresh_t := 0.0


func _ready() -> void:
	layer = 25
	add_to_group("arena_stats_panel")
	hero = get_tree().get_first_node_in_group("hero") as Hero
	_build()
	visible = false
	apply_overrides()
	# a restart keeps the gear switch. The same class keeps the edits made on top of it; another class
	# gets its own row on the first frame (_process)
	if hero and Game.arena_gear_tier >= 0:
		_gear_role = Game.arena_gear_role
		_label_gear()
	# the actors reload tuning first (they connected first); then the edits go back on
	Game.tuning_reloaded.connect(apply_overrides, CONNECT_DEFERRED)
	Game.gear_changed.connect(apply_overrides, CONNECT_DEFERRED)
	if Game.arena_stats_open or "--arena-stats" in OS.get_cmdline_user_args():
		toggle()


func _exit_tree() -> void:
	Game.register_mouse_blocker(&"arena_stats", false)


func toggle() -> void:
	visible = not visible
	Game.arena_stats_open = visible
	if visible:
		refresh()
	else:
		Game.register_mouse_blocker(&"arena_stats", false)


func enemies() -> Array[Node]:
	return get_tree().get_nodes_in_group("enemy")


func _selected() -> Monster:
	var list := enemies()
	if list.is_empty():
		return null
	return list[clampi(picker.selected, 0, list.size() - 1)] as Monster


# ================================================================ values
func get_stat(side: String, stat: String) -> float:
	if side == "hero":
		return hero.get_arena_stat(stat)
	var m := _selected()
	return m.get_arena_stat(stat) if m else 0.0


## Applies at once, and remembers it for the session (HP itself is only the current HP).
func set_stat(side: String, stat: String, value: float) -> void:
	if side == "hero":
		hero.set_arena_stat(stat, value)
		_remember("hero", stat, hero.get_arena_stat(stat))
	else:
		var list := enemies()
		for i in list.size():
			if not apply_all.button_pressed and list[i] != _selected():
				continue
			var m := list[i] as Monster
			m.set_arena_stat(stat, value)
			_remember("enemy%d" % i, stat, m.get_arena_stat(stat))
	refresh()


func _remember(slot: String, stat: String, value: float) -> void:
	if stat in ["hp", "level"]:  # the level is kept in Game.arena_progress
		return
	if not Game.arena_stats.has(slot):
		Game.arena_stats[slot] = {}
	Game.arena_stats[slot][stat] = value


## Puts the session's edits back on the actors (a new scene, or after a tuning reload).
func apply_overrides() -> void:
	_apply_slot(hero, "hero")
	var list := enemies()
	for i in list.size():
		_apply_slot(list[i], "enemy%d" % i)


func _apply_slot(actor: Node, slot: String) -> void:
	var edits: Dictionary = Game.arena_stats.get(slot, {})
	for stat: String in edits:
		actor.set_arena_stat(stat, edits[stat])


## The gear switch (D151): puts a tier's whole-hero stats (data/gear_presets.json) on the arena
## hero, the class's own. Tier -1 is the arena's usual stats; bare fists have no gear to wear.
func set_gear_tier(tier: int) -> void:
	Game.arena_gear_tier = tier
	_gear_role = hero.role
	Game.arena_gear_role = hero.role
	var kept: Dictionary = Game.arena_stats.get("hero", {})
	for stat: String in GEAR_STATS:
		kept.erase(stat)
	hero.load_combat_stats()
	hero.set_arena_stat("max_hp", hero.full_hp())
	hero.set_arena_stat("max_mp", hero.full_mp())
	if tier >= 0:
		var rows_of: Array = DataDB.table(&"gear_presets")["guardian" if hero.role == Hero.Role.LANCER else "duelist"]
		var stats: Dictionary = rows_of[0 if hero.role == Hero.Role.FISTS else tier]
		for stat: String in GEAR_STATS:
			hero.set_arena_stat(stat, float(stats[stat]))
			_remember("hero", stat, hero.get_arena_stat(stat))
	_label_gear()
	refresh()


func _label_gear() -> void:
	var tier := Game.arena_gear_tier
	var text := "Arena" if tier < 0 else "Tier %d" % tier
	if tier > 0 and hero.role == Hero.Role.FISTS:
		text += " (fists: T0)"
	_gear_button.text = "Gear: %s" % text


func reset_defaults() -> void:
	Game.arena_stats.clear()
	Game.arena_gear_tier = -1
	_gear_button.text = "Gear: Arena"
	hero.reset_arena_stats()
	for m: Node in enemies():
		m.reset_arena_stats()
	refresh()


# ================================================================ readouts
static func hit_text(h: Dictionary) -> String:
	if h.is_empty():
		return "none yet"
	var out := "guard %.1f, HP 0" % h.guard if h.was_blocked else "HP %.1f" % h.final
	return "raw %.1f, %.1f after DEF, %s | crit %s, blocked %s" % [h.raw, h.after_def, out,
			"yes" if h.is_crit else "no", "yes" if h.was_blocked else "no"]


## What the class hero is doing, in the names the player knows.
func _state_name() -> String:
	var guardian := hero.role == Hero.Role.LANCER
	match hero.state:
		Hero.State.MOVE: return "Moving / idle"
		Hero.State.ATTACK:
			return "%s %d" % [["", "Fist Combo", "Thrust", "Blade Combo"][hero.role], hero.combo_index + 1]
		Hero.State.BLOCK: return "Guard"
		Hero.State.DASH: return ["", "Roll", "Step Back", "Dash"][hero.role]
		Hero.State.HURT: return "Hurt"
		Hero.State.DEAD: return "Down"
		Hero.State.GUARD_BREAK: return "Guard Break"
		Hero.State.CRESCENT: return "Blade Spiral"
		Hero.State.COUNTER: return "Shieldquake"
		Hero.State.CROSS: return "Crystal Flurry"
		Hero.State.RUSH: return "Breakthrough" if guardian else "Passing Cut"
		Hero.State.ROAR: return "Guardian's Roar"
		Hero.State.LEAP: return "Leaping Slash"
		Hero.State.BASH: return "Shield Bash"
	return ""


func _hero_text() -> String:
	var lines := PackedStringArray()
	lines.append("HP %.1f / %.1f" % [hero.hp, hero.max_hp])
	if hero.role == Hero.Role.LANCER: lines.append("Guard %.1f / %.1f%s" % [hero.guard_meter, hero.guard_max, "  (BROKEN)" if hero.guard_broken else ""])
	var clip := String(hero.visual.current_clip())
	# display names only: state and clip ids are the code's own
	var timed := "" if clip == "" else " | %.2fs" % hero.visual.current_time()
	lines.append(_state_name() + timed)
	if hero.role == Hero.Role.LANCER: lines.append("Shield %s | blocking %s | arc %.0f°" % ["on" if hero.has_shield_equipped() else "off",
			"yes" if hero.state == Hero.State.BLOCK else "no", hero.block_arc()])
	var atk := hero.attack_damages()
	var hits := hero.combo_entries().size()
	var atk_text := PackedStringArray()
	var swing := PackedStringArray()
	for i in hits:
		atk_text.append("%.0f" % atk[i])
		swing.append("%.2f" % hero.attack_times(i)[3])
	lines.append("ATK %s (%s) | DEF %.0f (%.0f+%.0f)" % [" / ".join(atk_text),
			"Twin Blades" if hero.role == Hero.Role.SWORDSMAN else ("Guardian's Pike" if hero.is_pike() else ("sword" if hero.is_sword() else "fists")), hero.effective_defense(), hero.defense,
			hero.effective_defense() - hero.defense])
	lines.append("Swing %s s | crit %.0f%% x%.2f | move %.1f m/s" % [" / ".join(swing), hero.crit_rate * 100.0,
			hero.crit_damage, hero.move_speed()])
	if hero.role == Hero.Role.SWORDSMAN:
		lines.append("Dash %d/%d | Crystal Flurry %.1fs | Passing Cut %.1fs | Blade Spiral %.1fs | Leaping Slash %.1fs | MP %.0f" % [hero.rolls, hero.max_rolls(), hero.crescent_cd, hero.rush_cd, hero.r_cd, hero.leap_cd, hero.reserve.mp])
	elif hero.role == Hero.Role.FISTS:
		lines.append("Roll %d/%d, next in %.1fs" % [hero.rolls, hero.max_rolls(), hero.roll_wait()])
	elif hero.role == Hero.Role.LANCER:
		lines.append("Shieldquake CD %.1fs%s | Breakthrough CD %.1fs | Guardian's Roar CD %.1fs | Shield Bash CD %.1fs" % [hero.counter_cd, " (fast entry)" if hero.combo_q_ready() else "", hero.rush_cd, hero.r_cd, hero.bash_cd])
	if hero.role != Hero.Role.FISTS:
		lines.append("Quickening %s | CD %.1fs" % ["%.1fs left" % hero.quickening_left if hero.quickening_active() else "off", hero.quickening_cd])
	lines.append("Taken: " + hit_text(hero.last_hit_taken))
	lines.append("Dealt: " + hit_text(hero.last_hit_dealt))
	return "\n".join(lines)


func _enemy_text(m: Monster) -> String:
	if m == null:
		return "no enemy"
	var lines := PackedStringArray()
	lines.append("HP %.1f / %.1f" % [m.hp, m.max_hp])
	lines.append("%s | %s %.2fs" % [Monster.State.keys()[m.state], m.visual.current_clip(), m.visual.current_time()])
	lines.append("Block: none")
	lines.append("Taken: " + hit_text(m.last_hit_taken))
	lines.append("Dealt: " + hit_text(m.last_hit_dealt))
	return "\n".join(lines)


func refresh() -> void:
	if hero == null:
		return
	var list := enemies()
	if picker.item_count != list.size():
		picker.clear()
		for i in list.size():
			picker.add_item("Enemy %d: %s" % [i + 1, list[i].get_meta("kind_label", "Hooded Cultist")])
	var m := _selected()
	hero_readout.text = _hero_text()
	enemy_readout.text = _enemy_text(m)
	if m:
		_passive_button.text = "Passive: %s" % ("on" if m.passive else "off")
	for key: String in rows:
		var side := key.get_slice(":", 0)
		if side == "enemy" and m == null:
			continue
		var r: Dictionary = rows[key]
		var shown: float = get_stat(side, r.row[0]) * r.row[5]
		(r.slider as HSlider).set_value_no_signal(shown)
		(r.value as Label).text = r.row[6] % shown
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	perf_label.text = "%d FPS (%.1f ms) | %s %.2f\nDraws %d | Tris %.1fk" % [fps, 1000.0 / maxf(fps, 1.0),
			Game.quality_name(), get_viewport().scaling_3d_scale,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0]


func _process(delta: float) -> void:
	if hero and Game.arena_gear_tier >= 0 and hero.role != _gear_role:
		set_gear_tier(Game.arena_gear_tier)
	if not visible or hero == null:
		return
	# the Movement Lab (F1) covers the right side
	var lab := get_tree().get_first_node_in_group("movement_lab")
	_right.visible = lab == null or not lab.visible
	Game.register_mouse_blocker(&"arena_stats", mouse_on_panels())
	_refresh_t -= delta / maxf(Engine.time_scale, 0.001)
	if _refresh_t <= 0.0:
		_refresh_t = 0.1
		refresh()


func mouse_on_panels() -> bool:
	if not visible:
		return false
	if picker.get_popup().visible:
		return true
	var at := _left.get_viewport().get_mouse_position()
	for p: PanelContainer in [_left, _right, _header]:
		if p.visible and p.get_global_rect().has_point(at):
			return true
	return false


# ================================================================ layout
func _build() -> void:
	var left := _column(Vector2(16, 198), 830.0, "HERO")
	_left = left[0]
	var box: VBoxContainer = left[1]
	var voices := CheckBox.new()
	voices.name = "Voices"
	voices.text = "Voices (hero and monster cries)"
	voices.button_pressed = Sfx.voices_on
	voices.focus_mode = Control.FOCUS_NONE
	voices.add_theme_font_size_override("font_size", 14)
	voices.toggled.connect(func(on: bool) -> void: Sfx.voices_on = on)
	box.add_child(voices)
	var prompts := _button("", func() -> void: pass)
	prompts.name = "ComboPrompts"
	var caption := func() -> void:
		prompts.text = "Combo hint: %s" % {"hero": "Card and by the hero", "bar": "Card only", "off": "Off"}[Game.chain_prompt_mode]
	caption.call()
	prompts.pressed.connect(func() -> void:
		var modes := Game.CHAIN_PROMPT_MODES
		Game.set_chain_prompt_mode(modes[(modes.find(Game.chain_prompt_mode) + 1) % modes.size()])
		caption.call())
	box.add_child(prompts)
	var locks := _button("", func() -> void: pass)
	locks.name = "SkillLocks"
	var lock_caption := func() -> void:
		locks.text = "Skill locks: %s" % ("By level" if Game.arena_skill_locks else "Off")
	lock_caption.call()
	locks.pressed.connect(func() -> void:
		Game.arena_skill_locks = not Game.arena_skill_locks
		lock_caption.call())
	box.add_child(locks)
	_gear_button = _button("Gear: Arena", func() -> void:
		set_gear_tier(Game.arena_gear_tier + 1 if Game.arena_gear_tier < 3 else -1))
	_gear_button.name = "GearTier"
	box.add_child(_gear_button)
	var supplies := _button("Arena supplies", Game.arena_supplies)
	supplies.name = "Supplies"
	box.add_child(supplies)
	hero_readout = _label("", 13, Color(0.95, 1.0, 0.85), true)
	box.add_child(hero_readout)
	box.add_child(HSeparator.new())
	for row in HERO_ROWS:
		box.add_child(_stat_row("hero", row))
	var foot := HBoxContainer.new()
	foot.add_child(_button("Full HP", func() -> void: set_stat("hero", "hp", hero.max_hp)))
	foot.add_child(_button("Reset Defaults", reset_defaults))
	box.add_child(foot)

	_header = _frame(Vector2(1920 - 356, 16), Vector2(WIDTH, 68))
	perf_label = _label("", 14, Color(1, 1, 1))
	_header.add_child(perf_label)

	var right := _column(Vector2(1920 - 356, 92), 936.0, "ENEMY")
	_right = right[0]
	box = right[1]
	picker = OptionButton.new()
	picker.focus_mode = Control.FOCUS_NONE
	picker.item_selected.connect(func(_i: int) -> void: refresh())
	box.add_child(picker)
	apply_all = CheckBox.new()
	apply_all.text = "Apply edits to all"
	apply_all.focus_mode = Control.FOCUS_NONE
	apply_all.add_theme_font_size_override("font_size", 14)
	box.add_child(apply_all)
	enemy_readout = _label("", 13, Color(0.95, 1.0, 0.85), true)
	box.add_child(enemy_readout)
	box.add_child(HSeparator.new())
	for row in ENEMY_ROWS:
		box.add_child(_stat_row("enemy", row))
	var buttons := HBoxContainer.new()
	buttons.add_child(_button("Respawn", func() -> void:
		var m := _selected()
		if m:
			m.respawn()))
	_passive_button = _button("Passive: off", func() -> void:
		var m := _selected()
		if m:
			m.passive = not m.passive
			refresh())
	buttons.add_child(_passive_button)
	box.add_child(buttons)


func _frame(pos: Vector2, size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.size = size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.05, 0.12, 0.86)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	sb.border_color = Color(0.75, 0.65, 0.9, 0.45)
	sb.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	return p


## A scrolling panel with a title; returns [panel, box for the rows].
func _column(pos: Vector2, height: float, title: String) -> Array:
	var p := _frame(pos, Vector2(WIDTH, height))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	scroll.add_child(box)
	box.add_child(_label(title, 18, Color(1, 0.9, 0.95)))
	return [p, box]


func _label(text: String, size: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(WIDTH - 40.0, 0)
	return l


func _stat_row(side: String, row: Array) -> Control:
	var h := HBoxContainer.new()
	var name_l := _label(row[1], 14, Color(0.95, 0.92, 1.0))
	name_l.custom_minimum_size = Vector2(92, 0)
	h.add_child(name_l)
	var nudge := func(dir: float) -> void:
		var shown: float = get_stat(side, row[0]) * row[5]
		set_stat(side, row[0], clampf(snappedf(shown + dir * row[4], 0.001), row[2], row[3]) / row[5])
	var minus := _button("-", nudge.bind(-1.0), 24.0)
	h.add_child(minus)
	var s := HSlider.new()
	s.min_value = row[2]
	s.max_value = row[3]
	s.step = row[4]
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE  # arrow keys keep moving the hero
	s.scrollable = false  # the wheel scrolls the column, it doesn't change stats
	s.value_changed.connect(func(v: float) -> void: set_stat(side, row[0], v / row[5]))
	h.add_child(s)
	var plus := _button("+", nudge.bind(1.0), 24.0)
	h.add_child(plus)
	var v_l := _label("", 14, Color(1, 1, 0.8))
	v_l.custom_minimum_size = Vector2(48, 0)
	v_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(v_l)
	rows["%s:%s" % [side, row[0]]] = {"slider": s, "value": v_l, "minus": minus, "plus": plus, "row": row}
	return h


func _button(text: String, cb: Callable, width := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size = Vector2(width, 24)
	b.pressed.connect(cb)
	return b
