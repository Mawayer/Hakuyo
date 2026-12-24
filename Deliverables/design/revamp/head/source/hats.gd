extends SceneTree
## Every helmet and hat on his head: three turns each, over the shoulder. -- --out=<png>
var out := ""
func _initialize() -> void:
	create_timer(100.0, true, false, true).timeout.connect(func() -> void: print("[hats] timed out"); quit(3))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	_run.call_deferred()
func _sec(s: float) -> void: await create_timer(s, true, false, true).timeout
func _run() -> void:
	var game = root.get_node("Game"); game.automated = true; game.start_class = 3
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED); DisplayServer.window_set_size(Vector2i(900, 900))
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await _sec(1.2)
	var hero = get_first_node_in_group("hero"); var rig = get_first_node_in_group("camera_rig")
	for e in get_nodes_in_group("enemy"): e.visible = false; e.set_physics_process(false)
	for n in root.find_children("*", "CanvasLayer", true, false): n.visible = false
	hero.combat_time = 0.0; rig.set_mode(1, false); await _sec(0.8); rig.set_process(false)
	var sets := [[{&"helmet": &"arm_t1_guardian_helmet"}, {}], [{&"helmet": &"arm_t2_guardian_helmet"}, {}], [{&"helmet": &"arm_t1_duelist_helmet"}, {}], [{&"helmet": &"arm_t2_duelist_helmet"}, {}], [{}, {&"hat": &"cos_ferry_hat"}], [{}, {&"hat": &"cos_woven_rain_kasa"}]]
	var sheet := Image.create(6 * 330, 3 * 330, false, Image.FORMAT_RGB8); var cam: Camera3D = root.get_viewport().get_camera_3d()
	for i in sets.size():
		hero.visual.dress(sets[i][0], sets[i][1]); await _sec(0.5)
		for j in 3:
			hero.set_physics_process(true)
			hero.facing_yaw = rig.ots_yaw + PI + [0.35, -0.9, PI][j]; hero.rotation.y = hero.facing_yaw; hero.reset_physics_interpolation(); hero.set_physics_process(false)
			await _sec(0.25)
			var b := Basis.from_euler(Vector3(deg_to_rad(-10.0), rig.ots_yaw, 0)); cam.global_transform = Transform3D(b, hero.global_position + Vector3.UP * 0.93 + b.z * 0.85); cam.reset_physics_interpolation()
			for k in 3: await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image(); var s := mini(img.get_width(), img.get_height()); img = img.get_region(Rect2i((img.get_width() - s) / 2, (img.get_height() - s) / 2, s, s)); img.convert(Image.FORMAT_RGB8); img.resize(330, 330, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(img, Rect2i(0, 0, 330, 330), Vector2i(330 * i, 330 * j))
	sheet.save_png(out); print("[hats] done"); quit()
