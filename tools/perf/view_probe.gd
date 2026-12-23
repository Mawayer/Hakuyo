extends SceneTree
## How much of an enemy straight ahead the hero covers over the shoulder, for a few shoulder offsets and
## heights. With --perf instead: Region 1's frame rate on Medium.
##   godot --path . -s tools/perf/view_probe.gd [-- --perf]
func _initialize() -> void:
	create_timer(75.0, true, false, true).timeout.connect(func() -> void: print("[view] timed out"); quit(3))
	_run.call_deferred()

func _rect(cam: Camera3D, at: Vector3, r: float, h: float) -> Rect2:
	var out := Rect2(cam.unproject_position(at + Vector3.UP * h * 0.5), Vector2.ZERO)
	for x in [-r, r]:
		for y in [0.0, h]:
			for z in [-r, r]:
				out = out.expand(cam.unproject_position(at + Vector3(x, y, z)))
	return out

func _run() -> void:
	var game := root.get_node("Game")
	game.automated = true
	game.mouse_facing = true
	if "--perf" in OS.get_cmdline_user_args():
		await _perf(game)
		quit()
		return
	game.start_class = 3
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40: await process_frame
	var hero: Node3D = get_first_node_in_group("hero")
	var foe: Node3D = get_first_node_in_group("enemy")
	var rig: Node = get_first_node_in_group("camera_rig")
	hero.god_mode = true
	foe.passive = true
	foe.set_physics_process(false)
	var t: Resource = game.tuning
	var iso: Camera3D = rig.camera
	var hr := _rect(iso, hero.global_position, 0.3, 1.2)
	print("[view] iso: hero %.0f px tall of 1080 at the start zoom (size %.2f)" % [hr.size.y * 1080.0 / root.size.y, iso.size])
	rig.set_mode(1, false)
	rig.ots_yaw = 0.0
	for setup in [[0.32, 1.15, -18.0, 4.6, "today"], [0.55, 1.5, -18.0, 5.4, "5.4 m, pivot 1.5, shoulder 0.55, player's pitch -18"],
			[0.8, 1.6, -18.0, 5.8, "5.8 m, pivot 1.6, shoulder 0.8, player's pitch -18"], [0.8, 1.6, -28.0, 5.8, "the same, pitch -28"]]:
		t.ots_shoulder_x = setup[0]
		t.ots_pivot_height = setup[1]
		rig.ots_pitch = deg_to_rad(setup[2])
		rig.ots_distance = setup[3]
		await create_timer(1.0, true, false, true).timeout
		for d in [0.9, 1.5, 3.0, 5.0]:
			hero.global_position = Vector3(0, 0, 3)
			foe.global_position = Vector3(0, 0, 3 - d)
			hero.reset_physics_interpolation(); foe.reset_physics_interpolation()
			await create_timer(0.7, true, false, true).timeout
			var a := _rect(rig.camera, hero.global_position, 0.3, 1.2)
			var b := _rect(rig.camera, foe.global_position, 0.38, 1.15)
			var o := a.intersection(b)
			print("[view] ots %s: enemy at %.1f m, %.0f%% covered by the hero, hero %.0f px tall" % [setup[4], d, 100.0 * o.get_area() / maxf(b.get_area(), 1.0), a.size.y * 1080.0 / root.size.y])
	quit()

func _perf(game: Node) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_position(Vector2i.ZERO)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var world: Node = load("res://scenes/dusk_coast.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	for i in 60: await process_frame
	world = get_first_node_in_group("story_world")
	world.hero.god_mode = true
	await world._prime()
	var passes := [[0, true], [0, false], [0, true]] if "--swap" in OS.get_cmdline_user_args() else [[0, false], [0, false], [0, true]] if "--passes" in OS.get_cmdline_user_args() else [[0, false], [0, true], [1, false], [1, true]]
	for pass_: Array in passes:
			var quality: int = pass_[0]
			var ots: bool = pass_[1]
			game.set_quality(quality)
			var spikes := []
			var all: Array[float] = []
			var draws := 0
			for p: Vector3 in [Vector3(60, 2.35, -61), Vector3(82, 3.5, -78), Vector3(214, 12.5, -176)]:
				world.rig.set_mode(1 if ots else 0, false)
				world.hero.global_position = world.ground.on_floor(p + Vector3.UP * 0.5)
				world.hero.reset_physics_interpolation()
				await create_timer(1.0, true, false, true).timeout
				var from := Time.get_ticks_usec()
				var last := from
				while last - from < 3000000:
					await process_frame
					var now := Time.get_ticks_usec()
					all.append((now - last) / 1000.0)
					if now - last > 20000: spikes.append("%.0f ms at %.2f s" % [(now - last) / 1000.0, (last - from) / 1e6])
					last = now
					draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			all.sort()
			var sum := 0.0
			for ms in all: sum += ms
			var tail := all.slice(-maxi(1, all.size() / 100))
			var slow := 0.0
			for ms: float in tail: slow += ms
			print("[view] %s %s, three camps: %d FPS, %d at the 1%% low, worst %.1f ms, %d draws" % [["Low", "Medium"][quality], "ots" if ots else "iso", 1000.0 * all.size() / sum, 1000.0 * tail.size() / slow, all[-1], draws])
			print("[view]    frames over 20 ms: %d of %d: %s" % [spikes.size(), all.size(), ", ".join(spikes.slice(0, 14))])
