extends CanvasLayer
## Combat HUD in Astra pack 38's leather and bronze (D153), built in code from HudKit: the hero's
## frame (HP, MP, guard), Shiori's strap, the boss panel, names and bars over enemies, the skill
## bar, the combo prompt and count, key hints and the death card. Every piece redraws only when
## what it shows changes, and moves in REAL time (ignores hit stop).

const BossScript := preload("res://scripts/actors/boss_bell_warden.gd")
const ShioriScript := preload("res://scripts/actors/shiori_companion.gd")
const BarkScene := preload("res://polish/Bark.tscn")  ## Astra 33: Shiori's line off screen
const ROLES := ["", "Wanderer", "Guardian", "Duelist"]
const NOTE_Y := 104.0
const NOTE_Y_BOSS := 160.0  ## under the boss panel
const LOW_HP := 0.25  ## the HP bar's rim beats from here down

var hero: Hero
var monster: Monster  ## the boss, while there is one
var shiori: CharacterBody3D
var _reticle: Reticle
var _play: Control  ## what he plays with: gone during a talk
var _enemy_bars: EnemyBars
var minimap: MiniMap  ## StoryWorld gives it the island
var _hero_frame: HeroFrame
var _hp_bar: Bar
var _mp_bar: Bar
var _guard_bar: Bar
var _burn_badge: BurnBadge
var _quick_pill: QuickPill
var _meal_pill: MealPill
var _potion_slot: PotionSlot
var _pickups: PickupFeed
var _shiori_frame: ShioriStrap
var _shiori_line_panel: Panel
var _shiori_line: Label
var _mon_panel: BossPanel
var _mon_bar: Bar
var _mon_name: Label
var _skill_bar: SkillBar
var _exp_belt: ExpBelt
var _level_banner: LevelBanner
var _combo: ComboCount
var _hints: KeyHints
var _death_card: DeathCard
var _death_t := 0.0
var _note: Label
var _note_t := 0.0
var _awaken_banner: Label
var _awaken_t := 0.0
var _last_us := 0
var _left_bottom := 0.0  ## where the stack under the hero's panel ends


func _ready() -> void:
	layer = 10
	add_to_group("hud")
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(root)

	_play = Control.new()
	_play.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_play)
	_enemy_bars = EnemyBars.new()  # first: under every other piece
	_enemy_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play.add_child(_enemy_bars)
	minimap = MiniMap.new()
	_play.add_child(minimap)
	_reticle = Reticle.new()
	_reticle.set_anchors_preset(Control.PRESET_CENTER)
	_reticle.visible = false
	_play.add_child(_reticle)

	# --- bottom: skill bar, key hints
	_skill_bar = SkillBar.new()
	_skill_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play.add_child(_skill_bar)
	_potion_slot = PotionSlot.new()
	_play.add_child(_potion_slot)
	_exp_belt = ExpBelt.new()
	_exp_belt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play.add_child(_exp_belt)
	_hints = KeyHints.new()
	_hints.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play.add_child(_hints)

	# --- top left: the hero's frame, what is on the hero, Shiori
	_hero_frame = HeroFrame.new()
	_play.add_child(_hero_frame)
	_hp_bar = _bar(_hero_frame, Rect2(100, 49, 330, 24), HudKit.HP, "HP")
	_mp_bar = _bar(_hero_frame, Rect2(100, 82, 330, 21), HudKit.MP, "MP")
	_mp_bar.lingers = false
	_guard_bar = _bar(_hero_frame, Rect2(100, 114, 330, 18), HudKit.GUARD, "Guard")
	_guard_bar.lingers = false
	_burn_badge = BurnBadge.new()
	_burn_badge.size = Vector2(142, 28)
	_burn_badge.visible = false
	_play.add_child(_burn_badge)
	_quick_pill = QuickPill.new()
	_quick_pill.size = Vector2(240, 58)
	_quick_pill.visible = false
	_play.add_child(_quick_pill)
	_meal_pill = MealPill.new()
	_meal_pill.size = Vector2(240, 58)
	_meal_pill.visible = false
	_play.add_child(_meal_pill)
	_shiori_frame = ShioriStrap.new()
	_shiori_frame.size = Vector2(240, 66)
	_shiori_frame.visible = false
	_play.add_child(_shiori_frame)
	# her speech, under the strap
	_shiori_line_panel = BarkScene.instantiate()
	_shiori_line_panel.visible = false
	_play.add_child(_shiori_line_panel)
	_shiori_line = _shiori_line_panel.get_node("Line")
	_shiori_line.add_theme_font_override("font", HudKit.body)
	var speaker: Label = _shiori_line_panel.get_node("Speaker")
	speaker.text = "Shiori"
	speaker.add_theme_font_override("font", HudKit.bold)
	speaker.add_theme_color_override("font_color", HudKit.JADE)
	speaker.add_theme_font_size_override("font_size", 17)
	_lay_left()

	_combo = ComboCount.new()
	_combo.position = Vector2(152, 527)
	_play.add_child(_combo)

	_pickups = PickupFeed.new()
	root.add_child(_pickups)
	root.add_child(HudKit.Warm.new())
	Game.looted.connect(func(id: StringName, n: int) -> void: _pickups.add(id, n))
	Game.bag_full.connect(func(id: StringName) -> void: _pickups.add(id, 1, true))

	# --- top centre: the boss
	_mon_panel = BossPanel.new()
	_mon_panel.position = Vector2(581, 26)
	_mon_panel.size = Vector2(758, 97)
	_mon_panel.visible = false
	root.add_child(_mon_panel)
	_mon_name = HudKit.label(28)
	_mon_name.position = Vector2(84, 10)
	_mon_name.size = Vector2(590, 38)
	_mon_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mon_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mon_panel.add_child(_mon_name)
	_mon_bar = _bar(_mon_panel, Rect2(28, 56, 702, 21), HudKit.BOSS)

	_note = _banner(root, NOTE_Y, 26, HudKit.PAPER)
	_awaken_banner = _banner(root, NOTE_Y + 38.0, 36, HudKit.GOLD)
	Game.note_posted.connect(func(text: String) -> void:
		_note.text = text
		_note_t = 2.0)
	if SaveManager.notice != "":
		_note.text = SaveManager.notice
		_note_t = 6.0
		SaveManager.notice = ""
	_level_banner = LevelBanner.new()
	root.add_child(_level_banner)
	Game.hero_leveled.connect(_on_hero_leveled)

	_death_card = DeathCard.new()
	_death_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_card.visible = false
	root.add_child(_death_card)

	add_sibling.call_deferred(preload("res://scripts/ui/movement_lab.gd").new())
	add_sibling.call_deferred(preload("res://scripts/ui/controls_panel.gd").new())  # H
	add_sibling.call_deferred(SkillWindow.new())  # K
	add_sibling.call_deferred(InventoryWindow.new())  # I
	_bind.call_deferred()
	_add_stats_panel.call_deferred()


