class_name ChainPrompt
extends Control
## The combo prompt (D141): when a chain opens, the next skill's icon pops up with its key and a
## bar draining with the window; greyed with a sweep and the seconds while it cools down. It sits
## beside the hero or over the skill bar (Game.chain_prompt_mode). It reads the hero's own
## windows, so it cannot drift from them, and runs on real time, so hit-stop never freezes it.

const SIZE := Vector2(64, 64)
const SECOND := 48.0
const GAP := 8.0
const BAR_AT := Vector2(960, 845)
const OTS_OFFSET := Vector2(116, 42)  ## from the screen's middle, right of the crosshair
const ISO_OFFSET := Vector2(86, -18)  ## from the hero's chest on screen
const SAFE := Rect2(160, 220, 1600, 660)  ## clear of the bars at the top and bottom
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
var _accent := Color.WHITE
var _anim := 0.0
var _bump := 1.0
var _clock := 0.0
var _taken := false
var _at := Vector2.ZERO
var _drawn := []
var _panel := SkillBar.box(Color(0.12, 0.07, 0.14, 0.92), 8)
var _rim := SkillBar.box(Color.TRANSPARENT, 8, Color.WHITE, 3)
var _cap := SkillBar.box(Color(0.12, 0.07, 0.14, 0.97), 5, Color(0.65, 0.58, 0.75), 1)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = SIZE
	pivot_offset = SIZE * 0.5
	visible = false


## The hero cast something the prompt was offering.
func taken(_id: StringName) -> void:
	_taken = true


## The tile's middle on screen.
func centre() -> Vector2:
	return position + SIZE * 0.5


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
	_accent = Color("ffd65a") if hero.role == Hero.Role.LANCER else Color("dcf8ff")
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
	var pulse := 0.94 + 0.06 * sin(_clock * TAU * (8.0 if hurry else 4.5))
	var state := [roundi(window_left / _window_max * 64.0), ceili(cd_left * 10.0), secondary, _key,
			roundi(pulse * 50.0)]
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
	position = (want - SIZE * 0.5).round()


func _draw() -> void:
	if skill == &"":
		return
	var cooling := cd_left > 0.0
	var font := ThemeDB.fallback_font
	var r := Rect2(Vector2.ZERO, SIZE)
	_panel.draw(get_canvas_item(), r.grow(4))
	draw_texture_rect(SkillBar.ICONS[skill], r, false, Color(0.75, 0.75, 0.82) if cooling else Color.WHITE)
	if cooling:
		SkillBar.draw_sweep(self, r, clampf(cd_left / maxf(_cd_total, 0.001), 0.0, 1.0), Color(0.06, 0.04, 0.09, 0.56))
		var text := SkillBar.seconds_text(cd_left)
		draw_string_outline(font, Vector2(0, 40), text, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 24, 8, Color(0.05, 0.02, 0.08))
		draw_string(font, Vector2(0, 40), text, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 24, Color.WHITE)
	var alpha := 0.94 + 0.06 * sin(_clock * TAU * 4.5)
	_rim.border_color = Color(0.4, 0.42, 0.47) if cooling else Color(_accent, alpha)
	_rim.draw(get_canvas_item(), r.grow(4))
	# the window, draining
	var u := clampf(window_left / _window_max, 0.0, 1.0)
	draw_rect(Rect2(0, SIZE.y + 7, SIZE.x, 5), Color(0.12, 0.07, 0.14, 0.92))
	var urgent := window_left < 0.25
	draw_rect(Rect2(0, SIZE.y + 7, SIZE.x * u, 5), Color(1.0, 0.86, 0.55) if urgent else _accent)
	SkillBar.draw_keycap(self, Vector2(SIZE.x * 0.5, SIZE.y + 24), _key, 0.5 if cooling else 1.0, _cap)
	if not cooling:
		_tag("COUNTER" if skill == &"shield_bash" else "FAST", SIZE.x * 0.5)
	if secondary != &"":
		var s := Rect2(SIZE.x + GAP + 4, SIZE.y - SECOND, SECOND, SECOND)
		_panel.draw(get_canvas_item(), s.grow(3))
		draw_texture_rect(SkillBar.ICONS[secondary], s, false)
		_rim.border_color = Color(_accent, 0.85)
		_rim.draw(get_canvas_item(), s.grow(3))
		SkillBar.draw_keycap(self, Vector2(s.get_center().x, SIZE.y + 24), _key2, 1.0, _cap)
		_tag("½ CD", s.get_center().x, s.position.y)


func _tag(text: String, x: float, top := 0.0) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 10.0
	var r := Rect2(x - w * 0.5, top - 17.0, w, 16.0)
	draw_rect(r, Color(0.12, 0.07, 0.14, 0.95))
	draw_string(font, Vector2(r.position.x, r.position.y + 12.5), text, HORIZONTAL_ALIGNMENT_CENTER, w, 13,
			Color(1.0, 0.92, 0.7))
