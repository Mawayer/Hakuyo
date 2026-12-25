class_name Kit
extends RefCounted
## What each calling can do. Every function drives a Fighter: moves him, plays his clips, lands the blows.

const PETAL := Color("ff7fb4")
const GOLD := Color("ffc45a")
const TIDE := Color("7fe0ff")

# clip, from, speed, seconds, when it lands, reach, degrees, strength, tilt, flipped
const TWIN := [
	["twin_cut1", 0.04, 1.75, 0.26, 0.09, 3.1, 150.0, 0.90, 0.45, false],
	["twin_cut2", 0.02, 1.75, 0.25, 0.08, 3.1, 150.0, 0.90, -0.35, true],
	["twin_cross", 0.05, 2.1, 0.34, 0.09, 3.2, 130.0, 0.62, 0.95, false],
	["twin_cut4", 0.05, 1.8, 0.33, 0.13, 3.4, 170.0, 1.25, -0.8, true],
	["twin_spin", 0.12, 1.9, 0.46, 0.14, 3.9, 360.0, 1.75, 0.0, false],
]
const PIKE := [
	["knight_jab1", 0.03, 1.35, 0.30, 0.12, 4.2, 60.0, 1.20, 0.2, false],
	["knight_jab2", 0.02, 1.35, 0.29, 0.12, 4.2, 60.0, 1.20, -0.2, true],
	["spin_sweep", 0.05, 1.55, 0.42, 0.14, 4.2, 360.0, 1.55, 0.0, false],
	["knight_jab3", 0.05, 1.35, 0.42, 0.17, 4.8, 80.0, 2.10, 0.0, false],
]


static func basic(f: Fighter, n: int) -> void:
	if f.calling == "caller":
		_cast(f, n)
		return
	var set_: Array = TWIN if f.calling == "duelist" else PIKE
	var a: Array = set_[n % set_.size()]
	var last := n % set_.size() == set_.size() - 1
	var fast: float = 1.0 + f.haste
	var moving := f.want.length() > 0.3 and f.target == null
	f.leap_at(7.5 if f.calling == "duelist" else 6.0, 1.5 if f.calling == "duelist" else 2.2)
	var col := PETAL if f.calling == "duelist" else GOLD
	var land: float = a[4] / fast
	var events := []
	var blow := func(second := false) -> void:
		var tilt: float = a[8] * (-1.0 if second else 1.0)
		var full: bool = a[6] > 300.0
		if f.calling == "guardian" and not full:
			_thrust(f, a[5], col)
		else:
			G.fx.slash(f.middle() + f.dir() * (0.0 if full else 0.35), f.yaw, a[5] * (1.02 if full else 0.92), col, 6.1 if full else 3.3, tilt, 0.30 if full else 0.22, a[9] != second, 0.55 if full else 0.6)
		f.sweep(a[5], a[6], a[7], {"heavy": last, "knock": 2.5 if last else 0.6, "stop": 0.085 if last else 0.045, "col": col})
		if last and not f.quiet:
			G.fx.petals(f.middle(), col, 10, 6.0, 1.0) if f.calling == "duelist" else G.fx.wave(f.global_position + f.dir() * 2.0, 3.0, col, 0.35)
			G.fx.quake(0.14)
	events.append([land, blow])
	if a[0] == "twin_cross":
		events.append([land + 0.10 / fast, blow.bind(true)])
	f.start("strike", a[3] / fast, {"free": a[3] / fast * 0.86, "events": events, "move": 0.7 if moving else 0.25, "legs": moving, "jumps": true})
	if moving:
		f.rig.play_arms(a[0], a[2] * fast, a[1], a[3] / fast + 0.05)
	else:
		f.rig.stop_arms()
		f.rig.play(a[0], a[2] * fast, 0.05, a[1])
	Snd.play("swing_heavy_0%d" % randi_range(1, 3) if last else "swing_0%d" % randi_range(1, 3), f.global_position, -9.0 if f.quiet else -4.0, randf_range(0.95, 1.12))


