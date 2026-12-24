extends CanvasLayer
## Combat HUD in Astra pack 38's leather and bronze (D153), built in code from HudKit. It is made of pieces (HudPiece,
## scripts/ui/hud/), each of which can be moved, sized and hidden by itself (D230); this script makes them, tells them
## what to show, and keeps the ones at the left from running into each other. Every piece redraws only when what it
## shows changes, and moves in REAL time (ignores hit stop).

const BossScript := preload("res://scripts/actors/boss_bell_warden.gd")

var hero: Hero
var monster: Monster  ## the boss, while there is one
var shiori: CharacterBody3D
var _play: Control  ## what he plays with: gone during a talk

# the pieces with parts of their own
var _hero_piece: HeroPiece
var _status: StatusPiece
var _shiori_piece: ShioriPiece
var _boss: BossPiece
var _notes: NotesPiece

# what is in them
var _enemy_bars := EnemyBars.new()
var minimap := MiniMap.new()  ## StoryWorld gives it the island
var _reticle := HudReticle.new()
var _skill_bar := SkillBar.new()
var _potion_slot := PotionSlot.new()
var _exp_belt := ExpBelt.new()
var _hints := KeyHints.new()
var _combo := ComboCount.new()
var _pickups := PickupFeed.new()
var _level_banner := LevelBanner.new()
var _death_card := DeathCard.new()
var _hero_frame: HeroPiece.Frame
var _hp_bar: HudBar
var _guard_bar: HudBar
var _burn_badge: StatusPiece.BurnBadge
var _quick_pill: StatusPiece.QuickPill
var _meal_pill: StatusPiece.MealPill
var _shiori_frame: ShioriPiece.Strap
var _shiori_line_panel: Panel
var _shiori_line: Label
var _mon_panel: BossPiece.BossPanel
var _mon_bar: HudBar
var _mon_name: Label

var _now := HudPiece.Now.new()
var _death_t := 0.0
var _last_us := 0


func _ready() -> void:
	layer = 10
	add_to_group("hud")
	var root := _sheet(self)
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_play = _sheet(root)
	# the order is what lies over what
	_enemy_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play.add_child(_enemy_bars)  # they stand over the enemies: no piece of the player's
	_piece(_play, &"minimap", minimap, Vector2(1880, 31), func() -> Rect2: return MiniMap.rect() if minimap.visible else Rect2())
	_reticle.set_anchors_preset(Control.PRESET_CENTER)
	_reticle.visible = false
	_play.add_child(_reticle)  # it marks the camera's own middle
	_piece(_play, &"skill_bar", _skill_bar, Vector2(960, 1028), func() -> Rect2: return _skill_bar._belt)
	_piece(_play, &"potion", _potion_slot, Vector2(1412, 1028))
	_piece(_play, &"exp", _exp_belt, Vector2(960, 1062), func() -> Rect2: return ExpBelt.WELL.merge(_exp_belt.purse_rect()))
	_piece(_play, &"hints", _hints, Vector2(960, 1080), func() -> Rect2: return _hints.left_rect().merge(_hints.skills_rect()))
	_hero_piece = HeroPiece.new()
	_play.add_child(_hero_piece)
	_status = StatusPiece.new()
	_play.add_child(_status)
	_shiori_piece = ShioriPiece.new()
	_play.add_child(_shiori_piece)
	_combo.position = Vector2(152, 527)
	_piece(_play, &"combo", _combo, Vector2(48, 527), func() -> Rect2: return Rect2(70, 470, 160, 90) if _combo.visible else Rect2())
	_piece(root, &"pickups", _pickups, Vector2(1868, 892))
	root.add_child(HudKit.Warm.new())
	_boss = BossPiece.new()
	root.add_child(_boss)
	_notes = NotesPiece.new()
	root.add_child(_notes)
	_piece(root, &"level_up", _level_banner, Vector2(960, 300))
	_death_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_card.visible = false
	root.add_child(_death_card)

	_hero_frame = _hero_piece.frame
	_hp_bar = _hero_piece.hp
	_guard_bar = _hero_piece.guard
	_burn_badge = _status.burn
	_quick_pill = _status.quick
	_meal_pill = _status.meal
	_shiori_frame = _shiori_piece.strap
	_shiori_line_panel = _shiori_piece.line_panel
	_shiori_line = _shiori_piece.line
	_mon_panel = _boss.panel
	_mon_bar = _boss.bar
	_mon_name = _boss.title
	_lay_left()

	Game.looted.connect(func(id: StringName, n: int) -> void: _pickups.add(id, n))
	Game.bag_full.connect(func(id: StringName) -> void: _pickups.add(id, 1, true))
	Game.note_posted.connect(func(text: String) -> void: _notes.say(text))
	if SaveManager.notice != "":
		_notes.say(SaveManager.notice, 6.0)
		SaveManager.notice = ""
	Game.hero_leveled.connect(_on_hero_leveled)

	add_sibling.call_deferred(preload("res://scripts/ui/movement_lab.gd").new())
	add_sibling.call_deferred(preload("res://scripts/ui/controls_panel.gd").new())  # H
	add_sibling.call_deferred(SkillWindow.new())  # K
	add_sibling.call_deferred(InventoryWindow.new())  # I
	_bind.call_deferred()
	_add_stats_panel.call_deferred()


