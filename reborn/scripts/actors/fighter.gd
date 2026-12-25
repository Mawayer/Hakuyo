class_name Fighter
extends Actor
## Someone of the three callings, whoever steers him: the player (hero.gd) or the game (bot.gd). The one who steers
## sets `want` (where to go, 0 to 1), `aim` (where to strike) and `target`, and calls strike(), special(), skill(), dodge(), jump().

const RUN := 8.8
const SPRINT := 13.2
const JUMP := 11.6
const HAND := [Vector3(-0.038, 0.055, -0.025), Vector3(0, 90, 90)]

var calling := "duelist"
var want := Vector3.ZERO
var aim := Vector3.FORWARD
var target: Actor
var worn := {}                ## slot -> item
var act := {}                 ## what he is doing: name, t, len, free (when he may do something else), events
var chain := 0
var chain_until := 0.0
var queued := ""
var cool := {"special": 0.0, "q": 0.0, "e": 0.0, "dash": 0.0}
var cool_full := {"special": 5.0, "q": 7.0, "e": 11.0, "dash": 1.5}
var charges := {"special": 2, "dash": 3}
var most := {"special": 2, "dash": 3}
var spirit := 0.0             ## 0 to 100, for the great skill
var known := {"q": true, "e": true, "r": true}
var guarding := false
var guard_since := -9.0
var dash_t := 0.0
var dash_v := Vector3.ZERO
var lunge := Vector3.ZERO
var lunge_t := 0.0
var fight_until := -9.0       ## in a fight until then: weapons out
var hurry := 0.0              ## a burst of speed, seconds
var jumps := 0
var gliding := false
var charms: MeshInstance3D
var _safe := Vector3(3, 6, 118)
var _safe_in := 0.0
var hold_jump := false
var air_time := 0.0
var run_time := 0.0
var speed_now := 0.0
var armed := false
var umbrella: Node3D
var power := 0
var quiet := false            ## effects of the many others are thinner
var share := 1.0              ## how hard the game's own adventurers hit
var zip := {}
var _run_dust := 0.0


func become(what: String) -> void:
	calling = what
	var kind: String = Data.CALLINGS[calling].model
	setup(kind, Data.CALLINGS[calling].tall)
	title = Data.CALLINGS[calling].name
	most.special = 2 if calling != "guardian" else 1
	charges = most.duplicate()
	cool_full.q = Data.CALLINGS[calling].cool[0]
	cool_full.e = Data.CALLINGS[calling].cool[1]
	cool_full.special = Data.CALLINGS[calling].cool[2]
	if calling == "duelist":
		rig.run_clip = "twin_run"
	elif calling == "guardian":
		rig.run_clip = "knight_run"
	umbrella = Umbrella.make(Data.CALLINGS[calling].colour)
	add_child(umbrella)
	umbrella.visible = false
	dress()
	count_stats()
	hp = max_hp


func dress(looks := {}) -> void:
	var l := {}
	for slot: String in worn:
		var it: Dictionary = worn[slot]
		for k: String in it.look:
			l[k] = it.look[k]
	l.merge(looks, true)
	rig.wear(l)
	if calling == "duelist":
		var a: String = l.get("weapon", "s1_driftwood_dual")
		rig.hold("r", "res://gear/%s.glb" % a, "RightHand", HAND[0], HAND[1], 0.56)
		rig.hold("l", "res://gear/%s.glb" % l.get("weapon_left", a), "LeftHand", Vector3(0.0342, 0.055, -0.025), HAND[1], 0.56)
		rig.hold("br", "res://gear/%s.glb" % a, "Spine", Vector3(0.05, 0.17, -0.12), Vector3(0, 0, 153), 0.56)
		rig.hold("bl", "res://gear/%s.glb" % l.get("weapon_left", a), "Spine", Vector3(-0.05, 0.17, -0.14), Vector3(0, 180, 153), 0.56)
	elif calling == "guardian":
		var a: String = l.get("weapon", "p1_driftwood")
		rig.hold("r", "res://gear/%s.glb" % a, "RightHand", HAND[0], HAND[1], 1.15)
		rig.hold("l", "res://gear/%s.glb" % l.get("shield", "k1_driftwood"), "LeftHand", Vector3(-0.05, 0.02, 0), Vector3(0, -90, 0), 0.46)
		rig.hold("bl", "res://gear/%s.glb" % l.get("shield", "k1_driftwood"), "Spine", Vector3(0.0, 0.06, -0.17), Vector3(0, 180, 0), 0.50)
	elif calling == "caller":
		_talismans()
	armed = not armed
	arm(not armed)


