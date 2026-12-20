class_name Monster
extends CharacterBody3D
## Chibi cultist enemy. No weapon: its attack is a lunge with a hand swipe.
##
## States: IDLE -> NOTICE -> CHASE -> WINDUP (floor telegraph fills, slow turn)
## -> ATTACK (direction locked, lunge, one hit) -> RECOVERY (punish window) -> CHASE.
## HURT interrupts anything but death. Stagger immunity after a stagger prevents
## stun-lock (finishers still stagger). DEAD dissolves, then respawns away from the
## hero with a full reset and spawn immunity.
##
## The swipe hits exactly: the left forearm-to-mitten segment follows the animation and
## is swept frame to frame against the hero's body capsule, inside the attack clip's
## measured hit window. The floor telegraph is drawn from that measured swipe shape.

signal hp_changed(hp: float, max_hp: float)
signal damaged(hit: HitInfo)
signal died
signal respawned
signal attack_landed(result: StringName)

enum State { IDLE, NOTICE, CHASE, WINDUP, ATTACK, RECOVERY, HURT, DEAD }

const RADIUS := 0.38
const CHEST_HEIGHT := 0.5

@export var spawn_yaw_deg := 45.0

var state := State.IDLE
var state_time := 0.0
var facing_yaw := 0.0
var hp := 160.0
var max_hp := 160.0
## Combat stats, loaded from tuning.
var defense := 1.0
var crit_rate := 0.03
var crit_damage := 1.25
## HitInfo.snapshot() of the last hit this monster took and dealt ({} before the first).
var last_hit_taken := {}
var last_hit_dealt := {}
## Session-only edits from the arena stats panel (F3); -1 = follow tuning. Never saved.
var attack_damage_override := -1.0
var move_speed_override := -1.0
## F7 toggles: a passive monster never attacks (still notices and turns).
var passive := false
var stunned := 0.0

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
var _prev_hand: Array = []
## F2 debug: hand [from, to] pairs of the current/last swipe, and the contact point.
var debug_sweep := PackedVector3Array()
var debug_hits := PackedVector3Array()

@onready var visual: CharacterVisual = $Visual
@onready var blob: MeshInstance3D = $BlobShadow
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var telegraph: MeshInstance3D = $Telegraph

var _arena: Node
var _hero: Hero

## A standing monster looks left and right (its idle clip), then holds still, so that one
## look comes about every LOOK_EVERY seconds. Each draws its own waits.
const LOOK_EVERY := 7.0
const LOOK_SPREAD := 1.0
const LOOK_RATE := 0.75  # the clip's own turn is too quick
## Between looks the clip holds still: the body breathes and sways about its feet instead.
const BREATH_PERIOD := 2.4  # s; one side-to-side sway takes two
const BREATH_STRETCH := 0.018  # share of the height
const BREATH_SWAY := 0.022  # radians
var _breath := 0.0  # 0 = still, 1 = full breathing
var _breath_t := 0.0
var looks_started := 0
var _standing := false
var _looking := false
var _look_t := 0.0  # seconds left in this look or this wait
var _first_look := true
var _idle_look_len := -1.0
var _swipe_reach_cached := -1.0


func _ready() -> void:
	add_to_group("enemy")
	_breath_t = fposmod(float(get_instance_id()) * 0.618, BREATH_PERIOD * 2.0)  # a pack doesn't breathe in step
	_arena = get_tree().get_first_node_in_group("arena")
	facing_yaw = deg_to_rad(spawn_yaw_deg)
	rotation.y = facing_yaw
	max_hp = Game.tuning.monster_max_hp
	hp = max_hp
	load_combat_stats()
	Game.tuning_reloaded.connect(load_combat_stats)
	telegraph.visible = false
	_prewarm_frames = 3  # compile telegraph shader at load without showing it on screen
	_apply_telegraph_shape()
	Game.tuning_reloaded.connect(_apply_telegraph_shape)
	_start_standing(0.0)  # no blend from the bind pose


func load_combat_stats() -> void:
	var t := Game.tuning
	defense = t.monster_base_defense
	crit_rate = t.monster_crit_chance
	crit_damage = t.monster_crit_multiplier
	_swipe_reach_cached = -1.0


