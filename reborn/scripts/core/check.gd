extends Node
## Development only: the game played by a script, to check it, photograph it, film it and time it.
##   --shots=<folder> --only=a,b   pictures     --check   rules, no window     --bench   frame times

var m: Node3D
var out := ""
var plan := {"on": false}
var fails := 0


func run(main: Node3D) -> void:
	m = main
	process_priority = -10
	out = G.args.get("shots", "user://")
	await get_tree().process_frame
	if G.args.has("shots"):
		for part: String in String(G.args.get("only", "title,duelist")).split(","):
			await call("_" + part)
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
		var p := ["strike"]
		if plan.get("skills", true) and Engine.get_process_frames() % 20 == 0:
			for k: String in ["r", "q", "e"]:
				if h.known[k] and (h.cool[k] <= 0.0 and k != "r" or k == "r" and h.spirit >= 100.0):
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
	await wait(1.3)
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
	var h := start("duelist", 11, 8)
	put(Vector3(0, 0, -94))
	G.game.storm_in = 3.0
	await wait(5.5)
	await snap("boss1")
	plan = {"on": true, "careful": true}
	for i in 7:
		await wait(2.3)
		await snap("boss%d" % (i + 2))
	print("warden %.2f hero %.2f" % [G.game.warden.hp / G.game.warden.max_hp, h.hp / h.max_hp])
	plan.on = false


func _priest() -> void:
	var h := start("caller", 9, 7)
	put(Vector3(108, 0, 2))
	await wait(1.5)
	plan = {"on": true, "careful": true}
	for i in 5:
		await wait(2.0)
		await snap("priest%d" % (i + 1))
	plan.on = false
