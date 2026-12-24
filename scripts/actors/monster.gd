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
signal shades_summoned(shades: Array)

enum State { IDLE, NOTICE, CHASE, WINDUP, ATTACK, RECOVERY, HURT, DEAD }

const RADIUS := 0.38
const CHEST_HEIGHT := 0.5
const NOTICE_HEIGHT := 3.0  ## on a map: it doesn't see a hero on another level of the land
const LOSE := 6.0  ## a hero this far past the leash is let go, even by one stuck behind a rock
const HOME_TIME := 14.0  ## walking home longer than this, it is set down there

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
## Threat, targeting, taunt & Tide Cave archetype support (D50/D52/D58).
var threat: Dictionary = {}
var target: Node3D
var taunt_target: Node3D
var taunt_time := 0.0
## A camp's monster: where it belongs, how far from there it will chase (0 = anywhere), and its camp's name.
## The camp wakes together, and only its own members share the attack tokens.
var home := Vector3.ZERO
var leash_m := 0.0
var camp := &""
var going_home := false
## Doesn't mind the hero until one of its camp is hit or called (wake_camp).
var docile := false
## Where a docile one strolls, round and round; empty: it stands.
var wander: Array[Vector3] = []
const STROLL := 0.8  ## m/s
const BOW_TIME := 3.0
const BOW_LEAN := 0.5  ## radians
var _bow_t := 0.0
var praying := false
var _knelt := false  # the kneeling clip still stands in for the calm idle
var _bow_to := Vector3.ZERO
var _hesitate := 0.0
var pack_attack_tokens := 0  ## 0 = unlimited (standalone arena); 1-2 in Tide Cave rooms (D52)
var respawn_enabled := true  ## false for Tide Cave room waves so a cleared room stays cleared
var archetype := &"melee"  ## &"melee", &"caster", &"summoner", &"shade", &"elite", &"crab"
## What each kind sounds like as it winds up, so that he is known unseen; the cultist's own is "monster_windup".
const WINDUP_SOUNDS := {&"caster": &"caster_windup", &"summoner": &"summoner_windup", &"shade": &"shade_windup",
		&"elite": &"elite_windup", &"crab": &"crab_windup"}
var applies_burn := false  ## Room 3-5 Tide Casters: 3%/s x 4 s (locked §7 Q4)
var burn_duration := 4.0
var burn_dps_frac := 0.03
var is_elite := false  ## D58: only skills and finishers stagger
## What a kill pays (data/monsters.json): the area's tier, and a dungeon's multiplier on Hard.
var reward_tier := &"A"
var kill_exp_mult := 1.0
## A boss: the dungeon (data/dungeons.json) his fall clears, and on which difficulty.
var clears_dungeon := &""
var difficulty := "easy"  ## the dungeon run's: PlayerProgress.DIFFICULTIES
var max_shades_alive := 2
var max_shades_total := 4
var summon_interval := 8.0
var summon_batch := 2
var summon_first_delay := 1.5
var summon_cast_time := 1.0
var _shades_summoned := 0
var _summon_cd := 0.0
var _summoning := false
var _summon_cast_t := 0.0
var _shade_pool: Array[Monster] = []
var _is_pooled_shade := false
var _shade_owner: Monster = null

var _knock := Vector3.ZERO
var _move_vel := Vector3.ZERO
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
var mark_left := 0.0  ## seconds of the Duelist's mark; it never adds up, a new one starts it again
var _mark_sign: MarkSign
## A quick turn toward an actor (Guardian's Roar), over whatever the state does with the facing.
var _face_to: Node3D
var _face_left := 0.0
const FACE_TIME := 0.3
const FACE_DEG := 900.0
## Crowd spacing: the room two monsters keep between their bodies (m), and how far past the
## attack range a melee monster starts to fan out around its target.
const SPACING_GAP := 0.3
const RING_EXTRA := 1.2
## F2 debug: hand [from, to] pairs of the current/last swipe, and the contact point.
var debug_sweep := PackedVector3Array()
var debug_hits := PackedVector3Array()

@onready var visual: CharacterVisual = $Visual
@onready var blob: GroundShadow = $BlobShadow
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var telegraph: MeshInstance3D = $Telegraph

var _arena: Node
var _world: WorldGround  ## set on a map, where the ground has heights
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
var _has_stance := false  # a combat stance of its own (assets.cfg combat_idle), which keeps moving
const LEAN_LIGHT := 34.0  ## degrees his body bends away from a blow
const LEAN_HEAVY := 42.0  ## from a finisher or a skill
const LEAN_BOW := 24.0  ## his hurt clip bows forward: more for a blow from the front, less from behind
const LEAN_LAST := 18.0  ## from the last blow
static var _glow_mesh: QuadMesh
static var _glow_mat: ShaderMaterial
var _hand_glow: MeshInstance3D  # null for a body without striking-hand bones
var _backward := false
var _following := false  # the attack clip plays its follow-through in RECOVERY
var _swipe_reach_cached := -1.0


func _ready() -> void:
	add_to_group("enemy")
	_breath_t = fposmod(float(get_instance_id()) * 0.618, BREATH_PERIOD * 2.0)  # a pack doesn't breathe in step
	_arena = get_tree().get_first_node_in_group("arena")
	_world = _arena as WorldGround
	if _world:
		WorldGround.fit(self)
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
	var stance := String(AssetConfig.get_value(visual.config_section, "combat_idle", ""))
	if stance != "" and visual.has_anims() and visual.anim_player.has_animation(stance):
		visual.set_combat_idle_clip(stance)
		_has_stance = true
	if not visual.hand_segment().is_empty():
		_build_hand_glow()
	var bar := float(AssetConfig.get_value(visual.config_section, "bar_height", 0.0))
	if bar > 0.0:
		set_meta("hud_height", bar)
	_start_standing(0.0)  # no blend from the bind pose


