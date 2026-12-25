extends Node
## Development only: the game played by a script, to check it, photograph it, film it and time it.
##   --shots=<folder> --only=a,b   pictures     --check   rules, no window     --bench   frame times

var m: Node3D
var out := ""
var plan := {"on": false}
var fails := 0
var passed := 0


func run(main: Node3D) -> void:
	m = main
	process_priority = -10
	out = G.args.get("shots", "user://")
	await get_tree().process_frame
	if G.args.has("shots"):
		for part: String in String(G.args.get("only", "title,duelist")).split(","):
			await call("_" + part)
	if G.args.has("check"):
		var what: String = G.args.check
		for part: String in (what if what != "" else "rules,lost,story").split(","):
			await call("_" + part)
		ok(Snd.missing().is_empty(), "every sound asked for has a file %s" % [Snd.missing()])
		print("CHECK %s: %d passed, %d failed" % [what, passed, fails])
	if G.args.has("film"):
		await _film()
	if G.args.has("bench"):
		await _bench()
	Engine.time_scale = 1.0
	get_tree().quit(1 if fails > 0 else 0)


func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, id], 0.9)


func wait(s: float) -> void:
	var till: float = G.game.clock + s
	while G.game.clock < till:
		await get_tree().process_frame


func start(calling: String, lvl := 1, quest := 0, tier := 0) -> Hero:
	var worn := []
	# the game itself starts afresh with a new scene; here the last hero and his company leave first
	for p: Actor in G.game.people:
		p.queue_free()
	G.game.people.clear()
	G.game.later.clear()
	G.hud.talk = {}
	G.hud.ban = {}
	G.hud.numbers.clear()
	if lvl > 1:
		for s: String in Data.SLOTS:
			worn.append(Data.make_item(calling, s, Game.item_level(lvl), clampi(1 + lvl / 4, 1, 4)))
	G.hud.pick = calling
	m.call("play", {"calling": calling, "level": lvl, "xp": 0, "gold": 120, "worn": worn, "bag": [], "quest": quest, "tier": tier, "shrine": "Meadow", "hat": 0} if lvl > 1 else {})
	G.hero.auto = {"want": Vector3.ZERO, "press": []}
	return G.hero


func put(p: Vector3, look := 0.0) -> void:
	G.hero.global_position = G.game.on_ground(p, 200.0)
	G.hero.yaw = look
	G.hero.vel = Vector3.ZERO
	G.hero.grounded = true
	G.cam.behind(G.hero)
	G.cam.yaw = look


## Plays the hero: walks to the nearest foe and uses what is ready.
func _process(_d: float) -> void:
	if not plan.on or G.hero == null or not G.hero.alive:
		return
	var h: Hero = G.hero
	var foe: Mob = null
	var near := 45.0
	for x: Mob in G.game.mobs:
		if x.alive:
			var d := x.global_position.distance_to(h.global_position) - x.radius
			if d < near:
				near = d
				foe = x
	h.auto.want = Vector3.ZERO
	if foe == null:
		return
	var to := h.flat_to(foe.global_position).normalized()
	h.auto.aim = to
	G.cam.yaw = lerp_angle(G.cam.yaw, atan2(-to.x, -to.z) + plan.get("side", 0.0), 0.04)
	var reach: float = 9.0 if h.calling == "caller" else 1.6
	var risk: Dictionary = G.game.danger(h.global_position, 0.5)
	if not risk.is_empty() and risk.left < 0.35 and plan.get("careful", true):
		h.auto.want = risk.out
		if risk.left < 0.16:
			h.auto.press = ["dash"]
		return
	if G.game.ripple_near(h.global_position) and h.grounded:
		h.auto.press = ["jump"]
	if near > reach:
		h.auto.want = to
	if near < reach + 3.0:
		var p: Array = ["strike"]
		if plan.get("skills", true) and Engine.get_process_frames() % 20 == 0:
			for k: String in ["r", "q", "e"]:
				if h.known[k] and (h.spirit >= 100.0 if k == "r" else h.cool[k] <= 0.0):
					p = [k]
					break
			if p[0] == "strike" and h.calling != "guardian" and h.charges.special > 0:
				p = ["special"]
		h.auto.press = p


func _title() -> void:
	m.call("_title")
	await wait(1.2)
	await snap("title")


func _start() -> void:
	start("duelist")
	await wait(1.6)
	await snap("start1")
	G.hero.auto.want = Vector3(0, 0, -1)
	await wait(1.6)
	await snap("start2")


func _duelist() -> void:
	await _class_show("duelist", Vector3(-17, 0, 114))


func _guardian() -> void:
	await _class_show("guardian", Vector3(20, 0, 110))


func _caller() -> void:
	await _class_show("caller", Vector3(20, 0, 112))


