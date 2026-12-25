class_name Game
extends Node3D
## Runs the island: who lives where, what hurts whom, what drops, how the story goes on, and the storm on the summit.

const SHRINES := {"Meadow": Vector3(3, 0, 118), "Town": Vector3(0, 0, 40), "Hot Springs": Vector3(-65, 0, 14), "Maple Hollow": Vector3(66, 0, 12), "Summit Gate": Vector3(0, 0, -84)}
const PEOPLE_AT := {"haru": [Vector3(-3.4, 0, 113), 2.6], "ren": [Vector3(3.2, 0, 36.5), 3.5], "sachi": [Vector3(-9, 0, 33), 3.9], "issei": [Vector3(22, 0, 20.5), 1.6], "daikichi": [Vector3(-14, 0, 12), 4.5], "yuzu": [Vector3(12.5, 0, 9), 1.9]}
const TALK := {"haru": ["Take the wind column if you are in a hurry. Everyone does.", "I used to climb those nine gates every morning. Twice."], "ren": ["Tab keeps your eyes on one of them. Shift gets you out of the red.", "If the sky goes dark, come to the summit."],
	"sachi": ["Look at a lantern in the sky and press F. It does the rest.", "There is a chest on every isle. I counted."], "issei": ["A blow you slip at the last moment buys you a breath. Use it.", "Heavy skills break their guard. Then they are yours."],
	"daikichi": ["Fresh dumplings! Press 1 when it hurts.", "You eat, you live. Simple."], "yuzu": ["Your gear glows when it is good. Mine never glows.", "Gilded! I saw one once. Gilded!"]}
const CLOTHES := [["Traveller", {}], ["Dusk Outfit", {"paint_a": "cos_dusk_outfit", "paint_b": "", "chest": "", "gloves": ""}], ["Shrine-Keeper's Coat", {"paint_a": "cos_shrine_keepers_coat", "paint_b": "", "chest": "", "gloves": ""}]]
const HATS := [["No hat over gear", {}], ["Ferry Hat", {"head": "cos_ferry_hat"}], ["Woven Rain Kasa", {"head": "cos_woven_rain_kasa"}], ["Bare head", {"head": ""}]]
const TIDE := 480.0

var people: Array = []
var mobs: Array = []
var bolts: Array = []
var zones: Array = []
var ripples: Array = []
var drops: Array = []
var npcs: Array = []
var chests: Array = []       ## {at, node, light, open, id}
var lanterns: Array = []     ## Vector3
var camps := {}
var later: Array = []
var clock := 0.0
var quest := 0
var done := 0
var tier := 0                ## how many storms have been broken
var opened := {}
var clothes := 0
var hat := 0
var shrine := "Meadow"
var party: Array = []
var storm_in := TIDE
var storm_on := false
var warden: Mob
var running := false
var near_use := {}           ## what F does now
var scene := {}              ## a moment the eye leaves him
var _slow := 0.0
var _slow_to := 1.0
var _zone_id := 0
var _saved := 0.0
var _watch := 0.0
var _frame := 0
var _place := ""
var _talk := 0.0
var _found := {}
var kills := 0
var _lantern_mesh: ArrayMesh
var _beacon: MeshInstance3D
var _beacon_at := Vector3.INF
var cost := 0                ## microseconds spent on everybody, for the benchmark


func _init() -> void:
	name = "Game"


# ---------------------------------------------------------------- setting out
func build() -> void:
	G.game = self
	G.world = World.new()
	add_child(G.world)
	G.world.build()
	G.fx = Fx.new()
	add_child(G.fx)
	G.fx.build()
	G.cam = Cam.new()
	add_child(G.cam)
	for u: Array in G.world.updrafts:
		G.fx.beam(u[0], u[1], u[2] - u[0].y + 6.0, Color("bfe9ff"), 0.0, 1.0, 1)
	_hang_lanterns()
	for who: String in PEOPLE_AT:
		var p: Vector3 = PEOPLE_AT[who][0]
		var n := Npc.new()
		add_child(n)
		n.settle(who, on_ground(p, 60.0), PEOPLE_AT[who][1])
		npcs.append(n)
	for id: String in Data.CAMPS:
		var c: Array = G.world.camps[id]
		camps[id] = {"at": on_ground(Vector3(c[0], 0, c[1]), 200.0), "r": float(c[2]), "live": [], "back": 0.0, "out": false}
	for s: String in SHRINES:
		var p := on_ground(SHRINES[s], 200.0)
		G.fx.mark(Fx.SIGN, p, 1.8, Color(0.30, 0.80, 1.0, 0.55), INF)


func begin(calling: String, save := {}) -> void:
	var h := Hero.new()
	add_child(h)
	G.hero = h
	h.begin(calling, int(save.get("level", 1)))
	people = [h]
	if save.is_empty():
		h.put_on(Data.make_item(calling, "weapon", 1, 0))
		clothes = 0
		hat = 2 if calling != "caller" else 0
	else:
		h.xp = float(save.get("xp", 0.0))
		h.gold = int(save.get("gold", 0))
		for it: Dictionary in save.get("bag", []):
			h.bag.append(_mend(it))
		for it: Dictionary in save.get("worn", []):
			var w := _mend(it)
			h.worn[w.slot] = w
		quest = clampi(int(save.get("quest", 0)), 0, Data.QUESTS.size() - 1)
		done = int(save.get("done", 0))
		tier = int(save.get("tier", 0))
		clothes = clampi(int(save.get("clothes", 0)), 0, CLOTHES.size() - 1)
		hat = clampi(int(save.get("hat", 0)), 0, HATS.size() - 1)
		shrine = save.get("shrine", "Meadow") if SHRINES.has(save.get("shrine", "Meadow")) else "Meadow"
		for k: String in save.get("opened", []):
			opened[k] = true
		h.count_stats()
		h.hp = h.max_hp
	h.steer = true
	_place_chests()
	_know()
	redress()
	h.global_position = on_ground(SHRINES[shrine], 200.0)
	h.face(Vector3(0, 0, -1), true)
	h.pose(0.0)
	G.cam.behind(h)
	_company()
	running = true
	Snd.music("dusk_coast")
	G.hud.quest_changed()
	if save.is_empty():
		_fly([[Vector3(34, 78, -170), Vector3(0, 48, -112)], [Vector3(58, 58, -78), Vector3(0, 30, -40)], [Vector3(40, 32, 34), Vector3(0, 20, 6)], [Vector3(44, 22, 92), Vector3(3, 8, 104)], [Vector3(13, 12, 134), Vector3(3, 7, 112)]], 8.5)
		after(0.6, func() -> void: G.banner.emit("Hakuyo Reborn", "The sky isles", Color("ffd9e6")))
		after(9.0, func() -> void: quest_says())
	else:
		after(1.0, func() -> void:
			if scene.is_empty():  # a great one's entrance has the stage to itself
				G.banner.emit(shrine, "Welcome back", Color("ffd9e6")))


