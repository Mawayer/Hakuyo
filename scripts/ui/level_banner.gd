class_name LevelBanner
extends Control
## "Level 4" across the upper middle for a moment, on a band that fades out to both sides.
## Drawn once per level; only its size and fade move after that.

const HOLD := 2.6
const SIZE := Vector2(720, 106)

var line := ""
var detail := ""
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = SIZE
	position = Vector2(960.0 - SIZE.x * 0.5, 208)
	pivot_offset = SIZE * 0.5
	visible = false


## `what` is the line under it: what the level brings.
func show_level(level: int, what := "") -> void:
	line = "Level %d" % level
	detail = what
	_t = HOLD
	queue_redraw()


func tick(dt: float) -> void:
	_t = maxf(_t - dt, 0.0)
	visible = _t > 0.0
	if not visible:
		return
	var open := clampf((HOLD - _t) / 0.22, 0.0, 1.0)
	modulate.a = minf(open, clampf(_t / 0.5, 0.0, 1.0))
	scale = Vector2.ONE * (1.0 + 0.25 * pow(1.0 - open, 2.0))


func _draw() -> void:
	_band(Rect2(0, 0, SIZE.x, SIZE.y), Color(HudKit.DARK, 0.82))
	for y: float in [0.0, SIZE.y - 2.0]:
		_band(Rect2(60, y, SIZE.x - 120, 2), HudKit.GOLD)
	HudKit.picture(self, HudKit.GEM, Vector2(SIZE.x * 0.5, 0), 34.0)
	var words := HudKit.Words.new()
	var middle := SIZE.y * 0.5 + 4.0
	words.add(line, Vector2(SIZE.x * 0.5, middle - (13.0 if detail != "" else 0.0)), 50, HudKit.GOLD, 1, true, 10)
	if detail != "":
		words.add(detail, Vector2(SIZE.x * 0.5, middle + 29.0), 21, HudKit.PAPER, 1, true, 6)
	words.draw(self)


## A bar that is solid in the middle and gone at both ends.
func _band(r: Rect2, color: Color) -> void:
	var clear := Color(color, 0.0)
	var a := r.position.x + r.size.x * 0.42
	var b := r.end.x - r.size.x * 0.42
	draw_rect(Rect2(a, r.position.y, b - a, r.size.y), color)
	for side: Array in [[r.position.x, a, clear, color], [b, r.end.x, color, clear]]:
		draw_polygon(PackedVector2Array([Vector2(side[0], r.position.y), Vector2(side[1], r.position.y),
				Vector2(side[1], r.end.y), Vector2(side[0], r.end.y)]),
				PackedColorArray([side[2], side[3], side[3], side[2]]))
