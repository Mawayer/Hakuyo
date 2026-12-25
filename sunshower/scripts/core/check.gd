extends Node
## The game looks at itself: pictures of set scenes, a fight played by a simple pilot, a film, the frame rate.
##   --shots=a,b   pictures into --out     --check   plays the whole storm     --bench   frame rate     --film   the film

var out := "user://"
var main: Node
var bad := 0
var reached := false          ## a check that broke off half way must not look like one that passed


func run(m: Node) -> void:
	main = m
	process_priority = -10
	out = G.args.get("out", OS.get_user_data_dir())
	seed(int(G.args.get("seed", "5")))
	G.world.wilt()
	await wait(0.3)
	if G.args.has("shots"):
		for id: String in String(G.args.shots).split(","):
			await call("_shot_" + id)
	if G.args.has("film"):
		if G.args.film == "moves":
			await _film_moves()
		else:
			await _film()
	if G.args.get("check", "") == "rules":
		await _rules()
	elif G.args.get("check", "") == "people":
		await _people()
	elif G.args.get("check", "") == "stalls":
		await _stalls()
	elif G.args.get("check", "") == "keys":
		await _keys()
	elif G.args.has("check"):
		await _whole()
	if G.args.has("check") and not reached:
		ok("the check ran to its end", false)
	if G.args.has("bench"):
		await _bench()
	print("CHECK DONE, %d problem(s)" % bad)
	get_tree().quit(1 if bad > 0 else 0)


func wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)


func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out, id])
	print("shot ", id)


func ok(what: String, yes: bool, more := "") -> void:
	print(("ok    " if yes else "WRONG ") + what + ("  " + more if more != "" else ""))
	bad += 0 if yes else 1


func fresh(bloom := 0.0) -> Hero:
	var g: Game = G.game
	g.begin(1)
	g.go("idle")
	G.hud._banner = {}
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	h.untouchable = 0.0
	if bloom > 0.0:
		G.world.bloom(Vector3.ZERO, bloom)
	return h


func look(eye: Vector3, at: Vector3, fov := 50.0) -> void:
	G.cam.fixed = {"eye": eye, "at": at, "fov": fov}


func _shot_debug() -> void:
	var h := fresh(5.0)
	h.fight_until = 99.0
	h.auto.guard = true
	await wait(1.0)
	print("up ", h.sun._up, " basis ", h.sun.body.global_basis.orthonormalized(), " sent ", h.sun._sent)
	var c := h.rig.geoms[-1] as MeshInstance3D
	var a := c.mesh.surface_get_arrays(0)
	print(c, " skel ", c.skeleton, " node ", c.get_node_or_null(c.skeleton), " verts ", a[0].size(), " box ", c.mesh.get_aabb(), " body box ", h.rig.body.mesh.get_aabb(), " vis ", c.is_visible_in_tree())
	print("bones ", a[Mesh.ARRAY_BONES].slice(0, 8), " w ", a[Mesh.ARRAY_WEIGHTS].slice(400, 408))
	for g: GeometryInstance3D in h.rig.geoms:
		print("  ", g.name, " ", g.visible, " ", (g as MeshInstance3D).mesh.get_aabb())
	for b in h.rig.body.skin.get_bind_count():
		print(b, " ", h.rig.body.skin.get_bind_name(b), " ", h.rig.body.skin.get_bind_bone(b), " ", h.rig.body.skin.get_bind_pose(b).affine_inverse().origin)


func _shot_title() -> void:
	main.title()
	await wait(2.0)
	await snap("title")
	G.hud.press("keys")
	await wait(0.2)
	await snap("title_keys")
	G.hud.press("back")
	G.hud.press("settings")
	await wait(0.2)
	await snap("title_settings")
	G.hud.open = ""


func _shot_umbrella() -> void:
	var h := fresh(20.0)
	h.global_position = G.world.on_land(0, 14)
	var list := []
	for k in 8:
		var id: String = ["sun", "rain", "dome", "pike", "lantern", "kid_gold", "kid_teal", "kid_plum"][k]
		var u := Umbrella.make(id)
		add_child(u)
		u.global_position = Vector3((k - 3.5) * 1.5, 1.2, 4.0)
		u.rotation.y = PI
		list.append(u)
	look(Vector3(0, 2.2, 13.5), Vector3(0, 1.9, 4), 52)
	for v: float in [0.0, 0.42, 1.0]:
		for u: Umbrella in list:
			u.want = v
			u.wakes_at = 0.0
		for i in 40:
			for u: Umbrella in list:
				u.tick(0.016)
			await get_tree().process_frame
		await snap("umbrella_%d" % int(v * 100))
	for u: Umbrella in list:
		u.rotation.x = 1.25
	await wait(0.2)
	await snap("umbrella_front")
	for u: Umbrella in list:
		u.queue_free()


func _shot_hero() -> void:
	var h := fresh(16.0)
	var at := h.global_position
	h.face(Vector3(0.3, 0, 1), true)
	look(at + Vector3(1.2, 1.3, 3.4), at + Vector3(0, 0.85, 0), 42)
	await wait(0.8)
	await snap("hero_calm")
	h.face(Vector3(0.2, 0, -1), true)
	await wait(0.4)
	await snap("hero_back")
	h.face(Vector3(0.3, 0, 1), true)
	h.fight_until = h.age + 30.0
	await wait(0.6)
	await snap("hero_ready")
	h.auto.guard = true
	h.auto.aim = Vector3(0.3, 0, 1)
	await wait(0.5)
	await snap("hero_guard")
	h.auto.guard = false
	G.hero.show_off = true
	h.fight_until = 0.0
	await wait(1.0)
	await snap("hero_show")
	G.hero.show_off = false


## Starts a move by its name, and says how long it is worth watching.
func _begin_move(id: String) -> float:
	var h: Hero = G.hero
	var lasts: float = Moves.R[id].len + 0.25 if Moves.R.has(id) and Moves.R[id].has("len") else 0.6
	if id.begins_with("cut"):
		h.chain = int(id.trim_prefix("cut")) - 1
		h.chain_until = h.age + 9.0
		h.target = null
		h.strike()
	elif id in ["throw", "spin", "shower"]:
		h.shine = 100.0
		h.press({"throw": "e", "spin": "q", "shower": "r"}[id])
	elif id == "blade":
		h.water = 3.0
		h.auto.guard = true
		await wait(0.4)
		h.auto.guard = false
	elif id == "dash":
		h.press("dash")
	elif id == "combo":
		h.auto.both = true
		lasts = 2.5
	elif id == "run":
		h.auto.want = Vector3(0, 0, -1)
		lasts = 0.9
	elif id == "guard":
		h.auto.guard = true
	elif id == "plunge":
		h.press("jump")
		await wait(0.35)
		h.press("jump")
		await wait(0.30)
		h.press("strike")
		lasts = 1.0
	return lasts