func _mend(it: Dictionary) -> Dictionary:
	it.tier = int(it.tier)
	it.rarity = int(it.rarity)
	it.ilvl = int(it.ilvl)
	it.power = int(it.power)
	var base: Array = Data.CHARMS[it.tier] if it.slot == "charm" else Data.THINGS[it.calling][it.slot][it.tier]
	it.look = base[2] if base.size() > 2 else {}
	it.icon = base[1]
	return it


func _know() -> void:
	G.hero.known = {"q": G.hero.level >= 2, "e": G.hero.level >= 3, "r": G.hero.level >= 4}


func redress() -> void:
	var l: Dictionary = CLOTHES[clothes][1].duplicate()
	l.merge(HATS[hat][1], true)
	G.hero.looks = l
	G.hero.dress(l)


## A flight of the eye along a line of [from, look at], ending behind the hero. Any key ends it.
func _fly(way: Array, seconds: float) -> void:
	if G.automated and not G.args.has("film") and not G.args.has("intro"):
		return
	scene = {"way": way, "t": 0.0, "len": seconds}
	G.hero.steer = false


func end_scene() -> void:
	if scene.is_empty():
		return
	scene = {}
	G.cam.fixed = {}
	G.hero.steer = G.hud.open == ""


func _run_scene(delta: float) -> void:
	scene.t += delta
	var k: float = scene.t / scene.len
	if k >= 1.0:
		end_scene()
		return
	if scene.has("on"):  # an entrance: the eye circles in on whoever it is
		var m: Mob = scene.on
		if not is_instance_valid(m) or not m.alive:
			end_scene()
			return
		var a: float = scene.from + (k - 0.5) * 0.9
		var far: float = m.tall * lerpf(2.1, 1.35, k) + 2.0
		var at := m.global_position + Vector3(0, m.tall * 0.58, 0)
		var e := at + Vector3(sin(a) * far, m.tall * lerpf(0.5, -0.32, k), cos(a) * far)
		e.y = maxf(e.y, G.world.floor_at(e.x, e.y + 4.0, e.z, 1.0).x + 0.7)
		G.cam.fixed = {"eye": e, "at": at, "fov": 58.0}
		return
	var way: Array = scene.way.duplicate()
	var h: Hero = G.hero
	way.append([h.global_position + Vector3(0.35, 2.95, 7.4), h.global_position + Vector3(0.35, 1.6, 0)])
	var s := smoothstep(0.0, 1.0, k) * (way.size() - 1)
	var i := mini(int(s), way.size() - 2)
	var f := s - i
	var p := func(j: int, w: int) -> Vector3: return way[clampi(j, 0, way.size() - 1)][w]
	var e: Vector3 = (p.call(i, 0) as Vector3).cubic_interpolate(p.call(i + 1, 0), p.call(i - 1, 0), p.call(i + 2, 0), f)
	var at: Vector3 = (p.call(i, 1) as Vector3).cubic_interpolate(p.call(i + 1, 1), p.call(i - 1, 1), p.call(i + 2, 1), f)
	G.cam.fixed = {"eye": e, "at": at, "fov": lerpf(62.0, G.settings.fov, k)}


## A boss shows itself: two breaths in which nobody can be hurt.
func enter(m: Mob) -> void:
	G.banner.emit(m.title, m.data.line, Color("ff9a8a"))
	Snd.play("boss_phase2_toll", m.global_position, 2.0, 0.85)
	var h: Hero = G.hero
	if h.global_position.distance_to(m.global_position) > 34.0 or not h.alive or not scene.is_empty():
		return
	m.pause = 2.6
	scene = {"on": m, "t": 0.0, "len": 2.3, "from": atan2(h.global_position.x - m.global_position.x, h.global_position.z - m.global_position.z)}
	h.steer = false
	h.untouchable = 3.0
	m.face(m.flat_to(h.global_position), true)
	m.rig.play({"warden": "bell_toll", "priest": "red_slam"}.get(m.id, "attack"), 0.8, 0.1, 0.0)


## The others on the island. They are played by the game, and their plates say so.
func _company() -> void:
	for b: Actor in people.duplicate():
		if b is Bot:
			people.erase(b)
			b.queue_free()
	party.clear()
	if not G.settings.others:
		return
	var names := Data.NAMES.duplicate()
	names.shuffle()
	var lv: int = G.hero.level
	var spots := [["town", Vector3(-6, 0, 38), "duelist"], ["town", Vector3(10, 0, 30), "caller"], ["town", Vector3(-20, 0, 24), "guardian"], ["meadow_a", Vector3(-17, 0, 112), "guardian"], ["pools_b", Vector3(-84, 0, 16), "caller"], ["maple_a", Vector3(74, 0, 20), "duelist"], ["maple_c", Vector3(116, 0, 14), "guardian"]]
	for s: Array in spots:
		var b := Bot.new()
		add_child(b)
		var at := on_ground(s[1], 200.0)
		b.place = s[0]
		b.enlist(names.pop_back(), s[2], maxi(lv, 2) + randi_range(0, 2), clampi(lv / 3, 0, 4), at)
		people.append(b)
	if quest >= 2:
		_party_up(false)


func _party_up(tell := true) -> void:
	if not party.is_empty() or not G.settings.others:
		return
	var kinds := {"duelist": ["guardian", "caller"], "guardian": ["duelist", "caller"], "caller": ["guardian", "duelist"]}
	for what: String in kinds[G.hero.calling]:
		var b := Bot.new()
		add_child(b)
		var at := on_ground(G.hero.global_position + Vector3(randf_range(-4, 4), 0, 3), G.hero.global_position.y)
		var name_ := "Hana" if what == "caller" else ("Goro" if what == "guardian" else "Kei")
		b.enlist(name_, what, G.hero.level, clampi(G.hero.level / 3, 0, 4), at)
		b._side = -1.0 if what == kinds[G.hero.calling][0] else 1.0
		people.append(b)
		party.append(b)
		G.fx.beam(at, 1.0, 8.0, Data.CALLINGS[what].colour, 1.0)
		if tell:
			after(0.6 + randf(), func() -> void: say(b, "join"))
	if tell:
		G.note.emit("%s and %s joined your party (AI companions)" % [party[0].title, party[1].title], Color("9fe8ff"))