func _class_show(what: String, at: Vector3) -> void:
	var h := start(what, 6, 3)
	put(at)
	h.auto.aim = Vector3(0, 0, -1)
	await wait(0.6)
	crowd(["crab", "shade", "blade"], 9, at + Vector3(0, 0, -9))
	await wait(0.7)
	plan = {"on": true, "skills": false, "careful": false}
	await wait(1.0)
	await snap(what + "1")
	plan.on = false
	h.auto.want = Vector3.ZERO
	for s: Array in [["special", 0.22], ["q", 0.45], ["q", 0.5], ["e", 0.4], ["e", 0.45], ["r", 0.7], ["r", 0.6]]:
		pass
	var i := 2
	for k: String in ["special", "q", "e", "r"]:
		var foe := _nearest()
		if foe:
			h.auto.aim = h.flat_to(foe.global_position).normalized()
			G.cam.yaw = atan2(-h.auto.aim.x, -h.auto.aim.z)
		h.spirit = 100.0
		if what == "guardian" and k == "special":
			h.auto.guard = true
			await wait(0.4)
			await snap(what + str(i))
			h.auto.guard = false
			i += 1
			await wait(0.3)
			continue
		h.auto.press = [k]
		await wait({"special": 0.16, "q": 0.35, "e": 0.35, "r": 0.55}[k])
		await snap(what + str(i))
		i += 1
		await wait(0.55 if k != "r" else 0.9)
		await snap(what + str(i))
		i += 1
		await wait(0.9)


## A pack around a spot, at the hero's own level.
func crowd(kinds: Array, many: int, at: Vector3, wide := 5.0) -> void:
	for i in many:
		var a := TAU * i / many
		var k: Mob = G.game.add_mob(kinds[i % kinds.size()], G.game.on_ground(at + Vector3(cos(a), 0, sin(a)) * wide * (0.5 + 0.5 * (i % 2)), 200.0), G.hero.level, "test")
		k.max_hp *= 3.0
		k.hp = k.max_hp


func _nearest() -> Mob:
	var best: Mob = null
	var d := 40.0
	for x: Mob in G.game.mobs:
		if x.alive and x.global_position.distance_to(G.hero.global_position) < d:
			d = x.global_position.distance_to(G.hero.global_position)
			best = x
	return best


func _windows() -> void:
	var h := start("duelist", 9, 5)
	for i in 23:
		h.bag.append(Data.make_item("duelist", Data.SLOTS.pick_random(), randi_range(20, 45), randi_range(0, 4)))
	put(Vector3(0, 0, 38), 0.0)
	await wait(1.0)
	for w: String in ["bag", "map", "skills", "menu"]:
		G.hud.show_window(w)
		G.hud.mouse = Vector2(800, 300)
		await wait(0.4)
		await snap("win_" + w)
	G.hud.show_window("")


func _move() -> void:
	var h := start("duelist", 9, 5)
	put(Vector3(0, 0, 60))
	h.auto.want = Vector3(0, 0, -1)
	await wait(1.6)
	await snap("move1")
	h.auto.press = ["jump"]
	await wait(0.3)
	h.auto.press = ["jump"]
	h.auto.glide = true
	await wait(0.9)
	await snap("move2")
	put(Vector3(24, 0, 83), PI)
	h.auto.want = Vector3(0, 0, -1)
	h.auto.press = ["jump"]
	await wait(0.6)
	h.auto.want = Vector3.ZERO
	await wait(2.2)
	await snap("move3")
	h.auto.glide = false
	put(Vector3(3, 0, 22), 0.6)
	await wait(1.0)
	await snap("town1")
	var l: Vector3 = G.game.nearest_lantern(80.0, false)
	h.ride(l - Vector3(0, 1.4, 0))
	await wait(0.6)
	await snap("move4")


func _boss() -> void:
	G.game.quest = 8
	var h := start("guardian", 11, 8)
	put(Vector3(0, 0, -94))
	G.game.storm_in = 2.0
	await wait(3.0)
	await snap("boss1")
	await wait(1.0)
	await snap("boss2")
	await wait(1.5)
	plan = {"on": true, "careful": true}
	for i in 6:
		await wait(2.6)
		await snap("boss%d" % (i + 3))
	plan.on = false


func _priest() -> void:
	start("caller", 9, 6)
	put(Vector3(108, 0, 8))
	await wait(1.6)
	await snap("priest0")
	plan = {"on": true, "careful": true}
	for i in 8:
		await wait(1.7)
		await snap("priest%d" % (i + 1))
	plan.on = false


# ---------------------------------------------------------------- rules
func ok(good: bool, what: String) -> void:
	if good:
		passed += 1
	else:
		fails += 1
		print("FAIL  ", what)


func clear_mobs() -> void:
	for x: Mob in G.game.mobs:
		x.gone = true
	for id: String in G.game.camps:
		G.game.camps[id].live.clear()
		G.game.camps[id].out = false
		G.game.camps[id].back = 1e9
	G.game.zones.clear()
	G.game.ripples.clear()


