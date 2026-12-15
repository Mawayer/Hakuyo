class_name Hero
extends CharacterBody3D
## Player character. Logic runs on the XZ plane; facing is a yaw where the
## actor's -Z is "forward". The Visual child holds the model (CharacterVisual).
##
## Moves: combo (LMB: 3 sword cuts, or 2 punches right-left with fists), dash (Space, the
## dodge), shield block (hold RMB), Crescent (Q, sword) and Shield Counter (E, after a block).
## States: MOVE, ATTACK, BLOCK, DASH, HURT, DEAD, GUARD_BREAK. Feel values come from Game.tuning;
## attack timing comes from the clip entries in assets.cfg (start / impact / end).
## Cancel priority: Dash > Block > Attack (see README "What cancels what").
##
## Guard meter: a blocked hit comes off the meter, not HP. It refills a while after the
## hero stops blocking. Emptying it staggers the hero, and the shield stays down until
## the meter is back to guard_reblock_frac.
##
## Combat stance: attacking, blocking or being attacked starts it (combat_stance_time).
## While it runs the sword is in the hand and the idle is the combat idle; when it runs
## out the hero relaxes and the sword goes back on the back.
##
## Hits are exact: the sword blade (a segment from the real sword mesh, following the
## hand bone), or the fist for the unarmed set, is swept tick to tick against each
## enemy's body capsule (Hips to head_end), only inside the clip's measured hit window.

signal hp_changed(hp: float, max_hp: float)
signal combo_changed(count: int)
signal crescent_released(origin: Vector3, direction: Vector3)
signal dashed
signal died

enum State { MOVE, ATTACK, BLOCK, DASH, HURT, DEAD, GUARD_BREAK, CRESCENT, COUNTER }

const RADIUS := 0.3
const CHEST_HEIGHT := 0.55
const SWEEP_LOG := 48  ## debug: blade poses kept for the F2 view
## How fast a new swing turns the hero to its aim (deg/s): 180 deg in 0.075 s.
const ATTACK_TURN_DEG := 2400.0
## After a roll the sword comes back into the hand this long after the roll ends (s): the
## next pose (idle, block, a cut) blends in from the roll's low arm, and a sword in the hand
## at once pointed at the floor for a frame or two (sword QA recheck).
const ROLL_REDRAW_DELAY := 0.1
## Hits 2-3 draw their slash crescent this much (m) under the blade's measured height.
const SLASH_DROP := 0.09
## An attack's step forward stops this far (m) short of touching a monster in its path.
const LUNGE_STOP_GAP := 0.06
## Easing a hero out of a monster after a roll ended inside it (m/s).
const GHOST_SEP_MAX := 2.5
const GHOST_SEP_MIN := 0.6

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
## Autopilot/benchmark: aim at this point instead of the mouse.
var aim_override_on := false
var aim_override := Vector3.ZERO
## Movement Lab open: mouse buttons belong to the panel, not to the hero.
var mouse_locked := false

const MP_MAX := 30.0
const CRESCENT_COST := 9.0
const CRESCENT_CD := 3.0
## Crescent recovery after the release (the clip's impact): roll, then block / attack, then
## walk out. Tied to the release so a longer wind-up keeps the same spacing (Astra brief 02).
const CRESCENT_ROLL_AFTER := 0.081
const CRESCENT_ACT_AFTER := 0.161
const CRESCENT_MOVE_AFTER := 0.231
## Shield Counter's hit area: this far from the hero, inside this sector (its bash cue shows it).
const COUNTER_REACH := 1.85
const COUNTER_ARC_DEG := 105.0
class TrialReserve:
	var mp := MP_MAX

var reserve: TrialReserve
var crescent_cd := 0.0
var counter_cd := 0.0
## Seconds left to trigger Shield Counter (E) after a blocked hit (0 = closed).
var counter_window := 0.0
## Session-only Counter window length from the stats panel (F3); -1 = tuning.counter_window_time.
var counter_window_override := -1.0
## Seconds before the fists can start a new combo after the last punch (tuning.unarmed_combo_pause).
var _combo_rest := 0.0
var counters_landed := 0
var _cast_direction := Vector3.FORWARD
var _released := false

var hp := 100.0
var max_hp := 100.0
## Combat stats, loaded from tuning.
var defense := 1.0
var shield_defense_bonus := 4.0
var crit_rate := 0.03
var crit_damage := 1.25
## Guard meter size as a multiple of max HP.
var guard_mult := 1.0
var guard_max := 100.0
var guard_meter := 100.0
## The meter emptied and isn't back to guard_reblock_frac yet: no blocking.
var guard_broken := false
var _guard_rest := 0.0  ## seconds since the hero last blocked
## Session-only edits from the arena stats panel (F3); -1 = follow tuning. Never saved.
var attack_mult := 1.0
## Session-only attack speed multiplier from the arena panel (F3); 1 = as tuned.
var attack_speed_mult := 1.0
var block_arc_override := -1.0
var move_speed_override := -1.0
## HitInfo.snapshot() of the last hit this hero took and dealt ({} before the first).
var last_hit_taken := {}
var last_hit_dealt := {}
var god_mode := false
## Consecutive hits landed (resets after a short pause; shown by the HUD).
var combo_count := 0
var combo_index := 0
## Seconds of combat stance left (0 = relaxed, sword on the back).
var combat_time := 0.0

## F2 debug: blade [base, tip] pairs of the current/last swing, and contact points.
var debug_sweep := PackedVector3Array()
var debug_hits := PackedVector3Array()
## Autotest only: false takes the body off the hero layer, so it can't bump a monster's lunge.
var solid_body := true

## The two slots filled or empty, copied from Game between swings so one never changes sets mid-way.
var _has_sword := false
var _has_shield := false
var _hit_set := {}
var _slash_done := false
var _lunge_dir := Vector3.ZERO
var _lunge_speed := 0.0
var _lunge_left := 0.0
var _lunge_delay := 0.0
## Facing offset during a swing so its measured cut lines up with the aim (rad).
var _aim_off := 0.0
## Facing a new swing turns to (fast, see ATTACK_TURN_DEG), and whether it still is.
var _attack_yaw := 0.0
var _attack_turning := false
## Seconds into the shield's recoil after a blocked hit (-1 = none).
var _recoil_t := -1.0
## F2 view: where and when the shield last blocked.
var debug_block_at := Vector3.ZERO
var debug_block_ms := -100000
var _move_vel := Vector3.ZERO
var _knock := Vector3.ZERO
var _buffer := &""
var _buffer_age := 99.0
var _dash_cd := 0.0
var _dash_dir := Vector3.FORWARD
var _iframes := 0.0
var _combo_timer := 0.0
var _hurt_time := 0.3
var _flash := 0.0
var _prev_blade := PackedVector3Array()
var _pending_sweep := []
## The sword's blade-following ribbon (BladeTrail), drawn while a cut's hit window is open.
var _blade_trail: BladeTrail
var _ghost_dir := Vector3.ZERO
var _blade_radius := 0.05
var _enemy_cache: Array[Node] = []
var _roll_tucked := false  ## the sword went on the back for a roll (see _tuck_sword_for_roll)
var _redraw_wait := 0.0  ## seconds until the sword tucked for a roll is drawn again

