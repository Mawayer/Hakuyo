class_name CaveRooms
extends Node3D
## Tide Cave round the Sea-Gate: Astra's scene (region1/tide_cave.scn, packs 15 and 29), who waits in its rooms
## (config/tide_cave.cfg), and the chains across each way on until its room has fallen. A run is kept in the story's
## flags, so a death or a break gives him back the rooms he cleared: `cave_cleared` rooms, and `cave_shrine` reached.

signal cleared(room: int)
signal entered(room: int)

const SCENE := preload("res://region1/tide_cave.scn")
const HOME := Vector3(0, 0, 2)  ## the scene has the Sea-Gate's middle 2 m north of its own; the Warden's fight counts from it
const FIGHTS := 5  ## rooms 1 to 5 are fought for
const SHRINE := 6
const GATE := 7
const FALL := 1.6  ## seconds a chain takes to go
const CAMERA_FAR := 62.0  ## over the shoulder the cave ends in its own dark
const DARK := Color("16293c")
const KIND_OF := {"M": "melee", "C": "caster", "B": "caster", "U": "summoner", "E": "elite"}  ## Astra's marker roles

class Room:
	var floor := Rect2()
	var way_on := Rect2()  ## the bridge at its far end
	var packs: Array = []  ## of Array[Monster]
	var left: Array[int] = []  ## how many of each pack still stand
	var up: Array[bool] = []  ## whether each pack has been called to its place
	var sets := 0  ## packs with a place of their own; later ones come in where the others stood
	var chain: MeshInstance3D

var config := TideCaveConfig.new()
var rooms: Array[Room] = []  ## rooms[0] is room 1
var here := 0  ## the room he is in, 1 to 7; on a bridge, the one he left
var down := 0  ## how many rooms have fallen
var hero: Hero
var ground: CaveFloor
var rig: Node3D
var difficulty := "easy"
var fighting_warden := false
var _cave: Node3D
var _chains: MeshInstance3D  ## Astra's, across the north torii
var _seal: MeshInstance3D  ## across the way back while the Warden fights
var _env: Environment


## Forgets a run: the Warden has fallen, or another difficulty was chosen.
static func forget(story: StoryLog) -> void:
	story.flags.erase("cave_cleared")
	story.flags.erase("cave_shrine")


## The difficulty of the run he is on. A save from before Medium only knew "cave_hard".
static func chosen(story: StoryLog) -> String:
	var it := str(story.flags.get("cave_difficulty", "hard" if story.flags.get("cave_hard", false) else "easy"))
	return it if it in PlayerProgress.DIFFICULTIES else "easy"


func setup(h: Hero, on: CaveFloor, camera_rig: Node3D, env: Environment, level: String) -> void:
	hero = h
	ground = on
	rig = camera_rig
	difficulty = level
	_env = env
	down = int(Game.story.flags.get("cave_cleared", 0))
	_cave = SCENE.instantiate()
	_cave.position = HOME
	add_child(_cave)
	_read_floors()
	_stop_the_camera()
	_chains = _cave.get_node("Scenery/NorthChains")
	for i in FIGHTS:
		rooms[i].chain = _hang_chain(rooms[i].way_on.get_center().x, rooms[i].way_on.end.y - 0.3)
	_seal = _hang_chain(0.0, _seal_z())
	open_floor()
	_env.fog_enabled = false
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_light_color = DARK
	_env.fog_depth_begin = 16.0
	_env.fog_depth_end = CAMERA_FAR - 4.0
	_env.background_color = DARK


## The rooms and bridges are the scene's own floor boxes (R1_0, R1Bridge_1...). Its rims go: the floor holds everyone in.
func _read_floors() -> void:
	var edge := _cave.get_node("Boundary")
	for i in GATE:
		rooms.append(Room.new())
	for box: CollisionShape3D in edge.get_children():
		if box.position.y >= 0.0:
			continue
		var called := box.name.get_slice("_", 0)
		var room := rooms[called.substr(1, 1).to_int() - 1]
		if called.ends_with("Bridge"):
			room.way_on = _box(box)
		else:
			room.floor = _box(box)
	edge.queue_free()


## Over the shoulder the camera stops at rocks, gates and lamps, so it never ends up inside one.
func _stop_the_camera() -> void:
	var walls := StaticBody3D.new()
	walls.collision_layer = 1
	walls.collision_mask = 0
	add_child(walls)
	for mi: MeshInstance3D in _cave.get_node("Scenery").find_children("*", "MeshInstance3D", true, false):
		if mi.name in [&"Water", &"NorthChains"]:
			continue
		var faces := PackedVector3Array()
		var all := mi.mesh.get_faces()
		for i in range(0, all.size(), 3):
			if maxf(all[i].y, maxf(all[i + 1].y, all[i + 2].y)) > 0.3:
				faces.append_array(all.slice(i, i + 3))
		if faces.is_empty():
			continue
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		var at := CollisionShape3D.new()
		at.shape = shape
		at.transform = _cave.transform * mi.transform
		walls.add_child(at)


