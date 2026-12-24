class_name HudBar
extends Control
## A framed bar: caption, readout, and what was just lost trailing behind in amber. The panel it
## sits on (its parent) draws it, in passes with the panel's other bars.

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


## The bars sitting on a panel: every well, then every fill.
static func paint_all(on: Control, words: HudKit.Words) -> void:
	var bars := on.get_children().filter(func(c: Node) -> bool: return c is HudBar and (c as HudBar).visible)
	for b: HudBar in bars:
		b.paint_well(on)
	for b: HudBar in bars:
		b.paint(on, words)


static func make(parent: Control, r: Rect2, color: Color, called := "") -> HudBar:
	var b := HudBar.new()
	b.position = r.position
	b.size = r.size
	b.fill = color
	b.caption = called
	parent.add_child(b)
	return b