static func _thrust(f: Fighter, reach: float, col: Color) -> void:
	var d := f.dir()
	var o := f.middle() + d * 0.8
	for i in (5 if f.quiet else 11):
		G.fx.spark(o + Vector3(randfn(0, 0.14), randfn(0, 0.14), randfn(0, 0.14)), d * randf_range(14, 34), 0.18, 0.2, col, Fx.STREAK, 0.0, 6.0)
	G.fx.slash(o + d * 0.2, f.yaw, reach * 0.86, col, 0.75, PI / 2, 0.18, false, 0.85)
	G.fx.star(o + d * (reach - 1.2), Color("fff0c0"), 0.9, 0.12)


static func _cast(f: Fighter, n: int) -> void:
	var fast: float = 1.0 + f.haste
	var last := n % 3 == 2
	var moving := f.want.length() > 0.3
	if f.target:
		f.aim = f.flat_to(f.target.global_position).normalized()
	f.face(f.aim, true)
	var shoot := func() -> void:
		for i in (3 if last else 1):
			var side := (i - 1) * 0.42 if last else 0.0
			var d: Vector3 = f.aim.rotated(Vector3.UP, side + randf_range(-0.05, 0.05))
			var b := Bolt.new()
			b.shoot(f, f.middle() + f.dir() * 0.6 + Vector3(0, 0.25, 0), d * 26.0 + Vector3(0, 2.0 if last else 0.8, 0), f.target, 0.62 if last else 0.98, TIDE if not last else PETAL, 0.42 if not last else 0.36)
		Snd.play("bolt_throw", f.global_position, -12.0 if f.quiet else -6.0, 1.25 if not last else 1.0)
	var secs := (0.42 if last else 0.30) / fast
	f.start("strike", secs, {"free": secs * 0.9, "events": [[0.09 / fast, shoot]], "move": 0.75, "legs": moving, "jumps": true, "hang": not f.grounded})
	f.rig.play("cleanse" if last else "heal", 2.1 * fast, 0.08, 0.30 if last else 0.40)


