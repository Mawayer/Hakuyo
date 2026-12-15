extends "res://scripts/core/autotest.gd"
## QA / UAT harness:  run_game.bat -- --qa
##   --qa-only=transitions,inputs,...   run only these scenarios
##   --qa-soak=SECONDS  (default 600)   autopilot soak length
##   --qa-monkey=SECONDS (default 300)  random-input soak length (god mode off)
##   --qa-shots=<dir>                   save a frame at the first sighting of each finding
##
## Drives the real game through scripted and random scenarios while a monitor checks
## every physics tick for glitches: stuck states, impossible damage, bodies inside each
## other, animation pops, the sword or shield through the body, sliding feet, the
## sword in the wrong place, time scale left slowed, and so on. Every finding is
## printed once (with a count) and everything is written to qa_last.txt.
## Exit code 1 if any finding has severity "bug".

const SCENARIOS := ["moves", "transitions", "inputs", "block_matrix", "roll", "hits", "telegraph", "ai", "death", "fps", "soak", "monkey"]
const HERO_BONES := ["Hips", "Spine", "Head", "head_end", "RightHand", "LeftHand", "RightFoot", "LeftFoot", "RightForeArm", "LeftForeArm"]
const TORSO_R := 0.10

var hero: Hero
var mon: Monster
var cam: Camera3D
var scenario := "boot"
var findings := {}
var stats := {}
var _only: PackedStringArray = []
var _soak_s := 600.0
var _monkey_s := 300.0
var _shots := ""
var _shot_queue: Array[String] = []
var monitor_on := false
var _mute := 0

# ---- monitor state
var _hist := {}          # actor id -> Array of PackedVector3Array (last 4 ticks, local bone positions)
var _ctx_hist := {}      # actor id -> Array of String
var _prev_world := {}    # actor id -> Vector3
var _prev_yaw := {}      # actor id -> float
var _foot_base := {}     # actor id -> [left_y, right_y]
var _plant := {}         # "id:foot" -> [start_xz, max_drift, clip]
var _h_prev_hp := -1.0
var _h_prev_inv := false
var _m_prev_hp := -1.0
var _m_prev_canhit := true
var _ts_low_ms := -1
var _swing_serial := 0
var _swing_hits := 0
var _swipe_hits := 0
var _h_prev_state := -1
var _h_prev_state_time := 0.0
var _h_prev_combo := -1
var _m_prev_state := -1
var _m_attack_origin := Vector3.ZERO
var _m_attack_yaw := 0.0
var _m_still_t := 0.0
var _m_prev_pos := Vector3.ZERO
var _yaw_flip := 0
var _prev_dyaw := 0.0
var _block_released_ticks := 0
var _film_dir := ""
var _film_seqs: Array = ["combo", "punches", "roll_block", "get_hit", "kill_respawn", "monster_walk", "chain_mix",
		"combat_jog", "roll_through", "roll_attack", "block_still"]
var _mon_was_dead := false
var _foot_rest := {}
var _filming := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 1000  # after the actors, so it sees this tick's result
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-only="):
			_only = arg.get_slice("=", 1).split(",")
		elif arg.begins_with("--qa-soak="):
			_soak_s = float(arg.get_slice("=", 1))
		elif arg.begins_with("--qa-monkey="):
			_monkey_s = float(arg.get_slice("=", 1))
		elif arg.begins_with("--qa-shots="):
			_shots = arg.get_slice("=", 1)
		elif arg.begins_with("--qa-film="):
			_film_dir = arg.get_slice("=", 1)
		elif arg.begins_with("--qa-film-seqs="):
			_film_seqs = Array(arg.get_slice("=", 1).split(","))
	_run.call_deferred()


func _run() -> void:
	await _frames(10)
	if not _bind():
		_find("bug", "setup", "scene has no hero / monster / camera", "")
		_report()
		return
	print("[qa] hero bones missing: %s" % [_missing_bones(hero.visual)])
	print("[qa] monster bones missing: %s" % [_missing_bones(mon.visual)])
	_calibrate_feet()
	monitor_on = true
	var t0 := Time.get_ticks_msec()
	for s in SCENARIOS + ["probe", "moveprobe", "film", "gaitprobe", "gaitcal", "sinkprobe", "rollthrough", "jogprobe"]:
		if (not _only.is_empty() and not _only.has(s)) or (not SCENARIOS.has(s) and not _only.has(s)):
			continue
		scenario = s
		var st := Time.get_ticks_msec()
		print("[qa] ---- %s" % s)
		await Callable(self, "_scn_" + s).call()
		_cleanup_inputs()
		await _bind_after_restart()
		print("[qa] ---- %s done in %.0f s" % [s, (Time.get_ticks_msec() - st) / 1000.0])
	stats["total_minutes"] = snappedf((Time.get_ticks_msec() - t0) / 60000.0, 0.1)
	monitor_on = false
	_report()


# ============================================================================ helpers
## Scripted placement (teleports, facings): the monitor looks away for a few ticks.
func _place(h: Hero, m: Monster, c: Camera3D) -> void:
	_mute = 1000
	await super(h, m, c)
	_forget_motion()


func _start_swipe(h: Hero, m: Monster, c: Camera3D, hero_pos: Vector3) -> void:
	_mute = 1000
	await super(h, m, c, hero_pos)
	_forget_motion()


func _bind() -> bool:
	hero = get_tree().get_first_node_in_group("hero") as Hero
	mon = get_tree().get_first_node_in_group("enemy") as Monster
	var rig := get_tree().get_first_node_in_group("camera_rig")
	cam = rig.camera if rig else null
	if hero == null or mon == null or cam == null:
		return false
	hero.aim_override_on = true
	if not mon.damaged.is_connected(_on_mon_damaged):
		mon.damaged.connect(_on_mon_damaged)
	if not mon.attack_landed.is_connected(_on_attack_landed):
		mon.attack_landed.connect(_on_attack_landed)
	_hist.clear()
	_ctx_hist.clear()
	_prev_world.clear()
	_prev_yaw.clear()
	_plant.clear()
	_h_prev_hp = hero.hp
	_m_prev_hp = mon.hp
	_mute = 10
	return true


func _bind_after_restart() -> void:
	if hero == null or not is_instance_valid(hero) or mon == null or not is_instance_valid(mon):
		for k in 30:
			await get_tree().process_frame
			if _bind():
				return


func _missing_bones(v: CharacterVisual) -> Array:
	var out := []
	if v.skeleton == null:
		return ["(no skeleton)"]
	for b in HERO_BONES:
		if v.skeleton.find_bone(b) < 0:
			out.append(b)
	return out


## Rest height of each ankle, measured once at the start (standing still). After a
## restart the new actors reuse it: they may already be walking when re-bound.
func _calibrate_feet() -> void:
	for a in [hero, mon]:
		var role := "hero" if a == hero else "mon"
		if not _foot_rest.has(role):
			var v: CharacterVisual = a.visual
			_foot_rest[role] = [v.bone_world("LeftFoot").y - a.global_position.y, v.bone_world("RightFoot").y - a.global_position.y]
		_foot_base[a.get_instance_id()] = _foot_rest[role]
	print("[qa] foot heights at rest: hero %s monster %s" % [_foot_base[hero.get_instance_id()], _foot_base[mon.get_instance_id()]])


func _cleanup_inputs() -> void:
	for a in ["attack", "dash", "block", "move_up", "move_down", "move_left", "move_right"]:
		Input.action_release(a)
	if is_instance_valid(hero):
		hero.aim_override_on = true
		hero.god_mode = false
	if is_instance_valid(mon):
		mon.set_physics_process(true)
	Engine.max_fps = 0
	TimeManager.clear_all()


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _secs(s: float) -> void:
	await _ticks(int(ceil(s * Engine.physics_ticks_per_second)))


func _press(a: StringName) -> void:
	Input.action_press(a)


func _release(a: StringName) -> void:
	Input.action_release(a)


## Neutral start: hero at `hp_pos` facing -Z, calm, monster parked passive far away.
func _reset(hp_pos := Vector3(0, 0, 1), monster_far := true) -> void:
	_cleanup_inputs()
	await _bind_after_restart()
	_mute = 1000
	hero.god_mode = true
	hero.hp = hero.max_hp
	hero.guard_meter = hero.guard_max
	hero.guard_broken = false
	hero._iframes = 0.0
	hero._dash_cd = 0.0
	hero._knock = Vector3.ZERO
	hero._move_vel = Vector3.ZERO
	hero._consume()
	if hero.state != Hero.State.MOVE:
		hero._enter_move()
	hero.global_position = hp_pos
	hero.facing_yaw = 0.0
	hero.aim_override = hp_pos + Vector3(0, 0, -3)
	hero.reset_physics_interpolation()
	if mon.state == Monster.State.DEAD:
		mon.respawn()
	mon.passive = true
	mon.hp = mon.max_hp
	mon._spawn_immune = 0.0
	mon._stagger_immune = 0.0
	mon._knock = Vector3.ZERO
	mon._move_vel = Vector3.ZERO
	mon._attack_cd = 0.0
	if monster_far or CombatMath.flat(mon.global_position - hp_pos).length() < 1.2:
		mon.global_position = Vector3(-3.6, 0, -3.6)
	mon._set_state(Monster.State.IDLE)
	mon.reset_physics_interpolation()
	await _ticks(4)
	_forget_motion()


## The scenario teleported things: don't count this as a pop or slide.
func _forget_motion() -> void:
	_mute = 4
	_hist.clear()
	_ctx_hist.clear()
	_prev_world.clear()
	_prev_yaw.clear()
	_plant.clear()
	if is_instance_valid(hero):
		_h_prev_hp = hero.hp
	if is_instance_valid(mon):
		_m_prev_hp = mon.hp


func _calm(h: Hero) -> void:
	h.combat_time = 0.0
	h.visual.set_combat_idle(false, true)
	h.visual.set_weapon_drawn(false)
	_forget_motion()


func _until_hero_state(states: Array, timeout: float) -> bool:
	for k in int(timeout * Engine.physics_ticks_per_second):
		if states.has(hero.state):
			return true
		await get_tree().physics_frame
	return states.has(hero.state)


func _until_hero_free(timeout := 3.0) -> void:
	await _until_hero_state([Hero.State.MOVE], timeout)


func _find(sev: String, area: String, key: String, detail: String, value := 0.0) -> void:
	var k := "%s: %s" % [area, key]
	if not findings.has(k):
		findings[k] = {"sev": sev, "area": area, "key": key, "count": 0, "worst": value, "detail": detail, "scenarios": {}}
		print("[qa] %-6s %s  [%s] %s" % [sev.to_upper(), k, scenario, detail])
		if _shots != "":
			_shot_queue.append(_shots.path_join("%02d_%s.png" % [findings.size(), k.validate_filename().replace(" ", "_").left(60)]))
	var f: Dictionary = findings[k]
	f.count += 1
	f.scenarios[scenario] = true
	if value > float(f.worst):
		f.worst = value
		f.detail = detail


func _stat(key: String, value: Variant) -> void:
	stats[key] = value
	print("[qa] stat %s = %s" % [key, value])


func _process(_delta: float) -> void:
	if _shot_queue.is_empty():
		return
	var path: String = _shot_queue.pop_front()
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(path)


func _hctx() -> String:
	return "hero %s t%.2f clip %s%s | mon %s t%.2f clip %s" % [Hero.State.keys()[hero.state], hero.state_time,
		hero.visual.current_clip(), (" #%d" % hero.combo_index) if hero.state == Hero.State.ATTACK else "",
		Monster.State.keys()[mon.state], mon.state_time, mon.visual.current_clip()]


func _on_mon_damaged(_hit: HitInfo) -> void:
	_swing_hits += 1


func _on_attack_landed(r: StringName) -> void:
	# a swipe that meets a rolling hero reports "evaded" every tick on purpose (the roll
	# does not use the swipe up); only real hits and blocks count
	if r != &"evaded":
		_swipe_hits += 1


# ============================================================================ monitor
func _physics_process(_delta: float) -> void:
	if not monitor_on:
		return
	if not is_instance_valid(hero) or not is_instance_valid(mon):
		return
	# a respawn teleports and re-poses the monster on purpose (behind its spawn puff)
	if _mon_was_dead and mon.state != Monster.State.DEAD:
		_mute = maxi(_mute, 4)
	_mon_was_dead = mon.state == Monster.State.DEAD
	if _mute > 0:
		_mute -= 1
		_hist.clear()
		_ctx_hist.clear()
		_prev_world.clear()
		_prev_yaw.clear()
		_plant.clear()
		_h_prev_hp = hero.hp
		_m_prev_hp = mon.hp
		return
	_mon_invariants()
	_mon_anim(hero, "hero")
	_mon_anim(mon, "monster")
	_mon_clipping()
	_mon_feet(hero, "hero")
	_mon_feet(mon, "monster")