func effective_defense() -> float:
	return defense


func attack_damage() -> float:
	return attack_damage_override if attack_damage_override >= 0.0 else Game.tuning.monster_damage


func move_speed() -> float:
	return move_speed_override if move_speed_override >= 0.0 else Game.tuning.monster_move_speed


## The stats the arena panel can read and change.
func get_arena_stat(stat: String) -> float:
	match stat:
		"hp": return hp
		"max_hp": return max_hp
		"attack": return attack_damage()
		"defense": return defense
		"crit_rate": return crit_rate
		"crit_damage": return crit_damage
		"move_speed": return move_speed()
	push_error("[Monster] unknown stat %s" % stat)
	return 0.0


func set_arena_stat(stat: String, value: float) -> void:
	match stat:
		"hp":
			if state != State.DEAD:
				hp = clampf(value, 1.0, max_hp)  # the panel never kills
				hp_changed.emit(hp, max_hp)
		"max_hp": _set_max_hp(value)
		"attack": attack_damage_override = maxf(value, 0.0)
		"defense": defense = maxf(value, 0.0)
		"crit_rate": crit_rate = clampf(value, 0.0, 1.0)
		"crit_damage": crit_damage = maxf(value, 1.0)
		"move_speed": move_speed_override = maxf(value, 0.0)
		_: push_error("[Monster] unknown stat %s" % stat)


## A full monster stays full; otherwise HP is only capped.
func _set_max_hp(value: float) -> void:
	var full := hp >= max_hp
	max_hp = maxf(value, 1.0)
	if state != State.DEAD:
		hp = max_hp if full else minf(hp, max_hp)
	hp_changed.emit(hp, max_hp)


## Back to tuning.tres, with full HP.
func reset_arena_stats() -> void:
	attack_damage_override = -1.0
	move_speed_override = -1.0
	load_combat_stats()
	_set_max_hp(Game.tuning.monster_max_hp)
	if state != State.DEAD:
		hp = max_hp
		hp_changed.emit(hp, max_hp)


func hit_radius() -> float:
	return RADIUS


## Body hurtbox: [bottom, top, radius] in world space, following the animation.
func hurt_capsule() -> Array:
	return visual.hurt_capsule(global_position, RADIUS)


## Measured swipe shape from assets.cfg (written by --measure-hits), with safe defaults.
func swipe_shape() -> Dictionary:
	var c := visual.clip(&"attack")
	return {
		"reach": float(c.get("reach", 0.9)),
		"arc_deg": float(c.get("arc_deg", 110.0)),
		"arc_center_deg": float(c.get("arc_center_deg", 0.0)),
		"height": float(c.get("height", CHEST_HEIGHT)),
		"sweep": float(c.get("sweep", 1.0)),
		"hit_start": float(c.get("hit_start", c.get("impact", 0.33) - 0.08)),
		"hit_end": float(c.get("hit_end", c.get("impact", 0.33) + 0.1)),
		"lunge_reach": float(c.get("lunge_reach", 1.0)),
		"lunge_arc_min": float(c.get("lunge_arc_min", -45.0)),
		"lunge_arc_max": float(c.get("lunge_arc_max", 45.0)),
	}


## How far from where the attack starts the swipe can touch the hero's CENTRE:
## the measured hand path with the lunge, plus the hand's and the hero's radii.
func swipe_reach_with_lunge() -> float:
	if _swipe_reach_cached < 0.0:
		var hand_r := float(AssetConfig.get_value("monster", "hand_hitbox_radius", 0.12))
		var hero_r := float(AssetConfig.get_value("hero", "hurt_radius", Hero.RADIUS))
		_swipe_reach_cached = swipe_shape().lunge_reach + hand_r + hero_r
	return _swipe_reach_cached


## Starts an attack only when it can actually connect (tuning value, capped by the real reach).
func attack_range() -> float:
	return minf(Game.tuning.monster_attack_range, swipe_reach_with_lunge() - 0.1)