func _box(shape: CollisionShape3D) -> Rect2:
	var at := shape.position + HOME
	var size := (shape.shape as BoxShape3D).size
	return Rect2(at.x - size.x * 0.5, at.z - size.z * 0.5, size.x, size.z)


func _seal_z() -> float:
	return rooms[SHRINE - 1].way_on.position.y + 0.3


## Astra's violet chains, hung between the lamp posts at the head of a bridge.
func _hang_chain(x: float, z: float) -> MeshInstance3D:
	var c := MeshInstance3D.new()
	c.mesh = _chains.mesh
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	var box := _chains.mesh.get_aabb()
	c.position = Vector3(x - box.get_center().x, 0.0, z - box.get_center().z)
	return c


## Where one may walk: every room, and the bridge out of every fallen one. The rooms ahead can't be reached without
## theirs, but whoever waits there needs a floor too.
func open_floor() -> void:
	var open: Array[Rect2] = []
	if fighting_warden:
		open.append(rooms[GATE - 1].floor)
	else:
		for i in GATE:
			open.append(rooms[i].floor)
			if i < down or i == SHRINE - 1:
				open.append(CaveFloor.bridge(rooms[i].way_on))
	ground.floors = open
	for i in FIGHTS:
		rooms[i].chain.visible = i >= down
	_seal.visible = fighting_warden


## His place when the scene opens: the entry, the shrine once he has reached it, or the Sea-Gate itself.
func start_at(gate := false) -> void:
	var at := Vector3(0, 0, 7.2) if gate else anchor("ShrineRespawn" if Game.story.flags.has("cave_shrine") else "Entry")
	hero.global_position = at
	hero.facing_yaw = Hero.yaw_of(Vector3.FORWARD)
	hero.rotation.y = hero.facing_yaw
	hero.reset_physics_interpolation()
	here = room_at(at)


func anchor(path: String) -> Vector3:
	return (_cave.get_node("Anchors/" + path) as Node3D).position + HOME


## The room a place is in, 1 to 7; 0 on a bridge.
func room_at(p: Vector3) -> int:
	for i in GATE:
		if rooms[i].floor.has_point(Vector2(p.x, p.z)):
			return i + 1
	return 0


# ---------------------------------------------------------------- who waits
## Makes the monsters of the rooms still standing and puts them to sleep. Await it behind the loading card.
func build_all() -> void:
	for i in range(down, FIGHTS):
		for k in (config.room(i + 1).packs as Array).size():
			_build(i + 1, k)
			if not Game.automated:
				await get_tree().process_frame


## A pack stands on Astra's markers, in the order the config names it. The summoner's shades come by themselves.
## A room has more packs than markers (D229): the later ones take the same places, each kind on its own kind's.
func _build(room: int, k: int) -> void:
	var sets := marker_sets(room)
	rooms[room - 1].sets = sets.size()
	var pack := config.spawn_pack(self, room, k, false, Vector3.ZERO, difficulty, _spots(room, k, sets))
	for m in pack:
		m.camp = StringName("room%d_%d" % [room, k + 1])
		m.home = m.global_position
		m.spawn_yaw_deg = rad_to_deg(Hero.yaw_of(Vector3.FORWARD if kneels(room) else Vector3.BACK))  # toward the way he comes
		m.died.connect(_on_died.bind(room, k))
		m.go_dormant()
	rooms[room - 1].packs.append(pack)
	rooms[room - 1].left.append(pack.size())
	rooms[room - 1].up.append(false)


func marker_sets(room: int) -> Array[Node]:
	var out: Array[Node] = []
	for marks in _cave.get_node("Anchors/R%d" % room).get_children():
		if marks.name.begins_with("Pack") or marks.name.begins_with("Wave"):
			out.append(marks)
	return out


## Where each of a pack stands. One with markers of its own has them in the config's order.
func _spots(room: int, k: int, sets: Array[Node]) -> Array[Vector3]:
	var free: Array[Marker3D] = []
	for i in sets.size():  # its own first, then the other packs'
		for m: Marker3D in sets[(k + i) % sets.size()].get_children():
			if m.get_meta("role", "") != "s":
				free.append(m)
	var out: Array[Vector3] = []
	for kind: String in config.room(room).packs[k]:
		var fit := free.filter(func(m: Marker3D) -> bool: return KIND_OF.get(m.get_meta("role", "")) == kind)
		if fit.is_empty():
			fit = free
		var at: Marker3D = fit[0]
		free.erase(at)
		free = free.filter(func(m: Marker3D) -> bool: return m.position.distance_to(at.position) > 0.8)  # two packs share some
		out.append(at.position + HOME)
	return out