func load_combat_stats() -> void:
	var t := Game.tuning
	defense = t.monster_base_defense
	crit_rate = t.monster_crit_chance
	crit_damage = t.monster_crit_multiplier
	_swipe_reach_cached = -1.0


func effective_defense() -> float:
	return defense * (1.0 - mark_share() if mark_left > 0.0 else 1.0)


## How much of his defense a marked monster loses, to everyone's hits (D228).
func mark_share() -> float:
	return 0.10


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
	if throws_bolts():
		return 5.8
	return minf(Game.tuning.monster_attack_range, swipe_reach_with_lunge() - 0.1)


func _attack_clip_speed() -> float:
	var c := visual.clip(&"attack")
	var hold: float = c.get("windup_hold", 0.2)
	var impact: float = c.get("impact", 0.33)
	return clampf((impact - hold) / maxf(Game.tuning.monster_attack_active_start, 0.02), 0.2, 6.0)


func can_be_hit() -> bool:
	return state != State.DEAD and _spawn_immune <= 0.0 and not going_home


func forward() -> Vector3:
	return Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))


func throws_bolts() -> bool:
	return archetype == &"caster" or archetype == &"summoner"


func is_attacking() -> bool:
	return state == State.WINDUP or state == State.ATTACK


func is_in_combat() -> bool:
	return state in [State.CHASE, State.WINDUP, State.ATTACK, State.RECOVERY]


func add_threat(actor: Node3D, amount: float) -> void:
	if actor == null or not is_instance_valid(actor) or amount <= 0.0 or state == State.DEAD:
		return
	var id := actor.get_instance_id()
	threat[id] = float(threat.get(id, 0.0)) + amount


func threat_of(actor: Node3D) -> float:
	if actor == null or not is_instance_valid(actor):
		return 0.0
	return float(threat.get(actor.get_instance_id(), 0.0))


func taunt(actor: Node3D, duration: float) -> void:
	if actor == null or not is_instance_valid(actor) or state == State.DEAD:
		return
	taunt_target = actor
	taunt_time = maxf(taunt_time, duration)
	target = actor
	if state == State.IDLE or state == State.NOTICE:
		_set_state(State.CHASE)


func _actor_alive(a: Node3D) -> bool:
	if a == null or not is_instance_valid(a):
		return false
	if a is Hero:
		return (a as Hero).state != Hero.State.DEAD
	return true


## The active combat target: a live taunt, else the hero. Shiori is never a target.
func active_target() -> Node3D:
	if taunt_time > 0.0 and _actor_alive(taunt_target):
		target = taunt_target
		return target
	target = _hero_ref()
	return target


func _pack_tokens_allow_attack() -> bool:
	if pack_attack_tokens <= 0:
		return true
	var busy := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e == self:
			continue
		var m := e as Monster
		if m and m.camp == camp and m.is_attacking():
			busy += 1
	return busy < pack_attack_tokens


# ================================================================ loop
func _physics_process(delta: float) -> void:
	var t := Game.tuning
	state_time += delta
	stunned = maxf(stunned - delta, 0.0)
	_stagger_immune = maxf(_stagger_immune - delta, 0.0)
	_spawn_immune = maxf(_spawn_immune - delta, 0.0)
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	if archetype == &"summoner" and is_in_combat() and not _summoning and not passive:
		_summon_cd = maxf(_summon_cd - delta, 0.0)
	_tick_mark(delta)
	if taunt_time > 0.0:
		taunt_time = maxf(taunt_time - delta, 0.0)
		if taunt_time <= 0.0:
			taunt_target = null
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
			var apart := _spacing(null)
			if apart == Vector3.ZERO:
				_decel(delta)
			else:
				_move_vel = _move_vel.move_toward(apart.limit_length(move_speed()), t.acceleration * 0.5 * delta)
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
	_tick_face_actor(delta)
	velocity = _move_vel + _knock + lunge
	if _knock != Vector3.ZERO:
		_knock = _knock.move_toward(Vector3.ZERO, t.knockback_friction * delta)
	if velocity != Vector3.ZERO:
		if _world:
			velocity.y -= WorldGround.PULL
		move_and_slide()
		if _world == null:
			var p := global_position
			if _arena:
				p = _arena.clamp_to_floor(p, RADIUS)
			p.y = 0.0
			global_position = p
	if not is_equal_approx(rotation.y, facing_yaw):
		rotation.y = facing_yaw
	_tick_look(delta)
	if visual.has_anims():
		_tick_travel_twist(delta)
	_tick_hand_glow()


func _build_hand_glow() -> void:
	if _glow_mesh == null:
		_glow_mat = ShaderMaterial.new()
		_glow_mat.shader = preload("res://shaders/hand_glow.gdshader")
		_glow_mat.render_priority = 5
		_glow_mesh = QuadMesh.new()
		_glow_mesh.size = Vector2(0.9, 0.9)
	_hand_glow = MeshInstance3D.new()
	_hand_glow.mesh = _glow_mesh
	_hand_glow.material_override = _glow_mat
	_hand_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hand_glow)  # drawn dark while the telegraph shader compiles, then hidden


