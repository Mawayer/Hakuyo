class_name Bolt
extends RefCounted
## A thrown spirit: flies, bends toward its target, strikes the first foe it meets.

var by: Actor
var p := Vector3.ZERO
var v := Vector3.ZERO
var target: Actor
var strength := 1.0
var col := Color.WHITE
var size := 0.4
var life := 1.6
var homing := 7.0
var orb: MeshInstance3D
var hits_r := 0.5
var _t := 0.0


func shoot(who: Actor, from: Vector3, velocity: Vector3, at: Variant, power: float, colour: Color, big := 0.4) -> void:
	by = who
	p = from
	v = velocity
	target = at if is_instance_valid(at) else null  # it may have vanished since the swing began
	strength = power
	col = colour
	size = big
	hits_r = big + 0.25
	orb = G.fx.orb(p, size, col)
	G.game.bolts.append(self)


func fly(delta: float) -> bool:
	if not is_instance_valid(by):
		G.fx.drop(orb)
		return false
	life -= delta
	_t += delta
	if not is_instance_valid(target) or not target.alive:
		target = null
	if target and homing > 0.0:
		var to := (target.middle() - p).normalized()
		v = v.normalized().slerp(to, 1.0 - exp(-homing * (0.4 + _t * 3.0) * delta)) * v.length()
	p += v * delta
	orb.global_position = p
	G.fx.spark(p, -v * 0.12, 0.28, size * 0.42, col, Fx.STREAK, 0.0, 2.0)
	var foes: Array = G.game.foes_of(by)
	for m: Actor in foes:
		if m.alive and _touch(m):
			_burst(m)
			return false
	if life <= 0.0 or G.world.ground(p.x, p.z) > p.y:
		_burst(null)
		return false
	return true


func _touch(m: Actor) -> bool:
	var base := m.global_position
	var y := clampf(p.y, base.y + 0.2, base.y + m.tall)
	return Vector3(base.x, y, base.z).distance_to(p) < hits_r + m.radius


func _burst(m: Actor) -> void:
	G.fx.drop(orb)
	G.fx.star(p, col, size * 2.6, 0.16)
	if m == null:
		G.fx.burst(p, col, 5, 6.0, 0.1)
		return
	if by is Fighter:
		(by as Fighter).strike_one(m, strength, {"col": col, "knock": 0.8})
		if not (by as Fighter).quiet:
			G.fx.petals(p, col, 4, 4.0, 0.2, 0.7)
			G.fx.quake(0.05)
	elif is_instance_valid(by):
		var b := by.roll(strength)
		b.push = Vector3(v.x, 0, v.z).normalized() * 5.0
		m.hurt(by, b)
