class_name SkillBar
extends Control
## The skill bar at the bottom of the screen: a leather belt (Astra pack 38) with one icon tile per
## skill of the class and its key. While a skill cools down its icon is grey under a sweep with the
## seconds; one that can't be used says why; the next skill of a chain stands on gold. The belt
## redraws only when what a tile shows changes, and draws all its tiles together (HudKit.Words).

## Astra pack 37, by the ids Hero.skill_cd_left takes.
## [skill, input action] in bar order; an empty entry is a wider gap between groups.
const WANDERER := [[&"fist_combo", &"attack"], [&"wanderer_roll", &"dash"]]
const GUARDIAN := [[&"thrust", &"attack"], [&"guard", &"block"], [&"step_back", &"step_back"], [],
		[&"shieldquake", &"crescent"], [&"breakthrough", &"counter"], [&"guardians_roar", &"skill_r"],
		[&"shield_bash", &"class_skill"], [], [&"quickening", &"speed_burst"]]
const DUELIST := [[&"blade_combo", &"attack"], [&"dash", &"roll"], [],
		[&"crystal_flurry", &"crescent"], [&"passing_cut", &"counter"], [&"blade_spiral", &"skill_r"],
		[&"leaping_slash", &"class_skill"], [], [&"quickening", &"speed_burst"]]

const TILE := 80.0
const GAP := 14.0
const GROUP_GAP := 30.0
const PAD := 23.0  ## from the belt's end to the first tile
const BELT := Vector2(904, 124)  ## the belt's top edge and height on the 1080p canvas
const TOP := 922.0  ## the tiles' top edge; the keycaps hang over their lower edge

var slots: Array[Slot] = []
var _role := -1
var _belt := Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func slot(id: StringName) -> Slot:
	for s in slots:
		if s.id == id:
			return s
	return null


func tick(hero: Hero, dt := 0.0) -> void:
	if hero.role != _role:
		_rebuild(hero.role)
	var next: Array[StringName] = [hero.chain_skill(), hero.chain_secondary()]
	var changed := false
	for s in slots:
		changed = s.refresh(hero, s.id in next, dt) or changed
	if changed:
		queue_redraw()


func _rebuild(role: int) -> void:
	_role = role
	for s in slots:
		remove_child(s)
		s.queue_free()
	slots.clear()
	var layout: Array = [[], WANDERER, GUARDIAN, DUELIST][role]
	var width := -GAP
	for entry: Array in layout:
		width += GROUP_GAP - GAP if entry.is_empty() else TILE + GAP
	var x := roundf(960.0 - width * 0.5)
	_belt = Rect2(x - PAD, BELT.x, width + PAD * 2.0, BELT.y)
	for entry: Array in layout:
		if entry.is_empty():
			x += GROUP_GAP - GAP
			continue
		var s := Slot.new()
		s.id = entry[0]
		s.action = entry[1]
		s.position = Vector2(x, TOP)
		s.size = Vector2(TILE, TILE)
		add_child(s)
		slots.append(s)
		x += TILE + GAP
	queue_redraw()


func _draw() -> void:
	if slots.is_empty():
		return
	HudKit.frame(self, &"strap", _belt, 23.0)
	for x: float in [_belt.position.x + 1.0, _belt.end.x - 1.0]:
		HudKit.picture(self, HudKit.GEM, Vector2(x, _belt.get_center().y), 26.0)
	var words := HudKit.Words.new()
	for s in slots:
		s.paint_edge(self)
	for s in slots:
		s.paint_icon(self)
	for s in slots:
		s.paint_state(self, words)
	words.draw(self)


## The darkness over the part of a square tile still to wait: clockwise from the top, the part
## already served is clear, with a bright hand between the two.
static func draw_sweep(on: CanvasItem, r: Rect2, left: float, color := Color("0b0c1780")) -> void:
	if left <= 0.005:
		return
	if left >= 0.995:
		on.draw_rect(r, color)
		return
	var c := r.get_center()
	var half := r.size * 0.5
	var from := TAU * (1.0 - left)
	var points := PackedVector2Array([c, c + _edge(from, half)])
	for corner: float in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		if corner > from + 0.01:
			points.append(c + _edge(corner, half))
	points.append(c + Vector2(0, -half.y))
	on.draw_colored_polygon(points, color)
	on.draw_line(c, points[1], Color(HudKit.PAPER, 0.57), 1.6, true)


## Where a ray at `angle` (0 = up, clockwise) leaves a square of half size `half`.
static func _edge(angle: float, half: Vector2) -> Vector2:
	var d := Vector2(sin(angle), -cos(angle))
	return d * minf(half.x / maxf(absf(d.x), 0.0001), half.y / maxf(absf(d.y), 0.0001))


