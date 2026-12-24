extends Node
var h: Hero
var foes: Array[Monster] = []
var tests := 0
var failed := 0
var samples: Dictionary = {}

func _ready() -> void:
	_run.call_deferred()

func _ticks(k: int) -> void:
	var progress := 0.0
	while progress < float(k) - 0.0001:
		await get_tree().physics_frame
		progress += Engine.time_scale

func _assert(ok: bool, label: String) -> void:
	tests += 1
	if not ok: failed += 1
	print("[06] ", "PASS " if ok else "FAIL ", label)

func _damaged(_hit: HitInfo, i: int) -> void:
	samples[i] = samples.get(i,0) + 1

func _place(sword: bool, shield: bool, spots: Array) -> void:
	TimeManager.clear_all()
	h.switch_class(2 if shield else (3 if sword else 1))
	for key in ["attack","block","counter","crescent","dash","roll","step_back","skill_r","shield_bash","leaping_slash","combo"]: Input.action_release(key)
	h._enter_move()
	h._move_vel = Vector3.ZERO
	h._knock = Vector3.ZERO
	h.global_position = Vector3.ZERO
	h.facing_yaw = 0
	h.rotation.y = 0
	h.aim_override_on = true
	h.aim_override = Vector3.FORWARD * 4
	Game.mouse_facing = false
	Game.cast_to_cursor = false # the older checks cast the way the hero faces
	h._attack_yaw = 0.0
	h._aim_off = 0.0
	h._combo_rewarded = false
	h._q_window = 0.0
	h.q_entry_frame = 0.0
	h._combo_rest = 0.0
	h._consume()
	h._iframes = 0.0
	h.rolls = h.max_rolls()
	h._roll_t = 0.0
	h.r_cd = 0
	h.leap_cd = 0
	h.bash_cd = 0
	h._bash_window = 0
	h.rush_cd = 0
	h.counter_cd = 0
	h.crescent_cd = 0
	h.reset_physics_interpolation()
	var weapon := Game.Equipment.PIKE if shield else Game.Equipment.SWORD  # the Lancer's is the pike
	for pair in [[sword,weapon,Game.Equipment.WEAPON],[shield,Game.Equipment.BUCKLER,Game.Equipment.SHIELD]]:
		if pair[0]: Game.equip_item(pair[1])
		else: Game.gear().unequip(pair[2])
	h.apply_anim_choices()
	h.enter_combat()
	for i in foes.size():
		var e := foes[i]
		e.global_position = spots[i] if i < spots.size() else Vector3(6+i,0,6)
		e.hp = 500
		e._spawn_immune = 0
		e.mark_left = 0.0
		e.reset_physics_interpolation()
	samples.clear()
	await _ticks(38)

## "dash" is the class's own evade, whatever its key.
func _tap(key: String) -> void:
	if key == "dash": key = h.evade_action()
	Input.action_press(key)
	await _ticks(2)
	Input.action_release(key)

func _hit(e: Monster) -> StringName:
	var info := HitInfo.new()
	info.attacker = e
	info.source_pos = e.global_position
	info.kind = &"monster"
	info.raw_damage = 12.0
	info.knock_dir = Vector3.BACK
	return h.receive_hit(info)

func _sec(s: float) -> void:
	await _ticks(roundi(s * Engine.physics_ticks_per_second))

func _press(code: Key) -> void:
	var evt := InputEventKey.new()
	evt.physical_keycode = code
	evt.pressed = true
	Input.parse_input_event(evt)
	await _ticks(3)
	evt = evt.duplicate()
	evt.pressed = false
	Input.parse_input_event(evt)
	await _ticks(3)

func _click(button: MouseButton) -> void:
	for down in [true, false]:
		var evt := InputEventMouseButton.new()
		evt.button_index = button
		evt.pressed = down
		Input.parse_input_event(evt)
		await _ticks(3)

func _run() -> void:
	await _ticks(18)
	h = get_tree().get_first_node_in_group("hero")
	_assert(h.role == Hero.Role.FISTS, "start on fists")
	_assert(Game.cast_to_cursor and not Game.mouse_facing, "hybrid aim by default")
	h.god_mode = true
	h.crit_rate = 0.0
	foes.append(get_tree().get_first_node_in_group("enemy"))
	for i in 4:
		var e := preload("res://scenes/monster.tscn").instantiate() as Monster
		get_tree().current_scene.add_child(e)
		foes.append(e)
	for i in foes.size():
		var e := foes[i]
		e.passive = true
		e.set_physics_process(false)
		e.collision.disabled = false
		e.damaged.connect(_damaged.bind(i))
	var panel := get_tree().get_first_node_in_group("arena_stats_panel")
	for key in Hero.FLOW_DEFAULTS:
		var row: Dictionary = panel.rows.get("hero:" + key, {})
		if row.is_empty():
			_assert(false, "F3 row " + key)
			continue
		var slider := row.slider as HSlider
		var high := slider.max_value
		if is_equal_approx(high, float(Hero.FLOW_DEFAULTS[key])): high = slider.min_value
		slider.value = high
		_assert(is_equal_approx(h.get_arena_stat(key), high), "F3 " + key)
	panel.reset_defaults()
	_assert(h.flow == Hero.FLOW_DEFAULTS, "F3 reset")
	for code in [KEY_3, KEY_2, KEY_1]:
		await _press(code)
		_assert(h.role == code - KEY_1 + 1, "keyboard switch " + str(code))
	for cls in [1, 2, 3]:
		await _place(cls > 1, cls == 2, [])
		_assert(h.has_shield_equipped() == (cls == 2) and h.visual.shield_shown == (cls == 2) and (h.guard_meter > 0) == (cls == 2), "shield and meter only for the Lancer, class " + str(cls))
		_assert(h.visual.twins == (cls == 3) and h.is_sword() == (cls != 1), "weapons, class " + str(cls))
		if cls > 1:
			var want := &"prop_pike" if cls == 2 else &"prop_sword"
			var item := Game.Equipment.PIKE if cls == 2 else Game.Equipment.SWORD
			_assert(h.visual.weapon_section == want and h.is_pike() == (cls == 2) and Game.gear().item_in(Game.Equipment.WEAPON) == item
				and is_equal_approx(h._blade_radius, float(AssetConfig.get_value(want, "blade_radius", 0.0))), "weapon prop, class " + str(cls))
			_assert(h.visual.weapon_prop.visible, "the class weapon is shown, class " + str(cls))
	# the pike is the Lancer's alone: the Swordsman's off-hand blade and back pair are swords
	await _place(true, true, [])
	await _place(true, false, [])
	_assert(h.visual.weapon_section == &"prop_sword" and h.visual.twin_prop.get_child_count() == h.visual.weapon_prop.get_child_count(), "Lancer then Swordsman: twin swords, no pike")
	await _place(true, true, [])
	_assert(h.visual.weapon_section == &"prop_pike" and not h.visual.twin_prop.visible and not h.visual.twins, "Swordsman then Lancer: the pike, no off-hand sword")
	await _place(true, false, [])
	var v := h.visual
	_assert(v.twin_holder.visible and is_equal_approx(v.twin_holder.scale.x / v.full_scale.x, 0.8) and is_equal_approx(v.weapon_holder.scale.x / v.full_scale.x, 0.8), "80 percent dual blades")
	await _pace_checks()
	await _basic_checks()
	await _basic_boundary_checks()
	await _roll_checks()
	await _lancer_checks()
	await _leap_checks()
	await _bash_checks()
	await _sword_checks()
	await _combo_blend_checks()
	await _rush_checks()
	await _carry_checks()
	await _facing_checks()
	await _reach_checks()
	await _stance_checks()
	await _playtest_checks()
	await _kill_checks()
	_voice_checks()
	_look_checks()
	await _breath_checks()
	_panel_checks()
	await _binding_checks()
	await _skill_window_tests()
	await _quickening_checks()
	await _duelist_mark_checks()
	await _hitstop_checks()
	await _strength_checks()
	await _empty_arc_checks()
	await _late_frame_checks()
	await _mark_checks()
	await _cross_feel_checks()
	await _prompt_checks()
	await _combo_key_checks()
	await _defence_checks()
	await _cover_tests()
	await _switch_checks()
	await _qa_dec23_checks()
	await _tuning_checks()
	await _class_gap_checks()
	TimeManager.clear_all()
	var deadline := Time.get_ticks_msec() + 1900
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(10)  # a wall-clock wait: uncapped headless frames would spend --quit-after
		await get_tree().process_frame
	print("[06] checks ", tests, " failed ", failed)
	get_tree().quit(1 if failed else 0)

## What each class deals in 40 s to a still target at level 4 with Tier 1 gear, playing its best loop: the
## Duelist, who has no shield, leads by a little (D224).
func _class_gap_checks() -> void:
	var dps := {}
	for shield: bool in [true, false]:
		await _place(true, shield, [Vector3(0, 0, -0.8)])
		var stats: Dictionary = DataDB.table(&"gear_presets").get("guardian" if shield else "duelist")[1]
		h.attack_mult = Game.growth_at(4)
		h.crit_rate = 0.0  # the dice are counted in afterwards
		h.crit_damage = float(stats.crit_damage)
		h.crescent_cd = 0.0
		h.r_cd = 0.0
		h.counter_cd = 0.0
		foes[0].max_hp = 1e7
		foes[0].hp = 1e7
		var casts := {"crescent": 0, "skill_r": 0}
		var ticks := roundi(40.0 * Engine.physics_ticks_per_second)
		var held := ""
		var i := 0
		while i < ticks:
			TimeManager.clear_all()  # game time only: hit-stop is the same for both
			if h.state == Hero.State.MOVE:
				h.global_position = Vector3.ZERO
			foes[0].global_position = h.global_position + Vector3(0, 0, -0.8)
			if held != "":
				Input.action_release(held)
				held = ""
			elif i % 4 == 0:
				var key := "attack"
				if h.combo_q_ready() and h.skill_cd_left(&"shieldquake" if shield else &"crystal_flurry") <= 0.0:
					key = "crescent"
				elif not shield and h.combo_q_ready() and h.r_cd <= 0.0:
					key = "skill_r"
				Input.action_press(key)
				held = key
			var before := [h.skill_cd_left(&"shieldquake" if shield else &"crystal_flurry"), h.r_cd]
			await _ticks(1)
			casts.crescent += int(h.skill_cd_left(&"shieldquake" if shield else &"crystal_flurry") > before[0])
			casts.skill_r += int(h.r_cd > before[1])
			i += 1
		if held != "":
			Input.action_release(held)
		var dealt := (1e7 - foes[0].hp) / 40.0 * (1.0 + float(stats.crit_rate) * (h.crit_damage - 1.0))
		dps[shield] = dealt
		print("[06] %s, 40 s at level 4: %.1f damage a second, %s" % ["Guardian" if shield else "Duelist", dealt, casts])
		if shield:
			print("[06] pike hits land at %s s, combo with its pause %.2f s" % [range(3).map(func(k: int) -> String: return "%.2f" % h.attack_times(k)[0]),
					h.attack_times(0)[1] + h.attack_times(1)[1] + h.attack_times(2)[3] + float(h.flow.sword_pause)])
		h.attack_mult = 1.0
	var lead: float = dps[false] / dps[true] - 1.0
	print("[06] the Duelist leads by %.1f%%" % (lead * 100.0))
	_assert(lead > 0.0 and lead < 0.18, "the Duelist deals a little more than the Guardian: %+.1f%%" % (lead * 100.0))
	foes[0].max_hp = 500.0
	foes[0].hp = 500.0
	h.load_combat_stats()
	h.crit_rate = 0.0


## D113: the combo and Q windows, the short cooldowns after E or a last hit, Blade Spiral's
## radius, monster spacing and the Roar turning enemies.
func _tuning_checks() -> void:
	h.flow = Hero.FLOW_DEFAULTS.duplicate()
	_assert(is_equal_approx(Game.tuning.q_fast_entry_window, 0.8) and is_equal_approx(Game.tuning.combo_resume_window, 0.8), "both windows are 0.8 s")
	# combo: a click within 0.8 s of the swing's end goes on with the next hit
	for shield in [true, false]:
		for wait in [0.7, 0.9]:
			await _place(true, shield, [])
			await _tap("attack")
			while h.state == Hero.State.ATTACK:
				await _ticks(1)
			await _sec(wait)
			await _tap("attack")
			var want := 1 if wait < 0.8 else 0
			_assert(h.state == Hero.State.ATTACK and h.combo_index == want, "%s: click %.1f s after a swing is hit %d (got %d)" % ["Guardian" if shield else "Duelist", wait, want + 1, h.combo_index + 1])
			await _sec(0.8)
	# a dodge drops the combo
	await _place(true, false, [])
	await _tap("attack")
	while h.state == Hero.State.ATTACK:
		await _ticks(1)
	await _tap("dash")
	await _sec(0.65)
	await _tap("attack")
	_assert(h.state == Hero.State.ATTACK and h.combo_index == 0, "a roll drops the combo")
	await _sec(0.8)
	# Q fast entry 0.7 s after the last hit; gone at 0.9 s
	for shield in [true, false]:
		for wait in [0.7, 0.9]:
			await _place(true, shield, [])
			h._start_attack(h.combo_entries().size() - 1)
			while h.state == Hero.State.ATTACK:
				await _ticks(1)
			await _sec(wait)
			await _tap("crescent")
			_assert(is_equal_approx(h.q_entry_frame, 5.0 if wait < 0.8 else 0.0), "Q %.1f s after the last hit starts at F%.0f (heavy %s)" % [wait, h.q_entry_frame, shield])
			await _sec(1.4)
	# R: 4 s within 0.8 s of the last hit or of E, 8 s on its own
	for shield in [true, false]:
		for how in ["alone", "hit", "e", "late"]:
			await _place(true, shield, [])
			if how == "hit" or how == "late":
				h._start_attack(h.combo_entries().size() - 1)
				while h.state == Hero.State.ATTACK:
					await _ticks(1)
				await _sec(0.5 if how == "hit" else 0.9)
			elif how == "e":
				await _tap("counter")
				while h.state == Hero.State.RUSH:
					await _ticks(1)
				await _sec(0.5)
			await _tap("skill_r")
			await _sec(0.25)
			var want_cd := 4.0 if how in ["hit", "e"] else 8.0
			_assert(h.r_cd > want_cd - 0.4 and h.r_cd <= want_cd, "%s R %s: %.0f s cooldown (%.2f)" % ["Roar" if shield else "Spiral", how, want_cd, h.r_cd])
			await _sec(1.2)
	# Blade Spiral: 1.86 m (was 1.55), to the body's edge
	var reach: float = 1.86 + foes[0].hit_radius()
	await _place(true, false, [Vector3(0, 0, -(reach - 0.05)), Vector3(0, 0, reach + 0.05)])
	await _tap("skill_r")
	await _sec(1.35)
	_assert(samples == {0:4}, "Blade Spiral reaches 1.86 m, four hits " + str(samples))
	# the push comes with the last hit: a live enemy at the edge is still in reach for it
	await _place(true, false, [Vector3(0, 0, -(reach - 0.1))])
	foes[0]._set_state(Monster.State.IDLE)
	foes[0]._knock = Vector3.ZERO
	foes[0].set_physics_process(true)
	foes[0].move_speed_override = 0.0
	await _tap("skill_r")
	await _sec(1.35)
	foes[0].set_physics_process(false)
	foes[0].move_speed_override = -1.0
	_assert(samples == {0:4}, "Blade Spiral: a live enemy at the edge takes all four hits " + str(samples))
	# Roar: everyone in range turns to the hero, whatever they were facing
	await _place(true, true, [Vector3(0, 0, -2.5), Vector3(2.5, 0, 0), Vector3(0, 0, 3.0)])
	for k in 3:
		foes[k].facing_yaw = Hero.yaw_of(foes[k].global_position) # back to the hero
		foes[k]._set_state(Monster.State.CHASE)
		foes[k].set_physics_process(true)
		foes[k].move_speed_override = 0.0
	await _tap("skill_r")
	await _sec(1.0)
	for k in 3:
		var to := CombatMath.flat(h.global_position - foes[k].global_position).normalized()
		_assert(foes[k].forward().dot(to) > 0.95, "Roar turns enemy %d to face the hero (%.2f)" % [k, foes[k].forward().dot(to)])
		foes[k].set_physics_process(false)
		foes[k].move_speed_override = -1.0
	await _cancel_checks()
	# an enemy already winding up keeps its telegraph: the Roar does not swing it
	foes[0]._face_left = 0.0
	foes[0]._set_state(Monster.State.WINDUP)
	foes[0].face_actor(h)
	_assert(foes[0]._face_left == 0.0, "Roar leaves a wind-up's telegraph alone")
	foes[0]._set_state(Monster.State.CHASE)
	foes[0].face_actor(h)
	_assert(foes[0]._face_left > 0.0, "Roar turns a chasing enemy")
	foes[0]._set_state(Monster.State.IDLE)
	foes[0]._face_left = 0.0
	await _spacing_checks()


## The evade cuts every skill short and starts the dodge at once, if a charge is ready.
func _cancel_checks() -> void:
	for shield in [true, false]:
		var skills := {"Q": "crescent", "E": "counter", "R": "skill_r"}
		for key in skills:
			for at in [0.1, 0.45]:
				await _place(true, shield, [])
				await _tap(skills[key])
				var cast := h.state
				await _sec(at)
				var who := "%s %s at %.2f s" % ["Guardian" if shield else "Duelist", key, at]
				_assert(cast in Hero.SKILL_STATES and h.state == cast, who + ": the skill is running")
				await _tap("dash")
				_assert(h.state == Hero.State.DASH and h.is_invulnerable() and h.rolls == h.max_rolls() - 1, who + ": the evade cancels it into the dodge")
				await _sec(1.0)
				_assert(h.state == Hero.State.MOVE, who + ": the skill does not come back")
	# cancelled before it lands: no damage, no leftover effect
	for key in ["crescent", "skill_r"]:
		await _place(true, true, [Vector3(0, 0, -1.2)])
		await _tap(key)
		await _sec(0.1)
		await _tap("dash")
		await _sec(1.0)
		_assert(samples.is_empty() and h._special.mode == &"", "Guardian %s cancelled early does nothing %s" % [key, str(samples)])
	# no charge: the skill goes on
	await _place(true, true, [])
	h.rolls = 0
	await _tap("skill_r")
	await _tap("dash")
	_assert(h.state == Hero.State.ROAR, "no charge: the evade does not cancel")
	await _sec(1.2)


## Monsters that start in one spot push apart and fan out around the hero.
func _spacing_checks() -> void:
	await _place(true, true, [Vector3(0, 0, -2.6), Vector3(0.02, 0, -2.6), Vector3(-0.02, 0, -2.6), Vector3(0, 0, -2.62), Vector3(0, 0, -2.58)])
	for e in foes:
		e._set_state(Monster.State.CHASE)
		e.set_physics_process(true)
	await _sec(4.0)
	var closest := INF
	var bearings: Array[float] = []
	for i in foes.size():
		var from := CombatMath.flat(foes[i].global_position - h.global_position)
		bearings.append(atan2(from.x, from.z))
		for j in range(i + 1, foes.size()):
			closest = minf(closest, CombatMath.flat(foes[i].global_position - foes[j].global_position).length())
	bearings.sort()
	var widest := 0.0
	for i in bearings.size():
		widest = maxf(widest, fposmod(bearings[(i + 1) % bearings.size()] - bearings[i], TAU))
	print("[06] spacing: closest pair %.2f m, widest empty arc %.0f deg" % [closest, rad_to_deg(widest)])
	_assert(closest > 0.6, "five monsters no longer stack (closest pair %.2f m)" % closest)
	_assert(widest < deg_to_rad(180.0), "they ring the hero (widest empty arc %.0f deg)" % rad_to_deg(widest))
	for e in foes:
		e.set_physics_process(false)