func _attack_clip_speed() -> float:
	var c := visual.clip(&"attack")
	var hold: float = c.get("windup_hold", 0.2)
	var impact: float = c.get("impact", 0.33)
	return clampf((impact - hold) / maxf(Game.tuning.monster_attack_active_start, 0.02), 0.2, 6.0)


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
	stunned = maxf(stunned - delta, 0.0)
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
		State.HURT:
			_move_vel = Vector3.ZERO
			if state_time >= _stagger_time:
				_stagger_immune = t.monster_stagger_immunity
				_set_state(State.CHASE)
		State.DEAD:
			_move_vel = Vector3.ZERO
			_tick_dead(delta)
	velocity = _move_vel + _knock + lunge
	if _knock != Vector3.ZERO:
		_knock = _knock.move_toward(Vector3.ZERO, t.knockback_friction * delta)
	if velocity != Vector3.ZERO:
		move_and_slide()
		var p := global_position
		if _arena:
			p = _arena.clamp_to_floor(p, RADIUS)
		p.y = 0.0
		global_position = p
	if not is_equal_approx(rotation.y, facing_yaw):
		rotation.y = facing_yaw
	_tick_look(delta)


## Eases in while a standing monster waits, out as it looks around or does anything else.
func _tick_breath(delta: float, waiting: bool) -> void:
	if not waiting and _breath <= 0.0:
		return
	if not visual.has_anims():
		return  # the placeholder is animated by _update_pose
	_breath = move_toward(_breath, 1.0 if waiting else 0.0, delta * 3.0)
	if _breath <= 0.0:
		visual.scale = Vector3.ONE
		visual.rotation.z = 0.0
		return
	_breath_t = fmod(_breath_t + delta, BREATH_PERIOD * 2.0)
	var breath := sin(_breath_t * TAU / BREATH_PERIOD) * BREATH_STRETCH * _breath
	visual.scale = Vector3(1.0 - breath * 0.4, 1.0 + breath, 1.0 - breath * 0.4)
	visual.rotation.z = sin(_breath_t * PI / BREATH_PERIOD) * BREATH_SWAY * _breath


func _tick_look(delta: float) -> void:
	var standing := state == State.IDLE or state == State.NOTICE or state == State.RECOVERY \
			or (state == State.CHASE and _move_vel.length_squared() < 0.04)
	if not standing or visual.tree == null:
		_standing = false
		_tick_breath(delta, false)
		return
	if not _standing:
		_start_standing(0.25)
	_look_t -= delta
	if _look_t <= 0.0:
		_looking = not _looking
		if _idle_look_len < 0.0:
			_idle_look_len = visual.anim_player.get_animation(visual.clip(&"idle").clip).length / LOOK_RATE
		if _looking:
			looks_started += 1
			_look_t = _idle_look_len
		else:
			_look_t = maxf(LOOK_EVERY - _idle_look_len + randf_range(-LOOK_SPREAD, LOOK_SPREAD), 0.2)
		visual.rewind_loco(0.1)
	visual.set_speed(LOOK_RATE if _looking else 0.0)
	_tick_breath(delta, not _looking)


func _start_standing(blend: float) -> void:
	_standing = true
	_looking = false
	# the first wait is spread widest, so a group doesn't start in step
	_look_t = randf_range(0.5, LOOK_EVERY if _first_look else 3.0)
	_first_look = false
	visual.rewind_loco(blend)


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
			_locomote()
		State.WINDUP:
			var c := visual.clip(&"attack")
			var hold: float = c.get("windup_hold", 0.2)
			visual.play(&"attack", clampf(hold / maxf(t.monster_windup, 0.05), 0.05, 4.0), 0.0, 0.1)
			Sfx.play(&"monster_windup")
		State.ATTACK:
			var hold2: float = visual.clip(&"attack").get("windup_hold", 0.2)
			visual.play(&"attack", _attack_clip_speed(), hold2, 0.0)
			_prev_hand = []
			debug_sweep.resize(0)
		State.HURT:
			visual.play(&"hurt", visual.speed_to_fit(&"hurt", maxf(_stagger_time, 0.15)), -1.0, 0.04)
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


func _face_hero(delta: float, deg_per_s: float, offset_deg := 0.0) -> void:
	var to := _to_hero()
	if to.length() > 0.05:
		facing_yaw = rotate_toward(facing_yaw, Hero.yaw_of(to) + deg_to_rad(offset_deg), deg_to_rad(deg_per_s) * delta)