func _mon_invariants() -> void:
	var t := Game.tuning
	var lim := t.arena_half_extent + 0.01
	for a in [hero, mon]:
		var p: Vector3 = a.global_position
		var nm := "hero" if a == hero else "monster"
		if not p.is_finite():
			_find("bug", nm, "position is NaN/inf", _hctx())
		elif absf(p.x) > lim or absf(p.z) > lim or absf(p.y) > 0.01:
			_find("bug", nm, "outside the arena / off the floor", "%s %s" % [p, _hctx()])
		# per-tick jumps the motion can't explain (teleports by the script are > 0.35 m)
		var id: int = a.get_instance_id()
		if _prev_world.has(id):
			var d := CombatMath.flat(p - _prev_world[id]).length()
			if d > 0.13 and d < 0.35:
				_find("glitch", nm, "position pops in one tick", "%.2f m %s" % [d, _hctx()], d)
		_prev_world[id] = p
		var yaw: float = a.facing_yaw
		if _prev_yaw.has(id):
			var dy := absf(angle_difference(_prev_yaw[id], yaw))
			if dy > deg_to_rad(25.0) and dy < deg_to_rad(179.0):
				_find("design", nm, "facing snaps instantly (> 25 deg in one tick)", "%.0f deg %s" % [rad_to_deg(dy), _hctx()], rad_to_deg(dy))
		_prev_yaw[id] = yaw
	# bodies inside each other (both are solid; the roll passes through on purpose)
	# (after a roll that ended inside the monster the hero is a "ghost" easing out: layer 2 off)
	if hero.state != Hero.State.DASH and hero.state != Hero.State.DEAD and mon.state != Monster.State.DEAD and mon.visible and hero.get_collision_layer_value(2):
		var gap := CombatMath.flat(hero.global_position - mon.global_position).length() - (Hero.RADIUS + Monster.RADIUS)
		if gap < -0.06:
			_find("glitch", "combat", "hero and monster bodies overlap", "%.2f m deep %s" % [-gap, _hctx()], -gap)
	# stuck states
	match hero.state:
		Hero.State.ATTACK:
			if hero.state_time > hero.attack_times(hero.combo_index)[3] + 0.15:
				_find("bug", "hero", "stuck in ATTACK", _hctx())
		Hero.State.HURT:
			if hero.state_time > hero._hurt_time + 0.1:
				_find("bug", "hero", "stuck in HURT", _hctx())
		Hero.State.GUARD_BREAK:
			if hero.state_time > t.guard_break_stagger + 0.1:
				_find("bug", "hero", "stuck in GUARD_BREAK", _hctx())
		Hero.State.DASH:
			if hero.state_time > t.dash_duration + t.dash_recovery + 0.1:
				_find("bug", "hero", "stuck in DASH", _hctx())
		Hero.State.BLOCK:
			_block_released_ticks = _block_released_ticks + 1 if not Input.is_action_pressed("block") else 0
			if _block_released_ticks > 3:
				_find("bug", "hero", "stays in BLOCK after the button is released", _hctx())
	var mlim := {Monster.State.NOTICE: t.monster_notice_time, Monster.State.WINDUP: t.monster_windup,
		Monster.State.ATTACK: t.monster_attack_duration, Monster.State.RECOVERY: t.monster_recovery,
		Monster.State.HURT: mon._stagger_time, Monster.State.DEAD: t.monster_respawn_delay}
	if mlim.has(mon.state) and mon.state_time > float(mlim[mon.state]) + 0.1:
		_find("bug", "monster", "stuck in %s" % Monster.State.keys()[mon.state], _hctx())
	# monster chasing but not getting anywhere
	if mon.state == Monster.State.CHASE and not mon.passive and hero.state != Hero.State.DEAD:
		var dist := CombatMath.flat(hero.global_position - mon.global_position).length()
		if dist > mon.attack_range() and mon.global_position.distance_to(_m_prev_pos) < 0.002:
			_m_still_t += get_physics_process_delta_time()
			if _m_still_t > 1.0:
				_find("bug", "monster", "chasing but not moving for 1 s", "dist %.2f %s" % [dist, _hctx()])
		else:
			_m_still_t = 0.0
	else:
		_m_still_t = 0.0
	_m_prev_pos = mon.global_position
	# turning jitter: yaw rate flipping sign every tick
	if mon.state == Monster.State.CHASE or mon.state == Monster.State.WINDUP:
		var dyaw := angle_difference(_prev_yaw.get(-1, mon.facing_yaw), mon.facing_yaw)
		if absf(dyaw) > 0.01 and absf(_prev_dyaw) > 0.01 and signf(dyaw) != signf(_prev_dyaw):
			_yaw_flip += 1
			if _yaw_flip > 6:
				_find("glitch", "monster", "turning jitters (yaw direction flips every tick)", _hctx())
		else:
			_yaw_flip = maxi(_yaw_flip - 1, 0)
		_prev_dyaw = dyaw
	_prev_yaw[-1] = mon.facing_yaw
	# time scale left slowed
	if Engine.time_scale < 0.999:
		if _ts_low_ms < 0:
			_ts_low_ms = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - _ts_low_ms > 2500:
			_find("bug", "feel", "time scale stays below 1 for over 2.5 s", "%.2f %s" % [Engine.time_scale, _hctx()])
	else:
		_ts_low_ms = -1
	# HP sanity and damage that should be impossible
	if hero.hp < -0.001 or hero.hp > hero.max_hp + 0.001 or mon.hp < -0.001 or mon.hp > mon.max_hp + 0.001:
		_find("bug", "combat", "HP outside [0, max]", "hero %.1f mon %.1f" % [hero.hp, mon.hp])
	var inv := hero.is_invulnerable()
	if hero.hp < _h_prev_hp - 0.001 and _h_prev_inv and inv:
		_find("bug", "hero", "damaged while invulnerable", _hctx())
	_h_prev_hp = hero.hp
	_h_prev_inv = inv
	var canhit := mon.can_be_hit()
	if mon.hp < _m_prev_hp - 0.001 and not _m_prev_canhit and mon.state != Monster.State.DEAD:
		_find("bug", "monster", "damaged while it cannot be hit", _hctx())
	_m_prev_hp = mon.hp
	_m_prev_canhit = canhit
	# one hit per swing / per swipe
	var new_swing := hero.state == Hero.State.ATTACK and (_h_prev_state != Hero.State.ATTACK or hero.combo_index != _h_prev_combo or hero.state_time < _h_prev_state_time)
	if new_swing or hero.state != Hero.State.ATTACK:
		_swing_hits = 0
	elif _swing_hits > 1:
		_find("bug", "combat", "one sword swing hit the monster twice", _hctx())
	if mon.state == Monster.State.ATTACK and _m_prev_state != Monster.State.ATTACK:
		_swipe_hits = 0
		_m_attack_origin = mon.global_position
		_m_attack_yaw = mon.facing_yaw
	elif _swipe_hits > 1:
		_find("bug", "combat", "one monster swipe hit twice", _hctx())
	_h_prev_state = hero.state
	_h_prev_state_time = hero.state_time
	_h_prev_combo = hero.combo_index
	_m_prev_state = mon.state
	# the sword is where the state says it is
	var v := hero.visual
	if v.weapon_prop:
		var in_hand := v.weapon_prop.get_parent() == v.weapon_holder
		if in_hand != v.weapon_drawn:
			_find("bug", "hero", "sword parent disagrees with weapon_drawn", _hctx())
		# (just out of a roll the sword comes back a moment later: hero.ROLL_REDRAW_DELAY)
		if hero.is_sword() and (hero.state == Hero.State.ATTACK or hero.state == Hero.State.BLOCK) and not in_hand \
				and not hero.sword_redraw_pending():
			_find("bug", "hero", "attacking / blocking with the sword on the back", _hctx())
		if not hero.is_sword() and in_hand:
			_find("bug", "hero", "unarmed set with the sword in the hand", _hctx())
		if in_hand and hero.combat_time <= 0.0 and v.idle_mix() < 0.45 and hero.state == Hero.State.MOVE:
			_find("bug", "hero", "sword still in the hand after the calm idle returned", _hctx())


## Animation pops: a bone (in the actor's own space) moves much further in one tick than
## in the ticks around it.
func _mon_anim(a, nm: String) -> void:
	var v: CharacterVisual = a.visual
	if v.skeleton == null or not v.visible or (a == mon and mon.state == Monster.State.DEAD and mon._dissolve > 0.5):
		return
	var inv: Transform3D = a.global_transform.affine_inverse()
	var cur := PackedVector3Array()
	for b in HERO_BONES:
		cur.append(inv * v.bone_world(b))
	var id: int = a.get_instance_id()
	var h: Array = _hist.get(id, [])
	var c: Array = _ctx_hist.get(id, [])
	h.append(cur)
	c.append(_hctx())
	if h.size() > 4:
		h.pop_front()
		c.pop_front()
	_hist[id] = h
	_ctx_hist[id] = c
	if h.size() < 4:
		return
	for j in HERO_BONES.size():
		var d0 := (h[1][j] as Vector3).distance_to(h[0][j])
		var d1 := (h[2][j] as Vector3).distance_to(h[1][j])
		var d2 := (h[3][j] as Vector3).distance_to(h[2][j])
		if d1 > 0.03 and d1 > 4.0 * maxf(maxf(d0, d2), 0.004):
			_find("glitch", nm, "animation pop (%s jumps in one tick)" % HERO_BONES[j], "%.3f m (neighbours %.3f / %.3f) %s" % [d1, d0, d2, c[2]], d1)


## Sword, shield and hands passing through the hero's own head or body.
func _mon_clipping() -> void:
	var v := hero.visual
	if v.skeleton == null or hero.state == Hero.State.DEAD:
		return
	var head_a := v.bone_world("Head")
	var head_b := v.bone_world("head_end")
	var head_c := head_a.lerp(head_b, 0.5)
	var head_r := head_a.distance_to(head_b) * 0.5
	var hips := v.bone_world("Hips")
	var chest := v.bone_world("Spine")
	var clip := String(v.current_clip())
	var where := "%s (%s)" % [clip, Hero.State.keys()[hero.state]]
	if v.weapon_drawn:
		var bl := v.blade_world()
		if bl.size() == 2:
			var dh := Hitbox.seg_seg_dist(bl[0], bl[1], head_c, head_c)
			if dh < head_r * 0.9:
				_find("glitch", "hero", "sword through own head in %s" % where, "%.2f m inside %s" % [head_r - dh, _hctx()], head_r - dh)
			var dt := Hitbox.seg_seg_dist(bl[0], bl[1], hips, chest)
			if dt < TORSO_R:
				_find("glitch", "hero", "sword through own body in %s" % where, "%.2f m inside %s" % [TORSO_R - dt, _hctx()], TORSO_R - dt)
	var sd := v.shield_disc()
	if not sd.is_empty():
		var c: Vector3 = sd[0]
		var ds := Hitbox.seg_seg_dist(c, c, hips, chest)
		if ds < TORSO_R:
			_find("glitch", "hero", "shield inside own body in %s" % where, "%.2f m %s" % [TORSO_R - ds, _hctx()], TORSO_R - ds)
		if c.distance_to(head_c) < head_r * 0.8:
			_find("glitch", "hero", "shield inside own head in %s" % where, _hctx())
	for hb in ["RightHand", "LeftHand"]:
		if v.bone_world(hb).distance_to(head_c) < head_r * 0.75:
			_find("glitch", "hero", "%s inside own head in %s" % [hb, where], _hctx())


