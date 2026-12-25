extends Node3D
## The door: the title over the living island, then the storm.

var game: Game
var _t := 0.0


func _ready() -> void:
	randomize()
	G.apply()
	game = Game.new()
	add_child(game)
	game.build()
	var layer := CanvasLayer.new()
	add_child(layer)
	G.hud = Hud.new()
	layer.add_child(G.hud)
	if G.automated:
		var c: Node = load("res://scripts/core/check.gd").new()
		c.name = "Check"
		add_child(c)
		c.run(self)
		return
	title()
	Snd.music("dusk_coast")
	_ready_stamp()


## Tells the launcher that the game is up.
func _ready_stamp() -> void:
	var f := FileAccess.open("user://sunshower_ready.txt", FileAccess.WRITE)
	if f:
		f.store_string(Time.get_datetime_string_from_system())


func title() -> void:
	game.state = "title"
	G.hud.open = "title"
	G.cam.grab(false)
	var h: Hero = G.hero
	h.show_off = true
	h.global_position = G.world.on_land(0.0, 17.0)
	h.face(Vector3(-0.35, 0, 1), true)
	h.rig.loco(0.0)
	G.world.bloom(h.global_position, 14.0)


func _process(delta: float) -> void:
	if game.state == "title":
		_t += delta
		var at := G.hero.global_position
		var a := 0.20 + sin(_t * 0.16) * 0.14
		G.cam.fixed = {"eye": at + Vector3(sin(a) * 4.7, 0.95, cos(a) * 4.7), "at": at + Vector3(-1.45, 1.35, 0), "fov": 50.0}
	elif G.hero.show_off:
		G.hero.show_off = false


func _unhandled_input(e: InputEvent) -> void:
	if G.automated or G.hud == null:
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
	if e.is_action_pressed("lock"):
		G.hero.toggle_lock()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and G.hud and G.hud.open == "" and not G.automated and game.state != "title":
		G.hud.menu()
