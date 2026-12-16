extends Node
## Headless checks of the engine-level rules on the current three classes (not in class_check.gd):
## assets, damage and Defense, the Lancer's guard meter, the monster's AI and swipe, the F3 panel
## and T spawner, walking without foot skate, and the pike's clearance. Run with:
##   godot --headless --path . --fixed-fps 60 -- --core-check
## Prints PASS/FAIL lines and quits with exit code 0 (all pass) or 1.

var _fails := 0
var _checks := 0
var _once := {}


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
	hero.load_combat_stats()
	_asset_tests()
	_start_view_tests(rig)
	await _damage_tests(hero, rig.camera)
	await _guard_tests(hero, rig.camera)
	await _ai_tests(hero, rig.camera)
	await _swipe_tests(hero, rig.camera)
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


## Crit, defense and the minimum-1 rule. Crit Rate is forced to 0 or 1: no dice.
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
	_check(is_equal_approx(d.after_def, 1.0), "DEF above the damage still deals 1 (%.2f)" % d.after_def)
	d = CombatMath.resolve_damage(5.0, false, 1.25, 5.0)
	_check(is_equal_approx(d.after_def, 1.0), "DEF equal to the damage still deals 1 (%.2f)" % d.after_def)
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
	_check(hero.effective_defense() == 5.0, "the Lancer's shield adds 4 DEF (%.0f)" % hero.effective_defense())

	# --- the hero hitting the monster, with and without a crit
	var plain := 0.0
	for rate: float in [0.0, 1.0]:
		await _place(hero, monster)
		hero.crit_rate = rate
		var hp0 := monster.hp
		hero._land_hit(monster, 0, monster.global_position)
		var taken := hp0 - monster.hp
		if rate == 0.0:
			plain = taken + monster.defense
		var want := plain * (1.25 if rate > 0.0 else 1.0) - monster.defense
		_check(is_equal_approx(taken, want) and hero.last_hit_dealt.is_crit == (rate > 0.0) and is_equal_approx(monster.last_hit_taken.final, want),
				"the Lancer's thrust at %.0f%% crit takes %.2f off the monster (%.2f)" % [rate * 100.0, want, taken])

	# --- the monster hitting the hero through its real attack path
	for case: Array in [[Hero.Role.LANCER, 0.0, 9.0], [Hero.Role.LANCER, 1.0, 12.5], [Hero.Role.FISTS, 0.0, 13.0], [Hero.Role.FISTS, 1.0, 16.5]]:
		_use(hero, case[0])
		await _place(hero, monster)
		hero._iframes = 0.0
		hero.hp = hero.max_hp
		monster.crit_rate = case[1]
		monster._try_hit_hero(Vector3.ZERO)
		var lost := hero.max_hp - hero.hp
		_check(is_equal_approx(lost, case[2]) and monster.last_hit_dealt.is_crit == (case[1] > 0.0) and is_equal_approx(hero.last_hit_taken.final, case[2]),
				"monster hit, %s, %.0f%% crit: hero loses %.1f (%.2f)" % [Hero.Role.keys()[case[0]], case[1] * 100.0, case[2], lost])

	# --- minimum 1 on a live hit
	_use(hero, Hero.Role.LANCER)
	await _place(hero, monster)
	monster.defense = 100.0
	var hp1 := monster.hp
	hero._land_hit(monster, 0, monster.global_position)
	_check(is_equal_approx(hp1 - monster.hp, 1.0), "a monster with 100 DEF still loses 1 HP (%.2f)" % (hp1 - monster.hp))

	hero.load_combat_stats()
	monster.load_combat_stats()
	hero._iframes = 0.0
	hero.hp = hero.max_hp
	monster.hp = monster.max_hp
	TimeManager.clear_all()
	await _seconds(0.6)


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
	_check(monster.last_hit_dealt.guard == 9.0 and monster.last_hit_dealt.final == 0.0 and hero.hp == hero.max_hp
			and is_equal_approx(hero.guard_meter, hero.guard_max - 9.0),
			"a blocked swipe: 14 - 5 DEF = 9 off the meter, HP 0 (meter %.1f, hp %.1f)" % [hero.guard_meter, hero.hp])
	_check(_popup("Blocked") != null, "a blocked hit pops \"Blocked\"")
	await _ticks(3)
	_check(hud != null and is_equal_approx(hud._guard_bar.value, hero.guard_meter / hero.guard_max),
			"the HUD guard bar follows the meter")
	var before := hero.guard_meter
	monster.crit_rate = 1.0
	monster._try_hit_hero(Vector3.ZERO)
	_check(is_equal_approx(before - hero.guard_meter, 12.5) and hero.hp == hero.max_hp,
			"a blocked crit drains 14 x 1.25 - 5 = 12.5 (%.2f)" % (before - hero.guard_meter))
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
	_check(r == &"hit" and is_equal_approx(hero.hp, hero.max_hp - 5.0) and hero.guard_meter == held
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
	hero.guard_meter = 5.0
	r = hero.receive_hit(_monster_hit(monster, hero, true))  # 5 after DEF: exactly empties it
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
			Input.action_press(&"dash")
		if ticks == 8 or ticks == 33:
			Input.action_release(&"attack")
			Input.action_release(&"dash")
		if ticks == 10:
			hero._iframes = 0.0
			var during := hero.receive_hit(_monster_hit(monster, hero))
			hurt_done = during == &"hit" and is_equal_approx(hero.hp, hero.max_hp - 5.0)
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
	while hero.guard_meter <= 0.0 and ticks < int(4.0 * tps):
		_check_once(hero.state != Hero.State.BLOCK, "a broken guard can't block with the button held")
		await get_tree().physics_frame
		ticks += 1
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
	_check(r == &"hit" and is_equal_approx(hero.hp, hero.max_hp - 5.0), "with the meter empty a hit goes to HP (%s, %.0f)" % [r, hero.hp])

	# --- a monster's crit on the hero has its own colour; the hero's stays gold
	await _place(hero, monster, cam)
	hero._iframes = 0.0
	hero.hp = hero.max_hp
	monster.crit_rate = 1.0
	monster._try_hit_hero(Vector3.ZERO)
	var lbl := _popup("13!")  # 14 x 1.25 - 5 = 12.5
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
	for k in 5 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		saw[monster.state] = true
		if monster.state == Monster.State.WINDUP and monster.state_time > 0.05:  # drawn on the next frame
			_check_once(monster.telegraph.visible, "telegraph visible during wind-up")
		if hero.hp < hp_before:
			break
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
	monster.passive = true
	await _seconds(1.2)


## The swipe's reach and arc: a hit in front, a miss out of reach, a dodge through it, and the
## Lancer's 120 degree guard at its edges.
func _swipe_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	_use(hero, Hero.Role.LANCER)
	var r := await _monster_swipe_result(hero, monster, cam, Vector3(0, 0, -0.55), false)
	_check(r == &"hit", "a swipe hits a hero standing in front of it (%s)" % r)
	r = await _monster_swipe_result(hero, monster, cam, Vector3(0, 0, -2.0), false)
	_check(r == &"", "a swipe misses a hero out of reach (%s)" % r)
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
	var made: int = spawner.spawn()
	await _ticks(3)
	_check(made == 3 and get_tree().get_nodes_in_group("enemy").size() == enemies0 + 3, "spawns 3 of the picked type")
	var casters := 0
	for m in spawner.spawned:
		casters += 1 if m.visual.config_section == "caster" and m.get_meta("kind_label") == "Cultist Caster" else 0
		_check(not m.visual.is_placeholder, "spawned caster wears the real Caster model, not a capsule")
		_check(m.hp == Game.tuning.monster_max_hp * 0.8 and m.global_position.distance_to(hero.global_position) > 3.0
				and absf(m.global_position.x) <= Game.tuning.arena_half_extent, "spawned caster: 80%% HP, away from the hero, on the floor")
	_check(casters == 3, "all three spawned are casters with their own model section")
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
	var hp1 := one.hp
	hero._land_hit(one, 0, one.global_position)
	_check(one.hp < hp1, "a spawned monster takes damage")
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
	Input.action_press(&"move_right")
	await _seconds(0.5)
	var top := 0.0
	for k in int(0.5 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		top = maxf(top, CombatMath.flat(hero.velocity).length())
		foot_path[snappedf(vis.skeleton.get_bone_global_pose(lf).origin.z, 0.5)] = true
	Input.action_release(&"move_right")
	_check(absf(top - t.move_speed) < 0.1, "top speed = move_speed %.2f m/s (got %.2f)" % [t.move_speed, top])
	var step_rate := hero.loco_rate(top)
	_check(is_equal_approx(t.move_speed, 2.1) and step_rate > 0.7 and step_rate < 1.6,
			"playtest jog: %.2f m/s (3.0 before), legs step at %.2f x the clips' pace (2.62 x before)" % [t.move_speed, step_rate])
	_check(foot_path.size() > 6, "legs animate while moving (blend tree running, %d foot positions)" % foot_path.size())
	_check(String(vis.tree.get("parameters/mode/current_state")) == "loco", "locomotion goes through the walk/run blend")
	var idle_node := (vis._loco.get_blend_point_node(0) as AnimationNodeBlendTree).get_node(&"calm") as AnimationNodeAnimation
	_check(String(idle_node.animation) == t.hero_idle_clip, "idle uses the chosen clip '%s'" % t.hero_idle_clip)
	await _seconds(0.5)


func _gait_tests(hero: Hero) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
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
	var ms := await _stance_speed(monster, 1.2)
	monster.passive = true
	monster._attack_cd = 0.0
	_check(ms < 0.5, "monster chase: planted foot moves %.2f m/s (no skating)" % ms)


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


## The Lancer's baked moves keep the pike off the floor, the head and the shield.
func _pike_tests(hero: Hero) -> void:
	_use(hero, Hero.Role.LANCER)
	var vis := hero.visual
	var tree_was := vis.tree.active
	vis.tree.active = false
	_lancer_pike_pose_checks(vis, vis.global_transform.affine_inverse())
	vis.tree.active = tree_was


## The Lancer's moves are baked with the pike in the hand (hero_moves.cfg weapon="prop_pike").
## With the pike: its guard points ahead, and in every Lancer move both ends stay off the
## floor, the butt (0.36 m behind the hand) stays out of the head and the pike off the shield.
func _lancer_pike_pose_checks(vis: CharacterVisual, inv: Transform3D) -> void:
	var ap := vis.anim_player
	_check(vis.set_weapon(&"prop_pike") and vis.weapon_section == &"prop_pike", "the hero carries a pike prop for the Lancer")
	vis.set_weapon_drawn(true)
	var worst := 0.0
	for clip_name in ["knight_ready", "knight_run", "knight_step", "knight_impact", "knight_rush", "knight_aegis", "knight_jab1", "knight_jab2", "knight_jab3"]:
		if not ap.has_animation(clip_name):
			_check(false, "Lancer clip %s is baked" % clip_name)
			continue
		var length := ap.get_animation(clip_name).length
		var low := INF
		var lowb := INF
		var head := INF
		var gap := INF
		var ct := 0.0
		while ct <= length + 0.0001:
			var p := _sword_pose(vis, inv, clip_name, ct)
			low = minf(low, (p.tip as Vector3).y)
			lowb = minf(lowb, (p.butt as Vector3).y)
			head = minf(head, p.head)
			gap = minf(gap, p.gap)
			if clip_name == "knight_ready":  # a lancer's guard: the pike ahead (actor space +Z)
				worst = maxf(worst, rad_to_deg((p.blade as Vector3).angle_to(Vector3(0, 0, 1))))
			ct += 1.0 / 60.0
		_check(low >= 0.05 and lowb >= 0.05, "%s with the pike: both ends stay off the floor (tip %.2f m, butt %.2f m)" % [clip_name, low, lowb])
		_check(head > 0.0, "%s with the pike: the butt stays out of the head (%.3f m)" % [clip_name, head])
		_check(gap >= 0.02, "%s with the pike: the pike stays clear of the shield (closest %.3f m)" % [clip_name, gap])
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


## The Lancer or Fists hero 1.3 m from the arena's monster, both fresh, aiming at it.
func _place(hero: Hero, monster: Monster, _cam: Camera3D = null) -> void:
	TimeManager.clear_all()
	hero.global_position = Vector3(0, 0, 1)
	hero.velocity = Vector3.ZERO
	hero.facing_yaw = 0.0  # facing -Z, toward the monster
	hero.guard_meter = hero.guard_max
	hero.guard_broken = false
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
		hero._dash_cd = 0.0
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


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check_once(ok: bool, what: String) -> void:
	if _once.has(what):
		return
	_once[what] = true
	_check(ok, what)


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
