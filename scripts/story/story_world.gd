class_name StoryWorld
extends Node3D
## Region 1's story on the island: it hears what happens (a camp falls, a lantern is lit, someone is talked
## to), moves the quests on, and plays the scenes. StoryLog holds what is saved; SideQuests has the eight
## side quests' own places. From Deliverables/design/story/region1-story.md.

signal tolled

const CAVE := Vector3(255.0, 1.53, -94.0)
const BEACH := Vector3(43.6, 0.9, -26.0)
const LANTERNS := {
	"L1": {"at": Vector3(115.0, 1.5, -28.0), "stand": Vector3(113.0, 1.5, -28.0), "title": "Haru's Landing", "when": "flag:named"},
	"L2": {"at": Vector3(99.0, 12.5, -148.0), "stand": Vector3(97.0, 12.5, -148.0), "title": "Pine Shore Shrine", "when": "flag:class"},
	"L3": {"at": Vector3(258.0, 1.53, -91.0), "stand": Vector3(256.0, 1.53, -91.0), "title": "The Sea-Gate", "when": "done:q3"},
}
const TRAIL := {"T1": ["3A", Vector3(166.0, 12.5, -163.0)], "T2": ["3B", Vector3(196.0, 12.5, -154.0)], "T3": ["3D", Vector3(219.0, 12.5, -183.0)]}
const LANTERN_FLAME := 1.83  ## m, the middle of a big lantern's paper
const LIGHT_TIME := 1.2  ## s, from the click on the map to the lantern
const TOLL_EVERY := 240.0
const TOLL_NEAR := 25.0
const NEEDS_TOLL := {"s1": Vector3(41, 0.5, -10), "s2": Vector3(24, 4.2, -94), "s6": Vector3(182, 12.5, -131), "s8": Vector3(281, 12.5, -176)}

## Shiori's lines by when they are said; a set is used up before one comes again.
const LINES := {
	"fell_early": ["Not this page. Get up.", "Not here either.", "I have your place. Go on."],
	"fell": ["There you are. Page and line.", "You're only dead if I lose count.", "I've died once. Don't bother.",
			"Slower. Nothing here is in a hurry but you.", "That one hurt to watch. Again?", "I folded the corner down. Start from there."],
}
const NOTE := "When I'm gone, take the crossing. Don't be afraid of the water.\n— — — will — — — you in.\nHaru keeps the book. Be polite. He's proud of it."

var world: DuskCoast
var story: StoryLog
var spots: StorySpots
var talk: TalkBox
var _clear := Node3D.new()  ## where the scenery opens for a talk's camera
var _scenery: Array[Array] = []  ## [mesh node, its box on the map, whether it opens so]
const TALK_SIGHT := 6.0
var cards: StoryCards
var shop: ShopWindow
var sea: LowWater
var map: MapWindow
var side: SideQuests
var memory: MemoryScene
var scripted := true  ## scenes play and the bell keeps its own time; off in automated runs
var toll_in := TOLL_EVERY
var busy := false  ## a scene is on
var still := false  ## no music: the crossing, and what comes after the letter
var _glows := {}
var _road_known := false  ## the road's lamps have been set once, as the map opened


func _ready() -> void:
	world = get_parent()
	story = Game.story
	scripted = not Game.automated
	story.known = _known
	spots = StorySpots.new()
	add_child(spots)
	spots.hero = world.hero
	spots.folk = world.folk
	sea = LowWater.new()
	add_child(sea)
	sea.join_shore(world.coast)
	sea.forever = story.holds("flag:landed")
	sea.back.connect(_on_water_back)
	cards = StoryCards.new()
	cards.instant = Game.automated
	world.add_child.call_deferred(cards)
	shop = ShopWindow.new()
	world.add_child.call_deferred(shop)
	world.add_child.call_deferred(QuestWindow.new())
	var tracker := QuestTracker.new()
	tracker.hero = world.hero
	tracker.rig = world.rig
	world.add_child.call_deferred(tracker)
	map = MapWindow.new()
	map.story_world = self
	world.add_child.call_deferred(map)
	(world.get_node("HUD").minimap as MiniMap).world = world
	talk = TalkBox.new()
	world.add_child.call_deferred(talk)
	talk.acted.connect(do)
	talk.closed.connect(_on_talk_closed)
	talk.named.connect(func(_n: String) -> void: Game.save_wanted.emit())
	add_child(_clear)
	memory = MemoryScene.new()
	memory.world = self
	add_child(memory)
	side = SideQuests.new()
	side.world = self
	add_child(side)
	_put_lanterns()
	_put_main_spots()
	Music.follow(self, music)
	world.camps.cleared.connect(_on_cleared)
	world.camps.fell.connect(_on_fell)
	story.changed.connect(_on_changed)
	story.stepped.connect(_on_stepped)
	story.finished.connect(_on_finished)
	Game.story_progress.leveled_up.connect(func(_l: int) -> void: _on_changed())
	world.hero.died.connect(_on_hero_died)
	_on_changed()
	_arrive()


