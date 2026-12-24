extends SceneTree
## Frame times while the hero really walks the Dusk Coast's road and fights what he meets, in both cameras,
## and where the time of the slow frames went. See docs/PERF_BUDGET.md.
##
##   godot --path . -s tools/perf/walk_test.gd -- [--order=iso,tera] [--from=40] [--metres=70] [--settle=12] [--quality=low|medium] [--reach=<metres seen over the shoulder>] [--csv=<file>]
##
## Run it only when no other Godot is running (tools/godot.ps1). VSync off, 1920x1080 window, the island drawn once
## first as for a player. Distances are metres along the main road (403 m). He can't die, and he fells what comes near.
## --from=40,100 starts the first pass at 40 m and the second at 100. Run it twice with --order=iso,tera and --order=tera,iso: the pass that goes first pays for what is new.
##
## A frame here runs from one finished picture to the next, and its time is split in five:
##   ticks    the scripts and animation of its physics ticks
##   engine   the rest of the time before the frame's scripts: collisions, window events, sound
##   scripts  the frame's own scripts
##   hud      what follows them: deferred calls and the HUD's drawing
##   picture  the renderer, with any wait for the graphics card

const STUCK := 1.2  ## seconds without progress before he is carried past what holds him

## Notes the time at the start or the end of every tick and frame: one runs before all other nodes, one after.
class Clock:
	extends Node
	var last := false
	var log_: Dictionary

	func _init(at_end: bool, into: Dictionary) -> void:
		last = at_end
		log_ = into
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = 100000 if at_end else -100000
		process_physics_priority = process_priority

	func _physics_process(_delta: float) -> void:
		if last:
			log_.physics += Time.get_ticks_usec() - int(log_.tick_from)
			log_.ticks += 1
		else:
			log_.tick_from = Time.get_ticks_usec()

	func _process(_delta: float) -> void:
		if last:
			log_.frame_to = Time.get_ticks_usec()
		else:
			log_.frame_from = Time.get_ticks_usec()

var _log := {"physics": 0, "ticks": 0, "tick_from": 0, "frame_from": 0, "frame_to": 0, "draw_from": 0}
var _rows: Array[PackedFloat32Array] = []
var _view := ""
var _last := 0
var _order := ["iso", "tera"]
var _from := 40.0
var _starts := PackedFloat64Array([40.0])
var _settle := 12.0  ## seconds he stands before each pass: in the first eight or so after loading, pictures still come late now and then
var _metres := 70.0
var _quality := 0
var _csv := ""
var _reach := 0.0  ## 0: the island's own
var _world: Node
var _hero: Node3D
var _road: Path3D
var _at := 0.0
var _walking := false
var _held := 0.0
var _carried := 0
var _swing := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		var v := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--order": _order = Array(v.split(","))
			"--from": _starts = v.split_floats(",")
			"--settle": _settle = float(v)
			"--metres": _metres = float(v)
			"--quality": _quality = 1 if v == "medium" else 0
			"--csv": _csv = v
			"--reach": _reach = float(v)
	var game := root.get_node("Game")
	game.automated = true
	game.mouse_facing = true
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_position(Vector2i.ZERO)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	change_scene_to_file("res://scenes/dusk_coast.tscn")
	for i in 30:
		await process_frame
	_world = current_scene
	_hero = _world.hero
	_road = _world.coast.get_node("Island/MainRoad")
	if _reach > 0.0:
		_world.coast.reach = _reach
	_hero.god_mode = true
	_hero.attack_mult = 4.0  # so he fells what he meets, and the walk has deaths, drops and EXP in it
	_hero.aim_override_on = true
	game.set_quality(_quality)
	var card := Time.get_ticks_msec()
	await _world._prime()
	print("[walk] loading card %.1f s, %.0f MB of memory, %.0f MB on the graphics card" % [(Time.get_ticks_msec() - card) / 1000.0,
			OS.get_static_memory_usage() / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6])
	root.add_child(Clock.new(false, _log))
	root.add_child(Clock.new(true, _log))
	physics_frame.connect(_walk)
	RenderingServer.frame_pre_draw.connect(func() -> void: _log.draw_from = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(_note)
	print("[walk] %s, %s, %.0f m of the %.0f m road, from %s, order %s" % [RenderingServer.get_video_adapter_name(), game.quality_name(),
			_metres, _road.curve.get_baked_length(), _starts, ", ".join(_order)])
	for i in _order.size():
		_from = _starts[mini(i, _starts.size() - 1)]
		await _pass(_order[i])
	if _csv != "":
		var f := FileAccess.open(_csv, FileAccess.WRITE)
		f.store_line("tera,metre,ms,ticks,ticks_ms,engine_ms,scripts_ms,hud_ms,picture_ms,draws,awake")
		for r in _rows:
			f.store_line(",".join(Array(r).map(func(x: float) -> String: return str(snappedf(x, 0.01)))))
	quit()


func _pass(view: String) -> void:
	_world.camps.sleep_all()
	_world.rig.set_mode(1 if view == "tera" else 0, false)
	_at = _from
	_carried = 0
	_hero.global_position = _spot(_at)
	_hero.reset_physics_interpolation()
	await create_timer(_settle, true, false, true).timeout
	var first := _rows.size()
	var from := Time.get_ticks_msec()
	_view = view
	_last = 0
	_walking = true
	while _at < _from + _metres and Time.get_ticks_msec() - from < 90_000:
		await process_frame
	_walking = false
	for a: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"attack"]:
		Input.action_release(a)
	_report(view, _rows.slice(first), (Time.get_ticks_msec() - from) / 1000.0)


