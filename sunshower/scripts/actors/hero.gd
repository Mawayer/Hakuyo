class_name Hero
extends Actor
## The Duelist and the twins: Sun (red, left hand) and Rain (blue, right hand).
## One rule: folded they are blades, open they are roofs. Open to block, glide, spin or fly; fold to cut.
## Rain leaves foes soaked; sunlight on a soaked foe bursts into a rainbow.

const RUN := 6.8
const SPRINT := 9.4
const JUMP := 11.2
const SUN := Color("ff7340")
const RAIN := Color("58b2ff")
const WARM := Color("ffd27a")
const PAPER := Color("ff4a30")
const PALE := Color("f2f7ff")  ## a plain cut. Blue is kept for what soaks, red for what bursts
const GRIP := {"LeftHand": [Vector3(0.0342, 0.055, -0.025), Vector3(0, 90, 90)], "RightHand": [Vector3(-0.038, 0.055, -0.025), Vector3(0, 90, 90)]}
const SIZE := 0.98

# the pose (scripts/actors/moves.gd says how long it takes and when it lands), reach, degrees, strength, knock
const COMBO := [
	["cut1", 3.1, 150.0, 1.08, 0.6],
	["cut2", 3.1, 150.0, 1.08, 0.6],
	["cut3", 3.1, 360.0, 0.78, -0.8],
	["cut4", 3.2, 90.0, 0.65, 0.0],
	["cut5", 3.7, 360.0, 2.55, 3.0],
]
const AWAY := {"cut1": Vector3(-1.0, 0.55, 0), "cut2": Vector3(1.0, -0.45, 0), "cut3": Vector3(-1.0, 0.05, 0), "cut4": Vector3(0, 0.1, -1.0), "cut5": Vector3(0, -1.0, -0.2)}  ## which way each cut goes

var sun: Umbrella
var rain: Umbrella
var want := Vector3.ZERO      ## where to go, 0 to 1
var aim := Vector3.FORWARD    ## where to strike
var target: Actor
var locked: Actor
var steer := true
var auto := {}                ## a script plays (checks, film): {want, aim, press: [], guard, hold}
var act := {}                 ## what he is doing: name, t, len, free, events, move
var queued := ""
var chain := 0
var chain_until := 0.0
var cool := {"q": 0.0, "e": 0.0, "dash": 0.0}
const COOL := {"q": 7.0, "e": 8.0, "dash": 1.4}
var dashes := 2
var water := 0.0              ## caught by the canopy, 0 to 3
var shine := 0.0              ## for the great sunshower, 0 to 100
var guarding := false
var guard_since := -9.0
var gliding := false
var toss := {}                ## Rain is out on its own: phase, t, spot, from, hit
var dash_t := 0.0
var dash_v := Vector3.ZERO
var lunge := Vector3.ZERO
var lunge_t := 0.0
var fight_until := -9.0
var jumps := 0
var air_time := 0.0
var run_time := 0.0
var speed_now := 0.0
var hold_jump := false
var combo := 0
var combo_until := 0.0
var fallen := 0.0
var armed := false
var power := 11.0
var shots: Array = []         ## blades of water on their way: [at, dir, left, drops, struck]
var perks := {}               ## the charms he took in this storm
var tally := {}               ## what he has done in it: red, block, pop, blade, soak, rainbow, slip, best
var refused := {}             ## a key pressed too early: when, for the button to shake
var show_off := false         ## the title: a canopy on the shoulder
var puppet: Puppet            ## moves him; what it shows is chosen in _body()
var _goal := PackedFloat32Array()
var _doing := ""              ## the pose he is in, and which time he is in it
var _acts := 0
var _steps_to := []           ## steps this move still has to take
var cost := 0.0               ## what moving his body takes, microseconds, smoothed
var _strokes: Array = []      ## what the edges are painting: [sheet, from, to, colour, node, seed, time, which act, hand]
var _drawn := {}              ## umbrella -> 0 on his back, 1 in his hand
var _tips := {}               ## umbrella -> where its tip was, and how fast it goes
var _rush := {}
var _reel := Vector3.ZERO     ## a blow taken: how far it bends him (pitch, roll, 0), dying out
var _dried := -9.0
var _slip := -9.0
var _safe := Vector3(0, 1, 16)
var _safe_in := 0.0
var _steps := 0.0
var _petal := 0.0
var _whirl := 0.0
var _dash_age := -9.0
var _arcs: Array = []         ## rainbows about to burst: [when, whose, middle, foot]
var _folded := -9.0           ## when the red one was last closed: a POP needs it closed for a while
var _s_was := false
var _g_was := false


func begin() -> void:
	setup("hero", 1.55)
	max_hp = 5.0 + G.saved.awake.size()
	hp = max_hp
	sun = Umbrella.make("sun")
	rain = Umbrella.make("rain")
	for u: Umbrella in [sun, rain]:
		add_child(u)
		u.top_level = true
		_drawn[u] = 0.0
	puppet = Puppet.new(rig)
	arm(false)
	rig.grip(false)


func fighting() -> bool:
	return age < fight_until or not G.game.foes.is_empty()


func busy() -> bool:
	return not act.is_empty() and act.t < act.free


func arm(on: bool) -> void:
	armed = on
	rig.grip(on)
	rig.run_clip = "twin_run" if on else "run"


# ---------------------------------------------------------------- one tick
func step(delta: float) -> void:
	if not alive:
		fallen += delta
		vel.x = 0.0
		vel.z = 0.0
		carry(delta)
		pose(delta)
		_body(delta)
		return
	for k: String in cool:
		cool[k] = maxf(cool[k] - delta, 0.0)
	if dashes < most_dashes() and cool.dash <= 0.0:
		dashes += 1
		cool.dash = COOL.dash if dashes < most_dashes() else 0.0
	_read()
	_aim()
	_act(delta)
	_move(delta)
	_toss(delta)
	_shots(delta)
	_rainbows()
	if guarding:
		water = minf(water + delta * (0.30 + 0.35 * G.world.storm), 3.0)
		_petal -= delta
		if _petal <= 0.0:
			_petal = 0.45
			G.world.bloom(global_position, 2.4)
	var on := not act.is_empty() or guarding or fighting() or not toss.is_empty()
	if on != armed:
		arm(on)
	if age > combo_until:
		combo = 0
	pose(delta)
	var from := Time.get_ticks_usec()
	_body(delta)
	cost = lerpf(cost, Time.get_ticks_usec() - from, 0.05)


func _read() -> void:
	if not auto.is_empty():
		want = auto.get("want", Vector3.ZERO)
		hold_jump = auto.get("hold", false)
		for k: String in auto.get("press", []):
			press(k)
		auto["press"] = []
		_hands(auto.get("both", false), auto.get("guard", false))
		return
	want = Vector3.ZERO
	hold_jump = false
	if not steer:
		guard(false)
		return
	var v := Input.get_vector("left", "right", "ahead", "back")
	if v.length() > 0.1:
		want = Vector3(v.x, 0, v.y).rotated(Vector3.UP, G.cam.yaw).limit_length(1.0)
	hold_jump = Input.is_action_pressed("jump")
	if G.cam.caught:
		_hands(Input.is_action_pressed("strike"), Input.is_action_pressed("guard"))
	else:
		_hands(false, false)


