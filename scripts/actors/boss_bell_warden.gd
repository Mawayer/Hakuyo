class_name BossBellWarden
extends Monster
## Boss 1: The Bell Warden (Tide Cave, arena test preset first).
##
## All stats, thresholds and 5 move definitions live in config/boss_bell_warden.cfg
## (reloaded on F6). Extends Monster so all hero combat, F3 stats, HUD and hitbox debug
## work with it directly.
##
## Moves:
##   1. claw_sweep        — Violet, blockable frontal sector
##   2. twin_reap         — Violet, 2-hit blockable sector (<= 75% HP; Astra's Twin Toll Reap clip)
##   3. sea_gate_lunge    — Violet, blockable corridor charge (> 3.5 m; Astra's Sea-Gate Lunge clip)
##   4. crimson_bell_slam — RED ring, pure hit damage (no Burn); blockable since D113, but the
##                          post-hit invulnerability does not evade it
##   5. echoing_toll      — Violet, blockable 2-wave ring (Phase 2 only; Astra's Echoing Toll clip)
##
## Phase 2 triggers at 45% HP (capped so burst cannot skip it): 2.0 s invulnerability,
## harmless knockback wave (0 damage), weapon awakening (+15% flat damage + kintsugi trails
## on Guardian / Duelist; Wanderer skips the weapon buff), faster walk, 8.0 s Red Slam CD,
## and Echoing Toll unlocked with >= 2.5 s separation from Crimson Bell Slam.

signal phase_changed(phase: int)
signal weapon_awakening_triggered(hero: Hero)
signal move_started(move_id: StringName)
signal knelt  ## at 0 HP, when `kneels`: he waits to be told
signal move_hit_window(move_id: StringName, wave: int)

const BOSS_CFG_PATH := "res://config/boss_bell_warden.cfg"
const MOVE_IDS: Array[StringName] = [
	&"claw_sweep", &"twin_reap", &"sea_gate_lunge", &"crimson_bell_slam", &"echoing_toll"
]

## Moves whose clip is one full animation (wind-up, strike and recovery, timed 1:1 with
## config/boss_bell_warden.cfg): it keeps running through the whole move and is not cut to idle in RECOVERY.
const FULL_CLIP_MOVES: Array[StringName] = [&"claw_sweep", &"twin_reap", &"sea_gate_lunge", &"crimson_bell_slam", &"echoing_toll"]
## When his feet land in the walk (0-1 through the stride): left, right (config/clip_bakes, clip_tread).
const FOOTFALLS := {0.25: "LeftToeBase", 0.75: "RightToeBase"}
const KNEEL_LEAN := -0.42
const KNEEL_DROP := -0.42
const DUST := Color(0.86, 0.74, 0.62, 0.5)

const VIOLET_FILL := Color(0.62, 0.22, 0.95, 0.42)
const VIOLET_EDGE := Color(0.85, 0.35, 1.0, 0.92)
const VIOLET_FLASH := Color(1.0, 0.85, 1.0, 0.88)
const RED_FILL := Color(0.95, 0.12, 0.18, 0.46)
const RED_EDGE := Color(1.0, 0.28, 0.25, 0.98)
const RED_FLASH := Color(1.0, 0.92, 0.88, 0.92)

## True = 2,700 HP arena test preset (locked decision); false = the story's 2,900 HP at L4 (D192).
var arena_preset := true
## Optional explicit HP override (e.g. --boss-hp=2900); <= 0 uses preset from config.
var hp_override := -1.0
## The story's first fight: at 0 HP he goes down on one knee and waits for let_go() instead of dying.
var kneels := false
var kneeling := false
var damage_mult := 1.0  ## the difficulty's
var hp_mult := 1.0  ## and for his HP
## His phase 2 wakes the hero's weapon. Only on the first clear: later he carries a better one already (D224).
var wakes_weapon := true
var returns := true  ## stands up again after he falls (the arena's), or is gone (the story's)

var cfg := {"boss": {}, "moves": {}}
var phase := 1
var current_move := &""
var in_transition := false
var last_hit_applied_burn := false

var _transition_t := 0.0
var _transition_invuln := 0.0
var _awakening_done := false
var _move_cds := {}
var _ring_gap_t := 0.0

var _move_windup := 0.8
var _move_active := 0.22
var _move_recovery := 0.9
var _move_duration := 0.22
var _lunge_dist := 0.0
var _lunge_dur := 0.16
var _lunge_start := Vector3.ZERO
var _dir_locked := false
var _sub_stage := 0
var _wave_evaded_emitted := false
var _attack_fx_done := false

## Independent delayed Wave 2 for Move 5 (Echoing Toll from the West Bell frame).
var _echo_pending := false
var _echo_t := 0.0
var _echo_delay := 1.30
var _echo_active := 0.16
var _echo_radius := 2.2
var _echo_pos := Vector3(-4.8, 0.0, 1.0)
var _echo_hit_done := false
var _echo_fx_done := false
var _echo_flash := 0.0
var _echo_evaded_emitted := false

var waits := false  ## at his rope, not minding anyone, until the fight begins
var _slow_mult := 1.0
var _slow_t := 0.0

@onready var echo_telegraph: MeshInstance3D = $EchoTelegraph


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	clears_dungeon = &"tide_cave"
	set_meta("kind_label", "The Bell Warden")
	_breath_t = fposmod(float(get_instance_id()) * 0.618, BREATH_PERIOD * 2.0)
	_arena = get_tree().get_first_node_in_group("arena")
	load_boss_config()
	facing_yaw = deg_to_rad(spawn_yaw_deg)
	rotation.y = facing_yaw
	max_hp = _configured_max_hp()
	hp = max_hp
	Game.tuning_reloaded.connect(load_boss_config)
	telegraph.visible = false
	echo_telegraph.top_level = true
	echo_telegraph.visible = false
	_prewarm_frames = 3
	_start_standing(0.0)


func load_boss_config() -> void:
	var cf := ConfigFile.new()
	var err := cf.load(BOSS_CFG_PATH)
	if err != OK:
		push_error("[BossBellWarden] Could not load %s (error %d)" % [BOSS_CFG_PATH, err])
		return
	var b := {}
	for k in cf.get_section_keys("boss"):
		b[k] = cf.get_value("boss", k)
	var moves := {}
	for id: StringName in MOVE_IDS:
		var sec := "move_" + String(id)
		var d := {}
		if cf.has_section(sec):
			for k in cf.get_section_keys(sec):
				d[k] = cf.get_value(sec, k)
		moves[id] = d
	cfg = {"boss": b, "moves": moves}
	load_combat_stats()