# ---------------------------------------------------------------- the right button
static func special(f: Fighter) -> void:
	if f.calling == "duelist":
		if f.target:
			f.aim = f.flat_to(f.target.global_position).normalized()
		f.face(f.aim, true)
		var from := f.global_position
		var far := 8.5
		if f.target:
			far = clampf(f.flat_to(f.target.global_position).length() + f.target.radius + 2.2, 6.0, 13.0)
		f.lunge = f.aim * far / 0.15
		f.lunge_t = 0.15
		f.untouchable = maxf(f.untouchable, 0.30)
		if not f.grounded:
			f.vel.y = maxf(f.vel.y, 1.5)
		var cut := func() -> void:
			var to := f.global_position
			var line := to - from
			line.y = 0
			var l := maxf(line.length(), 0.1)
			for m: Actor in G.game.foes_of(f):
				var d := m.global_position - from
				var h := absf(d.y)
				d.y = 0
				var s := clampf(d.dot(line) / (l * l), 0.0, 1.0)
				if (d - line * s).length() < 1.9 + m.radius and h < 3.5 + m.tall:
					f.strike_one(m, 2.1, {"heavy": true, "crit": 0.25, "col": PETAL, "lift": 3.0})
					G.fx.slash(m.middle(), f.yaw + PI / 2, m.radius + 2.2, PETAL, 3.2, 1.2, 0.3, false, 0.35)
			for i in (8 if f.quiet else 22):
				var p := from.lerp(to, randf()) + Vector3(0, randf_range(0.4, 1.3), 0)
				G.fx.spark(p, line / l * randf_range(6, 20), 0.3, 0.16, PETAL, Fx.STREAK, 0.0, 4.0)
			G.fx.petals(from.lerp(to, 0.5) + Vector3(0, 0.8, 0), PETAL, 4 if f.quiet else 16, 3.0, 3.0)
			if not f.quiet:
				f.freeze = 0.07
				G.fx.quake(0.18)
		f.start("special", 0.36, {"free": 0.22, "events": [[0.15, cut]], "move": 0.0, "jumps": true})
		f.rig.play("twin_rush", 1.6, 0.03, 0.0)
		Snd.play("skill_passing_cut", f.global_position, -8.0 if f.quiet else -2.0)
	else:
		if f.target:
			f.aim = f.flat_to(f.target.global_position).normalized()
		f.face(f.aim, true)
		var fire := func() -> void:
			var o := f.middle() + f.aim * 0.8
			var rise := 0.0
			if f.target:
				rise = (f.target.middle().y - o.y) / maxf(f.flat_to(f.target.global_position).length(), 1.0)
			var d := (f.aim + Vector3(0, clampf(rise, -0.7, 0.7), 0)).normalized()
			for i in 9:
				G.fx.spark(o + d * (1.0 + i * 2.0), Vector3.ZERO, 0.30 + i * 0.02, 0.5 + i * 0.05, TIDE, Fx.RING, 0.0, 1.0, 1.2, i * 0.012)
			for i in (12 if f.quiet else 34):
				G.fx.spark(o + d * randf_range(0, 15) + Vector3(randfn(0, 0.16), randfn(0, 0.16), randfn(0, 0.16)), d * randf_range(10, 34), randf_range(0.2, 0.42), 0.24, TIDE.lerp(Color.WHITE, randf() * 0.5), Fx.STREAK, 0.0, 4.0)
			for m: Actor in G.game.foes_of(f):
				var q := m.middle() - o
				var s := clampf(q.dot(d), 0.0, 18.0)
				if (q - d * s).length() < 1.1 + maxf(m.radius, m.tall * 0.4):
					f.strike_one(m, 2.3, {"heavy": true, "knock": 5.0, "col": TIDE, "crit": 0.15})
			f.shove -= f.aim * 6.0
			if not f.quiet:
				G.fx.quake(0.2)
		f.start("special", 0.40, {"free": 0.26, "events": [[0.12, fire]], "move": 0.1, "hang": true, "jumps": true})
		f.rig.play("heal", 2.4, 0.05, 0.30)
		Snd.play("skill_breakthrough", f.global_position, -8.0 if f.quiet else -2.0, 1.4)


static func skill(f: Fighter, k: String) -> void:
	match f.calling + "_" + k:
		"duelist_q": _petal_storm(f)
		"duelist_e": _rising_moon(f)
		"duelist_r": _thousand_petals(f)
		"guardian_q": _breakthrough(f)
		"guardian_e": _roar(f)
		"guardian_r": _mountainfall(f)
		"caller_q": _tempest(f)
		"caller_e": _blessing(f)
		"caller_r": _falling_moon(f)


