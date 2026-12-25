class_name Mob
extends Actor
## A monster. Plain blows never stop it; heavy ones stagger the small, and wear down the guard of the great until it breaks.
## Every attack is first drawn on the ground (Game.zone) and lands exactly there.

const RED := Color("ff4b3a")

var id := ""
var data := {}
var camp := ""
var home := Vector3.ZERO
var state := "rest"
var t := 0.0
var foe: Actor
var taunted := 0.0
var cools: Array = []
var pause := 0.0
var now := {}               ## the attack being made
var struck_by := {}         ## who hurt it, and how much
var guard_max := 0.0
var guard := 0.0            ## the great ones' guard; at 0 it breaks
var broken := 0.0
var steady := 0.0
var fade := 0.0
var wander := Vector3.ZERO
var speed := 5.0
var strength := 100.0
var rage := 1.0
var gone := false
var side := 1.0
var _think := 0.0
var _rush := Vector3.ZERO
var _rush_t := 0.0
var _hop := {}
var _clip_run := "run"


func spawn(what: String, at: Vector3, lvl: int, in_camp := "") -> void:
	id = what
	data = Data.MOBS[what]
	team = 1
	title = data.name
	level = lvl
	camp = in_camp
	setup(data.model, data.tall * (randf_range(0.93, 1.08) if data.size == "small" else 1.0), data.tint)
	radius = data.radius
	speed = data.speed
	max_hp = Data.mob_hp(lvl) * data.hp
	hp = max_hp
	strength = Data.mob_hit(lvl) * Data.BITE[data.size]
	attack = strength
	crit = 0.05
	crit_damage = 1.4
	defense = 0.0
	guard_max = max_hp * (0.30 if big() else 0.55) if data.size != "small" else 0.0
	guard = guard_max
	home = at
	global_position = at
	turn_speed = 9.0 if not big() else 5.0
	step_up = 0.8
	side = [-1.0, 1.0].pick_random()
	face(Vector3(randfn(0, 1), 0, randfn(0, 1)), true)
	for a: Dictionary in data.attacks:
		cools.append(randf_range(0.2, a.cd * 0.7))
	if data.has("held"):
		rig.hold("held", "res://gear/%s.glb" % data.held, "RightHand", Vector3(-0.03, 0.05, -0.02), Vector3(0, 90, 90), 1.15 if data.held == "cultist_staff" else 0.55)
	rig.every("dissolve", 0.0)
	pose(0.0)


var _settled := false
var _apart := Vector3.ZERO
var _apart_in := 0.0


func big() -> bool:
	return data.size in ["boss", "world"]


func taunt(who: Actor, seconds: float) -> void:
	foe = who
	taunted = seconds
	if state == "rest":
		wake(who)


func wake(who: Actor) -> void:
	if state != "rest" or not alive:
		return
	foe = who
	state = "chase"
	pause = randf_range(0.1, 0.5)
	if data.size == "boss" and G.game.party.has(who) or data.size == "boss" and who == G.hero:
		G.game.enter(self)
	for m: Mob in G.game.mobs:
		if m != self and m.camp == camp and m.state == "rest" and m.global_position.distance_to(global_position) < 11.0:
			m.wake.call_deferred(who)


