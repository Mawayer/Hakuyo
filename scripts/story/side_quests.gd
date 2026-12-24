class_name SideQuests
extends Node3D
## The eight side quests' own places and rules on the island (story section 3). StoryWorld owns it and asks
## it what it doesn't know itself.

const RACK := Vector3(24.0, 4.19, -96.4)  ## the walkers' washing line, 1C
const PAGES: Array[Vector3] = [Vector3(88, 12.5, -171), Vector3(101, 12.5, -186), Vector3(92, 12.5, -192)]
const STONES: Array[Vector3] = [Vector3(188.5, 12.5, -160.5), Vector3(193.0, 12.5, -163.5), Vector3(197.6, 12.5, -160.2)]
const EAVE := Vector3(104.0, 12.5, -141.5)
const BRAZIER := Vector3(182.0, 12.5, -129.0)
const ASH := Vector3(257.5, 8.5, -143.0)
const WATCH: Array[Vector3] = [Vector3(254.0, 8.5, -139.0), Vector3(249.0, 5.0, -117.0), Vector3(249.5, 1.53, -98.0), Vector3(250.5, 1.55, -76.4)]
const BRAZIER_LIGHT := 5.5
const BOATS := Vector3(150.0, -0.1, -96.0)

var world: StoryWorld
var story: StoryLog
var page_at := 0
var pegs := 0
var shade: CharacterVisual
var shade_at := 0
var _shade_on := false
var _waiting := false
var _round := 0.0  ## how far round the third stone he has walked, in radians
var _round_from := INF
var _stone := 0
var _peace := 0.0
var _violet: MeshInstance3D
var _amber: MeshInstance3D
var _ring_t := 0.0
var _ringers := {}  ## camp -> the bell is already given
var _boats: Array[Node3D] = []
var _hang := 0


