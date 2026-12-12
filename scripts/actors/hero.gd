class_name Hero
extends CharacterBody3D
## Player character. Logic runs on the XZ plane; facing is a yaw where the
## actor's -Z is "forward". The Visual child holds the model (CharacterVisual).
##
## States: MOVE, ATTACK (3-hit combo + counter), BLOCK, DODGE, HURT, DEAD.
## All timings come from Game.tuning (config/tuning.tres), in seconds.
## Cancel priority: Dodge > Block > Attack (skills slot in above Block later).

signal hp_changed(hp: float, max_hp: float)
signal combo_changed(count: int)
signal perfect_blocked
signal died

enum State { MOVE, ATTACK, BLOCK, DODGE, SKILL, HURT, DEAD }

const RADIUS := 0.3
const CHEST_HEIGHT := 0.55

## Initial facing. -135 = toward the camera (screen down).
@export var spawn_yaw_deg := -135.0

var state := State.MOVE
## Seconds spent in the current state (actor time: freezes in hit stop).
var state_time := 0.0
var facing_yaw := 0.0
var aim_point := Vector3.ZERO
## Unit vector on XZ toward the cursor (or current facing inside the dead zone).
var aim_dir := Vector3.FORWARD
var move_input := Vector3.ZERO

var hp := 100.0
var max_hp := 100.0
var god_mode := false
## Consecutive hits landed (resets after a short pause; shown by the HUD).
var combo_count := 0

var combo_index := 0
var is_counter := false
var _hit_set := {}
var _slash_done := false
var _lunge_dir := Vector3.ZERO
var _lunge_speed := 0.0
var _lunge_left := 0.0
var _move_vel := Vector3.ZERO
var _knock := Vector3.ZERO
var _buffer := &""
var _buffer_age := 99.0
var _dodge_cd := 0.0
var _dodge_dir := Vector3.FORWARD
var _iframes := 0.0
var _counter_left := 0.0
var _combo_timer := 0.0
var _hurt_time := 0.3
var _flash := 0.0

@onready var visual: CharacterVisual = $Visual
@onready var aim_marker: MeshInstance3D = $AimMarker
@onready var block_shield: MeshInstance3D = $BlockShield
@onready var debug_arc: MeshInstance3D = $DebugArc

var _rig: Node
var _arena: Node


func _ready() -> void:
	add_to_group("hero")
	facing_yaw = deg_to_rad(spawn_yaw_deg)
	rotation.y = facing_yaw
	max_hp = Game.tuning.hero_max_hp
	hp = max_hp
	_rig = get_tree().get_first_node_in_group("camera_rig")
	_arena = get_tree().get_first_node_in_group("arena")
	aim_marker.top_level = true
	aim_marker.visible = Game.debug_draw
	Game.debug_draw_changed.connect(func(on: bool) -> void: aim_marker.visible = on)
	block_shield.material_override = Game.make_toon_material(null, Color(0.3, 0.28, 0.32))
	block_shield.visible = false
	debug_arc.visible = false
	Fx.prewarm.call_deferred(global_position)


# ================================================================ main loop
func _physics_process(delta: float) -> void:
	var t := Game.tuning
	_update_aim()
	move_input = _read_move_input()
	_poll_inputs(delta)
	_dodge_cd = maxf(_dodge_cd - delta, 0.0)
	_iframes = maxf(_iframes - delta, 0.0)
	_counter_left = maxf(_counter_left - delta, 0.0)
	_combo_timer -= delta
	if _combo_timer <= 0.0 and combo_count > 0:
		combo_count = 0
		combo_changed.emit(0)
	state_time += delta
	var lunge := Vector3.ZERO
	match state:
		State.MOVE:
			_tick_move(delta)
		State.ATTACK:
			lunge = _tick_attack(delta)
		State.BLOCK:
			_tick_block(delta)
		State.DODGE:
			_tick_dodge(delta)
		State.HURT:
			_tick_hurt(delta)
		State.DEAD:
			_move_vel = _move_vel.move_toward(Vector3.ZERO, t.deceleration * delta)
	velocity = _move_vel + _knock + lunge
	_knock = _knock.move_toward(Vector3.ZERO, t.knockback_friction * delta)
	move_and_slide()
	var p := global_position
	if _arena:
		p = _arena.clamp_to_floor(p, RADIUS)
	p.y = 0.0
	global_position = p
	rotation.y = facing_yaw