func step(delta: float) -> void:
	if not alive:
		_fade(delta)
		return
	if not is_instance_valid(foe):
		foe = null
	t += delta
	taunted = maxf(taunted - delta, 0.0)
	steady = maxf(steady - delta, 0.0)
	for i in cools.size():
		cools[i] = maxf(cools[i] - delta * rage, 0.0)
	pause = maxf(pause - delta, 0.0)
	if broken > 0.0:
		broken -= delta
		vel.x = 0.0
		vel.z = 0.0
		if broken <= 0.0:
			guard = guard_max
			state = "chase"
			rig.every("glow", Color(0, 0, 0, 0))
	elif not _hop.is_empty():
		_hopping(delta)
	elif not grounded and data.size == "small":
		vel.x = move_toward(vel.x, 0.0, delta * 6.0)
		vel.z = move_toward(vel.z, 0.0, delta * 6.0)
	else:
		match state:
			"rest": _rest(delta)
			"chase": _chase(delta)
			"wind": _wind(delta)
			"after": _after(delta)
			"stagger":
				vel.x = 0.0
				vel.z = 0.0
				if t > 0.42:
					state = "chase"
					rig.current = ""
			"home": _go_home(delta)
	# one that stands still has nothing to walk, fall or bump into
	var still := _settled and grounded and state == "rest" and _rush_t <= 0.0 and absf(vel.x) + absf(vel.z) < 0.02 and shove.length_squared() < 0.001
	if _hop.is_empty() and not still:
		_settled = true
		if _rush_t > 0.0:
			_rush_t -= delta
			vel.x = _rush.x
			vel.z = _rush.z
			G.fx.dust(global_position, 1, radius * 0.6)
		var was := global_position
		var stood := grounded
		carry(delta)
		if big():
			var on := _own_ground(global_position, was)
			if on != global_position:
				global_position = on
				shove = Vector3.ZERO
				_rush_t = 0.0
		if stood and vel.y <= 0.0:  # it never walks, charges or is pushed over an edge
			var under: float = G.world.floor_at(global_position.x, was.y, global_position.z, 1.0).x
			if under < was.y - 2.2 - radius * 0.3:
				global_position = was
				grounded = true
				vel = Vector3.ZERO
				shove = Vector3.ZERO
				_rush_t = 0.0
		if G.world.over_void(global_position.x, global_position.z) and stand < -900.0:
			global_position = Vector3(was.x, global_position.y, was.z)
			shove = Vector3.ZERO
			if global_position.y < World.VOID_Y:
				global_position = home
				vel = Vector3.ZERO
	pose(delta)
	shade()


func _people() -> Array:
	return G.game.people


func _nearest(within: float) -> Actor:
	var best: Actor = null
	var bd := within
	for p: Actor in _people():
		if not p.alive or not p.zip.is_empty():
			continue
		var d := p.global_position.distance_to(global_position)
		if p != G.hero:
			d += 3.0
		if d < bd and absf(p.global_position.y - global_position.y) < 7.0:
			bd = d
			best = p
	return best


func _rest(delta: float) -> void:
	_think -= delta
	if _think <= 0.0:
		_think = randf_range(0.25, 0.4)
		var seen := _nearest(13.0 if not big() else 20.0)
		if seen:
			wake(seen)
			return
		if randf() < 0.10 and not big():
			var a := randf() * TAU
			wander = home + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 5.0)
	var d := flat_to(wander) if wander != Vector3.ZERO else Vector3.ZERO
	if d.length() > 0.6:
		_head(d.normalized(), speed * 0.28, delta)
	else:
		_head(Vector3.ZERO, 0.0, delta)
		wander = Vector3.ZERO
	if hp < max_hp:
		hp = minf(hp + max_hp * delta * 0.1, max_hp)


func _head(d: Vector3, s: float, delta: float) -> void:
	var goal := d * s * (0.6 if slow > 0.0 else 1.0)
	var flat := Vector3(vel.x, 0, vel.z).lerp(goal, 1.0 - exp(-8.0 * delta))
	vel.x = flat.x
	vel.z = flat.z
	if d.length() > 0.1:
		face(d)
	rig.loco(flat.length())