func _configured_max_hp() -> float:
	if hp_override > 0.0:
		return hp_override * hp_mult
	var b: Dictionary = cfg.boss
	return (float(b.get("arena_test_hp", 2700.0)) if arena_preset else float(b.get("campaign_hp", 4200.0))) * hp_mult


## Full HP for his preset and difficulty.
func reset_hp() -> void:
	max_hp = _configured_max_hp()
	hp = max_hp
	hp_changed.emit(hp, max_hp)


func load_combat_stats() -> void:
	var b: Dictionary = cfg.get("boss", {})
	defense = float(b.get("defense", 1.0))
	crit_rate = float(b.get("crit_rate", 0.03))
	crit_damage = float(b.get("crit_damage", 1.25))


func boss_display_name() -> String:
	var b: Dictionary = cfg.boss
	var base := String(b.get("display_name", "— — — WARDEN"))
	return base + String(b.get("phase2_suffix", "  ·  PHASE II")) if phase >= 2 else base


func phase2_hp_frac() -> float:
	return float(cfg.boss.get("phase2_hp_frac", 0.45))


func arena_half_extent() -> float:
	return float(cfg.boss.get("arena_half_extent", 8.0))


func west_bell_pos() -> Vector3:
	var p: Vector3 = cfg.boss.get("west_bell_pos", Vector3(-4.8, 0.0, 1.0))
	if _arena and _arena.has_method("clamp_to_floor"):
		p = _arena.clamp_to_floor(p, 0.4)
	p.y = 0.0
	return p


func boss_spawn_pos() -> Vector3:
	var p: Vector3 = cfg.boss.get("spawn_pos", Vector3(0.0, 0.0, 0.2))
	if _arena and _arena.has_method("clamp_to_floor"):
		p = _arena.clamp_to_floor(p, hit_radius())
	p.y = 0.0
	return p


func hero_entry_pos() -> Vector3:
	var p: Vector3 = cfg.boss.get("hero_entry_pos", Vector3(0.0, 0.0, 7.2))
	if _arena and _arena.has_method("clamp_to_floor"):
		p = _arena.clamp_to_floor(p, Hero.RADIUS)
	p.y = 0.0
	return p


## Shiori's start in the boss arena: Astra's BossShiori anchor (1.28, 5.22 in the cave frame)
## translated like the Warden and hero entry (+2.0 m in z).
func shiori_entry_pos() -> Vector3:
	var p: Vector3 = cfg.boss.get("shiori_entry_pos", Vector3(1.28, 0.0, 7.22))
	if _arena and _arena.has_method("clamp_to_floor"):
		p = _arena.clamp_to_floor(p, 0.4)
	p.y = 0.0
	return p


func hit_radius() -> float:
	return float(cfg.boss.get("radius", 0.58))


func move_speed() -> float:
	var base: float
	if move_speed_override >= 0.0:
		base = move_speed_override
	else:
		var b: Dictionary = cfg.boss
		base = float(b.get("move_speed_p2", 2.0)) if phase >= 2 else float(b.get("move_speed_p1", 1.8))
	return base * _slow_mult


## D55 boss slow resistance: slows are applied at slow_resist (0.5x = half strength).
func apply_slow(fraction: float, duration: float) -> void:
	var resist := float(cfg.boss.get("slow_resist", 0.5))
	var eff := clampf(fraction * resist, 0.0, 0.8)
	_slow_mult = minf(_slow_mult, 1.0 - eff)
	_slow_t = maxf(_slow_t, duration)


## The average of the current move, as it lands: the difficulty's share is in it.
func attack_damage() -> float:
	return (attack_damage_override if attack_damage_override >= 0.0 else _move_damage()) * damage_mult


func _move_damage() -> float:
	var m: Dictionary = cfg.moves.get(current_move, {})
	if m.is_empty():
		var m1: Dictionary = cfg.moves.get(&"claw_sweep", {})
		return (float(m1.get("damage_min", 8.0)) + float(m1.get("damage_max", 12.0))) * 0.5
	if current_move == &"twin_reap" and _sub_stage >= 2:
		return (float(m.get("hit2_damage_min", 12.0)) + float(m.get("hit2_damage_max", 15.0))) * 0.5
	return (float(m.get("damage_min", 10.0)) + float(m.get("damage_max", 10.0))) * 0.5


func reset_arena_stats() -> void:
	attack_damage_override = -1.0
	move_speed_override = -1.0
	load_boss_config()
	_set_max_hp(_configured_max_hp())
	if state != State.DEAD:
		hp = max_hp
		hp_changed.emit(hp, max_hp)


func can_be_hit() -> bool:
	return not kneeling and state != State.DEAD and _spawn_immune <= 0.0 and _transition_invuln <= 0.0


func move_cooldown(move_id: StringName) -> float:
	return float(_move_cds.get(move_id, 0.0))


func move_config(move_id: StringName) -> Dictionary:
	return cfg.moves.get(move_id, {})


## Moves eligible for the AI selector at distance `dist` right now.
func eligible_moves(dist: float) -> Array[StringName]:
	var out: Array[StringName] = []
	var hp_frac := hp / maxf(max_hp, 1.0)
	for id: StringName in MOVE_IDS:
		var m: Dictionary = cfg.moves.get(id, {})
		if m.is_empty():
			continue
		if float(_move_cds.get(id, 0.0)) > 0.0:
			continue
		if int(m.get("phase_min", 1)) > phase:
			continue
		if m.has("hp_max_frac") and hp_frac > float(m.hp_max_frac):
			continue
		if id in [&"crimson_bell_slam", &"echoing_toll"] and (_ring_gap_t > 0.0 or _echo_pending):
			continue
		if dist < float(m.get("min_range", 0.0)) or dist > float(m.get("max_range", 99.0)):
			continue
		var w := float(m.get("weight_p2", 0.0)) if phase >= 2 else float(m.get("weight_p1", 0.0))
		if w <= 0.0:
			continue
		out.append(id)
	return out