func _rules() -> void:
	# things to wear: every look exists
	for calling: String in Data.THINGS:
		for slot: String in Data.SLOTS:
			for tier in 5:
				var it := Data.make_item(calling, slot, tier * 10 + 5, tier)
				ok(it.power > 0 and it.tier == tier, "item %s %s %d" % [calling, slot, tier])
				for k: String in it.look:
					var id: String = it.look[k]
					ok(ResourceLoader.exists("res://gear/%s.glb" % id) or ResourceLoader.exists("res://gear/paint/%s.png" % id), "look %s of %s" % [id, it.name])
	# monsters: every clip exists and has a moment to land in
	for id: String in Data.MOBS:
		var x: Mob = G.game.add_mob(id, Vector3(0, 4, 100), 1)
		for a: Dictionary in x.data.attacks:
			ok(x.rig.has(a.clip) and x.rig.length(a.clip) >= a.at, "%s clip %s" % [id, a.clip])
		ok(x.rig.has("death"), id + " can die")
		x.gone = true
	# the island: camps, shrines, people, lanterns and chests are where feet can be
	for id: String in Data.CAMPS:
		var p: Vector3 = G.game.camps[id].at
		ok(p.y > -2.0, "camp %s on the ground (%.1f)" % [id, p.y])
	for s: String in Game.SHRINES:
		var p: Vector3 = G.game.on_ground(Game.SHRINES[s], 200.0)
		ok(p.y > -2.0 and G.world.push_out(p, 0.5).distance_to(p) < 0.05, "shrine %s is free" % s)
	for n: Npc in G.game.npcs:
		var p := n.global_position
		ok(p.y > -2.0 and G.world.push_out(p, 0.3).distance_to(p) < 0.3, "%s stands free (%.2f)" % [n.id, G.world.push_out(p, 0.3).distance_to(p)])
	for l: Vector3 in G.game.lanterns:
		var g: float = G.world.floor_at(l.x, l.y, l.z).x
		ok(l.y - g > 3.0, "lantern %s hangs free (%.1f over the floor)" % [l, l.y - g])
	for calling: String in Data.CALLINGS:
		await _calling(calling)
	await _ways()


func _calling(calling: String) -> void:
	var h := start(calling, 6, 3)
	G.game._company()
	await wait(0.2)
	for b: Actor in G.game.people.duplicate():
		if b != h:
			G.game.people.erase(b)
			b.queue_free()
	G.game.party.clear()
	clear_mobs()
	await wait(0.1)
	var spot := Vector3(0, 0, 100)
	for k: String in ["strike", "special", "q", "e", "r"]:
		put(spot)
		h.act = {}
		clear_mobs()
		await wait(0.1)
		crowd(["blade"], 5, spot + Vector3(0, 0, -4), 2.0)
		for x: Mob in G.game.mobs:
			if not x.gone:
				x.max_hp = 1e7
				x.hp = 1e7
				x.pause = 99.0
		h.auto = {"want": Vector3.ZERO, "aim": Vector3(0, 0, -1), "press": []}
		h.cool = {"dash": 0.0, "special": 0.0, "q": 0.0, "e": 0.0}
		h.charges = h.charges.duplicate()
		h.charges.special = 2
		h.spirit = 100.0
		h.hp = h.max_hp * 0.5
		await wait(0.1)
		if calling == "guardian" and k == "special":
			await _shield(h)
			continue
		var before := h.hp
		if k == "strike":
			for i in 40:
				h.auto.press = ["strike"]
				await wait(0.05)
		else:
			h.auto.press = [k]
			await wait(3.6 if k == "r" else 2.4)
		var hurt := 0.0
		var many := 0
		for x: Mob in G.game.mobs:
			if not x.gone and x.hp < x.max_hp:
				hurt += x.max_hp - x.hp
				many += 1
		print("  %s %s: %d struck, %.1f plain blows' worth" % [calling, k, many, hurt / h.attack])
		ok(many > 0 or (calling == "caller" and k == "e" and h.hp > before), "%s %s does something" % [calling, k])
	# dash slips a blow
	h.act = {}
	h.charges.dash = 3
	h.untouchable = 0.0
	var x: Mob = _nearest()
	if x:
		h.auto.press = ["dash"]
		await get_tree().process_frame
		await get_tree().process_frame
		var got := h.hurt(x, x.roll(1.0))
		ok(got == 0.0, "%s dash slips a blow" % calling)
	# struck, he loses health, defense counts
	await wait(1.0)
	h.untouchable = 0.0
	h.barrier = 0.0
	if x and is_instance_valid(x):
		var b := {"amount": 1000.0, "crit": false, "heavy": false, "push": Vector3.ZERO, "lift": 0.0}
		var got := h.hurt(x, b)
		ok(got > 0.0 and got < 1000.0, "%s defense softens a blow (%.0f of 1000)" % [calling, got])


func _shield(h: Hero) -> void:
	var x := _nearest()
	h.barrier = 0.0
	h.auto.aim = h.flat_to(x.global_position).normalized()
	h.auto.guard = true
	var frames := 0
	while not h.guarding and frames < 20:
		frames += 1
		await get_tree().process_frame
	ok(frames <= 2, "guard is up at once (%d frames)" % frames)
	var hp0 := h.hp
	h.hurt(x, x.roll(1.0))
	ok(h.hp >= hp0, "a blow met at once is parried")
	await wait(0.9)
	h.untouchable = 0.0
	hp0 = h.hp
	h.hurt(x, x.roll(1.0))
	ok(hp0 - h.hp < x.strength * 0.5, "a held shield takes most of a blow")
	h.auto.guard = false
	await wait(0.3)