func _bar(parent: Control, r: Rect2, fill: Color, caption := "") -> Bar:
	var b := Bar.new()
	b.position = r.position
	b.size = r.size
	b.fill = fill
	b.caption = caption
	parent.add_child(b)
	return b


func _banner(root: Control, y: float, font_size: int, color: Color) -> Label:
	var l := HudKit.label(font_size, color, 9)
	l.position = Vector2(0, y)
	l.size = Vector2(1920, font_size + 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	root.add_child(l)
	return l


## Deferred: by then the arena has joined its group, whatever the node order.
func _add_stats_panel() -> void:
	if get_tree().get_first_node_in_group("combat_arena"):
		_hints.set_arena(true)
		add_sibling(preload("res://scripts/ui/arena_stats_panel.gd").new())
		add_sibling(preload("res://scripts/ui/monster_spawner.gd").new())  # T


func _bind() -> void:
	hero = get_tree().get_first_node_in_group("hero") as Hero
	if hero:
		hero.combo_changed.connect(_combo.set_count)
		hero.weapon_awakened_changed.connect(_on_weapon_awakened)
		hero.status_changed.connect(_update_burn_badge)
		hero.chain_taken.connect(_skill_bar.taken)
		_hp_bar.snap(hero.hp / hero.max_hp)
		_update_burn_badge()
	set_target(get_tree().get_first_node_in_group("boss") as Monster)


## The panel at the top is the boss's; an ordinary enemy carries its own bar, so it clears the panel.
func set_target(m: Monster) -> void:
	if monster and is_instance_valid(monster) and monster.respawned.is_connected(_on_target_respawned):
		monster.respawned.disconnect(_on_target_respawned)
	monster = m if m is BossScript else null
	_mon_panel.visible = monster != null
	if monster == null:
		return
	_mon_bar.notch = float(monster.call("phase2_hp_frac"))
	_mon_bar.snap(monster.hp / maxf(monster.max_hp, 1.0))
	_update_boss()
	monster.respawned.connect(_on_target_respawned)


func _on_target_respawned() -> void:
	_mon_bar.snap(1.0)


func _on_weapon_awakened(awakened: bool) -> void:
	if awakened:
		_awaken_banner.text = "Weapon awakened   +15% ATK"
		_awaken_t = 2.6
	else:
		_awaken_t = 0.0
		_awaken_banner.modulate.a = 0.0


## What the level brings: HP and MP (not in the arena, where a level changes no stats) and the skills it opens.
func _on_hero_leveled(level: int) -> void:
	var row := PlayerProgress.row(level)
	var what: Array[String] = []
	if not Game.in_arena():
		what.append("HP %d   ·   MP %d" % [row.base_hp, row.base_mp])
	if hero and (not Game.in_arena() or Game.arena_skill_locks):
		var fresh := SkillCatalog.opens_at(level, hero.role).filter(func(id: StringName) -> bool: return Game.is_skill_unlocked(id, hero.role))
		if not fresh.is_empty():
			what.append("New: " + ", ".join(fresh.map(func(id: StringName) -> String: return SkillCatalog.skill_name(id))))
	_level_banner.show_level(level, "   ·   ".join(what))


func _process(delta: float) -> void:
	if _note_t > 0.0:
		_note_t = maxf(_note_t - delta, 0.0)
		_note.modulate.a = clampf(_note_t / 0.4, 0.0, 1.0)
	if _awaken_t > 0.0:
		_awaken_t = maxf(_awaken_t - delta, 0.0)
		_awaken_banner.modulate.a = clampf(_awaken_t / 0.5, 0.0, 1.0)
	var now := Time.get_ticks_usec()
	var dt := 0.0 if _last_us == 0 else minf((now - _last_us) / 1_000_000.0, 0.1)
	_last_us = now
	var dead := hero != null and hero.state == Hero.State.DEAD
	var talk := get_tree().get_first_node_in_group(TalkBox.GROUP) as TalkBox
	_play.visible = talk == null or not talk.visible
	_reticle.visible = Game.mouse_look_wanted() and not dead
	if hero:
		if _reticle.visible:
			_reticle.set_busy(hero.state == Hero.State.ATTACK or hero.state == Hero.State.BLOCK, dt)
		_update_hero(dt)
	if monster == null or not is_instance_valid(monster):
		var boss := get_tree().get_first_node_in_group("boss") as Monster
		if boss or _mon_panel.visible:
			set_target(boss)
	if is_instance_valid(monster):
		_update_boss()
	for bar: Bar in [_hp_bar, _mp_bar, _guard_bar, _mon_bar]:
		bar.tick(dt)
	_update_shiori_hud()
	_combo.tick(dt)
	_level_banner.tick(dt)
	_pickups.tick(dt)
	var blocked: Array[Rect2] = [Rect2(0, 0, _hero_frame.size.x + 40.0, _left_bottom)]
	if _mon_panel.visible:
		blocked.append(_mon_panel.get_global_rect().grow(20.0))
	minimap.tick(dt)
	if minimap.visible:
		blocked.append(MiniMap.rect().grow(8.0))
	_enemy_bars.visible = not dead
	_enemy_bars.tick(dt, blocked)
	_note.position.y = NOTE_Y_BOSS if _mon_panel.visible else NOTE_Y
	_awaken_banner.position.y = _note.position.y + 38.0


func _update_hero(dt: float) -> void:
	var dead := hero.state == Hero.State.DEAD
	_hp_bar.set_value(hero.hp / hero.max_hp)
	_hp_bar.set_readout("%d / %d" % [ceili(hero.hp), ceili(hero.max_hp)])
	_hp_bar.urgent = not dead and hero.hp / hero.max_hp <= LOW_HP
	var mp: float = hero.reserve.mp if hero.reserve else hero.max_mp
	_mp_bar.set_value(mp / hero.max_mp)
	_mp_bar.set_readout("%d / %d" % [floori(mp), roundi(hero.max_mp)])
	var shield := hero.has_shield_equipped()  # no shield, no block (D103)
	if _guard_bar.visible != shield:
		_guard_bar.visible = shield
		_hero_frame.queue_redraw()
	_exp_belt.tick(Game.progress(), dt)
	_exp_belt.visible = not dead
	if _hero_frame.set_state(ROLES[hero.role], hero.weapon_awakened and hero.role != Hero.Role.FISTS, shield, _exp_belt.shown_level()):
		_lay_left()
	if shield:
		var guard := hero.guard_meter / maxf(hero.guard_max, 0.01)
		_guard_bar.set_value(guard)
		_guard_bar.set_readout("%d%%" % roundi(guard * 100.0))
		_guard_bar.set_broken(hero.guard_broken, Game.tuning.guard_reblock_frac)
	_quick_pill.visible = hero.quickening_active() and not _f3_open()
	_quick_pill.set_state(hero.quickening_left, hero.quickening_frac())
	_meal_pill.visible = hero.meal != &"" and not _f3_open()
	_meal_pill.set_state(hero.meal, hero.meal_left)
	_update_burn_badge()
	_skill_bar.tick(hero, dt)
	_skill_bar.visible = not dead
	_potion_slot.tick(hero, _skill_bar._belt, dt)
	_potion_slot.visible = not dead
	_hints.visible = not dead and not _f3_open()
	if dead:
		_combo.set_count(0)
	_hints.map = is_instance_valid(minimap.world)
	_hints.refresh()
	# the inventory shows his HP and MP itself; what sticks out around it would only be scraps
	var bag := get_tree().get_first_node_in_group("inventory_window") as InventoryWindow
	var clear := 0.0 if bag and bag.visible else 1.0
	for piece: Control in [_hero_frame, _burn_badge, _quick_pill, _meal_pill, _shiori_frame, _hints, _combo]:
		piece.self_modulate.a = clear
	_death_t = _death_t + dt if dead else 0.0
	_death_card.set_loss(Game.last_death_loss)
	_death_card.visible = _death_t > 0.9
	_death_card.modulate.a = clampf((_death_t - 0.9) / 0.5, 0.0, 1.0)


func _update_boss() -> void:
	var title := String(monster.call("boss_display_name"))
	if _mon_name.text != title:
		_mon_name.text = title
	var frac := monster.hp / maxf(monster.max_hp, 1.0)
	_mon_bar.set_value(frac)
	_mon_panel.set_percent(ceili(clampf(frac, 0.0, 1.0) * 100.0))
	_mon_panel.modulate.a = 0.35 if monster.state == Monster.State.DEAD else 1.0


## Stacks what hangs under the hero's frame, whose height depends on the guard bar.
func _lay_left() -> void:
	var y := maxf(_hero_frame.position.y + _hero_frame.size.y, HeroFrame.TAG_BOTTOM) + 12.0
	# beside Shiori's strap, or in its place; clear of the F3 column
	_burn_badge.position = Vector2(300.0 if _shiori_frame.visible or _quick_pill.visible or _meal_pill.visible else (392.0 if _f3_open() else 48.0), y)
	_quick_pill.position = Vector2(48, y)
	if _quick_pill.visible:
		y += _quick_pill.size.y + 8.0
	_meal_pill.position = Vector2(48, y)
	if _meal_pill.visible:
		y += _meal_pill.size.y + 8.0
	_shiori_frame.position = Vector2(48, y)
	_shiori_line_panel.position = Vector2(48, y + _shiori_frame.size.y + 8.0)
	_left_bottom = y + _shiori_frame.size.y


func _f3_open() -> bool:
	var f3 := get_tree().get_first_node_in_group("arena_stats_panel")
	return f3 != null and bool(f3.visible)


func _update_burn_badge() -> void:
	var burning := hero != null and is_instance_valid(hero) and hero.has_burn()
	_burn_badge.set_burn(hero.burn_time if burning else 0.0)


func _update_shiori_hud() -> void:
	if shiori == null or not is_instance_valid(shiori) or not shiori.is_in_group("shiori"):
		shiori = get_tree().get_first_node_in_group("shiori") as CharacterBody3D
	var f3_open := _f3_open()
	_shiori_frame.visible = shiori != null and not f3_open
	_lay_left()
	_update_shiori_line(f3_open)
	if _shiori_frame.visible:
		var s: Variant = shiori
		_shiori_frame.set_state(float(s.cast_progress()) if bool(s.is_casting()) else -1.0,
				float(s.emergency_ready_frac()))


## Her line under her strap, never over the fighters (D213).
func _update_shiori_line(f3_open: bool) -> void:
	var s: Variant = shiori
	var left := 0.0 if shiori == null else float(s.bark_time_left())
	_shiori_line_panel.visible = left > 0.0 and not f3_open
	if not _shiori_line_panel.visible:
		return
	var line := String(s.last_bark)
	var width := minf(346.0, get_viewport().get_visible_rect().size.x - 96.0)
	if _shiori_line.text != line or _shiori_line_panel.size.x != width:
		_shiori_line.text = line
		_shiori_line.size.x = width - 26.0
		_shiori_line_panel.size = Vector2(width,
				maxf(82.0, _shiori_line.position.y + _shiori_line.get_line_count() * _shiori_line.get_line_height() + 8.0))
	_shiori_line_panel.modulate.a = clampf(left / ShioriScript.BARK_FADE, 0.0, 1.0)


# ================================================================ widgets
## The over-the-shoulder crosshair: a dot and a faint ring that opens while attacking or blocking.
class Reticle extends Control:
	var _spread := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_busy(busy: bool, dt: float) -> void:
		var next := move_toward(_spread, 1.0 if busy else 0.0, dt * 8.0)
		if next != _spread:
			_spread = next
			queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 4.0, Color(HudKit.DARK, 0.6))
		draw_circle(Vector2.ZERO, 2.5, HudKit.PAPER)
		var r := 11.0 + 4.0 * _spread
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(HudKit.DARK, 0.35), 3.5, true)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(HudKit.PAPER, 0.6), 1.5, true)


