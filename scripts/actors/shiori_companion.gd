class_name ShioriCompanion
extends CharacterBody3D
## Shiori — AI follower healer spirit for Dungeon 1 (Tide Cave) and arena (--shiori / N).
## Follows Deliverables/design/shiori-follower/design.md (LOCKED §7):
##   - Model: shrine_maiden.glb (9k tris, 4 clips: idle_float, glide_follow, cast_heal, cast_cleanse)
##     plus moves.res, the same upper body on walking legs (config/clip_bakes/shiori.cfg).
##   - Walks beside the hero with her eyes on him (never backs away from him), slides along walls,
##     keep-out / telegraph avoidance / dash delay / spirit-blink when far or stuck.
##   - Untouchable (Lior, 21 Dec): enemies never target or hit her. No HP, no hit reactions.
##   - Cooldown-only strict priority queue:
##       1. Emergency Mend (+40% max HP at <= 35% hero HP, 0.45 s cast, 20 s CD; pre-empts Tide Mend)
##       2. Purify Cleanse (removes status_burn if hero > 35% HP, 0.50 s cast, 6 s CD)
##       3. Tide Mend (+12% max HP at < 70% hero HP, 0.65 s cast, 3.0 s CD from cast start)
##   - Astra 33 polish (res://polish/): leaf motes on a landed heal, off-screen speech.
##   - Single pooled ImmediateMesh for jade cast ring & tether arc (zero per-frame allocations).

signal state_changed(new_state: int)
signal cast_completed(kind: StringName, amount: float)
signal bark_posted(line: String)

enum State { FOLLOW, CASTING }

const CFG_PATH := "res://config/shiori.cfg"
const RADIUS := 0.30
const CHEST_HEIGHT := 0.58
const JADE := Color("5ee89c")
const MINT := Color("8dffbe")
const SEAFOAM := Color("a6f5d4")
const BARK_FADE := 0.28

const BARKS := {
	&"entry": "Stay in the lantern light. I'll keep your thread tied.",
	&"emergency": ["Hold your footing — I've got you!", "Not here. Breathe."],
	&"cleanse": "Ash off the skin.",
	&"boss_entry": "Violet is borrowed shrine craft — block it. Red is older. Step clear.",
	&"boss_defeated": "He kept the sea-gate bell until the hunger stretched him… rest now.",
}

var cfg := {"movement": {}, "healing": {}, "speech": {}}
var state := State.FOLLOW
var state_time := 0.0
var facing_yaw := 0.0

## Cooldowns (s). Tide Mend CD starts when cast begins (exact 3.0 s metronome);
## a Tide Mend pre-empted by Emergency Mend gets its cooldown back.
var emergency_cd := 0.0
var cleanse_cd := 0.0
var tide_cd := 0.0

var cast_kind := &""  ## &"emergency", &"cleanse", &"tide"
var cast_time := 0.0
var cast_duration := 0.0
var _cast_prev_cd := 0.0  ## cooldown saved before cast started (restored if pre-empted)

## Counters for automated verification (shiori_check.gd)
var casts_tide := 0
var casts_emergency := 0
var casts_cleanse := 0
var blinks_count := 0
var last_bark := ""
var quiet: Array[StringName] = []  ## triggers she keeps to herself, where the story speaks

var _hero: Hero
var _arena: Node
var _world: WorldGround  ## set on a map, where the ground has heights
var _move_vel := Vector3.ZERO
var _dash_delay_t := 0.0
var _stuck_t := 0.0
var _trail_dir := Vector3.ZERO  ## from the hero to her slot; turns only while he walks
var _hero_vel := Vector3.ZERO
var _hero_pace := Vector3.ZERO  ## _hero_vel smoothed: the pace she walks at beside him
var _hero_prev := Vector3.INF
var _side := 1.0  ## which side of the hero she walks on (+1 / -1, about his trail)
var _slot_angle := 0.0  ## swing of the slot off the trail when a wall is in the way
var _pass_side := 0.0  ## side she passes the hero on (+1 / -1, 0 = not passing)
var _last_pos := Vector3.INF
var _walking := false
var _settled := false  ## standing at her place beside the hero
var _gesture_t := 0.0  ## seconds left of a landed cast's follow-through (walking cuts it short)
var _backward := false  ## her legs walk backward (he is ahead of her and she drops back)
var _last_hero_state := -1
var _bark_cds := {}
var _bark_next := {}  ## trigger -> index of the next line when a trigger has several
var _bark_timer := 0.0
var _bark_in_hud := false  ## the HUD shows the line while she is off screen

