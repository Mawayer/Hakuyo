extends Node
## Headless automated checks for Boss 1: The Bell Warden (Deliverables/design/boss-1/design.md §7).
## Run with:
##   .\tools\godot.ps1 --headless --fixed-fps 60 --quit-after 18000 '--' --boss-check
## Prints PASS/FAIL lines and "[boss] checks N failed M", exiting 0 iff M == 0.

const BossScript := preload("res://scripts/actors/boss_bell_warden.gd")

var _checks := 0
var _fails := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	await _ticks(12)
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	var arena := get_tree().get_first_node_in_group("arena")
	var hud := get_tree().get_first_node_in_group("hud")
	if hero == null or arena == null:
		_check(false, "scene has hero and arena")
		_finish(t0)
		return
	# Hit-stop uses real-time timers that headless ticks outrun; disable for deterministic timing.
	for name in ["combo_hitstop", "sword_hitstop"]:
		Game.tuning.set(name, PackedFloat32Array([0.0, 0.0, 0.0]))
	Game.tuning.monster_hitstop = 0.0
	Game.mouse_facing = true
	hero.aim_override_on = true

	hero.quickening_left = 12.0
	hero.quickening_cd = 42.0
	var boss: Variant = arena.set_boss_mode(true)
	_check(not hero.quickening_active() and hero.quickening_cd == 0.0, "walking in to the Bell Warden makes Quickening ready")
	await _ticks(6)
	_spawn_and_config_tests(arena, boss, hud)
	if boss != null:
		boss.passive = true
		boss.crit_rate = 0.0
		await _timing_and_reach_tests(boss, hero)
		await _clip_alignment_tests(boss, hero)
		await _footfall_tests(boss, hero)
		await _violet_block_contract_tests(boss, hero)
		await _red_slam_contract_tests(boss, hero)
		await _unblockable_flag_tests(boss, hero)
		await _camera_framing_tests(boss, hero)
		await _sound_tests(boss, hero)
		await _resistance_d55_tests(boss, hero)
		await _phase2_and_awakening_tests(boss, hero)
	await _toggle_cleanup_tests(arena, hero)
	_finish(t0)


# ================================================================ 1. spawn & config
func _spawn_and_config_tests(arena: Node, boss: Variant, hud: Node) -> void:
	_check(boss != null and is_instance_valid(boss) and boss is BossScript, "arena.set_boss_mode(true) spawns BossBellWarden")
	if boss == null:
		return
	_check(boss.visual != null and not boss.visual.is_placeholder,
			"Bell Warden uses boss_bell_warden.glb (not a placeholder capsule)")
	_check(is_equal_approx(boss.max_hp, 2700.0) and is_equal_approx(boss.hp, 2700.0),
			"Bell Warden arena preset HP is 2700.0 (got %.1f / %.1f)" % [boss.hp, boss.max_hp])
	_check(is_equal_approx(arena.half_extent(), 8.0),
			"Boss arena expands to 8.0 m half-extent / 16x16 m (got %.2f)" % arena.half_extent())
	_check(is_equal_approx(boss.hit_radius(), 0.58) and is_equal_approx(boss.defense, 1.0)
			and is_equal_approx(boss.move_speed(), 1.8),
			"Bell Warden config stats: radius=%.2f (0.58), def=%.1f (1.0), p1 speed=%.2f (1.8)" % [
				boss.hit_radius(), boss.defense, boss.move_speed()])
	_check(hud != null and is_equal_approx(hud._mon_bar.notch, 0.45) and hud._mon_name.text.contains("WARDEN"),
			"HUD top bar binds to Bell Warden with 0.45 phase notch (notch=%.2f, name='%s')" % [
				hud._mon_bar.notch if hud else -1.0, hud._mon_name.text if hud else ""])


# ================================================================ 2. timing & reach
func _timing_and_reach_tests(boss: Variant, hero: Hero) -> void:
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var tol := dt * 1.15  # +/- 1 physics tick
	hero.switch_class(Hero.Role.LANCER)
	hero.hp = hero.max_hp
	boss.phase = 2  # allow measuring all 5 moves cleanly, restored after

	for move_id: StringName in BossScript.MOVE_IDS:
		var m: Dictionary = boss.move_config(move_id)
		# Place hero safely outside reach (far corner opposite boss & West Bell)
		boss.global_position = Vector3(0.0, 0.0, 0.2)
		boss.facing_yaw = PI
		boss.rotation.y = PI
		boss.reset_physics_interpolation()
		hero.global_position = Vector3(7.0, 0.0, 7.0)
		hero.reset_physics_interpolation()
		hero.hp = hero.max_hp
		var hp0 := hero.hp
		boss._echo_pending = false
		boss.echo_telegraph.visible = false

		hero.combat_time = 0.0
		var started: bool = boss.force_move(move_id)
		_check(started, "move %s starts cleanly via force_move" % move_id)
		_check(not hero.in_combat(), "move %s doesn't put the hero in the combat stance (D185)" % move_id)
		var windup_ticks := 0
		var attack_ticks := 0
		var recovery_ticks := 0
		var echo_wave2_tick := -1
		var attack_start_tick := -1
		var total_ticks := 0
		var wave2_seen := [false]
		var cb := func(mid: StringName, wave: int) -> void:
			if mid == &"echoing_toll" and wave == 2:
				wave2_seen[0] = true
		boss.move_hit_window.connect(cb)

		while total_ticks < 600:
			await get_tree().physics_frame
			total_ticks += 1
			if boss.state == Monster.State.WINDUP:
				windup_ticks += 1
			elif boss.state == Monster.State.ATTACK:
				if attack_start_tick < 0:
					attack_start_tick = total_ticks
				attack_ticks += 1
			elif boss.state == Monster.State.RECOVERY:
				recovery_ticks += 1
			elif boss.state == Monster.State.CHASE:
				if move_id != &"echoing_toll" or not boss._echo_pending:
					break
			if wave2_seen[0] and echo_wave2_tick < 0:
				echo_wave2_tick = total_ticks
		boss.move_hit_window.disconnect(cb)

		var want_w := float(m.windup)
		var want_a := float(m.hit2_delay) + float(m.hit2_active) if move_id == &"twin_reap" else float(m.active)
		var want_r := float(m.recovery)
		if bool(m.get("plant_through_echo", false)):
			want_r = float(m.echo_delay) + float(m.recovery) - float(m.active)
		var got_w := float(windup_ticks) * dt
		var got_a := float(attack_ticks) * dt
		var got_r := float(recovery_ticks) * dt
		_check(absf(got_w - want_w) <= tol and absf(got_a - want_a) <= tol and absf(got_r - want_r) <= tol,
				"Bell Warden %s timing (+/-1 tick): windup=%.3f/%.2f active=%.3f/%.2f recovery=%.3f/%.2f" % [
					move_id, got_w, want_w, got_a, want_a, got_r, want_r])
		_check(is_equal_approx(hero.hp, hp0),
				"Bell Warden %s misses hero parked outside reach (hp %.1f / %.1f)" % [move_id, hero.hp, hp0])
		if move_id == &"echoing_toll":
			var got_echo := float(echo_wave2_tick - attack_start_tick) * dt if echo_wave2_tick > 0 else -1.0
			var want_echo := float(m.echo_delay)
			_check(echo_wave2_tick > 0 and absf(got_echo - want_echo) <= tol,
					"Bell Warden echoing_toll Wave 2 echo delay %.3f s (want %.2f +/- %.3f s)" % [
						got_echo, want_echo, tol])

	boss.phase = 1
	boss._move_cds.clear()
	boss._ring_gap_t = 0.0
	boss._echo_pending = false


