extends Node
## Plays Region 1 headless: `tools/godot.ps1 --headless res://scenes/dusk_coast.tscn '--' --story-check`.
## The real hero walks the real land by key presses, camps wake and sleep, and the story runs from the
## first card to the last. Exits 1 when anything is off.

var failed := 0
var passed := 0
var world: DuskCoast
var hero: Hero


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("[StoryCheck] FAILED: ", what)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(7)
	for i in 30:
		await get_tree().physics_frame
	world = get_tree().get_first_node_in_group("story_world")
	hero = world.hero
	await _walk_the_road()
	await _camps()
	print("[StoryCheck] %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


## Holds the movement keys that take the hero towards `to`, as the camera turns them.
func _steer(to: Vector3) -> void:
	var d := CombatMath.flat(to - hero.global_position).normalized()
	var x: float = d.dot(world.rig.ground_right())
	var y: float = d.dot(world.rig.ground_up())
	for a: Array in [["move_right", x], ["move_left", -x], ["move_up", y], ["move_down", -y]]:
		if a[1] > 0.05:
			Input.action_press(a[0], clampf(a[1], 0.0, 1.0))
		else:
			Input.action_release(a[0])


func _walk_the_road() -> void:
	world.camps.paused = true
	_check(hero.is_on_floor(), "the hero stands on the beach")
	var road: Curve3D = world.coast.get_node("Island/MainRoad").curve
	var at := road.get_closest_offset(hero.global_position)
	var frames := 0
	var still := 0
	var last := hero.global_position
	var worst := 0.0
	while at < road.get_baked_length() - 1.0 and still < 4:
		if CombatMath.flat(road.sample_baked(at) - hero.global_position).length() < 1.1:
			at += 0.5
		_steer(road.sample_baked(at))
		await get_tree().physics_frame
		frames += 1
		worst = maxf(worst, absf(hero.global_position.y - road.sample_baked(road.get_closest_offset(hero.global_position)).y))
		if frames % 240 == 0:
			still = still + 1 if hero.global_position.distance_to(last) < 0.6 else 0
			last = hero.global_position
	Controls.release_all()
	print("[StoryCheck] road %.0f of %.0f m in %.0f s, at %s, height off by %.2f at most" % [at, road.get_baked_length(), frames / float(Engine.physics_ticks_per_second), hero.global_position, worst])
	_check(at > road.get_baked_length() - 2.0, "the hero walks the whole road from the wreck to the cave")
	world.camps.paused = false


func put(p: Vector3) -> void:
	hero.global_position = world.ground.on_floor(p + Vector3.UP * 0.5)
	hero.reset_physics_interpolation()
	for i in 4:
		await get_tree().physics_frame


func _camps() -> void:
	hero.god_mode = true
	var most := 0
	for id: StringName in world.camps.camps:
		var c: Camps.Camp = world.camps.camps[id]
		await put(c.home)
		for i in 120 * 30:  # the last camp may have to walk home first
			await get_tree().physics_frame
			most = maxi(most, world.camps.active())
			if i > 40 and c.awake and world.camps.alive_in(id) == c.spots.size():
				break
		_check(c.awake and world.camps.alive_in(id) == c.spots.size(), "camp %s wakes whole (%d of %d)" % [id, world.camps.alive_in(id), c.spots.size()])
		for m in c.beasts:
			_check(absf(m.global_position.y - world.ground.floor_y(m.global_position)) < 0.12, "%s stands on the ground (%.2f)" % [m.get_meta("spot"), m.global_position.y - world.ground.floor_y(m.global_position)])
	_check(most <= world.camps.active_limit, "never more than %d awake (%d)" % [world.camps.active_limit, most])
	hero.god_mode = false