## Every move, moment by moment, on one sheet each: --moves=cut1,cut2 --eye=play|near|side|front|high --round=<degrees> --every=0.033 --foe
func _shot_moves() -> void:
	var every: float = float(G.args.get("every", "0.033"))
	G.hud.visible = false
	for how: String in String(G.args.get("eye", "play")).split(","):
		for id: String in String(G.args.get("moves", "cut1,cut2,cut3,cut4,cut5")).split(","):
			var h := fresh(16.0)
			h.global_position = G.world.on_land(0.0, 12.0)
			h.face(Vector3(0, 0, -1), true)
			h.auto.aim = Vector3(0, 0, -1)
			h.fight_until = h.age + 90.0
			if G.args.has("foe"):
				var f := Foe.call_down("hopper", h.global_position + Vector3(0, 0, -2.0), 1.0)
				if not G.game.foes.has(f):
					G.game.foes.append(f)
				f.global_position = h.global_position + Vector3(0, 0, -2.0)
				f.go("roam")
				f.tame = 9
			var at := h.global_position
			var eyes := {"play": [Vector3(0.62, 3.1, 5.9), Vector3(0.62, 1.55, -4.0), 55.0], "near": [Vector3(0.5, 2.3, 3.6), Vector3(0.1, 0.9, -0.6), 50.0], "side": [Vector3(4.2, 1.2, 0), Vector3(0, 0.85, -0.2), 44.0], "front": [Vector3(0.6, 1.3, -4.2), Vector3(0, 0.85, 0), 44.0], "high": [Vector3(0, 5.5, 0.1), Vector3(0, 0, -0.3), 44.0]}
			var round_ := Basis(Vector3.UP, deg_to_rad(float(G.args.get("round", "0"))))
			var from: Vector3 = round_ * eyes[how][0]
			var to: Vector3 = round_ * eyes[how][1]
			look(at + from, at + to, eyes[how][2])
			await wait(0.6)
			var tiles: Array[Image] = []
			var lasts := await _begin_move(id)
			var t := 0.0
			var next := 0.0
			while t < lasts:
				await get_tree().process_frame
				t += get_process_delta_time()
				if how != "far":
					look(h.global_position + from, h.global_position + to, eyes[how][2])
				if t >= next:
					next += every
					await RenderingServer.frame_post_draw
					var img := get_viewport().get_texture().get_image()
					var w := img.get_height()
					tiles.append(img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, w)))
			var side := tiles[0].get_width()
			var cols := int(G.args.get("cols", "6"))
			var sheet := Image.create(side * cols, side * ceili(float(tiles.size()) / cols), false, tiles[0].get_format())
			for i in tiles.size():
				sheet.blit_rect(tiles[i], Rect2i(0, 0, side, side), Vector2i(i % cols, i / cols) * side)
			sheet.save_png("%s/move_%s_%s.png" % [out, id, how])
			print("sheet ", id, " ", how, " ", tiles.size())
			h.auto = {"want": Vector3.ZERO}
			h.guard(false, true)
			await wait(4.0 if id == "throw" else 0.2)


func _shot_world() -> void:
	fresh(30.0)
	look(Vector3(2, 4.2, 27), Vector3(-3, 4.5, -10), 62)
	await wait(1.3)
	await snap("world_a")
	look(Vector3(-20, 9, 22), Vector3(10, 2, -10), 62)
	await wait(0.3)
	await snap("world_b")
	look(Vector3(0, 60, 70), Vector3(0, 0, -5), 60)
	await wait(0.3)
	await snap("world_c")
	G.world.storm = 1.0
	G.world.storm_want = 1.0
	look(Vector3(2, 4.2, 27), Vector3(-3, 4.5, -10), 62)
	await wait(0.6)
	await snap("world_storm")
	G.world.storm = 0.0
	G.world.storm_want = 0.0
	G.world.rainbow = 1.0
	G.world.rainbow_want = 1.0
	await wait(0.5)
	await snap("world_sun")


func _shot_foes() -> void:
	var h := fresh(20.0)
	var list := []
	for k in 3:
		var f: Foe = G.game.add_foe(["hopper", "whirler", "spitter"][k], Vector3((k - 1) * 3.0, 0, 6))
		f.global_position.y = 3.0
		list.append(f)
	h.global_position = Vector3(0, 0, 13)
	look(Vector3(0, 1.8, 12.5), Vector3(0, 1.1, 6), 50)
	h.untouchable = 99.0
	await wait(0.2)
	await snap("foes_down")
	await wait(1.0)
	await snap("foes_stand")
	look(Vector3(-1.6, 1.0, 9.0), Vector3(-3, 0.8, 6), 40)
	await wait(0.05)
	await snap("foes_near")


func _shot_boss() -> void:
	var h := fresh(20.0)
	h.untouchable = 999.0
	h.global_position = Vector3(0, 0, 9)
	var g: Game = G.game
	g.boss = Boss.new()
	g.add_child(g.boss)
	g.boss.begin()
	g.foes.append(g.boss)
	g.boss.global_position = Vector3(0, 1.0, -2)
	G.world.storm = 0.6
	G.world.storm_want = 0.6
	look(Vector3(3.5, 2.4, 11), Vector3(0, 3.0, -2), 52)
	await wait(1.2)
	await snap("boss_up")
	for pair: Array in [["roam", 0.8], ["drum", 0.88], ["swipe", 0.5], ["swipe", 0.95], ["storm", 1.6], ["sulk", 2.0]]:
		g.boss.beats = 3
		g.boss.beat = 0
		g.boss.temper = 50.0
		g.boss.go(pair[0])
		await wait(pair[1])
		await snap("boss_%s_%d" % [pair[0], int(pair[1] * 100)])


## Five moments of real play, as he sees them.
func _shot_play() -> void:
	var h := fresh(12.0)
	G.cam.fixed = {}
	G.cam.yaw = 0.0
	for k in 3:
		var f := G.game.add_foe(["hopper", "spitter", "hopper"][k], Vector3((k - 1) * 2.6, 0, 9.5))
		f.global_position.y = 0.5
	h.untouchable = 9.0
	await wait(0.8)
	for i in 6:
		h.auto.press = ["strike"]
		await wait(0.17)
		await snap("play_cut%d" % i)
	h.auto.press = ["q"]
	await wait(0.9)
	await snap("play_spin")
	await wait(1.2)
	h.auto.press = ["e"]
	await wait(0.8)
	await snap("play_throw")
	h.shine = 100.0
	await wait(0.4)
	h.auto.press = ["r"]
	await wait(0.9)
	await snap("play_shower")
	h.auto.press = ["jump"]
	await wait(1.4)
	h.auto.press = ["jump"]
	await wait(0.25)
	h.auto.press = ["jump"]
	h.auto.hold = true
	h.auto.want = Vector3(0, 0, -1)
	await wait(1.0)
	await snap("play_glide")
	h.auto.hold = false