## The striking hand lights up through the wind-up, flares as the strike starts and dies with it.
func _tick_hand_glow() -> void:
	if _hand_glow == null:
		return
	var power := 0.0
	if state == State.WINDUP:
		var u := clampf(state_time / maxf(Game.tuning.monster_windup, 0.05), 0.0, 1.0)
		power = smoothstep(0.0, 0.12, u) * (0.4 + 0.4 * u) + (0.2 if u > 0.8 else 0.0)
	elif state == State.ATTACK:
		power = clampf(1.0 - state_time / 0.22, 0.0, 1.0)
	if power <= 0.0:
		if _prewarm_frames <= 0:
			_hand_glow.visible = false
		return
	var hand: Array = visual.hand_segment()
	_hand_glow.position = global_transform.affine_inverse() * (hand[1] as Vector3)
	_hand_glow.set_instance_shader_parameter("power", power)
	if not _hand_glow.visible:
		_hand_glow.visible = true
		_hand_glow.reset_physics_interpolation()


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
	if praying:
		visual.set_speed(1.0 if _bow_t > 0.0 else 0.0)  # its clip bows once, in BOW_TIME
		_tick_breath(delta, _bow_t <= 0.0)
		return
	var standing := state == State.IDLE or state == State.NOTICE or state == State.RECOVERY \
			or (state == State.CHASE and _move_vel.length_squared() < 0.04)
	if not standing or visual.tree == null or (state == State.RECOVERY and _following):
		_standing = false
		_tick_breath(delta, false)
		return
	if _has_stance and state != State.IDLE:
		if not _standing:
			_standing = true
			visual.locomote(0.0, 1.0, 0.2)
		visual.set_speed(1.0)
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
	_update_telegraph(delta)
	_update_seen_through()
	_update_pose()
	var lean := -BOW_LEAN if _bow_t > 0.0 and not praying else 0.0
	if visual.rotation.x != lean and (state == State.IDLE or lean == 0.0) and leash_m > 0.0:
		visual.rotation.x = move_toward(visual.rotation.x, lean, delta * 1.8)


func _set_state(s: State) -> void:
	if state == State.IDLE or s == State.IDLE:
		_standing = false  # the calm idle and the combat stance start afresh
	state = s
	state_time = 0.0
	if _knelt and s == State.IDLE:
		_knelt = false
		visual.set_loco_clip(0, String(visual.clip(&"idle").clip))
	if _has_stance:
		visual.set_combat_idle(s != State.IDLE)
	_on_enter(s)


func _on_enter(s: State) -> void:
	var t := Game.tuning
	match s:
		State.IDLE, State.NOTICE:
			visual.play(&"idle", 1.0, -1.0, 0.15)
		State.RECOVERY:
			# the strike carries on into its follow-through when the clip has one, else he stands
			var left := float(visual.clip(&"attack").get("end", 0.0)) - visual.current_time()
			_following = visual.current_clip() == &"attack" and left > 0.3
			if _following:
				visual.set_speed(left / maxf(t.monster_recovery, 0.05))
			else:
				visual.play(&"idle", 1.0, -1.0, 0.15)
		State.CHASE:
			_locomote()
		State.WINDUP:
			var c := visual.clip(&"attack")
			var hold: float = c.get("windup_hold", 0.2)
			visual.play(&"attack", clampf(hold / maxf(t.monster_windup, 0.05), 0.05, 4.0), 0.0, 0.18)
			Sfx.play(windup_sound())
		State.ATTACK:
			var hold2: float = visual.clip(&"attack").get("windup_hold", 0.2)
			visual.play(&"attack", _attack_clip_speed(), hold2, 0.0)
			_prev_hand = []
			debug_sweep.resize(0)
		State.HURT:
			visual.play(&"hurt", visual.speed_to_fit(&"hurt", maxf(_stagger_time, 0.15)), -1.0, 0.09)
		State.DEAD:
			visual.play(&"death", 1.4, -1.0, 0.12)
			Sfx.play(&"monster_death")


func _hero_ref() -> Hero:
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group("hero") as Hero
	return _hero


func _hero_alive() -> bool:
	var h := _hero_ref()
	return h != null and h.state != Hero.State.DEAD


func _to_hero() -> Vector3:
	var tgt := target if _actor_alive(target) else _hero_ref()
	return CombatMath.flat(tgt.global_position - global_position) if tgt else Vector3.ZERO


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
	if _bow_t > 0.0:
		_bow_t -= delta
		facing_yaw = rotate_toward(facing_yaw, Hero.yaw_of(_bow_to), deg_to_rad(300.0) * delta)
		return
	if praying:
		return
	var h := _hero_ref()
	if docile:
		_stroll(delta, h)
		return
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
	if d2 <= nr * nr and absf(h.global_position.y - global_position.y) < NOTICE_HEIGHT:
		_set_state(State.NOTICE)
		wake_camp()


## The great bell rings. One that isn't fighting turns to it and bows; one that is stands lost for a second,
## unless its blow is already coming: what the player is reading never changes.
func hear_toll(from: Vector3) -> void:
	match state:
		State.IDLE:
			_bow_t = BOW_TIME
			_bow_to = CombatMath.flat(from - global_position)
		State.NOTICE, State.CHASE:
			if not _summoning:
				_hesitate = 1.0


## Kneels where it is and minds nobody, until one of its camp is hit (wake_camp).
func pray() -> void:
	praying = true
	if visual.has_anims() and visual.anim_player.has_animation("kneel"):
		_knelt = true
		visual.set_loco_clip(0, "kneel")
		visual.rewind_loco(0.0)


## It has seen the hero, wherever he is.
func notice() -> void:
	if state == State.IDLE:
		_set_state(State.NOTICE)


func is_bowing() -> bool:
	return _bow_t > 0.0


## A docile one walks its round, and stands and looks at a hero who comes up to it.
func _stroll(delta: float, h: Hero) -> void:
	if wander.is_empty():
		return
	var to := CombatMath.flat(wander[0] - global_position)
	if h and h.global_position.distance_to(global_position) < 2.6:
		_decel(delta)
		_face_hero(delta, 200.0)
	elif to.length() < 0.4 or state_time > 9.0:
		wander.append(wander.pop_front())
		state_time = 0.0
	else:
		facing_yaw = rotate_toward(facing_yaw, Hero.yaw_of(to), deg_to_rad(160.0) * delta)
		_move_vel = _move_vel.move_toward(to.normalized() * STROLL, delta * 4.0)
	if visual.has_anims():
		_locomote()


## One of a camp saw the hero or was hit: the rest come too.
func wake_camp() -> void:
	docile = false
	praying = false
	_bow_t = 0.0
	if camp == &"":
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m and m.camp == camp:
			m.docile = false
			m.praying = false
			m._bow_t = 0.0
		if m and m != self and m.camp == camp and m.state == State.IDLE:
			m._set_state(State.NOTICE)