## A picture is finished: where the time since the one before went.
func _note() -> void:
	var now := Time.get_ticks_usec()
	if _walking and _last > 0:
		_rows.append(PackedFloat32Array([1.0 if _view == "tera" else 0.0, _at, (now - _last) / 1000.0, _log.ticks, _log.physics / 1000.0,
				(_log.frame_from - _last - _log.physics) / 1000.0, (_log.frame_to - _log.frame_from) / 1000.0, (_log.draw_from - _log.frame_to) / 1000.0,
				(now - _log.draw_from) / 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), _world.camps.active()]))
	_log.physics = 0
	_log.ticks = 0
	_last = now


func _spot(metre: float) -> Vector3:
	return _world.ground.on_floor(_road.to_global(_road.curve.sample_baked(metre)) + Vector3.UP * 0.5)


## Every tick: the keys that take him to a point a little further down the road, and a cut at what is close.
func _walk() -> void:
	if not _walking:
		return
	var delta := 1.0 / Engine.physics_ticks_per_second
	var here := _hero.global_position
	var ahead := _road.curve.get_closest_offset(_road.to_local(here))
	if ahead > _at + 0.02 and ahead < _at + 6.0:
		_at = ahead
		_held = 0.0
	else:
		_held += delta
		if _held > STUCK:  # a fence, a crowd: past it
			_at += 1.5
			_held = 0.0
			_carried += 1
			_hero.global_position = _spot(_at)
			_hero.reset_physics_interpolation()
	var goal := _road.to_global(_road.curve.sample_baked(_at + 1.6))
	var way := Vector3(goal.x - here.x, 0, goal.z - here.z).normalized()
	var rig: Node = _world.rig
	if rig.is_ots():
		rig.ots_yaw = lerp_angle(rig.ots_yaw, atan2(-way.x, -way.z), 3.0 * delta)
	var x := way.dot(rig.ground_right())
	var y := way.dot(rig.ground_up())
	_press(&"move_right", maxf(x, 0.0))
	_press(&"move_left", maxf(-x, 0.0))
	_press(&"move_up", maxf(y, 0.0))
	_press(&"move_down", maxf(-y, 0.0))
	var foe: Node3D = null
	for e: Node3D in get_nodes_in_group("enemy"):
		if e.can_be_hit() and e.global_position.distance_to(here) < 1.7:
			foe = e
	_hero.aim_override = (foe.global_position - here).normalized() if foe else way
	_swing -= delta
	if foe and _swing <= 0.0:
		_swing = 0.5
		Input.action_press(&"attack")
	elif _swing < 0.4:
		Input.action_release(&"attack")


func _press(action: StringName, strength: float) -> void:
	if strength > 0.05:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _report(view: String, rows: Array[PackedFloat32Array], seconds: float) -> void:
	var times: Array[float] = []
	var draws := 0.0
	var awake := 0.0
	for r in rows:
		times.append(r[2])
		draws = maxf(draws, r[9])
		awake = maxf(awake, r[10])
	times.sort()
	var tail := times.slice(-maxi(1, times.size() / 100))
	var slow: float = tail.reduce(func(a: float, b: float) -> float: return a + b)
	print("[walk] %s: %.0f FPS, %.0f at the 1%% low, worst %.1f ms, %.0f frames over 16.7 ms and %d over 33 in %.0f s, most %.0f draws, %.0f awake, carried %d times" % [
			view, rows.size() / seconds, 1000.0 * tail.size() / slow, times[-1],
			times.filter(func(t: float) -> bool: return t > 16.7).size(), times.filter(func(t: float) -> bool: return t > 33.3).size(), seconds, draws, awake, _carried])
	for band: Array in [["usual", 0.0, 12.0], ["slow", 16.7, 1e9]]:
		var sum := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
		var n := 0
		for r in rows:
			if r[2] >= band[1] and r[2] < band[2]:
				n += 1
				for i in 7:
					sum[i] += r[i + 2]
		if n > 0:
			print("[walk]   %s frames (%d): %.1f ms with %.1f ticks: ticks %.1f, engine %.1f, scripts %.1f, hud %.1f, picture %.1f" % [
					band[0], n, sum[0] / n, sum[1] / n, sum[2] / n, sum[3] / n, sum[4] / n, sum[5] / n, sum[6] / n])
	var worst := rows.duplicate()
	worst.sort_custom(func(a: PackedFloat32Array, b: PackedFloat32Array) -> bool: return a[2] > b[2])
	for r in worst.slice(0, 8):
		print("[walk]     %.1f ms at metre %.0f with %.0f ticks: ticks %.1f, engine %.1f, scripts %.1f, hud %.1f, picture %.1f; %.0f awake" % [
				r[2], r[1], r[3], r[4], r[5], r[6], r[7], r[8], r[10]])
