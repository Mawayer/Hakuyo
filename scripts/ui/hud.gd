extends CanvasLayer
## Combat HUD, built in code (no art needed): portrait placeholder, HP bar with a
## ghost bar, dash cooldown pip, combo counter, monster bar with ghost bar, death
## prompt. Animates in REAL time (ignores hit stop).

const HP_COLOR := Color(0.9, 0.22, 0.3)
const MON_COLOR := Color(0.62, 0.26, 0.95)
const BOSS_COLOR := Color(0.76, 0.16, 0.34)
const GUARD_COLOR := Color(0.55, 0.75, 0.98)
const GUARD_BROKEN_COLOR := Color(0.85, 0.6, 0.3)
const SHIORI_JADE := Color(0.37, 0.91, 0.61)
const SHIORI_REFORM := Color(0.62, 0.58, 0.72)
const SHIORI_WARN := Color(1.0, 0.74, 0.32)
const BURN_CRIMSON := Color("ff3b1f")  # ember crimson: distinct from crit gold, Guardian white, Duelist ice, Shiori jade
const BossScript := preload("res://scripts/actors/boss_bell_warden.gd")
const ShioriScript := preload("res://scripts/actors/shiori_companion.gd")
const BarkScene := preload("res://polish/Bark.tscn")  ## Astra 33: Shiori's line off screen

var _charges: ChargePips
var _role_name: Label
var _skills: Label
var _note: Label
var _note_t := 0.0
var _awaken_banner: Label
var _awaken_t := 0.0
var hero: Hero
var monster: Monster
var shiori: CharacterBody3D
var _shiori_frame: Control
var _shiori_portrait: ShioriPortrait
var _shiori_label: Label
var _shiori_bar: Bar
var _shiori_cast_bar: ShioriCastBar
var _shiori_emerg_pip: EmergencyPip
var _shiori_line_panel: Panel
var _shiori_line: Label
var _hp_bar: Bar
var _burn_badge: BurnBadge
var _guard_bar: GuardBar
## The scene's controls line, which lists the block only while there is a shield.
@onready var _hint: Label = get_node("../UI/Hint")
var _mon_bar: Bar
var _mon_name: Label
var _mon_panel: Control
var _dash_pip: DashPip
var _combo_label: Label
var _combo_pop := 0.0
var _death_panel: Control
var _death_t := 0.0
var _last_us := 0