func _ways() -> void:
	var h := start("duelist", 9, 5)
	await wait(0.2)
	clear_mobs()
	# uphill is as fast as flat
	put(Vector3(0, 0, 60))
	h.fight_until = 1e9
	h.auto.want = Vector3(0, 0, 1)
	await wait(0.5)
	var a := h.global_position
	await wait(1.0)
	var flat := Vector2(h.global_position.x - a.x, h.global_position.z - a.z).length()
	put(Vector3(0, 0, -16))
	h.auto.want = Vector3(0, 0, -1)
	await wait(0.5)
	a = h.global_position
	await wait(1.0)
	var up := Vector2(h.global_position.x - a.x, h.global_position.z - a.z).length()
	print("  flat %.1f m/s, up the stair %.1f m/s (rising %.1f m)" % [flat, up, h.global_position.y - a.y])
	ok(up > flat * 0.93 and h.global_position.y - a.y > 1.0, "stairs cost no speed")
	# up the whole stair on foot
	h.fight_until = -9.0
	for i in 120:
		await wait(0.1)
		if h.global_position.z < -84.0:
			break
	ok(h.global_position.y > 44.0, "the stair can be run to the top (y %.1f)" % h.global_position.y)
	# off the edge: thrown back, alive
	put(Vector3(0, 0, 116))
	var safe := h.global_position
	h.global_position = Vector3(0, 30, 172)
	h.grounded = false
	h.auto.want = Vector3.ZERO
	var low := 99.0
	for i in 160:
		await wait(0.05)
		low = minf(low, h.global_position.y)
		if h.grounded and low < 0.0:
			break
	ok(h.alive and h.grounded and h.global_position.y > -2.0, "the wind throws him back (now %s, lowest %.1f)" % [h.global_position, low])
	# and from the bare flank under the edge
	put(Vector3(0, 0, 116))
	await wait(0.6)
	h.auto.want = Vector3.ZERO
	h.global_position = Vector3(-105.2, -6.0, -42.5)
	h.grounded = true
	await wait(3.0)
	ok(h.global_position.y > -2.0, "nobody is stranded under the edge (y %.1f)" % h.global_position.y)
	# a wind column lifts
	for u: Array in G.world.updrafts:
		put(Vector3(u[0].x, 0, u[0].z))
		h.auto.press = ["jump"]
		h.auto.glide = true
		await wait(2.4)
		ok(h.global_position.y - u[0].y > 9.0, "wind column at %s lifts (%.1f)" % [u[0], h.global_position.y - u[0].y])
	h.auto.glide = false
	# each lantern can be ridden and lets go in the open
	for l: Vector3 in G.game.lanterns:
		h.global_position = l + Vector3(12, -8, 0)
		h.ride(l - Vector3(0, 1.4, 0))
		await wait(1.6)
		ok(h.zip.is_empty() and h.global_position.y > World.VOID_Y, "lantern %s" % l)
	# falling and rising
	put(Vector3(0, 0, 100))
	h.untouchable = 0.0
	var m2: Mob = G.game.add_mob("blade", h.global_position + Vector3(1, 0, 0), 9)
	h.hurt(m2, {"amount": 1e9, "crit": false, "heavy": false, "push": Vector3.ZERO, "lift": 0.0})
	ok(not h.alive, "he can fall")
	await wait(1.8)
	G.game.rise()
	ok(h.alive and h.hp == h.max_hp, "and rise")
	# what is saved comes back
	h.bag = [Data.make_item("duelist", "helmet", 33, 3)]
	var text := JSON.stringify({"calling": h.calling, "level": h.level, "xp": h.xp, "gold": h.gold, "bag": h.bag, "worn": h.worn.values(), "quest": 5, "done": 2, "tier": 1, "clothes": 1, "hat": 1, "shrine": "Town", "opened": ["isle3"]})
	var power := h.power
	m.call("play", JSON.parse_string(text))
	await wait(0.2)
	ok(G.hero.power == power and G.hero.bag.size() == 1 and G.game.quest == 5 and G.game.done == 2 and G.game.shrine == "Town", "the save comes back whole (power %d, was %d)" % [G.hero.power, power])


