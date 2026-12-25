extends Node3D
## The door: the title over the living world, then the game.

var game: Game
var stands := {}
var _t := 0.0


func _ready() -> void:
	randomize()
	if G.args.has("sheet"):
		var v: Node3D = load("res://scripts/core/viewer.gd").new()
		add_child(v)
		v.run()
		return
	G.hero = null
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
	_title()


func _title() -> void:
	var s: Variant = G.read(G.SAVE)
	if s is Dictionary and Data.CALLINGS.has(s.get("calling", "")):
		G.hud.save = s
		G.hud.pick = s.calling
	G.hud.open = "title"
	G.cam.grab(false)
	var i := 0
	for k: String in ["duelist", "guardian", "caller"]:
		var f := Bot.new()
		game.add_child(f)
		f.team = 0
		f.quiet = true
		var tier := 3
		for slot: String in Data.SLOTS:
			f.worn[slot] = Data.make_item(k, slot, tier * 10 + 5, 3)
		f.become(k)
		stands[k] = f
		i += 1
	_place()
	Snd.music("dusk_coast")


func _place() -> void:
	var at := Vector3(0, 0, 112)
	var order := ["duelist", "guardian", "caller"]
	var k: int = order.find(G.hud.pick)
	for i in 3:
		var f: Bot = stands[order[i]]
		var off: int = posmod(i - k + 1, 3) - 1
		var p := at + Vector3(off * 2.5, 0, 2.6 - absf(off) * 2.1)
		f.global_position = game.on_ground(p, 200.0)
		f.face(Vector3(0.1 - off * 0.2, 0, 1), true)
		f.arm(off == 0)
		f.rig.current = ""
		f.rig.loco(0.0)


func chosen(k: String) -> void:
	G.hud.pick = k
	_place()
	var f: Bot = stands[k]
	G.fx.wave(f.global_position, 3.0, Data.CALLINGS[k].colour)
	G.fx.petals(f.middle(), Data.CALLINGS[k].colour, 24, 5.0)
	f.rig.play({"duelist": "twin_cut4", "guardian": "knight_roar", "caller": "heal"}[k], 1.0, 0.1, 0.0)


func play(save: Dictionary) -> void:
	for k: String in stands:
		stands[k].queue_free()
	stands.clear()
	G.hud.open = ""
	G.cam.fixed = {}
	game.begin(save.get("calling", G.hud.pick), save)
	G.cam.grab(true)


func _process(delta: float) -> void:
	if stands.is_empty():
		return
	_t += delta
	var at := Vector3(0, game.on_ground(Vector3(0, 0, 114), 200.0).y, 114)
	var a := sin(_t * 0.16) * 0.16
	var eye := at + Vector3(sin(a) * 6.4, 1.35, cos(a) * 6.4)
	G.cam.fixed = {"eye": eye, "at": at + Vector3(-1.75, 1.5, 0), "fov": 48.0}
	for k: String in stands:
		var f: Bot = stands[k]
		if not f.rig.legs.is_playing():
			f.rig.loco(0.0)
		f.pose(delta)
		f.shade()