## Held buttons. The last one pressed wins: a cut folds the open umbrella, and a held guard comes back after it.
func _hands(cut: bool, cover: bool) -> void:
	if cover and not grounded:
		hold_jump = true  # in the air an open umbrella carries him
	if cut and (not guarding or not _s_was) and (act.is_empty() or (act.name == "strike" and act.t > act.free * 0.55)):
		if guarding:
			guard(false)
		if act.is_empty() or act.name == "strike":
			strike()
	elif not cover:
		guard(false)
	elif not guarding and (act.is_empty() or not _g_was) and not (cut and _g_was):
		guard(true)
	_s_was = cut
	_g_was = cover


func press(k: String) -> void:
	if not alive:
		return
	match k:
		"strike": strike()
		"dash": dodge()
		"jump": jump()
		"q", "e", "r": skill(k)


## Aims where the camera looks; the foe nearest that line, and near, is the one struck.
func _aim() -> void:
	var look: Vector3 = auto.get("aim", Vector3.ZERO) if not auto.is_empty() else G.cam.ahead()
	if look == Vector3.ZERO:
		look = dir()
	if not is_instance_valid(locked) or not locked.alive or locked.global_position.distance_to(global_position) > 40.0:
		locked = null if locked == null else _next_lock()
	var steered := want.normalized() if want.length() > 0.3 else look
	var best: Actor = locked
	if best == null:
		var most := -INF
		for m: Actor in G.game.foes:
			if not m.alive:
				continue
			var d := flat_to(m.global_position)
			var l := maxf(d.length() - m.radius, 0.1)
			if l > 11.0 or absf(m.global_position.y - global_position.y) > 9.0 + m.tall:
				continue
			var facing_it := d.normalized().dot(look) * 0.6 + d.normalized().dot(steered) * 0.6
			if facing_it < 0.1 and l > 3.0:
				continue
			var s := facing_it * 5.0 - l * 0.5 + (1.0 if is_instance_valid(target) and m == target else 0.0)
			if s > most:
				most = s
				best = m
	target = best
	aim = flat_to(target.global_position).normalized() if target != null else (want.normalized() if want.length() > 0.3 else look)
	if guarding:
		aim = look


## The one he held is gone: the view goes on to the nearest.
func _next_lock() -> Actor:
	var best: Actor
	var least := 18.0
	for m: Actor in G.game.foes:
		if m.alive and flat_to(m.global_position).length() < least:
			least = flat_to(m.global_position).length()
			best = m
	return best


func toggle_lock() -> void:
	locked = null if locked != null else target


# ---------------------------------------------------------------- moving
func _move(delta: float) -> void:
	var flat := Vector3(vel.x, 0, vel.z)
	var top := RUN
	if run_time > 0.8 and not fighting() and act.is_empty():
		top = SPRINT
	if guarding:
		top = 3.4
	if not act.is_empty():
		top *= float(act.get("move", 0.4))
	if gliding:
		top = 10.4
	run_time = run_time + delta if want.length() > 0.3 else 0.0
	flat = flat.lerp(want * top, 1.0 - exp(-(12.0 if grounded else (2.6 if gliding else 5.0)) * delta))
	if dash_t > 0.0:
		dash_t -= delta
		flat = dash_v
		if dash_t <= 0.0:
			flat = dash_v.normalized() * (RUN if want.length() > 0.3 else 3.0)
	if lunge_t > 0.0:
		lunge_t -= delta
		flat = lunge
	vel.x = flat.x
	vel.z = flat.z
	if gliding and vel.y < -2.1:
		vel.y = lerpf(vel.y, -2.1, 1.0 - exp(-9.0 * delta)) + GRAVITY * delta
	if act.get("hang", false):
		vel.y = maxf(vel.y, -0.8)
	carry(delta)
	speed_now = Vector2(vel.x, vel.z).length()
	if not grounded:
		air_time += delta
		_spring()
		if gliding and (not hold_jump or not act.is_empty()):
			glide(false)
		elif not gliding and hold_jump and vel.y < -1.0 and act.is_empty() and air_time > 0.25 and dash_t <= 0.0:
			glide(true)
		if global_position.y < World.VOID_Y:
			_blown_back()
	else:
		_safe_in -= delta
		if _safe_in <= 0.0:
			_safe_in = 0.4
			var p := global_position
			if stand_kind == 1 or Vector2(p.x, p.z).length() < 41.0:
				_safe = p
	if act.is_empty() and dash_t <= 0.0:
		if guarding:
			face(aim)
		elif want.length() > 0.1:
			face(want)
	if act.is_empty() or act.get("legs", false):
		_loco()
	var lean := Vector2.ZERO
	if gliding:
		lean = Vector2(0.38, 0)
	elif not grounded and act.is_empty():
		lean = Vector2(0.15 if vel.y > 0.0 else -0.05, 0)
	elif act.is_empty() and speed_now > 4.0:
		lean = Vector2(clampf((speed_now - 4.0) * 0.05, 0.0, 0.34), clampf(angle_difference(yaw, face_yaw) * 0.35, -0.35, 0.35))
	rig.lean = rig.lean.lerp(lean, 1.0 - exp(-10.0 * delta))
	if grounded and speed_now > 2.0 and act.is_empty():
		_steps += delta * speed_now
		if _steps > 3.4:
			_steps = 0.0
			Snd.play("footstep_0%d" % randi_range(1, 3), global_position, -15.0, randf_range(0.95, 1.15))
			G.fx.splash(global_position, 3, 1.6)


func _loco() -> void:
	if not grounded:
		var clip := rig.run_clip  # the puppet shows what he does up there; below it the clip waits
		if rig.current != "air:" + clip:
			rig.play(clip, 0.0, 0.16, 0.12)
			rig.current = "air:" + clip
		return
	rig.loco(speed_now)


func glide(on: bool) -> void:
	if gliding == on:
		return
	gliding = on
	rig.current = ""
	if on:
		guard(false)
		Snd.play("paper_01", global_position, -5.0, 0.85)
		G.fx.ring(global_position + Vector3(0, tall + 0.6, 0), WARM, 0.6, 0.3, 1.2)


func jump() -> bool:
	if busy() and not act.get("jumps", false):
		return false
	if grounded or air_time < 0.12:
		jumps = 1
	elif jumps < 2:
		jumps = 2
		G.fx.ring(global_position + Vector3(0, 0.2, 0), RAIN, 0.7, 0.35, 1.4)
		G.fx.splash(global_position, 10, 3.0)
		if want.length() > 0.2:
			vel.x = want.x * maxf(speed_now, RUN)
			vel.z = want.z * maxf(speed_now, RUN)
	else:
		return false
	cancel()
	guard(false, true)
	grounded = false
	air_time = 0.0
	vel.y = (JUMP if jumps == 1 else JUMP * 0.95) * (1.18 if perks.has("dive") else 1.0)
	rig.current = ""
	Snd.play("step_back_02", global_position, -9.0, 1.1)
	return true