func _pick_move(dist: float) -> StringName:
	var list := eligible_moves(dist)
	if list.is_empty():
		return &""
	var total := 0.0
	for id: StringName in list:
		var m: Dictionary = cfg.moves[id]
		total += float(m.get("weight_p2", 0.0)) if phase >= 2 else float(m.get("weight_p1", 0.0))
	var r := randf() * total
	for id: StringName in list:
		var m: Dictionary = cfg.moves[id]
		r -= float(m.get("weight_p2", 0.0)) if phase >= 2 else float(m.get("weight_p1", 0.0))
		if r <= 0.0:
			return id
	return list[list.size() - 1]


## Starts a specific move cleanly (used by AI and deterministic tests).
func force_move(move_id: StringName) -> bool:
	var m: Dictionary = cfg.moves.get(move_id, {})
	if m.is_empty() or state == State.DEAD:
		return false
	current_move = move_id
	_move_windup = float(m.get("windup", 0.8))
	_move_active = float(m.get("active", 0.2))
	_move_recovery = float(m.get("recovery", 0.9))
	if bool(m.get("plant_through_echo", false)):
		# echo_delay counts from the strike; recovery counts from the echo
		_move_recovery = maxf(_move_recovery, float(m.get("echo_delay", 0.0)) + float(m.get("recovery", 0.9)) - _move_active)
	if move_id == &"twin_reap":
		_move_duration = float(m.get("hit2_delay", 0.55)) + float(m.get("hit2_active", 0.20))
	else:
		_move_duration = _move_active
	_dir_locked = false
	_sub_stage = 0
	_hit_done = false
	_attack_fx_done = false
	_wave_evaded_emitted = false
	_lunge_left = 0.0
	_tele_flash = 0.0
	_apply_move_telegraph(move_id, false)
	_set_state(State.WINDUP)
	move_started.emit(move_id)
	return true


# ================================================================ loop
func _physics_process(delta: float) -> void:
	var t := Game.tuning
	state_time += delta
	if kneeling:
		_tick_breath(delta, true)
		return
	stunned = maxf(stunned - delta, 0.0)
	_stagger_immune = maxf(_stagger_immune - delta, 0.0)
	_spawn_immune = maxf(_spawn_immune - delta, 0.0)
	_transition_invuln = maxf(_transition_invuln - delta, 0.0)
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_ring_gap_t = maxf(_ring_gap_t - delta, 0.0)
	_tick_mark(delta)
	if taunt_time > 0.0:
		taunt_time = maxf(taunt_time - delta, 0.0)
		if taunt_time <= 0.0:
			taunt_target = null
	if _slow_t > 0.0:
		_slow_t = maxf(_slow_t - delta, 0.0)
		if _slow_t <= 0.0:
			_slow_mult = 1.0
	for id: StringName in _move_cds.keys():
		var left := float(_move_cds[id]) - delta
		if left <= 0.0:
			_move_cds.erase(id)
		else:
			_move_cds[id] = left
	_tick_echo(delta)

	var lunge := Vector3.ZERO
	if in_transition:
		_tick_transition(delta)
	else:
		match state:
			State.IDLE:
				_tick_boss_idle(delta)
			State.NOTICE:
				_decel(delta)
				_face_hero(delta, float(cfg.boss.get("turn_speed_deg", 260.0)))
				if state_time + 0.0001 >= float(cfg.boss.get("notice_time", 0.45)):
					_set_state(State.CHASE)
			State.CHASE:
				_tick_chase(delta)
			State.WINDUP:
				_tick_windup(delta)
			State.ATTACK:
				lunge = _tick_attack(delta)
			State.RECOVERY:
				_decel(delta)
				if state_time + 0.0001 >= _move_recovery:
					current_move = &""
					_set_state(State.CHASE)
			State.DEAD:
				_move_vel = Vector3.ZERO
				_tick_boss_dead(delta)

	_tick_face_actor(delta)
	velocity = _move_vel + _knock + lunge
	if _knock != Vector3.ZERO:
		_knock = _knock.move_toward(Vector3.ZERO, t.knockback_friction * delta)
	if velocity != Vector3.ZERO:
		move_and_slide()
		var p := global_position
		if _arena:
			p = _arena.clamp_to_floor(p, hit_radius())
		p.y = 0.0
		global_position = p
	if not is_equal_approx(rotation.y, facing_yaw):
		rotation.y = facing_yaw
	if not in_transition:
		if state == State.RECOVERY and current_move in FULL_CLIP_MOVES:
			# no idle look while Astra's clip plays out its recovery (set_speed(0) would freeze it)
			_standing = false
			_tick_breath(delta, false)
		else:
			_tick_look(delta)
	_tick_footfalls(delta)


## He is too heavy to run: his chase is the walk, at the speed he moves. Turning on the spot he steps too.
func _locomote() -> void:
	var v := _move_vel.length()
	if v < 0.2:
		if _turn_t > 0.0:
			visual.locomote(1.0, 0.85, 0.3)
		elif not _standing:
			visual.locomote(0.0, 1.0, 0.4)
		return
	var ref := float(visual.clip(&"walk").get("ref_speed", 1.6)) * visual.gait_scale(1)
	visual.locomote(1.0, clampf(v / ref, 0.5, 2.0), 0.25)


var _stride := -1.0  # where in the stride he was last tick, -1 = not walking
var _turn_t := 0.0  # seconds he keeps stepping after his last real turn
var _yaw_was := 0.0
var steps_landed := 0  # for the checks


func _tick_look(delta: float) -> void:
	if state == State.CHASE and _turn_t > 0.0:
		_standing = false
		_tick_breath(delta, false)
		return
	super(delta)


## Each step lands: dust under the foot and a tremor that fades with the distance to the hero.
func _tick_footfalls(delta: float) -> void:
	_turn_t = 0.35 if absf(angle_difference(_yaw_was, facing_yaw)) > 0.7 * delta else maxf(_turn_t - delta, 0.0)
	_yaw_was = facing_yaw
	var walking := state == State.CHASE and not in_transition and (_turn_t > 0.0 or _move_vel.length_squared() > 0.04)
	visual.turns_hips = walking  # keeps the stride's phase counted
	if not walking:
		_stride = -1.0
		return
	var now: float = visual._gait_phase
	for at: float in FOOTFALLS:
		if _stride >= 0.0 and fposmod(at - _stride, 1.0) <= fposmod(now - _stride, 1.0) and now != _stride:
			var b := visual.skeleton.find_bone(FOOTFALLS[at])
			steps_landed += 1
			Fx.ring((visual.skeleton.global_transform * visual.skeleton.get_bone_global_pose(b)).origin, 1.1, DUST, 0.35)
			var h := _hero_ref()
			if h != null:
				Fx.shake(0.12 * clampf(1.0 - (h.global_position - global_position).length() / 7.0, 0.0, 1.0))
	_stride = now