## The highest floor under this spot that is not far above `y`.
func on_ground(p: Vector3, y: float) -> Vector3:
	if y > 150.0:
		return Vector3(p.x, G.world.ground(p.x, p.z), p.z)
	return Vector3(p.x, G.world.floor_at(p.x, y + 1.0, p.z, 1.0).x, p.z)


func after(seconds: float, what: Callable) -> void:
	later.append([clock + seconds, what])


## Time slows for a breath.
func bend(to: float, seconds: float) -> void:
	_slow_to = to
	_slow = seconds


# ---------------------------------------------------------------- the beat
func _process(delta: float) -> void:
	if G.world == null:
		return
	var real := minf(delta / maxf(Engine.time_scale, 0.05), 0.1)
	if _slow > 0.0:
		_slow -= real
		Engine.time_scale = _slow_to if _slow > 0.0 else 1.0
	delta = minf(delta, 0.05)
	clock += delta
	_frame += 1
	var i := 0
	while i < later.size():
		if clock >= later[i][0]:
			var l: Array = later[i]
			later.remove_at(i)
			if (l[1] as Callable).is_valid():  # whoever asked for it may be gone
				(l[1] as Callable).call()
		else:
			i += 1
	var t0 := Time.get_ticks_usec()
	if running:
		_beat(delta, real)
	else:
		for n: Npc in npcs:
			n.step(delta)
	cost += Time.get_ticks_usec() - t0
	if not scene.is_empty():
		_run_scene(delta)
	G.cam.frame(delta)
	var eye := G.cam.eye.global_position
	G.world.follow(eye, G.hero.global_position if G.hero else eye)
	G.fx.follow(eye, G.world.storm)


## Whoever stands right in front of the eye thins out.
func _clear(a: Actor, thick: float) -> void:
	var d := a.middle().distance_to(G.cam.eye.global_position) - thick
	var v := clampf(1.0 - (d - 0.9) / 1.3, 0.0, 0.85)
	if v > 0.0 or a.has_meta("veiled"):
		a.rig.every("veil", v)
		if v > 0.0:
			a.set_meta("veiled", true)
		else:
			a.remove_meta("veiled")


func _beat(delta: float, real: float) -> void:
	var h: Hero = G.hero
	var at := h.global_position
	h.step(delta)
	for p: Actor in people:
		if p is Bot:
			var far := p.global_position.distance_to(at)
			p.visible = far < 150.0
			if far < 60.0 or party.has(p) or storm_on:
				p.rig.skip = 1 if far < 10.0 else (2 if far < 28.0 else 3)
				p.step(delta)
				if far < 14.0:
					_clear(p, 0.4)
			elif (_frame + p.get_index()) % 5 == 0 and far < 150.0:
				p.step(minf(delta * 5.0, 0.12))
	for k in range(mobs.size() - 1, -1, -1):
		var m: Mob = mobs[k]
		if m.gone:
			mobs.remove_at(k)
			m.queue_free()
			continue
		var far := m.global_position.distance_to(at)
		m.visible = far < 130.0 or m.big()
		if far > 16.0 and far < 45.0 and m.state == "rest" and m.alive and not m.big():
			if (_frame + k) % 3 == 0:  # nobody looks closely at one that only stands there
				m.rig.skip = 1
				m.step(minf(delta * 3.0, 0.12))
		elif far < 45.0 or m.big():
			m.rig.skip = 1 if far < 8.0 or m.big() else (2 if far < 24.0 else 3)
			m.step(delta)
			if far < 20.0:
				_clear(m, m.radius)
		elif (_frame + k) % 4 == 0 and far < 130.0:
			m.step(minf(delta * 4.0, 0.12))
	for n: Npc in npcs:
		var far := n.global_position.distance_to(at)
		n.visible = far < 110.0
		if far < 40.0:
			n.step(delta)
	for k in range(bolts.size() - 1, -1, -1):
		if not bolts[k].fly(delta):
			bolts.remove_at(k)
	_run_zones(delta)
	_run_ripples(delta)
	_run_drops(delta)
	if _frame % 6 == 0:
		_run_camps(delta * 6.0)
		_look_round()
	_run_storm(delta)
	_watch += real
	if _watch > 5.0:
		_watch = 0.0
		G.watch(Engine.get_frames_per_second())
	_saved += delta
	if _saved > 20.0:
		_saved = 0.0
		if h.alive:
			keep()
	_talk -= delta
	if _talk <= 0.0:
		_talk = randf_range(16.0, 34.0)
		var others := people.filter(func(p: Actor) -> bool: return p is Bot and p.alive)
		if not others.is_empty() and not storm_on:
			say(others.pick_random(), "idle")


# ---------------------------------------------------------------- who may hurt whom
func foes_of(a: Actor) -> Array:
	return people if a.team == 1 else mobs


func may_strike(m: Mob, foe: Actor) -> bool:
	var c := 0
	for o: Mob in mobs:
		if o != m and o.alive and o.state == "wind" and o.foe == foe:
			c += 1
	return c < 2


## A blow announced on the ground. It lands on whoever is still inside when the warning has filled.
func zone(kind: int, at: Vector3, r: float, hit: Dictionary, angle := 1.0, yaw := 0.0, half_long := 0.0) -> void:
	_zone_id += 1
	var z := hit.duplicate()
	z["id"] = _zone_id
	z["kind"] = kind
	z["at"] = at
	z["r"] = r
	z["a"] = angle
	z["yaw"] = yaw
	z["long"] = half_long
	z["left"] = hit.wind
	z["mark"] = G.fx.mark(kind, at, r, Color("ff3a2c"), hit.wind + 0.05, angle, yaw, G.fx._stand(at), half_long)
	zones.append(z)


func call_off(by: Actor) -> void:
	for k in range(zones.size() - 1, -1, -1):
		if zones[k].by == by:
			G.fx.drop(zones[k].mark)
			zones.remove_at(k)