func left_ground() -> void:
	air_time = 0.0
	if jumps == 0:
		jumps = 1


## Down on Rain while it spins in the air: up again.
func _spring() -> void:
	if toss.is_empty() or toss.phase != 1 or vel.y > -0.5 or age < _dried:
		return
	var d: Vector3 = global_position - toss.spot
	if Vector2(d.x, d.z).length() < 1.6 and d.y > -0.7 and d.y < 0.7:
		_dried = age + 0.3
		_thrown_up(17.0)
		rain.want = 1.25
		G.fx.splash(toss.spot, 22, 6.0)


func _thrown_up(speed: float) -> void:
	if act.get("name", "") == "plunge":
		speed *= 1.18
		cancel()
	grounded = false
	stand = -999.0
	vel.y = speed
	jumps = 1
	air_time = 0.0
	dashes = most_dashes()
	rig.current = ""
	Snd.play("lantern_catch", global_position, -2.0, 0.72 + speed * 0.012)
	G.fx.petals(global_position, Color("ffd0e0"), 12, 5.0)
	G.fx.ring(global_position, Color.WHITE, 0.9, 0.35, 1.8)


func landed(speed: float) -> void:
	if stand_kind >= 2:
		var up: float = G.world.bounce(stand_kind - 2)
		_thrown_up(up if hold_jump or act.get("name", "") == "plunge" or not auto.is_empty() else up * 0.72)
		return
	jumps = 0
	air_time = 0.0
	glide(false)
	rig.current = ""
	if act.get("name", "") == "plunge":
		_plunge_land()
	elif speed > 11.0:
		G.fx.splash(global_position, 12, 3.5)
		Snd.play("footstep_01", global_position, 0.0, 0.8)


func _blown_back() -> void:
	cancel()
	glide(false)
	global_position = _safe + Vector3(0, 9.0, 0)
	vel = Vector3.ZERO
	jumps = 1
	untouchable = 1.0
	G.fx.petals(global_position, Color.WHITE, 20, 7.0)
	G.hud.number(global_position + Vector3(0, 2, 0), "Whoops! Hold Space to glide", Color.WHITE, 0.9)
	Snd.play("dash_02", global_position, 0.0, 0.7)


# ---------------------------------------------------------------- actions
func start(id: String, seconds: float, opts := {}) -> void:
	guard(false, true)
	act = {"name": id, "t": 0.0, "len": seconds, "free": opts.get("free", seconds), "events": opts.get("events", []), "move": opts.get("move", 0.0), "pose": opts.get("pose", id)}
	for k: String in ["legs", "hang", "jumps", "tick", "firm"]:
		if opts.has(k):
			act[k] = opts[k]
	glide(false)
	fight_until = age + 4.0
	_acts += 1
	var m: Dictionary = Moves.R[act.pose]
	_steps_to = m.get("feet", []).duplicate()
	for sheet: Array in Moves.paint(act.pose, puppet):
		var ink: String = "rain" if sheet[3] == "plain" and id == "strike" and perks.has("soak") else sheet[3]
		_strokes.append([sheet[0], sheet[1], sheet[2], ink, null, randf(), 0.0, _acts, sheet[4]])


func cancel() -> void:
	if act.is_empty():
		return
	act = {}
	lunge_t = 0.0
	_steps_to = []
	rig.current = ""


func _act(delta: float) -> void:
	if act.is_empty():
		if queued != "":
			_go()
		return
	act.t += delta if freeze <= 0.0 else delta * 0.08  # a hit lands: the blade bites, and creeps on
	var ev: Array = act.events
	while not ev.is_empty() and act.t >= ev[0][0]:
		var e: Array = ev.pop_front()
		(e[1] as Callable).call()
		if act.is_empty():
			return
	if act.has("tick"):
		(act.tick as Callable).call(delta)
		if act.is_empty():
			return
	if queued != "" and act.t >= act.free:
		_go()
	elif act.t >= act.len:
		cancel()


func _go() -> void:
	var what := queued
	queued = ""
	if what == "strike":
		strike()
	else:
		skill(what)


func strike() -> void:
	if busy():
		if act.name != "plunge":
			queued = "strike"
		return
	if guarding:
		guard(false)
		if not act.is_empty():
			return
	if not grounded and air_time > 0.12 and global_position.y - G.world.floor_at(global_position.x, global_position.y, global_position.z).x > 1.5:
		_plunge()
		return
	if age > chain_until:
		chain = 0
	var a: Array = COMBO[chain % COMBO.size()]
	var last := chain % COMBO.size() == COMBO.size() - 1
	var m: Dictionary = Moves.R[a[0]]
	var moving := want.length() > 0.3 and target == null
	leap_at(4.8, 1.45, 0.22 if last else 0.10)
	var rush := func() -> void:
		Snd.play("cut_wide" if last or a[0] == "cut3" else "cut_0%d" % randi_range(1, 3), global_position, -5.0, randf_range(0.94, 1.06) * (0.9 if last else 1.0))
		Snd.play("swing_heavy_0%d" % randi_range(1, 3) if last else "swing_0%d" % randi_range(1, 3), global_position, -9.0, randf_range(0.9, 1.06))
	var events := [[maxf(m.hit - 0.055, 0.0), rush], [m.hit, _land_cut.bind(a, false)]]
	if m.has("again"):
		events.append([m.again, _land_cut.bind(a, true)])
	start("strike", m.len, {"pose": a[0], "free": m.free, "events": events, "move": 0.7 if moving else 0.25, "legs": moving, "jumps": true})
	chain += 1
	chain_until = age + m.len + 0.8


## The moment a cut lands.
func _land_cut(a: Array, second: bool) -> void:
	var id: String = a[0]
	var last := id == "cut5"
	var strong := 1.6 if last and perks.has("red") else 1.0
	var reach_: float = a[1]
	var power_: float = a[3]
	var push: float = a[4]
	if last:
		# the combo ends with the paper: Sun snaps open where the two meet
		reach_ *= 1.25 if perks.has("red") else 1.0
		_count("red")
		G.world.bloom(global_position, 4.2)
		G.fx.petals(middle() + dir() * 0.9, Color("ffc0a0"), 20, 8.0, 0.6)
		G.fx.canopy(global_position + dir() * 0.7, 3.2, PAPER, 0.62)
		G.fx.star(middle() + dir() * 1.5, WARM, 2.0, 0.18)
		var side_ := dir().cross(Vector3.UP)
		for s: float in [-1.0, 1.0]:
			G.fx.gash(middle() + dir() * 1.6, (side_ * s + Vector3(0, -0.85, 0)) * 2.1, WARM, 0.22, 0.22)
		G.fx.splash(global_position + dir() * 1.2, 16, 6.0)
		G.fx.quake(0.26)
		Snd.play("paper_great", global_position, -1.0, randf_range(0.96, 1.04))
	elif id == "cut4" and second:
		power_ = 1.12
		push = 2.6
		var at := middle() + dir() * 1.15
		G.fx.ring(at, WARM, 0.7, 0.26, 1.7)
		G.fx.petals(at, Color("ffd9c4"), 9, 6.0, 0.5, 0.8)
		G.fx.splash(at - Vector3(0, 0.3, 0), 9, 5.0)
		Snd.play("paper_0%d" % randi_range(1, 2), global_position, -2.0, randf_range(0.95, 1.05))
	elif id == "cut4":
		G.fx.gash((sun.tip() + rain.tip()) * 0.5, dir() * 1.1 + Vector3(0, 0.05, 0), PALE, 0.09, 0.14)
	var b := Basis(Vector3.UP, yaw)
	var way: Vector3 = b * (AWAY[id] as Vector3).normalized()
	var got := sweep(reach_, a[2], power_ * strong, {"heavy": last, "knock": push, "stop": 0.10 if last else (0.035 if second or id == "cut3" else 0.06), "col": SUN if last else PALE, "sun": last, "wet": not last and perks.has("soak"), "way": way})
	if got > 0:
		Snd.play("slice_0%d" % randi_range(1, 3), global_position, -8.0, randf_range(0.92, 1.08))
	if not G.cam.fixed.is_empty():
		return
	# the view goes a little with the edge, more when it bites
	var right := G.cam.eye.global_basis.x
	var much := (0.16 if last else 0.075) * (1.0 if got > 0 else 0.45)
	G.cam.give(Vector2(way.dot(right), way.y) * much, -way.dot(right) * much * 0.16)