# ---------------------------------------------------------------- arriving
## Where the hero stands when the island opens: the last lantern he lit or rested at, or the beach.
func start_place() -> Vector3:
	var at := str(story.flag("at"))
	if at == "gate":
		return Vector3(253.0, 1.53, -92.5)
	return LANTERNS[at].stand if LANTERNS.has(at) else BEACH


func _arrive() -> void:
	put_hero(start_place())
	if not scripted:
		return
	if story.is_new():
		_opening.call_deferred()
	elif story.holds("flag:leaf,!flag:quiet"):
		_quiet.call_deferred()
	elif bool(story.flag("fell")):
		story.set_flag("fell", false)
		_after_fall.call_deferred()


func put_hero(p: Vector3) -> void:
	var h := world.hero
	h.global_position = p + Vector3.UP * 0.05
	h.velocity = Vector3.ZERO
	h.reset_physics_interpolation()


func _after_fall() -> void:
	await wait(0.8)
	if story.holds("flag:met_shiori"):
		cards.say("Shiori", next_line("fell"))
	else:
		cards.say("", next_line("fell_early"))


func next_line(kind: String) -> String:
	var n := int(story.flags.get("said_" + kind, 0))
	story.flags["said_" + kind] = n + 1
	return LINES[kind][n % (LINES[kind] as Array).size()]


func _on_hero_died() -> void:
	if memory.running:
		return
	story.flags["fell"] = true


# ---------------------------------------------------------------- what the story asks of the world
## What fits where he is, best first (Music).
func music() -> Array[String]:
	if still:
		return []
	if talk.visible and talk.who == "shiori":
		return ["shiori_theme", "dusk_coast"]
	match IslandMap.place(world.hero.global_position):
		"Haru's Landing": return ["village", "dusk_coast"]
		"Pine Shore Shrine": return ["pine_shrine", "dusk_coast"]
		"Shipwreck Beach" when not story.is_done("q1"): return ["shipwreck", "dusk_coast"]
	return ["dusk_coast"]


## What was done before a step began to wait for it.
## The log outlives the island: in the cave nobody is left to ask.
func _exit_tree() -> void:
	story.known = func(_what: String, _n: int) -> bool: return false


func _known(what: String, n: int) -> bool:
	var p := what.split(":")
	match p[0]:
		"clear": return story.flags.has("down_" + p[1])
		"kill": return story.flags.has("slain_" + p[1])
		"lit": return story.flags.has("lit_" + p[1])
		"got": return Game.story_bag.count(StringName(p[1])) >= n
	return false


func do(action: String) -> void:
	var p := action.split(":")
	match p[0]:
		"start": story.start(p[1])
		"finish": finish(p[1])
		"flag": story.set_flag(p[1], p[2] if p.size() > 2 else true)
		"shop": shop.open()
		"toll": _failed_swings()
		"memory": memory.begin(p[1])
		"class": choose_class(p[1])
		"cave": enter_cave(p[1])
		"rest": rest()
		"travel": travel(p[1])
		_: side.do(action)
	Game.save_wanted.emit()