## Single pooled ImmediateMesh for Shiori's jade cast ring & tether arc (1 draw call).
var _fx_mesh := ImmediateMesh.new()
var _fx_node: MeshInstance3D
var _fx_mat := StandardMaterial3D.new()
var _fx_drawing := false
var _bark_label: Label3D
const BARK_PIXEL := 0.0032
const BARK_TEXT_PX := 21.0  ## on the 1080-high canvas

@onready var visual: CharacterVisual = $Visual
@onready var blob: MeshInstance3D = $BlobShadow


func _ready() -> void:
	add_to_group("shiori")
	collision_layer = 0  # never collides with Hero or Monsters
	collision_mask = 1   # solid terrain/walls only
	load_config()
	Game.tuning_reloaded.connect(load_config)
	_arena = get_tree().get_first_node_in_group("arena")
	_world = _arena as WorldGround
	if _world:
		WorldGround.fit(self)
	_hero = get_tree().get_first_node_in_group("hero") as Hero
	if _hero:
		facing_yaw = _hero.facing_yaw
		rotation.y = facing_yaw
		_last_hero_state = _hero.state
	_build_fx()
	_build_bark_label()
	visual.turns_hips = true
	if visual.has_anims():
		visual.locomote(0.0, 1.0, 0.0)


func load_config() -> void:
	var cf := ConfigFile.new()
	if cf.load(CFG_PATH) != OK:
		return
	for sec in ["movement", "healing", "speech"]:
		var d := {}
		if cf.has_section(sec):
			for k in cf.get_section_keys(sec):
				d[k] = cf.get_value(sec, k)
		cfg[sec] = d


func _d(sec: String, key: String, fallback: float) -> float:
	return float((cfg.get(sec, {}) as Dictionary).get(key, fallback))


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
	state_time += delta
	emergency_cd = maxf(emergency_cd - delta, 0.0)
	cleanse_cd = maxf(cleanse_cd - delta, 0.0)
	tide_cd = maxf(tide_cd - delta, 0.0)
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
			_size_bark()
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

	velocity = _move_vel
	if velocity != Vector3.ZERO:
		if _world:
			velocity.y -= WorldGround.PULL
		move_and_slide()
		var p := global_position
		if _arena and _arena.has_method("clamp_to_floor"):
			p = _arena.clamp_to_floor(p, RADIUS)
		if _world == null:
			p.y = 0.0
		global_position = p
	rotation.y = facing_yaw
	_update_visual(delta)
	_draw_cast_fx()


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
	_hero_pace = _hero_pace.lerp(_hero_vel, 1.0 - exp(-10.0 * delta))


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


