class_name R1Npcs
extends Node3D
## Places every Region 1 townsperson from npcs.json and runs them around the hero.
## Add it to the scene, await warm() behind the loading card, then call display(hero position) every frame,
## talk() on F and stop_talk() when the dialogue or shop window closes.

signal talk_started(id: String)
signal talk_ended(id: String)

const SHOW := 25.0      ## drawn inside this distance from the hero (42b shows its own residents inside 15 m)
const LEAVE := 5.0      ## walking this far away ends a talk

var cast: Array[R1Npc] = []
var nearest: R1Npc
var tags: R1NpcTags
var _skins: Array[ShaderMaterial] = []
var _then := 0
var _lead: R1Npc         ## closest to the hero: the one drawn with the full model
var _talking: R1Npc
var _warming := false


func _ready() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://npcs/npcs.json"))
	var disc := ShaderMaterial.new()
	disc.shader = preload("res://npcs/npc_contact.gdshader")
	var halo: Shader = preload("res://npcs/halo.gdshader")
	var set_skin := _skin("sets", 0.0, false, false)
	var net_skin := _skin("sets", 0.0, true, false)
	for key: String in info:
		var n := R1Npc.new()
		add_child(n)
		n.setup(key, info[key], _skin(key, 0.90625, key == "sachi"), _skin(key, 0.90625, key == "sachi", false), net_skin if key == "sachi" else set_skin, disc, halo)
		n.hide()
		n.process_mode = PROCESS_MODE_DISABLED
		cast.append(n)
	if not Game.story.holds("flag:met_shiori"):
		person("shiori").data.merge({"name": "— — —", "role": ""}, true)
	Game.quality_changed.connect(_outline)
	_outline(Game.quality)
	var layer := CanvasLayer.new()
	add_child(layer)
	tags = R1NpcTags.new()
	tags.root = self
	layer.add_child(tags)


## Only the closest person has the outline. It draws a mesh twice, and the map's own props have none either.
func _skin(tex: String, strip: float, net := false, outlined := true) -> ShaderMaterial:
	var pigment: Texture2D = load("res://npcs/tex/%s.png" % tex)
	var m := ShaderMaterial.new()
	m.shader = preload("res://npcs/npc_net.gdshader") if net else preload("res://npcs/npc.gdshader")
	m.set_shader_parameter("pigment", pigment)
	m.set_shader_parameter("strip_top", strip)
	if not outlined: return m
	var line := ShaderMaterial.new()
	line.shader = preload("res://npcs/npc_outline.gdshader")
	line.set_shader_parameter("pigment", pigment)
	m.set_meta("outline", line)
	_skins.append(m)
	return m


func _outline(q: int) -> void:
	for m in _skins:
		m.next_pass = m.get_meta("outline") if q != 0 else null


func display(hero: Vector3) -> void:
	var now := Time.get_ticks_usec()
	var dt := clampf((now - _then) * 1e-6, 0.0, 0.1)
	_then = now
	if _warming: return
	nearest = null
	var best: R1Npc = null
	for n in cast:
		var d := n.position.distance_squared_to(hero)
		if best == null or d < best.position.distance_squared_to(hero): best = n
	# a little stickiness, so the swap does not flicker half way between two people
	if _lead == null or best.position.distance_to(hero) < _lead.position.distance_to(hero) - 0.35: _lead = best
	for n in cast:
		n.lead = n == _lead
		var on := n.position.distance_squared_to(hero) < SHOW * SHOW
		if n.visible != on:
			n.visible = on
			n.late = 1.0
			n.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
		if not on: continue
		n.late += dt
		if n.lead or n.in_reach or n.is_near() or n.late >= R1Npc.FAR_STEP:
			n.tick(hero, minf(n.late, 0.1))
			n.late = 0.0
		if n.in_reach and (nearest == null or n.distance < nearest.distance): nearest = n
	if _talking and (_talking.distance > LEAVE or not _talking.visible): stop_talk()


## Draw everyone once in front of the camera, so shaders and textures are ready before the player meets them.
## Await it behind the loading card: the first draw of the cast otherwise freezes the game for about a second.
func warm() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	_warming = true
	set_process_mode(PROCESS_MODE_DISABLED)
	var homes: Array[Transform3D] = []
	for n in cast:
		homes.append(n.global_transform)
		n.visible = true
		n.warm(true)
	for i in 3:
		for n in cast: n.global_position = cam.global_position - cam.global_basis.z * 6.0 - cam.global_basis.y
		await RenderingServer.frame_post_draw
	for i in cast.size():
		cast[i].global_transform = homes[i]
		cast[i].visible = false
		cast[i].process_mode = PROCESS_MODE_DISABLED
		cast[i].warm(false)
	set_process_mode(PROCESS_MODE_INHERIT)
	_warming = false


## Starts a talk with the person in reach. False = nobody is there. The demo's own speech panel shows unless `panel` is false.
func talk(panel := true) -> bool:
	if nearest == null: return false
	if _talking: stop_talk()
	_talking = nearest
	_talking.talk()
	if panel: tags.say(_talking)
	talk_started.emit(_talking.id)
	return true


func person(key: String) -> R1Npc:
	for n in cast:
		if n.id == key: return n
	return null


## Nobody knows her name until she says it: the plates are painted again once she has.
func name_shiori() -> void:
	var she := person("shiori")
	var known: bool = Game.story.holds("flag:met_shiori")
	if (she.data.name == "Shiori") == known: return
	she.data.name = "Shiori" if known else "— — —"
	she.data.role = "Keeper of the place" if known else ""
	var layer := tags.get_parent()
	tags.queue_free()
	tags = R1NpcTags.new()
	tags.root = self
	layer.add_child(tags)


func is_talking() -> bool:
	return _talking != null


func stop_talk() -> void:
	if _talking == null: return
	var who := _talking
	_talking = null
	who.stop_talk()
	tags.hush()
	talk_ended.emit(who.id)