func inside(z: Dictionary, p: Vector3, more := 0.0) -> bool:
	var d: Vector3 = p - z.at
	if absf(d.y) > 4.0:
		return false
	d.y = 0.0
	match int(z.kind):
		Fx.ROUND: return d.length() < z.r + more
		Fx.FAN:
			if d.length() > z.r + more:
				return false
			return absf(angle_difference(z.yaw, atan2(-d.x, -d.z))) < z.a * 0.5 + more * 0.15 or d.length() < 1.0
		Fx.LANE:
			var l := d.rotated(Vector3.UP, -z.yaw)
			return absf(l.x) < z.r + more and absf(l.z) < z.long + more
	return false


func _run_zones(delta: float) -> void:
	for k in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[k]
		z.left -= delta
		if z.left > 0.0:
			continue
		zones.remove_at(k)
		if not is_instance_valid(z.by) or not z.by.alive:
			continue
		var by: Actor = z.by
		if z.get("beam", false):
			G.fx.beam(z.at, z.r * 0.5, 22.0, Color("ff6a4a"), 0.4)
		if z.kind == Fx.ROUND:
			G.fx.wave(z.at, z.r * 1.15, Color("ff7a52"), 0.35)
			G.fx.burst(z.at + Vector3(0, 0.3, 0), Color("ff9a62"), 9 if z.r < 4.0 else 24, 9.0 + z.r, 0.18, 0.4, 1.0)
			G.fx.dust(z.at, 6 if z.r < 4.0 else 12, z.r * 0.6)
		if z.get("crack", false):
			G.fx.crack(z.at, z.r, Color("ff7a42"), 1.8)
		if z.at.distance_to(G.hero.global_position) < 24.0:
			G.fx.quake(clampf(z.r * 0.05, 0.08, 0.6))
		if z.r > 5.0 or z.get("beam", false):
			Snd.play("skill_shieldquake", z.at, -3.0, 0.8)
		for p: Actor in people:
			if p.alive and inside(z, p.global_position):
				var b := by.roll(z.dmg * (0.5 if p is Bot else 1.0))
				var d := p.global_position - by.global_position
				d.y = 0.0
				b.push = d.normalized() * z.push
				b.lift = z.lift
				p.hurt(by, b)


## The nearest danger to someone standing here: which, how long is left, and the way out.
func danger(p: Vector3, more: float) -> Dictionary:
	for z: Dictionary in zones:
		if inside(z, p, more):
			var out: Vector3 = p - z.at
			out.y = 0.0
			if z.kind == Fx.LANE:
				var side := Vector3.RIGHT.rotated(Vector3.UP, z.yaw)
				out = side * signf(out.dot(side) + 0.001)
			elif z.kind == Fx.FAN:
				out = out.rotated(Vector3.UP, 0.8)
			if out.length() < 0.1:
				out = Vector3(randfn(0, 1), 0, randfn(0, 1))
			return {"id": z.id, "left": z.left, "out": out.normalized()}
	return {}


## A ring that rolls out along the ground: jump it, dash it, or be hit.
func ripple(by: Actor, at: Vector3, r: float, strength: float) -> void:
	var speed := 12.5
	G.fx.mark(Fx.RIPPLE, at, r, Color("ff5a3c"), r / speed, 0.0, 0.0, G.fx._stand(at))
	ripples.append({"by": by, "at": at, "r": 0.0, "far": r, "speed": speed, "dmg": strength, "hit": {}})
	Snd.play("boss_echo_wave", at, 0.0)
	G.fx.quake(0.3)


func ripple_near(p: Vector3) -> bool:
	for w: Dictionary in ripples:
		var d := Vector2(p.x - w.at.x, p.z - w.at.z).length()
		if d > w.r and d - w.r < 3.4:
			return true
	return false


func _run_ripples(delta: float) -> void:
	for k in range(ripples.size() - 1, -1, -1):
		var w: Dictionary = ripples[k]
		w.r += w.speed * delta
		if w.r > w.far or not is_instance_valid(w.by) or not w.by.alive:
			ripples.remove_at(k)
			continue
		for p: Fighter in people:
			if not p.alive or w.hit.has(p):
				continue
			var d := Vector2(p.global_position.x - w.at.x, p.global_position.z - w.at.z).length()
			if absf(d - w.r) < 0.65:
				w.hit[p] = true
				var up: float = p.global_position.y - G.world.floor_at(p.global_position.x, p.global_position.y, p.global_position.z).x
				if up < 0.7 and absf(p.global_position.y - w.at.y) < 5.0:
					var b: Dictionary = w.by.roll(w.dmg * (0.5 if p is Bot else 1.0))
					b.push = (p.global_position - w.at).normalized() * 6.0
					b.lift = 7.0
					p.hurt(w.by, b)


# ---------------------------------------------------------------- monsters come and go
func add_mob(what: String, at: Vector3, lvl: int, camp := "") -> Mob:
	var m := Mob.new()
	add_child(m)
	m.spawn(what, at, lvl, camp)
	mobs.append(m)
	return m


func _camp_level(id: String) -> int:
	var c: Array = Data.CAMPS[id]
	return clampi(G.hero.level, c[2], c[3]) + tier * 3


func _run_camps(delta: float) -> void:
	var at: Vector3 = G.hero.global_position
	for id: String in camps:
		var c: Dictionary = camps[id]
		var far: float = c.at.distance_to(at)
		c.live = c.live.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.alive)
		if c.out and c.live.is_empty():
			c.out = false
			c.back = clock + (16.0 if Data.CAMPS[id][1] > 1 else 90.0)
		if quest < Data.FROM.get(id, 0):  # the story brings the great ones out
			continue
		if not c.out and clock > c.back and far < 105.0 and (far > 14.0 or Data.CAMPS[id][1] == 1):
			c.out = true
			var kinds: Array = Data.CAMPS[id][0]
			var many: int = Data.CAMPS[id][1]
			for i in many:
				var a := TAU * i / many + randf_range(-0.4, 0.4)
				var r: float = c.r * randf_range(0.35, 0.85) if many > 1 else 0.0
				c.live.append(add_mob(kinds[i % kinds.size()], on_ground(c.at + Vector3(cos(a) * r, 0, sin(a) * r), 200.0), _camp_level(id), id))
		elif c.out and far > 135.0:
			for m: Mob in c.live:
				m.gone = true
			c.live.clear()
			c.out = false
			c.back = 0.0