## A framed bar: caption, readout, and what was just lost trailing behind in amber. The panel it
## sits on (its parent) draws it, in passes with the panel's other bars.
class Bar extends Control:
	var fill := Color.RED
	var caption := ""
	var value := 1.0
	var ghost := 1.0
	var notch := -1.0  ## the boss's phase line, with a gem and its percent under it
	var lingers := true  ## false: a meter that is spent, not wounded, has no trail
	var urgent := false
	var broken := false
	var mark := 0.3  ## where a broken guard comes back
	var _readout := ""
	var _hold := 0.0
	var _beat := 0.0
	var _rim := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _changed() -> void:
		(get_parent() as Control).queue_redraw()

	func snap(v: float) -> void:
		value = clampf(v, 0.0, 1.0)
		ghost = value
		_changed()

	func set_value(v: float) -> void:
		v = clampf(v, 0.0, 1.0)
		if v == value:
			return
		if v < value and lingers:
			_hold = 0.45
		var moved := roundi(v * size.x) != roundi(value * size.x)
		value = v
		ghost = maxf(ghost, v) if lingers else v
		if moved:  # by a pixel or more
			_changed()

	func set_readout(line: String) -> void:
		if line != _readout:
			_readout = line
			_changed()

	func set_broken(now: bool, reblock_at: float) -> void:
		if now != broken or reblock_at != mark:
			broken = now
			mark = reblock_at
			_changed()

	func tick(dt: float) -> void:
		if _hold > 0.0:
			_hold -= dt
		elif ghost > value:
			ghost = move_toward(ghost, value, dt * 0.7)
			_changed()
		_beat = fmod(_beat + dt * 1.4, 1.0) if urgent else 0.0
		var rim := roundi((0.35 + 0.65 * absf(cos(_beat * PI))) * 12.0) if urgent else 0
		if rim != _rim:
			_rim = rim
			_changed()

	func paint_well(on: CanvasItem) -> void:
		HudKit.frame(on, &"well", Rect2(position, size).grow(4), 6.0)

	func paint(on: CanvasItem, words: HudKit.Words) -> void:
		var r := Rect2(position, size)
		HudKit.bar(on, r, value, HudKit.GUARD_BROKEN if broken else fill, ghost, false)
		if _rim > 0:
			on.draw_rect(r.grow(1.5), Color(HudKit.ROSE, _rim / 12.0), false, 3.0)
		if broken:
			on.draw_rect(Rect2(r.position.x + size.x * clampf(mark, 0.0, 1.0) - 1.0, r.position.y - 4, 3, size.y + 8), HudKit.PAPER)
		var y := r.get_center().y
		var font_size := 19 if size.y > 22.0 else 17
		if caption != "":
			words.add("Broken" if broken else caption, Vector2(r.position.x + 8, y), font_size, HudKit.PAPER, 0, true, 5)
		if _readout != "":
			words.add(_readout, Vector2(r.end.x - 10, y), font_size, HudKit.PAPER, 2, true, 5)
		if notch > 0.0 and notch < 1.0:
			var x := roundf(r.position.x + size.x * notch)
			on.draw_rect(Rect2(x - 3, r.position.y - 5, 6, size.y + 10), HudKit.DARK)
			on.draw_rect(Rect2(x - 1, r.position.y - 5, 2, size.y + 10), HudKit.GOLD)
			HudKit.tag(on, Vector2(x, r.end.y + 24), 65.0, "%d%%" % roundi(notch * 100.0), HudKit.GOLD, 18, words)
			HudKit.picture(on, HudKit.GEM, Vector2(x, r.position.y - 2), 24.0)