# ---------------------------------------------------------------- the story, played
func _story() -> void:
	var h := start(G.args.get("as", "duelist"))
	G.hud.hidden_all = true
	var began: float = G.game.clock
	var at_quest: float = began
	var now := 0
	var falls := 0
	plan = {"on": true, "careful": not G.args.has("careless")}
	var sank := 0.0
	while G.game.quest < 9 and G.game.clock - began < 2400.0:
		await get_tree().process_frame
		if G.game.quest != now:
			print("  %-26s %5.0f s   level %d, power %d, attack %d, a monster has %.1f blows, he can take %.1f, fell %d" % [Data.QUESTS[now].title, G.game.clock - at_quest, h.level, h.power, h.attack, Data.mob_hp(h.level) / h.attack, h.max_hp / (Data.mob_hit(h.level) * (100.0 + 30.0 * h.level) / (100.0 + 30.0 * h.level + h.defense)), falls])
			at_quest = G.game.clock
			now = G.game.quest
		if G.game.clock - at_quest > 420.0:
			var x := _nearest()
			print("  STUCK in %s: he is at %s, storm in %.0f on %s, nearest %s %s at %s, zip %s, goal %s, alive %s" % [G.game.q().title, h.global_position, G.game.storm_in, G.game.storm_on, x.title if x else "-", x.state if x else "", x.global_position if x else Vector3.ZERO, h.zip, G.game.goal(), h.alive])
			break
		if not h.alive:
			if h.fallen > 1.6:
				falls += 1
				G.game.rise()
			continue
		# this player does not know how to climb: from a ledge below he is set back up
		sank = sank + 1.0 if h.global_position.y < G.game.goal().y - 5.0 and G.game.q().where == "warden" else 0.0
		if sank > 60.0:
			put(G.game.goal() + Vector3(0, 0, 12))
		for it: Dictionary in h.bag.duplicate():
			if G.hud.better(it):
				h.put_on(it)
		if h.hp < h.max_hp * 0.5:
			h.auto.press = ["potion"]
		var goal: Vector3 = G.game.goal()
		var far := h.global_position.distance_to(goal) if goal != Vector3.INF else 0.0
		if _nearest() == null or _nearest().global_position.distance_to(h.global_position) > 30.0:
			if goal == Vector3.INF:
				continue
			if G.game.q().kind == "zip" and h.zip.is_empty():
				G.game.near_use = {"kind": "lantern", "at": goal, "line": ""}
				G.game.use()
				await wait(2.0)
				continue
			if far > 24.0 or absf(h.global_position.y - goal.y) > 5.0:  # the way there: as long as a sprint takes, without finding the path
				await wait(far / 13.0)
				h.global_position = G.game.on_ground(goal + Vector3(4, 0, 9 if G.game.q().where != "warden" else 14), 200.0)
				h.grounded = true
				for b: Bot in G.game.party:
					b.global_position = h.global_position + Vector3(2, 0, 2)
			elif G.game.q().kind == "talk":
				for n: Npc in G.game.npcs:
					if G.game.q().of.has(n.id):
						G.game.near_use = {"kind": "talk", "who": n, "line": "", "at": n.global_position}
						G.game.use()
			else:
				h.auto.want = h.flat_to(goal).normalized()
	plan.on = false
	print("  story: %.1f minutes, %d kills, fell %d times, level %d" % [(G.game.clock - began) / 60.0, G.game.kills, falls, h.level])
	ok(G.game.quest >= 9, "the story can be finished (reached %s)" % G.game.q().title)


# ---------------------------------------------------------------- frame times
func _bench() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if G.args.has("sharp"):
		get_viewport().scaling_3d_scale = float(G.args.sharp)
	G.game.quest = 8
	var h := start("duelist", 11, 8)
	for s: Array in [["meadow", Vector3(-6, 0, 122), "crowd"], ["town", Vector3(0, 0, 44), ""], ["summit", Vector3(0, 0, -96), "warden"]]:
		put(s[1])
		if s[2] == "crowd":
			crowd(["crab", "shade", "blade"], 8, s[1] + Vector3(0, 0, -9))
		elif s[2] == "warden":
			G.game.storm_in = 0.1
		await wait(1.5)
		plan = {"on": s[2] != "", "careful": true}
		var times := []
		var last := Time.get_ticks_usec()
		G.game.cost = 0
		G.hud.cost = 0
		var many: int = G.game.mobs.size()
		for i in 240:
			await get_tree().process_frame
			var t0 := Time.get_ticks_usec()
			times.append((t0 - last) / 1000.0)
			last = t0
		times.sort()
		plan.on = false
		print("BENCH %-7s median %.1f ms (%.0f fps), slowest 5%% %.1f ms, everybody %.1f ms (%d monsters), hud %.1f ms, draws %d, triangles %dk" % [s[0], times[120], 1000.0 / times[120], times[228], G.game.cost / 240000.0, many, G.hud.cost / 240000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])