## Past the leash, or with the hero dead, a camp's monster walks home, can't be hurt on the way and
## is whole again there. True while it does.
func _tick_leash(delta: float, h: Hero) -> bool:
	var back := CombatMath.flat(home - global_position)
	if not going_home:
		if h != null and h.state != Hero.State.DEAD and back.length() <= leash_m \
				and CombatMath.flat(h.global_position - home).length() < leash_m + LOSE:
			return false
		going_home = true
		_summoning = false
		_stuck_t = 0.0
	_stuck_t += delta
	if back.length() < 0.5 or _stuck_t > HOME_TIME:
		if back.length() >= 0.5 and _world:
			global_position = _world.on_floor(home + Vector3.UP)
			reset_physics_interpolation()
		going_home = false
		hp = max_hp
		threat.clear()
		_move_vel = Vector3.ZERO
		hp_changed.emit(hp, max_hp)
		_set_state(State.IDLE)
		return true
	facing_yaw = rotate_toward(facing_yaw, Hero.yaw_of(back), deg_to_rad(Game.tuning.monster_turn_speed_deg) * delta)
	_move_vel = _move_vel.move_toward(back.normalized() * move_speed(), Game.tuning.acceleration * 0.5 * delta)
	if visual.has_anims():
		_locomote()
	return true


func _tick_chase(delta: float) -> void:
	var t := Game.tuning
	var h := _hero_ref()
	if leash_m > 0.0 and _tick_leash(delta, h):
		return
	if _hesitate > 0.0:
		_hesitate -= delta
		_decel(delta)
		return
	if h == null or h.state == Hero.State.DEAD:
		_set_state(State.IDLE)
		return
	var tgt := active_target()
	if tgt == null:
		_set_state(State.IDLE)
		return
	var to := CombatMath.flat(tgt.global_position - global_position)
	var dist := to.length()
	if dist > 0.05:
		var target_yaw := Hero.yaw_of(to)
		if not is_equal_approx(facing_yaw, target_yaw):
			facing_yaw = rotate_toward(facing_yaw, target_yaw, deg_to_rad(t.monster_turn_speed_deg) * delta)
	var atk_r := attack_range()
	var want := Vector3.ZERO
	if dist > atk_r * 0.8:
		want = to / maxf(dist, 0.001) * move_speed()
	var ring := tgt if not throws_bolts() and dist < atk_r + RING_EXTRA else null
	var spread := _spacing(ring)
	if spread != Vector3.ZERO:
		want = (want + spread).limit_length(move_speed())
		if want.length() < 0.2:
			want = Vector3.ZERO # nearly settled: stand, don't shuffle
	if _move_vel != want:
		_move_vel = _move_vel.move_toward(want, t.acceleration * 0.5 * delta)
	if visual.has_anims():
		_locomote()
	if passive:
		return
	if archetype == &"summoner" and not _shade_pool.is_empty():
		if _summoning:
			_decel(delta)
			_face_hero(delta, t.monster_turn_speed_deg)
			_summon_cast_t -= delta
			if _summon_cast_t <= 0.0:
				_summoning = false
				_complete_summon()
				_summon_cd = summon_interval
			return
		if _summon_cd <= 0.0 and _shades_summoned < max_shades_total and alive_shade_count() < max_shades_alive:
			_summoning = true
			_summon_cast_t = summon_cast_time
			_move_vel = Vector3.ZERO
			if visual.has_anims():
				var rite: StringName = &"summon_rite" if visual.has_clip(&"summon_rite") else &"attack"
				visual.play(rite, 1.0, 0.0, 0.08)
			Fx.ring(global_position, 1.35, Fx.COLOR_VIOLET, 0.45)
			Sfx.play(windup_sound(), global_position)
			return
	if dist <= atk_r and _attack_cd <= 0.0 and _pack_tokens_allow_attack():
		_set_state(State.WINDUP)


## The velocity that keeps monsters from stacking: apart from any monster closer than SPACING_GAP,
## and, with `ring`, sideways around that target until each has its own arc of the circle.
func _spacing(ring: Node3D) -> Vector3:
	var speed := move_speed()
	if speed <= 0.0:
		return Vector3.ZERO
	var push := Vector3.ZERO
	var mates: Array[Vector3] = [] # the others on the ring, as seen from the target
	var ids: Array[int] = []
	var ring_reach := attack_range() + RING_EXTRA
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m == null or m == self or m.state == State.DEAD:
			continue
		var away := CombatMath.flat(global_position - m.global_position)
		var d := away.length()
		var room := hit_radius() + m.hit_radius() + SPACING_GAP
		if d < room:
			var out := away / d if d > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, fposmod(float(get_instance_id()) * 0.618, TAU))
			push += out * (1.0 - d / room) * speed * 2.0
		if ring:
			var from := CombatMath.flat(m.global_position - ring.global_position)
			if from.length() < ring_reach:
				mates.append(from)
				ids.append(m.get_instance_id())
	if ring and not mates.is_empty():
		var mine := CombatMath.flat(global_position - ring.global_position)
		if mine.length() > 0.05:
			var slot := minf(TAU / float(mates.size() + 1), PI * 0.6)
			var turn := 0.0
			for k in mates.size():
				var diff := mates[k].signed_angle_to(mine, Vector3.UP)
				if absf(diff) < slot:
					var side := signf(diff) if absf(diff) > 0.01 else (1.0 if get_instance_id() > ids[k] else -1.0)
					turn += side * (1.0 - absf(diff) / slot)
			push += Vector3.UP.cross(mine).normalized() * clampf(turn, -1.0, 1.0) * speed
	return push