func _basic_checks() -> void:
	# basic attacks are area attacks: both foes in the arc once each, not the far one or the one behind
	for cls in [1, 2, 3]:
		for index in 3:
			await _place(cls > 1, cls == 2, [Vector3(-0.3,0,-0.78), Vector3(0.3,0,-0.78), Vector3(0,0,-2.4), Vector3(0,0,1.05)])
			h._start_attack(index)
			await _ticks(90)
			_assert(samples == {0:1, 1:1}, "class %d hit %d hits everyone in the arc once " % [cls, index + 1] + str(samples))
	await _place(false, false, [Vector3(0,0,-0.9)])
	await _tap("block")
	await _tap("crescent")
	await _tap("counter")
	await _tap("skill_r")
	_assert(h.state == Hero.State.MOVE, "fists: no skills, no guard")
	# a punch or cut that kills one still freezes for the survivor
	await _place(true, false, [Vector3(-0.3,0,-0.78), Vector3(0.3,0,-0.78)])
	foes[0].hp = 1.0
	TimeManager.clear_all()
	h._start_attack(0)
	var slowest := 1.0
	for i in 40:
		await get_tree().physics_frame
		slowest = minf(slowest, Engine.time_scale)
	_assert(samples == {0:1, 1:1} and slowest < 0.5, "area cut: survivor gets hit-stop %s %.2f" % [samples, slowest])
	foes[0].respawn()
	foes[0].collision.disabled = false
	await _place(true, false, [Vector3(0,0,-0.88)])
	await _tap("attack")
	for i in [1, 2]:
		await _ticks(7)
		await _tap("attack")
		for j in 60:
			if h.combo_index == i: break
			await _ticks(1)
		_assert(h.combo_index == i, "buffer links to twin cut " + str(i + 1))
	await _sec(0.55)
	_assert(h.combo_entries().size() == 3 and h._combo_rest > 0 and samples == {0:3}, "3 impacts and finisher pause " + str(samples))

## Tight basic-attack boundary checks for all three classes: just inside reach hits,
## just past reach misses, outside the class arc misses, and close behind misses;
## plus an arc-width contrast proving Duelist (150 deg) hits where Guardian (70 deg) misses.
func _basic_boundary_checks() -> void:
	var mon_r := foes[0].hit_radius()
	var specs := [
		[1, "Wanderer", "Fist Combo", false, false],
		[2, "Guardian", "Thrust", true, true],
		[3, "Duelist", "Blade Combo", true, false],
	]
	for spec: Array in specs:
		var cls: int = spec[0]
		var who: String = spec[1]
		var move: String = spec[2]
		await _place(spec[3], spec[4], [])
		var clip_name := h.combo_entries()[0]
		var c := h.visual.clip(StringName(clip_name))
		var reach := float(c.get("reach", 0.8)) + (0.05 if h.is_sword() else 0.09) + (float(h.flow.fist_reach) if cls == 1 else 0.0)
		var lunge := h._arr(&"lunge_distance", 0)
		var d_in := reach + lunge + mon_r - 0.14
		var d_out := reach + lunge + mon_r + 0.18
		var half_arc := h.attack_arc() * 0.5
		var side_deg := half_arc + 35.0  # past half_arc + atan2(mon_r=0.34, 0.75) (~24.4 deg)
		var side_rad := deg_to_rad(side_deg)
		var side_pos := Vector3(sin(side_rad) * 0.75, 0.0, -lunge - cos(side_rad) * 0.75)
		await _place(spec[3], spec[4], [
			Vector3(0.0, 0.0, -d_in),     # 0: just inside reach -> hit
			Vector3(0.0, 0.0, -d_out),    # 1: just past reach -> miss
			side_pos,                     # 2: outside class arc at 0.75 m -> miss
			Vector3(0.0, 0.0, 0.55),      # 3: close behind -> miss
		])
		h._start_attack(0)
		await _ticks(90)
		_assert(samples.get(0, 0) == 1, "%s %s: hits foe inside reach %.2f m (samples=%s)" % [who, move, d_in, str(samples)])
		_assert(not samples.has(1), "%s %s: misses foe past reach %.2f m (samples=%s)" % [who, move, d_out, str(samples)])
		_assert(not samples.has(2), "%s %s: misses foe outside %.0f deg arc at %.0f deg (samples=%s)" % [who, move, h.attack_arc(), side_deg, str(samples)])
		_assert(not samples.has(3), "%s %s: misses foe 0.55 m behind hero (samples=%s)" % [who, move, str(samples)])
	# Arc-width contrast at 68 deg off forward (0.75 m from post-lunge): inside Duelist 150 deg, outside Guardian 70 deg.
	var contrast_rad := deg_to_rad(68.0)
	await _place(true, false, [])
	var duel_lunge := h._arr(&"lunge_distance", 0)
	await _place(true, false, [Vector3(sin(contrast_rad) * 0.75, 0.0, -duel_lunge - cos(contrast_rad) * 0.75)])
	h._start_attack(0)
	await _ticks(90)
	_assert(samples == {0: 1}, "Duelist Blade Combo (150 deg arc): hits foe at 68 deg off-axis (samples=%s)" % str(samples))
	await _place(true, true, [])
	var guard_lunge := h._arr(&"lunge_distance", 0)
	await _place(true, true, [Vector3(sin(contrast_rad) * 0.75, 0.0, -guard_lunge - cos(contrast_rad) * 0.75)])
	h._start_attack(0)
	await _ticks(90)
	_assert(samples.is_empty(), "Guardian Thrust (70 deg arc): misses foe at 68 deg off-axis (samples=%s)" % str(samples))

func _roll_checks() -> void:
	# fists: one charge, 4.5 s, 1.5 m in 0.40 s, through an enemy, never on a held key
	await _place(false, false, [Vector3(0,0,-0.75)])
	Input.action_press("dash")
	await _ticks(2)
	var at := h.state_time
	_assert(h.state == Hero.State.DASH and h.rolls == 0 and h.is_invulnerable() and h.visual.current_clip() == &"dash", "fists roll spends the charge")
	_assert(_hit(foes[0]) == &"evaded", "a roll evades")
	await _sec(0.40 - at)
	await _ticks(2)
	_assert(h.state == Hero.State.MOVE and h.position.z < -1.45, "roll ends at 0.40 s, past the enemy " + str(h.position))
	await _sec(0.6)
	_assert(h.state == Hero.State.MOVE and h.rolls == 0, "holding the button does not roll again")
	Input.action_release("dash")
	await _tap("dash")
	_assert(h.state != Hero.State.DASH, "no second fists roll before the refill")
	await _sec(3.4)
	_assert(h.rolls == 0, "not refilled before 4.5 s")
	await _sec(0.15)
	_assert(h.rolls == 1, "refilled by 4.5 s")
	await _place(false, false, [])
	await _tap("dash")
	await _sec(0.5)
	_assert(absf(h.position.z + 1.5 + 0.0) < 0.12, "roll covers about 1.5 m " + str(h.position))
	# swords: two charges, refilled one after another
	await _place(true, false, [])
	await _tap("dash")
	_assert(h.rolls == 1, "first sword roll")
	await _sec(0.60)
	await _tap("dash")
	_assert(h.state == Hero.State.DASH and h.rolls == 0, "second roll at 0.60 s")
	await _sec(0.65)
	await _tap("dash")
	_assert(h.state == Hero.State.MOVE and h.rolls == 0, "third roll refused")
	await _sec(3.15)
	_assert(h.rolls == 0, "nothing back just before 4.5 s")
	await _sec(0.12)
	_assert(h.rolls == 1, "one charge back at 4.5 s")
	await _sec(4.40)
	_assert(h.rolls == 1, "second not back before 9.0 s")
	await _sec(0.15)
	_assert(h.rolls == 2, "both back at 9.0 s")
	await _place(true, false, [])
	await _tap("dash")
	await _sec(4.45 - 2.0 / Engine.physics_ticks_per_second)
	await _tap("dash")
	_assert(h.rolls == 0, "second spent at 4.45 s")
	await _sec(0.07)
	_assert(h.rolls == 1, "first still returns 50 ms later")
	# the Duelist rolls with both swords in hand (pack 35), and one buffered press survives the roll
	await _place(true, false, [])
	await _tap("dash")
	_assert(h.visual.weapon_drawn, "swords stay in hand in the roll")
	await _sec(0.05)
	await _tap("attack")
	await _sec(0.60)
	_assert(h.state == Hero.State.ATTACK and h.visual.weapon_drawn, "buffered cut follows the roll with swords out")
	# terrain
	await _place(true, false, [])
	var wall := _wall(Vector3(0,0.8,-0.8), Vector3(2,1.6,0.04))
	await _ticks(3)
	await _tap("dash")
	await _sec(0.65)
	_assert(h.position.z > -0.55, "a wall stops the roll " + str(h.position))
	wall.queue_free()
	await _ticks(3)
	# Lancer backstep
	await _place(true, true, [])
	Input.action_press("move_right")
	await _tap("dash")
	Input.action_release("move_right")
	_assert(h.rolls == 0 and h.visual.current_clip() == &"knight_step", "Lancer backstep")
	await _sec(0.72)
	_assert(h.state == Hero.State.MOVE and not h.is_invulnerable(), "Step Back: over by 0.72 s")
	_assert(absf(h.position.dot(_right()) + 1.7) < 0.08 and absf(h.position.dot(_right().cross(Vector3.UP))) < 0.05, "backstep goes back from the WASD facing " + str(h.position))
	await _sec(4.08)
	_assert(h.rolls == 0, "backstep not ready before 5 s")
	await _sec(0.3)
	_assert(h.rolls == 1, "backstep ready at 5 s")

## Pack 38's frames (D153): the hero's panel follows the class, the bars say what the hero has, and
## an ordinary enemy carries its own bar while the top panel waits for a boss.
func _hud_frame_tests(h: Hero, hud: Node) -> void:
	var frame: Control = hud._hero_frame
	var hp_was := h.hp
	h.hp = h.max_hp * 0.2
	hud._process(0.016)
	_assert(is_equal_approx(hud._hp_bar.value, 0.2) and hud._hp_bar.urgent, "HP bar at a fifth, its rim beating")
	_assert(hud._hp_bar._readout == "%d / %d" % [ceili(h.hp), ceili(h.max_hp)], "HP in numbers (%s)" % hud._hp_bar._readout)
	_assert(frame.find_children("*", "", false, false).size() == 2 and not "max_mp" in h, "no mana: the panel holds HP and guard only (D223)")
	h.hp = hp_was
	hud._process(0.016)
	_assert(not hud._hp_bar.urgent, "the rim stops above a quarter")
	_assert(not hud._guard_bar.visible and frame.size.y == frame.SHORT, "no guard bar for the Wanderer, and a shorter panel")
	h.switch_class(Hero.Role.LANCER)
	hud._process(0.016)
	_assert(hud._guard_bar.visible and frame.size.y == frame.TALL and frame.get_global_rect().encloses(hud._guard_bar.get_global_rect()),
			"the Guardian's panel grows to hold the guard bar")
	_assert(hud._shiori_frame.position.y > frame.get_global_rect().end.y, "what hangs under it moves down with it")
	h.guard_broken = true
	hud._process(0.016)
	_assert(hud._guard_bar.broken and hud._skill_bar.slot(&"guard").note == "Broken", "a broken guard shows on its bar and its tile")
	h.guard_broken = false
	_assert(hud._skill_bar.slot(&"shield_bash").note == "Block", "Shield Bash says what it waits for")
	h.switch_class(Hero.Role.SWORDSMAN)
	_assert(not hud._mon_panel.visible, "the boss panel waits for a boss")
	hud._combo.set_count(0)
	for i in 20:
		hud._combo.tick(0.05)
	hud._combo.set_count(1)
	hud._combo.tick(0.016)
	_assert(not hud._combo.visible, "one hit is no combo")
	hud._combo.set_count(7)
	hud._combo.tick(0.016)
	_assert(hud._combo.visible and hud._combo.count == 7, "seven hits are")
	hud._combo.set_count(0)
	for i in 20:
		hud._combo.tick(0.05)
	_assert(not hud._combo.visible, "and the count fades when the combo ends")
	for id: StringName in SkillCatalog.SKILLS:
		_assert(id in HudKit.ICON_ORDER and InputMap.has_action(SkillCatalog.action(id)), "%s has an icon and a key" % id)
	h.switch_class(Hero.Role.FISTS)
	hud._process(0.016)


## D154: the skill window lists the class's skills, a locked one can't be cast, keys are live, and
## Esc closes it without pausing.
func _skill_window_tests() -> void:
	var win := get_tree().get_first_node_in_group("skill_window") as SkillWindow
	var hud := get_tree().get_first_node_in_group("hud")
	var bars := [[], SkillBar.WANDERER, SkillBar.GUARDIAN, SkillBar.DUELIST]
	_assert(win != null and not win.visible, "the skill window starts closed")
	await _press(KEY_K)
	_assert(win.visible and Game.is_mouse_locked(), "K opens it and it takes the mouse")
	for row: Array in [[1, 2], [2, 7], [3, 6]]:
		await _place(row[0] > 1, row[0] == 2, [])
		win.page.refresh(h)
		var ids := win.page.rows.map(func(r: Dictionary) -> StringName: return r.id)
		_assert(ids.size() == row[1] + 1 and ids.back() == &"quickening", "class %d: %d skills and Quickening (%s)" % [row[0], row[1], ids])
		_assert(bars[row[0]].all(func(id: StringName) -> bool: return id == &"" or id in ids), "class %d: all of the bar is in the window" % row[0])
		var locked := win.page.rows.filter(func(r: Dictionary) -> bool: return r.locked).map(func(r: Dictionary) -> StringName: return r.id)
		_assert(locked == ([&"quickening"] if row[0] == 1 else []), "class %d: the arena locks nothing but the bare fists' Quickening (%s)" % [row[0], locked])
		_assert(Rect2(0, 0, 1920, 1080).encloses(win.page.frame), "class %d: the window fits the screen (%s)" % [row[0], win.page.frame])
	# numbers are the hero's own
	await _place(true, false, [])
	_assert(SkillCatalog.format_meta(&"blade_spiral", h.flow) == ["8 s", "4 s after a combo"], "Blade Spiral's cooldowns, and no cost " + str(SkillCatalog.format_meta(&"blade_spiral", h.flow)))
	_assert(SkillCatalog.format_meta(&"crystal_flurry", h.flow) == ["8 s", "Fast, 4 s after a combo"], "Crystal Flurry's half cooldown " + str(SkillCatalog.format_meta(&"crystal_flurry", h.flow)))
	h.flow.twin_rush_cd = 2.5
	_assert(SkillCatalog.format_meta(&"passing_cut", h.flow)[0] == "2.5 s", "an edited cooldown shows")
	h.flow.twin_rush_cd = Hero.FLOW_DEFAULTS.twin_rush_cd
	await _skill_point_tests(win)
	# rebinding: the row, the close button, and the key that opens it
	var was := {&"crescent": InputMap.action_get_events(&"crescent"), &"skill_window": InputMap.action_get_events(&"skill_window")}
	for pair: Array in [[&"crescent", KEY_F], [&"skill_window", KEY_J]]:
		var key := InputEventKey.new()
		key.physical_keycode = pair[1]
		InputMap.action_erase_events(pair[0])
		InputMap.action_add_event(pair[0], key)
	win.page.refresh(h)
	_assert(_window_row(win, &"crystal_flurry").key == "F" and win.page._close_key == "J", "rebound keys show at once")
	await _press(KEY_K)
	_assert(win.visible, "the old key does nothing")
	await _press(KEY_J)
	_assert(not win.visible and not Game.is_mouse_locked(), "the new key closes it and gives the mouse back")
	for id: StringName in was:
		InputMap.action_erase_events(id)
		for ev: InputEvent in was[id]:
			InputMap.action_add_event(id, ev)
	# locked: greyed with its condition, padlocked on the bar, not castable, not prompted
	for row: Array in [[2, &"breakthrough", KEY_C, "Reach level 4"], [2, &"shieldquake", KEY_Q, "Reach level 2"], [3, &"blade_spiral", KEY_R, "Reach level 3"], [3, &"dash", -1, "Complete Quest 2"]]:
		for locked: bool in [true, false]:
			await _place(true, row[0] == 2, [])
			Game.skill_unlock_overrides[row[1]] = not locked
			var cast := [false]
			var watch := func() -> void: cast[0] = cast[0] or h.state != Hero.State.MOVE
			get_tree().physics_frame.connect(watch)
			if int(row[2]) >= 0: await _press(row[2])
			else: await _click(MOUSE_BUTTON_RIGHT)
			get_tree().physics_frame.disconnect(watch)
			_assert(cast[0] != locked, "%s %s" % [row[1], "locked: its key does nothing" if locked else "unlocked: casts"])
			win.page.refresh(h)
			var shown := _window_row(win, row[1])
			_assert(shown.locked == locked and (shown.note == row[3]) == locked, "%s: its row says so (%s)" % [row[1], shown.note])
			hud._process(0.016)
			_assert(hud._skill_bar.slot(row[1]).locked == locked, "%s: and its tile" % row[1])
	# a locked key leaves the press before it alone
	Game.skill_unlock_overrides = {&"passing_cut": false}
	await _place(true, false, [])
	h._combo_rest = 0.3
	h._buffer = &"attack"
	h._buffer_age = 0.0
	await _press(KEY_C)
	_assert(h._buffer == &"attack" or h.state == Hero.State.ATTACK, "a locked key doesn't lose the hit already pressed")
	Game.skill_unlock_overrides = {&"shieldquake": false}
	await _place(true, true, [])
	h._arm_q_fast_entry()
	_assert(h.chain_skill() == &"", "no prompt for a skill he hasn't learned")
	Game.skill_unlock_overrides.clear()
	_assert(h.chain_skill() == &"shieldquake", "and one once he has")
	# outside the arena the story decides
	var arena := get_tree().get_first_node_in_group("combat_arena")
	arena.remove_from_group("combat_arena")
	_assert(not Game.is_skill_unlocked(&"thrust", 2) and Game.is_skill_unlocked(&"fist_combo", 1), "a new story: only the bare fists")
	Game.quests_done = 1
	_assert(not Game.is_skill_unlocked(&"thrust", 2), "Quest 1 doesn't open the class")
	Game.story_progress.set_level(5)
	_assert(not Game.is_skill_unlocked(&"shieldquake", 2), "nor do levels without Quest 2")
	Game.quests_done = 2
	for level in range(1, 7):
		Game.story_progress.set_level(level)
		_assert_opened(level, "story")
	Game.story_progress.set_level(1)
	Game.quests_done = 0
	arena.add_to_group("combat_arena")
	# F3's "Skill locks: By level" opens them the same way by the arena's own level
	var was_level := Game.arena_progress.level
	var locks: Button = get_tree().get_first_node_in_group("arena_stats_panel").find_child("SkillLocks", true, false)
	_assert(not Game.arena_skill_locks and locks.text.contains("Off"), "the arena starts with every skill open")
	locks.pressed.emit()
	_assert(Game.arena_skill_locks and locks.text.contains("By level"), "the F3 button turns the levels on " + locks.text)
	for level in range(1, 7):
		Game.arena_progress.set_level(level)
		_assert_opened(level, "arena")
	Game.arena_progress.set_level(3)
	await _place(true, true, [])
	hud._process(0.016)
	var bar: SkillBar = hud._skill_bar
	_assert(bar.slot(&"breakthrough").locked and bar.slot(&"breakthrough").opens_at == "Lv 4" and not bar.slot(&"shield_bash").locked and bar.slot(&"shield_bash").opens_at == "",
			"at level 3 C is padlocked with Lv 4 on it, Shield Bash is open")
	win.page.refresh(h)
	_assert(_window_row(win, &"breakthrough").locked and _window_row(win, &"breakthrough").note == "Reach level 4" and not _window_row(win, &"shield_bash").locked, "and the K window says the same")
	Game.arena_progress.set_level(4)
	hud._on_hero_leveled(4)
	_assert(hud._level_banner.detail.contains("Breakthrough"), "the level banner names what it opened: " + hud._level_banner.detail)
	await _press(KEY_C)
	_assert(h.state == Hero.State.RUSH, "and C works from then on")
	locks.pressed.emit()
	hud._on_hero_leveled(4)
	_assert(not Game.arena_skill_locks and not hud._level_banner.detail.contains("Breakthrough"), "with the locks off it names none")
	hud._level_banner._t = 0.0
	Game.arena_progress.set_level(was_level)
	# with it open: no skill casts, Esc closes it and doesn't pause, death closes it
	await _place(true, false, [])
	await _press(KEY_K)
	await _click(MOUSE_BUTTON_LEFT)
	await _press(KEY_Q)
	_assert(win.visible and h.state == Hero.State.MOVE, "clicks and skill keys wait while it is open")
	await _press(KEY_ESCAPE)
	_assert(not win.visible and not get_tree().paused, "Esc closes it without pausing")
	# its button: closes on release, and that click is not an attack
	await _place(true, false, [])
	await _press(KEY_K)
	win.page.refresh(h)
	var swung := [false]
	var look := func() -> void: swung[0] = swung[0] or h.state != Hero.State.MOVE
	get_tree().physics_frame.connect(look)
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = win.page.close_rect.get_center()
		if down: Input.action_press("attack")
		else: Input.action_release("attack")
		win._on_gui_input(click)
		_assert(win.visible == down, "Close: %s" % ("waits for the release" if down else "closes"))
		await _ticks(3)
	get_tree().physics_frame.disconnect(look)
	_assert(not swung[0], "clicking Close is not an attack")
	# T and K are one at a time
	var spawner := get_tree().get_first_node_in_group("monster_spawner")
	spawner.toggle()
	await _press(KEY_K)
	_assert(win.visible and not spawner.visible, "K closes the spawner")
	spawner.toggle()
	_assert(spawner.visible and not win.visible, "and the spawner closes K")
	spawner.toggle()
	_assert(not Game.is_mouse_locked(), "with both shut the mouse is the hero's")
	get_tree().get_first_node_in_group("controls_panel").toggle()
	await _press(KEY_K)
	_assert(win.visible and not get_tree().get_first_node_in_group("controls_panel").visible, "it takes the place of the H list")
	var state := h.state
	h.state = Hero.State.DEAD
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(not win.visible and not Game.is_mouse_locked(), "it closes when he dies")
	h.state = state