## The hero's leather panel: portrait, class and an awakened weapon. The bars sit on it.
class HeroFrame extends Control:
	const SHORT := 121.0
	const TALL := 150.0  ## with the guard bar
	const TAG_AT := Vector2(22, 121)  ## the level, under the portrait
	const TAG_BOTTOM := 168.0  ## on screen
	var _role := "Wanderer"
	var _level := 1
	var _awakened := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(76, 33)
		size = Vector2(455, SHORT)

	## True when the height or the text changed.
	func set_state(role: String, awakened: bool, guard: bool, level: int) -> bool:
		var tall := TALL if guard else SHORT
		if role == _role and awakened == _awakened and size.y == tall and level == _level:
			return false
		_level = level
		_role = role
		_awakened = awakened
		size.y = tall
		queue_redraw()
		return true

	func _draw() -> void:
		HudKit.frame(self, &"panel", Rect2(Vector2.ZERO, size), 22.0)
		HudKit.picture(self, HudKit.PORTRAIT, Vector2(21, 63), 138.0)
		var words := HudKit.Words.new()
		words.add(_role, Vector2(100, 26), 27, HudKit.PAPER, 0, true)
		if _awakened:
			var x := 431.0 - HudKit.width("Awakened", 19, true)
			HudKit.picture(self, HudKit.GEM, Vector2(x - 14, 26), 20.0)
			words.add("Awakened", Vector2(431, 26), 19, HudKit.GOLD, 2, true)
		paint_bars(self, words)
		HudKit.tag(self, TAG_AT, 80.0, "Lv. %d" % _level, HudKit.GOLD, 18, words)
		words.draw(self)

	## The bars sitting on a panel: every well, then every fill.
	static func paint_bars(on: Control, words: HudKit.Words) -> void:
		var bars := on.get_children().filter(func(c: Node) -> bool: return c is Bar and (c as Bar).visible)
		for b: Bar in bars:
			b.paint_well(on)
		for b: Bar in bars:
			b.paint(on, words)


