class_name Npc
extends Actor
## Someone who lives here.

var id := ""
var _look := 0.0


func settle(who: String, at: Vector3, toward: float) -> void:
	id = who
	title = who.capitalize()
	alive = true
	var k := Rig._prepare("npc_" + who, "res://npcs/%s.glb" % who)
	assert(not k.is_empty())
	tall = 1.62
	rig = Rig.new()
	rig.kind = "npc_" + who
	rig.tall = tall * 1.0
	rig._build()
	var t: Texture2D = load("res://npcs/%s.png" % who)
	rig.mat.set_shader_parameter("albedo", t)
	add_child(rig)
	global_position = at
	yaw = toward
	face_yaw = toward
	set_meta("home", toward)


func step(delta: float) -> void:
	var h: Fighter = G.hero
	if h and h.global_position.distance_to(global_position) < 6.0:
		face(h.global_position - global_position)
		if rig.current == "idle" and _look <= 0.0 and rig.has("greet"):
			rig.play("greet", 1.0, 0.2, 0.0)
			_look = 14.0
	else:
		face_yaw = get_meta("home")
	_look -= delta
	if rig.current == "greet" and not rig.legs.is_playing():
		rig.play("idle", 1.0, 0.25)
	turn_speed = 6.0
	pose(delta)
	shade()