## The unlock order (D172): which of the two classes' skills are open at a level.
func _assert_opened(level: int, where: String) -> void:
	var want := {
		2: {&"thrust": 1, &"guard": 1, &"step_back": 1, &"shieldquake": 2, &"shield_bash": 3, &"breakthrough": 4, &"guardians_roar": 5, &"quickening": 5},
		3: {&"blade_combo": 1, &"dash": 1, &"crystal_flurry": 2, &"blade_spiral": 3, &"passing_cut": 4, &"leaping_slash": 5, &"quickening": 5},
	}
	for role: int in want:
		var wrong := []
		for id: StringName in want[role]:
			if Game.is_skill_unlocked(id, role) != (level >= int(want[role][id])): wrong.append(id)
		_assert(wrong.is_empty(), "%s, class %d at level %d: the right skills are open (wrong: %s)" % [where, role, level, wrong])


## Seconds from the key to the end of a cast, the seconds at which it hit, and the damage of each.
func _timed_cast(role: int, id: StringName, quick: bool, primed: bool) -> Dictionary:
	await _place(true, role == 2, [Vector3(0, 0, -0.9)])
	h.crit_rate = 0.0
	h.reset_quickening()
	for cd in ["counter_cd", "rush_cd", "r_cd", "leap_cd", "bash_cd", "crescent_cd"]: h.set(cd, 0.0)
	if quick: h.try_quickening()
	if primed: h._arm_q_fast_entry()
	if id == &"shield_bash": h._bash_window = 3.0
	var foe := foes[0] as Monster
	foe.max_hp = 9999.0
	foe.hp = 9999.0
	var out := {"time": 0.0, "hits": [], "damage": []}
	var combo := id in [&"thrust", &"blade_combo"]
	h._buffer = SkillCatalog.action(id)
	h._buffer_age = 0.0
	var left := foe.hp
	var started := false
	# hit-stop is real time and never sped up, so count game time; a fast headless run can spend
	# hundreds of ticks inside one, hence the long limit
	for i in 6000:
		await get_tree().physics_frame
		if h.state != Hero.State.MOVE: started = true
		if started: out.time += get_physics_process_delta_time()
		if foe.hp < left - 0.01:
			out.hits.append(out.time)
			out.damage.append(snappedf(left - foe.hp, 0.1))
			left = foe.hp
		if combo and h.state == Hero.State.ATTACK and h.combo_index < 2:
			h._buffer = &"attack"
			h._buffer_age = 0.0
		if started and h.state == Hero.State.MOVE: break
	h._consume()
	return out


## D155: 1.3x for combos, lunges and skills, the same hits and damage; nothing else changes.
## The Duelist's mark (D228): Passing Cut puts it on one enemy, the nearest; for 8 s every hit on it ignores a tenth of
## its defense (a twentieth on a boss), however often it is marked.
func _duelist_mark_checks() -> void:
	await _place(true, false, [Vector3(-0.1, 0, -1.2), Vector3(0.45, 0, -1.6)])
	for f: Monster in [foes[0], foes[1]]:
		f.defense = 10.0
		f.passive = true
		f.move_speed_override = 0.0
		f.set_physics_process(true)  # the mark's time runs in it
	h.crit_rate = 0.0
	await _tap("counter")
	await _sec(0.75)
	var marked := foes.filter(func(f: Monster) -> bool: return f.mark_left > 0.0)
	_assert(marked.size() == 1 and marked[0].mark_left > 7.0 and marked[0].mark_left <= 8.0 and marked[0]._mark_sign.visible, "Passing Cut marks one enemy for 8 s (%d)" % marked.size())
	if marked.is_empty():
		return
	var one: Monster = marked[0]
	var other: Monster = foes[1] if one == foes[0] else foes[0]
	_assert(is_equal_approx(one.effective_defense(), 9.0) and is_equal_approx(other.effective_defense(), 10.0), "it ignores 10%% of the marked one's defense: %.2f of 10" % one.effective_defense())
	h.mark(one)
	_assert(is_equal_approx(one.effective_defense(), 9.0) and one.mark_left == 8.0, "a second mark only starts the time again")
	var hit := HitInfo.new()  # nobody's: a friend's hit gets it too
	hit.raw_damage = 40.0
	one.take_hit(hit)
	_assert(is_equal_approx(hit.damage, 31.0), "anyone's hit of 40 deals 31 instead of 30 (%.2f)" % hit.damage)
	h.mark(other)
	await _ticks(2)
	_assert(one.mark_left == 0.0 and not one._mark_sign.visible and other._mark_sign.visible, "a new mark takes the old one off")
	other.mark_left = 0.02
	await _ticks(6)
	_assert(is_equal_approx(other.effective_defense(), 10.0) and not other._mark_sign.visible, "and it runs out")
	var warden := BossBellWarden.new()
	_assert(is_equal_approx(warden.mark_share(), 0.05), "a boss loses 5%")
	warden.free()
	for f: Monster in [foes[0], foes[1]]:
		f.defense = Game.tuning.monster_base_defense
		f.passive = false
		f.move_speed_override = -1.0
		f.set_physics_process(false)


func _quickening_checks() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	var tick := get_physics_process_delta_time()
	await _place(false, false, [])
	await _press(KEY_SHIFT)
	_assert(not h.quickening_active() and h.quickening_cd == 0.0, "bare fists have no Quickening")
	var prev_crit := h.crit_rate
	var prev_max := (foes[0] as Monster).max_hp
	for row: Array in [[2, &"thrust", 3], [2, &"shieldquake", 1], [2, &"breakthrough", 3], [2, &"guardians_roar", 0], [2, &"shield_bash", 2],
			[3, &"blade_combo", 3], [3, &"crystal_flurry", 11], [3, &"passing_cut", 2], [3, &"blade_spiral", 4]]:
		var primes := [false, true] if row[1] in [&"shieldquake", &"crystal_flurry"] else [false]
		for primed: bool in primes:
			var slow := await _timed_cast(row[0], row[1], false, primed)
			var fast := await _timed_cast(row[0], row[1], true, primed)
			var ratio: float = slow.time / maxf(fast.time, 0.001)
			var name := "%s%s" % [row[1], " (fast entry)" if primed else ""]
			# each step of a move rounds up to a tick, so allow one per swing
			var slack: float = 1.3 * tick * (3.0 if row[2] == 3 and row[1] in [&"thrust", &"blade_combo"] else 1.5) / maxf(fast.time, 0.001)
			_assert(absf(ratio - 1.3) <= slack + 0.02, "%s: %.3f s -> %.3f s (%.2fx)" % [name, slow.time, fast.time, ratio])
			var late := 0.0  # each blow lands 1.3x sooner too, give or take the same ticks
			for i in mini(slow.hits.size(), fast.hits.size()): late = maxf(late, absf(slow.hits[i] - 1.3 * fast.hits[i]))
			_assert(late <= 1.3 * tick * (3.0 if row[2] == 3 and row[1] in [&"thrust", &"blade_combo"] else 1.5) + 0.02 * fast.time, "%s: every blow keeps its place in the move (off by %.3f s)" % [name, late])
			_assert(slow.hits.size() == row[2] and fast.damage == slow.damage, "%s: the same %d hits and damage (%s / %s)" % [name, row[2], slow.damage, fast.damage])
	# Leaping Slash is an evade as well: the same to the tick (D173)
	var leaps := [await _timed_cast(3, &"leaping_slash", false, false), await _timed_cast(3, &"leaping_slash", true, false)]
	_assert(absf(leaps[0].time - leaps[1].time) < tick * 1.5 and leaps[0].hits.size() == 2 and leaps[0].damage == leaps[1].damage
			and absf(leaps[0].hits[0] - leaps[1].hits[0]) < tick * 1.5, "Quickening leaves Leaping Slash alone (%.3f s / %.3f s)" % [leaps[0].time, leaps[1].time])
	h.crit_rate = prev_crit
	foes[0].max_hp = prev_max
	# with nobody in the way: the same ground covered, sooner
	for role: int in [2, 3]:
		var runs := []
		for quick: bool in [false, true]:
			await _place(true, role == 2, [])
			h.reset_quickening()
			h.rush_cd = 0.0
			if quick: h.try_quickening()
			var from := h.global_position
			h._buffer = SkillCatalog.action(&"breakthrough" if role == 2 else &"passing_cut")
			h._buffer_age = 0.0
			var n := 0
			for i in 200:
				await get_tree().physics_frame
				if h.state != Hero.State.MOVE: n += 1
				elif n > 0: break
			runs.append([h.global_position.distance_to(from), n * tick])
		_assert(absf(runs[0][0] - runs[1][0]) < 0.12 and runs[0][0] > 1.0, "class %d: E covers the same ground (%.2f / %.2f m)" % [role, runs[0][0], runs[1][0]])
		_assert(absf(runs[0][1] / runs[1][1] - 1.3) < 0.06, "class %d: E at full range: %.3f s -> %.3f s" % [role, runs[0][1], runs[1][1]])
	# pressed mid-swing: that swing goes on as it was, the next one is faster
	await _place(true, false, [])
	h.reset_quickening()
	h._buffer = &"attack"
	h._buffer_age = 0.0
	await _ticks(4)
	var before := h.attack_times(0)
	var at := h.state_time
	await _press(KEY_SHIFT)
	_assert(h.quickening_active() and h.state == Hero.State.ATTACK and h.state_time > at and h.attack_times(0) == before, "Shift in a swing interrupts nothing and leaves it at its pace")
	_assert(is_equal_approx(h.quickening_cd - h.quickening_left, 30.0) and h.quickening_left > 29.0, "30 s of it, 60 s to the next, both from the key")
	await _place_quick(3)
	_assert(is_equal_approx(before[3] / h.attack_times(0)[3], 1.3), "the next one is 1.3x")
	await _ticks(2)
	_assert(not h.try_quickening() and h.quickening_left < 30.0, "it can't be pressed again on cooldown")
	# what stays at 1.0x: every clock and the walk, over the same 30 ticks
	var went := []
	for quick: bool in [false, true]:
		await _place(true, true, [])
		h.reset_quickening()
		if quick: h.try_quickening()
		for cd in ["counter_cd", "rush_cd", "r_cd", "bash_cd", "crescent_cd", "leap_cd", "_bash_window"]: h.set(cd, 3.0)
		h.guard_meter = 40.0
		h._guard_rest = 99.0
		h.rolls = 0
		h._roll_t = 0.0
		var from := h.global_position
		Input.action_press("move_up")
		await _ticks(30)
		Input.action_release("move_up")
		went.append([h.counter_cd, h.rush_cd, h.r_cd, h.bash_cd, h.crescent_cd, h.leap_cd, h._bash_window, h.guard_meter, h.roll_wait(),
				h.global_position.distance_to(from)].map(func(v: float) -> float: return snappedf(v, 0.001)))
	_assert(went[0] == went[1] and went[0][0] < 2.9 and went[0][7] > 40.0 and went[0][9] > 0.3,
			"cooldowns, Shield Bash's window, guard and the walk run at 1.0x (%s / %s)" % went)
	for role: int in [2, 3]:
		var times := []
		for quick: bool in [false, true]:
			await _place(true, role == 2, [])
			h.reset_quickening()
			if quick: h.try_quickening()
			h._buffer = &"dash"
			h._buffer_age = 0.0
			await _ticks(2)
			var n := 0
			var clip := 0.0  # how far into its clip he is, 15 ticks on
			while h.state == Hero.State.DASH and h.is_invulnerable() and n < 200:
				n += 1
				if n == 15: clip = h.visual.current_time()
				await get_tree().physics_frame
			h._arm_q_fast_entry()
			var w := 0
			while h.combo_q_ready() and w < 200:
				w += 1
				await get_tree().physics_frame
			times.append([n, w, snappedf(clip, 0.001)])
		_assert(times[0] == times[1] and times[0][0] > 5 and times[0][2] > 0.02, "class %d: the evade, its i-frames and the 0.8 s window last as long (%s ticks)" % [role, times])
	# the block: raised as fast, held as firmly
	var raised := []
	for quick: bool in [false, true]:
		await _place(true, true, [Vector3(0,0,-1.0)])
		h.reset_quickening()
		if quick: h.try_quickening()
		Input.action_press("block")
		var n := 0
		while h.state != Hero.State.BLOCK and n < 60:
			n += 1
			await get_tree().physics_frame
		await _ticks(6)
		var into := snappedf(h.visual.current_time(), 0.001)
		var meter := h.guard_meter
		h.god_mode = false
		var got := _hit(foes[0])
		h.god_mode = true
		raised.append([n, into, snappedf(meter - h.guard_meter, 0.01), got])
		Input.action_release("block")
		await _ticks(4)
	_assert(raised[0] == raised[1] and raised[0][0] < 60 and raised[0][2] > 0.0 and raised[0][3] == &"blocked", "Quickening leaves the block alone (%s)" % [raised])
	# its end, and what resets it
	h.try_quickening()
	h.quickening_left = tick * 1.5
	h.quickening_cd = 30.0
	await _ticks(4)
	_assert(not h.quickening_active() and h.quickening_cd > 29.0 and h.quickening_factor() == 1.0, "it runs out with half its cooldown left")
	for way: Array in [["a dungeon", func() -> void: Game.on_dungeon_entered(h)], ["a shrine", func() -> void: Game.on_shrine_respawn(h)],
			["a class change", func() -> void: h.switch_class(2)]]:
		h.reset_quickening()
		h.try_quickening()
		(way[1] as Callable).call()
		_assert(not h.quickening_active() and h.can_use_quickening(), "%s ends it and makes it ready" % way[0])
	Game.skill_unlock_overrides[&"quickening"] = false
	await _press(KEY_SHIFT)
	_assert(not h.quickening_active(), "locked: Shift does nothing")
	Game.skill_unlock_overrides.clear()
	# the HUD
	await _place_quick(2)
	hud._process(0.016)
	var tile: SkillBar.Slot = hud._skill_bar.slot(&"quickening")
	_assert(hud._quick_pill.visible and hud._quick_pill.line == "30s" and tile.active > 0.95 and tile.cd_left > 59.0 and tile.note == "", "the pill counts it down, its tile the cooldown")
	_assert(hud._shiori_frame.position.y > hud._quick_pill.get_global_rect().end.y, "Shiori's strap moves under it")
	for i in 30: await get_tree().process_frame
	_assert(_least_glow() > 0.5 and _most_glow(false) == 0.0, "the Guardian's pike glows, and nothing else of him (%.2f, %.2f)" % [_least_glow(), _most_glow(false)])
	h.visual.set_prop_model(h.visual.weapon_prop, "p5_stormfork")
	_assert(_least_glow() > 0.5, "so does a pike put on meanwhile (%.2f)" % _least_glow())
	h.visual.set_prop_model(h.visual.weapon_prop, "p1_driftwood")
	h.state = Hero.State.GUARD_BREAK
	_assert(not h.skill_usable(&"quickening"), "a broken guard greys its tile")
	h.state = Hero.State.MOVE
	await _place_quick(3)
	for drawn: bool in [true, false]:
		h.visual.set_weapon_drawn(drawn)
		h._update_quick_glow(0.3)
		_assert(_glows().size() >= 2 and _least_glow() > 0.5 and _most_glow(false) == 0.0,
				"both swords glow %s, and nothing else of him (%.2f, %.2f)" % ["in hand" if drawn else "on his back", _least_glow(), _most_glow(false)])
	h.reset_quickening()
	hud._process(0.016)
	h._update_quick_glow(1.0)
	tile = hud._skill_bar.slot(&"quickening")  # the Duelist's own
	_assert(not hud._quick_pill.visible and _most_glow() == 0.0 and h.visual.weapon_prop.find_children("*", "GeometryInstance3D", true, false).all(func(g: GeometryInstance3D) -> bool: return g.material_overlay == null) and tile.id == &"quickening", "and both go with it")


## The Quickening glow each visible mesh really has: of the weapon, or of all the rest of him (D183).
func _glows(weapon := true) -> Array:
	var v := h.visual
	return v.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool:
		var held := v.weapon_prop.is_ancestor_of(m) or (v.twin_prop != null and v.twin_prop.is_ancestor_of(m))
		return held == weapon and m.is_visible_in_tree() and m.mesh != null and m.get_surface_override_material(0) is ShaderMaterial).map(func(m: MeshInstance3D) -> float:
			var g: Variant = m.get_instance_shader_parameter("quickening_glow")
			if weapon and v.quickening_glow > 0.0 and m.material_overlay == null:
				return 0.0  # no blue shell round it
			return 0.0 if g == null else float(g))


func _least_glow(weapon := true) -> float:
	var all := _glows(weapon)
	return 0.0 if all.is_empty() else float(all.min())


func _most_glow(weapon := true) -> float:
	var all := _glows(weapon)
	return 1.0 if all.is_empty() else float(all.max())


func _place_quick(role: int) -> void:
	await _place(true, role == 2, [])
	h.reset_quickening()
	h.try_quickening()


func _window_row(win: SkillWindow, id: StringName) -> Dictionary:
	for r in win.page.rows:
		if r.id == id:
			return r
	return {}


func _slot_keys(bar: SkillBar) -> Array:
	return bar.slots.map(func(x: SkillBar.Slot) -> String: return "%s %s" % [x.id, x.key_text])


## The skills the bar lights up as the combo's next: never more than one.
func _hinted(bar: SkillBar) -> Array:
	return bar.slots.filter(func(x: SkillBar.Slot) -> bool: return x.hinted).map(func(x: SkillBar.Slot) -> StringName: return x.id)