func fell(m: Mob) -> void:
	var h: Hero = G.hero
	var mine: bool = m.struck_by.has(h)
	for b: Bot in party:
		mine = mine or m.struck_by.has(b)
	if m == warden:
		mine = mine or h.global_position.distance_to(m.global_position) < 60.0
	if not mine:
		return
	kills += 1
	var worth_xp := 20.0 + 13.0 * m.level
	var worth_gold := 3 + m.level * 2
	var times: float = {"small": 1.0, "large": 1.8, "boss": 13.0, "world": 34.0}[m.data.size]
	h.gain(worth_xp * times)
	h.gold += int(worth_gold * times * randf_range(0.8, 1.2))
	for i in mini(3 + int(times), 14):
		_drop({"kind": "xp"}, m.middle(), 5.0)
	var lucky := randf()
	match m.data.size:
		"small":
			if lucky < 0.16:
				_loot(m, 0)
			elif lucky < 0.34:
				_drop({"kind": "heart"}, m.middle(), 4.0)
		"large":
			if lucky < 0.42:
				_loot(m, 1)
			else:
				_drop({"kind": "heart"}, m.middle(), 4.0)
		"boss":
			for i in 3:
				_loot(m, 2)
			bend(0.25, 1.1)
			G.banner.emit(m.title + " has fallen", "", Color("ffd75e"))
		"world":
			for i in 5:
				_loot(m, 3)
			_storm_broken()
	_count("kill", m.id)
	if m.big():
		for b: Bot in party:
			after(randf_range(0.6, 2.4), func() -> void: say(b, "win"))
	elif randf() < 0.06 and not party.is_empty():
		say(party.pick_random(), "kill")


# ---------------------------------------------------------------- loot
func _roll_rarity(luck: int) -> int:
	var r := randf()
	match luck:
		0: return 0 if r < 0.42 else (1 if r < 0.80 else (2 if r < 0.96 else 3))
		1: return 1 if r < 0.60 else (2 if r < 0.90 else (3 if r < 0.985 else 4))
		2: return 2 if r < 0.55 else (3 if r < 0.90 else 4)
	return 3 if r < 0.62 else 4


func _loot(m: Mob, luck: int) -> void:
	var it := Data.make_item(G.hero.calling, Data.SLOTS.pick_random(), item_level(m.level), _roll_rarity(luck))
	_drop({"kind": "item", "item": it}, m.middle(), 6.0 if not m.big() else 9.0)


static func item_level(lvl: int) -> int:
	return clampi(1 + int((lvl - 1) * 4.4) + randi_range(0, 3), 1, 90)


func _drop(what: Dictionary, at: Vector3, speed: float) -> void:
	var a := randf() * TAU
	what["p"] = at
	what["v"] = Vector3(cos(a) * speed * randf_range(0.4, 1.0), randf_range(6.0, 10.0), sin(a) * speed * randf_range(0.4, 1.0))
	what["t"] = 0.0
	what["down"] = false
	var col := Color("ffe08a")
	var size := 0.16
	if what.kind == "heart":
		col = Color("8ff0c4")
		size = 0.26
	elif what.kind == "item":
		col = Data.RARITY_COLOUR[what.item.rarity]
		size = 0.34
	what["orb"] = G.fx.orb(at, size, col)
	what["col"] = col
	drops.append(what)


func _run_drops(delta: float) -> void:
	var h: Hero = G.hero
	for k in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[k]
		d.t += delta
		var to: Vector3 = h.middle() - d.p
		var far := to.length()
		var pulls: bool = d.t > (0.45 if d.kind == "xp" else 0.9) and h.alive and (d.kind == "xp" or far < 5.5 or d.t > 9.0)
		if pulls:
			d.v = d.v.lerp(to.normalized() * (18.0 + d.t * 8.0), 1.0 - exp(-9.0 * delta))
			d.p += d.v * delta
		elif not d.down:
			d.v.y -= 24.0 * delta
			d.p += d.v * delta
			var g: float = G.world.floor_at(d.p.x, d.p.y, d.p.z, 1.0).x + 0.4
			if d.p.y < g:
				d.p.y = g
				d.down = true
				if g < -5.0:
					d.t = 10.0
				if d.kind == "item":
					var strong: int = d.item.rarity
					d["beam"] = G.fx.beam(d.p - Vector3(0, 0.4, 0), 0.28 + 0.12 * strong, 3.0 + 3.2 * strong, d.col, 0.0, 0.8 + 0.2 * strong)
					if strong >= 3:
						G.fx.wave(d.p, 4.0, d.col)
						Snd.play("lantern_catch", d.p, 2.0, 0.9)
		d.orb.global_position = d.p + (Vector3(0, 0.12 * sin(d.t * 4.0), 0) if d.down else Vector3.ZERO)
		if d.kind == "xp" and pulls:
			G.fx.spark(d.p, Vector3.ZERO, 0.22, 0.10, d.col, Fx.STAR)
		if far < 1.1 and d.t > 0.5:
			G.fx.drop(d.orb)
			if d.has("beam"):
				G.fx.drop(d.beam)
			drops.remove_at(k)
			_take(d)


func _take(d: Dictionary) -> void:
	var h: Hero = G.hero
	match d.kind:
		"xp": Snd.play("small_bell_0%d" % randi_range(1, 3), h.global_position, -20.0, 1.7)
		"heart":
			h.heal(h.max_hp * 0.10)
			G.fx.petals(h.middle(), Color("8ff0c4"), 6, 3.0)
			Snd.play("small_bell_01", h.global_position, -12.0, 1.3)
		"item": gives(d.item)


func gives(it: Dictionary) -> void:
	var h: Hero = G.hero
	h.bag.append(it)
	while h.bag.size() > 48:  # a full bag sells its weakest piece
		var low: Dictionary = h.bag[0]
		for o: Dictionary in h.bag:
			if o.power < low.power:
				low = o
		h.bag.erase(low)
		h.gold += sells(low)
	G.hud.found(it)
	Snd.play("small_bell_02", h.global_position, -6.0, 1.0 + it.rarity * 0.12)


static func sells(it: Dictionary) -> int:
	return int(4 + it.ilvl * 2 * (1.0 + it.rarity))