# ================================================================ 2a. his walk has weight
## Chasing, he walks (never the run clip) and each foot lands with a step; standing still, none do.
func _footfall_tests(boss: Variant, hero: Hero) -> void:
	var was_passive: bool = boss.passive
	boss.passive = true
	boss.current_move = &""
	boss.global_position = Vector3(0.0, 0.0, -6.0)
	boss.reset_physics_interpolation()
	hero.global_position = Vector3(0.0, 0.0, 7.0)
	hero.reset_physics_interpolation()
	hero.hp = hero.max_hp
	boss._set_state(Monster.State.CHASE)
	await _seconds(0.8)
	var n0: int = boss.steps_landed
	await _seconds(2.0)
	var n: int = boss.steps_landed - n0
	_check(n >= 3 and n <= 5 and absf(boss.visual._loco_pos - 1.0) < 0.01, "the Warden walks: %d steps land in 2 s, walk clip only (%.2f)" % [n, boss.visual._loco_pos])
	hero.global_position = boss.global_position + Vector3(0.0, 0.0, 1.2)
	hero.reset_physics_interpolation()
	await _seconds(1.2)
	n0 = boss.steps_landed
	await _seconds(1.0)
	_check(boss.steps_landed == n0, "standing in front of the hero, he takes no steps (%d)" % (boss.steps_landed - n0))
	boss.passive = was_passive
	boss._set_state(Monster.State.IDLE)


# ================================================================ 2b. Astra's attack clips line up with the config
## Every move plays one full clip (three from Astra 29, the claw from tools/clip_baker.gd). Its impact frame
## must be the move's wind-up, the clip must be running at that frame when ATTACK starts, and it must keep
## running (not be cut to idle) when RECOVERY starts.
func _clip_alignment_tests(boss: Variant, hero: Hero) -> void:
	var tol := 0.06  # 3-4 physics ticks of clip time
	boss.phase = 2
	for move_id: StringName in [&"claw_sweep", &"twin_reap", &"sea_gate_lunge", &"crimson_bell_slam", &"echoing_toll"]:
		var m: Dictionary = boss.move_config(move_id)
		var clip_id := StringName(String(m.get("clip", "")))
		var c: Dictionary = boss.visual.clip(clip_id)
		var anim_name := String(c.get("clip", ""))
		var has_anim: bool = boss.visual.anim_player != null and boss.visual.anim_player.has_animation(anim_name)
		var len_s: float = boss.visual.anim_player.get_animation(anim_name).length if has_anim else -1.0
		_check(anim_name == ("bell_slam" if clip_id == &"red_slam" else String(clip_id)) and has_anim and absf(len_s - float(c.get("end", -9.0))) <= 0.01,
				"%s plays its own clip '%s' (%.3f s, config end %.3f s)" % [move_id, anim_name, len_s, float(c.get("end", -1.0))])
		_check(absf(float(c.get("impact", -1.0)) + 0.1 - float(m.get("windup", -2.0))) <= 0.001,
				"%s clip impact %.3f s plays out over the move's wind-up %.3f s (+0.1 s, D113)" % [move_id, float(c.get("impact", -1.0)), float(m.get("windup", -2.0))])

		boss.global_position = Vector3(0.0, 0.0, 0.2)
		boss.facing_yaw = PI
		boss.rotation.y = PI
		boss.reset_physics_interpolation()
		hero.global_position = Vector3(7.0, 0.0, 7.0)
		hero.reset_physics_interpolation()
		hero.hp = hero.max_hp
		boss._move_cds.clear()
		boss._ring_gap_t = 0.0
		boss._echo_pending = false
		boss.force_move(move_id)
		var at_attack := -1.0
		var clip_at_attack := &""
		var at_hit2 := -1.0
		var at_recovery := -1.0
		var clip_at_recovery := &""
		var last_rec_time := -1.0
		var echo_pending_at_chase := true
		var pos0 := Vector3.INF  # where RECOVERY starts
		var drift := 0.0
		for i in 400:
			await get_tree().physics_frame
			if boss.state == Monster.State.ATTACK and at_attack < 0.0:
				at_attack = boss.visual.current_time()
				clip_at_attack = boss.visual.current_clip()
			if move_id == &"twin_reap" and boss._sub_stage == 2 and at_hit2 < 0.0:
				at_hit2 = boss.visual.current_time()
			if boss.state == Monster.State.RECOVERY and at_recovery < 0.0:
				at_recovery = boss.visual.current_time()
				clip_at_recovery = boss.visual.current_clip()
			if boss.state == Monster.State.RECOVERY:
				last_rec_time = boss.visual.current_time()
				if move_id == &"echoing_toll":
					if pos0 == Vector3.INF:
						pos0 = boss.global_position
					drift = maxf(drift, (boss.global_position - pos0).length())
			if boss.state == Monster.State.CHASE:
				echo_pending_at_chase = boss._echo_pending
				break
		var impact := float(c.get("impact", 0.0))
		_check(clip_at_attack == clip_id and absf(at_attack - impact) <= tol,
				"%s: clip '%s' is at its impact frame when ATTACK starts (%.3f s, want %.3f)" % [move_id, clip_at_attack, at_attack, impact])
		if move_id == &"twin_reap":
			var want2 := float(c.get("impact", 0.0)) + float(m.get("hit2_delay", 0.0))
			_check(absf(at_hit2 - want2) <= tol, "twin_reap: second beat lands at clip time %.3f s (want %.3f)" % [at_hit2, want2])
		# recovery: the clip carries on
		var want_rec := float(c.get("impact", 0.0)) + (float(m.get("hit2_delay", 0.0)) + float(m.get("hit2_active", 0.0)) if move_id == &"twin_reap" else float(m.get("active", 0.0)))
		_check(clip_at_recovery == clip_id and absf(at_recovery - want_rec) <= tol,
				"%s: clip keeps running into RECOVERY (%s at %.3f s, want %.3f)" % [move_id, clip_at_recovery, at_recovery, want_rec])
		# the clip really plays on through RECOVERY (it is not frozen or cut to idle): at the last
		# RECOVERY tick it is at its last frame
		_check(absf(last_rec_time - float(c.get("end", 0.0))) <= tol,
				"%s: the clip plays out its recovery (clip time %.3f at the end of RECOVERY, want %.3f)" % [move_id, last_rec_time, float(c.get("end", 0.0))])
		if move_id == &"echoing_toll":
			_check(not echo_pending_at_chase and drift <= 0.01,
					"echoing_toll: the Warden stays planted (moved %.3f m) until the echo is out (echo pending when it moves again: %s)" % [
						drift, str(echo_pending_at_chase)])
		await _seconds(1.0)
		boss._echo_pending = false
		boss.echo_telegraph.visible = false

	boss.phase = 1
	boss._move_cds.clear()
	boss._ring_gap_t = 0.0
	boss._echo_pending = false
	hero.global_position = Vector3(0.0, 0.0, 7.2)
	hero.reset_physics_interpolation()
	await _ticks(10)