## Feet: a planted foot (near the floor) should not slide; feet should not sink or float.
func _mon_feet(a, nm: String) -> void:
	var v: CharacterVisual = a.visual
	if v.skeleton == null or not _foot_base.has(a.get_instance_id()):
		return
	var dead: bool = (a == hero and hero.state == Hero.State.DEAD) or (a == mon and mon.state == Monster.State.DEAD)
	var moving: bool = (a as CharacterBody3D).velocity.length() > 0.25 and ((a == hero and hero.state == Hero.State.MOVE) or (a == mon and mon.state == Monster.State.CHASE))
	var rolling: bool = a == hero and hero.state == Hero.State.DASH
	var base: Array = _foot_base[a.get_instance_id()]
	var ys := []
	for k in 2:
		var bn := "LeftFoot" if k == 0 else "RightFoot"
		var p := v.bone_world(bn)
		var y: float = p.y - a.global_position.y
		ys.append(y)
		if not dead and not rolling and y < float(base[k]) - 0.05:
			_find("glitch", nm, "foot sinks into the floor in %s" % v.current_clip(), "%s %.2f m below %s" % [bn, float(base[k]) - y, _hctx()], float(base[k]) - y)
		var key := "%d:%d" % [a.get_instance_id(), k]
		var planted: bool = y < float(base[k]) + 0.025 and not dead and not rolling
		if planted:
			var xz := Vector2(p.x, p.z)
			if not _plant.has(key):
				_plant[key] = [xz, 0.0, String(v.current_clip()), moving]
			else:
				var pl: Array = _plant[key]
				pl[1] = maxf(float(pl[1]), xz.distance_to(pl[0]))
				pl[3] = bool(pl[3]) or moving
		elif _plant.has(key):
			_end_plant(key, nm, bn)
	if not dead and not rolling and float(ys[0]) > float(base[0]) + 0.12 and float(ys[1]) > float(base[1]) + 0.12:
		_find("glitch", nm, "both feet off the floor", "%.2f / %.2f %s" % [ys[0], ys[1], _hctx()])


func _end_plant(key: String, nm: String, bn: String) -> void:
	var pl: Array = _plant[key]
	_plant.erase(key)
	var slide := float(pl[1])
	var limit := 0.08 if bool(pl[3]) else 0.04
	if slide > limit:
		_find("glitch", nm, "planted foot slides in %s%s" % [pl[2], " (walking)" if bool(pl[3]) else ""], "%s %.2f m" % [bn, slide], slide)


