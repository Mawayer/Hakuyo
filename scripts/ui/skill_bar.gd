class_name SkillBar
extends Control
## The skill bar at the bottom of the screen: a leather belt (Astra pack 38) with one icon tile per
## skill of the class and its key. While a skill cools down its icon is grey under a sweep with the
## seconds; one that can't be used says why. The combo hint is here and nowhere else (D208): the next
## skill of an open combo flashes, stands on gold and counts down the time left. The belt redraws only
## when what a tile shows changes, and draws all its tiles together (HudKit.Words).

## SkillCatalog ids in bar order; an empty one is a wider gap between groups.
const WANDERER: Array[StringName] = [&"fist_combo", &"wanderer_roll"]
const GUARDIAN: Array[StringName] = [&"thrust", &"guard", &"step_back", &"", &"shieldquake", &"breakthrough",
		&"guardians_roar", &"shield_bash", &"", &"quickening"]
const DUELIST: Array[StringName] = [&"blade_combo", &"dash", &"", &"crystal_flurry", &"passing_cut", &"blade_spiral",
		&"leaping_slash", &"", &"quickening"]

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
	var out := hero.state in [Hero.State.DEAD, Hero.State.HURT, Hero.State.GUARD_BREAK]
	var next: StringName = &"" if out or not Game.combo_hint else hero.chain_skill()
	var changed := false
	for s in slots:
		changed = s.refresh(hero, s.id == next, dt) or changed
	if changed:
		queue_redraw()


## The hero cast what the hint offered: its tile answers.
func taken(id: StringName) -> void:
	var s := slot(id)
	if s:
		s.flash()


