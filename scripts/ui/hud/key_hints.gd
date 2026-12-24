class_name KeyHints
extends Control
## The keys worth knowing, in the bottom corners, and the skill window's over the skill bar; H lists the rest.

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