func _decel(delta: float) -> void:
	_move_vel = _move_vel.move_toward(Vector3.ZERO, Game.tuning.deceleration * delta)


# ================================================================ AI states
func _tick_idle(delta: float) -> void:
	if _move_vel != Vector3.ZERO:
		_decel(delta)
	var h := _hero_ref()
	if h == null or h.state == Hero.State.DEAD:
		return
	var dx := h.global_position.x - global_position.x
	var dz := h.global_position.z - global_position.z
	var d2 := dx * dx + dz * dz
	if d2 > 0.0025:
		var target_yaw := atan2(-dx, -dz)
		if not is_equal_approx(facing_yaw, target_yaw):
			facing_yaw = rotate_toward(facing_yaw, target_yaw, deg_to_rad(200.0) * delta)
	var nr := Game.tuning.monster_notice_range
	if d2 <= nr * nr:
		_set_state(State.NOTICE)


func _tick_chase(delta: float) -> void:
	var t := Game.tuning
	var h := _hero_ref()
	if h == null or h.state == Hero.State.DEAD:
		_set_state(State.IDLE)
		return
	var to := CombatMath.flat(h.global_position - global_position)
	var dist := to.length()
	if dist > 0.05:
		var target_yaw := Hero.yaw_of(to)
		if not is_equal_approx(facing_yaw, target_yaw):
			facing_yaw = rotate_toward(facing_yaw, target_yaw, deg_to_rad(t.monster_turn_speed_deg) * delta)
	var atk_r := attack_range()
	var want := Vector3.ZERO
	if dist > atk_r * 0.8:
		want = to / maxf(dist, 0.001) * move_speed()
	if _move_vel != want:
		_move_vel = _move_vel.move_toward(want, t.acceleration * 0.5 * delta)
	if visual.has_anims():
		_locomote()
	if passive:
		return
	if dist <= atk_r and _attack_cd <= 0.0:
		_set_state(State.WINDUP)
		h.enter_combat()  # being attacked: the hero draws the sword


func _tick_windup(delta: float) -> void:
	var t := Game.tuning
	_decel(delta)
	# the swipe reaches furthest off to one side (measured reach_angle_deg): turn so
	# that sweet spot, not the nose, points at the hero
	_face_hero(delta, t.monster_windup_turn_deg, -float(visual.clip(&"attack").get("reach_angle_deg", 0.0)))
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
		var speed := (t.monster_lunge_distance / maxf(t.monster_lunge_time, 0.01)) * frac
		var want := speed * delta
		var room := _lunge_room(want)
		if room < want - 0.0001:
			_lunge_left = 0.0
		else:
			_lunge_left -= delta
		lunge = _attack_dir * (room / maxf(delta, 0.0001))
	var active := _hand_active()
	_sweep_hand(active)
	if active and _tele_flash <= 0.0 and telegraph.visible:
		_tele_flash = 1.0
		var sh := swipe_shape()
		Fx.slash(global_position + Vector3(0, sh.height, 0), _attack_dir.rotated(Vector3.UP, deg_to_rad(sh.arc_center_deg)),
				sh.reach, sh.arc_deg, 0.3, Fx.COLOR_VIOLET, 0.22, sh.sweep < 0.0, 0.45)
		Sfx.play(&"monster_swipe", global_position)
	if state_time >= t.monster_attack_duration:
		_set_state(State.RECOVERY)
	return lunge


## How far (m) the lunge may still go this tick before the monster would push into a standing
## hero's body capsule (mirrors Hero._lunge_room; ignores a dead, dashing or non-solid hero).
func _lunge_room(want: float) -> float:
	var h := _hero_ref()
	if h == null or h.state == Hero.State.DEAD or h.state == Hero.State.DASH or not h.solid_body:
		return want
	var stop := Hero.RADIUS + RADIUS + 0.02
	var d := CombatMath.flat(h.global_position - global_position)
	var along := d.dot(_attack_dir)
	if along <= 0.0:
		return want
	var side_sq := d.length_squared() - along * along
	if side_sq >= stop * stop:
		return want
	return minf(want, maxf(along - sqrt(stop * stop - side_sq), 0.0))


