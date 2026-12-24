extends Node
## Headless checks of the engine-level rules on the current three classes (not in class_check.gd):
## assets, damage and Defense, the Lancer's guard meter, the monster's AI and swipe, the F3 panel
## and T spawner, walking without foot skate, and the pike's clearance. Run with:
##   godot --headless --path . --fixed-fps 60 -- --core-check
## Prints PASS/FAIL lines and quits with exit code 0 (all pass) or 1.

var _fails := 0
var _checks := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	await _ticks(20)
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	var rig := get_tree().get_first_node_in_group("camera_rig")
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	if hero == null or rig == null or monster == null:
		_check(false, "scene has hero, camera rig and a monster")
		_finish()
		return
	monster.passive = true
	Game.mouse_facing = true  # aim where aim_override says
	hero.aim_override_on = true
	hero.aim_override = monster.global_position
	# hit-stop is timed in real milliseconds, which headless frames outrun: off here (class_check covers it)
	for name in ["combo_hitstop", "sword_hitstop"]:
		Game.tuning.set(name, PackedFloat32Array([0.0, 0.0, 0.0]))
	Game.tuning.monster_hitstop = 0.0
	hero.load_combat_stats()
	if "--only-bag" in OS.get_cmdline_user_args():  # while working on the inventory
		await preload("res://tools/inventory_tests.gd").new().run(self, hero)
		_finish()
		return
	_asset_tests()
	_sound_tests()
	_data_tests()
	_curve_tests()
	_reward_tests()
	_save_tests()
	_start_view_tests(rig)
	await _damage_tests(hero, rig.camera)
	_growth_tests(hero)
	await _guard_tests(hero, rig.camera)
	await _ai_tests(hero, rig.camera)
	await _stance_tests(hero, rig.camera)
	await _swipe_tests(hero, rig.camera)
	await _bolt_tests(hero, rig.camera)
	await _death_tests(hero)
	await _progress_tests(hero)
	await preload("res://tools/inventory_tests.gd").new().run(self, hero)
	await _body_tests(hero)
	await _attack_tests(hero)
	await _ui_tests(hero)
	await _own_keys_tests(hero)
	await _look_and_strafe_tests(hero)
	await _hud_piece_tests()
	await _feel_tests(hero)
	await _stats_panel_tests(hero, rig.camera)
	await _playtest_tool_tests(hero, rig.camera)
	await _walk_tests(hero, rig.camera)
	_pike_tests(hero)
	_finish()


## Assets: every model the game spawns must really load (a missing import cache makes
## the game fall back to capsules or fail to parse a script, and nothing else notices),
## and every script that preloads art must compile.
func _asset_tests() -> void:
	for section in ["hero", "monster"]:
		var scene := AssetConfig.load_resource(section, "model") as PackedScene
		_check(scene != null, "model '%s' loads from the import cache (no placeholder fallback)" % section)
	for id in ["cultist_caster", "cultist_summoner", "boss_dungeon_1"]:
		var path := "res://assets/characters/%s/%s.glb" % [id, id]
		_check(load(path) is PackedScene, "%s loads from the import cache (the T spawner would fall back to a capsule)" % path)
	for path in ["res://scripts/core/game.gd", "res://scripts/actors/hero.gd", "res://scripts/actors/monster.gd"]:
		var s := load(path) as GDScript
		_check(s != null and s.can_instantiate(), "%s compiles" % path)
	for m in get_tree().get_nodes_in_group("enemy"):
		var v = m.get("visual")
		_check(v == null or not v.is_placeholder, "enemy %s uses its real model, not a placeholder" % m.name)
	var hv = get_tree().get_first_node_in_group("hero").get("visual")
	_check(hv != null and not hv.is_placeholder, "the hero uses its real model, not a placeholder")
	# the warm shade (D206) needs both marks in every mesh he swaps between as his hands open and close
	var poses := 0
	var marked := 0
	for set_of: Array in hv._hand_meshes:
		for mesh: ArrayMesh in set_of.slice(1):
			var marks = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			var skin := 0
			var hair := 0
			for m: Vector2 in (marks if marks != null else PackedVector2Array()):
				skin += int(m.x > 0.99 and m.y < 0.01)
				hair += int(m.y > 0.99 and m.x < 0.01)
			poses += 1
			marked += int(skin > 500 and hair > 1000)
	_check(poses == 5 and marked == poses, "his skin and hair are marked for the shader in every hand pose (%d of %d)" % [marked, poses])


## Sounds: every event has its file or takes, all 72 of them, and each one is played
## somewhere.
func _sound_tests() -> void:
	var takes := 0
	var silent: Array[String] = []
	for e: String in Sfx.EVENTS:
		var s: AudioStream = Sfx._streams.get(e)
		if s == null:
			silent.append(e)
		else:
			takes += (s as AudioStreamRandomizer).streams_count if s is AudioStreamRandomizer else 1
	_check(silent.is_empty() and takes == 72, "every sound event loads, 72 files in all (%d, missing %s)" % [takes, silent])
	var packed: Array[String] = []
	for e: String in Sfx.EVENTS:
		var s: AudioStream = Sfx._streams.get(e)
		var files: Array[AudioStream] = [s]
		if s is AudioStreamRandomizer:
			files.clear()
			for i in (s as AudioStreamRandomizer).streams_count:
				files.append((s as AudioStreamRandomizer).get_stream(i))
		if files.any(func(f: AudioStream) -> bool: return not f is AudioStreamWAV):
			packed.append(e)
	_check(packed.is_empty(), "every sound is a WAV: starting an OGG costs half a millisecond, and a hit starts three (%s)" % [packed])
	var code := ""
	for folder in ["res://scripts/actors", "res://scripts/ui", "res://scripts/story"]:
		for f in DirAccess.get_files_at(folder):
			if f.ends_with(".gd"):
				code += FileAccess.get_file_as_string(folder + "/" + f)
	var unplayed: Array[String] = []
	for e: String in Sfx.EVENTS:
		if not code.contains("&\"%s\"" % e):
			unplayed.append(e)
	_check(unplayed.is_empty(), "every sound event is played from the game's code (%s)" % [unplayed])


## A game starts at the Balanced view, and a saved zoom is only kept against that start size.
func _start_view_tests(rig: Node) -> void:
	var t := Game.tuning
	# --- start view: "Balanced" (Astra brief 02 camera study, Lior's pick), one wheel step in
	_check(is_equal_approx(t.camera_start_size, 8.272) and is_equal_approx(t.camera_ortho_size, 9.4)
			and absf(t.camera_start_size - t.camera_ortho_size * (1.0 - t.camera_zoom_step)) < 0.01,
			"a game starts at the Balanced view 8.272, one step in from the widest 9.4")
	var cfg := ConfigFile.new()
	_check(is_equal_approx(rig.start_zoom(cfg), t.camera_start_size), "no saved zoom: start at camera_start_size")
	cfg.set_value("camera", "zoom_size", 5.6)
	_check(is_equal_approx(rig.start_zoom(cfg), t.camera_start_size), "a zoom saved before the start size changed is not used")
	cfg.set_value("camera", "zoom_start", t.camera_start_size)
	_check(is_equal_approx(rig.start_zoom(cfg), 5.6), "a zoom saved against this start size is kept")


## Crit, defense and the 30% floor (D224). Crit Rate is forced to 0 or 1: no dice.
func _damage_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	if monster == null:
		return
	var t := Game.tuning

	# --- the formula on its own
	var d := CombatMath.resolve_damage(14.0, false, 1.25, 1.0)
	_check(is_equal_approx(d.after_def, 13.0), "14 damage against 1 DEF = 13 (%.2f)" % d.after_def)
	d = CombatMath.resolve_damage(14.0, true, 1.25, 5.0)
	_check(is_equal_approx(d.after_def, 12.5), "crit first, then DEF: 14 x 1.25 - 5 = 12.5 (%.2f)" % d.after_def)
	d = CombatMath.resolve_damage(3.0, false, 1.25, 8.0)
	_check(is_equal_approx(d.after_def, 1.0), "a small hit still deals 1 (%.2f)" % d.after_def)
	d = CombatMath.resolve_damage(10.0, false, 1.25, 50.0)
	_check(is_equal_approx(d.after_def, 3.0), "DEF never takes more than 70%% of a hit: 10 against 50 DEF = 3 (%.2f)" % d.after_def)
	d = CombatMath.resolve_damage(10.0, true, 1.25, 50.0)
	_check(is_equal_approx(d.after_def, 3.75), "and of a crit, 30%% of the crit (%.2f)" % d.after_def)
	var bh := HitInfo.new()
	bh.raw_damage = 14.0
	bh.resolve(5.0, true)
	_check(bh.damage == 0.0 and is_equal_approx(bh.guard_damage, 9.0) and bh.was_blocked,
			"a blocked hit: 0 to HP, the full 9 after DEF to the guard meter (%.2f / %.2f)" % [bh.damage, bh.guard_damage])

	# --- the actors' own stats
	hero.load_combat_stats()
	monster.load_combat_stats()
	_check(t.crit_chance == 0.03 and t.crit_multiplier == 1.25 and t.monster_crit_chance == 0.03 and t.monster_crit_multiplier == 1.25,
			"tuning: Crit Rate 3%, Crit Damage 1.25x, hero and monster")
	_check(hero.crit_rate == 0.03 and hero.crit_damage == 1.25 and monster.crit_rate == 0.03 and monster.crit_damage == 1.25,
			"hero and monster load the crit stats")
	_check(hero.defense == 1.0 and monster.defense == 1.0 and monster.effective_defense() == 1.0, "hero and monster start with 1 DEF")
	_use(hero, Hero.Role.FISTS)
	_check(hero.effective_defense() == 1.0, "fists: no shield, DEF 1 (%.0f)" % hero.effective_defense())
	_use(hero, Hero.Role.LANCER)
	_check(hero.effective_defense() == 4.0, "the Lancer's shield adds 3 DEF (%.0f)" % hero.effective_defense())

	# --- the hero hitting the monster, with and without a crit
	var thrust: float = t.sword_damage[0] # the Lancer's first thrust, from tuning
	for rate: float in [0.0, 1.0]:
		await _place(hero, monster)
		hero.crit_rate = rate
		var hp0 := monster.hp
		hero._land_hit(monster, 0, monster.global_position)
		var taken := hp0 - monster.hp
		var want := thrust * (1.25 if rate > 0.0 else 1.0) - monster.defense
		_check(is_equal_approx(taken, want) and hero.last_hit_dealt.is_crit == (rate > 0.0) and is_equal_approx(monster.last_hit_taken.final, want),
				"the Lancer's thrust at %.0f%% crit takes %.2f off the monster (%.2f)" % [rate * 100.0, want, taken])

	# --- the monster hitting the hero through its real attack path
	for case: Array in [[Hero.Role.LANCER, 0.0, 10.0], [Hero.Role.LANCER, 1.0, 13.5], [Hero.Role.FISTS, 0.0, 13.0], [Hero.Role.FISTS, 1.0, 16.5]]:
		_use(hero, case[0])
		await _place(hero, monster)
		hero._iframes = 0.0
		hero.hp = hero.max_hp
		monster.crit_rate = case[1]
		monster._try_hit_hero(Vector3.ZERO)
		var lost := hero.max_hp - hero.hp
		_check(is_equal_approx(lost, case[2]) and monster.last_hit_dealt.is_crit == (case[1] > 0.0) and is_equal_approx(hero.last_hit_taken.final, case[2]),
				"monster hit, %s, %.0f%% crit: hero loses %.1f (%.2f)" % [Hero.Role.find_key(case[0]), case[1] * 100.0, case[2], lost])

	# --- the 30% floor on a live hit
	_use(hero, Hero.Role.LANCER)
	await _place(hero, monster)
	monster.defense = 100.0
	var hp1 := monster.hp
	hero._land_hit(monster, 0, monster.global_position)
	_check(is_equal_approx(hp1 - monster.hp, 4.2), "a monster with 100 DEF still loses 30%% of a hit of 14 (%.2f)" % (hp1 - monster.hp))

	# --- Bug B: multi-target mixed crit (1st enemy normal, 2nd enemy crit) keeps per-enemy colour, crit sound, zoom punch and hit-stop
	var saved_combo_hs: PackedFloat32Array = t.combo_hitstop.duplicate()
	var saved_sword_hs: PackedFloat32Array = t.sword_hitstop.duplicate()
	t.combo_hitstop = PackedFloat32Array([0.05, 0.06, 0.09])
	t.sword_hitstop = PackedFloat32Array([0.05, 0.06, 0.09])
	var m2 := load("res://scenes/monster.tscn").instantiate() as Monster
	monster.get_parent().add_child(m2)
	m2.passive = true
	await _ticks(2)
	var rig := get_tree().get_first_node_in_group("camera_rig")
	var crit_stream: AudioStream = Sfx._streams.get("hit_crit")
	for role_id: int in [Hero.Role.FISTS, Hero.Role.LANCER, Hero.Role.SWORDSMAN]:
		var cname: String = ["", "Wanderer", "Guardian", "Duelist"][role_id]
		_use(hero, role_id)
		await _place(hero, monster)
		hero.global_position = Vector3.ZERO
		hero.facing_yaw = 0.0
		hero.rotation.y = 0.0
		monster.global_position = Vector3(-0.25, 0.0, -0.80)
		m2.global_position = Vector3(0.25, 0.0, -0.85)
		monster.max_hp = 500.0; monster.hp = 500.0; monster._spawn_immune = 0.0; monster.defense = 1.0
		m2.max_hp = 500.0; m2.hp = 500.0; m2._spawn_immune = 0.0; m2.defense = 1.0
		for l: Label3D in Fx._numbers:
			l.visible = false
		for p: AudioStreamPlayer in Sfx._players:
			p.stop()
			p.stream = null
		TimeManager.clear_all()
		rig._punch = 0.0
		hero._felt = false
		hero._stopped = false
		if "_crit_sfx" in hero:
			hero.set("_crit_sfx", false)
		hero.crit_rate = 0.0
		hero._land_hit(monster, 0, monster.global_position + Vector3(0, 0.5, 0))
		hero.crit_rate = 1.0
		hero._land_hit(m2, 0, m2.global_position + Vector3(0, 0.5, 0))
		var lbl_norm := _popup("%d" % roundi(monster.last_hit_taken.final))
		var lbl_crit := _popup("%d!" % roundi(m2.last_hit_taken.final))
		var norm_not_gold := lbl_norm != null and not Color(lbl_norm.modulate, 1.0).is_equal_approx(Fx.COLOR_GOLD)
		var crit_is_gold := lbl_crit != null and Color(lbl_crit.modulate, 1.0).is_equal_approx(Fx.COLOR_GOLD)
		var played_crit := false
		for p: AudioStreamPlayer in Sfx._players:
			if p.stream == crit_stream:
				played_crit = true
				break
		_check(norm_not_gold and crit_is_gold,
				"%s basic hit (2-target mixed crit): normal popup is not gold (%s) and 2nd-enemy crit popup is gold (%s)" % [
					cname, str(lbl_norm.modulate) if lbl_norm else "missing", str(lbl_crit.modulate) if lbl_crit else "missing"])
		_check(played_crit and rig._punch >= 0.014 and TimeManager.is_active(&"hitstop"),
				"%s basic hit (2nd-enemy crit): plays hit_crit=%s, zoom_punch=%.3f (>=0.014), hitstop=%s" % [
					cname, str(played_crit), rig._punch, str(TimeManager.is_active(&"hitstop"))])
	m2.free()
	t.combo_hitstop = saved_combo_hs
	t.sword_hitstop = saved_sword_hs

	hero.load_combat_stats()
	monster.load_combat_stats()
	hero._iframes = 0.0
	hero.hp = hero.max_hp
	monster.hp = monster.max_hp
	TimeManager.clear_all()
	await _seconds(0.6)


## Damage grows with level and weapon (D193), so an enemy of his own level takes about as many hits all the way.
func _growth_tests(hero: Hero) -> void:
	var got := []
	for level in [1, 2, 3, 4, 5]:
		got.append(snappedf(Game.growth_at(level), 0.001))
	_check(got == [1.0, 1.154, 1.231, 1.385, 1.462], "growth with a first weapon, levels 1 to 5 (%s)" % [got])
	for level in range(2, 11):
		_check(Game.growth_at(level) > Game.growth_at(level - 1), "level %d hits harder than level %d" % [level, level - 1])
	got = [&"wpn_t2_pike", &"wpn_tidecrest_pike", &"wpn_t3_pike"].map(func(id: StringName) -> float: return snappedf(Game.growth_at(4, id), 0.001))
	_check(got == [1.615, 1.692, 1.846], "at level 4 with a Tier 2, a rare and a Tier 3 pike (%s)" % [got])
	_check(ItemDB.items().keys().all(func(id: String) -> bool: return ItemDB.slot(id) != &"weapon" or ItemDB.type(id) != "gear" or ItemDB.stats(id).has("hit_max")),
			"every weapon says what it adds to a hit")
	_check(is_equal_approx(hero.effective_attack_mult(), 1.0), "the arena hits as at level 1 (%.3f)" % hero.effective_attack_mult())
	var cultists: Dictionary = DataDB.table(&"region1/camps").levels
	for case: Array in [[Hero.Role.LANCER, [3, 3, 4, 4]], [Hero.Role.SWORDSMAN, [4, 5, 6, 6]]]:
		_use(hero, case[0])
		var combo := hero.attack_damages()
		var hits := []
		for level in [1, 2, 3, 4]:
			var hp := float(cultists[str(level)].melee_hp)
			var n := 0
			while hp > 0.0:
				hp -= combo[n % 3] * Game.growth_at(level) - 1.0
				n += 1
			hits.append(n)
		_check(hits == case[1], "%s: combo hits for a cultist of his level, 1 to 4: %s (%s)" % [Hero.Role.find_key(case[0]), case[1], hits])
	_use(hero, Hero.Role.LANCER)
	var quake := hero.attack_damages()[0] * float(Hero.FLOW_DEFAULTS.slam_power)
	_check(roundi(quake - 1.0) == 60 and quake * Game.growth_at(2) - 1.0 >= float(cultists["2"].melee_hp) and quake * Game.growth_at(3) - 1.0 < float(cultists["3"].melee_hp),
			"one Shieldquake lands 60; it fells a cultist of his level at 1 and 2, not at 3 (%.1f)" % (quake - 1.0))


