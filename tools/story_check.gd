extends Node
## Plays Region 1 headless: `tools/godot.ps1 --headless res://scenes/dusk_coast.tscn '--' --story-check`.
## The real hero walks the real land by key presses, camps wake and sleep, and the story runs from the
## first card to the last. Exits 1 when anything is off. --only=<part> runs one part: road, sights, map, camps, main,
## side, shop, memory or views. The Sea-Gate has its own (scenes/sea_gate.tscn with --gate-check).

var failed := 0
var passed := 0
var world: DuskCoast
var hero: Hero
var _only := ""


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("[StoryCheck] FAILED: ", what)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(7)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.get_slice("=", 1)
	for i in 30:
		await get_tree().physics_frame
	world = get_tree().get_first_node_in_group("story_world")
	hero = world.hero
	var parts := {"road": _walk_the_road, "sights": _sights, "map": _map, "music": _music, "camps": _camps, "main": _main_quests, "side": _side_quests, "shop": _shop, "memory": _memories, "views": _talk_views}
	for id: String in parts:
		if _only == "" or _only == id:
			await parts[id].call()
	print("[StoryCheck] %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


## Holds the movement keys that take the hero towards `to`, as the camera turns them.
func _steer(to: Vector3) -> void:
	var d := CombatMath.flat(to - hero.global_position).normalized()
	var x: float = d.dot(world.rig.ground_right())
	var y: float = d.dot(world.rig.ground_up())
	for a: Array in [["move_right", x], ["move_left", -x], ["move_up", y], ["move_down", -y]]:
		if a[1] > 0.05:
			Input.action_press(a[0], clampf(a[1], 0.0, 1.0))
		else:
			Input.action_release(a[0])


func _walk_the_road() -> void:
	world.camps.paused = true
	_check(hero.is_on_floor(), "the hero stands on the beach")
	var road: Curve3D = world.coast.get_node("Island/MainRoad").curve
	var at := road.get_closest_offset(hero.global_position)
	var frames := 0
	var still := 0
	var last := hero.global_position
	var worst := 0.0
	while at < road.get_baked_length() - 1.0 and still < 4:
		if CombatMath.flat(road.sample_baked(at) - hero.global_position).length() < 1.1:
			at += 0.5
		_steer(road.sample_baked(at))
		await get_tree().physics_frame
		frames += 1
		worst = maxf(worst, absf(hero.global_position.y - road.sample_baked(road.get_closest_offset(hero.global_position)).y))
		if frames % 240 == 0:
			still = still + 1 if hero.global_position.distance_to(last) < 0.6 else 0
			last = hero.global_position
	Controls.release_all()
	print("[StoryCheck] road %.0f of %.0f m in %.0f s, at %s, height off by %.2f at most" % [at, road.get_baked_length(), frames / float(Engine.physics_ticks_per_second), hero.global_position, worst])
	_check(at > road.get_baked_length() - 2.0, "the hero walks the whole road from the wreck to the cave")
	world.camps.paused = false


## Something to see at least every 20 m of the road, nothing of it on the road or in a pack's fighting ground, and the
## road's lamps come back with the lantern of their stretch, and only then.
func _sights() -> void:
	const EVERY := 20.0
	const NEAR := 13.0
	var path: Path3D = world.coast.get_node("Island/MainRoad")
	var road: Curve3D = path.curve
	var along := []
	var all := world.roadside.sights()
	for id: String in all:
		var p := path.to_local(all[id])
		var m := road.get_closest_offset(p)
		if CombatMath.flat(road.sample_baked(m) - p).length() <= NEAR:
			along.append([m, id])
	along.append([road.get_baked_length(), "the end"])
	along.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var last := 0.0
	var widest := 0.0
	for a: Array in along:
		if a[0] - last > EVERY:
			_check(false, "nothing to see from %.0f to %.0f m of the road" % [last, a[0]])
		widest = maxf(widest, a[0] - last)
		last = a[0]
	print("[StoryCheck] %d things to see along the road, the longest stretch without one %.0f m" % [along.size() - 1, widest])
	_check(widest <= EVERY, "something to see every %.0f m of the road" % EVERY)
	var homes := get_tree().get_nodes_in_group("r1_camp")
	for m: MeshInstance3D in world.roadside.find_children("*", "MeshInstance3D", true, false):
		if not m.mesh:
			continue
		var nearest := INF
		var pack := INF
		for v: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			nearest = minf(nearest, CombatMath.flat(road.get_closest_point(v) - v).length())
			for h: Node3D in homes:
				pack = minf(pack, CombatMath.flat(h.global_position - v).length())
		_check(nearest > 2.0, "%s leaves the road free (%.1f m from its middle)" % [m.name, nearest])
		_check(pack > 7.5, "%s stands clear of the packs (%.1f m)" % [m.name, pack])
	for thing: MeshInstance3D in [StoryProps.boat(), StoryProps.crate(), StoryProps.trail_lantern()]:
		var paint := thing.material_override as ShaderMaterial
		_check(thing.mesh != null and paint != null and paint.shader.code.contains("MODEL_MATRIX*vec4(VERTEX"), "the quests' things are the island's own pieces, in paint that knows where they stand")
		thing.free()
	var lamps := world.roadside.lamps
	var burning := func(id: String) -> int: return lamps.filter(func(l: Dictionary) -> bool: return l.by == id and l.lit >= 1.0).size()
	var at := {}
	for l in lamps:
		at[l.by] = Vector3(115.0, 1.5, -28.0)
	_check(at.size() == 6, "every lantern has lamps of its own on the road")
	world.roadside.refresh({}, at, true)
	_check(lamps.all(func(l: Dictionary) -> bool: return l.lit == 0.0), "the road is dark until a lantern burns")
	world.roadside.refresh({"lit_L1": true}, at, false)
	_check(burning.call("L1") == 0, "its lamps don't catch all at once")
	for i in int(0.7 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
	_check(lamps.any(func(l: Dictionary) -> bool: return l.by == "L1" and l.big and l.lit >= 1.0), "the lantern itself catches first")
	for i in 5 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
	_check(burning.call("L1") >= 5 and lamps.all(func(l: Dictionary) -> bool: return l.by == "L1" or l.lit == 0.0), "the hub's lantern brings back the first stretch, and only that")
	world.roadside.refresh({"lit_L1": true, "lit_L2": true}, at, true)
	_check(burning.call("L2") >= 5, "a lantern lit before burns as the map opens")
	world.roadside.refresh(Game.story.flags, at, true)


func put(p: Vector3) -> void:
	hero.global_position = world.ground.on_floor(p + Vector3.UP * 0.5)
	hero.reset_physics_interpolation()
	for i in 4:
		await get_tree().physics_frame


func _camps() -> void:
	hero.god_mode = true
	await _camps_made_ahead()
	var most := 0
	for id: StringName in world.camps.camps:
		var c: Camps.Camp = world.camps.camps[id]
		if world.camps.retired.has(id):  # a quest's own, which comes with its quest
			continue
		await put(c.home)
		for i in 120 * 30:  # the last camp may have to walk home first
			await get_tree().physics_frame
			most = maxi(most, world.camps.active())
			if i > 40 and c.awake and world.camps.alive_in(id) == c.spots.size():
				break
		_check(c.awake and world.camps.alive_in(id) == c.spots.size(), "camp %s wakes whole (%d of %d)" % [id, world.camps.alive_in(id), c.spots.size()])
		for m in c.beasts:
			_check(absf(m.global_position.y - world.ground.floor_y(m.global_position)) < 0.12, "%s stands on the ground (%.2f)" % [m.get_meta("spot"), m.global_position.y - world.ground.floor_y(m.global_position)])
	_check(most <= world.camps.active_limit, "never more than %d awake (%d)" % [world.camps.active_limit, most])
	hero.god_mode = false


## What the loading card does: everyone is made, shown once and asleep at his place, so no camp has to be
## made while the hero walks up to it.
func _camps_made_ahead() -> void:
	world.camps.paused = true
	world.camps.sleep_all()
	await world.camps.build_all()
	await world.camps.show_kinds(get_viewport().get_camera_3d())
	var missing: Array[StringName] = []
	var astir: Array[StringName] = []
	var made := 0
	for id: StringName in world.camps.camps:
		var c: Camps.Camp = world.camps.camps[id]
		made += c.beasts.size()
		if c.beasts.size() < world.camps._wanted(c).size():
			missing.append(id)
		for m in c.beasts:
			if m.visible or m.telegraph.visible or m.is_in_group("enemy") or m.global_position.distance_to(m.home) > 0.01:
				astir.append(m.get_meta("spot"))
	_check(missing.is_empty() and made >= 50, "every camp's monsters are made behind the loading card (%d, missing %s)" % [made, missing])
	_check(astir.is_empty() and world.camps.active() == 0, "and sleep unseen at their places (%s)" % [astir])
	world.camps.paused = false


# ---------------------------------------------------------------- the quests
## Talks to someone and picks the answers whose words begin as given; other choices take the first one.
func _talk(id: String, picks: Array = []) -> void:
	var box := world.story.talk
	if not world.story.talk_to(id):
		_check(false, "%s has something to say" % id)
		return
	picks = picks.duplicate()
	for i in 80:
		if not box.visible:
			break
		if box.naming:
			box.typed = "  Na{omi "
			box.enter_name()
			continue
		box.go_on()
		box.go_on() if not box.can_answer() and box.visible and not box.naming else null
		if box.can_answer():
			var at := 0
			for c in box.choices.size():
				if not picks.is_empty() and String(box.choices[c].say).begins_with(picks[0]):
					at = c
					picks.pop_front()
					break
			box.answer(at)
	_check(not box.visible, "the talk with %s ends (%s)" % [id, box.node])
	box.close()
	_check(picks.is_empty(), "%s was asked everything (%s left)" % [id, ", ".join(picks)])
	await get_tree().process_frame


func _new_game() -> void:
	Game.story.from_save({})
	Game.story_progress.from_save({})
	Game.story_bag.from_save({})
	Game.reset_story_gear()
	Game.quests_done = 0
	hero.switch_class(Hero.Role.FISTS)
	world.camps.paused = true
	world.camps.sleep_all()
	world.story._on_changed()


## Every talk, with the hero on each side of the speaker, in both cameras (D213): the speaker's face looks at the camera
## and stands clear of the box, the answers, the hero and the scenery; and the view he had comes back.
func _talk_views() -> void:
	_new_game()
	var s := Game.story
	s.hero_name = "Naomi"
	for flag: String in ["named", "lit_L1", "lit_L2", "lit_L3"]:
		s.set_flag(flag)
	s.start("s3")
	var w := world.story
	var rig := world.rig
	var hud: Node = get_tree().get_first_node_in_group("hud")
	var cam: Camera3D = rig.camera
	var screen := get_viewport().get_visible_rect().size
	var ids: Array = w.NAMES.keys() + ["shiori"]
	for mode: int in [0, 1]:
		var how := "over the shoulder" if mode else "isometric"
		var bad := {"face": [], "place": [], "hero": [], "hidden": [], "back": [], "hud": []}
		for id: String in ids:
			var person := world.folk.person(id)
			var at: Vector3 = person.global_position if person else (w.STATUES[id][0] if w.STATUES.has(id) else w.LANTERNS["L1"].at)
			for side in 4:
				if id == "lantern" and side != 1:
					continue  # a building stands round the rest of it
				var a := (person.rotation.y if person else 0.0) + side * PI * 0.5 + 0.2 + (PI if id == "lantern" else 0.0)
				var tag := "%s %d" % [id, side]
				rig.set_mode(1 - mode, false)
				rig.set_mode(mode, false)
				hero.global_position = world.ground.on_floor(at + Vector3(sin(a), 0, cos(a)) * (1.5 if person else 2.3) + Vector3.UP * 0.5)
				hero.reset_physics_interpolation()
				for i in 2:
					await get_tree().process_frame
				var size := cam.size
				if id == "lantern":
					w.rest_at("L1")
				elif not w.talk_to(id):
					w.talk.open(id, id)  # nothing to say just now: only its place matters here
					w._frame_talk(id)
				rig._talk_k = 1.0  # there at once
				await get_tree().process_frame
				await get_tree().process_frame
				var shot: TalkShot = rig._talk
				var out := cam.global_basis.z
				if is_finite(shot.face):
					var off := absf(angle_difference(shot.face, atan2(out.x, out.z)))
					if off > deg_to_rad(65.0):
						bad.face.append("%s %d deg" % [tag, rad_to_deg(off)])
				var tall := minf(shot.tall, 2.0) if is_finite(shot.face) else TalkShot.HERO_TALL
				var feet := shot.at if is_finite(shot.face) else shot.hero
				for up: float in [0.6, 1.0]:
					var p := cam.unproject_position(feet + Vector3.UP * tall * up)
					if cam.is_position_behind(feet) or p.x < screen.x * 0.03 or p.x > screen.x * 0.6 or p.y < screen.y * 0.04 or p.y > screen.y * 0.72:
						bad.place.append("%s %s" % [tag, p])
				if shot._covered(cam.global_transform, screen.x / screen.y) > 0.12:
					bad.hero.append(tag)
				if shot.scenery.is_empty():
					bad.hidden.append(tag + " saw no scenery at all")
				if shot._hidden(shot.view) > 0.3:
					bad.hidden.append("%s %.2f" % [tag, shot._hidden(shot.view)])
				if hud._play.visible or world.folk.tags.visible or not rig.talking():
					bad.hud.append(tag)
				Game.toggle_camera()
				if rig.mode != mode:
					bad.back.append(tag + " V")
				w.talk.close()
				rig._talk_k = 0.0
				await get_tree().process_frame
				await get_tree().process_frame
				if rig._talk != null or hero.talks_to != null or world.coast.walker != hero or not world.folk.tags.visible \
						or cam.projection != (Camera3D.PROJECTION_PERSPECTIVE if mode else Camera3D.PROJECTION_ORTHOGONAL) \
						or (mode == 0 and not is_equal_approx(cam.size, size)) or (mode == 1 and not is_equal_approx(cam.near, 0.1)):
					bad.back.append(tag)
		_check(bad.face.is_empty(), "%s: every speaker's face is turned to the camera (%s)" % [how, bad.face])
		_check(bad.place.is_empty(), "%s: it stands clear of the box and the answers (%s)" % [how, bad.place])
		_check(bad.hero.is_empty(), "%s: the hero never stands before it (%s)" % [how, bad.hero])
		_check(bad.hidden.is_empty(), "%s: nor does the scenery (%s)" % [how, bad.hidden])
		_check(bad.hud.is_empty(), "%s: the play HUD and the name plates step aside (%s)" % [how, bad.hud])
		_check(bad.back.is_empty(), "%s: the view he had comes back (%s)" % [how, bad.back])
	rig.set_mode(0, false)
	await _talk_turns()


## They turn to each other, and a scene inside a talk may borrow the camera.
func _talk_turns() -> void:
	var w := world.story
	var rig := world.rig
	for id: String in ["issei", "sachi"]:
		var person := world.folk.person(id)
		for side in 4:
			var a := person.rotation.y + side * PI * 0.5 + 0.2
			hero.global_position = world.ground.on_floor(person.global_position + Vector3(sin(a), 0, cos(a)) * 1.5 + Vector3.UP * 0.5)
			hero.facing_yaw = a
			hero.reset_physics_interpolation()
			for i in 3:
				await get_tree().physics_frame
				await get_tree().process_frame  # the townsfolk look for him once a drawn frame
			w.talk_to(id)
			_check(person.state == "talk", "%s stops work to talk, on side %d" % [id, side])
			# the townsfolk turn by the real clock (npcs.gd), and --fixed-fps runs the game faster than that
			var looks := 0.0
			var until := Time.get_ticks_msec() + 4000
			while Time.get_ticks_msec() < until:
				await get_tree().process_frame
				looks = person.rotation.y + person._model.rotation.y + person._look
				if absf(angle_difference(looks, person.talk_yaw(hero.global_position))) < 0.1 \
						and hero.forward().dot(CombatMath.flat(person.global_position - hero.global_position).normalized()) > 0.995:
					break
			_check(absf(angle_difference(looks, person.talk_yaw(hero.global_position))) < 0.12, "%s looks where the camera expects, from side %d (%.2f, %.2f)" % [id, side, looks, person.talk_yaw(hero.global_position)])
			_check(hero.forward().dot(CombatMath.flat(person.global_position - hero.global_position).normalized()) > 0.99, "and the hero looks at them")
			w.talk.close()
	w.talk_to("issei")
	await get_tree().process_frame
	var place := Node3D.new()
	world.add_child(place)
	place.global_position = Vector3(41, 0, -7)
	rig.look_at_place(place, hero, 7.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(rig.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "a scene inside a talk shows its own place")
	rig.look_at_place(null, hero)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(rig.camera.projection == Camera3D.PROJECTION_PERSPECTIVE and rig.talking(), "and the talk's shot comes back after it")
	place.queue_free()
	w.talk.close()
	await get_tree().process_frame


func _use(spot: String) -> void:
	_check(world.story.spots.use(spot), "F works at %s" % spot)
	await get_tree().process_frame


func _fell(camp: String) -> void:
	world.story._on_cleared(StringName(camp))


func _at_step(key: String, id: String) -> void:
	_check(Game.story.step_id(key) == id, "%s is at %s (%s)" % [key, id, Game.story.step_id(key)])


## The five story quests to the Sea-Gate's door.
func _to_the_gate() -> void:
	var s := Game.story
	_new_game()
	s.start("q1")
	_talk_early()
	await _use("note")
	_at_step("q1", "desk")
	await _talk("haru")
	_check(s.hero_name == "Naomi", "the name is taken down clean (%s)" % s.hero_name)
	_at_step("q1", "clear_1a")
	_fell("1A")
	_at_step("q1", "tags")
	for i in 3:
		world.story.give(&"qitem_ferry_tag")
	_fell("1B")
	_at_step("q1", "lantern")
	await _use("light_L1")
	await _talk("haru")
	_check(s.is_done("q1") and Game.story_bag.count(&"qitem_ferry_tag") == 0, "Quest 1 is done and Haru has the tags")
	if not s.is_active("q2"):
		await _talk("haru")
	_check(s.is_active("q2"), "Quest 2 begins")
	_fell("1D")
	_check(not world.camps.retired.has(&"QC"), "four walkers kneel in the courtyard")
	_fell("QC")
	_check(world.camps.retired.has(&"QC"), "and don't come back")
	_at_step("q2", "memories")
	s.set_flag("saw_knight")
	s.set_flag("saw_swordsman")
	_at_step("q2", "choose")
	await _talk("knight", ["They got", "Take up"])
	_check(hero.role == Hero.Role.LANCER and Game.has_shield() and Game.has_sword(), "a Guardian with pike and shield")
	_check(Game.is_skill_unlocked(&"thrust", hero.role), "who can use them before the quest is handed in")
	await _use("light_L2")
	_fell("2C")
	await _talk("haru")
	_check(s.is_done("q2") and Game.story_gear.owns(&"arm_t1_guardian_boots"), "Quest 2 is done, with its boots")
	Game.story_progress.set_level(maxi(Game.story_progress.level, 2))  # the walkers he fought on the way
	if not s.is_active("q3"):
		await _talk("haru")
	_check(s.is_active("q3"), "Quest 3 begins (level %d)" % Game.story_progress.level)
	await _use("ember")
	for it: Array in [["3A", "T1"], ["3B", "T2"], ["3D", "T3"]]:
		_fell(it[0])
		await _use("light_" + it[1])
	_at_step("q3", "return")
	await _talk("haru")
	_check(s.is_done("q3"), "Quest 3 is done")


func _talk_early() -> void:
	for id: String in ["daikichi", "sachi", "ren", "yuzu", "issei", "shiori", "knight", "swordsman"]:
		await _talk(id)


## The map on M and the minimap (D219): the picture lies where the land does, the marks say what the story says, and a
## burning lantern takes him there.
## The loops come round without a seam, and the music follows the place, the fight, a talk, the toll and the scenes.
func _music() -> void:
	var s := Game.story
	var story := world.story
	for track: String in Music.TRACKS:
		if Music.has(track):
			_loop(track, (Music._players[track] as AudioStreamPlayer).stream)
	_check(Music.has("dusk_coast") and Music.has("tide_cave") and Music.has("boss_warden_p1"), "the coast, the cave and the Warden have music")
	_new_game()
	var on := func(seconds: float) -> void:
		for i in ceili(seconds / 0.05):
			Music._process(0.05)
	var hears := func(track: String) -> bool:
		return Music.now == track and Music._gain.keys().all(func(t: String) -> bool: return is_equal_approx(Music._gain[t], 1.0 if t == track else 0.0))
	var stand := func(p: Vector3) -> void:
		hero.global_position = p
		hero.reset_physics_interpolation()
	stand.call(StoryWorld.BEACH)
	on.call(4.0)
	_check(hears.call("dusk_coast"), "the beach has the coast's music (%s)" % Music.now)
	_check(is_equal_approx(Music.duck, 0.0), "and nothing holds it down")

	# a place with its own track, and what takes its turn while the track isn't there
	var coast: AudioStream = Music._players.dusk_coast.stream
	stand.call(StoryWorld.LANTERNS.L1.at)
	on.call(4.0)
	_check(hears.call("village" if Music.has("village") else "dusk_coast"), "the village plays its own track, or the coast's until there is one")
	var lent: Array[String] = []
	for track: String in ["village", "overland_combat"]:
		if not Music.has(track):
			Music.add_track(track, coast)
			lent.append(track)
	on.call(1.0)
	_check(Music._gain.village > 0.0 and Music._gain.dusk_coast > 0.0, "one place's music fades into the next's")
	on.call(3.0)
	_check(hears.call("village") and Music._players.dusk_coast.stream_paused, "and the last one waits where it was")
	stand.call(StoryWorld.BEACH)
	on.call(Music.STAY * 0.5)
	stand.call(StoryWorld.LANTERNS.L1.at)
	on.call(Music.STAY * 0.8)
	_check(Music.now == "village", "a step over the border changes nothing")

	# a fight
	hero.enter_combat()
	on.call(1.5)
	_check(Music.now == "village", "a swing at the air is no fight")
	stand.call((world.camps.camps.values()[0] as Camps.Camp).home)
	world.camps.paused = false
	for i in 40:
		await get_tree().physics_frame
	hero.god_mode = true
	for i in 240:
		if Music._fighting():
			break
		hero.enter_combat()
		await get_tree().physics_frame
	hero.enter_combat()
	_check(Music._fighting(), "a pack is after him")
	on.call(1.6)
	_check(hears.call("overland_combat"), "a fight has its own music (%s)" % Music.now)
	hero.combat_time = 0.0
	on.call(Music.AFTER_FIGHT - 0.5)
	_check(Music.now == "overland_combat", "it goes on for a moment after the last blow")
	on.call(4.0)
	_check(Music.now != "overland_combat" and not Music._players.overland_combat.playing, "then it ends, to start over the next time (%s)" % Music.now)
	hero.god_mode = false
	world.camps.paused = true
	world.camps.sleep_all()
	for track in lent:
		Music._players[track].queue_free()
		for of: Dictionary in [Music._players, Music._gain, Music._speed]:
			of.erase(track)
	if Music.now in lent:
		Music.now = ""

	# what it makes room for
	stand.call(StoryWorld.BEACH)
	on.call(5.0)
	Sfx.play(&"sea_toll")
	on.call(1.0)
	_check(Music.duck == Music.HUSH_DB, "the toll is heard over the music (%.0f dB)" % Music.duck)
	on.call(4.0)
	_check(Music.duck == 0.0, "which comes back after it")
	Game.set_paused(true)
	on.call(1.0)
	_check(Music.duck == Music.TALK_DB and hears.call("dusk_coast"), "it is softer behind the pause card")
	Game.set_paused(false)
	story.talk_to("haru")
	on.call(1.0)
	_check(Music.duck == Music.TALK_DB, "and under a talk")
	story.talk.close()
	on.call(1.0)
	story.still = true
	on.call(2.5)
	_check(hears.call(""), "a scene can ask for silence")
	story.still = false
	on.call(4.0)
	_check(hears.call("dusk_coast"), "and the music comes back after it")

	# the slider
	var bus := AudioServer.get_bus_index(Music.BUS)
	_check(is_equal_approx(AudioServer.get_bus_volume_db(bus), Music.BUS_DB), "it plays at %.0f dB" % Music.BUS_DB)
	Game.settings_page._show_values()
	Game.settings_page.music.value = 0.0
	on.call(0.1)
	_check(AudioServer.get_bus_volume_db(bus) <= -80.0, "the settings' slider turns it off")
	Game.settings_page.music.value = 1.0
	on.call(0.1)
	_check(is_equal_approx(AudioServer.get_bus_volume_db(bus), Music.BUS_DB) and Game.music_volume == 1.0, "and on again")


## Where the loop comes round it must sound as the piece does when it simply goes on: the file holds half a second more.
func _loop(track: String, stream: AudioStreamOggVorbis) -> void:
	var rate := stream.packet_sequence.sampling_rate
	var step := AudioServer.get_mix_rate() / rate
	var long := stream.beat_count * 60.0 / stream.bpm if stream.bpm > 0.0 else 0.0
	_check(stream.loop and stream.beat_count > 0 and stream.get_length() - long > 0.4, "%s: it loops, before its file ends" % track)
	if long <= 0.0:
		return
	var on := stream.duplicate() as AudioStreamOggVorbis
	on.loop = false
	var heard: Array[PackedVector2Array] = []
	for st: AudioStreamOggVorbis in [stream, on]:
		var play := st.instantiate_playback()
		play.start(long - 0.2)
		var got := PackedVector2Array()
		while got.size() < rate * 0.5:
			got.append_array(play.mix_audio(step, 1024))
		heard.append(got)
		play.stop()
	var off := 0.0
	var loud := 0.0
	for i in int(rate * 0.5):
		off = maxf(off, (heard[0][i] - heard[1][i]).length())
		loud = maxf(loud, heard[1][i].length())
	_check(off < loud * 0.12, "%s: no seam where it comes round (off by %.3f of %.3f)" % [track, off, loud])


func _map() -> void:
	var s := Game.story
	var story := world.story
	var map := story.map
	_new_game()
	var art := Image.load_from_file(ProjectSettings.globalize_path("res://assets/ui/map/dusk_coast.png"))
	var ink := func(p: Vector3) -> Color: return art.get_pixelv(Vector2i(IslandMap.at(p) * Vector2(art.get_size())))
	_check(absf(float(art.get_width()) / art.get_height() - IslandMap.METRES.x / IslandMap.METRES.y) < 0.002, "the map is as wide and high as it says")
	var path: Path3D = world.coast.get_node("Island/MainRoad")
	var on_road := 0
	var spots := 0
	for m in range(0, int(path.curve.get_baked_length()), 4):
		var c: Color = ink.call(path.to_global(path.curve.sample_baked(m)))
		spots += 1
		on_road += int(c.r > 0.75 and c.r - c.b > 0.22 or absf(c.r - c.b) < 0.32 and c.r > c.b + 0.08 and c.r > 0.55)
	print("[StoryCheck] the painted road lies under %d of %d points of the real one" % [on_road, spots])
	_check(on_road >= spots * 0.9, "the painted road is where the road is")
	for sea: Vector3 in [Vector3(180, 0, -60), Vector3(-20, 0, -100), Vector3(150, 0, -215)]:
		var c: Color = ink.call(sea)
		_check(c.b > c.r + 0.1, "the map has water at %s" % sea)
	for row: Array in [["Shipwreck Beach", StoryWorld.BEACH], ["Haru's Landing", StoryWorld.LANTERNS.L1.at], ["Pine Shore Shrine", StoryWorld.LANTERNS.L2.at],
			["The Sea-Gate", StoryWorld.LANTERNS.L3.at], ["South-West Meadow", Vector3(60, 2, -67)], ["Shrine Forest", Vector3(51, 12.5, -154)],
			["Standing Stones", Vector3(193, 12.5, -158)], ["Volcanic Terraces", Vector3(255, 8.5, -141)]]:
		_check(IslandMap.place(row[1]) == row[0], "%s is called so (%s)" % [row[0], IslandMap.place(row[1])])

	# the marks
	var kinds := func() -> Array: return IslandMap.errands(story.stands).map(func(e: Dictionary) -> int: return e.mark)
	_check(IslandMap.lanterns().all(func(l: Dictionary) -> bool: return l.mark == IslandMap.Mark.DARK), "the lanterns are dark on a new map")
	s.start("q1")
	_check(kinds.call() == [IslandMap.Mark.GOAL], "the first quest is the only errand on it %s" % [kinds.call()])
	_check(story.why_no_light("L2") != "" and not story.follow_light("L2"), "a dark lantern takes nobody anywhere")
	for key: String in ["q1", "q2"]:
		Game.story_progress.quests.append(StoryLog.quest(key).id)
	s.active.clear()
	for f: String in ["named", "class", "lit_L1", "lit_L2"]:
		s.flags[f] = true
	Game.story_progress.set_level(2)
	var new := IslandMap.errands(story.stands)
	_check(new.size() >= 3 and new.all(func(e: Dictionary) -> bool: return e.mark == IslandMap.Mark.NEW), "people with something to ask have a mark each (%d)" % new.size())
	_check(new.any(func(e: Dictionary) -> bool: return e.rows.size() > 1), "two requests of one person share a mark")
	for e in new:
		_check(CombatMath.flat(e.at - world.folk.person(StoryLog.quest(e.rows[0][0]).giver).global_position).length() < 0.1, "and it stands where they do")
	s.start("s1")
	s.start("s2")
	s.track("s1")
	_check(IslandMap.Mark.OTHER_GOAL in kinds.call() and IslandMap.Mark.GOAL in kinds.call(), "the followed quest looks different from another")

	for row: Array in [[Vector3.FORWARD, 0.0], [Vector3.RIGHT, 90.0], [Vector3.LEFT, -90.0]]:
		_check(is_equal_approx(rad_to_deg(IslandMap.bearing(row[0])), row[1]), "north is up: %s points %d degrees off it" % row)

	# the window
	var press := func(action: StringName) -> void:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = true
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
	story.put_hero(StoryWorld.BEACH)
	await press.call(&"world_map")
	_check(map.visible and Game.is_modal_open(), "M opens the map")
	await press.call(&"world_map")
	_check(not map.visible and not Game.is_modal_open(), "and closes it")
	await press.call(&"quest_log")
	await press.call(&"world_map")
	_check(map.visible and get_tree().get_nodes_in_group("modal_window").filter(func(w: Node) -> bool: return w.visible).size() == 1, "one window at a time")
	await press.call(&"pause")
	_check(not map.visible and not get_tree().paused, "Esc closes it and doesn't pause")
	map.open()
	for i in map.marks.size():
		_check(MapWindow.MAP.has_point(map.marks[i].at) and map._mark_at(map.marks[i].at) == i, "mark %d is on the map and can be pointed at" % i)
	var mark := func(id: String) -> int:
		for i in map.marks.size():
			if map.marks[i].kind == "lantern" and map.marks[i].id == id or map.marks[i].kind == "errand" and id in map.marks[i].id:
				return i
		return -1
	map.click(mark.call("s2"))
	_check(s.tracked == "s2", "a click on a quest's mark puts it on the tracker")

	# following a light
	var from := hero.global_position
	hero.enter_combat()
	map.click(mark.call("L2"))
	_check(map.visible and hero.global_position.distance_to(from) < 1.0 and story.why_no_light("L2") == "Not in a fight", "no lantern takes him out of a fight")
	hero.combat_time = 0.0
	map.click(mark.call("L3"))
	_check(map.visible, "a dark one does nothing")
	map.click(mark.call("L2"))
	for i in 6:
		await get_tree().process_frame
	_check(not map.visible and CombatMath.flat(hero.global_position - StoryWorld.LANTERNS.L2.stand).length() < 0.5 and s.flags.at == "L2", "a burning one takes him there")
	_check(CombatMath.flat(world.rig.global_position - hero.global_position).length() < 1.0 and not story.busy, "and the camera is there with him")
	_check(story.why_no_light("L2") == "You are here", "where he stands already isn't a journey")
	story.cards.instant = false
	map.open()
	map.click(mark.call("L1"))
	for i in 5:
		await get_tree().process_frame
	hero.enter_combat()
	for i in int(1.6 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
	_check(CombatMath.flat(hero.global_position - StoryWorld.LANTERNS.L2.stand).length() < 3.0 and not story.busy, "a fight on the way keeps him where he was")
	hero.combat_time = 0.0
	story.cards.instant = true

	# the minimap
	var small: MiniMap = world.get_node("HUD").minimap
	hero.global_position = Vector3(60, 2.4, -88)
	world.camps.paused = false
	for i in 150:
		await get_tree().physics_frame
	small._look = 0.0
	small.tick(0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var near := 0
	for n in get_tree().get_nodes_in_group("enemy"):
		var foe := n as Monster
		if foe and foe.visible and foe.state != Monster.State.DEAD and CombatMath.flat(foe.global_position - hero.global_position).length() < MiniMap.REACH - 4.0:
			near += 1
	map.open()
	small.tick(0.0)
	_check(not small.visible, "the big map takes the small one's place")
	map.close()
	small.tick(0.0)
	_check(small.visible and near >= 3 and small.foes >= near, "the minimap has a dot for each of the %d foes around him (%d)" % [near, small.foes])
	_check(small.goal_at.is_finite() and small.goal_at.length() <= MiniMap.RIM + 0.1, "and the followed quest, at its rim when it is far")
	Game.hero_held = true
	small.tick(0.0)
	_check(not small.visible, "it is gone while a scene plays")
	Game.hero_held = false
	_new_game()


func _main_quests() -> void:
	var s := Game.story
	await _to_the_gate()
	if Game.story_progress.level < 3:
		await _talk("haru")
		_check(not s.is_active("q4"), "Quest 4 waits for level 3")
		Game.story_progress.set_level(3)
	await _talk("haru")
	_check(s.is_active("q4"), "Quest 4 begins")
	for id: String in ["4A", "4B", "4C"]:
		_fell(id)
	await _use("light_L3")
	await _talk("issei")
	_at_step("q4", "return")
	_check(world.folk.person("shiori").data.name != "Shiori", "nobody knows her name yet")
	await _talk("shiori")
	_check(s.is_done("q4") and s.holds("flag:met_shiori"), "Quest 4 is done")
	_check(world.folk.person("shiori").data.name == "Shiori", "her plate has her name")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveManager.snapshot()))
	var before := JSON.stringify(s.to_save(), "", true)
	_new_game()
	SaveManager.restore(saved)
	_check(JSON.stringify(s.to_save(), "", true) == before, "the story comes back from a save as it was")
	_check(world.story.start_place() == StoryWorld.LANTERNS.L3.stand, "and he wakes at the last lantern")
	s.start("q5")
	for f: String in ["in_cave", "landed", "landed_told", "chest", "leaf", "quiet"]:
		s.set_flag(f)
	world.story.finish("q5")
	_check(s.is_done("q5") and not world.story.rings(), "Quest 5 is done and the bell is quiet")
	await _talk("haru")
	await _talk("shiori", ["Rest"])
	for id: String in ["haru", "daikichi", "sachi", "ren", "yuzu", "issei", "knight", "swordsman"]:
		await _talk(id)
	var total := 0
	var all: Dictionary = DataDB.table(&"quests").quests
	for q: Dictionary in StoryLog.table().values():
		total += int(all[q.id].rewards.exp)
	print("[StoryCheck] the 13 quests pay %d EXP" % total)


func _side_quests() -> void:
	var s := Game.story
	await _to_the_gate()
	Game.story_progress.set_level(3)
	await _talk("ren")
	_check(s.is_active("s1"), "Ren asks")
	await _use("crate1")
	_check(not world.story.spots.use("crate2"), "the second crate is under water")
	world.story.toll()
	for i in 200:
		await get_tree().physics_frame
	_check(world.story.sea.is_dry(), "the bell draws the sea back")
	await put(Vector3(35, 0.4, -5.5))
	_check(hero.global_position.y > -0.4 and hero.is_on_floor(), "the seabed can be walked (%.2f)" % hero.global_position.y)
	await _use("crate2")
	await _use("crate3")
	for i in 1300:
		await get_tree().physics_frame
	_check(not world.story.sea.is_dry() and hero.global_position.z < -10.0, "the water comes home and puts him on the beach (%s)" % hero.global_position)
	await _talk("ren")
	await _talk("yuzu")
	_check(s.is_active("s2"), "Yuzu asks")
	world.camps.paused = false
	await put(Vector3(24, 4.2, -84))
	for i in 240:
		await get_tree().physics_frame
	var washers: Camps.Camp = world.camps.camps[&"1C"]
	_check(washers.awake and washers.beasts.all(func(m: Monster) -> bool: return m.docile), "the washers don't mind him")
	world.story.toll()
	await get_tree().physics_frame
	for i in 3:
		await _use("peg")
	_check(Game.story_bag.count(&"qitem_indigo_cloth") == 1, "three pegs while they bow, and the cloth is his")
	_check(washers.beasts.all(func(m: Monster) -> bool: return m.docile), "and none of them turned round")
	world.camps.sleep_all()
	world.camps.paused = true
	await _use("shirt")
	await _talk("yuzu")
	await _talk("sachi")
	_check(s.is_active("s3"), "Sachi asks")
	world.camps.paused = false
	for id: String in ["S3A", "S3B"]:
		await put(world.camps.camps[StringName(id)].home + Vector3(2, 0, 0))
		for i in 200:
			await get_tree().physics_frame
		await _use("bell_" + id)
	world.camps.sleep_all()
	world.camps.paused = true
	_fell("2B")
	await _use("bell_2B")
	_at_step("s3", "hang")
	await _talk("eave", ["The heavy", "The middle", "The small"])
	await _talk("sachi")
	_check(s.is_done("s3"), "the bells are up")
	for key: String in ["s4", "s5"]:
		if not s.is_active(key):
			s.start(key)
		_check(s.is_active(key), "%s can be taken" % key)
	world.story.spots.spots.page.at = SideQuests.PAGES[0]
	await _use("page")
	await _talk("haru")
	_check(s.is_done("s4"), "the page is back")
	_fell("3B")
	await _use("stone1")
	await _use("stone3")
	_check(not s.holds("flag:stones"), "the wrong stone starts it again")
	await _use("stone1")
	await _use("stone2")
	for i in 80:
		var a := i / 72.0 * TAU
		hero.global_position = SideQuests.STONES[2] + Vector3(sin(a) * 2.0, 0.1, cos(a) * 2.0)
		await get_tree().physics_frame
	await get_tree().process_frame
	_check(s.holds("flag:stones"), "round the third, and the circle opens")
	await _talk("haru")
	_check(s.is_done("s5"), "Haru hears of the timetable")
	await _talk("sachi")
	_check(s.is_active("s6"), "Sachi asks again")
	_fell("3C")
	await _use("brazier")
	await _talk("sachi")
	_check(s.is_done("s6"), "the brazier is out")
	s.start("q4")
	for id: String in ["4A", "4B", "4C"]:
		_fell(id)
	await _use("light_L3")
	await _talk("issei")
	await _talk("shiori")
	await _talk("issei")
	_check(s.is_active("s7"), "Issei asks")
	s.flags["slain_4B3U"] = true
	s.happen("kill:4B3U")
	await _use("censer")
	await _use("ash")
	_at_step("s7", "escort")
	for i in 4:
		for w in 3000:
			await get_tree().physics_frame
			if world.story.side._waiting or s.holds("flag:relief"):
				break
			if world.story.side.shade:
				hero.global_position = world.story.side.shade.global_position + Vector3(1.4, 0.05, 0)
		if i < 3:
			await _use("post%d" % i)
	_check(s.holds("flag:relief"), "the shade reaches the pier (%s)" % (world.story.side.shade.global_position if world.story.side.shade else Vector3.ZERO))
	await _talk("issei")
	_check(s.is_done("s7"), "Issei's relief came")
	await _talk("issei")
	_check(s.is_active("s8"), "Issei asks for the cord")
	world.camps.paused = false
	await put(Vector3(281, 12.5, -170))
	for i in 240:
		await get_tree().physics_frame
	var elite := world.story.side._elite()
	_check(elite != null and elite.docile, "the watcher lets him come close")
	if elite:
		await put(elite.global_position + Vector3(1.6, 0, 0))
		world.story.toll()
		for i in 500:
			await get_tree().physics_frame
	_check(str(s.flag("headland")) == "spared", "standing beside him through a toll earns the cord")
	var scrolls := Game.story_bag.count(&"item_checkpoint_scroll")
	await _talk("issei")
	_check(s.is_done("s8") and Game.story_bag.count(&"item_checkpoint_scroll") == scrolls + 1 and Game.story_wardrobe.item_in(&"cape") == &"", "and it pays a Checkpoint Scroll, without the Pine Cape for now (D222)")
	world.camps.paused = true


func _shop() -> void:
	_new_game()
	_check(Shop.wares().is_empty(), "nothing for sale before Quest 1")
	var p := Game.story_progress
	p.complete_quest(StoryLog.quest("q1").id)
	Game.story.flags["class"] = "guardian"
	p.gain(0, 2000)
	var had := p.coins
	_check(Shop.buy(&"pot_hp_small") == "" and p.coins == had - 4 and Game.story_bag.count(&"pot_hp_small") > 0, "a potion costs 4")
	_check(Shop.buy(&"arm_t1_guardian_armor") != "", "no armor before Quest 2")
	_check(Shop.buy(&"bag_ferry_satchel") == "" and Game.story_bag.slots() == 23, "the satchel adds 3 slots")
	_check(Shop.buy(&"bag_cedar_pack") == "Needs level 4", "the next bag needs level 4")
	p.complete_quest(StoryLog.quest("q2").id)
	_check(Shop.buy(&"arm_t1_guardian_armor") == "", "Tier 1 after Quest 2")
	var wares := Shop.wares()
	_check(not wares.any(func(w: Dictionary) -> bool: return ItemDB.slot(w.id) == &"weapon" or w.id == &"food_salted_pine_skewer" or ItemDB.role_of(w.id) == &"duelist"), "no weapons, no skewer, nothing of the other class")
	had = p.coins
	var cell := -1
	for i in Game.story_bag.cells.size():
		if Game.story_bag.cells[i].get("id") == &"arm_t1_guardian_armor":
			cell = i
	_check(Shop.sell(cell) == "" and p.coins == had + 6, "he pays a quarter")
	for it: Array in [["q3", 0], ["q4", 0], ["q5", 0]]:
		p.complete_quest(StoryLog.quest(it[0]).id)
	_check(Shop.wares().any(func(w: Dictionary) -> bool: return w.id == &"sec_t2_kite") and Shop.buy(&"cos_woven_rain_kasa") == "", "Tier 2 and keepsakes after the cave")
	Game.story_gear.grant(&"wpn_t2_pike")
	_check(Shop.reforge(&"wpn_t2_pike") == "Needs level 7", "reforging needs level 7")
	p.set_level(7)
	Game.story_bag.add(&"mat_shrine_iron_ingot", 3)
	had = p.coins
	_check(Shop.reforge(&"wpn_t2_pike") == "" and p.coins == had - 500 and Game.story_gear.item_in(&"weapon") == &"wpn_t3_pike" and Game.story_bag.count(&"mat_shrine_iron_ingot") == 1, "600 less two ingots")
	p.spend(p.coins)
	_check(Shop.buy(&"pot_hp_small") == "Not enough coins", "no credit")
	var shop := world.story.shop
	shop.open()
	for i in 3:
		shop.show_tab(i)
		await get_tree().process_frame
	_check(shop.visible and Game.is_modal_open(), "the shop opens")
	shop.close()


func _memories() -> void:
	_new_game()
	hero.switch_class(Hero.Role.FISTS)
	for role: String in ["guardian", "duelist"]:
		var m := world.story.memory
		m.begin(role)
		_check(m.running and hero.role == (Hero.Role.LANCER if role == "guardian" else Hero.Role.SWORDSMAN) and Game.has_sword(), "%s: armed as they were" % role)
		_check(Game.is_skill_unlocked(SkillCatalog.skill_on(&"attack", hero.role), hero.role), "%s: and can attack" % role)
		_check(SaveManager.snapshot().equipment.owned.is_empty(), "%s: the save keeps his own gear" % role)
		for i in 60:
			await get_tree().physics_frame
		_check(m.standing() > 0, "%s: walkers come (%d)" % [role, m.standing()])
		var exp := Game.story_progress.exp_c
		hero.hp = 5.0
		for i in 3:
			await get_tree().physics_frame
		_check(hero.hp == hero.max_hp and m.running, "%s: falling starts it again" % role)
		for i in 6000:
			await get_tree().physics_frame
			hero.hp = hero.max_hp
			for b in m._camp.beasts:
				if m._t > 0.5 and b.state != Monster.State.DEAD and b.can_be_hit():
					b.hp = 0.0
					b._die()
			if not m.running:
				break
		_check(not m.running and hero.role == Hero.Role.FISTS and not Game.has_sword(), "%s: over, and he has his own hands back" % role)
		_check(Game.story_progress.exp_c == exp, "%s: it pays nothing" % role)
		_check(Game.story.holds("flag:saw_" + ("knight" if role == "guardian" else "swordsman")), "%s: seen" % role)
