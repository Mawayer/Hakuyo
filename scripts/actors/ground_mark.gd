class_name GroundMark
extends EffectBrush
## What an explosive skill leaves on the ground for LIFE seconds: Shieldquake's broken stone, Crystal
## Flurry's frost. Built once, at the strike; after that only the shader's age moves. One draw call.

const LIFE := 1.5
const SEAMS := 14
const STONE := Color("33201a")
const FROST := Color("8fd4f2")

var age := LIFE
var kind := &""


func _init() -> void:
	super()
	paint.shader = preload("res://shaders/ground_mark.gdshader")
	paint.render_priority = -5  # over the ground shadows, under every warning
	paint.set_shader_parameter("life", LIFE)
	visible = false


## The k-th point (0 to 4) of a seam: a crooked line outward to `end`. The slam's light runs along the same ones.
static func seam(at: Vector3, i: int, k: int, end: float) -> Vector3:
	var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / SEAMS + 0.11 * sin(i * 5.3))
	if k == 0: return at + d * 0.11
	return at + d * end * k * 0.25 + d.cross(Vector3.UP) * 0.097 * sin(74.0 * i + 17.0 * k)


## How far a seam runs, as a share of the reach.
static func seam_reach(i: int) -> float:
	return 0.86 + 0.116 * cos(13.0 * i)


## Shieldquake: seams from the shield's blow out to `reach`, or to the wall in the way (`limit` of a direction).
func quake(at: Vector3, reach: float, limit: Callable, ink: Color) -> void:
	_open(&"quake", at, STONE)
	var p := at + Vector3.UP * 0.02
	_stain(p, reach * 0.95, Color(STONE, 0.42))
	for i in SEAMS:
		var out := seam(p, i, 4, reach) - p
		var end := minf(reach * seam_reach(i), float(limit.call(out)))
		var from := seam(p, i, 0, end)
		for k in range(1, 5):  # a crack: wide where the shield struck, a hair at its end
			var to := seam(p, i, k, end)
			var w := 0.115 * (1.0 - 0.25 * (k - 1))
			var end_w := 0.115 * (1.0 - 0.25 * k)
			_line(p, reach, from, to, w, end_w, Color(ink.lerp(STONE, 0.72), 0.85))
			_line(p, reach, from, to, w * 0.4, end_w * 0.4, Color(ink, 0.95))
			if k in [1, 3] and end > reach * 0.6:
				var side := (to - from).cross(Vector3.UP) * (0.8 if (i + k) % 2 == 0 else -0.8)
				_line(p, reach, to, to + (to - from) * 0.35 + side, end_w * 0.7, 0.0, Color(ink.lerp(STONE, 0.72), 0.8))
			from = to
	_close()


## Crystal Flurry: a fan of ice needles on the ground, `half` radians to each side of `dir`.
func frost(at: Vector3, dir: Vector3, reach: float, half: float, limit: Callable, ink: Color, edge: Color) -> void:
	_open(&"frost", at, FROST)
	var p := at + Vector3.UP * 0.02
	for i in 17:
		var side := (i / 16.0) * 2.0 - 1.0
		var d := dir.rotated(Vector3.UP, -side * half + 0.05 * sin(i * 7.7))
		var room := float(limit.call(d))
		var tip := minf(reach * (0.98 if i % 2 == 0 else 0.74) * (1.0 - 0.1 * side * side), room)
		var root := minf(0.42 + 0.16 * absf(sin(i * 3.1)), tip)
		if tip - root < 0.08: continue
		var w := d.cross(Vector3.UP) * (0.085 if i % 2 == 0 else 0.055)
		var mid := p + d * lerpf(root, tip, 0.34)
		_leaf(p, reach, p + d * root, mid + w, p + d * tip, Color(edge, 0.9))
		_leaf(p, reach, p + d * root, mid - w, p + d * tip, Color(ink, 0.8))
	_close()


func clear() -> void:
	age = LIFE
	visible = false


## One small piece of it at `at`, for the loading card (Hero.warm_effects). clear() takes it away.
func show_once(at: Vector3) -> void:
	_open(&"", at, STONE)
	face(at, at + Vector3.UP * 0.2, at + Vector3(0.2, 0.2, 0), at + Vector3(0.2, 0, 0), Color.WHITE, Color.WHITE)
	_close()


func _process(delta: float) -> void:
	if not visible: return
	age += delta
	if age >= LIFE: visible = false
	else: paint.set_shader_parameter("age", age)


func _open(what: StringName, at: Vector3, cold: Color) -> void:
	kind = what
	begin()
	custom_aabb = AABB(at - Vector3(3, 1, 3), Vector3(6, 2, 6))
	paint.set_shader_parameter("cold", cold)


func _close() -> void:
	upload()
	age = 0.0
	paint.set_shader_parameter("age", 0.0)
	visible = _n > 0


func _share(p: Vector3, reach: float, v: Vector3) -> Vector2:
	return Vector2(p.distance_to(v) / reach, 0.0)


func _line(p: Vector3, reach: float, a: Vector3, b: Vector3, w: float, end_w: float, ink: Color) -> void:
	var side := (b - a).cross(Vector3.UP).normalized()
	var n := _n
	face(a - side * w * 0.5, a + side * w * 0.5, b + side * end_w * 0.5, b - side * end_w * 0.5, ink, ink)
	for i in range(n, _n): _uv(i, _share(p, reach, _points[i]))


func _leaf(p: Vector3, reach: float, a: Vector3, b: Vector3, c: Vector3, ink: Color) -> void:
	var n := _n
	tri(a, b, c, ink)
	for i in range(n, _n): _uv(i, _share(p, reach, _points[i]))


## A dark round stain, strongest in the middle.
func _stain(p: Vector3, r: float, ink: Color) -> void:
	for i in range(0, N, 4):
		var n := _n
		tri(p, p + DIRS[i] * r, p + DIRS[(i + 4) % N] * r, ink)
		_colors[n + 1] = Color(ink, 0.0)
		_colors[n + 2] = Color(ink, 0.0)