## The guard meter: drain, break, stagger, refill delay, the re-block threshold, and hits
## that go through the shield. Times are counted in physics ticks.
func _guard_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	if monster == null:
		return
	var t := Game.tuning
	var tps := float(Engine.physics_ticks_per_second)
	_use(hero, Hero.Role.LANCER)
	hero.load_combat_stats()
	monster.load_combat_stats()
	monster.crit_rate = 0.0

	_check(t.guard_meter_mult == 1.0 and t.guard_refill_delay == 2.0 and t.guard_refill_time == 4.0
			and t.guard_break_stagger == 0.5 and t.guard_reblock_frac == 0.3,
			"tuning: guard meter 1.0x max HP, refill after 2 s in 4 s, 0.5 s stagger, block again at 30%")
	await _place(hero, monster, cam)
	_check(hero.guard_max == hero.max_hp and hero.guard_meter == hero.guard_max,
			"the guard meter starts full and equals max HP (%.0f / %.0f)" % [hero.guard_meter, hero.guard_max])
	hero.guard_meter = 50.0
	t.guard_meter_mult = 1.5
	hero.load_combat_stats()
	_check(is_equal_approx(hero.guard_max, 150.0) and is_equal_approx(hero.guard_meter, 75.0),
			"a 1.5x meter is 150 and stays half full (%.0f / %.0f)" % [hero.guard_meter, hero.guard_max])
	t.guard_meter_mult = 1.0
	hero.load_combat_stats()

	# --- drain: the damage after crit and DEF, HP untouched, the quiet popup
	await _place(hero, monster, cam)
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	Input.action_press(&"block")
	await _ticks(3)
	var hud := get_tree().get_first_node_in_group("hud")
	monster._try_hit_hero(Vector3.ZERO)
	_check(monster.last_hit_dealt.guard == 10.0 and monster.last_hit_dealt.final == 0.0 and hero.hp == hero.max_hp
			and is_equal_approx(hero.guard_meter, hero.guard_max - 10.0),
			"a blocked swipe: 14 - 4 DEF = 10 off the meter, HP 0 (meter %.1f, hp %.1f)" % [hero.guard_meter, hero.hp])
	_check(_popup("Blocked") != null, "a blocked hit pops \"Blocked\"")
	_check(is_equal_approx(Engine.time_scale, 1.0), "Guardian Guard: plain block keeps time_scale at 1.0 (got %.2f)" % Engine.time_scale)
	await _ticks(3)
	_check(hud != null and is_equal_approx(hud._guard_bar.value, hero.guard_meter / hero.guard_max),
			"the HUD guard bar follows the meter")
	var before := hero.guard_meter
	monster.crit_rate = 1.0
	monster._try_hit_hero(Vector3.ZERO)
	_check(is_equal_approx(before - hero.guard_meter, 13.5) and hero.hp == hero.max_hp,
			"a blocked crit drains 14 x 1.25 - 4 = 13.5 (%.2f)" % (before - hero.guard_meter))
	monster.crit_rate = 0.0

	# --- no refill while the shield is up, however long
	var held := hero.guard_meter
	await _ticks(int(2.5 * tps))
	_check(is_equal_approx(hero.guard_meter, held), "the meter doesn't refill while blocking (%.1f)" % hero.guard_meter)

	# --- unblockable (the red slam): through the raised shield, the meter is not touched
	hero._iframes = 0.0
	var slam := _monster_hit(monster, hero, true)
	slam.kind = &"red_slam"
	slam.unblockable = true
	var r := hero.receive_hit(slam)
	_check(r == &"hit" and is_equal_approx(hero.hp, hero.max_hp - 6.0) and hero.guard_meter == held
			and hero.state == Hero.State.HURT,
			"the red slam goes through the block: HP %.0f, meter %.1f (%s)" % [hero.hp, hero.guard_meter, r])
	# ...also in the short invulnerability after a hit (it read as blocked: Dec 15 playtest);
	# only a roll gets out of it
	var hp_s := hero.hp
	_check(hero._iframes > 0.0 and hero.receive_hit(slam) == &"hit" and hero.hp < hp_s,
			"the red slam lands in the post-hit invulnerability too (HP %.0f -> %.0f)" % [hp_s, hero.hp])
	var normal := _monster_hit(monster, hero)
	_check(hero.receive_hit(normal) == &"evaded", "a normal hit is still evaded in that invulnerability")
	hero.state = Hero.State.DASH
	_check(hero.receive_hit(slam) == &"evaded", "rolling dodges the red slam")
	hero._enter_move()
	hero.hp = hero.max_hp
	Input.action_release(&"block")

	# --- break: the hit that empties the meter costs no HP, and staggers
	await _place(hero, monster, cam)
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	Input.action_press(&"block")
	await _ticks(3)
	hero.guard_meter = 6.0
	r = hero.receive_hit(_monster_hit(monster, hero, true))  # 6 after DEF: exactly empties it
	_check(r == &"blocked" and hero.guard_meter == 0.0 and hero.guard_broken and hero.hp == hero.max_hp
			and hero.state == Hero.State.GUARD_BREAK,
			"emptying the meter breaks the guard, HP untouched (%s, %s)" % [r, Hero.State.keys()[hero.state]])
	_check(_popup("Guard Break!") != null, "a broken guard pops \"Guard Break!\"")
	TimeManager.clear_all()

	# --- during the stagger: nothing works, a hit goes to HP and doesn't cut it short
	var ticks := 0
	var acted := false
	var hurt_done := false
	var at := hero.global_position
	Input.action_press(&"move_right")
	while hero.state == Hero.State.GUARD_BREAK and ticks < int(2.0 * tps):
		if ticks == 5 or ticks == 30:
			Input.action_press(&"attack")
			Input.action_press(hero.evade_action())
		if ticks == 8 or ticks == 33:
			Input.action_release(&"attack")
			Input.action_release(hero.evade_action())
		if ticks == 10:
			hero._iframes = 0.0
			var during := hero.receive_hit(_monster_hit(monster, hero))
			hurt_done = during == &"hit" and is_equal_approx(hero.hp, hero.max_hp - 6.0)
			TimeManager.clear_all()
		if ticks < int(0.4 * tps) and hero.state != Hero.State.GUARD_BREAK:
			acted = true
		if ticks == int(0.4 * tps):
			_check(CombatMath.flat(hero.global_position - at).length() < 0.35,
					"staggered: a held move key doesn't walk the hero (knockback only)")
		await get_tree().physics_frame
		ticks += 1
	Input.action_release(&"move_right")
	_check(hurt_done, "a hit during the stagger goes to HP (hp %.0f)" % hero.hp)
	_check(not acted and absf(ticks / tps - t.guard_break_stagger) < 0.05,
			"the stagger lasts 0.5 s: no attack, roll or early end (%.3f s)" % (ticks / tps))

	# --- refill: nothing for 2 s, then up; block comes back at 30% with the button still held
	var blocked_broken := false
	while hero.guard_meter <= 0.0 and ticks < int(4.0 * tps):
		blocked_broken = blocked_broken or hero.state == Hero.State.BLOCK
		await get_tree().physics_frame
		ticks += 1
	_check(not blocked_broken, "a broken guard can't block with the button held")
	_check(absf(ticks / tps - t.guard_refill_delay) < 0.05, "the refill starts 2 s after the block ends (%.3f s)" % (ticks / tps))
	var raised_early := false
	while hero.state != Hero.State.BLOCK and ticks < int(8.0 * tps):
		await get_tree().physics_frame
		ticks += 1
		if hero.state == Hero.State.BLOCK and hero.guard_meter < hero.guard_max * t.guard_reblock_frac - 0.5:
			raised_early = true
	_check(not raised_early and hero.state == Hero.State.BLOCK and not hero.guard_broken
			and absf(ticks / tps - (t.guard_refill_delay + t.guard_reblock_frac * t.guard_refill_time)) < 0.08,
			"block is allowed again at 30%% of the meter (%.3f s, meter %.1f)" % [ticks / tps, hero.guard_meter])
	Input.action_release(&"block")

	# --- the refill from empty: 2 s delay, then 4 s to full
	await _place(hero, monster, cam)
	hero._enter_block()
	hero.guard_meter = 0.0
	hero._enter_move()
	hero._guard_rest = 0.0
	ticks = 0
	while hero.guard_meter < hero.guard_max and ticks < int(9.0 * tps):
		await get_tree().physics_frame
		ticks += 1
	_check(absf(ticks / tps - (t.guard_refill_delay + t.guard_refill_time)) < 0.08,
			"empty to full takes 2 s + 4 s (%.3f s)" % (ticks / tps))

	# --- an empty meter: the hit goes to HP
	hero._iframes = 0.0
	hero.hp = hero.max_hp
	hero._enter_block()
	hero.guard_meter = 0.0
	r = hero.receive_hit(_monster_hit(monster, hero, true))
	_check(r == &"hit" and is_equal_approx(hero.hp, hero.max_hp - 6.0), "with the meter empty a hit goes to HP (%s, %.0f)" % [r, hero.hp])

	# --- Item 5: plain unblocked hit enters HURT (Guardian hit from behind, Wanderer in MOVE + hurt i-frames)
	await _place(hero, monster, cam)
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	Input.action_press(&"block")
	await _ticks(3)
	hero.facing_yaw = PI  # face away from the monster
	await _ticks(2)
	var r_back := hero.receive_hit(_monster_hit(monster, hero))
	_check(r_back == &"hit" and is_equal_approx(hero.hp, hero.max_hp - 6.0) and hero.state == Hero.State.HURT,
			"Guardian Guard: unblocked hit from behind enters HURT and deals 6 HP (res=%s state=%s hp=%.1f)" % [r_back, Hero.State.keys()[hero.state], hero.hp])
	Input.action_release(&"block")
	_use(hero, Hero.Role.FISTS)
	await _place(hero, monster, cam)
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	var r_plain := hero.receive_hit(_monster_hit(monster, hero))
	_check(r_plain == &"hit" and hero.state == Hero.State.HURT,
			"Wanderer MOVE: plain unblocked hit enters HURT (res=%s state=%s)" % [r_plain, Hero.State.keys()[hero.state]])
	var r_if := hero.receive_hit(_monster_hit(monster, hero))
	_check(r_if == &"evaded", "Wanderer HURT: post-hit i-frames evade immediate follow-up hit (res=%s)" % r_if)
	_use(hero, Hero.Role.LANCER)

	# --- a monster's crit on the hero has its own colour; the hero's stays gold
	await _place(hero, monster, cam)
	hero._iframes = 0.0
	hero.hp = hero.max_hp
	monster.crit_rate = 1.0
	monster._try_hit_hero(Vector3.ZERO)
	var lbl := _popup("14!")  # 14 x 1.25 - 4 = 13.5
	_check(lbl != null and Color(lbl.modulate, 1.0).is_equal_approx(Fx.COLOR_ENEMY_CRIT),
			"a monster's crit on the hero shows amber with \"!\"")
	hero.crit_rate = 1.0
	hero._land_hit(monster, 0, monster.global_position)
	lbl = _popup("%d!" % roundi(monster.last_hit_taken.final))
	_check(lbl != null and Color(lbl.modulate, 1.0).is_equal_approx(Fx.COLOR_GOLD), "the hero's crit stays gold")

	hero.load_combat_stats()
	monster.load_combat_stats()
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	monster.hp = monster.max_hp
	TimeManager.clear_all()
	await _seconds(1.2)


func _ai_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	_use(hero, Hero.Role.LANCER)
	# --- the monster notices, closes in, telegraphs and hits an idle hero
	await _place(hero, monster, cam)
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	monster.global_position = Vector3(0, 0, -2.5)
	monster.reset_physics_interpolation()
	monster.passive = false
	var saw := {}
	var hp_before := hero.hp
	var warned_ticks := 0
	var unwarned_ticks := 0
	for k in 5 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		saw[monster.state] = true
		if monster.state == Monster.State.WINDUP and monster.state_time > 0.05:  # drawn on the next frame
			warned_ticks += 1
			unwarned_ticks += 0 if monster.telegraph.visible else 1
		if hero.hp < hp_before:
			break
	_check(warned_ticks > 0 and unwarned_ticks == 0, "the warning shows the whole wind-up (%d ticks, %d without)" % [warned_ticks, unwarned_ticks])
	_check(saw.has(Monster.State.CHASE), "monster chases the hero")
	_check(saw.has(Monster.State.WINDUP), "monster telegraphs (wind-up) before attacking")
	_check(hero.hp < hp_before, "monster attack hits the hero (hp %.0f -> %.0f)" % [hp_before, hero.hp])
	# --- blocking the real attack
	await _seconds(1.5)
	await _place(hero, monster, cam)
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	monster.global_position = Vector3(0, 0, -0.4)
	monster.reset_physics_interpolation()
	monster._attack_cd = 0.0
	monster.passive = false
	var results: Array[StringName] = []
	var cb := func(r: StringName) -> void: results.append(r)
	monster.attack_landed.connect(cb)
	Input.action_press(&"block")
	var mstates := {}
	for k in 4 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		mstates[Monster.State.keys()[monster.state]] = true
		if monster.state == Monster.State.RECOVERY:
			break
	Input.action_release(&"block")
	monster.attack_landed.disconnect(cb)
	_check(results.has(&"blocked"), "holding block stops the real attack %s (hp %.0f, monster went %s)" % [results, hero.hp, mstates.keys()])
	# --- Bug A: monster lunging at a standing guarding Guardian stops in front of the guard (no ~40 deg side slide, no hero drift)
	await _seconds(0.8)
	await _place(hero, monster, cam)
	monster.passive = true
	monster.global_position = Vector3(0.0, 0.0, -2.2)
	monster.facing_yaw = PI
	monster.rotation.y = PI
	monster._move_vel = Vector3.ZERO
	monster._knock = Vector3.ZERO
	monster._attack_cd = 0.0
	monster.reset_physics_interpolation()
	hero.global_position = Vector3.ZERO
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	hero.aim_override_on = true
	hero.aim_override = Vector3(0.0, 0.0, -2.2)
	hero.hp = hero.max_hp
	hero.guard_meter = hero.guard_max
	hero._iframes = 0.0
	hero.reset_physics_interpolation()
	await _ticks(2)
	var hero_start := hero.global_position
	var init_line := CombatMath.flat(monster.global_position - hero_start).normalized()
	monster.passive = false
	monster._set_state(Monster.State.CHASE)
	var g_results: Array[StringName] = []
	var g_cb := func(r: StringName) -> void: g_results.append(r)
	monster.attack_landed.connect(g_cb)
	Input.action_press(&"block")
	var min_dist := 99.0
	var peak_ang := 0.0
	for k in 4 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if monster.state == Monster.State.ATTACK:
			var rel := CombatMath.flat(monster.global_position - hero.global_position)
			min_dist = minf(min_dist, rel.length())
			if rel.length() > 0.01:
				peak_ang = maxf(peak_ang, absf(rad_to_deg(init_line.signed_angle_to(rel.normalized(), Vector3.UP))))
		if monster.state == Monster.State.RECOVERY:
			break
	Input.action_release(&"block")
	monster.attack_landed.disconnect(g_cb)
	var end_rel := CombatMath.flat(monster.global_position - hero.global_position)
	var end_ang := absf(rad_to_deg(init_line.signed_angle_to(end_rel.normalized(), Vector3.UP))) if end_rel.length() > 0.01 else 0.0
	var hero_drift := CombatMath.flat(hero.global_position - hero_start).length()
	_check(g_results.has(&"blocked") and hero.hp == hero.max_hp and peak_ang < 20.0 and end_ang < 20.0
			and min_dist >= Hero.RADIUS + Monster.RADIUS - 0.02 and end_rel.length() <= 1.05 and hero_drift < 0.03,
			"Guardian Guard vs Monster lunge: blocked=%s peak_angle=%.1f deg end_angle=%.1f deg (<20), min_dist=%.3f m (>=0.66) end_dist=%.3f m (<=1.05), hero_drift=%.3f m (<0.03)" % [
				str(g_results), peak_ang, end_ang, min_dist, end_rel.length(), hero_drift])
	monster.passive = true
	await _seconds(1.2)
	# --- Bug A, lunge clamp on its own: Monster._lunge_room stops a lunge at the hero's body. A blocked
	# hit already ends the lunge, so only the clamp keeps an unguarded lunge from sliding round the
	# capsule; it is pinned directly, and returns the full step if only the clamp is reverted.
	await _place(hero, monster, cam)
	monster.passive = true
	hero.global_position = Vector3.ZERO
	monster.global_position = Vector3(0.0, 0.0, -1.15)
	monster._attack_dir = Vector3(0.0, 0.0, 1.0)
	hero.reset_physics_interpolation()
	monster.reset_physics_interpolation()
	var stop_gap := Hero.RADIUS + Monster.RADIUS + 0.02
	var room_ahead := monster._lunge_room(1.0)
	monster.global_position = Vector3(stop_gap + 0.1, 0.0, -1.15)
	var room_beside := monster._lunge_room(1.0)
	monster.global_position = Vector3(0.0, 0.0, -1.15)
	monster._attack_dir = Vector3(0.0, 0.0, -1.0)
	var room_away := monster._lunge_room(1.0)
	monster._attack_dir = Vector3(0.0, 0.0, 1.0)
	hero.state = Hero.State.DASH
	var room_rolling := monster._lunge_room(1.0)
	hero.state = Hero.State.MOVE
	_check(absf(room_ahead - (1.15 - stop_gap)) < 0.01 and room_beside == 1.0 and room_away == 1.0 and room_rolling == 1.0,
			"Monster lunge clamp: stops %.3f m short of the hero's body (want %.3f), full step when passing beside (%.2f), moving away (%.2f) or when the hero rolls (%.2f)" % [
				room_ahead, 1.15 - stop_gap, room_beside, room_away, room_rolling])
	await _ticks(2)
	# --- Bug A, ghost gate on its own: a standing Guardian that a monster overlaps never turns
	# into a ghost (collider kept, no push-back). Fails if only the _ghosting gate is reverted.
	await _place(hero, monster, cam)
	monster.passive = true
	hero.global_position = Vector3.ZERO
	monster.global_position = Vector3(0.0, 0.0, -0.5)
	hero.reset_physics_interpolation()
	monster.reset_physics_interpolation()
	await _ticks(2)
	var stand_start := hero.global_position
	var stayed_solid := true
	for k in 12:
		await get_tree().physics_frame
		stayed_solid = stayed_solid and hero.get_collision_layer_value(2)
	var stand_drift := CombatMath.flat(hero.global_position - stand_start).length()
	_check(stayed_solid and stand_drift < 0.01 and hero._ghosting == false,
			"standing Guardian overlapped by a monster keeps its collider and isn't pushed (solid=%s, drift=%.3f m, ghosting=%s)" % [stayed_solid, stand_drift, hero._ghosting])
	await _seconds(0.3)


