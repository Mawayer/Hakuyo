extends Node
## Automated checks, run with:  run_game.bat -- --autotest
## (add --resolution WxH before "--" to test other window sizes).
## Prints PASS/FAIL lines and quits with exit code 0 (all pass) or 1.

var _fails := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	await _frames(10)
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if hero == null or rig == null:
		_check(false, "scene has hero and camera rig")
		_finish()
		return
	var cam: Camera3D = rig.camera
	for m in get_tree().get_nodes_in_group("enemy"):
		m.passive = true  # AI attacks are tested on their own below
		m.global_position = Vector3(-3.5, 0, -3.5)
	print("[autotest] window %s, viewport visible rect %s" % [DisplayServer.window_get_size(), get_viewport().get_visible_rect().size])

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
	await _combat_tests(hero, cam)
	await _skill_tests(hero, cam)
	await _ai_tests(hero, cam)
	_finish()


func _place(hero: Hero, monster: Monster, cam: Camera3D) -> void:
	TimeManager.clear_all()
	hero.global_position = Vector3(0, 0, 1)
	hero.velocity = Vector3.ZERO
	hero.facing_yaw = 0.0  # facing -Z, toward the monster
	hero._enter_move()
	hero.reset_physics_interpolation()
	if monster.state == Monster.State.DEAD:
		monster.respawn()
	monster.global_position = Vector3(0, 0, -0.3)
	monster._spawn_immune = 0.0
	monster.hp = monster.max_hp
	monster._set_state(Monster.State.IDLE)
	monster.reset_physics_interpolation()
	await _frames(3)
	Input.warp_mouse(get_viewport().get_screen_transform() * cam.unproject_position(monster.global_position))
	await _frames(3)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


func _monster_hit(monster: Monster, hero: Hero) -> HitInfo:
	var h := HitInfo.new()
	h.attacker = monster
	h.source_pos = monster.global_position
	h.damage = 10.0
	h.knockback = 3.0
	h.knock_dir = CombatMath.flat(hero.global_position - monster.global_position).normalized()
	h.stagger = 0.3
	h.kind = &"monster"
	return h


