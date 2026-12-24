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
	await _ots_tests(hero, rig, cam)
	await _prompt_tests(hero, rig)
	await _hud_tests(hero, rig, cam)
	await _window_tests(rig, "skill_window", "the skill window")
	await _window_tests(rig, "inventory_window", "the inventory")
	await _paint_tests(hero)
	await _shade_tests(hero, rig, cam)
	_finish()


## Pack 38's HUD (D153) in both cameras: nothing off screen, no piece over another, and an
## enemy's bar right over its head.
func _hud_tests(hero: Hero, rig: Node, cam: Camera3D) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	var view := get_viewport().get_visible_rect()
	var foe := get_tree().get_first_node_in_group("enemy") as Monster
	foe.passive = true
	foe.hp = foe.max_hp * 0.6  # a bar shows only over one that is hurt or fighting (D213)
	hero.switch_class(Hero.Role.LANCER)
	hero.global_position = Vector3.ZERO
	hero.reset_physics_interpolation()
	var was: int = rig.mode
	for mode: int in [0, 1]:
		rig.set_mode(mode, false)
		# in view at any zoom: below the hero from above, ahead of him from behind
		foe.global_position = hero.global_position + (hero.forward() * 2.5 if mode == 1 else rig.ground_up() * -0.9)
		foe.reset_physics_interpolation()
		await _seconds(0.3)
		var where := "over the shoulder" if mode == 1 else "isometric"
		var head := cam.unproject_position(foe.get_global_transform_interpolated().origin + Vector3(0, EnemyBars.HEAD, 0))
		var rows: Array = hud._enemy_bars._rows
		var off := INF
		for row: Array in rows:
			off = minf(off, (row[1] as Rect2).get_center().distance_to(head))
		_check(off < 12.0, "%s: the enemy's bar sits over its head (%.1f px off)" % [where, off])
		if mode == 0:  # the far half of the view too: the camera is 30 m back from its middle
			foe.global_position = hero.global_position + rig.ground_up() * 2.0
			foe.reset_physics_interpolation()
			await _seconds(0.1)
			_check(hud._enemy_bars._rows.any(func(r: Array) -> bool: return (r[1] as Rect2).get_center().y < view.get_center().y - 60.0),
					"isometric: an enemy above the hero on screen has its bar (%d shown)" % hud._enemy_bars.shown)
	var bars: EnemyBars = hud._enemy_bars
	rig.set_mode(1, false)
	foe.global_position = hero.global_position + hero.forward() * 2.5
	foe.reset_physics_interpolation()
	await _seconds(0.3)
	var alone := bars.names
	var plate: Rect2 = (bars._rows[0][1] as Rect2) if bars._rows else Rect2()
	var named := Rect2(plate.get_center().x - 40.0, plate.position.y - 27.0, 80.0, 20.0)
	_check(alone == 1 and not bars._covers_someone(named, foe) and bars._covers_someone(bars._bodies[foe], hero) and bars._covers_someone(bars._bodies[hero], foe),
			"an enemy's name shows (%d), but never over someone else's body" % alone)
	foe.hp = foe.max_hp
	foe._set_state(Monster.State.IDLE)
	_check(not EnemyBars.wanted(foe), "an enemy at its post, unhurt, has no bar")
	foe._set_state(Monster.State.CHASE)
	_check(EnemyBars.wanted(foe), "and has one as soon as it fights")
	foe._set_state(Monster.State.IDLE)
	rig.set_mode(was, false)
	var belt: Rect2 = hud._skill_bar._belt
	var pieces := {"hero panel": hud._hero_frame.get_global_rect(), "Shiori's strap": hud._shiori_frame.get_global_rect(),
			"boss panel": hud._mon_panel.get_global_rect(), "minimap": MiniMap.rect(), "skill belt": belt, "arena keys": hud._hints.arena_rect(),
			"EXP bar": ExpBelt.WELL, "coin purse": hud._exp_belt.purse_rect(), "level banner": hud._level_banner.get_rect(),
			"potion slot": hud._potion_slot.get_rect(), "pickups": hud._pickups.get_rect(), "key hints": hud._hints.left_rect(), "skills key": hud._hints.skills_rect()}
	for a: String in pieces:
		_check(view.encloses(pieces[a]), "%s is on screen (%s)" % [a, pieces[a]])
		for b: String in pieces:
			if a < b:
				_check(not (pieces[a] as Rect2).intersects(pieces[b]), "%s and %s stay apart" % [a, b])
	hero.switch_class(Hero.Role.FISTS)