## The Roar turns an enemy to its caster, but never a swing already on its way: a wind-up keeps the
## telegraph the hero is watching (it tracks the hero itself), and an attack has locked its direction.
func face_actor(actor: Node3D) -> void:
	if state == State.WINDUP or state == State.ATTACK or state == State.DEAD:
		return
	_face_to = actor
	_face_left = FACE_TIME


func _tick_face_actor(delta: float) -> void:
	if _face_left <= 0.0:
		return
	_face_left -= delta
	if state == State.WINDUP or state == State.ATTACK or state == State.DEAD or not is_instance_valid(_face_to):
		_face_left = 0.0
		return
	var to := CombatMath.flat(_face_to.global_position - global_position)
	if to.length() > 0.05:
		facing_yaw = rotate_toward(facing_yaw, Hero.yaw_of(to), deg_to_rad(FACE_DEG) * delta)


func _tick_windup(delta: float) -> void:
	var t := Game.tuning
	_decel(delta)
	# the swipe reaches furthest off to one side (measured reach_angle_deg): turn so
	# that sweet spot, not the nose, points at the hero
	_face_hero(delta, t.monster_windup_turn_deg, -float(visual.clip(&"attack").get("reach_angle_deg", 0.0)))
	if state_time >= t.monster_windup:
		_attack_dir = forward()  # direction locks here
		_lunge_left = 0.0 if throws_bolts() else t.monster_lunge_time
		_hit_done = false
		_set_state(State.ATTACK)


func _tick_attack(delta: float) -> Vector3:
	var t := Game.tuning
	_move_vel = Vector3.ZERO
	if throws_bolts():
		if not _hit_done and state_time >= t.monster_attack_active_start:
			_throw_bolt()
		if state_time >= t.monster_attack_duration:
			_set_state(State.RECOVERY)
		return Vector3.ZERO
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
		Sfx.play(&"crab_snap" if archetype == &"crab" else &"monster_swipe", global_position)
	if state_time >= t.monster_attack_duration:
		_set_state(State.RECOVERY)
	return lunge


## Throws a bolt down the lane his warning shows (blockable; the Casters of rooms 3 to 5 burn with theirs).
func _throw_bolt() -> void:
	_hit_done = true
	_tele_flash = 1.0
	var tgt := active_target()
	if tgt == null:
		return
	Fx.bolts.throw(self, tgt, _attack_dir, Color(1.0, 0.42, 0.18) if applies_burn else Fx.COLOR_VIOLET)
	Sfx.play(&"bolt_throw", global_position)


## His bolt (CultBolts) reached `tgt`.
func bolt_lands(tgt: Node3D, contact: Vector3, on_shield: bool) -> StringName:
	return _deliver_target_hit(tgt, contact, on_shield)


func windup_sound() -> StringName:
	return WINDUP_SOUNDS.get(archetype, &"monster_windup")


## How far (m) the lunge may still go this tick before the monster would push into a standing
## target's body capsule (mirrors Hero._lunge_room; ignores a dead, dashing or non-solid hero).
func _lunge_room(want: float) -> float:
	var tgt := target if _actor_alive(target) else _hero_ref()
	if tgt == null:
		return want
	if tgt is Hero:
		var h := tgt as Hero
		if h.state == Hero.State.DEAD or h.passes_through() or not h.solid_body:
			return want
	var tgt_r := Hero.RADIUS if tgt is Hero else (float(tgt.call("hit_radius")) if tgt.has_method("hit_radius") else 0.3)
	var stop := tgt_r + RADIUS + 0.02
	var d := CombatMath.flat(tgt.global_position - global_position)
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
	var tgt := target if _actor_alive(target) else _hero_ref()
	if active and not _hit_done and not _prev_hand.is_empty() and tgt:
		var contact: Variant = null
		var on_shield := false
		var sh: Array = tgt.shield_disc() if tgt.has_method("shield_disc") else []
		if not sh.is_empty():
			contact = Hitbox.sweep_disc(_prev_hand[0], _prev_hand[1], seg[0], seg[1], seg[2], sh[0], sh[1], sh[2])
			on_shield = contact != null
		if contact == null:
			var cap: Array = tgt.hurt_capsule()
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
			_deliver_target_hit(tgt, contact, on_shield)
	_prev_hand = seg


## Placeholder model only (no hand bones): plain reach/arc check.
func _fallback_hit() -> void:
	var tgt := target if _actor_alive(target) else _hero_ref()
	var r := Hero.RADIUS if tgt is Hero else 0.3
	if tgt and CombatMath.in_arc(global_position, _attack_dir, tgt.global_position, r, 1.35, 110.0):
		var sh: Array = tgt.shield_disc() if tgt.has_method("shield_disc") else []
		var to_me := CombatMath.flat(global_position - tgt.global_position).normalized()
		var on_shield := not sh.is_empty() and CombatMath.flat(sh[1]).normalized().dot(to_me) > 0.5
		_deliver_target_hit(tgt, tgt.global_position + Vector3(0, CHEST_HEIGHT, 0), on_shield)


func _try_hit_hero(contact: Vector3, on_shield := false) -> void:
	_deliver_target_hit(_hero_ref(), contact, on_shield)


func _deliver_target_hit(tgt: Node3D, contact: Vector3, on_shield := false) -> StringName:
	var t := Game.tuning
	if tgt == null or not is_instance_valid(tgt):
		return &""
	_hit_done = true
	var hit := HitInfo.new()
	hit.attacker = self
	hit.source_pos = global_position
	hit.kind = &"monster"
	hit.raw_damage = attack_damage()
	hit.is_crit = randf() < crit_rate
	hit.crit_multiplier = crit_damage
	hit.knock_dir = CombatMath.flat(tgt.global_position - global_position).normalized()
	if hit.knock_dir == Vector3.ZERO:
		hit.knock_dir = _attack_dir
	hit.knockback = t.monster_knockback
	hit.stagger = t.hero_hurt_duration
	hit.hitstop = t.monster_hitstop if tgt is Hero else 0.0
	hit.shake = t.monster_shake if tgt is Hero else 0.0
	hit.contact = contact
	hit.on_shield = on_shield
	hit.applies_burn = applies_burn
	hit.burn_duration = burn_duration
	hit.burn_dps_frac = burn_dps_frac
	var result: StringName = tgt.call("receive_hit", hit)
	if result == &"evaded":
		# a dash through the swipe does not use it up; a bolt is one shot, hit or miss
		if not throws_bolts():
			_hit_done = false
	else:
		last_hit_dealt = hit.snapshot()
	attack_landed.emit(result)
	if result == &"blocked" and not throws_bolts():  # the shield throws back the hand, not a caster 5 m away
		_lunge_left = 0.0
		_knock = -_attack_dir * 2.0
	return result