## The boss's panel; its name and bar are children.
class BossPanel extends Control:
	var _percent := 100

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_percent(p: int) -> void:
		if p != _percent:
			_percent = p
			queue_redraw()

	func _draw() -> void:
		HudKit.frame(self, &"panel", Rect2(Vector2.ZERO, size), 20.0)
		HudKit.picture(self, HudKit.BELL, Vector2(48, 30), 48.0)
		var words := HudKit.Words.new()
		words.add("%d%%" % _percent, Vector2(size.x - 32, 29), 22, HudKit.GOLD, 2, true)
		HeroFrame.paint_bars(self, words)
		words.draw(self)


## Shiori: her cast while she casts, and how close her emergency mend is.
class ShioriStrap extends Control:
	var _cast := -1.0
	var _mend := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## cast: 0 to 1, or -1 when she isn't casting.
	func set_state(cast: float, mend: float) -> void:
		cast = snappedf(cast, 0.01)
		mend = floorf(clampf(mend, 0.0, 1.0) * 100.0) * 0.01
		if cast != _cast or mend != _mend:
			_cast = cast
			_mend = mend
			queue_redraw()

	func _draw() -> void:
		HudKit.frame(self, &"strap", Rect2(Vector2.ZERO, size), 11.0)
		var words := HudKit.Words.new()
		words.add("Shiori", Vector2(16, 20), 19, HudKit.JADE, 0, true)
		var ready := _mend >= 1.0
		words.add("Mend ready" if ready else "Mend %d%%" % roundi(_mend * 100.0), Vector2(size.x - 18, 20), 17,
				HudKit.JADE if ready else HudKit.MUTED, 2, true)
		if _cast >= 0.0:
			HudKit.bar(self, Rect2(17, 42, size.x - 35, 8), _cast, HudKit.HEAL)
		else:
			words.add("Companion", Vector2(16, 46), 17, HudKit.MUTED, 0, true)
		words.draw(self)


