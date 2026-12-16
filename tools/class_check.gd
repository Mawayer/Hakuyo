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
	for key in ["attack","block","counter","crescent","dash"]: Input.action_release(key)
	h._enter_move()
	h._move_vel = Vector3.ZERO
	h._knock = Vector3.ZERO
	h.global_position = Vector3.ZERO
	h.facing_yaw = 0
	h.rotation.y = 0
	h.aim_override_on = true
	h.aim_override = Vector3.FORWARD * 4
	h._combo_rest = 0.0
	h._consume()
	h._iframes = 0.0
	h._dash_cd = 0
	h.counter_cd = 0
	h.crescent_cd = 0
	h.counter_window = 0
	h.reserve.mp = 30
	h.reset_physics_interpolation()
	for pair in [[sword,Game.Equipment.SWORD,Game.Equipment.WEAPON],[shield,Game.Equipment.BUCKLER,Game.Equipment.SHIELD]]:
		if pair[0]: Game.equip_item(pair[1])
		else: Game.gear().unequip(pair[2])
	h._sync_weapons()
	h.apply_anim_choices()
	h.enter_combat()
	for i in foes.size():
		var e := foes[i]
		e.global_position = spots[i] if i < spots.size() else Vector3(6+i,0,6)
		e.hp = 500
		e._spawn_immune = 0
		e.reset_physics_interpolation()
	samples.clear()
	await _ticks(38)

func _tap(key: String) -> void:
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

