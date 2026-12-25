class_name Game
extends Node3D
## One storm, from the first drops to the rainbow: three waves of umbrellas, the drummer, and what the weather does.

const WAVES := [["hopper", "hopper", "hopper"], ["hopper", "spitter", "hopper", "spitter", "hopper"], ["whirler", "hopper", "spitter", "hopper", "spitter"]]
const START := Vector3(0, 0, 15)

var foes: Array = []          ## everyone who can be struck
var leaving: Array = []       ## beaten, on their way up into the sky
var boss: Boss
var friend: Boss              ## the small cloud, afterwards
var state := "title"
var t := 0.0
var wave := 0
var haste := 1.0
var strength := 1.0
var sunshine := 0.0           ## the great sunshower keeps the sky open for a while
var drums := 0
var boss_round := 0
var drops: Array = []         ## [at, vel, size, by, mine, node, age]
var gifts: Array = []         ## hearts that lie about: [node, at, age]
var paused := false
var clock := 0.0
var falls := 0
var hint := ""
var hints := {}
var _slow := 1.0
var _slow_for := 0.0
var _storm := 0.35
var _fps_in := 0.0


func build() -> void:
	G.game = self
	G.world = World.new()
	add_child(G.world)
	G.world.build()
	boss_round = G.world.rounds.size()
	G.world.rounds.append([0.0, 0.0, 0.0, -60.0, -60.0])
	G.fx = Fx.new()
	add_child(G.fx)
	G.fx.build()
	G.cam = Cam.new()
	add_child(G.cam)
	G.hero = Hero.new()
	add_child(G.hero)
	G.hero.begin()
	G.hero.global_position = G.world.on_land(START.x, START.z)
	G.hero.face(Vector3.FORWARD, true)
	for s: Array in G.world.sleepers.duplicate():
		if G.saved.awake.has(s[1]):
			_wake(s, true)


## A storm begins. `n` is which one: each is a little darker than the last.
func begin(n := 0) -> void:
	if n == 0:
		n = int(G.saved.storm)
	G.saved.storm = n
	for f: Actor in foes + leaving:
		f.queue_free()
	foes.clear()
	leaving.clear()
	if is_instance_valid(friend):
		friend.queue_free()
	friend = null
	boss = null
	G.world.rounds[boss_round] = [0.0, 0.0, 0.0, -60.0, -60.0]
	for d: Array in drops:
		G.fx.drop(d[5])
	drops.clear()
	for g: Array in gifts:
		g[0].queue_free()
	gifts.clear()
	var k := n - 1
	strength = 1.0 + 0.28 * k
	haste = minf(1.0 + 0.07 * k, 1.35)
	_storm = minf(0.36 + 0.12 * k, 0.75)
	storm_to(_storm)
	G.world.rainbow_want = 0.25 if k == 0 else 0.0
	G.world.wilt()
	G.hero.rise(G.world.on_land(START.x, START.z))
	G.hero.untouchable = 1.0
	G.hero.face(Vector3.FORWARD, true)
	G.cam.fixed = {}
	G.cam.behind(G.hero)
	G.cam.pitch = -0.16
	wave = 0
	drums = 0
	clock = 0.0
	falls = 0
	go("calm")
	t = -1.2 if n == 1 else 0.0
	G.banner.emit("Storm %d" % n if n > 1 else "Sunshower", "The umbrellas have woken up" if n == 1 else "Darker clouds, quicker feet", Color("fff0c8"))
	Snd.music("dusk_coast")


func go(s: String) -> void:
	state = s
	t = 0.0


func storm_to(v: float) -> void:
	G.world.storm_want = v


func add_foe(kind: String, at: Vector3) -> Foe:
	at.y = G.world.ground(at.x, at.z)
	var f := Foe.call_down(kind, at, strength)
	foes.append(f)
	return f


