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
	_finish()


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