## The skill bar's cooldowns and the combo hint, which is on the skill's own tile alone (D171, D208).
func _prompt_checks() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	var bar: SkillBar = hud._skill_bar
	var pieces := func() -> Array: return hud._play.find_children("*", "CanvasItem", true, false).filter(func(n: CanvasItem) -> bool: return n.is_visible_in_tree()).map(func(n: Node) -> String: return str(n))
	var taken: Array[StringName] = []
	var note := func(id: StringName) -> void: taken.append(id)
	h.chain_taken.connect(note)
	var was_on := Game.combo_hint
	Game.combo_hint = true
	var prev_crit := h.crit_rate
	h.crit_rate = 0.0

	# Thrust 3 -> fast Shieldquake
	await _place(true, true, [Vector3(0,0,-1.0)])
	hud._process(0.016)
	_assert(h.chain_skill() == &"" and _hinted(bar).is_empty(), "no hint while nothing chains")
	h._start_attack(2)
	await _sec(h.attack_times(2)[0] + 0.05)
	_assert(h.chain_skill() == &"shieldquake" and is_equal_approx(h.chain_window_max(), 0.8), "Thrust 3 offers Shieldquake for 0.8 s")
	hud._process(0.016)
	var quake := bar.slot(&"shieldquake")
	_assert(_hinted(bar) == [&"shieldquake"] and quake.ready_now and quake.key_text == "Q" and quake.window > 0.5, "its own tile lights up, with its key and the time left (%s, %.2f)" % [_hinted(bar), quake.window])
	await _sec(h.attack_times(2)[3] + 0.9)
	hud._process(0.016)
	_assert(h.chain_skill() == &"" and _hinted(bar).is_empty() and not quake.ready_now, "and goes out when the window runs out %s %s %.2f" % [h.chain_skill(), _hinted(bar), h._q_window])

	# the rush -> Q for the Guardian, -> R for the Duelist; his Q comes out fast there too, unprompted
	for shield in [true, false]:
		var q: StringName = &"shieldquake" if shield else &"blade_spiral"
		await _place(true, shield, [Vector3(0,0,-1.6)])
		await _tap("counter")
		for i in 240:
			if h.chain_skill() == q: break
			await _ticks(1)
		_assert(h.chain_skill() == q, "the rush chains into " + str(q))
		taken.clear()
		for i in 120:
			if h.state == Hero.State.MOVE: break
			await _ticks(1)
		h._arm_q_fast_entry()
		await _tap("crescent")
		_assert(taken == ([q] if shield else []) and h.q_entry_frame > 0.0 and h.chain_skill() == &"", "Q comes out fast; it takes the hint only where the hint named it " + str(taken))

	# the Duelist's third cut
	await _place(true, false, [Vector3(0,0,-0.7)])
	h._start_attack(2)
	await _sec(h.attack_times(2)[0] + 0.05)
	_assert(h.chain_skill() == &"blade_spiral", "Cut 3 offers Blade Spiral, never Crystal Flurry")

	# on cooldown: still shown, with the seconds, and nothing else beside it
	await _place(true, false, [])
	await get_tree().process_frame
	hud._process(0.016)
	var before: Array = pieces.call()
	h.r_cd = 2.0
	h._arm_q_fast_entry()
	await get_tree().process_frame
	hud._process(0.016)
	var spiral := bar.slot(&"blade_spiral")
	_assert(_hinted(bar) == [&"blade_spiral"] and spiral.cd_left > 1.8 and not spiral.ready_now, "marked while cooling, not lit, %.2f s left" % spiral.cd_left)
	_assert(pieces.call() == before, "an open combo puts nothing else on the screen %s -> %s" % [before, pieces.call()])
	h.r_cd = 0.0
	hud._process(0.016)
	_assert(_hinted(bar) == [&"blade_spiral"] and spiral.note == "" and spiral.ready_now, "lit once it is off cooldown: nothing else holds it back")
	taken.clear()
	await _tap("skill_r")
	await _sec(0.25)
	_assert(taken == [&"blade_spiral"] and h.r_cd > 3.5 and h.r_cd <= 4.0, "R takes it, at half the cooldown %s %.2f" % [taken, h.r_cd])
	# the Roar is no combo: not suggested, not marked on the bar, even with Shieldquake cooling
	for wait: float in [0.0, 2.0]:
		await _place(true, true, [])
		h.counter_cd = wait
		h._arm_q_fast_entry()
		hud._process(0.016)
		_assert(h.chain_skill() == &"shieldquake" and _hinted(bar) == [&"shieldquake"] and bar.slot(&"shieldquake").ready_now == (wait == 0.0) and not bar.slot(&"guardians_roar").ready_now,
				"the Roar is never offered (Shieldquake back in %.0f s)" % wait)
	taken.clear()
	await _tap("skill_r")
	_assert(h.state == Hero.State.ROAR and taken.is_empty() and h.r_cd <= 4.0, "R there still roars at its short cooldown, and takes no hint " + str(taken))

	# the sweep runs down from the whole cooldown
	await _place(true, true, [])
	await get_tree().process_frame
	h.rush_cd = 4.0
	hud._process(0.016)
	var rush := bar.slot(&"breakthrough")
	_assert(is_equal_approx(rush._frac, 1.0), "a fresh cooldown covers the tile")
	h.rush_cd = 1.0
	hud._process(0.016)
	_assert(absf(rush._frac - 0.25) < 0.01, "a quarter left, a quarter covered (%.2f)" % rush._frac)
	h.rush_cd = 0.0
	hud._process(0.016)
	_assert(rush.cd_left == 0.0 and rush._frac == 0.0, "and clears when ready")

	# a block -> Shield Bash, lighting up if it comes back inside the window
	await _place(true, true, [Vector3(0,0,-1.0)])
	h.bash_cd = 1.0
	await _block()
	await get_tree().process_frame
	hud._process(0.016)
	var bash := bar.slot(&"shield_bash")
	_assert(_hinted(bar) == [&"shield_bash"] and bash.cd_left > 0.5 and bash.window > 0.93 and not bash.ready_now, "a block offers Shield Bash, greyed while cooling (%.2f)" % bash.window)
	await _sec(1.1)
	await get_tree().process_frame
	hud._process(0.016)
	_assert(_hinted(bar) == [&"shield_bash"] and bash.cd_left == 0.0 and h.bash_ready() and bash.ready_now, "and lit once it is back")

	# Shield Bash -> fast Shieldquake
	taken.clear()
	Input.action_release("block")
	await _press(KEY_SPACE)
	_assert(h.state == Hero.State.BASH and taken == [&"shield_bash"], "Space takes it")
	for i in 120:
		if h.chain_skill() == &"shieldquake": break
		await _ticks(1)
	_assert(h.state == Hero.State.BASH and h.chain_skill() == &"shieldquake", "the pike offers Shieldquake")
	while h.state == Hero.State.BASH and h.state_time * 60.0 * h._cast_rate < Hero.BASH_CHAIN_FRAME - 6.0: await _ticks(1)
	await _tap("crescent")
	for i in 30:
		if h.state != Hero.State.BASH: break
		await _ticks(1)
	_assert(h.state == Hero.State.COUNTER and h.q_entry_frame > 0.0, "and it comes out fast %s %.1f %s" % [Hero.State.keys()[h.state], h.q_entry_frame, h._buffer])

	# Leaping Slash leads nowhere
	await _place(true, false, [Vector3(0,0,-1.0)])
	await _tap("leaping_slash")
	await _sec(0.9)
	_assert(h.chain_skill() == &"", "no prompt after Leaping Slash")

	# cut off by a class switch; never for the Wanderer; off by the setting
	await _place(true, true, [])
	h._arm_q_fast_entry()
	await get_tree().process_frame
	h.switch_class(Hero.Role.FISTS)
	h._arm_q_fast_entry()
	await _sec(0.1)
	await get_tree().process_frame
	hud._process(0.1)
	_assert(h.chain_skill() == &"" and _hinted(bar).is_empty(), "nothing for the Wanderer")
	await _place(true, true, [])
	h._arm_q_fast_entry()
	hud._process(0.016)
	var state := h.state
	h.state = Hero.State.HURT
	hud._process(0.016)
	_assert(_hinted(bar).is_empty(), "no hint while he is hurt")
	h.state = state
	hud._process(0.016)
	_assert(_hinted(bar) == [&"shieldquake"], "and back if the window is still open")
	var panel := get_tree().get_first_node_in_group("arena_stats_panel")
	var button: Button = panel.find_child("ComboPrompts", true, false)
	button.pressed.emit()
	hud._process(0.016)
	_assert(not Game.combo_hint and button.text.contains("Off") and _hinted(bar).is_empty() and h.chain_skill() == &"shieldquake", "the F3 button turns the hint off, not the combo")
	button.pressed.emit()
	hud._process(0.016)
	_assert(Game.combo_hint and not button.text.contains("Off") and _hinted(bar) == [&"shieldquake"], "and on again")

	h.chain_taken.disconnect(note)
	h.crit_rate = prev_crit
	Game.combo_hint = was_on
	Input.action_release("block")


## The combo button (D171), by its real key: it casts what the hint shows and nothing else.
func _combo_key_checks() -> void:
	var taken: Array[StringName] = []
	var note := func(id: StringName) -> void: taken.append(id)
	h.chain_taken.connect(note)
	# [class, what opens the combo, the skill, its state]
	for row: Array in [[2, "last hit", &"shieldquake", Hero.State.COUNTER], [2, "e", &"shieldquake", Hero.State.COUNTER], [2, "block", &"shield_bash", Hero.State.BASH],
			[3, "last hit", &"blade_spiral", Hero.State.CRESCENT], [3, "e", &"blade_spiral", Hero.State.CRESCENT]]:
		await _place(true, row[0] == 2, [Vector3(0,0,-1.0)])
		match row[1]:
			"last hit":
				h._start_attack(2)
				while h.state == Hero.State.ATTACK: await _ticks(1)
			"e":
				await _tap("counter")
				while h.state == Hero.State.RUSH: await _ticks(1)
			"block":
				await _block()
				Input.action_release("block")
				await _ticks(3)
		taken.clear()
		_assert(h.chain_skill() == row[2], "class %d, %s: suggests %s (%s)" % [row[0], row[1], row[2], h.chain_skill()])
		await _press(KEY_SPACE)
		_assert(h.state == row[3] and taken == [row[2]], "and Space casts it (state %s, %s)" % [Hero.State.keys()[h.state], taken])
		if row[2] == &"shieldquake": _assert(h.q_entry_frame > 0.0, "fast, as with Q")
		if row[2] == &"blade_spiral": _assert(h.r_cd <= 4.0 and h.crescent_cd == 0.0, "at half its cooldown, as with R")
		await _sec(1.3)
	# nothing suggested: nothing happens, for any class, and a hit already pressed is kept
	for role: int in [1, 2, 3]:
		await _place(role > 1, role == 2, [])
		await _press(KEY_SPACE)
		await _sec(0.3)
		_assert(h.state == Hero.State.MOVE and h.rolls == h.max_rolls() and h.leap_cd == 0.0 and h.bash_cd == 0.0, "class %d: Space alone does nothing" % role)
	await _place(true, false, [])
	h._combo_rest = 0.2
	h._buffer = &"attack"
	h._buffer_age = 0.0
	await _press(KEY_SPACE)
	_assert(h._buffer == &"attack" or h.state == Hero.State.ATTACK, "it doesn't lose a hit pressed before it")
	# a moment early: it waits for the suggestion, but not for long
	for early: float in [0.12, 0.60]:
		await _place(true, true, [])
		await _press(KEY_SPACE)
		await _sec(early - 6.0 / Engine.physics_ticks_per_second)
		h._arm_q_fast_entry()
		await _ticks(4)
		_assert((h.state == Hero.State.COUNTER) == (early < 0.2), "pressed %.2f s early: %s" % [early, "still casts" if early < 0.2 else "forgotten"])
	# in the middle of the swing that opens it
	await _place(true, false, [Vector3(0,0,-0.7)])
	h._start_attack(2)
	await _sec(h.attack_times(2)[0] + 0.03)
	await _press(KEY_SPACE)
	await _sec(0.4)
	_assert(h.state == Hero.State.CRESCENT, "pressed as the last cut lands: Blade Spiral follows it")
	# rebound: the new key casts, the old one doesn't
	var was := InputMap.action_get_events(&"combo")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	InputMap.action_erase_events(&"combo")
	InputMap.action_add_event(&"combo", key)
	await _place(true, true, [])
	h._q_window = 0.8
	await _press(KEY_SPACE)
	_assert(h.state == Hero.State.MOVE, "rebound: Space does nothing")
	h._q_window = 0.8
	await _press(KEY_J)
	_assert(h.state == Hero.State.COUNTER, "and it casts")
	InputMap.action_erase_events(&"combo")
	for ev in was: InputMap.action_add_event(&"combo", ev)
	h.chain_taken.disconnect(note)


## D173: how long each evade keeps him safe and how far it goes, and how long a hit staggers him.
func _defence_checks() -> void:
	var tick := 1.0 / Engine.physics_ticks_per_second
	for row: Array in [[1, 0.40, 1.5, 0.12], [2, 0.68, 1.7, 0.06], [3, 0.60, 1.9, 0.14]]:
		await _place(row[0] > 1, row[0] == 2, [])
		var from := h.global_position
		h._buffer = &"dash"
		h._buffer_age = 0.0
		while h.state != Hero.State.DASH: await _ticks(1)
		var safe := 0.0
		var hit_late: StringName = &""
		while h.state == Hero.State.DASH and h.is_invulnerable() and safe < 2.0:
			if hit_late == &"" and h.state_time > float(row[1]) - 0.04: hit_late = _hit(foes[0])
			safe = h.state_time
			await _ticks(1)
		var went := h.global_position.distance_to(from)
		_assert(absf(safe - float(row[1])) < tick * 2.5 and hit_late == &"evaded", "class %d: the evade is safe for %.2f s, to its end (%.3f, %s)" % [row[0], row[1], safe, hit_late])
		_assert(absf(went - float(row[2])) < float(row[3]), "class %d: and covers %.1f m (%.2f)" % [row[0], row[2], went])
		_assert(not h.is_invulnerable() and _hit(foes[0]) != &"evaded", "class %d: and no longer" % row[0])
		await _sec(0.6)
	for row: Array in [[2, 0.32, 0.192], [2, 0.45, 0.27], [3, 0.32, 0.32], [3, 0.45, 0.45], [1, 0.32, 0.32]]:
		await _place(row[0] > 1, row[0] == 2, [])
		var info := HitInfo.new()
		info.attacker = foes[0]
		info.source_pos = Vector3(0, 0, -1)
		info.kind = &"monster"
		info.raw_damage = 12.0
		info.stagger = row[1]
		info.knock_dir = Vector3.BACK
		_assert(h.receive_hit(info) == &"hit" and h.state == Hero.State.HURT, "class %d: a hit still staggers him" % row[0])
		var out := 0.0
		while h.state == Hero.State.HURT and out < 2.0:
			out = h.state_time
			await _ticks(1)
		_assert(absf(out - float(row[2])) < tick * 2.5, "class %d: a %.2f s stagger holds him %.3f s (%.3f)" % [row[0], row[1], row[2], out])
		await _sec(0.5)


func _block(n := 1) -> void:
	Input.action_press("block")
	await _ticks(20)
	for i in n:
		_hit(foes[0])
		await _ticks(2)

func _lancer_checks() -> void:
	await _place(true, true, [Vector3(0,0,-1.1)])
	await _tap("skill_r")
	_assert(h.state == Hero.State.ROAR and h.r_cd > 7.5 and h.r_cd <= 8.0 and h.visual.current_clip() == &"knight_roar", "Guardian Roar: R starts knight_roar with 8 s cooldown")
	await _sec(0.5)
	_assert(samples.is_empty(), "Guardian Roar: nothing before the shout at 0.59 s " + str(samples))
	await _sec(0.8)
	_assert(samples.is_empty() and foes[0].taunt_target == h and h.state == Hero.State.MOVE, "Guardian Roar: taunts, hurts nobody and finishes " + str(samples))
	samples.clear()
	h.r_cd = 0.0
	await _tap("crescent")
	_assert(h.state == Hero.State.COUNTER and h.counter_cd > 4.9 and h.visual.current_clip() == &"knight_aegis", "Guardian Shieldquake: starts from combat stance, no block needed")
	_assert(is_equal_approx(h.q_entry_frame, 0.0) and is_equal_approx(h._q_rate, 0.7), "Guardian Shieldquake: standalone starts at F0 at 0.7x (got F%.1f, %.2fx)" % [h.q_entry_frame, h._q_rate])
	await _sec(0.69)
	_assert(samples.is_empty(), "Guardian Shieldquake: standalone F0 has not landed by 0.70 s " + str(samples))
	await _sec(0.65)
	_assert(samples == {0:1} and h.state == Hero.State.MOVE, "Guardian Shieldquake: standalone lands once and finishes " + str(samples))
	# Breakthrough E arms fast entry for Shieldquake (F5)
	await _tap("counter")
	_assert(h.state == Hero.State.RUSH and h.rush_cd > 4.9, "Guardian Breakthrough: needs no block, 5 s cooldown")
	await _sec(1.15)
	_assert(h.combo_q_ready(), "Guardian Breakthrough: finishing E arms Q fast entry")
	h.counter_cd = 0.0
	samples.clear()
	await _tap("crescent")
	_assert(h.state == Hero.State.COUNTER and is_equal_approx(h.q_entry_frame, 5.0) and is_equal_approx(h._q_rate, 1.0), "Guardian Shieldquake: fast entry after E starts at F5 at 1.0x (got F%.1f, %.2fx)" % [h.q_entry_frame, h._q_rate])
	await _sec(1.0)
	# Last combo hit (Thrust 3) arms fast entry at F5; earlier thrusts alone do not
	await _place(true, true, [Vector3(0,0,-0.9)])
	for i in 2:
		h._start_attack(i)
		await _sec(0.75)
	_assert(not h.combo_q_ready(), "Guardian Thrust 1-2: does not arm Q fast entry before Thrust 3")
	h._start_attack(2)
	await _sec(0.70)
	_assert(h.combo_q_ready(), "Guardian Thrust 3: last combo hit arms Q fast entry")
	await _tap("crescent")
	_assert(is_equal_approx(h.q_entry_frame, 5.0) and is_equal_approx(h._q_rate, 1.0) and not h.combo_q_ready(), "Guardian Shieldquake: fast entry after Thrust 3 starts at F5, used up")
	samples.clear()
	var foe_hp := foes[0].hp
	var crits := h.crit_rate
	h.crit_rate = 0.0
	await _sec(0.47)
	h.crit_rate = crits
	_assert(samples == {0:1}, "Guardian Shieldquake: fast entry F5 lands by 0.47 s (earlier than standalone F0) " + str(samples))
	_assert(roundi(foe_hp - foes[0].hp) == 60, "Guardian Shieldquake lands 60 on one foe (%.2f)" % (foe_hp - foes[0].hp))
	# from idle, the held guard and a run
	await _place(true, true, [])
	h.combat_time = 0.0
	await _ticks(30)
	await _tap("crescent")
	_assert(h.state == Hero.State.COUNTER and h.visual.weapon_drawn, "Aegis from idle draws the pike")
	await _place(true, true, [])
	Input.action_press("block")
	await _ticks(20)
	await _tap("crescent")
	_assert(h.state == Hero.State.COUNTER, "Aegis from held guard")
	Input.action_release("block")
	await _place(true, true, [])
	Input.action_press("move_right")
	await _ticks(30)
	await _tap("crescent")
	_assert(h.state == Hero.State.COUNTER and h._cast_direction.dot(_right()) > 0.99, "Aegis from a run goes the WASD way " + str(h._cast_direction))
	Input.action_release("move_right")
	# guard and the guard break
	await _place(true, true, [Vector3(0,0,-1.1)])
	h.god_mode = false
	Input.action_press("block")
	await _ticks(20)
	for amount in [20.0, 20.0, 10.0]:
		var info := HitInfo.new()
		info.attacker = foes[0]
		info.source_pos = foes[0].global_position
		info.kind = &"monster"
		info.raw_damage = amount + h.effective_defense()
		info.knock_dir = Vector3.BACK
		h.receive_hit(info)
		await _ticks(2)
	_assert(absf(h.guard_meter - 50.0) < 0.5, "20 + 20 + 10 leaves 50 guard: " + str(h.guard_meter))
	h.guard_meter = 1.0
	_hit(foes[0])
	_assert(h.guard_broken and h.state == Hero.State.GUARD_BREAK, "guard break")
	Input.action_release("block")
	h.god_mode = true
	h.hp = h.max_hp
	await _place(true, true, [Vector3(0,0,-1.1)])
	h.god_mode = false
	await _tap("crescent")
	await _sec(0.3)
	var before := h.hp
	_assert(_hit(foes[0]) == &"hit" and h.hp < before and h.state == Hero.State.COUNTER, "Aegis takes damage but is not interrupted")
	h.hp = 1.0
	h._iframes = 0.0
	_hit(foes[0])
	_assert(h.state == Hero.State.DEAD, "a lethal hit still kills during Aegis")
	h.god_mode = true
	h.hp = h.max_hp
	h.visual.cancel_blend()
	h._enter_move()

## Runs until foe `i` has been hit `n` times: the state time of each hit (s).
func _hit_times(i: int, n: int, limit := 200) -> Array:
	var at := []
	for k in limit:
		await _ticks(1)
		while at.size() < int(samples.get(i, 0)): at.append(h.state_time)
		if at.size() >= n: break
	TimeManager.clear_all()
	return at

