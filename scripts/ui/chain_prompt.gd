class_name ChainPrompt
extends Control
## The combo prompt (D141): when a chain opens, the next skill's icon pops up with its key and a
## bar draining with the window; greyed with a sweep and the seconds while it cools down. It sits
## beside the hero or over the skill bar (Game.chain_prompt_mode). It reads the hero's own
## windows, so it cannot drift from them, and runs on real time, so hit-stop never freezes it.

const SIZE := Vector2(72, 72)
const SECOND := 54.0
const GAP := 24.0
const BAR_AT := Vector2(960, 838)
const BAR_SIZE := Vector2(344, 102)  ## over the skill bar it is a wide plate with the skill's name
const OTS_OFFSET := Vector2(116, 42)  ## from the screen's middle, right of the crosshair
const ISO_OFFSET := Vector2(90, 16)  ## from the hero's chest on screen, clear of the bar over an enemy behind him
const SAFE := Rect2(160, 220, 1600, 590)  ## clear of the bars at the top and bottom
const NAMES := {&"shield_bash": "Shield Bash", &"shieldquake": "Shieldquake", &"crystal_flurry": "Crystal Flurry"}
const POP_TIME := 0.09
const BUMP_TIME := 0.10

enum Leave { NONE, TAKEN, EXPIRED, CLEARED }
const LEAVE_TIMES := [0.0, 0.11, 0.12, 0.05]
const LEAVE_SCALES := [1.0, 1.18, 0.9, 1.0]

## What is on the tile; the tests read these.
var skill: StringName = &""
var secondary: StringName = &""
var cd_left := 0.0
var window_left := 0.0
var leaving := Leave.NONE

var _cd_total := 0.0
var _window_max := 1.0
var _key := ""
var _key2 := ""
var _anim := 0.0
var _bump := 1.0
var _clock := 0.0
var _pulse := 1.0
var _taken := false
var _at := Vector2.ZERO
var _drawn := []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = SIZE
	visible = false


## The hero cast something the prompt was offering.
func taken(_id: StringName) -> void:
	_taken = true


## The tile's middle on screen.
func centre() -> Vector2:
	return position + size * 0.5


func tick(hero: Hero, dt: float, suppressed: bool) -> void:
	var off := Game.chain_prompt_mode == "off"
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
		grow = lerpf(0.78, 1.08, u)
		alpha = u
	else:
		grow = lerpf(1.08, 1.0, minf((_anim - POP_TIME) / 0.05, 1.0))
	grow *= 1.0 + 0.14 * sin(_bump * PI)
	visible = true
	scale = Vector2.ONE * grow
	modulate.a = alpha
	_place(hero, dt)


func _drop() -> void:
	skill = &""
	secondary = &""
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
	_drawn = []
	if fresh:
		_at = Vector2.ZERO  # no gliding in from where the last one was


func _read(hero: Hero) -> void:
	var left := hero.skill_cd_left(skill)
	if left > _cd_total:
		_cd_total = left
	if cd_left > 0.0 and left <= 0.0:
		_bump = 0.0  # came back inside the window: light up with a bump
	cd_left = left
	window_left = hero.chain_window_left()
	_window_max = maxf(hero.chain_window_max(), 0.001)
	secondary = hero.chain_secondary()
	var primary_action: StringName = &"class_skill" if skill == &"shield_bash" else &"crescent"
	_key = Controls.key_label(primary_action)
	_key2 = Controls.key_label(&"skill_r")
	# the rim breathes, faster as a block's window runs out
	var hurry := skill == &"shield_bash" and window_left < 0.35
	_pulse = 0.9 + 0.1 * sin(_clock * TAU * (8.0 if hurry else 4.5))
	var state := [roundi(window_left / _window_max * 64.0), ceili(cd_left * 10.0), secondary, _key,
			roundi(_pulse * 50.0)]
	if state != _drawn:
		_drawn = state
		queue_redraw()


