class_name ChainPrompt
extends Control
## The combo hint (D141, D171): when a combo opens, its skill shows with the key to press and a bar
## draining with the time left; greyed, with a sweep and the seconds, while it cools down. The combo
## button (Space) casts what it shows. Two of these are on the HUD: the "Available combos" card over
## the skill bar, and a small tile beside the hero, where the eyes are (Game.chain_prompt_mode: both,
## only the card, or neither). It reads the hero's own windows, so it cannot drift from them, and runs
## on real time, so hit-stop never freezes it.

const SIZE := Vector2(72, 72)
const CARD_AT := Vector2(960, 826)
const CARD_SIZE := Vector2(404, 116)
const TITLE := "Available combos"
const TITLE_RISE := 15.0  ## how far the title's plate stands over the card's top edge
const OTS_OFFSET := Vector2(116, 42)  ## from the screen's middle, right of the crosshair
const ISO_OFFSET := Vector2(90, 16)  ## from the hero's chest on screen, clear of the bar over an enemy behind him
const SAFE := Rect2(160, 220, 1600, 520)  ## clear of the bars at the top and of the card
## What the combo gives: on the card, and short, over the tile.
const GAINS := {&"shield_bash": ["Counter", "Counter"], &"shieldquake": ["Fast", "Fast"], &"blade_spiral": ["Half CD", "½ CD"]}
const POP_TIME := 0.09
const BUMP_TIME := 0.10
const SHINE_TIME := 0.45  ## a light runs over the card as it lights up

enum Leave { NONE, TAKEN, EXPIRED, CLEARED }
const LEAVE_TIMES := [0.0, 0.11, 0.12, 0.05]
const LEAVE_SCALES := [1.0, 1.18, 0.9, 1.0]

var card := false  ## the card over the skill bar; else the tile beside the hero
## What is on it; the tests read these.
var skill: StringName = &""
var cd_left := 0.0
var blocked := ""  ## why it can't be cast, other than its cooldown
var window_left := 0.0
var leaving := Leave.NONE

var _cd_total := 0.0
var _window_max := 1.0
var _key := ""
var _combo_key := ""
var _anim := 0.0
var _bump := 1.0
var _shine := 1.0
var _clock := 0.0
var _pulse := 1.0
var _taken := false
var _at := Vector2.ZERO
var _drawn := []


func _init(as_card := false) -> void:
	card = as_card
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = CARD_SIZE if card else SIZE
	visible = false


## The hero cast something the prompt was offering.
func taken(_id: StringName) -> void:
	_taken = true


## The tile's middle on screen.
func centre() -> Vector2:
	return position + size * 0.5


func tick(hero: Hero, dt: float, suppressed: bool) -> void:
	var off := Game.chain_prompt_mode == "off" or (not card and Game.chain_prompt_mode != "hero")
	var hidden_state := hero.state in [Hero.State.DEAD, Hero.State.HURT, Hero.State.GUARD_BREAK]
	var next: StringName = &"" if off or suppressed or hidden_state else hero.chain_skill()
	if off or suppressed:
		_drop()
		return
	_clock += dt
	if next != &"":
		if next != skill or leaving != Leave.NONE:
			_open(hero, next)
		_read(hero)
	elif skill != &"" and leaving == Leave.NONE:
		# why it went: cast, ran out, or cut off by a hit, a swing, the guard or a class switch
		leaving = Leave.TAKEN if _taken else (Leave.EXPIRED if window_left <= dt + 0.02 else Leave.CLEARED)
		_anim = 0.0
	_taken = false
	if skill == &"":
		return
	_anim += dt
	_bump = minf(_bump + dt / BUMP_TIME, 1.0)
	if _shine < 1.0:
		_shine = minf(_shine + dt / SHINE_TIME, 1.0)
		queue_redraw()
	var grow := 1.0
	var alpha := 1.0
	if leaving != Leave.NONE:
		var u := _anim / float(LEAVE_TIMES[leaving])
		if u >= 1.0:
			_drop()
			return
		grow = lerpf(1.0, float(LEAVE_SCALES[leaving]), u)
		alpha = 1.0 - u
	elif _anim < POP_TIME:
		var u := _anim / POP_TIME
		grow = lerpf(0.9 if card else 0.78, 1.03 if card else 1.08, u)
		alpha = u
	else:
		grow = lerpf(1.03 if card else 1.08, 1.0, minf((_anim - POP_TIME) / 0.05, 1.0))
	grow *= 1.0 + (0.05 if card else 0.14) * sin(_bump * PI)
	visible = true
	scale = Vector2.ONE * grow
	modulate.a = alpha
	_place(hero, dt)