## D136 and D140, the Duelist's wheel click: Leaping Slash.
func _leap_checks() -> void:
	var prev_crit := h.crit_rate
	h.crit_rate = 0.0  # the F3 reset put it back; a crit would change the damage
	var roll := 0.0
	await _place(true, false, [])
	await _tap("dash")
	while h.is_invulnerable() and roll < 2.0:
		roll = h.state_time
		await _ticks(1)
	# straight up and down: the slash in the air for those the blades reach, the landing for all around
	await _place(true, false, [Vector3(0,0,-0.95), Vector3(0.9,0,0.4), Vector3(-1.6,0,0.8), Vector3(0,0,-2.4)])
	await _click(MOUSE_BUTTON_MIDDLE)
	_assert(h.state == Hero.State.LEAP and h.visual.current_clip() == &"twin_leap" and h.leap_cd > 9.8 and h.rolls == 2, "the wheel's click leaps: 10 s cooldown, no dash charge spent")
	var at := await _hit_times(0, 1)
	_assert(at.size() == 1 and at[0] >= 0.532 and at[0] < 0.558 and h.airborne(), "the slash hits in the air, 0.53 s " + str(at))
	_assert(samples == {0:1, 1:1} and is_equal_approx(foes[0].hp, 489.0), "in front and behind, within the blades: 12 damage (1 DEF) %s %.2f HP" % [samples, foes[0].hp])
	_assert(_hit(foes[0]) == &"evaded", "untouchable in the air")
	at = await _hit_times(2, 1)
	_assert(at.size() == 1 and at[0] >= 0.732 and at[0] < 0.758 and not h.airborne(), "the landing hits at 0.73 s " + str(at))
	_assert(samples == {0:2, 1:2, 2:1} and is_equal_approx(foes[0].hp, 472.0) and is_equal_approx(foes[2].hp, 483.0), "18 more (1 DEF) for everyone within 1.7 m, nobody else %s %.2f %.2f HP" % [samples, foes[0].hp, foes[2].hp])
	_assert(CombatMath.flat(h.position).length() < 0.02, "lands where it began " + str(h.position))
	_assert(_hit(foes[0]) == &"evaded", "still untouchable on the landing")
	await _sec(0.83 - h.state_time)
	_assert(_hit(foes[0]) == &"evaded" and h.state_time > roll + 0.2, "i-frames outlast the roll's %.2f s" % roll)
	await _sec(0.865 - h.state_time)
	_assert(h.state == Hero.State.LEAP and not h.is_invulnerable() and _hit(foes[0]) != &"evaded", "the end of the landing can be hit")
	await _sec(0.4)
	_assert(samples == {0:2, 1:2, 2:1} and h.state == Hero.State.MOVE, "over by 1.2 s, no more hits " + str(samples))
	await _tap("leaping_slash")
	_assert(h.state == Hero.State.MOVE, "refused on cooldown")
	# the i-frames follow the jump itself: at any speed, and with the slider at nothing
	for rate in [0.4, 1.5]:
		await _place(true, false, [])
		h.flow.leap_rate = rate
		h.flow.leap_iframes = 0.0
		await _tap("leaping_slash")
		var safe := h.airborne()
		var ticks := 0
		while h.airborne():
			safe = safe and h.is_invulnerable()
			ticks += 1
			await _ticks(1)
		_assert(safe and ticks > 20 and not h.is_invulnerable(), "leap at %.1fx: untouchable for all %d ticks of the jump" % [rate, ticks])
		h.flow = Hero.FLOW_DEFAULTS.duplicate()
	# it clears the ground by more than the first version did
	await _place(true, false, [])
	var hips := h.visual.skeleton.find_bone("Hips")
	var ground := (h.visual.skeleton.global_transform * h.visual.skeleton.get_bone_global_pose(hips)).origin.y
	var peak := 0.0
	await _tap("leaping_slash")
	while h.airborne():
		peak = maxf(peak, (h.visual.skeleton.global_transform * h.visual.skeleton.get_bone_global_pose(hips)).origin.y - ground)
		await _ticks(1)
	print("[06] Leaping Slash: the hips rise %.2f m" % peak)
	# holding a direction doesn't carry it off
	await _place(true, false, [])
	h.leap_cd = 0.0
	await _tap("leaping_slash")
	Input.action_press("move_up")
	await _sec(0.5)
	var drift := CombatMath.flat(h.position).length()
	Input.action_release("move_up")
	_assert(drift < 0.02, "a held direction doesn't move the leap (%.2f m)" % drift)
	# the air can't be cut short; the roll then comes out of the landing, after the hit
	await _place(true, false, [Vector3(0,0,-1.5)])
	await _tap("leaping_slash")
	await _sec(0.3)
	await _tap("dash")
	await _sec(0.33)
	_assert(h.state == Hero.State.LEAP and h.rolls == 2, "no dash out of the air")
	at = await _hit_times(0, 1, 40)
	await _ticks(4)
	_assert(at.size() == 1 and h.state == Hero.State.DASH, "the buffered dash comes out after the landing hit")
	await _place(true, false, [Vector3(0,0,-1.5)])
	await _tap("leaping_slash")
	await _sec(0.4)
	await _tap("attack")
	await _sec(0.62)
	_assert(h.state == Hero.State.ATTACK, "a cut pressed in the air follows the landing")
	# an evade: out of a cut's wind-up, and out of the other skills
	await _place(true, false, [])
	h._start_attack(0)
	await _ticks(4)
	await _tap("leaping_slash")
	_assert(h.state == Hero.State.LEAP, "the leap cancels a cut's wind-up")
	# a wall covers whoever is behind it
	await _place(true, false, [Vector3(0,0,-1.3)])
	var wall := _wall(Vector3(0,0.6,-0.7), Vector3(6,1.2,0.2))
	await _ticks(3)
	await _tap("leaping_slash")
	await _sec(0.9)
	_assert(samples.is_empty(), "a wall stops both hits " + str(samples))
	wall.queue_free()
	await _ticks(3)
	for role in 2:
		await _place(role == 1, role == 1, [])
		await _tap("leaping_slash")
		_assert(h.state == Hero.State.MOVE, "no leap for the other classes")
	h.crit_rate = prev_crit

## D136 and D140, Guardian X: Shield Bash, only as the first attack within 3 s of a block.
func _bash_checks() -> void:
	var prev_crit := h.crit_rate
	h.crit_rate = 0.0
	await _place(true, true, [Vector3(0,0,-1.0)])
	await _tap("shield_bash")
	_assert(h.state == Hero.State.MOVE and not h.bash_ready(), "no Shield Bash without a block")
	Input.action_press("block")
	await _ticks(20)
	await _tap("shield_bash")
	_assert(h.state == Hero.State.BLOCK and samples.is_empty(), "nor from a guard that has stopped nothing")
	_assert(_hit(foes[0]) == &"blocked" and h.bash_ready(), "a blocked hit opens the window")
	await _ticks(4)
	await _tap("shield_bash")
	_assert(h.state == Hero.State.BASH and h.visual.current_clip() == &"knight_bash" and h.bash_cd > 5.9 and h.bash_cd <= 6.0 and not h.bash_ready(), "X answers the block, 6 s cooldown")
	var at := await _hit_times(0, 1)
	_assert(at.size() == 1 and at[0] >= 0.193 and at[0] < 0.217 and is_equal_approx(foes[0].hp, 489.0), "the shield first: 0.19 s, 12 damage (1 DEF) %s %.2f HP" % [at, foes[0].hp])
	_hit(foes[0])
	_assert(h.state == Hero.State.BASH, "a hit doesn't stagger it out")
	at = await _hit_times(0, 2)
	_assert(at.size() == 2 and at[1] >= 0.527 and at[1] < 0.551 and is_equal_approx(foes[0].hp, 462.0), "then the pike: 0.53 s, 28 damage (1 DEF) %s %.2f HP" % [at, foes[0].hp])
	await _sec(0.22)
	_assert(h.state == Hero.State.BLOCK and samples == {0:2}, "still holding guard: back behind the shield, two hits only")
	_hit(foes[0])
	await _tap("shield_bash")
	_assert(h.state == Hero.State.BLOCK, "refused on cooldown")
	# the window closes by itself, and with the guard
	await _place(true, true, [Vector3(0,0,-1.0)])
	await _block()
	await _sec(2.9 - 2.0 / 120.0)
	_assert(h.bash_ready(), "still open at 2.9 s")
	await _sec(0.12)
	await _tap("shield_bash")
	_assert(not h.bash_ready() and h.state == Hero.State.BLOCK, "closed after 3 s")
	_hit(foes[0])
	h._break_guard(Vector3.FORWARD)
	_assert(not h.bash_ready(), "a broken guard closes it")
	h.guard_broken = false
	h.guard_meter = float(h.flow.get("guard_max", 100.0))
	await _place(true, true, [Vector3(0,0,-1.0)])
	await _block()
	await _press(KEY_3)
	_assert(not h.bash_ready() and h._bash_window <= 0.0, "switching class closes it")
	# any other attack uses the chance up; letting go of the guard, a Step Back or being hit doesn't
	for key in ["attack", "crescent", "counter", "skill_r"]:
		await _place(true, true, [Vector3(0,0,-1.0)])
		await _block()
		Input.action_release("block")
		await _ticks(3)
		_assert(h.bash_ready(), "still open with the guard down, before " + key)
		await _tap(key)
		_assert(h.state != Hero.State.MOVE and not h.bash_ready() and h._bash_window == 0.0, "another attack first closes it: " + key)
		while h.state != Hero.State.MOVE: await _ticks(1)
		await _tap("shield_bash")
		_assert(h.state == Hero.State.MOVE, "and X does nothing after " + key)
	await _place(true, true, [Vector3(0,0,-1.0)])
	await _block()
	Input.action_release("block")
	await _tap("dash")
	_assert(h.state == Hero.State.DASH and h.bash_ready(), "a Step Back keeps it open")
	await _sec(0.75)
	h._iframes = 0.0
	_assert(_hit(foes[0]) == &"hit" and h.state == Hero.State.HURT and h.bash_ready(), "and so does being hit")
	await _sec(0.6)
	await _tap("shield_bash")
	_assert(h.state == Hero.State.BASH, "X still answers after both")
	# it goes at whoever was blocked, not past them
	await _place(true, true, [Vector3(0.75,0,-0.9)])
	await _block()
	await _tap("shield_bash")
	_assert(h._cast_direction.angle_to(Vector3(0.75,0,-0.9).normalized()) < 0.05, "turns to the enemy it blocked")
	await _sec(0.65)
	_assert(samples == {0:2}, "and lands both hits " + str(samples))
	# the steps stop at a body
	await _place(true, true, [Vector3(0,0,-1.3)])
	await _block()
	await _tap("shield_bash")
	await _sec(0.65)
	TimeManager.clear_all()
	var gap := CombatMath.flat(h.global_position - foes[0].global_position).length() - Hero.RADIUS - foes[0].hit_radius()
	_assert(gap > -0.01 and samples == {0:2}, "steps in without going through (gap %.2f) %s" % [gap, samples])
	Input.action_release("block")
	h.crit_rate = prev_crit

func _sword_checks() -> void:
	await _place(true, false, [Vector3(0,0,-0.9)])
	h.god_mode = false
	var before := h.hp
	Input.action_press("block")
	await _ticks(10)
	_assert(_hit(foes[0]) == &"hit" and h.hp < before and h.state != Hero.State.BLOCK and h.guard_meter == 0, "the Duelist has no guard")
	Input.action_release("block")
	h.god_mode = true
	h.hp = h.max_hp
	await _place(true, false, [Vector3(-0.52,0,-1.08), Vector3(0.52,0,-1.08), Vector3(0,0,1.05)])
	await _tap("crescent")
	_assert(is_equal_approx(h.q_entry_frame, 0.0) and is_equal_approx(h._q_rate, 0.6), "Duelist Crystal Flurry: standalone Q starts at F0 at 0.6x (got F%.1f, %.2fx)" % [h.q_entry_frame, h._q_rate])
	await _sec(2.25)
	_assert(samples == {0:11, 1:11} and h.crescent_cd > 5.4, "Duelist Crystal Flurry: 11 hits on frontal dummies, 0 behind " + str(samples))
	_assert(h.r_cd == 0, "Q leaves R ready")
	# Wider frontal cone on the F56 crystal fan: a dummy outside rapid reach (1.42+0.30) still takes the fan (1.85+0.30)
	await _place(true, false, [Vector3(0,0,-1.95)])
	await _tap("crescent")
	await _sec(2.25)
	_assert(samples == {0:1}, "Duelist Crystal Flurry: F56 crystal fan reaches farther frontal target (expected {0:1}, got %s)" % str(samples))
	await _place(true, false, [Vector3(-0.52,0,-1.08), Vector3(0.52,0,-1.08), Vector3(0,0,1.05)])
	await _tap("skill_r")
	_assert(h.state == Hero.State.CRESCENT and String(h.visual.clip(&"spin").clip) == "twin_spin", "R starts the twin Spin Sweep")
	samples.clear()
	await _sec(1.35)
	_assert(samples == {0:4, 1:4, 2:4}, "Spin Sweep hits all round, four times each (two turns, two blades) " + str(samples))
	_assert(h.r_cd > 6.0 and h.r_cd < 8.0 and h.state == Hero.State.MOVE, "spin cooldown, back to ready")
	# the four hits share the old two's damage (2 x 24.2 raw), the last one pushes
	var prev_crit := h.crit_rate
	h.crit_rate = 0.0
	await _place(true, false, [Vector3(0,0,-1.0)])
	var spin_hits := []
	var log_hit := func(hit: HitInfo) -> void: spin_hits.append([snappedf(hit.raw_damage, 0.01), hit.knockback])
	foes[0].damaged.connect(log_hit)
	await _tap("skill_r")
	await _sec(1.35)
	foes[0].damaged.disconnect(log_hit)
	h.crit_rate = prev_crit
	_assert(spin_hits == [[12.1, 0.0], [12.1, 0.0], [12.1, 0.0], [12.1, 2.7]], "Blade Spiral: 4 x 12.1 = 48.4 raw, push on the last " + str(spin_hits))
	await _place(true, false, [])
	await _tap("skill_r")
	await _sec(1.35)
	_assert(h.crescent_cd == 0, "R leaves Q ready")
	await _tap("crescent")
	_assert(h.state == Hero.State.CROSS, "Crystal Flurry while Blade Spiral cools")

## The three cuts chained at their earliest times: no forearm may flip through the cross-fades
## (the first pass of Astra's pack 30 turned the left one 170 degrees from cut 2 into cut 3).
func _combo_blend_checks() -> void:
	await _place(true, false, [])
	var bones := [h.visual.skeleton.find_bone("LeftForeArm"), h.visual.skeleton.find_bone("RightForeArm")]
	var worst := [0.0, 0.0, 0.0] # deg per tick in each cut, either forearm
	var last: Array[Quaternion] = []
	for i in 3:
		h._start_attack(i)
		while h.state == Hero.State.ATTACK and h.state_time < h.attack_times(i)[1]:
			await _ticks(1)
			var now: Array[Quaternion] = []
			for b in bones: now.append(h.visual.skeleton.get_bone_pose_rotation(b))
			for k in last.size():
				worst[i] = maxf(worst[i], rad_to_deg(last[k].angle_to(now[k])))
			last = now
	print("[06] Duelist combo: largest forearm turn per tick in cuts 1-3 (deg): ", worst)
	_assert(bones[0] >= 0 and bones[1] >= 0 and worst.max() > 0.0 and worst.max() < 30.0, "Duelist combo blends: no forearm flip between cuts " + str(worst))

func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = size
	c.shape = volume
	b.add_child(c)
	b.position = at
	add_child(b)
	return b

func _rush_checks() -> void:
	# Swordsman: one wide cut for everyone in the front arc
	await _place(true,false,[Vector3(0,0,-1.6), Vector3(0.7,0,-1.6),Vector3(-0.7,0,-1.6),Vector3(0,0,1.0)])
	await _tap("counter")
	_assert(h.rush_cd>2.97 and h.rolls==2 and not h.is_invulnerable(),"rush costs no roll")
	await _sec(0.9)
	_assert(samples=={0:2,1:2,2:2},"two beats hit the whole front, each twice "+str(samples))
	# the beats land on F5 (left blade) and F13 (right blade) after the stop, once each, even on a long frame
	await _place(true,false,[Vector3(0,0,-1.6)])
	await _tap("counter")
	var beat_at := []
	for i in 160:
		await _ticks(1)
		if samples.get(0,0) > beat_at.size():
			beat_at.append(h._impact_age * 60.0)
		if beat_at.size() == 2: break
	_assert(beat_at.size() == 2 and beat_at[0] >= 5.0 and beat_at[0] < 6.5 and beat_at[1] >= 13.0 and beat_at[1] < 14.5, "Passing Cut hits on F5 and F13 " + str(beat_at))
	await _sec(0.4)
	_assert(samples == {0:2}, "Passing Cut: two hits and no more " + str(samples))
	await _place(true,false,[])
	await _tap("counter")
	await _sec(0.85)
	_assert(absf(h.position.z+3.6)<0.02 and h.state==Hero.State.MOVE,"Swordsman Rush covers 3.6 m "+str(h.position))
	await _place(true,true,[])
	await _tap("counter")
	await _sec(0.75)
	_assert(h.state==Hero.State.RUSH and h._skill_stage>0 and absf(h.position.z+3.6)<0.02,"Lancer miss thrusts at the end point "+str(h.position)+" "+str(h._skill_stage))
	await _sec(0.48)
	_assert(absf(h.position.z+3.6)<0.02 and h.state==Hero.State.MOVE and h._skill_stage==3,"Lancer miss: 3.6 m, all three thrusts, over by 1.25 s "+str(h.position))
	# nothing stops the charge, but the nearer of two in the cone at its end takes the thrusts
	var full: float = h.flow.rush_range
	h.flow.rush_range = 2.0 # a short charge: the arena has cover beyond the full one
	await _place(true,true,[Vector3(0,0,-3.15),Vector3(0.4,0,-3.0)])
	await _tap("counter")
	await _sec(1.2)
	_assert(samples=={1:3},"thrusts at the end point hit the nearest in the cone "+str(samples)+" "+str(h.position))
	h.flow.rush_range = full
	# Lancer: stops at the first enemy and spends all three thrusts on it
	await _place(true,true,[Vector3(0,0,-2.0), Vector3(0.45,0,-2.55)])
	await _tap("counter")
	await _sec(1.2)
	_assert(samples=={0:3},"three thrusts on the enemy it reaches "+str(samples)+" "+str(h.position))
	_assert(h.position.z>-1.4 and h.position.z<-1.25,"the charge stops at the body "+str(h.position))
	for heavy in [false,true]:
		await _place(true,heavy,[Vector3(0,0,-2.8)])
		h.god_mode=false
		var before := h.hp
		await _tap("counter")
		await _ticks(8)
		_assert(_hit(foes[0])==&"hit" and h.hp<before and h.state==Hero.State.RUSH and h._knock==Vector3.ZERO,"Rush resists interruption but takes damage, heavy %s" % heavy)
		h.god_mode=true
		h.hp=h.max_hp
		await _sec(1.2)
		_assert(samples.get(0,0)==(3 if heavy else 2),"the Rush still lands "+str(samples))
	await _place(true,true,[Vector3(0,0,-1.0)])
	await _tap("counter")
	for i in 44:
		if h._impact_age>=0: break
		await _ticks(1)
	_assert(h._impact_age>=0 and samples.is_empty(),"stop before the first thrust")
	foes[0].position.z=-4.5
	await _sec(0.9)
	_assert(samples.is_empty(),"departed foe is not hit")
	await _place(true,true,[Vector3(0,0,-1.5)])
	await _tap("counter")
	for i in 48:
		if h._impact_age>=0: break
		await _ticks(1)
	var late_wall:=_wall(h.position+Vector3(0,0.8,-0.36),Vector3(1.2,1.6,0.025))
	await _sec(0.9)
	_assert(samples.is_empty(),"cover checked again at each thrust")
	late_wall.queue_free()
	await _ticks(3)
	await _place(true,false,[])
	h.flow.twin_rush_cd = 4.5
	await _tap("counter")
	_assert(h.rush_cd>4.47 and h.rush_cd<=4.5,"Rush accepts F3 tuning")
	h.flow = Hero.FLOW_DEFAULTS.duplicate()