func _ready() -> void:
	layer = 10
	add_to_group("hud")
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- hero frame (top-left)
	var portrait := Portrait.new()
	portrait.position = Vector2(28, 22)
	portrait.size = Vector2(108, 108)
	root.add_child(portrait)
	_hp_bar = Bar.new()
	_hp_bar.position = Vector2(146, 40)
	_hp_bar.size = Vector2(360, 26)
	_hp_bar.fill = HP_COLOR
	root.add_child(_hp_bar)
	# burn debuff badge beside the hero HP bar (visible only while status_burn is active)
	_burn_badge = BurnBadge.new()
	_burn_badge.position = Vector2(514, 39)
	_burn_badge.size = Vector2(78, 28)
	_burn_badge.visible = false
	root.add_child(_burn_badge)
	# guard meter: a thin bar right under the HP bar
	_guard_bar = GuardBar.new()
	_guard_bar.position = Vector2(146, 72)
	_guard_bar.size = Vector2(360, 7)
	root.add_child(_guard_bar)
	# dash pip under the bars: fills back up as the dash recharges
	_dash_pip = DashPip.new()
	_dash_pip.position = Vector2(146, 84)
	_dash_pip.size = Vector2(150, 34)
	root.add_child(_dash_pip)
	_charges = ChargePips.new()
	_charges.position = Vector2(146, 84)
	_charges.size = Vector2(60, 34)
	_charges.visible = false
	root.add_child(_charges)
	_role_name = Label.new()
	_skills = Label.new()
	for badge in [_role_name,_skills]:
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_size_override("font_size",19)
		badge.add_theme_color_override("font_outline_color",Color("241c31"))
		badge.add_theme_constant_override("outline_size",6)
		root.add_child(badge)
	_role_name.position = Vector2(147,10)
	_skills.position = Vector2(147,114)

	# --- Shiori companion frame (docked below hero frame; hidden when inactive or F3 open)
	_shiori_frame = Control.new()
	_shiori_frame.position = Vector2(28, 166)
	_shiori_frame.size = Vector2(248, 46)
	_shiori_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shiori_frame.visible = false
	root.add_child(_shiori_frame)
	_shiori_portrait = ShioriPortrait.new()
	_shiori_portrait.position = Vector2(0, 4)
	_shiori_portrait.size = Vector2(38, 38)
	_shiori_frame.add_child(_shiori_portrait)
	_shiori_label = Label.new()
	_shiori_label.position = Vector2(46, 0)
	_shiori_label.size = Vector2(202, 18)
	_shiori_label.text = "SHIORI"
	_shiori_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shiori_label.add_theme_font_size_override("font_size", 14)
	_shiori_label.add_theme_color_override("font_color", SHIORI_JADE)
	_shiori_label.add_theme_color_override("font_outline_color", Color("0f2d22"))
	_shiori_label.add_theme_constant_override("outline_size", 5)
	_shiori_frame.add_child(_shiori_label)
	_shiori_bar = Bar.new()
	_shiori_bar.position = Vector2(46, 20)
	_shiori_bar.size = Vector2(196, 12)
	_shiori_bar.fill = SHIORI_JADE
	_shiori_frame.add_child(_shiori_bar)
	_shiori_cast_bar = ShioriCastBar.new()
	_shiori_cast_bar.position = Vector2(46, 36)
	_shiori_cast_bar.size = Vector2(130, 4)
	_shiori_cast_bar.visible = false
	_shiori_frame.add_child(_shiori_cast_bar)
	_shiori_emerg_pip = EmergencyPip.new()
	_shiori_emerg_pip.position = Vector2(186, 33)
	_shiori_emerg_pip.size = Vector2(56, 12)
	_shiori_frame.add_child(_shiori_emerg_pip)
	# her speech, under the frame, only while her overhead line is off screen
	_shiori_line_panel = BarkScene.instantiate()
	_shiori_line_panel.visible = false
	root.add_child(_shiori_line_panel)
	_shiori_line = _shiori_line_panel.get_node("Line")

	# --- combo (right)
	_combo_label = Label.new()
	_combo_label.position = Vector2(1560, 360)
	_combo_label.size = Vector2(320, 120)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label.pivot_offset = Vector2(320, 60)
	var ls := LabelSettings.new()
	ls.font_size = 64
	ls.font_color = Color(1.0, 0.92, 0.95)
	ls.outline_size = 14
	ls.outline_color = Color(0.45, 0.08, 0.2)
	_combo_label.label_settings = ls
	_combo_label.visible = false
	root.add_child(_combo_label)

	# --- monster bar (top-centre)
	_mon_panel = Control.new()
	_mon_panel.position = Vector2(960 - 260, 26)
	_mon_panel.size = Vector2(520, 60)
	_mon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_mon_panel)
	_mon_name = Label.new()
	_mon_name.text = "Hooded Cultist"
	_mon_name.size = Vector2(520, 28)
	_mon_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mls := LabelSettings.new()
	mls.font_size = 24
	mls.font_color = Color(0.97, 0.93, 1.0)
	mls.outline_size = 8
	mls.outline_color = Color(0.2, 0.08, 0.25)
	_mon_name.label_settings = mls
	_mon_panel.add_child(_mon_name)
	_mon_bar = Bar.new()
	_mon_bar.position = Vector2(0, 32)
	_mon_bar.size = Vector2(520, 18)
	_mon_bar.fill = MON_COLOR
	_mon_panel.add_child(_mon_bar)

	# --- death prompt
	_death_panel = Control.new()
	_death_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_panel.visible = false
	root.add_child(_death_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.12, 0.05, 0.16, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_panel.add_child(dim)
	var dl := Label.new()
	dl.text = "You fell\n[ Enter / F5 ] restart"
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.position = Vector2(0, 420)
	dl.size = Vector2(1920, 200)
	var dls := LabelSettings.new()
	dls.font_size = 56
	dls.font_color = Color(1, 0.93, 0.97)
	dls.outline_size = 14
	dls.outline_color = Color(0.3, 0.05, 0.18)
	dl.label_settings = dls
	_death_panel.add_child(dl)

	# --- short notes (quick-tune keys), under the monster bar
	_note = Label.new()
	_note.position = Vector2(0, 104)
	_note.size = Vector2(1920, 40)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var nls := LabelSettings.new()
	nls.font_size = 26
	nls.font_color = Color(1.0, 0.96, 0.88)
	nls.outline_size = 8
	nls.outline_color = Color(0.25, 0.1, 0.2)
	_note.label_settings = nls
	_note.modulate.a = 0.0
	root.add_child(_note)
	Game.note_posted.connect(func(text: String) -> void:
		_note.text = text
		_note_t = 2.0)

	# --- weapon awakening banner (Boss 1 Phase 2)
	_awaken_banner = Label.new()
	_awaken_banner.position = Vector2(0, 152)
	_awaken_banner.size = Vector2(1920, 56)
	_awaken_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_awaken_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var als := LabelSettings.new()
	als.font_size = 34
	als.font_color = Color(1.0, 0.88, 0.45)
	als.outline_size = 10
	als.outline_color = Color(0.26, 0.12, 0.06)
	_awaken_banner.label_settings = als
	_awaken_banner.modulate.a = 0.0
	root.add_child(_awaken_banner)

	add_sibling.call_deferred(preload("res://scripts/ui/movement_lab.gd").new())
	add_sibling.call_deferred(preload("res://scripts/ui/controls_panel.gd").new())  # H
	_bind.call_deferred()
	_add_stats_panel.call_deferred()


## Deferred: by then the arena has joined its group, whatever the node order.
func _add_stats_panel() -> void:
	if get_tree().get_first_node_in_group("combat_arena"):
		add_sibling(preload("res://scripts/ui/arena_stats_panel.gd").new())
		add_sibling(preload("res://scripts/ui/monster_spawner.gd").new())  # T


func _bind() -> void:
	hero = get_tree().get_first_node_in_group("hero") as Hero
	if hero:
		hero.combo_changed.connect(_on_combo)
		hero.dashed.connect(func() -> void: _dash_pip.used())
		hero.weapon_awakened_changed.connect(_on_weapon_awakened)
		hero.status_changed.connect(_update_burn_badge)
		_hp_bar.snap(hero.hp / hero.max_hp)
		_update_burn_badge()
	var boss := get_tree().get_first_node_in_group("boss") as Monster
	set_target(boss if boss else get_tree().get_first_node_in_group("enemy") as Monster)


func set_target(m: Monster) -> void:
	if monster and is_instance_valid(monster) and monster.respawned.is_connected(_on_target_respawned):
		monster.respawned.disconnect(_on_target_respawned)
	monster = m
	if monster == null or not is_instance_valid(monster):
		_mon_panel.visible = false
		return
	_mon_panel.visible = true
	if monster is BossScript:
		var b: Variant = monster
		_mon_name.text = String(b.boss_display_name())
		_mon_bar.fill = BOSS_COLOR
		_mon_bar.notch = float(b.phase2_hp_frac())
	else:
		_mon_name.text = str(monster.get_meta("kind_label", "Hooded Cultist"))
		_mon_bar.fill = MON_COLOR
		_mon_bar.notch = -1.0
	_mon_bar.snap(monster.hp / maxf(monster.max_hp, 1.0))
	if not monster.respawned.is_connected(_on_target_respawned):
		monster.respawned.connect(_on_target_respawned)


func _on_target_respawned() -> void:
	_mon_bar.snap(1.0)


func _on_weapon_awakened(awakened: bool) -> void:
	if awakened:
		_awaken_banner.text = "WEAPON AWAKENED   (+15% ATK)"
		_awaken_t = 2.6
	else:
		_awaken_t = 0.0
		_awaken_banner.modulate.a = 0.0


func _process(_delta: float) -> void:
	if _note_t > 0.0:
		_note_t = maxf(_note_t - _delta, 0.0)
		_note.modulate.a = clampf(_note_t / 0.4, 0.0, 1.0)
	if _awaken_t > 0.0:
		_awaken_t = maxf(_awaken_t - _delta, 0.0)
		_awaken_banner.modulate.a = clampf(_awaken_t / 0.5, 0.0, 1.0)
	var now := Time.get_ticks_usec()
	var dt := 0.0 if _last_us == 0 else minf((now - _last_us) / 1_000_000.0, 0.1)
	_last_us = now
	if hero:
		_hp_bar.set_value(hero.hp / hero.max_hp)
		_update_burn_badge()
		var shield := hero.has_shield_equipped()  # no shield, no block (D103)
		_guard_bar.visible = shield
		var color := [Color.WHITE,Color("f6dfc5"),Color("ffda88"),Hero.ICE][hero.role] as Color
		if _role_name.get_theme_color("font_color") != color:
			_role_name.add_theme_color_override("font_color",color)
			_skills.add_theme_color_override("font_color",color)
		var base_name: String = ["","01   WANDERER","02   GUARDIAN","03   DUELIST"][hero.role]
		_role_name.text = base_name + ("   ★ AWAKENED" if hero.weapon_awakened and hero.role != Hero.Role.FISTS else "")
		var hint := "1 Wanderer   ·   2 Guardian   ·   3 Duelist     |     WASD move   ·   LMB attack   ·   Space evade   ·   H controls   ·   F3 stats   ·   T spawn   ·   B boss   ·   N shiori"
		var rush := "Ready" if hero.rush_cd <= 0 else "%.1fs" % hero.rush_cd
		match hero.role:
			Hero.Role.FISTS:
				_skills.text = "LMB   Fist Combo: right, left, rising finish"
			Hero.Role.LANCER:
				var aegis := "Ready FAST" if hero.combo_q_ready() else "Ready"
				if hero.counter_cd > 0.0: aegis = "%.1fs" % hero.counter_cd
				var roar := "Ready" if hero.r_cd <= 0.0 else "%.1fs" % hero.r_cd
				_skills.text = "Q  Shieldquake   %s    E  Breakthrough   %s\nR  Guardian's Roar   %s    RMB  Guard" % [aegis, rush, roar]
			Hero.Role.SWORDSMAN:
				var q := ("Ready FAST" if hero.combo_q_ready() else "Ready") if hero.crescent_cd <= 0 else "%.1fs" % hero.crescent_cd
				var sweep := "Ready" if hero.r_cd <= 0 else "%.1fs" % hero.r_cd
				if hero.r_cd <= 0.0 and hero.reserve.mp < hero.flow.spin_cost: sweep = "Low MP"
				_skills.text = "Q  Crystal Flurry   %s    E  Passing Cut   %s\nR  Blade Spiral   %s    MP  %d" % [q, rush, sweep, roundi(hero.reserve.mp)]
		if _hint.text != hint:
			_hint.text = hint
		_guard_bar.set_state(hero.guard_meter / maxf(hero.guard_max, 0.01), hero.guard_broken,
				Game.tuning.guard_reblock_frac)
		var caption: String = ["","SPACE  roll","SPACE  step back","SPACE  dash"][hero.role]
		var cooling := hero.dash_cooldown_frac()
		var pips := hero.role == Hero.Role.SWORDSMAN
		if pips:
			_charges.set_state(hero.rolls, hero.max_rolls(), 1.0 - hero.roll_wait() / hero.roll_period())
			caption = "SPACE  dash  %d/%d" % [hero.rolls, hero.max_rolls()]
			if hero.roll_wait() > 0.0:
				caption += "   %.1fs" % (ceilf(hero.roll_wait() * 10.0) * 0.1)
		elif hero.roll_wait() > 0.0:
			caption += "   %.1fs" % (ceilf(hero.roll_wait() * 10.0) * 0.1)
		_charges.visible = pips
		if _dash_pip.bar_hidden != pips:
			_dash_pip.bar_hidden = pips
			_dash_pip.queue_redraw()
		if _dash_pip.caption != caption:
			_dash_pip.caption = caption
			_dash_pip.queue_redraw()
		_dash_pip.cooldown = cooling
		var dead := hero.state == Hero.State.DEAD
		if dead:
			_death_t += dt
		else:
			_death_t = 0.0
		_death_panel.visible = dead and _death_t > 0.9
		_death_panel.modulate.a = clampf((_death_t - 0.9) / 0.5, 0.0, 1.0)
	if monster == null or not is_instance_valid(monster):
		var boss := get_tree().get_first_node_in_group("boss") as Monster
		var next := boss if boss else get_tree().get_first_node_in_group("enemy") as Monster
		if next != monster:
			set_target(next)
	if monster and is_instance_valid(monster):
		if monster is BossScript:
			var bn := String(monster.call("boss_display_name"))
			if _mon_name.text != bn:
				_mon_name.text = bn
		_mon_bar.set_value(monster.hp / maxf(monster.max_hp, 1.0))
		_mon_panel.modulate.a = 0.35 if monster.state == Monster.State.DEAD else 1.0
	_hp_bar.tick(dt)
	_mon_bar.tick(dt)
	_shiori_bar.tick(dt)
	_dash_pip.tick(dt)
	_update_shiori_hud()
	if _combo_pop > 0.0:
		_combo_pop = maxf(_combo_pop - dt * 5.0, 0.0)
		_combo_label.scale = Vector2.ONE * (1.0 + 0.35 * _combo_pop)


func _on_combo(count: int) -> void:
	_combo_label.visible = count >= 2
	if count >= 2:
		_combo_label.text = "%d HITS" % count
		_combo_pop = 1.0


func _update_burn_badge() -> void:
	if _burn_badge == null:
		return
	if hero == null or not is_instance_valid(hero) or not hero.has_burn():
		_burn_badge.set_burn(0.0)
	else:
		_burn_badge.set_burn(hero.burn_time)


func _update_shiori_hud() -> void:
	if shiori == null or not is_instance_valid(shiori) or not shiori.is_in_group("shiori"):
		shiori = get_tree().get_first_node_in_group("shiori") as CharacterBody3D
		if shiori:
			_shiori_bar.snap(float(shiori.get("spirit_hp")) / maxf(float(shiori.get("max_spirit")), 1.0))
	var f3 := get_tree().get_first_node_in_group("arena_stats_panel")
	var f3_open := f3 != null and bool(f3.visible)
	_shiori_frame.visible = shiori != null and not f3_open
	_update_shiori_line(f3_open)
	if not _shiori_frame.visible:
		return
	var s: Variant = shiori
	var dispersed: bool = int(s.state) == ShioriScript.State.DISPERSED
	_shiori_portrait.set_dim(dispersed)
	_shiori_bar.fill = SHIORI_REFORM if dispersed else SHIORI_JADE
	_shiori_bar.set_value(float(s.spirit_hp) / maxf(float(s.max_spirit), 1.0))
	if dispersed:
		_shiori_label.text = "SHIORI  ·  REFORMING %.1fs" % float(s.reform_left)
		_shiori_label.add_theme_color_override("font_color", SHIORI_REFORM)
	elif float(s.under_attack_t) > 0.0:
		_shiori_label.text = "SHIORI  ·  UNDER ATTACK"
		_shiori_label.add_theme_color_override("font_color", SHIORI_WARN)
	else:
		_shiori_label.text = "SHIORI"
		_shiori_label.add_theme_color_override("font_color", SHIORI_JADE)
	_shiori_cast_bar.visible = bool(s.is_casting())
	if _shiori_cast_bar.visible:
		_shiori_cast_bar.set_progress(float(s.cast_progress()), s.cast_kind == &"emergency")
	_shiori_emerg_pip.set_ready(float(s.emergency_ready_frac()))


## One speech line: over her head while that is on screen, else here. Her own timer runs
## it either way, so moving across the screen edge never restarts or repeats a line.
func _update_shiori_line(f3_open: bool) -> void:
	var s: Variant = shiori
	var left := 0.0 if shiori == null else float(s.bark_time_left())
	var off := false
	if left > 0.0 and visible and not f3_open:
		var cam := get_viewport().get_camera_3d()
		if cam:
			var at: Vector3 = s.bark_anchor()
			off = cam.is_position_behind(at) \
					or not get_viewport().get_visible_rect().grow(-30.0).has_point(cam.unproject_position(at))
	if shiori != null:
		s.set_bark_in_hud(off)
	_shiori_line_panel.visible = off
	if not off:
		return
	var line := String(s.last_bark)
	var width := minf(346.0, get_viewport().get_visible_rect().size.x - 56.0)
	if _shiori_line.text != line or _shiori_line_panel.size.x != width:
		_shiori_line.text = line
		_shiori_line.size.x = width - 26.0
		_shiori_line_panel.size = Vector2(width,
				maxf(82.0, _shiori_line.position.y + _shiori_line.get_line_count() * _shiori_line.get_line_height() + 8.0))
	_shiori_line_panel.modulate.a = clampf(left / ShioriScript.BARK_FADE, 0.0, 1.0)


# ================================================================ widgets
## Bar with a ghost: the ghost holds the old value briefly, then drains toward the real one.
class Bar extends Control:
	var fill := Color.RED
	var value := 1.0
	var ghost := 1.0
	var notch := -1.0
	var _hold := 0.0
	var _sb := {}  # colour key -> StyleBoxFlat, built once (no per-draw allocation)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func snap(v: float) -> void:
		value = v
		ghost = v
		queue_redraw()

	func set_value(v: float) -> void:
		v = clampf(v, 0.0, 1.0)
		if v < value:
			_hold = 0.45
		if v > ghost:
			ghost = v
		if v != value:
			value = v
			queue_redraw()

	func tick(dt: float) -> void:
		if _hold > 0.0:
			_hold -= dt
		elif ghost > value:
			ghost = move_toward(ghost, value, dt * 0.9)
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var rad := size.y * 0.5
		_rounded(r.grow(3), Color(0.12, 0.07, 0.14, 0.85), rad + 3)
		_rounded(r, Color(0.24, 0.17, 0.27, 1.0), rad)
		if ghost > 0.001:
			_rounded(Rect2(Vector2.ZERO, Vector2(size.x * ghost, size.y)), Color(1.0, 0.95, 0.85, 0.9), rad)
		if value > 0.001:
			_rounded(Rect2(Vector2.ZERO, Vector2(size.x * value, size.y)), fill, rad)
			_rounded(Rect2(Vector2(4, 3), Vector2(maxf(size.x * value - 8, 0), size.y * 0.3)), Color(1, 1, 1, 0.22), rad * 0.4)
		if notch > 0.0 and notch < 1.0:
			draw_rect(Rect2(Vector2(size.x * notch - 1.5, -2.0), Vector2(3.0, size.y + 4.0)), Color(1.0, 0.88, 0.45, 0.95))

	func _rounded(r: Rect2, c: Color, rad: float) -> void:
		var key := c.to_rgba32() ^ (int(rad) << 1)
		var sb: StyleBoxFlat = _sb.get(key)
		if sb == null:
			sb = StyleBoxFlat.new()
			sb.bg_color = c
			sb.set_corner_radius_all(int(rad))
			_sb[key] = sb
		draw_style_box(sb, r)


## Guard meter: how much the shield can still take. After a break it turns amber, with a
## notch where blocking comes back.
class GuardBar extends Control:
	var value := 1.0
	var broken := false
	var mark := 0.3

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_state(v: float, is_broken: bool, reblock_at: float) -> void:
		v = clampf(v, 0.0, 1.0)
		if v != value or is_broken != broken or reblock_at != mark:
			value = v
			broken = is_broken
			mark = reblock_at
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r.grow(2), Color(0.12, 0.07, 0.14, 0.85))
		draw_rect(r, Color(0.24, 0.17, 0.27))
		if value > 0.001:
			draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * value, size.y)), GUARD_BROKEN_COLOR if broken else GUARD_COLOR)
		if broken:
			draw_rect(Rect2(Vector2(size.x * clampf(mark, 0.0, 1.0) - 1.0, -1), Vector2(2, size.y + 2)), Color(1, 0.95, 0.85))