func _drop() -> void:
	skill = &""
	leaving = Leave.NONE
	visible = false


func _open(hero: Hero, next: StringName) -> void:
	var fresh := skill == &""
	skill = next
	leaving = Leave.NONE
	_anim = 0.0
	_bump = 1.0
	cd_left = hero.skill_cd_left(next)
	_cd_total = cd_left
	_shine = 0.0 if cd_left <= 0.0 else 1.0
	_drawn = []
	if fresh:
		_at = Vector2.ZERO  # no gliding in from where the last one was


func _read(hero: Hero) -> void:
	var left := hero.skill_cd_left(skill)
	if left > _cd_total:
		_cd_total = left
	if cd_left > 0.0 and left <= 0.0:
		_bump = 0.0  # came back inside the window: light up with a bump
		_shine = 0.0
	cd_left = left
	window_left = hero.chain_window_left()
	_window_max = maxf(hero.chain_window_max(), 0.001)
	blocked = "" if hero.skill_usable(skill) else ("Low MP" if skill == &"blade_spiral" else "Not now")
	_key = Controls.key_label(SkillCatalog.action(skill))
	_combo_key = Controls.key_label(&"combo")
	# the rim breathes, faster as a block's window runs out
	var hurry := skill == &"shield_bash" and window_left < 0.35
	_pulse = 0.9 + 0.1 * sin(_clock * TAU * (8.0 if hurry else 4.5))
	var state := [roundi(window_left / _window_max * (260.0 if card else 64.0)), ceili(cd_left * 10.0), blocked, _key, _combo_key,
			roundi(_pulse * 50.0)]
	if state != _drawn:
		_drawn = state
		queue_redraw()


func _place(hero: Hero, dt: float) -> void:
	var want := CARD_AT
	if not card:
		var view := get_viewport().get_visible_rect()
		var cam := get_viewport().get_camera_3d()
		if Game.is_ots():
			want = view.get_center() + OTS_OFFSET
		elif cam:
			var chest := hero.get_global_transform_interpolated().origin + Vector3(0, 0.95, 0)
			if not cam.is_position_behind(chest):
				want = cam.unproject_position(chest) + ISO_OFFSET
			elif _at == Vector2.ZERO:
				want = view.get_center()
			else:
				want = _at
			want = want.clamp(SAFE.position, SAFE.end)
			if _at != Vector2.ZERO:
				want = _at.lerp(want, 1.0 - exp(-18.0 * dt))
	_at = want
	pivot_offset = size * 0.5
	position = (want - size * 0.5).round()


func _draw() -> void:
	if skill == &"":
		return
	var u := clampf(window_left / _window_max, 0.0, 1.0)
	if card:
		_draw_card(u)
	else:
		_draw_tile(u)


## Ready to press, not cooling down or short of MP.
func lit() -> bool:
	return cd_left <= 0.0 and blocked == ""


func _bar_color() -> Color:
	return HudKit.MUTED if not lit() else (HudKit.PAPER if window_left < 0.25 else HudKit.GOLD)


## Beside the hero: the icon on a gold plate, what it gives above, the draining window and its key below.
func _draw_tile(u: float) -> void:
	_icon(Rect2(Vector2.ZERO, SIZE), 28)
	HudKit.bar(self, Rect2(2, SIZE.y + 15, SIZE.x - 4, 6), u, _bar_color())
	HudKit.keycap(self, Vector2(SIZE.x * 0.5, SIZE.y + 46), _key, HudKit.GOLD if lit() else HudKit.DIM, 24)
	var line := blocked if blocked != "" else ("" if cd_left > 0.0 else String(GAINS[skill][1]))
	if line != "":
		HudKit.tag(self, Vector2(SIZE.x * 0.5, -23.0), HudKit.width(line, 17, true) + 14.0, line,
				HudKit.GOLD if lit() else HudKit.AQUA, 17)


