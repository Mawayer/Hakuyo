class_name MarkSign
extends Sprite3D
## The Duelist's mark over a monster (D228): two small crossed blades that face the camera, and shrink away in the
## mark's last second. One picture for all of them, drawn once.

const SIDE := 48
const SIZE := 0.30  ## m
const RED := Color("e2485a")
const EDGE := Color("2a1218")

static var _picture: ImageTexture

var _t := 0.0


func _init() -> void:
	texture = _blades()
	pixel_size = SIZE / SIDE
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shaded = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Shows it `height` m up for the `left` seconds the mark still has; 0 hides it.
func tick(left: float, height: float, delta: float) -> void:
	visible = left > 0.0
	if not visible:
		_t = 0.0
		return
	_t += delta
	position.y = height
	var pop := 1.0 + 0.7 * maxf(1.0 - _t / 0.18, 0.0)  # it lands on him
	scale = Vector3.ONE * pop * smoothstep(0.0, 1.0, minf(left, 1.0))


static func _blades() -> ImageTexture:
	if _picture:
		return _picture
	var img := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / SIDE * 2.0 - Vector2.ONE
			var d := 9.0
			for turn: float in [PI * 0.25, -PI * 0.25]:
				var q := p.rotated(turn)
				d = minf(d, maxf(absf(q.x) - 0.12 * clampf((q.y + 0.9) * 2.2, 0.0, 1.0), absf(q.y) - 0.86))  # a point at the top
				d = minf(d, maxf(absf(q.x) - 0.25, absf(q.y - 0.42) - 0.06))  # its guard
			var fill := clampf(0.5 - d * SIDE * 0.5, 0.0, 1.0)
			var ink := clampf(0.5 - (d - 0.09) * SIDE * 0.5, 0.0, 1.0)
			img.set_pixel(x, y, Color(EDGE.lerp(RED, fill), ink))
	_picture = ImageTexture.create_from_image(img)
	return _picture