func finish(key: String) -> void:
	var q := StoryLog.quest(key)
	var handed: Array[StringName] = []
	for s: Dictionary in q.steps:
		for g: Dictionary in s.goals:
			if String(g.what).begins_with("got:"):
				handed.append(StringName(String(g.what).trim_prefix("got:")))
	if not story.finish(key):
		push_error("[StoryWorld] %s isn't ready to finish" % key)
		return
	for id in handed:
		Game.story_bag.remove(id, Game.story_bag.count(id))
	var gifts: Dictionary = q.items.duplicate()
	gifts.merge(q.class_items.get(str(story.flag("class")), {}))
	for id: String in gifts:
		give(StringName(id), int(gifts[id]))
	Game.save_wanted.emit()


## Puts something in the hero's hands; nothing a quest gives is ever lost to a full bag.
func give(id: StringName, n := 1) -> void:
	match ItemDB.type(id):
		"cosmetic":
			Game.unlock_cosmetic(id)
		"gear":
			Game.grant_item(id)
		"quest":
			Game.story_bag.add(id, n)
			story.happen("got:" + id, n)
		_:
			var left := Game.story_bag.add(id, n)
			for i in left:
				Game.story_bag.keep(id)
	Game.looted.emit(id, n)


func _on_cleared(camp: StringName) -> void:
	story.flags["down_" + camp] = true
	story.happen("clear:" + camp)
	side.on_cleared(camp)
	_on_changed()


func _on_fell(camp: StringName, spot: StringName, monster: Monster) -> void:
	if camp == &"1B" and story.is_active("q1") and Game.story_bag.count(&"qitem_ferry_tag") < 3:
		give(&"qitem_ferry_tag")
		if Game.story_bag.count(&"qitem_ferry_tag") == 3 and story.hero_name != "":
			cards.say("A wooden tag, off the bow of your boat", story.half_name(), HudKit.GOLD, 4.5)
	story.flags["slain_" + spot] = true
	story.happen("kill:" + spot)
	side.on_fell(spot, monster)


## The story moved: who stays away, what is on the map, what the bell does.
func _on_changed() -> void:
	var camps := world.camps
	for id: String in ["1C", "S3A", "S3B"]:
		if story.is_done({"1C": "s2"}.get(id, "s3")):
			camps.retired[StringName(id)] = true
	if story.is_done("s7") or story.flags.has("slain_4B3U") and story.is_active("s7"):
		camps.gone[&"4B3U"] = true
	if story.flags.has("slain_4D1E") and (story.is_active("s8") or story.is_done("s8")):
		camps.gone[&"4D1E"] = true
	spots.refresh()
	_light_lanterns()
	side.refresh()


func _on_stepped(_key: String) -> void:
	Game.save_wanted.emit()


func _on_finished(key: String) -> void:
	Game.note_posted.emit("%s: done" % DataDB.table(&"quests").quests[StoryLog.quest(key).id].title)


# ---------------------------------------------------------------- F
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and not event.is_echo() and spots.free_hands() and not busy:
		if not spots.press():
			talk_to_nearest()
		get_viewport().set_input_as_handled()


func talk_to_nearest() -> bool:
	return world.folk.nearest != null and talk_to(world.folk.nearest.id)


const NAMES := {"haru": "Old Haru", "daikichi": "Daikichi", "sachi": "Sachi", "ren": "Ren", "yuzu": "Yuzu", "issei": "Issei",
	"knight": "The Fallen Knight", "swordsman": "The Fallen Swordsman", "lantern": "The lantern", "eave": "The east eave"}


## Those who are no townspeople, for the camera: their place, which way they look (degrees, NAN for a thing), how tall
## and how wide they are.
const STATUES := {"knight": [Vector3(87.5, 12.5, -140.0), 0.0, 3.7, 1.7], "swordsman": [Vector3(96.5, 12.5, -140.0), 0.0, 3.7, 1.7],
	"eave": [SideQuests.EAVE, NAN, 2.4, 1.8]}


func talk_to(id: String) -> bool:
	var speaker: String = NAMES.get(id, "Shiori" if story.holds("flag:met_shiori") else "— — —")
	if not talk.open(id, speaker):
		return false
	_frame_talk(id)
	story.happen("talk:" + id)
	if world.folk.nearest and world.folk.nearest.id == id:
		world.folk.talk(false)
	return true