## The skill window (D154) frees the cursor in both cameras, hides the crosshair, and gives the
## view back when it closes.
func _window_tests(rig: Node, group: String, called: String) -> void:
	var win := get_tree().get_first_node_in_group(group)
	var hud := get_tree().get_first_node_in_group("hud")
	var was: int = rig.mode
	for mode: int in [0, 1]:
		rig.set_mode(mode, false)
		await _seconds(0.1)
		var looked := Game.mouse_look_wanted()
		win.open()
		await _seconds(0.3)
		var where := "over the shoulder" if mode == 1 else "isometric"
		_check(win.visible and win._scrim.modulate.a > 0.99, "%s: %s opens" % [where, called])
		_check(not Game.mouse_look_wanted() and not hud._reticle.visible, "%s: the cursor is free and the crosshair gone" % where)
		if win is InventoryWindow:
			var inv := win as InventoryWindow
			var view := get_viewport().get_visible_rect()
			_check(inv.page.spots.all(func(s: Dictionary) -> bool: return view.encloses(s.rect)), "%s: all of it is on screen" % where)
			_check(inv.preview.texture.get_image().get_used_rect().size.y > 200, "%s: the hero stands on its deck" % where)
		var zoom: float = rig.zoom_target
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		wheel.position = Vector2(get_window().size) * 0.5
		wheel.global_position = wheel.position
		Input.parse_input_event(wheel)
		await _seconds(0.1)
		_check(is_equal_approx(rig.zoom_target, zoom), "%s: the wheel doesn't zoom behind it" % where)
		Input.action_press("camera_turn")
		_check(not Game.mouse_look_wanted(), "%s: holding the turn key doesn't take it" % where)
		Input.action_release("camera_turn")
		win.close()
		await _seconds(0.1)
		_check(Game.mouse_look_wanted() == looked and hud._reticle.visible == (mode == 1), "%s: and back" % where)
	rig.set_mode(was, false)


## Armor is painted on a worker thread, so it reaches the model some frames after he puts it on; the
## window's hero shares the picture. Headless runs have no pixels and can't see this.
func _paint_tests(hero: Hero) -> void:
	var was := hero.role
	hero.switch_class(Hero.Role.LANCER)
	var bag := Game.arena_bag
	var at := -1
	for i in bag.cells.size():
		if bag.cells[i].get("id") == &"arm_t1_guardian_armor":
			at = i
	var inv := get_tree().get_first_node_in_group("inventory_window") as InventoryWindow
	inv.open()
	var body := func(visual: CharacterVisual) -> Texture2D: return visual.gear_look._mat.get_shader_parameter("albedo_texture")
	var bare: Texture2D = body.call(hero.visual)
	var problem := Game.equip_cell(at)
	await _seconds(0.8)
	var worn: Texture2D = body.call(hero.visual)
	_check(problem == "" and worn != bare and worn is ImageTexture, "put on, the armor's cloth reaches the hero (%s)" % problem)
	_check(body.call(inv.preview.visual) == worn, "and the window's hero wears the same picture")
	Game.take_off(&"armor")
	await _seconds(0.1)
	_check(body.call(hero.visual) == bare, "taken off, his own clothes are back")
	inv.close()
	hero.switch_class(was)