func _run() -> void:
	await _ticks(18)
	h = get_tree().get_first_node_in_group("hero")
	_assert(h.role == Hero.Role.FISTS,"start on fists")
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
		var row: Dictionary = panel.rows.get("hero:" + key,{})
		if row.is_empty():
			_assert(false,key)
			continue
		var slider := row.slider as HSlider
		var high := slider.max_value
		if is_equal_approx(high, float(Hero.FLOW_DEFAULTS[key])): high = slider.min_value
		slider.value = high
		_assert(is_equal_approx(h.get_arena_stat(key),high), "F3 " + key)
	panel.reset_defaults()
	_assert(h.flow == Hero.FLOW_DEFAULTS,"F3 reset")

	for code in [KEY_3,KEY_2,KEY_1]:
		var evt := InputEventKey.new()
		evt.physical_keycode = code
		evt.pressed = true
		Input.parse_input_event(evt)
		await _ticks(3)
		_assert(h.role == code-KEY_1+1,"keyboard switch "+str(code))
		evt.pressed = false
		Input.parse_input_event(evt)
		await _ticks(3)
	for cls in [1,2,3]:
		await _place(cls>1,cls==2,[])
		_assert(h.has_shield_equipped() == (cls==2) and h.visual.shield_shown == (cls==2) and (h.guard_meter>0)==(cls==2),"shield, meter "+str(cls))
		_assert(h.visual.twins == (cls==3) and h.is_sword()==(cls!=1),"weapons "+str(cls))
		if cls==3:
			var v := h.visual
			_assert(v.twin_holder.visible and v.weapon_drawn and is_equal_approx(v.twin_holder.scale.x/v.full_scale.x,0.8) and is_equal_approx(v.weapon_holder.scale.x/v.full_scale.x,0.8),"80 percent dual blades")
		if cls==2: Input.action_press("move_right")
		await _tap("dash")
		Input.action_release("move_right")
		if cls==2: _assert(h._dash_cd>1.47 and h._dash_cd<=1.5,"Lancer 1.50 s backstep")
		if cls==3: _assert(h._dash_cd>2.22 and h._dash_cd<=2.25 and h.flow.flash_cd>h.flow.backstep_cd,"Flash 2.25 s exceeds backstep")
		_assert(h.state==Hero.State.DASH and h.visual.current_clip()==[&"",&"bare_dash",&"knight_step",&"twin_dodge"][cls],"dedicated step "+str(cls))
		await _ticks(78)
		_assert(h.state==Hero.State.MOVE and h.position.length()>0.5,"directional travel "+str(cls))
		if cls==1: _assert(h.position.z < -1.75,"fist dash follows aim "+str(h.position))
		if cls==2: _assert(h.position.z>1.35 and absf(h.position.x)<0.01,"backstep opposes aim even during strafe "+str(h.position))
		if cls==3: _assert(h.position.x>1.52,"flash lateral fallback "+str(h.position))
		for index in (4 if cls==3 else 3):
			await _place(cls>1,cls==2,[Vector3(0,0,-0.78),Vector3(0,0,-1.66),Vector3(0,0,1.05)])
			h._start_attack(index)
			if cls==3 and index==1:
				_assert(h.hit_shape()[1].is_equal_approx(h.visual.left_blade()[1]),"cut two uses offhand")
			await _ticks(90)
			_assert(samples=={0:1},"class %d hit %d closest once "%[cls,index+1]+str(samples))
	await _place(false,false,[Vector3(0,0,-0.9)])
	await _tap("block")
	await _tap("crescent")
	await _tap("counter")
	_assert(h.state==Hero.State.MOVE,"fists no skills or guard")
	await _tap("dash")
	_assert(_hit(foes[0])==&"evaded" and h.riposte_time==0.0,"fists no parry")
	await _place(true,false,[Vector3(0,0,-0.88)])
	await _tap("attack")
	for i in [1,2,3]:
		await _ticks(7)
		await _tap("attack")
		for j in 60:
			if h.combo_index == i: break
			await _ticks(1)
		_assert(h.combo_index==i,"buffer links to twin cut "+str(i+1))
	await _ticks(58)
	_assert(h._combo_rest>0 and samples=={0:4},"4 impacts and finisher pause "+str(samples))
	await _place(true,false,[Vector3(0,0,-0.93)])
	await _tap("dash")
	_assert(_hit(foes[0])==&"parried","immediate perfect")
	await _tap("attack")
	await _ticks(48)
	_assert(h.riposting and h.riposte_time==0 and is_equal_approx(h._arr(&"damage",0),20.35),"early riposte press retained with 1.85x damage")
	await _ticks(35)
	_assert(samples=={0:1},"riposte reconnects after full flash "+str(h.position)+" "+str(samples))
	for data in [["dash",0.16,0.18,true],["dash",0.21,0.18,false],["dash",0.14,0.10,false],["dash",0.14,0.18,true]]:
		await _place(true,false,[Vector3(0,0,-0.93)])
		panel.rows["hero:parry_window"].slider.value = data[2]
		await _tap(data[0])
		while h.state==Hero.State.DASH and h.state_time < data[1]: await _ticks(1)
		var reply := _hit(foes[0])
		_assert((reply==&"parried") == data[3] and h.state==Hero.State.DASH,"parry %.3f window %.2f "%[h.state_time,h.flow.parry_window]+reply)
		_assert(h.counter_window==0 and h.guard_meter==0 and (h.riposte_time>0)==data[3],"independent defensive state")
		await _ticks(33)
		await _tap("dash")
		_assert(h.state != Hero.State.DASH and h._dash_cd>0,"flash cooldown")
		h.global_position = Vector3.ZERO
		h.facing_yaw = 0
		await _tap("attack")
		_assert(h.riposting==data[3] and h.riposte_time==0,"riposte consumes once")
		await _ticks(55)
		_assert(samples=={0:1},"follow up hits "+str(samples))
	await _place(true,false,[Vector3(-0.52,0,-1.08),Vector3(0.52,0,-1.08),Vector3(0,0,1.05)])
	await _tap("crescent")
	await _ticks(85)
	_assert(samples=={0:2,1:2} and h.crescent_cd>3,"frontal X two beats "+str(samples))
	await _place(true,false,[Vector3(0,0,-2.8),Vector3(0.93,0,-2.8)])
	await _tap("counter")
	await _ticks(74)
	_assert(samples=={0:1} and h.position.z < -1.84 and h.position.z>=-2.12 and h.rush_cd>2.0,"rush hits first target and stops "+str(h.position)+str(samples))
	await _rush_checks()
	await _place(true,false,[])
	await _tap("counter")
	await _ticks(48)
	_assert(absf(h.position.z+3.6)<0.03 and h.rush_cd>2.5 and samples.is_empty(),"miss spends cooldown "+str(h.position))
	h.aim_override = Vector3.BACK*6
	await _tap("counter")
	_assert(h.state!=Hero.State.RUSH and h.rush_cd>2.45,"cannot repeat rush immediately")
	await _ticks(315)
	await _tap("counter")
	_assert(h.state==Hero.State.RUSH,"rush ready after cooldown")
	await _ticks(55)
	_assert(h.position.length()<0.06,"rush along aim without target")
	await _place(true,false,[Vector3(0,0,-1.1)])
	await _tap("block")
	_assert(h.state==Hero.State.CROSS_BLOCK and h.cross_block_cd>4.95 and h.guard_meter==0,"one tap cross block, five seconds")
	_assert(_hit(foes[0])==&"blocked" and h.state==Hero.State.MOVE,"cross block consumes on contact")
	_assert(_hit(foes[0])==&"hit","second attack gets through")
	await _ticks(95)
	await _tap("block")
	_assert(h.state!=Hero.State.CROSS_BLOCK and h.cross_block_cd>0,"no duplicate block")
	await _ticks(525)
	await _tap("block")
	_assert(h.state==Hero.State.CROSS_BLOCK,"block ready after cooldown")
	await _ticks(64)
	_assert(h.state==Hero.State.MOVE and h.cross_block_cd>4,"empty block expires")
	await _tap("dash")
	_assert(h.state==Hero.State.DASH,"Flash independent of RMB")
	await _carry_checks()
	await _place(true,false,[Vector3(0,0,0.95)])
	await _tap("block")
	_assert(_hit(foes[0])==&"hit","rear attack bypasses cross block")
	await _place(true,false,[])
	h.flow.block_cd = 3.0
	await _tap("block")
	_assert(h.cross_block_cd>2.96 and h.cross_block_cd<=3.0,"F3 block cooldown applied")
	h.flow.block_cd = 5.0
	await _place(true,false,[])
	var wall:=_wall(Vector3(0,0.8,-0.68),Vector3(0.48,1.6,0.04))
	await _place(true,false,[Vector3(0,0,-1.33),Vector3(1.12,0,-0.91)])
	await _tap("crescent")
	await _ticks(90)
	_assert(samples=={1:2},"X respects cover "+str(samples))
	await _place(true,false,[Vector3(0,0,-1.33)])
	await _tap("counter")
	await _ticks(68)
	_assert(samples.is_empty() and h.rush_cd>2.0 and h.position.z> -0.40 and h.position.z< -0.30,"rush respects wall "+str(h.position))
	wall.queue_free()
	await _ticks(6)
	await _place(true,true,[Vector3(0,0,-1.1),Vector3(0,0,1.1)])
	await _tap("crescent")
	await _ticks(111)
	_assert(samples=={0:1,1:1},"Lancer Spin Sweep")
	await _place(true,true,[Vector3(0,0,-1.33)])
	await _tap("counter")
	_assert(h.state!=Hero.State.RUSH and h.rush_cd==0,"no Lancer rush without a block")
	Input.action_press("block")
	await _ticks(20)
	_assert(_hit(foes[0])==&"blocked" and is_equal_approx(h.counter_window,1.8),"block opens Lancer rush")
	Input.action_release("block")
	await _tap("counter")
	_assert(h.rush_cd>4.95 and h.counter_window==0 and h.state==Hero.State.RUSH,"rush consumes block window")
	await _ticks(110)
	_assert(samples=={0:1} and h.position.z > -0.7 and h.position.z< -0.35,"return rush stops at attacker "+str(h.position))
	await _place(true,true,[Vector3(0,0,-1.1)])
	Input.action_press("block")
	await _ticks(15)
	_hit(foes[0])
	Input.action_release("block")
	await _ticks(220)
	await _tap("counter")
	_assert(h.state!=Hero.State.RUSH and h.counter_window==0,"expired block window")
	await _cover_tests()
	await _place(true,true,[Vector3(0,0,-1.45)])
	await _launch_e()
	await _ticks(65)
	Input.action_press("block")
	await _ticks(12)
	_assert(_hit(foes[0])==&"blocked","shield active after forward rush")
	await _tap("counter")
	_assert(h.state==Hero.State.BLOCK and h.rush_cd>0.0,"a second block cannot bypass rush cooldown")
	Input.action_release("block")
	await _live_exchange()
	foes[0].passive = true
	foes[0].set_physics_process(false)
	TimeManager.clear_all()
	var deadline := Time.get_ticks_msec()+1900
	while Time.get_ticks_msec()<deadline: await get_tree().process_frame
	print("[06] checks ",tests," failed ",failed)
	get_tree().quit(1 if failed else 0)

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