func level_up() -> void:
	var h: Hero = G.hero
	var knew: Dictionary = h.known.duplicate()
	_know()
	var fresh := ""
	for k: String in ["q", "e", "r"]:
		if h.known[k] and not knew[k]:
			fresh = "%s unlocked: press %s" % [Data.CALLINGS[h.calling][k][0], k.to_upper()]
	G.banner.emit("Level %d" % h.level, fresh, Color("ffe08a"))
	G.fx.beam(h.global_position, 1.8, 16.0, Color("ffe08a"), 1.5)
	G.fx.beam(h.global_position, 3.0, 9.0, Color("ffd0e4"), 1.2)
	G.fx.wave(h.global_position, 9.0, Color("ffe08a"), 0.7)
	G.fx.mark(Fx.SIGN, h.global_position, 4.0, Color("ffe08a"), 1.8, 0.0, 0.0, G.fx._stand(h.global_position))
	G.fx.petals(h.middle(), Color("ffe08a"), 40, 9.0, 0.5, 1.6)
	Snd.play("boss_phase2_toll", h.global_position, -4.0, 1.6)
	G.fx.quake(0.3)
	for b: Actor in people:
		if b is Bot:
			b.grow(maxi(b.level, h.level) if party.has(b) else maxi(b.level, h.level - 1))
	if not party.is_empty():
		after(0.8, func() -> void: say(party.pick_random(), "level"))


# ---------------------------------------------------------------- the story
func q() -> Dictionary:
	return Data.QUESTS[quest]


func quest_says() -> void:
	G.hud.quest_changed()
	G.hud.speak(q().say, q().text)


func _count(kind: String, what: String) -> void:
	var now := q()
	if now.kind != kind or (not now.of.is_empty() and not now.of.has(what)):
		return
	done += 1
	G.hud.quest_changed()
	if done >= now.n:
		_finish()


func _finish() -> void:
	var was := q()
	var h: Hero = G.hero
	done = 0
	h.gold += 40 + quest * 30
	if was.slot != "":
		var it := Data.make_item(h.calling, was.slot, item_level(h.level) + 2, clampi(1 + quest / 2, 1, 4))
		after(0.8, func() -> void: gives(it))
	if not was.get("again", false):
		h.gain(Data.need(h.level) * 0.72)
	quest = mini(quest + 1, Data.QUESTS.size() - 1)
	G.banner.emit(was.title, "Complete", Color("a8ffd0"))
	Snd.play("lantern_catch", h.global_position, 0.0)
	if camps.has(q().where) and not camps[q().where].out:
		camps[q().where].back = clock + 3.0  # whoever the story points to is there
	if quest == 2:
		after(1.6, func() -> void: _party_up())
	after(3.0, quest_says)
	keep()


## Where the story points now.
func goal() -> Vector3:
	var where: String = q().where
	match where:
		"meadow", "pools", "maple":
			var best := Vector3.INF
			var bd := INF
			for id: String in camps:
				if id.begins_with(where) and id != "pools_king" and (camps[id].out or clock > camps[id].back):
					var d: float = camps[id].at.distance_to(G.hero.global_position)
					if d < bd:
						bd = d
						best = camps[id].at
			return best
		"ren": return npcs[1].global_position
		"lantern":
			var l := nearest_lantern(400.0, false)
			return l if l != Vector3.INF else Vector3.INF
		"summit": return Vector3(0, 46, -84)
		"warden": return Vector3(0, 46, -108)
	return camps[where].at if camps.has(where) else Vector3.INF


func _look_round() -> void:
	var h: Hero = G.hero
	var p := h.global_position
	# the place he is in
	var here := "The Town"
	if p.y < 3.0 and G.world.over_void(p.x, p.z):
		here = _place
	elif p.y > 40.0 and p.z < -78.0:
		here = "Bellstorm Summit"
	elif p.z > 72.0:
		here = "Petal Meadow"
	elif p.x < -58.0:
		here = "The Hot Springs"
	elif p.x > 58.0:
		here = "Maple Hollow"
	elif p.z < -14.0:
		here = "Stair of Nine Gates"
	if here != _place:
		_place = here
		if clock > 6.0 and not _found.has(here) and scene.is_empty():
			G.banner.emit(here, "", Color.WHITE)
		_found[here] = true
	for s: String in SHRINES:
		if Vector2(p.x - SHRINES[s].x, p.z - SHRINES[s].z).length() < 7.0 and shrine != s:
			shrine = s
			G.note.emit("%s shrine touched. You rise here if you fall." % s, Color("9fe8ff"))
	if q().kind == "reach" and p.distance_to(goal()) < 11.0:
		_count("reach", "")
	# what F does
	near_use = {}
	for n: Npc in npcs:
		if n.global_position.distance_to(p) < 4.0:
			near_use = {"kind": "talk", "who": n, "line": "Talk to " + n.title, "at": n.global_position + Vector3(0, 2.1, 0)}
	if near_use.is_empty():
		var l := nearest_lantern(52.0, true)
		if l != Vector3.INF:
			near_use = {"kind": "lantern", "at": l, "line": "Catch the lantern"}
	for c: Dictionary in chests:
		if not c.open and c.at.distance_to(p) < 2.6:
			_open(c)
	var g := goal()
	if g != Vector3.INF and g.distance_to(p) > 24.0:
		if _beacon_at.distance_to(g) > 1.0:
			if _beacon:
				G.fx.drop(_beacon)
			_beacon_at = g
			_beacon = G.fx.beam(g, 1.3, 70.0, Color("ffe08a"), 0.0, 0.8)
	elif _beacon:
		G.fx.drop(_beacon)
		_beacon = null
		_beacon_at = Vector3.INF


func use() -> void:
	if near_use.is_empty():
		return
	match near_use.kind:
		"talk":
			var n: Npc = near_use.who
			n.rig.play("talk", 1.0, 0.2, 0.0)
			after(3.0, func() -> void: n.rig.play("idle", 1.0, 0.3))
			if q().kind == "talk" and q().of.has(n.id):
				_count("talk", n.id)
			elif q().say.to_lower() == n.id:
				G.hud.speak(n.title, q().text)
			else:
				G.hud.speak(n.title, TALK[n.id].pick_random())
		"lantern":
			var h: Hero = G.hero
			if h.zip.is_empty() and h.alive:
				h.ride(near_use.at - Vector3(0, 1.4, 0))
				Snd.play("lantern_catch", h.global_position)
				_count("zip", "")
				near_use = {}