func _rebuild(role: int) -> void:
	_role = role
	for s in slots:
		remove_child(s)
		s.queue_free()
	slots.clear()
	var layout: Array[StringName] = [WANDERER, WANDERER, GUARDIAN, DUELIST][role]
	var width := -GAP
	for id in layout:
		width += GROUP_GAP - GAP if id == &"" else TILE + GAP
	var x := roundf(960.0 - width * 0.5)
	_belt = Rect2(x - PAD, BELT.x, width + PAD * 2.0, BELT.y)
	for id in layout:
		if id == &"":
			x += GROUP_GAP - GAP
			continue
		var s := Slot.new()
		s.id = id
		s.action = SkillCatalog.action(id)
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
		if s.locked:
			HudKit.picture(self, HudKit.LOCK, s.position + Vector2(s.size.x * 0.5, s.size.y * 0.44), 44.0)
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
	var locked := false  ## not learned yet: a padlock and its level; the skill window (K) says the rest
	var opens_at := ""  ## "Lv 3" on a locked tile, when a level opens it
	var hinted := false  ## the next skill of an open combo
	var window := 0.0  ## the share of that combo's time still left
	var ready_now := false  ## hinted, and ready to press
	var active := 0.0  ## Quickening: the share of its time still running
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
		locked = not Game.is_skill_unlocked(id, hero.role)
		opens_at = "Lv %d" % SkillCatalog.unlock_level(id) if locked and SkillCatalog.unlock_level(id) > 1 else ""
		var left := hero.skill_cd_left(id)
		active = hero.quickening_frac() if id == &"quickening" else 0.0
		# the sweep is measured against what the cooldown was when it started
		if left > cd_left + 0.001 or _cd_total <= 0.0:
			_cd_total = left
		var opens := chained and not hinted and left <= 0.0
		_flash = 1.0 if opens or (cd_left > 0.0 and left <= 0.0) else maxf(_flash - dt / FLASH_TIME, 0.0)
		cd_left = left
		_frac = clampf(left / _cd_total, 0.0, 1.0) if _cd_total > 0.0 else 0.0
		usable = hero.skill_usable(id)
		note = _why(hero)
		hinted = chained
		window = clampf(hero.chain_window_left() / maxf(hero.chain_window_max(), 0.001), 0.0, 1.0) if chained else 0.0
		ready_now = chained and usable and cd_left <= 0.0
		charges = hero.rolls if id == &"dash" else -1
		_max_charges = hero.max_rolls()
		_recharge = 1.0 - hero.roll_wait() / hero.roll_period() if charges >= 0 and charges < _max_charges else 0.0
		pressed = not locked and Input.is_action_pressed(action)
		key_text = Controls.key_label(action)
		_clock = fmod(_clock + dt, 1.0) if ready_now else 0.0
		var state := [roundi(_frac * 90.0), ceili(cd_left * 10.0), usable, locked, opens_at, note, charges, _max_charges, roundi(_recharge * 40.0),
				key_text, pressed, roundi(_flash * 12.0), roundi(active * 76.0), roundi(_pulse() * 12.0) if ready_now else -1,
				roundi(window * 76.0) if hinted else -1]
		var changed := state != _drawn
		_drawn = state
		return changed

	func flash() -> void:
		_flash = 1.0

	func _why(hero: Hero) -> String:
		if locked:
			return ""
		if usable:
			return ""
		match id:
			&"shield_bash": return "Block"
			&"blade_spiral": return "Low MP"
			&"guard": return "Broken" if hero.guard_broken else ""
			&"quickening": return "Broken"
		return ""

	func _pulse() -> float:
		return 0.5 + 0.5 * cos(_clock * TAU * 2.0)

	# The belt draws its tiles through these, in passes.
	func paint_edge(on: CanvasItem) -> void:
		if ready_now:
			var r := Rect2(position, size)
			on.draw_rect(r.grow(8.0 + 4.0 * _pulse()), Color(HudKit.GOLD, 0.22))
			on.draw_rect(r.grow(6.0 + 2.0 * _pulse()), Color(HudKit.GOLD, 0.4))
			on.draw_rect(r.grow(4.0), HudKit.GOLD.lerp(HudKit.PAPER, 0.5 * _pulse()))
		elif active > 0.0:
			var r := Rect2(position, size)
			on.draw_rect(r.grow(6.0), Color(Hero.QUICK_BLUE, 0.35))
			on.draw_rect(r.grow(3.0), Hero.QUICK_BLUE)

	func paint_icon(on: CanvasItem) -> void:
		# the tile gives under the key
		HudKit.icon(on, id, Rect2(position, size).grow(-3.0 if pressed else 0.0), (cd_left > 0.0 and active <= 0.0) or not usable)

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
		if opens_at != "":
			HudKit.tag(on, position + Vector2(size.x * 0.5, 0.0), 52.0, opens_at, HudKit.GOLD, 15, words)
		if active > 0.0:  # what is left of it, over the tile; the sweep is its cooldown
			var left := Rect2(position.x + 2.0, position.y - 13.0, size.x - 4.0, 6.0)
			on.draw_rect(left.grow(2.0), HudKit.DARK)
			HudKit.bar(on, left, active, Hero.QUICK_BLUE, 0.0, false)
		if hinted:  # the combo's time left; pale while the skill can't answer it
			var left := Rect2(position.x + 2.0, position.y - 13.0, size.x - 4.0, 7.0)
			on.draw_rect(left.grow(2.0), HudKit.DARK)
			HudKit.bar(on, left, window, HudKit.GOLD if ready_now else HudKit.MUTED, 0.0, false)
		if charges >= 0:
			var w := (size.x - 10.0 - (_max_charges - 1) * 7.0) / _max_charges
			for i in _max_charges:
				var full := 1.0 if i < charges else (_recharge if i == charges else 0.0)
				var pip := Rect2(position.x + 5.0 + i * (w + 7.0), position.y - 13.0, w, 7.0)
				on.draw_rect(pip.grow(2.0), HudKit.DARK)
				HudKit.bar(on, pip, full, HudKit.AQUA, 0.0, false)
		HudKit.keycap(on, position + Vector2(size.x * 0.5, size.y + 4.0), key_text, HudKit.PAPER if not locked else HudKit.DIM, 18,
				size.x, words)
