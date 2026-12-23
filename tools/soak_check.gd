extends SceneTree
## Standalone headless stability soak + seeded random-input monkey test (separate long run;
## not part of quick_check.ps1 or CI). Run through tools/run_soak.ps1 (one-Godot lock):
##   .\tools\run_soak.ps1
##   .\tools\run_soak.ps1 -SoakSeconds 300 -MonkeySeconds 120
##
## Cycles Wanderer, Guardian and Duelist against a 3-enemy crowd (Cultist + Caster + Summoner)
## with god mode kept on, checking hard bug invariants every tick:
##   - finite actor positions inside the arena bounds and on the floor
##   - hero never stuck in an action state beyond MAX_STATE_TIME
##   - Engine.time_scale never stuck slowed (< 0.99) beyond MAX_SLOW_REAL_S
##   - flat node, orphan-node and static-memory counts across samples

const MAX_STATE_TIME := 2.5
const MAX_SLOW_REAL_S := 2.0
const SAMPLE_EVERY_S := 15.0
const CLASS_NAMES := {1: "Wanderer", 2: "Guardian", 3: "Duelist"}
const STUCK_STATES := [
	1,  # ATTACK
	3,  # DASH
	4,  # HURT
	6,  # GUARD_BREAK
	7,  # CRESCENT (Blade Spiral)
	8,  # COUNTER (Shieldquake)
	9,  # CROSS (Twin Cross)
	10, # RUSH (Breakthrough / Passing Cut)
]

var _soak_s := 90.0
var _monkey_s := 60.0
var _checks := 0
var _fails := 0
var _hero: Node3D
var _bot: Node
var _stuck_reported := {}
var _bounds_reported := {}
var _slow_start_ms := -1
var _slow_reported := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--soak-seconds="):
			_soak_s = maxf(float(arg.get_slice("=", 1)), 3.0)
		elif arg.begins_with("--monkey-seconds="):
			_monkey_s = maxf(float(arg.get_slice("=", 1)), 0.0)

	var game := root.get_node("Game")
	game.automated = true
	game.mouse_facing = true  # autopilot & monkey aim through aim_override

	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 12:
		await process_frame

	_hero = get_first_node_in_group("hero") as Node3D
	if _hero == null:
		_check(false, "scene has a hero")
		_finish()
		return
	_hero.set("god_mode", true)
	_hero.set("aim_override_on", true)

	# Spawn Caster + Summoner alongside the arena's Hooded Cultist (3-enemy mixed crowd).
	var spawner := get_first_node_in_group("monster_spawner")
	if spawner != null:
		spawner.call("set_mix", 1, 1)
		spawner.call("set_mix", 2, 1)
		spawner.call("spawn_mix")
	for i in 4:
		await physics_frame

	var enemies := get_nodes_in_group("enemy")
	_check(enemies.size() >= 3, "soak arena spawned mixed crowd (enemies=%d)" % enemies.size())

	# Phase 1: Autopilot soak cycling Wanderer -> Guardian -> Duelist (god mode on)
	_bot = (load("res://scripts/core/benchmark.gd") as GDScript).new()
	_bot.set("measure", false)
	_bot.set("keep_class", true)
	root.add_child(_bot)

	var per_class := _soak_s / 3.0
	var soak_samples := []
	var sim_t := 0.0
	var next_sample := 0.0
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	for cls in [1, 2, 3]:
		_hero.call("switch_class", cls)
		_hero.set("god_mode", true)
		_hero.set("aim_override_on", true)
		var cls_t := 0.0
		while cls_t < per_class:
			_hero.set("god_mode", true)
			_aim_bot_at_nearest()
			await physics_frame
			cls_t += dt
			sim_t += dt
			_tick_invariants("soak")
			if sim_t >= next_sample:
				soak_samples.append(_mem_sample(sim_t))
				next_sample += SAMPLE_EVERY_S
		print("[soak] phase=soak class=%s done (%.1f s sim, hp=%.0f)" % [CLASS_NAMES[cls], cls_t, float(_hero.get("hp"))])
	_bot.queue_free()
	_bot = null
	_release_all()
	await physics_frame
	soak_samples.append(_mem_sample(sim_t))
	_check_growth(soak_samples, "soak")

	# Phase 2: Seeded random-input monkey across all 3 classes (god mode on)
	if _monkey_s > 0.0:
		var rng := RandomNumberGenerator.new()
		rng.seed = 12345
		var monkey_samples := []
		var m_t := 0.0
		var next_m := 0.0
		var actions_move := [&"move_left", &"move_right", &"move_up", &"move_down"]
		var next_switch := 10.0
		var cur_cls := 1
		_hero.call("switch_class", cur_cls)
		_hero.set("god_mode", true)
		_hero.set("aim_override_on", true)
		while m_t < _monkey_s:
			_hero.set("god_mode", true)
			if m_t >= next_switch:
				cur_cls = (cur_cls % 3) + 1
				_hero.call("switch_class", cur_cls)
				_hero.set("god_mode", true)
				_hero.set("aim_override_on", true)
				next_switch += 10.0
			if rng.randf() < 0.08:
				for a in actions_move:
					Input.action_release(a)
				for a in actions_move:
					if rng.randf() < 0.35:
						Input.action_press(a)
			_rand_tap(rng, &"attack", 0.06)
			_rand_tap(rng, _hero.call("evade_action"), 0.025)
			_rand_tap(rng, &"crescent", 0.025)
			_rand_tap(rng, &"counter", 0.025)
			_rand_tap(rng, &"skill_r", 0.02)
			_rand_tap(rng, [&"shield_bash", &"leaping_slash", &"combo"][rng.randi() % 3], 0.03)
			if rng.randf() < 0.02:
				if Input.is_action_pressed(&"block"):
					Input.action_release(&"block")
				else:
					Input.action_press(&"block")
			if rng.randf() < 0.06:
				var near := _nearest_enemy()
				if near != null and rng.randf() < 0.65:
					_hero.set("aim_override", near.global_position)
				else:
					_hero.set("aim_override", Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-4.0, 4.0)))
			await physics_frame
			m_t += dt
			_tick_invariants("monkey")
			if m_t >= next_m:
				monkey_samples.append(_mem_sample(m_t))
				next_m += SAMPLE_EVERY_S
		_release_all()
		monkey_samples.append(_mem_sample(m_t))
		_check_growth(monkey_samples, "monkey")

	_check(_bounds_reported.is_empty(), "all actors stayed finite and inside arena bounds (violations=%d)" % _bounds_reported.size())
	_check(_stuck_reported.is_empty(), "hero never got stuck in any action state (violations=%d)" % _stuck_reported.size())
	# A normal hit-stop can be running when the last tick ends: wait (real time, up to 3 s) for it to
	# finish before judging the final time_scale. A scale that stays slowed still fails.
	var wait_until := Time.get_ticks_msec() + 3000
	while Engine.time_scale < 0.999 and Time.get_ticks_msec() < wait_until:
		await process_frame
	_check(not _slow_reported and is_equal_approx(Engine.time_scale, 1.0),
			"Engine.time_scale never stuck slowed (current=%.2f)" % Engine.time_scale)
	_check(int(_hero.get("state")) != 5, "god mode kept hero alive throughout soak/monkey (state=%d)" % int(_hero.get("state")))
	_finish()