## Quickening while it runs: icon, seconds and a bar, in the blue of the hero's glow.
class QuickPill extends Control:
	const ENDING := 5.0  ## seconds left when the number turns gold
	var line := ""
	var _drawn := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func set_state(left: float, frac: float) -> void:
		line = "%ds" % ceili(left)
		var state := [line, roundi(frac * 150.0)]
		if state != _drawn and visible:
			_drawn = state
			queue_redraw()

	func _draw() -> void:
		HudKit.frame(self, &"strap", Rect2(Vector2.ZERO, size), 14.0)
		HudKit.icon(self, &"quickening", Rect2(7, 7, 44, 44))
		draw_rect(Rect2(7, 7, 44, 44), Hero.QUICK_BLUE, false, 2.0)
		var words := HudKit.Words.new()
		words.add("Quickening", Vector2(61, 21), 19, HudKit.QUICK, 0, true)
		var ending: bool = int(line) <= ENDING
		words.add(line, Vector2(size.x - 14, 21), 19, HudKit.GOLD if ending else HudKit.PAPER, 2, true)
		HudKit.bar(self, Rect2(62, 39, 162, 7), _drawn[1] / 150.0 if not _drawn.is_empty() else 1.0, Hero.QUICK_BLUE)
		words.draw(self)