## Dash readiness: a capsule pip that empties when used and refills over the cooldown,
## with a "SPACE  roll" caption. Flashes when it becomes ready again.
class DashPip extends Control:
	var caption := "SPACE  roll"
	var bar_hidden := false  ## the Swordsman shows charge pips in the bar's place
	var cooldown := 0.0  # 1 = just used, 0 = ready
	var _flash := 0.0
	var _was_ready := true
	var _drawn := Vector2(-1, -1)
	var _sb_bg: StyleBoxFlat
	var _sb_fill: StyleBoxFlat
	var _sb_wait: StyleBoxFlat

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sb_bg = _box(Color(0.12, 0.07, 0.14, 0.85))
		_sb_fill = _box(Color(0.98, 0.9, 0.62))
		_sb_wait = _box(Color(0.5, 0.45, 0.55))

	func _box(c: Color) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(8)
		return sb

	func used() -> void:
		_was_ready = false

	func tick(dt: float) -> void:
		var ready := cooldown <= 0.001
		if ready and not _was_ready:
			_flash = 1.0
		_was_ready = ready
		_flash = maxf(_flash - dt * 4.0, 0.0)
		var st := Vector2(snappedf(cooldown, 0.01), snappedf(_flash, 0.05))
		if st != _drawn:
			_drawn = st
			queue_redraw()

	func _draw() -> void:
		if not bar_hidden:
			var bar := Rect2(Vector2(0, 4), Vector2(56, 16))
			draw_style_box(_sb_bg, bar.grow(3))
			var u := 1.0 - cooldown
			if u > 0.001:
				draw_style_box(_sb_fill if cooldown <= 0.001 else _sb_wait, Rect2(bar.position, Vector2(bar.size.x * u, bar.size.y)))
			if _flash > 0.0:
				draw_rect(bar.grow(2), Color(1, 1, 1, 0.6 * _flash), false, 2.0)
		var font := ThemeDB.fallback_font
		draw_string_outline(font, Vector2(66, 19), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0.2, 0.1, 0.22))
		draw_string(font, Vector2(66, 19), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.95, 1))