## Only so many attack at once; the others wait their turn, hopping.
func my_turn(who: Actor) -> bool:
	if G.hero.untouchable > 0.6:
		return false
	var c := 0
	for f: Actor in foes:
		if f != who and f.alive and (f.get("turn") == true or f is Boss and f.state not in ["roam", "rest", "sulk"]):
			c += 1
	return c < (1 if strength < 1.2 else 2) + (1 if foes.size() > 4 else 0)


func fell(f: Actor) -> void:
	foes.erase(f)
	leaving.append(f)
	if f.heavy or randf() < 0.16 and G.hero.hp < G.hero.max_hp * 0.7:
		gift(f.global_position)
	if foes.is_empty() and state == "wave":
		go("clear")


func left(f: Actor) -> void:
	leaving.erase(f)
	f.queue_free()


func gift(at: Vector3) -> void:
	var c := Clay.new()
	var pts := 24
	var o := c.point(Vector3(0, 0.02, 0.10), Vector3.BACK, Color("ff8a94"))
	var o2 := c.point(Vector3(0, 0.02, -0.10), Vector3.FORWARD, Color("ff8a94"))
	for k in pts + 1:
		var a := TAU * k / pts
		var p := Vector3(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a), 0) / 52.0
		c.point(p, p.normalized(), Color("ff4a5c"))
	for k in pts:
		c.idx.append_array([o, o2 + 1 + k, o2 + 2 + k, o2, o2 + 2 + k, o2 + 1 + k])
	var m: MeshInstance3D = G.world.show_mesh(c.mesh(Clay.prop_mat()), Transform3D.IDENTITY, self)
	gifts.append([m, at, 0.0])


func hero_fell() -> void:
	falls += 1
	go("lost")
	storm_to(maxf(G.world.storm_want, 0.75))


func boss_fell() -> void:
	foes.erase(boss)
	for f: Actor in foes.duplicate():
		f.hurt({"amount": 9999.0, "heavy": true})
	friend = boss
	boss = null
	go("won")
	sunshine = 0.0
	storm_to(0.0)
	G.world.rainbow_want = 1.0
	G.world.bloom(Vector3.ZERO, 44.0)
	G.saved.storm = int(G.saved.storm) + 1
	G.write(G.SAVE, G.saved)
	Snd.play("weapon_awaken", G.hero.global_position, 2.0, 0.9)


## Time runs slowly for a moment (real seconds).
func bend(scale_: float, seconds: float) -> void:
	_slow = scale_
	_slow_for = seconds


func call_out(line: String) -> void:
	if line != "":
		G.hud.say(line)


# ---------------------------------------------------------------- things in the air
func drop(at: Vector3, v: Vector3, size: float, by: Actor) -> void:
	drops.append([at, v, size, by, false, G.fx.orb(at, size, Color("4aa8ff")), 0.0])


func _drops(delta: float) -> void:
	var h: Hero = G.hero
	for d: Array in drops:
		d[6] += delta
		if d[4] and is_instance_valid(d[3]) and d[3].alive:
			d[1] = (d[1] as Vector3).lerp((d[3].middle() - d[0]).normalized() * 24.0, 1.0 - exp(-8.0 * delta))
		d[0] += d[1] * delta
		d[5].global_position = d[0]
		if randf() < delta * 22.0:
			G.fx.spark(d[0], -d[1] * 0.1 + Vector3(randfn(0, 0.6), 0.4, randfn(0, 0.6)), 0.4, 0.09, Color("bfe4ff") if not d[4] else Color("ffe08a"), Fx.STREAK, 9.0, 1.0)
		var over := false
		if not d[4]:
			if d[0].distance_to(h.middle()) < d[2] + 0.62:
				var r := h.hurt({"amount": 0.5, "knock": (d[1] as Vector3).normalized() * 5.0, "by": d[3] if is_instance_valid(d[3]) else null, "at": d[0] - d[1] * 0.2})
				if r < 0.0:
					d[4] = true
					d[1] = -d[1] * 2.4
					d[6] = 0.0
					d[5].set_instance_shader_parameter("col", Color("ffd05a"))
					continue
				over = h.untouchable < 0.2 or r > 0.0 or h.guarding
		else:
			for f: Actor in foes.duplicate():
				if f.alive and d[0].distance_to(f.middle()) < d[2] + f.radius + 0.5:
					h.strike_one(f, 2.4, {"heavy": true, "knock": 5.0, "wet": true, "col": Color("ffd05a"), "from": d[0] - d[1]})
					over = true
					break
		if over or d[6] > 5.0 or d[0].y < G.world.ground(d[0].x, d[0].z):
			G.fx.splash(d[0], 10, 4.0)
			G.fx.drop(d[5])
			d[2] = -1.0
	drops = drops.filter(func(d: Array) -> bool: return d[2] > 0.0)