# ================================================================ 3. violet block contract
func _violet_block_contract_tests(boss: Variant, hero: Hero) -> void:
	hero.switch_class(Hero.Role.LANCER)
	hero.crit_rate = 0.0
	boss.crit_rate = 0.0
	boss.phase = 2

	# Test Moves 1 (claw_sweep), 2 (twin_reap 2 hits), 3 (sea_gate_lunge), 5 (echoing_toll wave 1)
	var cases := [
		{"move": &"claw_sweep", "dist": 1.6, "want_hits": 1, "dmg": 10.0},
		{"move": &"twin_reap", "dist": 1.7, "want_hits": 2, "dmg": 10.0},
		{"move": &"sea_gate_lunge", "dist": 3.7, "want_hits": 1, "dmg": 12.5},
		{"move": &"echoing_toll", "dist": 2.0, "want_hits": 1, "dmg": 10.0},
	]
	for c in cases:
		var move_id: StringName = c.move
		boss.attack_damage_override = float(c.dmg)
		boss.global_position = Vector3(0.0, 0.0, 0.0)
		boss.facing_yaw = PI
		boss.rotation.y = PI
		boss.reset_physics_interpolation()
		hero.global_position = Vector3(0.0, 0.0, float(c.dist))
		hero.facing_yaw = 0.0  # facing north (-Z) toward boss
		hero.rotation.y = 0.0
		hero.aim_override = boss.global_position
		hero.reset_physics_interpolation()
		hero.hp = hero.max_hp
		hero.guard_meter = hero.guard_max
		hero.guard_broken = false
		hero._iframes = 0.0
		boss._echo_pending = false

		var results: Array[StringName] = []
		var cb := func(r: StringName) -> void: results.append(r)
		boss.attack_landed.connect(cb)
		Input.action_press(&"block")
		await _ticks(4)
		var g0 := hero.guard_meter
		boss.force_move(move_id)
		var wait_s := 2.2 if move_id == &"twin_reap" else 1.5
		await _seconds(wait_s)
		Input.action_release(&"block")
		boss.attack_landed.disconnect(cb)
		await _ticks(3)

		var expected_drain := maxf(float(c.dmg) - hero.effective_defense(), 1.0) * float(c.want_hits)
		var actual_drain := g0 - hero.guard_meter
		var all_blocked := results.size() == int(c.want_hits) and results.all(func(r: StringName) -> bool: return r == &"blocked")
		_check(all_blocked and is_equal_approx(hero.hp, hero.max_hp) and is_equal_approx(actual_drain, expected_drain),
				"Guardian Guard vs Violet %s: results=%s (want %d x blocked), hp=%.1f/%.1f, guard_drain=%.1f (want %.1f)" % [
					move_id, str(results), int(c.want_hits), hero.hp, hero.max_hp, actual_drain, expected_drain])
		if move_id == &"sea_gate_lunge":
			var end_dist := CombatMath.flat(boss.global_position - hero.global_position).length()
			_check(end_dist >= Hero.RADIUS + boss.hit_radius() - 0.08,
					"Sea-Gate Lunge stops cleanly at Guardian guard (dist=%.2f m >= %.2f m)" % [
						end_dist, Hero.RADIUS + boss.hit_radius() - 0.08])

	# Also test Move 5 Wave 2 (West Bell echo ring) blocked by Guardian facing the West Bell
	boss.attack_damage_override = 10.0
	boss._echo_pending = false
	boss.global_position = Vector3(4.0, 0.0, 0.0)
	boss.reset_physics_interpolation()
	var bell: Vector3 = boss.west_bell_pos()
	hero.global_position = bell + Vector3(1.2, 0.0, 0.0)
	hero.aim_override = bell
	hero.facing_yaw = Hero.yaw_of(CombatMath.flat(bell - hero.global_position).normalized())
	hero.rotation.y = hero.facing_yaw
	hero.reset_physics_interpolation()
	hero.hp = hero.max_hp
	hero.guard_meter = hero.guard_max
	hero.guard_broken = false
	hero._iframes = 0.0
	var echo_res: Array[StringName] = []
	var ecb := func(r: StringName) -> void: echo_res.append(r)
	boss.attack_landed.connect(ecb)
	Input.action_press(&"block")
	await _ticks(4)
	var eg0 := hero.guard_meter
	boss.force_move(&"echoing_toll")
	await _seconds(2.6)
	Input.action_release(&"block")
	boss.attack_landed.disconnect(ecb)
	await _ticks(3)
	var want_echo_drain := maxf(10.0 - hero.effective_defense(), 1.0)
	_check(echo_res == [&"blocked"] and is_equal_approx(hero.hp, hero.max_hp)
			and is_equal_approx(eg0 - hero.guard_meter, want_echo_drain),
			"Guardian Guard vs echoing_toll Wave 2 (West Bell): res=%s, hp=%.1f/%.1f, drain=%.1f (want %.1f)" % [
				str(echo_res), hero.hp, hero.max_hp, eg0 - hero.guard_meter, want_echo_drain])

	boss.attack_damage_override = -1.0
	boss.phase = 1
	boss._move_cds.clear()
	boss._ring_gap_t = 0.0
	boss._echo_pending = false