# ================================================================ damage
func take_hit(hit: HitInfo) -> void:
	if not can_be_hit():
		return
	hit.resolve(effective_defense())
	last_hit_taken = hit.snapshot()
	if hit.attacker != null and is_instance_valid(hit.attacker):
		var tmult := 1.5 if (hit.is_finisher or hit.is_skill()) else 1.0
		add_threat(hit.attacker, hit.raw_damage * tmult)
	hp = maxf(hp - hit.damage, 0.0)
	hp_changed.emit(hp, max_hp)
	damaged.emit(hit)
	visual.light_edge()
	_knock = hit.knock_dir * hit.knockback
	_lean_from(hit)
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
	# stagger unless recently staggered (no stun-lock); finishers always stagger (D58 elites: skills/finishers only)
	var skill_or_fin := hit.is_finisher or hit.is_skill()
	if hit.stagger > 0.0 and (not is_elite or skill_or_fin) and (_stagger_immune <= 0.0 or hit.is_finisher or hit.kind in [&"counter", &"spin"]):
		_summoning = false
		_stagger_time = hit.stagger
		_set_state(State.HURT)
	elif state == State.IDLE:
		_set_state(State.NOTICE)
	wake_camp()


func _tick_mark(delta: float) -> void:
	mark_left = maxf(mark_left - delta, 0.0)
	if _mark_sign == null:
		if mark_left <= 0.0:
			return
		_mark_sign = MarkSign.new()
		add_child(_mark_sign)
	_mark_sign.tick(mark_left, _mark_height(), delta)


func _mark_height() -> float:
	return 1.62 * scale.y


## Every blow shows on the body, also one that doesn't stagger. Not during the strike itself: the
## hand's path is what hits.
func _lean_from(hit: HitInfo) -> void:
	if state == State.ATTACK and hp > 0.0:
		return
	if hp <= 0.0:
		visual.hit_lean(hit.knock_dir, LEAN_LAST, 0.3)  # the death clip itself falls back
		return
	var deg := LEAN_HEAVY if hit.is_finisher or hit.is_skill() else LEAN_LIGHT
	deg -= LEAN_BOW * forward().dot(CombatMath.flat(hit.knock_dir).normalized())
	if state == State.WINDUP:
		# straight again before the strike starts, so the hand goes where it was measured
		var left := Game.tuning.monster_windup - state_time
		if left > 0.12:
			visual.hit_lean(hit.knock_dir, deg * 0.5, minf(0.55, left - 0.02))
		return
	visual.hit_lean(hit.knock_dir, deg)


func _die() -> void:
	mark_left = 0.0
	_tick_mark(0.0)
	_summoning = false
	collision.set_deferred("disabled", true)
	threat.clear()
	taunt_target = null
	taunt_time = 0.0
	_dissolve = 0.0
	_set_state(State.DEAD)
	died.emit()
	Game.on_monster_killed(self)


## His row under "kinds" in data/monsters.json.
func reward_kind() -> StringName:
	if _is_pooled_shade:
		return &"shade"
	return &"elite" if is_elite else archetype


func _exit_tree() -> void:
	if not _shade_pool.is_empty():
		free_shade_pool()


## Pre-allocates a reusable pool of `max_shades_alive` Bound Shades (zero combat instantiations).
func configure_summoner(parent: Node, shade_cfg: Dictionary, arena_preset := true,
		alive_cap := 2, total_cap := 4, interval := 8.0, batch := 2,
		first_delay := 1.5, cast_time := 1.0, hp_mult := 1.0, damage_mult := 1.0) -> void:
	free_shade_pool()
	max_shades_alive = maxi(alive_cap, 1)
	max_shades_total = maxi(total_cap, 1)
	summon_interval = maxf(interval, 0.2)
	summon_batch = maxi(batch, 1)
	summon_first_delay = maxf(first_delay, 0.0)
	summon_cast_time = maxf(cast_time, 0.05)
	_shades_summoned = 0
	_summon_cd = summon_first_delay
	_summoning = false
	_summon_cast_t = 0.0
	var scene := load("res://scenes/monster.tscn") as PackedScene
	if scene == null or parent == null:
		return
	var hp_val := float(shade_cfg.get("poc_hp", 60.0)) if arena_preset else float(shade_cfg.get("l4_hp", 40.0))
	var dmin := float(shade_cfg.get("poc_dmg_min", 7.0)) if arena_preset else float(shade_cfg.get("l4_dmg_min", 5.0))
	var dmax := float(shade_cfg.get("poc_dmg_max", 10.0)) if arena_preset else float(shade_cfg.get("l4_dmg_max", 7.0))
	var sc := float(shade_cfg.get("scale", 0.88))
	var spd := float(shade_cfg.get("move_speed", 2.45))
	for _i in max_shades_alive:
		var s := scene.instantiate() as Monster
		var vis := s.get_node("Visual") as CharacterVisual
		vis.config_section = String(shade_cfg.get("config_section", "monster"))
		s.archetype = &"shade"
		s.is_elite = false
		s.pack_attack_tokens = pack_attack_tokens
		s.camp = camp
		s.respawn_enabled = false
		s.applies_burn = false
		s._is_pooled_shade = true
		s._shade_owner = self
		s.set_meta("kind_label", String(shade_cfg.get("label", "Bound Shade")))
		(s.get_node("CollisionShape3D") as CollisionShape3D).disabled = true  # it waits unseen and untouched
		parent.add_child(s)
		s.max_hp = hp_val * hp_mult
		s.hp = s.max_hp
		s.attack_damage_override = (dmin + dmax) * 0.5 * damage_mult
		s.move_speed_override = spd
		s.visual.scale = Vector3.ONE * sc
		s._set_pooled_dormant(true)
		_shade_pool.append(s)