## In the shade his skin stays warm and his hair silver (D206), measured on the screen in both cameras, from the
## front round to his left. Two more pictures of the same pose say which pixels are which: one painted with the
## model's marks and the light, one with the bare paint, which tells skin from eyes, brows and mouth.
func _shade_tests(hero: Hero, rig: Node, cam: Camera3D) -> void:
	var shader := Game.hero_toon_shader
	var code := shader.code
	var was_ots: bool = rig.is_ots()
	hero.global_position = Vector3.ZERO
	hero.combat_time = 0.0
	hero.set_physics_process(false)
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if layer.visible:
			layer.visible = false
			layer.set_meta(&"shade_test", true)
	for ots: bool in [false, true]:
		rig.set_process(true)
		rig.set_mode(1 if ots else 0, false)
		await _seconds(0.5)
		rig.set_process(false)
		var size := cam.size
		var head := hero.global_position + Vector3.UP * 0.9
		var view := Basis.from_euler(Vector3(deg_to_rad(-9.0), rig.ots_yaw, 0)) if ots else cam.global_basis
		cam.size = 1.75
		cam.global_transform = Transform3D(view, head + view.z * (1.9 if ots else 14.0))
		var skin := PackedFloat32Array()
		var hair := PackedFloat32Array()  # red over green: above 0 it leans to violet
		var tint := PackedFloat32Array()
		for turn: float in [0.0, PI / 4, PI / 2]:
			hero.facing_yaw = Hero.yaw_of(Vector3(view.z.x, 0, view.z.z)) + turn
			hero.rotation.y = hero.facing_yaw
			hero.reset_physics_interpolation()
			await _seconds(0.3)
			get_tree().paused = true
			var shots: Array[Image] = []
			for paint: String in ["col", "vec3(UV2, lit)", "base"]:
				shader.code = code.replace("ALBEDO = col;", "ALBEDO = %s;" % paint)
				await _frames(4)
				shots.append(get_viewport().get_texture().get_image())
			shader.code = code
			get_tree().paused = false
			var mid := shots[0].get_size() / 2
			var half := int(shots[0].get_height() * 0.3)
			for y in range(mid.y - half, mid.y + half, 1 if ots else 2):
				for x in range(mid.x - half, mid.x + half, 1 if ots else 2):
					var mark := shots[1].get_pixel(x, y)
					var bare := shots[2].get_pixel(x, y)
					if mark.b > 0.04:
						continue
					if mark.r > 0.95 and mark.g < 0.05 and bare.v > 0.8 and bare.h > 0.03 and bare.h < 0.105:
						skin.append(wrapf(shots[0].get_pixel(x, y).h * 360.0, -180.0, 180.0))
					elif mark.g > 0.95 and mark.r < 0.05:
						var c := shots[0].get_pixel(x, y)
						hair.append(c.r - c.g)
						tint.append(c.s)
		cam.size = size
		skin.sort()
		hair.sort()
		tint.sort()
		var where := "over the shoulder" if ots else "isometric"
		var ends := func(hues: PackedFloat32Array) -> Vector2:
			return Vector2(hues[int(hues.size() * 0.05)], hues[int(hues.size() * 0.95)]) if hues.size() > 100 else Vector2.INF
		var s: Vector2 = ends.call(skin)
		var h: Vector2 = ends.call(hair)
		var g: Vector2 = ends.call(tint)
		_check(s.x >= 5.0 and s.y <= 40.0, "%s: his skin stays warm in the shade, hue 5 to 40 (%s, %d pixels)" % [where, s.snapped(Vector2.ONE), skin.size()])
		_check(h.y <= 0.01 and g.y <= 0.2, "%s: and his hair silver, not violet or blue (red over green at most %.3f, saturation %.2f, %d pixels)" % [where, h.y, g.y, hair.size()])
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if layer.has_meta(&"shade_test"):
			layer.visible = true
			layer.remove_meta(&"shade_test")
	rig.set_process(true)
	rig.set_mode(1 if was_ots else 0, false)
	hero.set_physics_process(true)


## The combo hint in both cameras (D208): the skill's own tile lights up, on screen, and nothing moves in
## the middle of the picture. The skill window's key stands over the belt.
func _prompt_tests(hero: Hero, rig: Node) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	var bar: SkillBar = hud._skill_bar
	var hint := Game.combo_hint
	Game.combo_hint = true
	hero.switch_class(Hero.Role.LANCER)
	hero.global_position = Vector3.ZERO
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()
	var view := get_viewport().get_visible_rect()
	var was: int = rig.mode
	for mode: int in [0, 1]:
		rig.set_mode(mode, false)
		await _seconds(0.4)
		var where := "over the shoulder" if mode == 1 else "isometric"
		var tile := bar.slot(&"shieldquake")
		var edge := Vector2i(tile.get_global_rect().position + Vector2(-3.0, 40.0))
		await RenderingServer.frame_post_draw
		var dark := _hud_pixel(edge)
		hero._q_window = 0.8
		await _seconds(0.12)
		await RenderingServer.frame_post_draw
		var lit := _hud_pixel(edge)
		_check(tile.ready_now and view.encloses(tile.get_global_rect()), "%s: the combo's next skill lights up on the bar" % where)
		_check(lit.r - dark.r > 0.25 and lit.r > lit.b + 0.2, "%s: in gold (%s -> %s)" % [where, dark, lit])
		hero._q_window = 0.0
		await _seconds(0.2)
		_check(not tile.hinted, "%s: and goes out" % where)
	rig.set_mode(was, false)
	var key: Rect2 = hud._hints.skills_rect()
	_check(absf(key.get_center().x - view.get_center().x) < 1.0 and key.end.y < bar._belt.position.y, "the skill window's key stands over the belt (%s, %s)" % [key, bar._belt])
	_check(not bar.slots.is_empty() and bar.slots.all(func(s: SkillBar.Slot) -> bool: return view.encloses(s.get_global_rect())), "the skill bar fits on screen")
	Game.combo_hint = hint
	hero.switch_class(Hero.Role.FISTS)


