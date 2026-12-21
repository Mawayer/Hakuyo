class_name ShioriCompanion
extends CharacterBody3D
## Shiori — AI follower healer spirit for Dungeon 1 (Tide Cave) and arena (--shiori / N).
## Follows Deliverables/design/shiori-follower/design.md (LOCKED §7):
##   - Model: shrine_maiden.glb (9k tris, 4 clips: idle_float, glide_follow, cast_heal, cast_cleanse).
##   - Follows a slot behind the hero (never backs away from him), slides along walls,
##     keep-out / telegraph avoidance / dash delay / spirit-blink when far or stuck.
##   - Cooldown-only strict priority queue:
##       1. Emergency Mend (+40% max HP at <= 35% hero HP, 0.45 s cast, 20 s CD; pre-empts Tide Mend)
##       2. Purify Cleanse (removes status_burn if hero > 35% HP, 0.50 s cast, 6 s CD)
##       3. Tide Mend (+12% max HP at < 70% hero HP, 0.65 s cast, 3.0 s CD from cast start)
##       4. Spirit Knit (+18% self Spirit HP at < 60% Spirit when hero >= 70% or OOC, 0.60 s cast, 6 s CD)
##   - Spirit Tether HP (= hero.max_hp), max 2 attackers (enforced on Monster), Boss 1 stays on hero,
##     hit interrupts cast without spending CD (0.35 s flinch + 1.4 m evade step + 1.0 s i-frames),
##     0 Spirit -> 12.0 s Reforming lockout (untargetable, instant refill on room clear).
##   - Astra 33 polish (res://polish/): leaf motes on a landed heal, the 0-Spirit drift to the
##     fight's edge (body stays put, only the visual moves), the leaf return, off-screen speech.
##   - Single pooled ImmediateMesh for jade cast ring & tether arc (zero per-frame allocations).

signal spirit_changed(hp: float, max_hp: float)
signal state_changed(new_state: int)
signal cast_completed(kind: StringName, amount: float)
signal bark_posted(line: String)

enum State { FOLLOW, CASTING, FLINCH, DISPERSED }

const CFG_PATH := "res://config/shiori.cfg"
const RADIUS := 0.30
const CHEST_HEIGHT := 0.58
const JADE := Color("5ee89c")
const MINT := Color("8dffbe")
const SEAFOAM := Color("a6f5d4")
const SPIRIT_ANIMS := preload("res://polish/Spirit.res")
const EXIT_TIME := 1.20
const EXIT_DRIFT := 2.30
const EXIT_CREST := 0.37
const EXIT_LEAVES_AT := 0.53
const EXIT_FADE_AT := 0.67
const REFORM_TIME := 0.50
const REFORM_FADE := 0.37
const BARK_FADE := 0.28

const BARKS := {
	&"entry": "Stay in the lantern light. I'll keep your thread tied.",
	&"emergency": ["Hold your footing — I've got you!", "Not here. Breathe."],
	&"cleanse": "Ash off the skin.",
	&"hit": ["Behind you — pull them off!", "Careful, they're reaching me!"],
	&"roar_peel": "Thank you. Keep them on your rim.",
	&"dispersed": "My tether's slipping… hold for a moment!",
	&"reformed": "Back with you. Keep moving.",
	&"boss_entry": "Violet is borrowed shrine craft — block it. Red is older. Step clear.",
	&"boss_defeated": "He kept the sea-gate bell until the hunger stretched him… rest now.",
}

var cfg := {"movement": {}, "healing": {}, "defense": {}}
var state := State.FOLLOW
var state_time := 0.0
var facing_yaw := 0.0

var max_spirit := 100.0
var spirit_hp := 100.0
var defense := 1.0
var reform_left := 0.0
var under_attack_t := 0.0
var _iframes := 0.0
var _flinch_t := 0.0
var _evade_vel := Vector3.ZERO

## Cooldowns (s). Tide Mend CD starts when cast begins (exact 3.0 s metronome);
## if interrupted by a hit, the interrupted cast's cooldown is restored.
var emergency_cd := 0.0
var cleanse_cd := 0.0
var tide_cd := 0.0
var self_cd := 0.0

var cast_kind := &""  ## &"emergency", &"cleanse", &"tide", &"self"
var cast_time := 0.0
var cast_duration := 0.0
var _cast_prev_cd := 0.0  ## cooldown saved before cast started (restored on hit interrupt)

## Counters for automated verification (shiori_check.gd)
var casts_tide := 0
var casts_emergency := 0
var casts_cleanse := 0
var casts_self := 0
var blinks_count := 0
var interrupts_count := 0
var last_bark := ""

var _hero: Hero
var _arena: Node
var _move_vel := Vector3.ZERO
var _dash_delay_t := 0.0
var _stuck_t := 0.0
var _trail_dir := Vector3.ZERO  ## from the hero to her slot; turns only while he walks
var _hero_vel := Vector3.ZERO
var _hero_prev := Vector3.INF
var _slot_angle := 0.0  ## swing of the slot off the trail when a wall is in the way
var _pass_side := 0.0  ## side she passes the hero on (+1 / -1, 0 = not passing)
var _last_pos := Vector3.INF
var _gliding := false
var _last_hero_state := -1
var _bob_t := 0.0
var _flash := 0.0
var _bark_cds := {}
var _bark_next := {}  ## trigger -> index of the next line when a trigger has several
var _bark_timer := 0.0
var _bark_in_hud := false  ## the HUD shows the line while she is off screen
var _exit_t := -1.0  ## >= 0 while she drifts out at 0 Spirit
var _exit_offset := Vector3.ZERO  ## world XZ drift of the visual from the body
var _exit_leaves := 0
var _reform_t := -1.0  ## >= 0 while she fades back in
var _reform_pose := false