## The world boss alone: how it goes, second by second.
func _warden() -> void:
	G.game.quest = 8
	var h := start(G.args.get("as", "duelist"), int(G.args.get("level", "10")), 8, int(G.args.get("tier", "0")))
	G.hud.hidden_all = true
	put(Vector3(0, 0, -98))
	G.game.storm_in = 0.5
	await wait(1.0)
	plan = {"on": true, "careful": true}
	var w: Mob = G.game.warden
	var began: float = G.game.clock
	var falls := 0
	var low := INF
	while is_instance_valid(w) and w.alive and G.game.clock - began < 420.0:
		await wait(10.0)
		if not h.alive:
			falls += 1
			G.game.rise()
			await wait(2.0)
			put(Vector3(0, 0, -98))
		if is_instance_valid(w):
			low = minf(low, w.global_position.y)
			var mine: float = w.struck_by.get(h, 0.0) / w.max_hp * 100.0
			print("  %4.0f s  warden %5.1f%% %s at %s guard %.0f%%, he did %.0f%%, hp %.0f%%, up %d of %d" % [G.game.clock - began, w.hp / w.max_hp * 100.0, w.state, Vector3i(w.global_position), w.guard / w.guard_max * 100.0, mine, h.hp / h.max_hp * 100.0, G.game.people.filter(func(p: Actor) -> bool: return p.alive).size(), G.game.people.size()])
	print("  fell %d times" % falls)
	ok(not is_instance_valid(w) or not w.alive, "the Warden can be beaten")
	ok(low > 42.0, "and he never leaves the summit (lowest %.1f)" % low)
	await wait(3.0)
	ok(G.game.quest == 9 and G.game.tier >= 1, "and the storm counts (quest %d, tier %d)" % [G.game.quest, G.game.tier])


func _intro() -> void:
	start("duelist")
	for i in 6:
		await wait(1.25)
		await snap("intro%d" % i)
	await wait(1.5)
	await snap("intro6")


# ---------------------------------------------------------------- real keys and a real mouse
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func tap(k: Key) -> void:
	key(k)
	await get_tree().process_frame
	await get_tree().process_frame
	key(k, false)
	await get_tree().process_frame


func click(at: Vector2, button := MOUSE_BUTTON_LEFT, down := true) -> void:
	var e := InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)


func point(at: Vector2, by := Vector2.ZERO) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = by
	Input.parse_input_event(e)


## Clicks the middle of the last thing drawn that lies at this spot of a 1600 by 900 sheet.
func press_at(p: Vector2) -> void:
	point(p)
	await get_tree().process_frame
	click(p)
	await get_tree().process_frame
	click(p, MOUSE_BUTTON_LEFT, false)
	await get_tree().process_frame