## One shot for every talk (D213): the speaker's face and the hero, in both cameras. They turn to each other.
func _frame_talk(id: String, at := Vector3.INF) -> void:
	var shot := TalkShot.new()
	var person := world.folk.person(id)
	shot.hero = world.hero.global_position
	if person:
		shot.at = person.global_position
		shot.face = person.talk_yaw(shot.hero)
		shot.tall = person.data.height
	elif STATUES.has(id):
		shot.at = STATUES[id][0]
		shot.face = deg_to_rad(STATUES[id][1])
		shot.tall = STATUES[id][2]
		shot.wide = STATUES[id][3]
	else:
		shot.at = at
		shot.face = NAN
		shot.tall = 2.3
	shot.scenery = _around(shot.at)
	var view := world.get_viewport().get_visible_rect().size
	shot.find(world.rig.camera.global_basis, view.x / maxf(view.y, 1.0))
	world.hero.talks_to = shot.at
	world.folk.tags.visible = false
	world.rig.frame_talk(shot)
	_clear.global_position = shot.clear_point()
	world.coast.walker = _clear


## What stands within a talk's sight of `at`, as triangles: the island's own meshes and what the townsfolk work with. Asking
## for a mesh's triangles the first time takes a few milliseconds, so ready_talks does it behind the loading card.
func _around(at: Vector3) -> Array[Array]:
	if _scenery.is_empty():
		for m: MeshInstance3D in world.coast.find_children("*", "MeshInstance3D", true, false):
			if m.mesh:
				_scenery.append([m, m.global_transform * m.get_aabb(), m.get_parent().name == &"Island"])
		for n in world.folk.cast:
			for m: MeshInstance3D in n.things():
				_scenery.append([m, m.global_transform * m.get_aabb(), false])
	var out: Array[Array] = []
	var reach := AABB(at - Vector3(TALK_SIGHT, 0.2, TALK_SIGHT), Vector3(TALK_SIGHT * 2.0, 4.0, TALK_SIGHT * 2.0))
	for s in _scenery:
		if (s[1] as AABB).intersects(reach):
			var tris: TriangleMesh = s[0].mesh.generate_triangle_mesh()
			if tris:
				out.append([tris, s[0].global_transform.affine_inverse(), s[2]])
	return out


func ready_talks() -> void:
	for n in world.folk.cast:
		_around(n.global_position)
	for id: String in STATUES:
		_around(STATUES[id][0])
	for id: String in LANTERNS:
		_around(LANTERNS[id].at)


func _on_talk_closed(who: String) -> void:
	world.rig.end_talk()
	world.coast.walker = world.hero
	world.hero.talks_to = null
	world.folk.tags.visible = true
	world.folk.stop_talk()
	if who == "shiori":
		world.folk.name_shiori()


# ---------------------------------------------------------------- lanterns
func _put_lanterns() -> void:
	for id: String in LANTERNS:
		var l: Dictionary = LANTERNS[id]
		spots.add("light_" + id, l.at, "Light the lantern", "%s,!flag:lit_%s" % [l.when, id], light.bind(id), null, 1.2,
				func() -> bool: return id != "L1" or not story.is_active("q1") or story.step_id("q1") in ["clear_1a", "tags", "lantern", "return"])
		spots.add("rest_" + id, l.at, "Rest", "flag:lit_%s" % id, rest_at.bind(id))
	for id: String in TRAIL:
		var at: Vector3 = TRAIL[id][1]
		var lamp := StoryProps.trail_lantern()
		add_child(lamp)
		lamp.position = at
		_solid(lamp, Vector3(0.6, 1.5, 0.6))
		spots.add("light_" + id, at, "Set the ember", "flag:ember,!flag:lit_%s,flag:down_%s" % [id, TRAIL[id][0]], light.bind(id), null, 2.0)
	for m: Marker3D in get_tree().get_nodes_in_group("r1_lantern"):
		for c in m.get_children():
			if c is MeshInstance3D and (c.mesh is QuadMesh):
				_glows[str(m.get_meta("map_id"))] = c
				c.position.y = LANTERN_FLAME
	for id: String in TRAIL:
		var g := StoryProps.glow(Color("ffa23f"), 3.4)
		add_child(g)
		g.position = TRAIL[id][1] + Vector3.UP * LANTERN_FLAME * Roadside.TRAIL_SIZE
		_glows[id] = g


