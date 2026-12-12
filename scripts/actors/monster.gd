class_name Monster
extends CharacterBody3D
## Chibi cultist enemy. No weapon: its attack is a lunge with a hand swipe.
##
## States: IDLE -> NOTICE -> CHASE -> WINDUP (floor telegraph fills, slow turn)
## -> ATTACK (direction locked, lunge, one hit) -> RECOVERY (punish window) -> CHASE.
## HURT / STUNNED interrupt anything but death. Stagger immunity after a stagger
## prevents stun-lock (finishers and counters still stagger). DEAD dissolves,
## then respawns away from the hero with a full reset and spawn immunity.

signal hp_changed(hp: float, max_hp: float)
signal damaged(hit: HitInfo)
signal died
signal respawned
signal attack_landed(result: StringName)

enum State { IDLE, NOTICE, CHASE, WINDUP, ATTACK, RECOVERY, HURT, STUNNED, DEAD }

const RADIUS := 0.38
const CHEST_HEIGHT := 0.5

@export var spawn_yaw_deg := 45.0

var state := State.IDLE
var state_time := 0.0
var facing_yaw := 0.0
var hp := 160.0
var max_hp := 160.0
## F7 toggles: a passive monster never attacks (still notices and turns).
var passive := false

var _knock := Vector3.ZERO
var _move_vel := Vector3.ZERO
var _flash := 0.0
var _stagger_time := 0.0
var _stagger_immune := 0.0
var _spawn_immune := 0.0
var _attack_cd := 0.0
var _dissolve := 0.0
var _attack_dir := Vector3.FORWARD
var _lunge_left := 0.0
var _hit_done := false
var _tele_flash := 0.0

@onready var visual: CharacterVisual = $Visual
@onready var blob: MeshInstance3D = $BlobShadow
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var telegraph: MeshInstance3D = $Telegraph

var _arena: Node
var _hero: Hero


func _ready() -> void:
	add_to_group("enemy")
	_arena = get_tree().get_first_node_in_group("arena")
	facing_yaw = deg_to_rad(spawn_yaw_deg)
	rotation.y = facing_yaw
	max_hp = Game.tuning.monster_max_hp
	hp = max_hp
	telegraph.visible = false
	_prewarm_frames = 3  # draw the telegraph (shader compile) under the floor for a few frames
	_apply_telegraph_shape()
	Game.tuning_reloaded.connect(_apply_telegraph_shape)


func hit_radius() -> float:
	return RADIUS


func can_be_hit() -> bool:
	return state != State.DEAD and _spawn_immune <= 0.0


func forward() -> Vector3:
	return Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))


func is_attacking() -> bool:
	return state == State.WINDUP or state == State.ATTACK


# ================================================================ loop
func _physics_process(delta: float) -> void:
	var t := Game.tuning
	state_time += delta
	_stagger_immune = maxf(_stagger_immune - delta, 0.0)
	_spawn_immune = maxf(_spawn_immune - delta, 0.0)
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	var lunge := Vector3.ZERO
	match state:
		State.IDLE:
			_tick_idle(delta)
		State.NOTICE:
			_decel(delta)
			_face_hero(delta, t.monster_turn_speed_deg)
			if state_time >= t.monster_notice_time:
				_set_state(State.CHASE)
		State.CHASE:
			_tick_chase(delta)
		State.WINDUP:
			_tick_windup(delta)
		State.ATTACK:
			lunge = _tick_attack(delta)
		State.RECOVERY:
			_decel(delta)
			if state_time >= t.monster_recovery:
				_attack_cd = t.monster_attack_cooldown
				_set_state(State.CHASE)
		State.HURT, State.STUNNED:
			_move_vel = Vector3.ZERO
			if state_time >= _stagger_time:
				_stagger_immune = t.monster_stagger_immunity
				_set_state(State.CHASE)
		State.DEAD:
			_move_vel = Vector3.ZERO
			_tick_dead(delta)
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
	if _flash > 0.0:
		_flash = maxf(_flash - delta / maxf(Game.tuning.flash_duration, 0.01), 0.0)
		visual.set_flash(_flash * Game.tuning.flash_scale)
	_update_telegraph(delta)
	_update_pose()


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0
	_on_enter(s)


func _on_enter(s: State) -> void:
	var t := Game.tuning
	match s:
		State.IDLE, State.NOTICE, State.RECOVERY:
			visual.play(&"idle", 1.0, -1.0, 0.15)
		State.CHASE:
			visual.play(&"walk", 1.0, -1.0, 0.15)
		State.WINDUP:
			var c := visual.clip(&"attack")
			var hold: float = c.get("windup_hold", 0.2)
			visual.play(&"attack", clampf(hold / maxf(t.monster_windup, 0.05), 0.05, 4.0), 0.0, 0.1)
			Sfx.play(&"monster_windup")
		State.ATTACK:
			var c2 := visual.clip(&"attack")
			var hold2: float = c2.get("windup_hold", 0.2)
			var impact: float = c2.get("impact", 0.33)
			visual.play(&"attack", clampf((impact - hold2) / maxf(t.monster_attack_active_start, 0.02), 0.2, 6.0), hold2, 0.0)
		State.HURT:
			visual.play(&"hurt", visual.speed_to_fit(&"hurt", maxf(_stagger_time, 0.15)), -1.0, 0.04)
		State.STUNNED:
			visual.play(&"hurt", visual.speed_to_fit(&"hurt", _stagger_time) * 0.7, -1.0, 0.04)
		State.DEAD:
			visual.play(&"death", 1.4, -1.0, 0.05)
			Sfx.play(&"monster_death")