# ================================================================ 4. red slam contract
func _red_slam_contract_tests(boss: Variant, hero: Hero) -> void:
	# 4a. Guardian holding Guard inside 3.5 m -> HIT through shield, guard_meter untouched, no Burn
	hero.switch_class(Hero.Role.LANCER)
	boss.crit_rate = 0.0
	boss.attack_damage_override = -1.0
	boss.global_position = Vector3(0.0, 0.0, 0.0)
	boss.facing_yaw = PI
	boss.rotation.y = PI
	boss.reset_physics_interpolation()
	hero.global_position = Vector3(0.0, 0.0, 2.2)
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	hero.aim_override = boss.global_position
	hero.reset_physics_interpolation()
	hero.hp = hero.max_hp
	hero.guard_meter = hero.guard_max
	hero.guard_broken = false
	hero._iframes = 0.0

	var slam_res: Array[StringName] = []
	var cb := func(r: StringName) -> void: slam_res.append(r)
	boss.attack_landed.connect(cb)
	Input.action_press(&"block")
	await _ticks(4)
	var g0 := hero.guard_meter
	var hp0 := hero.hp
	boss.force_move(&"crimson_bell_slam")
	await _seconds(1.5)
	Input.action_release(&"block")
	boss.attack_landed.disconnect(cb)
	await _ticks(3)

	var expected_drain := maxf(22.0 - hero.effective_defense(), 1.0)
	_check(slam_res == [&"blocked"] and is_equal_approx(g0 - hero.guard_meter, expected_drain)
			and is_equal_approx(hero.hp, hp0) and not boss.last_hit_applied_burn,
			"Guardian Guard vs RED crimson_bell_slam: res=%s (want [&'blocked']), drain=%.1f (want %.1f), hp=%.1f/%.1f, burn=%s (want false)" % [
				str(slam_res), g0 - hero.guard_meter, expected_drain, hero.hp, hp0, str(boss.last_hit_applied_burn)])

	# ...and a meter too low for it breaks, without HP loss
	hero._enter_move()
	hero.guard_meter = 5.0
	hero._iframes = 0.0
	slam_res.clear()
	boss.attack_landed.connect(cb)
	Input.action_press(&"block")
	await _ticks(4)
	boss.force_move(&"crimson_bell_slam")
	await _seconds(1.5)
	Input.action_release(&"block")
	boss.attack_landed.disconnect(cb)
	_check(slam_res == [&"blocked"] and hero.guard_broken and is_equal_approx(hero.hp, hp0),
			"a blocked slam breaks a low guard (res=%s, broken=%s, hp=%.1f)" % [str(slam_res), str(hero.guard_broken), hero.hp])
	hero.guard_broken = false
	hero.guard_meter = hero.guard_max
	hero._enter_move()

	# the post-hit invulnerability still doesn't evade the red slam without a shield
	hero._iframes = 5.0
	slam_res.clear()
	boss.attack_landed.connect(cb)
	boss.force_move(&"crimson_bell_slam")
	await _seconds(1.5)
	boss.attack_landed.disconnect(cb)
	_check(slam_res == [&"hit"], "the red slam lands through the post-hit invulnerability (res=%s)" % str(slam_res))
	hero._iframes = 0.0
	hero.hp = hero.max_hp
	TimeManager.clear_all()

	# 4b. Evade across all 3 classes (Guardian Step Back, Duelist Dash, Wanderer Roll)
	for role_id in [Hero.Role.LANCER, Hero.Role.SWORDSMAN, Hero.Role.FISTS]:
		TimeManager.clear_all()
		var cname: String = ["", "Wanderer", "Guardian", "Duelist"][role_id]
		hero.switch_class(role_id)
		boss.global_position = Vector3(0.0, 0.0, 0.0)
		boss.reset_physics_interpolation()
		hero.global_position = Vector3(0.0, 0.0, 2.0)
		hero.facing_yaw = 0.0
		hero.rotation.y = 0.0
		hero.aim_override = boss.global_position
		hero.reset_physics_interpolation()
		hero.hp = hero.max_hp
		hero._iframes = 0.0
		hero.rolls = hero.max_rolls()

		var ev_res: Array[StringName] = []
		var ecb := func(r: StringName) -> void: ev_res.append(r)
		boss.attack_landed.connect(ecb)
		boss.force_move(&"crimson_bell_slam")
		# Evade right before the impact so i-frames cover the 0.12 s active window
		await _seconds(float(boss.move_config(&"crimson_bell_slam").get("windup", 1.3)) - 0.10)
		Input.action_press(hero.evade_action())
		await _ticks(2)
		Input.action_release(hero.evade_action())
		await _seconds(0.45)
		boss.attack_landed.disconnect(ecb)
		await _ticks(3)

		_check(is_equal_approx(hero.hp, hero.max_hp) and ev_res == [&"evaded"],
				"%s evade vs RED crimson_bell_slam: hp=%.1f/%.1f, results=%s (want [&'evaded'])" % [
					cname, hero.hp, hero.max_hp, str(ev_res)])


	await _walk_out_tests(boss, hero)