## What the Spirit Caller wears shows as talismans in the air: one more for each better weapon, in its colour.
func _talismans() -> void:
	if charms:
		charms.queue_free()
		charms = null
	if not worn.has("weapon"):
		return
	var it: Dictionary = worn.weapon
	var many: int = 2 + int(it.tier)
	var col: Color = Data.RARITY_COLOUR[it.rarity]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in many:
		var a := TAU * i / many
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var c := out * 0.78 + Vector3(0, 0.12 * sin(a * 2.0), 0)
		for part: Array in [[0.105, -0.21, 0.21, Color("fff6e0"), 0.0], [0.105, 0.12, 0.21, col, 0.004], [0.012, -0.09, 0.09, Color("2a1d30"), 0.006], [0.055, 0.055, 0.075, Color("2a1d30"), 0.007], [0.045, 0.0, 0.018, Color("2a1d30"), 0.007], [0.062, -0.062, -0.042, Color("2a1d30"), 0.007], [0.034, -0.185, -0.12, Color("d8382f"), 0.006]]:
			for face_: float in [1.0, -1.0]:
				var o := c + out * float(part[4]) * face_
				var v := [o - side * part[0] + Vector3(0, part[1], 0), o + side * part[0] + Vector3(0, part[1], 0), o - side * part[0] + Vector3(0, part[2], 0), o + side * part[0] + Vector3(0, part[2], 0)]
				for k: int in [0, 1, 2, 1, 3, 2]:
					st.set_color(part[3])
					st.set_normal(Vector3(out.x * face_, 0.5, out.z * face_).normalized())
					st.add_vertex(v[k])
	charms = MeshInstance3D.new()
	charms.mesh = st.commit()
	charms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	charms.visibility_range_end = 45.0
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/paper.gdshader")
	charms.mesh.surface_set_material(0, m)
	add_child(charms)


func pose(delta: float) -> void:
	super(delta)
	if charms:
		charms.rotation.y = age * (1.1 if not fighting() else 2.6) - yaw
		charms.position.y = tall * 0.44 + sin(age * 1.7) * 0.06
		charms.visible = alive


func arm(on: bool) -> void:
	if on == armed:
		return
	armed = on
	if calling == "duelist":
		for id: String in ["r", "l"]:
			rig.show_prop(id, on)
			rig.show_prop("b" + id, not on)
		rig.grip(on)
		rig.run_clip = "twin_run" if on else "run"
		rig.idle_clip = "twin_ready" if on else "idle_calm"
	elif calling == "guardian":
		# the pike stays in his hand; the shield rides on his back until there is a fight
		rig.show_prop("l", on)
		rig.show_prop("bl", not on)
		rig.grip(true)
		rig.idle_clip = "knight_ready" if on else "idle_calm"
	if not on:
		rig.stop_arms()


func count_stats() -> void:
	var c: Dictionary = Data.CALLINGS[calling]
	var part := hp / max_hp if max_hp > 0.0 else 1.0
	attack = (90.0 + 25.0 * level) * c.attack
	max_hp = (1000.0 + 260.0 * level) * c.hp
	defense = (8.0 + 7.0 * level) * c.defense
	crit = 0.08 + c.crit
	crit_damage = 1.6
	haste = 0.0
	power = level * 20
	for slot: String in worn:
		var s: Dictionary = worn[slot].stats
		attack += s.get("attack", 0.0)
		max_hp += s.get("hp", 0.0)
		defense += s.get("defense", 0.0)
		crit += s.get("crit", 0.0)
		crit_damage += s.get("crit_damage", 0.0)
		haste += s.get("haste", 0.0)
		power += int(worn[slot].power)
	hp = max_hp * part