func _sheet(parent: Node) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _piece(parent: Control, id: StringName, what: Control, hinge: Vector2, bounds := Callable()) -> void:
	var p := HudPiece.new(id, hinge)
	p.bounds = bounds
	parent.add_child(p)
	if what is SkillBar or what is ExpBelt or what is KeyHints:
		what.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(what)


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
		hero.weapon_awakened_changed.connect(_notes.woke)
		hero.status_changed.connect(func() -> void: _status.show_burn(hero))
		hero.chain_taken.connect(_skill_bar.taken)
		_hp_bar.snap(hero.hp / hero.max_hp)
		_status.show_burn(hero)
	set_target(get_tree().get_first_node_in_group("boss") as Monster)


## The panel at the top is the boss's; an ordinary enemy carries its own bar, so it clears the panel.
func set_target(m: Monster) -> void:
	if monster and is_instance_valid(monster) and monster.respawned.is_connected(_on_target_respawned):
		monster.respawned.disconnect(_on_target_respawned)
	monster = m if m is BossScript else null
	_boss.take(monster)
	if monster:
		monster.respawned.connect(_on_target_respawned)


func _on_target_respawned() -> void:
	_mon_bar.snap(1.0)


## What the level brings: HP (not in the arena, where a level changes no stats) and the skills it opens.
func _on_hero_leveled(level: int) -> void:
	var row := PlayerProgress.row(level)
	var what: Array[String] = []
	if not Game.in_arena():
		what.append("HP %d" % row.base_hp)
	if hero and (not Game.in_arena() or Game.arena_skill_locks):
		var fresh := SkillCatalog.opens_at(level, hero.role).filter(func(id: StringName) -> bool: return Game.is_skill_unlocked(id, hero.role))
		if not fresh.is_empty():
			what.append("New: " + ", ".join(fresh.map(func(id: StringName) -> String: return SkillCatalog.skill_name(id))))
	what.append("+1 skill point")
	_level_banner.show_level(level, "   ·   ".join(what))


func _process(delta: float) -> void:
	var real := Time.get_ticks_usec()
	var dt := 0.0 if _last_us == 0 else minf((real - _last_us) / 1_000_000.0, 0.1)
	_last_us = real
	_now.hero = hero
	_now.dead = hero != null and hero.state == Hero.State.DEAD
	_now.stats_open = _f3_open()
	var talk := get_tree().get_first_node_in_group(TalkBox.GROUP) as TalkBox
	_play.visible = talk == null or not talk.visible
	_reticle.visible = Game.is_ots() and Game.mouse_look_wanted() and not Game.free_look_wanted() and not _now.dead
	if hero:
		if _reticle.visible:
			_reticle.set_busy(hero.state == Hero.State.ATTACK or hero.state == Hero.State.BLOCK, dt)
		_update_hero(dt)
	if monster == null or not is_instance_valid(monster):
		var boss := get_tree().get_first_node_in_group("boss") as Monster
		if boss or _mon_panel.visible:
			set_target(boss)
	if is_instance_valid(monster):
		_boss.show_boss(monster)
	_mon_bar.tick(dt)
	_update_shiori()
	_notes.tick(delta, _mon_panel.visible)
	_combo.tick(dt)
	_level_banner.tick(dt)
	_pickups.tick(dt)
	minimap.tick(dt)
	_enemy_bars.visible = not _now.dead
	_enemy_bars.tick(dt, _covered())


func _update_hero(dt: float) -> void:
	var dead := _now.dead
	_exp_belt.tick(Game.progress(), dt)
	_exp_belt.visible = not dead
	_now.level = _exp_belt.shown_level()
	_hero_piece.tick(_now, dt)
	_status.tick(_now)
	_skill_bar.tick(hero, dt)
	_skill_bar.visible = not dead
	_potion_slot.tick(hero, _skill_bar._belt, dt)
	_potion_slot.visible = not dead
	_hints.visible = not dead and not _now.stats_open
	if dead:
		_combo.set_count(0)
	_hints.map = is_instance_valid(minimap.world)
	_hints.refresh()
	# the inventory shows his HP itself; what sticks out around it would only be scraps
	var bag := get_tree().get_first_node_in_group("inventory_window") as InventoryWindow
	var clear := 0.0 if bag and bag.visible else 1.0
	for what: Control in [_hero_frame, _burn_badge, _quick_pill, _meal_pill, _shiori_frame, _hints, _combo]:
		what.self_modulate.a = clear
	_death_t = _death_t + dt if dead else 0.0
	_death_card.set_loss(Game.last_death_loss)
	_death_card.visible = _death_t > 0.9
	_death_card.modulate.a = clampf((_death_t - 0.9) / 0.5, 0.0, 1.0)


func _update_shiori() -> void:
	if shiori == null or not is_instance_valid(shiori) or not shiori.is_in_group("shiori"):
		shiori = get_tree().get_first_node_in_group("shiori") as CharacterBody3D
	_shiori_frame.visible = shiori != null and not _now.stats_open
	_lay_left()
	_shiori_piece.tick(shiori, _now.stats_open)


## The hero's panel, what is on him and Shiori stand under each other, before the player moves any of them.
func _lay_left() -> void:
	_shiori_piece.lay(_status.lay(_hero_piece.bottom(), _shiori_frame.visible, _now.stats_open))


## Where the bars over the enemies may not go, wherever the player has put these pieces.
func _covered() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p: HudPiece in [_hero_piece, _status, _shiori_piece, _boss, minimap.get_parent()]:
		var r := p.on_screen()
		if r.size != Vector2.ZERO:
			out.append(r.grow(20.0 if p == _boss else 8.0))
	return out


func _f3_open() -> bool:
	var f3 := get_tree().get_first_node_in_group("arena_stats_panel")
	return f3 != null and bool(f3.visible)