func _rand_tap(rng: RandomNumberGenerator, action: StringName, prob: float) -> void:
	if rng.randf() < prob:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _release_all() -> void:
	for a in [&"move_left", &"move_right", &"move_up", &"move_down", &"attack", &"block", &"dash", &"roll", &"step_back", &"crescent", &"counter", &"skill_r", &"shield_bash", &"leaping_slash", &"combo"]:
		Input.action_release(a)


func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for n in get_nodes_in_group("enemy"):
		var m := n as Node3D
		if m == null or not is_instance_valid(m) or int(m.get("state")) == 6:  # Monster.State.DEAD
			continue
		var d := m.global_position.distance_squared_to(_hero.global_position)
		if d < best_d:
			best_d = d
			best = m
	return best


func _aim_bot_at_nearest() -> void:
	if _bot == null:
		return
	var near := _nearest_enemy()
	if near != null:
		_bot.set("_monster", near)


func _tick_invariants(phase: String) -> void:
	var game := root.get_node("Game")
	var lim: float = float(game.get("tuning").get("arena_half_extent")) + 0.05
	var role_name: String = CLASS_NAMES.get(int(_hero.get("role")), "unknown")
	# 1. Actor position finiteness & arena bounds
	var actors := [_hero]
	for e in get_nodes_in_group("enemy"):
		actors.append(e)
	for a in actors:
		if a == null or not is_instance_valid(a):
			continue
		var p: Vector3 = (a as Node3D).global_position
		var key := "%s:%s" % [phase, a.name]
		if not p.is_finite() or absf(p.x) > lim or absf(p.z) > lim or absf(p.y) > 0.05:
			if not _bounds_reported.has(key):
				_bounds_reported[key] = true
				_check(false, "%s (%s): %s out of bounds or non-finite (pos=%s, limit=%.2f)" % [role_name, phase, a.name, p, lim])
	# 2. Hero stuck state
	var st: int = int(_hero.get("state"))
	var st_t: float = float(_hero.get("state_time"))
	if st in STUCK_STATES and st_t > MAX_STATE_TIME:
		var skey := "%s:%s:%d" % [phase, role_name, st]
		if not _stuck_reported.has(skey):
			_stuck_reported[skey] = true
			_check(false, "%s (%s): hero stuck in state %d for %.2f s (limit %.1f s)" % [role_name, phase, st, st_t, MAX_STATE_TIME])
	# 3. Engine.time_scale stuck slowed
	if Engine.time_scale < 0.99:
		if _slow_start_ms < 0:
			_slow_start_ms = Time.get_ticks_msec()
		elif not _slow_reported and (Time.get_ticks_msec() - _slow_start_ms) / 1000.0 > MAX_SLOW_REAL_S:
			_slow_reported = true
			_check(false, "%s (%s): Engine.time_scale stuck at %.2f for >%.1f s" % [role_name, phase, Engine.time_scale, MAX_SLOW_REAL_S])
	else:
		_slow_start_ms = -1


func _mem_sample(sim_s: float) -> Array:
	return [
		snappedf(sim_s, 0.1),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
	]


func _check_growth(samples: Array, phase: String) -> void:
	print("[soak] %s samples (s, nodes, orphans, static_MB): %s" % [phase, str(samples)])
	if samples.size() < 2:
		return
	var a: Array = samples[1] if samples.size() >= 3 else samples[0]
	var b: Array = samples[samples.size() - 1]
	_check(int(b[1]) <= int(a[1]) + 50,
			"%s stability: node count stays flat (%d -> %d)" % [phase, int(a[1]), int(b[1])])
	_check(int(b[2]) <= int(a[2]) + 20,
			"%s stability: orphan node count stays flat (%d -> %d)" % [phase, int(a[2]), int(b[2])])
	_check(float(b[3]) <= float(a[3]) * 1.25 + 8.0,
			"%s stability: static memory stays flat (%.1f -> %.1f MB)" % [phase, float(a[3]), float(b[3])])


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("[soak] %s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _finish() -> void:
	print("[soak] checks %d failed %d" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
