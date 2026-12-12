extends CanvasLayer
## Combat HUD, built in code (no art needed): portrait placeholder, HP / MP bars
## with ghost bars, radial cooldown icons for Q/E/R, combo counter, monster bar
## with ghost bar, death prompt. Animates in REAL time (ignores hit stop / slow motion).

const SKILL_KEYS := ["Q", "E", "R"]
const SKILL_NAMES := ["Crescent", "Dash", "Burst"]
const HP_COLOR := Color(0.9, 0.22, 0.3)
const MP_COLOR := Color(0.45, 0.4, 1.0)
const MON_COLOR := Color(0.62, 0.26, 0.95)

var hero: Hero
var monster: Monster
var _hp_bar: Bar
var _mp_bar: Bar
var _mon_bar: Bar
var _mon_panel: Control
var _icons: Array[SkillIcon] = []
var _combo_label: Label
var _combo_pop := 0.0
var _death_panel: Control
var _death_t := 0.0
var _last_us := 0


func _ready() -> void:
	layer = 10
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
	_mp_bar = Bar.new()
	_mp_bar.position = Vector2(146, 76)
	_mp_bar.size = Vector2(290, 16)
	_mp_bar.fill = MP_COLOR
	root.add_child(_mp_bar)

	# --- skills (bottom-centre)
	for i in 3:
		var ic := SkillIcon.new()
		ic.key = SKILL_KEYS[i]
		ic.label = SKILL_NAMES[i]
		ic.size = Vector2(92, 92)
		ic.position = Vector2(960 - 46 + (i - 1) * 118, 1080 - 178)
		root.add_child(ic)
		_icons.append(ic)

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
	var mname := Label.new()
	mname.text = "Hooded Cultist"
	mname.size = Vector2(520, 28)
	mname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mls := LabelSettings.new()
	mls.font_size = 24
	mls.font_color = Color(0.97, 0.93, 1.0)
	mls.outline_size = 8
	mls.outline_color = Color(0.2, 0.08, 0.25)
	mname.label_settings = mls
	_mon_panel.add_child(mname)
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

	_bind.call_deferred()


func _bind() -> void:
	hero = get_tree().get_first_node_in_group("hero") as Hero
	monster = get_tree().get_first_node_in_group("enemy") as Monster
	if hero:
		hero.combo_changed.connect(_on_combo)
		hero.skill_denied.connect(func(slot: int) -> void: _icons[slot].deny())
		hero.skill_used.connect(func(slot: int) -> void: _icons[slot].flash())
		_hp_bar.snap(hero.hp / hero.max_hp)
		_mp_bar.snap(hero.mp / hero.max_mp)
	if monster:
		_mon_bar.snap(1.0)
		monster.respawned.connect(func() -> void: _mon_bar.snap(1.0))


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := 0.0 if _last_us == 0 else minf((now - _last_us) / 1_000_000.0, 0.1)
	_last_us = now
	if hero:
		_hp_bar.set_value(hero.hp / hero.max_hp)
		_mp_bar.set_value(hero.mp / hero.max_mp)
		for i in 3:
			var cd := hero.skill_cooldown(i)
			_icons[i].cooldown = hero.skill_cd[i] / maxf(cd, 0.01)
			_icons[i].affordable = hero.mp >= hero.skill_cost(i)
		var dead := hero.state == Hero.State.DEAD
		if dead:
			_death_t += dt
		else:
			_death_t = 0.0
		_death_panel.visible = dead and _death_t > 0.9
		_death_panel.modulate.a = clampf((_death_t - 0.9) / 0.5, 0.0, 1.0)
	if monster:
		_mon_bar.set_value(monster.hp / monster.max_hp)
		_mon_panel.modulate.a = 0.35 if monster.state == Monster.State.DEAD else 1.0
	for b in [_hp_bar, _mp_bar, _mon_bar]:
		b.tick(dt)
	for ic in _icons:
		ic.tick(dt)
	if _combo_pop > 0.0:
		_combo_pop = maxf(_combo_pop - dt * 5.0, 0.0)
		_combo_label.scale = Vector2.ONE * (1.0 + 0.35 * _combo_pop)


func _on_combo(count: int) -> void:
	_combo_label.visible = count >= 2
	if count >= 2:
		_combo_label.text = "%d HITS" % count
		_combo_pop = 1.0


# ================================================================ widgets
## Bar with a ghost: the ghost holds the old value briefly, then drains toward the real one.
class Bar extends Control:
	var fill := Color.RED
	var value := 1.0
	var ghost := 1.0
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

	func _rounded(r: Rect2, c: Color, rad: float) -> void:
		var key := c.to_rgba32() ^ (int(rad) << 1)
		var sb: StyleBoxFlat = _sb.get(key)
		if sb == null:
			sb = StyleBoxFlat.new()
			sb.bg_color = c
			sb.set_corner_radius_all(int(rad))
			_sb[key] = sb
		draw_style_box(sb, r)


## Round skill icon with a radial cooldown sweep, key letter, shake when denied.
class SkillIcon extends Control:
	var key := "Q"
	var label := ""
	var cooldown := 0.0  # 1 = just used, 0 = ready
	var affordable := true
	var _shake := 0.0
	var _flash := 0.0
	var _pts := PackedVector2Array()
	var _drawn := Vector3(-1, -1, -1)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pts.resize(34)

	func deny() -> void:
		_shake = 1.0

	func flash() -> void:
		_flash = 1.0

	func tick(dt: float) -> void:
		_shake = maxf(_shake - dt * 3.0, 0.0)
		_flash = maxf(_flash - dt * 4.0, 0.0)
		var state := Vector3(snappedf(cooldown, 0.005), _shake + _flash, 1.0 if affordable else 0.0)
		if state != _drawn:
			_drawn = state
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5 + Vector2(sin(_shake * 40.0) * 7.0 * _shake, 0)
		var r := size.x * 0.5
		draw_circle(c, r + 4, Color(0.12, 0.07, 0.14, 0.9))
		var base := Color(0.55, 0.16, 0.3) if affordable else Color(0.3, 0.27, 0.35)
		draw_circle(c, r, base)
		draw_circle(c, r * 0.78, base.lightened(0.15))
		if cooldown > 0.001:
			_pts[0] = c
			for s in 33:
				var a := -PI * 0.5 + TAU * cooldown * float(s) / 32.0
				_pts[s + 1] = c + Vector2(cos(a), sin(a)) * r
			draw_colored_polygon(_pts, Color(0.05, 0.02, 0.08, 0.65))
		if _flash > 0.0:
			draw_circle(c, r, Color(1, 0.9, 0.95, 0.6 * _flash))
		var font := ThemeDB.fallback_font
		draw_string(font, c + Vector2(-r, 14), key, HORIZONTAL_ALIGNMENT_CENTER, r * 2, 40, Color(1, 0.96, 0.98))
		draw_string_outline(font, c + Vector2(-r - 20, r + 30), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2 + 40, 20, 6, Color(0.2, 0.1, 0.22))
		draw_string(font, c + Vector2(-r - 20, r + 30), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2 + 40, 20, Color(1.0, 0.95, 1.0))
		if not affordable:
			draw_arc(c, r + 1, 0, TAU, 40, Color(0.45, 0.6, 1.0, 0.8), 3.0)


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
