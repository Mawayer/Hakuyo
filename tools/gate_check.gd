extends Node
## Plays the Sea-Gate headless: `tools/godot.ps1 --headless --fixed-fps 60 res://scenes/sea_gate.tscn '--' --gate-check`.
## The cave's rooms first, then both classes go through the story's fight, its ending, the chest and the letter; then a
## Hard run.

var failed := 0
var passed := 0
var gate: SeaGate


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("[GateCheck] FAILED: ", what)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(7)
	for i in 30:  # the windows of the scene it started in finish warming up
		await get_tree().physics_frame
	await _rooms()
	await _tales()
	for role: String in ["guardian", "duelist"]:
		_begin(role)
		await _open_gate()
		await _story_fight(role)
	await _hard()
	_chances()
	_losses()
	print("[GateCheck] %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func _begin(role: String) -> void:
	Game.story.from_save({})
	Game.story_progress.from_save({})
	Game.story_progress.set_level(4)
	Game.story_bag.from_save({})
	Game.reset_story_gear()
	Game.story.hero_name = "Naomi"
	Game.story.flags = {"class": role, "in_cave": true, "met_shiori": true}
	for q: String in ["q1", "q2", "q3", "q4"]:
		Game.story_progress.complete_quest(StoryLog.quest(q).id)
	for id: StringName in ([Game.Equipment.PIKE, Game.Equipment.BUCKLER] if role == "guardian" else [Game.Equipment.SWORD]):
		Game.story_gear.grant(id)
	Game.story.start("q5")


func _open_scene() -> void:
	get_tree().change_scene_to_file("res://scenes/sea_gate.tscn")
	await get_tree().process_frame
	for i in 90:
		await get_tree().physics_frame
	gate = get_tree().current_scene as SeaGate
	gate.cave.config.dungeon.wave_breath = 1.0  # the same waves, without the long wait


## At the shrine with every room behind him, then onto the Warden's floor.
func _open_gate() -> void:
	Game.story.flags["cave_cleared"] = CaveRooms.FIGHTS
	Game.story.flags["cave_shrine"] = true
	await _open_scene()
	await _walk_to(Vector3(0, 0, 7.0))


func _walk_to(at: Vector3) -> void:
	gate.hero.global_position = at
	gate.hero.reset_physics_interpolation()
	for i in 6:
		await get_tree().physics_frame


## Every room from the landing to the shrine: who stands where, the chain across the way on, and what a death gives back.
func _rooms() -> void:
	_begin("guardian")
	await _open_scene()
	var cave := gate.cave
	var hero := gate.hero
	hero.god_mode = true
	_check(cave.here == 1 and hero.global_position.distance_to(Vector3(0, 0, 152)) < 0.6, "the cave starts at its landing (%s)" % hero.global_position)
	_check(not cave.fighting_warden and gate.boss.waits and gate.boss.state == Monster.State.IDLE, "the Warden waits")
	_check(gate.spots.is_there(gate.spots.spots.entry), "he can go back out from the landing")
	for room in range(1, 6):
		var r := cave.rooms[room - 1]
		var cfg: Dictionary = cave.config.room(room)
		_check(r.packs.size() == (cfg.packs as Array).size(), "room %d has its %d packs" % [room, (cfg.packs as Array).size()])
		var middle := Vector3(r.floor.get_center().x, 0, r.floor.get_center().y)
		for k in r.packs.size():
			var marks := cave.marker_sets(room)
			if k < marks.size():
				var want: Array = marks[k].get_children().map(func(m: Node) -> String: return m.get_meta("role")).filter(func(c: String) -> bool: return c != "s")
				_check(want.map(func(c: String) -> String: return CaveRooms.KIND_OF[c]) == Array(cfg.packs[k]), "room %d: pack %d is who Astra's markers ask for" % [room, k + 1])
			var homes: Array = r.packs[k].map(func(m: Monster) -> Vector3: return m.home)
			_check(homes.all(func(a: Vector3) -> bool: return homes.all(func(b: Vector3) -> bool: return a == b or a.distance_to(b) > 0.8)) and homes.all(func(a: Vector3) -> bool: return homes.count(a) == 1),
					"room %d: nobody of pack %d stands in another (%s)" % [room, k + 1, homes])
			for i in r.packs[k].size():
				var m: Monster = r.packs[k][i]
				_check(m.archetype == StringName(cfg.packs[k][i]) and r.floor.has_point(Vector2(m.home.x, m.home.z)), "room %d: %s stands on its marker" % [room, m.name])
				_check(m.applies_burn == (m.archetype == &"caster" and room >= 3), "room %d: casters burn from room 3 on" % room)
		await _walk_to(middle + Vector3(0, 0, r.floor.size.y * 0.5 - 0.6))
		_check(cave.here == room and r.packs[0].all(func(m: Monster) -> bool: return m.is_in_group("enemy")), "room %d wakes" % room)
		for k in range(1, r.packs.size()):
			_check(r.packs[k].all(func(m: Monster) -> bool: return m.docile if not cave.comes_in(room, k) else not m.is_in_group("enemy")), "room %d: pack %d waits its turn" % [room, k + 1])
		_check(gate.cards.seen.any(func(l: String) -> bool: return l.contains(SeaGate.ROOM_LINES[room])), "room %d: Shiori's line" % room)
		var past := Vector3(r.way_on.get_center().x, 0, r.way_on.get_center().y)
		_check(r.chain.visible and gate.arena.clamp_to_floor(past, Hero.RADIUS).z > r.floor.position.y, "room %d: the way on is closed" % room)
		for k in r.packs.size():
			for i in 400:
				var up: Array = r.packs[k].filter(func(m: Monster) -> bool: return m.state != Monster.State.DEAD)
				if up.is_empty():
					break
				for m: Monster in up:
					_strike(m, 500.0)
				await get_tree().physics_frame
			_check(cave.standing(room, k) == 0, "room %d: pack %d falls" % [room, k + 1])
			for i in 4:
				await get_tree().physics_frame
			if k + 1 < r.packs.size():
				_check(not cave.comes_in(room, k + 1) or not r.packs[k + 1][0].is_in_group("enemy"), "room %d: a moment to breathe before pack %d" % [room, k + 2])
				await _next_pack(room, k + 1)
				_check(r.packs[k + 1].all(func(m: Monster) -> bool: return m.is_in_group("enemy") and not m.docile), "room %d: then the next comes" % room)
				_check(cave.down == room - 1, "room %d: the way on waits for both" % room)
		_check(cave.down == room and int(Game.story.flags.get("cave_cleared", 0)) == room, "room %d is cleared, and stays so" % room)
		_check(gate.arena.clamp_to_floor(past, Hero.RADIUS).is_equal_approx(past), "room %d: the way on is open" % room)
	hero.hp = 10.0
	await _walk_to(Vector3(0, 0, 18.0))
	_check(cave.here == 6 and hero.hp == hero.max_hp and Game.story.flags.has("cave_shrine"), "the shrine heals him and keeps his place")
	_check(range(4).all(func(i: int) -> bool: return cave.rooms[i].packs.all(func(p: Array) -> bool: return p.all(func(m: Monster) -> bool: return not m.visible))),
			"those who fell in rooms 1 to 4 are no longer drawn")
	_check(not cave.fighting_warden, "the Warden still waits")
	await _open_scene()
	_check(gate.cave.here == 6 and gate.cave.down == 5, "after a death he wakes at the shrine, the rooms still cleared")
	_check(get_tree().get_nodes_in_group("enemy").is_empty(), "and nobody stands in them")
	gate.hero.god_mode = true
	await _walk_to(Vector3(0, 0, 7.0))
	_check(gate.cave.fighting_warden and gate.boss.state != Monster.State.DEAD and not gate.boss.waits, "on his floor the Warden turns")
	_check(gate.arena.clamp_to_floor(Vector3(0, 0, 10), Hero.RADIUS).z < 8.0 and not gate.spots.is_there(gate.spots.spots.entry), "and the way back closes")
	var shiori := get_tree().get_first_node_in_group("shiori") as Node3D
	_check(shiori != null and shiori.global_position.z < 8.0, "with Shiori inside")


## What the rooms tell: the flood, the one lamp, the kneeling walkers, the stirrings and the three hooks.
func _tales() -> void:
	_begin("guardian")
	Game.story.flags["cave_cleared"] = 1
	await _open_scene()
	var cave := gate.cave
	var tales := gate.tales
	var hero := gate.hero
	hero.god_mode = true
	await _fell(2)
	_check(Game.story.flags.has("stirred_1") and cave.down == 2, "the weapon stirs when room 2 falls")
	var said := gate.cards.seen.size()
	tales.stir(1)
	_check(gate.cards.seen.size() == said, "and only once")

	# room 3: the bell floods the low path and puts him out
	var floor := cave.rooms[2].floor
	var middle := Vector3(floor.get_center().x, 0, floor.get_center().y)
	var low := Vector3(floor.position.x + 1.6, 0, floor.end.y - 3.0)
	await _walk_to(middle + Vector3(0, 0, floor.size.y * 0.5 - 0.8))
	for m: Monster in cave.rooms[2].packs[0] + cave.rooms[2].packs[1]:
		m.passive = true
	_check(not tales.is_under(low) and tales.wet == 0.0, "the low path is dry before the bell")
	for i in int(CaveTales.TOLL_FIRST * Engine.physics_ticks_per_second) + 180:
		await get_tree().physics_frame
	_check(tales.wet > 0.9 and tales.is_under(low) and not tales.is_under(middle), "the toll floods the low path, not the middle")
	_check(gate.cards.seen.has(CaveTales.SAYS.toll), "and Shiori says how he used to ring it")
	hero.global_position = middle
	hero.apply_burn(4.0, 0.0)
	for i in 5:
		await get_tree().physics_frame
	_check(hero.has_burn(), "in the middle he goes on burning")
	hero.global_position = low
	for i in 5:
		await get_tree().physics_frame
	_check(not hero.has_burn(), "in the water he is put out")
	for i in int((CaveTales.FLOOD + CaveTales.EBB) * Engine.physics_ticks_per_second) + 60:
		await get_tree().physics_frame
	_check(tales.wet == 0.0 and tales._sheets.all(func(s: Node3D) -> bool: return not s.visible), "then the water goes back")
	await _fell(3)
	tales.toll_in = 0.1
	for i in 30:
		await get_tree().physics_frame
	_check(tales.wet == 0.0, "with the room behind him the bell leaves the path dry")

	# room 4: one lamp
	var dim := cave.scenery().filter(func(m: MeshInstance3D) -> bool: return (m.get_active_material(0) as ShaderMaterial).shader.code.contains("unlit"))
	_check(dim.size() == cave.scenery().size(), "the cave's paint knows which lamps are out")
	tales._put_out_the_lamps()  # as when he comes in again: the autotest fails on the error it would log
	await _fell(4)
	_check(CaveTales.SAYS.lamps.all(func(l: String) -> bool: return gate.cards.seen.has(l)), "Shiori tells of the lamp")

	# room 5: they kneel until the bell
	var pack: Array = cave.rooms[4].packs[0]
	floor = cave.rooms[4].floor
	await _walk_to(Vector3(floor.get_center().x, 0, floor.end.y - 0.6))
	for i in 60:
		await get_tree().physics_frame
	_check(pack.all(func(m: Monster) -> bool: return m.praying and m.state == Monster.State.IDLE and m.forward().z < -0.9), "in the nave they kneel with their backs to him")
	var near: Monster = pack[0]
	for m: Monster in pack:
		if m.global_position.distance_to(hero.global_position) < near.global_position.distance_to(hero.global_position):
			near = m
	await _walk_to(near.global_position + Vector3(0, 0, 3.0))
	_check(pack.all(func(m: Monster) -> bool: return m.is_bowing()), "he comes near, the bell tolls, and they bow")
	for i in int(Monster.BOW_TIME * Engine.physics_ticks_per_second) - 120:
		await get_tree().physics_frame
	_check(pack.all(func(m: Monster) -> bool: return m.state == Monster.State.IDLE), "while they bow nobody minds him")
	for i in 180:
		await get_tree().physics_frame
	_check(pack.all(func(m: Monster) -> bool: return not m.praying and m.state != Monster.State.IDLE), "then all of them turn on him")

	# the same room again, with a blow before the bell
	Game.story.flags["cave_cleared"] = 4
	await _open_scene()
	gate.hero.god_mode = true
	pack = gate.cave.rooms[4].packs[0]
	await _walk_to(Vector3(floor.get_center().x, 0, floor.end.y - 0.6))
	for i in 240:  # just woken, nobody can be hit yet
		if pack[0].can_be_hit():
			break
		await get_tree().physics_frame
	_strike(pack[0], 1.0)
	for i in 3:
		await get_tree().physics_frame
	_check(pack.all(func(m: Monster) -> bool: return not m.praying and m.state != Monster.State.IDLE), "a first blow wakes every one of them (%s)" % [pack.map(func(m: Monster) -> Array: return [m.name, m.praying, m.state, m.hp])])
	await _fell(5)

	# room 6: the three hooks
	await _walk_to(gate.spots.spots.hooks.at + Vector3(1.2, 0, 0))
	for i in 10:
		await get_tree().physics_frame
	_check(gate.spots.is_there(gate.spots.spots.hooks) and gate.spots.press(), "three hooks hang in her room")
	_check(gate.talk.visible and gate.talk.line().contains("Three pegs"), "and she tells of them")
	for i in 40:
		if not gate.talk.visible:
			break
		if gate.talk.can_answer():
			gate.talk.answer(0)
		else:
			gate.talk.go_on()
		await get_tree().physics_frame
	_check(not gate.talk.visible and not Game.hero_held, "the talk ends and lets him go")
	_check(Game.story.flags.has("bookmark") and Game.story.flags.has("stirred_2"), "with the Bookmark in his hand and half a name on the weapon")
	_check(not gate.spots.is_there(gate.spots.spots.hooks), "and there is nothing more to ask")
	var shiori := get_tree().get_first_node_in_group("shiori") as ShioriCompanion
	_check(shiori != null and not shiori.talking, "and Shiori walks with him again")


## Kills everyone in a room, pack by pack.
func _fell(room: int) -> void:
	var r := gate.cave.rooms[room - 1]
	await _walk_to(Vector3(r.floor.get_center().x, 0, r.floor.end.y - 0.6))
	for k in r.packs.size():
		for i in 400:
			var up: Array = r.packs[k].filter(func(m: Monster) -> bool: return m.state != Monster.State.DEAD)
			if up.is_empty():
				break
			for m: Monster in up:
				_strike(m, 500.0)
			await get_tree().physics_frame
		for i in 6:
			await get_tree().physics_frame
		if k + 1 < r.packs.size():
			await _next_pack(room, k + 1)


## Until a pack that comes in later is there.
func _next_pack(room: int, k: int) -> void:
	for i in int((float(gate.cave.config.dungeon.wave_breath) + 0.5) * Engine.physics_ticks_per_second):
		if gate.cave.rooms[room - 1].up[k] and not gate.cave.rooms[room - 1].packs[k][0].docile:
			break
		await get_tree().physics_frame


func _strike(m: Monster, damage: float) -> void:
	var h := HitInfo.new()
	h.attacker = gate.hero
	h.raw_damage = damage
	h.crit_multiplier = 1.0
	m.take_hit(h)


func _hit(damage: float) -> void:
	var h := HitInfo.new()
	h.attacker = gate.hero
	h.raw_damage = damage
	h.crit_multiplier = 1.0
	gate.boss.take_hit(h)


## Down to a share of his HP, waiting out the moments he can't be hit.
func _down_to(share: float) -> void:
	for i in 1500:
		if gate.boss.can_be_hit():
			if gate.boss.hp <= gate.boss.max_hp * share + 1.0:
				return
			_hit(minf(60.0, gate.boss.hp - gate.boss.max_hp * share + 1.0))
		await get_tree().physics_frame


func _story_fight(role: String) -> void:
	var s := Game.story
	var hero := gate.hero
	hero.god_mode = true
	_check(not Game.in_arena() and hero.role != Hero.Role.FISTS, "%s: the story's hero, not the arena's" % role)
	_check(gate.boss.max_hp == 4200.0 and gate.boss.kneels, "%s: the story's Warden (%d HP)" % [role, gate.boss.max_hp])
	_check(get_tree().get_first_node_in_group("shiori") != null, "%s: Shiori is with him" % role)
	_check(s.step_id("q5") == "warden", "%s: the quest waits for the bell" % role)
	_check(Music.now == "boss_warden_p1", "%s: his music starts with the fight (%s)" % [role, Music.now])
	await _down_to(0.7)
	_check(not hero.weapon_awakened, "%s: the weapon sleeps" % role)
	await _down_to(0.4)
	_check(hero.weapon_awakened, "%s: it wakes at 45%%" % role)
	for i in 300:
		await get_tree().physics_frame
	_check(Music.now == ("boss_warden_p2" if Music.has("boss_warden_p2") else "boss_warden_p1"), "%s: his music goes on, or rises (%s)" % [role, Music.now])
	await _down_to(0.1)
	var exp := Game.story_progress.exp_c
	for i in 400:
		if gate.boss.kneeling:
			break
		if gate.boss.can_be_hit():
			_hit(500.0)
		await get_tree().physics_frame
	_check(gate.boss.kneeling and gate.boss.state != Monster.State.DEAD, "%s: at nothing he kneels" % role)
	hero.hp = hero.max_hp * 0.5
	var hp := gate.boss.hp
	_hit(50.0)
	_check(gate.boss.hp == hp and not gate.boss.can_be_hit(), "%s: and can't be struck" % role)
	for i in 1100:
		await get_tree().physics_frame
	_check(gate.boss.kneeling and hero.hp >= hero.max_hp * 0.5, "%s: he waits, and does no harm" % role)
	_check(Music.now == "" and Music._gain.values().max() == 0.0, "%s: nothing plays while he kneels (%s)" % [role, Music.now])
	_check(gate.cards.seen.any(func(l: String) -> bool: return l.contains("He won't take it from me")), "%s: Shiori says who has to" % role)
	_check(not gate.spots.use("out"), "%s: no leaving him there" % role)
	_check(gate.spots.use("tell"), "%s: F tells him" % role)
	for i in 30:
		await get_tree().physics_frame
	_check(gate.fell and Game.story_progress.exp_c > exp, "%s: he lets go, and the clear pays" % role)
	for line: String in SeaGate.WARNS[role] + [SeaGate.FAREWELL, "Boat's… still out.", "Not landed. Not landed.", "Can't stop. Still out.", "Still… out…", "Boat's in.", "…Landed?", "…Good."]:
		_check(gate.cards.seen.any(func(l: String) -> bool: return l.contains(line)), "%s: \"%s\" is said" % [role, line])
	_check(not gate.spots.use("leaf"), "%s: the chest comes first" % role)
	_check(gate.spots.use("chest"), "%s: the chest opens" % role)
	_check(not gate.spots.use("chest"), "%s: once" % role)
	for id: StringName in BossChest.FIRST[role]:
		_check(Game.story_gear.owns(id), "%s: %s" % [role, ItemDB.title(id)])
	_check(Game.story_bag.count(&"pot_hp_large") == 1, "%s: a large potion" % role)
	_check(not gate.spots.use("out"), "%s: the letter first" % role)
	_check(gate.spots.use("leaf"), "%s: the letter" % role)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(s.step_id("q5") == "return" and gate._may_leave(), "%s: then out to the landing (%s)" % [role, s.step_id("q5")])
	_check(QuestWindow.paper_text(0).contains("Nagi will ring you in"), "%s: the note is whole" % role)
	s.set_flag("quiet")
	_check(s.finish("q5"), "%s: the quest can be closed" % role)


func _hard() -> void:
	Game.story.flags["cave_hard"] = true  # as a save from before Medium has it
	_check(CaveRooms.chosen(Game.story) == "hard", "an older save's Hard is still Hard")
	Game.story.flags["cave_difficulty"] = "medium"
	_check(CaveRooms.chosen(Game.story) == "medium", "and what is chosen now counts first")
	Game.story.flags["cave_difficulty"] = "hard"
	CaveRooms.forget(Game.story)
	await _open_scene()
	var m: Monster = gate.cave.rooms[0].packs[0][0]
	_check(is_equal_approx(m.max_hp, 180.0 * 1.6) and is_equal_approx(m.attack_damage_override, 7.5 * 1.35), "Hard: the rooms' monsters too (%.0f HP, %.2f damage)" % [m.max_hp, m.attack_damage_override])
	await _open_gate()
	gate.hero.god_mode = true
	var b := gate.boss
	_check(is_equal_approx(b.max_hp, 6720.0) and is_equal_approx(b.damage_mult, 1.35) and b.difficulty == "hard" and not b.kneels, "Hard: 1.6 x HP, 1.35 x damage, and he doesn't kneel")
	_check(is_equal_approx(b.attack_damage(), 10.0 * 1.35), "the readout of his damage has Hard in it (%.2f)" % b.attack_damage())
	b.respawn()
	_check(is_equal_approx(b.max_hp, 6720.0) and b.hp == b.max_hp, "and he would come back with Hard's HP (%.0f)" % b.max_hp)
	_check(b.boss_display_name().begins_with("THE BELL WARDEN"), "his bar reads in full (%s)" % b.boss_display_name())
	var coins := Game.story_progress.coins
	await _down_to(0.3)
	for i in 400:
		if gate.fell:
			break
		if b.can_be_hit():
			_hit(500.0)
		await get_tree().physics_frame
	_check(not gate.hero.weapon_awakened and b.phase == 2, "on a repeat his phase 2 leaves the woken weapon as it is")
	_check(gate.fell and Game.story_progress.coins == coins + 280, "the first Hard clear pays 280 coins (%d)" % (Game.story_progress.coins - coins))
	for i in 10:
		await get_tree().physics_frame
	_check(gate.spots.use("chest"), "and has its own chest")
	_check(gate._may_leave(), "and the way out is open")
	for i in 900:
		TimeManager.clear_all()  # hit-stop keeps real time, which hardly passes here
		await get_tree().physics_frame
	_check(not is_instance_valid(b), "he doesn't stand up again" if not is_instance_valid(b) else "he is gone (state %d for %.1f s, time x%.2f)" % [b.state, b.state_time, Engine.time_scale])


## What Shiori says after a loss.
func _losses() -> void:
	for it: Array in [[80, 1, "That isn't anger. He's working."], [80, 2, "He was never quick. Use that."], [60, 2, "You had him listening."],
			[40, 2, "Your weapon remembered. So will you."], [10, 4, "So close. He almost looked up."], [10, 3, "He's as tired as you are."]]:
		_check(SeaGate.loss_line(it[0], it[1]) == it[2], "loss %d at %d%%: %s" % [it[1], it[0], it[2]])


## The odds as they were decided (D142, D148, D158).
func _chances() -> void:
	var s := Game.story
	for it: Array in [["weapon", "easy", 8.0, 10], ["weapon", "medium", 14.0, 7], ["weapon", "hard", 20.0, 5],
			["armor", "easy", 10.0, 8], ["armor", "medium", 17.0, 6], ["armor", "hard", 25.0, 4]]:
		s.flags["miss_" + it[0]] = 0
		_check(BossChest.odds(it[0], it[1]) == {"chance": it[2], "left": it[3]}, "%s starts at %s%%" % [it[0], it[2]])
		s.flags["miss_" + it[0]] = int(it[3]) - 1
		_check(BossChest.odds(it[0], it[1]).chance == 100.0, "%s is certain on clear %d" % [it[0], it[3]])
