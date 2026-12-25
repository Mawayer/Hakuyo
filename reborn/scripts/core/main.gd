extends Node3D

func _ready() -> void:
	var t := Time.get_ticks_msec()
	var w := World.new()
	add_child(w)
	w.build()
	print("world built in ", Time.get_ticks_msec() - t, " ms")
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 65
	cam.far = 1600
	cam.near = 0.1
	var views := [[Vector3(4, 9, 137), Vector3(0, 14, 60)], [Vector3(0, 26, 78), Vector3(0, 22, 0)], [Vector3(-60, 24, 30), Vector3(-105, 6, -6)], [Vector3(66, 22, 26), Vector3(105, 8, -8)], [Vector3(6, 52, -80), Vector3(0, 50, -130)], [Vector3(-8, 15, 34), Vector3(3, 18, 10)], [Vector3(-40, 60, 60), Vector3(10, 10, -20)], [Vector3(3, 50, -90), Vector3(0, 14, 60)]]
	var k := 0
	for v: Array in views:
		cam.look_at_from_position(v[0], v[1])
		w.follow(v[0], v[0].lerp(v[1], 0.12))
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/world%d.jpg" % [G.args.get("shots", "user://"), k], 0.9)
		k += 1
	t = Time.get_ticks_msec()
	print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