## One pip per roll charge; the next one to return fills as it recharges.
class ChargePips extends Control:
	var _have := 0
	var _most := 0
	var _next := 0.0

	func set_state(have: int, most: int, progress: float) -> void:
		var next := clampf(progress, 0.0, 1.0) if have < most else 0.0
		if have == _have and most == _most and is_equal_approx(next, _next):
			return
		_have = have
		_most = most
		_next = next
		queue_redraw()

	func _draw() -> void:
		var w := 58.0 / maxi(_most, 1)
		for i in _most:
			var r := Rect2(i * w, 8, w - 5.0, 12)
			draw_rect(r.grow(2), Color(0.2, 0.1, 0.22))
			if i < _have:
				draw_rect(r, Color("74e9ff"))
			elif i == _have:
				draw_rect(Rect2(r.position, Vector2(r.size.x * _next, r.size.y)), Color("3a7f99"))


## Portrait placeholder: a tiny drawn chibi face (silver hair, red scarf).
class Portrait extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		draw_circle(c, r + 4, Color(0.12, 0.07, 0.14, 0.9))
		draw_circle(c, r, Color(0.36, 0.3, 0.5))
		draw_circle(c + Vector2(0, 30), r * 0.55, Color(0.78, 0.2, 0.17))  # scarf
		draw_circle(c + Vector2(0, 2), r * 0.52, Color(0.98, 0.86, 0.78))  # face
		draw_circle(c + Vector2(0, -14), r * 0.56, Color(0.9, 0.9, 0.94))  # hair
		draw_rect(Rect2(c + Vector2(-r * 0.4, -6), Vector2(r * 0.8, 22)), Color(0.98, 0.86, 0.78))
		draw_circle(c + Vector2(-11, 8), 4.5, Color(0.55, 0.32, 0.1))
		draw_circle(c + Vector2(11, 8), 4.5, Color(0.55, 0.32, 0.1))