## A pixel of the picture at a place on the 1080p canvas.
func _hud_pixel(at: Vector2i) -> Color:
	var image := get_viewport().get_texture().get_image()
	var p := get_viewport().get_screen_transform() * get_viewport().get_canvas_transform() * Vector2(at)
	return image.get_pixelv(Vector2i(p).clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE))


## The over-the-shoulder camera (V): projection, camera-relative keys, aim, walls, cursor rules.
const EIGHT := {"forward": [0, -1], "forward right": [1, -1], "right": [1, 0], "back right": [1, 1], "back": [0, 1], "back left": [-1, 1], "left": [-1, 0], "forward left": [-1, -1]}


## The fight view (D197): the camera steps back in a fight and only then, the hero watches the crosshair whichever
## way he walks, and an enemy winding up behind him shows through him.
func _fight_view_tests(hero: Hero, rig: Node, monster: Monster) -> void:
	var t := Game.tuning
	var saved := [rig.ots_distance, rig.ots_fight_distance]
	rig.ots_distance = t.ots_distance_default
	rig.ots_fight_distance = 0.0
	rig.ots_yaw = 0.0
	rig.ots_pitch = deg_to_rad(t.ots_pitch_default_deg)
	hero.god_mode = true
	hero.combat_time = 0.0
	_place(hero, Vector3(0, 0, 2.6))
	monster.set_physics_process(false)
	_place(monster, Vector3(-3.5, 0, -3.5))
	await _seconds(1.6)
	var quiet := _shoulder_view(hero, rig)
	_check(quiet.is_equal_approx(Vector3(t.ots_shoulder_x, t.ots_pivot_height, t.ots_distance_default)), "out of a fight the view is the quiet one %s" % quiet)
	hero.enter_combat()
	await _seconds(t.ots_fight_ease_in + 0.8)
	var fight := _shoulder_view(hero, rig)
	_check(fight.distance_to(Vector3(t.ots_fight_shoulder_x, t.ots_fight_pivot_height, t.ots_fight_distance)) < 0.03, "a fight moves the camera aside, up and back %s" % fight)
	_check(is_zero_approx(rig.ots_yaw) and is_equal_approx(rig.ots_pitch, deg_to_rad(t.ots_pitch_default_deg)), "and leaves the angle to the mouse")
	for spot: Array in [[1.5, 0.505], [3.0, 0.2]]:
		_place(monster, hero.global_position + Vector3(0, 0, -spot[0]))
		var a := _box_on_screen(rig.camera, hero.global_position, 0.3, 1.2)
		var b := _box_on_screen(rig.camera, monster.global_position, 0.38, 1.15)
		var part := a.intersection(b).get_area() / b.get_area()
		_check(part <= spot[1], "in a fight the hero covers %.0f%% of an enemy %.1f m ahead (at most %.0f%%)" % [part * 100.0, spot[0], spot[1] * 100.0])
	_place(monster, Vector3(-3.5, 0, -3.5))
	hero.enter_combat()
	rig.ots_zoom_by(1.0)
	_check(is_equal_approx(rig.ots_fight_distance, t.ots_fight_distance - t.ots_zoom_step) and rig.ots_distance == t.ots_distance_default,
			"scrolling in a fight sets the fight view's distance, not the quiet one")
	rig.ots_fight_distance = 0.0
	Game.set_fight_camera(false)
	await _seconds(t.ots_fight_ease_out + 0.8)
	_check(hero.in_combat() and _shoulder_view(hero, rig).distance_to(quiet) < 0.03, "switched off, a fight leaves the camera where it was")
	Game.settings_page.fight_view.pressed.emit()
	_check(Game.fight_camera and Game.settings_page.fight_view.text == "On", "the settings page switches it on again")
	hero.enter_combat()
	await _seconds(t.ots_fight_ease_in + 0.8)
	var roof := StaticBody3D.new()
	roof.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 0.2, 4)
	shape.shape = box
	roof.add_child(shape)
	roof.position = hero.global_position + Vector3(0, 1.6, 0)
	add_child(roof)
	hero.enter_combat()
	await _seconds(0.6)
	_check(_shoulder_view(hero, rig).y < 1.35, "a low ceiling keeps the fight view under it (%.2f m)" % _shoulder_view(hero, rig).y)
	roof.queue_free()

	# --- whichever way he walks in a fight he watches the crosshair, and his feet hold the floor
	for role: int in [Hero.Role.SWORDSMAN, Hero.Role.LANCER]:
		hero.switch_class(role)
		for way: String in EIGHT:
			if role == Hero.Role.LANCER and way not in ["left", "right", "back"]:
				continue
			await _walk_way(hero, way)
		await _strike_from_a_side_step(hero, monster)
	hero.combat_time = 0.0
	hero._move_vel = Vector3.ZERO
	await _seconds(0.5)
	_check(not hero.visual.walks_backward() and hero.visual.travel_twist == 0.0, "standing, his legs are back under him")

	# --- an enemy winding up behind the hero shows through him, over the shoulder only
	_place(hero, Vector3(0, 0, 2.0))
	monster.set_process(true)
	for row: Array in [[Vector3(0.1, 0, 0.8), Monster.State.WINDUP, true, "winding up behind the hero, an enemy shows through him"],
			[Vector3(0.1, 0, 0.8), Monster.State.CHASE, false, "not while he only walks"],
			[Vector3(-2.0, 0, 0.8), Monster.State.WINDUP, false, "not beside him"],
			[Vector3(0.1, 0, -2.5), Monster.State.WINDUP, false, "not far behind, where he is seen over the hero's head"],
			[Vector3(0.1, 0, 3.0), Monster.State.WINDUP, false, "not in front of him"]]:
		_place(monster, row[0])
		monster.state = row[1]
		monster.state_time = 0.1
		await _frames(3)
		_check((monster.visual._geoms[0].material_overlay != null) == row[2], row[3])
	_place(monster, Vector3(0.1, 0, 0.8))
	await _frames(3)
	var second := (load("res://scenes/monster.tscn") as PackedScene).instantiate() as Monster
	second.position = Vector3(-0.1, 0, 0.8)
	monster.get_parent().add_child(second)
	second.set_physics_process(false)
	await _frames(6)
	second.state = Monster.State.WINDUP
	second.state_time = 0.1
	await _frames(3)
	_check(second._behind_hero() and monster.visual._geoms[0].material_overlay != null and second.visual._geoms[0].material_overlay == null,
			"of two behind him, only the first to wind up shows: the other would break the triangle budget")
	monster.state = Monster.State.CHASE
	await _frames(3)
	_check(second.visual._geoms[0].material_overlay != null, "and the second takes over when he is done")
	second.free()
	monster.state = Monster.State.WINDUP
	monster.state_time = 0.1
	await _frames(3)
	_check(monster.visual._geoms[0].material_overlay != null, "one who disappears doesn't keep the place")
	rig.set_mode(0, false)
	await _frames(3)
	_check(monster.visual._geoms[0].material_overlay == null, "nor in the isometric view")
	rig.set_mode(1, false)
	monster.state = Monster.State.CHASE
	monster.set_physics_process(true)
	hero.god_mode = false
	_place(monster, Vector3(-3.5, 0, -3.5))
	rig.ots_distance = saved[0]
	rig.ots_fight_distance = saved[1]