func fighting() -> bool:
	return age < fight_until


func busy() -> bool:
	return not act.is_empty() and act.t < act.free


# ---------------------------------------------------------------- one tick
func step(delta: float) -> void:
	for k: String in ["special", "dash"]:
		if charges[k] < most[k]:
			cool[k] -= delta * (1.0 + haste)
			if cool[k] <= 0.0:
				charges[k] += 1
				cool[k] = cool_full[k]
	cool.q = maxf(cool.q - delta * (1.0 + haste), 0.0)
	cool.e = maxf(cool.e - delta * (1.0 + haste), 0.0)
	hurry = maxf(hurry - delta, 0.0)
	if not is_instance_valid(target) or not target.alive:  # one that was deleted counts as null, so ask only this
		target = null
	if not zip.is_empty():
		_zip(delta)
		return
	_act(delta)
	_move(delta)
	if not act.is_empty() or guarding or fighting():
		arm(true)
	elif armed:
		arm(false)
	pose(delta)
	shade()


func _move(delta: float) -> void:
	var flat := Vector3(vel.x, 0, vel.z)
	var top := RUN
	var sprinting := run_time > 0.55 and not fighting() and act.is_empty()
	if sprinting or hurry > 0.0:
		top = SPRINT
	if guarding:
		top = 3.4
	if not act.is_empty():
		top *= float(act.get("move", 0.5))
	if slow > 0.0:
		top *= 0.6
	if gliding:
		top = 14.5
	var goal := want * top
	if want.length() > 0.3:
		run_time += delta
	else:
		run_time = 0.0
	var grip := 13.0 if grounded else (3.0 if gliding else 5.5)
	flat = flat.lerp(goal, 1.0 - exp(-grip * delta))
	if dash_t > 0.0:
		dash_t -= delta
		flat = dash_v
		if dash_t <= 0.0:
			flat = dash_v.normalized() * (SPRINT if want.length() > 0.3 else 4.0)
			run_time = 1.0
	if lunge_t > 0.0:
		lunge_t -= delta
		flat = lunge
	vel.x = flat.x
	vel.z = flat.z
	var rides := false
	if gliding:
		if vel.y < -2.4:
			vel.y = lerpf(vel.y, -2.4, 1.0 - exp(-9.0 * delta))
			rides = true
	for u: Array in G.world.updrafts:
		if global_position.y < u[2] + 4.0 and Vector2(global_position.x - u[0].x, global_position.z - u[0].z).length() < u[1] + 0.8 and (not grounded or hold_jump):
			grounded = false
			vel.y = move_toward(vel.y, 17.0 if global_position.y < u[2] else 4.0, 90.0 * delta)
			rides = true
			jumps = 0
	if rides:
		vel.y += GRAVITY * delta
	if act.get("hang", false):
		vel.y = maxf(vel.y, -1.0)
	carry(delta)
	speed_now = Vector2(vel.x, vel.z).length()
	if not grounded:
		air_time += delta
		if gliding and (not hold_jump or act.get("name", "") != ""):
			glide(false)
		elif not gliding and hold_jump and vel.y < -1.0 and act.is_empty() and air_time > 0.25 and dash_t <= 0.0:
			glide(true)
	if grounded and stand < -900.0 and global_position.y < -3.0:  # on the bare flank below the edge: no way up on foot
		_blown_back()
	elif grounded:
		_safe_in -= delta
		if _safe_in <= 0.0:
			_safe_in = 0.4
			var p := global_position
			if not (G.world.over_void(p.x + 2.5, p.z) or G.world.over_void(p.x - 2.5, p.z) or G.world.over_void(p.x, p.z + 2.5) or G.world.over_void(p.x, p.z - 2.5)):
				_safe = p
	elif global_position.y < World.VOID_Y:
		_blown_back()
	# where he looks and how he stands
	if act.is_empty() and dash_t <= 0.0:
		if guarding:
			face(aim)
		elif want.length() > 0.1:
			face(want)
	if act.is_empty() or act.get("legs", false):
		_loco()
	rig.lean = rig.lean.lerp(_lean(), 1.0 - exp(-10.0 * delta))
	rig.raise = move_toward(rig.raise, 1.0 if gliding else 0.0, delta * 6.0)
	if grounded and speed_now > 10.0:
		_run_dust -= delta
		if _run_dust <= 0.0 and not quiet:
			_run_dust = 0.10
			G.fx.dust(global_position, 1, 0.2, Color(1.0, 0.93, 0.88, 0.35), 1.0)