# ---------------------------------------------------------------- duelist
static func _petal_storm(f: Fighter) -> void:
	f.leap_at(8.0, 1.2, 0.14)
	var beat := [0.0, 0]
	var tick := func(delta: float) -> void:
		beat[0] -= delta
		if beat[0] <= 0.0 and beat[1] < 7:
			beat[0] = 0.125
			beat[1] += 1
			G.fx.slash(f.middle() + Vector3(0, randf_range(-0.3, 0.4), 0), randf() * TAU, 4.1, PETAL.lerp(Color.WHITE, randf() * 0.35), 5.6, randf_range(-0.28, 0.28), 0.26, beat[1] % 2 == 0, 0.5)
			f.sweep(4.2, 360.0, 0.72, {"knock": -2.4, "stop": 0.0, "col": PETAL})
			if not f.quiet:
				G.fx.petals(f.middle(), PETAL, 5, 8.0, 1.6)
			Snd.play("swing_0%d" % randi_range(1, 3), f.global_position, -12.0 if f.quiet else -6.0, 1.2 + beat[1] * 0.05)
	var last := func() -> void:
		f.sweep(4.8, 360.0, 2.0, {"heavy": true, "knock": 5.0, "lift": 5.0, "stop": 0.1, "col": PETAL})
		G.fx.wave(f.global_position, 6.0, PETAL)
		G.fx.petals(f.middle(), PETAL, 8 if f.quiet else 30, 10.0, 1.0)
		if not f.quiet:
			G.fx.quake(0.3)
	f.start("q", 1.12, {"free": 1.0, "events": [[0.92, last]], "move": 0.85, "tick": tick})
	f.act["firm"] = false
	f.untouchable = maxf(f.untouchable, 0.2)
	f.rig.play("twin_spin", 2.4, 0.05, 0.1)
	G.game.after(0.42, func() -> void:
		if is_instance_valid(f) and f.act.get("name", "") == "q":
			f.rig.play("twin_spin", 2.4, 0.05, 0.15))
	Snd.play("skill_blade_spiral", f.global_position, -8.0 if f.quiet else -1.0)


static func _rising_moon(f: Fighter) -> void:
	f.leap_at(9.0, 1.2, 0.12)
	var up := func() -> void:
		f.sweep(3.8, 200.0, 1.5, {"heavy": true, "lift": 13.0, "col": Color("ffd0e4"), "stop": 0.07})
		G.fx.slash(f.middle(), f.yaw, 3.6, Color("ffe3f0"), 4.4, PI / 2, 0.34, false, 0.5)
		f.grounded = false
		f.vel.y = 14.0
		if not f.quiet:
			G.fx.quake(0.15)
	var mid := func() -> void:
		f.sweep(4.2, 360.0, 0.9, {"lift": 5.0, "col": PETAL})
		G.fx.slash(f.middle(), f.yaw, 3.6, PETAL, 6.0, 0.3, 0.26)
	var down := func() -> void:
		f._plunge()
		f.act["from"] = f.global_position.y + 6.0
		G.fx.slash(f.middle(), f.yaw, 4.0, Color("ffe3f0"), 4.4, PI / 2, 0.3, true, 0.5)
	f.start("e", 1.2, {"events": [[0.13, up], [0.34, mid], [0.52, down]], "move": 0.4})
	f.untouchable = maxf(f.untouchable, 0.6)
	f.rig.play("twin_leap", 1.0, 0.05, 0.12)
	Snd.play("skill_leaping_slash", f.global_position, -8.0 if f.quiet else -1.0)