func _process(delta: float) -> void:
	_update_telegraph(delta)
	_update_echo_telegraph(delta)
	_update_echo_view(delta)
	_update_seen_through()
	_update_pose()


func _on_enter(s: State) -> void:
	match s:
		State.IDLE, State.NOTICE:
			visual.play(&"idle", 1.0, -1.0, 0.15)
		State.RECOVERY:
			# Twin Toll Reap, Sea-Gate Lunge and Echoing Toll carry their own recovery pose
			# (assets.cfg "end" is the clip's last frame, which is the idle pose): let the clip run out.
			if not current_move in FULL_CLIP_MOVES:
				visual.play(&"idle", 1.0, -1.0, 0.15)
		State.CHASE:
			_locomote()
		State.WINDUP:
			var m: Dictionary = cfg.moves.get(current_move, {})
			var clip_id := StringName(String(m.get("clip", "claw_sweep")))
			var c := visual.clip(clip_id)
			var imp := float(c.get("impact", _move_windup))
			var rate := clampf(imp / maxf(_move_windup, 0.05), 0.35, 3.0)
			visual.play(clip_id, rate, 0.0, 0.08)
			Sfx.play(&"boss_windup", global_position, 0.0, 0.02, maxf(WINDUP_PEAK - _move_windup, 0.0))
		State.ATTACK:
			var m: Dictionary = cfg.moves.get(current_move, {})
			var clip_id := StringName(String(m.get("strike_clip", m.get("clip", "claw_sweep"))))
			if current_move in FULL_CLIP_MOVES:
				# the clip was started in WINDUP at impact/windup and reaches its impact frame right
				# now: keep it running at its own speed (no re-seek)
				visual.play(clip_id, 1.0, -1.0, 0.0, false)
			else:
				var c := visual.clip(clip_id)
				visual.play(clip_id, 1.0, float(c.get("impact", 0.6)), 0.04)
		State.DEAD:
			current_move = &""
			_echo_pending = false
			telegraph.visible = false
			echo_telegraph.visible = false
			visual.play(&"death", 1.0, -1.0, 0.06)
			Sfx.play(&"monster_death")


# ================================================================ AI
func _tick_boss_idle(delta: float) -> void:
	if waits:
		return
	if _move_vel != Vector3.ZERO:
		_decel(delta)
	var h := _hero_ref()
	if h == null or h.state == Hero.State.DEAD:
		return
	var dx := h.global_position.x - global_position.x
	var dz := h.global_position.z - global_position.z
	var d2 := dx * dx + dz * dz
	if d2 > 0.0025:
		facing_yaw = rotate_toward(facing_yaw, atan2(-dx, -dz), deg_to_rad(200.0) * delta)
	var nr := float(cfg.boss.get("notice_range", 10.0))
	if d2 <= nr * nr:
		_set_state(State.NOTICE)


## Locked §7 Q1: Boss 1 stays on the hero (unless taunted).
func active_target() -> Node3D:
	if taunt_time > 0.0 and _actor_alive(taunt_target):
		target = taunt_target
		return target
	target = _hero_ref()
	return target


## Active floor hazard rings ([center, radius]) for Shiori's telegraph avoidance.
func active_hazard_rings() -> Array:
	var rings := []
	if not in_transition and state in [State.WINDUP, State.ATTACK]:
		if current_move == &"crimson_bell_slam":
			rings.append([global_position, float(cfg.moves.get(&"crimson_bell_slam", {}).get("radius", 3.5))])
		elif current_move == &"echoing_toll":
			rings.append([global_position, float(cfg.moves.get(&"echoing_toll", {}).get("radius", 2.8))])
	if _echo_pending:
		rings.append([_echo_pos, _echo_radius])
	return rings


const HEIGHT := 2.4  # m, to the tips of his horns
const WINDUP_PEAK := 1.3  # s into "boss_windup" that it is loudest: played so that this falls on the blow
var _echo_view := 0.0  # how far the view has opened toward the west bell, 0 to 1


## [centre, radius] of the ground the isometric view keeps on the screen: as far as his widest blow reaches, all the
## time, so the view doesn't jump when he starts one; and the west bell's echo, reached for while he winds up to toll.
func warning_circles() -> Array:
	var here := get_global_transform_interpolated().origin
	var out := [[here, float(move_config(&"crimson_bell_slam").get("radius", 4.42))]]
	if _echo_view > 0.0:
		var k := smoothstep(0.0, 1.0, _echo_view)
		out.append([here.lerp(west_bell_pos(), k), float(move_config(&"echoing_toll").get("echo_radius", 2.2)) * k])
	return out


func _update_echo_view(delta: float) -> void:
	var tolls := _echo_pending or (current_move == &"echoing_toll" and state in [State.WINDUP, State.ATTACK])
	_echo_view = move_toward(_echo_view, 1.0 if tolls else 0.0, delta / (0.55 * float(move_config(&"echoing_toll").get("windup", 1.05))))


func _tick_chase(delta: float) -> void:
	var t := Game.tuning
	var h := _hero_ref()
	if h == null or h.state == Hero.State.DEAD:
		_set_state(State.IDLE)
		return
	var to := CombatMath.flat(h.global_position - global_position)
	var dist := to.length()
	if dist > 0.05:
		var turn := float(cfg.boss.get("turn_speed_deg", 260.0))
		facing_yaw = rotate_toward(facing_yaw, Hero.yaw_of(to), deg_to_rad(turn) * delta)
	var want := Vector3.ZERO
	var stop_dist := 1.75
	if dist > stop_dist:
		want = to / maxf(dist, 0.001) * move_speed()
	if _move_vel != want:
		_move_vel = _move_vel.move_toward(want, t.acceleration * 0.5 * delta)
	if visual.has_anims():
		_locomote()
	if passive:
		return
	var pick := _pick_move(dist)
	if pick != &"":
		force_move(pick)


## The Roar turns the Warden too, unless its strike's direction is already locked.
func face_actor(actor: Node3D) -> void:
	if not _dir_locked:
		super(actor)