func _launch_e() -> void:
	Input.action_press("block")
	await _ticks(21)
	_assert(_hit(foes[0]) == &"blocked","catch with collisions")
	Input.action_release("block")
	await _tap("counter")

func _rush_checks() -> void:
	await _place(true,false,[Vector3(0,0,-3.0), Vector3(0,0,-1.3),Vector3(0.96,0,-1.1)])
	await _tap("counter")
	_assert(h.rush_cd>2.97 and h._dash_cd==0 and not h.is_invulnerable(),"charge is vulnerable and separate from Flash")
	await _ticks(72)
	_assert(samples=={1:1},"closest body in lane only "+str(samples))
	await _tap("dash")
	_assert(h.state==Hero.State.DASH and h.rush_cd>0,"Flash available during Rush cooldown")
	await _place(true,false,[Vector3(0,0,-2.8)])
	await _tap("counter")
	await _ticks(10)
	_assert(h.state==Hero.State.RUSH and _hit(foes[0])==&"hit","incoming attack interrupts charge")
	await _ticks(68)
	_assert(samples.is_empty(),"interrupted rush does no damage")
	await _place(true,false,[Vector3(0,0,-1.0)])
	await _tap("counter")
	for i in 44:
		if h._impact_age>=0: break
		await _ticks(1)
	_assert(h._impact_age>=0 and samples.is_empty(),"impact animation before hit")
	foes[0].position.z=-4.5
	await _ticks(68)
	_assert(samples.is_empty(),"departed foe is not hit")
	await _place(true,false,[Vector3(0,0,-1.5)])
	await _tap("counter")
	for i in 48:
		if h._impact_age>=0: break
		await _ticks(1)
	var late_wall:=_wall(h.position+Vector3(0,0.8,-0.36),Vector3(1.2,1.6,0.025))
	await _ticks(56)
	_assert(samples.is_empty(),"cover checked again at impact")
	late_wall.queue_free()
	await _ticks(3)
	await _place(true,false,[])
	h.flow.flash_cd = 3.25
	h.flow.twin_rush_cd = 4.5
	await _tap("dash")
	_assert(h._dash_cd>3.22 and h._dash_cd<=3.25,"Flash accepts F3 tuning")
	await _ticks(52)
	await _tap("counter")
	_assert(h.rush_cd>4.47 and h.rush_cd<=4.5 and h._dash_cd>0,"Rush accepts F3 tuning during evade cooldown")
	h.flow = Hero.FLOW_DEFAULTS.duplicate()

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
		dl=maxf(dl,(l[1]-l[0]).normalized().dot(h.forward()))
		dr=maxf(dr,(r[1]-r[0]).normalized().dot(h.forward()))
	_assert(v.weapon_drawn and h._combat_stride and dl < -0.5 and dr < -0.5,"both blades trail in combat "+str([dl,dr]))
	Input.action_release("move_right")
	await _ticks(42)
	h.combat_time=0.02
	await _ticks(30)
	_assert(not v.weapon_drawn,"automatic return to back")