## Toward the target, fast, so every swing lands: stops a blade's length short.
func leap_at(most_far := 4.8, short := 1.45, least := 0.10) -> void:
	if target != null:
		var d := flat_to(target.global_position)
		face(d, true)
		var gap := d.length() - target.radius - short
		if gap > 0.15 and gap < most_far:
			var seconds := maxf(0.10 + gap * 0.022, least)
			lunge = d.normalized() * gap / seconds
			lunge_t = seconds
			return
	else:
		face(aim, true)
	lunge = aim * 3.4
	lunge_t = 0.10


func skill(k: String) -> bool:
	if busy() and act.name != "strike":
		if act.name != "plunge":
			queued = k
		return false
	match k:
		"e":
			if not toss.is_empty():
				if toss.phase == 1:
					_call_back()
				return true
			if cool.e > 0.0:
				return refuse("e")
			cool.e = wait_for("e")
			_throw()
		"q":
			if cool.q > 0.0:
				return refuse("q")
			cool.q = wait_for("q")
			_pinwheel()
		"r":
			if shine < 100.0:
				return refuse("r")
			shine = 0.0
			_sunshower()
	return true


## Too early: the button shakes and ticks.
func refuse(k: String) -> bool:
	if age - float(refused.get(k, -9.0)) > 0.25:
		Snd.play("block_02", Vector3.INF, -20.0, 1.9)
	refused[k] = age
	return false


func wait_for(k: String) -> float:
	return COOL[k] * (0.6 if perks.has(k) else 1.0)


func _count(what: String) -> void:
	tally[what] = int(tally.get(what, 0)) + 1


## E: Rain flies out open and hangs there, a saw of water. Jump on it, or call it back.
func _throw() -> void:
	face(aim, true)
	var far := 7.0
	if target != null:
		far = clampf(flat_to(target.global_position).length() - target.radius * 0.6, 2.0, 11.0)
	var spot := global_position + aim * far
	spot.y = maxf(G.world.floor_at(spot.x, global_position.y, spot.z, 2.0).x, global_position.y - 2.0) + 1.35
	var go := func() -> void:
		toss = {"phase": 0, "t": 0.0, "from": rain.global_position, "spot": spot, "hit": 0.0}
		rain.want = 1.0
		rain.spin = 3.6
		Snd.play("skill_blade_spiral", global_position, -3.0, 1.1)
	var m: Dictionary = Moves.R.throw
	start("throw", m.len, {"free": m.free, "events": [[m.hit, go]], "move": 0.3, "jumps": true})
	Snd.play("swing_heavy_01", global_position, -4.0)


func _call_back() -> void:
	toss.phase = 2
	toss.t = 0.0
	toss.from = toss.spot


func _toss(delta: float) -> void:
	if toss.is_empty():
		return
	toss.t += delta
	var at: Vector3 = toss.spot
	match int(toss.phase):
		0:
			var k: float = clampf(toss.t / 0.30, 0.0, 1.0)
			at = (toss.from as Vector3).lerp(toss.spot, 1.0 - pow(1.0 - k, 2.0)) + Vector3(0, sin(PI * k) * 0.8, 0)
			if k >= 1.0:
				toss.phase = 1
				toss.t = 0.0
				G.world.bloom(toss.spot, 3.4)
		1:
			at += Vector3(0, sin(toss.t * 5.0) * 0.08, 0)
			if toss.t > (6.0 if perks.has("e") else 3.4):
				_call_back()
		2:
			var k: float = clampf(toss.t / 0.34, 0.0, 1.0)
			at = (toss.from as Vector3).lerp(middle(), k * k)
			if k >= 1.0:
				toss = {}
				rain.want = 0.0
				rain.spin = 0.0
				rain.glow_want = 0.0
				Snd.play("block_01", global_position, -9.0, 1.5)
				return
	toss["at"] = at
	rain.spin = 3.6
	rain.glow_want = 0.5
	G.fx.spark(at + Vector3(randfn(0, 0.5), 0, randfn(0, 0.5)), Vector3(randfn(0, 3), 1.5, randfn(0, 3)), 0.45, 0.09, Color("bfe4ff"), Fx.STREAK, 14.0, 1.5)
	toss.hit -= delta
	if toss.hit <= 0.0:
		toss.hit = 0.30
		G.fx.slash(at + Vector3(0, -0.1, 0), randf() * TAU, 2.3, RAIN, 6.0, 0.0, 0.26, false, 0.35)
		var c := sweep(2.35, 360.0, 0.62, {"at": at - Vector3(0, 1.0, 0), "knock": -1.6, "wet": true, "col": RAIN, "stop": 0.0})
		if c > 0:
			Snd.play("skill_crystal_flurry_cut_0%d" % randi_range(1, 3), at, -8.0, 1.2)


## Q: both open, he is a top. It soaks, and the last turn brings the sun.
func _pinwheel() -> void:
	_whirl = 0.24
	var spin := func(delta: float) -> void:
		_whirl -= delta
		if _whirl <= 0.0 and act.t < 1.25:
			_whirl = 0.21
			_count("spun")
			sweep(2.8, 360.0, 0.55, {"knock": -1.2, "wet": true, "col": RAIN, "stop": 0.0, "way": dir().cross(Vector3.UP) * -1.0})
			G.world.bloom(global_position, 2.8)
			Snd.play("swing_0%d" % randi_range(1, 3), global_position, -6.0, 1.15)
	var end := func() -> void:
		G.fx.canopy(global_position, 4.2, PAPER)
		G.fx.petals(middle(), Color("ffd0b0"), 26, 9.0, 1.0)
		G.fx.quake(0.3)
		G.world.bloom(global_position, 5.0)
		sweep(4.0, 360.0, 1.8, {"heavy": true, "knock": 5.0, "sun": true, "col": SUN, "stop": 0.12})
		Snd.play("skill_crystal_flurry_fan", global_position, -3.0, 0.95)
		Snd.play("paper_great", global_position, -2.0, 1.1)
	var m: Dictionary = Moves.R.spin
	start("spin", m.len, {"free": m.free, "events": [[1.34, end]], "move": 0.72, "tick": spin})
	Snd.play("skill_blade_spiral", global_position, -2.0, 0.9)