func _ready() -> void:
	story = Game.story
	var spots := world.spots
	# S1, two of the three on the seabed
	spots.add("crate1", Vector3(37.5, 0.9, -16.5), "Take the crate", "step:s1:crates,!flag:crate1", _crate.bind(1), StoryProps.crate())
	spots.add("crate2", Vector3(35.0, -0.12, -4.6), "Take the crate", "step:s1:crates,!flag:crate2", _crate.bind(2), StoryProps.crate(), 0.0, func() -> bool: return world.sea.is_dry())
	spots.add("crate3", Vector3(47.0, -0.12, -3.6), "Take the crate", "step:s1:crates,!flag:crate3", _crate.bind(3), StoryProps.crate(), 0.0, func() -> bool: return world.sea.is_dry())
	# S2
	var line := StoryProps.wash_line()
	add_child(line)
	line.position = RACK
	spots.add("cloth", RACK, "Pull the cloth down", "step:s2:cloth", take_cloth, StoryProps.cloth()).reach = 2.6
	var peg := spots.add("peg", RACK, "Undo a peg", "step:s2:cloth", undo_peg, null, 0.7, func() -> bool: return pegs < 3 and (_bowing(&"1C") or not world.rings()))
	peg.reach = 2.6
	peg.first = 1.0
	spots.add("shirt", RACK + Vector3(0, 0, 0.1), "Take the grey shirt too", "active:s2,!step:s2:cloth,!flag:shirt", func() -> void:
		story.set_flag("shirt")
		Game.note_posted.emit("A big grey work shirt. Somebody sewed the elbow twice"), StoryProps.shirt()).reach = 2.6
	# S3
	var camps := world.world.camps
	camps.add_camp(&"S3A", Vector3(68, 12.5, -160), 12.0, 1, "", [Vector3(68, 12.5, -160)], "monster", 2)
	camps.add_camp(&"S3B", Vector3(116, 12.5, -170), 12.0, 1, "", [Vector3(116, 12.5, -170)], "monster", 2)
	for id: StringName in [&"S3A", &"S3B"]:
		camps.docile[id] = true
		spots.add("bell_" + id, camps.camps[id].home, "Stand still", "step:s3:bells,!flag:bell_" + id, _handed_bell.bind(id), null, 0.8, func() -> bool: return _ringer(id) != null)
	spots.add("bell_2B", Vector3(95, 12.5, -181), "Take the bell from its open hand", "step:s3:bells,!flag:bell_2B,flag:down_2B", func() -> void:
		story.set_flag("bell_2B")
		world.give(&"qitem_offering_bell")
		Sfx.play(&"small_bell")
		_leaf(Vector3(95, 13.0, -181)), StoryProps.bell(), 0.8)
	spots.add("eave", EAVE, "Hang the bells", "step:s3:hang", func() -> void: world.talk_to("eave")).reach = 2.6
	# S4
	spots.add("page", PAGES[0], "Catch the page", "step:s4:page", _catch_page, StoryProps.paper())
	# S5
	for i in 3:
		spots.add("stone%d" % (i + 1), STONES[i], ["She faces the cove", "She faces the hill, her back to the water", "Broken off at the neck"][i],
				"step:s5:stones", touch_stone.bind(i + 1)).reach = 1.7
	# S6
	var bowl := StoryProps.brazier()
	add_child(bowl)
	bowl.position = BRAZIER
	_violet = StoryProps.glow(Color("a050ff"), 5.0)
	_amber = StoryProps.glow(Color("ffa23f"), 5.0)
	for g in [_violet, _amber]:
		add_child(g)
		g.position = BRAZIER + Vector3.UP * 1.0
	spots.add("brazier", BRAZIER, "Put it out", "step:s6:brazier,!flag:doused", douse, null, 2.0).reach = 2.2
	# S7
	spots.add("censer", ASH + Vector3(1.2, 0, 0.8), "Take the censer shard", "step:s7:summoner,flag:slain_4B3U,!has:qitem_censer_shard", func() -> void: world.give(&"qitem_censer_shard"), StoryProps.shard())
	spots.add("ash", ASH, "Scatter the ash", "step:s7:summoner,flag:slain_4B3U,!flag:ash", func() -> void:
		Fx.spawn_puff(ASH)
		story.set_flag("ash"), StoryProps.ash(), 1.0)
	for i in 3:
		var p := StoryProps.post()
		add_child(p)
		p.position = WATCH[i] + Vector3(1.3, 0, 0)
		p.visible = false
		p.add_to_group(&"watch_post")
		spots.add("post%d" % i, WATCH[i] + Vector3(1.3, 0, 0), "Light the post", "step:s7:escort", _light_post.bind(i), null, 0.8, func() -> bool: return _waiting and shade_at == i)
	# S8
	spots.add("cord", Vector3(281, 12.5, -176), "Take the braided cord", "step:s8:cord,flag:slain_4D1E", func() -> void:
		story.set_flag("headland", "killed")
		world.give(&"qitem_warden_cord"), StoryProps.bell())
	world.tolled.connect(_on_toll)
	refresh()


## What a talk asks for that only the side quests know.
func do(action: String) -> void:
	var p := action.split(":")
	match p[0]:
		"hang": _hang_bell(int(p[1]))
		_: push_error("[SideQuests] unknown action %s" % action)


func refresh() -> void:
	var camps := world.world.camps
	if story.step_id("s2") == "cloth" and not story.flags.has("roused_1C"):
		camps.docile[&"1C"] = true
	elif not story.is_active("s2"):
		camps.docile.erase(&"1C")
	for id: StringName in [&"S3A", &"S3B"]:
		var on := story.step_id("s3") == "bells" and not story.flags.has("bell_" + id)
		if on:
			camps.retired.erase(id)
		else:
			camps.retired[id] = true
	if str(story.flag("headland")) == "spared" or (story.is_active("s8") and not story.flags.has("slain_4D1E")):
		camps.docile[&"4D"] = true
	for id: StringName in camps.docile:
		for m: Monster in camps.camps[id].beasts:
			if m.state == Monster.State.IDLE and not m.docile and not story.flags.has("roused_" + id):
				m.docile = true
	_violet.visible = not story.flags.has("doused")
	_amber.visible = story.flags.has("rim_light")
	for i in get_tree().get_nodes_in_group(&"watch_post").size():
		get_tree().get_nodes_in_group(&"watch_post")[i].visible = story.step_id("s7") == "escort"
	if story.step_id("s7") == "escort" and not _shade_on:
		_shade_on = true
		_make_shade()
	elif _shade_on and not (story.is_active("s7") or story.holds("flag:relief_kept,!flag:landed")):
		_shade_on = false
		if shade:
			shade.queue_free()
			shade = null
	_show_after()