## The packs of a room take their places as he sets out for it. The second doesn't mind him until the first has fallen;
## in the Lantern Cistern it isn't there yet.
func wake(room: int) -> void:
	if room > FIGHTS or room <= down:
		return
	for k in rooms[room - 1].packs.size():
		if k > 0 and comes_in(room, k):
			break
		_rouse(room, k, k > 0)


func _rouse(room: int, k: int, docile: bool) -> void:
	var r := rooms[room - 1]
	if r.up[k]:
		return
	r.up[k] = true
	for m: Monster in r.packs[k]:
		m.wake_at_home()
		m.docile = docile
		if kneels(room) and k == 0:
			m.pray()


## Its second pack comes in where the first one fell.
func waves(room: int) -> bool:
	return bool(config.room(room).get("waves", false))


## A pack that isn't there until the one before it has fallen.
func comes_in(room: int, k: int) -> bool:
	return waves(room) or k >= rooms[room - 1].sets


## They kneel toward the bell, with their backs to him (CaveTales tolls it).
func kneels(room: int) -> bool:
	return bool(config.room(room).get("kneels", false))


func scenery() -> Array[Node]:
	return _cave.get_node("Scenery").find_children("*", "MeshInstance3D", true, false)


## What stands within a talk's sight of `at`, as TalkShot wants it. The first time takes a few milliseconds a mesh.
func around(at: Vector3) -> Array[Array]:
	var out: Array[Array] = []
	var reach := AABB(at - Vector3(6.0, 0.2, 6.0), Vector3(12.0, 4.0, 12.0))
	for m: MeshInstance3D in scenery():
		if m.name != &"Water" and (m.global_transform * m.get_aabb()).intersects(reach):
			out.append([m.mesh.generate_triangle_mesh(), m.global_transform.affine_inverse(), false])
	return out


func standing(room: int, k: int) -> int:
	return rooms[room - 1].left[k]


func _on_died(room: int, k: int) -> void:
	rooms[room - 1].left[k] -= 1
	if standing(room, k) > 0:
		return
	for m: Monster in rooms[room - 1].packs[k]:
		m.free_shades()
	if k + 1 < rooms[room - 1].packs.size():
		if comes_in(room, k + 1):
			_breath(room, k + 1)
		else:
			_call_in.call_deferred(room, k + 1)
	elif down < room:
		_fall(room)


## A moment to drink, step back and let the skills return. Then the sea draws back, and the next pack is there.
func _breath(room: int, k: int) -> void:
	var wait := create_tween()  # gone with the cave, should he leave it meanwhile
	wait.tween_interval(float(config.dungeon.get("wave_breath", 0.0)))
	wait.tween_callback(func() -> void:
		Sfx.play(&"sea_draw", Vector3.ZERO, -2.0, 0.05)
		_call_in(room, k))


func _call_in(room: int, k: int) -> void:
	var r := rooms[room - 1]
	if not r.up[k]:
		_rouse(room, k, false)
		for m: Monster in r.packs[k]:
			Fx.spawn_puff(m.home)
	for m: Monster in r.packs[k]:
		if m.state != Monster.State.DEAD:
			m.wake_camp()
			break


## The last of a room is down: it stays cleared, and the way on opens.
func _fall(room: int) -> void:
	down = room
	Game.story.flags["cave_cleared"] = room
	var chain := rooms[room - 1].chain
	open_floor()
	chain.visible = true
	var at := Vector3(rooms[room - 1].way_on.get_center().x, 0.0, rooms[room - 1].way_on.end.y)
	Fx.ring(at, 2.4, HudKit.JADE, 0.7)
	Sfx.play(&"lantern_catch")
	var t := create_tween()
	t.tween_property(chain, "position:y", -3.2, FALL).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(chain.hide)
	wake(room + 1)
	cleared.emit(room)
	Game.save_wanted.emit()


# ---------------------------------------------------------------- walking through
func _physics_process(_delta: float) -> void:
	if hero == null:
		return
	var now := room_at(hero.global_position)
	if now != 0 and now != here:
		here = now
		_enter(now)


func _enter(room: int) -> void:
	wake(room)
	if room == SHRINE and not Game.story.flags.has("cave_shrine"):
		Game.story.flags["cave_shrine"] = true
		hero.heal(hero.max_hp)
		Fx.ring(anchor("ShrineRespawn"), 2.6, HudKit.JADE, 0.9)
		Game.note_posted.emit("The shrine will bring you back here")
		Game.save_wanted.emit()
	entered.emit(room)


func _process(_delta: float) -> void:
	if rig == null:
		return
	var over: bool = rig.is_ots()
	_env.fog_enabled = over
	if over:
		rig.camera.far = CAMERA_FAR
	# over the shoulder the camera may look through the chains that closed behind him: they'd cross out the fight
	_seal.visible = fighting_warden and not (over and rig.camera.global_position.z > _seal_z())


func close_gate() -> void:
	fighting_warden = true
	open_floor()


func open_gate() -> void:
	fighting_warden = false
	_chains.visible = false
	open_floor()