## R: up into the air, both open, and the clouds break.
func _sunshower() -> void:
	untouchable = 2.2
	G.cam.kick = 1.0
	vel.y = 8.0
	grounded = false
	var burst := func() -> void:
		G.game.sunshine = 7.0
		G.world.rainbow = 1.0
		hp = minf(hp + 2.0, max_hp)
		G.hud.pulse = 1.0
		G.world.bloom(global_position, 16.0)
		G.fx.quake(0.6)
		G.fx.wave(global_position, 15.0, WARM, 0.8)
		G.fx.wave(global_position, 9.0, RAIN, 0.6)
		for k in 7:
			G.fx.ring(middle(), Color.from_hsv(k / 7.0, 0.55, 1.0), 0.8 + k * 0.30, 0.55 + k * 0.05, 3.2)
		G.fx.petals(middle(), Color("fff0c0"), 60, 14.0, 1.5, 2.0)
		for m: Actor in G.game.foes.duplicate():
			if m.alive and flat_to(m.global_position).length() < 24.0:
				G.fx.beam(m.global_position, 0.8 + m.radius, 26.0, WARM, 0.9, 1.0)
				m.soaked = maxf(m.soaked, 1.0)
				strike_one(m, 5.2, {"heavy": true, "knock": 5.0, "lift": 6.0, "sun": true, "col": WARM})
		Snd.play("weapon_awaken", global_position, 2.0, 0.8)
		Snd.play("shiori_cleanse", global_position, 2.0, 1.0)
	start("shower", 1.9, {"free": 1.6, "events": [[0.62, burst]], "move": 0.2, "firm": true, "tick": func(_d: float) -> void:
		vel.y = maxf(vel.y, 0.0) if act.t < 1.35 else vel.y})
	Snd.play("sea_draw", global_position, -2.0, 1.4)


func most_dashes() -> int:
	return 3 if perks.has("dash") else 2


func dodge() -> bool:
	if dashes <= 0:
		return refuse("dash")
	if dash_t > 0.0 or act.get("firm", false):
		return false
	if dashes == most_dashes():
		cool.dash = COOL.dash
	dashes -= 1
	cancel()
	guard(false, true)
	glide(false)
	var d := want.normalized() if want.length() > 0.2 else dir()
	dash_v = d * 22.0
	dash_t = 0.20
	untouchable = maxf(untouchable, 0.30)
	_dash_age = age
	if not grounded:
		vel.y = maxf(vel.y, 2.0)
	face(d, true)
	G.fx.splash(global_position, 16, 5.0)
	for i in 8:
		G.fx.spark(middle() + Vector3(randfn(0, 0.3), randfn(0, 0.45), randfn(0, 0.3)), -d * randf_range(1, 6), 0.4, 0.13, RAIN, Fx.STREAK, 0.0, 2.0)
	Snd.play("dash_0%d" % randi_range(1, 3), global_position, -3.0, 0.95)
	return true


# ---------------------------------------------------------------- the open umbrella
## Right button: Sun opens at once and holds everything off. What it catches it keeps; folded, Rain lets it fly.
func guard(on: bool, quietly := false) -> void:
	if guarding == on:
		return
	if on and (not alive or gliding or not grounded or (busy() and act.name != "strike") or dash_t > 0.0):
		return
	if on:
		cancel()
		guard_since = age if age - _folded > 0.6 else age - 9.0  # tapping does not make every block a POP
		sun.want = 1.0
		_petal = 0.12
		fight_until = age + 3.0
		G.fx.ring(middle() + aim * 0.8, WARM, 0.5, 0.22, 1.4)
		Snd.play("paper_0%d" % randi_range(1, 2), global_position, -4.0, randf_range(1.0, 1.1))
	guarding = on
	rig.current = ""
	if not on:
		_folded = age
	if not on and not quietly and water >= 1.0:
		_water_blade()


func _water_blade() -> void:
	var drops := mini(int(water), 3)
	water -= drops
	if target != null and is_instance_valid(target) and target.alive:
		aim = flat_to(target.global_position).normalized()  # the guard faced where he looks; the blade goes where the foe is
	face(aim, true)
	var fire := func() -> void:
		shots.append([middle() + dir() * 0.8, dir(), (9.0 + 3.0 * drops) * (1.4 if perks.has("blade") else 1.0), drops, []])
		G.fx.splash(middle() + dir(), 14 + drops * 6, 7.0)
		Snd.play("skill_passing_cut", global_position, -1.0, 1.15 - drops * 0.08)
	var m: Dictionary = Moves.R.blade
	start("blade", m.len, {"free": m.free, "events": [[m.hit, fire]], "move": 0.2, "jumps": true})


func _shots(delta: float) -> void:
	for s: Array in shots:
		var go: float = minf(24.0 * delta, s[2])
		s[2] -= go
		s[0] += s[1] * go
		var wide: float = (1.0 + 0.45 * s[3]) * (1.3 if perks.has("blade") else 1.0)
		G.fx.slash(s[0] - s[1] * wide * 0.7, atan2(-s[1].x, -s[1].z), wide * 1.25, RAIN, 2.3, 0.12, 0.17, false, 0.45)
		G.fx.splash(s[0] - Vector3(0, 0.5, 0), 3, 3.0)
		for m: Actor in G.game.foes.duplicate():
			if m.alive and not s[4].has(m) and Vector2(m.global_position.x - s[0].x, m.global_position.z - s[0].z).length() < wide + m.radius and s[0].y < m.global_position.y + m.tall + 0.5 and s[0].y > m.global_position.y - 0.6:
				s[4].append(m)
				_count("blade")
				strike_one(m, (0.9 + 0.75 * s[3]) * (1.5 if perks.has("blade") else 1.0), {"heavy": s[3] > 1, "knock": 4.0, "wet": true, "col": RAIN, "from": s[0] - s[1]})
	shots = shots.filter(func(s: Array) -> bool: return s[2] > 0.01)


# ---------------------------------------------------------------- from the air
func _plunge() -> void:
	start("plunge", 3.0, {"move": 0.4, "firm": true, "tick": func(_d: float) -> void:
		# the drill winds the rain round it
		for i in 3:
			var a: float = act.t * 26.0 + TAU * i / 3.0
			var o := Vector3(cos(a), 0, sin(a))
			G.fx.spark(global_position + o * 0.42 + Vector3(0, 0.15 + 0.2 * i, 0), Vector3(-o.z, 0, o.x) * 7.0 + Vector3(0, 9.0, 0), 0.26, 0.10, WARM if i == 0 else Color("bfe4ff"), Fx.STREAK, 0.0, 2.0)})
	if target != null:
		var d := flat_to(target.global_position)
		face(d, true)
		if d.length() < 11.0:
			lunge = d.normalized() * maxf(d.length() - target.radius * 0.7, 0.0) / 0.30
			lunge_t = 0.30
	vel.y = -30.0
	air_time = 0.0
	act["from"] = global_position.y
	Snd.play("swing_heavy_02", global_position, 0.0, 0.85)