func _place(hero: Hero, dt: float) -> void:
	var view := get_viewport().get_visible_rect()
	var want := BAR_AT
	if Game.chain_prompt_mode == "hero":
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
			var right := SAFE.end.x - (SECOND + GAP if secondary != &"" else 0.0)
			want = Vector2(clampf(want.x, SAFE.position.x, right), clampf(want.y, SAFE.position.y, SAFE.end.y))
			if _at != Vector2.ZERO:
				want = _at.lerp(want, 1.0 - exp(-18.0 * dt))
	_at = want
	var shape := BAR_SIZE if _wide() else SIZE
	if size != shape:
		size = shape
		queue_redraw()
	pivot_offset = shape * 0.5
	position = (want - shape * 0.5).round()


func _wide() -> bool:
	return Game.chain_prompt_mode == "bar"


func _draw() -> void:
	if skill == &"":
		return
	var cooling := cd_left > 0.0
	var u := clampf(window_left / _window_max, 0.0, 1.0)
	var color := HudKit.MUTED if cooling else (HudKit.PAPER if window_left < 0.25 else HudKit.GOLD)
	if _wide():
		_draw_plate(cooling, u, color)
	else:
		_draw_tile(cooling, u, color)


## Beside the hero: the icon on a gold plate, what it is above, its key and the draining window below.
func _draw_tile(cooling: bool, u: float, color: Color) -> void:
	_icon(skill, Rect2(Vector2.ZERO, SIZE), cooling)
	HudKit.bar(self, Rect2(2, SIZE.y + 15, SIZE.x - 4, 6), u, color)
	HudKit.keycap(self, Vector2(SIZE.x * 0.5, SIZE.y + 44), _key, HudKit.DIM if cooling else HudKit.PAPER, 20)
	if not cooling:
		_tag("Counter" if skill == &"shield_bash" else "Fast", SIZE.x * 0.5, -23.0)
	if secondary != &"":
		_draw_second(Vector2(SIZE.x + GAP, SIZE.y - SECOND), SIZE.y + 44)


## Over the skill bar: the same in one line, with the skill's name.
func _draw_plate(cooling: bool, u: float, color: Color) -> void:
	HudKit.frame(self, &"panel", Rect2(Vector2.ZERO, BAR_SIZE), 18.0)
	_icon(skill, Rect2(18, 12, 78, 78), cooling)
	var cap := HudKit.keycap_width(_key)
	HudKit.keycap(self, Vector2(116 + cap * 0.5, 27), _key, HudKit.DIM if cooling else HudKit.PAPER)
	HudKit.text(self, "Cooldown" if cooling else ("Counter" if skill == &"shield_bash" else "Fast"), Vector2(326, 27), 19,
			HudKit.MUTED if cooling else HudKit.GOLD, 2)
	HudKit.text(self, NAMES.get(skill, ""), Vector2(116, 57), 24, HudKit.PAPER, 0, true, 0, 208)
	HudKit.bar(self, Rect2(118, 78, 204, 6), u, color)
	HudKit.picture(self, HudKit.GEM, Vector2(BAR_SIZE.x * 0.5, BAR_SIZE.y - 1), 20)
	if secondary != &"":
		_draw_second(Vector2(BAR_SIZE.x + GAP + 4, 12), 12 + SECOND + 20)


func _draw_second(at: Vector2, key_y: float) -> void:
	_icon(secondary, Rect2(at, Vector2.ONE * SECOND), false)
	HudKit.keycap(self, Vector2(at.x + SECOND * 0.5, key_y), _key2, HudKit.PAPER, 18)
	_tag("½ CD", at.x + SECOND * 0.5, at.y - 23.0)


func _icon(id: StringName, r: Rect2, cooling: bool) -> void:
	draw_rect(r.grow(8), HudKit.DARK)
	draw_rect(r.grow(5), Color(0.4, 0.42, 0.47) if cooling else Color(HudKit.GOLD, _pulse))
	HudKit.icon(self, id, r, cooling)
	if cooling:
		SkillBar.draw_sweep(self, r.grow(-3), clampf(cd_left / maxf(_cd_total, 0.001), 0.0, 1.0))
		HudKit.text(self, SkillBar.seconds_text(cd_left), r.get_center(), 28, HudKit.PAPER, 1, true, 8)


func _tag(line: String, x: float, y: float) -> void:
	HudKit.tag(self, Vector2(x, y), HudKit.width(line, 17, true) + 14.0, line, HudKit.GOLD, 17)