@onready var visual: CharacterVisual = $Visual
@onready var aim_marker: MeshInstance3D = $AimMarker
@onready var block_shield: MeshInstance3D = $BlockShield

var _rig: Node
var _arena: Node


func _ready() -> void:
	reserve = TrialReserve.new()
	add_to_group("hero")
	facing_yaw = deg_to_rad(spawn_yaw_deg)
	rotation.y = facing_yaw
	max_hp = Game.tuning.hero_max_hp
	hp = max_hp
	load_combat_stats()
	Game.tuning_reloaded.connect(load_combat_stats)
	_rig = get_tree().get_first_node_in_group("camera_rig")
	_arena = get_tree().get_first_node_in_group("arena")
	aim_marker.top_level = true
	aim_marker.visible = Game.debug_draw
	Game.debug_draw_changed.connect(func(on: bool) -> void: aim_marker.visible = on)
	block_shield.material_override = Game.make_toon_material(null, Color(0.3, 0.28, 0.32))
	block_shield.visible = false
	_blade_radius = float(AssetConfig.get_value("prop_sword", "blade_radius", 0.05))
	_has_sword = Game.has_sword()
	_has_shield = Game.has_shield()
	apply_anim_choices()
	Game.tuning_reloaded.connect(apply_anim_choices)
	visual.set_weapon_drawn(false)
	get_parent().add_child.call_deferred(preload("res://scripts/actors/hitbox_debug.gd").new())
	Fx.prewarm.call_deferred(global_position)
	_blade_trail = BladeTrail.new()
	_blade_trail.name = "BladeTrail"
	add_child(_blade_trail)
	# the sword's trails, also while he has fists only: no hitch on the first cut he gets
	for i in Game.tuning.sword_combo.size():
		var c := visual.clip(StringName(Game.tuning.sword_combo[i]))
		Fx.warm_arc(c.get("reach", 1.3), c.get("arc_deg", 140.0), 0.6 if i == 2 else 0.45)
	# Crescent (Q) and Shield Counter (E) work everywhere. The Crossing runs its own
	# crescent wave; elsewhere this node does, and their arcs are built now, not mid-fight.
	if not Game.crossing:
		var wave := preload("res://scripts/actors/crescent_wave.gd").new()
		wave.name = "CrescentWave"
		wave.hero = self
		add_child(wave)
		for a: Array in [[0.87, 164.0, 0.32], [0.81, 110.0, 0.24], [0.67, 110.0, 0.17], [1.45, 90.0, 0.35]]:
			Fx.warm_arc(a[0], a[1], a[2])


func load_combat_stats() -> void:
	var t := Game.tuning
	defense = t.hero_base_defense
	shield_defense_bonus = t.hero_shield_defense_bonus
	crit_rate = t.crit_chance
	crit_damage = t.crit_multiplier
	guard_mult = t.guard_meter_mult
	refresh_guard_max()


## Applies max HP x guard_mult to the meter's size, keeping how full it is (D43).
func refresh_guard_max() -> void:
	var frac := clampf(guard_meter / guard_max, 0.0, 1.0) if guard_max > 0.0 else 1.0
	guard_max = maxf(max_hp * guard_mult, 0.0)
	guard_meter = guard_max * frac


func block_arc() -> float:
	return block_arc_override if block_arc_override >= 0.0 else Game.tuning.block_arc_deg


func move_speed() -> float:
	return move_speed_override if move_speed_override >= 0.0 else Game.tuning.move_speed


## How long after a blocked hit Shield Counter (E) can still be triggered (s).
func counter_window_time() -> float:
	return counter_window_override if counter_window_override >= 0.0 else Game.tuning.counter_window_time


## Damage of the three hits of the current set, before crit and the target's defense.
func attack_damages() -> PackedFloat32Array:
	return PackedFloat32Array([_arr(&"damage", 0) * attack_mult, _arr(&"damage", 1) * attack_mult,
			_arr(&"damage", 2) * attack_mult])


## The stats the arena panel can read and change.
func get_arena_stat(stat: String) -> float:
	match stat:
		"hp": return hp
		"max_hp": return max_hp
		"attack": return attack_mult
		"attack_speed": return attack_speed_mult
		"defense": return defense
		"shield_defense": return shield_defense_bonus
		"crit_rate": return crit_rate
		"crit_damage": return crit_damage
		"guard_mult": return guard_mult
		"block_arc": return block_arc()
		"move_speed": return move_speed()
		"counter_window": return counter_window_time()
	push_error("[Hero] unknown stat %s" % stat)
	return 0.0


func set_arena_stat(stat: String, value: float) -> void:
	match stat:
		"hp":
			if state != State.DEAD:
				hp = clampf(value, 1.0, max_hp)  # the panel never kills
				hp_changed.emit(hp, max_hp)
		"max_hp": _set_max_hp(value)
		"attack": attack_mult = maxf(value, 0.0)
		"attack_speed": attack_speed_mult = clampf(value, 0.25, 4.0)
		"defense": defense = maxf(value, 0.0)
		"shield_defense": shield_defense_bonus = maxf(value, 0.0)
		"crit_rate": crit_rate = clampf(value, 0.0, 1.0)
		"crit_damage": crit_damage = maxf(value, 1.0)
		"guard_mult":
			guard_mult = maxf(value, 0.0)
			refresh_guard_max()
		"block_arc": block_arc_override = clampf(value, 0.0, 360.0)
		"move_speed": move_speed_override = maxf(value, 0.0)
		"counter_window": counter_window_override = clampf(value, 0.0, 5.0)
		_: push_error("[Hero] unknown stat %s" % stat)


## A full hero stays full; otherwise HP is only capped.
func _set_max_hp(value: float) -> void:
	var full := hp >= max_hp
	max_hp = maxf(value, 1.0)
	if state != State.DEAD:
		hp = max_hp if full else minf(hp, max_hp)
	refresh_guard_max()
	hp_changed.emit(hp, max_hp)


## Back to tuning.tres, with full HP and guard.
func reset_arena_stats() -> void:
	attack_mult = 1.0
	attack_speed_mult = 1.0
	block_arc_override = -1.0
	move_speed_override = -1.0
	counter_window_override = -1.0
	load_combat_stats()
	_set_max_hp(Game.tuning.hero_max_hp)
	if state != State.DEAD:
		hp = max_hp
		guard_meter = guard_max
		guard_broken = false
		hp_changed.emit(hp, max_hp)


## Applies the idle / run / dash clips chosen in tuning (the Movement Lab changes them live).
func apply_anim_choices() -> void:
	visual.set_weapon_shown(_has_sword)  # without the sword it isn't even on his back
	_show_shield()
	if not visual.has_anims():
		return
	var t := Game.tuning
	visual.set_loco_clip(0, t.hero_idle_clip)
	visual.set_combat_idle_clip(t.hero_combat_idle_clip if is_sword() else t.hero_unarmed_idle_clip)
	visual.set_loco_clip(2, t.hero_run_clip)
	visual.set_weapon_drawn(combat_time > 0.0 and is_sword())
	var dash_table: Dictionary = AssetConfig.get_value("hero", "dash_clips", {})
	visual.override_clip(&"dash", t.hero_dash_clip, dash_table.get(t.hero_dash_clip, {}))
	var block_table: Dictionary = AssetConfig.get_value("hero", "block_clips", {})
	if block_table.has(t.hero_block_clip):
		visual.override_clip(&"block", t.hero_block_clip, block_table[t.hero_block_clip])