## Single pooled ImmediateMesh for Shiori's jade cast ring & tether arc (1 draw call).
var _fx_mesh := ImmediateMesh.new()
var _fx_node: MeshInstance3D
var _fx_mat := StandardMaterial3D.new()
var _fx_drawing := false
var _bark_label: Label3D

@onready var visual: CharacterVisual = $Visual
@onready var blob: MeshInstance3D = $BlobShadow


func _ready() -> void:
	add_to_group("shiori")
	collision_layer = 0  # never collides with Hero or Monsters
	collision_mask = 1   # solid terrain/walls only
	load_config()
	Game.tuning_reloaded.connect(load_config)
	_arena = get_tree().get_first_node_in_group("arena")
	_hero = get_tree().get_first_node_in_group("hero") as Hero
	if _hero:
		max_spirit = maxf(_hero.max_hp, 1.0)
		spirit_hp = max_spirit
		facing_yaw = _hero.facing_yaw
		rotation.y = facing_yaw
		_last_hero_state = _hero.state
	_build_fx()
	_build_bark_label()
	visual.set_dissolve_edge(SEAFOAM)
	if visual.has_anims():
		visual.add_clip_library(&"spirit", SPIRIT_ANIMS)
		visual.locomote(0.0, 1.0, 0.0)


func load_config() -> void:
	var cf := ConfigFile.new()
	if cf.load(CFG_PATH) != OK:
		return
	for sec in ["movement", "healing", "defense"]:
		var d := {}
		if cf.has_section(sec):
			for k in cf.get_section_keys(sec):
				d[k] = cf.get_value(sec, k)
		cfg[sec] = d
	defense = float(_d("defense", "defense", 1.0))


func _d(sec: String, key: String, fallback: float) -> float:
	return float((cfg.get(sec, {}) as Dictionary).get(key, fallback))


func hit_radius() -> float:
	return RADIUS


func hurt_capsule() -> Array:
	return visual.hurt_capsule(global_position, RADIUS)


func shield_disc() -> Array:
	return []


func can_be_targeted() -> bool:
	return state != State.DISPERSED and spirit_hp > 0.0


func cast_progress() -> float:
	if state != State.CASTING or cast_duration <= 0.001:
		return 0.0
	return clampf(cast_time / cast_duration, 0.0, 1.0)


func emergency_ready_frac() -> float:
	var full := maxf(_d("healing", "emergency_cd", 20.0), 0.1)
	return clampf(1.0 - emergency_cd / full, 0.0, 1.0)


func is_casting() -> bool:
	return state == State.CASTING


# ================================================================ loop
func _physics_process(delta: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group("hero") as Hero
	if _hero == null:
		return
	# Sync max_spirit with hero.max_hp on class switch / stat edits without resetting CDs or Spirit HP.
	if not is_equal_approx(max_spirit, _hero.max_hp):
		max_spirit = maxf(_hero.max_hp, 1.0)
		spirit_hp = minf(spirit_hp, max_spirit)
		spirit_changed.emit(spirit_hp, max_spirit)
	state_time += delta
	emergency_cd = maxf(emergency_cd - delta, 0.0)
	cleanse_cd = maxf(cleanse_cd - delta, 0.0)
	tide_cd = maxf(tide_cd - delta, 0.0)
	self_cd = maxf(self_cd - delta, 0.0)
	_iframes = maxf(_iframes - delta, 0.0)
	under_attack_t = maxf(under_attack_t - delta, 0.0)
	_dash_delay_t = maxf(_dash_delay_t - delta, 0.0)
	for k: StringName in _bark_cds.keys():
		var left := float(_bark_cds[k]) - delta
		if left <= 0.0:
			_bark_cds.erase(k)
		else:
			_bark_cds[k] = left
	if _bark_timer > 0.0:
		_bark_timer = maxf(_bark_timer - delta, 0.0)
		if _bark_label:
			_bark_label.visible = _bark_timer > 0.0 and not _bark_in_hud
			_bark_label.modulate.a = clampf(_bark_timer / BARK_FADE, 0.0, 1.0)
			_bark_label.outline_modulate.a = _bark_label.modulate.a

	# Delay chasing when hero starts a Dash or Rush (0.25 s) so she doesn't glide through enemies.
	if _hero.state in [Hero.State.DASH, Hero.State.RUSH] and not (_last_hero_state in [Hero.State.DASH, Hero.State.RUSH]):
		_dash_delay_t = _d("movement", "dash_chase_delay", 0.25)
	_last_hero_state = _hero.state
	_track_hero(delta)

	match state:
		State.FOLLOW:
			_tick_follow(delta)
			_try_start_cast()
		State.CASTING:
			_tick_casting(delta)
		State.FLINCH:
			_tick_flinch(delta)
		State.DISPERSED:
			_tick_dispersed(delta)

	velocity = _move_vel + _evade_vel
	if _evade_vel != Vector3.ZERO:
		_evade_vel = _evade_vel.move_toward(Vector3.ZERO, 18.0 * delta)
	if velocity != Vector3.ZERO:
		move_and_slide()
		var p := global_position
		if _arena and _arena.has_method("clamp_to_floor"):
			p = _arena.clamp_to_floor(p, RADIUS)
		p.y = 0.0
		global_position = p
	rotation.y = facing_yaw
	_update_visual(delta)
	_draw_cast_fx()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta / maxf(Game.tuning.flash_duration, 0.01), 0.0)
		visual.set_flash(_flash * Game.tuning.flash_scale)


# ================================================================ movement & steering
func _in_combat() -> bool:
	if _hero and _hero.in_combat():
		return true
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m and m.state != Monster.State.DEAD and m.is_in_combat():
			return true
	return false


