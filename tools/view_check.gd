extends Node
## The checks that need a real window and renderer: screen-relative keys, mouse aim through the
## camera, zoom limits and framing, and the F3 panel taking the mouse. It moves the mouse: don't
## touch it while it runs.
##   godot --path . -- --view-check
## Prints PASS/FAIL lines and quits with exit code 0 (all pass) or 1.

var _fails := 0
var _checks := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	await _frames(10)
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	var rig := get_tree().get_first_node_in_group("camera_rig")
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	if hero == null or rig == null or monster == null:
		_check(false, "scene has hero, camera rig and a monster")
		_finish()
		return
	var cam: Camera3D = rig.camera
	Game.mouse_facing = true  # F10's mouse aim: aim_point follows the cursor
	monster.passive = true
	monster.global_position = Vector3(-3.5, 0, -3.5)
	print("[view] window %s, viewport visible rect %s" % [DisplayServer.window_get_size(), get_viewport().get_visible_rect().size])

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
	await _panel_mouse_tests(hero, cam)
	_finish()


## The mouse belongs to the F3 panel only while over it.
func _panel_mouse_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	_press_key(KEY_F3)
	hero.global_position = Vector3(0, 0, 1)
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()
	monster.global_position = Vector3(0, 0, -0.3)
	monster.reset_physics_interpolation()
	await _seconds(1.0)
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
	_press_key(KEY_F3)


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


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("[view] %s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _finish() -> void:
	print("[view] checks %d failed %d" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