# ---------------------------------------------------------------- the pilot
## What was revised: the lesson, warnings, danger from behind, charms, the results.
func _shot_new() -> void:
	var g: Game = G.game
	var h: Hero = G.hero
	G.saved.storm = 3
	main.title()
	await wait(0.8)
	await snap("new_title")
	G.hud.open = "keys"
	await wait(0.2)
	await snap("new_keys")
	G.hud.open = "settings"
	await wait(0.2)
	await snap("new_settings")
	G.saved.storm = 1
	G.hud.open = ""
	h.show_off = false
	G.saved.taught = false
	h.auto = {"want": Vector3.ZERO}
	g.begin(1)
	await wait(2.6)
	await snap("new_lesson1")
	g.step_ = 2
	await wait(5.0)
	await snap("new_lesson3")
	g.step_ = 3
	for i in 200:
		await get_tree().process_frame
		if g.pupil and g.pupil.state == "wind" and g.pupil.t > 0.4:
			break
	h.auto.guard = true
	await snap("new_warning")
	await wait(0.7)
	await snap("new_block")
	G.saved.taught = true
	g.begin(1)
	g.go("idle")
	G.hud._banner = {}
	G.world.bloom(Vector3(0, 0, 10), 16.0)
	h.auto = {"want": Vector3.ZERO}
	h.untouchable = 0.0
	G.cam.yaw = 0.0
	var f := g.add_foe("whirler", Vector3(5, 0, 8))
	var b := g.add_foe("hopper", Vector3(-3, 0, 22))
	f.global_position.y = 0.3
	b.global_position.y = 0.3
	await wait(0.4)
	f.turn = true
	b.turn = true
	f._wind(f.flat_to(h.global_position), 7.0)
	b._wind(b.flat_to(h.global_position), 7.0)
	await wait(0.45)
	await snap("new_behind")
	for x: Actor in g.foes:
		x.queue_free()
	g.foes.clear()
	g.wave = 1
	h.water = 2.2
	h.shine = 100.0
	h.press("e")
	g._offer()
	g.go("choose")
	await wait(2.2)
	await snap("new_charms")
	g._no_charms()
	g.go("idle")
	h.perks = {"red": true, "blade": true}
	G.hud.menu()
	await wait(0.2)
	await snap("new_menu")
	G.hud._close()
	h.press("q")
	await wait(0.9)
	await snap("new_spin")
	g.wave = 3
	g.go("thunder")
	g.t = 2.3
	await wait(1.1)
	await snap("new_arrive")
	await wait(3.0)
	h.locked = null
	g.boss.go("drum")
	g.boss.beats = 3
	g.boss.beat = 0
	await wait(1.35)
	await snap("new_ring")
	h.hurt({"what": "ring", "amount": 9.0, "at": h.global_position + Vector3(0, 0, -3)})
	await wait(3.2)
	await snap("new_lost")
	G.hud.press("rise")
	h.tally = {"rainbow": 12, "pop": 2, "best": 41}
	g.clock = 131.0
	g.falls = 0
	g.blows = [["hop", 1.0, true]]
	G.world.bloom(Vector3.ZERO, 30.0)
	await wait(2.0)
	g._judge()
	g.go("idle")
	G.world.storm_want = 0.0
	G.hud.open = "won"
	await wait(1.0)
	await snap("new_won")


var _again := 0.0
var _stick := 0.0
var _hold := 0.0


## Fights as someone who has played for ten minutes would: sees most things coming, uses everything.
func pilot(delta: float) -> void:
	var h: Hero = G.hero
	var g: Game = G.game
	var a := h.auto
	a.want = Vector3.ZERO
	a.guard = false
	_again -= delta
	_hold -= delta
	var p := h.global_position
	var near: Actor
	var best := INF
	for f: Actor in g.foes:
		if f.alive:
			var l := h.flat_to(f.global_position).length() - f.radius
			if l < best:
				best = l
				near = f
	var press := []
	# what is coming
	var soon := INF
	var ring := false
	for f: Actor in g.foes:
		if f.has_method("danger") and f.alive:
			var s: float = f.danger(p)
			if s < soon:
				soon = s
				ring = f is Boss
	for d: Array in g.drops:
		if not d[4] and d[0].distance_to(h.middle()) < 7.0:
			var s: float = d[0].distance_to(h.middle()) / 9.5
			if s < soon:
				soon = s
				ring = false
	var b := g.boss
	if is_instance_valid(b):
		if b.state == "swipe" and best < 6.4 and b.t < 0.80 / b.pace():
			soon = minf(soon, 0.80 / b.pace() - b.t)
			ring = false
		for s: Array in b.bad_ground():
			var d: Vector3 = p - s[0]
			d.y = 0.0
			if d.length() < s[1]:
				a.want = (d.normalized() if d.length() > 0.2 else Vector3.RIGHT)
				if s[2] < 0.35 and h.dash_t <= 0.0:
					press.append("dash")
				a.press = press
				return
	if near:
		a.aim = h.flat_to(near.global_position).normalized()
		if G.cam.fixed.is_empty():
			G.cam.yaw = lerp_angle(G.cam.yaw, atan2(-a.aim.x, -a.aim.z) + 0.30 * sin(h.age * 0.35), 1.0 - exp(-2.6 * delta))
	if ring and soon < 0.26 and h.grounded and _again < 0.0:
		_again = 0.5
		press.append("jump")
	elif not ring and soon < 0.20:
		_hold = 0.35
	if _hold > 0.0:
		a.guard = true
		a.press = press
		return
	if near == null:
		if g.gifts.size() > 0:
			a.want = h.flat_to(g.gifts[0][1]).normalized()
		elif g.charms.size() > 0:
			a.want = h.flat_to(g.charms[0][1]).normalized() if g.charms[-1][3] > 1.5 else Vector3.ZERO
		elif p.length() > 14.0:
			a.want = -Vector3(p.x, 0, p.z).normalized()
		a.press = press
		return
	if h.shine >= 100.0 and best < 15.0 and h.grounded:
		press.append("r")
	elif best < 4.0 and h.cool.q <= 0.0 and not h.busy():
		press.append("q")
	elif best < 9.0 and h.cool.e <= 0.0 and h.toss.is_empty() and not h.busy():
		press.append("e")
	elif best < 3.4:
		press.append("strike")
	if best > 2.0:
		a.want = a.aim
	a.press = press


