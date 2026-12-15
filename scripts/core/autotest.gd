extends Node
## Automated checks, run with:  run_game.bat -- --autotest
## (add --resolution WxH before "--" to test other window sizes).
## Prints PASS/FAIL lines and quits with exit code 0 (all pass) or 1.

var _fails := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	await _frames(10)
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if hero == null or rig == null:
		_check(false, "scene has hero and camera rig")
		_finish()
		return
	var cam: Camera3D = rig.camera
	for m in get_tree().get_nodes_in_group("enemy"):
		m.passive = true  # AI attacks are tested on their own below
		m.global_position = Vector3(-3.5, 0, -3.5)
	print("[autotest] window %s, viewport visible rect %s" % [DisplayServer.window_get_size(), get_viewport().get_visible_rect().size])

	# --- screen-relative movement: each key should move the hero that way on screen
	var dirs := {"move_up": Vector2(0, -1), "move_down": Vector2(0, 1), "move_left": Vector2(-1, 0), "move_right": Vector2(1, 0)}
	for action in dirs:
		hero.global_position = Vector3.ZERO
		hero.velocity = Vector3.ZERO
		await _frames(3)
		var p0 := hero.global_position
		Input.action_press(action)
		await _seconds(0.35)
		Input.action_release(action)
		var p1 := hero.global_position
		# measure both points with the same camera pose (the camera follows the hero)
		var s1 := cam.unproject_position(p1)
		var d := (s1 - cam.unproject_position(p0)).normalized()
		var ok := d.dot(dirs[action]) > 0.97
		_check(ok, "%s moves hero %s on screen (got %s)" % [action, dirs[action], d])
		var yaw_dir := hero.forward()
		var face_ok := (cam.unproject_position(hero.global_position + yaw_dir) - s1).normalized().dot(dirs[action]) > 0.9
		_check(face_ok, "%s turns hero to face the move direction" % action)
	await _seconds(0.3)

	# --- mouse aim: warp the cursor onto known world points, hero.aim_point must match
	hero.global_position = Vector3.ZERO
	await _seconds(1.5)  # let the follow camera settle
	var points := [Vector3(2, 0, 0), Vector3(-2.5, 0, 1.5), Vector3(0, 0, -3), Vector3(3.5, 0, 3.5), Vector3(-4, 0, -4)]
	for p in points:
		var vp_pos := cam.unproject_position(p)
		var win_pos := get_viewport().get_screen_transform() * vp_pos
		Input.warp_mouse(win_pos)
		await _frames(4)
		var err := Vector2(hero.aim_point.x - p.x, hero.aim_point.z - p.z).length()
		_check(err < 0.15, "mouse aim at %s -> %s (error %.3f m)" % [p, hero.aim_point.snapped(Vector3.ONE * 0.01), err])
	await _zoom_tests(hero, rig, cam)
	await _combat_tests(hero, cam)
	await _damage_tests(hero, cam)
	await _guard_tests(hero, cam)
	await _sword_pose_tests(hero, cam)
	await _move_tests(hero, cam)
	await _hitbox_tests(hero, cam)
	await _ai_tests(hero, cam)
	await _gait_tests(hero)
	await _feel_tests(hero, cam)
	await _stats_panel_tests(hero, cam)
	await _weapon_tests(hero, cam)
	await _inventory_tests(hero, cam)
	await _playtest_tool_tests(hero, cam)
	_asset_tests()
	_finish()


## Zoom: limits, mouse aim stays exact zoomed in, the hero stays on screen near the edge.
func _zoom_tests(hero: Hero, rig: Node, cam: Camera3D) -> void:
	var t := Game.tuning
	var saved: float = rig.zoom_target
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
	rig.zoom_target = t.camera_start_size
	rig.zoom_by(0.0)
	hero.global_position = Vector3.ZERO
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()
	await _seconds(1.5)
	_check(absf(cam.size - 8.272) < 0.02, "the camera is at the start view (%.3f)" % cam.size)
	var vis := get_viewport().get_visible_rect().grow(-20.0)
	var floor_ok := true
	for c in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		floor_ok = floor_ok and vis.has_point(cam.unproject_position(c * t.arena_half_extent))
	_check(floor_ok, "at the start view, with the hero in the middle, all four floor corners are on screen")
	var worst_start := 0.0
	for p in [Vector3(2, 0, 0), Vector3(-2.5, 0, 1.5), Vector3(0, 0, -3), Vector3(3.5, 0, 3.5), Vector3(-4, 0, -4), Vector3(4, 0, -4)]:
		Input.warp_mouse(get_viewport().get_screen_transform() * cam.unproject_position(p))
		await _frames(4)
		worst_start = maxf(worst_start, Vector2(hero.aim_point.x - p.x, hero.aim_point.z - p.z).length())
	_check(worst_start < 0.15, "mouse aim exact at the start view (worst error %.3f m)" % worst_start)
	rig.zoom_by(-30.0)
	await _seconds(0.8)
	_check(absf(cam.size - t.camera_ortho_size) < 0.02, "zoom out stops at the widest view (%.2f)" % cam.size)
	rig.zoom_by(1.0)
	await _seconds(0.8)
	_check(absf(cam.size - t.camera_ortho_size * (1.0 - t.camera_zoom_step)) < 0.03, "one wheel step zooms in %.0f%% (%.2f)" % [t.camera_zoom_step * 100.0, cam.size])
	rig.zoom_by(30.0)
	await _seconds(0.8)
	_check(absf(cam.size - t.camera_zoom_min_size) < 0.02, "zoom in stops at the closest view (%.2f)" % cam.size)
	hero.global_position = Vector3(t.arena_half_extent - 0.4, 0, t.arena_half_extent - 0.4)
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()
	await _seconds(1.5)
	var sp := cam.unproject_position(hero.global_position + Vector3(0, 0.6, 0))
	var vr := get_viewport().get_visible_rect()
	_check(vr.grow(-40.0).has_point(sp), "zoomed in, the hero near the arena corner stays on screen (%s in %s)" % [sp.round(), vr.size])
	var worst := 0.0
	for off in [Vector3(1.2, 0, 0), Vector3(-1.5, 0, -0.8), Vector3(0.3, 0, 1.4)]:
		var p: Vector3 = hero.global_position + off
		Input.warp_mouse(get_viewport().get_screen_transform() * cam.unproject_position(p))
		await _frames(4)
		worst = maxf(worst, Vector2(hero.aim_point.x - p.x, hero.aim_point.z - p.z).length())
	_check(worst < 0.15, "mouse aim exact at the closest zoom (worst error %.3f m)" % worst)
	rig.zoom_target = saved
	rig.zoom_by(0.0)
	hero.global_position = Vector3.ZERO
	hero.reset_physics_interpolation()
	await _seconds(0.8)


func _place(hero: Hero, monster: Monster, cam: Camera3D) -> void:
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
	await _frames(3)
	Input.warp_mouse(get_viewport().get_screen_transform() * cam.unproject_position(monster.global_position))
	await _frames(3)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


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
	_check(t.crit_chance == 0.03 and t.crit_multiplier == 1.25 and t.monster_crit_chance == 0.03 and t.monster_crit_multiplier == 1.25,
			"tuning: Crit Rate 3%, Crit Damage 1.25x, hero and monster")
	_check(hero.crit_rate == 0.03 and hero.crit_damage == 1.25 and monster.crit_rate == 0.03 and monster.crit_damage == 1.25,
			"hero and monster load the crit stats")
	_check(hero.defense == 1.0 and monster.defense == 1.0 and monster.effective_defense() == 1.0, "hero and monster start with 1 DEF")
	t.attack_set = "sword"
	_check(hero.effective_defense() == 5.0, "the shield adds 4 DEF (%.0f)" % hero.effective_defense())
	t.attack_set = "unarmed"
	_check(hero.effective_defense() == 1.0, "fists only: no shield, DEF 1 (%.0f)" % hero.effective_defense())
	t.attack_set = "sword"
	hero.apply_anim_choices()

	# --- the hero hitting the monster, with and without a crit
	for rate: float in [0.0, 1.0]:
		await _place(hero, monster, cam)
		hero.crit_rate = rate
		var hp0 := monster.hp
		hero._land_hit(monster, 0, monster.global_position)
		var want := 14.0 * (1.25 if rate > 0.0 else 1.0) - 1.0
		_check(is_equal_approx(hp0 - monster.hp, want) and hero.last_hit_dealt.is_crit == (rate > 0.0) and is_equal_approx(monster.last_hit_taken.final, want),
				"hero sword hit at %.0f%% crit takes %.1f off the monster (%.2f)" % [rate * 100.0, want, hp0 - monster.hp])

	# --- the monster hitting the hero through its real attack path
	for case: Array in [["sword", 0.0, 9.0], ["sword", 1.0, 12.5], ["unarmed", 0.0, 13.0], ["unarmed", 1.0, 16.5]]:
		t.attack_set = case[0]
		hero.apply_anim_choices()
		await _place(hero, monster, cam)
		hero._iframes = 0.0
		hero.hp = hero.max_hp
		monster.crit_rate = case[1]
		monster._try_hit_hero(Vector3.ZERO)
		var lost := hero.max_hp - hero.hp
		_check(is_equal_approx(lost, case[2]) and monster.last_hit_dealt.is_crit == (case[1] > 0.0) and is_equal_approx(hero.last_hit_taken.final, case[2]),
				"monster hit, %s, %.0f%% crit: hero loses %.1f (%.2f)" % [case[0], case[1] * 100.0, case[2], lost])

	# --- minimum 1 on a live hit
	t.attack_set = "sword"
	hero.apply_anim_choices()
	await _place(hero, monster, cam)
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
	t.attack_set = "sword"
	hero.apply_anim_choices()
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
	await _frames(3)
	var hud := get_tree().get_first_node_in_group("hud")
	monster._try_hit_hero(Vector3.ZERO)
	_check(monster.last_hit_dealt.guard == 9.0 and monster.last_hit_dealt.final == 0.0 and hero.hp == hero.max_hp
			and is_equal_approx(hero.guard_meter, hero.guard_max - 9.0),
			"a blocked swipe: 14 - 5 DEF = 9 off the meter, HP 0 (meter %.1f, hp %.1f)" % [hero.guard_meter, hero.hp])
	_check(_popup("Blocked") != null, "a blocked hit pops \"Blocked\"")
	await _frames(3)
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
	await _frames(3)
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
	lbl = _popup("17!")  # 14 x 1.25 - 1 = 16.5
	_check(lbl != null and Color(lbl.modulate, 1.0).is_equal_approx(Fx.COLOR_GOLD), "the hero's crit stays gold")

	hero.load_combat_stats()
	monster.load_combat_stats()
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	monster.hp = monster.max_hp
	TimeManager.clear_all()
	await _seconds(1.2)