func rest_at(id: String) -> void:
	if talk.open("lantern", LANTERNS[id].title):
		_frame_talk("lantern", LANTERNS[id].at)


func _solid(on: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.add_child(shape)
	body.position.y = size.y * 0.5
	on.add_child(body)


func _light_lanterns() -> void:
	var at := {}
	for id: String in LANTERNS:
		at[id] = LANTERNS[id].at
	for id: String in TRAIL:
		at[id] = TRAIL[id][1]
	world.roadside.refresh(story.flags, at, not _road_known)
	_road_known = true
	for id: String in _glows:
		if is_instance_valid(_glows[id]):
			_glows[id].visible = story.flags.has("lit_" + id)


func light(id: String) -> void:
	story.flags["lit_" + id] = true
	if LANTERNS.has(id):
		story.flags["at"] = id
	Sfx.play(&"lantern_catch")
	var at: Vector3 = LANTERNS[id].at if LANTERNS.has(id) else TRAIL[id][1]
	Fx.ring(at, 2.4, Color("ffb45a"), 0.6)
	story.happen("lit:" + id)
	Game.save_wanted.emit()
	_on_changed()
	Game.note_posted.emit("%s is lit. You wake here if you fall" % LANTERNS[id].title if LANTERNS.has(id) else "The trail lantern catches")
	if id == "T3" and scripted:
		_ridge()


func rest() -> void:
	var h := world.hero
	h.heal(h.max_hp)
	h.reserve.mp = h.max_mp
	var near := "L1"
	for id: String in LANTERNS:
		if LANTERNS[id].at.distance_to(h.global_position) < LANTERNS[near].at.distance_to(h.global_position):
			near = id
	story.flags["at"] = near
	Game.note_posted.emit("Rested. You wake here if you fall")


func travel(id: String) -> void:
	if not story.flags.has("lit_" + id):
		return
	world.camps.sleep_all()
	put_hero(LANTERNS[id].stand)
	world.rig.arrive()
	story.flags["at"] = id
	Fx.ring(LANTERNS[id].stand, 1.6, Color("ffb45a"), 0.5)


## Why he can't follow the light from the map now, in words, or "" when he can.
func why_no_light(id: String) -> String:
	if not story.flags.has("lit_" + id):
		return "Its flame is out"
	if world.hero.in_combat():
		return "Not in a fight"
	if busy or memory.running or Game.hero_held or world.hero.state == Hero.State.DEAD:
		return "Not now"
	if CombatMath.flat(LANTERNS[id].at - world.hero.global_position).length() < 5.0:
		return "You are here"
	return ""


## From the map (M): the screen darkens and he stands at the lantern. A fight that starts on the way keeps him here.
func follow_light(id: String) -> bool:
	if why_no_light(id) != "":
		return false
	_follow(id)
	return true


func _follow(id: String) -> void:
	busy = true
	var layer := CanvasLayer.new()
	layer.layer = 21
	var dark := ColorRect.new()
	dark.color = Color(HudKit.DARK, 0.0)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dark)
	add_child(layer)
	var half := 0.0 if cards.instant else LIGHT_TIME * 0.5
	var t := 0.0
	while t < half and not world.hero.in_combat():
		await get_tree().process_frame
		t += get_process_delta_time()
		dark.color.a = smoothstep(0.0, 1.0, t / half)
	busy = false
	if why_no_light(id) == "":
		travel(id)
		Game.save_wanted.emit()
	else:
		Game.note_posted.emit("The light lets go of you")
	while dark.color.a > 0.0:
		await get_tree().process_frame
		dark.color.a -= get_process_delta_time() / maxf(half, 0.01)
	layer.queue_free()


## Where someone stands, for the map; INF for one who isn't on the island.
func stands(who: String) -> Vector3:
	var n := world.folk.person(who)
	return n.global_position if n else Vector3.INF


