class_name Actor
extends Node3D
## Anyone with a body: feet at global_position, facing along -Z turned by `yaw`. Moves on the world's own ground.

const GRAVITY := 30.0

var team := 0               ## 0 people, 1 monsters
var title := ""
var level := 1
var hp := 100.0
var max_hp := 100.0
var attack := 100.0
var defense := 10.0
var crit := 0.10
var crit_damage := 1.6
var haste := 0.0
var barrier := 0.0          ## soaks damage first
var barrier_until := 0.0
var alive := true
var radius := 0.45
var tall := 1.5
var rig: Rig
var vel := Vector3.ZERO     ## what he wills (flat) and how he falls (y)
var shove := Vector3.ZERO   ## what others do to him; it dies out
var yaw := 0.0
var turn_speed := 14.0
var face_yaw := 0.0
var grounded := true
var stand := -999.0         ## the floor's height when it is a bridge, an isle or a roof
var step_up := 0.6
var untouchable := 0.0      ## seconds
var freeze := 0.0           ## hit stop: the pose holds, the world does not
var untiring := 0.0
var age := 0.0
var slow := 0.0
var last_hit_by: Actor


func setup(kind: String, height: float, colour := Color.WHITE) -> void:
	tall = height
	rig = Rig.make(kind, height, colour)
	add_child(rig)


func dir() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func middle() -> Vector3:
	return global_position + Vector3(0, tall * 0.55, 0)


func face(d: Vector3, now := false) -> void:
	if d.x * d.x + d.z * d.z < 0.0001:
		return
	face_yaw = atan2(-d.x, -d.z)
	if now:
		yaw = face_yaw


func flat_to(o: Vector3) -> Vector3:
	var d := o - global_position
	d.y = 0.0
	return d


## Carries the body for a moment: will, shove, gravity, ground. Slopes and stairs cost nothing.
func carry(delta: float, falls := true) -> void:
	var p := global_position
	var flat := Vector3(vel.x, 0, vel.z) + shove
	shove = shove.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	var move := flat * delta
	var steps := maxi(1, ceili(move.length() / 0.55))
	for i in steps:
		p = G.world.walk(p, move / steps, radius, not grounded)
		if grounded:
			var f: Vector2 = G.world.floor_at(p.x, p.y, p.z, step_up)
			if p.y - f.x < 1.1 + move.length() / steps * 1.6 and vel.y <= 0.0:
				p.y = f.x
				stand = f.x if f.y > 0.5 else -999.0
			else:
				grounded = false
				left_ground()
	if not grounded and falls:
		vel.y -= GRAVITY * delta
		p.y += vel.y * delta
		var f: Vector2 = G.world.floor_at(p.x, p.y - vel.y * delta, p.z, 0.35)
		stand = f.x if f.y > 0.5 else -999.0
		if p.y <= f.x and vel.y <= 0.0:
			var speed := -vel.y
			p.y = f.x
			vel.y = 0.0
			grounded = true
			landed(speed)
	global_position = p


func left_ground() -> void:
	pass


func landed(_speed: float) -> void:
	pass


## Time passes for the body: turning, the pose, the shadow.
func pose(delta: float) -> void:
	age += delta
	untouchable = maxf(untouchable - delta, 0.0)
	slow = maxf(slow - delta, 0.0)
	if barrier > 0.0 and age > barrier_until:
		barrier = 0.0
	yaw = lerp_angle(yaw, face_yaw, 1.0 - exp(-turn_speed * delta))
	rotation.y = yaw
	if freeze > 0.0:
		freeze -= delta
		rig.tick(delta * 0.06)
	else:
		rig.tick(delta)


var _stood := -1.0
func shade() -> void:
	if absf(stand - _stood) > 0.02:
		_stood = stand
		rig.every("stand", stand)


# ---------------------------------------------------------------- blows
## Rolls the damage of a blow this strong (1 = one plain attack).
func roll(power: float, more_crit := 0.0) -> Dictionary:
	var c := randf() < crit + more_crit
	return {"amount": attack * power * randf_range(0.93, 1.07) * (crit_damage if c else 1.0), "crit": c, "heavy": false, "push": Vector3.ZERO, "lift": 0.0}


func hurt(by: Actor, blow: Dictionary) -> float:
	if not alive or untouchable > 0.0:
		return 0.0
	var k := 100.0 + 30.0 * (by.level if by else level)
	var amount: float = maxf(blow.amount * k / (k + defense), 1.0)
	last_hit_by = by
	if barrier > 0.0:
		var soaked := minf(barrier, amount)
		barrier -= soaked
		amount -= soaked
	hp = maxf(hp - amount, 0.0)
	rig.flash(0.85 if tall < 3.0 else 0.32)
	if hp <= 0.0:
		alive = false
		died(by)
	return amount


func heal(amount: float) -> void:
	if alive:
		hp = minf(hp + amount, max_hp)


func died(_by: Actor) -> void:
	pass


func shield(amount: float, seconds: float) -> void:
	barrier = maxf(barrier, amount)
	barrier_until = age + seconds