## Combat stance triggers and auto-sheathing: Guardian empty thrust draws and stows pike,
## monster wind-up leaves it on the back and its blow draws it (D185), Wanderer hit starts stance without drawing a weapon.
func _stance_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var t := Game.tuning
	var saved_stance := t.combat_stance_time
	t.combat_stance_time = 0.6
	_use(hero, Hero.Role.LANCER)
	await _place(hero, monster, cam)
	monster.passive = true
	monster.global_position = Vector3(3.5, 0, 3.5)
	monster.reset_physics_interpolation()
	hero.combat_time = 0.0
	hero.visual.set_combat_idle(false, true)
	hero.visual.set_weapon_drawn(false)
	await _ticks(3)
	_check(not hero.visual.weapon_drawn, "Guardian calm: pike starts stowed on the back (drawn=%s)" % hero.visual.weapon_drawn)
	await _tap(&"attack")
	await _ticks(2)
	_check(hero.in_combat() and hero.visual.weapon_drawn,
			"Guardian Thrust: empty attack draws pike and starts combat stance (in_combat=%s drawn=%s)" % [hero.in_combat(), hero.visual.weapon_drawn])
	for k in int(1.5 * Engine.physics_ticks_per_second):
		if hero.state == Hero.State.MOVE:
			break
		await get_tree().physics_frame
	await _seconds(1.0)
	_check(not hero.in_combat() and hero.visual.idle_mix() < 0.05 and not hero.visual.weapon_drawn,
			"Guardian combat stance: auto-sheathes pike when stance ends (in_combat=%s mix=%.2f drawn=%s)" % [hero.in_combat(), hero.visual.idle_mix(), hero.visual.weapon_drawn])
	# A monster coming close and winding up doesn't draw the pike; its blow does (D185)
	await _place(hero, monster, cam)
	hero.combat_time = 0.0
	hero.visual.set_combat_idle(false, true)
	hero.visual.set_weapon_drawn(false)
	monster.passive = false
	monster._attack_cd = 0.0
	monster.global_position = Vector3(0, 0, 0.2)
	monster.reset_physics_interpolation()
	var wound := false
	for k in int(1.5 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if monster.state == Monster.State.WINDUP:
			wound = true
			break
	await _ticks(3)
	_check(wound and not hero.in_combat() and not hero.visual.weapon_drawn,
			"Guardian combat stance: a monster winding up beside him starts nothing (windup=%s in_combat=%s drawn=%s)" % [wound, hero.in_combat(), hero.visual.weapon_drawn])
	hero._iframes = 0.0
	for k in int(2.0 * Engine.physics_ticks_per_second):
		if hero.hp < hero.max_hp:
			break
		await get_tree().physics_frame
	_check(hero.hp < hero.max_hp and hero.in_combat() and hero.visual.weapon_drawn,
			"Guardian combat stance: its blow draws the pike (hp=%.0f in_combat=%s drawn=%s)" % [hero.hp, hero.in_combat(), hero.visual.weapon_drawn])
	monster.passive = true
	monster._set_state(Monster.State.IDLE)
	# Wanderer hit enters combat stance without drawing a weapon
	_use(hero, Hero.Role.FISTS)
	await _place(hero, monster, cam)
	hero.combat_time = 0.0
	hero._iframes = 0.0
	hero.receive_hit(_monster_hit(monster, hero))
	_check(hero.in_combat() and not hero.visual.weapon_drawn,
			"Wanderer combat stance: hit taken starts stance with no weapon drawn (in_combat=%s drawn=%s)" % [hero.in_combat(), hero.visual.weapon_drawn])
	t.combat_stance_time = saved_stance


## The swipe's reach and arc: a hit in front, a miss out of reach, a dodge through it, and the
## Lancer's 120 degree guard at its edges.
func _swipe_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	_use(hero, Hero.Role.LANCER)
	# a dry swipe first (hero far off) finds where the hand really goes
	var tuning := Game.tuning
	var turn_was := tuning.monster_windup_turn_deg
	tuning.monster_windup_turn_deg = 0.0
	hero.solid_body = false
	var hand_r := float(AssetConfig.get_value("monster", "hand_hitbox_radius", 0.12))
	var hero_r: float = hero.hurt_capsule()[2]
	await _start_swipe(hero, monster, cam, Vector3(0, 0, -5.0))
	await _until_swipe_done(monster)
	var far := Vector3.ZERO
	for k in monster.debug_sweep.size() / 2:
		var tip: Vector3 = monster.debug_sweep[k * 2 + 1]
		if Vector2(tip.x, tip.z).length() > Vector2(far.x, far.z).length():
			far = tip
	var reach := Vector2(far.x, far.z).length()
	var dir := Vector3(far.x, 0, far.z).normalized()
	var touch := reach + hand_r + hero_r
	var r := await _monster_swipe_result(hero, monster, cam, dir * (touch - 0.12), false)
	_check(r == &"hit", "a swipe hits a hero 0.12 m inside the hand's reach %.2f (%s)" % [reach, r])
	r = await _monster_swipe_result(hero, monster, cam, dir * (touch + 0.3), false)
	_check(r == &"", "a swipe misses a hero 0.3 m past the hand's reach (%s)" % r)
	var warned: float = (monster.telegraph.material_override as ShaderMaterial).get_shader_parameter("reach")
	_check(warned >= touch - 0.03 and warned <= touch + 0.1, "the floor warning matches the real swipe (%.2f m, swipe %.2f)" % [warned, touch])
	_check(monster.attack_range() < touch, "the monster only swings when it can connect (range %.2f m)" % monster.attack_range())
	tuning.monster_windup_turn_deg = turn_was
	hero.solid_body = true
	# the arc's edges, with hits from exact directions (a real swipe's lunge drifts sideways)
	var half := hero.block_arc() * 0.5
	for turn: float in [0.0, 45.0, half - 1.0, half + 1.0, 100.0, 180.0, -(half - 1.0), -(half + 1.0)]:
		await _place(hero, monster)
		hero._iframes = 0.0
		hero.hp = hero.max_hp
		Input.action_press(&"block")
		await _ticks(3)
		var hit := _monster_hit(monster, hero)
		hit.source_pos = hero.global_position + hero.forward().rotated(Vector3.UP, deg_to_rad(turn))
		r = hero.receive_hit(hit)
		Input.action_release(&"block")
		var want := &"blocked" if absf(turn) < half else &"hit"
		_check(r == want, "a hit %+.0f deg off the guard: %s (got %s)" % [turn, want, r])
		TimeManager.clear_all()
	_use(hero, Hero.Role.FISTS)
	r = await _monster_swipe_result(hero, monster, cam, Vector3(0, 0, -0.55), true)
	_check(r == &"evaded" or r == &"", "a roll through the swipe takes no hit (%s)" % r)
	monster.passive = true
	await _seconds(1.0)


## A caster's bolt (D196): one standing still is hit, one walking aside is not; a shield, a wall and the caster's
## death stop it. Each kind has its own outline, warning and wind-up sound.
func _bolt_tests(hero: Hero, cam: Camera3D) -> void:
	var cultist := get_tree().get_first_node_in_group("enemy") as Monster
	var home := cultist.global_position
	cultist.passive = true
	_use(hero, Hero.Role.LANCER)
	var made := {}
	for kind: StringName in [&"caster", &"summoner"]:
		var m := preload("res://scenes/monster.tscn").instantiate() as Monster
		m.get_node("Visual").config_section = "cultist_" + kind
		m.archetype = kind
		m.position = Vector3(0, 0, -9 if kind == &"summoner" else -8)
		hero.get_parent().add_child(m)
		m.passive = true
		made[kind] = m
	await _ticks(2)
	var caster: Monster = made[&"caster"]
	cultist.global_position = Vector3(-7, 0, 7)
	var far := 5.8

	var r := await _bolt(hero, caster, cam, far)
	_check(r.result == &"hit" and hero.hp < hero.max_hp and Fx.bolts.flying.is_empty(), "a bolt hits a hero standing still 5.8 m away (%s)" % r.result)
	_check(r.time > 0.5 and r.time < 0.65, "it takes %.2f s to get there, after %.1f s of wind-up" % [r.time, Game.tuning.monster_windup])
	_check(r.drawn >= CultBolts.PARTS, "the bolt is seen in flight (%d parts)" % r.drawn)
	r = await _bolt(hero, caster, cam, far, func() -> void: Input.action_press(&"move_right"))
	Input.action_release(&"move_right")
	_check(r.result == &"" and hero.hp == hero.max_hp, "it misses a hero who walks aside as it leaves (%s, he walked %.2f m)" % [r.result, r.walked])
	r = await _bolt(hero, caster, cam, far, Callable(), func() -> void: Input.action_press(&"block"))
	Input.action_release(&"block")
	_check(r.result == &"blocked" and hero.hp == hero.max_hp and hero.guard_meter < hero.guard_max, "a raised shield stops it (%s)" % r.result)
	_check(r.moved < 0.02, "and the caster far away isn't thrown back by it (%.2f m)" % r.moved)
	var wall := StaticBody3D.new()
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	(box.shape as BoxShape3D).size = Vector3(2, 2, 0.3)
	wall.add_child(box)
	wall.position = Vector3(0, 1, 0)
	hero.get_parent().add_child(wall)
	r = await _bolt(hero, caster, cam, far)
	_check(r.result == &"" and hero.hp == hero.max_hp, "a wall between them stops it (%s)" % r.result)
	wall.free()
	r = await _bolt(hero, caster, cam, far, func() -> void: caster._set_state(Monster.State.DEAD))
	_check(r.result == &"" and hero.hp == hero.max_hp and Fx.bolts.flying.is_empty(), "a bolt goes out when its caster falls (%s)" % r.result)

	# the floor warning is each kind's own, and as wide as what the bolt can touch
	var lane := caster.telegraph.material_override as ShaderMaterial
	var swipe := cultist.telegraph.material_override as ShaderMaterial
	_check(lane != swipe and lane.get_shader_parameter("shape_mode") == 2 and swipe.get_shader_parameter("shape_mode") != 2
			and (made[&"summoner"] as Monster).telegraph.material_override == lane,
			"a caster's warning is a lane and a cultist's stays his swipe, side by side")
	var touch: float = CultBolts.RADIUS + hero.hurt_capsule()[2]
	_check(absf(float(lane.get_shader_parameter("box_width")) * 0.5 - touch) < 0.02, "the lane is as wide as what the bolt can touch (%.2f m each side)" % touch)

	# told apart by outline and by ear
	var tall := {}
	for m: Monster in [cultist, caster, made[&"summoner"]]:
		tall[m.archetype] = _model_box(m).size
	_check(tall[&"caster"].y > tall[&"melee"].y + 0.2 and tall[&"summoner"].y > tall[&"melee"].y + 0.3,
			"caster and summoner stand taller than the cultist by their heads (%.2f, %.2f, %.2f m)" % [tall[&"melee"].y, tall[&"caster"].y, tall[&"summoner"].y])
	var heard := {}
	for kind: StringName in [&"melee", &"caster", &"summoner", &"shade", &"elite", &"crab"]:
		caster.archetype = kind
		if Sfx._streams.has(String(caster.windup_sound())):
			heard[caster.windup_sound()] = true
	_check(heard.size() == 6 and Sfx._streams.has("bolt_throw"), "each of the six kinds winds up with a sound of its own (%d)" % heard.size())
	for m: Monster in made.values():
		m.remove_from_group("enemy")
		m.queue_free()
	cultist.global_position = home
	cultist.reset_physics_interpolation()
	hero.hp = hero.max_hp
	await _ticks(3)


## `caster` throws one bolt at a hero `gap` m away, the two either side of the arena's middle; `as_it_leaves` is
## called when it does, `before` ahead of the wind-up.
func _bolt(hero: Hero, caster: Monster, cam: Camera3D, gap: float, as_it_leaves := Callable(), before := Callable()) -> Dictionary:
	var results: Array[StringName] = []
	var note := func(result: StringName) -> void: results.append(result)
	caster.attack_landed.connect(note)
	await _start_swipe(hero, caster, cam, Vector3(0, 0, -4))
	caster.global_position = Vector3(0, 0, gap * 0.5)
	caster.reset_physics_interpolation()
	hero.global_position = Vector3(0, 0, -gap * 0.5)
	hero.reset_physics_interpolation()
	if before.is_valid():
		before.call()
	var out := {"result": &"", "time": 0.0, "drawn": 0, "walked": 0.0, "moved": 0.0}
	for k in 3 * Engine.physics_ticks_per_second:
		if not Fx.bolts.flying.is_empty():
			break
		await get_tree().physics_frame
	var stood := hero.global_position
	if as_it_leaves.is_valid():
		as_it_leaves.call()
	while not Fx.bolts.flying.is_empty() and out.time < 3.0:
		await get_tree().physics_frame
		out.time += 1.0 / Engine.physics_ticks_per_second
		out.drawn = maxi(out.drawn, Fx.bolts.multimesh.visible_instance_count if Fx.bolts.visible else 0)
	out.walked = CombatMath.flat(hero.global_position - stood).length()
	out.moved = CombatMath.flat(caster.global_position - Vector3(0, 0, gap * 0.5)).length()
	caster.attack_landed.disconnect(note)
	out.result = results[0] if not results.is_empty() else &""
	await _ticks(2)
	TimeManager.clear_all()
	await _seconds(0.5)
	return out


## The space a monster's model takes up in its bind pose.
func _model_box(m: Monster) -> AABB:
	for mi: MeshInstance3D in m.visual.find_children("*", "MeshInstance3D", true, false):
		if mi.skin != null or mi.get_parent() is Skeleton3D:
			return mi.mesh.get_aabb()
	return AABB()


## The F3 arena panel: toggling, live edits, session memory, reset, nothing written to disk.
func _stats_panel_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var panel := get_tree().get_first_node_in_group("arena_stats_panel")
	_check(monster != null and panel != null and get_tree().get_first_node_in_group("combat_arena") != null,
			"the combat arena has the F3 stats panel")
	if monster == null or panel == null:
		return
	var t := Game.tuning
	var file0 := FileAccess.get_file_as_string(Game.TUNING_PATH)
	var tuned0 := [t.crit_chance, t.hero_base_defense, t.guard_meter_mult, t.monster_damage, t.move_speed, t.block_arc_deg]
	_use(hero, Hero.Role.LANCER)
	await _place(hero, monster, cam)
	_check(not panel.visible, "the stats panel starts closed")
	_press_key(KEY_F3)
	await _ticks(3)
	_check(panel.visible and not Game._perf_label.visible and panel.perf_label.text.contains("FPS"),
			"F3 opens the stats panel, with the perf lines in it")

	# --- hero edits apply at once, through the panel's own controls
	panel.rows["hero:crit_rate"].slider.value = 100.0
	panel.rows["hero:attack"].slider.value = 2.0
	_check(hero.crit_rate == 1.0 and hero.attack_mult == 2.0, "dragging a slider changes the hero at once")
	monster.defense = 0.0
	hero._land_hit(monster, 0, monster.global_position)
	var boosted: float = monster.last_hit_taken.final
	panel.set_stat("hero", "crit_rate", 0.0)
	panel.set_stat("hero", "attack", 1.0)
	monster.hp = monster.max_hp
	hero._land_hit(monster, 0, monster.global_position)
	_check(is_equal_approx(boosted, monster.last_hit_taken.final * 2.0 * 1.25),
			"attack 2x and 100%% crit: 2.5 times the plain thrust (%.2f / %.2f)" % [boosted, monster.last_hit_taken.final])
	panel.set_stat("hero", "crit_rate", 100.0)
	panel.set_stat("hero", "attack", 2.0)
	monster.defense = 1.0
	var d0 := hero.defense
	panel.rows["hero:defense"].plus.pressed.emit()
	_check(hero.defense == d0 + 1.0, "the + button adds one step (DEF %.0f)" % hero.defense)
	panel.set_stat("hero", "defense", 0.0)
	panel.set_stat("hero", "shield_defense", 0.0)
	panel.set_stat("hero", "guard_mult", 2.0)
	_check(hero.guard_max == 200.0 and hero.guard_meter == 200.0, "guard meter 2x: %.0f / %.0f" % [hero.guard_meter, hero.guard_max])
	panel.set_stat("hero", "max_hp", 200.0)
	_check(hero.max_hp == 200.0 and hero.hp == 200.0 and hero.guard_max == 400.0, "max HP 200: full, meter 400")

	# --- enemy edits
	panel.set_stat("enemy", "attack", 30.0)
	panel.set_stat("enemy", "crit_rate", 0.0)
	panel.set_stat("enemy", "defense", 5.0)
	panel.set_stat("enemy", "max_hp", 500.0)
	_check(monster.max_hp == 500.0 and monster.hp < 500.0, "a hurt monster keeps its HP when max HP rises (%.0f)" % monster.hp)
	panel.set_stat("enemy", "hp", 500.0)
	panel.set_stat("enemy", "move_speed", 1.0)
	_check(monster.max_hp == 500.0 and monster.hp == 500.0 and monster.defense == 5.0 and monster.move_speed() == 1.0,
			"the enemy takes HP, Defense and speed edits")
	hero._iframes = 0.0
	monster._try_hit_hero(Vector3.ZERO)
	_check(is_equal_approx(hero.max_hp - hero.hp, 30.0), "enemy attack 30 on a 0 DEF hero takes 30 (%.1f)" % (hero.max_hp - hero.hp))
	panel.set_stat("hero", "hp", 0.0)
	_check(hero.hp == 1.0 and hero.state != Hero.State.DEAD, "the HP slider never kills")
	panel.set_stat("hero", "hp", hero.max_hp)
	panel.refresh()
	_check(panel.hero_readout.text.contains("Guard 400.0 / 400.0") and panel.hero_readout.text.contains("after DEF")
			and panel.enemy_readout.text.contains("HP 500.0 / 500.0"), "the readouts show the live numbers and last hits")

	# --- block angle and move speed
	await _place(hero, monster, cam)
	hero._iframes = 0.0
	panel.set_stat("hero", "block_arc", 40.0)
	hero._enter_block()
	var side_hit := _monster_hit(monster, hero)
	side_hit.source_pos = hero.global_position + hero.forward().rotated(Vector3.UP, deg_to_rad(30.0))
	var r := hero.receive_hit(side_hit)
	_check(r == &"hit", "block angle 40: a hit from 30 deg off gets through (%s)" % r)
	TimeManager.clear_all()
	await _place(hero, monster, cam)
	panel.set_stat("hero", "move_speed", 5.0)
	monster.global_position = Vector3(3.5, 0, -3.5)
	monster.reset_physics_interpolation()
	hero.global_position = Vector3(-2, 0, 0)
	hero.reset_physics_interpolation()
	Input.action_press(&"move_right")
	await _seconds(0.5)
	var sp := CombatMath.flat(hero.velocity).length()
	Input.action_release(&"move_right")
	_check(absf(sp - 5.0) < 0.1, "move speed 5: the hero runs at %.2f m/s" % sp)

	# --- the edits last for the session: a tuning reload or a new scene keeps them
	Game.tuning_reloaded.emit()
	await _ticks(3)
	_check(hero.defense == 0.0 and hero.crit_rate == 1.0 and monster.defense == 5.0, "an F6 reload keeps the panel's edits")
	hero.reset_arena_stats()  # what a freshly loaded scene starts with
	monster.reset_arena_stats()
	panel.apply_overrides()
	_check(hero.max_hp == 200.0 and hero.guard_max == 400.0 and hero.attack_mult == 2.0 and monster.max_hp == 500.0
			and monster.attack_damage() == 30.0, "a restarted scene gets the session's edits back")

	# --- reset, and nothing was saved
	panel.reset_defaults()
	_check(Game.arena_stats.is_empty() and hero.max_hp == t.hero_max_hp and hero.hp == hero.max_hp and hero.attack_mult == 1.0
			and hero.defense == t.hero_base_defense and hero.crit_rate == t.crit_chance and hero.guard_max == 100.0
			and hero.block_arc() == t.block_arc_deg and hero.move_speed() == t.move_speed
			and monster.max_hp == t.monster_max_hp and monster.attack_damage() == t.monster_damage
			and monster.defense == t.monster_base_defense and monster.move_speed() == t.monster_move_speed,
			"Reset Defaults puts hero and enemy back to tuning")
	_check(tuned0 == [t.crit_chance, t.hero_base_defense, t.guard_meter_mult, t.monster_damage, t.move_speed, t.block_arc_deg]
			and FileAccess.get_file_as_string(Game.TUNING_PATH) == file0, "panel edits never touch tuning or tuning.tres")
	_press_key(KEY_F3)
	await _ticks(2)
	_check(not panel.visible and not Game.is_mouse_locked(), "F3 closes it and frees the mouse")

	# --- outside the combat arena F3 is the plain perf readout
	panel.remove_from_group("arena_stats_panel")
	_press_key(KEY_F3)
	_check(Game._perf_label.visible and not panel.visible, "without the arena panel F3 shows perf only")
	_press_key(KEY_F3)
	panel.add_to_group("arena_stats_panel")


## Playtest tools: the T monster spawner and the F3 panel additions.
func _playtest_tool_tests(hero: Hero, cam: Camera3D) -> void:
	var spawner := get_tree().get_first_node_in_group("monster_spawner")
	var panel := get_tree().get_first_node_in_group("arena_stats_panel")
	_check(spawner != null and panel != null, "the arena has the T spawner and the F3 stats panel")
	if spawner == null or panel == null:
		return
	var enemies0 := get_tree().get_nodes_in_group("enemy").size()
	_check(not spawner.visible and spawner.spawned.is_empty() and enemies0 == 1,
			"the spawner starts closed and nothing is spawned: the arena is unchanged (%s %d %d)" % [spawner.visible, spawner.spawned.size(), enemies0])

	# --- F3 panel: attack speed is editable, shown, resets; the readout has the combat stats
	var sw := hero.attack_times(0)[3]
	panel.rows["hero:attack_speed"].slider.value = 2.0
	_check(is_equal_approx(hero.attack_speed_mult, 2.0) and is_equal_approx(hero.attack_times(0)[3], sw / 2.0),
			"F3 attack speed 2x halves the swing time (%.2f -> %.2f s)" % [sw, hero.attack_times(0)[3]])
	var txt: String = panel._hero_text()
	for word in ["HP", "Guard", "ATK", "DEF", "Swing", "crit", "move"]:
		_check(txt.contains(word), "F3 hero readout shows %s" % word)
	panel.reset_defaults()
	_check(hero.attack_speed_mult == 1.0 and is_equal_approx(hero.attack_times(0)[3], sw), "Reset Defaults puts attack speed back")

	# --- spawner: T opens it, pick a type and a count, spawn, cap, clear
	await _send_key(KEY_T)
	_check(spawner.visible, "T opens the spawner")
	await _send_key(KEY_2)
	_check(spawner.kind_index == 1, "2 picks the Caster")
	spawner.set_count(3)
	var stood := hero.global_position
	hero.global_position = Vector3(0, stood.y, 0)  # where a new body is before it is put in its place
	await _ticks(20)
	var there := hero.global_position
	var made: int = spawner.spawn()
	await _ticks(3)
	_check(hero.global_position.distance_to(there) < 0.001, "what spawns never shoves him (%.3f m)" % hero.global_position.distance_to(there))
	_check(made == 3 and get_tree().get_nodes_in_group("enemy").size() == enemies0 + 3, "spawns 3 of the picked type")
	var casters := 0
	for m in spawner.spawned:
		casters += 1 if m.visual.config_section == "cultist_caster" and m.throws_bolts() and m.get_meta("kind_label") == "Cultist Caster" else 0
		_check(not m.visual.is_placeholder, "spawned caster wears the real Caster model, not a capsule")
		_check(m.hp == Game.tuning.monster_max_hp * 0.8 and m.global_position.distance_to(hero.global_position) > 3.0
				and absf(m.global_position.x) <= Game.tuning.arena_half_extent, "spawned caster: 80%% HP, away from the hero, on the floor")
	_check(casters == 3, "all three spawned are casters with their own model section")
	hero.global_position = stood
	await _send_key(KEY_1)
	spawner.set_count(1)
	_check(spawner.spawn() == 1 and spawner.spawned[3].visual.config_section == "monster", "a single Hooded Cultist spawns")
	await _send_key(KEY_4)
	spawner.set_count(1)
	_check(spawner.spawn() == 1 and spawner.spawned[4].max_hp == Game.tuning.monster_max_hp * 5.0, "a Boss spawns")
	_check(not spawner.spawned[4].visual.is_placeholder, "the Boss wears the real boss model, not a capsule")
	await _send_key(KEY_3)
	spawner.set_count(8)
	var made2: int = spawner.spawn()
	_check(made2 == spawner.MAX_ENEMIES - (enemies0 + 5) and get_tree().get_nodes_in_group("enemy").size() == spawner.MAX_ENEMIES,
			"spawning stops at %d enemies in total (%d more appeared)" % [spawner.MAX_ENEMIES, made2])
	_check(spawner.spawn() == 0, "a full arena spawns nothing more")
	# a spawned monster fights: it notices the hero and takes damage like the original
	var one: Monster = spawner.spawned[0]
	hero.hp = hero.max_hp
	hero.god_mode = true
	one.passive = false
	one.global_position = hero.global_position + Vector3(1.0, 0, 0)
	await _seconds(1.2)
	_check(one.state != Monster.State.IDLE and one.is_inside_tree(), "a spawned monster wakes up and chases (%s)" % Monster.State.keys()[one.state])
	one._set_state(Monster.State.RECOVERY)  # not mid-strike, when a blow doesn't bend him
	var hp1 := one.hp
	hero._land_hit(one, 0, one.global_position)
	_check(one.hp < hp1, "a spawned monster takes damage")
	# a blow bends the body away from it, and never while the hand strikes
	await _seconds(0.06)
	var away := CombatMath.flat(one.global_position - hero.global_position).normalized()
	var osk := one.visual.skeleton
	var ohead := osk.find_bone("Head")
	var bent := osk.global_transform * osk.get_bone_global_pose(ohead).origin
	for b: int in one.visual._untwisted:
		osk.set_bone_pose_rotation(b, one.visual._untwisted[b])
	var gave := (bent - osk.global_transform * osk.get_bone_global_pose(ohead).origin).dot(away)
	_check(gave > 0.1, "a blow bends a monster away from it (head %.2f m)" % gave)
	one.hp = one.max_hp
	one._set_state(Monster.State.WINDUP)
	await _seconds(Game.tuning.monster_windup - 0.25)
	var tap := HitInfo.new()
	tap.raw_damage = 1.0
	tap.knock_dir = away
	one.take_hit(tap)
	var leaned := one.visual._lean_time > 0.0
	for i in 60:
		if one.state != Monster.State.WINDUP:
			break
		await get_tree().physics_frame
	_check(leaned and one.state == Monster.State.ATTACK and one.visual._lean_time <= 0.0,
			"hit late in his wind-up he bends, and is straight again when the strike starts")
	hero.god_mode = false
	await _send_key(KEY_X)
	await _ticks(3)
	_check(spawner.spawned.is_empty() and get_tree().get_nodes_in_group("enemy").size() == enemies0,
			"X clears every spawned monster and leaves the arena's own")
	_check(get_tree().get_first_node_in_group("enemy") != null, "the arena's own monster is still there")
	# --- the mix: a count of each type, spawned together, still capped
	spawner.set_count(12)
	_check(spawner.count == 12, "the count goes up to %d at once (%d)" % [spawner.MAX_ENEMIES, spawner.count])
	for i in spawner.KINDS.size():
		spawner.set_mix(i, 2)
	var made3: int = spawner.spawn_mix()
	# each type moves on its own body: clips baked for the cultist's size sink a bigger one into the floor
	for m: Monster in spawner.spawned:
		m._set_state(Monster.State.NOTICE)
	await _ticks(45)
	for k in range(0, spawner.spawned.size(), 2):
		var sm: Monster = spawner.spawned[k]
		var sk := sm.visual.skeleton
		var toe := INF
		for bone in ["LeftToeBase", "RightToeBase"]:
			toe = minf(toe, (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone))).origin.y)
		var at := sm.visual.clip(&"attack")
		var len := sm.visual.anim_player.get_animation(at.clip).length
		_check(toe > -0.05 and at.impact < len * 0.6, "%s in a fight: feet on the floor (toe %.2f m), its swing lands at %.2f s of a %.2f s clip" % [
				sm.get_meta("kind_label"), toe, at.impact, len])
	await _shadow_tests(spawner.spawned[0])
	var kinds_seen := {}
	for m in spawner.spawned:
		kinds_seen[m.visual.config_section] = kinds_seen.get(m.visual.config_section, 0) + 1
	_check(made3 == 8 and kinds_seen.size() == 4 and kinds_seen.values().all(func(n: int) -> bool: return n == 2),
			"the mix spawns 2 of each of the 4 types at once (%s)" % str(kinds_seen))
	for i in spawner.KINDS.size():
		spawner.set_mix(i, 3)
	var made4: int = spawner.spawn_mix()
	_check(made4 == spawner.MAX_ENEMIES - enemies0 - 8 and get_tree().get_nodes_in_group("enemy").size() == spawner.MAX_ENEMIES,
			"a mix past the cap stops at %d enemies (%d more)" % [spawner.MAX_ENEMIES, made4])
	await _send_key(KEY_X)
	await _ticks(3)
	for i in spawner.KINDS.size():
		spawner.set_mix(i, 0)
	await _send_key(KEY_T)
	_check(not spawner.visible and not Game.is_mouse_locked(), "T closes it and frees the mouse")


