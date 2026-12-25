extends Node
## The game looks at itself: pictures of set scenes, a fight played by a simple pilot, a film, the frame rate.
##   --shots=a,b   pictures into --out     --check   plays the whole storm     --bench   frame rate     --film   the film

var out := "user://"
var main: Node
var bad := 0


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
	if G.args.has("check"):
		await _whole()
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
	var pops := 0
	var idle: bool = G.args.get("check") == "idle"
	while t < limit and g.state != "won":
		await get_tree().process_frame
		var d := minf(get_process_delta_time(), 0.05)
		t += d
		if not idle:
			pilot(d)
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
		ok("the storm can be weathered", g.state == "won", "state %s, wave %d" % [g.state, g.wave])
		await wait(4.0)
		ok("the small cloud follows", is_instance_valid(g.friend) and g.friend.global_position.distance_to(h.global_position) < 6.0)
		ok("the sky is clear", G.world.storm < 0.05)
	ok("every sound has a file", Snd.missing().is_empty(), str(Snd.missing()))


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
		await wait(3.0)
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
			prev = now
			c += 1
		print("%-8s %.0f fps, slowest frame %.0f ms, draws %d" % [id, c / 8.0, worst, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
