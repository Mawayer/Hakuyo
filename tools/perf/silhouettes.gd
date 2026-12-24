extends SceneTree
## Every kind of cultist as a black shape on white, at the size the game shows it, in both cameras, from four
## sides, in its stance and winding up. tools/perf/silhouettes.py compares the shapes and makes a quiz of them.
##   godot --path . --fixed-fps 60 -s tools/perf/silhouettes.gd -- --out=<folder>
## Files: <kind>_<iso|tera>_<degrees he is turned from the hero>_<stance|windup>.png

const KINDS := {"cultist": ["monster", &"melee"], "caster": ["cultist_caster", &"caster"], "summoner": ["cultist_summoner", &"summoner"]}
const AWAY := {false: 2.4, true: 5.8}  ## m from the hero, over the shoulder where a caster throws from; seen from above the size is the same anywhere
const LAYER := 1 << 18
const TALL := 2.0  ## m of the world a picture shows


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://silhouettes"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var game := root.get_node("Game")
	game.automated = true
	var arena := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	for i in 30: await physics_frame
	var hero := get_first_node_in_group("hero") as Node3D
	var rig := get_first_node_in_group("camera_rig")
	var cam: Camera3D = rig.camera
	(get_first_node_in_group("enemy") as Node).queue_free()
	hero.facing_yaw = 0.0
	var white := Environment.new()
	white.background_mode = Environment.BG_COLOR
	white.background_color = Color.WHITE
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	for layer in root.find_children("*", "CanvasLayer", true, false): (layer as CanvasLayer).visible = false
	for kind: String in KINDS:
		var m := (load("res://scenes/monster.tscn") as PackedScene).instantiate() as Node3D
		m.get_node("Visual").config_section = KINDS[kind][0]
		m.archetype = KINDS[kind][1]
		m.position = Vector3(0, 0, -2.0)
		arena.add_child(m)
		m.passive = true
		for i in 6: await physics_frame
		m.set_physics_process(false)
		for mi: MeshInstance3D in m.get_node("Visual").find_children("*", "MeshInstance3D", true, false):
			mi.layers = LAYER
			mi.material_override = black
		for ots in [false, true]:
			rig.set_mode(1 if ots else 0, false)
			if ots: rig.ots_yaw = 0.0
			cam.cull_mask = LAYER
			cam.environment = white
			hero.global_position = Vector3(0, 0, AWAY[ots] * 0.5)
			hero.reset_physics_interpolation()
			m.global_position = -hero.global_position
			for i in 80: await physics_frame
			for turn in [0, 60, 120, 180]:
				m.facing_yaw = PI + deg_to_rad(turn)
				m.rotation.y = m.facing_yaw
				m.reset_physics_interpolation()
				for pose in ["stance", "windup"]:
					m._set_state(3 if pose == "windup" else 1)  # WINDUP, NOTICE
					for i in 25: await process_frame
					await RenderingServer.frame_post_draw
					var foot := cam.unproject_position(m.global_position)
					var up := absf(cam.unproject_position(m.global_position + Vector3.UP * TALL).y - foot.y)
					var shot := root.get_texture().get_image()
					var scale := shot.get_width() / root.get_visible_rect().size.x
					var box := Rect2i((foot - Vector2(up * 0.5, up)) * scale, Vector2(up, up * 1.15) * scale)
					if not Rect2i(Vector2i.ZERO, shot.get_size()).encloses(box):
						push_error("%s %s runs off the screen" % [kind, box])
						quit(1)
						return
					shot.get_region(box).save_png("%s/%s_%s_%d_%s.png" % [out, kind, "tera" if ots else "iso", turn, pose])
		m.queue_free()
		await process_frame
	quit()