## True while the hand is inside the attack clip's measured hit window.
func _hand_active() -> bool:
	if state != State.ATTACK:
		return false
	var sh := swipe_shape()
	if visual.has_anims() and visual.current_clip() == &"attack":
		var ct := visual.current_time()
		return ct >= sh.hit_start and ct <= sh.hit_end
	var a0 := Game.tuning.monster_attack_active_start
	return state_time >= a0 and state_time <= a0 + 0.12


## Sweeps the hand from its last pose to this one against the hero's body.
func _sweep_hand(active: bool) -> void:
	var seg := visual.hand_segment()
	if seg.is_empty():
		if active and not _hit_done:
			_fallback_hit()
		return
	if active and debug_sweep.size() < 96:
		debug_sweep.append(seg[0])
		debug_sweep.append(seg[1])
	var h := _hero_ref()
	if active and not _hit_done and not _prev_hand.is_empty() and h:
		var contact: Variant = null
		var on_shield := false
		var sh: Array = h.shield_disc()  # where the hand meets a raised shield, for the sparks
		if not sh.is_empty():
			contact = Hitbox.sweep_disc(_prev_hand[0], _prev_hand[1], seg[0], seg[1], seg[2], sh[0], sh[1], sh[2])
			on_shield = contact != null
		if contact == null:
			var cap: Array = h.hurt_capsule()
			contact = Hitbox.sweep(_prev_hand[0], _prev_hand[1], seg[0], seg[1], seg[2], cap[0], cap[1], cap[2])
			# the body sits behind the raised shield: a hand that reaches it through the
			# shield (shield between the hand and the body's centre line) is stopped by it
			if contact != null and not sh.is_empty():
				var axis_pt: Vector3 = Hitbox.closest_points(contact, contact, cap[0], cap[1])[1]
				var through: Array = Hitbox.seg_disc(contact, axis_pt, sh[0], sh[1], sh[2])
				if float(through[0]) <= float(seg[2]):
					on_shield = true
					contact = through[1]
		if contact != null:
			debug_hits.append(contact)
			if debug_hits.size() > 4:
				debug_hits.remove_at(0)
			_try_hit_hero(contact, on_shield)
	_prev_hand = seg


## Placeholder model only (no hand bones): plain reach/arc check.
func _fallback_hit() -> void:
	var h := _hero_ref()
	if h and CombatMath.in_arc(global_position, _attack_dir, h.global_position, Hero.RADIUS, 1.35, 110.0):
		# no hand to sweep: a raised shield facing this monster stops it
		var sh: Array = h.shield_disc()
		var to_me := CombatMath.flat(global_position - h.global_position).normalized()
		var on_shield := not sh.is_empty() and CombatMath.flat(sh[1]).normalized().dot(to_me) > 0.5
		_try_hit_hero(h.global_position + Vector3(0, CHEST_HEIGHT, 0), on_shield)


func _try_hit_hero(contact: Vector3, on_shield := false) -> void:
	var t := Game.tuning
	var h := _hero_ref()
	if h == null:
		return
	_hit_done = true
	var hit := HitInfo.new()
	hit.attacker = self
	hit.source_pos = global_position
	hit.kind = &"monster"
	hit.raw_damage = attack_damage()
	hit.is_crit = randf() < crit_rate
	hit.crit_multiplier = crit_damage
	hit.knock_dir = CombatMath.flat(h.global_position - global_position).normalized()
	if hit.knock_dir == Vector3.ZERO:
		hit.knock_dir = _attack_dir
	hit.knockback = t.monster_knockback
	hit.stagger = t.hero_hurt_duration
	hit.hitstop = t.monster_hitstop
	hit.shake = t.monster_shake
	hit.contact = contact
	hit.on_shield = on_shield
	var result := h.receive_hit(hit)
	if result == &"evaded":
		_hit_done = false  # a dash through the swipe does not use it up
	else:
		last_hit_dealt = hit.snapshot()
	attack_landed.emit(result)
	if result == &"blocked":
		_lunge_left = 0.0
		_knock = -_attack_dir * 2.0