func _chase(delta: float) -> void:
	if foe == null or not is_instance_valid(foe) or not foe.alive:
		foe = _nearest(26.0 if not big() else 60.0)
		if foe == null:
			state = "home"
			t = 0.0
			return
	_think -= delta
	if _think <= 0.0 and taunted <= 0.0:
		_think = 1.6
		var best := foe
		var score := -INF
		for p: Actor in _people():
			if p.alive:
				var s: float = -p.global_position.distance_to(global_position) + 14.0 * struck_by.get(p, 0.0) / max_hp
				if s > score:
					score = s
					best = p
		foe = best
	var far := 30.0 if not big() else 44.0
	if home.distance_to(global_position) > far or foe.global_position.distance_to(home) > far + 12.0:
		state = "home"
		t = 0.0
		return
	var d := flat_to(foe.global_position)
	var gap := maxf(d.length() - radius - foe.radius, 0.0)
	if pause <= 0.0 and absf(foe.global_position.y - global_position.y) < (6.0 if not big() else 14.0):
		var pick := _choose(gap)
		if pick >= 0 and (big() or G.game.may_strike(self, foe)):
			_begin(pick)
			return
	var keeps: float = data.get("keeps", 0.0)
	var goal := Vector3.ZERO
	if keeps > 0.0 and gap < keeps * 0.6:
		goal = -d.normalized()
	elif gap > maxf(keeps, float(data.attacks[0].near) * 0.55 if not big() else 2.0):
		goal = d.normalized()
	elif not big():
		goal = d.normalized().rotated(Vector3.UP, PI / 2 * side) * 0.4
		if randf() < delta * 0.4:
			side = -side
	# not all in one spot
	if not big():
		_apart_in -= delta
		if _apart_in <= 0.0:
			_apart_in = 0.09
			_apart = Vector3.ZERO
			for m: Mob in G.game.mobs:
				if m != self and m.alive and m.camp == camp:
					var o := global_position - m.global_position
					o.y = 0
					var l := o.length()
					if l < radius + m.radius + 0.5 and l > 0.01:
						_apart += o / l * 0.8
		goal += _apart
	_head(goal.limit_length(1.0), speed * rage, delta)
	if goal.length() < 0.6:
		face(d)


func _choose(gap: float) -> int:
	var best := -1
	var most := -1.0
	for i in data.attacks.size():
		var a: Dictionary = data.attacks[i]
		if cools[i] > 0.0 or gap > a.near or gap < a.get("far", 0.0) or hp / max_hp > a.get("below", 1.0):
			continue
		var w := randf() + (0.5 if a.cd > 3.0 else 0.0)
		if w > most:
			most = w
			best = i
	return best


func _begin(i: int) -> void:
	now = data.attacks[i].duplicate()
	cools[i] = now.cd * randf_range(0.85, 1.25)
	state = "wind"
	t = 0.0
	vel.x = 0.0
	vel.z = 0.0
	var wind: float = now.wind / rage
	now["wind"] = wind
	var lead := Vector3(foe.vel.x, 0, foe.vel.z) * wind * 0.22 if foe is Fighter else Vector3.ZERO
	var spot := foe.global_position + lead
	var d := flat_to(spot)
	face(d)
	yaw = lerp_angle(yaw, face_yaw, 0.7)
	var y := face_yaw
	var ahead := Vector3(-sin(y), 0, -cos(y))
	var at := global_position
	now["dir"] = ahead
	rig.play(now.clip, now.at / wind, 0.12, 0.0)
	if big() or data.size == "large":
		rig.glow(RED, 0.55)
	Snd.play({"small": "monster_windup_01", "large": "elite_windup"}.get(data.size, "boss_windup"), global_position, -6.0, randf_range(0.9, 1.1))
	var hit := {"by": self, "dmg": now.dmg, "wind": wind, "crack": now.get("crack", false), "push": 6.0 if not big() else 12.0, "lift": 0.0 if not big() else 6.0}
	match now.shape:
		"round":
			if now.get("leap", false) or now.get("on_him", false):
				at = G.game.on_ground(spot, global_position.y)
				if big() and now.get("leap", false):
					at = _own_ground(at, global_position)  # the warning lies where he will land
			else:
				at += ahead * float(now.get("ahead", 0.0))
			now["spot"] = at
			G.game.zone(Fx.ROUND, at, now.r, hit)
			if now.get("leap", false):
				_hop = {"a": global_position, "b": at, "len": wind, "t": 0.0, "tall": 4.0 if not big() else 9.0}
		"fan":
			G.game.zone(Fx.FAN, at, now.r, hit, deg_to_rad(now.deg), y)
		"lane":
			G.game.zone(Fx.LANE, at + ahead * float(now.long) * 0.5, now.w, hit, 1.0, y, float(now.long) * 0.5)
		"rain":
			_rain(int(now.count), float(now.r), wind)
		"ripple", "bolts", "mend", "call":
			G.fx.mark(Fx.SIGN, at, radius + 2.0, RED if now.shape != "mend" else Color("8ff0c4"), wind + 0.2, 0.0, 0.0, G.fx._stand(at))