func _tick_windup(delta: float) -> void:
	_decel(delta)
	var m: Dictionary = cfg.moves.get(current_move, {})
	var turn := float(cfg.boss.get("windup_turn_deg", 95.0))
	if current_move == &"sea_gate_lunge":
		var lock_at := _move_windup - float(m.get("lock_before_strike", 0.30))
		if state_time < lock_at:
			_face_hero(delta, turn)
		elif not _dir_locked:
			_dir_locked = true
			_attack_dir = forward()
	elif current_move == &"crimson_bell_slam":
		_face_hero(delta, turn * 0.35)
	elif current_move != &"echoing_toll":
		_face_hero(delta, turn)

	if state_time + 0.0001 >= _move_windup:
		if not _dir_locked:
			_attack_dir = forward()
			_dir_locked = true
		_lunge_start = global_position
		_begin_move_lunge(float(m.get("lunge_distance", 0.0)), float(m.get("lunge_time", 0.16)))
		_hit_done = false
		_attack_fx_done = false
		_wave_evaded_emitted = false
		_sub_stage = 0
		_set_state(State.ATTACK)


func _begin_move_lunge(dist: float, dur: float) -> void:
	_lunge_dist = dist
	_lunge_dur = maxf(dur, 0.01)
	_lunge_left = dur if dist > 0.001 else 0.0


func _tick_attack(delta: float) -> Vector3:
	_move_vel = Vector3.ZERO
	var m: Dictionary = cfg.moves.get(current_move, {})
	var lunge := _step_boss_lunge(delta)

	match current_move:
		&"claw_sweep":
			if not _attack_fx_done:
				_attack_fx_done = true
				_tele_flash = 1.0
				move_hit_window.emit(current_move, 1)
				Fx.slash(global_position + Vector3(0, float(cfg.boss.get("chest_height", 1.2)), 0),
						_attack_dir, float(m.get("reach", 2.0)), float(m.get("arc_deg", 135.0)),
						0.45, Fx.COLOR_VIOLET, 0.24, false, 0.45)
				Sfx.play(&"boss_claw_sweep", global_position)
			if not _hit_done and state_time <= _move_active + 0.0001:
				_check_sector_hit(m, float(m.get("reach", 2.0)), float(m.get("arc_deg", 135.0)), false)

		&"twin_reap":
			var hit1_end := float(m.get("active", 0.18))
			var hit2_start := float(m.get("hit2_delay", 0.55))
			if _sub_stage == 0:
				_sub_stage = 1
				_tele_flash = 1.0
				move_hit_window.emit(current_move, 1)
				Fx.slash(global_position + Vector3(0, float(cfg.boss.get("chest_height", 1.2)), 0),
						_attack_dir, float(m.get("reach", 2.1)), float(m.get("arc_deg", 150.0)),
						0.45, Fx.COLOR_VIOLET, 0.22, false, 0.45)
				Sfx.play(&"boss_reap", global_position)
			if _sub_stage == 1:
				if not _hit_done and state_time <= hit1_end + 0.0001:
					_check_sector_hit(m, float(m.get("reach", 2.1)), float(m.get("arc_deg", 150.0)), false)
				elif state_time > hit1_end:
					_face_hero(delta, float(cfg.boss.get("windup_turn_deg", 95.0)) * 0.7)
					_apply_move_telegraph(&"twin_reap", true)
				if state_time + 0.0001 >= hit2_start:
					_sub_stage = 2
					_attack_dir = forward()
					_hit_done = false
					_wave_evaded_emitted = false
					_tele_flash = 1.0
					_begin_move_lunge(float(m.get("hit2_lunge_distance", 1.1)), float(m.get("hit2_lunge_time", 0.18)))
					move_hit_window.emit(current_move, 2)
					Fx.slash(global_position + Vector3(0, float(cfg.boss.get("chest_height", 1.2)), 0),
							_attack_dir, float(m.get("hit2_reach", 2.3)), float(m.get("hit2_arc_deg", 190.0)),
							0.52, Fx.COLOR_VIOLET, 0.26, true, 0.45)
					Sfx.play(&"boss_reap_last", global_position)
			elif _sub_stage == 2:
				if not _hit_done and state_time <= _move_duration + 0.0001:
					_check_sector_hit(m, float(m.get("hit2_reach", 2.3)), float(m.get("hit2_arc_deg", 190.0)), true)

		&"sea_gate_lunge":
			if not _attack_fx_done:
				_attack_fx_done = true
				_tele_flash = 1.0
				move_hit_window.emit(current_move, 1)
				Fx.streak(global_position + Vector3(0, 0.45, 0), _attack_dir,
						float(m.get("length", 4.2)), 0.55, Fx.COLOR_VIOLET, 0.32)
				Sfx.play(&"boss_lunge", global_position)
			if not _hit_done and state_time <= _move_active + 0.0001:
				_check_corridor_hit(m)

		&"crimson_bell_slam":
			if not _attack_fx_done:
				_attack_fx_done = true
				_tele_flash = 1.0
				move_hit_window.emit(current_move, 1)
				var rad := float(m.get("radius", 3.5))
				Fx.ring(global_position, rad * 2.0, Fx.COLOR_RED, 0.45)
				Fx.sparks(global_position + Vector3(0, 0.25, 0), forward(), Fx.COLOR_RED, 2.0)
				Fx.shake(0.45)
				Sfx.play(&"boss_bell_slam", global_position, 0.0, 0.03)
			if not _hit_done and state_time <= _move_active + 0.0001:
				_check_ring_hit(m, global_position, float(m.get("radius", 3.5)), true)

		&"echoing_toll":
			if not _attack_fx_done:
				_attack_fx_done = true
				_tele_flash = 1.0
				move_hit_window.emit(current_move, 1)
				var rad := float(m.get("radius", 2.8))
				Fx.ring(global_position, rad * 2.0, Fx.COLOR_VIOLET, 0.42)
				Sfx.play(&"boss_echoing_toll", global_position, 0.0, 0.02)
				_arm_west_bell_echo(m)
			if not _hit_done and state_time <= _move_active + 0.0001:
				_check_ring_hit(m, global_position, float(m.get("radius", 2.8)), false)

	if state_time + 0.0001 >= _move_duration:
		_finish_move_cooldown(current_move, m)
		_set_state(State.RECOVERY)
	return lunge


