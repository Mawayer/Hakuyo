class_name MemoryScene
extends Node3D
## A statue's memory of the last night, played on its own courtyard, dark, with its own weapons. The Knight
## holds one step; the Swordsman clears the road ahead of a slow lamp. It can't be lost: falling, or the
## lamp catching a walker still standing, starts it again. Nothing in it pays, and nothing in it is kept.

const STEP := Vector3(92.0, 12.5, -147.0)
const ROAD: Array[Vector3] = [Vector3(92.0, 12.5, -160.0), Vector3(94.0, 12.5, -171.0), Vector3(95.0, 12.5, -182.0)]
const LAMP_FROM := Vector3(92.0, 12.5, -143.0)
const LAMP_TO := Vector3(95.0, 12.5, -188.0)
const LAMP_SPEED := 1.0
const LOW := 0.25  ## of his HP: he would have fallen here
const WAVES := [2, 3, 3]
const WAVE_EVERY := 13.0

signal over(role: String)

var world: StoryWorld
var running := false
var role := ""
var _t := 0.0
var _wave := 0
var _tries := 0
var _camp: Camps.Camp
var _night: CanvasLayer
var _women: Array[Node3D] = []
var _back := Vector3.ZERO
var _lamp: Node3D
var _was := {}


func begin(which: String) -> void:
	if running:
		return
	running = true
	role = which
	_tries = 0
	world.busy = true
	var hero := world.world.hero
	_back = hero.global_position
	_was = {"hp": hero.hp, "role": hero.role, "god": hero.god_mode}
	world.world.camps.sleep_all()
	world.world.camps.paused = true
	Game.kept_gear = Game.story_gear
	Game.story_gear = Game.Equipment.new()
	for id: StringName in ([Game.Equipment.PIKE, Game.Equipment.BUCKLER] if which == "guardian" else [Game.Equipment.SWORD]):
		Game.story_gear.grant(id)
	hero.switch_class(Hero.Role.LANCER if which == "guardian" else Hero.Role.SWORDSMAN)
	_night = CanvasLayer.new()
	_night.layer = 0
	var dark := ColorRect.new()
	dark.color = Color(0.09, 0.05, 0.24, 0.5)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night.add_child(dark)
	add_child(_night)
	_camp = world.world.camps.add_camp(StringName("MEM_" + which), STEP, 80.0, 2, "", [], "monster", 1)
	world.world.camps.retired[_camp.id] = true
	_camp.awake = true
	_put_women()
	_restart()
	var line := "Hold the step. None of them may pass." if which == "guardian" else "Clear the road before her lamp comes up behind you."
	world.say("The Fallen Knight" if which == "guardian" else "The Fallen Swordsman", line, HudKit.GOLD, 4.5)


func _put_women() -> void:
	_women.append(StoryProps.woman(role == "guardian"))
	add_child(_women[0])
	_women[0].global_position = Vector3(92.0, 12.5, -141.0) if role == "guardian" else LAMP_FROM
	if role == "duelist":
		_lamp = StoryProps.glow(Color("ffb45a"), 4.0)
		_women[0].add_child(_lamp)
		_lamp.position = Vector3(0.35, 0.8, -0.2)
		_women[0].rotation.y = PI


func _restart() -> void:
	_clear()
	_t = 0.0
	_wave = 0
	var hero := world.world.hero
	hero.heal(hero.max_hp)
	world.put_hero(STEP if role == "guardian" else Vector3(92, 12.5, -149))
	if role == "duelist":
		_women[0].global_position = LAMP_FROM
		for at in ROAD:
			_spawn(at, 2)


func _spawn(at: Vector3, n: int) -> void:
	for i in n:
		var m := Marker3D.new()
		m.set_meta("map_id", "MEM%d" % randi())
		m.set_meta("model", "monster")
		m.set_meta("level", 1)
		m.set_meta("camp", _camp.id)
		add_child(m)
		m.global_position = world.world.ground.on_floor(at + Vector3((i - (n - 1) * 0.5) * 1.5, 0.4, 0))
		world.world.camps._build(_camp, m)
		m.queue_free()
		var beast: Monster = _camp.beasts[-1]
		beast.set_meta("memory", true)
		if role == "guardian":
			beast._set_state(Monster.State.NOTICE)


func _clear() -> void:
	for m in _camp.beasts:
		if is_instance_valid(m):
			m.remove_from_group("enemy")
			m.queue_free()
	_camp.beasts.clear()


func standing() -> int:
	return world.world.camps.alive_in(_camp.id)


func _physics_process(delta: float) -> void:
	if not running:
		return
	_t += delta
	var hero := world.world.hero
	if hero.hp < hero.max_hp * LOW or hero.state == Hero.State.DEAD:
		_again("Not like that. He held it longer." if role == "guardian" else "Not like that. She was quicker.")
		return
	if role == "guardian":
		if _wave < WAVES.size() and (_t >= _wave * WAVE_EVERY or (_wave > 0 and standing() == 0)):
			_spawn(Vector3(92, 12.5, -157), WAVES[_wave])
			_wave += 1
		elif _wave == WAVES.size() and standing() == 0:
			_end()
		return
	var she := _women[0]
	she.global_position = she.global_position.move_toward(LAMP_TO, LAMP_SPEED * delta)
	for m in _camp.beasts:
		if m.state != Monster.State.DEAD and m.is_in_group("enemy") and m.global_position.z > she.global_position.z - 1.6:
			_again("The lamp caught up. Again, faster.")
			return
	if standing() == 0 and _t > 1.0:
		_end()


func _again(line: String) -> void:
	_tries += 1
	world.say("", line)
	_restart()


## For the tests, and for the end: back to the courtyard as himself.
func _end() -> void:
	world.say("The Fallen Knight" if role == "guardian" else "The Fallen Swordsman",
			"Someone had to hold the step. Did they get to the boat?" if role == "guardian" else "I got the road clear. I never saw them reach it.", HudKit.GOLD, 5.0)
	_leave()
	world.put_hero(_back)
	world.story.set_flag("saw_knight" if role == "guardian" else "saw_swordsman")
	over.emit(role)
	Game.save_wanted.emit()


func _leave() -> void:
	running = false
	_give_back()
	_clear()
	world.world.camps.camps.erase(_camp.id)
	world.world.camps.retired.erase(_camp.id)
	world.world.camps.paused = false
	for w in _women:
		w.queue_free()
	_women.clear()
	_night.queue_free()
	var hero := world.world.hero
	hero.switch_class(_was.role)
	hero.heal(hero.max_hp)
	world.busy = false


func _give_back() -> void:
	if Game.kept_gear:
		Game.story_gear = Game.kept_gear
		Game.kept_gear = null
		Game.gear_changed.emit()


## The scene is left in the middle of one: his own gear comes back.
func _exit_tree() -> void:
	if running:
		_give_back()