func _cover_tests() -> void:
	for e in foes:
		e.collision.disabled = false
		e.visible = true
	await _place(true,true,[])
	var wall := _wall(Vector3(0,0.8,-0.9),Vector3(0.62,1.6,0.04))
	for large in [false,true]:
		h.flow.spin_radius = 3.0 if large else 1.55
		var group := [Vector3(0,0,-1.4),Vector3(1.4,0,0),Vector3(-0.92,0,0),Vector3(-1.72,0,0)]
		await _place(true,true,group)
		await _tap("crescent")
		await _ticks(94)
		print("[cover] Q bounds ",h._special.origin," wall ", wall.position," ",h._special._clip(0)," / ",h._special._clip(PI))
		_assert(samples == {1:1,2:1,3:1},"Q pillar blocks only covered foe, two in line hit "+str(samples))
		_assert(absf(h._special._clip(0) - (h._special.origin.z + 0.862)) < 0.03 and h._special._clip(PI) > 1.5,"Q visual cut at cover")
		await _place(true,true,group)
		await _launch_e()
		await _ticks(68)
		_assert(samples.is_empty() and h.position.z > -0.61 and h.position.z < -0.52,"rush stops at pillar "+str(h.position))
	await _place(true,true,[Vector3(0,0,-1.4)])
	await _tap("crescent")
	await _ticks(45)
	_assert(samples.is_empty() and h._struck.is_empty() and not h._felt and h.crescent_cd > 0.0,"blocked Q spent once with no feedback")
	foes[0].global_position = Vector3(-1.32,0,-1.4)
	await _ticks(43)
	_assert(samples == {0:1},"Q target emerges into the active sweep "+str(samples))
	wall.queue_free()
	await _ticks(3)
	await _place(true,true,[Vector3(0,0,-0.695)])
	await _launch_e()
	await _ticks(62)
	_assert(samples=={0:1} and absf(h.position.z)<0.015,"point blank shield hit once without overlap")
	h.flow = Hero.FLOW_DEFAULTS.duplicate()
	await _place(true,true,[])
	var thin := _wall(Vector3(0,0.75,-0.51),Vector3(1.5,1.5,0.015))
	await _place(true,true,[Vector3(0,0,-1.35)])
	print("[thin] ",h.position," ",foes[0].position," ",thin.global_position)
	await _tap("crescent")
	await _ticks(96)
	print("[thin] ",samples,h._special._clip(0),h._special.origin)
	_assert(samples.is_empty() and absf(h._special._clip(0) - h._special.origin.z - 0.4845)<0.015 and absf(h._special.origin.z)<0.01, "thin solid fully covers Q from center")
	thin.queue_free()