## Where she wants to stand: at the hero's side, a little behind his shoulder, swung along the
## wall when that spot is in the stone. She keeps her side until the other one is clearly nearer.
func _follow_slot(radius: float) -> Vector3:
	var off := _d("movement", "slot_side_deg", 70.0)
	var here := CombatMath.flat(global_position - _hero.global_position)
	var mine := here.distance_to(_trail_dir.rotated(Vector3.UP, deg_to_rad(off * _side)) * radius)
	var other := here.distance_to(_trail_dir.rotated(Vector3.UP, deg_to_rad(-off * _side)) * radius)
	if other < mine - 0.6:
		_side = -_side
		_slot_angle = 0.0
	var base := off * _side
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
	for swing: float in [35.0, 65.0, 95.0, 140.0]:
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

	# 3. The slot beside the hero, slowing as she arrives. Nothing here ever pushes her off him.
	var slot := _follow_slot(radius)
	var to_slot := slot - here
	var slot_dist := to_slot.length()
	var deadband := _d("movement", "slot_deadband", 0.35)
	# A clear stop: she walks right up to her place and stands, and sets off again only when it
	# has moved a step away. Creeping in ever slower dragged her feet over the floor.
	_settled = slot_dist <= deadband + (0.25 if _settled else 0.0)
	var damp := 0.0 if _settled else clampf((slot_dist - deadband) / maxf(_d("movement", "arrive_radius", 1.6), 0.1), 0.35, 1.0)
	var approaching := dist > 0.05 and _hero_vel.dot(-to_hero / dist) > 0.4
	if _dash_delay_t <= 0.0 and damp > 0.0 and state != State.CASTING:
		var toward := to_slot / slot_dist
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
	# He walks: she walks with him at his pace, and the slot only corrects her place. Without it
	# she could only keep up by trailing well behind the spot she aims for.
	if _hero_pace.length() > 0.3 and not approaching and _dash_delay_t <= 0.0 and state != State.CASTING:
		# still ahead of her place: she lets him come level instead of walking off in front of him
		var ahead_of_slot := -to_slot.dot(_hero_pace.normalized())
		var pace := _hero_pace * clampf(1.0 - ahead_of_slot / 0.5, 0.0, 1.0)
		want = _slide_along_walls((want + pace).limit_length(maxf(base_speed, _hero_pace.length() * 1.25)))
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

	# Her eyes stay on the hero; her legs turn toward the way she walks (_update_visual).
	if to_hero.length_squared() > 0.01:
		facing_yaw = rotate_toward(facing_yaw, Hero.yaw_of(to_hero), deg_to_rad(540.0) * delta)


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
	global_position = _world.on_floor(Vector3(target_pos.x, _hero.global_position.y, target_pos.z)) if _world and _hero else target_pos
	_move_vel = Vector3.ZERO
	_last_pos = Vector3.INF
	reset_physics_interpolation()
	Fx.ring(global_position, 1.1, JADE, 0.35)


## Where a blink puts her: the first open angle around the trail, 0.8 m off any wall
## and 1.2 m off any enemy.
func _follow_anchor() -> Vector3:
	var radius := _d("movement", "blink_behind_dist", 2.5)
	var off := _d("movement", "slot_side_deg", 70.0) * _side
	for deg: float in [off, -off, off * 1.45, -off * 1.45, 0.0, 180.0]:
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

	# Priority 1: Emergency Mend (+40% at <= 35% hero HP, 20 s CD)
	if dist <= rng and hp_frac <= emerg_thresh + 0.0001 and emergency_cd <= 0.0:
		_begin_cast(&"emergency", _d("healing", "emergency_cast_time", 0.45), _d("healing", "emergency_cd", 20.0), &"cast_heal")
		return true
	# Priority 2: Purify Cleanse (hero has status_burn AND hero > 35% HP, 6 s CD)
	if dist <= rng and _hero.has_burn() and hp_frac > emerg_thresh and cleanse_cd <= 0.0:
		_begin_cast(&"cleanse", _d("healing", "cleanse_cast_time", 0.50), _d("healing", "cleanse_cd", 6.0), &"cast_cleanse")
		return true
	# Priority 3: Tide Mend (+12% at < 70% hero HP, 3.0 s CD starts at cast begin)
	if dist <= rng and hp_frac < tide_thresh - 0.0001 and tide_cd <= 0.0:
		_begin_cast(&"tide", _d("healing", "tide_cast_time", 0.65), _d("healing", "tide_cd", 3.0), &"cast_heal")
		return true
	return false


func _begin_cast(kind: StringName, dur: float, cd: float, clip_id: StringName) -> void:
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
	_set_state(State.CASTING)
	if visual.has_anims() and visual.has_clip(clip_id):
		# the arms open (the clip's `impact`) as the heal lands; the rest of the gesture follows
		visual.play(clip_id, visual.speed_to_impact(clip_id, dur), 0.0, 0.18)