func _place(actor: Node3D, at: Vector3) -> void:
	actor.global_position = at
	actor.velocity = Vector3.ZERO
	actor.reset_physics_interpolation()


## Where the camera stands from the hero's feet: aside, the height it turns about, and back.
func _shoulder_view(hero: Hero, rig: Node) -> Vector3:
	return Vector3(rig._ots_shoulder, rig._ots_pivot.y - hero.global_position.y, rig._ots_cam_dist)


func _box_on_screen(cam: Camera3D, at: Vector3, r: float, h: float) -> Rect2:
	var out := Rect2(cam.unproject_position(at + Vector3.UP * h * 0.5), Vector2.ZERO)
	for x: float in [-r, r]:
		for y: float in [0.0, h]:
			for z: float in [-r, r]:
				out = out.expand(cam.unproject_position(at + Vector3(x, y, z)))
	return out


func _hold_way(way: Array, on: bool) -> void:
	for row: Array in [["move_left", way[0] < 0], ["move_right", way[0] > 0], ["move_up", way[1] < 0], ["move_down", way[1] > 0]]:
		if row[1] and on: Input.action_press(row[0])
		elif row[1]: Input.action_release(row[0])


func _toes(hero: Hero) -> Array[Vector3]:
	var sk := hero.visual.skeleton
	var out: Array[Vector3] = []
	for b in ["LeftToeBase", "RightToeBase"]:
		out.append(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin)
	return out