# ---------------------------------------------------------------- the bell
func rings() -> bool:
	return not story.holds("flag:landed")


func toll(soft := false) -> void:
	toll_in = TOLL_EVERY
	if not rings():
		return
	Sfx.play(&"sea_toll", Vector3.ZERO, -4.0 if soft else 0.0, 0.0)
	Sfx.play(&"sea_draw", Vector3.ZERO, 0.0, 0.03, 0.0)
	sea.draw_back()
	for e in get_tree().get_nodes_in_group("enemy"):
		var m := e as Monster
		if m and m.get_meta("kind_label", "") != "Breaker Crab" and not side.in_brazier_light(m):
			m.hear_toll(CAVE)
	tolled.emit()


func _process(delta: float) -> void:
	if scripted and not busy and not get_tree().paused:
		var gap := TOLL_EVERY
		for key: String in NEEDS_TOLL:
			if story.is_active(key) and not story.is_ready(key) and NEEDS_TOLL[key].distance_to(world.hero.global_position) < 42.0:
				gap = TOLL_NEAR
		toll_in = minf(toll_in, gap) - delta
		if toll_in <= 0.0:
			toll()


## Whoever stands on the seabed when the water comes home is rolled up the beach, his dignity aside.
func _on_water_back() -> void:
	var h := world.hero
	if LowWater.covers(h.global_position):
		put_hero(Vector3(clampf(h.global_position.x, 26.0, 58.0), 0.95, -14.5))
		Fx.shake(0.3)
		Fx.spawn_puff(h.global_position)
		Game.note_posted.emit("The sea puts you back")


# ---------------------------------------------------------------- the main quests' places
func _put_main_spots() -> void:
	var hull := StoryProps.boat()
	add_child(hull)
	hull.position = Vector3(46.8, 0.9, -28.4)
	hull.rotation = Vector3(0.24, 0.6, 0.12)
	_solid(hull, Vector3(2.4, 0.7, 0.9))
	spots.add("note", Vector3(46.0, 0.9, -27.4), "Open the bow locker", "step:q1:note", take_note, null, 0.0).reach = 2.6
	spots.add("ember", LANTERNS.L2.at, "Take an ember", "step:q3:ember", func() -> void:
		story.set_flag("ember")
		Sfx.play(&"lantern_catch")
		Game.note_posted.emit("The ember is warm in its tin")).first = 1.0
	spots.add("knight", Vector3(87.5, 12.5, -140.0), "The Fallen Knight", "!flag:none", func() -> void: talk_to("knight")).reach = 2.6
	spots.add("swordsman", Vector3(96.5, 12.5, -140.0), "The Fallen Swordsman", "!flag:none", func() -> void: talk_to("swordsman")).reach = 2.6
	# four kneel in the courtyard, at the corners of its dead brazier
	world.camps.add_camp(&"QC", Vector3(92, 12.5, -148), 12.0, 2, "Shrine courtyard",
			[Vector3(88.6, 12.5, -151.0), Vector3(95.4, 12.5, -151.0), Vector3(88.6, 12.5, -145.2), Vector3(95.4, 12.5, -145.2)], "monster", 2)
	world.camps.retired[&"QC"] = true
	story.changed.connect(_courtyard)
	_courtyard()


func _courtyard() -> void:
	world.camps.retired[&"QC"] = not (story.is_active("q2") and story.step_id("q2") in ["clear_1d", "courtyard"])
	if not world.camps.retired[&"QC"]:
		world.camps.retired.erase(&"QC")


func take_note() -> void:
	busy = true
	await cards.play([{"text": NOTE, "look": "paper"}])
	busy = false
	story.set_flag("note")
	Game.save_wanted.emit()


# ---------------------------------------------------------------- scenes
func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func say(speaker: String, line: String, color := HudKit.JADE, seconds := StoryCards.SAY_TIME) -> void:
	cards.say(speaker, line, color, seconds)