## Compact 38x38 Shiori companion portrait badge (pale shrine hood & jade rim).
class ShioriPortrait extends Control:
	var _dim := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_dim(d: bool) -> void:
		if d != _dim:
			_dim = d
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		var rim := Color(0.58, 0.55, 0.68, 0.85) if _dim else Color(0.37, 0.91, 0.61, 0.95)
		draw_circle(c, r + 2.0, Color(0.06, 0.16, 0.12, 0.92))
		draw_circle(c, r, rim)
		draw_circle(c, r - 2.0, Color(0.16, 0.24, 0.24) if _dim else Color(0.14, 0.28, 0.25))
		var hood := Color(0.72, 0.74, 0.78, 0.7) if _dim else Color(0.92, 0.98, 0.95, 1.0)
		draw_circle(c + Vector2(0, 1), r * 0.58, hood)
		draw_circle(c + Vector2(0, 3), r * 0.40, Color(0.95, 0.88, 0.84, 0.75 if _dim else 1.0))


## Thin 130x4 jade cast progress bar shown while Shiori is channeling.
class ShioriCastBar extends Control:
	var _p := 0.0
	var _emerg := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_progress(p: float, emergency: bool) -> void:
		p = clampf(p, 0.0, 1.0)
		if not is_equal_approx(p, _p) or emergency != _emerg:
			_p = p
			_emerg = emergency
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.18, 0.14, 0.85))
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _p, size.y)),
				Color(0.55, 1.0, 0.75) if _emerg else Color(0.37, 0.91, 0.61))