func _press_key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = true
	Game._unhandled_input(ev)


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
	t.attack_set = "sword"
	hero.apply_anim_choices()
	await _place(hero, monster, cam)
	_check(not panel.visible, "the stats panel starts closed")
	_press_key(KEY_F3)
	await _frames(3)
	_check(panel.visible and not Game._perf_label.visible and panel.perf_label.text.contains("FPS"),
			"F3 opens the stats panel, with the perf lines in it")

	# --- hero edits apply at once, through the panel's own controls
	panel.rows["hero:crit_rate"].slider.value = 100.0
	panel.rows["hero:attack"].slider.value = 2.0
	_check(hero.crit_rate == 1.0 and hero.attack_mult == 2.0, "dragging a slider changes the hero at once")
	monster.defense = 1.0
	hero._land_hit(monster, 0, monster.global_position)
	_check(is_equal_approx(monster.last_hit_taken.final, 34.0), "attack 2x and 100%% crit: 14 x 2 x 1.25 - 1 = 34 (%.2f)" % monster.last_hit_taken.final)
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

	# --- the mouse belongs to the panel only while over it
	await _place(hero, monster, cam)
	Input.warp_mouse(get_viewport().get_screen_transform() * Vector2(150, 500))
	await _frames(5)
	await _tap(&"attack")
	await _ticks(3)
	_check(Game.is_mouse_locked() and hero.state == Hero.State.MOVE, "a click on the panel doesn't attack")
	Input.warp_mouse(get_viewport().get_screen_transform() * cam.unproject_position(monster.global_position))
	await _frames(5)
	await _tap(&"attack")
	await _ticks(3)
	_check(not Game.is_mouse_locked() and hero.state == Hero.State.ATTACK, "a click beside the panel attacks")
	await _until_attack_done(hero)

	# --- the edits last for the session: a tuning reload or a new scene keeps them
	Game.tuning_reloaded.emit()
	await _frames(3)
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
	await _frames(2)
	_check(not panel.visible and not Game.is_mouse_locked(), "F3 closes it and frees the mouse")

	# --- outside the combat arena F3 is the plain perf readout
	panel.remove_from_group("arena_stats_panel")
	_press_key(KEY_F3)
	_check(Game._perf_label.visible and not panel.visible, "without the arena panel F3 shows perf only")
	_press_key(KEY_F3)
	panel.add_to_group("arena_stats_panel")


## Gear (D82, D91): fists only until the sword is equipped, no buckler without a shield; the
## story starts with nothing and the arena stays armed (D81).
func _weapon_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var arena := get_tree().get_first_node_in_group("arena")
	var vis := hero.visual
	var t := Game.tuning
	var eq := Game.Equipment
	t.attack_set = "sword"
	hero.apply_anim_choices()
	await _place(hero, monster, cam)
	_check(Game.story_gear.item_in(eq.WEAPON) == &"" and Game.story_gear.item_in(eq.SHIELD) == &""
			and not Game.story_gear.owns(eq.SWORD) and not Game.story_gear.owns(eq.BUCKLER),
			"a new game owns nothing, both slots empty")
	_check(Game.arena_gear.item_in(eq.WEAPON) == eq.SWORD and Game.arena_gear.item_in(eq.SHIELD) == eq.BUCKLER
			and hero.is_sword() and hero.has_shield_equipped() and vis.weapon_prop.visible and vis.shield_shown,
			"the combat arena has both equipped")

	# --- story state: leave the arena group
	arena.remove_from_group("combat_arena")
	await _place(hero, monster, cam)
	await _ticks(3)
	_check(not hero.is_sword() and not hero.has_shield_equipped(), "story, new game: the hero has fists only")
	_check(not vis.weapon_prop.visible and not vis.shield_shown and not vis.weapon_drawn and vis.shield_disc().is_empty(),
			"no sword (not even on the back) and no buckler are shown")
	_check(hero.effective_defense() == hero.defense, "no shield Defense bonus (DEF %.0f)" % hero.effective_defense())
	_check(not Game.story_gear.equip(eq.SWORD), "a sword he doesn't own can't be equipped")
	_press_key(KEY_Q)
	Input.action_press(&"crescent")
	await _ticks(3)
	Input.action_release(&"crescent")
	_check(t.attack_set == "sword" and not hero.is_sword() and hero.state != Hero.State.CRESCENT,
			"Q gives no sword to a hero without one, and no Crescent (a sword skill)")
	await _tap(&"attack")
	await _ticks(4)
	_check(hero.is_punching() and String(hero.combo_entries()[0]).begins_with("punch") and not vis.weapon_prop.visible,
			"attack is a punch (%s)" % vis.current_clip())
	# a grant in the middle of a punch waits for it to end
	Game.grant_item(eq.SWORD)
	await _ticks(2)
	_check(hero.is_punching() and not vis.weapon_prop.visible, "a sword granted mid-punch waits for the punch")
	await _until_attack_done(hero)
	await _ticks(2)
	Game.reset_story_gear()
	await _place(hero, monster, cam)
	hero._iframes = 0.0
	hero.combat_time = 0.0
	Input.action_press(&"block")
	await _ticks(10)
	var meter := hero.guard_meter
	var stayed := hero.state == Hero.State.MOVE and not hero.in_combat()
	var r := hero.receive_hit(_monster_hit(monster, hero))
	_check(stayed and r == &"hit" and is_equal_approx(hero.guard_meter, meter),
			"fists only: the block button does nothing and the hit lands (%s)" % r)
	var shown_hud := get_tree().get_first_node_in_group("hud")
	_check(not shown_hud._guard_bar.visible and not shown_hud._hint.text.contains("block"),
			"no shield: the HUD hides the guard bar and the block hint")
	Input.action_release(&"block")
	TimeManager.clear_all()

	# --- the sword quest
	await _place(hero, monster, cam)
	Game.grant_item(eq.SWORD)
	hero.combat_time = 0.0
	await _seconds(0.5)
	_check(Game.story_gear.item_in(eq.WEAPON) == eq.SWORD and hero.is_sword() and vis.weapon_prop.visible
			and not vis.weapon_drawn and not vis.shield_shown,
			"sword granted: equipped by itself, on his back, still no shield")
	await _tap(&"attack")
	await _ticks(4)
	_check(hero.state == Hero.State.ATTACK and vis.weapon_drawn and vis.current_clip() == StringName(t.sword_combo[0])
			and not vis.shield_shown and hero.effective_defense() == hero.defense,
			"attack draws the sword and cuts (%s), no shield" % vis.current_clip())
	await _until_attack_done(hero)
	await _place(hero, monster, cam)
	hero._iframes = 0.0
	Input.action_press(&"block")
	await _ticks(10)
	stayed = hero.state == Hero.State.MOVE
	r = hero.receive_hit(_monster_hit(monster, hero))
	_check(stayed and r == &"hit", "sword only: still no block (%s)" % r)
	Input.action_release(&"block")
	TimeManager.clear_all()

	# --- the shield
	await _place(hero, monster, cam)
	Game.grant_item(eq.BUCKLER)
	await _ticks(3)
	_check(vis.shield_shown and hero.has_shield_equipped() and hero.effective_defense() == hero.defense + hero.shield_defense_bonus,
			"shield granted: equipped, shown, adds its Defense (%.0f)" % hero.effective_defense())
	hero._iframes = 0.0
	Input.action_press(&"block")
	await _ticks(10)
	stayed = hero.state == Hero.State.BLOCK
	r = hero.receive_hit(_monster_hit(monster, hero))
	_check(stayed and r == &"blocked" and shown_hud._guard_bar.visible and shown_hud._hint.text.contains("RMB block"),
			"shield equipped: the block works, the guard bar and hint show (%s)" % r)
	TimeManager.clear_all()
	Game.story_gear.unequip(eq.SHIELD)
	await _ticks(3)
	_check(hero.state != Hero.State.BLOCK, "taking the shield off ends the block, button still held")
	Input.action_release(&"block")
	Game.story_gear.equip(eq.BUCKLER)
	await _ticks(3)

	# --- unequip and equip
	Game.story_gear.unequip(eq.SHIELD)
	await _ticks(3)
	_check(hero.is_sword() and not vis.shield_shown and hero.effective_defense() == hero.defense,
			"shield unequipped: no buckler, sword stays")
	Game.grant_item(eq.BUCKLER)
	await _ticks(3)
	_check(Game.story_gear.item_in(eq.SHIELD) == &"", "granting it again doesn't equip it again")
	Game.story_gear.equip(eq.BUCKLER)
	Game.story_gear.unequip(eq.WEAPON)
	await _place(hero, monster, cam)
	await _ticks(3)
	_check(not hero.is_sword() and not vis.weapon_prop.visible and vis.shield_shown and hero.has_shield_equipped(),
			"sword unequipped, shield kept: fists, no sword anywhere, buckler on the arm")
	await _tap(&"attack")
	await _ticks(4)
	_check(hero.is_punching() and not vis.shield_shown, "the buckler is out of the way during the punch")
	await _until_attack_done(hero)
	await _ticks(3)
	_check(vis.shield_shown, "and back after it")
	await _tap(&"attack")
	await _frames(2)
	Input.action_press(&"block")
	for k in 120:
		await get_tree().physics_frame
		if hero.state == Hero.State.BLOCK:
			break
	_check(hero.state == Hero.State.BLOCK and vis.shield_shown, "shield, no sword: a punch chains into a block")
	Input.action_release(&"block")
	await _ticks(3)
	Game.story_gear.equip(eq.SWORD)
	await _ticks(3)
	_check(hero.is_sword() and vis.weapon_prop.visible, "equipping the sword again brings it back")

	# --- F10 no longer changes gear: the I screen is the only switch
	var before := [Game.story_gear.item_in(eq.WEAPON), Game.story_gear.item_in(eq.SHIELD)]
	_press_key(KEY_F10)
	await _ticks(3)
	_check([Game.story_gear.item_in(eq.WEAPON), Game.story_gear.item_in(eq.SHIELD)] == before
			and Game.arena_gear.item_in(eq.WEAPON) == eq.SWORD and Game.arena_gear.item_in(eq.SHIELD) == eq.BUCKLER,
			"F10 changes no gear (gear is picked on the I screen only)")
	Game.reset_story_gear()
	arena.add_to_group("combat_arena")
	await _ticks(3)
	_check(hero.is_sword() and hero.has_shield_equipped() and vis.weapon_prop.visible, "back in the arena: fully armed")
	await _place(hero, monster, cam)
	Input.action_press(&"block")
	await _ticks(10)
	_check(hero.state == Hero.State.BLOCK and get_tree().get_first_node_in_group("hud")._guard_bar.visible,
			"in the arena the block works as before")
	Input.action_release(&"block")
	await _ticks(3)

	# --- Dec 15 playtest bug: after fighting with fists, the sword equipped on the I screen
	# must come back in the hand and cut (it stayed on the back, or didn't show)
	var inv := get_tree().get_first_node_in_group("inventory_screen")
	for fists_by: String in ["slot", "attack_set"]:
		await _place(hero, monster, cam)
		if fists_by == "slot":
			inv.open()
			(inv.slot_buttons[eq.WEAPON] as Button).pressed.emit()  # take the sword off
			inv.close()
		else:
			t.attack_set = "unarmed"  # what the old Q switch left behind
			Game.arena_gear.unequip(eq.WEAPON)
		await _ticks(3)
		await _tap(&"attack")
		await _ticks(4)
		var punched := hero.is_punching()
		await _until_attack_done(hero)
		await _ticks(3)
		inv.open()
		(inv.item_buttons[eq.SWORD] as Button).pressed.emit()  # equip it again
		inv.close()
		await _ticks(3)
		await _tap(&"attack")
		await _ticks(4)
		_check(punched and hero.is_sword() and vis.weapon_prop.visible and vis.weapon_drawn and hero.state == Hero.State.ATTACK
				and vis.current_clip() == StringName(t.sword_combo[0]),
				"fists (%s) then the sword on the I screen: it shows, is drawn and cuts (%s)" % [fists_by, vis.current_clip()])
		await _until_attack_done(hero)
	t.attack_set = "sword"
	hero.apply_anim_choices()