## What the hero can do, one thing at a time, each against its own promise.
func _rules() -> void:
	var g: Game = G.game
	var h := fresh()
	var south := Vector3(0, 0, 1)
	# a hopper's leap, met by an umbrella that opens in time
	var f := g.add_foe("hopper", Vector3(0, 0, 11))
	f.global_position.y = 0.4
	f.wait = 0.1
	var t := 0.0
	var popped := false
	while t < 8.0 and not popped:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
		h.auto.aim = h.flat_to(f.global_position).normalized() if is_instance_valid(f) else south
		var soon: float = f.danger(h.global_position) if is_instance_valid(f) and f.alive else INF
		h.auto.guard = soon < 0.18 or h.guarding and h.age - h.guard_since < 0.3
		popped = is_instance_valid(f) and f.state in ["dazed", "gone"]
	ok("opened in time, the blow goes back", popped and h.hp == h.max_hp, "hearts %.1f" % h.hp)
	# late: it is held off and the rain is kept
	h = fresh()
	h.auto.guard = true
	h.auto.aim = -south
	h.water = 0.0
	await wait(0.8)
	var before := h.water
	var got := h.hurt({"amount": 1.0, "at": h.global_position - south * 2.0})
	ok("held open, it takes nothing and fills", got == 0.0 and h.hp == h.max_hp and h.water > before + 0.9, "water %.1f" % h.water)
	h.untouchable = 0.0
	got = h.hurt({"amount": 1.0, "at": h.global_position + south * 2.0})
	ok("from behind it gets through", got > 0.0 and h.hp < h.max_hp)
	# folded, the rain flies
	h = fresh()
	f = g.add_foe("whirler", Vector3(0, 0, 8))
	f.global_position.y = 0.3
	await wait(0.4)
	f.go("rest")
	h.untouchable = 99.0
	h.auto.aim = -south
	h.auto.guard = true
	await wait(0.4)
	h.water = 3.0
	before = f.hp
	h.auto.guard = false
	await wait(0.7)
	ok("let go, the caught rain cuts", f.hp < before - 10.0 and h.water < 1.0, "took %.0f" % (before - f.hp))
	ok("and soaks", f.soaked > 0.0)
	# sun on the soaked
	before = f.hp
	h.strike_one(f, 1.0, {"sun": true, "heavy": true})
	await wait(0.1)
	ok("sun on the soaked: a rainbow", f.soaked <= 0.0 and before - f.hp > 30.0, "took %.0f" % (before - f.hp))
	# thrown back drops
	h = fresh()
	f = g.add_foe("spitter", Vector3(0, 0, 6))
	f.global_position.y = 0.3
	await wait(0.4)
	f.go("rest")
	f.t = -9.0
	g.drop(f.middle(), south * 9.5, 0.34, f)
	before = f.hp
	h.auto.aim = -south
	t = 0.0
	while t < 2.5:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
		if g.drops.size() > 0 and not g.drops[0][4]:
			h.auto.guard = g.drops[0][0].distance_to(h.middle()) < 2.0
	ok("a drop thrown back hits its owner", not is_instance_valid(f) or f.hp < before, "hearts %.1f" % h.hp)
	# up from Rain
	h = fresh()
	h.auto.aim = -south
	h.auto.press = ["e"]
	await wait(0.8)
	h.global_position = h.toss.spot + Vector3(0, 1.4, 0)
	h.grounded = false
	h.vel.y = -4.0
	var high := 0.0
	t = 0.0
	while t < 1.0:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
		high = maxf(high, h.global_position.y)
	ok("Rain in the air throws him up", high > 4.5, "%.1f m" % high)
	await wait(3.6)
	ok("and comes home", h.toss.is_empty())
	# a roof, a glide, an isle, an umbrella asleep
	h = fresh()
	var isle: Vector3 = G.world.sleepers[0][0]
	var hearts := h.max_hp
	var pad: Array = G.world.pads[0]
	h.global_position = pad[0] + Vector3(0, 1.2, 0)
	h.grounded = false
	h.auto.hold = true
	var bounced := 0
	var was := 0.0
	t = 0.0
	while t < 22.0 and h.max_hp == hearts:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
		if h.vel.y > 15.0 and was < 5.0:
			bounced += 1
		was = h.vel.y
		var to := h.flat_to(isle)
		h.auto.want = to.normalized() if to.length() > 0.5 else Vector3.ZERO
		if h.vel.y < 0.0 and h.jumps < 2 and not h.gliding and h.global_position.distance_to(pad[0]) > 6.0:
			h.auto.press = ["jump"]
	ok("a roof throws him up", bounced > 0)
	ok("gliding he reaches an isle and wakes who sleeps there", h.max_hp == hearts + 1.0, "after %.1f s, %.0f m from it" % [t, h.global_position.distance_to(isle)])
	# over the edge
	h = fresh()
	h.global_position = Vector3(0, -4, 58)
	h.grounded = false
	await wait(3.0)
	ok("off the island, the wind brings him back", h.grounded and h.hp == h.max_hp and h.global_position.y > -2.0, str(h.global_position.snapped(Vector3.ONE * 0.1)))
	# both buttons held: a cut and a cover take turns, and not every block is a POP
	h = fresh()
	f = g.add_foe("hopper", Vector3(0, 0, 12))
	f.global_position.y = 0.4
	h.auto.both = true
	h.auto.guard = true
	h.auto.aim = -south
	var popped_ := 0
	var perfect := 0
	for i in 90:
		await get_tree().process_frame
		h.untouchable = 0.0
		if i % 6 == 0:
			var had := int(h.tally.get("pop", 0))
			h.hurt({"amount": 0.01, "at": h.global_position - south * 2.0})
			popped_ += int(h.tally.get("pop", 0)) - had
			perfect += 1
	ok("holding both buttons is no endless POP", popped_ <= perfect / 3, "%d of %d" % [popped_, perfect])
	# somebody right on top of him
	h = fresh()
	f = g.add_foe("hopper", h.global_position)
	f.global_position = h.global_position
	f.grounded = true
	f.go("roam")
	await wait(0.6)
	ok("a spirit on his head stays a spirit", f.global_position.is_finite() and h.global_position.is_finite(), str(f.global_position.snapped(Vector3.ONE * 0.1)))
	# the warning is as long as the blow takes
	h = fresh()
	f = g.add_foe("hopper", Vector3(0, 0, 10))
	f.global_position.y = 0.3
	await wait(0.4)
	h.untouchable = 99.0
	f.go("roam")
	f._wind(f.flat_to(h.global_position), 5.0)
	var mark: MeshInstance3D = f._mark
	t = 0.0
	var gone := -1.0
	while t < 3.0 and f.state != "rest":
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
		if gone < 0.0 and not mark.visible:
			gone = t
	ok("the circle fills until he lands", gone < 0.0 or absf(gone - t) < 0.15, "lands after %.2f s, circle gone after %.2f s" % [t, gone])
	h = fresh()
	g.boss = Boss.new()
	g.add_child(g.boss)
	g.boss.begin()
	g.foes.append(g.boss)
	g.boss.global_position = Vector3(0, 0, 3)
	g.boss.grounded = true
	g.boss.go("sulk")
	g.boss._shock(g.boss.global_position, 13.5, 27.0, 0.5)
	var ripple: Array = G.fx._live[-1]
	t = 0.0
	while h.hp == h.max_hp and t < 3.0:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
	var how: Vector4 = ripple[0].get_instance_shader_parameter("how")
	var seen: float = clampf((G.fx.clock - how.x) / how.y, 0.0, 1.0) * 27.0
	ok("the ring one sees is the ring that hurts", absf(seen - 12.0) < 1.3, "drawn at %.1f m, he stands at 12 m" % seen)
	# a heart that went up with his jump comes back down to him
	h = fresh()
	h.hp = 2.0
	g.gift(h.global_position + Vector3(1.0, 6.5, 0))
	await wait(3.0)
	ok("a heart overhead comes down to him", h.hp > 2.5 and g.gifts.is_empty(), "hearts %.1f" % h.hp)
	# charms: on open ground wherever he stands, and each can be taken
	var blocked := 0
	for i in 60:
		h = fresh()
		h.global_position = G.world.on_land(cos(i * 2.4) * (4.0 + i * 0.38), sin(i * 2.4) * (4.0 + i * 0.38))
		G.cam.yaw = i * 1.7
		g._offer()
		for c: Array in g.charms:
			var free: Vector3 = G.world.push_out(c[1], h.radius)
			if free.distance_to(c[1]) > 0.8 or c[1].y < -5.0:
				blocked += 1
		g._no_charms()
	ok("charms come down where he can walk", blocked == 0, "%d of 180 blocked" % blocked)
	for id: String in Game.CHARMS:
		h = fresh()
		g.wave = 1
		g._offer()
		g._take(id, h.global_position)
		h.hp = h.max_hp
	ok("every charm can be taken", h.perks.size() == 1 and g.state == "calm")
	h = fresh()
	h.perks = {"soak": true}
	f = g.add_foe("whirler", Vector3(0, 0, 13))
	f.global_position.y = 0.3
	await wait(0.4)
	f.go("rest")
	f.t = -30.0
	h.auto.aim = -south
	h.auto.both = true
	await wait(3.0)
	ok("Dripping Edge: five cuts make a rainbow", int(h.tally.get("rainbow", 0)) > 0)
	# three soaked ones: one rainbow after the other, and none is lost
	h = fresh()
	h.untouchable = 99.0
	for i in 3:
		f = g.add_foe("whirler", Vector3(i * 3.0 - 3.0, 0, 11))
		f.global_position.y = 0.3
		f.max_hp = 9000.0
		f.hp = 9000.0
	await wait(0.4)
	for x: Actor in g.foes.duplicate():
		x.soaked = 5.0
		h.strike_one(x, 0.5, {"sun": true})
	ok("rainbows go off one by one", h._arcs.size() == 3, "%d waiting" % h._arcs.size())
	await wait(0.35)
	ok("and all of them do", h._arcs.is_empty() and int(h.tally.get("rainbow", 0)) == 3)
	# the drummer's ring, jumped and not jumped
	for jumps: bool in [true, false]:
		h = fresh()
		g.boss = Boss.new()
		g.add_child(g.boss)
		g.boss.begin()
		g.foes.append(g.boss)
		g.boss.global_position = Vector3(0, 0, 3)
		g.boss.grounded = true
		g.boss.go("sulk")
		g.boss._shock(g.boss.global_position, 13.5, 27.0, 0.5)
		t = 0.0
		while t < 1.5:
			await get_tree().process_frame
			t += minf(get_process_delta_time(), 0.05)
			if jumps and g.boss.danger(h.global_position) < 0.22 and h.grounded:
				h.auto.press = ["jump"]
		ok("the ring passes under a jump" if jumps else "and hurts whoever stands", (h.hp == h.max_hp) == jumps, "hearts %.1f" % h.hp)
	# his temper
	h = fresh()
	g.boss = Boss.new()
	g.add_child(g.boss)
	g.boss.begin()
	g.foes.append(g.boss)
	g.boss.global_position = Vector3(0, 0, 3)
	g.boss.grounded = true
	g.boss.go("rest")
	for i in 12:
		g.boss.hurt({"amount": 10.0, "heavy": true, "daze": 1.0, "popped": i % 3 == 0})
	ok("his temper breaks and he sulks", g.boss.state == "sulk")
	# falling, and getting up again
	h.untouchable = 0.0
	h.hurt({"amount": 99.0, "at": h.global_position + south})
	ok("hearts run out", not h.alive and g.state == "lost")
	await wait(3.0)
	ok("the page for it opens", G.hud.open == "lost")
	G.hud.press("rise")
	await wait(0.3)
	ok("and he gets up", h.alive and h.hp == h.max_hp and g.state == "calm" and G.hud.open == "")
	reached = true


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _tap(k: Key) -> void:
	_key(k, true)
	await wait(0.10)
	_key(k, false)
	await wait(0.05)