## 4c. A zero-charge walk out of the slam ring (no dash, roll or step back): each class standing
## at melee range of the body is measured against the ring when the 1.20 s wind-up ends (reported).
## Melee gap = the class's weapon reach beyond the boss's body surface (estimates: Wanderer 0.9,
## Guardian 1.05 = LANCER_REACH, Duelist 1.2). Prints the numbers whether it passes or not.
func _walk_out_tests(boss: Variant, hero: Hero) -> void:
	var ring: float = float(boss.move_config(&"crimson_bell_slam").get("radius", 3.5))
	var windup: float = float(boss.move_config(&"crimson_bell_slam").get("windup", 1.2))
	# which way does "move_down" take the hero? (the camera may rotate the input)
	hero.switch_class(Hero.Role.FISTS)
	boss.global_position = Vector3(0.0, 0.0, -6.0)
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	hero.reset_physics_interpolation()
	hero.velocity = Vector3.ZERO
	await _ticks(2)
	var p0 := hero.global_position
	Input.action_press(&"move_down")
	await _ticks(10)
	Input.action_release(&"move_down")
	var away := (hero.global_position - p0)
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3(0, 0, 1)
	for role_id in [Hero.Role.FISTS, Hero.Role.LANCER, Hero.Role.SWORDSMAN]:
		TimeManager.clear_all()
		var cname: String = ["", "Wanderer", "Guardian", "Duelist"][role_id]
		var gap: float = {Hero.Role.FISTS: 0.9, Hero.Role.LANCER: 1.05, Hero.Role.SWORDSMAN: 1.2}[role_id]
		hero.switch_class(role_id)
		hero.hp = hero.max_hp
		hero._iframes = 0.0
		hero.velocity = Vector3.ZERO
		boss.global_position = Vector3(0.0, 0.0, 0.0)
		boss.reset_physics_interpolation()
		var d0: float = boss.hit_radius() + Hero.RADIUS + gap
		hero.global_position = away * d0
		hero.aim_override = boss.global_position
		hero.reset_physics_interpolation()
		var res: Array[StringName] = []
		var wcb := func(r: StringName) -> void: res.append(r)
		boss.attack_landed.connect(wcb)
		boss.force_move(&"crimson_bell_slam")
		Input.action_press(&"move_down")
		await _seconds(windup)
		var d_end: float = (hero.global_position - boss.global_position).length()
		Input.action_release(&"move_down")
		await _seconds(0.4)
		boss.attack_landed.disconnect(wcb)
		await _ticks(3)
		var cleared: bool = not res.has(&"hit")
		print("[boss] walk-out %s: start %.2f m, at impact %.2f m, ring edge %.2f m (+hero radius %.2f), %s" % [
				cname, d0, d_end, ring, Hero.RADIUS, "CLEARED" if cleared else "HIT (cannot walk out in the wind-up)"])
		# Reported, not enforced: the wind-up is a design number (D53). The PR lists the verdicts.
		_check(d_end > d0 + 1.0, # no result at all = walked clean out of the ring
				"%s walk-out measured: %.2f m -> %.2f m of %.2f m ring, slam result %s" % [
					cname, d0, d_end, ring, str(res)])
		await _seconds(1.6)
		boss._set_state(Monster.State.IDLE)
		hero.hp = hero.max_hp
	# 4d. The same start, but with the class's own safe move (Wanderer roll, Guardian Step Back, Duelist
	# roll/Dash), pressed press_t seconds after the wind-up begins (walking away too). Hard assert: a
	# press at REACT_T (a reasonable reaction to the telegraph) must not be hit. Prints the window of
	# press times that survive; the margin is the latest safe press minus REACT_T.
	for role_id in [Hero.Role.FISTS, Hero.Role.LANCER, Hero.Role.SWORDSMAN]:
		var cname2: String = ["", "Wanderer", "Guardian", "Duelist"][role_id]
		var gap2: float = {Hero.Role.FISTS: 0.9, Hero.Role.LANCER: 1.05, Hero.Role.SWORDSMAN: 1.2}[role_id]
		var d02: float = boss.hit_radius() + Hero.RADIUS + gap2
		var safe_times: Array[float] = []
		var react_ok := false
		var t_press := 0.0
		while t_press <= windup + 0.001:
			var safe: bool = await _space_trial(boss, hero, role_id, away, d02, windup, t_press)
			if safe:
				safe_times.append(t_press)
			if is_equal_approx(t_press, REACT_T) and safe:
				react_ok = true
			t_press += 0.05
		var lo: float = safe_times[0] if safe_times.size() > 0 else -1.0
		var hi: float = safe_times[safe_times.size() - 1] if safe_times.size() > 0 else -1.0
		print("[boss] space-escape %s: safe presses %.2f..%.2f s after wind-up start (%d of %d tried), reaction margin %.2f s over the %.2f s reaction" % [
				cname2, lo, hi, safe_times.size(), int(windup / 0.05) + 1, hi - REACT_T, REACT_T])
		_check(react_ok,
				"%s clears the %.2f m slam ring with its safe move pressed %.2f s into the wind-up (safe window %.2f..%.2f s, margin %.2f s)" % [
					cname2, ring, REACT_T, lo, hi, hi - REACT_T])
	TimeManager.clear_all()
	hero.velocity = Vector3.ZERO
	hero.global_position = Vector3(0.0, 0.0, 2.2)
	hero.reset_physics_interpolation()
	boss._stagger_immune = 0.0
	boss._spawn_immune = 0.0
	await _ticks(10)


const REACT_T := 0.35  ## s into the slam wind-up a player is assumed to evade (reaction to the red ring)


## One slam, hero at melee range walking away, the evade pressed at press_t. True if the slam did not hit.
func _space_trial(boss: Variant, hero: Hero, role_id: int, away: Vector3, d0: float, windup: float, press_t: float) -> bool:
	TimeManager.clear_all()
	hero.switch_class(role_id)
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	hero.velocity = Vector3.ZERO
	hero.rolls = hero.max_rolls()
	boss.global_position = Vector3(0.0, 0.0, 0.0)
	boss._set_state(Monster.State.IDLE)
	boss.reset_physics_interpolation()
	hero.global_position = away * d0
	hero.aim_override = boss.global_position
	hero.reset_physics_interpolation()
	await _ticks(2)
	var res: Array[StringName] = []
	var cb := func(r: StringName) -> void: res.append(r)
	boss.attack_landed.connect(cb)
	boss.force_move(&"crimson_bell_slam")
	Input.action_press(&"move_down")
	await _seconds(press_t)
	Input.action_press(hero.evade_action())
	await _ticks(2)
	Input.action_release(hero.evade_action())
	await _seconds(maxf(windup - press_t - 2.0 / float(Engine.physics_ticks_per_second), 0.0) + 0.25)
	Input.action_release(&"move_down")
	boss.attack_landed.disconnect(cb)
	var safe: bool = not res.has(&"hit") and is_equal_approx(hero.hp, hero.max_hp)
	boss._set_state(Monster.State.IDLE)
	TimeManager.clear_all()
	await _ticks(2)
	return safe