func _finish_move_cooldown(move_id: StringName, m: Dictionary) -> void:
	if move_id == &"crimson_bell_slam":
		var cd := float(m.get("cooldown_p2", 8.0)) if phase >= 2 else float(m.get("cooldown_p1", 10.0))
		_move_cds[move_id] = cd
		_ring_gap_t = maxf(_ring_gap_t, float(cfg.boss.get("ring_min_gap", 2.5)))
	else:
		_move_cds[move_id] = float(m.get("cooldown", 2.0))
		if move_id == &"echoing_toll":
			_ring_gap_t = maxf(_ring_gap_t, float(cfg.boss.get("ring_min_gap", 2.5)))


func _step_boss_lunge(delta: float) -> Vector3:
	if _lunge_left <= 0.0 or _lunge_dist <= 0.0:
		return Vector3.ZERO
	var frac := minf(delta, _lunge_left) / maxf(delta, 0.0001)
	var speed := (_lunge_dist / _lunge_dur) * frac
	var want := speed * delta
	var room := _lunge_room(want)
	if room < want - 0.0001:
		_lunge_left = 0.0
	else:
		_lunge_left = maxf(_lunge_left - delta, 0.0)
	return _attack_dir * (room / maxf(delta, 0.0001))


func _lunge_room(want: float) -> float:
	var h := _hero_ref()
	if h == null or h.state == Hero.State.DEAD or h.passes_through() or not h.solid_body:
		return want
	var stop := Hero.RADIUS + hit_radius() + 0.02
	var d := CombatMath.flat(h.global_position - global_position)
	var along := d.dot(_attack_dir)
	if along <= 0.0:
		return want
	var side_sq := d.length_squared() - along * along
	if side_sq >= stop * stop:
		return want
	return minf(want, maxf(along - sqrt(stop * stop - side_sq), 0.0))


# ================================================================ hit checks
func _check_sector_hit(m: Dictionary, reach: float, arc_deg: float, is_hit2: bool) -> void:
	var h := _hero_ref()
	if h == null or h.state == Hero.State.DEAD:
		return
	if CombatMath.in_arc(global_position, _attack_dir, h.global_position, Hero.RADIUS, reach, arc_deg):
		_deliver_boss_hit(h, m, global_position, false, is_hit2)


func _check_corridor_hit(m: Dictionary) -> void:
	var h := _hero_ref()
	if h == null or h.state == Hero.State.DEAD:
		return
	var width := float(m.get("width", 1.4))
	var length := float(m.get("length", 4.2))
	var rel := CombatMath.flat(h.global_position - _lunge_start)
	var along := rel.dot(_attack_dir)
	var side := absf(rel.dot(_attack_dir.cross(Vector3.UP)))
	var travelled := CombatMath.flat(global_position - _lunge_start).length()
	var max_along := minf(length, travelled + hit_radius() + Hero.RADIUS + 0.45)
	if along >= -Hero.RADIUS and along <= max_along + Hero.RADIUS and side <= width * 0.5 + Hero.RADIUS:
		_deliver_boss_hit(h, m, global_position, false, false)


func _check_ring_hit(m: Dictionary, center: Vector3, radius: float, unblockable: bool, is_echo := false) -> void:
	var h := _hero_ref()
	if h == null or h.state == Hero.State.DEAD:
		return
	var dist := CombatMath.flat(h.global_position - center).length()
	if dist <= radius + Hero.RADIUS:
		_deliver_boss_hit(h, m, center, unblockable, false, is_echo)


func _deliver_boss_hit(h: Hero, m: Dictionary, source_pos: Vector3, unblockable: bool,
		is_hit2 := false, is_echo := false) -> void:
	# Data-driven (config/boss_bell_warden.cfg `unblockable`); the argument is only the fallback.
	unblockable = bool(m.get("unblockable", unblockable))
	var raw: float
	if attack_damage_override >= 0.0:
		raw = attack_damage_override
	elif is_hit2:
		raw = randf_range(float(m.get("hit2_damage_min", 12.0)), float(m.get("hit2_damage_max", 15.0)))
	else:
		var dmin := float(m.get("damage_min", 10.0))
		var dmax := float(m.get("damage_max", dmin))
		raw = dmin if is_equal_approx(dmin, dmax) else randf_range(dmin, dmax)

	raw *= damage_mult

	var hit := HitInfo.new()
	hit.attacker = self
	hit.source_pos = source_pos
	hit.kind = &"monster"
	hit.raw_damage = raw
	hit.unblockable = unblockable
	hit.pierces_iframes = bool(m.get("red", false))
	hit.is_crit = randf() < crit_rate
	hit.crit_multiplier = crit_damage
	hit.knock_dir = CombatMath.flat(h.global_position - source_pos).normalized()
	if hit.knock_dir == Vector3.ZERO:
		hit.knock_dir = _attack_dir
	hit.knockback = float(m.get("hit2_knockback", 6.5)) if is_hit2 else float(m.get("knockback", 5.0))
	hit.stagger = float(m.get("stagger", 0.32))
	hit.hitstop = float(m.get("hitstop", 0.06))
	hit.shake = float(m.get("shake", 0.35))
	var sh: Array = h.shield_disc()
	var to_src := CombatMath.flat(source_pos - h.global_position).normalized()
	var on_shield := (not unblockable) and (not sh.is_empty()) and CombatMath.flat(sh[1]).normalized().dot(to_src) > 0.35
	hit.on_shield = on_shield
	hit.contact = sh[0] if on_shield else h.global_position + Vector3(0, Hero.CHEST_HEIGHT, 0)

	# Locked decision #3: pure hit damage only on Crimson Bell Slam (no Burn status).
	last_hit_applied_burn = bool(m.get("applies_burn", false))
	var result := h.receive_hit(hit)
	if result == &"evaded":
		if is_echo:
			if not _echo_evaded_emitted:
				_echo_evaded_emitted = true
				attack_landed.emit(result)
		else:
			if not _wave_evaded_emitted:
				_wave_evaded_emitted = true
				attack_landed.emit(result)
		return
	if is_echo:
		_echo_hit_done = true
	else:
		_hit_done = true
	last_hit_dealt = hit.snapshot()
	attack_landed.emit(result)
	if result == &"blocked" and not is_echo:
		_lunge_left = 0.0
		_knock = -_attack_dir * 1.2


