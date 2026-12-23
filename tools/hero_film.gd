extends Node
## Stills of the hero in the arena, from the two real game cameras (isometric and over the shoulder),
## for both the Guardian and the Duelist, bare and in the tier 1 and tier 2 sets. Review only.
##   .\tools\godot.ps1 '--' --hero-film --film-dir=C:/some/folder [--film-only=duelist]
## One sheet per class: a row per set, a column per view.

const GearFilm := preload("res://tools/gear_film.gd")
const CELL := Vector2i(400, 460)
## [name, tera camera, degrees the hero is turned from facing the camera, weapon drawn, size or distance]
const VIEWS := [["iso_front", false, 25.0, false, 1.75], ["iso_back", false, 200.0, false, 1.75],
		["tera_back", true, 180.0, false, 0.0], ["tera_face", true, 20.0, false, 1.9], ["tera_side", true, 100.0, false, 1.9], ["iso_drawn", false, -30.0, true, 1.95]]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 200  # after the camera rig
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func _run() -> void:
	var dir := ProjectSettings.globalize_path("user://hero_film")
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--film-dir="): dir = a.trim_prefix("--film-dir=")
		if a.begins_with("--film-only="): only = a.trim_prefix("--film-only=")
	DirAccess.make_dir_recursive_absolute(dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await _frames(20)
	var h := get_tree().get_first_node_in_group("hero") as Hero
	var rig := get_tree().get_first_node_in_group("camera_rig") as Node3D
	h.god_mode = true
	for e in get_tree().get_nodes_in_group("enemy"):
		e.set_physics_process(false)
		e.visible = false
		e.global_position = Vector3(0, 0, -400)
	for node in get_tree().current_scene.get_children():
		if node is CanvasLayer: node.visible = false
	var cam := get_viewport().get_camera_3d()
	for who: Array in [["guardian", 2, [{}, GearFilm.T1G, GearFilm.T2G]], ["duelist", 3, [{}, GearFilm.T1D, GearFilm.T2D]]]:
		if only != "" and only != who[0]: continue
		h.switch_class(who[1])
		var sheet := Image.create(CELL.x * VIEWS.size(), CELL.y * 3, false, Image.FORMAT_RGB8)
		for g in 3:
			h.visual.dress(who[2][g], {})
			for i in VIEWS.size():
				var v: Array = VIEWS[i]
				h.position = Vector3.ZERO
				h.set_physics_process(true)
				h.visual.set_weapon_drawn(v[3])
				h.combat_time = 60.0 if v[3] else 0.0
				if v[3]: h.enter_combat()
				rig.set_process(true)
				rig.set_mode(1 if v[1] else 0, false)
				await _frames(2)
				# the hero is turned against the camera's own bearing
				var yaw := cam.global_basis.get_euler().y + deg_to_rad(v[2])
				if v[1]:
					yaw = rig.ots_yaw + deg_to_rad(v[2])
				h.facing_yaw = Hero.yaw_of(Vector3(sin(yaw), 0, cos(yaw)))
				h.rotation.y = h.facing_yaw
				h.set_physics_process(false)
				h.reset_physics_interpolation()
				await _frames(24)
				rig.set_process(false)
				if not v[1]:
					cam.size = v[4]
					rig.global_position = h.global_position + Vector3.UP * 0.62
				elif v[4] > 0.0:
					var b := Basis.from_euler(Vector3(deg_to_rad(-9.0), rig.ots_yaw, 0))
					cam.global_transform = Transform3D(b, h.global_position + Vector3.UP * 0.72 + b.z * v[4])
				await _frames(3)
				var img := get_viewport().get_texture().get_image()
				var s := img.get_size()
				# the over-the-shoulder view keeps the hero off centre: crop around him
				var c := cam.unproject_position(h.global_position + Vector3.UP * 0.62) * Vector2(s) / get_viewport().get_visible_rect().size
				var hh := s.y if v[4] > 0.0 else int(s.y * 0.42)
				var ww := int(hh * float(CELL.x) / CELL.y)
				var at := Vector2i(clampi(int(c.x) - ww / 2, 0, s.x - ww), clampi(int(c.y) - hh / 2, 0, s.y - hh))
				img = img.get_region(Rect2i(at, Vector2i(ww, hh)))
				img.convert(Image.FORMAT_RGB8)
				img.save_png("%s/%s_t%d_%s.png" % [dir, who[0], g, v[0]])
				img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * i, CELL.y * g))
		sheet.save_png("%s/%s.png" % [dir, who[0]])
		print("[hero-film] ", who[0])
	get_tree().quit()