# ================================================================ main loop
func _physics_process(delta: float) -> void:
	var t := Game.tuning
	counter_cd = maxf(counter_cd - delta, 0.0)
	counter_window = maxf(counter_window - delta, 0.0)
	reserve.mp = minf(MP_MAX, reserve.mp + delta * 2.0)
	crescent_cd = maxf(0.0, crescent_cd - delta)
	_combo_rest = maxf(_combo_rest - delta, 0.0)
	_sync_weapons()
	_update_aim()
	move_input = _read_move_input()
	_poll_inputs(delta)
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_iframes = maxf(_iframes - delta, 0.0)
	_combo_timer -= delta
	_tick_combat_stance(delta)
	if _combo_timer <= 0.0 and combo_count > 0:
		combo_count = 0
		combo_changed.emit(0)
	state_time += delta
	var extra := Vector3.ZERO
	match state:
		State.MOVE:
			_tick_move(delta)
		State.ATTACK:
			extra = _tick_attack(delta)
		State.BLOCK:
			_tick_block(delta)
		State.DASH:
			_tick_dash(delta)
		State.HURT:
			_tick_hurt(delta)
		State.COUNTER:
			extra = _tick_counter(delta)
		State.CRESCENT:
			_tick_crescent(delta)
		State.GUARD_BREAK:
			_tick_guard_break(delta)
		State.DEAD:
			_move_vel = _move_vel.move_toward(Vector3.ZERO, t.deceleration * delta)
	_tick_guard(delta)
	# a punch is fists only: the shield is put away for it and back as soon as it ends
	# (a punch chained into a block raises the shield on that same tick)
	_show_shield()
	_tuck_sword_for_roll(delta)
	# Rolling passes through enemies both ways: the hero ignores them (mask 3) and they
	# don't feel the hero (layer 2), so a roll never shoves a monster. A roll that ends
	# inside one stays a "ghost" and eases only the hero out, then collides again.
	var sep := _ghost_separation()
	var ghost := state == State.DASH or sep != Vector3.ZERO
	set_collision_mask_value(3, not ghost)
	set_collision_layer_value(2, solid_body and not ghost)
	velocity = _move_vel + _knock + extra + sep
	_knock = _knock.move_toward(Vector3.ZERO, t.knockback_friction * delta)
	move_and_slide()
	var p := global_position
	if _arena:
		p = _arena.clamp_to_floor(p, RADIUS)
	p.y = 0.0
	global_position = p
	rotation.y = facing_yaw
	# the blade is swept here, after the lunge step, so it is tested exactly where it is
	# drawn this tick (before, it lagged one tick of lunge: 3-7 cm)
	if not _pending_sweep.is_empty():
		_sweep_blade(int(_pending_sweep[0]), bool(_pending_sweep[1]))
		_pending_sweep = []
	if _blade_trail:
		_blade_trail.tick(delta)


func _process(delta: float) -> void:
	if aim_marker.visible:
		aim_marker.global_position = aim_point + Vector3(0, 0.03, 0)
	_update_pose()
	if _flash > 0.0:
		_flash = maxf(_flash - delta / maxf(Game.tuning.flash_duration, 0.01), 0.0)
		visual.set_flash(_flash * Game.tuning.flash_scale)


## Takes on a change of gear (a grant, equip, unequip) once no swing is running.
func _sync_weapons() -> void:
	if state in [State.ATTACK, State.CRESCENT, State.COUNTER] or (_has_sword == Game.has_sword() and _has_shield == Game.has_shield()):
		return
	_has_sword = Game.has_sword()
	_has_shield = Game.has_shield()
	apply_anim_choices()


# ================================================================ combat stance
## Attacking, blocking or being attacked: sword in hand, combat idle, for combat_stance_time.
func enter_combat() -> void:
	combat_time = maxf(Game.tuning.combat_stance_time, 0.1)
	visual.set_combat_idle(true)
	if is_sword() and _redraw_wait > 0.0:
		_roll_tucked = true  # just out of a roll: drawn when the wait ends (_tuck_sword_for_roll)
	else:
		visual.set_weapon_drawn(is_sword())


func in_combat() -> bool:
	return combat_time > 0.0


## Counts down only while free (not mid-attack / block / hurt). At 0 the idle fades back
## to calm and, halfway through that fade, the sword goes back on the back.
func _tick_combat_stance(delta: float) -> void:
	if combat_time > 0.0:
		if state == State.MOVE or state == State.DASH:
			combat_time = maxf(combat_time - delta, 0.0)
			if combat_time == 0.0:
				visual.set_combat_idle(false)
	elif visual.weapon_drawn and visual.idle_mix() < 0.5:
		visual.set_weapon_drawn(false)


# ================================================================ helpers
func forward() -> Vector3:
	return Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))