func _wind(delta: float) -> void:
	vel.x = 0.0
	vel.z = 0.0
	if t >= now.wind:
		_strike()
	elif now.shape in ["bolts", "ripple"] and foe and is_instance_valid(foe):
		face(flat_to(foe.global_position))
	if data.size != "small" and randf() < delta * 14.0:
		G.fx.spark(middle() + Vector3(randfn(0, radius), randfn(0, tall * 0.25), randfn(0, radius)), Vector3(0, 3, 0), 0.4, 0.18, RED)


func _strike() -> void:
	state = "after"
	t = 0.0
	if big() or data.size == "large":
		rig.glow(RED, 0.0)
	pause = 0.35 if not big() else 0.25
	var col := RED
	match now.shape:
		"fan":
			G.fx.slash(global_position + Vector3(0, minf(tall * 0.35, 1.5), 0), face_yaw, now.r, col, deg_to_rad(now.deg) * 1.05, randf_range(-0.2, 0.2), 0.28, randf() < 0.5, 0.45)
			if now.has("again"):
				var a := now.duplicate()
				a.erase("again")
				a["wind"] = 0.62
				var y := face_yaw
				var here := global_position
				G.game.zone(Fx.FAN, here, now.r, {"by": self, "dmg": now.dmg, "wind": 0.62, "push": 10.0, "lift": 0.0}, deg_to_rad(now.deg), y + 0.5)
				G.game.after(0.62, func() -> void:
					if alive:
						G.fx.slash(here + Vector3(0, 1.5, 0), y + 0.5, a.r, col, deg_to_rad(a.deg) * 1.05, 0.2, 0.3, true, 0.45)
						Snd.play("boss_reap_last", here, 0.0))
				pause = 1.0
		"lane":
			if now.get("rush", false):
				_rush = now.dir * float(now.long) / 0.24
				_rush_t = 0.24
		"round":
			if now.has("ripple"):
				G.game.ripple(self, now.spot, now.ripple, now.dmg * 0.6)
		"ripple":
			for i in int(now.get("count", 1)):
				var here := global_position
				var r: float = now.r
				var hard: float = now.dmg
				G.game.after(i * 0.95, func() -> void:
					if alive:
						G.game.ripple(self, here, r, hard))
			pause = 0.7 * int(now.get("count", 1))
		"bolts":
			var c := int(now.count)
			for i in c:
				var a := deg_to_rad(now.spread) * (float(i) / maxf(c - 1, 1) - 0.5)
				var b := Bolt.new()
				var d := dir().rotated(Vector3.UP, a)
				var from := middle() + d * radius
				from.y = minf(from.y, global_position.y + 2.2)
				b.homing = 0.0 if c > 3 else 1.2
				b.life = 2.6
				b.shoot(self, from, d * (12.0 if c > 3 else 15.0), foe, now.dmg, col if data.model != "tide_elite" else Color("58b8ff"), 0.5 if not big() else 0.8)
			Snd.play("bolt_throw", global_position, -3.0)
		"mend":
			for m: Mob in G.game.mobs:
				if m.alive and m.global_position.distance_to(global_position) < now.r:
					m.heal(m.max_hp * 0.22)
					G.fx.petals(m.middle(), Color("8ff0c4"), 8, 3.0)
			G.fx.wave(global_position, now.r, Color("8ff0c4"))
		"call":
			for i in int(now.count):
				var a := TAU * i / int(now.count)
				var p: Vector3 = G.game.on_ground(global_position + Vector3(cos(a), 0, sin(a)) * 6.0, global_position.y)
				var m: Mob = G.game.add_mob(now.of, p, level, camp)
				m.foe = foe
				m.state = "chase"
				G.fx.beam(p, 1.0, 7.0, RED, 0.7)
	if big():
		Snd.play({"claw_sweep": "boss_claw_sweep_01", "twin_reap": "boss_reap", "bell_slam": "boss_bell_slam", "lunge_charge": "boss_lunge", "bell_toll": "boss_echoing_toll"}.get(now.clip, "boss_claw_sweep_02"), global_position, 2.0)
	else:
		Snd.play({"breaker_crab": "crab_snap_01"}.get(data.model, "monster_swipe_01"), global_position, -5.0, randf_range(0.9, 1.1))