func _plunge_land() -> void:
	var fell: float = clampf(float(act.get("from", global_position.y)) - global_position.y, 0.0, 24.0)
	var r := 3.2 + fell * 0.12
	cancel()
	G.fx.canopy(global_position, r * 1.05, PAPER, 0.85)
	G.fx.splash(global_position, 30, 8.0)
	G.fx.petals(global_position + Vector3(0, 0.4, 0), Color("ffd0b0"), 20, 8.0, 1.0)
	G.fx.quake(0.35 + fell * 0.02)
	G.world.bloom(global_position, r * 1.3)
	Snd.play("skill_shieldquake", global_position, -2.0, 1.2)
	Snd.play("paper_great", global_position, -3.0, 0.92)
	var m: Dictionary = Moves.R.land
	start("land", m.len, {"free": m.free, "jumps": true})
	sweep(r, 360.0, (1.8 + fell * 0.14) * (1.7 if perks.has("dive") else 1.0), {"heavy": true, "lift": 6.0, "knock": 3.0, "sun": true, "col": SUN, "stop": 0.10})


# ---------------------------------------------------------------- blows
func sweep(reach_: float, degrees: float, strength: float, opts := {}) -> int:
	var at: Vector3 = opts.get("at", global_position)
	var ahead := dir()
	var count := 0
	for m: Actor in G.game.foes.duplicate():
		if not m.alive:
			continue
		var d := m.global_position - at
		var high := d.y
		d.y = 0.0
		var l := d.length()
		if l > reach_ + m.radius or high > 3.0 or high < -(2.6 + m.tall):
			continue
		if degrees < 359.0 and l > m.radius + 0.6 and ahead.angle_to(d) > deg_to_rad(degrees * 0.5) + atan2(m.radius, l):
			continue
		if strike_one(m, strength, opts):
			count += 1
	if count > 0:
		freeze = maxf(freeze, opts.get("stop", 0.05))
	return count


func strike_one(m: Actor, strength: float, opts := {}) -> bool:
	var crit := randf() < 0.12
	var from: Vector3 = opts.get("from", opts.get("at", global_position))
	var away := m.global_position - from
	away.y = 0.0
	var blow := {"amount": power * strength * randf_range(0.92, 1.08) * (1.7 if crit else 1.0), "heavy": opts.get("heavy", false), "knock": away.normalized() * float(opts.get("knock", 0.0)), "lift": opts.get("lift", 0.0), "by": self, "sun": opts.get("sun", false), "wet": opts.get("wet", false), "way": opts.get("way", Vector3.ZERO)}
	var was_wet := m.soaked > 0.0
	var done := m.hurt(blow)
	if done <= 0.0:
		return false
	shine = minf(shine + (0.8 + strength * 0.75) * (1.6 if perks.has("r") else 1.0), 100.0)
	water = minf(water + 0.09, 3.0)
	combo += 1
	tally["best"] = maxi(int(tally.get("best", 0)), combo)
	combo_until = age + 3.0
	fight_until = maxf(fight_until, age + 4.0)
	var spot := m.middle() - away.normalized() * m.radius * 0.7
	spot.y = clampf(spot.y, m.global_position.y + 0.4, maxf(global_position.y, m.global_position.y) + 2.0)
	var col: Color = opts.get("col", SUN)
	G.fx.hit(spot, spot - away, col, blow.heavy, crit, opts.get("way", Vector3.ZERO))
	G.hud.damage(spot + Vector3(randfn(0, 0.3), 0.4, randfn(0, 0.3)), done, crit, blow.heavy)
	Snd.play(("hit_crit_0%d" if crit else "hit_0%d") % randi_range(1, 3), spot, -2.0 if blow.heavy or crit else -6.0, randf_range(0.92, 1.1))
	if blow.heavy or crit:
		m.freeze = maxf(m.freeze, 0.08)
		G.fx.quake(0.10)
	if blow.wet:
		m.soaked = 5.0
	elif blow.sun and was_wet:
		_rainbow(m)
	return true


## Sun on someone soaked.
func _rainbow(m: Actor) -> void:
	m.soaked = 0.0
	_count("rainbow")
	if perks.has("rainbow"):
		hp = minf(hp + 0.5, max_hp)
		G.hud.pulse = 0.6
	# several at once go off one after the other
	_arcs.append([maxf(age, _arcs[-1][0] + 0.07 if not _arcs.is_empty() else age), m, m.middle(), m.global_position])


func _rainbows() -> void:
	while not _arcs.is_empty() and age >= _arcs[0][0]:
		var a: Array = _arcs.pop_front()
		if is_instance_valid(a[1]) and a[1].alive:
			_burst(a[1].middle(), a[1].global_position)
		else:
			_burst(a[2], a[3])


func _burst(at: Vector3, foot: Vector3) -> void:
	var far := 3.8 * (1.6 if perks.has("rainbow") else 1.0)
	G.hud.number(at + Vector3(0, 1.0, 0), "RAINBOW!", Color("ffe9a8"), 1.35, true)
	for k in 7:
		var c := Color.from_hsv(k / 7.0, 0.62, 1.0)
		G.fx.ring(at, c, 0.5 + k * 0.16, 0.40 + k * 0.05, 2.4)
		G.fx.burst(at, c, 5, 12.0, 0.17, 0.5, 0.5, 8.0)
	G.fx.wave(foot, far * 1.2, Color("fff0b8"), 0.5)
	G.world.bloom(foot, 5.0)
	G.fx.quake(0.28)
	Snd.play("small_bell_0%d" % randi_range(1, 3), at, 2.0, 1.25)
	Snd.play("shiori_heal", at, -4.0, 1.5)
	shine = minf(shine + 6.0, 100.0)
	for o: Actor in G.game.foes.duplicate():
		if o.alive and o.flat_to(foot).length() < far + o.radius:
			var done := o.hurt({"amount": power * 2.6, "heavy": true, "knock": (o.global_position - foot).normalized() * 3.0, "lift": 4.0, "by": self, "sun": false, "wet": false, "daze": 1.6})
			if done > 0.0:
				G.hud.damage(o.middle() + Vector3(0, 0.6, 0), done, true, true)