static func _thousand_petals(f: Fighter) -> void:
	var home := f.global_position
	var beat := [0.0, 0]
	f.untouchable = 2.4
	var tick := func(delta: float) -> void:
		beat[0] -= delta
		if beat[0] > 0.0 or beat[1] >= 13:
			return
		beat[0] = 0.115
		beat[1] += 1
		var near := []
		for m: Actor in G.game.foes_of(f):
			if m.alive and m.global_position.distance_to(home) < 16.0:
				near.append(m)
		var was := f.middle()
		if near.is_empty():
			var a := randf() * TAU
			var p := home + Vector3(cos(a), 0, sin(a)) * randf_range(1, 4)
			f.global_position = Vector3(p.x, G.world.floor_at(p.x, home.y + 1.0, p.z, 1.0).x, p.z)
		else:
			var m: Actor = near.pick_random()
			var a := randf() * TAU
			var p := m.global_position + Vector3(cos(a), 0, sin(a)) * (m.radius + 1.3)
			var g: float = G.world.floor_at(p.x, m.global_position.y + 1.0, p.z, 1.0).x
			f.global_position = Vector3(p.x, maxf(g, m.global_position.y), p.z) if g > -5.0 else m.global_position
			f.face(m.global_position - f.global_position, true)
			f.rotation.y = f.yaw
			f.target = m
			f.strike_one(m, 1.15, {"heavy": beat[1] % 3 == 0, "crit": 0.2, "col": PETAL, "spirit": 0.0})
			G.fx.slash(m.middle(), randf() * TAU, m.radius + 2.4, PETAL.lerp(Color.WHITE, randf() * 0.5), 3.4, randf_range(-1.4, 1.4), 0.3, randf() < 0.5, 0.4)
			if not f.quiet:
				f.freeze = 0.02
		var now := f.middle()
		for i in 12:
			G.fx.spark(was.lerp(now, i / 12.0), (now - was) * 1.5, 0.3, 0.2, PETAL, Fx.STREAK, 0.0, 3.0)
		G.fx.petals(now, PETAL, 6, 5.0, 1.0, 1.4)
		f.rig.play(["twin_cut1", "twin_cut2", "twin_cut4", "twin_cross"].pick_random(), 2.2, 0.02, 0.08)
		if not f.quiet:
			G.fx.quake(0.12)
		Snd.play("skill_crystal_flurry_cut_0%d" % randi_range(1, 3), f.global_position, -9.0 if f.quiet else -3.0, randf_range(0.95, 1.2))
	var bloom := func() -> void:
		for m: Actor in G.game.foes_of(f):
			if m.alive and m.global_position.distance_to(home) < 17.0:
				f.strike_one(m, 5.0, {"heavy": true, "lift": 9.0, "crit": 0.3, "col": Color("ffd0e4"), "spirit": 0.0})
				G.fx.petals(m.middle(), PETAL, 16, 9.0, 0.6, 1.5)
		G.fx.wave(home, 17.0, PETAL, 0.8)
		G.fx.wave(home, 11.0, Color.WHITE, 0.6)
		G.fx.beam(home, 5.0, 26.0, PETAL, 0.8)
		G.fx.petals(home + Vector3(0, 1, 0), PETAL, 12 if f.quiet else 60, 16.0, 2.0, 1.8)
		if not f.quiet:
			f.freeze = 0.12
			G.fx.quake(0.8)
		Snd.play("skill_crystal_flurry_fan", f.global_position, -4.0 if f.quiet else 2.0)
	f.start("r", 2.05, {"free": 1.95, "events": [[1.66, bloom]], "tick": tick, "hang": true})
	f.act["firm"] = true
	G.fx.mark(Fx.SIGN, home, 9.0, PETAL, 2.0, 0.0, 0.0, G.fx._stand(home))
	Snd.play("weapon_awaken", f.global_position, -6.0 if f.quiet else 0.0)


# ---------------------------------------------------------------- guardian
static func _breakthrough(f: Fighter) -> void:
	if f.target:
		f.aim = f.flat_to(f.target.global_position).normalized()
	f.face(f.aim, true)
	var seen := {}
	f.lunge = f.aim * 27.0
	f.lunge_t = 0.46
	f.untouchable = maxf(f.untouchable, 0.5)
	var tick := func(_delta: float) -> void:
		if f.act.t > 0.48:
			return
		for m: Actor in G.game.foes_of(f):
			var d := f.flat_to(m.global_position)
			if d.length() < 2.6 + m.radius and absf(m.global_position.y - f.global_position.y) < 4.0 and f.dir().dot(d.normalized()) > -0.2:
				if not seen.has(m):
					seen[m] = true
					f.strike_one(m, 1.3, {"heavy": true, "col": GOLD})
				m.shove = f.aim * 24.0 * (1.0 if m.radius < 1.4 else 0.25)
		G.fx.dust(f.global_position, 2, 0.6)
		G.fx.spark(f.middle() + Vector3(randfn(0, 0.5), randfn(0, 0.5), randfn(0, 0.5)), -f.aim * 6.0, 0.35, 0.2, GOLD)
		if not f.quiet:
			G.fx.ring(f.middle() + f.aim * 1.2, GOLD, 0.9, 0.2, 0.8)
	var bash := func() -> void:
		f.sweep(4.6, 180.0, 2.4, {"heavy": true, "knock": 10.0, "lift": 6.0, "stop": 0.1, "col": GOLD})
		G.fx.wave(f.global_position + f.aim * 1.5, 5.5, GOLD)
		G.fx.crack(f.global_position + f.aim * 1.5, 3.4, GOLD)
		G.fx.burst(f.middle() + f.aim, GOLD, 24, 15.0, 0.2)
		if not f.quiet:
			G.fx.quake(0.4)
		Snd.play("skill_shield_bash", f.global_position, -6.0 if f.quiet else 1.0)
	f.start("q", 0.78, {"free": 0.62, "events": [[0.47, bash]], "tick": tick})
	f.rig.play("knight_rush", 1.0, 0.04, 0.05)
	G.game.after(0.42, func() -> void:
		if is_instance_valid(f) and f.act.get("name", "") == "q":
			f.rig.play("knight_bash", 1.3, 0.05, 0.12))
	Snd.play("skill_breakthrough", f.global_position, -8.0 if f.quiet else -1.0)