func _process(delta: float) -> void:
	if aim_marker.visible:
		aim_marker.global_position = aim_point + Vector3(0, 0.03, 0)
	_update_pose()
	if _flash > 0.0:
		_flash = maxf(_flash - delta / maxf(Game.tuning.flash_duration, 0.01), 0.0)
		visual.set_flash(_flash * Game.tuning.flash_scale)


# ================================================================ helpers
func forward() -> Vector3:
	return Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))


static func yaw_of(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func is_invulnerable() -> bool:
	if _iframes > 0.0:
		return true
	if state == State.DODGE:
		var t := Game.tuning
		return state_time >= t.dodge_iframe_start and state_time <= t.dodge_iframe_end
	return false


func _read_move_input() -> Vector3:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v == Vector2.ZERO or _rig == null:
		return Vector3.ZERO
	var right: Vector3 = _rig.ground_right()
	var up: Vector3 = _rig.ground_up()
	var mag := minf(v.length(), 1.0)
	var dir := (right * v.x + up * -v.y).normalized() * mag
	# Optional compensation for the foreshortened screen-vertical axis.
	return right * dir.dot(right) + up * dir.dot(up) * Game.tuning.vertical_speed_scale


func _update_aim() -> void:
	if _rig == null:
		return
	aim_point = _rig.screen_to_ground(get_viewport().get_mouse_position())
	var to := CombatMath.flat(aim_point - global_position)
	if to.length() < Game.tuning.aim_deadzone:
		aim_dir = forward()
	else:
		aim_dir = to.normalized()


func _poll_inputs(delta: float) -> void:
	_buffer_age += delta
	if Input.is_action_just_pressed("attack"):
		_buffer = &"attack"
		_buffer_age = 0.0
	if Input.is_action_just_pressed("dodge"):
		_buffer = &"dodge"
		_buffer_age = 0.0
	if _buffer_age > Game.tuning.input_buffer_time:
		_buffer = &""


func _consume() -> void:
	_buffer = &""
	_buffer_age = 99.0


func _turn_toward(dir: Vector3, delta: float, speed_mult := 1.0) -> void:
	if dir.length_squared() < 0.0001:
		return
	facing_yaw = rotate_toward(facing_yaw, yaw_of(dir), deg_to_rad(Game.tuning.turn_speed_deg * speed_mult) * delta)


func _accelerate(target_v: Vector3, delta: float) -> void:
	var t := Game.tuning
	var rate := t.acceleration if target_v != Vector3.ZERO else t.deceleration
	_move_vel = _move_vel.move_toward(target_v, rate * delta)


func _enemies() -> Array[Node]:
	return get_tree().get_nodes_in_group("enemy")


# ================================================================ transitions
func _enter_move() -> void:
	state = State.MOVE
	state_time = 0.0
	combo_index = 0
	is_counter = false


## Dodge has top priority; returns true if a dodge started.
func _try_dodge() -> bool:
	if _buffer == &"dodge" and _dodge_cd <= 0.0:
		_consume()
		_start_dodge()
		return true
	return false


func _try_block() -> bool:
	if Input.is_action_pressed("block"):
		_enter_block()
		return true
	return false


## Starts an attack from the buffer: a counter if the window is open, else hit 1.
func _try_attack() -> bool:
	if _buffer != &"attack":
		return false
	_consume()
	if _counter_left > 0.0:
		_counter_left = 0.0
		_start_attack(2, true)
	else:
		_start_attack(0)
	return true


func _start_attack(i: int, counter := false) -> void:
	var t := Game.tuning
	state = State.ATTACK
	state_time = 0.0
	combo_index = i
	is_counter = counter
	_hit_set.clear()
	_slash_done = false
	var dir := CombatMath.assisted_aim(global_position, aim_dir, _enemies(), t.aim_assist_deg, t.aim_assist_range)
	facing_yaw = yaw_of(dir)
	_lunge_dir = dir
	_lunge_left = t.combo_lunge_time[i]
	_lunge_speed = t.combo_lunge_distance[i] / maxf(t.combo_lunge_time[i], 0.01)
	_move_vel = Vector3.ZERO


func _enter_block() -> void:
	state = State.BLOCK
	state_time = 0.0
	combo_index = 0


func _start_dodge() -> void:
	var t := Game.tuning
	state = State.DODGE
	state_time = 0.0
	combo_index = 0
	_dodge_dir = move_input.normalized() if move_input.length_squared() > 0.01 else forward()
	facing_yaw = yaw_of(_dodge_dir)
	_dodge_cd = t.dodge_cooldown + t.dodge_duration
	_move_vel = Vector3.ZERO


# ================================================================ states
func _tick_move(delta: float) -> void:
	if _try_dodge() or _try_block() or _try_attack():
		return
	_accelerate(move_input * Game.tuning.move_speed, delta)
	_turn_toward(move_input, delta)


func _tick_attack(delta: float) -> Vector3:
	var t := Game.tuning
	var i := combo_index
	var a_start := t.combo_active_start[i]
	var a_end := t.combo_active_end[i]
	_move_vel = _move_vel.move_toward(Vector3.ZERO, t.deceleration * delta)
	# lunge
	var lunge := Vector3.ZERO
	if _lunge_left > 0.0:
		var frac := minf(delta, _lunge_left) / maxf(delta, 0.0001)
		lunge = _lunge_dir * _lunge_speed * frac
		_lunge_left -= delta
	# turning is free in wind-up and recovery, locked while the blade is out
	if state_time < a_start or state_time > a_end:
		_turn_toward(aim_dir, delta, 0.6)
	# active frames
	if state_time >= a_start and not _slash_done:
		_slash_done = true
		_spawn_slash(i)
	if state_time >= a_start and state_time <= a_end:
		_do_hits(i)
	# cancels: dodge outside active frames
	if (state_time < a_start or state_time > a_end) and _try_dodge():
		return lunge
	if state_time >= t.combo_chain_start[i]:
		if _buffer == &"attack":
			_consume()
			if _counter_left > 0.0:
				_counter_left = 0.0
				_start_attack(2, true)
			elif i < 2 and not is_counter:
				_start_attack(i + 1)
			else:
				_start_attack(0)
			return lunge
		if _try_block():
			return lunge
	if state_time >= t.combo_move_cancel[i] and move_input != Vector3.ZERO:
		_enter_move()
		return lunge
	if state_time >= t.combo_duration[i]:
		_enter_move()
	return lunge


func _tick_block(delta: float) -> void:
	var t := Game.tuning
	if not Input.is_action_pressed("block"):
		_enter_move()
		return
	if _try_dodge():
		return
	if _try_attack():
		return
	_accelerate(move_input * t.move_speed * t.block_move_speed_mult, delta)
	_turn_toward(aim_dir, delta)


func _tick_dodge(_delta: float) -> void:
	var t := Game.tuning
	var dur := maxf(t.dodge_duration, 0.05)
	var u := clampf(state_time / dur, 0.0, 1.0)
	# ease-out: covers exactly dodge_distance over dodge_duration
	_move_vel = _dodge_dir * (2.0 * t.dodge_distance / dur) * (1.0 - u)
	if state_time >= t.dodge_attack_cancel and _try_attack():
		return
	if state_time >= dur:
		_move_vel = _dodge_dir * t.move_speed * 0.5 if move_input != Vector3.ZERO else Vector3.ZERO
		_enter_move()


func _tick_hurt(delta: float) -> void:
	_move_vel = _move_vel.move_toward(Vector3.ZERO, Game.tuning.deceleration * delta)
	if state_time >= _hurt_time * 0.6 and _try_dodge():
		return
	if state_time >= _hurt_time:
		_enter_move()


# ================================================================ offence
func _spawn_slash(i: int) -> void:
	var t := Game.tuning
	var finisher := i == 2
	var col := Fx.COLOR_FINISHER if finisher else Fx.COLOR_RED
	if is_counter:
		col = Fx.COLOR_VIOLET
	var life := (t.combo_active_end[i] - t.combo_active_start[i]) + 0.16
	Fx.slash(global_position + Vector3(0, CHEST_HEIGHT, 0), forward(), t.combo_range[i] * 0.85,
			t.combo_arc_deg[i], 0.42 if finisher else 0.32, col, life, i == 1)
	if Game.debug_draw:
		_show_debug_arc(t.combo_range[i], t.combo_arc_deg[i])


func _do_hits(i: int) -> void:
	var t := Game.tuning
	for e in _enemies():
		var n := e as Node3D
		var id := n.get_instance_id()
		if _hit_set.has(id) or not n.can_be_hit():
			continue
		if not CombatMath.in_arc(global_position, forward(), n.global_position, n.hit_radius(), t.combo_range[i], t.combo_arc_deg[i]):
			continue
		_hit_set[id] = true
		var hit := HitInfo.new()
		hit.attacker = self
		hit.source_pos = global_position
		hit.kind = &"counter" if is_counter else &"combo"
		hit.is_finisher = i == 2
		hit.is_counter = is_counter
		hit.is_crit = is_counter or randf() < t.crit_chance
		hit.damage = t.combo_damage[i] * (t.counter_damage_mult if is_counter else 1.0) * (t.crit_multiplier if hit.is_crit else 1.0)
		hit.knock_dir = CombatMath.flat(n.global_position - global_position).normalized()
		if hit.knock_dir == Vector3.ZERO:
			hit.knock_dir = forward()
		hit.knockback = t.combo_knockback[i] * (1.3 if is_counter else 1.0)
		hit.stagger = t.combo_stagger[i]
		hit.hitstop = t.combo_hitstop[i] * (1.3 if is_counter else 1.0)
		hit.shake = t.combo_shake[i] * (1.3 if is_counter else 1.0)
		n.take_hit(hit)
		Fx.hit_feel(hit)
		combo_count += 1
		_combo_timer = 1.6
		combo_changed.emit(combo_count)


# ================================================================ defence
## Called by enemies. Returns &"evaded", &"perfect", &"blocked" or &"hit".
func receive_hit(hit: HitInfo) -> StringName:
	var t := Game.tuning
	if state == State.DEAD:
		return &"evaded"
	if is_invulnerable():
		return &"evaded"
	var from_dir := CombatMath.flat(hit.source_pos - global_position).normalized()
	var facing_ok := from_dir == Vector3.ZERO or forward().angle_to(from_dir) <= deg_to_rad(t.block_arc_deg * 0.5)
	if state == State.BLOCK and facing_ok:
		if state_time <= t.perfect_block_window:
			_perfect_block(hit)
			return &"perfect"
		_apply_damage(hit.damage * t.block_damage_mult)
		_knock = -from_dir * t.block_knockback
		Fx.shake(0.15)
		return &"blocked"
	_apply_damage(hit.damage)
	_knock = hit.knock_dir * hit.knockback
	_flash = 1.0
	Fx.hit_feel(hit)
	if hp <= 0.0:
		_die()
	else:
		_hurt_time = maxf(t.hero_hurt_duration, hit.stagger)
		state = State.HURT
		state_time = 0.0
		combo_index = 0
		_iframes = t.hero_hurt_iframes
	return &"hit"


func _perfect_block(hit: HitInfo) -> void:
	var t := Game.tuning
	TimeManager.request(&"perfect_block", t.perfect_slowmo_scale, t.perfect_slowmo_duration, TimeManager.PRIO_SLOWMO)
	_counter_left = t.counter_window
	Fx.shake(0.3)
	if hit.attacker and hit.attacker.has_method("on_perfect_blocked"):
		hit.attacker.on_perfect_blocked(t.perfect_block_stun)
	perfect_blocked.emit()


func _apply_damage(amount: float) -> void:
	if god_mode:
		return
	hp = maxf(hp - amount, 0.0)
	hp_changed.emit(hp, max_hp)


func _die() -> void:
	state = State.DEAD
	state_time = 0.0
	TimeManager.request(&"hero_death", 0.3, 1.2, TimeManager.PRIO_DEATH)
	died.emit()


# ================================================================ placeholder animation
## Simple procedural poses so the stand-in reads clearly without animations.
## Real animated models (step 5) replace this with AnimationPlayer clips.
func _update_pose() -> void:
	var t := Game.tuning
	var rot := Vector3.ZERO
	var scl := Vector3.ONE
	var bob := 0.0
	block_shield.visible = state == State.BLOCK and visual.is_placeholder
	match state:
		State.MOVE:
			var speed := _move_vel.length() / maxf(t.move_speed, 0.01)
			bob = absf(sin(Time.get_ticks_msec() * 0.016)) * 0.06 * speed
			rot.x = -0.12 * speed
		State.ATTACK:
			var i := combo_index
			var a0 := t.combo_active_start[i]
			var a1 := t.combo_active_end[i]
			var side := -1.0 if i == 1 else 1.0
			if state_time < a0:
				var u := state_time / maxf(a0, 0.01)
				rot.y = side * 0.9 * u
				rot.x = 0.1 * u
			elif state_time <= a1 + 0.04:
				var u := clampf((state_time - a0) / maxf(a1 - a0 + 0.04, 0.01), 0.0, 1.0)
				rot.y = side * lerpf(0.9, -1.0, ease(u, 0.4))
				rot.x = -0.35 * sin(u * PI)
			else:
				var u := clampf((state_time - a1) / maxf(t.combo_duration[i] - a1, 0.01), 0.0, 1.0)
				rot.y = side * lerpf(-1.0, 0.0, u)
			if i == 2:
				scl = Vector3(1.1, 0.92, 1.1) if state_time < a0 else Vector3.ONE
		State.BLOCK:
			scl = Vector3(1.05, 0.92, 1.05)
			rot.x = 0.08
		State.DODGE:
			var u := clampf(state_time / maxf(t.dodge_duration, 0.05), 0.0, 1.0)
			rot.x = -TAU * ease(u, 0.8)
			scl = Vector3(1.0, 0.8, 1.0)
		State.HURT:
			rot.x = 0.35 * (1.0 - clampf(state_time / maxf(_hurt_time, 0.01), 0.0, 1.0))
		State.DEAD:
			rot.x = lerpf(rot.x, PI * 0.5, clampf(state_time * 3.0, 0.0, 1.0))
	visual.rotation = rot
	visual.scale = scl
	visual.position.y = visual.pivot_height + bob


func _show_debug_arc(reach: float, arc_deg: float) -> void:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var half := deg_to_rad(arc_deg) * 0.5
	im.surface_add_vertex(Vector3.ZERO)
	for s in 17:
		var a := lerpf(-half, half, s / 16.0)
		im.surface_add_vertex(Vector3(sin(a), 0, -cos(a)) * reach)
	im.surface_add_vertex(Vector3.ZERO)
	im.surface_end()
	debug_arc.mesh = im
	debug_arc.visible = true
	get_tree().create_timer(0.25).timeout.connect(func() -> void: debug_arc.visible = false)