## One stride at full speed. A foot counts as planted while its toe is within 12 mm of its lowest, at both ends of a tick.
func _walk_way(hero: Hero, way: String) -> void:
	var to := Vector3(EIGHT[way][0], 0, EIGHT[way][1]).normalized()
	hero._move_vel = Vector3.ZERO
	_place(hero, to * -1.4)
	hero.enter_combat()
	await _seconds(0.35)
	_hold_way(EIGHT[way], true)
	await _seconds(0.4)
	var log: Array = []
	for i in roundi(hero.visual.gait_cycle / hero.visual._loco_speed * Engine.physics_ticks_per_second) + 1:
		await get_tree().physics_frame
		log.append(_toes(hero))
	var facing := hero.forward().z
	var speed := hero._move_vel.length()
	_hold_way(EIGHT[way], false)
	var slid := 0.0
	var planted := 0
	for k in 2:
		var low: float = log.map(func(f: Array) -> float: return f[k].y).min() + 0.012
		for i in range(1, log.size()):
			if log[i][k].y < low and log[i - 1][k].y < low:
				slid += CombatMath.flat(log[i][k] - log[i - 1][k]).length() * Engine.physics_ticks_per_second
				planted += 1
	slid /= maxi(planted, 1)
	_check(facing < -0.94 and speed > hero.move_speed() * 0.95 and slid < 0.5, "%s in a fight, walking %s: he watches the crosshair (%.2f) at full speed, a planted foot slides %.2f m/s" % [
			Hero.Role.find_key(hero.role), way, -facing, slid])


## A blow from a side step is the same blow: his legs are under him again before the blade is out.
func _strike_from_a_side_step(hero: Hero, monster: Monster) -> void:
	hero._move_vel = Vector3.ZERO
	_place(hero, Vector3(1.2, 0, 1.0))
	_place(monster, Vector3(0.2, 0, 0.2))
	hero.enter_combat()
	await _seconds(0.3)
	Input.action_press("move_left")
	await _seconds(0.3)
	var turned := absf(rad_to_deg(hero.visual.travel_twist))
	Input.action_press("attack")
	await _ticks(3)
	Input.action_release("attack")
	Input.action_release("move_left")
	var left := 90.0
	for i in 60:
		if hero.state == Hero.State.ATTACK and hero._blade_active(hero.combo_index):
			left = absf(rad_to_deg(hero.visual.travel_twist))
			break
		await get_tree().physics_frame
	_check(turned > 60.0 and left < 1.0, "%s: a blow from a side step (legs turned %.0f deg) comes from his own stance (%.0f deg left)" % [Hero.Role.find_key(hero.role), turned, left])
	await _seconds(0.8)
	_place(monster, Vector3(-3.5, 0, -3.5))