func _click(b: MouseButton, down: bool, at := Vector2(800, 450)) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = down
	e.position = at
	Input.parse_input_event(e)


## With a hand on real keys and a real mouse, from the title on.
func _keys() -> void:
	var g: Game = G.game
	var h: Hero = G.hero
	G.saved.taught = false
	main.title()
	await wait(0.6)
	ok("the title is up", G.hud.open == "title" and G.hud._buttons.size() == 4)
	await snap("keys_title")
	var spot := func(id: String) -> Vector2:
		for b: Array in G.hud._buttons:
			if b[1] == id:
				return (b[0] as Rect2).get_center() / G.hud.size * Vector2(get_window().size)
		return Vector2.ZERO
	_click(MOUSE_BUTTON_LEFT, true, spot.call("play"))
	await wait(0.1)
	_click(MOUSE_BUTTON_LEFT, false)
	await wait(0.3)
	ok("a click starts the lesson", g.state == "lesson" and G.hud.open == "" and G.cam.caught)
	h.auto = {}
	var tt := 0.0
	var step_was := -1
	while g.state == "lesson" and tt < 60.0:
		if g.step_ != step_was:
			step_was = g.step_
			for x: Key in [KEY_W, KEY_SPACE]:
				_key(x, false)
			_click(MOUSE_BUTTON_LEFT, false)
			_click(MOUSE_BUTTON_RIGHT, false)
			await wait(1.0)
			tt += 1.0
		match g.step_:
			0: _key(KEY_W, true)
			1:
				await _tap(KEY_SPACE)
				await wait(0.2)
				_key(KEY_SPACE, true)
				await wait(0.05)
				_key(KEY_SPACE, false)
				await wait(0.05)
				_key(KEY_SPACE, true)
				await wait(1.2)
				_key(KEY_SPACE, false)
				await wait(0.8)
				tt += 2.0
			2, 5:
				if g.pupil and g.pupil.grounded:
					_click(MOUSE_BUTTON_LEFT, true)
					if g.step_ == 5 and g.pupil.soaked <= 0.0:
						_click(MOUSE_BUTTON_LEFT, false)
						await wait(0.8)
						_click(MOUSE_BUTTON_RIGHT, true)
						await wait(0.4)
						_click(MOUSE_BUTTON_RIGHT, false)
						await wait(0.6)
						tt += 1.8
			3: _click(MOUSE_BUTTON_RIGHT, true)
			4:
				_click(MOUSE_BUTTON_RIGHT, true)
				await wait(0.5)
				_click(MOUSE_BUTTON_RIGHT, false)
				await wait(0.7)
				tt += 1.2
		await get_tree().process_frame
		tt += minf(get_process_delta_time(), 0.05)
	for x: Key in [KEY_W, KEY_SPACE]:
		_key(x, false)
	_click(MOUSE_BUTTON_LEFT, false)
	_click(MOUSE_BUTTON_RIGHT, false)
	ok("the lesson can be done with these hands", g.state == "calm" and G.saved.taught, "after %.0f s, step %d" % [tt, g.step_])
	g.begin(1)
	await wait(0.4)
	ok("and does not come back", g.state == "calm")
	var from := h.global_position
	_key(KEY_W, true)
	await wait(1.0)
	_key(KEY_W, false)
	ok("W goes ahead", (from - h.global_position).z > 3.0, "%.1f m" % (from - h.global_position).z)
	var y := G.cam.yaw
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(200, 0)
	Input.parse_input_event(m)
	await wait(0.1)
	ok("the mouse turns the view", absf(G.cam.yaw - y) > 0.2)
	await _tap(KEY_SPACE)
	await wait(0.1)
	ok("Space jumps", not h.grounded)
	await _tap(KEY_SPACE)
	_key(KEY_SPACE, true)
	await wait(0.9)
	ok("again, then held: he glides", h.jumps == 2 and h.gliding)
	await snap("keys_glide")
	_key(KEY_SPACE, false)
	await wait(1.6)
	g.go("idle")
	for f: Actor in g.foes.duplicate():
		f.queue_free()
	g.foes.clear()
	var f := g.add_foe("whirler", h.global_position + G.cam.ahead() * 3.0)
	f.global_position.y = 0.3
	await wait(0.3)
	f.go("rest")
	f.t = -30.0
	g.go("wave")
	_click(MOUSE_BUTTON_LEFT, true)
	await wait(0.15)
	ok("the left button cuts", h.act.get("name", "") == "strike")
	await wait(0.6)
	await snap("keys_cut")
	await wait(1.5)
	_click(MOUSE_BUTTON_LEFT, false)
	ok("held, it goes on through all five", h.chain >= 5 and f.hp < f.max_hp, "chain %d" % h.chain)
	await wait(0.6)
	_click(MOUSE_BUTTON_RIGHT, true)
	await wait(0.4)
	ok("the right button opens Sun", h.guarding and h.sun.open > 0.8)
	h.water = 2.2
	await snap("keys_guard")
	_click(MOUSE_BUTTON_RIGHT, false)
	await wait(0.12)
	ok("let go, it folds and Rain fires", not h.guarding and h.act.get("name", "") == "blade")
	await wait(0.6)
	await _tap(KEY_E)
	await wait(0.4)
	ok("E throws Rain", not h.toss.is_empty())
	await _tap(KEY_E)
	await wait(0.6)
	ok("E again calls it back", h.toss.is_empty())
	await _tap(KEY_Q)
	await wait(0.2)
	ok("Q spins", h.act.get("name", "") == "spin")
	await wait(1.7)
	await _tap(KEY_SHIFT)
	ok("Shift dashes", h.dashes == 1)
	await wait(0.5)
	h.shine = 100.0
	await _tap(KEY_R)
	ok("R calls the sunshower", h.act.get("name", "") == "shower")
	await wait(2.4)
	g.go("idle")
	g.add_foe("whirler", h.global_position + G.cam.ahead() * 4.0).global_position.y = 0.3
	await wait(0.4)
	await _tap(KEY_TAB)
	ok("Tab holds a foe", is_instance_valid(h.locked))
	await _tap(KEY_ESCAPE)
	ok("Esc stops the game", g.paused and G.hud.open == "menu" and not G.cam.caught)
	await snap("keys_menu")
	await _tap(KEY_ESCAPE)
	ok("and goes on", not g.paused and G.hud.open == "")
	reached = true