## Returns -1 when the blow was thrown back.
func hurt(blow: Dictionary) -> float:
	if not alive:
		return 0.0
	if untouchable > 0.0:
		if age - _dash_age < 0.32 and age > _slip:
			_slip = age + 1.2
			_count("slip")
			shine = minf(shine + 8.0, 100.0)
			water = minf(water + 1.0, 3.0)
			G.game.bend(0.30, 0.50)
			G.hud.number(middle() + Vector3(0, 0.9, 0), "SLIPPED", Color("bfe9ff"), 1.2, true)
			G.fx.ring(middle(), Color("bfe9ff"), 1.0, 0.4, 2.6)
			Snd.play("lantern_catch", global_position, 0.0, 1.3)
		return 0.0
	fight_until = age + 5.0
	var from := flat_to(blow.get("at", global_position + dir()))
	if guarding and (from.length() < 0.6 or absf(angle_difference(yaw, atan2(-from.x, -from.z))) < 1.8):
		if age - guard_since < (0.46 if perks.has("pop") else 0.30):
			_pop(blow, from)
			return -1.0
		_count("block")
		water = minf(water + 1.0, 3.0)
		shove += -from.normalized() * 5.5
		sun.want = 0.9
		var spot := middle() + from.normalized() * 0.9
		G.fx.star(spot, WARM, 1.0)
		G.fx.splash(spot, 14, 5.0)
		G.fx.quake(0.15)
		Snd.play("block_0%d" % randi_range(1, 3), global_position, -2.0)
		return 0.0
	cancel()
	blow = blow.duplicate()
	blow.amount = 0.0 if G.game.state == "lesson" else float(blow.amount) * G.game.harm
	G.game.blows.append([blow.get("what", ""), minf(blow.amount, hp), G.cam.sees(blow.get("at", global_position) + Vector3(0, 1, 0))])
	hp = maxf(hp - float(blow.amount), 0.0)
	untouchable = 0.75
	shove += blow.get("knock", Vector3.ZERO)
	if blow.get("lift", 0.0) > 0.0:
		vel.y = blow.lift
		grounded = false
	rig.flash(0.9)
	_reel = Vector3(-34.0, randf_range(-16.0, 16.0), 0)
	G.hud.hit_glow = 1.0
	G.fx.quake(0.45)
	Snd.play("hurt_0%d" % randi_range(1, 2), global_position, -3.0)
	if hp <= 0.0:
		alive = false
		guard(false, true)
		glide(false)
		if not toss.is_empty():
			_call_back()
		rig.play("death", 1.5, 0.08, 0.0)
		rig.current = "death"
		fallen = 0.0
		Snd.play("hero_death", global_position)
		G.game.hero_fell()
	return blow.amount


## Opened at the last moment: whatever came goes back.
func _pop(blow: Dictionary, from: Vector3) -> void:
	untouchable = 0.35
	_count("pop")
	sun.want = 1.0
	sun.open = 1.3
	water = minf(water + 2.0, 3.0)
	shine = minf(shine + 12.0, 100.0)
	var d := from.normalized() if from.length() > 0.1 else dir()
	var spot := middle() + d * 0.9
	G.fx.star(spot, Color("fff0b8"), 2.6, 0.22)
	G.fx.ring(spot, WARM, 1.0, 0.35, 2.4)
	G.fx.burst(spot, WARM, 22, 14.0, 0.18)
	G.fx.wave(global_position, 5.0, WARM)
	G.world.bloom(global_position, 4.5)
	G.fx.quake(0.35)
	G.game.bend(0.25, 0.35)
	G.hud.number(middle() + Vector3(0, 0.9, 0), "POP!", Color("ffe08a"), 1.5, true)
	Snd.play("guard_break", global_position, 0.0, 1.35)
	var by: Variant = blow.get("by")
	for m: Actor in G.game.foes.duplicate():
		if m.alive and (m.flat_to(global_position).length() < 4.4 + m.radius):
			m.hurt({"amount": power * 1.6, "heavy": true, "knock": -m.flat_to(global_position).normalized() * 7.0, "lift": 3.0, "by": self, "sun": true, "wet": false, "daze": 1.8, "popped": is_instance_valid(by) and by == m})
			if m.alive and m.soaked > 0.0:
				_rainbow(m)


func rise(at: Vector3) -> void:
	alive = true
	hp = max_hp
	water = 0.0
	guarding = false
	_arcs.clear()
	act = {}
	queued = ""
	untouchable = 2.0
	global_position = at
	vel = Vector3.ZERO
	rig.current = ""
	Snd.play("respawn", at)


# ---------------------------------------------------------------- his body and the umbrellas
## Chooses the pose (scripts/actors/moves.gd), lets the puppet take it, and puts each umbrella in its fist.
func _body(delta: float) -> void:
	var d := delta if freeze <= 0.0 else delta * 0.08
	var id := ""
	var t := age
	var legs := "stand"        # stand: planted, he steps when he must; steps: as the move says; float; clip
	var half := 0.05           # how fast the last pose gives way
	if not alive:
		pass
	elif not act.is_empty():
		id = act.pose
		t = act.t
		half = 0.022
		var whirls: bool = Moves.R[id].get("whirls", false)
		legs = "clip" if act.get("legs", false) and grounded else ("float" if whirls or not grounded else "steps")
		if whirls and id == "spin" and t > 1.20:
			legs = "steps"
	elif dash_t > 0.0 or (age - _dash_age < 0.26 and speed_now > 7.5):
		id = "dash"
		legs = "float"
		half = 0.018
	elif guarding:
		id = "guard"
		half = 0.016
		legs = "clip" if speed_now > 0.7 else "stand"
	elif gliding:
		id = "glide"
		legs = "float"
	elif not grounded:
		id = "air"
		legs = "float"
	elif show_off:
		id = "parasol"
		legs = "clip"
		half = 0.09
	elif armed:
		id = "ready" if speed_now < 0.7 else "carry"
		legs = "stand" if id == "ready" else "clip"
		half = 0.06
	if id == "":
		puppet.pose(delta, 0.0, false, 6.0)
		rig.basis = Basis.IDENTITY.slerp(rig.basis.orthonormalized(), exp(-14.0 * delta))
	else:
		var key := id + (str(_acts) if not act.is_empty() else "")
		var fresh := key != _doing
		Moves.pose(id, t, _goal)
		_liven(id, t, d)
		if puppet.upper <= 0.0 and puppet.lower <= 0.0:
			puppet.jump_to(_goal)
		puppet.follow(_goal, d, fresh, half)
		if fresh:
			_doing = key
			if legs == "float":
				_float_to(id)
		rig.basis = Puppet.stand(puppet.now)
		_walk(id, legs, d)
		puppet.pose(delta, 1.0, legs != "clip", 9.0 if show_off else 16.0)
	_paper(id, d)
	_hold(delta)
	_paint(d)


## What no table can say: breath, the swing of a run, a drill's turning, a blow taken.
func _liven(id: String, t: float, delta: float) -> void:
	var p := _goal
	match id:
		"ready", "guard":
			var s := sin(age * 2.3)
			p[Puppet.CPITCH] += 1.6 * s
			p[Puppet.HY] += 0.006 * s
			for o: int in [Puppet.RY, Puppet.LY]:
				p[o] += 0.007 * sin(age * 2.3 - 0.7)
			p[Puppet.RBY] += 0.035 * sin(age * 2.3 - 1.0)
			p[Puppet.LBY] += 0.035 * sin(age * 2.3 - 1.5) * (1.0 if id == "ready" else 0.3)
		"carry":
			var length := rig.length(rig.legs.assigned_animation)
			var s := TAU * rig.legs.current_animation_position / maxf(length, 0.1) if rig.legs.is_playing() else 0.0
			p[Puppet.CYAW] += 10.0 * sin(s)
			p[Puppet.RY] += 0.020 * sin(2.0 * s)
			p[Puppet.LY] += 0.020 * sin(2.0 * s)
			p[Puppet.RBY] += 0.07 * sin(2.0 * s - 0.8)
			p[Puppet.LBY] += 0.07 * sin(2.0 * s - 0.8)
		"plunge":
			p[Puppet.TURN] = maxf(t - 0.05, 0.0) * 1150.0
		"air":
			var up := clampf(vel.y / 11.0, -1.0, 1.0)
			p[Puppet.RY] -= 0.10 * up
			p[Puppet.LY] -= 0.10 * up
			p[Puppet.CPITCH] += 8.0 * up
	_reel = _reel.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * delta))
	p[Puppet.CPITCH] += _reel.x
	p[Puppet.CROLL] += _reel.y
	p[Puppet.NPITCH] += _reel.x * 0.8