# End-to-end exchange with a moving cultist. No injected HitInfo, no invincibility.
func _live_exchange() -> void:
	await _ticks(4)
	await _place(true,false,[Vector3(0,0,-1.19)])
	var e := foes[0]
	e._knock = Vector3.ZERO
	e._attack_cd = 0
	e.facing_yaw = PI
	e.passive = false
	e._set_state(Monster.State.CHASE)
	e.set_physics_process(true)
	h.god_mode = false
	var before := h.hp
	for i in 240:
		if e.state==Monster.State.ATTACK: break
		await _ticks(1)
	_assert(e.state==Monster.State.ATTACK,"live cultist started a swipe")
	var right := Vector3.FORWARD.dot(h._rig.ground_right())
	var up := Vector3.FORWARD.dot(h._rig.ground_up())
	Input.action_press("move_right" if right>0 else "move_left",absf(right))
	Input.action_press("move_up" if up>0 else "move_down",absf(up))
	await _tap("dash")
	for key in ["move_left","move_right","move_up","move_down"]: Input.action_release(key)
	for i in 40:
		if h.parried: break
		await _ticks(1)
	_assert(h.parried and h.hp==before,"live Perfect Dodge at %.3f s HP %.1f" % [h.state_time,h.hp])
	await _tap("attack")
	await _ticks(90)
	_assert(samples=={0:1} and h.riposte_time==0 and h.hp==before and h.riposting,"live return cut "+str(samples))