## One draw call for everyone's shadow: each actor in sight has one in it, and it goes with him.
func _shadow_tests(one: Monster) -> void:
	var due := func() -> int:
		return get_tree().root.find_children("*", "GroundShadow", true, false).filter(
				func(s: GroundShadow) -> bool: return s.is_visible_in_tree() and s.opacity > 0.0).size()
	await _frames(2)
	var all := GroundShadow.drawn()
	_check(all == due.call() and all >= 10, "every actor in sight has a ground shadow, drawn together (%d of %d)" % [all, due.call()])
	one.visible = false
	await _frames(2)
	_check(GroundShadow.drawn() == all - 1, "who is hidden has none (%d)" % GroundShadow.drawn())
	one.visible = true
	one.blob.opacity = 0.0
	await _frames(2)
	_check(GroundShadow.drawn() == all - 1, "who has faded away has none (%d)" % GroundShadow.drawn())
	one.blob.opacity = 1.0
	var more: Array[GroundShadow] = []
	for i in 30:
		more.append(GroundShadow.new())
		add_child(more[-1])
	await _frames(2)
	_check(GroundShadow.drawn() == all + 30, "there is room for a crowd (%d)" % GroundShadow.drawn())
	for s in more:
		s.free()
	await _frames(2)
	_check(GroundShadow.drawn() == all, "and they leave with their actors (%d)" % GroundShadow.drawn())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Walking with the keys: top speed, the legs' rate, and planted feet that stay put.
func _walk_tests(hero: Hero, cam: Camera3D) -> void:
	_use(hero, Hero.Role.LANCER)
	Game.mouse_facing = false
	await _move_tests(hero, cam)
	await _gait_tests(hero)
	Game.mouse_facing = true