func _combat_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	_check(monster != null, "scene has a monster")
	if monster == null:
		return
	var t := Game.tuning

	# --- 3-hit combo with buffered input
	await _place(hero, monster, cam)
	var hp0 := monster.hp
	var seen := {}
	await _tap(&"attack")
	for k in 60:
		await get_tree().physics_frame
		if hero.state == Hero.State.ATTACK:
			seen[hero.combo_index] = true
		if k == 8 or k == 20:
			await _tap(&"attack")  # pressed early: must be buffered until the chain window
		if hero.state == Hero.State.MOVE and k > 30:
			break
	_check(seen.size() == 3, "combo reached hits 1-2-3 with buffered presses (saw %s)" % [seen.keys()])
	_check(hero.combo_count == 3 or monster.hp < hp0, "combo damaged the monster (hp %.0f -> %.0f, combo %d)" % [hp0, monster.hp, hero.combo_count])
	await _seconds(0.3)
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale restored after hit stop (%.2f)" % Engine.time_scale)

	# --- dodge distance and i-frames
	await _place(hero, monster, cam)
	hero.global_position = Vector3(-1.5, 0, 0)
	hero.reset_physics_interpolation()
	await _frames(2)
	var start := hero.global_position
	Input.action_press(&"move_right")
	await _tap(&"dodge")
	await get_tree().physics_frame
	_check(hero.state == Hero.State.DODGE, "Space starts a dodge")
	var r := hero.receive_hit(_monster_hit(monster, hero))
	_check(r == &"evaded", "hit during dodge i-frames is evaded (%s)" % r)
	Input.action_release(&"move_right")
	await _seconds(t.dodge_duration + 0.05)
	var dist := CombatMath.flat(hero.global_position - start).length()
	_check(absf(dist - t.dodge_distance) < 0.5, "dodge covers ~%.1f m (got %.2f)" % [t.dodge_distance, dist])
	await get_tree().physics_frame
	await _tap(&"dodge")
	await get_tree().physics_frame
	_check(hero.state != Hero.State.DODGE, "dodge is on cooldown right after a dodge")

	# --- perfect block -> monster stunned -> counter
	await _place(hero, monster, cam)
	hero._iframes = 0.0
	Input.action_press(&"block")
	await _frames(3)
	_check(hero.state == Hero.State.BLOCK, "RMB held = block")
	r = hero.receive_hit(_monster_hit(monster, hero))
	_check(r == &"perfect", "hit just after raising block = PERFECT (%s)" % r)
	_check(monster.state == Monster.State.STUNNED, "perfect block stuns the monster")
	_check(Engine.time_scale < 0.5, "perfect block slows time (%.2f)" % Engine.time_scale)
	Input.action_release(&"block")
	await _frames(2)
	await _tap(&"attack")
	await _frames(2)
	_check(hero.is_counter and hero.state == Hero.State.ATTACK, "LMB in the counter window = counter attack")
	await _seconds(0.8)

	# --- late block = normal block (chip damage)
	await _place(hero, monster, cam)
	hero._iframes = 0.0
	hero.hp = hero.max_hp
	Input.action_press(&"block")
	await _seconds(t.perfect_block_window + 0.15)
	r = hero.receive_hit(_monster_hit(monster, hero))
	_check(r == &"blocked" and hero.hp < hero.max_hp and hero.hp > hero.max_hp - 10.0, "held block = blocked with chip damage (%s, hp %.1f)" % [r, hero.hp])
	# --- hit from behind while blocking is NOT blocked
	hero.facing_yaw = PI  # face away from the monster
	await _frames(2)
	var hp_before := hero.hp
	r = hero.receive_hit(_monster_hit(monster, hero))
	_check(r == &"hit" and hero.hp <= hp_before - 9.0, "block does not cover the back (%s)" % r)
	_check(hero.state == Hero.State.HURT, "unblocked hit = hurt state")
	r = hero.receive_hit(_monster_hit(monster, hero))
	_check(r == &"evaded", "i-frames after being hurt prevent stun-lock (%s)" % r)
	Input.action_release(&"block")

	# --- monster death and respawn
	await _place(hero, monster, cam)
	var kill := HitInfo.new()
	kill.attacker = hero
	kill.source_pos = hero.global_position
	kill.damage = 9999.0
	kill.knock_dir = Vector3.FORWARD
	monster.take_hit(kill)
	_check(monster.state == Monster.State.DEAD and not monster.can_be_hit(), "monster dies and cannot be hit while dead")
	for k in 600:
		await get_tree().physics_frame
		if monster.state != Monster.State.DEAD:
			break
	_check(monster.state != Monster.State.DEAD and monster.hp == monster.max_hp, "monster respawns with full HP")
	_check(not monster.can_be_hit(), "monster has spawn immunity right after respawn")
	_check(monster.global_position.distance_to(hero.global_position) > 3.0, "monster respawns away from the hero (%.1f m)" % monster.global_position.distance_to(hero.global_position))