## About a minute for someone who has not seen it.
func _film() -> void:
	var g: Game = G.game
	var h: Hero = G.hero
	main.title()
	Snd.music("dusk_coast")
	await wait(3.2)
	h.auto = {"want": Vector3.ZERO}
	h.show_off = false
	G.hud.open = ""
	g.begin(1)
	var t := 0.0
	while t < 60.0 and not (g.state == "calm" and g.wave == 1 and g.t > 0.8):  # one wave, and a charm taken
		await get_tree().process_frame
		t += get_process_delta_time()
		pilot(get_process_delta_time())
	# up from a roof and over to an isle
	g.go("idle")
	h.fight_until = 0.0
	var isle: Vector3 = G.world.sleepers[0][0]
	var pad: Array = G.world.pads[0]
	h.global_position = pad[0] + Vector3(5.0, 3.0, 4.0)
	h.grounded = false
	h.vel = Vector3.ZERO
	h.auto = {"want": h.flat_to(pad[0]).normalized() * 0.8, "hold": true}
	G.cam.yaw = atan2(-h.flat_to(isle).x, -h.flat_to(isle).z) + 0.35
	G.cam.pitch = -0.20
	G.cam._pivot = h.global_position + Vector3(0, 1.5, 0)
	var hearts := h.max_hp
	t = 0.0
	while t < 9.0 and h.max_hp == hearts:
		await get_tree().process_frame
		t += get_process_delta_time()
		var to := h.flat_to(isle)
		G.cam.yaw = lerp_angle(G.cam.yaw, atan2(-to.x, -to.z) + 0.25, 0.02)
		h.auto.want = to.normalized()
		if h.vel.y < 0.0 and h.jumps < 2 and not h.gliding and h.global_position.distance_to(pad[0]) > 6.0:
			h.auto.press = ["jump"]
	h.auto = {"want": Vector3.ZERO}
	await wait(2.6)
	# the third wave, then the drummer (with a third of his strength, so it fits)
	h.global_position = Vector3(0, 0.3, 14)
	G.cam.yaw = 0.0
	G.cam.pitch = -0.16
	G.cam._pivot = h.global_position
	G.world.bloom(Vector3.ZERO, 20.0, 0.6)
	g.wave = 2
	g.go("calm")
	g.t = 1.5
	G.world.storm_want = 0.6
	t = 0.0
	while t < 20.0 and g.state != "clear":
		await get_tree().process_frame
		g._more = []  # only its first group, so it fits
		t += get_process_delta_time()
		pilot(get_process_delta_time())
	g._more = []
	for f: Actor in g.foes.duplicate():
		f.hurt({"amount": 9999.0, "heavy": true})
	h.shine = 20.0
	g.wave = 3
	g.go("calm")
	g.t = 1.0
	t = 0.0
	while t < 60.0 and g.state != "won":
		await get_tree().process_frame
		t += get_process_delta_time()
		h.hp = maxf(h.hp, 2.0)
		if g.boss and g.boss.max_hp > 1000.0:
			g.boss.max_hp = 760.0
			g.boss.hp = 760.0
			g.boss.temper = 60.0
		pilot(get_process_delta_time())
	h.auto = {"want": Vector3.ZERO}
	await wait(3.0)
	h.auto.want = Vector3(0.3, 0, 1)
	await wait(1.5)
	h.auto.want = Vector3.ZERO
	var at := h.global_position
	h.show_off = true
	for i in 130:
		await get_tree().process_frame
		h.fight_until = 0.0
		G.cam.fixed = {"eye": at + Vector3(1.0 + i * 0.006, 1.15, 4.4), "at": at + Vector3(0.0, 1.35, 0), "fov": 52.0}