# ---------------------------------------------------------------- lanterns, chests
func _hang_lanterns() -> void:
	for a: Array in G.world.isles:
		lanterns.append(Vector3(a[0], a[2] + 7.0, a[1]))
	for p: Vector3 in [Vector3(0, 17, 72), Vector3(-32, 20, 44), Vector3(36, 21, 40), Vector3(-22, 26, -8), Vector3(22, 26, -8), Vector3(-50, 21, 12), Vector3(50, 22, 10), Vector3(-15, 40, -48), Vector3(15, 44, -56), Vector3(-14, 56, -84), Vector3(14, 56, -84),
			Vector3(-80, 26, -20), Vector3(-112, 26, 16), Vector3(88, 26, 6), Vector3(118, 26, -14), Vector3(-26, 16, 92), Vector3(28, 18, 86), Vector3(-90, 34, 40), Vector3(-48, 30, 88), Vector3(84, 30, 44), Vector3(70, 30, 74)]:
		lanterns.append(p)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [[0.30, 1.05, "5a2a24"], [0.34, 0.95, "ffb25a"], [0.80, 0.62, "ffc872"], [0.95, 0.12, "ffdc92"], [0.86, -0.42, "ffc872"], [0.40, -0.86, "ffa94e"], [0.30, -0.95, "5a2a24"], [0.10, -1.35, "d8423a"]]
	for j in prof.size() - 1:
		for k in 10:
			var a := TAU * k / 10.0
			var b := TAU * (k + 1) / 10.0
			var v := [Vector3(cos(a) * prof[j][0], prof[j][1], sin(a) * prof[j][0]), Vector3(cos(b) * prof[j][0], prof[j][1], sin(b) * prof[j][0]), Vector3(cos(a) * prof[j + 1][0], prof[j + 1][1], sin(a) * prof[j + 1][0]), Vector3(cos(b) * prof[j + 1][0], prof[j + 1][1], sin(b) * prof[j + 1][0])]
			for i: int in [0, 1, 2, 1, 3, 2]:
				st.set_color(Color(prof[j + 1][2]) * (1.0 if k % 2 == 0 else 0.93))
				st.set_normal(Vector3(v[i].x, 0.3, v[i].z).normalized())
				st.add_vertex(v[i])
	_lantern_mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/paper.gdshader")
	_lantern_mesh.surface_set_material(0, m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _lantern_mesh
	mm.instance_count = lanterns.size()
	for i in lanterns.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 1.25), lanterns[i]))
		mm.set_instance_color(i, Color(1.25, 1.2, 1.1))
		G.fx.orb(lanterns[i], 3.0, Color(1.0, 0.72, 0.36, 0.35))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## The lantern nearest the middle of the view (or simply the nearest).
func nearest_lantern(within: float, looked_at: bool) -> Vector3:
	var h: Hero = G.hero
	var best := Vector3.INF
	var most := -INF
	var e := G.cam.eye
	var look := -e.global_basis.z
	for l: Vector3 in lanterns:
		var d := l - h.middle()
		var far := d.length()
		if far > within or far < 5.0:
			continue
		var s := -far
		if looked_at:
			var c := look.dot((l - e.global_position).normalized())
			if c < 0.90:
				continue
			s = c * 60.0 - far * 0.14
		if s > most:
			most = s
			best = l
	return best


func _place_chests() -> void:
	var spots := []
	for i in G.world.isles.size():
		var a: Array = G.world.isles[i]
		spots.append(["isle%d" % i, Vector3(a[0] + 1.5, a[2], a[1] - 1.2)])
	spots.append(["bell", on_ground(Vector3(9, 0, -134), 200.0)])
	spots.append(["falls", on_ground(Vector3(-120, 0, 18), 200.0)])
	spots.append(["edge", on_ground(Vector3(128, 0, -10), 200.0)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 0.30, 0), Vector3(0.55, 0.30, 0.38), Color("a8432f"))
	_box(st, Vector3(0, 0.68, 0), Vector3(0.58, 0.10, 0.41), Color("c9552f"))
	for x: float in [-0.42, 0.0, 0.42]:
		_box(st, Vector3(x, 0.42, 0), Vector3(0.06, 0.38, 0.43), Color("ffcf5e"))
	_box(st, Vector3(0, 0.55, 0.42), Vector3(0.11, 0.12, 0.05), Color("fff0b0"))
	var mesh := st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/paper.gdshader")
	mesh.surface_set_material(0, m)
	for s: Array in spots:
		var open := opened.has(s[0])
		if open:
			continue
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = s[1]
		node.rotation.y = randf() * TAU
		node.scale = Vector3.ONE * 1.25
		node.visibility_range_end = 120.0
		add_child(node)
		chests.append({"id": s[0], "at": s[1], "node": node, "open": false, "light": G.fx.beam(s[1], 0.5, 6.0, Color("ffe08a"), 0.0, 0.9)})


static func _box(st: SurfaceTool, c: Vector3, half: Vector3, col: Color) -> void:
	for f: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.BACK, Vector3.LEFT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var w: Vector3 = f[2]
		var q4 := [n + u + w, n + u - w, n - u + w, n - u - w]
		for i: int in [0, 1, 2, 1, 3, 2]:
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(c + q4[i] * half)


func _open(c: Dictionary) -> void:
	c.open = true
	opened[c.id] = true
	G.fx.drop(c.light)
	c.node.visible = false
	G.fx.burst(c.at + Vector3(0, 0.6, 0), Color("ffe08a"), 36, 12.0, 0.2, 0.6, 1.4)
	G.fx.petals(c.at + Vector3(0, 0.6, 0), Color("ffe08a"), 26, 8.0)
	G.fx.wave(c.at, 5.0, Color("ffe08a"))
	Snd.play("lantern_catch", c.at, 2.0, 0.9)
	G.hero.gold += 60 + 15 * G.hero.level
	G.note.emit("Treasure chest: %d of 15 found" % opened.size(), Color("ffe08a"))
	var it := Data.make_item(G.hero.calling, Data.SLOTS.pick_random(), item_level(G.hero.level) + 1, _roll_rarity(2))
	_drop({"kind": "item", "item": it}, c.at + Vector3(0, 0.8, 0), 2.0)
	keep()


