class_name Monster
extends CharacterBody3D
## Chibi cultist enemy. Step 4: passive target (takes hits, flashes, knockback,
## stagger with immunity, death dissolve, respawn). Step 6 adds the AI states.

signal hp_changed(hp: float, max_hp: float)
signal damaged(hit: HitInfo)
signal died
signal respawned

enum State { IDLE, NOTICE, CHASE, WINDUP, ATTACK, RECOVERY, HURT, STUNNED, DEAD }

const RADIUS := 0.38

@export var spawn_yaw_deg := 45.0

var state := State.IDLE
var state_time := 0.0
var facing_yaw := 0.0
var hp := 160.0
var max_hp := 160.0
## F7 toggles: a passive monster never attacks.
var passive := false

var _knock := Vector3.ZERO
var _move_vel := Vector3.ZERO
var _flash := 0.0
var _stagger_time := 0.0
var _stagger_immune := 0.0
var _spawn_immune := 0.0
var _dissolve := 0.0

@onready var visual: CharacterVisual = $Visual
@onready var blob: MeshInstance3D = $BlobShadow
@onready var collision: CollisionShape3D = $CollisionShape3D

var _arena: Node


func _ready() -> void:
	add_to_group("enemy")
	_arena = get_tree().get_first_node_in_group("arena")
	facing_yaw = deg_to_rad(spawn_yaw_deg)
	rotation.y = facing_yaw
	max_hp = Game.tuning.monster_max_hp
	hp = max_hp


func hit_radius() -> float:
	return RADIUS


func can_be_hit() -> bool:
	return state != State.DEAD and _spawn_immune <= 0.0


func forward() -> Vector3:
	return Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))


# ================================================================ loop
func _physics_process(delta: float) -> void:
	var t := Game.tuning
	state_time += delta
	_stagger_immune = maxf(_stagger_immune - delta, 0.0)
	_spawn_immune = maxf(_spawn_immune - delta, 0.0)
	match state:
		State.IDLE:
			_move_vel = _move_vel.move_toward(Vector3.ZERO, t.deceleration * delta)
			var hero := _hero()
			if hero:
				var to := CombatMath.flat(hero.global_position - global_position)
				if to.length() > 0.1:
					facing_yaw = rotate_toward(facing_yaw, Hero.yaw_of(to), deg_to_rad(240.0) * delta)
		State.HURT, State.STUNNED:
			_move_vel = Vector3.ZERO
			if state_time >= _stagger_time:
				_stagger_immune = t.monster_stagger_immunity
				_set_state(State.IDLE)
		State.DEAD:
			_move_vel = Vector3.ZERO
			_tick_dead(delta)
	velocity = _move_vel + _knock
	_knock = _knock.move_toward(Vector3.ZERO, t.knockback_friction * delta)
	move_and_slide()
	var p := global_position
	if _arena:
		p = _arena.clamp_to_floor(p, RADIUS)
	p.y = 0.0
	global_position = p
	rotation.y = facing_yaw


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta / maxf(Game.tuning.flash_duration, 0.01), 0.0)
		visual.set_flash(_flash * Game.tuning.flash_scale)
	_update_pose()


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0


func _hero() -> Hero:
	return get_tree().get_first_node_in_group("hero") as Hero


# ================================================================ damage
func take_hit(hit: HitInfo) -> void:
	if not can_be_hit():
		return
	var t := Game.tuning
	hp = maxf(hp - hit.damage, 0.0)
	hp_changed.emit(hp, max_hp)
	damaged.emit(hit)
	_flash = 1.0
	_knock = hit.knock_dir * hit.knockback
	if hp <= 0.0:
		_die()
		return
	# stagger unless recently staggered (no stun-lock); finishers/counters always stagger
	if _stagger_immune <= 0.0 or hit.is_finisher or hit.is_counter:
		_stagger_time = hit.stagger
		_set_state(State.HURT)


## Hero perfect-blocked our attack: stunned and open to a counter.
func on_perfect_blocked(stun: float) -> void:
	if state == State.DEAD:
		return
	_stagger_time = stun
	_knock = -forward() * 2.5
	_set_state(State.STUNNED)


func _die() -> void:
	_set_state(State.DEAD)
	collision.set_deferred("disabled", true)
	_dissolve = 0.0
	died.emit()


func _tick_dead(delta: float) -> void:
	var t := Game.tuning
	if _dissolve < 1.0:
		_dissolve = minf(state_time / 0.9, 1.0)
		visual.set_dissolve(_dissolve)
		blob.set_instance_shader_parameter("opacity", 1.0 - _dissolve)
	if state_time >= t.monster_respawn_delay:
		respawn()


## Full reset at a spawn point away from the hero, with brief spawn immunity.
func respawn() -> void:
	var t := Game.tuning
	hp = max_hp
	_knock = Vector3.ZERO
	_move_vel = Vector3.ZERO
	_flash = 0.0
	_dissolve = 0.0
	visual.set_dissolve(0.0)
	visual.set_flash(0.0)
	blob.set_instance_shader_parameter("opacity", 1.0)
	var hero := _hero()
	var h := t.arena_half_extent - 1.0
	var spot := Vector3(-h, 0, -h)
	if hero:
		var best := -1.0
		for c in [Vector3(h, 0, h), Vector3(-h, 0, h), Vector3(h, 0, -h), Vector3(-h, 0, -h)]:
			var d: float = c.distance_to(hero.global_position)
			if d > best:
				best = d
				spot = c
	global_position = spot
	reset_physics_interpolation()
	collision.set_deferred("disabled", false)
	_spawn_immune = t.monster_spawn_immunity
	_set_state(State.IDLE)
	hp_changed.emit(hp, max_hp)
	respawned.emit()


# ================================================================ placeholder animation
func _update_pose() -> void:
	var rot := Vector3.ZERO
	var scl := Vector3.ONE
	match state:
		State.IDLE:
			var s := sin(Time.get_ticks_msec() * 0.004)
			scl = Vector3(1.0 + s * 0.02, 1.0 - s * 0.02, 1.0 + s * 0.02)
		State.HURT:
			var u := clampf(state_time / maxf(_stagger_time, 0.01), 0.0, 1.0)
			rot.x = 0.45 * (1.0 - u)
			scl = Vector3(1.12, 0.88, 1.12).lerp(Vector3.ONE, u)
		State.STUNNED:
			rot.z = sin(state_time * 14.0) * 0.12
			rot.x = 0.2
		State.DEAD:
			rot.x = lerpf(0.0, 0.5, clampf(state_time * 3.0, 0.0, 1.0))
	visual.rotation = rot
	visual.scale = scl