## The Duelist's pace as played: attack clicked all the time on one foe in reach, and Crystal Flurry on
## its own and right after the last cut. Game time (hit-stop left out), damage after the foe's 1 DEF.
## Hit-stop is cleared every tick: it lasts real time, so on a fast headless machine it would eat the
## loops' tick limits.
func _pace_checks() -> void:
	var tps := float(Engine.physics_ticks_per_second)
	var prev_crit := h.crit_rate
	h.crit_rate = 0.0
	await _place(true, false, [Vector3(0,0,-0.8)])
	var n := h.combo_entries().size()
	var clock := 0.0
	var starts := [] # when each cut began
	var hits := []
	var lost := []
	var hp := foes[0].hp
	var was := -1
	var was_t := 99.0
	for k in roundi(6.0 * tps):
		if k % 8 == 0: Input.action_press("attack")
		if k % 8 == 4: Input.action_release("attack")
		await get_tree().physics_frame
		TimeManager.clear(&"hitstop")
		clock += Engine.time_scale / tps
		if h.state == Hero.State.ATTACK and (h.combo_index != was or h.state_time < was_t):
			starts.append(clock)
			was = h.combo_index
		was_t = h.state_time if h.state == Hero.State.ATTACK else 99.0
		if foes[0].hp < hp:
			hits.append(clock)
			lost.append(hp - foes[0].hp)
			hp = foes[0].hp
		if starts.size() == n + 1: break
	Input.action_release("attack")
	if starts.size() <= n or hits.size() < n:
		_assert(false, "Duelist combo: saw %d cut starts and %d hits, wanted %d and %d" % [starts.size(), hits.size(), n + 1, n])
		h.crit_rate = prev_crit
		return
	var cycle: float = starts[n] - starts[0]
	var dealt := 0.0
	for i in n: dealt += lost[i]
	var contact := []
	for i in n: contact.append(snappedf(hits[i] - starts[i], 0.001))
	print("[06] Duelist pace: %d cuts, first-hit time in each cut %s s, one combo to the next %.3f s, %.1f damage, %.1f DPS" % [n, str(contact), cycle, dealt, dealt / cycle])
	_assert(n == 3 and hits.size() >= 3 and contact.max() < 0.27 and cycle > 1.30 and cycle < 1.45, "Duelist combo: three cuts, about 1.35 s from one combo to the next (%.3f s)" % cycle)
	for i in n: print("[06]   cut %d: %s (contact, chain, move cancel, end; s)" % [i + 1, str(h.attack_times(i))])
	await _sec(1.5)
	var casts := []
	for after in [false, true]:
		await _place(true, false, [Vector3(0,0,-0.8)])
		if after:
			h._start_attack(n - 1)
			while h.state == Hero.State.ATTACK: await _ticks(1)
		foes[0].hp = 500
		hp = foes[0].hp
		Input.action_press("crescent")
		var began := -1.0
		var times := []
		clock = 0.0
		for k in roundi(4.0 * tps):
			await get_tree().physics_frame
			TimeManager.clear(&"hitstop")
			if k == 3: Input.action_release("crescent")
			clock += Engine.time_scale / tps
			if began < 0.0:
				if h.state != Hero.State.CROSS: continue
				began = clock
			if foes[0].hp < hp:
				times.append(clock - began)
				hp = foes[0].hp
			if h.state != Hero.State.CROSS: break
		var full := clock - began
		print("[06] Crystal Flurry %s: first hit %.3f s, fan %.3f s, over at %.3f s, %.1f damage, %.1f DPS while casting" % ["after the last cut" if after else "on its own", times[0], times[-1], full, 500.0 - hp, (500.0 - hp) / full])
		casts.append([times[0], full])
		_assert(times.size() == 11 and is_equal_approx(500.0 - hp, 74.0), "Crystal Flurry lands 74 on one foe (%.1f)" % (500.0 - hp))
	_assert(absf(74.0 / casts[1][1] / (42.0 / 1.129) - 1.7) < 0.1, "after a combo it deals 1.7 times the combo's damage per second (%.2f)" % (74.0 / casts[1][1] / (42.0 / 1.129)))
	h.crit_rate = prev_crit
	_assert(casts[0][0] > casts[1][0] * 4.0 and casts[0][1] > casts[1][1] * 1.6, "Crystal Flurry on its own is clearly slower than after the combo (first hit, length: %s)" % str(casts))

## Where the D key points on the ground (the camera is turned).
func _right() -> Vector3:
	return get_tree().get_first_node_in_group("camera_rig").ground_right()

func _facing_checks() -> void:
	await _place(false,false,[])
	h.aim_override = Vector3.BACK * 4
	Input.action_press("move_right")
	await _ticks(20)
	Input.action_release("move_right")
	await _ticks(10)
	_assert(h.forward().dot(_right()) > 0.99, "faces the WASD way, not the cursor " + str(h.forward()))
	for i in 3:
		h._start_attack(i)
		await _ticks(50)
	await _ticks(40)
	h._combo_rest = 0.0
	await _tap("attack")
	await _ticks(20)
	_assert(h.aim_dir.dot(_right()) > 0.99, "repeated punches don't drift the aim " + str(h.aim_dir))
	await _ticks(60)
	Game.mouse_facing = true
	await _tap("attack")
	await _ticks(20)
	_assert(h.forward().dot(Vector3.BACK) > 0.7, "mouse aim (F10) turns a swing to the cursor " + str(h.forward()))
	Game.mouse_facing = false
	await _ticks(40)
	# F10: hybrid -> WASD only -> full mouse -> hybrid
	Game.cast_to_cursor = true
	var modes := []
	for i in 3:
		Game.cycle_aim_mode()
		modes.append([Game.mouse_facing, Game.cast_to_cursor and not Game.mouse_facing])
	_assert(modes == [[false, false], [true, false], [false, true]], "F10 cycles the three aim modes " + str(modes))
	# hybrid: walking and basic attacks ignore the cursor, a skill turns to it
	for who in [[true,true,"counter","Lancer E"],[true,true,"crescent","Aegis Impact"],
			[true,false,"counter","Swordsman E"],[true,false,"crescent","Crosscut"],[true,false,"skill_r","Spin"]]:
		await _place(who[0],who[1],[])
		Game.cast_to_cursor = true
		h.aim_override = Vector3.BACK * 4
		h.facing_yaw = Hero.yaw_of(_right())
		await _tap("attack")
		await _ticks(20)
		_assert(h.forward().dot(_right()) > 0.7, "hybrid: a basic attack keeps the facing, %s %s" % [who[3], h.forward()])
		await _sec(1.0)
		await _tap(who[2])
		await _ticks(2)
		_assert(h.forward().dot(Vector3.BACK) > 0.99 and (who[2] == "skill_r" or h._cast_direction.dot(Vector3.BACK) > 0.99),
				"hybrid: %s goes to the cursor %s %s" % [who[3], h.forward(), h._cast_direction])
		await _sec(1.6)
	# WASD only: the same cast keeps the facing
	await _place(true,false,[])
	h.aim_override = Vector3.BACK * 4
	await _tap("counter")
	await _ticks(2)
	_assert(h._cast_direction.dot(Vector3.FORWARD) > 0.99, "WASD only: a skill keeps the facing " + str(h._cast_direction))
	await _sec(1.0)

func _reach_checks() -> void:
	# the extra fist reach lands punches that fell short before
	var far := []
	for extra in [0.0, float(Hero.FLOW_DEFAULTS.fist_reach)]:
		var best := 0.0
		for step in 24:
			var d := 1.0 + step * 0.04
			await _place(false,false,[Vector3(0,0,-d)])
			h.flow.fist_reach = extra
			h._start_attack(0)
			await _ticks(60)
			if not samples.is_empty(): best = d
		far.append(best)
	h.flow = Hero.FLOW_DEFAULTS.duplicate()
	print("[06] punch 1 farthest hit without / with extra reach: ", far)
	_assert(far[1] > far[0], "fists reach farther")

## The Dec 23 QA review: M4, M5 and m6.
func _qa_dec23_checks() -> void:
	# a panel under the mouse takes its buttons only; the skill keys still cast
	for row: Array in [["crescent", Hero.State.CROSS], ["counter", Hero.State.RUSH], ["skill_r", -1]]:
		await _place(true, false, [])
		Game.register_mouse_blocker(&"qa_panel", true)
		await _tap(row[0])
		_assert(h.state != Hero.State.MOVE and (row[1] < 0 or h.state == row[1]), "%s casts with the cursor on a panel (state %d)" % [row[0], h.state])
		Game.register_mouse_blocker(&"qa_panel", false)
		await _sec(2.0)
	await _place(true, false, [])
	h.reset_quickening()
	Game.register_mouse_blocker(&"qa_panel", true)
	await _tap("speed_burst")
	_assert(h.quickening_left > 0.0, "speed_burst works with the cursor on a panel")
	h.reset_quickening()
	await _tap("attack")
	await _ticks(3)
	_assert(h.state == Hero.State.MOVE, "a click on a panel still doesn't attack")
	Game.register_mouse_blocker(&"qa_panel", false)
	var win := get_tree().get_first_node_in_group("skill_window") as SkillWindow
	await _place(true, false, [])
	await _press(KEY_K)
	await _tap("crescent")
	await _ticks(3)
	_assert(win.visible and h.state == Hero.State.MOVE, "the K window still takes the skill keys")
	for code: Key in [KEY_F3, KEY_V]:
		if not win.visible:
			await _press(KEY_K)
		await _press(code)
		_assert(not win.visible, "%s closes the K window and goes through" % OS.get_keycode_string(code))
		await _press(code)  # and back

	# D109: the half cooldown is the last combo hit's, for Crystal Flurry only
	for way: String in ["expired, then E", "missed third hit"]:
		await _place(true, false, [Vector3(0, 0, -0.8)])
		h.crescent_cd = 0.0
		h._start_attack(2)
		await _sec(h.attack_times(2)[3] + Game.tuning.q_fast_entry_window + 0.1)
		_assert(h._cd_reward, "a landed third hit waits with half a cooldown")
		if way == "missed third hit":
			await _miss_third_hit()
		else:
			await _tap("counter")
			await _sec(0.58)
		_assert(h.combo_q_ready(), "%s: the fast window is open" % way)
		await _tap("crescent")
		_assert(h.state == Hero.State.CROSS and h.crescent_cd > 7.5, "%s: Crystal Flurry pays its full cooldown (%.2f)" % [way, h.crescent_cd])
		await _sec(2.0)


## D226: a point per level and per boss, spent here, and only the skill's number grows.
func _skill_point_tests(win: SkillWindow) -> void:
	var p := Game.arena_progress
	var had := p.to_save()
	p.from_save({})
	_assert(p.points_left(2) == 0 and not win.point(&"crystal_flurry", true), "level 1 has no skill points")
	p.set_level(5)
	p.clear_dungeon("tide_cave")
	p.clear_dungeon("tide_cave", "hard")
	_assert(p.points_left(2) == 5 and p.points_left(3) == 5, "level 5 and one boss are 5 points, for either class")
	# every skill: what one point does to its number, on the hero himself. An open window keeps his keys
	win.close()
	for row: Array in [[true, &"thrust", "attack"], [true, &"shieldquake", "crescent"], [true, &"breakthrough", "counter"], [true, &"shield_bash", "shield_bash"],
			[false, &"blade_combo", "attack"], [false, &"crystal_flurry", "crescent"], [false, &"passing_cut", "counter"], [false, &"blade_spiral", "skill_r"], [false, &"leaping_slash", "leaping_slash"]]:
		var raw := []
		var saw := func(hit: HitInfo) -> void: raw.append(hit.raw_damage)
		var first := []
		for ranked: bool in [false, true]:
			await _place(true, row[0], [Vector3(0, 0, -0.85)])
			p.ranks.clear()
			if ranked:
				p.strengthen(row[1], h.role)
			for cd: String in ["rush_cd", "crescent_cd", "r_cd", "bash_cd", "leap_cd", "counter_cd"]:
				h.set(cd, 0.0)
			if row[1] == &"shield_bash": h._bash_window = 1.0
			raw.clear()
			foes[0].damaged.connect(saw)
			await _tap(row[2])
			await _sec(1.9)
			foes[0].damaged.disconnect(saw)
			if not ranked:
				first = raw.duplicate()
		var ok := not first.is_empty() and first.size() == raw.size()
		for i in first.size():
			ok = ok and is_equal_approx(raw[i], first[i] * 1.04)
		_assert(ok, "a point in %s: 4%% more damage and the same hits (%s -> %s)" % [row[1], first, raw])
	p.ranks.clear()
	await _place(true, false, [])
	win.open()
	var roll := h.roll_period()
	_assert(win.point(&"dash", true) and is_equal_approx(h.roll_period(), roll * 0.96) and _window_row(win, &"dash").grown == "-4% cooldown", "Dash comes back 4% sooner")
	_assert(win.point(&"quickening", true) and SkillCatalog.format_meta(&"quickening", h.flow)[1] == "Lasts 31.2 s", "Quickening lasts 4% longer")
	for i in 3:
		win.point(&"crystal_flurry", true)
	_assert(p.points_left(3) == 0 and p.rank(&"crystal_flurry") == 3 and not win.point(&"blade_combo", true), "five points are five points")
	h.combat_time = 5.0
	_assert(not win.point(&"dash", false), "none comes back out in a fight")
	h.combat_time = 0.0
	_assert(win.point(&"dash", false) and p.rank(&"dash") == 0 and p.points_left(3) == 1, "and it does after it")
	_assert(p.points_left(2) == 4, "the Guardian shares only Quickening's")
	p.set_level(10)
	for i in 5:
		p.strengthen(&"crystal_flurry", 3)
	_assert(p.rank(&"crystal_flurry") == 5 and p.points_left(3) == 4, "five is the most in one skill")
	var saved := PlayerProgress.new()
	saved.from_save(JSON.parse_string(JSON.stringify(p.to_save())))
	_assert(saved.ranks == p.ranks and saved.points_left(3) == 4, "points are saved")
	saved.from_save({"hero": {"exp": 0}, "skills": {"points": {"crystal_flurry": 4, "nope": 2, "fist_combo": 1}}})
	_assert(saved.ranks.is_empty(), "a save with more points than it earned gives them back")
	await _place(true, true, [])
	var bar := h.guard_max
	_assert(win.point(&"guard", true) and is_equal_approx(h.guard_max, bar * 1.04), "Guard's bar is 4% longer")
	_assert(win.point(&"step_back", true) and is_equal_approx(h.roll_period(), 4.8), "Step Back comes back 4% sooner")
	var at: Vector2 = (_window_row(win, &"shieldquake").rect as Rect2).get_center()
	_assert(win.page.skill_at(at) == &"shieldquake" and win.page.skill_at(Vector2.ZERO) == &"", "a click finds its row")
	p.from_save(had)
	await _place(true, false, [])
	h.refresh_guard_max()
	win.page.refresh(h)


## A third hit into thin air, with nothing else reset.
func _miss_third_hit() -> void:
	for e in foes:
		e.global_position = Vector3(6, 0, 6)
		e.reset_physics_interpolation()
	h._start_attack(2)
	await _sec(h.attack_times(2)[3] + 0.05)


## Lior's playtest of Dec 16.
func _playtest_checks() -> void:
	# Duelist: hits 1 and 2 do NOT halve CD or arm fast entry; hit 3 (last combo hit) does both once
	await _place(true, false, [Vector3(0,0,-0.8)])
	h.crescent_cd = 4.0
	for i in 2:
		h._start_attack(i)
		await _sec(0.42)
	_assert(h.crescent_cd > 2.0 and not h.combo_q_ready(), "Duelist Blade Combo 1-2: neither halves CD nor arms fast entry (cd=%.2f, ready=%s)" % [h.crescent_cd, h.combo_q_ready()])
	var was := h.crescent_cd
	h._start_attack(2)
	await _sec(0.60)
	_assert(h.crescent_cd < was * 0.5 and h.crescent_cd > was * 0.5 - 0.7 and h.combo_q_ready(), "Duelist Blade Combo 3: halves running CD %.2f -> %.2f and arms Q fast entry" % [was, h.crescent_cd])
	# D224: each cooldown is halved once at most, by the cast after a combo or by the first combo that ends in it
	was = h.crescent_cd
	h._start_attack(2)
	await _sec(0.60)
	_assert(h.crescent_cd > was - 0.8, "a second Blade Combo doesn't halve the same cooldown again (%.2f -> %.2f)" % [was, h.crescent_cd])
	await _place(true, false, [Vector3(0,0,-0.9)])
	h._start_attack(2)
	await _sec(0.60)
	await _tap("crescent")
	await _sec(1.4)
	was = h.crescent_cd
	h._start_attack(2)
	await _sec(0.60)
	_assert(was > 2.0 and h.crescent_cd > was - 0.8, "nor the 4 s one cast after a combo (%.2f -> %.2f)" % [was, h.crescent_cd])
	# Fast entry from Hit 3: Q starts at F5 (25 ms blend, full 1.0x speed, half CD), first hit arrives earlier than standalone
	await _place(true, false, [Vector3(0,0,-0.9)])
	for i in 3:
		h._start_attack(i)
		await _sec(0.60)
	_assert(h.combo_q_ready(), "Duelist Hit 3: fast-entry window armed after hit 3")
	samples.clear()
	await _tap("crescent")
	var fast_t0 := h.visual.current_time()
	_assert(h.state == Hero.State.CROSS and is_equal_approx(h.q_entry_frame, 5.0) and is_equal_approx(h._q_rate, 1.0) and absf(h.crescent_cd - 4.0) < 0.1,
			"Duelist Crystal Flurry after Hit 3: starts at F5 (t=%.3f s), 1.0x speed, half CD (cd=%.2f)" % [fast_t0, h.crescent_cd])
	var fast_first := -1
	for k in roundi(0.30 * Engine.physics_ticks_per_second):
		if samples.get(0, 0) >= 1:
			fast_first = k
			break
		await _ticks(1)
	await _sec(1.25)
	_assert(samples == {0:11}, "Duelist Crystal Flurry fast entry from Hit 3: all 11 hits land " + str(samples))
	# Fast entry from E (Passing Cut): Q right after E starts at F5 at 1.0x speed
	await _place(true, false, [Vector3(0,0,-1.0)])
	await _tap("counter")
	await _sec(0.58)
	_assert(h.combo_q_ready(), "Duelist Passing Cut E: arms Q fast entry")
	samples.clear()
	await _tap("crescent")
	_assert(h.state == Hero.State.CROSS and is_equal_approx(h.q_entry_frame, 5.0) and is_equal_approx(h._q_rate, 1.0),
			"Duelist Crystal Flurry after E: starts at F5 at 1.0x (got F%.1f, %.2fx)" % [h.q_entry_frame, h._q_rate])
	await _sec(1.25)
	_assert(samples == {0:11}, "Duelist Crystal Flurry fast entry from E: all 11 hits land " + str(samples))
	# Standalone Q (and after fast-entry window expires): starts at F0 at 0.6x speed, full CD
	await _place(true, false, [Vector3(0,0,-0.9)])
	h._start_attack(2)
	await _sec(h.attack_times(2)[3] + Game.tuning.q_fast_entry_window + 0.10)
	_assert(not h.combo_q_ready(), "Duelist Q fast-entry window expires after %.2f s" % Game.tuning.q_fast_entry_window)
	samples.clear()
	await _tap("crescent")
	var solo_first := -1
	for k in roundi(0.30 * Engine.physics_ticks_per_second):
		if samples.get(0, 0) >= 1:
			solo_first = k
			break
		await _ticks(1)
	_assert(is_equal_approx(h.q_entry_frame, 0.0) and is_equal_approx(h._q_rate, 0.6) and h.crescent_cd > 7.5,
			"Duelist Crystal Flurry standalone: starts at F0, 0.6x speed, full CD (F%.1f, cd=%.2f)" % [h.q_entry_frame, h.crescent_cd])
	_assert(fast_first >= 0 and solo_first > fast_first * 3, "Duelist Crystal Flurry: fast entry first hit arrives earlier than standalone (%d vs %d ticks)" % [fast_first, solo_first])
	await _sec(2.0)
	# R (Blade Spiral) speed and start time are completely unchanged even while fast-entry is armed
	await _place(true, false, [Vector3(0,0,-1.0)])
	var r_times := []
	for mode in ["standalone", "after_hit3", "after_e"]:
		await _place(true, false, [Vector3(0,0,-1.0)])
		if mode == "after_hit3":
			h._start_attack(2)
			await _sec(0.60)
		elif mode == "after_e":
			await _tap("counter")
			await _sec(0.58)
		samples.clear()
		await _tap("skill_r")
		var r_clip_t := h.visual.current_time()
		var r_hit_tick := -1
		for k in roundi(1.0 * Engine.physics_ticks_per_second):
			if samples.get(0, 0) >= 1:
				r_hit_tick = k
				break
			await _ticks(1)
		_assert(h.state == Hero.State.CRESCENT or r_hit_tick >= 0, "Duelist Blade Spiral (%s): casts and hits" % mode)
		_assert(r_clip_t < 0.06 and not h.combo_q_ready(), "Duelist Blade Spiral (%s): starts at 0.0s (got %.3fs), never skips prep" % [mode, r_clip_t])
		r_times.append(r_hit_tick)
		await _sec(0.8)
	_assert(absi(r_times[0] - r_times[1]) <= 2 and absi(r_times[0] - r_times[2]) <= 2,
			"Duelist Blade Spiral: R hit timing unchanged across standalone / Hit 3 / E (%s ticks)" % str(r_times))
	# Lancer: guard is planted and follows the cursor, whatever WASD does
	await _place(true, true, [])
	h.aim_override = _right() * 4
	Input.action_press("block")
	Input.action_press("move_up")
	await _sec(0.5)
	_assert(h.state == Hero.State.BLOCK and h.position.length() < 0.01 and h.forward().dot(_right()) > 0.99, "guard: planted, faces the cursor %s %s" % [h.position, h.forward()])
	h.aim_override = Vector3.BACK * 4
	await _sec(0.5)
	_assert(h.forward().dot(Vector3.BACK) > 0.99 and h.position.length() < 0.01, "guard turns with the cursor " + str(h.forward()))
	await _tap("attack")
	await _sec(0.3)
	_assert(h.state == Hero.State.ATTACK and h.forward().dot(Vector3.BACK) > 0.99 and h.position.length() < 0.01,
			"a thrust from the guard: planted, to the cursor %s %s" % [h.forward(), h.position])
	Input.action_release("move_up")
	Input.action_release("block")
	await _sec(0.7)
	# RMB held with no guard up (broken, or pressed mid-swing): an ordinary thrust, steps and all
	for broken in [true, false]:
		await _place(true, true, [])
		h.aim_override = Vector3.BACK * 4
		if broken:
			h.guard_meter = 0.0
			h.guard_broken = true
			Input.action_press("block")
			await _ticks(10)
		await _tap("attack")
		Input.action_press("block")
		await _sec(0.3)
		_assert(h.state == Hero.State.ATTACK and h.forward().dot(Vector3.FORWARD) > 0.99 and h.position.z < -0.05,
				"thrust without a raised guard (broken %s): steps in, ignores the cursor %s %s" % [broken, h.forward(), h.position])
		Input.action_release("block")
		await _sec(0.7)
		h.guard_broken = false
		h.guard_meter = h.guard_max
	# plain block does not arm Q fast entry (only last combo hit or E do) and keeps time_scale at 1.0
	await _place(true, true, [Vector3(0,0,-1.1)])
	Input.action_press("block")
	await _ticks(20)
	var block_res := _hit(foes[0])
	var block_ts0 := Engine.time_scale
	await _ticks(1)
	var block_ts1 := Engine.time_scale
	_assert(block_res == &"blocked" and not h.combo_q_ready(), "Guardian Guard: plain block does not arm Q fast entry")
	_assert(is_equal_approx(block_ts0, 1.0) and is_equal_approx(block_ts1, 1.0), "Guardian Guard: plain block keeps time_scale at 1.0 (got %.2f then %.2f)" % [block_ts0, block_ts1])
	await _tap("crescent")
	_assert(h.state == Hero.State.COUNTER and is_equal_approx(h.q_entry_frame, 0.0) and is_equal_approx(h._q_rate, 0.7), "Guardian Shieldquake: after a block starts at F0 at 0.7x (F%.1f, %.2fx)" % [h.q_entry_frame, h._q_rate])
	Input.action_release("block")
	await _sec(1.2)
	# class dodges: invincible to their end, and through a monster
	for who in [[true, true, "Lancer backstep"], [true, false, "Swordsman roll"]]:
		await _place(who[0], who[1], [Vector3(0,0,0.7) if who[1] else Vector3(0,0,-0.7)])
		h.god_mode = false
		var hp := h.hp
		await _tap("dash")
		var safe := true
		while h.state == Hero.State.DASH:
			h._iframes = 0.0
			safe = safe and _hit(foes[0]) == &"evaded"
			await _ticks(1)
		var far := h.position.z if who[1] else -h.position.z
		_assert(safe and h.hp == hp and far > 1.3, "%s: invincible throughout, past the monster %s %s" % [who[2], safe, h.position])
		h.god_mode = true
		await _sec(0.6)
	# Rush, both classes, travel and follow-through: hurt but never staggered or shoved
	for heavy in [false, true]:
		await _place(true, heavy, [Vector3(0,0,-2.0)])
		h.god_mode = false
		await _tap("counter")
		var hits := 0
		var held := true
		var followed := false
		while h.state == Hero.State.RUSH:
			h._iframes = 0.0
			var hp := h.hp
			var result := _hit(foes[0])
			hits += 1
			followed = followed or h._impact_age >= 0.0
			held = held and result == &"hit" and h.hp < hp and h.state == Hero.State.RUSH and h._knock == Vector3.ZERO
			h.hp = h.max_hp
			await _ticks(3)
		_assert(held and followed and hits > 5, "Rush takes damage, never staggers, heavy %s (%d hits)" % [heavy, hits])
		h.god_mode = true
		h.hp = h.max_hp