## The hero's ground speed from where he actually went, and the trail direction, which follows
## it only while he walks: standing and turning to aim never swings her around him.
func _track_hero(delta: float) -> void:
	var p := CombatMath.flat(_hero.global_position)
	if _hero_prev == Vector3.INF or p.distance_to(_hero_prev) > 1.0:  # first tick, or he was moved
		_hero_vel = Vector3.ZERO
		_trail_dir = CombatMath.flat(-_hero.forward()).normalized()
		_slot_angle = 0.0
	else:
		_hero_vel = (p - _hero_prev) / maxf(delta, 0.001)
		if _hero_vel.length() > 0.4:
			var turn := _trail_dir.signed_angle_to(-_hero_vel.normalized(), Vector3.UP)
			var step := 3.0 * delta
			_trail_dir = _trail_dir.rotated(Vector3.UP, clampf(turn, -step, step)).normalized()
	_hero_prev = p


## Room left between `p` and the arena wall on each side (metres from her body to the stone).
func _wall_clearance(p: Vector3) -> float:
	if _arena == null or not _arena.has_method("half_extent"):
		return INF
	return float(_arena.call("half_extent")) - maxf(absf(p.x), absf(p.z))


func _enemy_distance(p: Vector3) -> float:
	var best := INF
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m and m.state != Monster.State.DEAD:
			best = minf(best, CombatMath.flat(p - m.global_position).length())
	return best


## A spot `radius` from the hero, `deg` off the trail; INF when a wall or pillar leaves less than
## `clear` metres there.
func _open_spot(radius: float, deg: float, clear: float) -> Vector3:
	var trail := _trail_dir if _trail_dir != Vector3.ZERO else CombatMath.flat(-_hero.forward()).normalized()
	var spot := CombatMath.flat(_hero.global_position) + trail.rotated(Vector3.UP, deg_to_rad(deg)) * radius
	if _wall_clearance(spot) < clear or spot.distance_to(CombatMath.flat(_clip_to_cover(_hero.global_position, spot))) > 0.05:
		return Vector3.INF
	return spot


## Where she wants to hover: behind the hero (the Duelist in combat: 45 degrees wider), swung
## along the wall when the rear spot is in the stone.
func _follow_slot(radius: float, in_c: bool) -> Vector3:
	var base := 45.0 if in_c and _hero.role == Hero.Role.SWORDSMAN else 0.0
	var clear := _d("movement", "wall_margin", 1.0) * 0.7
	var raw := CombatMath.flat(_hero.global_position) + _trail_dir.rotated(Vector3.UP, deg_to_rad(base)) * radius
	var held := raw
	if _arena and _arena.has_method("clamp_to_floor"):
		held = _arena.clamp_to_floor(raw, RADIUS + 0.15)
	held = CombatMath.flat(_clip_to_cover(_hero.global_position, held))
	if raw.distance_to(held) <= 0.6:
		_slot_angle = 0.0
		return held
	# keep the side already chosen while it stays open, so she never hops from one to the other
	if _slot_angle != 0.0:
		var same := _open_spot(radius, _slot_angle, clear)
		if same != Vector3.INF:
			return same
	for swing: float in [65.0, 95.0, 125.0]:
		var best := Vector3.INF
		for deg: float in [base + swing, base - swing]:
			var spot := _open_spot(radius, deg, clear)
			if spot != Vector3.INF and (best == Vector3.INF or _enemy_distance(spot) > _enemy_distance(best)):
				best = spot
				_slot_angle = deg
		if best != Vector3.INF:
			return best
	return held


## `v` with the part pushing into a nearby wall taken away, more the closer the wall is. A push
## straight into a wall or corner turns into a slide along it toward open floor.
func _slide_along_walls(v: Vector3) -> Vector3:
	var speed := v.length()
	if speed < 0.001:
		return v
	var margin := maxf(_d("movement", "wall_margin", 1.0) - RADIUS, 0.05)
	var walls: Array = []  # [inward normal, weight 0..1]
	if _arena and _arena.has_method("half_extent"):
		var lim := float(_arena.call("half_extent")) - RADIUS
		var p := global_position
		for side: Array in [[Vector3.LEFT, lim - p.x], [Vector3.RIGHT, lim + p.x],
				[Vector3.FORWARD, lim - p.z], [Vector3.BACK, lim + p.z]]:
			if float(side[1]) < margin:
				walls.append([side[0], clampf(1.0 - float(side[1]) / margin, 0.0, 1.0)])
	for i in get_slide_collision_count():
		var n := CombatMath.flat(get_slide_collision(i).get_normal())
		if n.length() > 0.5:
			walls.append([n.normalized(), 1.0])
	var out := v
	var blocked := Vector3.ZERO
	for wall: Array in walls:
		var n: Vector3 = wall[0]
		var into := out.dot(n)
		if into < 0.0:
			out -= n * into * float(wall[1])
			blocked += n
	if blocked != Vector3.ZERO and out.length() < 0.35 * speed:
		var along := blocked.normalized().cross(Vector3.UP)
		var open := -CombatMath.flat(global_position)  # toward the middle, away from corners
		var lean := along.dot(open)
		if absf(lean) < 0.1 and _hero:
			lean = along.dot(CombatMath.flat(global_position - _hero.global_position))
		if lean < 0.0:
			along = -along
		if walls.size() > 1 and open.length() > 0.5:
			along = open.normalized()
		out += along * speed
		out = out.limit_length(speed)
	return out