## Locomotion: jog speed, the blend tree really animates, the chosen idle, the Lab.
func _move_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var t := Game.tuning
	await _place(hero, monster, cam)
	monster.global_position = Vector3(3.5, 0, 3.5)
	monster.reset_physics_interpolation()
	hero.global_position = Vector3(-2, 0, 0)
	hero.reset_physics_interpolation()
	var vis := hero.visual
	var lf := vis.skeleton.find_bone("LeftFoot")
	var foot_path := {}
	for p: AudioStreamPlayer in Sfx._players:
		p.stop()
		p.stream = null
	var step_sound: AudioStream = Sfx._streams.get("footstep")
	var first_voice := Sfx._next
	Input.action_press(&"move_right")
	await _seconds(0.5)
	var top := 0.0
	for k in int(0.5 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		top = maxf(top, CombatMath.flat(hero.velocity).length())
		foot_path[snappedf(vis.skeleton.get_bone_global_pose(lf).origin.z, 0.5)] = true
	Input.action_release(&"move_right")
	var steps := 0
	for k in posmod(Sfx._next - first_voice, Sfx.POOL):
		if Sfx._players[(first_voice + k) % Sfx.POOL].stream == step_sound:
			steps += 1
	# one second of walking, two footfalls per stride cycle
	var due := 2.0 * vis.loco_speed() / vis.gait_cycle
	_check(steps >= 1 and absf(steps - due) <= 1.5, "walking sounds its footsteps (%d in 1 s, %.1f footfalls a second)" % [steps, due])
	_check(absf(top - t.move_speed) < 0.1, "top speed = move_speed %.2f m/s (got %.2f)" % [t.move_speed, top])
	var step_rate := hero.loco_rate(top)
	_check(is_equal_approx(t.move_speed, 2.1) and step_rate > 0.7 and step_rate < 1.6,
			"playtest jog: %.2f m/s (3.0 before), legs step at %.2f x the clips' pace (2.62 x before)" % [t.move_speed, step_rate])
	_check(foot_path.size() > 6, "legs animate while moving (blend tree running, %d foot positions)" % foot_path.size())
	_check(String(vis.tree.get("parameters/mode/current_state")) == "loco", "locomotion goes through the walk/run blend")
	var idle_node := (vis._loco.get_blend_point_node(0) as AnimationNodeBlendTree).get_node(&"calm") as AnimationNodeAnimation
	_check(String(idle_node.animation) == "idle_calm", "the calm idle is 'idle_calm'")
	# turning back on himself he keeps his stride; an attack never starts with the momentum lean
	await _seconds(0.4)
	Input.action_press(&"move_right")
	await _seconds(0.5)
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	var least := INF
	for k in int(0.3 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		least = minf(least, vis._loco_pos)
	Input.action_release(&"move_left")
	_check(least > 0.6, "turning back, the hero keeps his stride (blend stays above %.2f)" % least)
	for k in 6:
		await get_tree().physics_frame
	var tipped := vis._lean_time > 0.0
	hero._start_attack(0)
	for k in 3:
		await get_tree().physics_frame
	_check(tipped and hero.state == Hero.State.ATTACK and vis._lean_time <= 0.0, "stopping, his chest tips onward; an attack drops that lean at once")
	await _seconds(1.2)
	await _seconds(0.5)


func _gait_tests(hero: Hero) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	_check(hero.visual.has_anims() and monster != null, "the hero has animations and there is a monster")
	if not hero.visual.has_anims() or monster == null:
		return
	TimeManager.clear_all()
	hero.global_position = Vector3(-3.5, 0, 2.5)
	hero.reset_physics_interpolation()
	monster.passive = true
	monster.global_position = Vector3(3.5, 0, -3.5)
	monster.reset_physics_interpolation()
	await _seconds(0.3)
	Input.action_press(&"move_right")
	await _seconds(0.5)
	var hs := await _stance_speed(hero, 1.2)
	Input.action_release(&"move_right")
	_check(hs < 0.8, "hero jog: planted foot moves %.2f m/s (no skating; 1.37 before the gait fix)" % hs)
	monster.passive = false
	monster._attack_cd = 99.0
	hero.global_position = Vector3(3.5, 0, 3.5)
	hero.reset_physics_interpolation()
	monster.global_position = Vector3(-3.5, 0, -3.5)
	monster.reset_physics_interpolation()
	await _seconds(1.2)
	var from := monster.global_position
	var ms := await _stance_speed(monster, 1.2)
	_check(monster.global_position.distance_to(from) > 0.5, "the chasing monster really walks (%.2f m)" % monster.global_position.distance_to(from))
	monster.passive = true
	monster._attack_cd = 0.0
	_check(ms < 0.5, "monster chase: planted foot moves %.2f m/s (no skating)" % ms)
	# Item 7: standing IDLE (with look-around / breathing active) -> CHASE blends without a hand bone pop
	if monster.visual.has_anims():
		monster.passive = true
		monster._set_state(Monster.State.IDLE)
		monster._standing = false
		monster.global_position = Vector3(-2.5, 0, -2.5)
		monster.reset_physics_interpolation()
		hero.global_position = Vector3(2.5, 0, 2.5)
		hero.reset_physics_interpolation()
		await _seconds(0.4)
		var worst_jump := 0.0
		var last_hand := monster.visual.bone_world("RightHand") - monster.global_position
		monster.passive = false
		monster._attack_cd = 99.0
		monster._set_state(Monster.State.CHASE)
		for k in 15:
			await get_tree().physics_frame
			var cur_hand := monster.visual.bone_world("RightHand") - monster.global_position
			worst_jump = maxf(worst_jump, cur_hand.distance_to(last_hand))
			last_hand = cur_hand
		monster.passive = true
		monster._attack_cd = 0.0
		monster._set_state(Monster.State.IDLE)
		_check(worst_jump < 0.05, "Monster IDLE -> CHASE: blends smoothly without hand pop (max %.3f m/tick)" % worst_jump)

	# --- Idle optimization guard: sleeping idle holds pose, reacts on time when hero enters notice range,
	#     wakes AnimationTree smoothly into walk, and moves toward the hero.
	if monster.visual.has_anims():
		var t := Game.tuning
		var tps := float(Engine.physics_ticks_per_second)
		hero.global_position = Vector3(4.0, 0.0, 4.0)
		hero.reset_physics_interpolation()
		monster.global_position = Vector3(-4.0, 0.0, -4.0)  # ~11.3 m > 7.0 m notice range
		monster.reset_physics_interpolation()
		monster.passive = false
		monster._attack_cd = 99.0
		monster._move_vel = Vector3.ZERO
		monster._knock = Vector3.ZERO
		monster._set_state(Monster.State.IDLE)
		monster._standing = true
		monster._looking = false
		monster._look_t = 5.0
		monster.visual.rewind_loco(0.05)
		await _seconds(0.3)
		var rh_idx := monster.visual.skeleton.find_bone("RightHand")
		var pos0 := monster.global_position
		var skel_pose0 := monster.visual.skeleton.get_bone_global_pose(rh_idx).origin
		var pos_drift := 0.0
		var skel_drift := 0.0
		for k in 10:
			await get_tree().physics_frame
			pos_drift = maxf(pos_drift, monster.global_position.distance_to(pos0))
			skel_drift = maxf(skel_drift, monster.visual.skeleton.get_bone_global_pose(rh_idx).origin.distance_to(skel_pose0))
		_check(not monster.visual.tree.active and pos_drift < 0.0001 and skel_drift < 0.0001
				and monster._breath > 0.5 and monster.state == Monster.State.IDLE,
				"Monster sleeping IDLE: tree sleeps, holds pos & skeleton pose without drift (tree_active=%s pos_drift=%.5f m skel_drift=%.5f m breath=%.2f state=%s)" % [
					str(monster.visual.tree.active), pos_drift, skel_drift, monster._breath, Monster.State.keys()[monster.state]])
		# Move hero inside notice range (5.0 m < 7.0 m) and time IDLE -> NOTICE -> CHASE reaction
		hero.global_position = Vector3(-4.0, 0.0, 1.0)
		hero.reset_physics_interpolation()
		var notice_tick := -1
		var chase_tick := -1
		for k in int(1.2 * tps):
			await get_tree().physics_frame
			if notice_tick < 0 and monster.state == Monster.State.NOTICE:
				notice_tick = k + 1
			if chase_tick < 0 and monster.state == Monster.State.CHASE:
				chase_tick = k + 1
				break
		var react_s := float(chase_tick - notice_tick) / tps if notice_tick > 0 and chase_tick > 0 else -1.0
		_check(notice_tick > 0 and notice_tick <= 2 and absf(react_s - t.monster_notice_time) <= 0.05,
				"Monster IDLE reaction time: noticed in %d ticks (<=2), NOTICE->CHASE in %.3f s (want %.2f +/- 0.05)" % [
					notice_tick, react_s, t.monster_notice_time])
		# Check wake-up idle-to-walk blend smoothness, walk animation playback, and forward movement
		var start_chase_pos := monster.global_position
		var prev_rh := monster.visual.bone_world("RightHand") - monster.global_position
		var lf0 := monster.visual.bone_world("LeftFoot") - monster.global_position
		var wake_jump := 0.0
		var foot_move := 0.0
		for k in int(0.35 * tps):
			await get_tree().physics_frame
			var cur_rh := monster.visual.bone_world("RightHand") - monster.global_position
			wake_jump = maxf(wake_jump, cur_rh.distance_to(prev_rh))
			prev_rh = cur_rh
			var cur_lf := monster.visual.bone_world("LeftFoot") - monster.global_position
			foot_move = maxf(foot_move, cur_lf.distance_to(lf0))
		var chased_dist := monster.global_position.distance_to(start_chase_pos)
		_check(monster.visual.tree.active and wake_jump < 0.05 and foot_move > 0.03 and chased_dist > 0.25,
				"Monster sleeping IDLE -> CHASE blend: tree_active=%s max_hand_jump=%.3f m (<0.05) foot_motion=%.3f m (>0.03) moved=%.3f m (>0.25)" % [
					str(monster.visual.tree.active), wake_jump, foot_move, chased_dist])
		monster.passive = true
		monster._attack_cd = 0.0
		monster._set_state(Monster.State.IDLE)


func _stance_speed(a: Node3D, secs: float) -> float:
	var v: CharacterVisual = a.visual
	var samples := []
	var prev := [v.bone_world("LeftFoot"), v.bone_world("RightFoot")]
	for n in int(secs * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		for k in 2:
			var p := v.bone_world("LeftFoot" if k == 0 else "RightFoot")
			samples.append([p.y - a.global_position.y, Vector2(p.x - prev[k].x, p.z - prev[k].z).length() * Engine.physics_ticks_per_second])
			prev[k] = p
	var miny := 9.0
	for sm in samples:
		miny = minf(miny, sm[0])
	var tot := 0.0
	var cnt := 0
	for sm in samples:
		if sm[0] < miny + 0.012:
			tot += sm[1]
			cnt += 1
	return tot / maxf(cnt, 1)


## The Guardian's baked pike moves keep the pike off the floor, head, shield and body capsule.
func _pike_tests(hero: Hero) -> void:
	_use(hero, Hero.Role.LANCER)
	var vis := hero.visual
	var ap := vis.anim_player
	var tree_was := vis.tree.active
	var ap_was := ap.active
	vis.tree.active = false
	ap.active = true
	_lancer_pike_pose_checks(hero, vis, vis.global_transform.affine_inverse())
	ap.stop()
	ap.speed_scale = 1.0
	ap.active = ap_was
	vis.tree.active = tree_was


## The Guardian's moves are baked with the pike in the hand (config/hero_moves/guardian.cfg).
## Steps every Guardian pike move at 60 Hz: both ends stay off the floor, the butt stays out
## of the head, the pike clears the shield, and the pike blade never enters the hero's body capsule.
func _lancer_pike_pose_checks(hero: Hero, vis: CharacterVisual, inv: Transform3D) -> void:
	var ap := vis.anim_player
	_check(vis.set_weapon(&"prop_pike") and vis.weapon_section == &"prop_pike", "the hero carries a pike prop for the Lancer")
	vis.set_weapon_drawn(true)
	var worst := 0.0
	var ready_tip := Vector3.ZERO
	var jab1_tip := Vector3.ZERO
	const PIKE_CLIPS := [
		"knight_ready", "knight_run", "knight_step", "knight_impact", "knight_rush",
		"knight_aegis", "knight_jab1", "knight_jab2", "knight_jab3", "shield_block",
	]
	for clip_name in PIKE_CLIPS:
		if not ap.has_animation(clip_name):
			_check(false, "Lancer clip %s is baked" % clip_name)
			continue
		var length := ap.get_animation(clip_name).length
		var frames := int(ceil(length * 60.0))
		var low := INF
		var lowb := INF
		var head := INF
		var gap := INF
		var body_min := INF
		var body_frame := 0
		var body_t := 0.0
		for frame in frames + 1:
			var ct := minf(float(frame) / 60.0, length)
			var p := _sword_pose(vis, inv, clip_name, ct)
			low = minf(low, (p.tip as Vector3).y)
			lowb = minf(lowb, (p.butt as Vector3).y)
			head = minf(head, p.head)
			gap = minf(gap, p.gap)
			var bw := vis.blade_world()
			var cap := hero.hurt_capsule()
			if bw.size() == 2 and cap.size() == 3:
				var body_gap := Hitbox.seg_seg_dist(bw[0], bw[1], cap[0], cap[1]) - float(cap[2])
				if body_gap < body_min:
					body_min = body_gap
					body_frame = frame
					body_t = ct
			if clip_name == "knight_ready":  # a lancer's guard: the pike ahead (actor space +Z)
				worst = maxf(worst, rad_to_deg((p.blade as Vector3).angle_to(Vector3(0, 0, 1))))
				if frame == 0:
					ready_tip = p.tip
			elif clip_name == "knight_jab1" and frame == 12:
				jab1_tip = p.tip
		_check(low >= 0.05 and lowb >= 0.05, "%s with the pike: both ends stay off the floor (tip %.2f m, butt %.2f m)" % [clip_name, low, lowb])
		_check(head > 0.0, "%s with the pike: the butt stays out of the head (%.3f m)" % [clip_name, head])
		_check(gap >= 0.02, "%s with the pike: the pike stays clear of the shield (closest %.3f m)" % [clip_name, gap])
		_check(body_min >= 0.0, "%s with the pike: blade stays outside hero body capsule (closest %+.3f m at frame %d, t=%.3f s)" % [clip_name, body_min, body_frame, body_t])
	_check(not ready_tip.is_equal_approx(jab1_tip), "pike pose check advances the skeleton (knight_ready vs knight_jab1 tip moved %.3f m)" % ready_tip.distance_to(jab1_tip))
	_check(worst <= 20.0, "Lancer guard: the pike points ahead the whole loop (at most %.0f deg off)" % worst)


const ARM_BONES := ["RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"]


## Hero-space (x right, y up, z forward) pose of `clip_name` at clip time `ct`, played
## straight on the AnimationPlayer: grip, blade direction, tip, and the gap between the
## sword (grip to tip) and the shield disc.
func _sword_pose(vis: CharacterVisual, inv: Transform3D, clip_name: String, ct: float) -> Dictionary:
	var ap := vis.anim_player
	if ap.current_animation != clip_name:
		ap.play(clip_name, 0.0)
		ap.speed_scale = 0.0
	ap.seek(ct, true)
	var a := func(w: Vector3) -> Vector3:
		var l := inv * w
		return Vector3(l.x, l.y, -l.z)
	var bw := vis.blade_world()
	var grip := vis.bone_world("RightHand")
	var sd := vis.shield_disc()
	var gap := 9.0
	var shield := Vector3.ZERO
	if not sd.is_empty():
		gap = float(Hitbox.seg_disc(grip, bw[1], sd[0], sd[1], sd[2])[0])
		shield = a.call(sd[0])
	var arms := {}
	for n in ARM_BONES:
		arms[n] = vis.skeleton.get_bone_pose_rotation(vis.skeleton.find_bone(n))
	# the weapon's grip-to-butt part against the head (a ball between Head and head_end)
	var ha := vis.bone_world("Head")
	var hb := vis.bone_world("head_end")
	var butt := vis.butt_world()
	var head := Hitbox.seg_seg_dist(grip, butt, ha.lerp(hb, 0.5), ha.lerp(hb, 0.5)) - ha.distance_to(hb) * 0.5
	return {"hand": a.call(grip), "blade": (a.call(bw[1]) - a.call(bw[0])).normalized(), "tip": a.call(bw[1]), "gap": gap,
			"shield": shield, "arms": arms, "butt": a.call(butt), "head": head}


## A killed monster can't be hit, comes back whole, immune for a moment, away from the hero and standing.
func _death_tests(hero: Hero) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	_use(hero, Hero.Role.LANCER)
	await _place(hero, monster)
	var kill := HitInfo.new()
	kill.attacker = hero
	kill.source_pos = hero.global_position
	kill.raw_damage = 9999.0
	kill.knock_dir = Vector3.FORWARD
	monster.take_hit(kill)
	_check(monster.state == Monster.State.DEAD and not monster.can_be_hit(), "monster dies and cannot be hit while dead")
	for k in 10 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if monster.state != Monster.State.DEAD:
			break
	_check(monster.state != Monster.State.DEAD and monster.hp == monster.max_hp, "monster respawns with full HP")
	_check(not monster.can_be_hit(), "monster has spawn immunity right after respawn")
	_check(monster.global_position.distance_to(hero.global_position) > 3.0, "monster respawns away from the hero (%.1f m)" % monster.global_position.distance_to(hero.global_position))
	# QA regression: it appears standing, not blending up from the death pose (feet dipped
	# through the floor and the body popped upright)
	if monster.visual.has_anims():
		var low := 9.0
		for k in 30:
			await get_tree().physics_frame
			low = minf(low, minf(monster.visual.bone_world("LeftFoot").y, monster.visual.bone_world("RightFoot").y) - monster.global_position.y)
		_check(low > 0.05, "respawned monster stands at once (lowest ankle %.3f m above the floor)" % low)


## Rolls don't shove monsters, a press mid-roll waits, and a guard stays planted.
func _body_tests(hero: Hero) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var t := Game.tuning
	var tick := 1.0 / Engine.physics_ticks_per_second
	_use(hero, Hero.Role.FISTS)
	# --- rolling through a standing monster never pushes it
	await _place(hero, monster)
	monster.passive = true
	hero.global_position = Vector3(0, 0, 0.7)
	monster.global_position = Vector3(0, 0, 0)
	hero.reset_physics_interpolation()
	monster.reset_physics_interpolation()
	await _ticks(2)
	var m0 := monster.global_position
	await _tap(&"dash")
	await _seconds(t.dash_duration + t.dash_recovery + 0.4)
	var push := CombatMath.flat(monster.global_position - m0).length()
	_check(push < 0.01, "a roll through a standing monster doesn't push it (moved %.3f m; 1.52 before)" % push)
	_check(hero.global_position.z < -0.5, "the hero comes out on the far side (z %.2f)" % hero.global_position.z)
	await _seconds(0.45)
	# --- ... nor a chasing one (no step faster than its own walk)
	await _place(hero, monster)
	hero.global_position = Vector3(0, 0, 1.2)
	monster.global_position = Vector3(0, 0, -0.9)  # walks toward the hero as it rolls in
	hero.reset_physics_interpolation()
	monster.reset_physics_interpolation()
	monster.passive = false
	monster._attack_cd = 99.0
	monster._set_state(Monster.State.CHASE)
	await _ticks(1)
	var mprev := monster.global_position
	var mstep := 0.0
	var mpath := 0.0
	var crossed := false
	await _tap(&"dash")
	for n in int((t.dash_duration + t.dash_recovery + 0.3) / tick):
		await get_tree().physics_frame
		var st := CombatMath.flat(monster.global_position - mprev).length()
		mstep = maxf(mstep, st)
		mpath += st
		mprev = monster.global_position
		crossed = crossed or CombatMath.flat(hero.global_position - monster.global_position).length() < Hero.RADIUS + Monster.RADIUS
	monster.passive = true
	var walk_step := t.monster_move_speed * tick
	_check(crossed and mpath > 0.1 and mstep < walk_step + 0.008, "a roll through a chasing monster doesn't shove it (it walked %.2f m, fastest step %.3f m, its walk %.3f, bodies crossed %s)" % [mpath, mstep, walk_step, crossed])
	await _seconds(0.45)
	# --- a roll that ends inside the monster eases the hero out (no snap), monster stays
	await _place(hero, monster)
	monster.passive = true
	hero.global_position = Vector3(0, 0, 1.5)
	monster.global_position = Vector3(0, 0, 0)
	hero.reset_physics_interpolation()
	monster.reset_physics_interpolation()
	await _ticks(2)
	m0 = monster.global_position
	await _tap(&"dash")
	while hero.state == Hero.State.DASH:
		await get_tree().physics_frame
	var inside := CombatMath.flat(hero.global_position - monster.global_position).length() < Hero.RADIUS + Monster.RADIUS - 0.05
	var hprev := hero.global_position
	var hstep := 0.0
	var apart := -1.0
	for n in int(0.8 / tick):
		await get_tree().physics_frame
		hstep = maxf(hstep, CombatMath.flat(hero.global_position - hprev).length())
		hprev = hero.global_position
		if apart < 0.0 and CombatMath.flat(hero.global_position - monster.global_position).length() >= Hero.RADIUS + Monster.RADIUS - 0.01:
			apart = n * tick
	_check(inside, "test setup: this roll ends inside the monster")
	_check(hstep < 0.03 and apart >= 0.0 and apart < 0.5, "a roll ending inside the monster eases out (fastest step %.3f m, apart after %.2f s)" % [hstep, apart])
	_check(CombatMath.flat(monster.global_position - m0).length() < 0.01, "... and the monster isn't moved")
	await _seconds(0.45)
	# --- an attack pressed mid-roll waits: full roll, then the swing
	await _place(hero, monster)
	monster.global_position = Vector3(3, 0, 3)
	monster.reset_physics_interpolation()
	await _ticks(2)
	var d0 := hero.global_position
	await _tap(&"dash")
	while hero.state_time < t.dash_duration + t.dash_recovery - 0.2:
		await get_tree().physics_frame
	await _tap(&"attack")
	var roll_len := -1.0
	var gap_ticks := -1
	var after_roll := 0
	for n in int(0.8 / tick):
		if hero.state != Hero.State.DASH:
			if roll_len < 0.0:
				roll_len = CombatMath.flat(hero.global_position - d0).length()
			if hero.state == Hero.State.ATTACK:
				gap_ticks = after_roll
				break
			after_roll += 1
		await get_tree().physics_frame
	_check(roll_len >= t.dash_distance - 0.1 and gap_ticks >= 0 and gap_ticks <= 2, "attack pressed mid-roll: the roll finishes (%.2f m), then the swing (%d ticks after)" % [roll_len, gap_ticks])
	await _seconds(1.2)
	_use(hero, Hero.Role.LANCER)
	# --- block means standing still, and a blocked hit doesn't slide the hero
	await _place(hero, monster)
	Input.action_press(&"block")
	await _seconds(0.2)
	var b0 := hero.global_position
	Input.action_press(&"move_right")
	await _seconds(0.6)
	Input.action_release(&"move_right")
	var walked := CombatMath.flat(hero.global_position - b0).length()
	var b1 := hero.global_position
	hero.receive_hit(_monster_hit(monster, hero, true))
	await _seconds(0.4)
	var pushed := CombatMath.flat(hero.global_position - b1).length()
	Input.action_release(&"block")
	_check(walked < 0.02, "blocking, a move key doesn't move the hero (%.3f m)" % walked)
	_check(pushed < 0.02, "a blocked hit doesn't slide the hero (%.3f m)" % pushed)
	await _seconds(0.5)


## Attacks from real presses: the three-hit chain (also with a move key held), two taps giving two
## swings, the fists' pause after the uppercut, and a roll cancelling a swing's recovery.
func _attack_tests(hero: Hero) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var t := Game.tuning
	var tps := float(Engine.physics_ticks_per_second)
	for role: int in [Hero.Role.FISTS, Hero.Role.LANCER]:
		var who: String = Hero.Role.find_key(role)
		_use(hero, role)
		for moving in [false, true]:
			await _place(hero, monster)
			var hp0 := monster.hp
			var seen := {}
			var tapped := {}
			await _tap(&"attack")
			if moving:
				Input.action_press(&"move_right")
			var left_at := -1.0 # hit 3's time when the hero left it
			for k in int(4.0 * tps):
				await get_tree().physics_frame
				if hero.state == Hero.State.ATTACK:
					var i := hero.combo_index
					seen[i] = true
					if i == 2:
						left_at = hero.state_time
					# standing: pressed before the chain window, so it must be kept until it opens.
					# Walking: pressed late, so the window has to be still open with the key held
					var at := hero.attack_times(i)
					# (the left jab lets a walker go the moment it can chain: no late window there)
					var from := at[1] + (0.04 if moving and at[2] > at[1] + 0.07 else -0.15)
					if i < 2 and not tapped.has(i) and hero.state_time >= maxf(from, 0.0):
						tapped[i] = true
						await _tap(&"attack")
				elif seen.size() == 3:
					break
			if moving:
				var third := hero.attack_times(2) # [hit, chain, move cancel, end]
				_check(hero.state == Hero.State.MOVE and third[2] < third[3] - 0.02 and absf(left_at - third[2]) < 0.03,
						"%s: with a move key held hit 3 lets go early (left at %.2f s, move cancel %.2f, end %.2f)" % [who, left_at, third[2], third[3]])
			Input.action_release(&"move_right")
			_check(seen.size() == 3 and monster.hp < hp0, "%s: clicks chain all three hits%s (saw %s)" % [who, " with a move key held" if moving else "", seen.keys()])
			await _seconds(1.0)
		for tap_at: float in [0.04, 0.12, 0.29]:
			await _place(hero, monster)
			monster.global_position = Vector3(3.5, 0, 3.5) # out of reach: only the swings are counted
			monster.reset_physics_interpolation()
			var starts := 0
			var last_time := 99.0
			var second := false
			await _tap(&"attack")
			for k in int(1.6 * tps):
				await get_tree().physics_frame
				if hero.state == Hero.State.ATTACK:
					if hero.state_time < last_time:
						starts += 1
					last_time = hero.state_time
					if not second and hero.state_time >= tap_at:
						second = true
						await _tap(&"attack")
				else:
					last_time = 99.0
					if second and k > int(0.4 * tps):
						break
			_check(starts == 2, "%s: a second tap %.2f s into the first swing gives exactly two swings (saw %d)" % [who, tap_at, starts])
			await _seconds(1.0)

	# --- the fists' short pause between the uppercut and a new combo
	_use(hero, Hero.Role.FISTS)
	await _place(hero, monster)
	monster.global_position = Vector3(3.5, 0, 3.5)
	monster.reset_physics_interpolation()
	var tapped := {}
	await _tap(&"attack")
	for k in int(3.0 * tps):
		await get_tree().physics_frame
		var i := hero.combo_index
		if hero.state == Hero.State.ATTACK and i < 2 and not tapped.has(i) and hero.state_time >= hero.attack_times(i)[1]:
			tapped[i] = true
			await _tap(&"attack")
		if hero.state == Hero.State.ATTACK and i == 2:
			break
	_check(hero.combo_index == 2 and hero.visual.current_clip() == &"punch_rise", "the jabs link into the rising right")
	var ended := -1.0
	var restarted := -1.0
	for k in int(3.0 * tps):
		await get_tree().physics_frame
		if ended < 0.0 and hero.state != Hero.State.ATTACK:
			ended = k / tps
			await _tap(&"attack") # pressed right as the combo ends: it waits out the pause
		if ended >= 0.0 and hero.state == Hero.State.ATTACK:
			restarted = k / tps
			break
	var gap := restarted - ended
	var pause := float(hero.flow.fist_pause)
	_check(ended >= 0.0 and restarted > 0.0 and gap >= pause - 0.05 and gap <= pause + 0.1,
			"after the uppercut a new combo waits the %.2f s pause (waited %.2f s)" % [pause, gap])
	await _seconds(1.0)

	# --- a roll cancels the end of a swing
	await _place(hero, monster)
	monster.global_position = Vector3(3, 0, 3)
	monster.reset_physics_interpolation()
	await _tap(&"attack")
	await _seconds(hero.attack_times(0)[1] + 0.02)
	await _tap(&"dash")
	await _ticks(2)
	_check(hero.state == Hero.State.DASH, "a roll cancels the end of an attack (%s)" % Hero.State.keys()[hero.state])
	await _seconds(t.dash_duration + 0.75)
	# Req 3 pop/snap coverage: swing aimed behind turns smoothly without snapping in one tick
	_use(hero, Hero.Role.LANCER)
	await _place(hero, monster)
	monster.global_position = Vector3(3, 0, 3)
	monster.reset_physics_interpolation()
	hero.facing_yaw = 0.0
	hero.aim_override_on = true
	hero.aim_override = hero.global_position + Vector3(0, 0, 3)  # behind hero
	await _ticks(1)
	hero.facing_yaw = 0.0
	hero._start_attack(0)
	var max_yaw_step := 0.0
	var prev_yaw := hero.facing_yaw
	for k in int(0.12 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		max_yaw_step = maxf(max_yaw_step, absf(angle_difference(prev_yaw, hero.facing_yaw)))
		prev_yaw = hero.facing_yaw
	var want_yaw := Hero.yaw_of(Vector3(0, 0, 1)) - hero._aim_off
	var yaw_off := absf(angle_difference(hero.facing_yaw, want_yaw))
	_check(rad_to_deg(max_yaw_step) < 25.0 and yaw_off < deg_to_rad(5.0),
			"Guardian Thrust: swing aimed behind turns smoothly without snap (max %.1f deg/tick, off %.1f deg)" % [rad_to_deg(max_yaw_step), rad_to_deg(yaw_off)])
	# Req 3 pop coverage: mid-swing Thrust -> Guard crossfade has no hips bone pop
	await _place(hero, monster)
	monster.global_position = Vector3(3, 0, 3)
	monster.reset_physics_interpolation()
	hero._start_attack(0)
	await _seconds(hero.attack_times(0)[1] + 0.01)
	var worst_hips := 0.0
	var last_hips := hero.visual.bone_world("Hips") - hero.global_position
	Input.action_press(&"block")
	for k in 10:
		await get_tree().physics_frame
		var cur_hips := hero.visual.bone_world("Hips") - hero.global_position
		worst_hips = maxf(worst_hips, cur_hips.distance_to(last_hips))
		last_hips = cur_hips
	Input.action_release(&"block")
	_check(worst_hips < 0.05, "Guardian Thrust -> Guard: crossfade has no hips pop (max %.3f m/tick)" % worst_hips)


## A blow's push and zoom look the same in both cameras, the settings page's slider scales them, and a hit's
## light on the edge is gone within 60 ms of real time, freeze or not.
func _feel_tests(hero: Hero) -> void:
	var rig := get_tree().get_first_node_in_group("camera_rig")
	var cam: Camera3D = rig.camera
	var was: int = rig.mode
	rig.set_process(false)
	for mode: int in [0, 1]:
		rig.set_mode(mode, false)
		var at := hero.global_position + Vector3(0.6, 0.5, -0.9)
		var lines := 1080.0 / get_viewport().get_visible_rect().size.y
		for how: int in [Impact.LIGHT, Impact.HEAVY, Impact.EXPLOSIVE]:
			rig.trauma = 0.0
			rig._push_time = 0.0
			rig._punch = 0.0
			rig._process(0.0)
			var still := cam.unproject_position(at)
			var seen := cam.unproject_position(at + cam.global_basis.x * 0.4).x - still.x
			Fx.push(Vector3.RIGHT, how, at)
			rig._update_shake(0.0)
			var moved := (cam.unproject_position(at) - still) * lines
			_check(absf(moved.length() - Impact.PUSH[how]) < 0.4, "%s camera: strength %d pushes the picture %.1f px (%.2f)" % [["isometric", "shoulder"][mode], how, Impact.PUSH[how], moved.length()])
			rig._push_t = rig._push_time
			rig._update_shake(0.0)
			Fx.zoom_punch(Impact.ZOOM[how])
			rig._process(0.0)
			var grown := (cam.unproject_position(at + cam.global_basis.x * 0.4).x - cam.unproject_position(at).x) / seen
			_check(absf(grown - 1.0 / (1.0 - Impact.ZOOM[how])) < 0.004, "%s camera: strength %d enlarges it %.1f%% (%.3f)" % [["isometric", "shoulder"][mode], how, Impact.ZOOM[how] * 100.0, grown])
		Fx.push(Vector3.DOWN, Impact.EXPLOSIVE, at)
		Fx.push(Vector3.DOWN, Impact.LIGHT, at)
		_check(is_equal_approx(rig._push.length(), Impact.PUSH[Impact.EXPLOSIVE]), "a light blow doesn't cut an explosive push short")
		rig._push_t = rig._push_time

	Game.set_paused(true)
	Game._settings_button.pressed.emit()
	_check(Game.settings_page.is_visible_in_tree() and not Game._quit_button.visible and not Game._place_button.visible and Game.settings_page.can_process(),
			"the pause card's Settings button opens the settings page")
	_check(is_equal_approx(Game.settings_page.shake.value, 1.0), "camera shake starts at 100%")
	Game.settings_page.shake.value = 0.0
	Fx.push(Vector3.RIGHT, Impact.EXPLOSIVE, hero.global_position)
	Fx.zoom_punch(0.05)
	Fx.shake(1.0)
	rig._process(0.0)
	_check(is_zero_approx(Game.camera_shake) and is_zero_approx(cam.h_offset) and is_zero_approx(cam.v_offset) and is_zero_approx(rig._zoom),
			"at 0% no hit moves or zooms the camera")
	Game.settings_page.shake.value = 1.0
	var esc := InputEventAction.new()
	esc.action = &"pause"
	esc.pressed = true
	Game._unhandled_input(esc)
	_check(get_tree().paused and not Game.settings_page.visible and Game._quit_button.visible and Game._settings_button.visible, "Esc goes back from the settings to the pause card")
	Game._settings_button.pressed.emit()
	Game.set_paused(false)
	Game.set_paused(true)
	_check(not Game.settings_page.visible and Game._quit_button.visible, "the pause card opens on its own buttons")
	Game.set_paused(false)
	rig.trauma = 0.0
	rig._push_time = 0.0
	rig._punch = 0.0
	rig.set_mode(was, false)
	rig.set_process(true)

	var lit: GeometryInstance3D = hero.visual._geoms[0]
	TimeManager.request(&"hitstop", 0.03, 0.2, TimeManager.PRIO_HITSTOP)
	hero.visual.light_edge()
	_check(is_equal_approx(lit.get_instance_shader_parameter("flash"), 1.0), "a hit lights the edge at once")
	OS.delay_msec(60)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(is_zero_approx(lit.get_instance_shader_parameter("flash")) and TimeManager.is_active(&"hitstop") and not hero.visual.is_processing(),
			"and lets go of it within 60 ms, though the game still stands still")
	TimeManager.clear_all()


## The player's own keys (D227): a key moves, two actions of one class change places, two classes may share.
func _own_keys_tests(hero: Hero) -> void:
	var first := {}
	for action in Controls.rebindable():
		first[action] = Controls.codes(action)
		_check(InputMap.has_action(action) and Controls.bind_code(action) != "", "%s is on the Controls page with a key" % action)
	_check(first.size() == 27, "27 actions can be moved (%d)" % first.size())
	var key := func(code: int) -> InputEvent:
		var ev := InputEventKey.new()
		ev.physical_keycode = code as Key
		return ev
	var button := func(which: int) -> InputEvent:
		var ev := InputEventMouseButton.new()
		ev.button_index = which as MouseButton
		return ev
	_check(Controls.rebind(&"crescent", key.call(KEY_E)).is_empty() and Controls.key_label(&"crescent") == "E", "Q's skill moves to E, a free key")
	_check(Array(Controls.rebind(&"combo", key.call(KEY_E))) == [&"crescent"] and Controls.key_label(&"combo") == "E" and Controls.key_label(&"crescent") == "SPACE",
			"a taken key: the two change places")
	Controls.rebind(&"move_up", key.call(KEY_T))
	_check(Controls.codes(&"move_up") == PackedStringArray(["k%d" % KEY_T, "k%d" % KEY_UP]) and Controls.is_taken(KEY_T), "forward keeps its arrow beside the new key")
	var moved := Controls.rebind(&"attack", button.call(MOUSE_BUTTON_RIGHT))
	_check(moved.size() == 3 and [&"block", &"roll", &"dash"].all(func(a: StringName) -> bool: return Controls.key_label(a) == "LMB") and Controls.key_label(&"attack") == "RMB",
			"attacks on the right button put every class's guard or dodge on the left %s" % [moved])
	moved = Controls.rebind(&"roll", key.call(KEY_X))
	_check(moved.is_empty() and Controls.key_label(&"shield_bash") == "X", "a Duelist's key may be a Guardian's too")
	for ev: InputEvent in [key.call(KEY_ESCAPE), key.call(KEY_F3), key.call(KEY_H), button.call(MOUSE_BUTTON_WHEEL_UP)]:
		_check(Controls.refusal(ev) != "" and Controls.rebind(&"interact", ev).is_empty() and Controls.key_label(&"interact") == "F", "%s is refused" % ev.as_text())
	for a in Controls.rebindable():
		for b in Controls.rebindable():
			if a != b and Controls._clash(a, b):
				for code in Controls.codes(a):
					if code in Controls.codes(b):
						_check(false, "%s and %s share %s" % [a, b, code])
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "crescent", PackedStringArray(["k%d" % KEY_Y]))
	Controls.load_saved(cfg)
	_check(Controls.key_label(&"crescent") == "Y" and Controls.key_label(&"attack") == "RMB", "a saved key is back after a restart")
	Controls.reset_keys()
	_check(Controls.rebindable().all(func(a: StringName) -> bool: return Controls.codes(a) == first[a]), "Reset all puts every action back")

	# --- the page
	Game.set_paused(true)
	Game._settings_button.pressed.emit()
	var page := Game.settings_page.controls
	page.open()
	await get_tree().process_frame
	_check(page.is_visible_in_tree() and page.rows.size() == 27, "the settings open the Controls page")
	page.rows[&"skill_r"].pressed.emit()
	_check(page.waiting == &"skill_r", "a click on an action waits for its key")
	await _send_key(KEY_F2)
	_check(page.waiting == &"skill_r" and Controls.key_label(&"skill_r") == "R", "a key that can't be used keeps it waiting")
	await _send_key(KEY_Q)
	_check(page.waiting == &"" and Controls.key_label(&"skill_r") == "Q" and Controls.key_label(&"crescent") == "R", "the next key is its own (%s)" % page.line)
	page.rows[&"skill_r"].pressed.emit()
	await _send_key(KEY_ESCAPE)
	_check(page.visible and page.waiting == &"" and Controls.key_label(&"skill_r") == "Q", "Esc lets go of the action and keeps its key")
	await _send_key(KEY_ESCAPE)
	_check(not page.visible and Game.settings_page.visible and get_tree().paused, "Esc again goes back to the settings")
	Controls.reset_keys()
	Game.set_paused(false)


## The HUD's pieces (D230): each can be moved, sized and hidden by itself, and keeps its place in a file.
func _hud_piece_tests() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	var pieces := {}
	for p: HudPiece in get_tree().get_nodes_in_group(HudPiece.GROUP):
		_check(not pieces.has(p.id), "one HUD piece is called %s" % p.id)
		pieces[p.id] = p
	_check(pieces.has_all([&"hero", &"status", &"shiori", &"boss", &"skill_bar", &"potion", &"exp", &"hints", &"minimap", &"combo", &"pickups", &"notes", &"level_up"]),
			"every part of the HUD is a piece of its own (%s)" % [pieces.keys()])
	hud._process(0.016)
	var frame: Control = hud._hero_frame
	var belt: Control = hud._skill_bar
	var was := frame.get_global_rect()
	var bar_was: Rect2 = hud._hp_bar.get_global_rect()
	var belt_was := belt.get_global_rect()
	HudPiece.put(&"hero", Vector2(300, 120), 1.5)
	await get_tree().process_frame
	var now := frame.get_global_rect()
	_check(now.size.is_equal_approx(was.size * 1.5) and now.position.is_equal_approx(Vector2(348, 153) + (was.position - Vector2(48, 33)) * 1.5),
			"the hero's panel moves and grows (%s to %s)" % [was, now])
	_check(is_equal_approx(hud._hp_bar.get_global_rect().size.x, bar_was.size.x * 1.5) and belt.get_global_rect() == belt_was, "with all that is on it, and nothing else does")
	_check(pieces[&"hero"].on_screen().encloses(now.grow(-0.5)), "and it knows where it is")
	HudPiece.put(&"skill_bar", Vector2.ZERO, 1.0, false)
	hud._process(0.016)
	_check(belt.visible and not belt.is_visible_in_tree(), "a hidden piece stays hidden, whatever the game shows in it")
	HudPiece.put(&"combo", Vector2.ZERO, 9.0)
	_check(pieces[&"combo"].zoom == HudPiece.ZOOM_MOST, "a size out of bounds is held to them")
	HudPiece.write_layout("user://hud_check.cfg")
	HudPiece.reset_layout()
	await get_tree().process_frame
	_check(frame.get_global_rect().is_equal_approx(was) and belt.is_visible_in_tree(), "a reset puts all of it back")
	HudPiece.read_layout("user://hud_check.cfg")
	_check(pieces[&"hero"].move == Vector2(300, 120) and pieces[&"hero"].zoom == 1.5 and not pieces[&"skill_bar"].shown, "and a layout comes back from its file")
	var broken := ConfigFile.new()
	broken.set_value("hero", "move", "left")
	broken.set_value("hero", "zoom", "big")
	broken.save("user://hud_check.cfg")
	HudPiece.read_layout("user://hud_check.cfg")
	_check(pieces[&"hero"].move == Vector2.ZERO and pieces[&"hero"].zoom == 1.0, "a file with nonsense in it changes nothing")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://hud_check.cfg"))
	HudPiece.reset_layout()


## Alt turns the view round the hero in both cameras and nothing else (D227); in a fight he watches the pointer as he walks.
func _look_and_strafe_tests(hero: Hero) -> void:
	var rig := get_tree().get_first_node_in_group("camera_rig")
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	await _place(hero, monster)
	monster.global_position = Vector3(3.5, 0, 3.5)
	for mode: int in [0, 1]:
		rig.set_mode(mode, false)
		await _ticks(5)
		var where: String = ["isometric", "over the shoulder"][mode]
		var before: Basis = rig.camera.global_basis
		var walk: Vector3 = rig.walk_up()
		var aim := hero.aim_dir
		rig.look(Vector2(300, 60))
		if mode == 0:
			_check(rig.camera.global_basis.is_equal_approx(before), "isometric: without Alt the mouse doesn't turn the view")
		else:
			rig._process(0.0)
			before = rig.camera.global_basis
			walk = rig.walk_up()
			await _ticks(2)
			aim = hero.aim_dir
		Input.action_press(&"free_look")
		_check(Game.free_look_wanted() and Game.mouse_look_wanted(), "%s: Alt takes the mouse" % where)
		rig.look(Vector2(300, 0))
		rig._process(0.0)
		_check(rig.camera.global_basis.z.angle_to(before.z) > 0.4 and rig.walk_up().is_equal_approx(walk), "%s: Alt and the mouse turn the view, not the way he walks" % where)
		await _ticks(3)
		_check(hero.aim_dir.is_equal_approx(aim), "%s: nor his aim (%s, %s)" % [where, hero.aim_dir, aim])
		for push: float in [-9000.0, 9000.0]:
			for i in 40:
				rig.look(Vector2(0, push))
			_check(rig.camera.global_basis.z.y > -0.35 and rig.camera.global_basis.y.y > 0.0, "%s: looked all the way %s, never upside down" % [where, "up" if push < 0.0 else "down"])
		Input.action_release(&"free_look")
		var let_go := Time.get_ticks_msec()  # the view moves in real time, which a headless run is ahead of
		while rig.look_off != Vector2.ZERO and Time.get_ticks_msec() - let_go < 2000:
			await get_tree().process_frame
		await _ticks(3)
		_check(rig.look_off == Vector2.ZERO and rig.camera.global_basis.z.angle_to(before.z) < 0.01, "%s: let go, it swings back" % where)
	rig.set_mode(0, false)

	hero.aim_override_on = true
	hero.aim_override = Vector3(0, 0, -30)
	for row: Array in [[true, true, true], [false, true, false], [true, false, false]]:  # setting, in a fight, watches the pointer
		Game.strafe_facing = row[0]
		for way: StringName in [&"move_left", &"move_down"]:
			await _place(hero, monster)
			monster.global_position = Vector3(3.5, 0, 3.5)
			hero.combat_time = 5.0 if row[1] else 0.0
			Input.action_press(way)
			await _ticks(30)
			var went := hero._move_vel.normalized()
			var to: Vector3 = Vector3.FORWARD if row[2] else went
			_check(hero.forward().dot(to) > 0.97 and went.length() > 0.9, "strafing with the setting %s, %s: %s faces %s" % ["on" if row[0] else "off", "in a fight" if row[1] else "calm", way, "the pointer" if row[2] else "his way"])
			if row[2]:
				Input.action_press(&"attack")
				await _ticks(3)
				Input.action_release(&"attack")
				_check(hero.state == Hero.State.ATTACK and hero._lunge_dir.dot(Vector3.FORWARD) > 0.95, "and strikes that way")
			Input.action_release(way)
			await _ticks(40)
	hero.aim_override_on = false
	hero.combat_time = 0.0
	Game.strafe_facing = false


## The H panel, pause, the [ ] speed keys, and the guard bar only with a shield.
func _ui_tests(hero: Hero) -> void:
	var keys := get_tree().get_first_node_in_group("controls_panel")
	_check(keys != null and not keys.visible, "the controls panel exists and starts closed")
	if keys:
		await _send_key(KEY_H)
		_check(keys.visible, "H opens the controls panel")
		var titles := []
		for g: Array in keys.groups():
			titles.append(g[0])
		_check(titles == ["MOVEMENT", "COMBAT", "GAME", "DEBUG / ARENA"], "controls are grouped: %s" % [titles])
		await _send_key(KEY_H)
		_check(not keys.visible, "H closes it again")

	var esc := InputEventAction.new()
	esc.action = &"pause"
	esc.pressed = true
	Game._unhandled_input(esc)
	var at := hero.global_position
	Input.action_press(&"move_right")
	await _ticks(20)
	Input.action_release(&"move_right")
	_check(get_tree().paused and Game.is_pause_shown() and hero.global_position == at, "pause stops the game and shows the panel")
	_check(Game._quit_button.is_visible_in_tree() and Game._quit_button.text == "Save & Quit" and Game._quit_button.can_process(), "with Save & Quit under it")
	Game._unhandled_input(esc)
	_check(not get_tree().paused and not Game.is_pause_shown(), "pausing again resumes")

	var speed := Game.tuning.move_speed
	_press_key(KEY_BRACKETLEFT)
	var slower := Game.tuning.move_speed
	_press_key(KEY_BRACKETRIGHT)
	_check(absf(slower - (speed - 0.1)) < 0.01 and absf(Game.tuning.move_speed - speed) < 0.01,
			"[ and ] change the move speed (%.2f -> %.2f -> %.2f)" % [speed, slower, Game.tuning.move_speed])

	var hud := get_tree().get_first_node_in_group("hud")
	for role: int in [Hero.Role.FISTS, Hero.Role.LANCER, Hero.Role.SWORDSMAN]:
		_use(hero, role)
		await _ticks(3)
		_check(hud != null and hud._guard_bar.visible == (role == Hero.Role.LANCER),
				"%s: the guard bar shows only with a shield" % Hero.Role.find_key(role))

	# --- Item 3: Movement Lab (F1) checks
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	_use(hero, Hero.Role.FISTS)
	var lab := get_tree().get_first_node_in_group("movement_lab")
	_check(lab != null and not lab.visible, "Movement Lab (F1): exists and starts closed")
	if lab:
		var was_passive := monster.passive if monster else true
		if monster:
			monster.passive = false
		_press_key(KEY_F1)
		_check(lab.visible and hero.mouse_locked and (monster == null or monster.passive),
				"Wanderer Movement Lab (F1): open shows panel, locks mouse, pauses monster (visible=%s locked=%s passive=%s)" % [
					lab.visible, hero.mouse_locked, monster.passive if monster else true])
		var missing_props := PackedStringArray()
		for group in [lab.SLIDERS, lab.PICKERS, lab.COMBAT_SLIDERS]:
			for row in group:
				if Game.tuning.get(row[0]) == null:
					missing_props.append(String(row[0]))
		_check(missing_props.is_empty(), "Movement Lab (F1): every slider/picker property exists on Game.tuning (missing=%s)" % [missing_props])
		var txt: String = lab.values_text()
		var want_keys := ["move_speed = %.2f" % Game.tuning.move_speed, "jog_blend", "hero_dash_clip",
				"attack_speed_sword", "attack_speed_unarmed", "combat_stance_time"]
		var missing_txt := PackedStringArray()
		for k in want_keys:
			if not txt.contains(k):
				missing_txt.append(k)
		_check(missing_txt.is_empty(), "Movement Lab (F1): values_text includes all live fields (missing=%s)" % [missing_txt])
		var dash_ob: OptionButton = lab._pickers.get("hero_dash_clip")
		var saved_dash := Game.tuning.hero_dash_clip
		var dash_a_idx := -1
		var saved_idx := -1
		if dash_ob:
			for i in dash_ob.item_count:
				if dash_ob.get_item_text(i) == "dash_a":
					dash_a_idx = i
				if dash_ob.get_item_text(i) == saved_dash:
					saved_idx = i
		if dash_ob and dash_a_idx >= 0:
			dash_ob.select(dash_a_idx)
			dash_ob.item_selected.emit(dash_a_idx)
			_check(Game.tuning.hero_dash_clip == "dash_a" and String(hero.visual.clip(&"dash").clip) == "dash_a",
					"Wanderer Movement Lab (F1): hero_dash_clip picker applies dash_a (tuning=%s clip=%s)" % [
						Game.tuning.hero_dash_clip, String(hero.visual.clip(&"dash").clip)])
			if saved_idx >= 0:
				dash_ob.select(saved_idx)
				dash_ob.item_selected.emit(saved_idx)
		else:
			_check(false, "Wanderer Movement Lab (F1): hero_dash_clip picker has dash_a option")
		_press_key(KEY_F1)
		_check(not lab.visible and not hero.mouse_locked and (monster == null or not monster.passive),
				"Wanderer Movement Lab (F1): close hides panel and restores mouse/monster (visible=%s locked=%s passive=%s)" % [
					lab.visible, hero.mouse_locked, monster.passive if monster else false])
		if monster:
			monster.passive = was_passive


## The Lancer or Fists hero 1.3 m from the arena's monster, both fresh, aiming at it.
func _place(hero: Hero, monster: Monster, _cam: Camera3D = null) -> void:
	TimeManager.clear_all()
	hero.global_position = Vector3(0, 0, 1)
	hero.velocity = Vector3.ZERO
	hero.facing_yaw = 0.0  # facing -Z, toward the monster
	hero.guard_meter = hero.guard_max
	hero.guard_broken = false
	hero._combo_rest = 0.0
	hero._roll_t = 0.0
	hero.rolls = hero.max_rolls()
	hero._iframes = 0.0
	hero._consume()
	hero._enter_move()
	hero.reset_physics_interpolation()
	if monster.state == Monster.State.DEAD:
		monster.respawn()
	monster.global_position = Vector3(0, 0, -0.3)
	monster._knock = Vector3.ZERO
	monster._move_vel = Vector3.ZERO
	hero._knock = Vector3.ZERO
	hero._move_vel = Vector3.ZERO
	monster._spawn_immune = 0.0
	monster.hp = monster.max_hp
	monster._set_state(Monster.State.IDLE)
	monster.reset_physics_interpolation()
	hero.aim_override_on = true
	hero.aim_override = monster.global_position
	await _ticks(6)


## Switches class only when needed: a switch resets the guard and the cooldowns.
func _use(hero: Hero, role: int) -> void:
	if hero.role != role:
		hero.switch_class(role)
	hero.apply_anim_choices()
	hero.load_combat_stats()


func _monster_hit(monster: Monster, hero: Hero, on_shield := false) -> HitInfo:
	var h := HitInfo.new()
	h.attacker = monster
	h.source_pos = monster.global_position
	h.raw_damage = 10.0
	h.knockback = 3.0
	h.knock_dir = CombatMath.flat(hero.global_position - monster.global_position).normalized()
	h.stagger = 0.3
	h.kind = &"monster"
	h.on_shield = on_shield
	return h


## Returns the swipe's result on the hero: &"hit", &"blocked", &"evaded" or &"" (no contact).
func _monster_swipe_result(hero: Hero, monster: Monster, cam: Camera3D, hero_pos: Vector3, dash: bool) -> StringName:
	var results: Array[StringName] = []
	var cb := func(r: StringName) -> void: results.append(r)
	monster.attack_landed.connect(cb)
	await _start_swipe(hero, monster, cam, hero_pos)
	if dash:
		hero.facing_yaw = Hero.yaw_of(-hero_pos)  # dash straight through the monster
		for k in 3 * Engine.physics_ticks_per_second:
			await get_tree().physics_frame
			if monster.state == Monster.State.ATTACK:
				break
		hero._buffer = &"dash"
		hero._buffer_age = 0.0
	await _until_swipe_done(monster)
	monster.attack_landed.disconnect(cb)
	if results.has(&"hit"):
		return &"hit"
	return results[0] if not results.is_empty() else &""


func _start_swipe(hero: Hero, monster: Monster, cam: Camera3D, hero_pos: Vector3) -> void:
	monster.set_physics_process(true)
	await _place(hero, monster, cam)
	monster.global_position = Vector3.ZERO
	monster.facing_yaw = 0.0
	monster.rotation.y = 0.0
	monster.reset_physics_interpolation()
	hero.global_position = hero_pos
	hero.facing_yaw = Hero.yaw_of(-hero_pos) if hero_pos.length() > 0.01 else 0.0
	hero.reset_physics_interpolation()
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	monster.passive = true
	await _ticks(3)
	if hero_pos.length() < 4.0:  # body capsule axis at hand height on the target point
		hero.global_position += hero_pos - _axis_at(hero.hurt_capsule(), 0.6)
		hero.reset_physics_interpolation()
		await _ticks(2)
	monster.facing_yaw = 0.0  # it may have turned toward the hero while idle
	monster.rotation.y = 0.0
	monster._set_state(Monster.State.WINDUP)


func _until_swipe_done(monster: Monster) -> void:
	for k in 5 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if monster.state == Monster.State.RECOVERY or monster.state == Monster.State.CHASE:
			break
	TimeManager.clear_all()


## Point on a capsule's axis at height y, flattened to the floor.
func _axis_at(cap: Array, y: float) -> Vector3:
	var a: Vector3 = cap[0]
	var b: Vector3 = cap[1]
	var u := clampf((y - a.y) / maxf(b.y - a.y, 0.001), 0.0, 1.0)
	var p := a.lerp(b, u)
	return Vector3(p.x, 0, p.z)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


func _press_key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = true
	Game._unhandled_input(ev)


## Key and mouse events sent through the viewport, as the player's would be.
func _send_key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.pressed = down
		get_viewport().push_input(ev, true)
	await get_tree().physics_frame


## The newest visible floating text reading `txt`, or null.
func _popup(txt: String) -> Label3D:
	for i in Fx.NUMBER_POOL:
		var l: Label3D = Fx._numbers[(Fx._num_next - 1 - i + Fx.NUMBER_POOL) % Fx.NUMBER_POOL]
		if l.visible and l.text == txt:
			return l
	return null


# ================================================================ levels, EXP, coins, saving
const TEST_SAVE := "user://core_check_save.json"


## Every data/ table is a JSON object that says where its numbers come from.
func _data_tests() -> void:
	var files := Array(DirAccess.get_files_at("res://data")).filter(func(f: String) -> bool: return f.ends_with(".json"))
	_check(files.size() >= 5, "the data tables are there (%s)" % [files])
	for f: String in files:
		var t := DataDB.table(StringName(f.get_basename()))
		_check(t.get("_provenance") is Dictionary and str(t._provenance.get("source", "")) != "", "data/%s has its _provenance" % f)
	_check(PlayerProgress.row(3).exp_to_next is int and DataDB.whole([1.0, 1.5]) == [1, 1.5], "whole numbers load as ints")


func _curve_tests() -> void:
	var total := 0
	var plan := [0, 800, 1740, 2850, 4160, 5710, 7540, 9700, 12250, 15260]
	_check(PlayerProgress.max_level() == 10, "the table has 10 levels")
	for n in range(1, 11):
		var row := PlayerProgress.row(n)
		_check(int(row.level) == n and PlayerProgress.start_c(n) == plan[n - 1] * 100 and total == plan[n - 1], "level %d starts at %d EXP" % [n, plan[n - 1]])
		_check(int(row.base_hp) == 50 + 8 * (n - 1) and not row.has("base_mp"), "level %d: %d HP and no MP" % [n, row.base_hp])
		var need := int(row.exp_to_next)
		if n < 10:
			_check(need == roundi(80.0 * pow(1.18, n - 1)) * 10, "level %d needs %d: 800 x 1.18^%d" % [n, need, n - 1])
		# 5% with the half rounded up, in whole numbers: (5 x need + 50) / 100
		_check(int(row.death_loss) == (5 * need + 50) / 100, "level %d: a death costs %d of %d" % [n, row.death_loss, need])
		total += need
	var p := PlayerProgress.new()
	var ups: Array[int] = []
	p.leveled_up.connect(func(n: int) -> void: ups.append(n))
	p.gain(79999)
	_check(p.level == 1 and ups.is_empty(), "a hundredth short of 800 EXP is still level 1")
	p.gain(1)
	_check(p.level == 2 and ups == [2] and p.bar_c() == Vector2i(0, 94000), "800 EXP is level 2, with an empty bar")
	p.gain(9999999)
	_check(p.level == 10 and p.exp_c == 1526000 and ups == [2, 10] and p.lose_on_death() == 0, "EXP stops at the cap, where a death costs nothing")

	# dying
	for row: Array in [[1310 * 100, 4, 66], [47 * 100, 2, 47], [2000, 2, 20], [0, 3, 0]]:
		p.set_level(row[1])
		p.exp_c += mini(row[0], p.bar_c().y - 1)
		var had := p.exp_c
		var lost := p.lose_on_death()
		_check(lost == row[2] * 100 and p.exp_c == had - lost and PlayerProgress.level_at(p.exp_c) == row[1],
				"level %d with %.2f EXP in the bar loses %.2f and stays level %d" % [row[1], (had - PlayerProgress.start_c(row[1])) / 100.0, lost / 100.0, row[1]])


## One clear of Region 1, paid from the data: 4,952 EXP and level 5; the story alone never locks (D224, D229).
func _reward_tests() -> void:
	for row: Array in [[-1, 100], [2, 100], [3, 50], [4, 50], [5, 10], [8, 10]]:
		_check(PlayerProgress.gap_percent(row[0]) == row[1], "%d levels above a monster: %d%% of its EXP" % row)
	for row: Array in [[&"A", &"melee", 4, 0.59, 1.0, [400, 2]], [&"A", &"melee", 4, 0.6, 1.0, [400, 0]], [&"A", &"melee", 5, 0.0, 1.0, [200, 2]],
			[&"A", &"caster", 7, 0.0, 1.0, [40, 2]], [&"A+", &"melee", 5, 0.0, 1.0, [500, 2]], [&"B", &"summoner", 7, 0.0, 1.0, [400, 4]], [&"C", &"melee", 10, 0.0, 1.0, [600, 7]],
			[&"A", &"elite", 4, 0.99, 1.0, [1200, 4]], [&"A", &"shade", 1, 0.0, 1.0, [0, 0]], [&"A", &"melee", 4, 0.9, 1.5, [600, 0]]]:
		var pay := PlayerProgress.kill_reward(row[0], row[1], row[2], row[3], row[4])
		_check(pay == Array(row[5], TYPE_INT, &"", null), "tier %s %s at level %d, roll %.2f, x%.1f: %s (EXP in hundredths, coins)" % [row[0], row[1], row[2], row[3], row[4], pay])

	var p := PlayerProgress.new()
	# [quests, normal kills, elites, the camps' tier, EXP after it, level after it]: every camp of the map once
	for zone: Array in [[["story_a1_01", "side_a1_01", "story_a1_02", "side_a1_02"], 21, 0, &"A", 1139, 2], [["side_a1_03", "side_a1_04"], 7, 0, &"A", 1477, 2],
			[["story_a1_03", "side_a1_05", "side_a1_06"], 15, 1, &"A+", 2287, 3], [["story_a1_04", "side_a1_07", "side_a1_08"], 15, 1, &"A+", 3127, 4]]:
		for id: String in zone[0]:
			_check(p.complete_quest("quest_" + id), "quest_%s pays" % id)
		for i in zone[1]:
			p.reward_kill(zone[3], &"melee", 1.0)
		for i in zone[2]:
			p.reward_kill(zone[3], &"elite", 1.0)
		_check(p.exp_c == zone[4] * 100 and p.level == zone[5], "after this area: %.2f EXP, level %d (plan: %d, level %d)" % [p.exp_c / 100.0, p.level, zone[4], zone[5]])
	var kills := 0
	for room: Dictionary in TideCaveConfig.new().rooms:  # 75 and 6 elites (D229)
		for pack: Array in room.get("packs", []):
			for kind: String in pack:
				p.reward_kill(&"A+", StringName(kind), 1.0)
				kills += 1
	_check(kills == 81, "Tide Cave holds 81 enemies (%d)" % kills)
	var coins := p.coins
	p.clear_dungeon("tide_cave")
	_check(p.coins - coins == 120, "the Bell Warden pays 120 coins on Easy")
	p.complete_quest("quest_story_a1_05")
	_check(p.exp_c == 495200 and p.level == 5 and p.bar_c().x == 79200, "Region 1 ends at 4,952 EXP: level 5 with 792 in the bar (%.2f)" % (p.exp_c / 100.0))
	_check(p.coins == 314 + 120 + 32, "its quests pay 314 coins, the boss 120 and eight elites 32 (%d)" % p.coins)
	_check(p.story_quests_done() == 5, "all five story quests are done")
	var before := p.exp_c
	_check(not p.complete_quest("quest_story_a1_05") and p.exp_c == before, "a quest pays once")
	p.clear_dungeon("tide_cave")
	_check(p.exp_c == before and p.coins == 466 + 120, "a second clear pays its coins and no clear EXP")
	p.clear_dungeon("tide_cave", "hard")
	_check(p.exp_c == before and p.coins == 586 + 280, "the first Hard clear pays 180 and 100 more")
	p.clear_dungeon("tide_cave", "hard")
	_check(p.coins == 866 + 180, "and 180 after that")
	p.clear_dungeon("tide_cave", "medium")
	p.clear_dungeon("tide_cave", "medium")
	_check(p.exp_c == before and p.coins == 1046 + 200 + 150 and p.clears.tide_cave == ["easy", "hard", "medium"], "Medium pays 150, and 50 more the first time (%d)" % p.coins)

	# Tide Cave Hard's monsters are level 4 (D175): a level 5 hero gets the whole Hard kill EXP
	var run := PlayerProgress.new()
	run.set_level(5)
	var from := run.exp_c
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	TideCaveConfig.set_rewards(monster, "hard")
	_check(monster.reward_tier == &"A+" and monster.kill_exp_mult == 1.5 and monster.difficulty == "hard", "Hard: tier A+, x1.5")
	for i in 30:
		run.reward_kill(monster.reward_tier, &"melee", 1.0, monster.kill_exp_mult)
	run.reward_kill(monster.reward_tier, &"elite", 1.0, monster.kill_exp_mult)
	_check(run.exp_c - from == 24750, "a level 5 hero earns 247.5 kill EXP from a Hard run (%.2f)" % ((run.exp_c - from) / 100.0))
	TideCaveConfig.set_rewards(monster, "easy")
	_check(monster.reward_tier == &"A+" and monster.kill_exp_mult == 1.0 and monster.difficulty == "easy", "Easy: tier A+, x1")
	var room := Node3D.new()
	add_child(room)
	for at: Array in [["easy", 180.0, 7.5, 1.0], ["medium", 234.0, 8.775, 1.25], ["hard", 288.0, 10.125, 1.5]]:
		var pack := TideCaveConfig.new().spawn_pack(room, 1, 0, false, Vector3(0, 0, 20), at[0])
		_check(not pack.is_empty() and pack.all(func(m: Monster) -> bool: return m.difficulty == at[0] and m.reward_tier == &"A+" and m.kill_exp_mult == at[3]),
				"a spawned pack pays by its difficulty (%s)" % at[0])
		_check(is_equal_approx(pack[0].max_hp, at[1]) and is_equal_approx(pack[0].attack_damage(), at[2]), "%s: a cultist has %.1f HP and hits for %.2f" % [at[0], pack[0].max_hp, pack[0].attack_damage()])
		if at[0] == "easy":
			pack[0]._set_state(Monster.State.DEAD)
			pack[0].state_time = 2.0
			pack[0]._tick_dead(0.0)
			var gone := not pack[0].visible
			pack[0].respawn()
			_check(gone and pack[0].visible, "a dissolved enemy is not drawn, and is again when it comes back")
		for m: Monster in pack:
			m.free()
	room.free()

	_check(PlayerProgress.kill_reward(&"A", &"crab", 2, 0.0) == Array([400, 2], TYPE_INT, &"", null), "a Breaker Crab pays like a melee monster")

	# the story alone, with only the camps it needs: no quest waits for a level
	for key: String in ["q1", "q2", "q3", "q4", "q5"]:
		_check(int(DataDB.table(&"region1/quests").quests[key].level) == 1, "%s asks for no level" % key)
	var pack := TideCaveConfig.new()
	for difficulty: String in PlayerProgress.DIFFICULTIES:
		var rules := TideCaveConfig.difficulty_row(difficulty)
		var room4 := pack.spawn_pack(self, 4, 1, false, Vector3(0, 0, 20), difficulty)
		for m: Monster in room4:
			for s: Monster in m._shade_pool:
				_check(is_equal_approx(s.max_hp, 40.0 * float(rules.hp_mult)) and is_equal_approx(s.attack_damage(), 4.5 * float(rules.damage_mult)),
						"a Bound Shade in the cave, %s: %.0f HP, %.2f damage" % [difficulty, s.max_hp, s.attack_damage()])
		for m: Monster in room4:
			m.free_shade_pool()
			m.free()

	# at the cap, gained reports only what was taken
	var capped := PlayerProgress.new()
	capped.set_level(PlayerProgress.max_level())
	var heard := []
	capped.gained.connect(func(e: int, c: int) -> void: heard.append([e, c]))
	capped.gain(500)
	capped.gain(500, 3)
	_check(heard == [[0, 3]], "at the cap no EXP is announced, the coins are (%s)" % [heard])


func _wipe_test_save() -> void:
	for tail: String in [".bak/x", "", ".tmp", ".bak", ".broken", ".broken2"]:
		if FileAccess.file_exists(TEST_SAVE + tail) or DirAccess.dir_exists_absolute(TEST_SAVE + tail):
			DirAccess.remove_absolute(TEST_SAVE + tail)


func _write_raw(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## In its own file: an automated run never reads or writes the player's slot.
func _save_tests() -> void:
	_check(not SaveManager.enabled, "an automated run leaves the player's save alone")
	_check(SaveManager.SLOT == "user://save_slot_1.json", "the slot is save_slot_1.json")
	_wipe_test_save()
	var kept := SaveManager.snapshot()
	var story := Game.story_progress
	_check(not SaveManager.load_slot(TEST_SAVE) and SaveManager.notice == "", "no file: a new game, and nothing to say about it")

	# round trip
	story.gain(311320, 442)
	story.complete_quest("quest_story_a1_02")
	story.clear_dungeon("tide_cave")
	Game.story_gear.grant(Game.Equipment.PIKE)
	Game.arena_progress.gain(90050, 7)
	var full := SaveManager.snapshot()
	_check(SaveManager.save_slot(TEST_SAVE) == OK and FileAccess.file_exists(TEST_SAVE), "a save is written")
	_check(not FileAccess.file_exists(TEST_SAVE + ".tmp"), "its .tmp became the slot")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE))
	_check(raw.schema_version == 1.0 and raw.hero.level == float(story.level) and is_equal_approx(raw.hero.exp, story.exp_c / 100.0),
			"the file has schema_version 1, the level and the EXP (%s)" % [raw.hero])
	SaveManager.restore({})
	_check(story.exp_c == 0 and story.level == 1 and story.coins == 0 and Game.quests_done == 0 and not Game.story_gear.owns(Game.Equipment.PIKE), "an empty state is a new game")
	_check(SaveManager.load_slot(TEST_SAVE) and SaveManager.snapshot() == full and SaveManager.notice == "", "loading brings everything back: EXP to the hundredth, coins, quests, clears and gear")
	_check(Game.quests_done == 2 and Game.story_gear.item_in(Game.Equipment.WEAPON) == Game.Equipment.PIKE, "with Quest 2's skills and the pike in hand")
	_check(Game.arena_progress.exp_c == 90050 and Game.arena_progress.coins == 7 and Game.arena_progress.level == 2, "and the arena's own level and coins, apart from the story's")

	# the second save keeps the first as .bak
	var first := FileAccess.get_file_as_string(TEST_SAVE)
	story.gain(0, 100)
	SaveManager.save_slot(TEST_SAVE)
	_check(FileAccess.get_file_as_string(TEST_SAVE + ".bak") == first, "the next save keeps the last one as .bak")

	# damage
	var good := FileAccess.get_file_as_string(TEST_SAVE)
	for bad: Array in [["cut short", good.left(good.length() / 2)], ["empty", ""], ["not a save", "[1, 2]"], ["without its version", good.replace("schema_version", "x")],
			["with a word for EXP", good.replace("\"exp\": ", "\"exp\": \"many\", \"was\": ")]]:
		_write_raw(TEST_SAVE, bad[1])
		if FileAccess.file_exists(TEST_SAVE + ".broken"):
			DirAccess.remove_absolute(TEST_SAVE + ".broken")
		SaveManager.restore({})
		var ok := SaveManager.load_slot(TEST_SAVE)
		_check(ok and SaveManager.snapshot() == full and SaveManager.notice != "", "a slot %s: the backup loads, and the player is told" % bad[0])
		_check(FileAccess.get_file_as_string(TEST_SAVE + ".broken") == bad[1], "and the damaged file is kept aside")
	_write_raw(TEST_SAVE, "{")
	SaveManager.save_slot(TEST_SAVE)
	_check(FileAccess.get_file_as_string(TEST_SAVE + ".bak") == first, "saving over a damaged slot doesn't cost the good backup")

	# the power went between writing .tmp and renaming it
	DirAccess.rename_absolute(TEST_SAVE, TEST_SAVE + ".tmp")
	_check(SaveManager.load_slot(TEST_SAVE) and SaveManager.snapshot() == full, "with only a whole .tmp, that loads")
	_check(FileAccess.file_exists(TEST_SAVE) and not FileAccess.file_exists(TEST_SAVE + ".tmp"), "and it takes the slot's name")
	DirAccess.remove_absolute(TEST_SAVE)
	_write_raw(TEST_SAVE + ".tmp", good.left(40))
	_check(SaveManager.load_slot(TEST_SAVE) and SaveManager.snapshot() == full, "with a half-written .tmp, the backup does")

	# a .tmp left by a failed save goes once a good slot loads, so it can't pass a later backup
	_write_raw(TEST_SAVE, good)
	_write_raw(TEST_SAVE + ".tmp", good)
	_check(SaveManager.load_slot(TEST_SAVE) and not FileAccess.file_exists(TEST_SAVE + ".tmp"), "a good slot clears a leftover .tmp")

	# a damaged block loads the backup instead of coming back empty
	_write_raw(TEST_SAVE + ".bak", first)
	for bad: Array in [["quests", 3], ["dungeons", {"cleared": []}], ["equipment", "none"], ["equipment", {"owned": {}}], ["arena", []],
			["arena", {"hero": {"exp": "many", "coins": 0}}], ["arena", {"hero": {"exp": 0, "coins": -1}}], ["hero", {"exp": -5, "coins": 0}]]:
		var damaged: Dictionary = JSON.parse_string(good)
		damaged[bad[0]] = bad[1]
		_write_raw(TEST_SAVE, JSON.stringify(damaged))
		SaveManager.restore({})
		_check(SaveManager.load_slot(TEST_SAVE) and SaveManager.snapshot() == full and SaveManager.notice != "", "%s as %s: the backup loads" % [bad[0], bad[1]])
	_check(FileAccess.file_exists(TEST_SAVE + ".broken2"), "a second damaged file doesn't write over the first .broken")

	# the .bak can't be written: the slot stays and no .tmp is left
	_write_raw(TEST_SAVE, good)
	DirAccess.remove_absolute(TEST_SAVE + ".bak")
	DirAccess.make_dir_absolute(TEST_SAVE + ".bak")
	_write_raw(TEST_SAVE + ".bak/x", "")
	_check(SaveManager.write_file(TEST_SAVE, full) != OK and FileAccess.get_file_as_string(TEST_SAVE) == good
			and not FileAccess.file_exists(TEST_SAVE + ".tmp"), "a failed backup copy fails the save and leaves no .tmp")

	# closing the window on a save that fails keeps the game open, on the pause card
	SaveManager.enabled = true
	SaveManager.close_requested("user://no_such_folder/save.json")
	SaveManager.enabled = false
	_check(Game.is_save_failed_shown() and get_tree().paused and Game._quit_button.text == "Not saved. Quit anyway?",
			"a failed save on closing the window shows the card and waits")
	Game.set_paused(false)
	_check(not Game.is_save_failed_shown(), "and resuming puts Save & Quit back")

	# restoring a snapshot in memory keeps the gear (ids are StringNames there, Strings in the file)
	Game.story_gear.grant(Game.Equipment.PIKE)
	Game.story_gear.grant(Game.Equipment.BUCKLER)
	var snap := SaveManager.snapshot()
	SaveManager.restore(snap)
	_check(Game.story_gear.item_in(Game.Equipment.WEAPON) == Game.Equipment.PIKE and Game.story_gear.owns(Game.Equipment.BUCKLER)
			and SaveManager.snapshot() == snap, "restore(snapshot()) keeps owned and equipped gear")
	Game.story_gear.from_save({"owned": [Game.Equipment.PIKE], "equipped": {"weapon": Game.Equipment.PIKE}})
	_check(Game.story_gear.item_in(Game.Equipment.WEAPON) == Game.Equipment.PIKE, "from_save takes StringName ids too")

	# nothing left to read
	_wipe_test_save()
	_write_raw(TEST_SAVE, "{")
	_write_raw(TEST_SAVE + ".bak", "{")
	SaveManager.restore({})
	_check(not SaveManager.load_slot(TEST_SAVE) and story.level == 1 and SaveManager.notice != "", "slot and backup both damaged: a new game, and the player is told")
	_wipe_test_save()

	# a newer game's save is neither read nor written over
	var newer := good.replace("\"schema_version\": 1", "\"schema_version\": 99")
	_write_raw(TEST_SAVE, newer)
	SaveManager.enabled = true
	var read := SaveManager.load_slot(TEST_SAVE)
	_check(not read and not SaveManager.enabled and FileAccess.get_file_as_string(TEST_SAVE) == newer, "a newer version's save is left alone, and saving is off")
	SaveManager.enabled = false
	SaveManager.notice = ""
	_check(SaveManager.write_file("user://no_such_folder/save.json", full) != OK, "a save that can't be written says so")
	_wipe_test_save()
	SaveManager.restore(kept)


## The same in play: kills, the boss, levels and deaths in the arena and outside it (D81).
func _progress_tests(hero: Hero) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var arena := get_tree().get_first_node_in_group("combat_arena")
	var story := Game.story_progress
	var mine := Game.arena_progress
	mine.from_save({})
	monster.reward_tier = &"A"  # the reward tests left the cave's
	monster._die()
	_check(mine.exp_c == 400 and mine.coins in [0, 2] and story.exp_c == 0 and story.coins == 0, "an arena kill pays 4 EXP to the arena hero and nothing to the story")
	_check(monster.reward_kind() == &"melee" and monster.reward_tier == &"A", "the cultist is a tier A melee monster")
	monster.is_elite = true
	monster._die()
	_check(mine.exp_c == 1600, "an elite pays 12")
	monster.is_elite = false
	monster.archetype = &"shade"
	monster._die()
	_check(mine.exp_c == 1600, "a Bound Shade pays nothing")
	monster.archetype = &"melee"

	var hp := hero.max_hp
	var hud := get_tree().get_first_node_in_group("hud")
	mine.gain(80000)
	await _ticks(4)
	_check(mine.level == 2 and hero.max_hp == hp, "a level in the arena changes no stats")
	_check(hud._level_banner.visible and hud._level_banner.line == "Level 2", "and the banner says it")

	# outside the arena
	arena.remove_from_group("combat_arena")
	hero._set_max_hp(Game.hero_base_hp())
	_check(hero.max_hp == 50.0, "a new story hero has 50 HP")
	hero.hp = 20.0
	story.gain(80000)
	_check(hero.max_hp == 58.0 and hero.hp == 28.0, "story level 2: 58 HP, the added part filled (%s / %s)" % [hero.hp, hero.max_hp])
	story.gain(10000)
	hero.potion_left = 9.0
	hero._die()
	_check(hero.potion_left == 0.0, "what a potion still had to give is lost with him")
	_check(story.exp_c == 85300 and Game.last_death_loss == 4700 and story.level == 2, "a death takes 47 EXP at level 2 (%.2f left)" % (story.exp_c / 100.0))
	_check(Game.complete_quest("quest_story_a1_02") and Game.quests_done == 2 and Game.is_skill_unlocked(&"thrust", 2) and not Game.complete_quest("quest_story_a1_02"),
			"finishing Quest 2 opens the class's skills, once")
	arena.add_to_group("combat_arena")
	SaveManager.restore({})
	TimeManager.clear_all()
	hero.switch_class(hero.role)
	hero.reset_arena_stats()
	hero.hp = hero.max_hp
	_check(hero.max_hp == hp and hero.state != Hero.State.DEAD, "and the arena's hero is as he was")

	# the F3 gear switch (D151)
	var panel := get_tree().get_first_node_in_group("arena_stats_panel")
	for row: Array in [[Hero.Role.LANCER, 1, 112.0, 4.0], [Hero.Role.LANCER, 3, 145.0, 6.0], [Hero.Role.SWORDSMAN, 2, 118.0, 3.0], [Hero.Role.LANCER, 0, 100.0, 1.0]]:
		_use(hero, row[0])
		panel.set_gear_tier(row[1])
		_check(hero.max_hp == row[2] and hero.defense + hero.shield_defense_bonus == row[3], "gear tier %d: %d HP, %d defence" % [row[1], hero.max_hp, hero.defense + hero.shield_defense_bonus])
	_use(hero, Hero.Role.FISTS)
	panel.set_gear_tier(3)
	_check(panel._gear_button.text == "Gear: Tier 3 (fists: T0)", "bare fists say which tier they wear (%s)" % panel._gear_button.text)
	# a restart builds a new panel over the edits it kept: each class wears its own row, never another's
	panel.set_process(false)  # only the new panel may put the row on
	for row: Array in [[Hero.Role.LANCER, 130.0, "the same class keeps its manual edit"], [Hero.Role.FISTS, 0.0, "another class gets its own row"]]:
		_use(hero, Hero.Role.LANCER)
		panel.set_gear_tier(2)
		panel.set_stat("hero", "max_hp", 130.0)
		_use(hero, row[0])
		var again: Node = panel.get_script().new()
		add_child(again)
		await get_tree().process_frame
		await get_tree().process_frame
		var want: float = row[1]
		if want == 0.0:
			want = float(DataDB.table(&"gear_presets").duelist[0].max_hp)
		_check(hero.max_hp == want, "after a restart %s (%d HP, want %d)" % [row[2], hero.max_hp, want])
		again.free()
	panel.set_process(true)
	panel.set_gear_tier(-1)
	_use(hero, Hero.Role.LANCER)
	panel.set_gear_tier(-1)
	_check(hero.max_hp == hp and hero.defense == Game.tuning.hero_base_defense and hero.shield_defense_bonus == Game.tuning.hero_shield_defense_bonus, "and back to the arena's own")
	for i in 10 * Engine.physics_ticks_per_second:
		if monster.state != Monster.State.DEAD:
			break
		await get_tree().physics_frame


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("[core] %s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _finish() -> void:
	print("[core] checks %d failed %d" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## Game time in physics ticks: the same under --fixed-fps whatever the machine's speed.
func _seconds(s: float) -> void:
	var left := roundi(s * Engine.physics_ticks_per_second)
	var done := 0.0
	while done < float(left) - 0.0001:
		await get_tree().physics_frame
		done += Engine.time_scale