func free_shade_pool() -> void:
	for s in _shade_pool:
		if is_instance_valid(s):
			s.remove_from_group("enemy")
			s.queue_free()
	_shade_pool.clear()


func pooled_shade_count() -> int:
	return _shade_pool.size()


func alive_shade_count() -> int:
	var n := 0
	for s in _shade_pool:
		if is_instance_valid(s) and s.is_in_group("enemy") and s.state != State.DEAD:
			n += 1
	return n


func active_shades() -> Array[Monster]:
	var out: Array[Monster] = []
	for s in _shade_pool:
		if is_instance_valid(s) and s.is_in_group("enemy") and s.state != State.DEAD:
			out.append(s)
	return out


func shades_summoned_total() -> int:
	return _shades_summoned


func _complete_summon() -> void:
	var room := mini(max_shades_alive - alive_shade_count(), max_shades_total - _shades_summoned)
	var want := mini(summon_batch, room)
	if want <= 0:
		return
	var spawned: Array[Monster] = []
	var right := forward().cross(Vector3.UP).normalized()
	if right.length_squared() < 0.01:
		right = Vector3.RIGHT
	for s in _shade_pool:
		if spawned.size() >= want:
			break
		if not is_instance_valid(s):
			continue
		if s.is_in_group("enemy") and s.state != State.DEAD:
			continue
		var side := -1.0 if (spawned.size() % 2) == 0 else 1.0
		var spot := global_position + right * (side * 1.15) + forward() * 0.55
		if _arena and _arena.has_method("clamp_to_floor"):
			spot = _arena.clamp_to_floor(spot, RADIUS + 0.1)
		spot.y = _world.floor_y(spot) if _world else 0.0
		s._activate_from_pool(spot, facing_yaw)
		_shades_summoned += 1
		spawned.append(s)
	if not spawned.is_empty():
		shades_summoned.emit(spawned)


func _set_pooled_dormant(dormant: bool) -> void:
	if dormant:
		remove_from_group("enemy")
		visible = false
		process_mode = Node.PROCESS_MODE_DISABLED
		if collision:
			collision.set_deferred("disabled", true)
		state = State.DEAD
		threat.clear()
		taunt_target = null
		taunt_time = 0.0


## A camp's monster while the hero is far: not drawn, not ticking, not an enemy.
func go_dormant() -> void:
	going_home = false
	_set_pooled_dormant(true)


## Back at its place, whole and calm.
func wake_at_home() -> void:
	_activate_from_pool(home, deg_to_rad(spawn_yaw_deg), false)
	going_home = false
	_set_state(State.IDLE)
	_start_standing(0.0)


## Asleep, but drawn at `at` with everything a fight shows of it, until shown() (Camps.show_kinds).
func show_once(at: Vector3) -> void:
	global_position = at
	reset_physics_interpolation()
	visible = true
	telegraph.visible = true
	visual.show_through_hero(true)
	if _hand_glow:
		_hand_glow.visible = true


func shown() -> void:
	visible = false
	telegraph.visible = false
	visual.show_through_hero(false)
	if _hand_glow:
		_hand_glow.visible = false
	global_position = home


## Its summoned shades go with it.
func free_shades() -> void:
	for s in _shade_pool:
		if is_instance_valid(s):
			s._set_pooled_dormant(true)
	_shades_summoned = 0


func _activate_from_pool(spot: Vector3, yaw: float, shown := true) -> void:
	if not is_in_group("enemy"):
		add_to_group("enemy")
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	if collision:
		collision.set_deferred("disabled", false)
	hp = max_hp
	threat.clear()  # spawns with 0 hero threat so Guardian's Roar is tested (design §5)
	taunt_target = null
	taunt_time = 0.0
	_knock = Vector3.ZERO
	_move_vel = Vector3.ZERO
	_dissolve = 0.0
	_attack_cd = 0.45
	_stagger_immune = 0.0
	_spawn_immune = 0.15
	stunned = 0.0
	visual.set_dissolve(0.0)
	visual.set_flash(0.0)
	blob.opacity = 1.0
	global_position = spot
	facing_yaw = yaw
	rotation.y = yaw
	reset_physics_interpolation()
	_set_state(State.CHASE)
	visual.cancel_blend()
	if shown:
		Fx.spawn_puff(spot)
	hp_changed.emit(hp, max_hp)


func _tick_dead(_delta: float) -> void:
	var t := Game.tuning
	var start := 0.45
	if _dissolve < 1.0 and state_time > start:
		_dissolve = minf((state_time - start) / 0.9, 1.0)
		visual.set_dissolve(_dissolve)
		blob.opacity = 1.0 - _dissolve
		if _dissolve >= 1.0:
			visible = false  # a dissolved body still costs its draws
	if _is_pooled_shade and _dissolve >= 1.0:
		_set_pooled_dormant(true)
		return
	if respawn_enabled and state_time >= t.monster_respawn_delay:
		respawn()