static func _roar(f: Fighter) -> void:
	var out := func() -> void:
		f.sweep(9.5, 360.0, 1.2, {"heavy": true, "knock": -7.0, "col": GOLD})
		for m: Actor in G.game.foes_of(f):
			if m.global_position.distance_to(f.global_position) < 14.0:
				m.call("taunt", f, 6.0)
		for p: Fighter in G.game.people:
			if p.alive and p.global_position.distance_to(f.global_position) < 13.0:
				p.shield(p.max_hp * (0.40 if p == f else 0.22), 8.0)
				G.fx.mark(Fx.SIGN, p.global_position, 1.6, GOLD, 0.9)
		G.fx.wave(f.global_position, 10.0, GOLD, 0.5)
		G.fx.mark(Fx.SIGN, f.global_position, 9.0, GOLD, 1.2)
		for i in 3:
			G.fx.spark(f.middle(), Vector3.ZERO, 0.45, 1.6, GOLD, Fx.RING, 0.0, 1.0, 4.0, i * 0.08)
		if not f.quiet:
			G.fx.quake(0.5)
	f.start("e", 0.62, {"free": 0.46, "events": [[0.18, out]]})
	f.untouchable = maxf(f.untouchable, 0.3)
	f.rig.play("knight_roar", 1.5, 0.05, 0.05)
	Snd.play("skill_guardians_roar", f.global_position, -7.0 if f.quiet else 1.0)