func _tick_casting(delta: float) -> void:
	# Emergency Mend can pre-empt an active Tide Mend if hero drops <= 35% mid-cast!
	if cast_kind == &"tide" and _hero and _hero.state != Hero.State.DEAD and emergency_cd <= 0.0:
		var hp_frac := _hero.hp / maxf(_hero.max_hp, 1.0)
		var dist := CombatMath.flat(_hero.global_position - global_position).length()
		if hp_frac <= _d("healing", "emergency_hp_frac", 0.35) + 0.0001 and dist <= _d("healing", "cast_range", 10.0):
			# Restore Tide Mend CD since it was pre-empted before landing
			tide_cd = _cast_prev_cd
			_begin_cast(&"emergency", _d("healing", "emergency_cast_time", 0.45), _d("healing", "emergency_cd", 20.0), &"cast_heal")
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
				Sfx.play(&"shiori_heal", _hero.global_position, 0.0, 0.05)
				say(&"emergency")
		&"cleanse":
			if _hero and _hero.state != Hero.State.DEAD:
				_hero.cleanse_burn()
				casts_cleanse += 1
				Sfx.play(&"shiori_cleanse", _hero.global_position, 0.0, 0.05)
				say(&"cleanse")
		&"tide":
			if _hero and _hero.state != Hero.State.DEAD:
				amount = _hero.max_hp * _d("healing", "tide_heal_frac", 0.12)
				_hero.heal(amount, false)
				casts_tide += 1
				Sfx.play(&"shiori_heal", _hero.global_position, -3.0, 0.06)
	# leaf motes around whoever was healed, once, when the heal lands (a cleanse heals nothing)
	if amount > 0.0:
		var at := _hero.global_position
		Fx.leaves(Vector3(at.x, at.y if _world else 0.0, at.z), 8 if kind == &"emergency" else 5)
	_gesture_t = _d("healing", "gesture_time", 0.9)
	visual.set_speed(1.0)
	_set_state(State.FOLLOW)
	cast_completed.emit(kind, amount)


func on_boss_entered() -> void:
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
	if trigger in quiet:
		return false
	if float(_bark_cds.get(trigger, 0.0)) > 0.0:
		return false
	var line := _pick_bark(trigger)
	if line == "":
		return false
	_bark_cds[trigger] = _d("speech", "bark_cooldown", 8.0)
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


func _set_state(next: State) -> void:
	if state == next:
		return
	state = next
	state_time = 0.0
	state_changed.emit(state)


# ================================================================ visual & pooled cast FX
func _update_visual(delta: float) -> void:
	if not visual.has_anims():
		return
	var sp := CombatMath.flat(velocity).length()
	_walking = sp > 0.12 if _walking else sp > 0.3  # hysteresis: no idle/walk flicker
	# The way she goes, against the way she faces: the hips turn up to a quarter turn toward it,
	# and past that she walks backward.
	var twist := 0.0
	if _walking and state != State.CASTING:
		var way := angle_difference(facing_yaw, Hero.yaw_of(velocity))
		_backward = absf(way) > deg_to_rad(80.0 if _backward else 115.0)
		visual.set_walk_backward(_backward)
		twist = angle_difference(PI, way) if _backward else way
	var turned := lerpf(visual.travel_twist, twist, 1.0 - exp(-20.0 * delta))
	visual.travel_twist = move_toward(visual.travel_twist, turned, deg_to_rad(480.0) * delta)
	if state == State.CASTING:
		return
	_gesture_t = 0.0 if _walking else maxf(_gesture_t - delta, 0.0)
	if _gesture_t > 0.0:
		return
	if not _walking:
		_backward = false
		visual.locomote(0.0, 1.0, 0.22)
		return
	var walk_ref := float(visual.clip(&"walk").get("ref_speed", 0.6)) * visual.gait_scale(1)
	var run_ref := float(visual.clip(&"run").get("ref_speed", 1.9)) * visual.gait_scale(2)
	var pos := 1.0 + clampf((sp - 0.7) / 1.4, 0.0, 1.0)
	var rate := clampf(sp / lerpf(walk_ref, run_ref, pos - 1.0), 0.35, 2.2)
	visual.locomote(pos, rate, 0.2)


## From above the view is flat, so the line keeps one height on screen at any zoom.
func _size_bark() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.projection == Camera3D.PROJECTION_ORTHOGONAL:
		_bark_label.pixel_size = BARK_TEXT_PX * cam.size / (1080.0 * _bark_label.font_size)
	else:
		_bark_label.pixel_size = BARK_PIXEL


func _build_bark_label() -> void:
	_bark_label = Label3D.new()
	_bark_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bark_label.no_depth_test = true
	_bark_label.pixel_size = BARK_PIXEL
	_bark_label.font = HudKit.body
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
