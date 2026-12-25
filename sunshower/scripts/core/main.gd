extends Node3D
## The door: the title over the living island, then the storm.

var game: Game
var _t := 0.0


func _ready() -> void:
	randomize()
	G.apply()
	var wait := _please_wait()
	for i in 3:
		await get_tree().process_frame
	game = Game.new()
	add_child(game)
	game.build()
	var layer := CanvasLayer.new()
	add_child(layer)
	G.hud = Hud.new()
	layer.add_child(G.hud)
	await game.warm_up()
	wait.queue_free()
	if G.automated:
		var c: Node = load("res://scripts/core/check.gd").new()
		c.name = "Check"
		add_child(c)
		c.run(self)
		return
	title()


## The island takes a moment to grow: say so instead of showing an empty window.
func _please_wait() -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = 10
	add_child(l)
	var back := ColorRect.new()
	back.color = Color(0.36, 0.62, 0.86)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.add_child(back)
	var t := Label.new()
	t.text = "Opening the umbrellas..."
	t.add_theme_font_override("font", load("res://ui/Bitter.ttf"))
	t.add_theme_font_size_override("font_size", 38)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.add_child(t)
	return l


func title() -> void:
	game.sweep_up()
	game.state = "title"
	game.sunshine = 0.0
	G.world.storm_want = 0.2
	Snd.music("dusk_coast")
	G.hero.rise(G.world.on_land(0.0, 17.0))
	G.hero.arm(false)
	G.hud.open = "title"
	G.cam.grab(false)
	var h: Hero = G.hero
	h.show_off = true
	h.global_position = G.world.on_land(0.0, 17.0)
	h.face(Vector3(-0.35, 0, 1), true)
	h.rig.loco(0.0)
	G.world.bloom(h.global_position, 14.0)


func _process(delta: float) -> void:
	if G.hud == null:
		return
	if game.state == "title":
		_t += delta
		var at := G.hero.global_position
		var a := 0.20 + sin(_t * 0.16) * 0.14
		G.cam.fixed = {"eye": at + Vector3(sin(a) * 4.7, 0.95, cos(a) * 4.7), "at": at + Vector3(-1.45, 1.35, 0), "fov": 50.0}
	elif G.hero.show_off and not G.args.has("film"):
		G.hero.show_off = false


func _unhandled_input(e: InputEvent) -> void:
	if G.hud == null or G.automated and G.args.get("check", "") != "keys":
		return
	var page: bool = G.hud.open != ""
	if e is InputEventMouseMotion:
		if page:
			G.hud.point(e.position / get_viewport().get_visible_rect().size * G.hud.size, false, e.button_mask & MOUSE_BUTTON_MASK_LEFT != 0)
		elif G.cam.caught:
			G.cam.turn(e.relative)
	elif e is InputEventMouseButton:
		if page and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				G.hud.point(e.position / get_viewport().get_visible_rect().size * G.hud.size, true)
			else:
				G.hud.release()
		elif not page and not G.cam.caught and e.pressed:
			G.cam.grab(true)
		elif not page and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			G.hero.press("strike")
	if e.is_action_pressed("menu"):
		G.hud.menu()
		return
	if page:
		if e.is_action_pressed("go"):
			G.hud.press({"title": "play", "menu": "on", "lost": "rise", "won": "next"}.get(G.hud.open, "back"))
		return
	for k: String in ["jump", "dash", "q", "e", "r"]:
		if e.is_action_pressed(k) and not e.is_echo():
			G.hero.press(k)
	if e.is_action_pressed("skip"):
		game.skip()
	if e.is_action_pressed("lock"):
		G.hero.toggle_lock()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and G.hud and G.hud.open == "" and not G.automated and game.state != "title":
		G.hud.menu()