static func _mountainfall(f: Fighter) -> void:
	var spot := f.global_position
	if f.target:
		spot = f.target.global_position
	elif f.aim.length() > 0.1:
		spot += f.aim * 5.0
	spot.y = G.world.floor_at(spot.x, f.global_position.y + 2.0, spot.z, 2.0).x
	if spot.y < -5.0:
		spot = f.global_position
	f.untouchable = 1.8
	var from := f.global_position
	G.fx.mark(Fx.SIGN, spot, 11.0, GOLD, 1.0, 0.0, 0.0, G.fx._stand(spot))
	var tick := func(_delta: float) -> void:
		var t: float = f.act.t
		if t < 0.86:
			var k := t / 0.86
			var p := from.lerp(spot, smoothstep(0.1, 0.8, k))
			p.y = lerpf(from.y, spot.y, k) + (13.0 * sin(minf(k / 0.72, 1.0) * PI * 0.5) if k < 0.72 else 13.0 * (1.0 - pow((k - 0.72) / 0.28, 2.0)))
			f.global_position = p
			f.vel = Vector3.ZERO
			f.grounded = false
			G.fx.spark(f.middle(), Vector3(0, -4, 0), 0.5, 0.3, GOLD)
	var fall := func() -> void:
		f.global_position = spot
		f.grounded = true
		f.vel = Vector3.ZERO
		f.sweep(11.5, 360.0, 9.0, {"heavy": true, "lift": 11.0, "knock": 4.0, "stop": 0.14, "col": GOLD, "spirit": 0.0})
		G.fx.wave(spot, 15.0, GOLD, 0.7)
		G.fx.wave(spot, 10.0, Color.WHITE, 0.45)
		G.fx.crack(spot, 11.0, GOLD, 3.0)
		G.fx.beam(spot, 4.0, 30.0, GOLD, 0.7)
		G.fx.burst(spot + Vector3(0, 0.5, 0), GOLD, 50, 22.0, 0.26, 0.6, 1.2)
		G.fx.dust(spot, 16, 4.0, Color(0.95, 0.88, 0.78, 0.6), 7.0)
		if not f.quiet:
			G.fx.quake(1.0)
		Snd.play("boss_bell_slam", spot, -4.0 if f.quiet else 3.0)
		for i in 3:
			G.game.after(0.45 * (i + 1), func() -> void:
				if is_instance_valid(f):
					f.sweep(11.5, 360.0, 1.6, {"at": spot, "stop": 0.0, "col": GOLD, "spirit": 0.0})
				G.fx.wave(spot, 13.0, GOLD, 0.6)
				if not f.quiet:
					G.fx.quake(0.35))
	f.start("r", 1.35, {"free": 1.05, "events": [[0.86, fall]], "tick": tick, "hang": true})
	f.act["firm"] = true
	f.rig.play("knight_aegis", 0.5, 0.05, 0.1)
	Snd.play("weapon_awaken", f.global_position, -6.0 if f.quiet else 0.0, 0.8)


# ---------------------------------------------------------------- caller
static func _spot(f: Fighter, far: float) -> Vector3:
	var p := f.target.global_position if f.target else f.global_position + f.aim * far
	var y: float = G.world.floor_at(p.x, p.y + 1.5, p.z, 1.5).x
	return Vector3(p.x, y if y > -8.0 else f.global_position.y, p.z)


static func _tempest(f: Fighter) -> void:
	var spot := _spot(f, 9.0)
	f.face(spot - f.global_position, true)
	var open := func() -> void:
		G.fx.mark(Fx.SIGN, spot, 5.6, PETAL, 4.2, 0.0, 0.0, G.fx._stand(spot))
		G.fx.beam(spot, 3.2, 9.0, PETAL, 4.2, 1.4, 1)
		for i in 10:
			G.game.after(0.4 * i, func() -> void:
				if not is_instance_valid(f):
					return
				f.sweep(5.8, 360.0, 0.62 if i < 9 else 2.0, {"at": spot, "knock": -3.6 if i < 9 else 7.0, "lift": 0.0 if i < 9 else 8.0, "stop": 0.0, "heavy": i == 9, "col": PETAL})
				G.fx.slash(spot + Vector3(0, 0.6 + 0.35 * (i % 4), 0), randf() * TAU, 4.6, PETAL.lerp(Color.WHITE, 0.3), 5.4, randf_range(-0.15, 0.15), 0.42, i % 2 == 0, 0.3)
				for j in (4 if f.quiet else 12):
					var a := randf() * TAU
					var r := randf_range(1.0, 4.6)
					G.fx.spark(spot + Vector3(cos(a) * r, 0.3, sin(a) * r), Vector3(-sin(a), 0.9, cos(a)) * randf_range(5, 11), 1.0, 0.13, PETAL.lerp(Color.WHITE, randf() * 0.5), Fx.PETAL, -2.0, 1.4)
				if i == 9:
					G.fx.wave(spot, 8.0, PETAL)
				Snd.play("swing_0%d" % randi_range(1, 3), spot, -14.0 if f.quiet else -9.0, 0.8 + i * 0.04))
	f.start("q", 0.5, {"free": 0.34, "events": [[0.16, open]], "move": 0.3, "hang": true})
	f.rig.play("cleanse", 2.0, 0.06, 0.25)
	Snd.play("shiori_cleanse", f.global_position, -9.0 if f.quiet else -2.0)