## Key and mouse events sent through the viewport, as the player's would be.
func _send_key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.pressed = down
		get_viewport().push_input(ev, true)
	await get_tree().process_frame


func _click(button: Button) -> void:
	await get_tree().process_frame  # the containers lay out a frame after a change
	var at := button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	get_viewport().push_input(move, true)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		get_viewport().push_input(ev, true)
	await get_tree().process_frame


func _inventory_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var arena := get_tree().get_first_node_in_group("arena")
	var screen := get_tree().get_first_node_in_group("inventory_screen")
	var vis := hero.visual
	var eq := Game.Equipment
	var sword: Button = screen.item_buttons[eq.SWORD]
	var buckler: Button = screen.item_buttons[eq.BUCKLER]
	var weapon_slot: Button = screen.slot_buttons[eq.WEAPON]
	var shield_slot: Button = screen.slot_buttons[eq.SHIELD]
	arena.remove_from_group("combat_arena")
	Game.reset_story_gear()
	await _place(hero, monster, cam)
	await _ticks(3)

	await _send_key(KEY_I)
	_check(screen.visible and get_tree().paused, "I opens the equipment screen and pauses the game")
	_check(not sword.visible and not buckler.visible and weapon_slot.disabled and shield_slot.disabled,
			"new game: nothing owned, both slots empty")
	await _send_key(KEY_ESCAPE)
	_check(not screen.visible and not get_tree().paused and not Game.is_pause_shown(),
			"Esc closes it without opening the pause screen")

	Game.grant_item(eq.SWORD)
	Game.grant_item(eq.BUCKLER)
	await _send_key(KEY_I)
	_check(sword.visible and buckler.visible and sword.disabled and buckler.disabled,
			"granted items are listed as equipped")
	await _click(weapon_slot)
	await _click(shield_slot)
	_check(Game.story_gear.item_in(eq.WEAPON) == &"" and Game.story_gear.item_in(eq.SHIELD) == &""
			and not sword.disabled and not buckler.disabled, "clicking a slot takes the item off")
	await _send_key(KEY_I)
	await _ticks(3)
	_check(not screen.visible and not get_tree().paused and not hero.is_sword() and not hero.has_shield_equipped()
			and not vis.weapon_prop.visible and not vis.shield_shown, "closed: fists only, nothing shown")
	_check(hero.state == Hero.State.MOVE, "clicking in the screen did not attack")

	await _send_key(KEY_I)
	await _click(sword)
	await _click(buckler)
	_check(Game.story_gear.item_in(eq.WEAPON) == eq.SWORD and Game.story_gear.item_in(eq.SHIELD) == eq.BUCKLER,
			"clicking an owned item equips it")
	await _send_key(KEY_I)
	await _ticks(3)
	_check(hero.is_sword() and hero.has_shield_equipped() and vis.weapon_prop.visible and vis.shield_shown,
			"closed: sword and buckler are back")

	Game.set_paused(true)
	await _send_key(KEY_I)
	_check(not screen.visible, "it does not open over the pause screen")
	Game.set_paused(false)

	Game.reset_story_gear()
	arena.add_to_group("combat_arena")
	await _ticks(3)
	await _send_key(KEY_I)
	_check(sword.visible and sword.disabled and buckler.visible and buckler.disabled,
			"in the arena it shows the arena's gear, both equipped")
	var pike: Button = screen.item_buttons[eq.PIKE]
	_check(pike.visible and not pike.disabled and pike.text.begins_with("Pike"),
			"the arena also owns the pike, not equipped (%s)" % pike.text)
	await _click(pike)
	_check(Game.arena_gear.item_in(eq.WEAPON) == eq.PIKE and sword.visible and not sword.disabled and pike.disabled
			and weapon_slot.text.ends_with("Pike"), "clicking the pike puts it in the weapon slot (%s)" % weapon_slot.text)
	await _send_key(KEY_I)
	await _ticks(3)
	_check(hero.is_pike() and vis.weapon_section == &"prop_pike" and vis.weapon_prop.visible
			and not (vis._weapons[&"prop_sword"][1] as Node3D).visible,
			"closed: the hero carries the pike, and the sword is not shown")
	# a thrust: the attack plays the pike's first thrust and draws the pike
	hero.enter_combat()
	await _tap(&"attack")
	await _ticks(4)
	_check(hero.state == Hero.State.ATTACK and String(hero.combo_entries()[hero.combo_index]) == "pk_thrust1"
			and vis.weapon_drawn and vis.weapon_prop.get_parent() == vis.weapon_holder,
			"a click with the pike thrusts it (pk_thrust1, in the hand)")
	await _until_attack_done(hero)
	await _seconds(0.3)
	await _send_key(KEY_I)
	await _click(sword)
	await _send_key(KEY_I)
	await _ticks(3)
	_check(Game.arena_gear.item_in(eq.WEAPON) == eq.SWORD and hero.is_sword() and not hero.is_pike()
			and vis.weapon_section == &"prop_sword" and vis.weapon_prop.visible
			and not (vis._weapons[&"prop_pike"][1] as Node3D).visible, "and back to the sword")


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