func _skill_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var t := Game.tuning
	# --- Q crescent wave: costs mana, damages at range, then is on cooldown
	await _place(hero, monster, cam)
	monster.global_position = Vector3(0, 0, -3.0)
	monster.reset_physics_interpolation()
	await _frames(3)
	Input.warp_mouse(get_viewport().get_screen_transform() * cam.unproject_position(monster.global_position))
	await _frames(3)
	hero.mp = hero.max_mp
	var hp0 := monster.hp
	await _tap(&"skill_1")
	await _frames(2)
	_check(hero.state == Hero.State.SKILL and hero.skill_slot == 0, "Q starts the crescent skill")
	_check(hero.mp < hero.max_mp - t.skill_q_cost + 2.0, "Q costs %d mana (mp %.0f)" % [t.skill_q_cost, hero.mp])
	await _seconds(0.6)
	_check(monster.hp < hp0, "crescent wave hits the monster 4 m away (hp %.0f -> %.0f)" % [hp0, monster.hp])
	hero._enter_move()
	await _tap(&"skill_1")
	await _frames(2)
	_check(hero.state != Hero.State.SKILL, "Q is refused while on cooldown")
	# --- not enough mana is refused
	hero.skill_cd = [0.0, 0.0, 0.0]
	hero.mp = 5.0
	await _tap(&"skill_3")
	await _frames(2)
	_check(hero.state != Hero.State.SKILL, "R is refused without enough mana")
	# --- E dash strike: dashes ~3.6 m through the monster and hits it
	await _place(hero, monster, cam)
	hero.global_position = Vector3(0, 0, 1.5)
	hero.reset_physics_interpolation()
	monster.global_position = Vector3(0, 0, 0)
	monster.reset_physics_interpolation()
	await _frames(3)
	Input.warp_mouse(get_viewport().get_screen_transform() * cam.unproject_position(Vector3(0, 0, -3)))
	await _frames(3)
	hero.mp = hero.max_mp
	hero.skill_cd = [0.0, 0.0, 0.0]
	var start := hero.global_position
	hp0 = monster.hp
	await _tap(&"skill_2")
	await _seconds(t.skill_e_duration + 0.1)
	var moved := CombatMath.flat(hero.global_position - start).length()
	_check(moved > 2.5, "E dash moves the hero forward (%.2f m)" % moved)
	_check(monster.hp < hp0, "E dash strike damages the monster in its path")
	# --- R burst hits everything around
	await _place(hero, monster, cam)
	hero.mp = hero.max_mp
	hero.skill_cd = [0.0, 0.0, 0.0]
	hp0 = monster.hp
	await _tap(&"skill_3")
	await _seconds(t.skill_r_windup + 0.2)
	_check(monster.hp < hp0 - 30.0, "R burst damages the monster (hp %.0f -> %.0f)" % [hp0, monster.hp])
	await _seconds(0.5)
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale back to 1 after skills")


func _ai_tests(hero: Hero, cam: Camera3D) -> void:
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	var t := Game.tuning
	# --- the monster notices, closes in, telegraphs and hits an idle hero
	await _place(hero, monster, cam)
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	monster.global_position = Vector3(0, 0, -2.5)
	monster.reset_physics_interpolation()
	monster.passive = false
	var saw := {}
	var hp_before := hero.hp
	for k in 300:
		await get_tree().physics_frame
		saw[monster.state] = true
		if monster.state == Monster.State.WINDUP:
			_check_once(monster.telegraph.visible, "telegraph visible during wind-up")
		if hero.hp < hp_before:
			break
	_check(saw.has(Monster.State.CHASE), "monster chases the hero")
	_check(saw.has(Monster.State.WINDUP), "monster telegraphs (wind-up) before attacking")
	_check(hero.hp < hp_before, "monster attack hits the hero (hp %.0f -> %.0f)" % [hp_before, hero.hp])
	# --- perfect block on the real timing: raise block just before the hit lands
	await _seconds(1.5)
	await _place(hero, monster, cam)
	hero.hp = hero.max_hp
	hero._iframes = 0.0
	monster.global_position = Vector3(0, 0, -0.4)
	monster.reset_physics_interpolation()
	monster._attack_cd = 0.0
	monster.passive = false
	var results: Array[StringName] = []
	monster.attack_landed.connect(func(r: StringName) -> void: results.append(r), CONNECT_ONE_SHOT)
	for k in 300:
		await get_tree().physics_frame
		if monster.state == Monster.State.WINDUP and monster.state_time >= t.monster_windup - 0.06 and not Input.is_action_pressed(&"block"):
			Input.action_press(&"block")
		if monster.state == Monster.State.RECOVERY or monster.state == Monster.State.STUNNED:
			break
	Input.action_release(&"block")
	_check(results.has(&"perfect"), "block raised just before impact = perfect block on the real attack %s" % [results])
	_check(monster.state == Monster.State.STUNNED, "monster stunned after perfect block")
	monster.passive = true
	await _seconds(1.2)


var _once := {}
func _check_once(ok: bool, what: String) -> void:
	if _once.has(what):
		return
	_once[what] = true
	_check(ok, what)


func _check(ok: bool, what: String) -> void:
	print("[autotest] %s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _finish() -> void:
	print("[autotest] done: %d failure(s)" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
