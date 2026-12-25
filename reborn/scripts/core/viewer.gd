extends Node3D
## Development only: contact sheets of models and clips. --sheet=<folder> --rows="kind:clip@from-to,..." --name=x

func run() -> void:
	var w := World.new()
	add_child(w)
	w.build()
	G.world = w
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30
	cam.far = 1600
	var spot := Vector3(0, w.ground(0, 122), 122)
	var rows: PackedStringArray = G.args.rows.split(";")
	var cols := int(G.args.get("cols", "8"))
	var sheet: Image = null
	var cw := int(G.args.get("cw", "200"))
	var ch := int(G.args.get("ch", "200"))
	sheet = Image.create(cw * cols, ch * rows.size(), false, Image.FORMAT_RGB8)
	for j in rows.size():
		var bits := rows[j].split(":")
		var kind := bits[0]
		var tall := float(Rig.KINDS[kind].h) * 1.25
		var r := Rig.make(kind, tall, Color(G.args.get("tint", "ffffff")) * float(G.args.get("lift", "1")))
		add_child(r)
		r.position = spot
		dress(r, bits[2] if bits.size() > 2 else "")
		var clip := bits[1].get_slice("@", 0)
		if j == 0 or G.args.has("list"):
			var all := []
			for id in r.legs.get_animation_list():
				all.append("%s %.2f" % [id, r.length(id)])
			print(kind, ": ", ", ".join(all))
		var a := 0.0
		var b := r.length(clip)
		if bits[1].contains("@"):
			a = float(bits[1].get_slice("@", 1).get_slice("-", 0))
			b = float(bits[1].get_slice("-", 1))
		var back := bits.size() > 3
		var side := Vector3(2.2, 0.75, 3.0) if not back else Vector3(-1.6, 0.9, -3.2)
		cam.look_at_from_position(spot + side.normalized() * tall * 3.1 + Vector3(0, tall * 0.55, 0), spot + Vector3(0, tall * 0.5, 0))
		w.follow(cam.position, spot)
		for i in cols:
			r.play(clip, 1.0, 0.0, lerpf(a, b, float(i) / maxf(cols - 1, 1)) if cols > 1 else a)
			r.tick(0.0001)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var s := mini(img.get_width() * ch / cw, img.get_height())
			img = img.get_region(Rect2i((img.get_width() - s * cw / ch) / 2, (img.get_height() - s) / 2, s * cw / ch, s))
			img.resize(cw, ch, Image.INTERPOLATE_BILINEAR)
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, cw, ch), Vector2i(i * cw, j * ch))
		r.queue_free()
	sheet.save_jpg("%s/%s.jpg" % [G.args.sheet, G.args.get("name", "sheet")], 0.9)
	get_tree().quit()


func dress(r: Rig, how: String) -> void:
	const SW := [Vector3(-0.038, 0.055, -0.025), Vector3(0, 90, 90)]
	if how.contains("twin"):
		r.hold("r", "res://gear/s2_first_light_dual.glb", "RightHand", SW[0], SW[1], 0.5)
		r.hold("l", "res://gear/s2_first_light_dual.glb", "LeftHand", Vector3(0.0342, 0.055, -0.025), SW[1], 0.5)
		r.grip(true)
		r.wear({"head": "hlm_shrine_crown", "chest": "fit_shrine_tempest", "gloves": "glv_shrine_grips", "paint_a": "t3_duelist_armor", "paint_b": "t3_duelist_boots"})
	if how.contains("pike"):
		r.hold("r", "res://gear/p2_dawnbell.glb", "RightHand", SW[0], SW[1], 1.1)
		r.hold("l", "res://gear/k2_dawnbell.glb", "LeftHand", Vector3(-0.05, 0.02, 0), Vector3(0, -90, 0), 0.42)
		r.grip(true)
		r.wear({"head": "hlm_shrine_kabuto", "chest": "fit_shrine_aegis", "gloves": "glv_shrine_fists", "paint_a": "t3_guardian_armor", "paint_b": "t3_guardian_boots"})