func _tick_follow(delta: float, speed_mult := 1.0) -> void:
	var in_c := _in_combat()
	var here := CombatMath.flat(global_position)
	var to_hero := CombatMath.flat(_hero.global_position - global_position)
	var dist := to_hero.length()

	# Hard leash Spirit-Blink catch-up
	var blink_lim := _d("movement", "blink_dist_combat", 13.5) if in_c else _d("movement", "blink_dist_ooc", 12.0)
	# Past the leash she only blinks when the hero is out of sight: in combat the leash needs
	# a blocked line (design: "only if LOS blocked"); out of combat distance alone is enough.
	var too_far := dist > blink_lim and (not in_c or _los_blocked())
	if too_far or _stuck_t >= _d("movement", "stuck_blink_time", 2.0):
		_spirit_blink()
		return

	var keepout := _d("movement", "keepout_radius", 2.8)
	var soft_sep := _d("movement", "enemy_soft_sep", 0.55)
	var band := "combat" if in_c else "follow"  # one ideal distance, held inside the stance's band
	var radius := clampf(_d("movement", "follow_ideal", 2.5),
			_d("movement", band + "_min", 2.0), _d("movement", band + "_max", 3.0))

	# 1. Telegraph / hazard ring avoidance (highest priority steering, active even while casting)
	var steer := _hazard_avoidance() * 2.5

	# 2. Enemy keep-out repulsion (only threats really close, plus soft body separation)
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m == null or m.state == Monster.State.DEAD:
			continue
		var away := CombatMath.flat(global_position - m.global_position)
		var ed := away.length()
		var dir := away / maxf(ed, 0.001) if ed > 0.01 else Vector3.BACK
		if ed < soft_sep + m.hit_radius():
			steer += dir * 2.2
		elif in_c and ed < keepout:
			steer += dir * clampf((keepout - ed) / keepout, 0.25, 1.5)

	# 3. The slot behind the hero, slowing as she arrives. Nothing here ever pushes her off him.
	var slot := _follow_slot(radius, in_c)
	var to_slot := slot - here
	var slot_dist := to_slot.length()
	var deadband := _d("movement", "slot_deadband", 0.35)
	var damp := clampf((slot_dist - deadband) / maxf(_d("movement", "arrive_radius", 1.6), 0.1), 0.0, 1.0)
	if _dash_delay_t <= 0.0 and damp > 0.0:
		var toward := to_slot / slot_dist
		var approaching := dist > 0.05 and _hero_vel.dot(-to_hero / dist) > 0.4
		if approaching:  # he walks at her: whatever the slot says, she does not retreat
			var back := -to_hero / dist
			toward -= back * maxf(toward.dot(back), 0.0)
		var pull := toward * damp
		# He stands (or walks) between her and the slot: pass beside him, not through his view.
		var yield_dist := _d("movement", "hero_yield_dist", 1.1)
		var along := to_slot / slot_dist
		var ahead := to_hero.dot(along)
		var off := to_hero - along * ahead
		var in_way := ahead > 0.0 and ahead < slot_dist and off.length() < yield_dist and dist < yield_dist * 2.0
		if in_way or (approaching and dist < yield_dist):
			var side := (_hero_vel if approaching else along).cross(Vector3.UP).normalized()
			if _pass_side == 0.0:
				var lean := -to_hero.dot(side)  # the side of his path she is already on
				if absf(lean) < 0.1:
					lean = 1.0 if _wall_clearance(here + side) >= _wall_clearance(here - side) else -1.0
				_pass_side = signf(lean)
			pull += side * _pass_side * 1.2
		else:
			_pass_side = 0.0
		steer += pull
	steer = _slide_along_walls(steer.limit_length(1.0))

	var base_speed := _d("movement", "speed_combat", 3.0) if in_c else _d("movement", "speed_idle", 2.4)
	if dist > _d("movement", "catchup_dist", 6.5):
		base_speed = _d("movement", "speed_catchup", 4.8)
	base_speed *= speed_mult

	var want := steer * base_speed
	if want.length() < 0.15:
		want = Vector3.ZERO
	_move_vel = _move_vel.move_toward(want, _d("movement", "accel", 12.0) * delta)

	# Stuck: trying to reach the slot and going nowhere, in or out of combat
	var moved := INF if _last_pos == Vector3.INF else here.distance_to(_last_pos) / maxf(delta, 0.001)
	_last_pos = here
	if speed_mult >= 1.0 and want.length() > 0.4 and moved < 0.2 and slot_dist > deadband + 0.5:
		_stuck_t += delta
	else:
		_stuck_t = 0.0

	# Face the hero while near her slot, slow or casting; else turn gently into the glide
	var look_dir := _move_vel
	if slot_dist < 1.0 or _move_vel.length() < 0.6 or state == State.CASTING:
		look_dir = to_hero
	if look_dir.length_squared() > 0.01:
		facing_yaw = rotate_toward(facing_yaw, Hero.yaw_of(look_dir), deg_to_rad(360.0) * delta)


func _hazard_avoidance() -> Vector3:
	var push := Vector3.ZERO
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m == null or m.state == Monster.State.DEAD:
			continue
		if m.has_method("active_hazard_rings"):
			for ring: Array in m.call("active_hazard_rings"):
				var c: Vector3 = ring[0]
				var r: float = float(ring[1]) + RADIUS + 0.35
				var away := CombatMath.flat(global_position - c)
				if away.length() < r:
					var d := away.normalized() if away.length() > 0.01 else Vector3.BACK
					push += d * 1.8
		elif m.is_attacking():
			var away := CombatMath.flat(global_position - m.global_position)
			if away.length() < 2.2:
				push += (away.normalized() if away.length() > 0.01 else Vector3.BACK) * 1.2
	return push


## True when a wall or pillar (physics layer 1) sits between Shiori's chest and the hero's chest.
func _los_blocked() -> bool:
	if _hero == null:
		return false
	var y := Vector3.UP * CHEST_HEIGHT
	var ray := PhysicsRayQueryParameters3D.create(global_position + y, _hero.global_position + y, 1)
	ray.hit_from_inside = true
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _spirit_blink() -> void:
	_stuck_t = 0.0
	blinks_count += 1
	var target_pos := _follow_anchor()
	Fx.ring(global_position, 1.0, JADE, 0.30)
	global_position = target_pos
	_move_vel = Vector3.ZERO
	_last_pos = Vector3.INF
	reset_physics_interpolation()
	Fx.ring(global_position, 1.1, JADE, 0.35)