# ================================================================ 4e. unblockable is data, not code
## The slam's `unblockable` comes from config/boss_bell_warden.cfg: flipping it to false makes a raised
## Guardian shield block it (and costs guard meter instead of HP), flipping it back restores the red slam.
func _unblockable_flag_tests(boss: Variant, hero: Hero) -> void:
	var m: Dictionary = boss.move_config(&"crimson_bell_slam")
	var original: bool = bool(m.get("unblockable", true))
	var results := {}
	for flag in [false, true]:
		m["unblockable"] = flag
		TimeManager.clear_all()
		hero.switch_class(Hero.Role.LANCER)
		boss.global_position = Vector3.ZERO
		boss._set_state(Monster.State.IDLE)
		boss.reset_physics_interpolation()
		hero.global_position = Vector3(0.0, 0.0, 2.2)
		hero.facing_yaw = 0.0
		hero.rotation.y = 0.0
		hero.aim_override = boss.global_position
		hero.reset_physics_interpolation()
		hero.hp = hero.max_hp
		hero.guard_meter = hero.guard_max
		hero.guard_broken = false
		hero._iframes = 0.0
		var res: Array[StringName] = []
		var cb := func(r: StringName) -> void: res.append(r)
		boss.attack_landed.connect(cb)
		Input.action_press(&"block")
		await _ticks(4)
		boss.force_move(&"crimson_bell_slam")
		await _seconds(1.5)
		Input.action_release(&"block")
		boss.attack_landed.disconnect(cb)
		results[flag] = res.duplicate()
		boss._set_state(Monster.State.IDLE)
		await _ticks(3)
	m["unblockable"] = original
	TimeManager.clear_all()
	hero.velocity = Vector3.ZERO
	hero.hp = hero.max_hp
	hero.guard_meter = hero.guard_max
	hero.global_position = Vector3(0.0, 0.0, 2.2)
	hero.reset_physics_interpolation()
	boss._stagger_immune = 0.0
	boss._spawn_immune = 0.0
	await _ticks(10)
	_check(results[false] == [&"blocked"] and results[true] == [&"hit"],
			"Slam unblockable flag is read from the config: false -> %s (want blocked), true -> %s (want hit)" % [
				str(results[false]), str(results[true])])


# ================================================================ 4f. the isometric view frames the fight (D205)
func _camera_framing_tests(boss: Variant, hero: Hero) -> void:
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if rig == null:
		_check(false, "scene has a camera rig")
		return
	var half := 8.0
	_check(is_equal_approx(rig.follow_extent(), half) and rig.widest_size() >= half * 1.85 - 0.01,
			"Boss camera: the wheel still reaches the whole floor (%.2f m, want %.2f)" % [rig.widest_size(), half * 1.85])
	_check(is_equal_approx(rig.zoom_target, rig.start_zoom(rig._settings_cfg())), "and the fight starts at the player's own zoom (%.2f)" % rig.zoom_target)
	boss.set_physics_process(false)
	boss.current_move = &""
	boss._echo_view = 0.0
	rig.zoom_target = Game.tuning.camera_start_size
	var least := {3.0: INF, 6.0: INF, 9.0: INF}
	var bad := ""
	for d: float in least:
		for i in 8:
			var u := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
			least[d] = minf(least[d], await _frame_pair(rig, boss, hero, u * d * 0.5, u * d * -0.5))
			bad += _off_screen(rig, boss, hero)
	_check(bad == "", "3, 6 and 9 m apart, eight ways: both fighters clear of the HUD, the widest blow's whole ring on the screen (%s)" % (bad if bad else "all"))
	_check(least[3.0] >= 0.24 and least[6.0] >= 0.24, "the Warden fills at least 24%% of the screen's height, the hero 12%% (%.1f%% at 3 m, %.1f%% at 6 m)" % [least[3.0] * 100.0, least[6.0] * 100.0])
	_check(least[9.0] >= 0.21, "and 9 m apart no less than 21%% (%.1f%%)" % (least[9.0] * 100.0))
	bad = ""
	boss._echo_view = 1.0
	for at: Vector3 in [Vector3(2, 0, -2), Vector3(-3, 0, 3), Vector3(5, 0, 1)]:
		await _frame_pair(rig, boss, hero, at, at + Vector3(0, 0, 3))
		bad += _off_screen(rig, boss, hero)
	_check(bad == "", "while he tolls, the west bell's echo is on the screen too (%s)" % (bad if bad else "all"))
	bad = ""
	boss._echo_view = 0.0
	rig.zoom_target = Game.tuning.camera_zoom_min_size
	for corner: Vector3 in [Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(-1, 0, -1)]:
		await _frame_pair(rig, boss, hero, corner * -7.0, corner * (half - 0.4))
		var p: Vector2 = rig.camera.unproject_position(hero.global_position) / get_viewport().get_visible_rect().size
		if not Rect2(0, 0, 1, 1).has_point(p):
			bad += " hero %s at %s" % [corner, p]
	_check(bad == "", "zoomed in as far as it goes, with the two in opposite corners, the hero stays on the screen (%s)" % (bad if bad else "all"))
	rig.zoom_target = rig.widest_size()
	_check(await _frame_pair(rig, boss, hero, Vector3(1, 0, 0), Vector3(-1, 0, 0)) < 0.15, "scrolled out, the view stays out")
	rig.zoom_target = Game.tuning.camera_start_size
	boss.set_physics_process(true)
	boss.global_position = Vector3.ZERO
	boss.reset_physics_interpolation()
	hero.global_position = Vector3(0.0, 0.0, 7.2)
	hero.reset_physics_interpolation()
	await _ticks(2)


## You know which blow it is with your eyes closed: every one lands with a sound of its own, after the same bell winding up.
func _sound_tests(boss: Variant, hero: Hero) -> void:
	var heard := {}
	var wound := {}
	var longest := 0.0
	hero.god_mode = true
	for id: StringName in [&"claw_sweep", &"twin_reap", &"sea_gate_lunge", &"crimson_bell_slam", &"echoing_toll"]:
		TimeManager.clear_all()
		boss._set_state(Monster.State.IDLE)
		boss.global_position = Vector3.ZERO
		hero.global_position = Vector3(0, 0, 6.5)
		longest = maxf(longest, float(boss.move_config(id).get("windup", 0.0)))
		boss.force_move(id)
		wound[_last_sound()] = true
		var struck := []
		var hits := 0
		for i in 240:
			var at: int = Sfx._next
			await get_tree().physics_frame
			if boss.state == Monster.State.ATTACK and Sfx._next != at and str(_last_sound()).begins_with("boss_"):
				struck.append(_last_sound())
				hits += 1
			if boss.state == Monster.State.RECOVERY:
				break
		heard[id] = struck
	var all := []
	for id: StringName in heard:
		all.append_array(heard[id])
	var apart := {}
	for e: String in all:
		apart[e] = true
	_check(heard[&"twin_reap"].size() == 2 and all.size() == 6 and apart.size() == 6, "each of his blows lands with a sound of its own, the reap with two (%s)" % heard)
	_check(wound.keys() == ["boss_windup"] and longest <= boss.WINDUP_PEAK, "all of them wind up with his bell, loudest on the blow (%s, %.2f s at most)" % [wound.keys(), longest])
	hero.god_mode = false
	hero.global_position = Vector3(0.0, 0.0, 7.2)
	hero.reset_physics_interpolation()
	boss._echo_pending = false
	boss._echo_view = 0.0
	boss._set_state(Monster.State.IDLE)
	TimeManager.clear_all()
	await _ticks(4)