func _rain(waves: int, r: float, wind: float) -> void:
	for w in waves:
		G.game.after(w * 0.75, func() -> void:
			if not alive:
				return
			for p: Actor in _people():
				if p.alive and p.global_position.distance_to(home) < 45.0:
					var at: Vector3 = G.game.on_ground(p.global_position + Vector3(p.vel.x, 0, p.vel.z) * 0.25, p.global_position.y)
					G.game.zone(Fx.ROUND, at, r, {"by": self, "dmg": now.get("dmg", 1.4), "wind": wind, "beam": true, "push": 4.0, "lift": 0.0})
			for i in 3:
				var a := randf() * TAU
				var at: Vector3 = G.game.on_ground(home + Vector3(cos(a), 0, sin(a)) * randf_range(3, 22), home.y)
				G.game.zone(Fx.ROUND, at, r, {"by": self, "dmg": now.get("dmg", 1.4), "wind": wind, "beam": true, "push": 4.0, "lift": 0.0}))


## A great one keeps to its own ground: never far from home, never down a slope where nobody can reach it.
func _own_ground(to: Vector3, was: Vector3) -> Vector3:
	var off := Vector2(to.x - home.x, to.z - home.z)
	var most: float = 15.5 if data.size == "world" else 24.0  # the open plaza, clear of the bell's posts
	if off.length() > most:
		off = off.normalized() * most
		to = Vector3(home.x + off.x, to.y, home.z + off.y)
		to.y = G.world.floor_at(to.x, to.y, to.z, 3.0).x
	return to if G.world.ground(to.x, to.z) > home.y - 3.0 else was


func _hopping(delta: float) -> void:
	_hop.t += delta
	t += 0.0
	var k: float = clampf(_hop.t / _hop.len, 0.0, 1.0)
	var e := clampf((k - 0.25) / 0.75, 0.0, 1.0)
	var p: Vector3 = _hop.a.lerp(_hop.b, e)
	p.y += sin(PI * e) * float(_hop.tall)
	global_position = p
	if k >= 1.0:
		_hop = {}
		grounded = true
		vel = Vector3.ZERO
		G.fx.dust(global_position, 8, radius)
		if state == "wind":
			_strike()


func _after(delta: float) -> void:
	if _rush_t <= 0.0:
		vel.x = move_toward(vel.x, 0.0, 60.0 * delta)
		vel.z = move_toward(vel.z, 0.0, 60.0 * delta)
	if t > (0.55 if not big() else 0.7) + pause * 0.4:
		state = "chase"
		rig.current = ""


func _go_home(delta: float) -> void:
	var d := flat_to(home)
	hp = minf(hp + max_hp * delta * 0.35, max_hp)
	guard = guard_max
	if d.length() < 1.5 or t > 9.0:
		if d.length() > 4.0 or absf(home.y - global_position.y) > 4.0:
			G.fx.beam(global_position, radius, 6.0, Color.WHITE, 0.5)
			global_position = home
			G.fx.beam(home, radius, 6.0, Color.WHITE, 0.5)
		hp = max_hp
		state = "rest"
		struck_by.clear()
		return
	_head(d.normalized(), speed * 1.5, delta)