static func _blessing(f: Fighter) -> void:
	var out := func() -> void:
		for p: Fighter in G.game.people:
			if p.alive and p.global_position.distance_to(f.global_position) < 15.0:
				p.heal(p.max_hp * 0.34)
				p.shield(p.max_hp * 0.18, 7.0)
				p.hurry = 4.0
				G.fx.beam(p.global_position, 0.9, 5.0, Color("8ff0c4"), 0.9)
				G.fx.petals(p.middle(), Color("a8ffd8"), 10, 3.0, 0.6)
				if p == G.hero:
					G.hud.number(p.middle() + Vector3(0, 0.8, 0), "+%d" % int(p.max_hp * 0.34), Color("8ff0c4"), 1.0)
		f.sweep(10.0, 360.0, 1.3, {"heavy": true, "knock": 7.0, "col": Color("8ff0c4"), "stop": 0.0})
		G.fx.wave(f.global_position, 14.0, Color("8ff0c4"), 0.7)
		G.fx.mark(Fx.SIGN, f.global_position, 7.0, Color("8ff0c4"), 1.4)
	f.start("e", 0.6, {"free": 0.42, "events": [[0.2, out]], "move": 0.3, "hang": true})
	f.rig.play("heal", 1.9, 0.06, 0.25)
	Snd.play("shiori_heal", f.global_position, -8.0 if f.quiet else 0.0)


static func _falling_moon(f: Fighter) -> void:
	var spot := _spot(f, 10.0)
	f.face(spot - f.global_position, true)
	f.untouchable = 1.2
	G.fx.mark(Fx.SIGN, spot, 10.0, TIDE, 1.5, 0.0, 0.0, G.fx._stand(spot))
	G.fx.beam(spot, 8.5, 34.0, TIDE, 1.5, 0.6)
	var moon := G.fx.orb(spot + Vector3(-9, 34, -5), 6.0, Color("dff2ff"), 1.32)
	var tick := func(_delta: float) -> void:
		var k: float = clampf((f.act.t - 0.25) / 1.05, 0.0, 1.0)
		if is_instance_valid(moon):
			moon.global_position = (spot + Vector3(-9, 34, -5)).lerp(spot + Vector3(0, 2.0, 0), k * k)
			for i in 3:
				G.fx.spark(moon.global_position + Vector3(randfn(0, 2), randfn(0, 2), randfn(0, 2)), Vector3(3, 9, 2), 0.6, 0.35, TIDE)
	var land := func() -> void:
		f.sweep(10.5, 360.0, 9.5, {"at": spot, "heavy": true, "lift": 10.0, "knock": 5.0, "col": TIDE, "stop": 0.0, "spirit": 0.0})
		G.fx.wave(spot, 15.0, TIDE, 0.8)
		G.fx.wave(spot, 9.0, Color.WHITE, 0.5)
		G.fx.crack(spot, 9.0, TIDE, 2.6)
		G.fx.star(spot + Vector3(0, 2, 0), Color("e6f7ff"), 9.0, 0.35)
		G.fx.burst(spot + Vector3(0, 1, 0), TIDE, 46, 20.0, 0.28, 0.7, 1.0)
		G.fx.petals(spot, Color("dff2ff"), 40, 12.0, 3.0, 1.8)
		if not f.quiet:
			G.fx.quake(1.0)
		Snd.play("boss_echo_wave", spot, -4.0 if f.quiet else 3.0)
	f.start("r", 1.55, {"free": 1.45, "events": [[1.30, land]], "tick": tick, "move": 0.0, "hang": true})
	f.act["firm"] = true
	f.rig.play("heal", 0.9, 0.08, 0.1)
	Snd.play("weapon_awaken", f.global_position, -6.0 if f.quiet else 0.0, 1.2)