func _lean() -> Vector2:
	if gliding:
		return Vector2(0.45, 0)
	if not grounded:
		return Vector2(0.15 if vel.y > 0.0 else -0.05, 0)
	if act.is_empty() and speed_now > 4.0:
		return Vector2(clampf((speed_now - 5.0) * 0.045, 0.0, 0.42), clampf(angle_difference(yaw, face_yaw) * 0.35, -0.35, 0.35))
	return Vector2.ZERO


func _loco() -> void:
	if guarding and grounded:
		if calling == "guardian":
			if speed_now < 0.6:
				rig.play("shield_block", 0.0, 0.05, 0.13) if rig.current != "shield_block" else null
			else:
				rig.loco(speed_now)
		return
	if not grounded:
		# in the air the stride opens and holds
		var clip := "twin_leap" if calling == "duelist" else ("knight_aegis" if calling == "guardian" else "run")
		var hang := 0.36 if calling == "duelist" else (0.30 if calling == "guardian" else 0.14)
		if gliding:
			clip = rig.run_clip if calling != "caller" else ("idle_float" if rig.has("idle_float") else "run")
			hang = 0.12
		if rig.current != "air:" + clip:
			rig.play(clip, 0.0, 0.16, hang)
			rig.current = "air:" + clip
		return
	rig.loco(speed_now)


func glide(on: bool) -> void:
	if gliding == on:
		return
	gliding = on
	umbrella.visible = on
	if on:
		umbrella.call("open")
		if not quiet:
			Snd.play("step_back_01", global_position, -8.0, 0.8)


func jump() -> bool:
	if busy() and not act.get("jumps", false):
		return false
	if grounded or air_time < 0.12:
		grounded = false
		jumps = 1
	elif jumps < 2:
		jumps = 2
		G.fx.ring(global_position + Vector3(0, 0.2, 0), Data.CALLINGS[calling].colour, 0.7, 0.35, 1.4)
		G.fx.petals(global_position, Data.CALLINGS[calling].colour, 8, 3.5, 0.4, 0.8)
		if want.length() > 0.2:
			var s := maxf(speed_now, RUN)
			vel.x = want.x * s
			vel.z = want.z * s
	else:
		return false
	cancel()
	guard(false)
	air_time = 0.0
	vel.y = JUMP if jumps == 1 else JUMP * 0.95
	rig.current = ""
	if not quiet:
		Snd.play("step_back_02", global_position, -9.0, 1.15)
	return true


func left_ground() -> void:
	air_time = 0.0
	if jumps == 0:
		jumps = 1


func landed(speed: float) -> void:
	jumps = 0
	air_time = 0.0
	glide(false)
	rig.current = ""
	if act.get("name", "") == "plunge":
		act.speed = speed
		_plunge_land()
	elif speed > 12.0 and not quiet:
		G.fx.dust(global_position, 7, 0.5)
		Snd.play("footstep_01", global_position, 0.0, 0.8)


func _blown_back() -> void:
	# the wind in the cloud carries him back to where he last stood
	cancel()
	ride(_safe + Vector3(0, 1.5, 0), 1.25)
	G.fx.wave(global_position, 5.0, Color.WHITE)
	G.fx.petals(global_position, Color.WHITE, 20, 9.0)
	blown()


func blown() -> void:
	pass


# ---------------------------------------------------------------- actions
func start(id: String, seconds: float, opts := {}) -> void:
	act = {"name": id, "t": 0.0, "len": seconds, "free": opts.get("free", seconds), "events": opts.get("events", []), "move": opts.get("move", 0.0)}
	for k: String in ["legs", "hang", "jumps", "tick"]:
		if opts.has(k):
			act[k] = opts[k]
	guard(false)
	glide(false)