## What the choices left on the map.
var _after := {}
func _show_after() -> void:
	_after_prop("washed", story.holds("done:s2,flag:shirt"), StoryProps.shirt, Vector3(83.2, 1.5, -29.2))
	_after_prop("afloat", story.holds("flag:landed,flag:ren:told"), StoryProps.boat, Vector3(118.5, -0.1, -41.5))
	_after_prop("cup", story.holds("flag:landed_haru,flag:aunt_line:open"), StoryProps.cup, Vector3(89.62, 2.28, -33.5))
	_after_prop("fisher", story.holds("flag:rim_light"), StoryProps.boat, Vector3(172.0, -0.1, -104.0))
	for i in 3:
		_after_prop("hung%d" % i, story.flags.has("bells_hung"), StoryProps.bell, EAVE + Vector3(-0.6 + i * 0.6, 2.2, 0))


func _after_prop(id: String, on: bool, make: Callable, at: Vector3) -> void:
	if on and not _after.has(id):
		_after[id] = make.call()
		add_child(_after[id])
		_after[id].position = at
	elif not on and _after.has(id):
		_after[id].queue_free()
		_after.erase(id)


func on_cleared(camp: StringName) -> void:
	if camp == &"1C" and story.step_id("s2") == "cloth":
		Game.note_posted.emit("The washing is still on the line")


func on_fell(spot: StringName, monster: Monster) -> void:
	if String(spot).begins_with("S3"):  # he struck one that was only carrying a bell
		var id := String(spot).left(3)
		if not story.flags.has("bell_" + id) and story.step_id("s3") == "bells":
			story.set_flag("bell_" + id)
			world.give(&"qitem_offering_bell")
			_leaf(monster.global_position + Vector3.UP)


func _leaf(at: Vector3) -> void:
	Fx.text(at, "❦", Color.WHITE, 1.4, 2.2)
	world.say("A white leaf goes up", "It looked lighter, after.", StoryCards.WHITE, 3.0)


# ---------------------------------------------------------------- S1
func _crate(n: int) -> void:
	story.set_flag("crate%d" % n)
	world.give(&"qitem_cargo_crate")


# ---------------------------------------------------------------- S2
func _bowing(camp: StringName) -> bool:
	var up := 0
	for m: Monster in world.world.camps.camps[camp].beasts:
		if m.state != Monster.State.DEAD and m.is_in_group("enemy"):
			up += 1
			if m.is_bowing():
				return true
	return up == 0 and story.flags.has("down_" + camp)


func undo_peg() -> void:
	pegs += 1
	Game.note_posted.emit(["", "One peg. They haven't turned round", "Two pegs", "The cloth comes away in your hands"][mini(pegs, 3)])
	if pegs >= 3:
		story.set_flag("cloth_quietly")
		world.give(&"qitem_indigo_cloth")


func take_cloth() -> void:
	world.give(&"qitem_indigo_cloth")
	if world.world.camps.alive_in(&"1C") > 0:
		story.flags["roused_1C"] = true
		world.world.camps.rouse(&"1C")
		Game.note_posted.emit("All four of them turn round")


# ---------------------------------------------------------------- S3
## The walkers who only carry a bell, while he looks for them.
func ringers() -> Array[Monster]:
	var out: Array[Monster] = []
	if story.step_id("s3") == "bells":
		for id: StringName in [&"S3A", &"S3B"]:
			var m := _ringer(id)
			if m and not story.flags.has("bell_" + id):
				out.append(m)
	return out


func _ringer(id: StringName) -> Monster:
	for m: Monster in world.world.camps.camps[id].beasts:
		if m.docile and m.state == Monster.State.IDLE and m.is_in_group("enemy"):
			return m
	return null


func _handed_bell(id: StringName) -> void:
	story.set_flag("bell_" + id)
	world.give(&"qitem_offering_bell")
	Sfx.play(&"small_bell")
	world.say("It unties the bell itself", "And holds it out to you.", HudKit.MUTED, 3.2)
	var m := _ringer(id)
	if m:
		m.wander.clear()