## Where a blink or a reform puts her: the first open angle around the trail, 0.8 m off any wall
## and 1.2 m off any enemy.
func _follow_anchor() -> Vector3:
	var radius := _d("movement", "blink_behind_dist", 2.5)
	for deg: float in [0.0, 60.0, -60.0, 100.0, -100.0, 180.0]:
		var spot := _open_spot(radius, deg, 0.8)
		if spot != Vector3.INF and _enemy_distance(spot) >= 1.2:
			return spot
	var back := CombatMath.flat(_hero.global_position) + _trail_dir * radius  # all blocked
	if _arena and _arena.has_method("clamp_to_floor"):
		back = _arena.clamp_to_floor(back, RADIUS + 0.1)
	return back


## `to`, pulled back to just short of the first wall or pillar (layer 1) on the way from `from`.
## Three rays: the middle of her body and both sides.
func _clip_to_cover(from: Vector3, to: Vector3) -> Vector3:
	var path := CombatMath.flat(to - from)
	var length := path.length()
	if length < 0.01:
		return to
	var dir := path / length
	var side := dir.cross(Vector3.UP) * RADIUS
	var reach := length
	for off: Vector3 in [Vector3.ZERO, side, -side]:
		var a := from + off + Vector3.UP * CHEST_HEIGHT
		var ray := PhysicsRayQueryParameters3D.create(a, a + dir * (length + RADIUS), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			reach = minf(reach, maxf(CombatMath.flat((hit["position"] as Vector3) - a).length() - RADIUS - 0.05, 0.0))
	var out := from + dir * reach
	out.y = 0.0
	return out


# ================================================================ healing priority queue
func _try_start_cast() -> bool:
	if _hero == null or _hero.state == Hero.State.DEAD:
		return false
	var dist := CombatMath.flat(_hero.global_position - global_position).length()
	var rng := _d("healing", "cast_range", 10.0)
	var hp_frac := _hero.hp / maxf(_hero.max_hp, 1.0)
	var emerg_thresh := _d("healing", "emergency_hp_frac", 0.35)
	var tide_thresh := _d("healing", "tide_hp_frac", 0.70)
	var self_thresh := _d("healing", "self_hp_frac", 0.60)
	var sp_frac := spirit_hp / maxf(max_spirit, 1.0)

	# Priority 1: Emergency Mend (+40% at <= 35% hero HP, 20 s CD)
	if dist <= rng and hp_frac <= emerg_thresh + 0.0001 and emergency_cd <= 0.0:
		_begin_cast(&"emergency", _d("healing", "emergency_cast_time", 0.45), _d("healing", "emergency_cd", 20.0), &"cast_heal", 1.6)
		return true
	# Priority 2: Purify Cleanse (hero has status_burn AND hero > 35% HP, 6 s CD)
	if dist <= rng and _hero.has_burn() and hp_frac > emerg_thresh and cleanse_cd <= 0.0:
		_begin_cast(&"cleanse", _d("healing", "cleanse_cast_time", 0.50), _d("healing", "cleanse_cd", 6.0), &"cast_cleanse", 1.5)
		return true
	# Priority 3: Tide Mend (+12% at < 70% hero HP, 3.0 s CD starts at cast begin)
	if dist <= rng and hp_frac < tide_thresh - 0.0001 and tide_cd <= 0.0:
		_begin_cast(&"tide", _d("healing", "tide_cast_time", 0.65), _d("healing", "tide_cd", 3.0), &"cast_heal", 1.2)
		return true
	# Priority 4: Spirit Knit (Self +18% at < 60% Spirit when hero >= 70% or OOC, 6 s CD)
	if sp_frac < self_thresh - 0.0001 and (hp_frac >= tide_thresh - 0.0001 or not _in_combat()) and self_cd <= 0.0:
		_begin_cast(&"self", _d("healing", "self_cast_time", 0.60), _d("healing", "self_cd", 6.0), &"cast_heal", 1.2)
		return true
	return false


func _begin_cast(kind: StringName, dur: float, cd: float, clip_id: StringName, speed: float) -> void:
	cast_kind = kind
	cast_time = 0.0
	cast_duration = dur
	match kind:
		&"emergency":
			_cast_prev_cd = emergency_cd
			emergency_cd = cd
		&"cleanse":
			_cast_prev_cd = cleanse_cd
			cleanse_cd = cd
		&"tide":
			_cast_prev_cd = tide_cd
			tide_cd = cd  # exact 3.0 s metronome starts at cast begin
		&"self":
			_cast_prev_cd = self_cd
			self_cd = cd
	_set_state(State.CASTING)
	if visual.has_anims() and visual.has_clip(clip_id):
		visual.play(clip_id, speed, 0.0, 0.08)


func _tick_casting(delta: float) -> void:
	# Emergency Mend can pre-empt an active Tide Mend if hero drops <= 35% mid-cast!
	if cast_kind == &"tide" and _hero and _hero.state != Hero.State.DEAD and emergency_cd <= 0.0:
		var hp_frac := _hero.hp / maxf(_hero.max_hp, 1.0)
		var dist := CombatMath.flat(_hero.global_position - global_position).length()
		if hp_frac <= _d("healing", "emergency_hp_frac", 0.35) + 0.0001 and dist <= _d("healing", "cast_range", 10.0):
			# Restore Tide Mend CD since it was pre-empted before landing
			tide_cd = _cast_prev_cd
			_begin_cast(&"emergency", _d("healing", "emergency_cast_time", 0.45), _d("healing", "emergency_cd", 20.0), &"cast_heal", 1.6)
			return

	# Slow to 30% speed (0.95 m/s) while casting so she visibly channels while drifting from rings
	_tick_follow(delta, _d("movement", "speed_cast_mult", 0.30))
	cast_time += delta
	if cast_time + 0.0001 >= cast_duration:
		_finish_cast()


func _finish_cast() -> void:
	var kind := cast_kind
	cast_kind = &""
	cast_time = 0.0
	cast_duration = 0.0
	var amount := 0.0
	match kind:
		&"emergency":
			if _hero and _hero.state != Hero.State.DEAD:
				amount = _hero.max_hp * _d("healing", "emergency_heal_frac", 0.40)
				_hero.heal(amount, true)
				casts_emergency += 1
				_broadcast_heal_threat(amount * _d("healing", "emergency_threat_mult", 0.50))
				Sfx.play(&"respawn", _hero.global_position, -4.0, 0.05)
				say(&"emergency")
		&"cleanse":
			if _hero and _hero.state != Hero.State.DEAD:
				_hero.cleanse_burn()
				casts_cleanse += 1
				_broadcast_heal_threat(_d("healing", "cleanse_threat_flat", 4.0))
				Sfx.play(&"respawn", _hero.global_position, -6.0, 0.08)
				say(&"cleanse")
		&"tide":
			if _hero and _hero.state != Hero.State.DEAD:
				amount = _hero.max_hp * _d("healing", "tide_heal_frac", 0.12)
				_hero.heal(amount, false)
				casts_tide += 1
				_broadcast_heal_threat(amount * _d("healing", "tide_threat_mult", 0.35))
				Sfx.play(&"respawn", _hero.global_position, -7.0, 0.06)
		&"self":
			amount = max_spirit * _d("healing", "self_heal_frac", 0.18)
			spirit_hp = minf(spirit_hp + amount, max_spirit)
			casts_self += 1
			spirit_changed.emit(spirit_hp, max_spirit)
			Fx.heal_number(global_position + Vector3(0, 1.3, 0), amount, false)
			Fx.ring(global_position, 1.0, JADE, 0.32)
	# leaf motes around whoever was healed, once, when the heal lands (a cleanse heals nothing)
	if amount > 0.0:
		var at := global_position if kind == &"self" else _hero.global_position
		Fx.leaves(Vector3(at.x, 0.0, at.z), 8 if kind == &"emergency" else 5)
	_set_state(State.FOLLOW)
	cast_completed.emit(kind, amount)


func _broadcast_heal_threat(amount: float) -> void:
	if amount <= 0.0:
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m and m.state != Monster.State.DEAD and m.is_in_combat():
			m.add_threat(self, amount)


# ================================================================ hit interrupt & 12 s reform
func receive_hit(hit: HitInfo) -> StringName:
	if state == State.DISPERSED or _iframes > 0.0:
		return &"evaded"
	hit.resolve(defense, false)
	spirit_hp = maxf(spirit_hp - hit.damage, 0.0)
	spirit_changed.emit(spirit_hp, max_spirit)
	_flash = 1.0
	under_attack_t = _d("defense", "under_attack_banner", 2.0)
	Fx.sparks(global_position + Vector3(0, CHEST_HEIGHT, 0), hit.knock_dir, Fx.COLOR_VIOLET, 0.85)
	Fx.number(global_position + Vector3(0, 1.3, 0), hit.damage, hit.is_crit, Fx.COLOR_HURT)
	if spirit_hp <= 0.0:
		_enter_dispersed()
		return &"hit"
	# Interrupt active cast WITHOUT consuming its cooldown (design §3)
	if state == State.CASTING:
		interrupts_count += 1
		_restore_interrupted_cd()
		cast_kind = &""
		cast_time = 0.0
		cast_duration = 0.0
	_iframes = _d("defense", "hurt_iframes", 1.0)
	_flinch_t = _d("defense", "flinch_duration", 0.35)
	var away := CombatMath.flat(global_position - hit.source_pos).normalized()
	if away == Vector3.ZERO:
		away = -_hero.forward() if _hero else Vector3.BACK
	var step := _d("defense", "evade_step_dist", 1.4)
	_evade_vel = _slide_along_walls(away * (step / maxf(_flinch_t, 0.1)))
	_set_state(State.FLINCH)
	say(&"hit")
	return &"hit"


func _restore_interrupted_cd() -> void:
	match cast_kind:
		&"emergency": emergency_cd = _cast_prev_cd
		&"cleanse": cleanse_cd = _cast_prev_cd
		&"tide": tide_cd = _cast_prev_cd
		&"self": self_cd = _cast_prev_cd


func _tick_flinch(delta: float) -> void:
	_move_vel = Vector3.ZERO
	_flinch_t -= delta
	if _flinch_t <= 0.0:
		_set_state(State.FOLLOW)


func _enter_dispersed() -> void:
	if state == State.CASTING:
		_restore_interrupted_cd()
	cast_kind = &""
	cast_time = 0.0
	cast_duration = 0.0
	_move_vel = Vector3.ZERO
	_evade_vel = Vector3.ZERO
	reform_left = _d("defense", "reform_duration", 12.0)
	_start_exit()
	Fx.ring(global_position, 1.3, JADE, 0.45)
	# All enemies targeting Shiori immediately snap back to the hero (design §3)
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m:
			m.clear_threat_for(self)
	_set_state(State.DISPERSED)
	say(&"dispersed")


func _tick_dispersed(delta: float) -> void:
	var total := maxf(_d("defense", "reform_duration", 12.0), 0.1)
	reform_left = maxf(reform_left - delta, 0.0)
	spirit_hp = max_spirit * clampf(1.0 - reform_left / total, 0.0, 1.0)
	spirit_changed.emit(spirit_hp, max_spirit)
	if reform_left <= 0.0:
		_finish_reform()


## Instant Spirit refill when all enemies in a room are defeated (LOCKED §7 Q2).
func on_room_cleared() -> void:
	if state == State.DISPERSED:
		_finish_reform()
	elif spirit_hp < max_spirit:
		spirit_hp = max_spirit
		spirit_changed.emit(spirit_hp, max_spirit)


func _finish_reform() -> void:
	reform_left = 0.0
	spirit_hp = max_spirit
	_start_reform_fx()
	spirit_changed.emit(spirit_hp, max_spirit)
	Fx.ring(global_position, 1.2, MINT, 0.38)
	_set_state(State.FOLLOW)
	say(&"reformed")


func on_roar_peeled() -> void:
	say(&"roar_peel")


func on_boss_entered() -> void:
	if state == State.DISPERSED:
		_hide_dispersed()  # the arena moved her: no drifting across the new room
	say(&"boss_entry")


func on_boss_defeated() -> void:
	say(&"boss_defeated")


## All lines of a trigger (one or two, from the design's bark table).
static func bark_lines(trigger: StringName) -> Array:
	var v: Variant = BARKS.get(trigger, "")
	if v is Array:
		return v
	return [] if String(v) == "" else [String(v)]


## Triggers with two lines alternate between them, so a repeat is never the same line twice in a row.
func _pick_bark(trigger: StringName) -> String:
	var lines := bark_lines(trigger)
	if lines.is_empty():
		return ""
	var i := int(_bark_next.get(trigger, 0)) % lines.size()
	_bark_next[trigger] = i + 1
	return String(lines[i])


func say(trigger: StringName) -> bool:
	if float(_bark_cds.get(trigger, 0.0)) > 0.0:
		return false
	var line := _pick_bark(trigger)
	if line == "":
		return false
	_bark_cds[trigger] = _d("defense", "bark_cooldown", 8.0)
	last_bark = line
	_bark_timer = 3.2
	if _bark_label:
		_bark_label.text = line
		_bark_label.visible = not _bark_in_hud
		_bark_label.modulate.a = 1.0
		_bark_label.outline_modulate.a = 1.0
	bark_posted.emit(line)
	return true


## Seconds the current line has left (0 = nothing being said).
func bark_time_left() -> float:
	return _bark_timer


## Where her overhead line hangs; the HUD takes the line over while this is off screen.
func bark_anchor() -> Vector3:
	return visual.global_position + Vector3.UP * 1.57


func set_bark_in_hud(on: bool) -> void:
	if on == _bark_in_hud:
		return
	_bark_in_hud = on
	if _bark_label:
		_bark_label.visible = _bark_timer > 0.0 and not on


# ================================================================ 0 Spirit: drift out, fade, return
func _start_exit() -> void:
	_reform_t = -1.0
	_reform_pose = false
	_exit_t = 0.0
	_exit_offset = _exit_path()
	visual.set_dissolve(0.0)
	blob.set_instance_shader_parameter("opacity", 1.0)
	if visual.has_anims():
		visual.play(&"spirit_exit", 1.0, 0.0, 0.08)


## The drift from where she was hit toward the fight's edge: away from the living enemies (else
## from the hero), turned as needed when a wall or pillar leaves too little room that way.
func _exit_path() -> Vector3:
	var centre := Vector3.ZERO
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m and m.state != Monster.State.DEAD:
			centre += m.global_position
			n += 1
	if n > 0:
		centre /= float(n)
	elif _hero:
		centre = _hero.global_position
	var away := CombatMath.flat(global_position - centre)
	if away.length() < 0.05:
		away = -_hero.forward() if _hero else Vector3.BACK
	away = away.normalized()
	var best := Vector3.ZERO
	for deg: float in [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0]:
		var end := global_position + away.rotated(Vector3.UP, deg_to_rad(deg)) * EXIT_DRIFT
		if _arena and _arena.has_method("clamp_to_floor"):
			end = _arena.clamp_to_floor(end, RADIUS)
		var offset := CombatMath.flat(_clip_to_cover(global_position, end) - global_position)
		if offset.length() >= 1.5:
			return offset
		if offset.length() > best.length():
			best = offset
	return best


func _tick_exit(delta: float, float_h: float) -> void:
	if _exit_t < 0.0:
		return
	var before := _exit_t
	_exit_t += delta
	var u := clampf(_exit_t / EXIT_TIME, 0.0, 1.0)
	var h := smoothstep(0.04, 0.92, u)
	var local := global_basis.inverse() * (_exit_offset * h)
	visual.position = local + Vector3(0.0, float_h + EXIT_CREST * sin(PI * u) + 0.18 * h, 0.0)
	visual.set_dissolve(smoothstep(EXIT_FADE_AT, EXIT_TIME, _exit_t))
	blob.set_instance_shader_parameter("opacity", 1.0 - smoothstep(0.0, 0.35, u))
	if before < EXIT_LEAVES_AT and _exit_t >= EXIT_LEAVES_AT:
		_exit_leaves = Fx.leaves(visual.global_position, 6)
	if _exit_t >= EXIT_TIME - 0.0001:
		_hide_dispersed()


## Gone until she reforms: nothing of her is drawn.
func _hide_dispersed() -> void:
	_exit_t = -1.0
	visual.visible = false
	blob.visible = false


## Back at the follow anchor, fading in while six leaves gather. Cuts off a drift still running
## (a room cleared in its first second), with its outgoing leaves.
func _start_reform_fx() -> void:
	_exit_t = -1.0
	Fx.stop_leaves(_exit_leaves)
	if _hero:
		global_position = _clip_to_cover(_hero.global_position, _follow_anchor())
	_move_vel = Vector3.ZERO
	visual.position = Vector3(0.0, _d("movement", "float_height", 0.15), 0.0)
	visual.visible = true
	blob.visible = true
	reset_physics_interpolation()
	_reform_t = 0.0
	_reform_pose = visual.has_anims()
	visual.set_dissolve(1.0)
	blob.set_instance_shader_parameter("opacity", 0.0)
	if _reform_pose:
		visual.play(&"spirit_reform", 1.0, 0.0, 0.0)
	Fx.leaves(global_position, 6, true)


func _tick_reform_fx(delta: float) -> void:
	_reform_t += delta
	var opacity := smoothstep(0.0, REFORM_FADE, _reform_t)
	visual.set_dissolve(1.0 - opacity)
	blob.set_instance_shader_parameter("opacity", opacity)
	if state != State.FOLLOW:
		_reform_pose = false  # a new cast (or a hit) takes the pose; the fade carries on
	if _reform_t >= REFORM_TIME:
		_reform_t = -1.0
		_reform_pose = false


func _exit_tree() -> void:
	Fx.stop_leaves(_exit_leaves)


func _set_state(next: State) -> void:
	if state == next:
		return
	state = next
	state_time = 0.0
	state_changed.emit(state)


# ================================================================ visual & pooled cast FX
func _update_visual(delta: float) -> void:
	_bob_t += delta
	var float_h := _d("movement", "float_height", 0.15)
	if state == State.DISPERSED:
		_tick_exit(delta, float_h)  # the drift owns the pose: no bob, no locomotion
	else:
		visual.position = Vector3(0.0, float_h + sin(_bob_t * 2.6) * 0.035, 0.0)
		if _reform_t >= 0.0:
			_tick_reform_fx(delta)
	if _bark_label:
		_bark_label.position = Vector3(visual.position.x, 1.72, visual.position.z)
	if not visual.has_anims() or state in [State.CASTING, State.DISPERSED] or _reform_pose:
		return
	var sp := _move_vel.length()
	_gliding = sp > 0.15 if _gliding else sp > 0.35  # hysteresis: no idle/glide flicker
	var pos := 0.0 if not _gliding else clampf(sp / maxf(_d("movement", "speed_combat", 3.2), 0.1) * 2.0, 0.5, 2.0)
	visual.locomote(pos, 1.0, 0.15)


func _build_bark_label() -> void:
	_bark_label = Label3D.new()
	_bark_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bark_label.no_depth_test = true
	_bark_label.pixel_size = 0.0032
	_bark_label.font_size = 42
	_bark_label.outline_size = 10
	_bark_label.modulate = Color(0.84, 1.0, 0.92, 1.0)
	_bark_label.outline_modulate = Color(0.06, 0.18, 0.13, 1.0)
	_bark_label.position = Vector3(0, 1.72, 0)
	_bark_label.render_priority = 42
	_bark_label.visible = false
	add_child(_bark_label)


func _build_fx() -> void:
	_fx_node = MeshInstance3D.new()
	_fx_node.name = "CastFx"
	_fx_node.top_level = true
	_fx_node.global_transform = Transform3D.IDENTITY
	_fx_node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_fx_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_node.mesh = _fx_mesh
	_fx_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fx_mat.vertex_color_use_as_albedo = true
	_fx_mat.vertex_color_is_srgb = true
	_fx_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fx_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fx_mat.render_priority = 18
	add_child(_fx_node)


func _v(p: Vector3, c: Color, a: float) -> void:
	if not _fx_drawing:
		_fx_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _fx_mat)
		_fx_drawing = true
	_fx_mesh.surface_set_color(Color(c, clampf(a, 0.0, 1.0)))
	_fx_mesh.surface_add_vertex(p)