func _last_sound() -> String:
	return str(Sfx._streams.find_key(Sfx._players[posmod(Sfx._next - 1, Sfx.POOL)].stream))


## Puts the two in their places with the view settled, and says how much of the screen's height the Warden fills.
func _frame_pair(rig: Node, boss: Variant, hero: Hero, boss_at: Vector3, hero_at: Vector3) -> float:
	boss.global_position = boss_at
	hero.global_position = hero_at
	boss.reset_physics_interpolation()
	hero.reset_physics_interpolation()
	await _ticks(2)
	rig._snap = 4
	rig.trauma = 0.0  # no shake left over from the blows before
	rig._push_time = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	return boss.HEIGHT * cos(deg_to_rad(30.0)) / rig.camera.size


## What the view cuts off, in words; empty when nothing.
func _off_screen(rig: Node, boss: Variant, hero: Hero) -> String:
	var vp := get_viewport().get_visible_rect().size
	var clear := Rect2(0.05, 0.12, 0.9, 0.72)
	var out := ""
	for row: Array in [["hero", hero.global_position], ["hero's head", hero.global_position + Vector3.UP * 1.2],
			["Warden", boss.global_position], ["his horns", boss.global_position + Vector3.UP * boss.HEIGHT]]:
		var p: Vector2 = rig.camera.unproject_position(row[1]) / vp
		if not clear.has_point(p):
			out += " %s at %s of a %.2f m view, %.1f m apart" % [row[0], p.snapped(Vector2.ONE * 0.001), rig.camera.size, hero.global_position.distance_to(boss.global_position)]
	for circle: Array in boss.warning_circles():
		for i in 24:
			var p: Vector2 = rig.camera.unproject_position(circle[0] + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0) * circle[1]) / vp
			if not Rect2(0, 0, 1, 1).has_point(p):
				out += " a ring at %s" % p.snapped(Vector2.ONE * 0.01)
				break
	return out


# ================================================================ 5. D55 resistance
func _resistance_d55_tests(boss: Variant, hero: Hero) -> void:
	hero.switch_class(Hero.Role.LANCER)
	boss.global_position = Vector3(0.0, 0.0, 0.0)
	boss.reset_physics_interpolation()
	boss.hp = boss.max_hp
	boss.phase = 1
	boss._spawn_immune = 0.0
	boss._set_state(Monster.State.CHASE)

	# Simulate Guardian Shieldquake Q hit (kind = &"counter", stagger = 1.5 s)
	var q_hit := HitInfo.new()
	q_hit.kind = &"counter"
	q_hit.attacker = hero
	q_hit.source_pos = hero.global_position
	q_hit.raw_damage = 28.0
	q_hit.stagger = 1.5
	q_hit.knock_dir = Vector3.FORWARD
	q_hit.knockback = 3.25
	# D113: no hit staggers the Warden, the Guardian's strongest, the Duelist's or a finisher
	boss._set_state(Monster.State.CHASE)
	var staggered := []
	for kind: StringName in [&"counter", &"spin", &"roar", &"skill", &"combo"]:
		q_hit.kind = kind
		q_hit.is_finisher = kind in [&"skill", &"combo"]
		boss.take_hit(q_hit)
		if boss.state != Monster.State.CHASE:
			staggered.append(kind)
	for k in 5:
		await get_tree().physics_frame
	_check(staggered.is_empty() and boss.state != Monster.State.HURT and boss.stunned == 0.0,
			"D113 nothing staggers the Bell Warden (staggered by %s, state %s)" % [str(staggered), Monster.State.keys()[boss.state]])

	# D55 slow resistance (40% slow -> 20% slow on boss)
	var base_sp: float = boss.move_speed()
	boss.apply_slow(0.40, 2.0)
	_check(is_equal_approx(boss.move_speed(), base_sp * 0.80),
			"D55 Bell Warden halves slow strength: 40%% slow -> %.2f m/s (want %.2f m/s)" % [
				boss.move_speed(), base_sp * 0.80])
	boss._slow_mult = 1.0
	boss._slow_t = 0.0