## The camera goes to look at a place, and comes back.
func look(at: Vector3, seconds: float, wide := 8.5) -> void:
	if not scripted:
		return
	var there := Node3D.new()
	add_child(there)
	there.global_position = at
	Game.hero_held = true
	world.rig.look_at_place(there, world.hero, wide)
	world.coast.walker = there
	await wait(seconds)
	world.rig.look_at_place(null, world.hero)
	world.coast.walker = world.hero
	Game.hero_held = false
	there.queue_free()


func _opening() -> void:
	busy = true
	still = true
	story.start("q1")
	await cards.play([
		{"text": "\"When you turn eighteen,\" she always said, \"I'll tell you all of it.\"", "hold": 6.0, "skip": true},
		{"text": "Every night she set a lamp in the seaward window. \"For the neighbours.\" You had no neighbours.", "hold": 7.0},
		{"text": "You turned eighteen. She was dead by supper.", "hold": 5.0},
		{"text": "She left a crossing, dated forty tides on. When the day came, a boat was waiting. There was nobody in it.", "hold": 8.0},
		{"text": "You got in anyway.", "hold": 4.5}])
	say("", LINES.fell_early[0])
	story.flags["said_fell_early"] = 1
	await wait(4.0)
	busy = false
	toll()
	await look(Vector3(41, 0, -7), 5.0, 7.0)
	still = false
	Game.save_wanted.emit()


## Issei swings three. It has always worked.
func _failed_swings() -> void:
	talk.waiting = true
	if scripted:
		for i in 3:
			Fx.ring(world.folk.person("issei").global_position + Vector3.UP * 0.1, 1.2, Color("ffb45a"), 0.5)
			await wait(0.8)
		await wait(0.8)
	toll()
	if scripted:
		await wait(2.4)
	talk.resume()


## The third trail lantern: a walker stops under it, and the ridge shows the Sea-Gate for the first time.
func _ridge() -> void:
	busy = true
	await wait(1.0)
	say("One walker, alone on the ridge path", "It stops under the light and looks up, the way you look at a job done properly.", HudKit.MUTED, 5.0)
	await wait(5.4)
	busy = false
	toll()
	await look(Vector3(257, 1.5, -92), 5.0, 9.0)


# ---------------------------------------------------------------- the class, and the cave
func choose_class(role: String) -> void:
	story.set_flag("class", role)
	var starters: Array = {"guardian": [Game.Equipment.PIKE, Game.Equipment.BUCKLER], "duelist": [Game.Equipment.SWORD]}[role]
	for id: StringName in starters:
		give(id)
	world.hero.switch_class(Game.first_role())
	Fx.ring(world.hero.global_position, 2.6, HudKit.GOLD, 0.7)
	Sfx.play(&"weapon_awaken")
	Game.save_wanted.emit()


func enter_cave(difficulty: String) -> void:
	if bool(story.flag("cave_hard")) != (difficulty == "hard"):
		CaveRooms.forget(story)
	story.flags["cave_hard"] = difficulty == "hard"
	story.flags["at"] = "gate"
	story.set_flag("in_cave")
	Game.travel("res://scenes/sea_gate.tscn")


## Out on the landing after the letter. The sea is flat, and someone says his name.
func _quiet() -> void:
	busy = true
	still = true
	Game.hero_held = true
	await wait(1.2)
	say("Issei", "*One, two, three. This time nothing answers.*".replace("*", ""), HudKit.MUTED, 3.6)
	await look(world.folk.person("issei").global_position, 3.6, 6.0)
	Game.hero_held = true
	if story.is_done("s3"):
		for i in 3:
			Sfx.play(&"small_bell")
			await wait(0.45)
	say("Shiori", "Nagi. His name was Nagi.")
	say("Shiori", "It's the word for the sea when it lies down.")
	await wait(7.0)
	await wait(3.0)
	await cards.play([{"text": story.hero_name + ".", "look": "white", "hold": 4.0}])
	say("Shiori", "…That wasn't me.")
	await wait(3.8)
	story.set_flag("quiet")
	finish("q5")
	still = false
	await cards.play([{"text": "THE DUSK COAST", "look": "title", "under": "The headland road is open", "hold": 6.0}])
	Game.hero_held = false
	busy = false
	Game.save_wanted.emit()