## A meal's bonus and the time it still has.
class MealPill extends Control:
	var line := ""
	var _drawn := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func set_state(id: StringName, left: float) -> void:
		if id == &"":
			return
		line = "%d:%02d" % [ceili(left) / 60, ceili(left) % 60]
		var state := [id, line, left / float(ItemDB.row(id).buff.seconds)]
		if _drawn.is_empty() or state.slice(0, 2) != _drawn.slice(0, 2):
			_drawn = state
			queue_redraw()

	func _draw() -> void:
		if _drawn.is_empty():
			return
		HudKit.frame(self, &"strap", Rect2(Vector2.ZERO, size), 14.0)
		InventoryPage.draw_item(self, _drawn[0], Rect2(4, 4, 50, 50))
		var words := HudKit.Words.new()
		words.add("Max HP +%d" % int(ItemDB.row(_drawn[0]).buff.hp), Vector2(61, 21), 19, HudKit.PAPER, 0, true)
		words.add(line, Vector2(size.x - 14, 21), 19, HudKit.PAPER, 2, true)
		HudKit.bar(self, Rect2(62, 39, 162, 7), _drawn[2], HudKit.HEAL)
		words.draw(self)


## status_burn: the seconds left; gone when it is cleansed or runs out.
class BurnBadge extends Control:
	var remaining := 0.0
	var badge_text := ""
	var _shown_tenths := -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_burn(secs: float) -> void:
		remaining = maxf(secs, 0.0)
		var tenths := ceili(remaining * 10.0)
		visible = tenths > 0
		if tenths == _shown_tenths:
			return
		_shown_tenths = tenths
		badge_text = "%.1fs" % (tenths * 0.1) if tenths > 0 else ""
		queue_redraw()

	func _draw() -> void:
		HudKit.tag(self, size * 0.5, size.x, "", HudKit.ROSE)
		draw_colored_polygon(PackedVector2Array([Vector2(16, 4), Vector2(23, 14), Vector2(21, 22), Vector2(16, 24),
				Vector2(11, 22), Vector2(9, 14)]), Color("ff4426"))
		draw_colored_polygon(PackedVector2Array([Vector2(16, 12), Vector2(19, 18), Vector2(16, 22), Vector2(13, 18)]), HudKit.ROSE)
		var words := HudKit.Words.new()
		words.add("Burn", Vector2(32, 14), 18, HudKit.ROSE, 0, true)
		words.add(badge_text, Vector2(size.x - 10, 14), 18, HudKit.PAPER, 2, true)
		words.draw(self)


## The hits of the running combo, at the left: pops with each one, fades when the combo ends.
class ComboCount extends Control:
	var count := 0
	var _pop := 0.0
	var _fade := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func set_count(n: int) -> void:
		if n >= 2:
			count = n
			_pop = 1.0
			_fade = 1.0
			queue_redraw()
		elif _fade > 0.0:
			_fade = minf(_fade, 0.999)  # let go: tick() takes it out

	func tick(dt: float) -> void:
		if _fade <= 0.0:
			return
		if _fade < 1.0:
			_fade = maxf(_fade - dt * 4.0, 0.0)
		_pop = maxf(_pop - dt * 5.0, 0.0)
		visible = _fade > 0.0
		modulate.a = _fade
		scale = Vector2.ONE * (1.0 + 0.3 * _pop * _pop)

	func _draw() -> void:
		HudKit.text(self, str(count), Vector2.ZERO, 64, HudKit.GOLD, 2, true, 12)
		HudKit.text(self, "HITS", Vector2(13, 16), 25, HudKit.PAPER, 0, true, 8)