static func seconds_text(left: float) -> String:
	return "%.1f" % (ceilf(left * 10.0) * 0.1) if left < 9.95 else str(ceili(left))


## One tile.
class Slot extends Control:
	const FLASH_TIME := 0.35  ## the light when a skill comes back

	var id: StringName
	var action: StringName
	## What is drawn now; the tests read these.
	var cd_left := 0.0
	var usable := true
	var built := true  ## Quickening has its icon but no skill yet
	var ready_now := false  ## the next skill of an open chain, ready to press
	var charges := -1  ## the Duelist's rolls, else -1
	var key_text := ""
	var note := ""  ## why it can't be used
	var pressed := false
	var _max_charges := 1
	var _recharge := 0.0
	var _cd_total := 0.0
	var _frac := 0.0
	var _flash := 0.0
	var _clock := 0.0
	var _drawn := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## True when it has to be drawn again.
	func refresh(hero: Hero, chained: bool, dt: float) -> bool:
		built = id != &"quickening"
		var left := hero.skill_cd_left(id)
		# the sweep is measured against what the cooldown was when it started
		if left > cd_left + 0.001 or _cd_total <= 0.0:
			_cd_total = left
		_flash = 1.0 if cd_left > 0.0 and left <= 0.0 else maxf(_flash - dt / FLASH_TIME, 0.0)
		cd_left = left
		_frac = clampf(left / _cd_total, 0.0, 1.0) if _cd_total > 0.0 else 0.0
		usable = built and hero.skill_usable(id)
		note = _why(hero)
		ready_now = chained and usable and cd_left <= 0.0
		charges = hero.rolls if id == &"dash" else -1
		_max_charges = hero.max_rolls()
		_recharge = 1.0 - hero.roll_wait() / hero.roll_period() if charges >= 0 and charges < _max_charges else 0.0
		pressed = built and Input.is_action_pressed(action)
		key_text = Controls.key_label(action)
		_clock = fmod(_clock + dt, 1.0) if ready_now else 0.0
		var state := [roundi(_frac * 90.0), ceili(cd_left * 10.0), usable, note, charges, _max_charges, roundi(_recharge * 40.0),
				key_text, pressed, roundi(_flash * 12.0), roundi(_pulse() * 12.0) if ready_now else -1]
		var changed := state != _drawn
		_drawn = state
		return changed

	func _why(hero: Hero) -> String:
		if not built:
			return "Soon"
		if usable:
			return ""
		match id:
			&"shield_bash": return "Block"
			&"blade_spiral": return "Low MP"
			&"guard": return "Broken" if hero.guard_broken else ""
		return ""

	func _pulse() -> float:
		return 0.5 + 0.5 * cos(_clock * TAU * 2.0)

	# The belt draws its tiles through these, in passes.
	func paint_edge(on: CanvasItem) -> void:
		if ready_now:
			var r := Rect2(position, size)
			on.draw_rect(r.grow(5.0 + 2.0 * _pulse()), Color(HudKit.GOLD, 0.3))
			on.draw_rect(r.grow(3.0), HudKit.GOLD.lerp(HudKit.PAPER, 0.5 * _pulse()))

	func paint_icon(on: CanvasItem) -> void:
		# the tile gives under the key
		HudKit.icon(on, id, Rect2(position, size).grow(-3.0 if pressed else 0.0), cd_left > 0.0 or not usable)

	func paint_state(on: CanvasItem, words: HudKit.Words) -> void:
		var r := Rect2(position, size)
		if _flash > 0.0:
			on.draw_rect(r.grow(-2.0), Color(HudKit.PAPER, 0.6 * _flash))
		var mid := position + Vector2(size.x * 0.5, size.y * 0.46)
		if cd_left > 0.0:
			SkillBar.draw_sweep(on, r.grow(-3.0), _frac)
			words.add(SkillBar.seconds_text(cd_left), mid, 29, HudKit.PAPER, 1, true, 8)
		elif note != "":
			HudKit.tag(on, mid, size.x - 4.0, note, HudKit.AQUA if id == &"blade_spiral" else HudKit.MUTED, 18, words)
		if charges >= 0:
			var w := (size.x - 10.0 - (_max_charges - 1) * 7.0) / _max_charges
			for i in _max_charges:
				var full := 1.0 if i < charges else (_recharge if i == charges else 0.0)
				var pip := Rect2(position.x + 5.0 + i * (w + 7.0), position.y - 13.0, w, 7.0)
				on.draw_rect(pip.grow(2.0), HudKit.DARK)
				HudKit.bar(on, pip, full, HudKit.AQUA, 0.0, false)
		HudKit.keycap(on, position + Vector2(size.x * 0.5, size.y + 4.0), key_text, HudKit.PAPER if built else HudKit.DIM, 18,
				size.x, words)