## Over the skill bar: a leather card with the skill, what the combo gives, and both keys that cast it.
func _draw_card(u: float) -> void:
	var on := lit()
	var r := Rect2(Vector2.ZERO, CARD_SIZE)
	if on:  # a warm glow behind the leather, breathing with the icon's rim
		for i in 4:
			draw_rect(r.grow(3.0 + i * 3.0), Color(HudKit.GOLD, (0.13 - 0.028 * i) * (_pulse * 5.0 - 3.6)))
	HudKit.frame(self, &"panel", r, 18.0)
	if on:
		draw_rect(r.grow(-1.0), Color(HudKit.GOLD, _pulse * 0.85), false, 2.0)
	if on and _shine < 1.0:
		_draw_shine(r.grow(-7.0))
	_icon(Rect2(20, 19, 78, 78), 30)
	for x: float in [0.0, CARD_SIZE.x]:
		HudKit.picture(self, HudKit.GEM, Vector2(x, CARD_SIZE.y * 0.5), 24.0)
	var words := HudKit.Words.new()
	var left := 120.0
	var right := CARD_SIZE.x - 26.0
	var wide := HudKit.width(TITLE, 18, true) + 30.0
	HudKit.tag(self, Vector2(CARD_SIZE.x * 0.5, -1.0), wide, TITLE, HudKit.GOLD, 18, words)
	var gain := blocked if blocked != "" else ("Cooldown" if cd_left > 0.0 else String(GAINS[skill][0]))
	var gain_wide := HudKit.width(gain, 18, true)
	words.add(gain, Vector2(right, 37), 18, HudKit.GOLD if on else HudKit.AQUA if blocked != "" else HudKit.MUTED, 2, true)
	words.add(SkillCatalog.skill_name(skill), Vector2(left, 36), 25, HudKit.PAPER if on else HudKit.MUTED, 0, true, 0,
			right - left - gain_wide - 12.0)
	# the skill's own key first and biggest, then the button that casts any combo
	var x := left
	var cap := HudKit.keycap_width(_key, 25)
	HudKit.keycap(self, Vector2(x + cap * 0.5, 71), _key, HudKit.GOLD if on else HudKit.DIM, 25, INF, words)
	if on:
		draw_rect(Rect2(x, 71 - 17.5, cap, 35).grow(2.0), Color(HudKit.GOLD, _pulse), false, 2.0)
	x += cap + 12.0
	if _combo_key != "" and _combo_key != _key:
		words.add("or", Vector2(x, 71), 19, HudKit.MUTED)
		x += HudKit.width("or", 19) + 12.0
		HudKit.keycap(self, Vector2(x + HudKit.keycap_width(_combo_key, 19) * 0.5, 71), _combo_key, HudKit.PAPER if on else HudKit.DIM, 19, INF, words)
	HudKit.bar(self, Rect2(left + 2.0, 98, right - left - 4.0, 5), u, _bar_color())
	words.draw(self)


## A soft slanted band of light crossing the card once.
func _draw_shine(r: Rect2) -> void:
	const HALF := 46.0
	const SLANT := 30.0
	var x := lerpf(r.position.x - HALF, r.end.x + HALF, _shine)
	var bright := Color(HudKit.GOLD, 0.30 * (1.0 - _shine * 0.5))
	var clear := Color(HudKit.GOLD, 0.0)
	var low := r.position.x
	var high := r.end.x - SLANT
	for part: Array in [[x - HALF, x], [x, x + HALF]]:
		var from := clampf(part[0], low, high)
		var to := clampf(part[1], low, high)
		if to - from < 1.0:
			continue
		var c0 := clear.lerp(bright, 1.0 - absf(from - x) / HALF)
		var c1 := clear.lerp(bright, 1.0 - absf(to - x) / HALF)
		draw_polygon(PackedVector2Array([Vector2(from + SLANT, r.position.y), Vector2(to + SLANT, r.position.y),
				Vector2(to, r.end.y), Vector2(from, r.end.y)]), PackedColorArray([c0, c1, c1, c0]))


func _icon(r: Rect2, digits: int) -> void:
	var on := lit()
	draw_rect(r.grow(8), HudKit.DARK)
	draw_rect(r.grow(5), Color(HudKit.GOLD, _pulse) if on else Color(0.4, 0.42, 0.47))
	HudKit.icon(self, skill, r, not on)
	if cd_left > 0.0:
		SkillBar.draw_sweep(self, r.grow(-3), clampf(cd_left / maxf(_cd_total, 0.001), 0.0, 1.0))
		HudKit.text(self, SkillBar.seconds_text(cd_left), r.get_center(), digits, HudKit.PAPER, 1, true, 8)