## The keys worth knowing, in the bottom corners, and the skill window's over the skill bar; H lists the rest.
class KeyHints extends Control:
	const LEFT := [[[&"inventory", "Inventory"]], [["H", "Controls"], [&"camera_toggle", "Camera"]]]
	const SKILLS := [&"skill_window", "Skills"]
	const SKILLS_AT := Vector2(960, 878)  ## its middle: over the belt, clear of a tile's glow
	const ARENA := [[["1", ""], ["2", ""], ["3", "Class"], ["F3", "Stats"]], [["T", "Spawn"], ["B", "Boss"], ["N", "Shiori"]]]
	const STORY := [[[&"quest_log", "Quests"], [&"world_map", "Map"]]]
	const Y := 1026.0
	const LEFT_STEP := 40.0
	const RIGHT := 1868.0
	var map := false  ## there is a map of this place
	var _arena := false
	var _keys := []
	var _words: HudKit.Words

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_arena(on: bool) -> void:
		_arena = on
		queue_redraw()

	## A rebound key shows at once.
	func refresh() -> void:
		var now := (LEFT[0] + LEFT[1] + STORY[0] + [SKILLS]).map(func(row: Array) -> String: return _key(row[0]))
		now.append(map)
		if now != _keys:
			_keys = now
			queue_redraw()

	## Where the two groups are, for the tests.
	func left_rect() -> Rect2:
		var wide := 0.0
		for line: Array in LEFT:
			var x := -26.0
			for row: Array in line:
				x += _wide([_key(row[0]), row[1]], 21) + 26.0
			wide = maxf(wide, x)
		return Rect2(52, Y - 16 - LEFT_STEP, wide, 32 + LEFT_STEP)

	func skills_rect() -> Rect2:
		var wide := _wide([_key(SKILLS[0]), SKILLS[1]], 21)
		return Rect2(SKILLS_AT - Vector2(wide * 0.5, 16.0), Vector2(wide, 32.0))

	func arena_rect() -> Rect2:
		var wide := 0.0
		for line: Array in ARENA:
			wide = maxf(wide, _line_width(line))
		var tall := 36.0 * (ARENA.size() - 1) + 28.0
		return Rect2(RIGHT - wide, Y + 14.0 - tall, wide, tall)

	static func _key(what: Variant) -> String:
		return Controls.key_label(what) if what is StringName else String(what)

	func _draw() -> void:
		_words = HudKit.Words.new()
		_draw_groups()
		_words.draw(self)

	func _draw_groups() -> void:
		var x := 52.0
		for i in LEFT.size():
			x = 52.0
			for row: Array in LEFT[i]:
				x = _hint(x, Y - LEFT_STEP * (LEFT.size() - 1 - i), _key(row[0]), row[1], 21, HudKit.GOLD, HudKit.PAPER) + 26.0
		_hint(skills_rect().position.x, SKILLS_AT.y, _key(SKILLS[0]), SKILLS[1], 21, HudKit.GOLD, HudKit.PAPER)
		if not _arena:
			x = RIGHT
			for row: Array in [STORY[0][1], STORY[0][0]] if map else [STORY[0][0]]:
				x -= _wide([_key(row[0]), row[1]], 21)
				_hint(x, Y, _key(row[0]), row[1], 21, HudKit.GOLD, HudKit.PAPER)
				x -= 26.0
			return
		for i in ARENA.size():
			x = RIGHT - _line_width(ARENA[i])
			for row: Array in ARENA[i]:
				x = _hint(x, Y - 36.0 * (ARENA.size() - 1 - i), row[0], row[1], 17, HudKit.MUTED, HudKit.PAPER) + _gap(row)

	func _gap(row: Array) -> float:
		return 18.0 if row[1] != "" else 4.0

	func _line_width(line: Array) -> float:
		var wide := -18.0
		for row: Array in line:
			wide += _wide(row, 17) + _gap(row)
		return wide

	func _wide(row: Array, font_size: int) -> float:
		return HudKit.keycap_width(row[0], font_size) + (HudKit.width(row[1], font_size, true) + 9.0 if row[1] != "" else 0.0)

	func _hint(x: float, y: float, key: String, line: String, font_size: int, key_color: Color, color: Color) -> float:
		var cap := HudKit.keycap_width(key, font_size)
		HudKit.keycap(self, Vector2(x + cap * 0.5, y), key, key_color, font_size, INF, _words)
		x += cap
		if line != "":
			_words.add(line, Vector2(x + 9, y), font_size, color, 0, true, 6)
			x += 9.0 + HudKit.width(line, font_size, true)
		return x


## "You fell", over a dimmed field.
class DeathCard extends Control:
	var _loss := 0
	var lines: Array[String] = []  ## under it: how far a boss fell, and a tip

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0c0d1a8c"))
		HudKit.title_card(self, "You fell", &"restart", "Rise again")
		if _loss > 0:
			HudKit.text(self, "%s EXP lost" % Game.exp_text(_loss), Vector2(960, 672), 26, HudKit.ROSE, 1, true, 7)
		for i in lines.size():
			HudKit.text(self, lines[i], Vector2(960, 726 + i * 40), 26, HudKit.PAPER, 1, false, 7, 1500.0)

	## EXP the death took, in hundredths.
	func set_loss(exp_c: int) -> void:
		if exp_c != _loss:
			_loss = exp_c
			queue_redraw()