## Micro indicator for Shiori's 40% Emergency Mend readiness (20 s CD).
class EmergencyPip extends Control:
	var _ready_frac := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_ready(frac: float) -> void:
		frac = clampf(frac, 0.0, 1.0)
		if absf(frac - _ready_frac) > 0.01:
			_ready_frac = frac
			queue_redraw()

	func _draw() -> void:
		var c := Vector2(6, 6)
		var ready := _ready_frac >= 0.999
		draw_circle(c, 5.0, Color(0.08, 0.18, 0.14, 0.9))
		draw_circle(c, 3.6, Color(0.55, 1.0, 0.75) if ready else Color(0.28, 0.48, 0.40))
		if not ready:
			draw_arc(c, 4.4, -PI * 0.5, -PI * 0.5 + TAU * _ready_frac, 16, Color(0.55, 1.0, 0.75, 0.85), 1.5)
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(14, 10), "40%", HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
				Color(0.75, 1.0, 0.86) if ready else Color(0.55, 0.68, 0.62))


## Compact hero status_burn badge (ember crimson — distinct from crit gold, Guardian white,
## Duelist ice, and Shiori jade). Shows remaining burn seconds and hides when cleansed/expired.
class BurnBadge extends Control:
	const BG := Color(0.20, 0.04, 0.04, 0.92)
	const BORDER := Color("ff3b1f")
	const FLAME_OUTER := Color("ff4426")
	const FLAME_INNER := Color("ff7a5c")
	const TEXT_COLOR := Color("ff9b85")
	var remaining := 0.0
	var badge_text := ""
	var _shown_tenths := -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_burn(secs: float) -> void:
		if secs <= 0.0:
			remaining = 0.0
			badge_text = ""
			_shown_tenths = -1
			if visible:
				visible = false
			return
		remaining = secs
		var tenths := maxi(1, int(ceil(secs * 10.0)))
		if not visible or tenths != _shown_tenths:
			_shown_tenths = tenths
			badge_text = "%.1fs" % (float(tenths) * 0.1)
			visible = true
			queue_redraw()

	func _draw() -> void:
		if not visible:
			return
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, BG)
		draw_rect(r, BORDER, false, 2.0)
		# Crisp crimson flame silhouette on the left (zero yellow/gold)
		var outer := PackedVector2Array([
			Vector2(14, 5), Vector2(20, 14), Vector2(18, 22),
			Vector2(14, 24), Vector2(10, 22), Vector2(8, 14),
		])
		var inner := PackedVector2Array([
			Vector2(14, 11), Vector2(17, 17), Vector2(14, 21), Vector2(11, 17),
		])
		draw_colored_polygon(outer, FLAME_OUTER)
		draw_colored_polygon(inner, FLAME_INNER)
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(26, 19), badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT_COLOR)