# ============================================================================ scenarios
## Each attack / block alone: closest blade, shield and hands get to the head and body,
## and how far each planted foot slides in the world (lunge included).
func _scn_moves() -> void:
	var t := Game.tuning
	var rows := []
	for set_name in ["sword", "unarmed"]:
		t.attack_set = set_name
		hero.apply_anim_choices()
		for i in hero.combo_entries().size():
			await _reset()
			hero.combat_time = 5.0
			hero.visual.set_combat_idle(true, true)  # from the combat idle, as in a fight
			hero.visual.set_weapon_drawn(hero.is_sword())
			await _secs(0.3)
			_forget_motion()
			var c0 := _clear_init()
			hero._start_attack(i)
			while hero.state == Hero.State.ATTACK:
				await get_tree().physics_frame
				_clear_track(c0)
			rows.append("%s hit %d %-10s %s" % [set_name, i + 1, hero.combo_entries()[i], _clear_text(c0)])
	# the whole sword combo chained 1-2-3-1 (each click at the chain time): the moves
	# blend into each other, so the blade must clear the shield across the joins too
	t.attack_set = "sword"
	hero.apply_anim_choices()
	await _reset()
	hero.combat_time = 5.0
	hero.visual.set_combat_idle(true, true)
	hero.visual.set_weapon_drawn(true)
	await _secs(0.3)
	var cc := _clear_init()
	hero._start_attack(0)
	var hits := 1
	while hero.state == Hero.State.ATTACK:
		if hits < 4 and hero.state_time >= hero.attack_times(hero.combo_index)[1]:
			hero._buffer = &"attack"
			hero._buffer_age = 0.0
			hits += 1
		await get_tree().physics_frame
		_clear_track(cc)
	rows.append("sword combo 1-2-3-1 %s" % _clear_text(cc))
	await _reset()
	_press(&"block")
	await _ticks(2)
	var cb := _clear_init()
	for n in int(0.6 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		_clear_track(cb)
	hero.receive_hit(_monster_hit(mon, hero, true))
	for n in int(0.4 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		_clear_track(cb)
	_release(&"block")
	rows.append("block + recoil      %s" % _clear_text(cb))
	await _reset()
	hero.combat_time = 5.0
	hero.visual.set_weapon_drawn(true)
	await _secs(0.3)
	var cr := _clear_init()
	await _tap(&"dash")
	while hero.state != Hero.State.MOVE:
		await get_tree().physics_frame
		_clear_track(cr)
	rows.append("roll (sword drawn)  %s" % _clear_text(cr))
	for r in rows:
		print("[qa] move %s" % r)
	stats["moves.clearance (min gap m: blade-head, blade-body, sword-shield, shield-body, hand-head; foot slide m L/R)"] = rows


## Visual UAT (only with --qa-only=film --qa-film=<dir>): real-time gameplay sequences
## at the closest zoom, every rendered frame saved as <dir>/<seq>_<n>.png.
func _scn_film() -> void:
	var rig := get_tree().get_first_node_in_group("camera_rig")
	var t := Game.tuning
	for seq in _film_seqs:
		if not has_method("_film_" + seq):
			continue
		t.attack_set = "sword"
		hero.apply_anim_choices()
		await _reset(Vector3(0, 0, 1), false)
		rig.zoom_by(30.0)
		mon.global_position = Vector3(0, 0, 0.1)
		mon.facing_yaw = Hero.yaw_of(Vector3(0, 0, 1))
		mon.reset_physics_interpolation()
		hero.facing_yaw = 0.0
		hero.aim_override = mon.global_position
		hero.combat_time = 5.0
		hero.visual.set_weapon_drawn(true)
		await _secs(1.0)
		_forget_motion()
		_filming = true
		_film_frames(seq)
		await Callable(self, "_film_" + seq).call()
		_filming = false
		await _ticks(2)
		_cleanup_inputs()
	t.attack_set = "sword"
	hero.apply_anim_choices()


func _film_frames(seq: String) -> void:
	var n := 0
	while _filming:
		await RenderingServer.frame_post_draw
		if not _filming:
			break
		var img := get_viewport().get_texture().get_image()
		var w := img.get_width()
		var h := img.get_height()
		img = img.get_region(Rect2i(w / 2 - 320, h / 2 - 260, 640, 440))
		img.save_png(_film_dir.path_join("%s_%04d.png" % [seq, n]))
		n += 1


func _film_combat_jog() -> void:
	# combat stance on: jog left, stop, jog up-right, stop (sword should stay held out)
	mon.global_position = Vector3(-3.6, 0, -3.6)
	mon.reset_physics_interpolation()
	hero.combat_time = 8.0
	_press(&"move_left")
	await _secs(1.4)
	_release(&"move_left")
	await _secs(0.6)
	_press(&"move_right")
	_press(&"move_up")
	await _secs(1.2)
	_release(&"move_right")
	_release(&"move_up")
	await _secs(0.8)


func _film_roll_through() -> void:
	# standing monster: roll straight through it, then back through it
	hero.aim_override = Vector3(0, 0, -3)
	await _secs(0.3)
	await _tap(&"dash")
	await _secs(1.0)
	_press(&"move_down")
	await _ticks(1)
	await _tap(&"dash")
	_release(&"move_down")
	await _secs(1.0)


func _film_roll_attack() -> void:
	# attack pressed early in the roll: the roll finishes, then the swing (if still buffered)
	mon.global_position = Vector3(0, 0, -1.6)
	mon.reset_physics_interpolation()
	hero.aim_override = Vector3(0, 0, -3)
	await _secs(0.3)
	await _tap(&"dash")
	await _secs(0.18)
	await _tap(&"attack")
	await _secs(1.4)


func _film_block_still() -> void:
	# shield up while pressing a direction: the hero stands still; then a swipe hits the shield
	mon.global_position = Vector3(0, 0, -0.5)
	mon.reset_physics_interpolation()
	_press(&"block")
	await _secs(0.3)
	_press(&"move_right")
	await _secs(0.8)
	_release(&"move_right")
	mon.passive = false
	mon._attack_cd = 0.0
	await _secs(2.0)
	mon.passive = true
	_release(&"block")
	await _secs(0.5)


func _film_combo() -> void:
	for i in 3:
		await _tap(&"attack")
		await _secs(hero.attack_times(i)[1] - 0.02)
	await _secs(1.0)


func _film_punches() -> void:
	Game.tuning.attack_set = "unarmed"
	hero.apply_anim_choices()
	await _secs(0.5)
	for i in hero.combo_entries().size():
		await _tap(&"attack")
		await _secs(hero.attack_times(i)[1] - 0.02)
	await _secs(1.0)


func _film_roll_block() -> void:
	mon.global_position = Vector3(0, 0, -0.6)
	mon.facing_yaw = Hero.yaw_of(Vector3(0, 0, 1))
	mon.reset_physics_interpolation()
	hero.aim_override = Vector3(0, 0, -3)
	await _secs(0.3)
	await _tap(&"dash")  # through the monster
	await _secs(0.9)
	hero.aim_override = mon.global_position
	await _secs(0.3)
	_press(&"block")
	await _secs(0.4)
	mon.passive = false
	mon._attack_cd = 0.0
	await _secs(2.2)
	mon.passive = true
	_release(&"block")
	await _secs(0.6)


func _film_get_hit() -> void:
	hero.god_mode = true
	mon.passive = false
	mon._attack_cd = 0.0
	await _secs(2.0)
	mon.passive = true
	await _secs(0.8)


func _film_kill_respawn() -> void:
	mon.hp = 12.0
	for i in 3:
		await _tap(&"attack")
		await _secs(hero.attack_times(i)[1] - 0.02)
	await _secs(Game.tuning.monster_respawn_delay)
	await _secs(1.5)


func _film_monster_walk() -> void:
	mon.passive = false
	mon._attack_cd = 9.0
	_press(&"move_down")
	await _secs(1.2)
	_release(&"move_down")
	await _secs(0.8)
	_press(&"move_left")
	await _secs(0.9)
	_release(&"move_left")
	await _secs(1.0)
	mon.passive = true


func _film_chain_mix() -> void:
	# move -> attack -> roll cancel -> attack -> block -> release, fast
	_press(&"move_right")
	await _secs(0.5)
	await _tap(&"attack")
	await _secs(hero.attack_times(0)[1] + 0.02)
	await _tap(&"dash")
	_release(&"move_right")
	await _secs(0.35)
	hero.aim_override = mon.global_position
	await _tap(&"attack")
	await _secs(0.25)
	_press(&"block")
	await _secs(0.6)
	_release(&"block")
	await _tap(&"attack")
	await _secs(1.0)


## Debug (only with --qa-only=gaitprobe): foot height and world speed while running / chasing.
func _scn_gaitprobe() -> void:
	for jb: float in [0.6, 1.0]:
		Game.tuning.jog_blend = jb
		await _reset(Vector3(-3.5, 0, 2), true)
		_press(&"move_right")
		await _secs(0.5)
		var sp := await _stance_speed_of(hero, 1.0)
		_release(&"move_right")
		print("[qa] gait jog_blend %.1f: hero planted foot %.2f m/s at %.2f m/s" % [jb, sp, hero.velocity.length()])
	Game.tuning.jog_blend = 1.0
	await _reset(Vector3(-3, 0, 2), true)
	hero.combat_time = 0.0
	_press(&"move_right")
	var prev := [Vector3.ZERO, Vector3.ZERO]
	for n in 200:
		await get_tree().physics_frame
		var line := "hero v %.2f clip %s" % [hero.velocity.length(), hero.visual.current_clip()]
		for k in 2:
			var p := hero.visual.bone_world("LeftFoot" if k == 0 else "RightFoot")
			line += "  %s y %.3f spd %.2f" % ["L" if k == 0 else "R", p.y - hero.global_position.y, CombatMath.flat(p - prev[k]).length() * Engine.physics_ticks_per_second]
			prev[k] = p
		if n > 60 and n % 2 == 0:
			print("[qa] gait %s" % line)
	_release(&"move_right")
	await _reset(Vector3(3, 0, 3), false)
	mon.global_position = Vector3(-3, 0, -3)
	mon.reset_physics_interpolation()
	mon.passive = false
	mon._attack_cd = 99.0
	for n in 260:
		await get_tree().physics_frame
		var line := "mon %s v %.2f clip %s" % [Monster.State.keys()[mon.state], mon.velocity.length(), mon.visual.current_clip()]
		for k in 2:
			var p := mon.visual.bone_world("LeftFoot" if k == 0 else "RightFoot")
			line += "  %s y %.3f spd %.2f" % ["L" if k == 0 else "R", p.y - mon.global_position.y, CombatMath.flat(p - prev[k]).length() * Engine.physics_ticks_per_second]
			prev[k] = p
		if n > 60 and n % 2 == 0:
			print("[qa] gait %s" % line)
	mon.passive = true


func _stance_speed_of(a: Node3D, secs: float) -> float:
	var v: CharacterVisual = a.visual
	var samples := []
	var prev := [v.bone_world("LeftFoot"), v.bone_world("RightFoot")]
	for n in int(secs * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		for k in 2:
			var p := v.bone_world("LeftFoot" if k == 0 else "RightFoot")
			samples.append([p.y - a.global_position.y, CombatMath.flat(p - prev[k]).length() * Engine.physics_ticks_per_second])
			prev[k] = p
	samples.sort_custom(func(x, y): return x[0] < y[0])
	var tot := 0.0
	var cnt := maxi(samples.size() / 4, 1)
	for k in cnt:
		tot += samples[k][1]
	return tot / cnt


## Debug (only with --qa-only=jogprobe): sword hand and tip in hero space (x right,
## y up, z forward) while idle and jogging, calm and in the combat stance.
func _scn_jogprobe() -> void:
	for mode in ["combat idle", "combat jog", "combat walk", "calm jog"]:
		await _reset(Vector3(2, 0, 2))
		hero.combat_time = 0.0 if mode.begins_with("calm") else 20.0
		hero.visual.set_combat_idle(not mode.begins_with("calm"), true)
		hero.visual.set_weapon_drawn(true)
		var dir: StringName = &"move_left"
		if mode.ends_with("jog") or mode.ends_with("walk"):
			_press(dir)
		if mode.ends_with("walk"):
			Game.tuning.move_speed = 1.2
		await _secs(0.6)
		var hmin := Vector3(9, 9, 9)
		var hmax := -hmin
		var tmin := hmin
		var tmax := -hmin
		for n in 120:
			await get_tree().physics_frame
			var inv := hero.global_transform.affine_inverse()
			var hand := inv * hero.visual.bone_world("RightHand")
			var bl := hero.visual.blade_world()
			var tip := inv * bl[1] if bl.size() > 1 else Vector3.ZERO
			hand.z = -hand.z
			tip.z = -tip.z
			hmin = hmin.min(hand)
			hmax = hmax.max(hand)
			tmin = tmin.min(tip)
			tmax = tmax.max(tip)
		print("[qa] jogprobe %-12s hand x %.2f..%.2f y %.2f..%.2f fwd %.2f..%.2f | tip x %.2f..%.2f y %.2f..%.2f fwd %.2f..%.2f" % [mode,
			hmin.x, hmax.x, hmin.y, hmax.y, hmin.z, hmax.z, tmin.x, tmax.x, tmin.y, tmax.y, tmin.z, tmax.z])
		_release(dir)
		Game.tuning.move_speed = 3.0
		await _secs(0.3)


## Debug / regression (only with --qa-only=rollthrough): rolls into and through the
## monster (straight through, glancing, edge) from point blank and 1.5 m, monster standing
## and chasing. Logs the monster's push, the hero's exit jump and where the hero ends up.
func _scn_rollthrough() -> void:
	var tick := 1.0 / Engine.physics_ticks_per_second
	var worst_push := 0.0
	var worst_jump := 0.0
	for chase in [false, true]:
		for lat: float in [0.0, 0.3, 0.55]:
			for d: float in [0.7, 1.5]:
				await _reset(Vector3(lat, 0, d), false)
				mon.global_position = Vector3.ZERO
				mon.facing_yaw = 0.0
				mon.reset_physics_interpolation()
				if chase:
					mon.passive = false
					mon._attack_cd = 99.0
					mon._set_state(Monster.State.CHASE)
				await _ticks(1)
				_forget_motion()
				var m0 := mon.global_position
				var h0 := hero.global_position
				var mprev := m0
				var hprev := h0
				var m_step := 0.0
				var m_path := 0.0
				var m_push := 0.0
				var jump := 0.0
				var apart_t := -1.0
				var ended := -1.0
				await _tap(&"dash")
				for n in int(1.2 / tick):
					await get_tree().physics_frame
					var ms := CombatMath.flat(mon.global_position - mprev).length()
					# a step the monster didn't walk itself (its velocity ~0) is a shove
					if mon.velocity.length() < 0.01:
						m_push += ms
					m_step = maxf(m_step, ms)
					m_path += ms
					mprev = mon.global_position
					var hs := CombatMath.flat(hero.global_position - hprev).length()
					hprev = hero.global_position
					if hero.state != Hero.State.DASH:
						if ended < 0.0:
							ended = n * tick
						jump = maxf(jump, hs)
						var gap := CombatMath.flat(hero.global_position - mon.global_position).length() - (Hero.RADIUS + Monster.RADIUS)
						if gap >= -0.005 and apart_t < 0.0:
							apart_t = n * tick - ended
				var push := m_push
				var far_side := (hero.global_position.z - mon.global_position.z) < 0.0
				var travelled := CombatMath.flat(hero.global_position - h0).length()
				print("[qa] rollthrough %s lat %.2f from %.1f m: monster %s %.3f m (path %.2f), hero travelled %.2f, far side %s, max hero step after %.3f, apart %.2f s after the roll" % [
					"chasing" if chase else "standing", lat, d, "shoved", push, m_path, travelled, far_side, jump, apart_t])
				worst_push = maxf(worst_push, push)
				worst_jump = maxf(worst_jump, jump)
				mon.passive = true
	_stat("rollthrough.worst_monster_shove", snappedf(worst_push, 0.001))
	_stat("rollthrough.worst_hero_step_after", snappedf(worst_jump, 0.001))


## Debug (only with --qa-only=sinkprobe): monster ankle height through hurt, attack, death.
func _scn_sinkprobe() -> void:
	for what in ["hurt", "hurt_running", "attack", "death"]:
		await _reset(Vector3(0, 0, 1), false)
		mon.global_position = Vector3(0, 0, -0.3)
		mon.reset_physics_interpolation()
		if what == "hurt_running":
			mon.passive = false
			mon._attack_cd = 99.0
			mon.global_position = Vector3(-3, 0, -3)
			mon.reset_physics_interpolation()
			await _secs(1.0)
		if what == "attack":
			await _start_swipe(hero, mon, cam, Vector3(0, 0, -0.9))
		else:
			var h := HitInfo.new()
			h.attacker = hero
			h.source_pos = hero.global_position
			h.raw_damage = 9999.0 if what == "death" else 1.0
			h.knock_dir = CombatMath.flat(mon.global_position - hero.global_position).normalized()
			h.knockback = 4.0
			h.stagger = 0.4
			mon.take_hit(h)
		var low := 9.0
		var at := ""
		for n in 150:
			await get_tree().physics_frame
			for bn in ["LeftFoot", "RightFoot"]:
				var y := mon.visual.bone_world(bn).y - mon.global_position.y
				if y < low:
					low = y
					at = "%s %s t%.2f clip %s ct%.2f xf %.2f/%.2f" % [bn, Monster.State.keys()[mon.state], mon.state_time, mon.visual.current_clip(), mon.visual.current_time(), mon.visual._xf_t, mon.visual._xf_dur]
		print("[qa] sinkprobe %s: lowest ankle %.3f at %s" % [what, low, at])
		mon.passive = true


## Calibration (only with --qa-only=gaitcal): each gait clip played in place at rate 1;
## the planted foot's speed backward = the ground speed the clip's feet match at rate 1.
func _scn_gaitcal() -> void:
	await _reset(Vector3(0, 0, 1), true)
	hero.set_physics_process(false)
	hero.set_process(false)
	mon.set_physics_process(false)
	for spec in [[hero, 1.0, "hero walk"], [hero, 2.0, "hero run"], [hero, 1.6, "hero jog 1.6"], [mon, 1.0, "monster walk"], [mon, 2.0, "monster run"]]:
		var a: Node3D = spec[0]
		var v: CharacterVisual = a.visual
		v.locomote(float(spec[1]), 1.0, 0.0)
		await _secs(1.0)
		var samples := [[], []]
		var prev := [v.bone_world("LeftFoot"), v.bone_world("RightFoot")]
		for n in 360:
			await get_tree().physics_frame
			for k in 2:
				var p := v.bone_world("LeftFoot" if k == 0 else "RightFoot")
				samples[k].append([p.y - a.global_position.y, CombatMath.flat(p - prev[k]).length() * Engine.physics_ticks_per_second])
				prev[k] = p
		var out := ""
		for k in 2:
			var miny := 9.0
			for sm in samples[k]:
				miny = minf(miny, sm[0])
			var tot := 0.0
			var cnt := 0
			for sm in samples[k]:
				if sm[0] < miny + 0.012:
					tot += sm[1]
					cnt += 1
			out += " %s stance speed %.2f m/s (%d samples, min y %.3f)" % ["L" if k == 0 else "R", tot / maxf(cnt, 1), cnt, miny]
		print("[qa] gaitcal %s gait_scale %.3f:%s" % [spec[2], v.gait_scale(clampi(int(round(float(spec[1]))), 0, 2)), out])
	hero.set_physics_process(true)
	hero.set_process(true)
	mon.set_physics_process(true)


## Debug (only with --qa-only=moveprobe): hero-space (x right, y up, z forward) traces.
func _scn_moveprobe() -> void:
	for i in 3:
		await _reset()
		hero.combat_time = 5.0
		hero.visual.set_weapon_drawn(true)
		await _secs(0.3)
		print("[qa] probe attack %d speed %.2f times %s lunge d %.2f t %.2f" % [i, hero._clip_speed(i), hero.attack_times(i), hero._arr(&"lunge_distance", i), hero._arr(&"lunge_time", i)])
		hero._start_attack(i)
		while hero.state == Hero.State.ATTACK:
			await get_tree().physics_frame
			_probe_line("cut%d st%.3f" % [i + 1, hero.state_time])
	await _reset()
	hero.combat_time = 5.0
	hero.visual.set_weapon_drawn(true)
	await _secs(0.3)
	await _tap(&"dash")
	while hero.state == Hero.State.DASH:
		await get_tree().physics_frame
		_probe_line("roll st%.3f" % hero.state_time)


func _probe_line(tag: String) -> void:
	var v := hero.visual
	var inv := hero.global_transform.affine_inverse()
	var f := func(p: Vector3) -> String:
		var l := inv * p
		return "(%.2f %.2f %.2f)" % [l.x, l.y, -l.z]
	var hc := v.bone_world("Head").lerp(v.bone_world("head_end"), 0.5)
	var bl := v.blade_world()
	var sd := v.shield_disc()
	print("[qa] %s ct%.3f head %s r%.2f hips %s spine %s rh %s tip %s lh %s shield %s lf %s rf %s" % [tag, v.current_time(), f.call(hc),
		v.bone_world("Head").distance_to(v.bone_world("head_end")) * 0.5, f.call(v.bone_world("Hips")), f.call(v.bone_world("Spine")),
		f.call(v.bone_world("RightHand")), f.call(bl[1]) if bl.size() == 2 else "-", f.call(v.bone_world("LeftHand")),
		f.call(sd[0]) if not sd.is_empty() else "-", f.call(v.bone_world("LeftFoot")), f.call(v.bone_world("RightFoot"))])


func _clear_init() -> Dictionary:
	var v := hero.visual
	return {"bh": 9.0, "bb": 9.0, "bs": 9.0, "sb": 9.0, "hh": 9.0, "slide": [0.0, 0.0], "at": {},
		"feet": [v.bone_world("LeftFoot"), v.bone_world("RightFoot")], "base": _foot_base[hero.get_instance_id()]}


func _clear_track(c: Dictionary) -> void:
	var v := hero.visual
	var ha := v.bone_world("Head")
	var hb := v.bone_world("head_end")
	var hc := ha.lerp(hb, 0.5)
	var hr := ha.distance_to(hb) * 0.5
	var hips := v.bone_world("Hips")
	var chest := v.bone_world("Spine")
	var ct := v.current_time()
	var sd := v.shield_disc()
	if v.weapon_drawn:
		var bl := v.blade_world()
		if bl.size() == 2:
			_clear_min(c, "bh", Hitbox.seg_seg_dist(bl[0], bl[1], hc, hc) - hr, ct)
			_clear_min(c, "bb", Hitbox.seg_seg_dist(bl[0], bl[1], hips, chest) - TORSO_R, ct)
			if not sd.is_empty():
				# the whole sword, grip to tip, against the shield disc
				_clear_min(c, "bs", float(Hitbox.seg_disc(v.bone_world("RightHand"), bl[1], sd[0], sd[1], sd[2])[0]), ct)
	else:
		# put away on the back (e.g. for a roll): only the head can run into it
		var sw := v.sword_world()
		if sw.size() == 2:
			_clear_min(c, "bh", Hitbox.seg_seg_dist(sw[0], sw[1], hc, hc) - hr, ct)
	if not sd.is_empty():
		_clear_min(c, "sb", Hitbox.seg_seg_dist(sd[0], sd[0], hips, chest) - TORSO_R, ct)
		if bool(c.get("verbose", false)):
			var inv := hero.global_transform.affine_inverse()
			var lp: Vector3 = inv * (sd[0] as Vector3)
			var hp: Vector3 = inv * hips
			print("[qa] clr ct%.3f st%.3f shield (%.2f %.2f %.2f) hips (%.2f %.2f %.2f) sb %.3f" % [ct, hero.state_time, lp.x, lp.y, -lp.z, hp.x, hp.y, -hp.z, Hitbox.seg_seg_dist(sd[0], sd[0], hips, chest) - TORSO_R])
	for hn in ["RightHand", "LeftHand"]:
		_clear_min(c, "hh", v.bone_world(hn).distance_to(hc) - hr, ct)
	for k in 2:
		var p := v.bone_world("LeftFoot" if k == 0 else "RightFoot")
		var planted := p.y - hero.global_position.y < float(c.base[k]) + 0.025
		if planted:
			var sl := CombatMath.flat(p - c.feet[k]).length()
			if sl > c.slide[k]:
				c.slide[k] = sl
				c.at["slide%d" % k] = "%s@%.2f" % [String(hero.visual.current_clip()), ct]
		else:
			c.feet[k] = p
		if not planted:
			c.feet[k] = p


func _clear_min(c: Dictionary, k: String, d: float, ct: float) -> void:
	if d < c[k]:
		c[k] = d
		c.at[k] = ct


func _clear_text(c: Dictionary) -> String:
	return "blade-head %+.2f@%.2f  blade-body %+.2f@%.2f  sword-shield %+.2f@%.2f  shield-body %+.2f@%.2f  hand-head %+.2f@%.2f  foot slide %.2f (%s) / %.2f (%s)" % [
		c.bh, c.at.get("bh", -1.0), c.bb, c.at.get("bb", -1.0), c.bs, c.at.get("bs", -1.0), c.sb, c.at.get("sb", -1.0),
		c.hh, c.at.get("hh", -1.0), c.slide[0], c.at.get("slide0", "-"), c.slide[1], c.at.get("slide1", "-")]


## Debug: bone trace around a few transitions.
func _scn_probe() -> void:
	monitor_on = false
	var anim := hero.visual.anim_player.get_animation(&"shield_block")
	for ti in anim.get_track_count():
		if anim.track_get_type(ti) == Animation.TYPE_POSITION_3D:
			var vals := []
			for tt in [0.0, 0.05, 0.083, 0.1, 0.12, 0.2, 0.26]:
				vals.append("%.3f:%s" % [tt, (anim.position_track_interpolate(ti, tt) as Vector3).snapped(Vector3.ONE * 0.001)])
			print("[qa] block pos track %s: %s" % [anim.track_get_path(ti), vals])
	var sk := hero.visual.skeleton
	var hb := sk.find_bone("Hips")
	print("[qa] skeleton path %s, hips rest %s, motion scale %s, global scale %s" % [hero.visual.anim_player.get_node(hero.visual.anim_player.root_node).get_path_to(sk), sk.get_bone_rest(hb).origin, sk.motion_scale, sk.global_basis.get_scale()])
	await _reset()
	_calm(hero)
	await _secs(0.5)
	for n in 8:
		if n == 2:
			await _tap(&"attack")
		await get_tree().physics_frame
		var v := hero.visual
		var hc := v.bone_world("Head").lerp(v.bone_world("head_end"), 0.5)
		var hr := v.bone_world("Head").distance_to(v.bone_world("head_end")) * 0.5
		var sd := v.shield_disc()
		print("[qa] calm>attack %d st %s t%.3f clip %s head_r %.3f shield-head %.3f lhand-head %.3f lhand %s head %s" % [n, Hero.State.keys()[hero.state], hero.state_time,
			v.current_clip(), hr, (sd[0] as Vector3).distance_to(hc), v.bone_world("LeftHand").distance_to(hc),
			(hero.global_transform.affine_inverse() * v.bone_world("LeftHand")).snapped(Vector3.ONE * 0.01), (hero.global_transform.affine_inverse() * hc).snapped(Vector3.ONE * 0.01)])
	for case in []:
		await _reset(Vector3(0, 0, 1), true)
		var a: Node3D = mon if case.contains("monster") else hero
		if a == mon:
			mon.global_position = Vector3(0, 0, -3)
			mon.reset_physics_interpolation()
		await _secs(0.5)
		var lines := []
		for n in 24:
			if n == 4:
				match case:
					"loco>block":
						_press(&"block")
					"block>attack":
						pass
					"idle>walk(monster)":
						mon._set_state(Monster.State.CHASE)
					"move>attack":
						hero._start_attack(0)
			if case == "block>attack" and n == 0:
				_press(&"block")
			if case == "block>attack" and n == 2:
				pass
			await get_tree().physics_frame
			if case == "block>attack" and n == 3:
				await _secs(0.4)
				await _tap(&"attack")
			var v: CharacterVisual = a.visual
			var lp: Vector3 = a.global_transform.affine_inverse() * v.bone_world("LeftFoot")
			var hp: Vector3 = a.global_transform.affine_inverse() * v.bone_world("Hips")
			lines.append("%2d st %s t%.3f clip %s ct %.3f real %s/%s mode %s  hips %s lfoot %s" % [n, (Hero.State.keys()[hero.state] if a == hero else Monster.State.keys()[mon.state]),
				(hero.state_time if a == hero else mon.state_time), v.current_clip(), v.current_time(),
				snappedf(float(v.tree.get("parameters/act0/current_position")), 0.001), snappedf(float(v.tree.get("parameters/act1/current_position")), 0.001),
				v.tree.get("parameters/mode/current_state"), hp.snapped(Vector3.ONE * 0.001), lp.snapped(Vector3.ONE * 0.001)])
		_release(&"block")
		print("[qa] probe %s\n  %s" % [case, "\n  ".join(PackedStringArray(lines))])
	monitor_on = true


## Every move into every other move, both attack sets; the monitor watches for pops.
func _scn_transitions() -> void:
	var t := Game.tuning
	var stance := t.combat_stance_time
	for set_name in ["sword", "unarmed"]:
		t.attack_set = set_name
		hero.apply_anim_choices()
		# calm -> draw + full combo on the monster -> combat idle -> calm + sheath
		t.combat_stance_time = 1.0
		await _reset(Vector3(0, 0, 1), false)
		mon.global_position = Vector3(0, 0, -0.1)
		mon.reset_physics_interpolation()
		hero.aim_override = mon.global_position
		_calm(hero)
		await _secs(0.4)
		_forget_motion()
		await _tap(&"attack")
		for i in hero.combo_entries().size():
			await _until_hero_state([Hero.State.ATTACK], 1.0)
			while hero.state == Hero.State.ATTACK and hero.combo_index == i and hero.state_time < hero.attack_times(i)[1] - 0.05:
				await get_tree().physics_frame
			if i < hero.combo_entries().size() - 1:
				await _tap(&"attack")
		await _until_hero_free()
		await _secs(t.combat_stance_time + 1.2)
		if hero.visual.weapon_drawn:
			_find("bug", "hero", "%s: sword not put away after the combat stance ran out" % set_name, _hctx())
		t.combat_stance_time = stance
		# roll-cancel every hit, early (wind-up) and late (recovery)
		for i in hero.combo_entries().size():
			for late: bool in [false, true]:
				await _reset()
				hero._start_attack(i)
				var times := hero.attack_times(i)
				var c := hero.visual.clip(hero._slash_clip(i))
				var at: float = 0.04 if not late else (float(c.get("hit_end", 0.0)) - float(c.get("start", 0.0))) / hero._clip_speed(i) + 0.03
				while hero.state == Hero.State.ATTACK and hero.state_time < at:
					await get_tree().physics_frame
				await _tap(&"dash")
				await _until_hero_free(2.0)
		# block -> attack (held) -> back to block -> release ; move -> attack -> move-cancel
		await _reset()
		_press(&"block")
		await _secs(0.4)
		await _tap(&"attack")
		await _secs(0.9)
		_release(&"block")
		await _secs(0.3)
		_press(&"move_right")
		await _secs(0.4)
		await _tap(&"attack")
		await _secs(0.8)
		_release(&"move_right")
		# roll -> attack pressed late in the roll (starts as it ends) ; hurt -> roll ; block + move keys
		await _reset()
		await _tap(&"dash")
		while hero.state == Hero.State.DASH and hero.state_time < t.dash_duration + t.dash_recovery - 0.1:
			await get_tree().physics_frame
		await _tap(&"attack")
		await _until_hero_free()
		hero.receive_hit(_monster_hit(mon, hero))
		while hero.state == Hero.State.HURT and hero.state_time < hero._hurt_time * 0.65:
			await get_tree().physics_frame
		await _tap(&"dash")
		await _until_hero_free()
		hero._iframes = 0.0
		_press(&"block")
		_press(&"move_left")
		await _secs(0.6)
		_release(&"move_left")
		_press(&"move_up")
		await _secs(0.4)
		_release(&"move_up")
		_release(&"block")
		await _secs(0.3)
		# hits taken in each state
		for st in ["idle", "attack", "block"]:
			await _reset()
			if st == "attack":
				hero._start_attack(0)
				await _secs(0.08)
			elif st == "block":
				_press(&"block")
				await _secs(0.3)
			hero.receive_hit(_monster_hit(mon, hero, st == "block"))
			await _secs(0.6)
			_release(&"block")
	t.attack_set = "sword"
	hero.apply_anim_choices()


## Input timing grid: press each input at 10 points through each state and check the
## outcome against the cancel rules (README "Cancels").
func _scn_inputs() -> void:
	var t := Game.tuning
	var tick := 1.0 / Engine.physics_ticks_per_second
	var eaten := 0
	var illegal := 0
	var trials := 0
	for i in [0, 1, 2]:
		var times := hero.attack_times(i)
		var c := hero.visual.clip(hero._slash_clip(i))
		var sp := hero._clip_speed(i)
		var a_start := (float(c.hit_start) - float(c.get("start", 0.0))) / sp
		var a_end := (float(c.hit_end) - float(c.get("start", 0.0))) / sp
		for inp in ["attack", "dash", "block"]:
			for k in 10:
				var at := times[3] * (k + 0.5) / 10.0
				await _reset()
				hero._start_attack(i)
				while hero.state == Hero.State.ATTACK and hero.state_time < at:
					await get_tree().physics_frame
				if hero.state != Hero.State.ATTACK:
					continue
				var pressed_at := hero.state_time
				var expect_t := -1.0  # attack-state time when the input should take effect (-1 = never)
				var alt_t := -1.0  # a second time that is also right (a press on a window's edge)
				var edge_drop := false  # on a window's edge, the press may also rightly be dropped
				var expect_state := Hero.State.ATTACK
				match inp:
					"attack":
						expect_state = Hero.State.ATTACK
						var when := maxf(pressed_at, times[1])
						# a press before the chain tick is held until it (hero._chain_pending), however early
						var held := pressed_at < times[1]
						expect_t = when if (held or when - pressed_at <= t.input_buffer_time) and when < times[3] else -1.0
					"dash":
						expect_state = Hero.State.DASH
						var read_at := pressed_at + tick  # the hero reads the press on its next tick
						var when2 := read_at if (read_at < a_start - tick * 0.5 or read_at > a_end) else a_end + tick
						expect_t = when2 if when2 - pressed_at <= t.input_buffer_time else -1.0
						# read within two ticks of the window opening: the hero's clip time and
						# this state time can round to either side of it, so a dash right away and
						# a dash after the window are both right
						if absf(read_at - a_start) <= 2.0 * tick:
							var late := a_end + tick
							var now := read_at
							expect_t = now
							alt_t = late if late - pressed_at <= t.input_buffer_time else -1.0
							edge_drop = alt_t < 0.0  # after the window it is too old: dropped
					"block":
						expect_state = Hero.State.BLOCK
						expect_t = maxf(pressed_at, times[1])
				if inp == "block":
					_press(&"block")
				else:
					_press(StringName(inp))
				var got_t := -1.0
				var got := -1
				var combo0 := hero.combo_index
				for n in int(0.7 / tick):
					await get_tree().physics_frame
					if n == 1 and inp != "block":
						_release(StringName(inp))
					var changed := hero.state != Hero.State.ATTACK or hero.combo_index != combo0
					if changed:
						got = hero.state
						got_t = pressed_at + (n + 1) * tick
						break
				_release(&"block")
				trials += 1
				var desc := "hit %d, %s pressed at %.2f s (window %.2f-%.2f, chain %.2f, end %.2f)" % [i + 1, inp, pressed_at, a_start, a_end, times[1], times[3]]
				if alt_t >= 0.0 and got == expect_state and absf(got_t - alt_t) <= 3.0 * tick:
					expect_t = alt_t
				if edge_drop and got != expect_state:
					expect_t = -1.0
				if expect_t < 0.0:
					if got == expect_state and got_t < times[3] - tick:
						illegal += 1
						_find("bug", "inputs", "%s acted on outside its window" % inp, desc + " -> at %.2f" % got_t)
				else:
					if got != expect_state:
						eaten += 1
						_find("bug", "inputs", "%s press was eaten" % inp, desc + " -> got %s" % (Hero.State.keys()[got] if got >= 0 else "nothing"))
					elif got_t > expect_t + 3.0 * tick:
						_find("bug", "inputs", "%s acted on late" % inp, desc + " -> at %.2f, expected %.2f" % [got_t, expect_t])
					elif got_t < expect_t - 3.0 * tick:
						illegal += 1
						_find("bug", "inputs", "%s acted on too early" % inp, desc + " -> at %.2f, expected %.2f" % [got_t, expect_t])
	# other states: block, roll, hurt
	for inp in ["attack", "dash", "release"]:
		await _reset()
		_press(&"block")
		await _secs(0.3)
		if inp == "release":
			_release(&"block")
		else:
			_press(StringName(inp))
		await _ticks(3)
		if inp != "release":
			_release(StringName(inp))
		var want: int = {"attack": Hero.State.ATTACK, "dash": Hero.State.DASH, "release": Hero.State.MOVE}[inp]
		trials += 1
		if hero.state != want:
			_find("bug", "inputs", "from BLOCK, %s did not act" % inp, _hctx())
		_release(&"block")
	for k in 10:
		await _reset()
		var d0 := hero.global_position
		await _tap(&"dash")
		var dur := t.dash_duration + t.dash_recovery
		var at2 := dur * (k + 0.5) / 10.0
		while hero.state == Hero.State.DASH and hero.state_time < at2:
			await get_tree().physics_frame
		var p0 := hero.state_time
		await _tap(&"attack")
		var acted := false
		var roll_len := -1.0
		for n in int(0.6 / tick):
			if hero.state != Hero.State.DASH and roll_len < 0.0:
				roll_len = CombatMath.flat(hero.global_position - d0).length()
			if hero.state == Hero.State.ATTACK:
				acted = true
				break
			await get_tree().physics_frame
		# the roll is never cut short: an attack waits for its end (if still buffered)
		var cut := acted and roll_len >= 0.0 and roll_len < t.dash_distance - 0.15
		trials += 1
		var should := dur - p0 <= t.input_buffer_time
		if should and not acted:
			_find("bug", "inputs", "attack pressed late in the roll was eaten", "pressed at %.2f s of the roll" % p0)
		if acted and dur - p0 > t.input_buffer_time + tick * 3.0:
			_find("bug", "inputs", "attack pressed early in the roll still fired (should be dropped)", "pressed at %.2f s of the roll" % p0)
		if cut:
			_find("bug", "inputs", "an attack cut the roll short", "pressed at %.2f s, roll covered %.2f m" % [p0, roll_len])
		await _until_hero_free()
	for k in 6:
		await _reset()
		hero.receive_hit(_monster_hit(mon, hero))
		var at3 := hero._hurt_time * (k + 0.5) / 6.0
		while hero.state == Hero.State.HURT and hero.state_time < at3:
			await get_tree().physics_frame
		var p1 := hero.state_time
		var hurt_t := hero._hurt_time
		await _tap(&"dash")
		var rolled := false
		var roll_at := -1.0
		for n in int(0.6 / tick):
			if hero.state == Hero.State.DASH:
				rolled = true
				break
			await get_tree().physics_frame
		trials += 1
		var should2 := maxf(p1, hurt_t * 0.6) - p1 <= t.input_buffer_time
		if should2 != rolled:
			_find("bug", "inputs", "roll out of hurt: %s" % ("eaten" if should2 else "too early"), "pressed at %.2f of %.2f s hurt" % [p1, hurt_t])
		await _until_hero_free()
	# mashing: attack every 3 ticks for 3 s -> combo order 0,1,2,0,... never repeats an index
	await _reset(Vector3(0, 0, 1), false)
	mon.global_position = Vector3(0, 0, -0.2)
	mon.reset_physics_interpolation()
	hero.aim_override = mon.global_position
	var order := []
	var prev_t := 99.0
	var prev_state := -1
	for n in int(3.0 / tick):
		if n % 3 == 0:
			_press(&"attack")
		elif n % 3 == 1:
			_release(&"attack")
		await get_tree().physics_frame
		if hero.state == Hero.State.ATTACK and (prev_state != Hero.State.ATTACK or hero.state_time < prev_t):
			order.append(hero.combo_index)
		prev_state = hero.state
		prev_t = hero.state_time
	_release(&"attack")
	var bad_order := false
	for j in range(1, order.size()):
		if order[j] != (order[j - 1] + 1) % 3 and order[j] != 0:
			bad_order = true
	if bad_order:
		_find("bug", "inputs", "mashing attack breaks the combo order", str(order))
	_stat("inputs.mash_order", str(order))
	await _until_hero_free()
	# block + attack held together, inputs during hit stop, inputs while dead
	await _reset(Vector3(0, 0, 1), false)
	mon.global_position = Vector3(0, 0, -0.2)
	mon.reset_physics_interpolation()
	hero.aim_override = mon.global_position
	_press(&"block")
	var saw := {}
	for n in int(2.5 / tick):
		if n % 4 == 0:
			_press(&"attack")
		elif n % 4 == 1:
			_release(&"attack")
		await get_tree().physics_frame
		saw[hero.state] = true
	_release(&"block")
	_release(&"attack")
	if not (saw.has(Hero.State.ATTACK) and saw.has(Hero.State.BLOCK)):
		_find("bug", "inputs", "holding block while mashing attack does not alternate", str(saw.keys()))
	await _reset()
	hero.god_mode = false
	hero.hp = 1.0
	hero.receive_hit(_monster_hit(mon, hero))
	await _secs(0.2)
	for a in ["attack", "dash", "block", "move_right"]:
		await _tap(StringName(a))
	await _secs(0.3)
	if hero.state != Hero.State.DEAD:
		_find("bug", "inputs", "inputs revive / move a dead hero", _hctx())
	_mute = 1000
	Game.restart()
	await _secs(0.5)
	await _bind_after_restart()
	_calibrate_feet()
	_stat("inputs.trials", trials)
	_stat("inputs.eaten", eaten)
	_stat("inputs.illegal", illegal)


## Real monster swipes at a blocking hero: 3 spots along the swipe x 8 facings x near/far.
## Result vs an independent check of the hand's path against the shield and the body.
func _scn_block_matrix() -> void:
	var t := Game.tuning
	var mdir := Vector3(0, 0, -1)
	var hand_r := float(AssetConfig.get_value("monster", "hand_hitbox_radius", 0.12))
	var rows := []
	var mismatches := 0
	for dist: float in [0.75, 1.0]:
		for side: float in [-25.0, 0.0, 25.0]:
			var row := "d%.2f %+3.0f:" % [dist, side]
			for turn: int in [0, 45, 90, 135, 180, 225, 270, 315]:
				await _reset(Vector3(0, 0, 1), false)
				var pos := mdir.rotated(Vector3.UP, deg_to_rad(side)) * dist
				await _start_swipe(hero, mon, cam, pos)
				var face := (-pos).normalized().rotated(Vector3.UP, deg_to_rad(float(turn)))
				hero.facing_yaw = Hero.yaw_of(face)
				hero.aim_override = hero.global_position + face * 2.0
				hero.reset_physics_interpolation()
				hero._enter_block()
				_press(&"block")
				_forget_motion()
				_swipe_hits = 0
				var results: Array[StringName] = []
				var at_hit := {}  # the angle to the monster when the game decided (it keeps lunging after)
				var cb := func(r: StringName) -> void:
					results.append(r)
					at_hit["off"] = rad_to_deg(hero.forward().angle_to(CombatMath.flat(mon.global_position - hero.global_position).normalized()))
				mon.attack_landed.connect(cb)
				var first_disc := -1
				var first_body := -1
				var n := 0
				for k in 4 * Engine.physics_ticks_per_second:
					await get_tree().physics_frame
					if mon.state == Monster.State.ATTACK and mon._hand_active():
						var hs := mon.visual.hand_segment()
						var sd := hero.visual.shield_disc()
						var cap: Array = hero.hurt_capsule()
						var dd: float = Hitbox.seg_disc(hs[0], hs[1], sd[0], sd[1], sd[2])[0]
						var db := Hitbox.seg_seg_dist(hs[0], hs[1], cap[0], cap[1]) - float(cap[2])
						if dd <= hand_r and first_disc < 0:
							first_disc = n
						if db <= hand_r and first_body < 0:
							first_body = n
						n += 1
					if mon.state == Monster.State.RECOVERY or mon.state == Monster.State.CHASE:
						break
				mon.attack_landed.disconnect(cb)
				_release(&"block")
				TimeManager.clear_all()
				var res := "hit" if results.has(&"hit") else ("blocked" if results.has(&"blocked") else "miss")
				# what touched is from the hand's path; blocked or hit is from the block arc
				var off: float = at_hit.get("off", 0.0)
				var truth := "miss"
				if first_disc >= 0 or first_body >= 0:
					truth = "blocked" if off <= t.block_arc_deg * 0.5 else "hit"
				row += " %3d:%s" % [turn, res.left(1).to_upper() + ("" if res == truth else "!")]
				if res != truth:
					mismatches += 1
					# the sweep tests between ticks too, so "truth" can miss a touch it found: only a
					# blocked / hit result on the wrong side of the arc is a bug
					var sev := "info" if res == "miss" or truth == "miss" else "bug"
					_find(sev, "block", "swipe result differs from the hand's path (%s vs %s)" % [res, truth],
							"dist %.2f side %+.0f turn %d: %.0f deg off at the hit, disc tick %d, body tick %d" % [dist, side, turn, off, first_disc, first_body])
			rows.append(row)
			print("[qa] block %s" % row)
	stats["block_matrix"] = rows
	_stat("block.mismatches", mismatches)


## The roll: i-frames at both ends, ending inside the monster, walls and corners, buffer.
func _scn_roll() -> void:
	var t := Game.tuning
	var tick := 1.0 / Engine.physics_ticks_per_second
	# i-frames at the first tick and just past the roll
	await _reset()
	await _tap(&"dash")
	await _until_hero_state([Hero.State.DASH], 0.2)
	var r0 := hero.receive_hit(_monster_hit(mon, hero))
	if r0 != &"evaded":
		_find("bug", "roll", "hit on the first tick of the roll is not evaded", str(r0))
	while hero.state == Hero.State.DASH and hero.state_time < t.dash_duration + 0.02:
		await get_tree().physics_frame
	var r1 := hero.receive_hit(_monster_hit(mon, hero))
	if r1 != &"evaded":
		_find("bug", "roll", "hit at the end of the roll is not evaded", str(r1))
	await _until_hero_free()
	await _reset()
	await _tap(&"dash")
	while hero.state == Hero.State.DASH and hero.state_time < t.dash_duration + 0.05:
		await get_tree().physics_frame
	if hero.state == Hero.State.DASH:
		var r2 := hero.receive_hit(_monster_hit(mon, hero))
		if r2 == &"hit":
			_find("design", "roll", "the last %.2f s of the roll animation (recovery) can be hit" % (t.dash_recovery - 0.03), "roll %.2f + recovery %.2f s, i-frames end at %.2f s" % [t.dash_duration, t.dash_recovery, t.dash_duration + 0.03])
	await _until_hero_free()
	# rolling into / through the monster from several distances
	for d: float in [0.5, 0.8, 1.0, 1.3, 1.6]:
		await _reset(Vector3(0, 0, d), false)
		mon.global_position = Vector3.ZERO
		mon.reset_physics_interpolation()
		mon.set_physics_process(true)
		await _ticks(2)
		_forget_motion()
		var start := hero.global_position
		await _tap(&"dash")  # no move input: rolls along the facing, -Z, straight at the monster
		var max_step := 0.0
		var after := 0
		var prev := hero.global_position
		var overlap_ticks := 0
		for n in int(0.9 / tick):
			await get_tree().physics_frame
			var step := hero.global_position.distance_to(prev)
			prev = hero.global_position
			if hero.state != Hero.State.DASH:
				after += 1
				max_step = maxf(max_step, step)
				var gap := CombatMath.flat(hero.global_position - mon.global_position).length() - (Hero.RADIUS + Monster.RADIUS)
				if gap < -0.03:
					overlap_ticks += 1
		var travelled := CombatMath.flat(hero.global_position - start).length()
		print("[qa] roll into monster from %.1f m: travelled %.2f m, max step after the roll %.3f m, overlap ticks after %d" % [d, travelled, max_step, overlap_ticks])
		if max_step > 0.06:
			_find("glitch", "roll", "hero gets shoved out of the monster after a roll that ends inside it", "from %.1f m: %.3f m in one tick" % [d, max_step], max_step)
		# ending inside is allowed (Tera-style roll through); the hero must ease out within 0.5 s
		if overlap_ticks * tick > 0.5:
			_find("glitch", "roll", "after a roll that ends inside the monster the hero stays inside > 0.5 s", "from %.1f m: %.2f s" % [d, overlap_ticks * tick], overlap_ticks)
	# walls and corners
	var lim := t.arena_half_extent - Hero.RADIUS
	for spot: Array in [[Vector3(lim - 0.2, 0, 0), Vector3(1, 0, 0)], [Vector3(lim - 0.3, 0, lim - 0.3), Vector3(1, 0, 1).normalized()], [Vector3(lim - 0.1, 0, 0), Vector3(0, 0, 1)]]:
		await _reset(spot[0])
		hero.facing_yaw = Hero.yaw_of(spot[1])
		await _ticks(1)
		_forget_motion()
		await _tap(&"dash")
		await _until_hero_free()
		var p: Vector3 = hero.global_position
		if absf(p.x) > lim + 0.01 or absf(p.z) > lim + 0.01:
			_find("bug", "roll", "rolled out of the arena", str(p))
	# a roll pressed just before the cooldown ends is buffered
	await _reset()
	await _tap(&"dash")
	await _until_hero_free()
	while hero._dash_cd > 0.15:
		await get_tree().physics_frame
	await _tap(&"dash")
	var ok: bool = await _until_hero_state([Hero.State.DASH], 0.25)
	if not ok:
		_find("bug", "roll", "a roll pressed 0.15 s before the cooldown ends is lost", "buffer %.2f s" % t.input_buffer_time)
	await _until_hero_free()
	# length without input = facing; with diagonal input
	for diag: bool in [false, true]:
		await _reset()
		if diag:
			_press(&"move_right")
			_press(&"move_up")
			await _ticks(3)
		var s := hero.global_position
		await _tap(&"dash")
		await _until_hero_state([Hero.State.DASH], 0.2)
		while hero.state == Hero.State.DASH:
			await get_tree().physics_frame
		_release(&"move_right")
		_release(&"move_up")
		var dd := CombatMath.flat(hero.global_position - s).length()
		_stat("roll.distance_%s" % ("diagonal" if diag else "standing"), snappedf(dd, 0.01))
		if absf(dd - t.dash_distance) > 0.35:
			_find("bug", "roll", "roll length off", "%.2f m vs %.2f m (%s)" % [dd, t.dash_distance, "diagonal" if diag else "standing"])


## Each sword cut / punch against a still monster at 12 angles x 3 distances: hits where
## the blade touches the body, no hit where it doesn't, and where it passes through
## the body outside its hit window ("ghost pass").
func _scn_hits() -> void:
	var t := Game.tuning
	var summary := []
	for set_name in ["sword", "unarmed"]:
		t.attack_set = set_name
		hero.apply_anim_choices()
		for i in hero.combo_entries().size():
			var hits := 0
			var ghost := 0
			var cells := 0
			for dist: float in [0.72, 0.9, 1.15]:
				for ang in range(0, 360, 30):
					await _reset(Vector3.ZERO, false)
					var mp := Vector3(0, 0, -dist).rotated(Vector3.UP, deg_to_rad(float(ang)))
					mon.global_position = mp
					mon.facing_yaw = Hero.yaw_of(-mp)
					mon.reset_physics_interpolation()
					mon.set_physics_process(false)
					hero.facing_yaw = 0.0
					hero.aim_override = Vector3(0, 0, -3)
					await _ticks(3)
					_forget_motion()
					var hp0 := mon.hp
					hero._start_attack(i)
					var touched_active := false
					var touched_idle := false
					var max_inside := 0.0
					var prev_sh := []
					var prev_cap := []
					while hero.state == Hero.State.ATTACK:
						await get_tree().physics_frame
						var sh := hero.hit_shape()
						if sh.is_empty():
							continue
						var cap: Array = mon.hurt_capsule()
						var d := Hitbox.seg_seg_dist(sh[0], sh[1], cap[0], cap[1]) - float(cap[2]) - float(sh[2])
						var act := hero._blade_active(i)
						# the blade moves up to ~0.4 m a tick: the truth is the swept blade, as in the game
						# (against the body where it was before this tick too: the hit itself can shift it)
						for cp: Array in [cap, prev_cap]:
							if act and not prev_sh.is_empty() and not cp.is_empty() and Hitbox.sweep(prev_sh[0], prev_sh[1], sh[0], sh[1], float(sh[2]), cp[0], cp[1], cp[2]) != null:
								touched_active = true
						prev_sh = sh
						prev_cap = cap
						if d < 0.0:
							if act:
								touched_active = true
							elif d < -0.08:
								touched_idle = true
								max_inside = maxf(max_inside, -d)
					TimeManager.clear_all()
					var hit := mon.hp < hp0
					cells += 1
					hits += int(hit)
					var nm := "%s hit %d (%s)" % [set_name, i + 1, hero.combo_entries()[i]]
					if hit and not touched_active:
						_find("bug", "hits", "%s: damage without the blade touching the body" % nm, "angle %d dist %.2f" % [ang, dist])
					if touched_active and not hit:
						_find("bug", "hits", "%s: blade touched the body in its hit window but no hit" % nm, "angle %d dist %.2f" % [ang, dist])
					if touched_idle and not hit:
						ghost += 1
						_find("design", "hits", "%s: blade visibly passes through the monster outside its hit window, no damage" % nm, "angle %d dist %.2f, %.2f m deep" % [ang, dist, max_inside], max_inside)
			mon.set_physics_process(true)
			summary.append("%s hit %d: %d/%d cells hit, %d ghost passes" % [set_name, i + 1, hits, cells, ghost])
	t.attack_set = "sword"
	hero.apply_anim_choices()
	stats["hits.summary"] = summary
	for s in summary:
		print("[qa] %s" % s)
	# stagger lock: the hero attacks non-stop for 12 s; can the monster ever act?
	await _reset(Vector3(0, 0, 1), false)
	mon.global_position = Vector3(0, 0, -0.2)
	mon.reset_physics_interpolation()
	mon.passive = false
	var hurt_t := 0.0
	var windups := 0
	var prev_state := mon.state
	var tick := 1.0 / Engine.physics_ticks_per_second
	for n in int(12.0 / tick):
		hero.aim_override = mon.global_position
		if n % 6 == 0:
			_press(&"attack")
		elif n % 6 == 1:
			_release(&"attack")
		var to := CombatMath.flat(mon.global_position - hero.global_position)
		var far := to.length() > 1.0
		if far:
			_press(&"move_up")  # just to get closer; direction comes from the aim
		else:
			_release(&"move_up")
		await get_tree().physics_frame
		if mon.state == Monster.State.HURT:
			hurt_t += tick
		if mon.state == Monster.State.WINDUP and prev_state != Monster.State.WINDUP:
			windups += 1
		prev_state = mon.state
		if mon.state == Monster.State.DEAD:
			mon.respawn()
			mon.global_position = hero.global_position + hero.forward() * 0.9
	_release(&"attack")
	_release(&"move_up")
	_stat("hits.stagger_lock_hurt_fraction", snappedf(hurt_t / 12.0, 0.01))
	_stat("hits.stagger_lock_monster_windups", windups)
	if windups == 0:
		_find("design", "monster", "can be stun-locked: hero attacking non-stop keeps it from ever attacking", "%.0f%% of 12 s in HURT" % (hurt_t / 12.0 * 100.0))
	# the combo counter resets after a pause (1.6 s after the last hit)
	await _until_hero_free()
	await _secs(2.2)
	if hero.combo_count != 0:
		_find("bug", "hud", "combo counter does not reset after a pause", str(hero.combo_count))
	# killing blow: no more damage while dead, respawn immune
	await _reset(Vector3(0, 0, 1), false)
	mon.global_position = Vector3(0, 0, -0.1)
	mon.reset_physics_interpolation()
	hero.aim_override = mon.global_position
	mon.hp = 5.0
	_m_prev_hp = mon.hp
	await _tap(&"attack")
	await _until_hero_free()
	if mon.state != Monster.State.DEAD:
		_find("bug", "monster", "a 5 HP monster survived a hit", _hctx())
	for n in 4:
		await _tap(&"attack")
		await _until_hero_free()


## Does the floor warning match where the swipe really hits? An idle hero on a grid
## around the monster: hit outside the warning = bug; inside but never hit = slack.
func _scn_telegraph() -> void:
	var mat := mon.telegraph.material_override as ShaderMaterial
	var reach := float(mat.get_shader_parameter("reach"))
	var arc := float(mat.get_shader_parameter("arc_deg"))
	var rot := rad_to_deg(mon.telegraph.rotation.y)
	var in_hit := 0
	var in_miss := 0
	var out_hit := 0
	var rows := []
	for ang in range(-90, 91, 15):
		var row := "%+4d:" % ang
		for dist: float in [0.7, 0.85, 1.0, 1.15, 1.3, 1.5, 1.7]:
			await _reset(Vector3(0, 0, 1), false)
			var pos := Vector3(0, 0, -dist).rotated(Vector3.UP, deg_to_rad(float(ang)))
			await _start_swipe(hero, mon, cam, pos)
			hero.global_position = pos
			hero.reset_physics_interpolation()
			_forget_motion()
			var results: Array[StringName] = []
			var cb := func(r: StringName) -> void: results.append(r)
			mon.attack_landed.connect(cb)
			# the warning as it is drawn when the swipe starts (the wind-up turns the
			# monster, and its warning with it, toward the hero)
			for n in 240:
				if mon.state != Monster.State.WINDUP:
					break
				await get_tree().physics_frame
			var o := mon.global_position
			var tele_yaw := rad_to_deg(mon.telegraph.global_rotation.y)
			await _until_swipe_done(mon)
			mon.attack_landed.disconnect(cb)
			var hit := results.has(&"hit")
			var local := pos - o
			var a := rad_to_deg(atan2(-local.x, -local.z)) - tele_yaw  # yaw 0 = -Z
			a = wrapf(a, -180.0, 180.0)
			var inside := local.length() <= reach and absf(a) <= arc * 0.5
			row += " %s" % ("X" if hit and inside else ("o" if inside else ("!" if hit else ".")))
			if hit and not inside:
				out_hit += 1
				_find("bug", "telegraph", "hit from outside the floor warning", "angle %+d dist %.1f (warning reach %.2f arc %.0f)" % [ang, dist, reach, arc])
			elif inside and not hit:
				in_miss += 1
			elif inside and hit:
				in_hit += 1
		rows.append(row)
		print("[qa] tele %s" % row)
	stats["telegraph.grid (X hit inside, o miss inside, ! hit outside, . miss outside; cols 0.5..1.7 m)"] = rows
	_stat("telegraph.inside_hit", in_hit)
	_stat("telegraph.inside_miss", in_miss)
	_stat("telegraph.outside_hit", out_hit)
	if in_miss > (in_hit + in_miss) * 0.25:
		_find("design", "telegraph", "the floor warning is noticeably bigger than where the swipe hits", "%d of %d warned spots are never hit" % [in_miss, in_hit + in_miss])


## Monster AI: corners, behind, circling.
func _scn_ai() -> void:
	var t := Game.tuning
	var lim := t.arena_half_extent - Hero.RADIUS - 0.05
	var tick := 1.0 / Engine.physics_ticks_per_second
	for corner: Vector3 in [Vector3(lim, 0, lim), Vector3(-lim, 0, lim), Vector3(lim, 0, -lim), Vector3(-lim, 0, -lim)]:
		await _reset(corner, false)
		mon.global_position = Vector3.ZERO
		mon.reset_physics_interpolation()
		mon.passive = false
		_forget_motion()
		var first := -1.0
		for n in int(6.0 / tick):
			await get_tree().physics_frame
			if mon.state == Monster.State.WINDUP:
				first = n * tick
				break
		if first < 0.0:
			_find("bug", "monster", "never attacks a hero standing in a corner", str(corner))
		else:
			print("[qa] corner %s: first wind-up after %.2f s" % [corner, first])
		await _until_swipe_done(mon)
	# hero close behind the monster
	await _reset(Vector3(0, 0, 0.9), false)
	mon.global_position = Vector3.ZERO
	mon.facing_yaw = 0.0  # faces -Z, the hero is at +Z: right behind it
	mon.reset_physics_interpolation()
	mon.passive = false
	mon._set_state(Monster.State.CHASE)
	_forget_motion()
	var w := -1.0
	for n in int(4.0 / tick):
		await get_tree().physics_frame
		if mon.state == Monster.State.WINDUP:
			w = n * tick
			break
	_stat("ai.turn_and_attack_from_behind_s", snappedf(w, 0.01))
	if w < 0.0:
		_find("bug", "monster", "never turns to attack a hero right behind it", "")
	await _until_swipe_done(mon)
	# circling the monster at close range for 6 s (god mode): jitter is checked by the monitor
	await _reset(Vector3(0, 0, 1.4), false)
	mon.global_position = Vector3.ZERO
	mon.reset_physics_interpolation()
	mon.passive = false
	_forget_motion()
	var hits_taken := 0
	var hp0 := hero.hp
	var ang := 0.0
	for n in int(6.0 / tick):
		ang += tick * 1.6
		var want := mon.global_position + Vector3(sin(ang), 0, cos(ang)) * 1.4
		var dir := CombatMath.flat(want - hero.global_position)
		hero.move_input = Vector3.ZERO
		# steer with real inputs: pick the screen keys closest to the wanted direction
		var rig := get_tree().get_first_node_in_group("camera_rig")
		var r: Vector3 = rig.ground_right()
		var u: Vector3 = rig.ground_up()
		var x := dir.dot(r)
		var y := dir.dot(u)
		for a in ["move_left", "move_right", "move_up", "move_down"]:
			_release(StringName(a))
		if dir.length() > 0.05:
			if x > 0.1:
				_press(&"move_right")
			elif x < -0.1:
				_press(&"move_left")
			if y > 0.1:
				_press(&"move_up")
			elif y < -0.1:
				_press(&"move_down")
		await get_tree().physics_frame
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		_release(StringName(a))
	await _until_swipe_done(mon)


## Death in each state, what follows, and a clean restart.
func _scn_death() -> void:
	var t := Game.tuning
	for st in ["idle", "attack", "block", "walk"]:
		await _reset(Vector3(0, 0, 1), false)
		mon.global_position = Vector3(0, 0, -0.4)
		mon.reset_physics_interpolation()
		hero.god_mode = false
		hero.hp = 1.0
		_h_prev_hp = 1.0
		match st:
			"attack":
				hero._start_attack(1)
				await _secs(0.1)
			"block":
				_press(&"block")
				await _secs(0.25)
				hero.guard_meter = 0.0  # or the meter takes the hit and no HP is lost
			"walk":
				_press(&"move_right")
				await _secs(0.3)
		var r := hero.receive_hit(_monster_hit(mon, hero, st == "block"))
		_release(&"block")
		_release(&"move_right")
		if hero.state != Hero.State.DEAD:
			_find("bug", "death", "a 1 HP hero survived a hit while %s" % st, str(r))
			continue
		var c := hero.visual.current_clip()
		if c != &"death":
			_find("bug", "death", "death animation not playing (%s)" % st, str(c))
		mon.passive = false
		var windups := 0
		for n in int(3.0 * Engine.physics_ticks_per_second):
			await get_tree().physics_frame
			if mon.state == Monster.State.WINDUP and mon.state_time < 0.01:
				windups += 1
		if windups > 0:
			_find("design", "death", "the monster keeps attacking the dead hero", "%d wind-ups in 3 s" % windups)
		if Engine.time_scale < 0.999:
			_find("bug", "death", "time scale still slowed 3 s after death", "%.2f" % Engine.time_scale)
		Game.restart()
		await _secs(0.6)
		await _bind_after_restart()
		_calibrate_feet()
		var ok := hero.hp == hero.max_hp and hero.state == Hero.State.MOVE and mon.hp == mon.max_hp and is_equal_approx(Engine.time_scale, 1.0) and hero.combo_count == 0
		if not ok:
			_find("bug", "death", "restart is not clean (%s)" % st, "hero hp %.0f state %s, monster hp %.0f, time %.2f" % [hero.hp, Hero.State.keys()[hero.state], mon.hp, Engine.time_scale])


## The same short fight at different frame rates: outcomes must match.
func _scn_fps() -> void:
	var results := {}
	for fps: int in [60, 20, 30, 144, 0]:
		Engine.max_fps = fps
		var out := []
		# roll length
		await _reset()
		var s := hero.global_position
		await _tap(&"dash")
		await _until_hero_free()
		out.append(snappedf(CombatMath.flat(hero.global_position - s).length(), 0.02))
		# full combo on a still monster: number of hits
		await _reset(Vector3(0, 0, 1), false)
		mon.global_position = Vector3(0, 0, -0.1)
		mon.reset_physics_interpolation()
		mon.set_physics_process(false)
		hero.aim_override = mon.global_position
		var hits0 := [0]
		var cb := func(_h: HitInfo) -> void: hits0[0] += 1
		mon.damaged.connect(cb)
		await _tap(&"attack")
		for i in 3:
			await _until_hero_state([Hero.State.ATTACK], 1.0)
			while hero.state == Hero.State.ATTACK and hero.combo_index == i and hero.state_time < hero.attack_times(i)[1]:
				await get_tree().physics_frame
			if i < 2:
				await _tap(&"attack")
		await _until_hero_free()
		mon.damaged.disconnect(cb)
		mon.set_physics_process(true)
		out.append(hits0[0])
		# one swipe at a blocking hero facing it
		await _reset(Vector3(0, 0, 1), false)
		await _start_swipe(hero, mon, cam, Vector3(0, 0, -0.85))
		hero.facing_yaw = Hero.yaw_of(-hero.global_position)
		hero.aim_override = mon.global_position
		_forget_motion()
		hero._enter_block()
		_press(&"block")
		var res: Array[StringName] = []
		var cb2 := func(r: StringName) -> void: res.append(r)
		mon.attack_landed.connect(cb2)
		await _until_swipe_done(mon)
		mon.attack_landed.disconnect(cb2)
		_release(&"block")
		out.append(String(res[0]) if not res.is_empty() else "none")
		results[fps] = out
		print("[qa] fps %d: roll %.2f m, combo hits %d, swipe at block: %s" % [fps, out[0], out[1], out[2]])
	Engine.max_fps = 0
	var base: Array = results[60]
	for fps in results:
		if str(results[fps]) != str(base):
			_find("bug", "fps", "outcome differs at %d fps" % fps, "%s vs 60 fps %s" % [results[fps], base])
	stats["fps.outcomes (roll m, combo hits, swipe at block)"] = results


## Autopilot soak with the monitor on; memory / node counts sampled every 30 s.
func _scn_soak() -> void:
	await _reset(Vector3(0, 0, 1), false)
	mon.passive = false
	var ap: Node = load("res://scripts/core/benchmark.gd").new()
	ap.set("measure", false)
	add_child(ap)
	var samples := await _sample_for(_soak_s)
	ap.queue_free()
	await _ticks(2)
	stats["soak.samples (s, nodes, orphans, objects, static MB)"] = samples
	_check_growth(samples, "soak")


## Random input for a while, god mode off (dies and restarts).
func _scn_monkey() -> void:
	await _reset(Vector3(0, 0, 1), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var deaths := 0
	var tick := 1.0 / Engine.physics_ticks_per_second
	var end_ms := Time.get_ticks_msec() + int(_monkey_s * 1000.0)
	var samples := []
	var next_sample := 0
	var start_ms := Time.get_ticks_msec()
	var dead_t := 0.0
	while Time.get_ticks_msec() < end_ms:
		if not is_instance_valid(hero):
			await _bind_after_restart()
			_calibrate_feet()
		hero.god_mode = false
		mon.passive = false
		if rng.randf() < 0.08:
			for a in ["move_left", "move_right", "move_up", "move_down"]:
				_release(StringName(a))
			for a in ["move_left", "move_right", "move_up", "move_down"]:
				if rng.randf() < 0.3:
					_press(StringName(a))
		if rng.randf() < 0.05:
			_press(&"attack")
		else:
			_release(&"attack")
		if rng.randf() < 0.015:
			_press(&"dash")
		else:
			_release(&"dash")
		if rng.randf() < 0.02:
			if Input.is_action_pressed("block"):
				_release(&"block")
			else:
				_press(&"block")
		if rng.randf() < 0.05:
			hero.aim_override = mon.global_position if rng.randf() < 0.6 else Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		await get_tree().physics_frame
		if is_instance_valid(hero) and hero.state == Hero.State.DEAD:
			dead_t += tick
			if dead_t > 1.5:
				deaths += 1
				dead_t = 0.0
				_cleanup_inputs()
				Game.restart()
				await _secs(0.3)
				await _bind_after_restart()
				_calibrate_feet()
		var el := (Time.get_ticks_msec() - start_ms) / 1000.0
		if el >= next_sample:
			samples.append(_mem_sample(el))
			next_sample += 30
	_cleanup_inputs()
	_stat("monkey.deaths", deaths)
	stats["monkey.samples (s, nodes, orphans, objects, static MB)"] = samples
	_check_growth(samples, "monkey")


func _sample_for(secs: float) -> Array:
	var samples := []
	var start := Time.get_ticks_msec()
	var next := 0.0
	while Time.get_ticks_msec() - start < secs * 1000.0:
		await get_tree().physics_frame
		if not is_instance_valid(hero):
			await _bind_after_restart()
		var el := (Time.get_ticks_msec() - start) / 1000.0
		if el >= next:
			samples.append(_mem_sample(el))
			next += 30.0
	return samples


func _mem_sample(el: float) -> Array:
	return [int(el), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_COUNT)), snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1)]


func _check_growth(samples: Array, what: String) -> void:
	if samples.size() < 4:
		return
	var a: Array = samples[1]
	var b: Array = samples[samples.size() - 1]
	if int(b[1]) > int(a[1]) + 50:
		_find("bug", "stability", "%s: node count keeps growing" % what, "%d -> %d" % [a[1], b[1]])
	if int(b[2]) > int(a[2]) + 20:
		_find("bug", "stability", "%s: orphan nodes keep growing" % what, "%d -> %d" % [a[2], b[2]])
	if float(b[4]) > float(a[4]) * 1.25 + 8.0:
		_find("bug", "stability", "%s: memory keeps growing" % what, "%.1f -> %.1f MB" % [a[4], b[4]])


# ============================================================================ report
func _report() -> void:
	var order := {"bug": 0, "glitch": 1, "design": 2, "info": 3}
	var keys := findings.keys()
	keys.sort_custom(func(x, y):
		var fx: Dictionary = findings[x]
		var fy: Dictionary = findings[y]
		if order[fx.sev] != order[fy.sev]:
			return order[fx.sev] < order[fy.sev]
		return x < y)
	var lines := ["ChibiValley QA run  %s" % Time.get_datetime_string_from_system(), ""]
	var bugs := 0
	for k in keys:
		var f: Dictionary = findings[k]
		if f.sev == "bug":
			bugs += 1
		lines.append("%-6s x%-4d %s  [%s]  worst: %s" % [String(f.sev).to_upper(), f.count, k, ",".join(PackedStringArray(f.scenarios.keys())), f.detail])
	lines.append("")
	for s in stats:
		lines.append("%s: %s" % [s, stats[s]])
	var txt := "\n".join(PackedStringArray(lines))
	var fa := FileAccess.open("res://qa_last.txt", FileAccess.WRITE)
	if fa:
		fa.store_string(txt)
	print(txt)
	print("[qa] done: %d finding(s), %d bug(s)" % [findings.size(), bugs])
	get_tree().quit(1 if bugs > 0 else 0)