func _hero_ref() -> Hero:
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group("hero") as Hero
	return _hero


func _hero_alive() -> bool:
	var h := _hero_ref()
	return h != null and h.state != Hero.State.DEAD


func _to_hero() -> Vector3:
	var h := _hero_ref()
	return CombatMath.flat(h.global_position - global_position) if h else Vector3.ZERO


func _face_hero(delta: float, deg_per_s: float) -> void:
	var to := _to_hero()
	if to.length() > 0.05:
		facing_yaw = rotate_toward(facing_yaw, Hero.yaw_of(to), deg_to_rad(deg_per_s) * delta)


func _decel(delta: float) -> void:
	_move_vel = _move_vel.move_toward(Vector3.ZERO, Game.tuning.deceleration * delta)


# ================================================================ AI states
func _tick_idle(delta: float) -> void:
	_decel(delta)
	if not _hero_alive():
		return
	_face_hero(delta, 200.0)
	if _to_hero().length() <= Game.tuning.monster_notice_range:
		_set_state(State.NOTICE)


func _tick_chase(delta: float) -> void:
	var t := Game.tuning
	if not _hero_alive():
		_set_state(State.IDLE)
		return
	var to := _to_hero()
	var dist := to.length()
	_face_hero(delta, t.monster_turn_speed_deg)
	var want := Vector3.ZERO
	if dist > t.monster_attack_range * 0.8:
		want = to / maxf(dist, 0.001) * t.monster_move_speed
	_move_vel = _move_vel.move_toward(want, t.acceleration * 0.5 * delta)
	if visual.has_anims():
		var ref: float = visual.clip(&"walk").get("ref_speed", 1.3)
		visual.set_speed(clampf(_move_vel.length() / ref, 0.6, 2.0) if _move_vel.length() > 0.2 else 0.6)
	if passive:
		return
	if dist <= t.monster_attack_range and _attack_cd <= 0.0:
		_set_state(State.WINDUP)


func _tick_windup(delta: float) -> void:
	var t := Game.tuning
	_decel(delta)
	_face_hero(delta, t.monster_windup_turn_deg)
	if state_time >= t.monster_windup:
		_attack_dir = forward()  # direction locks here
		_lunge_left = t.monster_lunge_time
		_hit_done = false
		_set_state(State.ATTACK)


func _tick_attack(delta: float) -> Vector3:
	var t := Game.tuning
	_move_vel = Vector3.ZERO
	var lunge := Vector3.ZERO
	if _lunge_left > 0.0:
		var frac := minf(delta, _lunge_left) / maxf(delta, 0.0001)
		lunge = _attack_dir * (t.monster_lunge_distance / maxf(t.monster_lunge_time, 0.01)) * frac
		_lunge_left -= delta
	if not _hit_done and state_time >= t.monster_attack_active_start and state_time <= t.monster_attack_active_end:
		_try_hit_hero()
	if state_time >= t.monster_attack_active_start and _tele_flash <= 0.0 and telegraph.visible:
		_tele_flash = 1.0
		Fx.swipe(global_position + Vector3(0, CHEST_HEIGHT, 0), _attack_dir, t.monster_attack_reach)
		Sfx.play(&"monster_swipe", global_position)
	if state_time >= t.monster_attack_duration:
		_set_state(State.RECOVERY)
	return lunge


func _try_hit_hero() -> void:
	var t := Game.tuning
	var h := _hero_ref()
	if h == null:
		return
	if not CombatMath.in_arc(global_position, _attack_dir, h.global_position, Hero.RADIUS, t.monster_attack_reach, t.monster_attack_arc_deg):
		return
	_hit_done = true
	var hit := HitInfo.new()
	hit.attacker = self
	hit.source_pos = global_position
	hit.kind = &"monster"
	hit.damage = t.monster_damage
	hit.knock_dir = CombatMath.flat(h.global_position - global_position).normalized()
	if hit.knock_dir == Vector3.ZERO:
		hit.knock_dir = _attack_dir
	hit.knockback = t.monster_knockback
	hit.stagger = t.hero_hurt_duration
	hit.hitstop = t.monster_hitstop
	hit.shake = t.monster_shake
	var result := h.receive_hit(hit)
	attack_landed.emit(result)
	if result == &"blocked":
		_knock = -_attack_dir * 2.0


