class_name Cam
extends Node3D
## The eye behind the hero: turned by the mouse, pulled in by walls, widened by speed.

var yaw := 0.0
var pitch := -0.16
var far := 7.6
var caught := false          ## the mouse belongs to the camera
var kick := 0.0              ## a great skill: the view opens for a moment
var fixed := {}              ## a scene: {eye, at, fov}
var eye: Camera3D
var _pivot := Vector3.ZERO
var _now := 7.6
var _fov := 66.0
var _t := 0.0
var speed_lines := 0.0
var _lift := 0.0


func _ready() -> void:
	eye = Camera3D.new()
	eye.near = 0.12
	eye.far = 1600.0
	eye.fov = 66.0
	add_child(eye)
	eye.make_current()


func ahead() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func grab(on: bool) -> void:
	caught = on
	if not G.automated:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func turn(by: Vector2) -> void:
	var s: float = 0.0026 * G.settings.mouse
	yaw = wrapf(yaw - by.x * s, -PI, PI)
	pitch = clampf(pitch - by.y * s * (-1.0 if G.settings.flip_y else 1.0), -1.25, 0.75)


func behind(h: Actor) -> void:
	yaw = h.yaw
	_pivot = h.global_position + Vector3(0, 1.7, 0)


func frame(delta: float) -> void:
	_t += delta
	kick = maxf(kick - delta * 0.6, 0.0)
	if not fixed.is_empty():
		eye.global_position = fixed.eye
		eye.look_at(fixed.at)
		eye.fov = fixed.get("fov", 50.0)
		return
	var h: Fighter = G.hero
	if h == null:
		return
	if h.locked and is_instance_valid(h.locked):
		var d := h.flat_to(h.locked.global_position)
		yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-5.0 * delta))
	var goal := h.global_position + Vector3(0, 1.75, 0)
	var big := 0.0
	for m: Mob in G.game.mobs:
		if m.alive and m.big() and m.state != "rest" and m.global_position.distance_to(h.global_position) < 40.0:
			big = maxf(big, 1.0 if m.data.size == "world" else 0.55)
	goal.y += big * 1.0
	_pivot.x = lerpf(_pivot.x, goal.x, 1.0 - exp(-22.0 * delta))
	_pivot.z = lerpf(_pivot.z, goal.z, 1.0 - exp(-22.0 * delta))
	_pivot.y = lerpf(_pivot.y, goal.y, 1.0 - exp(-13.0 * delta))
	if _pivot.distance_to(goal) > 12.0:
		_pivot = goal
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var want := far + big * 5.0 + kick * 2.6 + (1.6 if h.gliding else 0.0)
	var side := b.x * 0.35
	var to := _pivot + side + b.z * want
	var open: float = G.world.sight(_pivot, to)
	var d := want * open
	_now = d if d < _now else lerpf(_now, d, 1.0 - exp(-5.0 * delta))
	var p := _pivot + side + b.z * _now
	# a slope behind him lifts the eye instead of pushing it into his neck
	var low := -99.0
	for o: Vector3 in [Vector3.ZERO, b.x * 0.9, b.x * -0.9, b.z * -1.6]:
		low = maxf(low, G.world.ground(p.x + o.x, p.z + o.z) + 0.6 - p.y)
	_lift = maxf(low, lerpf(_lift, maxf(low, 0.0), 1.0 - exp(-8.0 * delta)))
	if _lift > 0.01:
		p.y += _lift
		b = Basis.looking_at(_pivot + side - b.z * 14.0 - p)
	var fast := clampf((Vector2(h.vel.x, h.vel.z).length() - 9.0) / 6.0, 0.0, 1.0)
	if h.dash_t > 0.0 or h.lunge_t > 0.0:
		fast = 1.0
	speed_lines = lerpf(speed_lines, fast if h.speed_now > 11.0 or not h.zip.is_empty() else 0.0, 1.0 - exp(-6.0 * delta))
	_fov = lerpf(_fov, G.settings.fov + fast * 9.0 + kick * 12.0, 1.0 - exp(-7.0 * delta))
	var s: float = G.fx.shake * G.fx.shake * G.settings.shake
	eye.global_position = p + (b.x * sin(_t * 71.0) + b.y * sin(_t * 83.0 + 1.0)) * s * 0.30
	eye.global_basis = b * Basis(Vector3.BACK, sin(_t * 63.0) * s * 0.035)
	eye.fov = _fov
	# too near: he thins out instead of filling the view
	h.rig.every("veil", clampf(1.0 - (_now - 1.2) / 1.0, 0.0, 0.85))