# ================================================================ Echoing Toll Wave 2
func _arm_west_bell_echo(m: Dictionary) -> void:
	_echo_pending = true
	_echo_t = 0.0
	_echo_delay = float(m.get("echo_delay", 1.30))
	_echo_active = float(m.get("echo_active", 0.16))
	_echo_radius = float(m.get("echo_radius", 2.2))
	_echo_pos = west_bell_pos()
	_echo_hit_done = false
	_echo_fx_done = false
	_echo_flash = 0.0
	_echo_evaded_emitted = false
	_setup_telegraph_node(echo_telegraph, 1, _echo_radius, 360.0, 0.0, 0.0, false)
	echo_telegraph.global_position = Vector3(_echo_pos.x, 0.03, _echo_pos.z)
	echo_telegraph.visible = true


func _tick_echo(delta: float) -> void:
	if not _echo_pending:
		return
	_echo_t += delta
	if _echo_t + 0.0001 >= _echo_delay:
		var m: Dictionary = cfg.moves.get(&"echoing_toll", {})
		if not _echo_fx_done:
			_echo_fx_done = true
			_echo_flash = 1.0
			move_hit_window.emit(&"echoing_toll", 2)
			Fx.ring(_echo_pos, _echo_radius * 2.0, Fx.COLOR_VIOLET, 0.42)
			Sfx.play(&"boss_echo_wave", _echo_pos, 0.0, 0.02)
		if not _echo_hit_done and _echo_t <= _echo_delay + _echo_active + 0.0001:
			_check_ring_hit(m, _echo_pos, _echo_radius, false, true)
		if _echo_t + 0.0001 >= _echo_delay + _echo_active:
			_echo_pending = false
			echo_telegraph.visible = false
			_ring_gap_t = maxf(_ring_gap_t, float(cfg.boss.get("ring_min_gap", 2.5)))


# ================================================================ Phase 2 & damage
func take_hit(hit: HitInfo) -> void:
	if not can_be_hit():
		return
	hit.resolve(effective_defense())
	last_hit_taken = hit.snapshot()
	if hit.attacker != null and is_instance_valid(hit.attacker):
		var tmult := 1.5 if (hit.is_finisher or hit.is_skill()) else 1.0
		add_threat(hit.attacker, hit.raw_damage * tmult)
	var threshold_hp := max_hp * phase2_hp_frac()
	var next_hp := maxf(hp - hit.damage, 0.0)
	# Cap burst damage on the crossing hit so Phase 2 + awakening cannot be skipped.
	if phase == 1 and not in_transition and next_hp <= threshold_hp:
		hp = threshold_hp
		hp_changed.emit(hp, max_hp)
		damaged.emit(hit)
		visual.light_edge()
		_enter_phase2()
		return
	hp = next_hp
	hp_changed.emit(hp, max_hp)
	damaged.emit(hit)
	visual.light_edge()
	_knock = hit.knock_dir * (hit.knockback * 0.35)
	if hp <= 0.0:
		in_transition = false  # else its end would stand him up again
	if hp <= 0.0 and kneels:
		_kneel()
		return
	if hp <= 0.0:
		hit.killed = true
		_die()
		return
	# D113: nothing the player does staggers a boss
	if state == State.IDLE:
		_set_state(State.NOTICE)


func mark_share() -> float:
	return 0.05


func _mark_height() -> float:
	return HEIGHT + 0.25


func _kneel() -> void:
	mark_left = 0.0
	_tick_mark(0.0)
	kneeling = true
	current_move = &""
	_move_vel = Vector3.ZERO
	_knock = Vector3.ZERO
	_lunge_left = 0.0
	_echo_pending = false
	echo_telegraph.visible = false
	telegraph.visible = false
	_tele_flash = 0.0
	_set_state(State.IDLE)
	var t := create_tween()
	t.tween_property(visual, "rotation:x", KNEEL_LEAN, 0.9).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(visual, "position:y", KNEEL_DROP, 0.9).set_trans(Tween.TRANS_SINE)
	knelt.emit()


## He lets go of the rope.
func let_go() -> void:
	if kneeling:
		kneeling = false
		_die()


func _enter_phase2() -> void:
	phase = 2
	in_transition = true
	_transition_t = 0.0
	_transition_invuln = float(cfg.boss.get("transition_invuln", 2.0))
	current_move = &""
	_lunge_left = 0.0
	_move_vel = Vector3.ZERO
	telegraph.visible = false
	_tele_flash = 0.0
	# Tighten any running Red Slam cooldown immediately to Phase 2's 8.0 s.
	var slam_cd_p2 := float(cfg.moves.get(&"crimson_bell_slam", {}).get("cooldown_p2", 8.0))
	if _move_cds.has(&"crimson_bell_slam"):
		_move_cds[&"crimson_bell_slam"] = minf(float(_move_cds[&"crimson_bell_slam"]), slam_cd_p2)
	visual.play(&"bell_toll", 1.0, 0.0, 0.08)
	Fx.ring(global_position, 8.0, Fx.COLOR_VIOLET, 0.55)
	Fx.shake(0.45)
	Sfx.play(&"boss_phase2_toll", global_position, 0.0, 0.02)
	# Harmless knockback wave (0 damage) + mid-fight weapon awakening (locked decision #1 & #5).
	var h := _hero_ref()
	if h and h.state != Hero.State.DEAD:
		var push := CombatMath.flat(h.global_position - global_position).normalized()
		if push == Vector3.ZERO:
			push = Vector3.BACK
		var dist := CombatMath.flat(h.global_position - global_position).length()
		if dist < 4.5:
			h._knock = push * float(cfg.boss.get("transition_knockback", 5.5))
		if wakes_weapon and not _awakening_done:
			_awakening_done = true
			var mult := float(cfg.boss.get("awakening_damage_mult", 1.15))
			if h.awaken_weapon(mult):
				weapon_awakening_triggered.emit(h)
	phase_changed.emit(2)


func _tick_transition(delta: float) -> void:
	_move_vel = Vector3.ZERO
	_transition_t += delta
	if _transition_t + 0.0001 >= float(cfg.boss.get("transition_duration", 2.2)):
		in_transition = false
		_set_state(State.CHASE)


func _tick_boss_dead(_delta: float) -> void:
	var start := 0.55
	if _dissolve < 1.0 and state_time > start:
		_dissolve = minf((state_time - start) / 1.1, 1.0)
		visual.set_dissolve(_dissolve)
		blob.opacity = 1.0 - _dissolve
	if state_time >= float(cfg.boss.get("respawn_delay", 4.5)):
		if returns:
			respawn()
		else:
			queue_free()