func _ots_tests(hero: Hero, rig: Node, cam: Camera3D) -> void:
	var t := Game.tuning
	var half := t.arena_half_extent
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var mouse_was := Game.mouse_facing
	Game.mouse_facing = false
	Game.strafe_facing = true  # off in automated runs
	monster.global_position = Vector3(-3.5, 0, -3.5)
	monster.reset_physics_interpolation()
	hero.global_position = Vector3.ZERO
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()
	hero.combat_time = 0.0  # the quiet view: a fight has its own (_fight_view_tests)
	await _seconds(0.8)
	_press_action(&"camera_toggle")
	await _seconds(0.5)
	_check(rig.is_ots() and cam.projection == Camera3D.PROJECTION_PERSPECTIVE, "V switches to the perspective camera")
	_check(Game.mouse_look_wanted() and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
			"over the shoulder wants mouse look; an automated run never captures the cursor")
	var yaw0: float = rig.ots_yaw
	rig.look(Vector2(100, 0))
	_check(is_equal_approx(wrapf(yaw0 - rig.ots_yaw, -PI, PI), deg_to_rad(100.0 * t.ots_mouse_sensitivity)),
			"mouse right turns the view right")
	rig.look(Vector2(0, 100000))
	_check(rig.ots_pitch >= deg_to_rad(t.ots_pitch_min_deg) - 0.0001 and rig.ots_pitch < deg_to_rad(t.ots_pitch_default_deg),
			"mouse down looks down, clamped")
	rig.ots_pitch = deg_to_rad(t.ots_pitch_default_deg)

	for m in get_tree().get_nodes_in_group("enemy"):
		print("[view] enemy at %s" % m.global_position)
	for yaw in [0.0, PI * 0.5, PI, -PI * 0.5]:
		rig.ots_yaw = yaw
		hero.global_position = Vector3.ZERO
		hero.velocity = Vector3.ZERO
		hero.reset_physics_interpolation()
		await _seconds(0.4)
		var look := Vector3(-sin(yaw), 0, -cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		for pair in [[&"move_up", look], [&"move_right", right], [&"move_down", -look]]:
			hero.global_position = Vector3.ZERO
			hero.velocity = Vector3.ZERO
			hero.reset_physics_interpolation()
			# the monster walks over even when passive: keep it out of the way
			monster.global_position = Vector3(-3.5, 0, -3.5)
			monster.reset_physics_interpolation()
			await _ticks(3)
			var p0 := hero.global_position
			Input.action_press(pair[0])
			await _seconds(0.25)
			var run_face := hero.forward().dot(pair[1])
			Input.action_release(pair[0])
			var moved := (hero.global_position - p0).normalized().dot(pair[1])
			_check(moved > 0.95 and run_face > 0.9, "view yaw %d deg: %s runs that way, facing the run (moved %.2f faced %.2f, %s from %s, state %d)" % [roundi(rad_to_deg(yaw)), pair[0], moved, run_face, hero.global_position - p0, p0, hero.state])
			await _seconds(0.25)
		await _seconds(0.3)
		_check(hero.forward().dot(look) > 0.95, "view yaw %d deg: standing, the hero faces the view" % roundi(rad_to_deg(yaw)))

	# --- aim: an enemy under the crosshair is what attacks converge on
	rig.ots_yaw = 0.0
	hero.global_position = Vector3(0, 0, 1.5)
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()
	monster.global_position = Vector3(0.32, 0, -0.8)  # on the right-shoulder centre line
	monster.reset_physics_interpolation()
	await _seconds(0.8)
	var to := CombatMath.flat(monster.global_position - hero.global_position).normalized()
	_check(hero.aim_dir.dot(to) > cos(deg_to_rad(5.0)), "aim converges on the enemy under the crosshair (%.1f deg off)" % rad_to_deg(hero.aim_dir.angle_to(to)))
	monster.global_position = Vector3(-3.5, 0, -3.5)
	monster.reset_physics_interpolation()
	rig.ots_yaw = PI * 0.5
	Game.equip_item(Game.Equipment.PIKE)
	hero.switch_class(Hero.Role.LANCER)
	await _seconds(0.3)
	Input.action_press("block")
	await _seconds(0.8)
	_check(hero.state == Hero.State.BLOCK and hero.forward().dot(Vector3(-1, 0, 0)) > 0.95, "the Guardian's guard turns with the view")
	Input.action_release("block")
	await _seconds(0.5)
	hero.combat_time = 0.0
	await _seconds(t.ots_fight_ease_out)

	# --- at the arena's edge (an invisible wall) the camera stays where it is in the middle
	var view := get_viewport().get_visible_rect().size
	for pitch in [t.ots_pitch_default_deg, t.ots_pitch_max_deg, t.ots_pitch_min_deg]:
		rig.ots_pitch = deg_to_rad(pitch)
		var seen := []
		for spot in [[Vector3.ZERO, 0.0], [Vector3(0, 0, half - 0.35), 0.0], [Vector3(half - 0.35, 0, half - 0.35), PI * 0.25], [Vector3(half - 0.35, 0, 0), PI * 0.5]]:
			rig.ots_yaw = spot[1]
			hero.global_position = spot[0]
			hero.velocity = Vector3.ZERO
			hero.reset_physics_interpolation()
			await _seconds(0.8)
			seen.append(cam.unproject_position(hero.global_position + Vector3.UP * 0.6) / view)
		var off := 0.0
		for p: Vector2 in seen: off = maxf(off, p.distance_to(seen[0]))
		_check(off < 0.02 and Rect2(0, 0, 1, 1).has_point(seen[0]), "back to the arena's edge or corner, looking %d deg: the hero stays put on screen (%.3f off, %s)" % [pitch, off, seen[0]])
	rig.ots_pitch = deg_to_rad(t.ots_pitch_default_deg)
	# --- scenery still pulls it in
	rig.ots_yaw = 0.0
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 4, 0.2)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 1, 1.5)
	add_child(wall)
	hero.global_position = Vector3.ZERO
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()
	await _seconds(0.8)
	_check(cam.global_position.z < 1.4 and cam.global_position.y >= 0.35, "a solid wall behind the hero keeps the camera on their side (%s)" % cam.global_position.snapped(Vector3.ONE * 0.01))
	wall.queue_free()
	hero.global_position = Vector3.ZERO
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()

	# --- cursor rules, zoom and the boss distance
	_press_key(KEY_F3)
	await _frames(3)
	_check(not Game.mouse_look_wanted(), "the F3 panel frees the cursor")
	for button in [false, true]:
		for down in [true, false]:
			var ev: InputEvent = InputEventMouseButton.new() if button else InputEventKey.new()
			if button: ev.button_index = MOUSE_BUTTON_XBUTTON1
			else: ev.physical_keycode = KEY_Z
			ev.pressed = down
			Input.parse_input_event(ev)
			await _frames(3)
			_check(Game.mouse_look_wanted() == down, "F3 open, %s %s: the mouse %s the view" % ["side button" if button else "Z", "held" if down else "let go", "turns" if down else "doesn't turn"])
	_press_key(KEY_F3)
	var was_yaw: float = rig.ots_yaw
	var hud := get_tree().get_first_node_in_group("hud")
	Input.action_press("free_look")
	rig.look(Vector2(400, 0))
	await _frames(3)
	_check(Game.mouse_look_wanted() and rig.ots_yaw == was_yaw and absf(rig.look_off.x) > 0.5 and not hud._reticle.visible,
			"holding Alt keeps the cursor taken, and the mouse turns the view alone (%.2f)" % rig.look_off.x)
	var seen := cam.unproject_position(hero.global_position + Vector3.UP * 0.6) / get_viewport().get_visible_rect().size
	_check(Rect2(0.2, 0.2, 0.6, 0.6).has_point(seen), "round the hero, who stays in the picture %s" % seen)
	Input.action_release("free_look")
	await _seconds(0.9)
	_check(rig.look_off == Vector2.ZERO and hud._reticle.visible, "let go, the view is back where it was, with its crosshair")
	Game.set_paused(true)
	_check(not Game.mouse_look_wanted(), "pause frees the cursor")
	Game.set_paused(false)
	var saved: float = rig.ots_distance
	rig.ots_zoom_by(30.0)
	_check(is_equal_approx(rig.ots_distance, t.ots_distance_min), "zoom in stops at the closest distance")
	rig.ots_zoom_by(-30.0)
	_check(is_equal_approx(rig.ots_distance, t.ots_distance_max), "zoom out stops at the farthest distance")
	rig.ots_distance = saved
	var near: float = rig._ots_zoom_distance()
	rig.set_arena_view(8.0)
	_check(is_equal_approx(rig._ots_zoom_distance(), near + t.ots_boss_distance_bonus), "the boss arena pulls the camera back")
	rig.set_arena_view(0.0)

	await _fight_view_tests(hero, rig, monster)

	# --- and back: the isometric camera is exactly as before
	_press_action(&"camera_toggle")
	await _seconds(0.8)
	_check(not rig.is_ots() and cam.projection == Camera3D.PROJECTION_ORTHOGONAL and is_equal_approx(cam.size, rig.zoom_target),
			"V switches back to the isometric camera at its own zoom")
	hero.switch_class(Hero.Role.FISTS)
	Game.mouse_facing = mouse_was
	Game.strafe_facing = false


func _press_action(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Game._unhandled_input(ev)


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