func _gifts(delta: float) -> void:
	for g: Array in gifts:
		g[2] += delta
		var at: Vector3 = g[1]
		var d: Vector3 = G.hero.global_position - at
		if g[2] > 0.6 and d.length() < 5.0 and G.hero.alive:
			g[1] += d.normalized() * delta * (9.0 - d.length())
		at = g[1]
		at.y = maxf(G.world.ground(at.x, at.z), at.y if at.y < 20.0 else -99.0)
		g[0].transform = Transform3D(Basis(Vector3.UP, g[2] * 2.4).scaled(Vector3.ONE * (1.0 + 0.08 * sin(g[2] * 6.0))), at + Vector3(0, 0.8 + 0.12 * sin(g[2] * 3.0) + sin(PI * clampf(g[2] / 0.5, 0.0, 1.0)) * 1.4, 0))
		if g[2] > 0.6 and d.length() < 1.1 and G.hero.alive:
			G.hero.hp = minf(G.hero.hp + 1.0, G.hero.max_hp)
			G.hud.pulse = 1.0
			G.fx.petals(G.hero.middle(), Color("ff9aa8"), 14, 4.0)
			Snd.play("shiori_heal", G.hero.global_position, -4.0, 1.3)
			g[0].queue_free()
			g[2] = -99.0
	gifts = gifts.filter(func(g: Array) -> bool: return g[2] > -50.0)


# ---------------------------------------------------------------- the umbrellas asleep on the isles
const DREAMS := {"dome": ["Silver Dome", "She will be your shield"], "pike": ["The Pike", "A blade on a long shaft"], "lantern": ["The Lantern Staff", "Light, and what light can do"]}


func _sleepers() -> void:
	for s: Array in G.world.sleepers.duplicate():
		if G.hero.alive and G.hero.global_position.distance_to(s[0]) < 1.9 and G.hero.grounded:
			_wake(s)


func _wake(s: Array, quietly := false) -> void:
	G.world.sleepers.erase(s)
	var u: Umbrella = s[2]
	_awake.append(u)
	u.want = 1.0
	u.glow_want = 0.5
	if quietly:
		return
	G.saved.awake.append(s[1])
	G.write(G.SAVE, G.saved)
	G.hero.max_hp += 1.0
	G.hero.hp = G.hero.max_hp
	G.hud.pulse = 1.0
	G.fx.petals(s[0], u.colour, 40, 8.0)
	G.fx.wave(s[0], 6.0, Hero.WARM)
	G.fx.beam(s[0], 1.0, 18.0, Hero.WARM, 1.2, 0.8)
	G.banner.emit("%s is awake" % DREAMS[s[1]][0], "%s, one day. For now: one more heart" % DREAMS[s[1]][1], Hero.WARM)
	Snd.play("weapon_awaken", s[0], 0.0, 1.1)
var _awake: Array = []