func _keys() -> void:
	m.call("_title")
	for i in 5:
		await get_tree().process_frame
	var w: Vector2 = G.hud.size
	ok(G.hud.open == "title" and w.x > 1000.0, "the title is open (sheet %s)" % w)
	# choose the Guardian, then begin
	var bw := (w.x * 0.40 - 150.0) / 3.0
	await press_at(Vector2(66 + bw * 1.5 + 10, 222))
	ok(G.hud.pick == "guardian", "a click chooses the Guardian")
	await press_at(Vector2(66 + bw * 0.5, 222))
	ok(G.hud.pick == "duelist", "a click chooses the Duelist")
	await press_at(Vector2(200, w.y - 98))
	ok(G.hero != null and G.game.running and G.hud.open == "", "Begin begins")
	if G.hero == null:
		return
	var h: Hero = G.hero
	await wait(0.5)
	G.game.end_scene()
	h.known = {"q": true, "e": true, "r": true}
	var a := h.global_position
	key(KEY_W)
	await wait(1.2)
	var b := h.global_position
	key(KEY_W, false)
	ok(b.z < a.z - 6.0, "W runs ahead (%.1f m)" % (a.z - b.z))
	var yaw := G.cam.yaw
	point(w * 0.5, Vector2(200, 0))
	await wait(0.1)
	ok(absf(angle_difference(yaw, G.cam.yaw)) > 0.3, "the mouse turns the view")
	key(KEY_SPACE)
	await wait(0.15)
	ok(not h.grounded, "Space jumps")
	key(KEY_SPACE, false)
	await wait(0.1)
	key(KEY_SPACE)
	await wait(0.7)
	ok(h.gliding, "held in the air it opens the umbrella")
	key(KEY_SPACE, false)
	await wait(1.5)
	ok(h.grounded and not h.gliding, "and he lands")
	a = h.global_position
	await tap(KEY_SHIFT)
	await wait(0.25)
	ok(h.global_position.distance_to(a) > 2.5, "Shift dashes (%.1f m)" % h.global_position.distance_to(a))
	clear_mobs()
	await wait(0.2)
	var f: Vector3 = G.cam.ahead()
	crowd(["blade"], 3, h.global_position + f * 3.0, 1.2)
	for x: Mob in G.game.mobs:
		x.pause = 99.0
	await wait(0.2)
	click(w * 0.5)
	await wait(0.6)
	click(w * 0.5, MOUSE_BUTTON_LEFT, false)
	ok(h.combo > 0, "the left button strikes (%d hits)" % h.combo)
	await wait(0.4)
	var had: int = h.charges.special
	click(w * 0.5, MOUSE_BUTTON_RIGHT)
	await wait(0.1)
	click(w * 0.5, MOUSE_BUTTON_RIGHT, false)
	ok(h.charges.special < had, "the right button uses Passing Cut")
	await wait(1.0)
	await tap(KEY_TAB)
	ok(h.locked != null, "Tab locks on")
	await tap(KEY_TAB)
	ok(h.locked == null, "and lets go")
	for k: Array in [[KEY_Q, "q"], [KEY_E, "e"]]:
		h.act = {}
		await tap(k[0])
		ok(h.cool[k[1]] > 0.0, "%s casts" % String(k[1]).to_upper())
		await wait(2.0)
	h.spirit = 100.0
	await tap(KEY_R)
	ok(h.spirit < 100.0, "R casts at full spirit")
	await wait(3.0)
	h.hp = h.max_hp * 0.3
	await tap(KEY_1)
	ok(h.hp > h.max_hp * 0.6, "1 eats a dumpling")
	var it := Data.make_item("duelist", "armor", 20, 3)
	G.game.gives(it)
	await wait(0.1)
	await tap(KEY_G)
	ok(h.worn.get("armor", {}) == it, "G wears what was found")
	for k: Array in [[KEY_I, "bag"], [KEY_M, "map"], [KEY_K, "skills"], [KEY_ESCAPE, "menu"]]:
		await tap(k[0])
		ok(G.hud.open == k[1] and not G.cam.caught, "%s opens" % k[1])
		await tap(KEY_ESCAPE)
		ok(G.hud.open == "" and G.cam.caught, "%s closes" % k[1])
	# in the bag: a click wears, a right click sells
	h.bag = [Data.make_item("duelist", "boots", 20, 2), Data.make_item("duelist", "helmet", 20, 1)]
	await tap(KEY_I)
	await wait(0.1)
	var first := Vector2(w.x * 0.43 + 34 + 30, 246 + 30)
	await press_at(first)
	ok(h.bag.size() == 1, "a click in the bag wears it (%d left)" % h.bag.size())
	var gold := h.gold
	click(first, MOUSE_BUTTON_RIGHT)
	await wait(0.1)
	ok(h.bag.is_empty() and h.gold > gold, "a right click sells")
	await tap(KEY_ESCAPE)
	# travel by map: the shrine of the town
	await tap(KEY_M)
	await wait(0.1)
	var s := minf(w.y - 150, w.x - 480)
	var town: Vector3 = Game.SHRINES.Town
	await press_at(Vector2(w.x / 2 - s / 2 + 90, 112) + (Vector2(town.x, town.z) / 360.0 + Vector2(0.5, 0.5)) * s)
	await wait(0.3)
	ok(h.global_position.distance_to(G.game.on_ground(town, 200.0)) < 3.0 and G.hud.open == "", "a click on the map travels")
	# talk, and a lantern
	h.global_position = G.game.npcs[1].global_position + Vector3(1.5, 0, 0)
	await wait(0.5)
	ok(G.game.near_use.get("kind", "") == "talk", "somebody to talk to")
	await tap(KEY_F)
	ok(not G.hud.talk.is_empty(), "F talks")
	put(Vector3(0, 0, 60))
	var l: Vector3 = G.game.nearest_lantern(60.0, false)
	var d := l - G.cam.eye.global_position
	G.cam.yaw = atan2(-d.x, -d.z)
	G.cam.pitch = 0.45
	await wait(0.6)
	ok(G.game.near_use.get("kind", "") == "lantern", "a lantern in view can be caught")
	await tap(KEY_F)
	ok(not h.zip.is_empty(), "F catches it")
	await wait(2.0)
	# a window in the way while a key is held must not leave him running
	key(KEY_W)
	await wait(0.2)
	await tap(KEY_ESCAPE)
	await wait(0.6)
	ok(h.want.length() < 0.01, "a window stops him")
	key(KEY_W, false)
	await tap(KEY_ESCAPE)


# ---------------------------------------------------------------- the film
## About a minute and a half of play, for --write-movie film.avi --fixed-fps 30 '--' --film
func _film() -> void:
	# the opening flight, and off he goes
	var h := start("duelist")
	await wait(9.2)
	h.auto.want = Vector3(0, 0, -1)
	await wait(2.2)
	# the Duelist in a crowd
	h = start("duelist", 7, 3)
	G.game.later.clear()
	G.hud.hidden_all = false
	put(Vector3(-17, 0, 114))
	h.spirit = 60.0
	crowd(["crab", "shade", "blade"], 9, Vector3(-17, 0, 104))
	await wait(0.4)
	plan = {"on": true, "careful": false}
	await wait(9.0)
	plan = {"on": false}
	# off the high meadow under the umbrella, then a lantern
	h = start("duelist", 9, 5)
	G.game.later.clear()
	put(Vector3(0, 0, 62))
	h.auto.want = Vector3(0, 0, -1)
	await wait(1.5)
	h.auto.press = ["jump"]
	await wait(0.3)
	h.auto.press = ["jump"]
	h.auto.glide = true
	await wait(1.6)
	h.auto.glide = false
	put(Vector3(24, 0, 83), PI)
	h.auto.want = Vector3(0, 0, -1)
	h.auto.press = ["jump"]
	h.auto.glide = true
	await wait(0.6)
	h.auto.want = Vector3.ZERO
	await wait(3.0)
	h.auto.glide = false
	put(Vector3(3, 0, 22), 0.6)
	h.auto.want = Vector3(-0.56, 0, -0.83)
	await wait(1.6)
	h.auto.want = Vector3.ZERO
	var l: Vector3 = G.game.nearest_lantern(80.0, false)
	if l != Vector3.INF:
		h.ride(l - Vector3(0, 1.4, 0))
	await wait(1.6)
	# the Guardian and Old Copperback
	h = start("guardian", 6, 3)
	G.game.later.clear()
	put(Vector3(-94, 0, -24))
	h.spirit = 40.0
	await wait(2.6)
	plan = {"on": true, "careful": true}
	await wait(10.0)
	plan = {"on": false}
	# the Spirit Caller and the Hollow Priest
	h = start("caller", 9, 6)
	G.game.later.clear()
	put(Vector3(108, 0, 8))
	h.spirit = 60.0
	await wait(2.6)
	plan = {"on": true, "careful": true}
	await wait(11.0)
	plan = {"on": false}
	# the storm
	h = start("duelist", 11, 8)
	G.game.later.clear()
	put(Vector3(0, 0, -94))
	h.spirit = 50.0
	G.game.storm_in = 1.0
	await wait(5.0)
	plan = {"on": true, "careful": true}
	await wait(16.0)