## Full reset at a spawn point away from the hero, with brief spawn immunity.
func respawn() -> void:
	var t := Game.tuning
	visible = true
	hp = max_hp
	threat.clear()
	taunt_target = null
	taunt_time = 0.0
	_knock = Vector3.ZERO
	_move_vel = Vector3.ZERO
	_dissolve = 0.0
	_attack_cd = t.monster_attack_cooldown
	_stagger_immune = 0.0
	visual.set_dissolve(0.0)
	visual.set_flash(0.0)
	blob.opacity = 1.0
	var hero := _hero_ref()
	var h := t.arena_half_extent - 1.0
	var spot := Vector3(-h, 0, -h)
	if camp != &"":
		spot = home
	elif hero:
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
## lunge (reach and angles), grown by the hand's and the hero's radii; for a bolt, its lane.
## Monsters alike share one material and one mesh; the scene's own is only the start of each.
static var _warnings := {}  # shape -> [material, mesh]


func _apply_telegraph_shape() -> void:
	var sh := swipe_shape()
	var reach := swipe_reach_with_lunge()
	var pad := rad_to_deg(atan2(0.38, maxf(sh.lunge_reach, 0.3)))  # hand + body radius at the rim
	var arc := minf(sh.lunge_arc_max - sh.lunge_arc_min + pad * 2.0, 300.0)
	telegraph.rotation.y = 0.0 if throws_bolts() else deg_to_rad((sh.lunge_arc_max + sh.lunge_arc_min) * 0.5)
	var key: Array = [&"lane"] if throws_bolts() else [reach, arc]
	if not _warnings.has(key):
		var mat := telegraph.material_override.duplicate() as ShaderMaterial
		var half := (CultBolts.RANGE if throws_bolts() else reach) + 0.25
		var wide := half
		var back := half
		mat.set_shader_parameter("half_size", half)
		if throws_bolts():
			var width := 2.0 * (CultBolts.RADIUS + float(AssetConfig.get_value("hero", "hurt_radius", Hero.RADIUS)))
			mat.set_shader_parameter("shape_mode", 2)
			mat.set_shader_parameter("box_length", CultBolts.RANGE)
			mat.set_shader_parameter("box_width", width)
			wide = width * 0.5 + 0.05
			back = 0.05
		else:
			mat.set_shader_parameter("reach", reach)
			mat.set_shader_parameter("arc_deg", arc)
		_warnings[key] = [mat, _warning_mesh(half, wide, back)]
	telegraph.material_override = _warnings[key][0]
	telegraph.mesh = _warnings[key][1]


## The part of the warning's square (`half` m to each side of him) that is drawn: `wide` to each side, `back` behind him.
static func _warning_mesh(half: float, wide: float, back: float) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array([Vector3(-wide, 0, -half), Vector3(wide, 0, -half), Vector3(wide, 0, back), Vector3(-wide, 0, back)])
	var uvs := PackedVector2Array()
	for p in points:
		uvs.append(Vector2(p.x, p.z) / (half * 2.0) + Vector2(0.5, 0.5))
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = uvs
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


var _stuck_t := 0.0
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
	var show := state == State.WINDUP or (state == State.ATTACK and (state_time < 0.12 or (_hand_active() and not throws_bolts())))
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


static var _seen_through: Monster  # who shows through the hero now


## Over the shoulder, an enemy winding up behind the hero shows his edge through him, in his warning's colour (D197).
## One at a time, for the triangle budget: the first to wind up is the first to strike.
func _update_seen_through() -> void:
	var on := telegraph.visible and _prewarm_frames == 0 and (_seen_through == self or not is_instance_valid(_seen_through)) and _behind_hero()
	if on:
		_seen_through = self
	elif _seen_through == self:
		_seen_through = null
	var c: Variant = (telegraph.material_override as ShaderMaterial).get_shader_parameter("edge_color") if on else null
	visual.show_through_hero(on, Color(c, 1.0) if c is Color else Color(0.85, 0.35, 1.0))


## Further from the camera than the hero, and at least a tenth of him hidden by the hero on the screen: the outline
## draws him twice more, so not for every enemy in the hero's direction.
func _behind_hero() -> bool:
	var rig := get_tree().get_first_node_in_group("camera_rig")
	var h := _hero_ref()
	if rig == null or h == null or not rig.is_ots():
		return false
	var cam: Camera3D = rig.camera
	var ahead := -cam.global_basis.z
	var near := (h.global_position - cam.global_position).dot(ahead)
	if near < 0.1 or (global_position - cam.global_position).dot(ahead) <= near:
		return false
	var me := _on_screen(cam, global_position, hit_radius(), (hurt_capsule()[1] as Vector3).y - global_position.y)
	return me.intersection(_on_screen(cam, h.global_position, Hero.RADIUS, 1.2)).get_area() > me.get_area() * 0.1


## The upright box round someone standing at `at`, on the screen.
static func _on_screen(cam: Camera3D, at: Vector3, r: float, tall: float) -> Rect2:
	var feet := cam.unproject_position(at)
	var top := cam.unproject_position(at + Vector3.UP * tall)
	var wide := cam.unproject_position(at + cam.global_basis.x * r).x - feet.x
	return Rect2(feet.x - wide, top.y, wide * 2.0, feet.y - top.y)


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


## The crowd pushes him sideways and back while he watches the hero: his hips and legs turn toward
## the way he goes, and past a quarter turn he steps backward.
func _tick_travel_twist(delta: float) -> void:
	var twist := 0.0
	if state == State.CHASE and _move_vel.length_squared() >= 0.04:
		var way := angle_difference(facing_yaw, Hero.yaw_of(_move_vel))
		if visual.can_walk_backward():
			_backward = absf(way) > deg_to_rad(80.0 if _backward else 115.0)
			visual.set_walk_backward(_backward)
			twist = angle_difference(PI, way) if _backward else way
		else:
			twist = clampf(way, -1.4, 1.4)
	elif _backward:
		_backward = false
		visual.set_walk_backward(false)
	if twist == 0.0 and visual.travel_twist == 0.0:
		return
	visual.travel_twist = move_toward(visual.travel_twist, twist, deg_to_rad(480.0) * delta)
	visual.turns_hips = absf(visual.travel_twist) > 0.001
	if visual.turns_hips and not visual.is_physics_processing():
		visual.set_physics_process(true)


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