func _strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, a0: float, a1: float) -> void:
	_v(a, col, a0); _v(b, col, a1); _v(c, col, a0)
	_v(c, col, a0); _v(b, col, a1); _v(d, col, a1)


func _draw_cast_fx() -> void:
	_fx_mesh.clear_surfaces()
	if state != State.CASTING or _hero == null:
		return
	var u := cast_progress()
	var col := MINT if cast_kind == &"emergency" else (SEAFOAM if cast_kind == &"cleanse" else JADE)
	# 1. Soft 0.9 m filling ring under Shiori's feet
	var segs := 24 if Game.quality == Game.Quality.LOW else 36
	var r_out := 0.90
	var r_fill := r_out * maxf(u, 0.08)
	var base := global_position + Vector3.UP * 0.036
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var d0 := Vector3(-sin(a0), 0.0, -cos(a0))
		var d1 := Vector3(-sin(a1), 0.0, -cos(a1))
		_strip(base + d0 * (r_out - 0.045), base + d0 * r_out, base + d1 * (r_out - 0.045), base + d1 * r_out, col, 0.12, 0.80)
		_strip(base + d0 * maxf(0.0, r_fill - 0.14), base + d0 * r_fill, base + d1 * maxf(0.0, r_fill - 0.14), base + d1 * r_fill, col, 0.0, 0.45 * u)
	# 2. Translucent tether arc from Shiori to Hero (wider/brighter for Emergency Mend)
	if cast_kind != &"self":
		var p0 := global_position + Vector3.UP * 0.78
		var p1 := _hero.global_position + Vector3.UP * 0.65
		var w := 0.048 if cast_kind == &"emergency" else 0.026
		var arch := 0.55 if cast_kind == &"emergency" else 0.38
		var prev := p0
		var steps := 10
		for s in range(1, steps + 1):
			var t := float(s) / float(steps)
			var cur := p0.lerp(p1, t) + Vector3.UP * (sin(t * PI) * arch)
			var up_off := Vector3.UP * (w * (0.4 + 0.6 * sin(t * PI)))
			var alpha := (0.42 + 0.48 * u) * (0.35 + 0.65 * sin(t * PI))
			_strip(prev - up_off, prev + up_off, cur - up_off, cur + up_off, col, alpha, alpha)
			prev = cur
	if _fx_drawing:
		_fx_mesh.surface_end()
		_fx_drawing = false