# ---------------------------------------------------------------- being struck
func hurt(by: Actor, blow: Dictionary) -> float:
	if not alive:
		return 0.0
	if state == "home":
		state = "chase"
		foe = by
	wake(by)
	if broken > 0.0:
		blow.amount *= 1.35
	var done := super(by, blow)
	if done <= 0.0:
		return 0.0
	struck_by[by] = struck_by.get(by, 0.0) + done
	if not alive:
		return done
	if guard_max > 0.0 and broken <= 0.0:
		guard -= done * (1.7 if blow.heavy else 1.0)
		if guard <= 0.0:
			_break()
	var light := 1.0 if data.size == "small" else (0.35 if data.size == "large" else 0.0)
	shove += blow.push * light
	if blow.lift > 0.0 and light > 0.5 and _hop.is_empty():
		vel.y = blow.lift
		grounded = false
		_drop_attack()
	if blow.heavy and data.size == "small" and steady <= 0.0 and _hop.is_empty():
		steady = 1.8
		_drop_attack()
		state = "stagger"
		t = 0.0
		rig.play("hurt" if rig.has("hurt") else "hit", 1.6, 0.04, 0.0)
	return done


func _drop_attack() -> void:
	if state == "wind":
		G.game.call_off(self)
		state = "chase"
		pause = 0.5


func _break() -> void:
	broken = 4.5
	_drop_attack()
	state = "chase"
	_rush_t = 0.0
	_hop = {}
	rig.glow(Color("ffd75e"), 0.6)
	if rig.has("kneel"):
		rig.play("kneel", 1.0, 0.1)
	else:
		rig.play("hurt" if rig.has("hurt") else "hit", 0.22, 0.05, 0.0)
	G.fx.ring(middle(), Color("ffe9a8"), radius + 1.2, 0.5, 2.0)
	G.fx.star(middle(), Color("ffe9a8"), radius * 2.0 + 2.0, 0.3)
	G.fx.burst(middle(), Color("ffd75e"), 34, 16.0, 0.24, 0.6)
	G.fx.wave(global_position, radius + 8.0, Color("ffd75e"))
	Snd.play("guard_break", global_position, 3.0)
	if G.hero and G.hero.global_position.distance_to(global_position) < 30.0:
		G.fx.quake(0.5)
		G.hud.number(middle() + Vector3(0, minf(tall * 0.5, 1.2), 0), "GUARD BROKEN", Color("ffe08a"), 1.5)


func died(_by: Actor) -> void:
	G.game.call_off(self)
	_hop = {}
	state = "dead"
	fade = 0.0
	var clip := "death"
	rig.play(clip, 1.5 if not big() else 0.9, 0.06, 0.0)
	rig.glow(Color.WHITE, 0.0)
	var col: Color = Color("ffb27a") if data.model != "tide_elite" else Color("8fd8ff")
	G.fx.burst(middle(), col, 14 if not big() else 60, 10.0 if not big() else 22.0, 0.17 if not big() else 0.3, 0.5)
	G.fx.ring(middle(), col, radius + 0.4, 0.35, 1.6)
	Snd.play("monster_death" if not big() else "boss_phase2_toll", global_position, -3.0 if not big() else 4.0, randf_range(0.9, 1.15))
	G.game.fell(self)


func _fade(delta: float) -> void:
	fade += delta
	if not grounded:
		carry(delta)
	var wait := 0.35 if not big() else 1.6
	if fade > wait:
		var k := (fade - wait) / (0.6 if not big() else 2.2)
		rig.every("dissolve", clampf(k, 0.0, 1.0))
		if randf() < (0.5 if not big() else 1.0):
			G.fx.spark(middle() + Vector3(randfn(0, radius * 0.6), randfn(0, tall * 0.2), randfn(0, radius * 0.6)), Vector3(randfn(0, 1), 4.0, randfn(0, 1)), 0.8, 0.12, Color("ffc79a"), Fx.STREAK, -2.0, 1.5)
		if k >= 1.0:
			gone = true
	rig.tick(delta)
	shade()