# ---------------------------------------------------------------- each frame
func _process(real: float) -> void:
	if G.hero == null or G.cam == null or G.hud == null:
		return
	_fps_in -= real
	if _fps_in < 0.0:
		_fps_in = 3.0
		G.watch(Engine.get_frames_per_second())
	var delta := minf(real, 0.05)
	if paused:
		G.cam.frame(0.0)
		return
	if _slow_for > 0.0:
		_slow_for -= delta
		delta *= _slow
	G.fx.clock += delta
	RenderingServer.global_shader_parameter_set("now", G.fx.clock)
	if state == "title":
		G.hero.pose(delta)
		G.hero._umbrellas(delta)
	else:
		clock += delta if state in ["wave", "boss"] else 0.0
		_flow(delta)
		G.hero.step(delta)
		for f: Actor in foes.duplicate():
			f.step(delta)
		for f: Actor in leaving.duplicate():
			f.step(delta)
		if is_instance_valid(friend):
			friend.step(delta)
		_drops(delta)
		_gifts(delta)
		_sleepers()
	for u: Umbrella in _awake:
		u.tick(delta)
	if sunshine > 0.0:
		sunshine -= delta
		G.world.storm = move_toward(G.world.storm, 0.0, delta * 2.2)
		G.world.rainbow = move_toward(G.world.rainbow, 1.0, delta * 2.0)
	G.world.step(delta)
	G.cam.frame(delta)
	G.world.follow(G.cam.eye.global_position, G.hero.global_position)
	G.fx.follow(G.cam.eye.global_position)


func _flow(delta: float) -> void:
	t += delta
	match state:
		"calm":
			if t > 1.6:
				if wave < WAVES.size():
					var list: Array = WAVES[wave].duplicate()
					for k in int(G.saved.storm) - 1:
						if list.size() < 7:
							list.append(["hopper", "spitter", "hopper"][k % 3])
					for i in list.size():
						var a := TAU * i / list.size() + randf_range(-0.3, 0.3)
						var spot := G.hero.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(7.0, 11.0)
						if Vector2(spot.x, spot.z).length() > 23.0:
							spot *= 20.0 / Vector2(spot.x, spot.z).length()
						add_foe(list[i], spot)
					wave += 1
					go("wave")
					Snd.play("step_back_02", G.hero.global_position, 0.0, 0.7)
				else:
					go("thunder")
					storm_to(1.0)
					G.world.rainbow_want = 0.0
					G.world.bolt = 1.0
					Snd.play("boss_echoing_toll", G.hero.global_position, 0.0, 0.6)
					Snd.music("boss_warden_p1")
					G.banner.emit("Gorogoro", "The thundercloud nobody shares an umbrella with", Color("ffe08a"))
		"clear":
			if t > 1.6:
				gift(G.hero.global_position + G.cam.ahead() * 3.0)
				G.hud.say(["The rain is getting heavier", "Something big is up there", "That was not thunder. That was a drum"][clampi(wave - 1, 0, 2)])
				storm_to(minf(_storm + 0.14 * wave, 0.85))
				go("calm")
				t = -1.2
		"thunder":
			if randf() < delta * 1.2:
				G.world.bolt = 0.8
			if t > 2.4:
				boss = Boss.new()
				add_child(boss)
				boss.begin(strength)
				foes.append(boss)
				go("boss")
		"lost":
			if t > 2.6 and G.hud.open == "":
				G.hud.open = "lost"
				G.cam.grab(false)
		"won":
			if t > 5.5 and t - delta <= 5.5:
				G.banner.emit("Rainbow", "He only wanted someone to ask him in", Color("ffe8b0"))
			if t > 9.0 and G.hud.open == "" and not hints.has("won%d" % int(G.saved.storm)):
				hints["won%d" % int(G.saved.storm)] = true
				G.hud.open = "won"
				G.cam.grab(false)


## Fallen: up again where the storm was, the same wave from its start.
func again() -> void:
	for f: Actor in foes:
		f.queue_free()
	foes.clear()
	for d: Array in drops:
		G.fx.drop(d[5])
	drops.clear()
	var was_boss := boss != null
	boss = null
	G.world.rounds[boss_round] = [0.0, 0.0, 0.0, -60.0, -60.0]
	G.hero.rise(G.world.on_land(START.x, START.z))
	G.hero.face(Vector3.FORWARD, true)
	G.cam.behind(G.hero)
	storm_to(_storm)
	if not was_boss:
		wave = maxi(wave - 1, 0)
	go("calm")