func _float_to(id: String) -> void:
	for f: Array in Moves.R[id].get("stance", Moves.R.air.stance if not grounded else []):
		puppet.step_to(f[0], 0.12, f[1], f[2], f[3], f[4], f[5])


func _walk(id: String, legs: String, delta: float) -> void:
	match legs:
		"steps", "float":
			while not _steps_to.is_empty():
				var next: Array = _steps_to[0]
				if act.is_empty() or act.t < next[1]:
					break
				_steps_to.pop_front()
				if legs == "steps" or Moves.R[id].get("whirls", false):
					var seconds: float = next[2] - next[1]
					puppet.step_to(next[0], maxf(seconds, lunge_t + 0.03), next[3], next[4], next[5], next[6], next[7])
		"stand":
			# he shifts a foot when it stands wrong, one at a time
			var stance: Array = Moves.R[id].get("stance", Moves.R.ready.stance)
			var stepping := not (puppet.feet.R.step as Array).is_empty() or not (puppet.feet.L.step as Array).is_empty()
			for f: Array in stance:
				var foot: Dictionary = puppet.feet[f[0]]
				if not stepping and (puppet.astray(f[0], f[1], f[2]) > 0.07 or absf(angle_difference(foot.yaw, rig.global_rotation.y + deg_to_rad(f[3]))) > 0.6):
					puppet.step_to(f[0], 0.17, f[1], f[2], f[3], f[4], 0.05)
					stepping = true
	puppet.walk(delta, legs == "float")


## How far each umbrella is open: what the pose says, and a little more when it flies through the air.
func _paper(id: String, delta: float) -> void:
	sun.want = _goal[Puppet.LOPEN] if id != "" else 0.0
	sun.glow_want = 0.62 if sun.want > 0.5 else 0.0
	if toss.is_empty():
		rain.want = _goal[Puppet.ROPEN] if id != "" else 0.0
		rain.glow_want = 0.55 if rain.want > 0.5 else 0.0
	for u: Umbrella in [sun, rain]:
		var tip := u.tip() - global_position
		var rush: Vector3 = (tip - (_tips.get(u, tip) as Vector3)) / maxf(delta, 0.001)
		var fast := rush.length()
		_tips[u] = tip
		_rush[u] = rush
		if u.want < 0.5 and armed:
			u.want += clampf((fast - 9.0) * 0.006, 0.0, 0.14)
		u.tick(delta)


func _hold(delta: float) -> void:
	for u: Umbrella in [sun, rain]:
		if u == rain and not toss.is_empty() and toss.has("at"):
			var up := Vector3.UP if toss.phase == 1 else (Vector3.UP + ((toss.spot as Vector3) - (toss.from as Vector3)).normalized() * 0.8)
			u.global_transform = Umbrella.pointing(toss.at - up.normalized() * 0.95, up, SIZE * 1.12)
			_drawn[u] = 1.0
			continue
		var in_hand := armed or not alive or show_off or (gliding and u == sun)
		_drawn[u] = move_toward(_drawn[u], 1.0 if in_hand else 0.0, delta * 8.0)
		var bone := "LeftHand" if u == sun else "RightHand"
		var way := 1.0 if u == sun else -1.0
		var hand := rig.hand(bone, GRIP[bone][0], GRIP[bone][1])
		if _drawn[u] < 1.0:
			var back := rig.hand("Spine", Vector3(0.17 * way, 0.27, -0.13 if u == sun else -0.16), Vector3(0, 0, 150.0 * way))
			hand = back.interpolate_with(hand, smoothstep(0.0, 1.0, _drawn[u]))
		hand.basis = hand.basis.orthonormalized().scaled(Vector3.ONE * SIZE)
		u.global_transform = hand
	var lit := clampf(sun.open, 0.0, 1.0) * clampf(sun.glow * 1.7, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("warm_now", lit)
	var w := sun.global_position
	RenderingServer.global_shader_parameter_set("warm_at", Vector4(w.x, w.y - 0.6, w.z, 5.6))


const STAYS := {"plain": 0.21, "rain": 0.26, "sun": 0.30}  ## seconds a bit of paint hangs in the air

## The edges paint: each sheet of light follows him while the blade is on its way, then hangs where it is and tears.
func _paint(delta: float) -> void:
	for s: Array in _strokes:
		var swinging: bool = not act.is_empty() and s[7] == _acts
		if s[4] == null:
			if not swinging or act.t < s[1]:
				continue
			s[4] = G.fx.trail(s[0], _where(), {"plain": PALE, "sun": SUN, "rain": RAIN}[s[3]])
		if swinging and act.t <= s[2]:
			s[6] = act.t - s[1]
			(s[4] as MeshInstance3D).global_transform = _where()
			if freeze <= 0.0:
				_shed(sun if s[8] == "L" else rain)
		else:
			s[6] += delta
		G.fx.stroke(s[4], s[6], s[2] - s[1], STAYS[s[3]], s[5])
	_strokes = _strokes.filter(func(s: Array) -> bool:
		var over: bool = s[6] > s[2] - s[1] + STAYS[s[3]] or (s[4] == null and (act.is_empty() or s[7] != _acts))
		if over and s[4] != null:
			G.fx.drop(s[4])
		return not over)


## Water flies off Rain's edge and petals off Sun's, the way they were going.
func _shed(u: Umbrella) -> void:
	var at := u.tip()
	var v: Vector3 = _rush.get(u, Vector3.ZERO) * 0.16
	if u == rain:
		for i in 2:
			G.fx.spark(at.lerp(u.global_position, randf() * 0.4), v * randf_range(0.6, 1.2) + Vector3(randfn(0, 1), randf_range(0, 2.5), randfn(0, 1)), randf_range(0.25, 0.5), randf_range(0.05, 0.11), Color("d8f0ff"), Fx.STREAK, 14.0, 1.6)
	else:
		G.fx.spark(at.lerp(u.global_position, randf() * 0.4), v * randf_range(0.4, 0.9) + Vector3(randfn(0, 1), randf_range(0.5, 2.0), randfn(0, 1)), randf_range(0.5, 0.9), randf_range(0.05, 0.09), Color("ffb79a").lerp(Color.WHITE, randf() * 0.5), Fx.PETAL, 2.0, 2.6, randf_range(5, 11))


func _where() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), global_position)
