class_name HitSparks
extends MultiMeshInstance3D
## Every spark, glint, puff of dust and flash of floor light in the game, in one draw call (owned by Fx).
## A particle is written once, when it starts; shaders/hit_sparks.gdshader flies it from there on game
## time, so a hit-stop freezes it with the action.

enum { SHARD, STAR, DUST, GLOW }

const MAX := 400
## A burst starts this old: a hit-stop holds it already open, not as a dot.
const HEAD_START := 0.03

var _mat := ShaderMaterial.new()
var _now := 0.0
var _end := 0.0  # when the last one is over
var _next := 0
var _rng := RandomNumberGenerator.new()
## Particles started since the game began, for the checks.
var started := 0


func _ready() -> void:
	_mat.shader = preload("res://shaders/hit_sparks.gdshader")
	_mat.render_priority = 30
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)  # they are never culled: at most one short burst
	visible = false


func _process(delta: float) -> void:
	if not visible: return
	_now += delta
	if _now >= _end: clear()
	else: _mat.set_shader_parameter("now", _now)


func clear() -> void:
	visible = false
	_now = 0.0
	_end = 0.0
	_next = 0
	multimesh.visible_instance_count = 0


## `half` is half its width and length. `front`: drawn over the body it comes from.
func add(kind: int, at: Vector3, velocity: Vector3, half: Vector2, life: float, color: Color, front := true,
		gravity := 0.0, head_start := 0.0) -> void:
	if not visible:
		visible = true
		_mat.set_shader_parameter("now", 0.0)
	multimesh.set_instance_transform(_next, Transform3D(velocity, Vector3(half.x, half.y, life),
			Vector3(_now - head_start, kind + (0.5 if front else 0.0), gravity), at))
	multimesh.set_instance_color(_next, color)
	_next = (_next + 1) % MAX
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next if _next > 0 else MAX)
	_end = maxf(_end, _now + life)
	started += 1


## `count` shards thrown along `dir`, up to `spread` radians off it.
func shards(at: Vector3, dir: Vector3, spread: float, count: int, speed: Vector2, half: Vector2, life: float,
		color: Color, front := true, gravity := 9.0) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	for i in count:
		var v := d.rotated(side, spread * sqrt(_rng.randf())).rotated(d, _rng.randf() * TAU)
		var k := _rng.randf_range(0.65, 1.25)
		add(SHARD, at, v * _rng.randf_range(speed.x, speed.y), half * k, life * _rng.randf_range(0.7, 1.0),
				color if i % 4 != 1 else color.lerp(Color.WHITE, 0.7), front, gravity, HEAD_START)


## Puffs of dust pushed out along the floor from `at`, all around or (dir) one way.
func dust(at: Vector3, dir: Vector3, count: int, speed: float, size: float, color: Color) -> void:
	var from := _rng.randf() * TAU
	for i in count:
		var d := Vector3.FORWARD.rotated(Vector3.UP, from + TAU * i / count)
		if dir != Vector3.ZERO: d = (d * 0.7 + dir.normalized()).normalized()
		var r := size * _rng.randf_range(0.7, 1.3)
		add(DUST, at + d * 0.08 + Vector3.UP * size * 0.5, (d + Vector3.UP * 0.35) * speed * _rng.randf_range(0.6, 1.1),
				Vector2(r, r), _rng.randf_range(0.4, 0.6), color, false, -0.4, HEAD_START)