static func yaw_of(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func is_invulnerable() -> bool:
	if _iframes > 0.0:
		return true
	return state == State.DASH  # the whole roll, recovery included: nothing hits a rolling hero


## 0 = dash ready, 1 = just used (for the HUD).
func dash_cooldown_frac() -> float:
	var total := Game.tuning.dash_cooldown + Game.tuning.dash_duration
	return clampf(_dash_cd / maxf(total, 0.01), 0.0, 1.0)


## Body hurtbox: [bottom, top, radius] in world space, following the animation.
func hurt_capsule() -> Array:
	return visual.hurt_capsule(global_position, RADIUS)


## The raised shield as a disc [centre, face direction, radius] while blocking, else [].
func shield_disc() -> Array:
	return visual.shield_disc() if state == State.BLOCK else []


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
	aim_point = aim_override if aim_override_on else _rig.screen_to_ground(get_viewport().get_mouse_position())
	var to := CombatMath.flat(aim_point - global_position)
	if to.length() < Game.tuning.aim_deadzone:
		aim_dir = forward()
	else:
		aim_dir = to.normalized()


func _poll_inputs(delta: float) -> void:
	_buffer_age += delta
	var repeat := Game.crossing and Input.is_action_pressed("attack") and _buffer == &"" and not Input.is_action_pressed("block") and state in [State.MOVE,State.ATTACK]
	if (Input.is_action_just_pressed("attack") or repeat) and not _mouse_blocked():
		_buffer = &"attack"
		_buffer_age = 0.0
	if Input.is_action_just_pressed("crescent") and not _mouse_blocked():
		_buffer = &"crescent"
		_buffer_age = 0.0
	if Input.is_action_just_pressed("counter") and not _mouse_blocked():
		_buffer = &"counter"
		_buffer_age = 0.0
	if Input.is_action_just_pressed("dash"):
		_buffer = &"dash"
		_buffer_age = 0.0
	# a click in the fists' pause after their combo is kept: it starts the next combo the
	# moment the pause ends
	if _buffer == &"attack" and _combo_rest > 0.0:
		_buffer_age = 0.0
	# an attack press made early in a swing is kept until that swing's first chain tick: the
	# 0.25 s buffer ran out before it on the early cuts (chain 0.33 s) and the right straight
	# (0.34 s), so a quick second tap was lost (Astra brief 03). Still one press, consumed once;
	# a swing that cannot chain (the fists' last punch) keeps the plain buffer, and leaving the
	# attack state (roll, hurt, block, death) lets it age out as before
	if _buffer == &"attack" and _chain_pending():
		_buffer_age = 0.0
	if _buffer_age > Game.tuning.input_buffer_time:
		_buffer = &""


## True from the start of a swing to its first chain tick, when another hit can follow it.
func _chain_pending() -> bool:
	if state != State.ATTACK:
		return false
	var last := combo_index >= combo_entries().size() - 1
	if last and not is_sword():
		return false  # the fists' combo ends in a pause instead (_combo_rest)
	return state_time < attack_times(combo_index)[1]


func _block_held() -> bool:
	return Input.is_action_pressed("block") and not _mouse_blocked()


## The mouse is over the Movement Lab or the stats panel.
func _mouse_blocked() -> bool:
	return mouse_locked or Game.is_mouse_locked()


func _consume() -> void:
	_buffer = &""
	_buffer_age = 99.0


func _turn_toward(dir: Vector3, delta: float, speed_mult := 1.0) -> void:
	if dir.length_squared() < 0.0001:
		return
	facing_yaw = rotate_toward(facing_yaw, yaw_of(dir), deg_to_rad(Game.tuning.turn_speed_deg * speed_mult) * delta)


## After a roll (not during it): if the hero overlaps a living enemy, a gentle push
## (only the hero moves) out along enemy -> hero; zero when clear. Eases from
## GHOST_SEP_MAX m/s with a deep overlap down to GHOST_SEP_MIN as they part.
func _ghost_separation() -> Vector3:
	if state == State.DASH:
		return Vector3.ZERO
	for e: Node in _enemies():
		var m := e as Monster
		if m == null or m.state == Monster.State.DEAD:
			continue
		var d := CombatMath.flat(global_position - m.global_position)
		var overlap := (RADIUS + Monster.RADIUS) - d.length()
		if overlap <= -0.002:  # 2 mm clear before collisions come back (no depenetration nudge)
			continue
		# chosen once per overlap: on through, the way the roll went, unless the roll
		# stopped well short of the monster's centre (then straight back out)
		if _ghost_dir == Vector3.ZERO:
			var roll := _dash_dir if _dash_dir != Vector3.ZERO else forward()
			_ghost_dir = roll if d.dot(roll) > -0.25 or d.length() < 0.01 else d.normalized()
		return _ghost_dir * clampf(overlap * 8.0, GHOST_SEP_MIN, GHOST_SEP_MAX)
	_ghost_dir = Vector3.ZERO
	return Vector3.ZERO


func _accelerate(target_v: Vector3, delta: float) -> void:
	var t := Game.tuning
	var rate := t.acceleration if target_v != Vector3.ZERO else t.deceleration
	_move_vel = _move_vel.move_toward(target_v, rate * delta)


## How far (m) the attack's step forward may still go this tick before the hero would come
## closer than LUNGE_STOP_GAP to a living enemy in its path: the 0.85 m finisher step from
## point-blank range otherwise carried the hero into and past the monster (QA recheck).
func _lunge_room(delta: float) -> float:
	var room := _lunge_speed * delta
	var stop := RADIUS + Monster.RADIUS + LUNGE_STOP_GAP
	for e: Node in _enemies():
		var m := e as Monster
		if m == null or m.state == Monster.State.DEAD:
			continue
		var d := CombatMath.flat(m.global_position - global_position)
		var along := d.dot(_lunge_dir)
		if along <= 0.0:
			continue
		var side_sq := d.length_squared() - along * along
		if side_sq >= stop * stop:
			continue
		room = minf(room, maxf(along - sqrt(stop * stop - side_sq), 0.0))
	return room


## Enemies are persistent nodes (the monster respawns in place), so the list is cached.
func _enemies() -> Array[Node]:
	if _enemy_cache.is_empty() or not is_instance_valid(_enemy_cache[0]):
		_enemy_cache = get_tree().get_nodes_in_group("enemy")
	return _enemy_cache


# ================================================================ transitions
## The roll curls the body into a ball: a sword in the hand cut through the head and chest
## (sword QA report), so it goes on the back for the roll and back into the hand
## ROLL_REDRAW_DELAY after it, if the combat stance is still on. An attack or block that
## starts in that wait (enter_combat) also waits for it: only the prop waits, the blade's
## hit line follows the hand all the time.
func _tuck_sword_for_roll(delta: float) -> void:
	if state == State.DASH:
		_redraw_wait = ROLL_REDRAW_DELAY
		if visual.weapon_drawn:
			visual.set_weapon_drawn(false)
			_roll_tucked = true
		return
	_redraw_wait = maxf(_redraw_wait - delta, 0.0)
	if _roll_tucked and _redraw_wait == 0.0:
		_roll_tucked = false
		if in_combat() and is_sword():
			visual.set_weapon_drawn(true)


func _enter_move() -> void:
	state = State.MOVE
	state_time = 0.0
	combo_index = 0


## Dash has top priority; returns true if a dash started.
func _try_dash() -> bool:
	if _buffer == &"dash" and _dash_cd <= 0.0:
		_consume()
		_start_dash()
		return true
	return false


func _try_block() -> bool:
	if _block_held() and has_shield_equipped() and not guard_broken:
		_enter_block()
		return true
	return false


func _try_counter() -> bool:
	if _buffer != &"counter" or counter_window <= 0 or counter_cd > 0 or not has_shield_equipped():
		return false
	_consume()
	enter_combat()
	counter_window = 0.0
	counter_cd = 4.0
	state = State.COUNTER
	state_time = 0.0
	_move_vel = Vector3.ZERO
	_released = false
	_cast_direction = CombatMath.assisted_aim(global_position, aim_dir, _enemies(), 25.0, 2.3)
	_lunge_dir = _cast_direction
	_lunge_left = 0.14
	_lunge_speed = 0.35 / 0.14
	visual.play(&"counter", 1.0, 0.0, 0.045)
	return true


func _tick_counter(delta: float) -> Vector3:
	var pose := visual.clip(&"counter")
	var lunge := Vector3.ZERO
	if _lunge_left > 0.0:
		var frac := minf(delta, _lunge_left) / maxf(delta, 0.0001)
		lunge = _lunge_dir * minf(_lunge_speed * frac, _lunge_room(delta) / maxf(delta, 0.0001))
		_lunge_left -= delta
	facing_yaw = rotate_toward(facing_yaw, yaw_of(_cast_direction), deg_to_rad(ATTACK_TURN_DEG) * delta)
	if not _released and state_time >= float(pose.impact):
		_released = true
		# the bash (Astra brief 02): a short gold fan off the shield's face, and a directional
		# pulse that shows the real hit area (the 105 deg sector out to 1.85 m), gone in 0.19 s
		var origin := global_position + Vector3.UP * CHEST_HEIGHT
		var disc := visual.shield_disc()
		Fx.sparks(disc[0] if not disc.is_empty() else origin + _cast_direction * 0.35,
				_cast_direction, Fx.COLOR_GOLD, 1.3)
		Fx.slash(origin, _cast_direction, COUNTER_REACH, COUNTER_ARC_DEG, 0.55, Color("ffbe4b"), 0.19)
		Sfx.play(&"block", global_position)
		var first_hit: HitInfo = null
		for n in _enemies():
			var target := n as Monster
			if not target or not target.can_be_hit(): continue
			if not CombatMath.in_arc(global_position, _cast_direction, target.global_position, target.hit_radius(), COUNTER_REACH, COUNTER_ARC_DEG): continue
			var hit := HitInfo.new()
			hit.kind = &"counter"
			hit.attacker = self
			hit.source_pos = global_position
			hit.contact = target.global_position + Vector3.UP * CHEST_HEIGHT
			hit.raw_damage = attack_damages()[0] * 2.0
			hit.is_crit = randf() < crit_rate
			hit.crit_multiplier = crit_damage
			hit.knock_dir = _cast_direction
			hit.knockback = 3.25
			hit.hitstop = 0.072
			hit.shake = 0.45
			hit.stagger = 1.5
			target.take_hit(hit)
			counters_landed += 1
			record_skill_hit(hit)
			Fx.enemy_hit(target.global_position, hit)
			Fx.ring(target.global_position, 2.1, Color("ffce73"))
			if first_hit == null:
				first_hit = hit
		# hit-stop and shake once per bash, even into a group; a miss gets no freeze
		if first_hit != null:
			Fx.hit_feel(first_hit)
	if state_time > 0.28 and _try_dash():
		return lunge
	if state_time > 0.34 and (_try_block() or _try_attack()):
		return lunge
	if state_time >= float(pose.end) or (state_time > 0.38 and move_input != Vector3.ZERO):
		_enter_move()
	return lunge


## Shared hit bookkeeping for the skills (Crescent, Shield Counter).
func record_skill_hit(hit: HitInfo) -> void:
	last_hit_dealt = hit.snapshot()
	combo_count += 1
	_combo_timer = 1.6
	combo_changed.emit(combo_count)


func _try_crescent() -> bool:
	if _buffer != &"crescent" or crescent_cd > 0.0 or not reserve or reserve.mp < CRESCENT_COST or not is_sword():
		return false
	_consume()
	enter_combat()
	state = State.CRESCENT
	state_time = 0.0
	_move_vel = Vector3.ZERO
	_released = false
	_cast_direction = CombatMath.assisted_aim(global_position, aim_dir, _enemies(), 15.0, 6.0)
	visual.play(&"crescent", 1.0, 0.0, 0.055)
	return true


func _tick_crescent(delta: float) -> void:
	var pose := visual.clip(&"crescent")
	facing_yaw = rotate_toward(facing_yaw, yaw_of(_cast_direction), deg_to_rad(ATTACK_TURN_DEG) * delta)
	if not _released and state_time >= float(pose.impact):
		_released = true
		reserve.mp -= CRESCENT_COST
		crescent_cd = CRESCENT_CD
		crescent_released.emit(global_position, _cast_direction)
	var release := float(pose.impact)
	if (not _released or state_time > release + CRESCENT_ROLL_AFTER) and _try_dash():
		return
	if state_time > release + CRESCENT_ACT_AFTER and (_try_block() or _try_attack()):
		return
	if state_time >= float(pose.end) or (state_time > release + CRESCENT_MOVE_AFTER and move_input != Vector3.ZERO):
		_enter_move()


func _try_attack() -> bool:
	if _try_counter() or _try_crescent():
		return true
	if _buffer != &"attack" or _combo_rest > 0.0:
		return false  # a click in the fists' short pause stays buffered and fires when it ends
	_consume()
	_start_attack(0)
	return true


func _start_attack(i: int) -> void:
	var t := Game.tuning
	enter_combat()
	state = State.ATTACK
	state_time = 0.0
	combo_index = i
	_hit_set.clear()
	_slash_done = false
	_prev_blade = PackedVector3Array()
	debug_sweep.resize(0)
	if _blade_trail:
		_blade_trail.clear()  # a new swing never joins the old one's ribbon
	var dir := CombatMath.assisted_aim(global_position, aim_dir, _enemies(), t.aim_assist_deg, t.aim_assist_range)
	# turn so the middle of the swing's measured cut points at the target
	var c := visual.clip(_slash_clip(i))
	_aim_off = 0.0
	if visual.has_anims() and c.has("arc_center_deg") and float(c.get("arc_deg", 360.0)) < 220.0:
		_aim_off = deg_to_rad(clampf(float(c.arc_center_deg), -75.0, 75.0))
	# turn to the aim fast (ATTACK_TURN_DEG/s) rather than in one tick: a big turn reads as a pop
	_attack_yaw = yaw_of(dir) - _aim_off
	_attack_turning = true
	_lunge_dir = dir
	var lt: float = _arr(&"lunge_time", i)
	# the step forward arrives together with the blow
	_lunge_delay = maxf(attack_times(i)[0] - lt - 0.03, 0.0)
	_lunge_left = lt
	_lunge_speed = _arr(&"lunge_distance", i) / maxf(lt, 0.01)
	_move_vel = Vector3.ZERO
	visual.play(_slash_clip(i), _clip_speed(i), -1.0, 0.08 if is_sword() else 0.04)


func _enter_block() -> void:
	enter_combat()
	state = State.BLOCK
	state_time = 0.0
	combo_index = 0
	_recoil_t = -1.0
	visual.play(&"block", 1.0, -1.0, 0.08)


func _start_dash() -> void:
	var t := Game.tuning
	state = State.DASH
	state_time = 0.0
	combo_index = 0
	_dash_dir = move_input.normalized() if move_input.length_squared() > 0.01 else forward()
	facing_yaw = yaw_of(_dash_dir)
	_dash_cd = t.dash_cooldown + t.dash_duration
	_move_vel = Vector3.ZERO
	visual.play(&"dash", visual.speed_to_fit(&"dash", t.dash_duration + t.dash_recovery), -1.0, 0.03)
	Fx.dash(global_position, _dash_dir, t.dash_distance, t.dash_duration)
	Sfx.play(&"dash")
	dashed.emit()


# ================================================================ states
func _tick_move(delta: float) -> void:
	if _try_dash() or _try_counter() or _try_block() or _try_attack():
		return
	_accelerate(move_input * move_speed(), delta)
	_turn_toward(move_input, delta)


func _tick_attack(delta: float) -> Vector3:
	var t := Game.tuning
	var i := combo_index
	var times := attack_times(i)
	_move_vel = _move_vel.move_toward(Vector3.ZERO, t.deceleration * delta)
	var lunge := Vector3.ZERO
	if _lunge_left > 0.0 and state_time >= _lunge_delay:
		var frac := minf(delta, _lunge_left) / maxf(delta, 0.0001)
		lunge = _lunge_dir * minf(_lunge_speed * frac, _lunge_room(delta) / maxf(delta, 0.0001))
		_lunge_left -= delta
	var active := _blade_active(i)
	if active and not _slash_done:
		_slash_done = true
		_spawn_slash(i)
	_pending_sweep = [i, active]  # tested after this tick's move (see _physics_process)
	# first the swing turns to its aim; then turning is free before and after the blade
	# is out, locked while it is
	if _attack_turning:
		facing_yaw = rotate_toward(facing_yaw, _attack_yaw, deg_to_rad(ATTACK_TURN_DEG) * delta)
		_attack_turning = absf(angle_difference(facing_yaw, _attack_yaw)) > 0.001
	elif not active:
		_turn_toward(aim_dir.rotated(Vector3.UP, -_aim_off), delta, 0.6)
	# dash cancels the wind-up or the recovery, never the swing itself
	if not active and _try_dash():
		return lunge
	if state_time >= times[1]:
		if _try_counter() or _try_crescent():
			return lunge
		var last := i >= combo_entries().size() - 1
		# the sword's finisher chains straight into a new combo; the fists' last punch
		# doesn't: their combo ends in a short pause (_combo_rest)
		if _buffer == &"attack" and (not last or is_sword()):
			_consume()
			_start_attack(0 if last else i + 1)
			return lunge
		if _try_block():
			return lunge
	if state_time >= times[2] and move_input != Vector3.ZERO:
		_end_attack()
		return lunge
	if state_time >= times[3]:
		_end_attack()
	return lunge


## The swing is over. After the fists' last punch a new combo waits unarmed_combo_pause.
func _end_attack() -> void:
	if not is_sword() and combo_index >= combo_entries().size() - 1:
		_combo_rest = maxf(Game.tuning.unarmed_combo_pause, 0.0)
	_enter_move()


func _tick_block(delta: float) -> void:
	var t := Game.tuning
	if _try_dash() or _try_counter():
		return
	if not _block_held() or not has_shield_equipped():
		_enter_move()
		return
	_hold_block_pose(delta)
	if _try_attack():
		return
	_accelerate(move_input * move_speed() * t.block_move_speed_mult, delta)
	_turn_toward(aim_dir, delta)


func _tick_dash(_delta: float) -> void:
	var t := Game.tuning
	var dur := maxf(t.dash_duration, 0.05)
	if state_time < dur:
		# ease-out burst that covers exactly dash_distance over dash_duration
		var u := clampf(state_time / dur, 0.0, 1.0)
		_move_vel = _dash_dir * (2.0 * t.dash_distance / dur) * (1.0 - u)
	else:
		_move_vel = _dash_dir * move_speed() * 0.35
	# the roll can't be cut short: an attack (or block) pressed now waits in the input
	# buffer and starts the moment the roll ends, if it is still fresh
	if state_time >= dur + t.dash_recovery:
		_move_vel = _dash_dir * move_speed() * 0.5 if move_input != Vector3.ZERO else Vector3.ZERO
		_enter_move()


func _tick_hurt(delta: float) -> void:
	_move_vel = _move_vel.move_toward(Vector3.ZERO, Game.tuning.deceleration * delta)
	if state_time >= _hurt_time * 0.6 and _try_dash():
		return
	if state_time >= _hurt_time:
		_enter_move()


func _tick_guard_break(delta: float) -> void:
	_move_vel = _move_vel.move_toward(Vector3.ZERO, Game.tuning.deceleration * delta)
	if state_time >= Game.tuning.guard_break_stagger:
		_enter_move()


## The meter refills only while the shield is down, after guard_refill_delay.
func _tick_guard(delta: float) -> void:
	var t := Game.tuning
	if state == State.BLOCK:
		_guard_rest = 0.0
		return
	_guard_rest += delta
	if _guard_rest >= t.guard_refill_delay and guard_meter < guard_max:
		guard_meter = minf(guard_meter + guard_max / maxf(t.guard_refill_time, 0.01) * delta, guard_max)
	if guard_broken and guard_meter >= guard_max * t.guard_reblock_frac:
		guard_broken = false


func _break_guard(from_dir: Vector3) -> void:
	var t := Game.tuning
	guard_meter = 0.0
	guard_broken = true
	state = State.GUARD_BREAK
	state_time = 0.0
	combo_index = 0
	_recoil_t = -1.0
	_move_vel = Vector3.ZERO
	visual.play(&"hurt", visual.speed_to_fit(&"hurt", maxf(t.guard_break_stagger, 0.15)), -1.0, 0.04)
	Fx.guard_break(global_position + Vector3(0, 1.5, 0))
	Fx.sparks(global_position + Vector3(0, CHEST_HEIGHT, 0) + from_dir * 0.35, from_dir, Fx.COLOR_GOLD, 1.8)
	Fx.ring(global_position, 1.3, Fx.COLOR_GOLD, 0.35)
	Fx.shake(0.4)
	Sfx.play(&"hurt")


# ================================================================ offence
## Fighting with the sword: it is equipped and the attack set (Q) is not "unarmed".
func is_sword() -> bool:
	return _has_sword and Game.tuning.attack_set != "unarmed"


## True in the short wait after a roll before the sword tucked for it is back in the hand.
func sword_redraw_pending() -> bool:
	return _roll_tucked and _redraw_wait > 0.0


## True during an unarmed attack (a punch).
func is_punching() -> bool:
	return state == State.ATTACK and not is_sword()


## A shield is equipped and in use: Q's "unarmed" debug set leaves it off too.
## Only this can block: fists, or the sword alone, can't (D103).
func has_shield_equipped() -> bool:
	return _has_shield and Game.tuning.attack_set != "unarmed"


## The buckler is out of the way during a punch (fists only) and back as soon as it ends.
func _show_shield() -> void:
	visual.set_shield_shown(has_shield_equipped() and not is_punching())


func effective_defense() -> float:
	return defense + (shield_defense_bonus if has_shield_equipped() else 0.0)


## The clip entries of the current attack set (assets.cfg hero clips): three sword cuts, or
## the fists' punches (attack_sets "unarmed": two, right then left).
func combo_entries() -> PackedStringArray:
	if not is_sword():
		var sets: Dictionary = AssetConfig.get_value("hero", "attack_sets", {})
		var u: Array = sets.get("unarmed", [])
		return PackedStringArray(u) if u.size() in [2, 3] else PackedStringArray(["punch1", "punch_left"])
	var sc := Game.tuning.sword_combo
	return sc if sc.size() == 3 else PackedStringArray(["sw_tri1", "sw_tri2", "sw_overhead"])


func _slash_clip(i: int) -> StringName:
	return StringName(combo_entries()[i])


## Per-hit feel value of the current set: sword_<name> or combo_<name> (unarmed).
func _arr(name: StringName, i: int) -> float:
	var a: PackedFloat32Array = Game.tuning.get(("sword_" if is_sword() else "combo_") + String(name))
	return a[i]


func _clip_speed(i: int) -> float:
	var c := visual.clip(_slash_clip(i))
	var base := Game.tuning.attack_speed_sword if is_sword() else Game.tuning.attack_speed_unarmed
	return clampf(float(c.get("speed", 1.0)) * base * attack_speed_mult, 0.05, 8.0)


## Attack timing in seconds after the click: [impact, chain from, move-cancel from, end].
## All from the clip entry (clip seconds) at the set's playback speed.
func attack_times(i: int) -> PackedFloat32Array:
	var c := visual.clip(_slash_clip(i))
	if c.is_empty() or not visual.has_anims():
		return PackedFloat32Array([0.14, 0.28, 0.34, 0.5])  # primitive stand-in
	var sp := _clip_speed(i)
	var st: float = c.get("start", 0.0)
	var imp: float = c.get("impact", st + 0.3)
	var e: float = c.get("end", imp + 0.3)
	var ch: float = c.get("chain", c.get("hit_end", imp + 0.1))
	var mc: float = c.get("move_cancel", e)
	return PackedFloat32Array([(imp - st) / sp, (minf(ch, e) - st) / sp, (minf(mc, e) - st) / sp, (e - st) / sp])


## True while the blade (or fist) is inside the clip's measured hit window (clip time).
func _blade_active(i: int) -> bool:
	var c := visual.clip(_slash_clip(i))
	if visual.has_anims() and c.has("hit_start") and visual.current_clip() == _slash_clip(i):
		var ct := visual.current_time()
		return ct >= float(c.hit_start) and ct <= minf(float(c.hit_end), float(c.get("end", 99.0)))
	# no measured window (placeholder model): a short window from the impact time
	var a0 := attack_times(i)[0]
	return state_time >= a0 - 0.03 and state_time <= a0 + 0.1


## The hit shape of the current set in world space: [from, to, radius] (sword blade or fist).
func hit_shape() -> Array:
	if is_sword():
		var b := visual.blade_world()
		return [] if b.is_empty() else [b[0], b[1], _blade_radius]
	# a punch thrown with the left ("hand": "left" in its clip entry) hits with that fist
	return visual.hand_segment(String(visual.clip(_slash_clip(combo_index)).get("hand", "right")) == "left")


## Sweeps the blade (or fist) from its last pose to this one against every enemy body.
func _sweep_blade(i: int, active: bool) -> void:
	var shape := hit_shape()
	if shape.is_empty():
		if active:
			_arc_fallback(i)
		return
	var blade := PackedVector3Array([shape[0], shape[1]])
	if active and is_sword() and _blade_trail and Game.tuning.blade_trail:
		_blade_trail.color = Fx.COLOR_FINISHER if i == 2 else Fx.COLOR_RED
		_blade_trail.add(blade[0], blade[1])
	if active and debug_sweep.size() < SWEEP_LOG * 2:
		debug_sweep.append(blade[0])
		debug_sweep.append(blade[1])
	if active and not _prev_blade.is_empty():
		for e in _enemies():
			var n := e as Node3D
			var id := n.get_instance_id()
			if _hit_set.has(id) or not n.can_be_hit():
				continue
			var cap: Array = n.hurt_capsule()
			var contact: Variant = Hitbox.sweep(_prev_blade[0], _prev_blade[1], blade[0], blade[1], float(shape[2]),
					cap[0], cap[1], cap[2])
			if contact != null:
				_hit_set[id] = true
				_land_hit(n, i, contact)
	_prev_blade = blade


## Placeholder model only (no sword): plain reach/arc check.
func _arc_fallback(i: int) -> void:
	for e in _enemies():
		var n := e as Node3D
		var id := n.get_instance_id()
		if _hit_set.has(id) or not n.can_be_hit():
			continue
		if CombatMath.in_arc(global_position, forward(), n.global_position, n.hit_radius(), 1.5, 140.0):
			_hit_set[id] = true
			_land_hit(n, i, n.global_position + Vector3(0, CHEST_HEIGHT, 0))


func _land_hit(target: Node3D, i: int, contact: Vector3) -> void:
	var hit := HitInfo.new()
	hit.attacker = self
	hit.source_pos = global_position
	hit.kind = &"combo"
	hit.raw_damage = _arr(&"damage", i) * attack_mult
	hit.is_crit = randf() < crit_rate
	hit.crit_multiplier = crit_damage
	hit.knock_dir = CombatMath.flat(target.global_position - global_position).normalized()
	if hit.knock_dir == Vector3.ZERO:
		hit.knock_dir = forward()
	hit.is_finisher = i == 2
	hit.knockback = _arr(&"knockback", i)
	hit.stagger = _arr(&"stagger", i)
	hit.hitstop = _arr(&"hitstop", i)
	hit.shake = _arr(&"shake", i)
	hit.contact = contact
	target.take_hit(hit)  # resolves hit.damage against the target's defense
	last_hit_dealt = hit.snapshot()
	Fx.hit_feel(hit)
	Fx.enemy_hit(target.global_position, hit)
	if not is_sword():
		Fx.fist_impact(contact if contact != Vector3.ZERO else target.global_position + Vector3(0, 0.55, 0),
				hit.knock_dir, hit.is_finisher)
	Sfx.play(&"hit_crit" if hit.is_crit or hit.is_finisher else &"hit")
	debug_hits.append(contact)
	if debug_hits.size() > 8:
		debug_hits.remove_at(0)
	if reserve:
		reserve.mp = minf(MP_MAX, reserve.mp + 1.0)
	combo_count += 1
	_combo_timer = 1.6
	combo_changed.emit(combo_count)


## Slash trail drawn along the swing's measured shape (reach, arc, height, direction).
## Punches draw none: a fist hit gets its impact burst where it lands (_land_hit).
func _spawn_slash(i: int) -> void:
	var finisher := i == 2
	if not is_sword():
		Sfx.play(&"swing")
		return
	var c := visual.clip(_slash_clip(i))
	var col := Fx.COLOR_FINISHER if finisher else Fx.COLOR_RED
	var reach: float = c.get("reach", 1.3)
	var arc: float = c.get("arc_deg", 140.0)
	var dir := forward().rotated(Vector3.UP, deg_to_rad(float(c.get("arc_center_deg", 0.0))))
	var height: float = c.get("height", CHEST_HEIGHT)
	# cuts 2-3 lean into the blow: the crescent, tilted to the camera, rode above the blade
	# (over the hair) at the measured height (QA recheck)
	if i > 0:
		height -= SLASH_DROP
	var span := float(c.get("hit_end", 0.3)) - float(c.get("hit_start", 0.1))
	var life := clampf(span / maxf(_clip_speed(i), 0.05), 0.08, 0.4) + 0.12
	Fx.slash(global_position + Vector3(0, height, 0), dir, reach, arc, 0.6 if finisher else 0.45, col, life,
			float(c.get("sweep", 1.0)) < 0.0)
	Sfx.play(&"swing_heavy" if finisher else &"swing")


## Block plays up to its "hold" frame, then holds that pose with a slight breathing sway
## (between hold and hold + sway). A blocked hit plays the clip's "recoil" part once.
func _hold_block_pose(delta: float) -> void:
	var c := visual.clip(&"block")
	if not visual.has_anims() or not c.has("hold") or visual.current_clip() != &"block":
		return
	var hold: float = c.hold
	if _recoil_t >= 0.0 and c.has("recoil"):
		var r: Array = c.recoil
		_recoil_t += delta
		visual.set_speed(0.0)
		if float(r[0]) + _recoil_t < float(r[1]):
			visual.seek_action(float(r[0]) + _recoil_t)
			return
		_recoil_t = -1.0
	if visual.current_time() >= hold - 0.001:
		visual.set_speed(0.0)
		visual.seek_action(hold + float(c.get("sway", 0.025)) * (0.5 - 0.5 * cos(state_time * 2.4)))
	else:
		visual.set_speed(1.0)


# ================================================================ defence
## Called by enemies. Returns &"evaded", &"blocked" or &"hit".
func receive_hit(hit: HitInfo) -> StringName:
	var t := Game.tuning
	if state == State.DEAD:
		return &"evaded"
	enter_combat()
	# an unblockable hit (the red slam / toll) is dodged only by rolling: the short
	# invulnerability after being hit doesn't save the hero from it, nor does a raised shield
	if state == State.DASH or (_iframes > 0.0 and not hit.unblockable):
		return &"evaded"
	var from_dir := CombatMath.flat(hit.source_pos - global_position).normalized()
	# Block covers a fixed frontal arc. The shield disc only places the sparks.
	var in_block_arc := from_dir == Vector3.ZERO or forward().angle_to(from_dir) <= deg_to_rad(block_arc() * 0.5)
	var guarded := state == State.BLOCK and in_block_arc and guard_meter > 0.0 and not hit.unblockable
	hit.resolve(effective_defense(), guarded)
	last_hit_taken = hit.snapshot()
	if guarded:
		_block_hit(hit, from_dir)
		return &"blocked"
	_apply_damage(hit.damage)
	_knock = hit.knock_dir * hit.knockback
	_flash = 1.0
	Fx.hit_feel(hit)
	var at: Vector3 = hit.contact if hit.contact != Vector3.ZERO else global_position + Vector3(0, CHEST_HEIGHT, 0)
	Fx.sparks(at, hit.knock_dir, Fx.COLOR_VIOLET.lerp(Fx.COLOR_WHITE, 0.3), 1.2)
	Fx.ring(global_position, 0.9, Fx.COLOR_VIOLET, 0.3)
	if not god_mode:
		Fx.number(global_position + Vector3(0, 1.3, 0), hit.damage, hit.is_crit,
				Fx.COLOR_ENEMY_CRIT if hit.is_crit else Fx.COLOR_HURT)
	Sfx.play(&"hurt")
	if hp <= 0.0:
		_die()
		return &"hit"
	_iframes = t.hero_hurt_iframes
	# a guard-break stagger runs its full length: a hit during it doesn't turn it into a
	# hurt, which could be rolled out of early
	if state != State.GUARD_BREAK:
		_hurt_time = maxf(t.hero_hurt_duration, hit.stagger)
		state = State.HURT
		state_time = 0.0
		combo_index = 0
		# hurt keeps the combat idle's arms (hero_moves.cfg clip_hurt); a little more blend
		# than 0.04 for a hit taken mid-swing (the arm comes back from the cut)
		visual.play(&"hurt", visual.speed_to_fit(&"hurt", _hurt_time), -1.0, 0.07)
	return &"hit"


## A hit on the raised shield: all of it comes off the guard meter, none off HP (the hit
## that empties the meter included).
func _block_hit(hit: HitInfo, from_dir: Vector3) -> void:
	var t := Game.tuning
	if not god_mode:
		guard_meter = maxf(guard_meter - hit.guard_damage, 0.0)
	_guard_rest = 0.0
	_knock = -from_dir * t.block_knockback
	Fx.shake(0.15)
	var at: Vector3 = hit.contact if hit.contact != Vector3.ZERO else global_position + Vector3(0, CHEST_HEIGHT, 0) + from_dir * 0.35
	var disc := visual.shield_disc()
	if not hit.on_shield and not disc.is_empty():
		at = disc[0]  # the hand reached past the shield: spark on its face, not on the body
	Fx.sparks(at, from_dir, Fx.COLOR_WHITE, 0.8)
	Sfx.play(&"block")
	debug_block_at = at
	debug_block_ms = Time.get_ticks_msec()
	if guard_meter <= 0.001:
		_break_guard(from_dir)
		return
	if has_shield_equipped():
		counter_window = counter_window_time()
	Fx.blocked(global_position + Vector3(0, 1.38, 0))
	# the shield recoils, then settles back into the held pose
	var c := visual.clip(&"block")
	if c.has("recoil"):
		_recoil_t = 0.0
	elif c.has("hold"):
		visual.seek_action(maxf(float(c.hold) - 0.14, float(c.get("start", 0.0))))
		visual.set_speed(1.0)


func _apply_damage(amount: float) -> void:
	if god_mode:
		return
	hp = maxf(hp - amount, 0.0)
	hp_changed.emit(hp, max_hp)


func _die() -> void:
	state = State.DEAD
	state_time = 0.0
	TimeManager.request(&"hero_death", 0.3, 1.2, TimeManager.PRIO_DEATH)
	Sfx.play(&"hero_death")
	visual.play(&"death", 1.0, -1.0, 0.06)
	died.emit()


# ================================================================ animation
func _update_pose() -> void:
	if visual.has_anims():
		_update_anim()
		return
	_update_placeholder_pose()


## Locomotion blend: idle -> walk -> run by speed. At top speed the blend sits at
## 1 + jog_blend (0.6 = 40% walk + 60% run = a jog); legs are timed to the ground speed.
func _update_anim() -> void:
	if state != State.MOVE:
		return
	var t := Game.tuning
	var sp := _move_vel.length()
	var top := maxf(move_speed(), 0.1)
	var pos := (1.0 + t.jog_blend) * clampf(sp / top, 0.0, 1.0)
	visual.locomote(pos, loco_rate(sp), 0.15)


## Leg animation playback rate at ground speed `sp`: the feet are timed to the ground, so a slower
## hero steps slower. At top speed this is the jog's step rate (1.0 = the clips' own pace).
func loco_rate(sp: float) -> float:
	var t := Game.tuning
	if sp <= 0.2:
		return 1.0
	var top := maxf(move_speed(), 0.1)
	var pos := (1.0 + t.jog_blend) * clampf(sp / top, 0.0, 1.0)
	var ref := walk_ref_speed() if pos <= 1.0 else lerpf(walk_ref_speed(), run_ref_speed(), pos - 1.0)
	return clampf(t.loco_anim_rate * sp / ref, 0.4, 3.0)


## Ground speed the walk clip's feet match at loco speed 1 (it is stretched to the gait cycle).
func walk_ref_speed() -> float:
	return float(visual.clip(&"walk").get("ref_speed", 0.57)) * visual.gait_scale(1)


func run_ref_speed() -> float:
	var refs: Dictionary = AssetConfig.get_value("hero", "run_ref_speeds", {})
	return float(refs.get(Game.tuning.hero_run_clip, 1.87)) * visual.gait_scale(2)


## Simple procedural poses so the primitive stand-in reads without animations.
func _update_placeholder_pose() -> void:
	var t := Game.tuning
	var rot := Vector3.ZERO
	var scl := Vector3.ONE
	var bob := 0.0
	block_shield.visible = state == State.BLOCK
	match state:
		State.MOVE:
			var speed := _move_vel.length() / maxf(t.move_speed, 0.01)
			bob = absf(sin(Time.get_ticks_msec() * 0.016)) * 0.06 * speed
			rot.x = -0.12 * speed
		State.ATTACK:
			var side := -1.0 if combo_index == 1 else 1.0
			var u := clampf(state_time / maxf(attack_times(combo_index)[3], 0.01), 0.0, 1.0)
			rot.y = side * lerpf(0.9, -1.0, ease(u, 0.4))
		State.BLOCK:
			scl = Vector3(1.05, 0.92, 1.05)
			rot.x = 0.08
		State.DASH:
			rot.x = -0.35
			scl = Vector3(1.0, 0.9, 1.0)
		State.HURT:
			rot.x = 0.35 * (1.0 - clampf(state_time / maxf(_hurt_time, 0.01), 0.0, 1.0))
		State.GUARD_BREAK:
			rot.x = 0.45 * (1.0 - clampf(state_time / maxf(t.guard_break_stagger, 0.01), 0.0, 1.0))
		State.DEAD:
			rot.x = lerpf(rot.x, PI * 0.5, clampf(state_time * 3.0, 0.0, 1.0))
	visual.rotation = rot
	visual.scale = scl
	visual.position.y = visual.pivot_height + bob