func cancel() -> void:
	if act.is_empty():
		return
	act = {}
	lunge_t = 0.0
	rig.stop_arms()
	rig.current = ""


func _act(delta: float) -> void:
	if act.is_empty():
		if queued != "":
			_go(queued)
		return
	if freeze > 0.0:
		return
	act.t += delta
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
		_go(queued)
	elif act.t >= act.len:
		act = {}
		rig.current = ""


func _go(what: String) -> void:
	queued = ""
	match what:
		"strike": strike()
		"special": special()
		_: skill(what)


func strike() -> void:
	if busy():
		queued = "strike"
		return
	if not grounded and air_time > 0.12 and global_position.y - G.world.floor_at(global_position.x, global_position.y, global_position.z).x > 1.6 and calling != "caller":
		_plunge()
		return
	fight_until = age + 5.0
	if age > chain_until:
		chain = 0
	Kit.basic(self, chain)
	chain += 1
	chain_until = age + 1.0


func special() -> void:
	if calling == "guardian":
		return
	if busy() and act.name != "strike":
		queued = "special"
		return
	if charges.special <= 0:
		return
	if charges.special == most.special:
		cool.special = cool_full.special
	charges.special -= 1
	fight_until = age + 5.0
	Kit.special(self)


func skill(k: String) -> bool:
	if not known.get(k, false):
		return false
	if busy() and act.name != "strike":
		queued = k
		return false
	if k == "r":
		if spirit < 100.0:
			return false
		spirit = 0.0
	else:
		if cool[k] > 0.0:
			return false
		cool[k] = cool_full[k]
	fight_until = age + 5.0
	guard(false)
	Kit.skill(self, k)
	return true


## At once: no wind-up, and it cuts any swing short.
func guard(on: bool) -> void:
	if guarding == on:
		return
	if on and (calling != "guardian" or not grounded or (busy() and act.name != "strike") or dash_t > 0.0):
		return
	if on:
		cancel()
		guard_since = age
		arm(true)
		rig.play("shield_block", 0.0, 0.04, 0.13)
		if not quiet:
			Snd.play("swing_01", global_position, -10.0, 1.4)
	guarding = on
	if not on:
		rig.current = ""


func dodge() -> bool:
	if charges.dash <= 0 or dash_t > 0.0:
		return false
	if not act.is_empty() and act.get("firm", false):
		return false
	if charges.dash == most.dash:
		cool.dash = cool_full.dash
	charges.dash -= 1
	cancel()
	guard(false)
	glide(false)
	var d := want.normalized() if want.length() > 0.2 else dir()
	dash_v = d * 29.0
	dash_t = 0.19
	untouchable = maxf(untouchable, 0.30)
	untiring = age
	if not grounded:
		vel.y = maxf(vel.y, 2.5)
	face(d, true)
	rig.play({"duelist": "twin_rush", "guardian": "knight_rush"}.get(calling, "run"), 1.5, 0.04, 0.02)
	var col: Color = Data.CALLINGS[calling].colour
	for i in (4 if quiet else 12):
		G.fx.spark(middle() + Vector3(randfn(0, 0.3), randfn(0, 0.45), randfn(0, 0.3)), -d * randf_range(1, 6), 0.4, 0.13, col, Fx.STREAK, 0.0, 2.0)
	if not quiet:
		G.fx.petals(middle(), col, 9, 3.0, 0.6, 0.8)
		G.fx.dust(global_position, 4, 0.3)
		Snd.play("dash_0%d" % randi_range(1, 3), global_position, -3.0)
	return true


## A blow narrowly escaped: time bends for a moment.
func slipped() -> void:
	pass