# ================================================================ damage
func take_hit(hit: HitInfo) -> void:
	if not can_be_hit():
		return
	hit.resolve(effective_defense())
	last_hit_taken = hit.snapshot()
	hp = maxf(hp - hit.damage, 0.0)
	hp_changed.emit(hp, max_hp)
	damaged.emit(hit)
	_flash = 1.0
	_knock = hit.knock_dir * hit.knockback
	if hp <= 0.0:
		hit.killed = true
		_die()
		return
	# A counter
	# guarantees a full stun even if subsequent combo hits would shorten it.
	if hit.kind == &"counter":
		stunned = hit.stagger
	elif stunned > 0.0:
		return
	# stagger unless recently staggered (no stun-lock); finishers always stagger
	if hit.stagger > 0.0 and (_stagger_immune <= 0.0 or hit.is_finisher or hit.kind in [&"counter", &"spin"]):
		_stagger_time = hit.stagger
		_set_state(State.HURT)
	elif state == State.IDLE:
		_set_state(State.NOTICE)


func _die() -> void:
	collision.set_deferred("disabled", true)
	_dissolve = 0.0
	_set_state(State.DEAD)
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
	stunned = 0.0
	_spawn_immune = t.monster_spawn_immunity
	_set_state(State.IDLE)
	visual.cancel_blend()  # appear standing, not getting up from the death pose
	_first_look = true
	_start_standing(0.0)
	_breath = 0.0
	Fx.spawn_puff(spot)
	Sfx.play(&"respawn")
	hp_changed.emit(hp, max_hp)
	respawned.emit()


# ================================================================ telegraph
## Floor warning = where a hero standing still gets hit: the measured hand path with the
## lunge (reach and angles), grown by the hand's and the hero's radii.
func _apply_telegraph_shape() -> void:
	var sh := swipe_shape()
	var reach := swipe_reach_with_lunge()
	var pad := rad_to_deg(atan2(0.38, maxf(sh.lunge_reach, 0.3)))  # hand + body radius at the rim
	var half := reach + 0.25
	var pm := telegraph.mesh as PlaneMesh
	pm.size = Vector2(half * 2.0, half * 2.0)
	var mat := telegraph.material_override as ShaderMaterial
	mat.set_shader_parameter("reach", reach)
	mat.set_shader_parameter("half_size", half)
	mat.set_shader_parameter("arc_deg", minf(sh.lunge_arc_max - sh.lunge_arc_min + pad * 2.0, 300.0))
	telegraph.rotation.y = deg_to_rad((sh.lunge_arc_max + sh.lunge_arc_min) * 0.5)


var _prewarm_frames := 0
func _update_telegraph(delta: float) -> void:
	var t := Game.tuning
	if _prewarm_frames > 0:
		_prewarm_frames -= 1
		telegraph.visible = true
		if _prewarm_frames > 0:
			telegraph.position.y = -0.5
			telegraph.scale = Vector3.ONE
		else:
			telegraph.position.y = 0.03
			telegraph.scale = Vector3.ONE
		return
	# visible through the wind-up and until the hand has finished its hit window
	var show := state == State.WINDUP or (state == State.ATTACK and (_hand_active() or state_time < 0.12))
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
## Chasing: idle -> walk -> run by speed, the legs timed to the ground speed (ref speeds
## measured with --measure-hits --gait-cal, so the planted foot stays put).
func _locomote() -> void:
	var v := _move_vel.length()
	if v < 0.2:
		if not _standing:
			visual.locomote(0.0, 1.0, 0.2)
		return
	var walk_ref: float = float(visual.clip(&"walk").get("ref_speed", 0.57)) * visual.gait_scale(1)
	var run_ref: float = float(visual.clip(&"run").get("ref_speed", 1.86)) * visual.gait_scale(2) if visual.has_clip(&"run") else walk_ref
	var pos := 1.0 + (clampf((v - 0.7) / 1.4, 0.0, 1.0) if visual.has_clip(&"run") else 0.0)
	visual.locomote(pos, clampf(v / lerpf(walk_ref, run_ref, pos - 1.0), 0.5, 3.0), 0.2)


func _update_pose() -> void:
	if visual.has_anims():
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
		State.DEAD:
			rot.x = lerpf(0.0, 0.5, clampf(state_time * 3.0, 0.0, 1.0))
	visual.rotation = rot
	visual.scale = scl