func _stance_checks() -> void:
	await _place(true,false,[])
	h.enter_combat()
	await _sec(4.8)
	_assert(h.in_combat(), "stance still on at 4.8 s")
	await _sec(0.4)
	_assert(not h.in_combat(), "stance over at 5 s")
	# every attack starts it from calm and leaves him in it, and no skill can be staggered (D185)
	for row: Array in [[2, "attack", 0.3], [2, "crescent", 0.3], [2, "counter", 0.3], [2, "skill_r", 0.3], [2, "shield_bash", 0.2],
			[3, "attack", 0.2], [3, "crescent", 0.6], [3, "counter", 0.3], [3, "skill_r", 0.3], [3, "leaping_slash", 0.3]]:
		var who := "class %d, %s" % [row[0], row[1]]
		await _place(true, row[0] == 2, [])
		await _calm()
		if row[1] == "shield_bash": h._bash_window = 1.0  # it answers a block
		await _tap(row[1])
		var cast := h.state
		_assert(cast != Hero.State.MOVE and h.in_combat() and h.visual.weapon_drawn, who + ": starts the stance from calm")
		await _sec(row[2])
		h._iframes = 0.0
		h.god_mode = false
		var hp := h.hp
		var took := _hit(foes[0])
		h.god_mode = true
		if row[1] == "attack":
			_assert(took == &"hit" and h.hp < hp and h.state == Hero.State.HURT, who + ": a basic attack can be staggered")
		elif row[1] == "leaping_slash":
			_assert(took == &"evaded" and h.state == cast, who + ": nothing touches him in the air")
		else:
			_assert(took == &"hit" and h.hp < hp and h.state == cast and h._knock == Vector3.ZERO, who + ": the hit hurts but doesn't stop or push him")
		h.hp = h.max_hp
		await _until_free()
		await _sec(0.5)
		_assert(h.in_combat() and h.visual.weapon_drawn and h.visual.idle_mix() == 1.0, who + ": ends in the stance, weapon in hand")
	# the Duelist's Dash: only running into a living monster starts it (D185)
	for row: Array in [["into a monster", Vector3(0, 0, -1.2), true], ["with nobody near", null, false], ["past one, not touching", Vector3(1.6, 0, -1.0), false],
			["away from one at his back", Vector3(0, 0, 0.8), false], ["through a dead one", Vector3(0, 0, -1.2), false]]:
		await _place(true, false, [] if row[1] == null else [row[1]])
		await _calm()
		var was := foes[0].state
		if row[0] == "through a dead one": foes[0].state = Monster.State.DEAD
		var hp := foes[0].hp
		await _tap("dash")
		_assert(h.state == Hero.State.DASH and not h.in_combat(), "Dash %s: the start of it leaves him calm" % row[0])
		await _until_free()
		foes[0].state = was
		_assert(h.position.z < -1.3 and foes[0].hp == hp, "Dash %s: the whole roll, no damage %s" % [row[0], h.position])
		_assert(h.in_combat() == row[2] and h.visual.weapon_drawn == row[2], "Dash %s: stance %s" % [row[0], "on, swords in hand" if row[2] else "off, swords on his back"])
	# all of Crystal Flurry, slow entry: a hit at any moment of it leaves the ten cuts and the fan
	await _place(true, false, [Vector3(0, 0, -1.0)])
	await _tap("crescent")
	while h.state == Hero.State.CROSS:
		h._iframes = 0.0
		h.hp = h.max_hp
		_hit(foes[1])
		await _ticks(6)
	_assert(h.state == Hero.State.MOVE and samples.get(0, 0) == 11, "Crystal Flurry lands all 11 hits through a rain of blows " + str(samples))
	h.hp = h.max_hp


func _calm() -> void:
	h.combat_time = 0.0
	h.visual.set_combat_idle(false, true)
	h.visual.set_weapon_drawn(false)
	await _ticks(4)
	_assert(not h.in_combat() and not h.visual.weapon_drawn, "calm, weapon on his back")


func _until_free() -> void:
	for i in 5 * Engine.physics_ticks_per_second:
		if h.state == Hero.State.MOVE: return
		await _ticks(1)

func _look_checks() -> void:
	# ten standing minutes on paper: how often each monster looks around
	var counts := []
	for e: Monster in [foes[0], foes[1]]:
		e.state = Monster.State.IDLE
		e._standing = false
		var before := e.looks_started
		for i in 600 * 60:
			e._tick_look(1.0 / 60.0)
		counts.append(e.looks_started - before)
	_assert(counts[0] >= 78 and counts[0] <= 93 and counts[1] >= 78 and counts[1] <= 93,
			"a standing monster looks around about every 7 s " + str(counts))

func _breath_checks() -> void:
	await _place(false, false, [])
	var e := foes[0]
	e.state = Monster.State.IDLE
	e._standing = false
	e._tick_look(1.0 / 60.0)
	var tall := [1.0, 1.0]
	var lean := [0.0, 0.0]
	var looking := 0.0  # the most it still breathes once a look has settled
	var look_age := 0.0
	for i in 20 * 60:
		e._tick_look(1.0 / 60.0)
		var y := e.visual.scale.y
		var z := e.visual.rotation.z
		look_age = look_age + 1.0 / 60.0 if e._looking else 0.0
		if look_age > 0.5:
			looking = maxf(looking, maxf(absf(y - 1.0), absf(z)))
		elif not e._looking:
			tall = [minf(tall[0], y), maxf(tall[1], y)]
			lean = [minf(lean[0], z), maxf(lean[1], z)]
	_assert(tall[1] - tall[0] > 0.02 and lean[1] - lean[0] > 0.02, "a waiting monster breathes and sways %s %s" % [tall, lean])
	_assert(tall[1] < 1.03 and lean[1] < 0.04 and lean[0] > -0.04, "the breathing stays small")
	_assert(looking < 0.0001, "no breathing on top of a look-around " + str(looking))
	e.state = Monster.State.HURT
	for i in 60:
		e._tick_look(1.0 / 60.0)
	_assert(e.visual.scale.is_equal_approx(Vector3.ONE) and is_zero_approx(e.visual.rotation.z), "breathing stops when it is hit")
	e.state = Monster.State.IDLE

## One area skill on two foes, the first in the loop on 1 HP. Returns [slowest time scale, deaths].
## `side` -1 puts the first on the left; the Spin Sweep comes from the right and needs it there.
func _skill_stop(shield: bool, key: String, first_hp: float, second_hp: float, side: float) -> Array:
	await _place(true, shield, [Vector3(0.35*side,0,-1.0), Vector3(-0.35*side,0,-1.0)])
	foes[0].hp = first_hp
	foes[1].hp = second_hp
	TimeManager.clear_all()
	Input.action_press(key)
	var slowest := 1.0
	# game time, not frames: hit-stop lasts real milliseconds, which fast machines fill with more frames
	var tick := -1
	var played := 0.0
	var limit := 2.3 * Engine.physics_ticks_per_second # the slow Flurry's fan lands at 1.81 s
	while played < limit:
		await get_tree().physics_frame
		played += Engine.time_scale
		tick += 1
		slowest = minf(slowest, Engine.time_scale)
		if tick == 2: Input.action_release(key)
	var dead := 0
	for i in 2:
		if foes[i].state == Monster.State.DEAD:
			dead += 1
			foes[i].respawn()
			foes[i].collision.disabled = false
	return [slowest, dead]

func _hitstop_checks() -> void:
	for skill in [[false,"counter","Passing Cut",1.0], [false,"skill_r","Blade Spiral",1.0], [true,"crescent","Shieldquake",1.0], [false,"crescent","Crystal Flurry",55.0]]:
		# Crystal Flurry deals 40 net across the 10 rapid hits (52.5 if all crit); 55 HP dies right on the F56 fan
		var side := 1.0 if skill[1] == "skill_r" else -1.0
		var hp0: float = float(skill[3])
		var r := await _skill_stop(skill[0], skill[1], hp0, 500.0, side)
		_assert(r[1] == 1 and r[0] < 0.5, "%s: the survivor still gets hit-stop after a kill %s" % [skill[2], r])
		r = await _skill_stop(skill[0], skill[1], hp0, hp0, side)
		if skill[1] == "crescent":
			_assert(r[1] == 2 and r[0] < 0.5, "%s: explosive, so kills alone still get hit-stop %s" % [skill[2], r])
		else:
			_assert(r[1] == 2 and is_equal_approx(r[0], 1.0), "%s: kills alone pause nothing %s" % [skill[2], r])

## The strength of every hit of every skill (revamp A2), and that each strike stops the game and pushes the camera.
func _strength_checks() -> void:
	const L := Impact.LIGHT
	const H := Impact.HEAVY
	const E := Impact.EXPLOSIVE
	var rig := get_tree().get_first_node_in_group("camera_rig")
	for row: Array in [[false, "attack", 0.85, [L, L, H]], [false, "counter", 2.2, [L, H]], [false, "skill_r", 1.0, [L, L, L, L]],
			[false, "leaping_slash", 1.0, [H, H]], [false, "crescent", 0.9, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, E]],
			[true, "attack", 0.95, [L, L, H]], [true, "counter", 2.2, [L, L, H]],
			[true, "shield_bash", 1.0, [H, H]], [true, "crescent", 1.0, [E]]]:
		await _place(true, row[0], [Vector3(0, 0, -float(row[2]))])
		h.crit_rate = 0.0
		for cd: String in ["rush_cd", "crescent_cd", "r_cd", "bash_cd", "leap_cd", "counter_cd"]:
			if cd in h: h.set(cd, 0.0)
		foes[0].max_hp = 5000.0
		foes[0].hp = 5000.0
		if row[1] == "shield_bash": h._bash_window = 1.0
		h._special.mark.clear()
		h._special.peak_triangles = 0
		# sparks thrown by the time each hit is over (the base Shieldquake draws its own)
		var sparks := func() -> int: return Fx.hits.started + h._special._bursts.size()
		var sparked := [sparks.call()]
		var got := []
		var weak := []  # hits with a strength that stopped or pushed less than it should
		var log_hit := func(hit: HitInfo) -> void:
			got.append(hit.strength)
			TimeManager.clear(&"hitstop")
			rig._push_time = 0.0
			(func() -> void:  # once the strike is over
				sparked.append(sparks.call())
				if hit.strength != Impact.NONE and (not TimeManager.is_active(&"hitstop") or not is_equal_approx(rig._push.length(), Impact.PUSH[hit.strength]) or rig._push_time <= 0.0):
					weak.append(got.size())).call_deferred()
		foes[0].damaged.connect(log_hit)
		var want: Array = row[3]
		for i in roundi(2.4 * Engine.physics_ticks_per_second):
			if row[1] == "attack" and got.size() < 3 and i % 12 == 0: Input.action_press("attack")
			elif row[1] == "attack" and i % 12 == 6: Input.action_release("attack")
			elif i == 0: Input.action_press(row[1])
			elif i == 3: Input.action_release(row[1])
			await _ticks(1)
			if got.size() >= want.size(): break
		await _ticks(2)
		foes[0].damaged.disconnect(log_hit)
		_assert(got == want and weak.is_empty(), "%s %s: each hit has its strength, freeze and push (got %s, weak %s)" % ["Guardian" if row[0] else "Duelist", row[1], got, weak])
		var dark := 0  # hits that threw no spark
		for i in range(1, sparked.size()):
			if sparked[i] <= sparked[i - 1]: dark += 1
		var fx: Node3D = h._special
		_assert(dark == 0 and fx.peak_triangles > 0 and fx.peak_triangles <= 4000 and fx.mark.visible == (E in want and not row[0]),
				"%s %s: every hit sparks, at most 4,000 triangles, and only Crystal Flurry marks the ground (dark %d, triangles %d, mark %s)" % ["Guardian" if row[0] else "Duelist", row[1], dark, fx.peak_triangles, fx.mark.visible])
	h.crit_rate = Game.tuning.crit_chance

## A Crystal Flurry interrupted before the F56 fan has nothing to draw in its late frames;
## run_autotest.ps1 fails on the engine's empty-surface error.
func _empty_arc_checks() -> void:
	await _place(true, false, [])
	await _tap("crescent")
	for i in 40:
		if h._special.mode == &"flurry" and h._special.mesh.get_surface_count() > 0: break
		await _ticks(1)
	var drew := h._special.mesh.get_surface_count() > 0
	await _tap("dash") # his own cancel, well before F56: a hit no longer stops a skill (D185)
	var late := 0
	for i in roundi(0.8 * Engine.physics_ticks_per_second):
		await _ticks(1)
		if h._special.mode == &"flurry" and h._special.flurry_cutoff_frame >= 0.0 and h._special.mesh.get_surface_count() == 0:
			late += 1
	_assert(drew and late > 0 and h._special.flurry_cutoff_frame >= 0.0 and h._special.flurry_cutoff_frame < 56.0,
			"Duelist Crystal Flurry: interrupted cast draws then ends cleanly on empty frames (late=%d, cutoff=%.1f)" % [late, h._special.flurry_cutoff_frame])

## A late frame runs up to 8 ticks at once: the Spiral's mesh, the costliest one, is built once for all of them.
func _late_frame_checks() -> void:
	await _place(true, false, [])
	await _tap("skill_r")
	for i in 60:
		if h._special.mode == &"spin" and h._special.age > 0.1: break
		await _ticks(1)
	await get_tree().process_frame
	var fx: Node3D = h._special
	var tick := 1.0 / Engine.physics_ticks_per_second
	var built: int = fx.builds
	for i in 8: fx._physics_process(tick)
	var on_ticks: int = fx.builds - built
	fx._process(0.0)
	_assert(fx.mode == &"spin" and fx.swept > 0.0 and on_ticks == 0 and fx.builds - built == 1 and fx.mesh.get_surface_count() == 1,
			"Duelist Blade Spiral: a late frame's 8 ticks build the swirl once (on ticks %d, in all %d)" % [on_ticks, fx.builds - built])
	# a fast display: one tick per frame, 60 builds a second
	built = fx.builds
	for i in 24:
		fx._physics_process(tick)
		fx._process(0.0)
	var fast: int = fx.builds - built
	_assert(absi(fast - 12) <= 1, "Duelist Blade Spiral: a 120 Hz display builds the swirl 60 times a second (%d in 24 ticks)" % fast)
	# a stroke shows at once, although hit-stop all but stops the ticks' time
	for cut: StringName in fx.CUT_LIFE:
		_assert(_stroke_builds(cut) == [1, 1], "%s: the stroke shows in its own frame, before the hit-stop ends" % cut)

## Meshes built for two strokes in a row, each followed by one tick of hit-stop time.
func _stroke_builds(cut: StringName) -> Array[int]:
	var out: Array[int] = []
	for i in 2:
		var built: int = h._special.builds
		h._special.start_cut(cut)
		h._special._physics_process(0.03 / Engine.physics_ticks_per_second)
		h._special._process(0.0)
		out.append(h._special.builds - built)
	return out

## Shieldquake is a plain gold shockwave that leaves nothing on the ground (D209); its ground version waits for an
## upgrade. A ground mark lasts GroundMark.LIFE seconds of game time; a stronger blow throws more sparks.
func _mark_checks() -> void:
	await _place(true, true, [Vector3(0, 0, -1.0)])
	h._special.mark.clear()
	var thrown_before: int = Fx.hits.started
	_assert(not h.quake_breaks_ground, "Shieldquake's ground version is off until an upgrade turns it on")
	await _tap("crescent")
	var wave := 0.0  # seconds the shockwave is on screen
	var widest := 0.0
	var marked := false
	var other := {}  # other effects drawn during the skill
	for i in roundi(1.6 * Engine.physics_ticks_per_second):
		await _ticks(1)
		var fx: EffectBrush = h._special
		marked = marked or fx.mark.visible
		if fx.mode == &"slam":
			wave = maxf(wave, fx.age)
			for v: Vector3 in fx._points.slice(0, fx._n): widest = maxf(widest, CombatMath.flat(v - fx.origin).length())
		elif fx.mode != &"": other[fx.mode] = true
	_assert(absf(wave - 0.37) < 0.03 and absf(widest - float(h.flow.slam_radius)) < 0.05 and other.is_empty(),
			"Shieldquake: one gold shockwave for 0.37 s, out to its real reach (%.2f s, %.2f m, also %s)" % [wave, widest, other.keys()])
	_assert(not marked and Fx.hits.started == thrown_before, "and no cracks, dust, flash or glow with it (mark %s, %d sparks)" % [marked, Fx.hits.started - thrown_before])
	for shield: bool in [true, false]:
		await _place(true, shield, [])
		h.quake_breaks_ground = shield
		var mark: GroundMark = h._special.mark
		mark.clear()
		await _tap("crescent")
		for i in 240:
			if mark.visible: break
			await _ticks(1)
		var seen := mark.visible
		var lasted := 0.0
		while mark.visible and lasted < 3.0:
			await get_tree().process_frame
			lasted += get_process_delta_time()
		_assert(seen and absf(lasted - GroundMark.LIFE) < 0.06, "%s: its mark stays on the ground for %.1f s (%.2f)" % ["The ground Shieldquake" if shield else "Crystal Flurry", GroundMark.LIFE, lasted])
	h.quake_breaks_ground = false
	var thrown := []
	for how: int in [Impact.LIGHT, Impact.HEAVY, Impact.EXPLOSIVE]:
		var before: int = Fx.hits.started
		Fx.impact(Vector3.UP, Vector3.FORWARD, Color.WHITE, how)
		thrown.append(Fx.hits.started - before)
	_assert(thrown[0] > 0 and thrown[0] < thrown[1] and thrown[1] < thrown[2] and thrown[2] <= 40, "a stronger blow throws more sparks, at most 40 (%s)" % [thrown])
	Fx.hits.clear()