# ---------------------------------------------------------------- the storm on the summit
func _run_storm(delta: float) -> void:
	if quest < 8:
		return
	if not storm_on:
		storm_in -= delta
		if q().where == "warden" and quest == 8 and G.hero.global_position.distance_to(Vector3(0, 46, -108)) < 34.0:
			storm_in = minf(storm_in, 6.0)
		if storm_in < 60.0 and storm_in + delta >= 60.0:
			G.banner.emit("The bell is humming", "The Warden wakes on the summit in one minute", Color("ff9a8a"))
		G.world.storm = move_toward(G.world.storm, 1.0 if storm_in < 6.0 else 0.0, delta * 0.2)
		if storm_in <= 0.0:
			_storm_begin()
		return
	G.world.storm = move_toward(G.world.storm, 1.0, delta * 0.25)
	if warden and is_instance_valid(warden) and warden.alive:
		var part := warden.hp / warden.max_hp
		warden.rage = 1.0 if part > 0.45 else 1.22
		if randf() < delta * 0.5:
			var a := randf() * TAU
			var p := Vector3(cos(a), 0, sin(a)) * randf_range(30, 70) + Vector3(0, 30, -108)
			G.fx.beam(p, 0.8, 60.0, Color("ffb0c8"), 0.25, 1.5)
		if G.hero.global_position.distance_to(warden.home) > 130.0 and warden.state == "rest":
			storm_in = -1.0


func _storm_begin() -> void:
	storm_on = true
	var at := Vector3(0, 46, -112)
	G.fx.beam(at, 7.0, 90.0, Color("ff7a9a"), 2.2, 1.2)
	G.fx.wave(at, 26.0, Color("ff9ab0"), 1.0)
	G.fx.quake(1.0)
	Snd.play("boss_phase2_toll", at, 6.0, 0.7)
	warden = add_mob("warden", at, 10 + tier * 3, "warden")
	warden.guard_max = warden.max_hp * 0.30
	warden.guard = warden.guard_max
	enter(warden)
	for b: Actor in people:
		if b is Bot and not party.has(b):
			b.set_meta("was", [b.place, b.post])
			b.place = "summit"
			var a := randf() * TAU
			b.post = on_ground(at + Vector3(cos(a) * 14.0, 0, sin(a) * 14.0), 80.0)
			b.global_position = b.post + Vector3(0, 14, 0)
			b.grounded = false
			b.grow(maxi(b.level, G.hero.level))
			if randf() < 0.5:
				after(randf_range(1, 5), func() -> void: say(b, "boss"))
	if G.hero.global_position.distance_to(at) < 60.0:
		Snd.music("boss_warden_p1")


func _storm_broken() -> void:
	storm_on = false
	storm_in = TIDE
	tier += 1
	bend(0.2, 1.8)
	var at := warden.global_position
	G.fx.beam(at, 9.0, 120.0, Color("ffe08a"), 3.0, 1.4)
	G.fx.wave(at, 40.0, Color("ffe08a"), 1.4)
	G.fx.quake(1.2)
	after(0.6, func() -> void: G.banner.emit("The storm is broken", "Storm %d rises next: stronger foes, better loot" % tier, Color("ffe08a")))
	for i in 10:
		after(1.0 + i * 0.35, func() -> void:
			var a := randf() * TAU
			var p := at + Vector3(cos(a) * randf_range(6, 20), randf_range(14, 24), sin(a) * randf_range(6, 20))
			var c: Color = [Color("ff7fb4"), Color("ffc45a"), Color("7fe0ff"), Color("a8ffd0")].pick_random()
			G.fx.star(p, c, 6.0, 0.3)
			G.fx.burst(p, c, 44, 16.0, 0.26, 1.1, 0.1, 6.0)
			Snd.play("guard_break", p, 0.0, randf_range(1.2, 1.6)))
	after(9.0, func() -> void:
		Snd.music("dusk_coast")
		for b: Actor in people:
			if b is Bot and b.has_meta("was"):
				var w: Array = b.get_meta("was")
				b.remove_meta("was")
				b.place = w[0]
				b.post = w[1]
				b.ride(w[1] + Vector3(0, 1, 0), 3.0))
	for b: Actor in people:
		if b is Bot and randf() < 0.7:
			after(randf_range(0.8, 4.0), func() -> void: say(b, "win"))


# ---------------------------------------------------------------- falling and rising
func hero_fell() -> void:
	for b: Bot in party:
		after(0.7, func() -> void: say(b, "fall"))
	bend(0.35, 1.0)


func rise() -> void:
	var h: Hero = G.hero
	h.alive = true
	h.hp = h.max_hp
	h.fallen = 0.0
	h.untouchable = 2.0
	h.rig.current = ""
	h.fight_until = -9.0
	h.locked = null
	h.act = {}
	h.vel = Vector3.ZERO
	h.shove = Vector3.ZERO
	var where := "Summit Gate" if storm_on and h.global_position.y > 30.0 else shrine
	travel(where)


func travel(where: String) -> void:
	var h: Hero = G.hero
	if h.zip.size() > 0:
		return
	var p := on_ground(SHRINES[where], 200.0)
	G.fx.petals(h.middle(), Color("9fe8ff"), 30, 7.0)
	h.cancel()
	h.glide(false)
	h.global_position = p + Vector3(0, 0.05, 0)
	h.vel = Vector3.ZERO
	h.grounded = true
	h.face(Vector3(0, 0, -1), true)
	G.cam.behind(h)
	G.fx.beam(p, 1.6, 12.0, Color("9fe8ff"), 1.2)
	G.fx.wave(p, 6.0, Color("9fe8ff"))
	Snd.play("respawn", p)
	for b: Bot in party:
		b.global_position = p + Vector3(randf_range(-3, 3), 0.1, 2.5)
		if not b.alive:
			b.rise(1.0)


# ---------------------------------------------------------------- talk
func say(who: Variant, topic: String) -> void:
	if not is_instance_valid(who):
		return
	G.chat.emit(who.title, Data.CHAT[topic].pick_random(), Data.CALLINGS[who.calling].colour)


func keep() -> void:
	if not running or G.hero == null:
		return
	var h: Hero = G.hero
	G.write(G.SAVE, {"v": 1, "calling": h.calling, "level": h.level, "xp": h.xp, "gold": h.gold, "bag": h.bag, "worn": h.worn.values(), "quest": quest, "done": done, "tier": tier, "clothes": clothes, "hat": hat, "shrine": shrine, "opened": opened.keys()})
