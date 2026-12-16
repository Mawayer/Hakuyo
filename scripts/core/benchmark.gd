extends Node
## Autopilot + benchmark (added by Game for --autopilot / --benchmark).
##
## The autopilot plays the hero through real input actions: it walks in, chains
## combos, and against the monster's telegraphed attacks it either holds block or
## dashes through, then punishes the recovery.
## God mode stays on so a run never ends early. Aim goes through the hero's aim
## override, so the real mouse cursor is never moved.
##
## --benchmark: VSync off, no FPS cap; WARMUP s, then PHASE s at Low and PHASE s at
## Medium. It prints average FPS, 1% low FPS, worst frame time and peak draw calls
## and triangles, writes benchmark_last.txt in the project folder, then quits.

## Seconds measured per quality (override with --bench-seconds=N).
var PHASE := 30.0
const WARMUP := 3.0
const MAX_FRAMES := 120000

var measure := false
## --bench-medium-first: run Medium before Low (to spot thermal throttling).
var _order := [0, 1]

var _hero: Hero
var _monster: Monster
var _rig: Node
var _pressed := {}
var _release_next: Array[StringName] = []
var _think := 0.0
var _dash_timer := 2.0
var _defend_choice := 0
var _defended := false

# measurement
var _phase := -1  # -1 warm-up, 0 Low, 1 Medium, 2 done
var _phase_time := 0.0
var _frames := PackedFloat32Array()
var _count := 0
var _peak_draws := 0
var _peak_tris := 0
## Set by a tool that picked the class itself (stress_test.gd --class=).
var keep_class := false
var _last_us := 0
var _report := []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_frames.resize(MAX_FRAMES)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bench-seconds="):
			PHASE = maxf(float(arg.get_slice("=", 1)), 1.0)
		elif arg == "--bench-medium-first":
			_order = [1, 0]
	if measure:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		Game.set_quality(Game.Quality.LOW)
		print("[bench] warm-up %.0f s, then %.0f s per quality, VSync off" % [WARMUP, PHASE])


func _physics_process(delta: float) -> void:
	for a in _release_next:
		Input.action_release(a)
		_pressed.erase(a)
	_release_next.clear()
	if not _bind():
		return
	_hero.god_mode = measure or not Game.crossing
	if _hero.state == Hero.State.DEAD:
		if Game.crossing:
			print("[crossing] FAIL: hero fell")
			get_tree().quit(1)
			return
		Game.restart()
		return
	_drive(delta)


func _bind() -> bool:
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group("hero") as Hero
		_monster = get_tree().get_first_node_in_group("enemy") as Monster
		_rig = get_tree().get_first_node_in_group("camera_rig")
		if _hero:
			_hero.aim_override_on = true
			# the autopilot blocks, so in the arena it plays the Guardian (unless a tool picked a class)
			if _hero.role == Hero.Role.FISTS and not keep_class:
				_hero.switch_class(Hero.Role.LANCER)
	return _hero != null and _monster != null and _rig != null


func _drive(delta: float) -> void:
	var to := CombatMath.flat(_monster.global_position - _hero.global_position)
	var dist := to.length()
	var dir := to.normalized() if dist > 0.01 else _hero.forward()
	_hero.aim_override = _monster.global_position
	if Game.crossing:
		var c = get_tree().current_scene
		if c.stage == c.Stage.WAIT: return
		if c.stage == c.Stage.HOME:
			_steer(Vector3.ZERO)
			_hold(&"block", false)
			if c.age>1.3:
				if measure:
					Game.restart()
				elif "--trial-check" in OS.get_cmdline_user_args():
					var ok: bool = c.returned == 3 and c.impacts>0 and _hero.counters_landed>0 and c.bells>0 and c.dodges>0 and _hero.hp>0
					print("[crossing] ", "PASS" if ok else "FAIL", " time ",c.elapsed," seconds")
					get_tree().quit(0 if ok else 1)
			return
		if c.stage == c.Stage.LETTER:
			_hold(&"block",false)
			_steer(_hero.global_position.direction_to(c.seal))
			return
		if c.warning > 0 and c.warning < 0.43 and _hero.global_position.distance_to(c.seal)<1.68:
			_hold(&"block",false)
			_steer(-_hero.global_position.normalized() if _hero.global_position.length()>1.5 else dir)
			if _hero.state != Hero.State.DASH: _tap(&"dash")
			return
		if _hero.counter_window > 0 and _hero.counter_cd <= 0 and dist < 1.8:
			_hold(&"block", false)
			_tap(&"counter")
			return
		if _hero.crescent_cd <= 0 and _hero.reserve.mp >= Hero.CRESCENT_COST and dist>1.1 and dist<5.9 and _hero.state==Hero.State.MOVE and _monster.can_be_hit():
			_hold(&"block",false)
			_tap(&"crescent")
			return
	var alive := _monster.state != Monster.State.DEAD

	# --- defend against the telegraphed attack (alternate block / dash through)
	if alive and _monster.state == Monster.State.WINDUP and dist < 3.0:
		var t := Game.tuning
		if _monster.state_time >= t.monster_windup - (0.32 if Game.crossing else 0.1) and not _defended:
			_defended = true
			_defend_choice = 0 if Game.crossing and _hero.counter_cd<=0 else (_defend_choice + 1) % 2
			if _defend_choice == 1:
				_steer(dir)  # dash through the swipe
				_tap(&"dash")
			else:
				_hold(&"block", true)
		if _defend_choice == 0 or not _defended:
			_steer(Vector3.ZERO)
			return
	else:
		_defended = false
		if _pressed.has(&"block") and _hero.state_time > 0.35 and (not Game.crossing or _monster.state != Monster.State.ATTACK):
			_hold(&"block", false)
			_tap(&"attack")  # punish the recovery

	if not alive:
		# circle the arena while it respawns
		var tang := Vector3(-_hero.global_position.z, 0, _hero.global_position.x).normalized()
		_steer((tang - _hero.global_position * 0.15).normalized())
		return
	_think -= delta
	_dash_timer -= delta
	if dist > 1.25:
		_steer(dir)
		if _dash_timer <= 0.0 and dist > 3.0:
			_dash_timer = 2.5
			_tap(&"dash")  # dash in to close the gap
		return
	_steer(Vector3.ZERO)
	if _think <= 0.0:
		_think = 0.22
		_tap(&"attack")