# ================================================================ 6. Phase 2 & awakening
func _phase2_and_awakening_tests(boss: Variant, hero: Hero) -> void:
	boss.respawn()
	boss._spawn_immune = 0.0
	boss.passive = true
	boss.crit_rate = 0.0
	hero.crit_rate = 0.0

	# Phase 1 eligibility checks
	var p1_full: Array = boss.eligible_moves(2.0)
	_check(not (&"echoing_toll" in p1_full) and not (&"twin_reap" in p1_full),
			"Phase 1 at 100%% HP: echoing_toll and twin_reap locked (%s)" % str(p1_full))
	boss.hp = boss.max_hp * 0.70
	var p1_70: Array = boss.eligible_moves(2.0)
	_check((&"twin_reap" in p1_70) and not (&"echoing_toll" in p1_70),
			"Phase 1 at 70%% HP: twin_reap unlocks, echoing_toll still locked (%s)" % str(p1_70))

	# Wanderer skips weapon awakening
	hero.switch_class(Hero.Role.FISTS)
	hero.reset_weapon_awakening()
	var wanderer_awoke := hero.awaken_weapon(1.15)
	_check(not wanderer_awoke and not hero.weapon_awakened and is_equal_approx(hero.effective_attack_mult(), 1.0),
			"Wanderer skips weapon awakening (awoke=%s, mult=%.2f)" % [str(wanderer_awoke), hero.effective_attack_mult()])

	# Guardian baseline hit before awakening
	hero.switch_class(Hero.Role.LANCER)
	hero.reset_weapon_awakening()
	hero.crit_rate = 0.0
	boss.global_position = Vector3(0.0, 0.0, 0.0)
	hero.global_position = Vector3(0.0, 0.0, 1.4)
	hero.hp = hero.max_hp
	boss.hp = boss.max_hp * 0.60
	hero._land_hit(boss, 0, boss.global_position)
	var pre_awaken_dmg: float = boss.last_hit_taken.final  # 14 - 1 = 13.0

	# Cross 45% HP with an oversized burst hit -> must clamp to 45%, trigger Phase 2 + awakening ONCE, 0 hero damage
	boss.hp = boss.max_hp * 0.46
	var hero_hp0 := hero.hp
	var awaken_signals := [0]
	var acb := func(_h: Hero) -> void: awaken_signals[0] += 1
	boss.weapon_awakening_triggered.connect(acb)
	var burst := HitInfo.new()
	burst.attacker = hero
	burst.raw_damage = 500.0
	boss.take_hit(burst)
	boss.weapon_awakening_triggered.disconnect(acb)

	_check(boss.phase == 2 and boss.in_transition and is_equal_approx(boss.hp, boss.max_hp * 0.45),
			"Crossing 45%% HP with burst clamps HP to %.1f (got %.1f) and enters Phase 2 transition" % [
				boss.max_hp * 0.45, boss.hp])
	_check(is_equal_approx(hero.hp, hero_hp0),
			"Phase 2 bell knockback wave deals 0 damage to hero (hp %.1f / %.1f)" % [hero.hp, hero_hp0])
	_check(hero.weapon_awakened and is_equal_approx(hero.awakening_damage_mult, 1.15)
			and awaken_signals[0] == 1 and not hero.awaken_weapon(1.15),
			"Guardian weapon awakens exactly once at 45%% HP (awakened=%s, mult=%.2f, signals=%d)" % [
				str(hero.weapon_awakened), hero.awakening_damage_mult, awaken_signals[0]])

	# During 2.0 s transition invulnerability, boss takes 0 damage
	var hp_invuln: float = boss.hp
	hero._land_hit(boss, 0, boss.global_position)
	_check(not boss.can_be_hit() and is_equal_approx(boss.hp, hp_invuln),
			"Bell Warden is invulnerable during Phase 2 transition (hp %.1f / %.1f)" % [boss.hp, hp_invuln])

	# Wait out 2.2 s transition
	await _seconds(2.3)
	_check(not boss.in_transition and boss.can_be_hit() and is_equal_approx(boss.move_speed(), 2.0),
			"After 2.2 s transition: active in Phase 2 at 2.0 m/s (got %.2f)" % boss.move_speed())

	# Awakened +15% flat damage verified on Guardian Thrust 1 and Duelist Crystal Flurry
	hero._land_hit(boss, 0, boss.global_position)
	var post_awaken_dmg: float = boss.last_hit_taken.final  # 14 * 1.15 - 1 = 15.1
	_check(is_equal_approx(pre_awaken_dmg, 13.0) and is_equal_approx(post_awaken_dmg, 15.1),
			"Guardian awakened +15%% damage: before=%.2f (want 13.0), after=%.2f (want 15.1)" % [
				pre_awaken_dmg, post_awaken_dmg])

	hero.switch_class(Hero.Role.SWORDSMAN)
	hero.crit_rate = 0.0
	var twin_dmg := hero.attack_damages()[0]  # 11 * 1.15 = 12.65
	_check(is_equal_approx(twin_dmg, 11.0 * 1.15),
			"Duelist awakened +15%% damage: basic hit 1 raw=%.2f (want %.2f)" % [twin_dmg, 11.0 * 1.15])

	# Phase 2 Red Slam CD = 8.0 s and >= 2.5 s ring-gap gate before Echoing Toll
	boss._move_cds.clear()
	boss._ring_gap_t = 0.0
	boss._echo_pending = false
	var p2_open: Array = boss.eligible_moves(2.0)
	_check(&"echoing_toll" in p2_open, "Phase 2 unlocks echoing_toll (%s)" % str(p2_open))

	hero.global_position = Vector3(7.0, 0.0, 7.0)
	hero.reset_physics_interpolation()
	boss.force_move(&"crimson_bell_slam")
	await _seconds(1.55)  # windup 1.30 + active 0.12 -> now in RECOVERY with CD & ring_gap set
	var slam_cd: float = boss.move_cooldown(&"crimson_bell_slam")
	var blocked_by_gap: bool = not (&"echoing_toll" in boss.eligible_moves(2.0))
	_check(slam_cd > 7.5 and slam_cd <= 8.0 and blocked_by_gap,
			"Phase 2 crimson_bell_slam sets 8.0 s CD (got %.2f s) and blocks echoing_toll during 2.5 s ring gap" % slam_cd)

	await _seconds(2.55)
	_check(&"echoing_toll" in boss.eligible_moves(2.0),
			"After 2.5 s ring gap elapses, echoing_toll becomes eligible again (%s)" % str(boss.eligible_moves(2.0)))


# ================================================================ 7. cleanup
func _toggle_cleanup_tests(arena: Node, hero: Hero) -> void:
	arena.set_boss_mode(false)
	await _ticks(4)
	_check(not arena.boss_mode and is_equal_approx(arena.half_extent(), Game.tuning.arena_half_extent),
			"arena.set_boss_mode(false) restores 4.5 m half-extent (got %.2f)" % arena.half_extent())
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if rig:
		_check(is_equal_approx(rig.widest_size(), Game.tuning.camera_ortho_size)
				and is_equal_approx(rig.follow_extent(), Game.tuning.arena_half_extent),
				"Exiting boss mode restores the normal camera limits (widest %.2f, follow %.2f)" % [rig.widest_size(), rig.follow_extent()])
	_check(get_tree().get_nodes_in_group("boss").is_empty()
			and get_tree().get_nodes_in_group("enemy").size() == 1
			and not hero.weapon_awakened,
			"Exiting boss mode frees Bell Warden, restores Hooded Cultist, and resets weapon awakening")


# ================================================================ helpers
func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await _ticks(int(ceil(s * Engine.physics_ticks_per_second)))


func _check(ok: bool, msg: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("[boss] FAIL: %s" % msg)
	else:
		print("[boss] PASS: %s" % msg)


func _finish(t0_ms: int) -> void:
	var sec := float(Time.get_ticks_msec() - t0_ms) / 1000.0
	print("[boss] checks %d failed %d (%.2f s)" % [_checks, _fails, sec])
	Engine.time_scale = 1.0
	get_tree().quit(0 if _fails == 0 else 1)
