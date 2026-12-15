extends Node
## Crescent (Q) outside the Crossing: the hero's released crescent travels forward as a
## wave and hits the first living enemy it meets, the same numbers as the Crossing's
## (scripts/crossing/crossing.gd _cast / _advance_wave, which keeps its own copy).
## The hero adds this node in the combat arena and the story; the Crossing handles its own.

const MAX_RANGE := 6.0
const SPEED := 14.0
const HALF_WIDTH := 0.6
const GOLD := Color("ffd178")

var hero: Hero
var casts := 0
var impacts := 0
var _left := 0.0
var _pos := Vector3.ZERO
var _dir := Vector3.ZERO


func _ready() -> void:
	hero.crescent_released.connect(_cast)


func _cast(origin: Vector3, dir: Vector3) -> void:
	casts += 1
	_dir = dir
	_pos = origin
	_left = MAX_RANGE
	var at := origin + Vector3.UP * 0.56
	Fx.slash(at, dir, 0.87, 164, 0.32, GOLD, 0.22, false, 0.28)
	for i in 2:
		var rim := 0.81 - 0.14 * i
		Fx.slash(at - dir * rim, dir, rim, 110, 0.24 if i == 0 else 0.17,
				Color("ff4261") if i == 0 else Color("bf81ff"), MAX_RANGE / SPEED, false, 0.18, dir * SPEED)
	Sfx.play(&"swing_heavy")


func _physics_process(delta: float) -> void:
	if _left <= 0.0:
		return
	var old := _pos
	var step := minf(_left, delta * SPEED)
	_left -= step
	_pos += _dir * step
	var target: Monster = null
	var best := INF
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m == null or not m.can_be_hit():
			continue
		var contact := Geometry3D.get_closest_point_to_segment(m.global_position, old, _pos)
		if contact.distance_to(m.global_position) > HALF_WIDTH + m.hit_radius():
			continue
		var along := old.distance_to(contact)
		if along < best:
			best = along
			target = m
	if target == null:
		return
	_left = 0.0
	Fx.finish_crescent()
	impacts += 1
	var hit := HitInfo.new()
	hit.attacker = hero
	hit.kind = &"crescent"
	hit.source_pos = old
	hit.raw_damage = hero.attack_damages()[0] * 2.2
	hit.is_crit = randf() < hero.crit_rate
	hit.crit_multiplier = hero.crit_damage
	hit.knock_dir = _dir
	hit.knockback = 5.5
	hit.stagger = 0.49
	hit.hitstop = 0.054
	hit.shake = 0.32
	hit.contact = Geometry3D.get_closest_point_to_segment(target.global_position, old, _pos) + Vector3.UP * 0.55
	target.take_hit(hit)
	hero.record_skill_hit(hit)
	Fx.hit_feel(hit)
	Fx.enemy_hit(target.global_position, hit)
	Fx.ring(target.global_position, 1.9, GOLD)
	Sfx.play(&"hit_crit")


func _exit_tree() -> void:
	if _left > 0.0:
		Fx.finish_crescent()