## Toward the target, fast, so every swing lands: stops a blade's length short.
func leap_at(most_far := 7.0, short := 1.5, seconds := 0.11) -> void:
	if target != null and is_instance_valid(target):
		var d := flat_to(target.global_position)
		face(d, true)
		aim = d.normalized()
		var gap := d.length() - target.radius - short
		if gap > 0.15 and gap < most_far:
			lunge = d.normalized() * gap / seconds
			lunge_t = seconds
			if absf(target.global_position.y - global_position.y) < 5.0 and not grounded:
				vel.y = clampf((target.global_position.y - global_position.y) / seconds, -30.0, 12.0)
			return
	else:
		face(aim, true)
	lunge = aim * 3.2
	lunge_t = 0.08


## Every enemy in a fan before him (or round `at`). Returns how many were struck.
func sweep(reach: float, degrees: float, strength: float, opts := {}) -> int:
	var at: Vector3 = opts.get("at", global_position)
	var ahead := dir()
	var count := 0
	for m: Actor in G.game.foes_of(self):
		if not m.alive:
			continue
		var d := m.global_position - at
		var high := absf(d.y)
		d.y = 0.0
		var l := d.length()
		if l > reach + m.radius or high > 3.5 + m.tall:
			continue
		if degrees < 359.0 and l > m.radius + 0.6 and ahead.angle_to(d) > deg_to_rad(degrees * 0.5) + atan2(m.radius, l):
			continue
		if strike_one(m, strength, opts):
			count += 1
	if count > 0 and not quiet:
		freeze = opts.get("stop", 0.05)
	return count


func strike_one(m: Actor, strength: float, opts := {}) -> bool:
	var b := roll(strength * share, opts.get("crit", 0.0))
	b.heavy = opts.get("heavy", false)
	b.push = opts.get("push", Vector3.ZERO)
	if opts.has("knock"):
		var from: Vector3 = opts.get("at", global_position)
		var d := m.global_position - from
		d.y = 0.0
		b.push = d.normalized() * float(opts.knock)
	b.lift = opts.get("lift", 0.0)
	var before := m.hp
	var done := m.hurt(self, b)
	if done <= 0.0:
		return false
	spirit = minf(spirit + float(opts.get("spirit", 2.2)), 100.0)
	fight_until = maxf(fight_until, age + 4.0)
	var spot := m.middle()
	var gap := (global_position - m.global_position)
	gap.y = 0.0
	spot += gap.normalized() * m.radius * 0.7
	spot.y = clampf(spot.y, m.global_position.y + 0.5, global_position.y + 2.2)
	var col: Color = opts.get("col", Data.CALLINGS[calling].colour)
	if not quiet or randf() < 0.35:
		G.fx.hit(spot, middle(), col, b.heavy, b.crit)
	struck(m, done, b, spot, before)
	return true


func struck(_m: Actor, _amount: float, _blow: Dictionary, _spot: Vector3, _before: float) -> void:
	pass


# ---------------------------------------------------------------- from the air
func _plunge() -> void:
	fight_until = age + 5.0
	start("plunge", 3.0, {"move": 0.4})
	if target != null:
		var d := flat_to(target.global_position)
		face(d, true)
		if d.length() < 12.0:
			lunge = d / 0.28
			lunge_t = 0.28
	vel.y = -34.0
	air_time = 0.0
	act["from"] = global_position.y
	rig.play("twin_leap" if calling == "duelist" else "knight_aegis", 0.0, 0.05, 0.42)
	if not quiet:
		Snd.play("swing_heavy_02", global_position, 0.0, 0.9)


func _plunge_land() -> void:
	var fell: float = clampf(float(act.get("from", global_position.y)) - global_position.y, 0.0, 30.0)
	var r := 3.4 + fell * 0.10
	sweep(r, 360.0, 1.8 + fell * 0.11, {"heavy": true, "lift": 7.0, "knock": 3.0, "stop": 0.08})
	var col: Color = Data.CALLINGS[calling].colour
	G.fx.wave(global_position, r * 1.35, col)
	G.fx.crack(global_position, r, col)
	G.fx.burst(global_position + Vector3(0, 0.3, 0), col, 18, 12.0, 0.18, 0.45, 1.0)
	G.fx.dust(global_position, 9, 1.0)
	if not quiet:
		G.fx.quake(0.35 + fell * 0.02)
		Snd.play("skill_shieldquake", global_position, -2.0, 1.2)
	start("land", 0.32, {"free": 0.16, "move": 0.0, "jumps": true})
	rig.play("twin_leap" if calling == "duelist" else "knight_aegis", 1.3, 0.03, 0.52)