# ---------------------------------------------------------------- one evening, and the next
## Two runs, both with --keep: the first plays and saves, the second opens the title and clicks Continue.
func _evening() -> void:
	ok(G.args.has("keep") and not FileAccess.file_exists(G.SAVE), "no saved hero is in the way")
	if fails > 0:
		return
	var h := start("guardian", 5, 3)
	G.game.gives(Data.make_item("guardian", "boots", 14, 2))
	h.gold = 345
	put(Game.SHRINES["Hot Springs"])  # standing on a shrine makes it his
	G.game.clothes = 1
	await wait(0.5)
	G.game.keep()
	ok(FileAccess.file_exists(G.SAVE), "the hero is saved")


func _next_evening() -> void:
	m.call("_title")
	for i in 6:
		await get_tree().process_frame
	ok(G.hud.save is Dictionary, "the title knows the saved hero")
	if fails == 0:
		await press_at(Vector2(200, G.hud.size.y - 126))
		await wait(1.0)
		var h: Hero = G.hero
		ok(h != null and h.calling == "guardian" and h.level == 5 and h.gold == 345, "Continue brings the same hero back")
		ok(G.game.quest == 3 and G.game.shrine == "Hot Springs" and G.game.clothes == 1, "with the story, the shrine and the clothes (%d, %s, %d)" % [G.game.quest, G.game.shrine, G.game.clothes])
		ok(h.worn.size() >= 5 and h.bag.size() >= 1, "and everything worn and carried (%d, %d)" % [h.worn.size(), h.bag.size()])
		ok(h.hp > 0.0 and h.max_hp > 2000.0, "in good health")
		await snap_to("continue")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE))


func snap_to(id: String) -> void:
	if G.args.has("shots"):
		await snap(id)


func _charms() -> void:
	var h := start("caller", 12, 5)
	put(Vector3(3, 0, 118))
	await wait(1.5)
	var at := h.global_position + Vector3(0, 0.8, 0)
	G.cam.fixed = {"eye": at + Vector3(1.2, 0.5, -3.4), "at": at, "fov": 45.0}
	await wait(0.4)
	await snap("charms")
	G.cam.fixed = {}


# ---------------------------------------------------------------- somebody is gone
## Whoever was aimed at can vanish between the swing and the shot: a body fades, or the menu sends the company home.
func _lost() -> void:
	var h := start("duelist", 8, 5)
	put(Vector3(3, 0, 118))
	clear_mobs()
	await wait(0.5)
	var b: Bot = null
	for p: Actor in G.game.people:
		if p is Bot and p.calling == "caller":
			b = p
	b.global_position = G.game.on_ground(Vector3(8, 0, 118), 200.0)
	# a spirit thrown at one that is gone
	var m: Mob = G.game.add_mob("crab", G.game.on_ground(Vector3(14, 0, 118), 200.0), 8, "test")
	m.pause = 99.0
	await wait(0.1)
	G.game.bolts.clear()
	b.target = m
	h.locked = m
	Kit._cast(b, 0)
	G.game.mobs.erase(m)
	m.queue_free()
	var most := 0
	for i in 8:
		await get_tree().process_frame
		most = maxi(most, G.game.bolts.size())
	ok(most == 1, "a shot still flies when its target is gone (%d)" % most)
	ok(is_same(h.locked, null), "the lock lets go of one that is gone")
	# a caster whose foe goes home
	var c: Mob = G.game.add_mob("ashcaller", G.game.on_ground(Vector3(14, 0, 118), 200.0), 8, "test")
	await wait(0.1)
	G.game.bolts.clear()
	c.foe = b
	c._begin(0)
	c.state = "wind"
	c.t = 0.0
	G.settings.others = false
	G.game._company()
	most = 0
	for i in 40:
		await get_tree().process_frame
		most = maxi(most, G.game.bolts.size())
	ok(most == 3, "a caster still throws when its foe is gone (%d)" % most)
	G.settings.others = true