func _combat_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	_check(monster != null, "scene has a monster")
	if monster == null:
		return
	var t := Game.tuning

	# --- the combo with buffered input: 3 sword cuts or three punches
	for set_name in ["sword", "unarmed"]:
		t.attack_set = set_name
		hero.apply_anim_choices()
		await _place(hero, monster, cam)
		var hp0 := monster.hp
		var seen := {}
		var tapped := {}
		var drawn_ok := true
		var shield_ok := true
		await _tap(&"attack")
		var tick := 1.0 / Engine.physics_ticks_per_second
		for k in int(4.0 / tick):
			await get_tree().physics_frame
			if hero.state == Hero.State.ATTACK:
				seen[hero.combo_index] = true
				if hero.visual.weapon_drawn != (set_name == "sword"):
					drawn_ok = false
				# punches are fists only: no shield in the hand, shown or hit-tested
				if hero.visual.shield_shown != (set_name == "sword") or (set_name != "sword" and not hero.visual.shield_disc().is_empty()):
					shield_ok = false
				# pressed before the chain window: must be buffered until it opens
				var i := hero.combo_index
				if i < hero.combo_entries().size() - 1 and not tapped.has(i) and hero.state_time >= maxf(hero.attack_times(i)[1] - 0.15, 0.0):
					tapped[i] = true
					await _tap(&"attack")
			if hero.state == Hero.State.MOVE and k > int(0.3 / tick):
				break
		var hits := 3
		_check(seen.size() == hits and hero.combo_entries().size() == hits,
				"%s: combo reached all %d hits with buffered presses (saw %s)" % [set_name, hits, seen.keys()])
		_check(monster.hp < hp0, "%s: combo damaged the monster standing in front (hp %.0f -> %.0f)" % [set_name, hp0, monster.hp])
		_check(drawn_ok, "%s: sword %s while attacking" % [set_name, "in the hand" if set_name == "sword" else "stays on the back"])
		_check(shield_ok, "%s: shield %s while attacking" % [set_name, "stays on the arm" if set_name == "sword" else "hidden (fists only)"])
		_check(hero.visual.shield_shown == (set_name == "sword"), "%s: shield %s once the attacks end" % [
				set_name, "shown again" if set_name == "sword" else "still hidden (bare fists, no buckler unarmed)"])
		await _seconds(0.3)
		_check(is_equal_approx(Engine.time_scale, 1.0), "time scale restored after hit stop (%.2f)" % Engine.time_scale)
	# --- a quick second tap is never lost (Astra brief 03): the buffer is 0.25 s, the chain opens
	# at 0.33 s (cut 1, cut 2) or 0.34 s (the right straight), so a tap in the first ~80 ms used to
	# expire first. Two presses = exactly two swings; the extra press must not book a third.
	for set_name in ["sword", "unarmed"]:
		t.attack_set = set_name
		hero.apply_anim_choices()
		for tap_at in [0.04, 0.12, 0.29]:
			await _place(hero, monster, cam)
			monster.global_position = Vector3(3.5, 0, 3.5)  # out of reach: only the swings are counted
			monster.reset_physics_interpolation()
			hero._combo_rest = 0.0
			var tick2 := 1.0 / Engine.physics_ticks_per_second
			var starts := 0
			var last_time := 99.0
			var second_done := false
			await _tap(&"attack")
			for k in int(1.6 / tick2):
				await get_tree().physics_frame
				if hero.state == Hero.State.ATTACK:
					if hero.state_time < last_time:
						starts += 1
					last_time = hero.state_time
					if not second_done and hero.state_time >= tap_at:
						second_done = true
						await _tap(&"attack")
				else:
					last_time = 99.0
					if second_done and k > int(0.4 / tick2):
						break
			_check(starts == 2, "%s: a second tap %.2f s into the first swing gives exactly two swings (saw %d)" % [set_name, tap_at, starts])
	t.attack_set = "sword"
	hero.apply_anim_choices()
	# --- sword swings are weighted: the blow lands well after the click
	for i in 3:
		var at := hero.attack_times(i)
		_check(at[0] >= 0.15 and at[0] <= 0.3 and at[3] >= 0.4, "sword hit %d (%s): impact %.2f s after the click (0.15-0.3), lasts %.2f s (>= 0.4)" % [
				i + 1, hero.combo_entries()[i], at[0], at[3]])
	t.attack_set = "unarmed"
	hero.apply_anim_choices()
	var pt := hero.attack_times(0)
	var left_at := pt[1] + hero.attack_times(1)[0]  # chained as early as it can be
	var e0 := hero.visual.clip(hero.combo_entries()[0])
	var e1 := hero.visual.clip(hero.combo_entries()[1])
	_check(hero.combo_entries().size() == 3 and hero.combo_entries()[2] == "punch_rise" and String(e0.get("hand", "right")) == "right" and String(e1.get("hand", "right")) == "left",
			"fists: right then left then uppercut (%s, %s)" % [hero.combo_entries()[0], hero.combo_entries()[1]])
	_check(pt[0] >= 0.2 and pt[0] <= 0.32 and left_at >= 0.4 and left_at <= 0.6,
			"punches are not rushed: the right lands %.2f s after the click, the chained left %.2f s" % [pt[0], left_at])
	# --- the fists' combo ends in a short pause before a new one can start
	await _place(hero, monster, cam)
	monster.global_position = Vector3(3.5, 0, 3.5)
	monster.reset_physics_interpolation()
	await _tap(&"attack")
	var chained := false
	for k in 3 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if hero.state == Hero.State.ATTACK and hero.combo_index == 0 and hero.state_time >= pt[1] and not chained:
			chained = true
			await _tap(&"attack")
		if hero.state == Hero.State.ATTACK and hero.combo_index == 1 and hero.state_time >= hero.attack_times(1)[1]:
			break
	await _tap(&"attack")  # the third punch follows the jab
	await _ticks(5)
	_check(hero.combo_index == 2 and hero.visual.current_clip() == &"punch_rise", "jab links into rising right")
	var restarted_at := -1.0
	var ended_at := -1.0
	var tps := float(Engine.physics_ticks_per_second)
	for k in 3 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if ended_at < 0.0 and hero.state != Hero.State.ATTACK:
			ended_at = k / tps
			await _tap(&"attack")  # pressed right as the combo ends: waits out the pause
		if ended_at >= 0.0 and hero.state == Hero.State.ATTACK:
			restarted_at = k / tps
			break
	var gap := restarted_at - ended_at
	_check(chained and ended_at >= 0.0 and restarted_at > 0.0 and gap >= float(hero.flow.fist_pause) - 0.05 and gap <= float(hero.flow.fist_pause) + 0.1,
			"fists: after the uppercut a new combo waits the %.2f s pause (started %.2f s after the combo ended)" % [float(hero.flow.fist_pause), gap])
	await _until_attack_done(hero)
	# a punch held into a block: unarmed has no buckler, so no block (D103)
	hero.apply_anim_choices()
	await _place(hero, monster, cam)
	await _tap(&"attack")
	await _frames(2)
	var punch_hid := hero.is_punching() and not hero.visual.shield_shown
	Input.action_press(&"block")
	var blocked_bare := false
	for k in 120:
		await get_tree().physics_frame
		blocked_bare = blocked_bare or hero.state == Hero.State.BLOCK
	_check(punch_hid and not blocked_bare and not hero.visual.shield_shown and hero.shield_disc().is_empty(),
			"unarmed: a punch doesn't chain into a block (state %s)" % Hero.State.keys()[hero.state])
	Input.action_release(&"block")
	await _frames(3)
	t.attack_set = "sword"
	hero.apply_anim_choices()

	# --- combat stance: attacking at nothing draws the sword; it goes back after a while
	var stance := t.combat_stance_time
	t.combat_stance_time = 1.0
	await _place(hero, monster, cam)
	monster.global_position = Vector3(3.5, 0, 3.5)
	monster.reset_physics_interpolation()
	hero.combat_time = 0.0
	hero.visual.set_combat_idle(false, true)
	hero.visual.set_weapon_drawn(false)
	await _frames(3)
	_check(not hero.visual.weapon_drawn, "calm: sword on the back")
	await _tap(&"attack")
	await _frames(2)
	_check(hero.in_combat() and hero.visual.weapon_drawn, "an attack at nothing draws the sword and starts the combat stance")
	await _until_attack_done(hero)
	await _seconds(0.3)
	_check(hero.visual.idle_mix() > 0.95, "standing after an attack: combat idle (mix %.2f)" % hero.visual.idle_mix())
	await _seconds(1.2)
	_check(not hero.in_combat() and hero.visual.idle_mix() < 0.05 and not hero.visual.weapon_drawn,
			"stance runs out: calm idle, sword back on the back (mix %.2f)" % hero.visual.idle_mix())
	# a monster winding up at the hero starts the stance
	await _place(hero, monster, cam)
	hero.combat_time = 0.0
	hero.visual.set_combat_idle(false, true)
	hero.visual.set_weapon_drawn(false)
	monster.passive = false
	monster._attack_cd = 0.0
	monster.global_position = Vector3(0, 0, 0.2)
	monster.reset_physics_interpolation()
	var wound := false
	for k in Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if monster.state == Monster.State.WINDUP:
			wound = true
			break
	_check(wound and hero.in_combat() and hero.visual.weapon_drawn, "a monster winding up at the hero draws the sword (windup %s)" % wound)
	monster.passive = true
	monster._set_state(Monster.State.IDLE)
	t.combat_stance_time = stance
	# unarmed never takes the sword out
	t.attack_set = "unarmed"
	hero.apply_anim_choices()
	hero.combat_time = 0.0
	await _place(hero, monster, cam)
	hero.receive_hit(_monster_hit(monster, hero))
	_check(hero.in_combat() and not hero.visual.weapon_drawn, "unarmed: being hit starts the stance, sword stays on the back")
	t.attack_set = "sword"
	hero.apply_anim_choices()
	await _seconds(0.6)

	# --- dash: distance, i-frames, cooldown
	await _place(hero, monster, cam)
	hero.global_position = Vector3(-1.5, 0, 0)
	hero.reset_physics_interpolation()
	await _frames(2)
	var start := hero.global_position
	Input.action_press(&"move_right")
	await _tap(&"dash")
	await get_tree().physics_frame
	_check(hero.state == Hero.State.DASH, "Space starts a dash")
	var r := hero.receive_hit(_monster_hit(monster, hero))
	_check(r == &"evaded", "hit during the dash is evaded (%s)" % r)
	Input.action_release(&"move_right")
	await _seconds(t.dash_duration + t.dash_recovery + 0.05)
	var dist := CombatMath.flat(hero.global_position - start).length()
	_check(absf(dist - t.dash_distance) < 0.35, "dash covers ~%.1f m (got %.2f)" % [t.dash_distance, dist])
	await _tap(&"dash")
	await get_tree().physics_frame
	_check(hero.state != Hero.State.DASH, "dash is on cooldown right after a dash")
	await _seconds(t.dash_cooldown + 0.1)
	# --- dash passes through the monster's body
	await _place(hero, monster, cam)
	hero.global_position = Vector3(0, 0, 0.8)
	monster.global_position = Vector3(0, 0, 0)
	hero.reset_physics_interpolation()
	monster.reset_physics_interpolation()
	await _frames(2)
	await _tap(&"dash")  # no move key: dashes the way the hero faces (-Z, at the monster)
	await _seconds(t.dash_duration + t.dash_recovery + 0.05)
	_check(hero.global_position.z < -0.45, "the roll goes through the monster (hero z %.2f)" % hero.global_position.z)
	await _seconds(t.dash_cooldown)
	# --- dash cancels an attack's recovery
	await _place(hero, monster, cam)
	monster.global_position = Vector3(3, 0, 3)
	monster.reset_physics_interpolation()
	await _tap(&"attack")
	await _seconds(hero.attack_times(0)[1] + 0.02)
	await _tap(&"dash")
	await _frames(2)
	_check(hero.state == Hero.State.DASH, "dash cancels the end of an attack")
	await _seconds(t.dash_cooldown + t.dash_duration + 0.1)
	# --- QA regressions: the whole roll (recovery included) is safe
	await _place(hero, monster, cam)
	await _tap(&"dash")
	while hero.state == Hero.State.DASH and hero.state_time < t.dash_duration + t.dash_recovery - 1.5 / Engine.physics_ticks_per_second:
		await get_tree().physics_frame
	var r_end := hero.receive_hit(_monster_hit(monster, hero)) if hero.state == Hero.State.DASH else &"(roll ended early)"
	_check(r_end == &"evaded", "a hit on the roll's last tick is evaded (%s)" % r_end)
	await _seconds(t.dash_cooldown + 0.1)
	# --- QA regression: a swing turns to its aim fast but never snaps in one tick
	await _place(hero, monster, cam)
	monster.global_position = Vector3(3, 0, 3)
	monster.reset_physics_interpolation()
	hero.facing_yaw = 0.0
	hero.aim_override_on = true
	hero.aim_override = hero.global_position + Vector3(0, 0, 3)  # behind the hero
	await _frames(1)
	hero.facing_yaw = 0.0
	hero._start_attack(0)
	var max_step := 0.0
	var prev_yaw := hero.facing_yaw
	for k in int(0.12 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		max_step = maxf(max_step, absf(angle_difference(prev_yaw, hero.facing_yaw)))
		prev_yaw = hero.facing_yaw
	var want_yaw := Hero.yaw_of(Vector3(0, 0, 1)) - hero._aim_off
	_check(rad_to_deg(max_step) < 25.0 and absf(angle_difference(hero.facing_yaw, want_yaw)) < deg_to_rad(5.0),
			"a swing behind turns in 0.12 s without a snap (max %.0f deg/tick, off %.0f deg)" % [rad_to_deg(max_step), rad_to_deg(absf(angle_difference(hero.facing_yaw, want_yaw)))])
	hero.aim_override_on = false
	await _seconds(0.6)
	# --- QA regression: the monster's idle <-> walk switch blends instead of snapping
	if monster.visual.has_anims():
		monster.set_physics_process(false)
		monster.visual.play(&"idle", 1.0, -1.0, 0.0)
		await _seconds(0.4)
		var worst_jump := 0.0
		var last := monster.visual.bone_world("RightHand")
		monster.visual.play(&"walk", 1.0, -1.0, 0.2)
		for k in 12:
			await get_tree().physics_frame
			var now := monster.visual.bone_world("RightHand")
			worst_jump = maxf(worst_jump, now.distance_to(last))
			last = now
		monster.set_physics_process(true)
		_check(worst_jump < 0.05, "monster idle -> walk blends (hand moves at most %.3f m a tick)" % worst_jump)

	# --- plain block: the guard meter takes the hit from the front, nothing from behind
	await _place(hero, monster, cam)
	hero._iframes = 0.0
	hero.hp = hero.max_hp
	Input.action_press(&"block")
	await _frames(3)
	_check(hero.state == Hero.State.BLOCK, "RMB held = block")
	var bc := hero.visual.clip(&"block")
	await _seconds((float(bc.get("hold", 0.5)) - float(bc.get("start", 0.0))) + 0.3)
	var bt0 := hero.visual.current_time()
	await _seconds(0.6)
	var bt1 := hero.visual.current_time()
	var sway := float(bc.get("sway", 0.025))
	_check(bt0 >= float(bc.hold) - 0.01 and bt0 <= float(bc.hold) + sway + 0.01 and bt1 >= float(bc.hold) - 0.01 and bt1 <= float(bc.hold) + sway + 0.01,
			"block raises the shield and holds that pose (clip time %.2f then %.2f, hold %.2f)" % [bt0, bt1, bc.hold])
	# the camera followed meanwhile: point the mouse at the monster again
	Input.warp_mouse(get_viewport().get_screen_transform() * cam.unproject_position(monster.global_position))
	await _seconds(0.3)
	r = hero.receive_hit(_monster_hit(monster, hero, true))
	var drained := hero.guard_max - hero.guard_meter
	# 10 raw - 5 DEF (1 base + 4 shield), all of it off the guard meter
	_check(r == &"blocked" and hero.hp == hero.max_hp and is_equal_approx(drained, 5.0),
			"hit on the raised shield = blocked: HP untouched, %.1f off the guard meter (%s)" % [drained, r])
	_check(is_equal_approx(Engine.time_scale, 1.0), "plain block: no slow motion (%.2f)" % Engine.time_scale)
	r = hero.receive_hit(_monster_hit(monster, hero, true))
	_check(r == &"blocked", "block holds against a second hit (%s)" % r)
	r = hero.receive_hit(_monster_hit(monster, hero, false))
	_check(r == &"blocked", "a hit from the front that misses the shield disc is blocked too (%s)" % r)
	# the arc's edges: 60 degrees each side of the facing
	var half := t.block_arc_deg * 0.5
	for off: float in [half - 1.0, 1.0 - half, half + 1.0, -half - 1.0]:
		hero._iframes = 0.0
		hero.hp = hero.max_hp
		hero._enter_block()
		var edge := _monster_hit(monster, hero)
		edge.source_pos = hero.global_position + hero.forward().rotated(Vector3.UP, deg_to_rad(off))
		var want: StringName = &"blocked" if absf(off) < half else &"hit"
		r = hero.receive_hit(edge)
		_check(r == want, "blocking, hit from %+.0f deg off the facing = %s (%s)" % [off, want, r])
	await _seconds(t.hero_hurt_iframes + 0.1)
	hero._iframes = 0.0
	hero._enter_block()
	await _frames(3)
	hero.facing_yaw = PI  # face away from the monster
	await _frames(2)
	var hp_before := hero.hp
	r = hero.receive_hit(_monster_hit(monster, hero))
	_check(r == &"hit" and is_equal_approx(hero.hp, hp_before - 5.0), "block does not cover the back (%s)" % r)
	_check(hero.state == Hero.State.HURT, "unblocked hit = hurt state")
	r = hero.receive_hit(_monster_hit(monster, hero))
	_check(r == &"evaded", "i-frames after being hurt prevent stun-lock (%s)" % r)
	Input.action_release(&"block")

	# --- removed moves stay removed
	for a in ["skill_1", "skill_2", "skill_3"]:
		_check_once(not InputMap.has_action(a), "no Q/E/R skill inputs")
	_check(not ("mp" in hero) and not ("skill_slot" in hero), "no mana or skills on the hero")
	_check(not Monster.State.has("STUNNED"), "monster has no stunned state (no perfect block)")

	# --- monster death and respawn
	await _place(hero, monster, cam)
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
	# --- Movement Lab
	var lab := get_tree().get_first_node_in_group("movement_lab")
	_check(lab != null, "Movement Lab exists (F1)")
	if lab:
		lab.toggle()
		_check(lab.visible and hero.mouse_locked and monster.passive, "Lab open: panel shown, mouse ignored by the hero, monster passive")
		var txt: String = lab.values_text()
		_check(txt.contains("move_speed = %.2f" % t.move_speed) and txt.contains("jog_blend"), "Lab copy text lists the values")
		_check(txt.contains("attack_set") and txt.contains("sword_combo") and txt.contains("hero_block_clip"), "Lab copy text includes the combat values")
		var idle_ob: OptionButton = lab._pickers.get("hero_combat_idle_clip")
		var idle_items := []
		if idle_ob:
			for i in idle_ob.item_count:
				idle_items.append(idle_ob.get_item_text(i))
		var idle_shown := idle_ob.get_item_text(idle_ob.selected) if idle_ob and idle_ob.selected >= 0 else ""
		_check(idle_items.has("combat_idle") and idle_shown == t.hero_combat_idle_clip,
				"Lab combat idle picker offers combat_idle and shows the current clip ('%s')" % idle_shown)
		lab.toggle()
		_check(not lab.visible and not hero.mouse_locked, "Lab closed: back to normal")


## Exact hitboxes. A dry swing (nothing in range) records where the blade really goes;
## then targets are placed just inside it, just past it, behind, and on the side the
## swing never covers. The monster's collision is off so every swing lunges the same.
func _hitbox_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var t := Game.tuning
	var assist := t.aim_assist_deg
	t.aim_assist_deg = 0.0  # the swing must not turn toward the target
	var mon_r: float = monster.hurt_capsule()[2]
	monster.collision_layer = 0
	var eq := Game.Equipment
	var sword_reach := [0.0, 0.0, 0.0]  # per hit: the same lunge as the pike's hit
	for job: Array in [["sword", 0], ["sword", 1], ["sword", 2], ["unarmed", 0], ["unarmed", 1], ["pike", 0], ["pike", 1], ["pike", 2]]:
		var i: int = job[1]
		# the pike is a weapon set too: its thrusts with the pike equipped
		Game.arena_gear.equip(eq.PIKE if job[0] == "pike" else eq.SWORD)
		hero._sync_weapons()
		t.attack_set = "sword" if job[0] == "pike" else job[0]
		hero.apply_anim_choices()
		hero.combo_index = i  # the hit shape follows the punching hand of this entry
		var blade_r: float = hero.hit_shape()[2]
		var cname := String(hero.combo_entries()[i])
		var c := hero.visual.clip(StringName(cname))
		print("[autotest] %s measured: hit %.3f-%.3f s of clip, reach %.2f m, arc %.0f deg centred %+.0f, height %.2f m" % [
			cname, c.get("hit_start", 0.0), c.get("hit_end", 0.0), c.get("reach", 0.0), c.get("arc_deg", 0.0),
			c.get("arc_center_deg", 0.0), c.get("height", 0.0)])
		# dry run: monster far behind
		var tips := await _hero_swing(hero, monster, cam, i, Vector3(0, 0, 4.5))
		var far := Vector3.ZERO
		var sectors := {}
		for p in tips:
			var f := Vector2(p.x, p.z)
			if f.length() > Vector2(far.x, far.z).length():
				far = p
			var sec := int(round(rad_to_deg(atan2(-p.x, -p.z)) / 10.0)) * 10
			sectors[sec] = maxf(sectors.get(sec, 0.0), f.length())
		var reach := Vector2(far.x, far.z).length()
		var dir := Vector3(far.x, 0, far.z).normalized()
		_at_y = far.y
		# the capsule's horizontal radius at the tip's height (narrower on its rounded ends)
		var mon_cap: Array = monster.hurt_capsule()
		var mr := _radius_at(mon_cap, far.y, mon_r)
		var path := ""
		for p in tips:
			path += " [%+.0f deg %.2f m y%.2f]" % [rad_to_deg(atan2(-p.x, -p.z)), Vector2(p.x, p.z).length(), p.y]
		print("[autotest]   tip path:%s" % path)
		print("[autotest] %s in game: tip reaches %.2f m from the start (lunge included) at %+.0f deg; %d blade poses" % [
			cname, reach, rad_to_deg(atan2(-dir.x, -dir.z)), tips.size()])
		if job[0] == "sword":
			sword_reach[i] = reach
		elif job[0] == "pike":
			# the point of the pike: it reaches past the sword's cut, in a narrow line
			_check(reach >= float(sword_reach[i]) + 0.15 and float(c.get("arc_deg", 360.0)) < 45.0,
					"%s reaches %.2f m, past sword hit %d's %.2f m, in a narrow %.0f deg line" % [cname, reach, i + 1, sword_reach[i], c.get("arc_deg", 0.0)])
		# just inside the tip's reach -> hit
		var hit_in := await _hero_swing_hits(hero, monster, cam, i, dir * (reach + blade_r + mr - 0.12))
		_check(hit_in, "%s hits a body 0.12 m inside the reach" % cname)
		if job[0] == "pike" or (job[0] == "sword" and i == 2):
			# how many times one swing hits a body in easy reach: the pike's piercing stretch
			# stabs 3 times (only the last a finisher that knocks back), everything else once
			var log := await _hero_swing_log(hero, monster, cam, i, dir * (reach * 0.8))
			var want := 3 if cname == "pk_thrust3" else 1
			var fin := log.map(func(h: Dictionary) -> bool: return h.finisher)
			var ok := log.size() == want
			if want == 3 and ok:
				ok = fin == [false, false, true] and float(log[0].knockback) == 0.0 and float(log[2].knockback) > 0.0
			_check(ok, "%s lands %d hit(s) in one swing (got %d, finisher %s)" % [cname, want, log.size(), fin])
		# just past it -> miss
		# the reach above is the farthest tip *sample*; a fast tip (the chop: ~0.23 m a tick)
		# can pass a little further between samples, so "past" allows 0.18 m
		var hit_out := await _hero_swing_hits(hero, monster, cam, i, dir * (reach + blade_r + mr + 0.18))
		_check(not hit_out, "%s misses a body 0.18 m past the reach" % cname)
		# behind the hero -> miss
		var back := Vector3(0, 0, 1)
		var back_reach: float = maxf(sectors.get(180, 0.0), sectors.get(-180, 0.0))
		var hit_back := await _hero_swing_hits(hero, monster, cam, i, back * maxf(back_reach + blade_r + mon_r + 0.12, 0.9))
		_check(not hit_back, "%s misses a body behind the hero" % cname)
		# the side the swing covers least, at a distance the front WOULD be hit
		var side_ang := 90 if sectors.get(90, 0.0) <= sectors.get(-90, 0.0) else -90
		var side_reach: float = sectors.get(side_ang, 0.0)
		var d := reach + blade_r + mr - 0.12
		if side_reach + blade_r + mon_r + 0.1 < d:
			var side := Vector3(-sin(deg_to_rad(side_ang)), 0, -cos(deg_to_rad(side_ang)))
			var hit_side := await _hero_swing_hits(hero, monster, cam, i, side * d)
			_check(not hit_side, "%s misses at the same distance on its %s side (only reaches %.2f m there)" % [
				cname, "left" if side_ang > 0 else "right", side_reach])
		else:
			print("[autotest] %s sweeps both sides to full reach; side check not applicable" % cname)
	Game.arena_gear.equip(eq.SWORD)
	hero._sync_weapons()
	t.attack_set = "sword"
	hero.apply_anim_choices()
	monster.set_physics_process(true)
	monster.collision_layer = 4

	# --- monster swipe: dry run with the hero far in front
	var turn := t.monster_windup_turn_deg
	t.monster_windup_turn_deg = 0.0
	hero.solid_body = false
	var hand_r := float(AssetConfig.get_value("monster", "hand_hitbox_radius", 0.12))
	var hero_r: float = hero.hurt_capsule()[2]
	var hand_tips := await _monster_swipe(hero, monster, cam, Vector3(0, 0, -5.0))
	print("[autotest]   monster travelled %.2f m during the swipe (lunge %.2f)" % [CombatMath.flat(monster.global_position).length(), t.monster_lunge_distance])
	var mfar := Vector3.ZERO
	for p in hand_tips:
		if Vector2(p.x, p.z).length() > Vector2(mfar.x, mfar.z).length():
			mfar = p
	var mreach := Vector2(mfar.x, mfar.z).length()
	var mpath := ""
	for p in hand_tips:
		mpath += " [%+.0f deg %.2f m y%.2f]" % [rad_to_deg(atan2(-p.x, -p.z)), Vector2(p.x, p.z).length(), p.y]
	print("[autotest]   hand path:%s" % mpath)
	var hc: Array = hero.hurt_capsule()
	print("[autotest]   hero capsule %s -> %s r %.2f (origin %s)" % [hc[0], hc[1], hc[2], hero.global_position])
	var mcap: Array = monster.hurt_capsule()
	print("[autotest]   monster capsule %s -> %s r %.2f (origin %s)" % [mcap[0], mcap[1], mcap[2], monster.global_position])
	var mdir := Vector3(mfar.x, 0, mfar.z).normalized()
	var mc := monster.visual.clip(&"attack")
	print("[autotest] monster swipe measured: hit %.3f-%.3f s, hand reach %.2f m + lunge; in game the hand reaches %.2f m from the start at %+.0f deg" % [
		mc.get("hit_start", 0.0), mc.get("hit_end", 0.0), mc.get("reach", 0.0), mreach, rad_to_deg(atan2(-mdir.x, -mdir.z))])
	var res := await _monster_swipe_result(hero, monster, cam, mdir * (mreach + hand_r + hero_r - 0.12), false)
	_check(res == &"hit", "monster swipe hits an idle hero 0.12 m inside the hand's reach (%s)" % res)
	res = await _monster_swipe_result(hero, monster, cam, mdir * (mreach + hand_r + hero_r + 0.3), false)
	_check(res == &"", "monster swipe misses a hero 0.3 m past the hand's reach (%s)" % res)
	res = await _monster_swipe_result(hero, monster, cam, mdir * (mreach + hand_r + hero_r - 0.12), true)
	_check(res != &"hit", "monster swipe misses a dashing hero (%s)" % res)
	var tele_reach: float = (monster.telegraph.material_override as ShaderMaterial).get_shader_parameter("reach")
	_check(tele_reach >= mreach + hand_r + hero_r - 0.03 and tele_reach <= mreach + hand_r + hero_r + 0.1,
			"floor warning matches the real swipe (warning %.2f m = hand %.2f + hand radius %.2f + body %.2f)" % [tele_reach, mreach, hand_r, hero_r])
	_check(monster.attack_range() < mreach + hand_r + hero_r, "monster only swings when it can connect (range %.2f m)" % monster.attack_range())
	# --- the shield blocks only what touches it: the same swipe at a blocking hero
	var bpos := mdir * (mreach + hand_r + hero_r - 0.12)
	res = await _monster_swipe_block(hero, monster, cam, bpos, 0.0)
	_check(res == &"blocked", "blocking hero facing the swipe: it meets the shield and is blocked (%s)" % res)
	for deg: float in [45.0, -45.0]:
		res = await _monster_swipe_block(hero, monster, cam, bpos, deg)
		_check(res == &"blocked", "blocking hero turned %+.0f deg from the swipe: inside the block arc, blocked (%s)" % [deg, res])
	res = await _monster_swipe_block(hero, monster, cam, bpos, 100.0)
	_check(res == &"hit", "blocking hero turned 100 deg from the swipe: outside the block arc, hit (%s)" % res)
	res = await _monster_swipe_block(hero, monster, cam, mdir * (mreach + hand_r + hero_r - 0.3), 180.0)
	_check(res == &"hit", "blocking hero with its back to the swipe: hit (%s)" % res)
	t.monster_windup_turn_deg = turn
	hero.solid_body = true
	t.aim_assist_deg = assist
	monster.passive = true


## Plays slash i from the origin facing -Z with the monster at `mon_pos`.
## Returns every blade tip position of the hit window.
func _hero_swing(hero: Hero, monster: Monster, cam: Camera3D, i: int, mon_pos: Vector3) -> PackedVector3Array:
	await _place_for_swing(hero, monster, cam, mon_pos)
	hero._start_attack(i)
	await _until_attack_done(hero)
	var tips := PackedVector3Array()
	for k in hero.debug_sweep.size() / 2:
		tips.append(hero.debug_sweep[k * 2 + 1])
	return tips


## Every hit one swing lands (HitInfo snapshots), in order.
func _hero_swing_log(hero: Hero, monster: Monster, cam: Camera3D, i: int, mon_pos: Vector3) -> Array:
	await _place_for_swing(hero, monster, cam, mon_pos)
	monster.hp = monster.max_hp
	var log := []
	var n0 := hero.combo_count
	hero._start_attack(i)
	for k in 3 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if hero.combo_count > n0:
			n0 = hero.combo_count
			log.append(hero.last_hit_dealt.duplicate())
		if hero.state != Hero.State.ATTACK:
			break
	hero.aim_override_on = false
	TimeManager.clear_all()
	return log


func _hero_swing_hits(hero: Hero, monster: Monster, cam: Camera3D, i: int, mon_pos: Vector3) -> bool:
	await _place_for_swing(hero, monster, cam, mon_pos)
	var hp0 := monster.hp
	hero._start_attack(i)
	await _until_attack_done(hero)
	return monster.hp < hp0


func _place_for_swing(hero: Hero, monster: Monster, cam: Camera3D, mon_pos: Vector3) -> void:
	await _place(hero, monster, cam)
	hero.global_position = Vector3.ZERO
	hero.reset_physics_interpolation()
	monster.global_position = mon_pos
	monster.facing_yaw = Hero.yaw_of(-mon_pos) if mon_pos.length() > 0.01 else 0.0
	monster.reset_physics_interpolation()
	monster._stagger_immune = 0.0
	monster.set_physics_process(false)  # stays exactly where it was placed
	hero.aim_override_on = true
	hero.aim_override = Vector3(0, 0, -3)
	await _frames(4)
	# put the body capsule's axis (at blade height) on the target point, not the origin
	if mon_pos.length() > 0.01:
		monster.global_position += mon_pos - _axis_at(monster.hurt_capsule(), _at_y)
		monster.reset_physics_interpolation()
		await _frames(2)


var _at_y := 0.85


## Horizontal radius of a capsule at height y (its ends are half-spheres).
func _radius_at(cap: Array, y: float, r: float) -> float:
	var lo: float = minf((cap[0] as Vector3).y, (cap[1] as Vector3).y)
	var hi: float = maxf((cap[0] as Vector3).y, (cap[1] as Vector3).y)
	var dy := lo - y if y < lo else (y - hi if y > hi else 0.0)
	return sqrt(maxf(r * r - dy * dy, 0.0))


## Point on a capsule's axis at height y, flattened to the floor.
func _axis_at(cap: Array, y: float) -> Vector3:
	var a: Vector3 = cap[0]
	var b: Vector3 = cap[1]
	var u := clampf((y - a.y) / maxf(b.y - a.y, 0.001), 0.0, 1.0)
	var p := a.lerp(b, u)
	return Vector3(p.x, 0, p.z)


## The sword combo's poses (slash redesign, playtest spec item 2): every cut leaves from
## the combat idle and comes back to it, each cut starts where the one before chains, the
## blade never drops below the hips or passes through the shield; with a move key held
## the combo still chains and leaves at move_cancel (D36); a roll puts the sword away.
func _sword_pose_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var t := Game.tuning
	t.attack_set = "sword"
	hero.apply_anim_choices()
	await _place(hero, monster, cam)
	var vis := hero.visual
	var ap := vis.anim_player
	var inv := hero.global_transform.affine_inverse()
	vis.set_weapon_drawn(true)
	vis.tree.active = false
	ap.active = true
	_combo_pose_checks(hero, vis, inv, "sword")
	var sword_total := hero.attack_times(0)[1] + hero.attack_times(1)[1] + hero.attack_times(2)[3]
	# the pike (a second weapon, equipped on the I screen): its own three thrusts, the same rules,
	# and its butt (0.36 m behind the hand) stays off the floor and out of the head
	var eq := Game.Equipment
	Game.arena_gear.equip(eq.PIKE)
	hero._sync_weapons()
	_check(vis.weapon_section == &"prop_pike" and hero.is_pike() and Array(hero.combo_entries()) == ["pk_thrust1", "pk_thrust2", "pk_thrust3"],
			"with the pike equipped the combo is its three thrusts (%s)" % [hero.combo_entries()])
	# a bit heavier than the sword, not sluggish: every thrust has a draw before it lands
	# (0.15 s or more after the click), and the combo is longer than the sword's (read above,
	# sword equipped) but under one and a half times it
	var pike_times := [hero.attack_times(0), hero.attack_times(1), hero.attack_times(2)]
	var pike_total: float = pike_times[0][1] + pike_times[1][1] + pike_times[2][3]
	_check(pike_times.all(func(a: PackedFloat32Array) -> bool: return a[0] >= 0.15) and pike_total > sword_total
			and pike_total < sword_total * 1.5,
			"the pike thrusts land %.2f / %.2f / %.2f s after the click; its combo takes %.2f s (the sword's %.2f s)" % [
			pike_times[0][0], pike_times[1][0], pike_times[2][0], pike_total, sword_total])
	_combo_pose_checks(hero, vis, inv, "pike")
	# three different moves: hit 1 a level jab from the hip, hit 2 a high thrust angled down
	var jab := _sword_pose(vis, inv, "pike_thrust1", float(vis.clip(hero.combo_entries()[0]).impact))
	var over := _sword_pose(vis, inv, "pike_thrust2", float(vis.clip(hero.combo_entries()[1]).impact))
	var pitch := func(p: Dictionary) -> float: return rad_to_deg(asin(clampf((p.blade as Vector3).y, -1.0, 1.0)))
	_check(absf(pitch.call(jab)) <= 8.0 and pitch.call(over) <= -8.0 and (over.hand as Vector3).y >= (jab.hand as Vector3).y + 0.08,
			"pike hit 1 is a level jab (pitch %+.0f deg), hit 2 a high thrust angled down (pitch %+.0f deg, hand %.2f m higher)" % [
			pitch.call(jab), pitch.call(over), (over.hand as Vector3).y - (jab.hand as Vector3).y])
	var lowb := INF
	var headb := INF
	_check(hero.combat_idle_clip() == "pike_guard", "with the pike the combat idle is the pike guard (%s)" % hero.combat_idle_clip())
	var il := ap.get_animation(hero.combat_idle_clip()).length
	var ct := 0.0
	var worst := 0.0
	while ct <= il + 0.0001:
		var p := _sword_pose(vis, inv, hero.combat_idle_clip(), ct)
		# a lancer's guard: the pike level and pointing ahead (actor space: ahead is +Z)
		worst = maxf(worst, rad_to_deg((p.blade as Vector3).angle_to(Vector3(0, 0, 1))))
		lowb = minf(lowb, minf((p.tip as Vector3).y, (p.butt as Vector3).y))
		headb = minf(headb, p.head)
		ct += 1.0 / 30.0
	_check(worst <= 15.0, "pike guard: the pike points ahead the whole loop (at most %.0f deg off)" % worst)
	_check(lowb >= 0.05 and headb > 0.0, "pike: the combat idle keeps both ends off the floor (lowest %.2f m) and clear of the head (%.3f m)" % [lowb, headb])
	Game.arena_gear.equip(eq.SWORD)
	hero._sync_weapons()
	_check(vis.weapon_section == &"prop_sword" and not hero.is_pike(), "the sword is back in the hand after the pike")
	ap.speed_scale = 1.0
	ap.stop()
	ap.active = false
	vis.tree.active = true
	await _frames(2)
	await _sword_pose_moves(hero, cam, monster, vis, t)


## The pose rules for the equipped weapon's combo (sword cuts or pike thrusts): every hit
## leaves from the combat idle and comes back to it, starts where the one before chains,
## stays clear of the shield and keeps the tip (and the pike's butt) off the floor.
func _combo_pose_checks(hero: Hero, vis: CharacterVisual, inv: Transform3D, weapon: String) -> void:
	var t := Game.tuning
	var ap := vis.anim_player
	var idle := _sword_pose(vis, inv, hero.combat_idle_clip(), 0.0)
	var prev := {}
	for i in 3:
		var entry := hero.combo_entries()[i]
		var c := vis.clip(entry)
		var clip_name := String(c.clip)
		var length := ap.get_animation(clip_name).length
		var first := _sword_pose(vis, inv, clip_name, 0.0)
		var want: Dictionary = idle if i == 0 else prev
		var off := rad_to_deg((first.blade as Vector3).angle_to(want.blade))
		var dh := (first.hand as Vector3).distance_to(want.hand)
		_check(off < 6.0 and dh < 0.02, "%s starts %s (blade %.1f deg, hand %.3f m off)" % [
				entry, "from the combat idle" if i == 0 else "where hit %d chains" % i, off, dh])
		# ...and so do the arms and the shield: a two-edged blade looks the same held either
		# way round, so the checks above missed a hand or forearm half a turn off at a join
		var arm := _arm_off(first, want)
		var ds := (first.shield as Vector3).distance_to(want.shield)
		_check(arm[0] < 5.0 and ds < 0.02, "%s starts with the arms and shield %s (%s %.1f deg, shield %.3f m off)" % [
				entry, "of the combat idle" if i == 0 else "where hit %d chains" % i, arm[1], arm[0], ds])
		var last := _sword_pose(vis, inv, clip_name, length)
		off = rad_to_deg((last.blade as Vector3).angle_to(idle.blade))
		dh = (last.hand as Vector3).distance_to(idle.hand)
		_check(off < 6.0 and dh < 0.02, "%s ends in the combat idle (blade %.1f deg, hand %.3f m off)" % [entry, off, dh])
		arm = _arm_off(last, idle)
		ds = (last.shield as Vector3).distance_to(idle.shield)
		_check(arm[0] < 5.0 and ds < 0.02, "%s ends with the arms and shield of the combat idle (%s %.1f deg, shield %.3f m off)" % [
				entry, arm[1], arm[0], ds])
		var gap := INF
		var gap_t := 0.0
		var low := INF
		var low_t := 0.0
		var ct := 0.0
		var lowb := INF
		var headb := INF
		while ct <= length + 0.0001:
			var p := _sword_pose(vis, inv, clip_name, ct)
			lowb = minf(lowb, (p.butt as Vector3).y)
			headb = minf(headb, p.head)
			if float(p.gap) < gap:
				gap = p.gap
				gap_t = ct
			if (p.tip as Vector3).y < low:
				low = (p.tip as Vector3).y
				low_t = ct
			ct += 1.0 / 60.0
		_check(gap >= 0.04, "%s: the %s stays clear of the shield (closest %.3f m at %.2f s)" % [entry, weapon, gap, gap_t])
		# Astra brief 01: the cuts finish low (a real downward strike), so the floor is 5 cm, not the hips (0.4 m)
		_check(low >= 0.05, "%s: the blade tip never reaches the floor (lowest %.2f m at %.2f s)" % [entry, low, low_t])
		if weapon == "pike":
			# a real thrust: the pike slides along its own line while it can hit (no sweep)
			var turn := 0.0
			var at := _sword_pose(vis, inv, clip_name, float(c.get("impact", 0.0)))
			var ht := float(c.get("hit_start", 0.0))
			while ht <= float(c.get("hit_end", 0.0)) + 0.0001:
				turn = maxf(turn, rad_to_deg((_sword_pose(vis, inv, clip_name, ht).blade as Vector3).angle_to(at.blade)))
				ht += 1.0 / 60.0
			_check(turn <= 3.0 and float(c.get("arc_deg", 360.0)) <= 10.0,  # 10 = the measurer's floor
					"%s: a straight thrust (the pike turns %.1f deg while it can hit; arc %.0f deg)" % [entry, turn, c.get("arc_deg", 0.0)])
			_check(lowb >= 0.05 and headb > 0.0, "%s: the pike's butt stays off the floor (lowest %.2f m) and out of the head (%.3f m)" % [
					entry, lowb, headb])
		prev = _sword_pose(vis, inv, clip_name, float(c.get("chain", length)))


## The combo with a move key held (D36) and the roll's sword tuck (after the pose checks).
func _sword_pose_moves(hero: Hero, cam: Camera3D, monster: Monster, vis: CharacterVisual, t: CombatTuning) -> void:
	# --- D36: with a move key held, a late click still chains (between chain and
	# move_cancel) and the last hit leaves for movement at move_cancel, not at its end
	await _place(hero, monster, cam)
	monster.global_position = Vector3(3.5, 0, 3.5)
	monster.reset_physics_interpolation()
	Input.action_press(&"move_up")
	await _tap(&"attack")
	var seen := {}
	var left_at := -1.0
	var tapped := {}
	for k in 3 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if hero.state != Hero.State.ATTACK:
			break
		var i := hero.combo_index
		seen[i] = true
		left_at = hero.state_time
		var at := hero.attack_times(i)
		if i < 2 and not tapped.has(i) and hero.state_time >= at[1] + 0.04:
			tapped[i] = true
			await _tap(&"attack")
	Input.action_release(&"move_up")
	var mc := hero.attack_times(2)
	_check(seen.size() == 3, "move key held: late clicks still chain hits 1-2-3 (saw %s)" % [seen.keys()])
	_check(hero.state == Hero.State.MOVE and absf(left_at - mc[2]) < 0.04 and mc[2] < mc[3] - 0.03,
			"move key held: hit 3 leaves for movement at move_cancel %.2f s (left at %.2f, end %.2f)" % [mc[2], left_at, mc[3]])
	await _seconds(0.3)

	# --- the roll curls the body up: the sword goes on the back for it, then back in hand
	await _place(hero, monster, cam)
	monster.global_position = Vector3(3.5, 0, 3.5)
	monster.reset_physics_interpolation()
	hero.enter_combat()
	await _frames(3)
	var drawn_before := vis.weapon_drawn
	await _tap(&"dash")
	var tucked := hero.state == Hero.State.DASH and not vis.weapon_drawn
	while hero.state == Hero.State.DASH:
		await get_tree().physics_frame
		if hero.state == Hero.State.DASH and vis.weapon_drawn:
			tucked = false
	await get_tree().physics_frame
	var waited := not vis.weapon_drawn  # back in the hand a moment after the roll, not at once
	await _seconds(Hero.ROLL_REDRAW_DELAY + 0.05)
	_check(drawn_before and tucked and waited and hero.in_combat() and vis.weapon_drawn,
			"a roll puts the drawn sword on the back and back in the hand %.2f s after (drawn %s, tucked %s, waited %s, after %s)" % [
			Hero.ROLL_REDRAW_DELAY, drawn_before, tucked, waited, vis.weapon_drawn])
	await _seconds(t.dash_cooldown + 0.1)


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


const ARM_BONES := ["RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"]


## The arm bone that turns most between two poses of _sword_pose: [degrees, bone name].
func _arm_off(p: Dictionary, q: Dictionary) -> Array:
	var worst := [0.0, "arms"]
	for n: String in ARM_BONES:
		var d := rad_to_deg((p.arms[n] as Quaternion).angle_to(q.arms[n]))
		if d > float(worst[0]):
			worst = [d, n]
	return worst


func _until_attack_done(hero: Hero) -> void:
	for k in 2 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if hero.state != Hero.State.ATTACK:
			break
	hero.aim_override_on = false
	TimeManager.clear_all()


## Monster at the origin facing -Z swipes once; hero at `hero_pos`. Returns hand tips.
func _monster_swipe(hero: Hero, monster: Monster, cam: Camera3D, hero_pos: Vector3) -> PackedVector3Array:
	await _start_swipe(hero, monster, cam, hero_pos)
	await _until_swipe_done(monster)
	var tips := PackedVector3Array()
	for k in monster.debug_sweep.size() / 2:
		tips.append(monster.debug_sweep[k * 2 + 1])
	return tips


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


## Monster swipe at a hero holding block, turned `turn_deg` from facing the monster
## (+ = to the hero's left, so its right side, away from the shield, faces the swipe).
func _monster_swipe_block(hero: Hero, monster: Monster, cam: Camera3D, hero_pos: Vector3, turn_deg: float) -> StringName:
	var results: Array[StringName] = []
	var cb := func(r: StringName) -> void: results.append(r)
	monster.attack_landed.connect(cb)
	await _start_swipe(hero, monster, cam, hero_pos)
	var face := (-hero_pos).normalized().rotated(Vector3.UP, deg_to_rad(turn_deg))
	hero.facing_yaw = Hero.yaw_of(face)
	hero.aim_override_on = true
	hero.aim_override = hero.global_position + face * 2.0
	hero._enter_block()
	Input.action_press(&"block")
	for k in 3 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if monster.state == Monster.State.ATTACK:
			break
	var seen := {}
	for k in 5 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		seen[Monster.State.keys()[monster.state]] = true
		if monster.state == Monster.State.RECOVERY or monster.state == Monster.State.CHASE:
			break
	TimeManager.clear_all()
	print("[autotest]   swipe at a blocking hero turned %+.0f deg: %s (monster went %s)" % [turn_deg, results, seen.keys()])
	Input.action_release(&"block")
	hero.aim_override_on = false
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
	await _frames(3)
	if hero_pos.length() < 4.0:  # body capsule axis at hand height on the target point
		hero.global_position += hero_pos - _axis_at(hero.hurt_capsule(), 0.6)
		hero.reset_physics_interpolation()
		await _frames(2)
	monster.facing_yaw = 0.0  # it may have turned toward the hero while idle
	monster.rotation.y = 0.0
	monster._set_state(Monster.State.WINDUP)


func _until_swipe_done(monster: Monster) -> void:
	for k in 5 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if monster.state == Monster.State.RECOVERY or monster.state == Monster.State.CHASE:
			break
	TimeManager.clear_all()


func _ai_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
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


var _once := {}
## QA regression: the planted foot stays put while running / chasing (the gait clips play
## at the rate their measured ref speeds give; it skated at 1.2-1.4 m/s before).
## Roll / block / set-switch / combat-jog feel (revision 4).
func _feel_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	if monster == null:
		return
	var t := Game.tuning
	var tick := 1.0 / Engine.physics_ticks_per_second
	# --- rolling through a standing monster never pushes it
	await _place(hero, monster, cam)
	monster.passive = true
	hero.global_position = Vector3(0, 0, 0.7)
	monster.global_position = Vector3(0, 0, 0)
	hero.reset_physics_interpolation()
	monster.reset_physics_interpolation()
	await _frames(2)
	var m0 := monster.global_position
	await _tap(&"dash")
	await _seconds(t.dash_duration + t.dash_recovery + 0.4)
	var push := CombatMath.flat(monster.global_position - m0).length()
	_check(push < 0.01, "a roll through a standing monster doesn't push it (moved %.3f m; 1.52 before)" % push)
	_check(hero.global_position.z < -0.5, "the hero comes out on the far side (z %.2f)" % hero.global_position.z)
	await _seconds(t.dash_cooldown)
	# --- ... nor a chasing one (no step faster than its own walk)
	await _place(hero, monster, cam)
	hero.global_position = Vector3(0, 0, 1.2)
	monster.global_position = Vector3(0, 0, -0.9)  # walks toward the hero as it rolls in
	hero.reset_physics_interpolation()
	monster.reset_physics_interpolation()
	monster.passive = false
	monster._attack_cd = 99.0
	monster._set_state(Monster.State.CHASE)
	await _frames(1)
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
	await _seconds(t.dash_cooldown)
	# --- a roll that ends inside the monster eases the hero out (no snap), monster stays
	await _place(hero, monster, cam)
	monster.passive = true
	hero.global_position = Vector3(0, 0, 1.5)
	monster.global_position = Vector3(0, 0, 0)
	hero.reset_physics_interpolation()
	monster.reset_physics_interpolation()
	await _frames(2)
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
	await _seconds(t.dash_cooldown)
	# --- an attack pressed mid-roll waits: full roll, then the swing
	await _place(hero, monster, cam)
	monster.global_position = Vector3(3, 0, 3)
	monster.reset_physics_interpolation()
	await _frames(2)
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
	# --- block means standing still, and a blocked hit doesn't slide the hero
	await _place(hero, monster, cam)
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
	# --- Q is Crescent, no longer a sword / fists switch; [ ] change the move speed
	await _place(hero, monster, cam)
	_press_key(KEY_Q)
	_check(t.attack_set == "sword" and not Game.has_method("_switch_attack_set") and not Game.has_method("_cycle_gear"),
			"Q and F10 no longer switch the attack set or the gear")
	var sp0 := t.move_speed
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_BRACKETLEFT
	ev.pressed = true
	Game._unhandled_input(ev)
	var sp1 := t.move_speed
	ev.physical_keycode = KEY_BRACKETRIGHT
	Game._unhandled_input(ev)
	_check(absf(sp1 - (sp0 - 0.1)) < 0.01 and absf(t.move_speed - sp0) < 0.01, "[ and ] change the move speed (%.2f -> %.2f -> %.2f)" % [sp0, sp1, t.move_speed])
	# --- combat jog: the sword hand stays out in front (it swung to the hip before)
	if hero.visual.has_anims():
		await _place(hero, monster, cam)
		monster.global_position = Vector3(3.5, 0, -3.5)
		monster.reset_physics_interpolation()
		hero.global_position = Vector3(2, 0, 2)
		hero.reset_physics_interpolation()
		hero.enter_combat()
		hero.combat_time = 20.0
		Input.action_press(&"move_left")
		await _seconds(0.6)
		var fwd_min := 9.0
		for n in 90:
			await get_tree().physics_frame
			var hand := hero.global_transform.affine_inverse() * hero.visual.bone_world("RightHand")
			fwd_min = minf(fwd_min, -hand.z)
		Input.action_release(&"move_left")
		# Astra brief 01 moved the grip 8.5 cm back, beside the belt: still in front of the body, not at the hip (-0.10)
		_check(fwd_min > 0.03, "combat jog: the sword hand stays in front (closest %.2f m forward; -0.10 before)" % fwd_min)
		hero.combat_time = 0.0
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

	var keys := get_tree().get_first_node_in_group("controls_panel")
	_check(keys != null and not keys.visible, "the controls panel exists and starts closed")
	await _send_key(KEY_H)
	_check(keys.visible, "H opens the controls panel")
	var titles := []
	for g: Array in keys.groups():
		titles.append(g[0])
	_check(titles == ["MOVEMENT", "COMBAT", "GAME", "DEBUG / ARENA"], "controls are grouped: %s" % [titles])
	await _send_key(KEY_H)
	_check(not keys.visible, "H closes it again")

	# --- spawner: T opens it, pick a type and a count, spawn, cap, clear
	await _send_key(KEY_T)
	_check(spawner.visible, "T opens the spawner")
	await _send_key(KEY_2)
	_check(spawner.kind_index == 1, "2 picks the Caster")
	spawner.set_count(3)
	var made: int = spawner.spawn()
	await _frames(3)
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
	await _frames(3)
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
	await _frames(3)
	for i in spawner.KINDS.size():
		spawner.set_mix(i, 0)
	await _send_key(KEY_T)
	_check(not spawner.visible and not Game.is_mouse_locked(), "T closes it and frees the mouse")
	await _arena_skill_tests(hero, cam)


## The arena is the full QA room: Crescent (Q) and Shield Counter (E) work here too, and the
## Counter window is tunable (F3 "Counter window", default 1.8 s: 1.5 s before the playtest).
func _arena_skill_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var t := Game.tuning
	var panel := get_tree().get_first_node_in_group("arena_stats_panel")
	t.attack_set = "sword"
	hero.apply_anim_choices()
	_check(not Game.crossing and hero.reserve != null and hero.get_node_or_null("CrescentWave") == null and hero.visual.has_clip(&"spin"),
			"the arena hero has MP and Spin Sweep, no wave")
	_check(is_equal_approx(t.counter_window_time, 1.8) and is_equal_approx(hero.counter_window_time(), 1.8),
			"the Counter window defaults to 1.8 s (%.2f)" % hero.counter_window_time())
	# --- Astra brief 02 timing: 10% slower cuts, later Crescent release, slower wave
	var cuts := [hero.visual.clip(&"sw_cut1"), hero.visual.clip(&"sw_cut2"), hero.visual.clip(&"sw_cut3")]
	_check(is_equal_approx(float(cuts[0].chain), 0.33) and is_equal_approx(float(cuts[1].chain), 0.33)
			and is_equal_approx(float(cuts[2].chain), 0.484) and is_equal_approx(float(cuts[2].end), 0.66)
			and is_equal_approx(float(cuts[0].end), 0.495),
			"sword cuts chain at 0.33 / 0.33 / 0.484 s: the queued combo ends at 1.32 s")
	var spin := hero.visual.clip(&"spin")
	_check(is_equal_approx(float(spin.impact), 11.0/60.0) and is_equal_approx(float(spin.end), 47.0/60.0)
			and is_equal_approx(float(hero.visual.clip(&"counter").impact), 31.0/60.0),
			"Q starts on frame 11 and E lands on frame 31")
	_check(String(hero.visual.clip(&"punch1").clip) == "right_straight" and String(hero.visual.clip(&"punch_left").clip) == "left_jab"
			and hero.visual.has_clip(&"punch1") and hero.visual.has_clip(&"punch_left"),
			"the fists' combo is the hand-made right straight and left jab")
	_check(float(hero.visual.clip(&"counter").end) <= hero.counter_window_time(),
			"the Counter (%.2f s) fits inside its 1.8 s window" % float(hero.visual.clip(&"counter").end))
	# --- Q can hit a nearby enemy directly behind the hero
	await _place(hero, monster, cam)
	monster.passive = true
	monster.global_position = Vector3(0, 0, 1.25)
	monster.reset_physics_interpolation()
	hero.aim_override_on = true
	hero.aim_override = Vector3(0, 0, -2.5)
	hero.crescent_cd = 0.0
	hero.reserve.mp = Hero.MP_MAX
	var hp0 := monster.hp
	Input.action_press(&"crescent")
	await _ticks(2)
	Input.action_release(&"crescent")
	var cast := hero.state == Hero.State.CRESCENT
	await _seconds(1.0)
	_check(cast and monster.hp < hp0 and hero.reserve.mp < Hero.MP_MAX,
			"Q casts Spin Sweep behind the hero (HP %.0f -> %.0f)" % [hp0, monster.hp])
	hero.aim_override_on = false
	# --- Shield Counter: a blocked hit opens the window, E inside it counters
	for case: Array in [[1.0, true], [2.2, false]]:
		await _place(hero, monster, cam)
		monster.global_position = Vector3(0, 0, -0.3)
		monster.reset_physics_interpolation()
		hero.counter_cd = 0.0
		Input.action_press(&"block")
		await _ticks(10)
		hero.receive_hit(_monster_hit(monster, hero, true))
		var opened := hero.counter_window
		Input.action_release(&"block")
		await _seconds(case[0])
		Input.action_press(&"counter")
		await _ticks(3)
		Input.action_release(&"counter")
		var countered := hero.state == Hero.State.COUNTER
		_check(is_equal_approx(opened, 1.8) and countered == case[1],
				"E %.1f s after a block %s (window %.1f s)" % [case[0], "counters" if case[1] else "is too late", opened])
		await _seconds(0.95)
	# --- F3 edits the window live
	panel.rows["hero:counter_window"].slider.value = 3.0
	_check(is_equal_approx(hero.counter_window_time(), 3.0), "F3 Counter window sets it to 3.0 s")
	await _place(hero, monster, cam)
	monster.global_position = Vector3(0, 0, -0.3)
	monster.reset_physics_interpolation()
	hero.counter_cd = 0.0
	Input.action_press(&"block")
	await _ticks(10)
	hero.receive_hit(_monster_hit(monster, hero, true))
	Input.action_release(&"block")
	await _seconds(2.2)
	Input.action_press(&"counter")
	await _ticks(3)
	Input.action_release(&"counter")
	_check(hero.state == Hero.State.COUNTER, "with a 3.0 s window, E 2.2 s after the block still counters")
	panel.reset_defaults()
	_check(is_equal_approx(hero.counter_window_time(), 1.8), "Reset Defaults puts it back to 1.8 s")
	await _seconds(0.6)
	monster.passive = true
	hero.hp = hero.max_hp
	monster.hp = monster.max_hp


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
	for path in ["res://assets/environment/crossing.png", "res://assets/sfx/ferry_bell.wav", "res://assets/sfx/ferry_dusk.wav"]:
		_check(load(path) != null, "%s loads from the import cache" % path)
	for path in ["res://scripts/crossing/crossing.gd", "res://scripts/core/game.gd", "res://scripts/actors/hero.gd", "res://scripts/actors/monster.gd"]:
		var s := load(path) as GDScript
		_check(s != null and s.can_instantiate(), "%s compiles" % path)
	for m in get_tree().get_nodes_in_group("enemy"):
		var v = m.get("visual")
		_check(v == null or not v.is_placeholder, "enemy %s uses its real model, not a placeholder" % m.name)
	var hv = get_tree().get_first_node_in_group("hero").get("visual")
	_check(hv != null and not hv.is_placeholder, "the hero uses its real model, not a placeholder")


func _check_once(ok: bool, what: String) -> void:
	if _once.has(what):
		return
	_once[what] = true
	_check(ok, what)


func _check(ok: bool, what: String) -> void:
	print("[autotest] %s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _finish() -> void:
	print("[autotest] done: %d failure(s)" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
