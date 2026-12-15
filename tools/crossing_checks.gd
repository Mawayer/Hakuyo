extends Node
## Run with -- --probe-trial. Lives under Game to survive a real scene restart.
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
	print("[probe] ", "PASS " if ok else "FAIL ", message)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _key(code: Key, physical := false) -> void:
	var event := InputEventKey.new()
	if physical:
		event.physical_keycode = code
	else:
		event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(4)
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(4)

func _run() -> void:
	await _frames(5)
	var c = get_tree().current_scene
	var hero: Hero = c.hero
	_check(c.stage == c.Stage.WAIT and hero.is_sword(), "waits with the sword ready")
	var gear = get_tree().get_first_node_in_group("inventory_screen")
	await _key(KEY_I)
	_check(gear.visible and get_tree().paused, "virtual I opens equipment")
	await _key(KEY_ESCAPE)
	_check(not gear.visible and not get_tree().paused, "virtual Escape closes equipment")
	await _key(KEY_I, true)
	_check(gear.visible and get_tree().paused, "physical I opens equipment")
	await _key(KEY_ESCAPE, true)
	_check(not gear.visible and not get_tree().paused, "physical Escape closes equipment")
	var keys = get_tree().get_first_node_in_group("controls_panel")
	await _key(KEY_H, true)
	_check(keys != null and keys.visible, "H opens the controls panel in the Crossing")
	await _key(KEY_H, true)
	_check(not keys.visible, "H closes it again")
	var panel = get_tree().get_first_node_in_group("arena_stats_panel")
	await _key(KEY_F3, true)
	_check(panel != null and panel.visible and not Game._perf_label.visible, "F3 opens the stats panel in the Crossing")
	panel.rows["hero:attack_speed"].slider.value = 1.5
	panel.rows["hero:defense"].slider.value = 9.0
	_check(is_equal_approx(hero.attack_speed_mult, 1.5) and hero.defense == 9.0, "the Crossing panel edits the hero live")
	panel.reset_defaults()
	_check(hero.attack_speed_mult == 1.0 and hero.defense == Game.tuning.hero_base_defense, "Reset Defaults works in the Crossing")
	await _key(KEY_F3, true)
	_check(not panel.visible and not Game.is_mouse_locked(), "F3 closes it again")
	await _key(KEY_E, true)
	_check(hero.state == Hero.State.MOVE and hero.counter_cd == 0, "no counter without a guard")
	Game.gear().unequip(Game.Equipment.SHIELD)
	Input.action_press(&"block")
	await _frames(10)
	_check(hero.state == Hero.State.MOVE, "shield off: the block button does nothing")
	Game.gear().equip(Game.Equipment.BUCKLER)
	await _frames(10)
	_check(hero.state == Hero.State.BLOCK, "shield back on: the held button blocks")
	Input.action_release(&"block")
	await _frames(10)
	await _key(KEY_Q, true)
	_check(hero.state == Hero.State.CRESCENT and c.stage == c.Stage.DUEL, "Q starts duel and windup")
	await _key(KEY_SPACE, true)
	_check(hero.state == Hero.State.DASH, "roll interrupts windup")
	await _frames(37)
	_check(hero.reserve.mp == Hero.MP_MAX and c.casts == 0 and hero.crescent_cd == 0, "cancel costs nothing")
	# the red toll is unblockable: a raised shield facing it doesn't stop it (Dec 15 playtest)
	c.foe.passive = true
	Input.action_press(&"block")
	await _frames(12)
	var blocking := hero.state == Hero.State.BLOCK
	hero._iframes = 0.0
	var hp0 := hero.hp
	var guard0 := hero.guard_meter
	c.seal = hero.position + hero.forward() * 0.6  # in front, inside the block arc
	c.warning = 0.0
	c._strike_bell()
	_check(blocking and hero.hp < hp0 and is_equal_approx(hero.guard_meter, guard0) and not hero.last_hit_taken.was_blocked,
			"the red toll goes through a raised shield (HP %.0f -> %.0f, guard untouched)" % [hp0, hero.hp])
	Input.action_release(&"block")
	c.foe.passive = false
	await _frames(60)
	var waited := 0
	while c.stage != c.Stage.FALLEN and waited < 5400:
		waited += 1
		await get_tree().physics_frame
	_check(c.stage == c.Stage.FALLEN and not c.seal_plane.visible, "idle player falls and warnings clear (%d frames)" % waited)
	await _frames(30)
	var old_id: int = c.get_instance_id()
	var event := InputEventKey.new()
	event.physical_keycode = KEY_R
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(3)
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(15)
	c = get_tree().current_scene
	_check(c.get_instance_id() != old_id and c.stage == c.Stage.WAIT and c.returned == 0, "R reloads to opening")
	_check(c.hero.hp == c.hero.max_hp and c.hero.reserve.mp == Hero.MP_MAX and c.hero.counter_window == 0, "fresh health and skill state")
	# Give the audio thread time to retire playback even under --fixed-fps.
	c.music.stop()
	c.bell.stop()
	for child in Sfx.get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var deadline := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	get_tree().quit(0 if failures == 0 else 1)