## The moves: slowly and close, then as they are played.   --film=moves
func _film_moves() -> void:
	var page := CanvasLayer.new()
	page.layer = 90
	add_child(page)
	var line := Label.new()
	line.position = Vector2(40, 636)
	line.add_theme_font_size_override("font_size", 34)
	line.add_theme_color_override("font_color", Color.WHITE)
	line.add_theme_color_override("font_outline_color", Color("2a2350"))
	line.add_theme_constant_override("outline_size", 12)
	page.add_child(line)
	Snd.music("dusk_coast")
	var list := [["cut1", "1  Rain, rising", 0.22, Vector3(1.9, 1.9, 3.0)], ["cut2", "2  Sun, falling", 0.22, Vector3(-2.2, 1.7, 2.7)], ["cut3", "3  The whirl", 0.25, Vector3(0.6, 3.0, 3.5)], ["cut4", "4  Stab, and both burst open", 0.25, Vector3(2.9, 1.5, 1.6)], ["cut5", "5  The cross", 0.22, Vector3(1.8, 2.3, 3.4)],
		["combo", "All five, as you play them", 1.0, Vector3(0.62, 3.1, 5.9)], ["combo", "All five, as you play them", 1.0, Vector3(3.6, 2.0, 3.0)],
		["throw", "E  Throw", 0.4, Vector3(1.5, 2.2, 4.4)], ["blade", "Let go of the guard: water blade", 0.4, Vector3(1.9, 1.9, 3.6)], ["spin", "Q  Spin", 0.5, Vector3(0.4, 3.2, 4.4)], ["plunge", "In the air: dive", 0.4, Vector3(2.4, 2.4, 4.6)], ["shower", "R  Sunshower", 0.5, Vector3(0.8, 2.6, 5.4)]]
	for m: Array in list:
		G.hud.visible = false
		var h := fresh(16.0)
		h.toss = {}
		h.global_position = G.world.on_land(0.0, 12.0)
		h.face(Vector3(0, 0, -1), true)
		h.auto = {"want": Vector3.ZERO, "aim": Vector3(0, 0, -1)}
		h.fight_until = h.age + 90.0
		var f := Foe.call_down("hopper", h.global_position, 6.0)
		if not G.game.foes.has(f):
			G.game.foes.append(f)
		f.global_position = h.global_position + Vector3(0, 0, -2.0)
		f.go("roam")
		f.tame = 9
		var at := h.global_position
		look(at + m[3], at + Vector3(0, 0.95, -0.8), 50.0)
		line.text = m[1] + ("" if m[2] == 1.0 else "   (slow motion)")
		await wait(0.45)
		Engine.time_scale = m[2]
		var lasts := await _begin_move(m[0])
		var t := 0.0
		while t < lasts + 0.1:
			await get_tree().process_frame
			t += get_process_delta_time()
			var c := at.lerp(h.global_position, 0.75)
			look(c + m[3], c + Vector3(0, 0.95, -0.8), 50.0)
		Engine.time_scale = 1.0
		h.auto = {"want": Vector3.ZERO}
	page.queue_free()
	# and in a fight
	var g: Game = G.game
	G.hero.global_position = Vector3(0, 0.3, 14)
	G.cam.fixed = {}
	G.hud.visible = true
	g.begin(1)
	g.wave = 1
	g.go("calm")
	g.t = 1.5
	G.hero.auto = {"want": Vector3.ZERO}
	var t := 0.0
	while t < 20.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		pilot(get_process_delta_time())


## A storm from the first drop to the rainbow.
func _whole() -> void:
	var g: Game = G.game
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	g.begin(int(G.args.get("storm", "1")))
	var limit := float(G.args.get("limit", "420"))
	var t := 0.0
	var lost := 0
	var hurts := 0.0
	var was := h.hp
	var last := ""
	var every := float(G.args.get("watch", "0"))
	var next_shot := every
	var idle: bool = G.args.get("check") == "idle"
	while t < limit and g.state != "won":
		await get_tree().process_frame
		var d := minf(get_process_delta_time(), 0.05)
		t += d
		if not idle:
			pilot(d)
		if every > 0.0 and t > next_shot:
			next_shot += every
			await snap("watch_%03d" % int(t))
		if h.hp < was:
			hurts += was - h.hp
		was = h.hp
		var now := g.state + str(g.wave)
		if now != last:
			print("%6.1f s  %-10s hearts %.1f  foes %d" % [t, now, h.hp, g.foes.size()])
			last = now
		if g.state == "lost" and g.t > 1.0:
			lost += 1
			if lost > 6:
				break
			g.again()
			G.hud.open = ""
	print("time %.0f s, hearts lost %.1f, fell %d, in bloom %.0f%%" % [t, hurts, lost, 100.0 * G.world.in_bloom()])
	if not idle:
		if g.state != "won":
			print("  he is at %s, act %s, gifts %s, charms %s" % [h.global_position.snapped(Vector3.ONE * 0.1), h.act.get("name", "-"), g.gifts.map(func(c: Array) -> Vector3: return (c[1] as Vector3).snapped(Vector3.ONE * 0.1)), g.charms.map(func(c: Array) -> Vector3: return (c[1] as Vector3).snapped(Vector3.ONE * 0.1))])
		ok("the storm can be weathered", g.state == "won", "state %s, wave %d" % [g.state, g.wave])
		await wait(4.0)
		ok("the small cloud follows", is_instance_valid(g.friend) and g.friend.global_position.distance_to(h.global_position) < 6.0)
		ok("the sky is clear", G.world.storm < 0.05)
	ok("every sound has a file", Snd.missing().is_empty(), str(Snd.missing()))
	reached = true