## Converts a world XZ direction into the screen-relative WASD actions.
func _steer(world_dir: Vector3) -> void:
	var right: Vector3 = _rig.ground_right()
	var up: Vector3 = _rig.ground_up()
	var vx := world_dir.dot(right)
	var vy := -world_dir.dot(up)
	_axis(&"move_right", &"move_left", vx)
	_axis(&"move_down", &"move_up", vy)


func _axis(pos: StringName, neg: StringName, v: float) -> void:
	if v > 0.05:
		Input.action_press(pos, clampf(v, 0.0, 1.0))
		Input.action_release(neg)
	elif v < -0.05:
		Input.action_press(neg, clampf(-v, 0.0, 1.0))
		Input.action_release(pos)
	else:
		Input.action_release(pos)
		Input.action_release(neg)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	_pressed[action] = true
	_release_next.append(action)


func _hold(action: StringName, on: bool) -> void:
	if on:
		Input.action_press(action)
		_pressed[action] = true
	else:
		Input.action_release(action)
		_pressed.erase(action)


# ================================================================ measurement
func _process(_delta: float) -> void:
	if not measure:
		return
	var now := Time.get_ticks_usec()
	if _last_us == 0:
		_last_us = now
		return
	var dt := (now - _last_us) / 1_000_000.0
	_last_us = now
	_phase_time += dt
	if _phase == -1:
		if _phase_time >= WARMUP:
			_start_phase(0)
		return
	if _phase_time < 0.0 or _phase == 2:
		return
	if _count < MAX_FRAMES:
		_frames[_count] = dt
		_count += 1
	_peak_draws = maxi(_peak_draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_peak_tris = maxi(_peak_tris, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	if _phase_time >= PHASE:
		_finish_phase()


func _start_phase(p: int) -> void:
	_phase = p
	_phase_time = 0.0
	_count = 0
	_peak_draws = 0
	_peak_tris = 0
	Game.set_quality(Game.Quality.LOW if _order[p] == 0 else Game.Quality.MEDIUM)


func _finish_phase() -> void:
	var times := _frames.slice(0, _count)
	var total := 0.0
	var worst := 0.0
	for x in times:
		total += x
		worst = maxf(worst, x)
	times.sort()
	var n1 := maxi(int(_count * 0.01), 1)
	var low_sum := 0.0
	for i in n1:
		low_sum += times[_count - 1 - i]
	var avg_fps := _count / maxf(total, 0.0001)
	var low_fps := n1 / maxf(low_sum, 0.0001)
	var line := "%-6s  avg %6.1f FPS   1%% low %6.1f FPS   worst frame %5.1f ms   frames %d   peak draw calls %d   peak triangles %d   render scale %.2f" % [
		Game.quality_name(), avg_fps, low_fps, worst * 1000.0, _count, _peak_draws, _peak_tris, get_viewport().scaling_3d_scale]
	print("[bench] " + line)
	_report.append(line)
	if _phase == 0 and not "--low-only" in OS.get_cmdline_user_args():
		_start_phase(1)
		_phase_time = -WARMUP * 0.5  # short settle after the quality switch (not measured)
		_count = 0
		return
	_phase = 2
	var header := "Hakuyo benchmark  %s\nGPU: %s\nWindow %s, VSync off, %.0f s per quality, autopilot combat, god mode\n" % [
		Time.get_datetime_string_from_system(), RenderingServer.get_video_adapter_name(),
		DisplayServer.window_get_size(), PHASE]
	var text := header + "\n".join(_report) + "\n"
	var destination := OS.get_executable_path().get_base_dir().path_join("benchmark_last.txt") if OS.has_feature("template") else ProjectSettings.globalize_path("res://benchmark_last.txt")
	var f := FileAccess.open(destination,FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()
	print("[bench] done -> benchmark_last.txt")
	Engine.time_scale = 1.0
	get_tree().quit()
