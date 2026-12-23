extends Node
## Plays the Sea-Gate headless: `tools/godot.ps1 --headless --fixed-fps 60 res://scenes/sea_gate.tscn '--' --gate-check`.
## Both classes go through the story's fight, its ending, the chest and the letter; then a Hard run.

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
	for role: String in ["guardian", "duelist"]:
		_begin(role)
		await _open_scene()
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
	_check(gate.boss.max_hp == 1800.0 and gate.boss.kneels, "%s: the story's Warden (%d HP)" % [role, gate.boss.max_hp])
	_check(get_tree().get_first_node_in_group("shiori") != null, "%s: Shiori is with him" % role)
	_check(s.step_id("q5") == "warden", "%s: the quest waits for the bell" % role)
	await _down_to(0.7)
	_check(not hero.weapon_awakened, "%s: the weapon sleeps" % role)
	await _down_to(0.4)
	_check(hero.weapon_awakened, "%s: it wakes at 45%%" % role)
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
	Game.story.flags["cave_hard"] = true
	await _open_scene()
	gate.hero.god_mode = true
	var b := gate.boss
	_check(is_equal_approx(b.max_hp, 2880.0) and is_equal_approx(b.damage_mult, 1.35) and b.hard_mode and not b.kneels, "Hard: 1.6 x HP, 1.35 x damage, and he doesn't kneel")
	_check(b.boss_display_name().begins_with("THE BELL WARDEN"), "his bar reads in full (%s)" % b.boss_display_name())
	var coins := Game.story_progress.coins
	await _down_to(0.3)
	for i in 400:
		if gate.fell:
			break
		if b.can_be_hit():
			_hit(500.0)
		await get_tree().physics_frame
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
	for it: Array in [["weapon", false, 8.0, 10], ["weapon", true, 20.0, 5], ["armor", false, 10.0, 8], ["armor", true, 25.0, 4]]:
		s.flags["miss_" + it[0]] = 0
		_check(BossChest.odds(it[0], it[1]) == {"chance": it[2], "left": it[3]}, "%s starts at %s%%" % [it[0], it[2]])
		s.flags["miss_" + it[0]] = int(it[3]) - 1
		_check(BossChest.odds(it[0], it[1]).chance == 100.0, "%s is certain on clear %d" % [it[0], it[3]])
