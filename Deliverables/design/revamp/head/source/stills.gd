extends SceneTree
## Lior's six stills: front, three-quarter and side in both cameras, close and at the game's own distance. -- --out=<folder> --where=<scene>
var out := ""
var where := "dusk_coast"
func _initialize() -> void:
	create_timer(100.0, true, false, true).timeout.connect(func() -> void: print("[stills] timed out"); quit(3))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--where="): where = a.trim_prefix("--where=")
	_run.call_deferred()
func _sec(s: float) -> void: await create_timer(s, true, false, true).timeout
func _frames(n: int) -> void:
	for i in n: await RenderingServer.frame_post_draw
func _run() -> void:
	var game = root.get_node("Game"); game.automated = true; game.start_class = 3
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED); DisplayServer.window_set_size(Vector2i(1600, 900))
	root.add_child(load("res://scenes/%s.tscn" % where).instantiate())
	await _sec(4.0 if where != "main" else 1.5)
	var hero = get_first_node_in_group("hero"); var rig = get_first_node_in_group("camera_rig")
	hero.god_mode = true
	for e in get_nodes_in_group("enemy"): e.visible = false; e.set_physics_process(false)
	if where == "dusk_coast":
		hero.global_position = get_first_node_in_group("story_world").ground.on_floor(Vector3(91, 1.5, -31) + Vector3.UP * 0.5); hero.reset_physics_interpolation()
	rig.zoom_target = game.tuning.camera_start_size; rig.ots_distance = 4.6
	await _sec(1.5)
	for n in root.find_children("*", "CanvasLayer", true, false): n.visible = false
	hero.combat_time = 0.0
	for ots in [false, true]:
		paused = false
		rig.set_mode(1 if ots else 0, false); rig.ots_yaw = deg_to_rad(45.0)
		await _sec(1.5)
		for view: Array in [["front", 0.0], ["threequarter", 38.0], ["side", 90.0], ["back", 180.0], ["left", -90.0], ["threeleft", -38.0]]:
			paused = false
			var cam: Camera3D = root.get_viewport().get_camera_3d()
			hero.facing_yaw = deg_to_rad(45.0 + 180.0 + view[1]); hero.rotation.y = hero.facing_yaw; hero.reset_physics_interpolation()
			hero.set_physics_process(false)
			await _sec(0.4)
			paused = true
			var was := cam.global_transform; var size := cam.size
			await _frames(3)
			root.get_texture().get_image().save_png("%s/far_%s_%s.png" % [out, "ots" if ots else "iso", view[0]])
			var at: Vector3 = hero.global_position + Vector3.UP * 0.86
			if ots:
				var b := Basis.from_euler(Vector3(deg_to_rad(-6.0), deg_to_rad(45.0), 0)); cam.global_transform = Transform3D(b, at + b.z * 1.12)
			else:
				cam.size = 0.92; cam.global_position = at + cam.global_basis.z * 14.0
			cam.reset_physics_interpolation()
			await _frames(4)
			var img := root.get_texture().get_image(); var s := img.get_size()
			img.get_region(Rect2i((s.x - s.y) / 2, 0, s.y, s.y)).save_png("%s/near_%s_%s.png" % [out, "ots" if ots else "iso", view[0]])
			cam.global_transform = was; cam.size = size
	print("[stills] done"); quit()