## Players with a human's limits: they turn slowly, answer late, and only to what is in view.
## masher: the left button and nothing else. turtle: the red umbrella stays open. both: both buttons held down.
## new: cuts, blocks about half of what they see coming, uses a skill now and then. good: most of it.
func person(kind: String, delta: float) -> void:
	var h: Hero = G.hero
	var g: Game = G.game
	var a := h.auto
	a.want = Vector3.ZERO
	a.guard = false
	a.press = []
	_again -= delta
	_hold -= delta
	var near: Actor
	var best := INF
	for f: Actor in g.foes:
		if f.alive:
			var l := h.flat_to(f.global_position).length() - f.radius + (0.0 if G.cam.sees(f.middle()) else 6.0)
			if l < best:
				best = l
				near = f
	var to := Vector3.ZERO
	if near:
		to = h.flat_to(near.global_position).normalized()
	elif g.gifts.size() > 0:
		to = h.flat_to(g.gifts[0][1]).normalized()
	elif g.charms.size() > 0 and g.charms[-1][3] > 4.0:
		to = h.flat_to(g.charms[0][1]).normalized()
	if to != Vector3.ZERO:
		var turn := angle_difference(G.cam.yaw, atan2(-to.x, -to.z))
		G.cam.yaw = wrapf(G.cam.yaw + clampf(turn * 3.0, -2.6, 2.6) * delta, -PI, PI)
	a.aim = G.cam.ahead()
	if near == null:
		a.want = to
		return
	if kind == "both":
		a.guard = true
		a.both = true
		a.want = to * (1.0 if best > 2.2 else 0.0)
		return
	if kind == "turtle":
		a.guard = fposmod(h.age, 6.0) > 0.5
		return
	if kind != "masher":
		var soon := INF
		for f: Actor in g.foes:
			if f.alive and f.has_method("danger") and G.cam.sees(f.middle()):
				soon = minf(soon, f.danger(h.global_position))
		for d: Array in g.drops:
			if not d[4] and G.cam.sees(d[0]):
				soon = minf(soon, d[0].distance_to(h.middle()) / 9.5)
		if g.boss and g.boss.state == "swipe" and best < 6.4:
			soon = minf(soon, 0.8 - g.boss.t)
		if soon < 0.42 and _again < 0.0:
			_again = 0.9
			if randf() < (0.5 if kind == "new" else 0.85):
				_hold = 0.75
				_stick = randf_range(0.0, 0.25)
		if g.boss:
			for s: Array in g.boss.bad_ground():
				var d: Vector3 = h.global_position - s[0]
				d.y = 0.0
				if d.length() < s[1] and s[2] < (0.7 if kind == "new" else 0.95):
					a.want = d.normalized() if d.length() > 0.2 else Vector3.RIGHT
					return
		if _hold > 0.0:
			a.guard = _hold < 0.75 - _stick
			return
		if h.shine >= 100.0:
			a.press.append("r")
		elif randf() < delta * (0.12 if kind == "new" else 0.5):
			a.press.append(["q", "e"].pick_random())
	if best < 3.4:
		a.press.append("strike")
	if best > 2.0:
		a.want = to


func _people() -> void:
	var g: Game = G.game
	var h: Hero = G.hero
	G.settings.storm = G.args.get("ease", "usual")  # not saved: automated
	for kind: String in G.args.get("who", "masher,both,turtle,new,good").split(","):
		seed(int(G.args.get("seed", "7")))
		h.auto = {"want": Vector3.ZERO}
		G.saved.awake = []
		h.max_hp = 5.0
		g.blows.clear()
		g.begin(int(G.args.get("storm", "1")))
		G.hud.open = ""
		var t := 0.0
		var lost := 0
		var at := {}
		var limit := float(G.args.get("limit", "240"))
		while t < limit and g.state != "won" and lost < 8:
			await get_tree().process_frame
			var d := minf(get_process_delta_time(), 0.05)
			t += d
			person(kind, d)
			if not at.has(g.state + str(g.wave)):
				at[g.state + str(g.wave)] = snappedf(t, 0.1)
			if g.state == "lost" and g.t > 1.0:
				lost += 1
				g.again()
				G.hud.open = ""
		var sum := {}
		var unseen := 0
		for b: Array in g.blows:
			sum[b[0]] = sum.get(b[0], 0.0) + b[1]
			unseen += 0 if b[2] else 1
		print("%-7s %-5s after %3.0f s, fell %d times, %d blows (%d from out of view) %s" % [kind, g.state, t, lost, g.blows.size(), unseen, sum])
		print("        ", at)
	reached = true


## A machine that chokes: the drummer and spirits, with pauses of up to two seconds thrown in. It must not fall over.
func _stalls() -> void:
	var h := fresh(10.0)
	G.cam.fixed = {}
	var count := 0
	for turn in int(G.args.get("turns", "4")):
		h.untouchable = 9999.0
		G.game.boss = Boss.new()
		G.game.add_child(G.game.boss)
		G.game.boss.begin(20.0)
		G.game.foes.append(G.game.boss)
		var t := 0.0
		var next := 0.5
		while t < 7.0:
			pilot(get_process_delta_time())
			h.hp = h.max_hp
			h.shine = 100.0
			await get_tree().process_frame
			t += minf(get_process_delta_time(), 0.05)
			if t > next:
				next = t + randf_range(0.1, 0.8)
				OS.delay_msec([60, 250, 900, 2000].pick_random())
				count += 1
			if G.game.foes.size() < 5:
				G.game.add_foe(["hopper", "spitter", "whirler"].pick_random(), Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)))
		for f: Actor in G.game.foes:
			f.queue_free()
		G.game.foes.clear()
		G.game.boss = null
	ok("it survives a choking machine", true, "%d stalls" % count)
	reached = true


func _bench() -> void:
	var h := fresh(10.0)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	G.cam.fixed = {}
	for id: String in ["meadow", "wave", "boss"]:
		h.untouchable = 9999.0
		if id == "wave":
			for k in 6:
				G.game.add_foe(["hopper", "spitter", "whirler"][k % 3], Vector3(cos(k), 0, sin(k)) * 7.0)
		elif id == "boss":
			for f: Actor in G.game.foes:
				f.queue_free()
			G.game.foes.clear()
			G.game.boss = Boss.new()
			G.game.add_child(G.game.boss)
			G.game.boss.begin(50.0)
			G.game.foes.append(G.game.boss)
			G.world.storm_want = 1.0
		var came := 0.0
		var before := Time.get_ticks_usec()
		for k in 90:
			await get_tree().process_frame
			came = maxf(came, (Time.get_ticks_usec() - before) / 1000.0)
			before = Time.get_ticks_usec()
		var c := 0
		var from := Time.get_ticks_usec()
		var worst := 0.0
		var prev := from
		while Time.get_ticks_usec() - from < 8000000:
			if id != "meadow":
				pilot(get_process_delta_time())
			else:
				G.cam.yaw += 0.01
			h.hp = h.max_hp
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - prev) / 1000.0)
			if now - prev > 34000:
				print("  %.0f ms at %.1f s while %s, chain %d, foes %s" % [(now - prev) / 1000.0, (now - from) / 1000000.0, h.act.get("name", "nothing"), h.chain, G.game.foes.map(func(f: Actor) -> String: return f.state)])
			prev = now
			c += 1
		print("%-8s %.0f fps, slowest frame %.0f ms (as they appear: %.0f ms), glass %.1f ms, his body %.1f ms, draws %d" % [id, c / 8.0, worst, came, G.hud.cost / 1000.0, h.cost / 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