## Crystal Flurry feel: 11 hits (78 raw: ten of 5 and a last one of 28, D192), zero stop/shake on the 10 rapid hits,
## the explosive hit-stop and push on the F56 crystal fan only, which always crits; the rapid ones roll.
func _cross_feel_checks() -> void:
	await _place(true, false, [Vector3(0,0,-1.0)])
	var prev_crit := h.crit_rate
	h.crit_rate = 0.0
	var rig := get_tree().get_first_node_in_group("camera_rig")
	TimeManager.clear_all()
	rig._push_time = 0.0
	var hp0 := foes[0].hp
	var log := [] # [raw damage, crit, time in the cast] of each hit
	var log_hit := func(hit: HitInfo) -> void: log.append([hit.raw_damage, hit.is_crit, h.state_time])
	foes[0].damaged.connect(log_hit)
	Input.action_press("crescent")
	var stops := [] # seconds of each new hit-stop request
	var shakes := []
	var last := -1
	var tick := -1
	var played := 0.0
	var limit := 2.3 * Engine.physics_ticks_per_second
	while played < limit:
		await get_tree().physics_frame
		played += Engine.time_scale
		tick += 1
		if tick == 2: Input.action_release("crescent")
		var r: Dictionary = TimeManager._requests.get(&"hitstop", {})
		if not r.is_empty() and r.until_us != last:
			last = r.until_us
			stops.append(r.duration) # as asked: the time left depends on how slow the frame was
			shakes.append(rig._push.length())
	var lost := hp0 - foes[0].hp
	foes[0].damaged.disconnect(log_hit)
	var raw := 0.0
	for one: Array in log: raw += one[0]
	_assert(samples == {0:11} and is_equal_approx(raw, 78.0) and is_equal_approx(log[-1][0], 28.0) and absf(lost - 74.0) < 0.15,
			"Duelist Crystal Flurry: 11 hits, 78 raw, 28 of it in the last; 4 a cut, 74 in all off a 1 DEF foe with its crit (hits=%s, raw=%.2f, lost=%.2f)" % [samples, raw, lost])
	_assert(log.slice(0, 10).all(func(one: Array) -> bool: return not one[1]) and log[-1][1], "Duelist Crystal Flurry: the last hit crits at 0% crit rate, the others don't")
	var gap: float = log[10][2] - log[9][2]
	_assert(gap > 0.36 and gap < 0.44, "Duelist Crystal Flurry: the last hit winds up for 0.40 s when slow (%.3f s)" % gap)
	_assert(stops.size() == 1 and is_equal_approx(stops[0], Impact.STOP[Impact.EXPLOSIVE]),
			"Duelist Crystal Flurry: explosive hit-stop on F56 fan only (stops=%s)" % str(stops))
	_assert(shakes.size() == 1 and is_equal_approx(shakes[0], Impact.PUSH[Impact.EXPLOSIVE]),
			"Duelist Crystal Flurry: camera push on F56 fan only (pixels=%s)" % str(shakes))
	# Independent crit roll per rapid hit: at 50% crit rate across 2 flurries (20 rapid hits), expect both crits and non-crits
	await _place(true, false, [Vector3(0,0,-1.0)])
	var crit_counts := [0, 0] # [crits, non-crits] on rapid hits only
	h.crit_rate = 0.5
	var check_crit := func(hit: HitInfo) -> void:
		if not hit.is_finisher:
			crit_counts[0 if hit.is_crit else 1] += 1
	foes[0].damaged.connect(check_crit)
	for n in 2:
		h.crescent_cd = 0.0
		foes[0].hp = 500.0
		await _tap("crescent")
		await _sec(2.25)
	foes[0].damaged.disconnect(check_crit)
	h.crit_rate = prev_crit
	_assert(crit_counts[0] > 0 and crit_counts[1] > 0 and crit_counts[0] + crit_counts[1] == 20,
			"Duelist Crystal Flurry: each rapid hit rolls crit independently (crits=%d, plain=%d)" % [crit_counts[0], crit_counts[1]])

func _panel_checks() -> void:
	var groups: Array = preload("res://scripts/ui/controls_panel.gd").groups()
	var keys := []
	for row: Array in groups[0][1]:
		keys.append(row[0])
	_assert(keys.count("F10") == 1 and keys.count("Evade") == 1 and keys.count(&"camera_turn") == 1, "H panel lists F10, the evade and the camera turn once each " + str(keys))
	# Crystal Flurry display name in H panel, HUD, and F3 panel
	var h_text := ""
	for g: Array in groups:
		for row: Array in g[1]:
			h_text += String(row[0]) + " " + String(row[1]) + "\n"
	_assert(h_text.contains("Crystal Flurry") and not h_text.contains("Twin Cross") and not h_text.contains("Crosscut"),
			"H controls panel shows Crystal Flurry")
	_assert(h_text.contains("Guardian's Roar") and h_text.contains("Shiori"),
			"H controls panel shows Guardian's Roar and Shiori (N)")
	for line in ["Guardian  X Shield Bash", "Guardian  MMB Step Back", "Duelist  MMB Leaping Slash", "Duelist  RMB Dash", "Wanderer  RMB Roll", "combo Combo:"]:
		_assert(h_text.contains(line), "H controls panel: " + line)
	var help: Node = get_tree().get_first_node_in_group("controls_panel")
	var need: Vector2 = help._panel.get_combined_minimum_size()
	_assert(need.x <= 1900.0 and need.y <= 900.0, "H controls panel fits a 16:9 screen " + str(need))
	_assert(_bound(KEY_C) == [&"counter"] and _bound(KEY_Z) == [&"camera_turn"], "C is the rush skill alone, Z turns the camera %s %s" % [_bound(KEY_C), _bound(KEY_Z)])
	_assert(_bound(KEY_E).is_empty(), "E is free for a skill to come (D207) " + str(_bound(KEY_E)))
	_assert(h_text.contains("Guardian  C Breakthrough") and h_text.contains("Duelist  C Passing Cut") and not h_text.contains("Guardian  E") and not h_text.contains("Duelist  E"), "H controls panel: the rush skills are on C")
	_assert(_bound(KEY_SPACE) == [&"combo"] and _bound(KEY_X) == [&"shield_bash"], "Space is the combo button alone, X Shield Bash %s %s" % [_bound(KEY_SPACE), _bound(KEY_X)])
	var hud := get_tree().get_first_node_in_group("hud")
	var panel := get_tree().get_first_node_in_group("arena_stats_panel")
	var was_role := h.role
	h.switch_class(Hero.Role.SWORDSMAN)
	hud._process(0.016)
	var bar: SkillBar = hud._skill_bar
	_assert(_slot_keys(bar) == ["blade_combo LMB", "dash RMB", "crystal_flurry Q", "passing_cut C", "blade_spiral R", "leaping_slash MMB", "quickening SHIFT"],
			"the Duelist's skill bar: icons and keys " + str(_slot_keys(bar)))
	h.switch_class(Hero.Role.LANCER)
	hud._process(0.016)
	_assert(_slot_keys(bar) == ["thrust LMB", "guard RMB", "step_back MMB", "shieldquake Q", "breakthrough C", "guardians_roar R", "shield_bash X", "quickening SHIFT"],
			"the Guardian's skill bar: icons and keys " + str(_slot_keys(bar)))
	h.switch_class(Hero.Role.FISTS)
	hud._process(0.016)
	_assert(_slot_keys(bar) == ["fist_combo LMB", "wanderer_roll RMB"], "the Wanderer's skill bar has his two " + str(_slot_keys(bar)))
	_hud_frame_tests(h, hud)
	var f3_labels := ""
	for row: Array in panel.HERO_ROWS:
		f3_labels += String(row[1]) + "\n"
	_assert(f3_labels.contains("Crystal Flurry") and not f3_labels.contains("Twin Cross") and not f3_labels.contains("Crosscut"),
			"F3 stat editor labels show Crystal Flurry")
	_assert(f3_labels.contains("Guardian's Roar"), "F3 stat editor labels show Guardian's Roar")
	# the F3 readout names what the hero does, never a state or clip id
	var leaks := []
	for role: int in [1, 2, 3]:
		h.switch_class(role)
		for state: int in Hero.State.values():
			h.state = state as Hero.State
			for clip: StringName in [&"", &"knight_aegis", &"knight_roar", &"twin_cross", &"twin_leap", &"knight_bash"]:
				if clip != &"": h.visual.play(clip)
				var text: String = panel._hero_text()
				for id in ["knight_", "twin_", "RUSH", "CROSS", "COUNTER", "CRESCENT", "ROAR", "LEAP", "BASH", "MOVE |", "Lancer", "Swordsman", "Twin Cross", "Crosscut"]:
					if text.contains(id) and not leaks.has(id): leaks.append(id)
	h.switch_class(was_role)
	h._enter_move()
	_assert(leaks.is_empty(), "F3 readout shows no internal or old skill names " + str(leaks))

## The actions a key is on, by name.
func _bound(code: Key) -> Array:
	var out := []
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("ui_"): continue
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey and code in [ev.physical_keycode, ev.keycode]: out.append(action)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out

## D140: real key and button presses, per class, and each one rebound.
func _binding_checks() -> void:
	var dodge := Hero.State.DASH
	var still := Hero.State.MOVE
	var rush := Hero.State.RUSH
	# [class, [Space, right button, wheel click, C, E] -> state]
	for row: Array in [[1, still, dodge, still, still, still], [2, still, Hero.State.BLOCK, dodge, rush, still], [3, still, dodge, Hero.State.LEAP, rush, still]]:
		for k in 5:
			await _place(row[0] > 1, row[0] == 2, [])
			var seen := [h.state]
			var watch := func() -> void: seen.append(h.state)
			get_tree().physics_frame.connect(watch)
			if k in [0, 3, 4]: await _press([KEY_SPACE, 0, 0, KEY_C, KEY_E][k])
			else: await _click(MOUSE_BUTTON_RIGHT if k == 1 else MOUSE_BUTTON_MIDDLE)
			get_tree().physics_frame.disconnect(watch)
			var want: int = row[k + 1]
			_assert(seen.has(want) if want != still else seen.all(func(s: int) -> bool: return s == still),
					"class %d, %s: state %d (saw %s)" % [row[0], ["Space", "right button", "wheel click", "C", "E"][k], want, seen])
	var rig := get_tree().get_first_node_in_group("camera_rig")
	var zoom: float = rig.zoom_target
	await _click(MOUSE_BUTTON_MIDDLE)
	_assert(is_equal_approx(rig.zoom_target, zoom), "the wheel's click doesn't zoom")
	# a click on a panel is the panel's; the same evade on a key still works there
	for row: Array in [[1, &"dash", MOUSE_BUTTON_RIGHT], [2, &"step_back", MOUSE_BUTTON_MIDDLE], [3, &"roll", MOUSE_BUTTON_RIGHT]]:
		await _place(row[0] > 1, row[0] == 2, [])
		h.mouse_locked = true
		await _click(row[2])
		_assert(h.state == still, "class %d: an evade click over a panel does nothing" % row[0])
		var was := InputMap.action_get_events(row[1])
		var key := InputEventKey.new()
		key.physical_keycode = KEY_J
		InputMap.action_erase_events(row[1])
		InputMap.action_add_event(row[1], key)
		await _press(KEY_J)
		_assert(h.state == dodge, "class %d: the evade rebound to a key works, over a panel too" % row[0])
		h.mouse_locked = false
		InputMap.action_erase_events(row[1])
		for ev in was: InputMap.action_add_event(row[1], ev)
	# the start look: the plain sword
	var plain := [String(AssetConfig.get_value(&"prop_sword", "model", "")), String(AssetConfig.get_value(&"prop_sword", "twin_model", ""))]
	_assert(plain == ["res://assets/props/sword/sword.glb", "res://assets/props/sword/sword_dual.glb"], "the Duelist starts with the plain sword " + str(plain))

func _voice_checks() -> void:
	var panel := get_tree().get_first_node_in_group("arena_stats_panel")
	var box := panel.find_child("Voices", true, false) as CheckBox
	_assert(Sfx.voices_on and box.button_pressed, "voices are on by default")
	box.button_pressed = false
	var at := Sfx._next
	Sfx.play(&"hurt")
	Sfx.play(&"monster_windup")
	_assert(Sfx._next == at, "muted voices play nothing")
	Sfx.play(&"hit")
	_assert(Sfx._next != at, "other sounds still play")
	box.button_pressed = true
	at = Sfx._next
	Sfx.play(&"hurt")
	_assert(Sfx.voices_on and Sfx._next != at, "F3 Voices turns them back on")

func _kill_checks() -> void:
	await _place(false,false,[Vector3(0,0,-0.75)])
	var e := foes[0]
	e.hp = 1.0
	TimeManager.clear_all()
	h._start_attack(0)
	var slowest := 1.0
	for i in 40:
		await get_tree().physics_frame
		slowest = minf(slowest, Engine.time_scale)
	_assert(e.state == Monster.State.DEAD and is_equal_approx(slowest, 1.0), "a kill pauses nothing, time scale %.2f" % slowest)
	e.respawn()
	e.collision.disabled = false

func _cover_tests() -> void:
	for e in foes:
		e.collision.disabled = false
		e.visible = true
	await _place(true,true,[])
	var wall := _wall(Vector3(0,0.8,-0.9),Vector3(0.62,1.6,0.04))
	for large in [false,true]:
		h.flow.spin_radius = 3.0 if large else 1.55
		var group := [Vector3(0,0,-1.4),Vector3(1.4,0,0),Vector3(-0.92,0,0),Vector3(-1.72,0,0)]
		await _place(true,false,group)
		await _tap("skill_r")
		await _ticks(112)
		print("[cover] Q bounds ",h._special.origin," wall ", wall.position," ",h._special._clip(0)," / ",h._special._clip(PI))
		_assert(samples == {1:4,2:4,3:4},"Q pillar blocks only covered foe, two in line hit "+str(samples))
		_assert(absf(h._special._clip(0) - (h._special.origin.z + 0.862)) < 0.03 and h._special._clip(PI) > 1.5,"Q visual cut at cover")
		await _place(true,true,group)
		await _tap("counter")
		await _ticks(68)
		_assert(samples.is_empty() and h.position.z > -0.61 and h.position.z < -0.52,"rush stops at pillar "+str(h.position))
	await _place(true,false,[Vector3(0,0,-1.4)])
	await _tap("skill_r")
	await _ticks(45)
	_assert(samples.is_empty() and h._struck.is_empty() and not h._felt and h.r_cd > 0.0,"blocked spin spent once with no feedback")
	foes[0].global_position = Vector3(-1.32,0,-1.4)
	await _ticks(66)
	_assert(samples == {0:3},"Q target emerges into the active sweep "+str(samples))
	wall.queue_free()
	await _ticks(3)
	await _place(true,true,[Vector3(0,0,-0.695)])
	await _tap("counter")
	await _ticks(76)
	_assert(samples=={0:3} and absf(h.position.z)<0.015,"point blank: three thrusts without overlap "+str(samples))
	h.flow = Hero.FLOW_DEFAULTS.duplicate()
	await _place(true,false,[])
	var thin := _wall(Vector3(0,0.75,-0.51),Vector3(1.5,1.5,0.015))
	await _place(true,false,[Vector3(0,0,-1.35)])
	print("[thin] ",h.position," ",foes[0].position," ",thin.global_position)
	await _tap("skill_r")
	await _ticks(112)
	print("[thin] ",samples,h._special._clip(0),h._special.origin)
	_assert(samples.is_empty() and absf(h._special._clip(0) - h._special.origin.z - 0.4845)<0.015 and absf(h._special.origin.z)<0.01, "thin solid fully covers Q from center")
	thin.queue_free()

## Which weapon models show on the hero right now: the sword's own look, the Duelist's twin-grip look or the pike's.
func _shown_weapons() -> Dictionary:
	var out := {}
	for section: StringName in h.visual._weapons:
		var prop: Node3D = h.visual._weapons[section][1]
		if prop.visible:
			for child in prop.get_children():
				if child is Node3D and child.visible:
					out["twin" if child.name == "TwinLook" else String(section)] = h.visual.weapon_drawn
	if h.visual.twin_prop and h.visual.twin_prop.is_visible_in_tree():
		out["offhand"] = h.visual.weapon_drawn
	return out

## Every class switch, relaxed and in the middle of a fight, shows only the new class's weapon: on the
## back right after it, and in the hand at the first attack.
func _weapon_match_checks() -> void:
	var names := {1: "Wanderer", 2: "Guardian", 3: "Duelist"}
	var on_back := {1: [], 2: ["prop_pike"], 3: ["prop_sword", "offhand"]}
	var in_hand := {1: [], 2: ["prop_pike"], 3: ["twin", "offhand"]}
	for fighting in [false, true]:
		for from in [1, 2, 3]:
			for to in [1, 2, 3]:
				if from == to: continue
				await _place(from > 1, from == 2, [])
				if fighting:
					await _tap("attack")
					await _ticks(6)
				else:
					h.combat_time = 0.0
					h.visual.set_combat_idle(false, true)
					h.visual.set_weapon_drawn(false)
					await _ticks(4)
				await _press(KEY_1 + to - 1)
				var rest := _shown_weapons().keys()
				h.enter_combat()
				await _ticks(4)
				var held := _shown_weapons().keys()
				var hand_ok: bool = to == 1 or h.visual.weapon_prop.get_parent() == h.visual.weapon_holder
				_assert(rest == on_back[to] and held == in_hand[to] and hand_ok,
						"%s to %s, %s: the weapon matches the class (after the switch %s, drawn %s)" % [names[from], names[to], "fighting" if fighting else "relaxed", rest, held])

func _switch_checks() -> void:
	await _weapon_match_checks()
	await _place(true,false,[])
	await _tap("dash")
	await _sec(0.5)
	h.r_cd = 2.0
	await _press(KEY_1)
	_assert(h.rolls==1 and h.r_cd==0 and h.state==Hero.State.MOVE,"switching mid-refill starts fresh")
	await _press(KEY_3)
	Input.action_press("block")
	await _ticks(10)
	await _press(KEY_2)
	_assert(h.role==Hero.Role.LANCER and h.state!=Hero.State.BLOCK,"RMB held through a switch does not guard")
	Input.action_release("block")
	await _ticks(4)
	Input.action_press("block")
	await _ticks(6)
	_assert(h.state==Hero.State.BLOCK,"a fresh press guards")
	Input.action_release("block")

func _carry_checks() -> void:
	await _place(true,false,[])
	h.combat_time=0.0
	await _ticks(35)
	var v:=h.visual
	_assert(not v.weapon_drawn and v.twin_prop.get_parent()==v.back_pair[1] and v.weapon_prop.get_parent()==v.back_pair[0],"paired idle carry")
	Input.action_press("move_right",lerpf(InputMap.action_get_deadzone("move_right"),1.0,0.48))
	await _ticks(38)
	_assert(not v.weapon_drawn and h.velocity.length()>0.3,"paired walking carry")
	Input.action_press("move_right")
	await _ticks(46)
	_assert(not v.weapon_drawn and h.velocity.length()>1.5,"sheathed sprint")
	h.enter_combat()
	await _ticks(48)
	var l:=v.left_blade()
	var r:=v.blade_world()
	var dl:=(l[1]-l[0]).normalized().dot(h.forward())
	var dr:=(r[1]-r[0]).normalized().dot(h.forward())
	for i in 78:
		await _ticks(1)
		l=v.left_blade()
		r=v.blade_world()
		dl=minf(dl,(l[1]-l[0]).normalized().dot(h.forward()))
		dr=minf(dr,(r[1]-r[0]).normalized().dot(h.forward()))
	_assert(v.weapon_drawn and h._combat_stride and dl > 0.6 and dr > 0.6,"both blades point forward in the combat run "+str([dl,dr]))
	Input.action_release("move_right")
	await _ticks(42)
	h.combat_time=0.02
	await _ticks(30)
	_assert(not v.weapon_drawn,"automatic return to back")