# ================================================================ damage
func take_hit(hit: HitInfo) -> void:
	if not can_be_hit():
		return
	hp = maxf(hp - hit.damage, 0.0)
	hp_changed.emit(hp, max_hp)
	damaged.emit(hit)
	_flash = 1.0
	_knock = hit.knock_dir * hit.knockback
	if hp <= 0.0:
		_die()
		return
	# stagger unless recently staggered (no stun-lock); finishers/counters always stagger
	if state == State.STUNNED:
		return
	if _stagger_immune <= 0.0 or hit.is_finisher or hit.is_counter:
		_stagger_time = hit.stagger
		_set_state(State.HURT)
	elif state == State.IDLE:
		_set_state(State.NOTICE)


## Hero perfect-blocked our attack: stunned and open to a counter.
func on_perfect_blocked(stun: float) -> void:
	if state == State.DEAD:
		return
	_stagger_time = stun
	_knock = -forward() * 2.5
	_set_state(State.STUNNED)


func _die() -> void:
	collision.set_deferred("disabled", true)
	_dissolve = 0.0
	_set_state(State.DEAD)
	TimeManager.request(&"monster_death", 0.35, 0.45, TimeManager.PRIO_DEATH)
	died.emit()


func _tick_dead(_delta: float) -> void:
	var t := Game.tuning
	var start := 0.45
	if _dissolve < 1.0 and state_time > start:
		_dissolve = minf((state_time - start) / 0.9, 1.0)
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
	_attack_cd = t.monster_attack_cooldown
	_stagger_immune = 0.0
	visual.set_dissolve(0.0)
	visual.set_flash(0.0)
	blob.set_instance_shader_parameter("opacity", 1.0)
	var hero := _hero_ref()
	var h := t.arena_half_extent - 1.0
	var spot := Vector3(-h, 0, -h)
	if hero:
		var best := -1.0
		for c in [Vector3(h, 0, h), Vector3(-h, 0, h), Vector3(h, 0, -h), Vector3(-h, 0, -h)]:
			var d: float = c.distance_to(hero.global_position)
			if d > best:
				best = d
				spot = c
		facing_yaw = Hero.yaw_of(CombatMath.flat(hero.global_position - spot).normalized())
	global_position = spot
	rotation.y = facing_yaw
	reset_physics_interpolation()
	collision.set_deferred("disabled", false)
	_spawn_immune = t.monster_spawn_immunity
	_set_state(State.IDLE)
	Fx.spawn_puff(spot)
	Sfx.play(&"respawn")
	hp_changed.emit(hp, max_hp)
	respawned.emit()


# ================================================================ telegraph
func _apply_telegraph_shape() -> void:
	var t := Game.tuning
	var half := t.monster_attack_reach + 0.25
	var pm := telegraph.mesh as PlaneMesh
	pm.size = Vector2(half * 2.0, half * 2.0)
	var mat := telegraph.material_override as ShaderMaterial
	mat.set_shader_parameter("reach", t.monster_attack_reach)
	mat.set_shader_parameter("half_size", half)
	mat.set_shader_parameter("arc_deg", t.monster_attack_arc_deg)


var _prewarm_frames := 0
func _update_telegraph(delta: float) -> void:
	var t := Game.tuning
	if _prewarm_frames > 0:
		_prewarm_frames -= 1
		telegraph.visible = true
		telegraph.position.y = -0.5 if _prewarm_frames > 0 else 0.03
		return
	var show := state == State.WINDUP or (state == State.ATTACK and state_time < t.monster_attack_active_end + 0.12)
	telegraph.visible = show
	if not show:
		_tele_flash = 0.0
		return
	if state == State.WINDUP:
		telegraph.set_instance_shader_parameter("progress", clampf(state_time / maxf(t.monster_windup, 0.01), 0.0, 1.0))
		telegraph.set_instance_shader_parameter("flash", 0.0)
	else:
		telegraph.set_instance_shader_parameter("progress", 1.0)
		_tele_flash = maxf(_tele_flash - delta * 6.0, 0.001)
		telegraph.set_instance_shader_parameter("flash", _tele_flash)


# ================================================================ placeholder animation
func _update_pose() -> void:
	if visual.has_anims():
		if state == State.CHASE and _move_vel.length() < 0.2 and visual.current_clip() == &"walk":
			visual.play(&"idle", 1.0, -1.0, 0.2)
		elif state == State.CHASE and _move_vel.length() >= 0.2 and visual.current_clip() == &"idle":
			visual.play(&"walk", 1.0, -1.0, 0.2)
		return
	var rot := Vector3.ZERO
	var scl := Vector3.ONE
	match state:
		State.IDLE, State.NOTICE, State.CHASE, State.RECOVERY:
			var s := sin(Time.get_ticks_msec() * 0.004)
			scl = Vector3(1.0 + s * 0.02, 1.0 - s * 0.02, 1.0 + s * 0.02)
		State.WINDUP:
			rot.x = 0.35 * clampf(state_time / maxf(Game.tuning.monster_windup, 0.01), 0.0, 1.0)
		State.ATTACK:
			rot.x = -0.4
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