## Biggest nearest the sea, then the one that asks, then the one that answers: 1, 2, 3.
func _hang_bell(which: int) -> void:
	Sfx.play(&"small_bell")
	Fx.ring(EAVE, [2.6, 1.7, 1.0][which - 1], Color("ffd890"), 0.6)
	if which == _hang + 1:
		_hang += 1
	else:
		_hang = 0
		Game.note_posted.emit("The wind takes it, and nothing answers. Start again")
	if _hang == 3:
		story.set_flag("bells_hung")
		Game.note_posted.emit("All three ring on their own")
	else:
		story.flags["hang"] = _hang


# ---------------------------------------------------------------- S4
func _catch_page() -> void:
	world.give(&"qitem_torn_page")
	world.busy = true
	await world.cards.play([{"text": "Outbound: two. I did not ask their names.\n\nAsk.", "look": "paper"},
			{"text": "The edge is straight. Somebody cut it out with a knife.", "hold": 5.0}])
	world.busy = false
	story.set_flag("read_page")


# ---------------------------------------------------------------- S5
func touch_stone(n: int) -> void:
	if n == _stone + 1 and n < 3:
		_stone = n
		_round = 0.0
		_round_from = INF
		Fx.ring(STONES[n - 1], 1.4, HudKit.JADE, 0.6)
		Game.note_posted.emit(["", "The stone is warm under your hand", "Now she who's lost her head. Don't touch her"][n])
	else:
		_stone = 0
		Sfx.play(&"stone_hum")
		Fx.shake(0.25)
		Game.note_posted.emit("A low hum. The circle has forgotten you. Begin again")


func _walk_round() -> void:
	var to := CombatMath.flat(world.world.hero.global_position - STONES[2])
	if to.length() > 4.5 or to.length() < 0.4:
		_round_from = INF
		return
	var a := atan2(to.x, to.z)
	if _round_from != INF:
		_round += wrapf(a - _round_from, -PI, PI)
	_round_from = a
	if absf(_round) >= TAU * 0.95:
		_stone = 0
		_open_stone()


func _open_stone() -> void:
	Sfx.play(&"stone_hum")
	Fx.ring(world.world.hero.global_position, 3.0, HudKit.JADE, 0.8)
	world.busy = true
	await world.cards.play([{"text": "FERRIES. Outward, on the ebb. Homeward, on the flood.\nBoats wait for no one but the old.\nNo fish in the seats.\n\nThe bell is rung while any boat is out.", "look": "paper"}])
	world.busy = false
	story.set_flag("stones")


# ---------------------------------------------------------------- S6
func in_brazier_light(m: Monster) -> bool:
	return not story.flags.has("doused") and m.global_position.distance_to(BRAZIER) < BRAZIER_LIGHT


func douse() -> void:
	story.set_flag("doused")
	Fx.spawn_puff(BRAZIER + Vector3.UP * 0.8)
	Sfx.play(&"lantern_catch")
	refresh()
	if world.scripted:
		_see_boats()


## Nine boats side by side, bows to the Sea-Gate, and a gap left at the end. The toy ones on the road lie the same way.
func _see_boats() -> void:
	for i in 9:
		var b := StoryProps.boat()
		add_child(b)
		b.position = BOATS + Vector3(0.1 * (i % 2), 0, -6.0 + i * 1.5)
		b.rotation.y = -0.03 + 0.05 * (i * 2 % 3)
		_boats.append(b)
	world.toll()
	world.say("Nine boats, moored in a row, bows to the Sea-Gate", "There is a gap left at the end.", HudKit.MUTED, 6.0)
	await world.look(BOATS + Vector3(0.5, 0, 0.7), 6.5, 9.0)


# ---------------------------------------------------------------- S7
func _make_shade() -> void:
	shade = CharacterVisual.new()
	shade.config_section = world.world.camps.table.kinds.bound_shade.section
	add_child(shade)
	shade.global_position = WATCH[0]
	shade_at = 0
	_waiting = false
	if shade.has_anims():
		shade.play(&"idle")


func _light_post(i: int) -> void:
	_waiting = false
	shade_at = i + 1
	var g := StoryProps.glow(Color("ffa23f"), 1.8)
	add_child(g)
	g.position = WATCH[i] + Vector3(1.3, 1.14, 0)
	Sfx.play(&"lantern_catch")
	if shade_at == 3:
		world.say("It doesn't stop for you any more", "It knows the way from here.", HudKit.MUTED)