func respawn() -> void:
	max_hp = _configured_max_hp()
	hp = max_hp
	phase = 1
	in_transition = false
	_transition_t = 0.0
	_transition_invuln = 0.0
	_awakening_done = false
	current_move = &""
	_move_cds.clear()
	_ring_gap_t = 0.0
	_echo_pending = false
	echo_telegraph.visible = false
	telegraph.visible = false
	_slow_mult = 1.0
	_slow_t = 0.0
	threat.clear()
	taunt_target = null
	taunt_time = 0.0
	_knock = Vector3.ZERO
	_move_vel = Vector3.ZERO
	_dissolve = 0.0
	_stagger_immune = 0.0
	visual.set_dissolve(0.0)
	visual.set_flash(0.0)
	blob.opacity = 1.0
	var spot := boss_spawn_pos()
	var h := _hero_ref()
	if h:
		h.reset_weapon_awakening()
		facing_yaw = Hero.yaw_of(CombatMath.flat(h.global_position - spot).normalized())
	global_position = spot
	rotation.y = facing_yaw
	reset_physics_interpolation()
	collision.set_deferred("disabled", false)
	stunned = 0.0
	_spawn_immune = float(cfg.boss.get("spawn_immunity", 0.8))
	_set_state(State.IDLE)
	visual.cancel_blend()
	_first_look = true
	_start_standing(0.0)
	_breath = 0.0
	Fx.spawn_puff(spot)
	Sfx.play(&"respawn")
	hp_changed.emit(hp, max_hp)
	phase_changed.emit(1)
	respawned.emit()


# ================================================================ telegraphs
func _apply_telegraph_shape() -> void:
	# Boss telegraphs are configured per move in _apply_move_telegraph().
	pass


func _apply_move_telegraph(move_id: StringName, hit2: bool) -> void:
	var m: Dictionary = cfg.moves.get(move_id, {})
	if m.is_empty():
		return
	var shape := String(m.get("shape", "sector"))
	var unblockable := bool(m.get("red", false)) # drawn red and dashed: the heavy one
	telegraph.rotation.y = 0.0
	match shape:
		"ring":
			var rad := float(m.get("radius", 3.5))
			_setup_telegraph_node(telegraph, 1, rad, 360.0, 0.0, 0.0, unblockable)
		"corridor":
			var w := float(m.get("width", 1.4))
			var l := float(m.get("length", 4.2))
			_setup_telegraph_node(telegraph, 2, l, 360.0, w, l, unblockable)
		_:
			var reach := float(m.get("hit2_reach", 2.3)) if hit2 else float(m.get("reach", 2.0))
			var arc := float(m.get("hit2_arc_deg", 190.0)) if hit2 else float(m.get("arc_deg", 135.0))
			_setup_telegraph_node(telegraph, 0, reach, arc, 0.0, 0.0, unblockable)


func _setup_telegraph_node(node: MeshInstance3D, mode: int, reach: float, arc_deg: float,
		box_w: float, box_l: float, is_red: bool) -> void:
	var half := maxf(reach, box_l) + 0.35
	var pm := node.mesh as PlaneMesh
	pm.size = Vector2(half * 2.0, half * 2.0)
	var mat := node.material_override as ShaderMaterial
	mat.set_shader_parameter("shape_mode", mode)
	mat.set_shader_parameter("reach", reach)
	mat.set_shader_parameter("half_size", half)
	mat.set_shader_parameter("arc_deg", arc_deg)
	mat.set_shader_parameter("box_width", box_w)
	mat.set_shader_parameter("box_length", box_l)
	mat.set_shader_parameter("dashed", 1.0 if is_red else 0.0)
	mat.set_shader_parameter("fill_color", RED_FILL if is_red else VIOLET_FILL)
	mat.set_shader_parameter("edge_color", RED_EDGE if is_red else VIOLET_EDGE)
	mat.set_shader_parameter("flash_color", RED_FLASH if is_red else VIOLET_FLASH)


func _update_telegraph(delta: float) -> void:
	if _prewarm_frames > 0:
		_prewarm_frames -= 1
		telegraph.visible = true
		if _prewarm_frames > 0:
			telegraph.position.y = -0.5
		else:
			telegraph.position.y = 0.03
			telegraph.visible = false
		return
	var show := (not in_transition) and (state == State.WINDUP or state == State.ATTACK) and current_move != &""
	telegraph.visible = show
	if not show:
		_tele_flash = 0.0
		return
	if state == State.WINDUP:
		telegraph.set_instance_shader_parameter("progress", clampf(state_time / maxf(_move_windup, 0.01), 0.0, 1.0))
		telegraph.set_instance_shader_parameter("flash", 0.0)
	elif current_move == &"twin_reap" and _sub_stage == 1:
		var m: Dictionary = cfg.moves[&"twin_reap"]
		var hit1_end := float(m.get("active", 0.18))
		var hit2_start := float(m.get("hit2_delay", 0.55))
		if state_time > hit1_end:
			var p := clampf((state_time - hit1_end) / maxf(hit2_start - hit1_end, 0.01), 0.0, 1.0)
			telegraph.set_instance_shader_parameter("progress", p)
			telegraph.set_instance_shader_parameter("flash", 0.0)
		else:
			telegraph.set_instance_shader_parameter("progress", 1.0)
			_tele_flash = maxf(_tele_flash - delta * 6.0, 0.001)
			telegraph.set_instance_shader_parameter("flash", _tele_flash)
	else:
		telegraph.set_instance_shader_parameter("progress", 1.0)
		_tele_flash = maxf(_tele_flash - delta * 6.0, 0.001)
		telegraph.set_instance_shader_parameter("flash", _tele_flash)


func _update_echo_telegraph(delta: float) -> void:
	if not _echo_pending:
		echo_telegraph.visible = false
		return
	echo_telegraph.visible = true
	echo_telegraph.global_position = Vector3(_echo_pos.x, 0.03, _echo_pos.z)
	if _echo_t < _echo_delay:
		echo_telegraph.set_instance_shader_parameter("progress", clampf(_echo_t / maxf(_echo_delay, 0.01), 0.0, 1.0))
		echo_telegraph.set_instance_shader_parameter("flash", 0.0)
	else:
		echo_telegraph.set_instance_shader_parameter("progress", 1.0)
		_echo_flash = maxf(_echo_flash - delta * 6.0, 0.001)
		echo_telegraph.set_instance_shader_parameter("flash", _echo_flash)