# ---------------------------------------------------------------- the lantern lines
func ride(to: Vector3, seconds := -1.0) -> void:
	cancel()
	guard(false)
	glide(false)
	var from := global_position
	var far := from.distance_to(to)
	zip = {"a": from, "b": to, "t": 0.0, "len": seconds if seconds > 0.0 else clampf(far / 34.0, 0.45, 2.2)}
	face(to - from, true)
	rig.play(rig.run_clip, 0.0, 0.1, 0.12)
	untouchable = zip.len + 0.2


func _zip(delta: float) -> void:
	zip.t += delta / zip.len
	var t: float = clampf(zip.t, 0.0, 1.0)
	var e := t * t * (3.0 - 2.0 * t)
	var p: Vector3 = zip.a.lerp(zip.b, e)
	p.y += sin(PI * e) * minf(zip.a.distance_to(zip.b) * 0.10, 5.0)
	global_position = p
	stand = -999.0
	rig.lean = Vector2(0.9, 0)
	pose(delta)
	var col: Color = Data.CALLINGS[calling].colour
	if not quiet:
		G.fx.petals(middle(), col, 1, 1.5, 0.5)
		G.fx.spark(middle(), (zip.a - zip.b).normalized() * 4.0, 0.4, 0.12, col)
	if t >= 1.0:
		zip = {}
		grounded = false
		vel = (dir() * 9.0) + Vector3(0, 7.0, 0)
		jumps = 1
		air_time = 0.2
		rig.current = ""


# ---------------------------------------------------------------- being struck
func hurt(by: Actor, blow: Dictionary) -> float:
	if not alive:
		return 0.0
	if untouchable > 0.0:
		if age - untiring < 0.34 and dash_t > -1.0 and not zip:
			slipped()
		return 0.0
	fight_until = age + 5.0
	if guarding and by != null:
		var d := flat_to(by.global_position)
		if d.length() < 0.5 or absf(angle_difference(yaw, atan2(-d.x, -d.z))) < 1.75:
			if age - guard_since < 0.30:
				parried(by)
				return 0.0
			blow.amount *= 0.22
			shove += -d.normalized() * 5.0
			G.fx.star(middle() + d.normalized() * 0.6, Color("ffd98a"), 0.9)
			Snd.play("block_0%d" % randi_range(1, 3), global_position, -2.0)
	var done := super(by, blow)
	if blow.get("push", Vector3.ZERO) != Vector3.ZERO and not guarding:
		shove += blow.push
		if blow.get("lift", 0.0) > 0.0:
			vel.y = blow.lift
			grounded = false
	return done


func parried(by: Actor) -> void:
	untouchable = 0.35
	spirit = minf(spirit + 14.0, 100.0)
	var d := flat_to(by.global_position).normalized()
	var spot := middle() + d * 0.8
	G.fx.star(spot, Color("ffe9a8"), 2.4, 0.22)
	G.fx.ring(spot, Color("ffd98a"), 1.0, 0.35, 2.2)
	G.fx.burst(spot, Color("ffd98a"), 22, 14.0, 0.18)
	G.fx.wave(global_position, 5.0, Color("ffd98a"))
	Snd.play("guard_break", global_position, 0.0, 1.35)
	sweep(4.6, 360.0, 2.2, {"heavy": true, "knock": 6.0, "col": Color("ffd98a"), "stop": 0.12})
	rig.play("counter", 1.6, 0.03, 0.25)
	start("parry", 0.34, {"free": 0.12, "move": 0.3})


func died(_by: Actor) -> void:
	cancel()
	guard(false)
	glide(false)
	rig.stop_arms()
	if rig.has("death"):
		rig.play("death", 1.5, 0.08, 0.0)
	else:
		rig.play("idle_float", 0.3)
	rig.current = "death"