## It follows his light and nothing else, and waits at each post.
func _walk_shade(delta: float) -> void:
	if shade == null or story.flags.has("relief") or _waiting or shade_at >= WATCH.size():
		return
	var goal := WATCH[shade_at]
	var to := CombatMath.flat(goal - shade.global_position)
	if to.length() < 0.3:
		if shade_at < 3:
			_waiting = true
			if shade.has_anims():
				shade.play(&"idle")
		else:
			story.set_flag("relief")
			shade.rotation.y = 0.0
		return
	var near := shade.global_position.distance_to(world.world.hero.global_position) < 9.0
	if not near and world.rings():
		return
	var step := to.normalized() * 2.2 * delta
	var p := shade.global_position + step
	shade.global_position = Vector3(p.x, move_toward(p.y, world.world.ground.floor_y(p + Vector3.UP * 0.6), delta * 6.0), p.z)
	shade.rotation.y = rotate_toward(shade.rotation.y, Hero.yaw_of(to), delta * 5.0)


# ---------------------------------------------------------------- S8
func _on_toll() -> void:
	if story.step_id("s8") != "cord" or story.flags.has("slain_4D1E"):
		return
	var m := _elite()
	if m and m.docile and m.global_position.distance_to(world.world.hero.global_position) < 3.2:
		_peace = 3.0
		world.say("From the far side of the mist", "Three knocks. Quite politely.", HudKit.MUTED, 4.0)


func _elite() -> Monster:
	for m: Monster in world.world.camps.camps[&"4D"].beasts:
		if m.is_elite and m.is_in_group("enemy") and m.state != Monster.State.DEAD:
			return m
	return null


func _stand_beside(delta: float) -> void:
	var m := _elite()
	if m == null or not m.docile or m.global_position.distance_to(world.world.hero.global_position) > 3.2:
		_peace = 0.0
		return
	_peace -= delta
	if _peace <= 0.0:
		story.set_flag("headland", "spared")
		world.give(&"qitem_warden_cord")
		world.say("He unties the cord from his own shoulders", "And puts it in your hands.", HudKit.MUTED, 4.0)


# ---------------------------------------------------------------- every tick
func _physics_process(delta: float) -> void:
	if story == null:
		return
	var hero := world.world.hero.global_position
	if story.step_id("s3") == "bells":
		_ring_t -= delta
		for id: StringName in [&"S3A", &"S3B"]:
			var m := _ringer(id)
			if m == null or story.flags.has("bell_" + id):
				continue
			var home: Vector3 = world.world.camps.camps[id].home
			if m.wander.is_empty():
				m.wander = [home + Vector3(3.5, 0, 1), home + Vector3(-1, 0, 3.5), home + Vector3(-3, 0, -2.5)]
			world.spots.spots["bell_" + id].at = m.global_position
			var d := m.global_position.distance_to(hero)
			if _ring_t <= 0.0 and d < 34.0:
				Sfx.play(&"small_bell", m.global_position, -d * 0.55, 0.02)
				Fx.ring(m.global_position, 1.3, Color("ffd890"), 0.5)
				_ring_t = clampf(d * 0.09, 0.7, 2.6)
	if story.step_id("s4") == "page" and page_at < 2 and world.rings():
		var s: StorySpots.Spot = world.spots.spots.page
		if s.at == PAGES[page_at] and s.at.distance_to(hero) < 3.2:
			page_at += 1
			_blow(s)
	if story.step_id("s5") == "stones" and _stone == 2:
		_walk_round()
	if _shade_on:
		_walk_shade(delta)
	if _peace > 0.0:
		_stand_beside(delta)


## A gust takes the page on to its next place.
func _blow(s: StorySpots.Spot) -> void:
	var to := PAGES[page_at]
	s.at = to + Vector3(0, 90, 0)  # out of reach while it flies
	var t := create_tween()
	t.tween_property(s.prop, "position", (s.prop.position + to) * 0.5 + Vector3.UP * 2.6, 0.7).set_trans(Tween.TRANS_SINE)
	t.tween_property(s.prop, "position", to, 0.8).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(s.prop, "rotation:y", 9.0, 1.4)
	t.tween_callback(func() -> void: s.at = to)
